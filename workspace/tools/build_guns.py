#!/usr/bin/env python3
"""0.35.0: gun models before painting. build_guns.py in.glb out.glb <gun>
1. rounds what was meant to be round (barrels, knobs, rings drawn with 6-16 flat sides): only edges that run on evenly round a bend are split
   and pushed out to the true curve, so flat faces, corners and every measured place stay where they were.
2. swaps the blurry iron sights for new ones on exactly the same line (rear and front points as in guns/*/main.gd), with lit dots."""
import sys, os, json, struct, importlib.util, contextlib, io
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from glb import G
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
src, dst, gun = sys.argv[1:4]; g = G(src); j = g.j
import tempfile; sys.argv = ['x', tempfile.mkdtemp()]      # the shapes of build_optics.py, without building the optics
code = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'build_optics.py')).read().split('\nfor f in (reflex')[0]; O = {'__name__': 'shapes'}; exec(code, O)
M, C, box, rev, cyl, U, gear, to_x, ring, screw, rr, slab, PG = (O[k] for k in ('M', 'C', 'box', 'rev', 'cyl', 'U', 'gear', 'to_x', 'ring', 'screw', 'rr', 'slab', 'PG'))
def side(pts, x0, x1): return PG([(-z, y) for z, y in pts]).extrude(x1 - x0).rotate((0, 90, 0)).translate((x0, 0, 0))      # an outline in (z, y), pushed along x
def dot(x, y, z, r, t=0.0005): return cyl(r, -t, t, 0.0001, 20).translate((x, y, z))
def mir(m): return U(m, m.mirror((1, 0, 0)))
BL = ('sight_metal', (0.17, 0.172, 0.18)); RED = ('lens', (1.0, 0.16, 0.07), 1); GRN = ('lens2', (0.25, 1.0, 0.35), 1); BRASS = ('brass', (0.70, 0.55, 0.28)); ST = ('screw_metal', (0.33, 0.335, 0.35)); RUST = ('scrap', (0.46, 0.33, 0.22))
def lmg():
    ears = mir(side([(0.6500, 0.0385), (0.7010, 0.0385), (0.7010, 0.0560), (0.6970, 0.0640), (0.6890, 0.0640), (0.6680, 0.0520), (0.6500, 0.0455)], 0.0098, 0.0120)); base = box(-0.0110, 0.0110, 0.0372, 0.0445, 0.6465, 0.7030, 0.0010) - box(-0.0065, 0.0065, 0.0425, 0.05, 0.6530, 0.6800, 0.0004)
    peep = U(ring(0.0082, 0.0060, 0.6875, 0.6930, 0.0007, 40).translate((0, 0.0558, 0)), box(-0.0030, 0.0030, 0.0420, 0.0486, 0.6880, 0.6925, 0.0004)); knob = U(*[to_x(gear(0.0042, 0.0006, 16, 0.0118, 0.0168), s).translate((0, 0.0470, 0.6935)) for s in (-1, 1)])
    tower = M.batch_hull([box(-0.0074, 0.0074, 0.0110, 0.0160, 0.2060, 0.2290, 0.0008), box(-0.0052, 0.0052, 0.0440, 0.0468, 0.2085, 0.2230, 0.0008)]) - box(-0.02, 0.02, 0.0215, 0.0350, 0.2125, 0.2200, 0.0010); post = M.batch_hull([box(-0.0021, 0.0021, 0.046, 0.0466, 0.2125, 0.2175, 0.0002), box(-0.0017, 0.0017, 0.0580, 0.0601, 0.2130, 0.2165, 0.0002)])
    wing = mir(side([(0.2090, 0.0440), (0.2225, 0.0440), (0.2215, 0.0610), (0.2185, 0.0640), (0.2120, 0.0640), (0.2090, 0.0605)], 0.0058, 0.0078)); foot = box(-0.0078, 0.0078, 0.0432, 0.0462, 0.2085, 0.2230, 0.0006)
    return {'Cover': [(U(ears, base, peep), BL), (knob, ST), (U(dot(-0.0109, 0.0585, 0.7010, 0.0010), dot(0.0109, 0.0585, 0.7010, 0.0010)), GRN)], 'Body': [(U(tower, foot, wing), BL), (post, BL), (dot(0, 0.0579, 0.2168, 0.0015), RED)]}
