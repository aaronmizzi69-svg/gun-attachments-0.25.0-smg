#!/usr/bin/env python3
"""0.37.0: three guns out of the animation packs' own models (CC-BY-4.0): build_new_guns.py <retarget folder> <out folder>
battle_rifle ("Rifle Animated", DJMaesen), duty_pistol ("Animated Pistol" pack with the Beretta-type, DJMaesen), pump_shotgun ("FPS Arms: Remington Shotgun", Cransh).
Only the gun is taken; named parts, metres, barrel along -Z, muzzle centre at the origin, real length. Its own picture is kept; paint_model.py (keep) does the look."""
import io, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
from PIL import Image
S, O = sys.argv[1:3]
SPEC = {
 'battle_rifle': dict(src='src_rifle.glb', real=1.118, fwd='z', parts={'base': 'Body', 'trigger': 'Trigger', 'release': 'Release', 'mag': 'Magazine', 'bolt': 'Bolt'}),
 'duty_pistol': dict(src='src_beretta.glb', real=0.217, fwd='z', parts={'base': 'Frame', 'stopper': 'Stopper', 'mag': 'Magazine', 'hammer': 'Hammer', 'trigger': 'Trigger', 'slide': 'Slide'}),
 'pump_shotgun': dict(src='src_rem.glb', real=1.10, fwd='y', skin={'Object_92': {'Body_058': 'Body', 'Slide_059': 'Pump', 'Trig_060': 'Trigger', 'Load_061': 'Loader'}, 'Object_94': {'*': 'Cartridges'}}),
}
def rows(g, sp):
    out = {}      # part -> [pos, nrm, uv, tris, image index]
    for name, mi, W in g.nodes():
        p = g.j['meshes'][mi]['primitives'][0]; a = p['attributes']; img = g.j['materials'][p['material']]['pbrMetallicRoughness']['baseColorTexture']['index']
        P = g.acc(a['POSITION']).astype('f8'); N = g.acc(a['NORMAL']).astype('f8'); U = g.acc(a['TEXCOORD_0']).astype('f8'); T = g.acc(p['indices']).astype(int).reshape(-1, 3)
        if 'parts' in sp:
            k = name.split('_')[0]
            if k not in sp['parts'] or 'JOINTS_0' in a: continue
            P = P @ W[:3, :3].T + W[:3, 3]; N = N @ np.linalg.inv(W[:3, :3]); out[sp['parts'][k]] = [P, N, U, T, img]
        elif name in sp['skin']:
            P = P @ W[:3, :3].T + W[:3, 3]; N = N @ np.linalg.inv(W[:3, :3]); x = next(n for n in g.j['nodes'] if n.get('name') == name); jn = g.j['skins'][x['skin']]['joints']; J = g.acc(a['JOINTS_0']); B = J[np.arange(len(J)), g.acc(a['WEIGHTS_0']).argmax(1)]
            for bone, part in sp['skin'][name].items():
                t = T if bone == '*' else T[np.array([g.j['nodes'][jn[b]]['name'] == bone for b in B])[T].all(1)]
                out[part] = [P, N, U, t, img]
    return out
