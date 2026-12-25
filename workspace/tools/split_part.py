#!/usr/bin/env python3
"""Moves separate pieces of one mesh in a .glb into a part of their own, so they can move (a bolt, a handle).
No triangle changes. A piece is picked by its box: "x,y,z:x,y,z" (low:high, the mesh's own units, 1% slack).
Usage: split_part.py in.glb out.glb <node with the mesh> <new part's name> <box> [<box> ...]"""
import json, struct, sys
import numpy as np
src, dst, node, name, boxes = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5:]
b = open(src, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:28 + n + struct.unpack('<I', b[20 + n:24 + n])[0]]
assert all(x.get('name') != name for x in j['nodes']), 'already split'
ni = next(i for i, x in enumerate(j['nodes']) if x.get('name') == node and 'mesh' in x); N = j['nodes'][ni]
mesh = j['meshes'][N['mesh']]; assert len(mesh['primitives']) == 1 and not j.get('animations') and not j.get('skins')
prim = mesh['primitives'][0]; DT = {5126: 'f4', 5125: 'u4', 5123: 'u2', 5121: 'u1'}; K = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
def acc(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = np.dtype(DT[a['componentType']]); k = K[a['type']]; st = v.get('byteStride', k * t.itemsize); o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    return np.stack([np.frombuffer(B, t, a['count'] if False else 1, o + r * st + c * t.itemsize)[0] for r in range(a['count']) for c in range(k)]).reshape(-1, k) if st != k * t.itemsize else np.frombuffer(B, t, a['count'] * k, o).reshape(-1, k)
P = acc(prim['attributes']['POSITION']); I = acc(prim['indices']).reshape(-1, 3).astype(int)
size = np.ptp(P, axis=0).max(); w = np.unique(np.round(P / size, 5), axis=0, return_inverse=True)[1].ravel(); T = w[I]; par = list(range(w.max() + 1))
def f(x):
    while par[x] != x: par[x] = par[par[x]]; x = par[x]
    return x
for a, c, d in T: par[f(a)] = f(c); par[f(c)] = f(d)
r = np.array([f(t[0]) for t in T]); take = np.zeros(len(I), bool)
for bx in boxes:
    lo, hi = (np.array([float(v) for v in s.split(',')]) for s in bx.split(':')); sl = (hi - lo).max() * 0.01; got = 0
    for k in set(r):
        q = P[I[r == k]].reshape(-1, 3)
        if (np.abs(q.min(0) - lo) < sl).all() and (np.abs(q.max(0) - hi) < sl).all(): take |= r == k; got += 1
    print(bx, 'pieces:', got); assert got, 'no such piece'
blob = bytearray(B)
def add(arr, target, typ, comp, mm, norm):
    while len(blob) % 4: blob.append(0)
    j['bufferViews'].append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': arr.nbytes, 'target': target}); blob.extend(arr.tobytes())
    a = {'bufferView': len(j['bufferViews']) - 1, 'componentType': comp, 'count': len(arr), 'type': typ}
    if norm: a['normalized'] = True
    if mm: a['min'] = [float(v) for v in arr.min(0)]; a['max'] = [float(v) for v in arr.max(0)]
    j['accessors'].append(a); return len(j['accessors']) - 1
ids, inv = np.unique(I[take].ravel(), return_inverse=True); p = dict(prim); p['attributes'] = {}
for k, i in prim['attributes'].items():
    a = j['accessors'][i]; p['attributes'][k] = add(acc(i)[ids], 34962, a['type'], a['componentType'], k == 'POSITION', a.get('normalized'))
p['indices'] = add(inv.reshape(-1, 1).astype('u2'), 34963, 'SCALAR', 5123, False, False)
prim['indices'] = add(I[~take].reshape(-1, 1).astype('u4'), 34963, 'SCALAR', 5125, False, False)   # the rest keeps its vertices (the moved ones are just not drawn)
j['meshes'].append({'name': name, 'primitives': [p]}); new = {k: v for k, v in N.items() if k in ('matrix', 'translation', 'rotation', 'scale')}; new.update(name=name, mesh=len(j['meshes']) - 1); j['nodes'].append(new)
home = next((x for x in j['nodes'] if ni in x.get('children', [])), None); (home['children'] if home else j['scenes'][j.get('scene', 0)]['nodes']).append(len(j['nodes']) - 1)
while len(blob) % 4: blob.append(0)
j['buffers'] = [{'byteLength': len(blob)}]; js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
open(dst, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(blob)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(blob), 0x004E4942) + bytes(blob))
print('moved', take.sum(), 'of', len(I), 'triangles;', len(b), '->', 28 + len(js) + len(blob), 'bytes')
