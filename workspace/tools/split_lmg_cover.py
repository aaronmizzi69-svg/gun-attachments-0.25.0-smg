#!/usr/bin/env python3
"""Cuts the LMG's feed cover out of lmg.glb's Body into a part of its own, "Cover", so it can open.
The cover (with the rear sight, the feed parts under it and its hinge pin) is already made of separate
pieces inside the mesh: they are found by where they are and moved over; no triangle changes.
Usage: split_lmg_cover.py in.glb out.glb"""
import json, struct, sys
import numpy as np
b = open(sys.argv[1], 'rb').read(); n = struct.unpack('<I', b[12:16])[0]
j = json.loads(b[20:20 + n]); B = b[20 + n + 8:20 + n + 8 + struct.unpack('<I', b[20 + n:24 + n])[0]]
assert [x['name'] for x in j['nodes']] == ['Body', 'Magazine'], 'already split?'
DT = {5126: 'f4', 5125: 'u4', 5123: 'u2'}; K = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
def acc(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = DT[a['componentType']]; k = K[a['type']]
    assert v.get('byteStride', k * int(t[1])) == k * int(t[1])
    return np.frombuffer(B, t, a['count'] * k, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, k)
prim = j['meshes'][j['nodes'][0]['mesh']]['primitives'][0]
at = {k: acc(i) for k, i in prim['attributes'].items()}; P = at['POSITION']; I = acc(prim['indices']).reshape(-1, 3).astype(int)
w = np.unique(np.round(P, 5), axis=0, return_inverse=True)[1].ravel(); T = w[I]; par = list(range(w.max() + 1))
def f(x):
    while par[x] != x: par[x] = par[par[x]]; x = par[x]
    return x
for a, c, d in T: par[f(a)] = f(c); par[f(c)] = f(d)
r = np.array([f(t[0]) for t in T]); take = np.zeros(len(I), bool); main = None
for k in set(r):
    q = P[I[r == k]].reshape(-1, 3); lo, hi = q.min(0), q.max(0); m = (r == k).sum()
    is_cover = m > 200 and lo[1] > 0.015 and lo[2] > 0.49 and hi[2] < 0.76
    if is_cover: main = (lo, hi)
    small = m < 80 and lo[2] >= 0.5 and hi[2] <= 0.745 and lo[1] >= 0.0215 and lo[0] > -0.031 and hi[0] < 0.024   # on it or under it
    sight = m < 80 and lo[1] > 0.037 and lo[2] > 0.64 and hi[2] < 0.71
    plate = m < 80 and lo[0] > 0.016 and hi[0] < 0.0201 and lo[1] > 0.0 and lo[2] > 0.6 and hi[2] < 0.73      # along its right side
    if is_cover or small or sight or plate: take |= r == k
assert main is not None
print('cover', main, take.sum(), 'of', len(I), 'triangles')
out = bytearray(B); 
def add(arr, target, typ, comp, mm=False):
    while len(out) % 4: out.append(0)
    j['bufferViews'].append({'buffer': 0, 'byteOffset': len(out), 'byteLength': arr.nbytes, 'target': target}); out.extend(arr.tobytes())
    a = {'bufferView': len(j['bufferViews']) - 1, 'componentType': comp, 'count': len(arr) if arr.ndim > 1 else arr.size, 'type': typ}
    if mm: a['min'] = [float(v) for v in arr.min(0)]; a['max'] = [float(v) for v in arr.max(0)]
    j['accessors'].append(a); return len(j['accessors']) - 1
def part(sel):
    ids, inv = np.unique(I[sel].ravel(), return_inverse=True); p = {k: v for k, v in prim.items()}
    p['attributes'] = {k: add(v[ids], 34962, j['accessors'][prim['attributes'][k]]['type'], j['accessors'][prim['attributes'][k]]['componentType'], k == 'POSITION') for k, v in at.items()}
    p['indices'] = add(inv.ravel().astype('u2' if len(ids) < 65535 else 'u4'), 34963, 'SCALAR', 5123 if len(ids) < 65535 else 5125); return p
body, cover = part(~take), part(take)
old = [prim['indices'], *prim['attributes'].values()]
j['meshes'][j['nodes'][0]['mesh']]['primitives'] = [body]
j['meshes'].append({'name': 'Cover', 'primitives': [cover]}); j['nodes'].append({'name': 'Cover', 'mesh': len(j['meshes']) - 1})
j['scenes'][j.get('scene', 0)]['nodes'].append(len(j['nodes']) - 1)
# drop the old Body data: repack
views, blob, vmap, amap, accs = [], bytearray(), {}, {}, []
for i, a in enumerate(j['accessors']):
    if i in old: continue
    amap[i] = len(accs); accs.append(a)
keep = {a['bufferView'] for a in accs} | {im['bufferView'] for im in j.get('images', []) if 'bufferView' in im}
for i, v in enumerate(j['bufferViews']):
    if i not in keep: continue
    while len(blob) % 4: blob.append(0)
    o = v.get('byteOffset', 0); vmap[i] = len(views); views.append({**v, 'byteOffset': len(blob)}); blob += out[o:o + v['byteLength']]
for a in accs: a['bufferView'] = vmap[a['bufferView']]
for im in j.get('images', []):
    if 'bufferView' in im: im['bufferView'] = vmap[im['bufferView']]
for m in j['meshes']:
    for p in m['primitives']: p['indices'] = amap[p['indices']]; p['attributes'] = {k: amap[v] for k, v in p['attributes'].items()}
while len(blob) % 4: blob.append(0)
j['accessors'], j['bufferViews'], j['buffers'] = accs, views, [{'byteLength': len(blob)}]
js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
open(sys.argv[2], 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(blob)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(blob), 0x004E4942) + bytes(blob))