for gun, sp in SPEC.items():
    g = G(os.path.join(S, sp['src'])); R = rows(g, sp)
    for k, r in R.items(): v, i = np.unique(r[3], return_inverse=True); r[0], r[1], r[2], r[3] = r[0][v], r[1][v], r[2][v], i.reshape(-1, 3)
    # the barrel along -Z, y up
    turn = lambda p: np.stack([-p[:, 0], p[:, 1], -p[:, 2]], 1)
    if sp['fwd'] == 'y':
        up = -1.0 if R['Pump'][0][:, 2].mean() > R['Body'][0][R['Body'][0][:, 1] > 60][:, 2].mean() else 1.0      # the pump hangs under the barrel
        turn = lambda p: np.stack([p[:, 0] * up, p[:, 2] * up, -p[:, 1]], 1)      # keeps left left: a turn, not a mirror
    for r in R.values(): r[0] = turn(r[0]); r[1] = turn(r[1])
    gunparts = [k for k in R if k != 'Cartridges']; Q = np.concatenate([R[k][0] for k in gunparts]); s = sp['real'] / np.ptp(Q[:, 2]); front = Q[Q[:, 2] < Q[:, 2].min() + (0.0014 if gun == 'duty_pistol' else 0.012 if gun == 'battle_rifle' else 0.0005) / s]
    lo, hi = front.min(0), front.max(0); mz = np.array([(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, Q[:, 2].min()]); print(gun, 'scale', s, 'front box mm', ((hi - lo) * s * 1000).round(1))
    for k, r in R.items():
        if k == 'Cartridges':
            c = r[0]; r[0] = (c - (c.min(0) + c.max(0)) / 2) * s
        else: r[0] = (r[0] - mz) * s
        if gun == 'duty_pistol': r[0] = r[0] * np.array([0.84, 1, 1])      # its grip is fatter than the game's: the fingertips came out through it
        det = np.sign(np.linalg.det(np.array([turn(np.eye(3)[[i]])[0] for i in range(3)]))); assert det > 0
        r[1] = r[1] / np.maximum(np.linalg.norm(r[1], axis=1, keepdims=True), 1e-9)
    blob = bytearray(); views, accs, imgs, mats, meshes, nodes = [], [], [], [], [], []
    def view(d, t=None):
        while len(blob) % 4: blob.append(0)
        views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(d), **({'target': t} if t else {})}); blob.extend(d); return len(views) - 1
    def acc(d, ty, comp=5126):
        a = {'bufferView': view(d.tobytes(), 34963 if comp == 5123 else 34962), 'componentType': comp, 'count': len(d), 'type': ty}
        if ty == 'VEC3': a['min'], a['max'] = [float(x) for x in d.min(0)], [float(x) for x in d.max(0)]
        accs.append(a); return len(accs) - 1
    M = {}
    for r in R.values():
        if r[4] in M: continue
        x = g.j['images'][g.j['textures'][r[4]]['source']]; v = g.j['bufferViews'][x['bufferView']]; im = Image.open(io.BytesIO(g.B[v.get('byteOffset', 0):][:v['byteLength']])).convert('RGB'); im.thumbnail((2048, 2048)); q = io.BytesIO(); im.save(q, 'PNG')
        imgs.append({'mimeType': 'image/png', 'name': gun, 'bufferView': view(q.getvalue())}); M[r[4]] = len(mats); mats.append({'name': '%s_%d' % (gun, len(mats)), 'pbrMetallicRoughness': {'baseColorTexture': {'index': len(imgs) - 1}, 'metallicFactor': 0.0, 'roughnessFactor': 0.7}})
    for k, r in R.items():
        meshes.append({'name': k, 'primitives': [{'attributes': {'POSITION': acc(r[0].astype('<f4'), 'VEC3'), 'NORMAL': acc(r[1].astype('<f4'), 'VEC3'), 'TEXCOORD_0': acc(r[2].astype('<f4'), 'VEC2')}, 'indices': acc(r[3].ravel().astype('<u2'), 'SCALAR', 5123), 'material': M[r[4]]}]}); nodes.append({'name': k, 'mesh': len(meshes) - 1})
        print('  %-11s' % k, r[0].min(0).round(4), r[0].max(0).round(4), len(r[3]))
    j = {'asset': {'version': '2.0', 'generator': 'build_new_guns.py', 'extras': g.j['asset'].get('extras', {})}, 'scene': 0, 'scenes': [{'nodes': list(range(len(nodes)))}], 'nodes': nodes, 'meshes': meshes, 'materials': mats, 'textures': [{'sampler': 0, 'source': i} for i in range(len(imgs))], 'images': imgs, 'samplers': [{'magFilter': 9728, 'minFilter': 9987}], 'accessors': accs, 'bufferViews': views, 'buffers': [{'byteLength': 0}]}
    while len(blob) % 4: blob.append(0)
    j['buffers'][0]['byteLength'] = len(blob); t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4); os.makedirs(os.path.join(O, gun), exist_ok=True)
    open(os.path.join(O, gun, gun + '.glb'), 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(blob)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(blob), b'BIN\0') + bytes(blob)); print('  ', g.j['asset'].get('extras', {}))
