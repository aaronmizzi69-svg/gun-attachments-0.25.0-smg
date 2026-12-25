#!/usr/bin/env python3
"""0.31.0: the Desert Eagle again from its full model ("Desert Eagle Gun" by attix84work, CC-BY-4.0).
Usage: build_deagle.py desert_eagle_gun.glb old_deagle.glb out.glb <meshoptimizer folder> <work folder>
The model's own separate pieces become the Slide, Hammer, Barrel, frame, grip and magazine; each is made simpler with its
normals and texture places kept; its textures come along, small, with the materials' colours in them (the game's shader
takes nothing but a texture). Magazine_body is the one built in 0.28.0, from the old file."""
import io, os, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
src, old, dst, mo, work = sys.argv[1:6]; g = G(src); old = G(old); k = 0.273 / 364.262
P, N, U, T, M, o = [], [], [], [], [], 0
for name, mi, W in g.nodes():
    for p in g.j['meshes'][mi]['primitives']:
        a = p['attributes']; q = g.acc(a['POSITION']) @ W[:3, :3].T + W[:3, 3]; n = g.acc(a['NORMAL']) @ np.linalg.inv(W[:3, :3])
        P.append(q); N.append(n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)); U.append(g.acc(a['TEXCOORD_0'])); T.append(g.acc(p['indices']).astype(int).reshape(-1, 3) + o); M += [p['material']] * len(q); o += len(q)
P, N, U, T, M = np.concatenate(P), np.concatenate(N), np.concatenate(U).astype('f8'), np.concatenate(T), np.array(M)
P = np.stack([-P[:, 0] * k, P[:, 1] * k - 0.0602, (182.23 - P[:, 2]) * k - 0.0017], 1); N = N * [-1, 1, -1]     # barrel along -z, metres, the muzzle at 0
# places on the textures: all inside 0..1, so it does not matter whether the game's shader repeats a texture
LO, SIZE = np.array([-0.5, -0.5]), np.array([2.4, 2.0])
U[M == 4] = 0.5; U[M == 5] = 0.5; U[M == 1] = 0.5
rep = np.isin(M, (0, 6)); U[rep] = (U[rep] - LO) / SIZE; m2 = M == 2; U[m2, 1] = (U[m2, 1] + 0.2) / 1.3
assert U.min() > -0.01 and U.max() < 1.01, (U.min(0), U.max(0))
U = U.clip(0, 1)
w = np.unique(np.round(P, 5), axis=0, return_inverse=True)[1].ravel(); W = w[T]
T = T[(W[:, 0] != W[:, 1]) & (W[:, 1] != W[:, 2]) & (W[:, 2] != W[:, 0])]; W = w[T]
L = connected_components(coo_matrix((np.ones(len(W) * 2), (np.r_[W[:, 0], W[:, 1]], np.r_[W[:, 1], W[:, 2]])), (w.max() + 1,) * 2), False)[1][W[:, 0]]
PART = np.empty(len(T), object)
for i in set(L):
    m = L == i; q = P[T[m]].reshape(-1, 3); lo, hi = q.min(0), q.max(0); mat = set(M[T[m]].ravel())
    if mat == {4}: s = 'Magazine_base'
    elif mat == {3}: s = 'Grip_plastic'
    elif lo[2] < 0 and hi[1] > 0.01: s = 'Barrel'
    elif lo[2] > 0.228 and hi[2] > 0.2565: s = 'Hammer'
    elif (lo[2] < 0.03 and hi[1] > 0.02) or (lo[1] > -0.0101 and hi[1] < 0.0065 and lo[2] > 0.19 and max(abs(lo[0]), abs(hi[0])) > 0.015): s = 'Slide'
    else: s = 'Frame'
    PART[m] = s
SHARE = {'Barrel': (4600, 3e-4), 'Slide': (5600, 3e-4), 'Frame': (5200, 3e-4), 'Grip_plastic': (1100, 3e-4), 'Hammer': (500, 3e-4), 'Magazine_base': (200, 3e-4)}
os.makedirs(work, exist_ok=True); [os.remove(os.path.join(work, f)) for f in os.listdir(work) if f.startswith('part_')]; KEEP = {}
for s, (tgt, err) in SHARE.items():
    t = T[PART == s]; key = np.concatenate([w[:, None], np.round(N * 200), np.round(U * 2000), M[:, None]], 1)[t.ravel()]
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); v = t.ravel()[first]; pos = P[v].copy()
    _, f2, i2 = np.unique(w[v], return_index=True, return_inverse=True); pos = pos[f2][i2.ravel()]      # the same place = exactly the same numbers
    KEEP[s] = [pos, N[v], U[v], M[v]]; f = os.path.join(work, 'part_' + s)
    inv.astype('<u4').tofile(f + '.idx'); pos.astype('<f4').tofile(f + '.pos'); np.concatenate([N[v], U[v]], 1).astype('<f4').tofile(f + '.att')
    json.dump({'target': tgt, 'error': err, 'n': 0.0006, 'uv': 0.0005}, open(f + '.json', 'w'))
