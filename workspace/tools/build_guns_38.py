#!/usr/bin/env python3
"""0.38.0: five more guns out of CC-BY-4.0 models: build_guns_38.py <retarget folder> <out folder> <meshoptimizer folder>
crossbow ("crossbow animated"), hunting_rifle ("sniper animated"), heavy_mg ("LMG animated"), typewriter ("smg animated"), all by DJMaesen;
navy_revolver ("1851 Colt Navy Revolver", Steven Jurriaans). Named parts, metres, barrel along -Z, muzzle centre at the origin.
The crossbow's bow and string are made in five steps from let go to drawn (Bow_0 .. Bow_4), read out of its own animation."""
import io, os, sys, subprocess, tempfile; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
from anim_pose import *
from PIL import Image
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
    j = {'asset': {'version': '2.0', 'generator': 'build_guns_38.py', 'extras': extras}, 'scene': 0, 'scenes': [{'nodes': list(range(len(nodes)))}], 'nodes': nodes, 'meshes': meshes, 'materials': [{'name': gun, 'pbrMetallicRoughness': {'baseColorTexture': {'index': 0}, 'metallicFactor': 0.0, 'roughnessFactor': 0.7}}], 'textures': [{'sampler': 0, 'source': 0}], 'images': [img], 'samplers': [{'magFilter': 9728, 'minFilter': 9987}], 'accessors': accs, 'bufferViews': views, 'buffers': [{'byteLength': 0}]}
    while len(blob) % 4: blob.append(0)
    j['buffers'][0]['byteLength'] = len(blob); t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4); os.makedirs(os.path.join(O, gun), exist_ok=True)
    open(os.path.join(O, gun, gun + '.glb'), 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(blob)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(blob), b'BIN\0') + bytes(blob))

# ---- DJMaesen's: static parts of the animated guns, as they are in the first frame. real / long side = the kit's scale
DJ = {
 'hunting_rifle': ('src_sniper.glb', 1.14, {'base': 'Body', 'trigger': 'Trigger', 'bolt': 'Bolt', 'mag': 'Magazine', 'bullet': 'Magazine'}),
 'heavy_mg': ('src_lmg.glb', 1.13, dict({'base': 'Body', 'trigger': 'Trigger', 'bolt': 'Body', 'loader': 'Body', 'ejector': 'Body', 'mag': 'Magazine', 'lid': 'Magazine', 'lid_2': 'Cover'}, **{'bullet%d' % i: 'Magazine' for i in range(10)})),
 'typewriter': ('smg_src.glb', 0.78, {'base': 'Body', 'trigger': 'Trigger', 'bolt': 'Bolt', 'mag': 'Magazine', 'bullet': 'Magazine'}),
}
def place(gun, R, real, deep=0.004):      # muzzle at the origin, metres; the sources have the barrel along +z and y up
    for r in R.values(): r[0] = r[0] * [-1, 1, -1]; r[1] = r[1] * [-1, 1, -1]
    Q = R['Body'][0]; A = np.concatenate([r[0] for k, r in R.items() if k != 'Magazine_bolt']); s = real / np.ptp(A[:, 2]); f = Q[Q[:, 2] < Q[:, 2].min() + deep / s]; mz = np.array([(f[:, 0].min() + f[:, 0].max()) / 2, (f[:, 1].min() + f[:, 1].max()) / 2, Q[:, 2].min()])
    print(gun, 'kit scale %.7f' % s, 'muzzle in the source', (mz * [-1, 1, -1]).round(3), 'front box mm', (np.ptp(f, 0) * s * 1000).round(1))
    for r in R.values(): r[0] = (r[0] - mz) * s
    return s, mz
for gun, (src, real, names) in DJ.items():
    g = G(os.path.join(S, src)); a = An(g); L = {}
    for n, m, W in g.nodes():
        k = n.rsplit('_', 2)[0]
        if k in names: L.setdefault(names[k], []).append(geo(g, m, a.glob(a.named(n), 0.0)))
    R = {k: join(v) for k, v in L.items()}; s, mz = place(gun, R, real)
    for n in ('lid_2', 'bolt'):
        try: print('   ', n, 'pivot', ((a.glob(a.named(n), 0.0)[:3, 3] * [-1, 1, -1] - mz) * s).round(4))
        except StopIteration: pass
    im = pic(g, g.j['materials'][1]['pbrMetallicRoughness']['baseColorTexture']['index']); im.thumbnail((2048, 2048)); write(gun, R, im, g.j['asset'].get('extras', {}))