def smg():
    ears = mir(side([(0.2385, 0.0325), (0.2495, 0.0325), (0.2495, 0.0425), (0.2480, 0.0452), (0.2445, 0.0452), (0.2385, 0.0375)], 0.0080, 0.0098)); peep = U(ring(0.0062, 0.0043, 0.2445, 0.2480, 0.0006, 36).translate((0, 0.0392, 0)), box(-0.0098, 0.0098, 0.0318, 0.0345, 0.2400, 0.2490, 0.0004))
    base = M.batch_hull([box(-0.0088, 0.0088, 0.0225, 0.0268, 0.0362, 0.0664, 0.0006), box(-0.0076, 0.0076, 0.0225, 0.0300, 0.0420, 0.0600, 0.0006)]); wing = mir(side([(0.0445, 0.0290), (0.0585, 0.0290), (0.0560, 0.0405), (0.0535, 0.0425), (0.0485, 0.0425), (0.0460, 0.0400)], 0.0054, 0.0070)); post = M.batch_hull([box(-0.0018, 0.0018, 0.0290, 0.0296, 0.0490, 0.0540, 0.0002), box(-0.0014, 0.0014, 0.0365, 0.0380, 0.0495, 0.0525, 0.0002)])
    return {'Body_0': [(U(ears, peep), BL), (U(base, wing, post), BL), (dot(0, 0.0362, 0.0527, 0.0012), RED), (U(*[to_x(screw(0.0020, 0.0010), s).translate((s * 0.0096, 0.0350, 0.2440)) for s in (-1, 1)]), ST)]}
def machine_pistol():
    leaf = M.batch_hull([box(-0.0078, 0.0078, 0.0185, 0.0200, 0.2105, 0.2235, 0.0006), box(-0.0074, 0.0074, 0.0205, 0.0220, 0.2120, 0.2225, 0.0006)]); plate = slab(rr(-0.0074, 0.0074, 0.0200, 0.0310, 0.0016), 0.2160, 0.2200) - box(-0.0026, 0.0026, 0.0252, 0.04, 0.2, 0.23, 0) - side([(0.2200, 0.0252), (0.2170, 0.0252), (0.2200, 0.0244)], -0.0026, 0.0026)
    base = box(-0.0092, 0.0092, 0.0190, 0.0212, 0.0667, 0.0807, 0.0005); wing = mir(side([(0.0672, 0.0205), (0.0802, 0.0205), (0.0792, 0.0290), (0.0770, 0.0312), (0.0704, 0.0312), (0.0682, 0.0290)], 0.0060, 0.0076)); post = M.batch_hull([box(-0.0018, 0.0018, 0.0205, 0.0214, 0.0712, 0.0762, 0.0002), box(-0.0013, 0.0013, 0.0244, 0.0255, 0.0718, 0.0748, 0.0002)])
    return {'Body': [(U(leaf, plate), BL), (U(base, wing, post), BL), (dot(0, 0.0239, 0.0753, 0.0011), RED), (U(dot(-0.0050, 0.0280, 0.2200, 0.0011), dot(0.0050, 0.0280, 0.2200, 0.0011)), GRN)]}
def homemade_pistol():
    plate = slab(PG([(-0.0082, 0.0262), (0.0082, 0.0262), (0.0078, 0.0318), (0.0070, 0.0325), (0.0028, 0.0325), (0.0006, 0.0288), (-0.0006, 0.0288), (-0.0028, 0.0325), (-0.0070, 0.0325), (-0.0078, 0.0318)]), 0.1868, 0.1892); foot = box(-0.0082, 0.0082, 0.0272, 0.0296, 0.1800, 0.1892, 0.0004)
    nail = U(cyl(0.0013, 0.0150, 0.0300, 0.0002, 16), rev([(0, 0.0296), (0.0017, 0.0296), (0.0017, 0.0310), (0.0012, 0.0315), (0, 0.0315)], 16)).rotate((-90, 0, 0)).translate((0, 0, 0.0235)); blob = U(*[M.sphere(r, 12).scale((1, 0.7, 1)).translate(p) for r, p in ((0.0030, (0, 0.0190, 0.0235)), (0.0024, (0.0018, 0.0183, 0.0250)), (0.0022, (-0.0019, 0.0184, 0.0222)))])
    paint = rev([(0, 0), (0.00185, 0), (0.00185, 0.0021), (0.0013, 0.0027), (0, 0.0027)], 16).rotate((-90, 0, 0)).translate((0, 0.0290, 0.0235)); scr = U(*[screw(0.0017, 0.0010).rotate((-90, 0, 0)).translate((x, 0.0294, 0.1832)) for x in (-0.0052, 0.0052)])
    return {'Sight_dark_metal': [(U(nail, blob), BL), (paint, RED)], 'Receiver_dark_metal': [(U(plate, foot), RUST), (scr, ST), (U(dot(-0.0050, 0.0303, 0.1893, 0.0010), dot(0.0050, 0.0303, 0.1893, 0.0010)), ('lens3', (0.95, 0.95, 0.88), 1))]}
