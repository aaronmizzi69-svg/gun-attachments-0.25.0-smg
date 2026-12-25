#!/usr/bin/env python3
"""Gun Attachments 0.34.0: magazine models made to fit guns the shared ones don't, from the painted shared ones (only
corners move, so their paint stays), and the precision stock's cheek rest put down on its stock.
  python3 -I build_fits.py <mod folder with the 0.33.0 models> <mod folder to write to>"""
import json, struct, sys, os
import numpy as np
SRC, OUT = sys.argv[1:3]
def mat(n):
    if 'matrix' in n: return np.array(n['matrix'], float).reshape(4, 4).T
    x, y, z, w = n.get('rotation', [0, 0, 0, 1]); M = np.eye(4)
    M[:3, :3] = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]]) * np.array(n.get('scale', [1, 1, 1]))
    M[:3, 3] = n.get('translation', [0, 0, 0]); return M
def rework(src, dst, move):
    b = open(os.path.join(SRC, src), 'rb').read(); n = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20+n]); B = bytearray(b[28+n:]); done = set()
    def walk(i, P):
        x = j['nodes'][i]; W = P @ mat(x)
        if 'mesh' in x:
            for p in j['meshes'][x['mesh']]['primitives']:
                k = p['attributes']['POSITION']; assert k not in done; done.add(k)
                a = j['accessors'][k]; v = j['bufferViews'][a['bufferView']]; assert a['componentType'] == 5126
                st = v.get('byteStride', 12); o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
                q = np.array([struct.unpack_from('<3f', B, o + st*i) for i in range(a['count'])], float)
                w = (np.c_[q, np.ones(len(q))] @ W.T)[:, :3]; w = move(x.get('name', ''), w.copy())
                q = (np.c_[w, np.ones(len(w))] @ np.linalg.inv(W).T)[:, :3].astype('<f4')
                for i, r in enumerate(q): struct.pack_into('<3f', B, o + st*i, *r)
                a['min'] = [float(t) for t in q.min(0)]; a['max'] = [float(t) for t in q.max(0)]
        for c in x.get('children', []): walk(c, W)
    for r in j['scenes'][j.get('scene', 0)]['nodes']: walk(r, np.eye(4))
    J = json.dumps(j, separators=(',', ':')).encode(); J += b' ' * (-len(J) % 4)
    open(os.path.join(OUT, dst), 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(J) + len(B)) + struct.pack('<I4s', len(J), b'JSON') + J + struct.pack('<I4s', len(B), b'BIN\0') + B)
    print(dst, os.path.getsize(os.path.join(OUT, dst)))
M = 'models/magazine/'
# The SMG's own magazine is as slim as a pistol's, but longer: the part inside its grip is stretched.
def smg(w): w[:, 1] = np.where(w[:, 1] > -.1, w[:, 1] * 1.39, w[:, 1] - .039); return w
for a in ('extended', 'fast', 'homemade'): rework(M + f'mag_{a}_pistol.glb', M + f'mag_{a}_smg.glb', lambda n, w: smg(w))
# Drums: a slim neck, long enough for the drum to hang clear of the grip.
def drum(n, w):
    neck = w[:, 1] > -.0705; w[neck, 2] *= .52; w[:, 0] = np.where(neck, w[:, 0] * .8, w[:, 0])
    w[:, 1] = np.where(neck, w[:, 1] * 1.6, w[:, 1] - .0423); return w
rework(M + 'mag_drum.glb', M + 'mag_drum_smg.glb', drum)
def twin(n, w):
    if n in ('tower', 'lips'): w[:, 2] *= .47; w[:, 0] *= .75
    if n == 'tower': w[:, 1] *= 1.9
    elif n != 'lips': w[:, 1] -= .068
    return w
rework(M + 'mag_twin_drum.glb', M + 'mag_twin_drum_smg.glb', twin)
# Jungle: the second magazine upside down below the gun, so a half turn about "pivot" gives the same shape again.
def jungle(pivot, shape=lambda w: w):
    px, py = pivot
    def go(n, w):
        if n == 'coupler':
            lo, hi = w.min(0), w.max(0); t = (w - lo) / (hi - lo)
            if px == 0: w[:, 0] = -.0155 + t[:, 0] * .031; w[:, 1] = py - .011 + t[:, 1] * .022
            else: r = min(.036, abs(py + shape(np.array([[0, -.135, 0.]]))[0, 1] * -1)); w[:, 1] = py - r + t[:, 1] * 2 * r
            return w
        two = w[:, 0] > .0155
        q = w.copy(); q[two, 0] = .031 - q[two, 0]; q[two, 1] = -.125 - q[two, 1]     # as the first magazine
        q = shape(q)
        q[two, 0] = 2 * px - q[two, 0]; q[two, 1] = 2 * py - q[two, 1]
        return q
    return go
rework(M + 'mag_jungle_pistol.glb', M + 'mag_jungle_inline.glb', jungle((0, -.1352)))
rework(M + 'mag_jungle_pistol.glb', M + 'mag_jungle_low.glb', jungle((.0155, -.085)))
rework(M + 'mag_jungle_pistol.glb', M + 'mag_jungle_smg.glb', jungle((.0155, -.143), smg))
# Precision stock: its cheek rest's posts ended in the air over the stock.
def riser(n, w):
    up = (w[:, 1] > -.002) & (w[:, 2] > -.26) if n in ('posts', 'knobs') else np.full(len(w), n in ('riser', 'riser_pad'))
    w[up, 1] -= .013; return w
rework('models/stock/precision_stock.glb', 'models/stock/precision_stock.glb', riser)
