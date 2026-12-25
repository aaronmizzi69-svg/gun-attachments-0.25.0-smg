#!/usr/bin/env python3
"""0.39.0: two more guns out of CC-BY-4.0 models: build_guns_39.py <retarget folder> <out folder> <meshoptimizer folder>
ak47 ("AK-47 Kalashnikov", Jeyhun1985): 500,000 triangles made 17,000, its picture kept. magnum ("Revolver", BasicModel): its toy colours
replaced (steel, walnut, brass; paint_model.py does the look), a trigger added, cylinder and crane parts of their own so that it swings out.
Named parts, metres, barrel along -Z, muzzle centre at the origin."""
import io, os, sys, subprocess, tempfile; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
from PIL import Image
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
S, O, MO = sys.argv[1:4]; HERE = os.path.dirname(os.path.abspath(__file__))

def geo(g, mi, M, tri=None):
    p = g.j['meshes'][mi]['primitives'][0]; a = p['attributes']; P = g.acc(a['POSITION']).astype('f8') @ M[:3, :3].T + M[:3, 3]; N = g.acc(a['NORMAL']).astype('f8') @ np.linalg.inv(M[:3, :3])
    U = g.acc(a['TEXCOORD_0']).astype('f8'); T = g.acc(p['indices']).astype(int).reshape(-1, 3)
    return P, N, U, T if tri is None else T[tri]
def join(l):
    o = 0; out = [[], [], [], []]
    for P, N, U, T in l:
        for q, v in zip(out, (P, N, U, T + o)): q.append(v)
        o += len(P)
    r = [np.concatenate(q) for q in out]; v, i = np.unique(r[3], return_inverse=True); return [r[0][v], r[1][v], r[2][v], i.reshape(-1, 3)]
def pic(g, k):
    x = g.j['images'][g.j['textures'][k]['source']]; v = g.j['bufferViews'][x['bufferView']]; return Image.open(io.BytesIO(g.B[v.get('byteOffset', 0):][:v['byteLength']])).convert('RGB')
def smaller(parts, targets):
    w = tempfile.mkdtemp()
    for k, t in targets.items():
        P, N, U, T = parts[k]; key = np.concatenate([np.round(P, 6), np.round(N * 100), np.round(U * 4000)], 1); _, f, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); parts[k] = [P[f], N[f], U[f], inv.ravel()[T]]
        P, N, U, T = parts[k]; b = os.path.join(w, 'part_' + k); T.astype('<u4').tofile(b + '.idx'); P.astype('<f4').tofile(b + '.pos'); np.concatenate([N, U], 1).astype('<f4').tofile(b + '.att'); json.dump({'target': t, 'error': 5e-4, 'n': 0.0006, 'uv': 0.0005}, open(b + '.json', 'w'))
    subprocess.run(['node', os.path.join(HERE, 'simplify.mjs'), MO, w], check=True)
    for k in targets: parts[k] = join([parts[k][:3] + [np.fromfile(os.path.join(w, 'part_' + k + '.out'), '<u4').astype(int).reshape(-1, 3)]])