def sawn_off():
    rib = M.batch_hull([box(-0.0042, 0.0042, 0.0080, 0.0118, 0.0010, 0.0230, 0.0006), box(-0.0022, 0.0022, 0.0080, 0.0140, 0.0030, 0.0190, 0.0006)]); bead = U(cyl(0.0011, 0.0120, 0.0150, 0.0002, 16).rotate((-90, 0, 0)).translate((0, 0, 0.0062)), M.sphere(0.0021, 20).translate((0, 0.0158, 0.0062)))
    return {'Barrels': [(rib, BL), (bead, ('lens', (1.0, 0.66, 0.22), 1))]}
def deagle():      # its own sights are good: three dots, as on the real one
    return {'Slide': [('ray', (-0.0051, 0.0168, 1), GRN, 0.0010), ('ray', (0.0051, 0.0168, 1), GRN, 0.0010)], 'Barrel': [('ray', (0.0002, 0.0172, 0), RED, 0.0011)]}
GONE = {'lmg': [('Cover', (0.645, 0.704), 0.037), ('Body', (0.206, 0.2285), 0.013)], 'smg': [('Body_0', (0.238, 0.250), 0.0325), ('Body_0', (0.0355, 0.067), 0.0225)], 'machine_pistol': [('Body', (0.211, 0.2235), 0.0184), ('Body', (0.0666, 0.0808), 0.0193)],
    'homemade_pistol': [('Receiver_dark_metal', (0.185, 0.191), 0.0264), ('Sight_dark_metal', (0.0, 0.05), 0.0)]}.get(gun, [])
# ---- the model as loose triangles
nodes = [(n, m, W) for n, m, W in g.nodes()]; parts = {}
for n, mi, W in nodes:
    L = []
    for p in j['meshes'][mi]['primitives']:
        a = p['attributes']; q = g.acc(a['POSITION']).astype(float); i = (g.acc(p['indices']).ravel() if 'indices' in p else np.arange(len(q))).astype(int).reshape(-1, 3); uv = None
        if 'TEXCOORD_0' in a:
            uv = g.acc(a['TEXCOORD_0']).astype(float); ac = j['accessors'][a['TEXCOORD_0']]
            if ac.get('normalized'): uv = uv / {5121: 255, 5123: 65535}[ac['componentType']]
        L.append([q[i], uv[i] if uv is not None else np.zeros((len(i), 3, 2)), p.get('material')])
    parts[mi] = L
def comps(T):
    _, i = np.unique(np.round(T.reshape(-1, 3), 5), axis=0, return_inverse=True); i = i.reshape(-1, 3); n = i.max() + 1; return connected_components(coo_matrix((np.ones(len(i) * 2), (np.r_[i[:, 0], i[:, 1]], np.r_[i[:, 1], i[:, 2]])), (n, n)), False)[1][i[:, 0]]
for node, (z0, z1), y0 in GONE:
    n, mi, W = next(x for x in nodes if x[0] == node); hit = 0
    for P in parts[mi]:
        w = P[0] @ W[:3, :3].T + W[:3, 3]; l = comps(w); keep = np.ones(len(w), bool)
        for k in np.unique(l):
            t = w[l == k]
            if t[..., 2].min() >= z0 and t[..., 2].max() <= z1 and t[..., 1].min() >= y0: keep[l == k] = False; hit += 1
        P[0], P[1] = P[0][keep], P[1][keep]
    print(gun, node, 'old sight pieces off:', hit); assert hit