subprocess.run(['node', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'simplify.mjs'), mo, work], check=True)
# ---- textures, colours in
lin = lambda c: np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4); srgb = lambda c: np.where(c <= 0.0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - 0.055)
def pic(i): v = g.j['bufferViews'][g.j['images'][i]['bufferView']]; return np.asarray(Image.open(io.BytesIO(g.B[v.get('byteOffset', 0):][:v['byteLength']])).convert('RGB')).astype('f8') / 255
def spread(im, lo, size, px):     # the picture as it lies over lo..lo+size, repeated
    h, x = im.shape[:2]; n = 3 if px < 1024 else 1; r = (np.arange(px * n) + 0.5) / (px * n); a = ((lo[0] + r * size[0]) % 1 * x).astype(int); b = ((lo[1] + r * size[1]) % 1 * h).astype(int)
    return im[np.ix_(b, a)].reshape(px, n, px, n, 3).mean((1, 3))
grime = pic(0)[:, :, 1:2]; grime = grime - grime.mean()
black = lambda base: (base * (1 + 0.9 * grime)).repeat(3, 2)
IMG = {'steel': spread(srgb(lin(pic(1)) * 0.44), (0, -0.2), (1, 1.3), 1024), 'cast': spread(pic(2) * 0.86, LO, SIZE, 256), 'black': spread(black(0.17), LO, SIZE, 256), 'grip': spread(black(0.105), (0, 0), (1, 1), 256),
    'dark': np.full((4, 4, 3), 0.045), 'red': np.tile([0.70, 0.08, 0.06], (4, 4, 1))}
MAT = {0: 'black', 1: 'red', 2: 'steel', 3: 'grip', 4: 'black', 5: 'dark', 6: 'cast'}
# ---- written
blob = bytearray(); views, accs, imgs, texs, mats, meshes, nodes = [], [], [], [], [], [], []
def view(d, target=None):
    while len(blob) % 4: blob.append(0)
    views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(d), **({'target': target} if target else {})}); blob.extend(d); return len(views) - 1
def material(n, png):
    imgs.append({'mimeType': 'image/png', 'name': n, 'bufferView': view(png)}); texs.append({'sampler': 0, 'source': len(imgs) - 1}); mats.append({'name': n, 'pbrMetallicRoughness': {'baseColorTexture': {'index': len(texs) - 1}, 'metallicFactor': 0.0, 'roughnessFactor': 0.7}}); return len(mats) - 1
ID = {}
for n, im in IMG.items():
    q = io.BytesIO(); Image.fromarray((im.clip(0, 1) * 255 + 0.5).astype('u1')).quantize(64 if n == 'steel' else 16, dither=0).save(q, 'PNG', optimize=True); ID[n] = material('deagle_' + n, q.getvalue())
def acc(d, ty, comp=5126):
    a = {'bufferView': view(d.tobytes(), 34963 if comp == 5123 else 34962), 'componentType': comp, 'count': len(d), 'type': ty}
    if ty == 'VEC3': a['min'], a['max'] = [float(x) for x in d.min(0)], [float(x) for x in d.max(0)]
    accs.append(a); return len(accs) - 1
def prim(p, n, u, i, m):
    v, inv = np.unique(i, return_inverse=True); n = n[v] / np.maximum(np.linalg.norm(n[v], axis=1, keepdims=True), 1e-9); assert len(v) < 65536
    return {'attributes': {'POSITION': acc(p[v].astype('<f4'), 'VEC3'), 'NORMAL': acc(n.astype('<f4'), 'VEC3'), 'TEXCOORD_0': acc(u[v].astype('<f4'), 'VEC2')}, 'indices': acc(inv.ravel().astype('<u2'), 'SCALAR', 5123), 'material': m}