# ---- the crossbow: bow and string follow bones
g = G(os.path.join(S, 'src_xbow.glb')); a = An(g); R = {}; L = {}; root = a.named('crossbow'); at = lambda i, t: np.linalg.inv(a.glob(root, t)) @ a.glob(i, t)      # seen from the crossbow, which the hands swing about
for n, m, W in g.nodes():
    if n in ('Object_61', 'Object_63'):
        x = next(q for q in g.j['nodes'] if q.get('name') == n); sk = g.j['skins'][x['skin']]; J = g.acc(g.j['meshes'][m]['primitives'][0]['attributes']['JOINTS_0']).astype(int); w = g.acc(g.j['meshes'][m]['primitives'][0]['attributes']['WEIGHTS_0']).astype(float); IB = g.acc(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
        P, N, U, T = geo(g, m, np.eye(4)); names = [g.j['nodes'][i]['name'] for i in sk['joints']]; lead = np.array(names)[J[np.arange(len(J)), w.argmax(1)]]; bow = np.array([b[0] in 'LR' for b in lead])
        for step, t in list(enumerate((0.6, 0.95, 1.03, 1.09, 3.0))) + [(9, 3.0)]:
            B = np.stack([at(i, t) @ IB[k] for k, i in enumerate(sk['joints'])]); M = np.einsum('vk,vkab->vab', w, B[J]); q = np.einsum('vab,vb->va', M[:, :3, :3], P) + M[:, :3, 3]; nn = np.einsum('vab,vb->va', M[:, :3, :3], N)
            tri = bow[T].any(1) if step != 9 else ~bow[T].any(1)
            if tri.any(): L.setdefault('Body' if step == 9 else 'Bow_%d' % step, []).append((q, nn, U, T[tri]))
for n, part in (('trigger', 'Trigger'), ('loader', 'Lever'), ('stick', 'Magazine_bolt'), ('puller', None)):
    m = next(q for x, q, _ in g.nodes() if x == n + '_crossbow_0'); i = a.named(n + '_crossbow_0')
    if part: L.setdefault(part, []).append(geo(g, m, at(i, 3.0)))
    else:
        for step, t in enumerate((0.6, 0.95, 1.03, 1.09, 3.0)): L['Bow_%d' % step].append(geo(g, m, at(i, t)))
R = {k: join(v) for k, v in L.items()}; Q = R['Body'][0]; print('crossbow body', Q.min(0).round(2), Q.max(0).round(2)); s, mz = place('crossbow', R, 0.80); print('    lever pivot', ((at(a.named('loader'), 3.0)[:3, 3] * [-1, 1, -1] - mz) * s).round(4))
up = R['Magazine_bolt'][0]; c = np.array([0, (up[:, 1].min() + up[:, 1].max()) / 2, 0]); print('   the bolt lies', c.round(4))
for r in R.values(): r[0] = r[0] - c      # it leaves along the bolt's own line
im = pic(g, g.j['materials'][1]['pbrMetallicRoughness']['baseColorTexture']['index']); im.thumbnail((2048, 2048)); write('crossbow_steps', {k: r for k, r in R.items() if k[:4] == 'Bow_' and k != 'Bow_4'}, im, {}); write('crossbow', {k: r for k, r in R.items() if k[:4] != 'Bow_' or k == 'Bow_4'}, im, g.j['asset'].get('extras', {}))      # painted without the steps: they would throw shade on each other

# ---- the revolver: the put-together one of the two in the file, without what nobody sees; three pictures side by side
g = G(os.path.join(S, 'src_colt.glb')); L = {}; HIDE = ('Bolt_', 'BoltScrew', 'Hand_', 'HandSpring', 'LLLatch', 'MainSpring_', 'Trigger_Bolt', 'WedgePin', 'BallShot', 'Roller', 'Arbor', 'MinorLoading')
SET = {0: (0, 0), 1: (0.5, 0), 2: (0, 0.5)}; sheet = Image.new('RGB', (2048, 2048), (90, 60, 40))
for k, (u, v) in SET.items(): im = pic(g, g.j['materials'][k]['pbrMetallicRoughness']['baseColorTexture']['index']).resize((1024, 1024), Image.LANCZOS); sheet.paste(im, (int(u * 2048), int(v * 2048)))
for n, m, W in g.nodes():
    if '_LP_Mat' not in n or n.startswith(HIDE): continue
    k = g.j['meshes'][m]['primitives'][0]['material']; P, N, U, T = geo(g, m, W); assert U.min() > -0.01 and U.max() < 1.01, (n, U.min(0), U.max(0)); U = U.clip(0.001, 0.999) * 0.5 + SET[k]
    part = 'Magazine_cylinder' if n.startswith(('Cylinder', 'Nipple', 'Cap')) else 'Hammer' if n.startswith('Hammer_') else 'Trigger' if n.startswith('Trigger_') else 'Body'
    rot = lambda q: np.stack([q[:, 2] * -1, q[:, 1], q[:, 0]], 1)      # the barrel lies along -x there
    L.setdefault(part, []).append((rot(P), rot(N), U, T))
R = {k: join(v) for k, v in L.items()}; A = R['Body'][0]; f = A[A[:, 2] < A[:, 2].min() + 4]; mz = np.array([(f[:, 0].min() + f[:, 0].max()) / 2, 0, A[:, 2].min()]); hi = f[:, 1].max(); s = 0.31 / np.ptp(A[:, 2]); wide = np.ptp(f[:, 0]); mz[1] = hi - wide / 2
cy = R['Magazine_cylinder'][0]; axis = (cy.min(0) + cy.max(0)) / 2; hs = next((geo(g, m, W)[0] for n, m, W in g.nodes() if n.startswith('HammerScrew_LP_'))); hs = np.stack([-hs[:, 2], hs[:, 1], hs[:, 0]], 1)
print('revolver scale', s, 'cylinder axis', ((axis - mz) * s).round(4), 'hammer pivot', ((hs.min(0) + hs.max(0)) / 2 * s - mz * s).round(4), 'triangles', {k: len(r[3]) for k, r in R.items()})
for r in R.values(): r[0] = (r[0] - mz) * s
smaller(R, {'Body': 9000, 'Magazine_cylinder': 4200, 'Hammer': 700}); write('navy_revolver', R, sheet, g.j['asset'].get('extras', {}))
