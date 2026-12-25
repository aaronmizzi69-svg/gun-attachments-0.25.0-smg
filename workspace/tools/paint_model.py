#!/usr/bin/env python3
"""0.32.0: paints a model the way HOOD's own guns are painted. Usage: paint_model.py in.glb out.glb <name in RULES>
Shapes, part names and places stay exactly as they are. Everything opaque gets one new painted texture: the part's own colour
(and pattern, where it has one), the light and the dark of its real shape (rays), worn edges, grime, grain, few colours.
See-through and glowing parts are left alone. Every surface gets smooth-or-sharp normals (most had none and drew flat)."""
import io, sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
from PIL import Image, ImageFilter
from scipy.spatial import cKDTree
import xatlas, trimesh
from trimesh.ray.ray_pyembree import RayMeshIntersector
# long: real length in metres of the longest side (None = the file is in metres). keep: leave its texture layout (already detailed)
# plain: its own texture is scrambled, use only its colour. px: texture size
RULES = {
 'compensator': dict(long=0.075, plain=1, tone=(70, 71, 76)), 'flash_hider': dict(long=0.055, plain=1, tone=(58, 58, 62)), 'muzzle_brake': dict(plain=1, tone=(66, 68, 74)), 'muzzle_brake_so': dict(inv=1, plain=1, tone=(66, 68, 74)),
 'silencer': dict(long=0.17, tone=(56, 54, 53), plain=1), 'silencer_so': dict(inv=1, tone=(56, 54, 53), plain=1), 'bottle_suppressor': dict(long=0.2), 'muzzle_booster': dict(long=0.09), 'shotgun_choke': dict(long=0.069), 'shotgun_choke_so': dict(inv=1),
 'angled_grip': dict(long=0.115, plain=1, tone=(48, 48, 50), ribs=('z', 0.0052)), 'hand_stop': dict(long=0.07), 'skeleton_grip': dict(long=0.1, plain=1, tone=(74, 75, 80)), 'vertical_grip': dict(inv=2, plain=1, tone=(48, 48, 50)),
 'mag_drum': dict(drum=1), 'mag_twin_drum': {}, 'mag_extended_rifle': dict(mag=1), 'mag_fast_rifle': dict(mag=1), 'mag_homemade_rifle': dict(mag=1), 'mag_jungle_rifle': dict(mag=1),
 'heavy_stock': dict(panel=1), 'precision_stock': dict(panel=1),
 'lmg': dict(px=2048, own=1, lift=1.75, v35=1), 'machine_pistol': dict(px=1536, own=1, lift=2.1, v35=1), 'sawn_off': dict(own=1, px=1536, wood=1, v35=1), 'ga_smg': dict(own=1, px=2048, smg=1, lift=1.5, v35=1), 'deagle': dict(own=1, px=2048, light=1, v35=1), 'homemade_pistol': dict(px=1024, v35=1),
 'reflex': dict(px=768), 'red_dot': dict(px=1024), 'holographic': dict(px=1024), 'acog': dict(px=1024), 'sniper_scope': dict(px=1024), 'homemade_scope': dict(px=1024), 'riser': dict(px=256),
 'flashlight': dict(px=768), 'light_laser': dict(px=768), 'bipod': dict(px=768), 'stubby_grip': dict(px=512), 'homemade_grip': dict(px=768), 'micro_dot': dict(px=768), 'prism_sight': dict(px=1024), 'marksman_scope': dict(px=1024),
 'battle_rifle': dict(keep=1, px=1536, v35=1), 'hunting_rifle': dict(keep=1, px=1536, v35=1), 'heavy_mg': dict(keep=1, px=1536, v35=1), 'typewriter': dict(keep=1, px=1536, v35=1), 'crossbow': dict(keep=1, px=1536, v35=1), 'navy_revolver': dict(keep=1, px=1536, v35=1), 'duty_pistol': dict(keep=1, px=1024, v35=1, lift=1.5), 'pump_shotgun': dict(keep=1, px=1536, v35=1),
 'ak47': dict(keep=1, px=2048, v35=1), 'magnum': dict(px=1536, own=1, v35=1),
 'ar15': dict(long=0.9, keep=1, px=1536, v35=1), 'sniper_rifle': dict(long=1.3, keep=1, px=1536, v35=1), 'ammo_box_m60': {}, 'ammo_338': dict(own=1, light=1, px=256), 'ammo_556': dict(near=1, own=1, light=1, px=256)}
src, dst, name = sys.argv[1:4]; R = RULES.get(name, {}); g = G(src); j = g.j; PX = R.get('px', 512); rng = np.random.default_rng(7)
def image(i):
    x = j['images'][j['textures'][i]['source']]; v = j['bufferViews'][x['bufferView']]; return Image.open(io.BytesIO(g.B[v.get('byteOffset', 0):][:v['byteLength']]))
mats = j.get('materials', []); W_ = {}
for n, mi, W in g.nodes(): assert mi not in W_, 'a mesh used twice'; W_[mi] = (n, W)
def skip(m):
    nm = m.get('name', '').lower(); return m.get('alphaMode') == 'BLEND' or nm in ('lens', 'lens2', 'lens3', 'screen', 'sightglass') or 'glass' in nm or 'clear' in nm or max(m.get('emissiveFactor', [0])) > 0