def write(gun, R, im, extras):
    blob = bytearray(); views, accs, meshes, nodes = [], [], [], []
    def view(d, t=None):
        while len(blob) % 4: blob.append(0)
        views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(d), **({'target': t} if t else {})}); blob.extend(d); return len(views) - 1
    def acc(d, ty, comp=5126):
        a = {'bufferView': view(d.tobytes(), 34963 if comp == 5123 else 34962), 'componentType': comp, 'count': len(d), 'type': ty}
        if ty == 'VEC3': a['min'], a['max'] = [float(x) for x in d.min(0)], [float(x) for x in d.max(0)]
        accs.append(a); return len(accs) - 1
    q = io.BytesIO(); im.save(q, 'PNG'); img = {'mimeType': 'image/png', 'name': gun, 'bufferView': view(q.getvalue())}; A = np.concatenate([r[0] for r in R.values()])
    for k, r in R.items():
        r[1] = r[1] / np.maximum(np.linalg.norm(r[1], axis=1, keepdims=True), 1e-9)
        meshes.append({'name': k, 'primitives': [{'attributes': {'POSITION': acc(r[0].astype('<f4'), 'VEC3'), 'NORMAL': acc(r[1].astype('<f4'), 'VEC3'), 'TEXCOORD_0': acc(r[2].astype('<f4'), 'VEC2')}, 'indices': acc(r[3].ravel().astype('<u2'), 'SCALAR', 5123), 'material': 0}]}); nodes.append({'name': k, 'mesh': len(meshes) - 1})
        print('  %-11s' % k, r[0].min(0).round(4), r[0].max(0).round(4), len(r[3]))
    print(gun, 'min', A.min(0).round(4), 'max', A.max(0).round(4))
    j = {'asset': {'version': '2.0', 'generator': 'build_guns_39.py', 'extras': extras}, 'scene': 0, 'scenes': [{'nodes': list(range(len(nodes)))}], 'nodes': nodes, 'meshes': meshes, 'materials': [{'name': gun, 'pbrMetallicRoughness': {'baseColorTexture': {'index': 0}, 'metallicFactor': 0.0, 'roughnessFactor': 0.7}}], 'textures': [{'sampler': 0, 'source': 0}], 'images': [img], 'samplers': [{'magFilter': 9728, 'minFilter': 9987}], 'accessors': accs, 'bufferViews': views, 'buffers': [{'byteLength': 0}]}
    while len(blob) % 4: blob.append(0)
    j['buffers'][0]['byteLength'] = len(blob); t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4); os.makedirs(os.path.join(O, gun), exist_ok=True)
    open(os.path.join(O, gun, gun + '.glb'), 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(blob)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(blob), b'BIN\0') + bytes(blob))

# ---- the AK: five lumps that cut across its parts; put together, then taken apart by connected pieces
g = G(os.path.join(S, 'src_ak.glb')); P, N, U, T = join([geo(g, m, np.eye(4)) for n, m, W in g.nodes()])
w = np.unique(np.round(P, 4), axis=0, return_inverse=True)[1].ravel(); t = w[T]; lab = connected_components(coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), (w.max() + 1,) * 2), False)[1][t[:, 0]]
L = {}
for l in np.unique(lab):
    tri = T[lab == l]; q = P[tri].reshape(-1, 3); lo, hi = q.min(0), q.max(0)
    part = 'Magazine' if hi[2] < -0.05 and lo[1] < -0.3 else 'Bolt' if hi[0] > 0.45 else 'Trigger' if lo[2] > 0.36 and hi[2] < 0.72 and lo[1] < -0.2 and hi[0] < 0.06 else 'Stock' if lo[2] > 1.45 and hi[1] < 0.4 and hi[2] > 2.5 else 'Body'
    L.setdefault(part, []).append((P, N, U, tri))
R = {k: join(v) for k, v in L.items()}; Q = R['Body'][0]; f = Q[Q[:, 2] < Q[:, 2].min() + 0.02]; mz = np.array([(f[:, 0].min() + f[:, 0].max()) / 2, (f[:, 1].min() + f[:, 1].max()) / 2, Q[:, 2].min()]); A = np.concatenate([r[0] for r in R.values()]); s = 0.88 / np.ptp(A[:, 2])
print('ak scale', s, 'muzzle', mz.round(3), 'front mm', (np.ptp(f, 0) * s * 1000).round(1), {k: len(r[3]) for k, r in R.items()})
for r in R.values(): r[0] = (r[0] - mz) * s
smaller(R, {'Body': 11500, 'Magazine': 2600, 'Bolt': 600, 'Stock': 1700, 'Trigger': 260}); im = pic(g, 0); a_ = np.asarray(im).astype('f8'); grey = np.clip(1 - (a_[..., 0] - a_[..., 2]) / 26.0, 0, 1)[..., None]; im = Image.fromarray((a_ * (1 - grey) + (a_ ** 1.12 * 0.32 * [0.95, 0.98, 1.06]) * grey).clip(0, 255).astype('u1'))      # blued steel, not bare
write('ak47', R, im, g.j['asset'].get('extras', {}))