# ---- rounding
MAXD = {'sniper_rifle': 0.02, 'ar15': 0.02}.get(gun, 0.004)
def split(L, unit):
    T = np.concatenate([p[0] for p in L]); UV = np.concatenate([p[1] for p in L]); WHO = np.concatenate([np.full(len(p[0]), i) for i, p in enumerate(L)])
    V, idx = np.unique(np.round(T.reshape(-1, 3) / unit, 5), axis=0, return_inverse=True); V = V * unit; idx = idx.reshape(-1, 3); ok = (idx[:, 0] != idx[:, 1]) & (idx[:, 1] != idx[:, 2]) & (idx[:, 0] != idx[:, 2]); idx, UV, WHO = idx[ok], UV[ok], WHO[ok]
    fn = np.cross(V[idx[:, 1]] - V[idx[:, 0]], V[idx[:, 2]] - V[idx[:, 0]]); fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-20); E = {}; adj = {}
    for t, (a, b, c) in enumerate(idx):
        for u, v in ((a, b), (b, c), (c, a)): E.setdefault((min(u, v), max(u, v)), []).append(t)
    flat = {e for e, f in E.items() if len(f) == 2 and fn[f[0]] @ fn[f[1]] > 0.9995}
    for (u, v) in E:
        if (u, v) not in flat: adj.setdefault(u, []).append(v); adj.setdefault(v, []).append(u)
    D = {}
    for (a, b) in E:
        if (a, b) in flat: continue
        ab = V[b] - V[a]; L0 = np.linalg.norm(ab); 
        if L0 < 1e-9: continue
        ab /= L0; best = None; nxt, prv = [], []
        for c in adj[b]:
            if c == a: continue
            d = V[c] - V[b]; l = np.linalg.norm(d); d /= max(l, 1e-12); co = ab @ d
            if 0.62 < co < 0.985 and 0.68 < l / L0 < 1.47: nxt.append((d, np.arccos(co)))
        if not nxt: continue
        for c in adj[a]:
            if c == b: continue
            d = V[a] - V[c]; l = np.linalg.norm(d); d /= max(l, 1e-12); co = ab @ d
            if 0.62 < co < 0.985 and 0.68 < l / L0 < 1.47: prv.append((d, np.arccos(co)))
        for d0, t0 in prv:
            for d1, t1 in nxt:
                n0, n1 = np.cross(d0, ab), np.cross(ab, d1); k = n0 @ n1 / (np.linalg.norm(n0) * np.linalg.norm(n1))
                if gun == 'sawn_off' and abs(n0[2]) < 0.97 * np.linalg.norm(n0): continue      # its barrels, not the round ends of the action
                if k > 0.985 and 0.7 < t0 / t1 < 1.43 and (best is None or k > best[0]): best = (k, d0 - d1, (t0 + t1) / 2)
        if best is None: continue
        o = best[1] - (best[1] @ ab) * ab; o /= np.linalg.norm(o); s = L0 / 2 * np.tan(best[2] / 4)
        if s > MAXD * unit / 1.0: continue
        D[(a, b)] = o * s
    for e in flat:      # the line across a flat side goes out with its two bent ends
        got = []
        for t in E[e]:
            q = [D.get((min(u, v), max(u, v))) for u, v in ((idx[t, 0], idx[t, 1]), (idx[t, 1], idx[t, 2]), (idx[t, 2], idx[t, 0]))]; q = [x for x in q if x is not None]
            if len(q) == 1: got.append(q[0])
        if len(got) == 2:
            l0, l1 = np.linalg.norm(got[0]), np.linalg.norm(got[1])
            if got[0] @ got[1] > 0.93 * l0 * l1 and 0.5 < l0 / l1 < 2: D[e] = (got[0] + got[1]) / 2
    out = [([], []) for _ in L]
    for t in range(len(idx)):
        v = idx[t]; P = [V[i] for i in v]; q = list(UV[t]); mid = []
        for k in range(3):
            a, b = v[k], v[(k + 1) % 3]; d = D.get((min(a, b), max(a, b))); mid.append(None if d is None else ((V[a] + V[b]) / 2 + d, (UV[t][k] + UV[t][(k + 1) % 3]) / 2))
        A = [(P[k], q[k]) for k in range(3)]; n = sum(m is not None for m in mid); o = out[WHO[t]]
        if n == 0: F = [(A[0], A[1], A[2])]
        elif n == 3: F = [(A[0], mid[0], mid[2]), (mid[0], A[1], mid[1]), (mid[2], mid[1], A[2]), (mid[0], mid[1], mid[2])]
        elif n == 1: k = [m is not None for m in mid].index(True); a, b, c = A[k], A[(k + 1) % 3], A[(k + 2) % 3]; F = [(a, mid[k], c), (mid[k], b, c)]
        else:
            k = [m is None for m in mid].index(True); a, b, c = A[k], A[(k + 1) % 3], A[(k + 2) % 3]; m1, m2 = mid[(k + 1) % 3], mid[(k + 2) % 3]; F = [(m1, c, m2)]
            F += [(a, b, m1), (a, m1, m2)] if np.linalg.norm(a[0] - m1[0]) < np.linalg.norm(b[0] - m2[0]) else [(a, b, m2), (b, m1, m2)]
        for f in F: o[0].append([x[0] for x in f]); o[1].append([x[1] for x in f])
    return [[np.array(o[0]).reshape(-1, 3, 3), np.array(o[1]).reshape(-1, 3, 2), p[2]] for o, p in zip(out, L)], len(D)