# ---- every surface as loose triangles, in the file's own units; world places for measuring
P, U, F, M, OWN = [], [], [], [], []; prims = []; keepers = []
for mi, (n, W) in W_.items():
    for pi, p in enumerate(j['meshes'][mi]['primitives']):
        a = p['attributes']; q = g.acc(a['POSITION']).astype('f8'); t = (g.acc(p['indices']).ravel() if 'indices' in p else np.arange(len(q))).astype(int).reshape(-1, 3)
        uv = g.acc(a['TEXCOORD_0']).astype('f8') if 'TEXCOORD_0' in a else np.zeros((len(q), 2)); acc_ = j['accessors'][a['TEXCOORD_0']] if 'TEXCOORD_0' in a else {}
        if acc_.get('normalized'): uv /= {5121: 255, 5123: 65535}[acc_['componentType']]
        wq = q @ W[:3, :3].T + W[:3, 3]; m = p.get('material', -1); d = dict(mi=mi, pi=pi, node=n, W=W, m=m, mat=mats[m] if m >= 0 else {}, q=q[t], w=wq[t], uv=uv[t])
        if np.linalg.det(W[:3, :3]) < 0: d['flip'] = True
        if R.get('inv'):      # its faces look inwards in the file
            fl = np.ones(len(t), bool)
            if R['inv'] == 2:      # only some of them: piece by piece
                from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
                wi = np.unique(np.round(d['w'].reshape(-1, 3), 5), axis=0, return_inverse=True)[1].reshape(-1, 3); lab = connected_components(coo_matrix((np.ones(len(wi) * 2), (np.r_[wi[:, 0], wi[:, 1]], np.r_[wi[:, 1], wi[:, 2]])), (wi.max() + 1,) * 2), False)[1][wi[:, 0]]
                for l in set(lab): x = d['w'][lab == l]; c_ = x.mean((0, 1)); fl[lab == l] = np.einsum('ij,ij->i', x[:, 0] - c_, np.cross(x[:, 1] - c_, x[:, 2] - c_)).sum() < 0
                x = d['w']; c_ = x.mean(1); o_ = np.cross(x[:, 1] - x[:, 0], x[:, 2] - x[:, 0]); band = (c_[:, 1] < -0.026) & (c_[:, 1] > -0.034) & (np.abs(o_[:, 1]) < 0.9 * np.linalg.norm(o_, axis=1)); fl = np.where(band, (o_[:, [0, 2]] * c_[:, [0, 2]]).sum(1) < 0, fl)      # its middle band: face by face
            for k_ in ('q', 'w', 'uv'): d[k_] = np.where(fl[:, None, None], d[k_][:, ::-1], d[k_])
        (keepers if skip(d['mat']) else prims).append(d)