# ---- the magnum: put together as it is held, without the hands and the loader
g = G(os.path.join(S, 'src_rev.glb')); L = {}; SW = {'steel': (62, 65, 72), 'dark': (38, 40, 45), 'wood': (104, 60, 34), 'brass': (176, 130, 62), 'black': (20, 20, 22), 'bright': (112, 115, 121), 'lead': (120, 96, 78), 'front': (196, 60, 30)}
sheet = Image.new('RGB', (256, 256)); at = {}
for i, (k, c) in enumerate(SW.items()): sheet.paste(c, (i % 4 * 64, i // 4 * 64, i % 4 * 64 + 64, i // 4 * 64 + 64)); at[k] = ((i % 4 * 64 + 32) / 256, (i // 4 * 64 + 32) / 256)
WHO = {9: ('Body', 'dark'), 11: ('Body', 'steel'), 13: ('Body', 'steel'), 15: ('Body', 'steel'), 17: ('Body', 'steel'), 19: ('Body', 'steel'), 21: ('Body', 'steel'), 23: ('Body', 'steel'), 25: ('Grip_wood', 'wood'), 27: ('Grip_wood', 'wood'), 29: ('Body', 'dark'), 31: ('Body', 'dark'), 34: ('Hammer', 'bright'),
       37: ('Cylinder_crane', 'steel'), 40: ('Cylinder_crane', 'steel'), 43: ('Cylinder_crane', 'bright'), 46: ('Cylinder', 'steel'), 60: ('Cylinder', 'bright')}
for i in (48, 50, 52, 54, 56, 58): WHO[i] = ('Cylinder', 'black')
for i in (63, 65, 67, 69, 71, 73): WHO[i] = ('Magazine_rounds', 'brass')
turn = np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], 'f8')
for n, m, W in g.nodes():
    i = int(n.split('_')[1])
    if i not in WHO: continue
    M = np.eye(4); M[:3, :3] = turn; P, N, U, T = geo(g, m, M @ W); part, col = WHO[i]
    if i == 19:      # one piece in the file: the frame of the grip is orange too
        pass
    U = np.tile(at[col], (len(P), 1))
    if part == 'Magazine_rounds': U[P[:, 2] < P[:, 2].min() + 0.12] = at['lead']
    L.setdefault(part, []).append((P, N, U, T))
# the trigger: a thin curved blade in the guard
c = np.array([0, 0.700, 0.055]); pts = [(0.10, 0.0), (0.05, -0.008), (0.0, -0.004), (-0.045, 0.014), (-0.075, 0.036)]; V, Tt = [], []
for y, z in pts:
    for x, dz in ((-0.013, -0.013), (0.013, -0.013), (0.013, 0.013), (-0.013, 0.013)): V.append(c + [x, y, z + dz])
for a in range(len(pts) - 1):
    for k in range(4): p, q = a * 4 + k, a * 4 + (k + 1) % 4; Tt += [[p, q, q + 4], [p, q + 4, p + 4]]
e = (len(pts) - 1) * 4; Tt += [[0, 2, 1], [0, 3, 2], [e, e + 1, e + 2], [e, e + 2, e + 3]]; V = np.array(V); Tt = np.array(Tt); V = V[Tt].reshape(-1, 3); fn = np.cross(V[1::3] - V[::3], V[2::3] - V[::3]); mid = V.reshape(-1, 3, 3).mean(1)
flip = np.einsum('ij,ij->i', fn, mid - np.array([0, 0.70, 0.06]) * [1, 1, 1]) < 0; Tt = np.arange(len(V)).reshape(-1, 3); Tt[flip] = Tt[flip][:, ::-1]; fn[flip] *= -1
L['Trigger'] = [(V, np.repeat(fn, 3, 0), np.tile(at['bright'], (len(V), 1)), Tt)]
R = {k: join(v) for k, v in L.items()}; A = np.concatenate([r[0] for r in R.values()]); s = 0.30 / np.ptp(A[:, 2]); b = R['Body'][0]; f = b[(b[:, 2] < b[:, 2].min() + 0.03) & (b[:, 1] < 1.15) & (b[:, 1] > 1.0)]; mz = np.array([0, 1.084, A[:, 2].min()])
cy = R['Cylinder'][0]; cr = R['Cylinder_crane'][0]; hm = R['Hammer'][0]
for k, q in (('cylinder', cy), ('crane', cr), ('hammer', hm), ('trigger', R['Trigger'][0])): print(' ', k, ((q.min(0) - mz) * s).round(4), ((q.max(0) - mz) * s).round(4))
for r in R.values(): r[0] = (r[0] - mz) * s
write('magnum', R, sheet, g.j['asset'].get('extras', {}))