allv = np.concatenate([p[0].reshape(-1, 3) @ W[:3, :3].T + W[:3, 3] for n, mi, W in nodes for p in parts[mi]]); longest = (allv.max(0) - allv.min(0)).max(); real = {'ar15': 0.9, 'sniper_rifle': 1.3}.get(gun, longest); before = sum(len(p[0]) for L in parts.values() for p in L)
for n, mi, W in nodes:
    k = np.cbrt(abs(np.linalg.det(W[:3, :3]))); u = longest / real / k      # this mesh's units in a metre
    for _ in range(2 if before < 12000 or gun in ('ar15',) else 1):
        if gun == 'deagle' or gun == 'homemade_pistol' and not n.startswith(('Barrel', 'Bolts', 'Coupling')): break
        parts[mi], c = split(parts[mi], u)
print(gun, before, '->', sum(len(p[0]) for L in parts.values() for p in L), 'triangles after rounding')
# ---- the new sights
if gun in globals() and callable(globals()[gun]):
    mats = {}
    for node, L in globals()[gun]().items():
        n, mi, W = next(x for x in nodes if x[0] == node); Wi = np.linalg.inv(W)
        for it in L:
            if it[0] == 'ray':      # a dot on whatever the shooter sees there: rays from behind
                import trimesh; (x, y, far), mat, r = it[1], it[2], it[3]; w = np.concatenate([p[0] for p in parts[mi]]) @ W[:3, :3].T + W[:3, 3]; m_ = trimesh.Trimesh(w.reshape(-1, 3), np.arange(len(w) * 3).reshape(-1, 3), process=False); z = 0.30 if far else 0.10
                h = m_.ray.intersects_location([[x, y, z]], [[0, 0, -1.0]])[0]; z = h[:, 2].max(); print('  dot at', x, y, 'on z', round(z, 4)); m = dot(x, y, z, r, 0.0003)
            else: m, mat = it[0], it[1]
            if mat is None: continue
            q = m.to_mesh(); v = np.asarray(q.vert_properties[:, :3], float); v = v @ Wi[:3, :3].T + Wi[:3, 3]; t = v[np.asarray(q.tri_verts, int)]
            if mat not in mats:
                lin = [float(x) for x in O['lin'](mat[1])]; d = dict(name=mat[0], pbrMetallicRoughness=dict(baseColorFactor=lin + [1.0], metallicFactor=0.0, roughnessFactor=0.6))
                if len(mat) > 2: d['emissiveFactor'] = [x * 0.75 for x in lin]
                j['materials'].append(d); mats[mat] = len(j['materials']) - 1
            parts[mi].append([t, np.zeros((len(t), 3, 2)), mats[mat]])
# ---- written: same nodes, same materials and pictures
blob = bytearray(); views = []; accs = []
def view(b):
    while len(blob) % 4: blob.append(0)
    views.append(dict(buffer=0, byteOffset=len(blob), byteLength=len(b))); blob.extend(b); return len(views) - 1
def acc(a, ty): d = dict(bufferView=view(a.astype('<f4').tobytes()), componentType=5126, count=len(a), type=ty); (d.update(min=[float(x) for x in a.astype('f4').min(0)], max=[float(x) for x in a.astype('f4').max(0)]) if ty == 'VEC3' else 0); accs.append(d); return len(accs) - 1
for im in j.get('images', []): v = j['bufferViews'][im['bufferView']]; im['bufferView'] = view(bytes(g.B[v.get('byteOffset', 0):][:v['byteLength']]))
for mi, L in parts.items(): j['meshes'][mi]['primitives'] = [dict(attributes=dict(POSITION=acc(t.reshape(-1, 3), 'VEC3'), TEXCOORD_0=acc(uv.reshape(-1, 2), 'VEC2')), **({} if m is None else dict(material=m))) for t, uv, m in L if len(t)]
j['bufferViews'] = views; j['accessors'] = accs
while len(blob) % 4: blob.append(0)
j['buffers'] = [dict(byteLength=len(blob))]; t = json.dumps(j).encode(); t += b' ' * (-len(t) % 4); os.makedirs(os.path.dirname(dst) or '.', exist_ok=True)
open(dst, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(blob)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(blob), b'BIN\0') + bytes(blob))