allw = np.concatenate([d['w'] for d in prims]); ext = (allw.reshape(-1, 3).max(0) - allw.reshape(-1, 3).min(0)); MET = (R['long'] / ext.max()) if R.get('long') else 1.0; LO = allw.reshape(-1, 3).min(0) * MET; HI = allw.reshape(-1, 3).max(0) * MET
def normals(w, deg=42):
    fn = np.cross(w[:, 1] - w[:, 0], w[:, 2] - w[:, 0]); L = np.linalg.norm(fn, axis=1, keepdims=True); un = fn / np.maximum(L, 1e-20); ang = np.empty((len(w), 3))
    for k in range(3):
        a, b = w[:, (k + 1) % 3] - w[:, k], w[:, (k + 2) % 3] - w[:, k]; ang[:, k] = np.arccos(np.clip((a * b).sum(1) / np.maximum(np.linalg.norm(a, axis=1) * np.linalg.norm(b, axis=1), 1e-20), -1, 1))
    _, wi = np.unique(np.round(w.reshape(-1, 3) * MET, 5), axis=0, return_inverse=True); wi = wi.ravel(); order = np.argsort(wi, kind='stable'); st = np.r_[0, np.flatnonzero(np.diff(wi[order])) + 1, len(wi)]; out = np.empty((len(wi), 3)); c = np.cos(np.radians(deg)); wt = (ang * np.sqrt(np.maximum(L, 0))).ravel()
    for a, b in zip(st, st[1:]):
        k = order[a:b]; f = k // 3; ok = un[f] @ un[f].T > c; out[k] = (ok * wt[k][None]) @ un[f]
    l = np.linalg.norm(out, axis=1, keepdims=True); bad = l[:, 0] < 1e-12; out = out / np.maximum(l, 1e-20); out[bad] = un[np.flatnonzero(bad) // 3]; return out.reshape(-1, 3, 3)
for d in prims + keepers:      # by node: neighbours of another material shade together too
    d['key'] = d['mi']
for mi in {d['mi'] for d in prims + keepers}:
    ds = [d for d in prims + keepers if d['mi'] == mi]; w = np.concatenate([d['w'] for d in ds])
    if ds[0].get('flip'): w = w[:, ::-1]
    n = normals(w)
    if ds[0].get('flip'): n = n[:, ::-1]
    k = 0
    for d in ds: d['n'] = n[k:k + len(d['w'])]; k += len(d['w'])
# ---- layout
T = np.concatenate([d['w'] for d in prims]) * MET; N = np.concatenate([d['n'] for d in prims]); UV0 = np.concatenate([d['uv'] for d in prims]); WHO = np.concatenate([np.full(len(d['w']), i) for i, d in enumerate(prims)]); nt = len(T)
def rasterize(uv, px):      # every texel: triangle and place in it
    tri = np.full((px, px), -1, int); B = np.zeros((px, px, 3))
    for k, t in enumerate(uv * px):
        lo = np.maximum(np.floor(t.min(0) - 1).astype(int), 0); hi = np.minimum(np.ceil(t.max(0) + 1).astype(int), px); 
        if (hi <= lo).any(): continue
        y, x = np.mgrid[lo[1]:hi[1], lo[0]:hi[0]]; c = np.stack([x + 0.5, y + 0.5], -1); e0, e1 = t[1] - t[0], t[2] - t[0]; det = e0[0] * e1[1] - e0[1] * e1[0]
        if abs(det) < 1e-12: continue
        r = c - t[0]; b1 = (r[..., 0] * e1[1] - r[..., 1] * e1[0]) / det; b2 = (e0[0] * r[..., 1] - e0[1] * r[..., 0]) / det; b = np.stack([1 - b1 - b2, b1, b2], -1); inside = b.min(-1) >= -1e-6
        # the rim: texels a triangle only touches, if nobody owns them
        S = B[lo[1]:hi[1], lo[0]:hi[0]]; I = tri[lo[1]:hi[1], lo[0]:hi[0]]; near = b.clip(0, None); near /= near.sum(-1, keepdims=True); d2 = ((near @ t - c) ** 2).sum(-1); rim = (~inside) & (d2 < 0.6) & (I < 0); w = inside | rim; S[w] = near[w]; I[w] = k
    return tri, B
MATID = [d['m'] for d in prims]; sheets = []
if R.get('keep'):
    for m in sorted(set(MATID)):
        sel = np.isin(WHO, [i for i, x in enumerate(MATID) if x == m]); im = image(mats[m]['pbrMetallicRoughness']['baseColorTexture']['index']); sheets.append((m, sel, UV0 % 1 if (UV0[sel].max() > 1.01 or UV0[sel].min() < -0.01) and False else UV0, max(im.size[0], R.get('px', 0))))
    UV1 = UV0
else:
    # welded for the layout, so charts follow the real surface; split at sharp edges by xatlas itself
    scale = 1.0 / max(ext.max() * MET, 1e-9); _, first, inv = np.unique(np.concatenate([np.round(T.reshape(-1, 3), 6), np.repeat(WHO, 3)[:, None]], 1), axis=0, return_index=True, return_inverse=True); at = xatlas.Atlas()
    at.add_mesh((T.reshape(-1, 3)[first] * scale).astype('f4'), inv.reshape(-1, 3).astype('u4')); co = xatlas.ChartOptions(); co.max_cost = 3.0; co.normal_deviation_weight = 2.5; po = xatlas.PackOptions(); po.resolution = PX; po.padding = 3; po.bilinear = True; po.create_image = False; po.bruteForce = nt < 3000
    at.generate(co, po); vm, ix, uv = at[0]; UV1 = uv[ix].astype('f8'); s_ = max(at.width, at.height); assert at.atlas_count <= 1 or True
    if len(ix) != nt: raise SystemExit('layout lost triangles')
    # one page only: pack again with fewer texels per metre until it fits
    t_ = at.texels_per_unit
    for _ in range(40):
        if at.atlas_count == 1 and max(at.width, at.height) <= PX: break
        t_ *= 0.94; at = xatlas.Atlas(); at.add_mesh((T.reshape(-1, 3)[first] * scale).astype('f4'), inv.reshape(-1, 3).astype('u4')); po.texels_per_unit = t_; at.generate(co, po)
    assert at.atlas_count == 1, at.atlas_count; vm, ix, uv = at[0]; UV1 = uv[ix].astype('f8') * [at.width / PX, at.height / PX]; sheets.append((None, np.ones(nt, bool), UV1, PX))
# ---- shape: rays and edges
ROUND = np.zeros(nt, int)
if name == 'lmg':      # the belt's cartridges: long thin pieces lying across the gun
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    a_ = np.flatnonzero(np.isin(WHO, [i for i, d in enumerate(prims) if d['node'] == 'Magazine'])); q_ = np.unique(np.round(T[a_].reshape(-1, 3), 5), axis=0, return_inverse=True)[1].reshape(-1, 3); lb = connected_components(coo_matrix((np.ones(len(q_) * 2), (np.r_[q_[:, 0], q_[:, 1]], np.r_[q_[:, 1], q_[:, 2]])), (q_.max() + 1,) * 2), False)[1][q_[:, 0]]
    for l in np.unique(lb):
        t_ = T[a_[lb == l]].reshape(-1, 3); e_ = t_.max(0) - t_.min(0); ROUND[a_[lb == l]] = 1 if 0.04 < e_[2] < 0.048 and e_[1] < 0.016 else 2 if 0.010 < e_[2] < 0.0195 and max(e_[0], e_[1]) < 0.0075 else 0
own = R.get('own') or R.get('keep'); hidden = lambda i: any(s in str(prims[i]['node']).lower() for s in ('mag', 'cart', 'shell', 'bullet', 'round', 'bolt', 'inside', 'hammer')) if own else False
mesh = trimesh.Trimesh(T.reshape(-1, 3), np.arange(nt * 3).reshape(-1, 3), process=False); RAY = RayMeshIntersector(mesh); alone = np.array([hidden(i) for i in range(len(prims))])
_, wv = np.unique(np.round(T.reshape(-1, 3), 5), axis=0, return_inverse=True); wv = wv.reshape(-1, 3); fnv = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); fnv /= np.maximum(np.linalg.norm(fnv, axis=1, keepdims=True), 1e-20); E = {}
for k in range(nt):
    for a in range(3):
        u, v = wv[k, a], wv[k, (a + 1) % 3]
        if u != v: E.setdefault((min(u, v), max(u, v)), []).append((k, a))