def shade(p, i, deg=38):     # new normals: a face shares its shading only with the ones it nearly lies flat with, big faces most
    t = i.reshape(-1, 3); fn = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]).astype('f8'); un = fn / np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-15)
    _, wi = np.unique(p, axis=0, return_inverse=True); at = {}
    for k, v in enumerate(wi.ravel()[t].ravel()): at.setdefault(v, []).append(k // 3)
    out = np.empty((len(t) * 3, 3)); c = np.cos(np.radians(deg))
    for k, v in enumerate(wi.ravel()[t].ravel()):
        q = np.array(at[v]); q = q[un[q] @ un[k // 3] > c]; n = fn[q].sum(0) if len(q) else fn[k // 3]; out[k] = n / max(np.linalg.norm(n), 1e-15)
    return out
def part(name, ps): meshes.append({'name': name, 'primitives': ps}); nodes.append({'name': name, 'mesh': len(meshes) - 1})
for s, (p, n, u, m) in KEEP.items():
    i = np.fromfile(os.path.join(work, 'part_%s.out' % s), '<u4').reshape(-1, 3); by = np.array([ID[MAT[x]] for x in m])[i[:, 0]]
    p = p.astype('<f4'); a_ = np.linalg.norm(np.cross(p[i[:, 1]] - p[i[:, 0]], p[i[:, 2]] - p[i[:, 0]]), axis=1); i, by = i[a_ > 1e-12], by[a_ > 1e-12]; n = shade(p, i); ps = []
    for x in sorted(set(by)):
        c = i[by == x].ravel(); row = np.concatenate([p[c], n[np.repeat(by == x, 3)].round(3), u[c]], 1); row, inv = np.unique(row, axis=0, return_inverse=True); ps.append(prim(row[:, :3], row[:, 3:6], row[:, 6:], inv.ravel(), int(x)))
    if s == 'Slide':      # hollow in the model: the bolt inside it, seen through the hammer's opening and behind the barrel once it is back
        q = []
        for lo, hi in ((np.array([-0.0150, -0.0225, 0.1655]), np.array([0.0150, -0.0120, 0.2283])), (np.array([-0.0135, -0.0262, 0.1655]), np.array([0.0135, 0.0015, 0.2283])), (np.array([-0.0088, 0.0015, 0.1655]), np.array([0.0088, 0.0072, 0.2283]))):
            for ax in range(3):
                for sg in (0, 1):
                    b, c = (ax + 1) % 3, (ax + 2) % 3; v = np.zeros((4, 3)); v[:, ax] = (lo, hi)[sg][ax]; v[:, b] = [lo[b], hi[b], hi[b], lo[b]]; v[:, c] = [lo[c], lo[c], hi[c], hi[c]]; v = v if sg else v[::-1]
                    nn = np.zeros((4, 3)); nn[:, ax] = 1 if sg else -1; q.append((np.concatenate([v, nn, 0.4 + (v[:, [b, c]] - lo[[b, c]]) * 6], 1))[[0, 1, 2, 0, 2, 3]])
        q = np.concatenate(q); ps.append(prim(q[:, :3], q[:, 3:6], q[:, 6:], np.arange(len(q)), ID['black']))
    part(s, ps)
for name, mi, W_ in old.nodes():
    if name != 'Magazine_body': continue
    p = old.j['meshes'][mi]['primitives'][0]; a = p['attributes']; im = old.j['images'][old.j['textures'][old.j['materials'][p['material']]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]; v = old.j['bufferViews'][im['bufferView']]
    pal = material('moving_parts', old.B[v.get('byteOffset', 0):][:v['byteLength']]); part(name, [prim(old.acc(a['POSITION']), old.acc(a['NORMAL']), old.acc(a['TEXCOORD_0']), old.acc(p['indices']).ravel().astype(int), pal)])
j = {'asset': {'version': '2.0', 'generator': 'build_deagle.py', 'extras': {**g.j['asset']['extras'], 'note': 'made simpler, textures made smaller, moving parts named'}}, 'scene': 0, 'scenes': [{'nodes': list(range(len(nodes)))}], 'nodes': nodes, 'meshes': meshes, 'materials': mats, 'textures': texs, 'images': imgs,
    'samplers': [{'magFilter': 9728, 'minFilter': 9987}], 'accessors': accs, 'bufferViews': views, 'buffers': [{'byteLength': len(blob)}]}
while len(blob) % 4: blob.append(0)
j['buffers'][0]['byteLength'] = len(blob); t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
open(dst, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(blob)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(blob), b'BIN\0') + bytes(blob))
print(dst, 28 + len(t) + len(blob), 'bytes', sum(accs[p['indices']]['count'] // 3 for m in meshes for p in m['primitives']), 'triangles')
