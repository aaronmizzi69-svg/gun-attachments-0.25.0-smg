#!/usr/bin/env python3
"""0.38.0: add_steps.py painted.glb steps.glb out.glb: puts the meshes of one file into another that has the same texture layout, with its material."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
a, b = G(sys.argv[1]), G(sys.argv[2]); j = a.j; blob = bytearray(a.B[:j['buffers'][0]['byteLength']])
mat = next(p['material'] for m in j['meshes'] for p in m['primitives'])
def put(d, ty, comp, target):
    while len(blob) % 4: blob.append(0)
    j['bufferViews'].append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': d.nbytes, 'target': target}); blob.extend(d.tobytes()); r = {'bufferView': len(j['bufferViews']) - 1, 'componentType': comp, 'count': len(d), 'type': ty}
    if ty == 'VEC3': r['min'], r['max'] = d.min(0).tolist(), d.max(0).tolist()
    j['accessors'].append(r); return len(j['accessors']) - 1
for n, m, W in b.nodes():
    p = b.j['meshes'][m]['primitives'][0]; t = p['attributes']
    j['meshes'].append({'name': n, 'primitives': [{'attributes': {k: put(b.acc(t[k]).astype('<f4'), 'VEC2' if k[0] == 'T' else 'VEC3', 5126, 34962) for k in ('POSITION', 'NORMAL', 'TEXCOORD_0')}, 'indices': put(b.acc(p['indices']).ravel().astype('<u2'), 'SCALAR', 5123, 34963), 'material': mat}]})
    j['nodes'].append({'name': n, 'mesh': len(j['meshes']) - 1}); j['scenes'][0]['nodes'].append(len(j['nodes']) - 1)
while len(blob) % 4: blob.append(0)
j['buffers'][0]['byteLength'] = len(blob); t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
open(sys.argv[3], 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(blob)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(blob), b'BIN\0') + bytes(blob))