big = max(ext.max() * MET, 0.03); step = max(big / 500, 0.0003); conv, conc = [], []
for e in E.values():
    if len(e) != 2: continue
    (k, a), (l, _) = e
    if fnv[k] @ fnv[l] > np.cos(np.radians(33)): continue
    p0, p1 = T[k, a], T[k, (a + 1) % 3]; opp = T[l].mean(0) - T[k].mean(0); pts = p0 + np.linspace(0, 1, max(int(np.linalg.norm(p1 - p0) / step), 1) + 1)[:, None] * (p1 - p0); (conv if fnv[k] @ opp < 0 else conc).append(pts)
near = lambda L, p: cKDTree(np.concatenate(L)).query(p, workers=1)[0] if L else np.full(len(p), 9.0)
def noise(p, size, seed, stretch=(1, 1, 1)):     # smooth noise in space, so it runs on over the layout's seams
    q = p / size / np.array(stretch); i = np.floor(q).astype('i8'); f = q - i; f = f * f * (3 - 2 * f); r = 0
    for c in np.ndindex(2, 2, 2):
        k = i + c; h = (k[:, 0] * 73856093 ^ k[:, 1] * 19349663 ^ k[:, 2] * 83492791 ^ seed * 2654435761) & 0xFFFFFFFF; h = (h ^ h >> 15) * 2246822519 & 0xFFFFFFFF; h = (h ^ h >> 13) * 3266489917 & 0xFFFFFFFF; h = h ^ h >> 16
        w = np.prod([f[:, a] if c[a] else 1 - f[:, a] for a in range(3)], 0); r = r + w * (h / 4294967295.0)
    return r
smooth = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def ao(p, n, reach, rays=44 if R.get('v35') else 72):
    out = np.zeros(len(p)); up = np.where(np.abs(n[:, 1:2]) < 0.9, [[0, 1, 0]], [[1, 0, 0]]); t = np.cross(up, n); t /= np.linalg.norm(t, axis=1, keepdims=True); b = np.cross(n, t); eps = big * 2e-4
    for r in range(rays):
        u, v = (r + rng.random(len(p))) / rays, (r * 0.61803399 + rng.random(len(p)) * 0.12) % 1; s = np.sqrt(u); d = t * (s * np.cos(2 * np.pi * v))[:, None] + b * (s * np.sin(2 * np.pi * v))[:, None] + n * np.sqrt(1 - u)[:, None]
        o = p + n * eps; hit = np.full(len(p), np.inf); tri = RAY.intersects_first(o, d); h = tri >= 0
        if h.any():
            tt = T[tri[h]]; nn = fnv[tri[h]]; dn = (nn * d[h]).sum(1); hit[h] = np.abs(((tt[:, 0] - o[h]) * nn).sum(1) / np.where(np.abs(dn) < 1e-9, 1e-9, dn))
        out += np.clip(hit / reach, 0, 1) ** 0.6
    return out / rays
SOFT = {'rubber', 'pad', 'poly', 'plate', 'plastic', 'tape', 'cloth', 'strap', 'velcro', 'wood', 'cap', 'grip', 'rag', 'hull', 'wire', 'button', 'battery', 'hole', 'loop', 'decal', 'label'}
def kind(d):
    n = d['mat'].get('name', '').lower()
    for k in ('decal', 'label', 'mark_'): 
        if k in n: return 'decal'
    for k in ('scrap', 'wood', 'tape', 'brass', 'copper', 'knurl', 'rubber', 'wire', 'hole', 'moving_parts', 'fibre', 'ring', 'velcro'):
        if k in n: return k
    if name == 'deagle': return 'poly' if 'grip' in n else 'red' if 'red' in n else 'metal'
    if 'poly' in n or 'polym' in n: return 'poly'
    return 'metal'
V35 = R.get('v35'); SHARP = {}
def crisp(im):      # a small, blurry picture made bigger with its edges pulled tight again
    if id(im) in SHARP: return SHARP[id(im)][1]
    k = max(1, 2048 // im.size[0]); b = im.convert('RGB').resize((im.size[0] * k, im.size[1] * k), Image.LANCZOS) if k > 1 else im.convert('RGB')
    b = b.filter(ImageFilter.UnsharpMask(1.3 * k, 60, 2)).filter(ImageFilter.MedianFilter(3)); SHARP[id(im)] = (im, b); return b
def sample(im, uv, soft):
    if V35 and name != 'homemade_pistol': im = crisp(im)
    a = np.asarray(im.convert('RGB')).astype('f8') / 255; h, w = a.shape[:2]; u, v = (uv[:, 0] % 1) * w, (uv[:, 1] % 1) * h
    if not soft: return a[np.minimum(v.astype(int), h - 1), np.minimum(u.astype(int), w - 1)]
    u -= 0.5; v -= 0.5; x, y = np.floor(u).astype(int), np.floor(v).astype(int); fx, fy = (u - x)[:, None], (v - y)[:, None]; g_ = lambda yy, xx: a[yy % h, xx % w]
    return (g_(y, x) * (1 - fx) + g_(y, x + 1) * fx) * (1 - fy) + (g_(y + 1, x) * (1 - fx) + g_(y + 1, x + 1) * fx) * fy
out_images = {}
for m, sel, uv, px in sheets:
    ids = np.flatnonzero(sel); tri, B = rasterize(uv[ids], px); on = tri >= 0; k = ids[tri[on]]; b = B[on][:, :, None]; p = (T[k] * b).sum(1); n = (N[k] * b).sum(1); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); who = WHO[k]; u0 = (UV0[k] * b).sum(1); fn = fnv[k]
    reach = 0.10 * big if big < 0.2 else 0.022; A = ao(p, np.where(((n * fn).sum(1) > 0.2)[:, None], fn * 0.6 + n * 0.4, fn), reach); lone = alone[who]; A[lone] = np.maximum(A[lone], 0.6 + 0.4 * A[lone])
    texel = np.sqrt(max(np.linalg.norm(np.cross(T[ids][:, 1] - T[ids][:, 0], T[ids][:, 2] - T[ids][:, 0]), axis=1).sum() / 2, 1e-9) / max(len(p), 1))
    dv, dc = near(conv, p), near(conc, p); n1, n2, n3 = noise(p, 0.011, 1), noise(p, 0.0035, 2), noise(p, 0.0012, 3); brushed = noise(p, 0.0009, 4, (1, 1, 14)); clouds = 0.55 * n1 + 0.3 * n2 + 0.15 * n3
    col = np.zeros((len(p), 3)); wear = np.zeros(len(p)); sheen = np.zeros(len(p)); grain = np.zeros(len(p)); WC = np.tile([0.47, 0.475, 0.49], (len(p), 1)); decal = np.zeros(len(p), bool)
    for i in sorted(set(who)):
        s = who == i; d = prims[i]; K = kind(d); pbr = d['mat'].get('pbrMetallicRoughness', {}); f = np.array(pbr.get('baseColorFactor', [1, 1, 1, 1])[:3]); f = np.where(f <= 0.0031308, f * 12.92, 1.055 * np.maximum(f, 1e-9) ** (1 / 2.4) - 0.055); im = image(pbr['baseColorTexture']['index']) if 'baseColorTexture' in pbr else None; nm = d['mat'].get('name', '').lower()
        c = (sample(im, u0[s], not R.get('near') and K not in ('decal', 'moving_parts', 'red')) if im else np.ones((s.sum(), 3))) * f
        if own: pass
        elif R.get('plain'): c = np.tile(np.array(R['tone']) / 255.0, (s.sum(), 1))
        elif K in ('metal', 'poly', 'rubber', 'knurl', 'ring', 'fibre', 'hole', 'wire', 'velcro') or 'brass' == K or 'copper' == K:
            mean = np.asarray(im.convert('RGB')).reshape(-1, 3).mean(0) / 255 * f if im else f; keep_ = 0.55 if K in ('knurl', 'velcro') else 0.18; c = mean + (c - mean) * keep_; l = mean.mean()     # near-black parts up to where the game's dark parts sit
            aim = {'metal': 0.235, 'knurl': 0.225, 'poly': 0.165, 'rubber': 0.125, 'velcro': 0.15}.get(K, 0)
            if l < aim and mean.max() - mean.min() < 0.09: c = c * (aim / max(l, 0.01)); c = c * 0.7 + c.mean(1, keepdims=True) * 0.3
        if K == 'decal': l_ = c.max(1, keepdims=True); c = np.where(l_ < 0.2, np.maximum(c, 0.14), c * 1.05)
        if K == 'scrap': g_ = c.mean(1, keepdims=True); c = (g_ + (c - g_) * (0.62 if V35 else 0.82)) * (0.72 if V35 else 0.80)
        if K in ('metal', 'tape') and not own and c.mean() > 0.42: c = c * 0.70 * [0.98, 0.99, 1.02]
        if 'hull' in nm: c = c * [0.70, 0.62, 0.66]
        if K == 'brass' or name.startswith('ammo_') and own: c = c * [0.80, 0.77, 0.70]
        if K == 'wood': c = c * [0.80, 0.76, 0.72]
        if name == 'deagle' and 'steel' in nm: bl = sample(im.convert('RGB').filter(ImageFilter.MedianFilter(9)).filter(ImageFilter.MedianFilter(9)), u0[s], True); c = c * (1 - 0.72 * smooth((bl - c).mean(1), 0.035, 0.10))[:, None]      # its lettering, clearer
        if name == 'deagle' and K == 'metal': c = np.where(c.mean(1, keepdims=True) > 0.3, c * 0.80, c)
        if name == 'ga_smg' and 'smg1' in nm: c = c * 0.74
        if R.get('lift') and not K == 'moving_parts': c = np.clip(c, 0.035, 1) * R['lift']
        if R.get('smg') and K != 'moving_parts': c = c * 0.86 + 0.02; c = c * [0.97, 0.99, 1.05]
        if R.get('wood') and K == 'metal' and im is not None:
            bl = sample(im.convert('RGB').filter(ImageFilter.MedianFilter(9)).filter(ImageFilter.MedianFilter(9)), u0[s], False); tan = bl[:, 0] - bl[:, 2] > 0.055; l = c.mean(1, keepdims=True); g_ = noise(p[s], 0.0011, 9, (1, 1, 22))[:, None]; g2 = noise(p[s], 0.004, 10, (1, 1, 9))[:, None]; wood = np.array([0.30, 0.175, 0.098]) * (0.55 + 0.95 * l) * (0.62 + 0.45 * g_ + 0.35 * g2); steel = np.array([0.255, 0.262, 0.285]) * (0.45 + 0.85 * l); c = np.where(tan[:, None], wood, steel); WC[np.flatnonzero(s)[tan]] = [0.47, 0.30, 0.17]; soft_ = np.zeros(len(p), bool); soft_[np.flatnonzero(s)[tan]] = True
        if V35 and own and name != 'deagle' and im is not None:      # bright grey paint and white-painted edges come down to worn metal
            kn = {'lmg': 0.23, 'machine_pistol': 0.25, 'ga_smg': 0.30, 'sawn_off': 0.36}.get(name, 0.30); hi = {'lmg': 0.16, 'machine_pistol': 0.22}.get(name, 0.30); lo = {'lmg': 0.125, 'machine_pistol': 0.115}.get(name, 0.09); l_ = np.maximum(c.mean(1, keepdims=True), 1e-4); sat = (c.max(1, keepdims=True) - c.min(1, keepdims=True)) / l_
            l2 = np.where(l_ > kn, kn + (l_ - kn) * hi, l_); l2 = lo + l2 * (1 - lo / kn * 0.75) if name in ('lmg', 'machine_pistol') else l2; grey = 1 - smooth(sat, 0.22, 0.40); c = c * (l2 / l_ * grey + (1 - grey)); c = c * (1 - 0.35 * grey) + c.mean(1, keepdims=True) * 0.35 * grey * [0.985, 0.995, 1.03]
        if V35 and own and im is None: c = np.tile(f, (s.sum(), 1))      # the new sights: their own colour as it is
        if V35 and name == 'lmg' and d['node'] == 'Magazine' and im is not None:      # the belt: brass cases, copper tips, dark links
            r_ = ROUND[k[s]]; l_ = np.clip(c.mean(1, keepdims=True) / 0.55, 0.45, 1.15); tip = (r_ == 2)[:, None]; c = np.where((r_ > 0)[:, None], np.where(tip, [0.62, 0.36, 0.22], [0.66, 0.50, 0.24]) * l_, c)
        col[s] = c; decal[s] = K in ('decal', 'red')
        wear[s] = {'metal': 1, 'knurl': 0.9, 'poly': 0.42, 'rubber': 0.2, 'scrap': 0.8, 'wood': 0.4, 'brass': 0.5, 'copper': 0.5, 'decal': 0, 'red': 0, 'moving_parts': 0.4}.get(K, 0.15); sheen[s] = {'metal': 1, 'knurl': 0.7, 'brass': 1.3, 'copper': 1.2, 'scrap': 0.4, 'poly': 0.4, 'moving_parts': 0.6, 'wood': 0.4}.get(K, 0.15); grain[s] = {'metal': 0.7, 'poly': 1.0, 'rubber': 1.0, 'tape': 0.8, 'decal': 0.2}.get(K, 0.7)
        if K == 'poly': WC[s] = np.clip(col[s] * 1.35 + 0.05, 0, 0.75)
        elif K in ('brass', 'copper', 'scrap', 'rubber', 'tape', 'ring', 'wire'): WC[s] = np.clip(col[s] * 1.5 + 0.08, 0, 0.9)
        if name == 'sawn_off' and K == 'metal': sheen[soft_] = 0.35; wear[soft_] = 0.45
    # pressed-in and raised detail the models lack, painted where the flat sides are
    side = smooth(np.abs(n[:, 0]), 0.75, 0.95); line = np.zeros(len(p)); lip = np.zeros(len(p))
    def groove(x, w): 
        global line, lip; line = np.maximum(line, 1 - smooth(np.abs(x), w * 0.45, w)); lip = np.maximum(lip, (1 - smooth(np.abs(x - w * 1.35), w * 0.3, w * 0.7)))
    body = np.array([prims[i]['node'] in ('body', 'mag', 'mag_a', 'mag_b') for i in range(len(prims))])[who]
    if R.get('mag'):
        old_l, old_p = line, lip; q = p[body]; yy = p[:, 1]
        # follow the magazine's curve: its own middle line at each height
        bins = np.linspace(LO[1], HI[1], 25); ci = np.clip(np.digitize(yy, bins) - 1, 0, 23); mid = np.array([(lambda z: (z.min() + z.max()) / 2 if len(z) else 0)(p[(ci == c_) & body][:, 2]) for c_ in range(24)]); half = np.array([(lambda z: (z.max() - z.min()) / 2 if len(z) else 1)(p[(ci == c_) & body][:, 2]) for c_ in range(24)]); yc = (bins[1:] + bins[:-1]) / 2; mz = np.interp(yy, yc, mid); hz = np.interp(yy, yc, half); rel = p[:, 2] - mz
        if name != 'mag_jungle_rifle':
            for o_ in (-0.45, 0.45): groove(rel - o_ * hz, 0.0016)
            low = smooth(-(yy - (LO[1] + 0.55 * (HI[1] - LO[1]))), 0, 0.01); r_ = (yy % 0.017) - 0.0085; keep_l, keep_p = line.copy(), lip.copy(); line[:] = 0; lip[:] = 0; groove(r_, 0.0011); inner = (np.abs(rel) < hz * 0.42); line, lip = np.maximum(keep_l, line * low * inner), np.maximum(keep_p, lip * low * inner)
        else: groove(((yy + rel * 0.2) % 0.012) - 0.006, 0.0011)
        line, lip = line * side * body, lip * side * body
    if R.get('drum'):
        c_ = np.array([(LO[1] * 0.68 + HI[1] * 0.32), (LO[2] + HI[2]) / 2]); r = np.hypot(p[:, 1] - c_[0], p[:, 2] - c_[1]); an = np.arctan2(p[:, 1] - c_[0], p[:, 2] - c_[1]); 
        for q_ in (0.017, 0.043): groove(r - q_, 0.0014)
        a_, b_ = line.copy(), lip.copy(); line[:] = 0; lip[:] = 0; groove(((an / (2 * np.pi) * 12) % 1 - 0.5) * 2 * np.pi * r / 12, 0.0013); mid_ = (r > 0.019) & (r < 0.041); line, lip = np.maximum(a_, line * mid_) * side, np.maximum(b_, lip * mid_) * side
    if R.get('panel'):
        inset = (dv > 0.009) & (dv < 0.03); groove(dv - 0.0085, 0.0013); line, lip = line * side * body, lip * side * body
    if R.get('ribs'):
        groove((p[:, 2] % R['ribs'][1]) - R['ribs'][1] / 2, 0.0009); face = (n[:, 1] < -0.3); line, lip = line * face, lip * face
    # ---- put together
    keep = R.get('keep'); big_w = np.clip(texel * 1.7, 0.00028, 0.0009) if V35 else np.clip(big * 0.004, 0.00035, 0.0011); W1 = (1 - smooth(dv, big_w * 0.25, big_w * 1.25)) * smooth(clouds + 0.22 * n3, 0.46, 0.72); rub = (1 - smooth(dv, big_w, big_w * 5)) * smooth(n2, 0.5, 0.85) * 0.35; wearA = np.clip((W1 * 0.62 + rub * 0.6) * wear, 0, 0.7) * smooth(A, 0.25, 0.6)
    scr = smooth(noise(p, 0.0007, 21, (1, 9, 1)) * smooth(noise(p, 0.006, 22), 0.55, 0.75), 0.62, 0.75) * wear * 0.16
    if V35:      # every edge caught by the light, evenly; bare metal only where it is really handled
        rim_ = (1 - smooth(dv, big_w * 0.4, big_w * 1.5)) * smooth(A, 0.22, 0.5); patch = smooth(clouds + 0.10 * n3, 0.60, 0.74); wearA = np.clip(rim_ * (0.26 + 0.42 * patch) * wear + (1 - smooth(dv, big_w, big_w * 4.5)) * patch * smooth(n2, 0.45, 0.8) * 0.30 * wear, 0, 0.75)
    if keep: wearA *= 0.55 if V35 else 0.18; scr *= 0
    if R.get('light'): wearA *= 0.4; scr *= 0.25
    tone = 1 + (clouds - 0.5) * (0.34 if not own else 0.18) * np.where(decal, 0, 1) + (brushed - 0.5) * 0.16 * np.minimum(sheen, 1) * (0 if keep else 1)
    # light painted in, as on the game's guns: from above, and a soft streak on metal that faces up and out
    h1 = np.stack([np.abs(n[:, 0]) * 0.72 + n[:, 1] * 0.69], 1)[:, 0]; glow = np.exp(-((1 - h1) / 0.09)) * 0.30 * sheen; lit = 0.90 + 0.13 * n[:, 1] + glow
    k_ = (0.8 if V35 else 0.45) if keep else 0.6 if R.get('light') else 1; lit = 1 + (lit - 1) * k_; dark = 0.30 + 0.70 * smooth(A, 0.04, 0.78) ** 0.9; dark = 1 + (dark - 1) * (0.75 if keep else 1); crease = 1 - 0.38 * (1 - smooth(dc, 0, big_w * 2.2)) * (0.4 if keep else 1)
    if name == 'homemade_pistol' or 'homemade' in name: tone = 1 + (tone - 1) * 0.7
    c = col * tone[:, None]; w3 = np.clip(wearA + scr, 0, 1)[:, None]; c = c * (1 - w3) + WC * (0.75 + 0.4 * n3[:, None]) * w3; c = c * (1 - 0.42 * line[:, None]) * (1 + 0.22 * (lip * (1 - line))[:, None])
    dirt = smooth(1 - A, 0.35, 0.8) * smooth(n1, 0.35, 0.7) * (0 if keep else 0.28); c = c * (1 - dirt[:, None]) + np.array([0.13, 0.095, 0.06]) * dirt[:, None]; c = np.where(decal[:, None], col * (0.75 + 0.25 * dark[:, None]), c * (lit * dark * crease)[:, None])
    if V35: c = np.clip(c, 0, 1); l_ = c.mean(1, keepdims=True); c = c * np.where(decal[:, None], 1, 0.80 + 0.42 * smooth(l_, 0.05, 0.55)) * 1.04      # deeper darks, clearer lights
    c = c * (1 + (rng.random(len(c)) - 0.5) * 0.10 * grain * (0.3 if keep else 1))[:, None]
    img = np.zeros((px, px, 3)); img[on] = c.clip(0, 1); have = on.copy()
    if m is not None: base = np.asarray(image(mats[m]['pbrMetallicRoughness']['baseColorTexture']['index']).convert('RGB').resize((px, px))) / 255.0; img[~on] = base[~on] * 0.5; have[:] = True
    while not have.all() and m is None:      # bleed over the gaps
        z = np.zeros_like(img); q = np.zeros((px, px)); 
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)): h = np.roll(have, (dy, dx), (0, 1)); z += np.roll(img, (dy, dx), (0, 1)) * h[..., None]; q += h
        new = ~have & (q > 0); img[new] = (z / np.maximum(q, 1)[..., None])[new]; have |= new
    # few colours, broken up the way the game's textures are
    n_col = 192 if own else 96; by = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - 0.47; img = img + np.tile(by, (px // 4, px // 4))[..., None] * 0.014; im = Image.fromarray((img.clip(0, 1) * 255 + 0.5).astype('u1')); q = io.BytesIO(); pal = im
    if decal.any():      # the labels' few colours must be among the 256
        ex = np.asarray(im)[on][decal]; ex = np.repeat(ex, max(1, int(0.12 * px * px / len(ex))), 0); ex = ex[:len(ex) // px * px].reshape(-1, px, 3); pal = Image.fromarray(np.concatenate([np.asarray(im), ex]))
    (im.quantize(palette=pal.quantize(256, kmeans=1, dither=0), dither=0) if pal is not im else im.quantize(256, kmeans=1, dither=0)).save(q, 'PNG', optimize=True); out_images[m] = q.getvalue()
# ---- written: same nodes, new surfaces
blob = bytearray(); views, accs = [], []
def view(d, t=None):
    while len(blob) % 4: blob.append(0)
    views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(d), **({'target': t} if t else {})}); blob.extend(d); return len(views) - 1
def acc(d, ty, comp=5126):
    a = {'bufferView': view(d.tobytes(), 34962 if comp == 5126 else 34963), 'componentType': comp, 'count': len(d), 'type': ty}
    if ty == 'VEC3': a['min'], a['max'] = [float(x) for x in d.min(0)], [float(x) for x in d.max(0)]
    accs.append(a); return len(accs) - 1
nim, ntx, nma, back = [], [], [], {}
def material(m):      # a kept one, with its picture
    if m in back: return back[m]
    x = json.loads(json.dumps(mats[m])); pb = x.get('pbrMetallicRoughness', {}); [x.pop(k, None) for k in ('normalTexture', 'occlusionTexture')]; pb.pop('metallicRoughnessTexture', None)
    if 'baseColorTexture' in pb: 
        im = j['images'][j['textures'][pb['baseColorTexture']['index']]['source']]; v = j['bufferViews'][im['bufferView']]; nim.append({'mimeType': im['mimeType'], 'bufferView': view(g.B[v.get('byteOffset', 0):][:v['byteLength']])}); ntx.append({'sampler': 0, 'source': len(nim) - 1}); pb['baseColorTexture'] = {'index': len(ntx) - 1}
    nma.append(x); back[m] = len(nma) - 1; return back[m]
paint = {}
for m, png in out_images.items():
    nim.append({'mimeType': 'image/png', 'name': name + '_painted', 'bufferView': view(png)}); ntx.append({'sampler': 0, 'source': len(nim) - 1}); nma.append({'name': mats[m]['name'] if m is not None else name + '_painted', 'pbrMetallicRoughness': {'baseColorTexture': {'index': len(ntx) - 1}, 'metallicFactor': 0.0, 'roughnessFactor': 0.85}, **({'doubleSided': True} if any(d['mat'].get('doubleSided') for d in prims) else {})}); paint[m] = len(nma) - 1
new = {mi: [] for mi in W_}; o = 0
def put(d, uv, m):
    row = np.concatenate([d['q'], np.einsum('ij,tkj->tki', np.linalg.inv(np.linalg.inv(d['W'][:3, :3]).T), d['n']), uv], 2).reshape(-1, 8).astype('f4'); row[:, 3:6] /= np.maximum(np.linalg.norm(row[:, 3:6], axis=1, keepdims=True), 1e-12); _, first, inv = np.unique(np.concatenate([row[:, :3], row[:, 3:6].round(3), row[:, 6:].round(6)], 1), axis=0, return_index=True, return_inverse=True); v = row[first]
    return {'attributes': {'POSITION': acc(v[:, :3], 'VEC3'), 'NORMAL': acc(v[:, 3:6], 'VEC3'), 'TEXCOORD_0': acc(v[:, 6:], 'VEC2')}, 'indices': acc(inv.ravel().astype('<u2' if len(v) < 65536 else '<u4'), 'SCALAR', 5123 if len(v) < 65536 else 5125), 'material': m}
merged = {}
for d in prims:
    c = len(d['w']); d['uv1'] = UV1[o:o + c]; o += c; merged.setdefault((d['mi'], paint.get(d['m'] if R.get('keep') else None)), []).append(d)
for (mi, m), ds in merged.items(): new[mi].append(put({**ds[0], **{k: np.concatenate([d[k] for d in ds]) for k in ('q', 'n')}}, np.concatenate([d['uv1'] for d in ds]), m))
for d in keepers: new[d['mi']].append(put(d, d['uv'], material(d['m'])))
J = {k: j[k] for k in ('scene', 'scenes', 'nodes') if k in j}; J['nodes'] = json.loads(json.dumps(J['nodes'])); J['asset'] = {**j['asset'], 'extras': {**j['asset'].get('extras', {}), 'painted': 'paint_model.py: new normals and texture'}}
J['meshes'] = [{'name': x.get('name', 'm%d' % i), 'primitives': new.get(i) or [{'attributes': {'POSITION': 0}}]} for i, x in enumerate(j['meshes'])]; assert all(new.get(i) for i in range(len(j['meshes']))); J.update(materials=nma, textures=ntx, images=nim, samplers=[{'magFilter': 9729, 'minFilter': 9987}], accessors=accs, bufferViews=views)
while len(blob) % 4: blob.append(0)
J['buffers'] = [{'byteLength': len(blob)}]; t = json.dumps(J, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4); os.makedirs(os.path.dirname(dst) or '.', exist_ok=True)
open(dst, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(blob)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(blob), b'BIN\0') + bytes(blob)); print(name, os.path.getsize(src) // 1024, '->', os.path.getsize(dst) // 1024, 'KB', nt, 'triangles')
