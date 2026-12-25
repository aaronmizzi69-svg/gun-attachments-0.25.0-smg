#!/usr/bin/env python3
"""0.28.0: cuts the moving parts of the pistols and the Sawn-Off free and adds what was hollow or missing.
Usage: build_moving_parts.py <deagle|machine_pistol|homemade_pistol|sawn_off> in.glb out.glb
A part is made of whole pieces (picked by where they are) or, for the Desert Eagle's slide, cut on planes.
Added shapes use a small palette texture (the game's shader wants a texture on every surface)."""
import json, struct, sys, zlib
import numpy as np
kind, src, dst = sys.argv[1:4]
b = open(src, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]
assert 'moving parts' not in j['asset'].get('extras', {}).get('note', ''), 'already done'
DT = {5126: 'f4', 5125: 'u4', 5123: 'u2', 5121: 'u1'}; K = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
def acc(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = np.dtype(DT[a['componentType']]); k = K[a['type']]; st = v.get('byteStride', 0) or k * t.itemsize
    o = v.get('byteOffset', 0) + a.get('byteOffset', 0); raw = np.frombuffer(B, 'u1', (a['count'] - 1) * st + k * t.itemsize, o)
    out = np.lib.stride_tricks.as_strided(raw, (a['count'], k * t.itemsize), (st, 1)).copy().view(t).reshape(-1, k)
    return out.astype('f4') / np.iinfo(t).max if a.get('normalized') else out
# every mesh node: triangles as (n, 3 corners, 8) = place, normal, uv
M = {}
for x in j['nodes']:
    if 'mesh' not in x: continue
    assert not any(k in x for k in ('matrix', 'translation', 'rotation', 'scale')), x
    ps = j['meshes'][x['mesh']]['primitives']; assert len(ps) == 1; p = ps[0]; at = p['attributes']
    V = np.concatenate([acc(at['POSITION']), acc(at['NORMAL']) if 'NORMAL' in at else np.zeros((j['accessors'][at['POSITION']]['count'], 3)), acc(at['TEXCOORD_0']) if 'TEXCOORD_0' in at else np.zeros((j['accessors'][at['POSITION']]['count'], 2))], 1).astype('f8')
    I = acc(p['indices']).ravel().astype(int) if 'indices' in p else np.arange(len(V)); M[x['name']] = [V[I].reshape(-1, 3, 8), p.get('material')]
def islands(T):
    w = np.unique(np.round(T[:, :, :3].reshape(-1, 3), 5), axis=0, return_inverse=True)[1].reshape(-1, 3); par = list(range(w.max() + 1))
    def f(x):
        while par[x] != x: par[x] = par[par[x]]; x = par[x]
        return x
    for a, c, d in w: par[f(a)] = f(c); par[f(c)] = f(d)
    return np.array([f(t[0]) for t in w])
def take(node, want):        # want(low, high) -> bool, for each separate piece
    T, m = M[node]; r = islands(T); go = np.zeros(len(T), bool)
    for k in set(r):
        q = T[r == k][:, :, :3].reshape(-1, 3)
        if want(q.min(0), q.max(0)): go |= r == k
    M[node][0] = T[~go]; return T[go]
def clip(T, ax, at):         # triangles cut on the plane: (below, above)
    lo, hi = [], []
    for t in T:
        d = t[:, ax] - at
        if (d <= 1e-7).all(): lo.append(t); continue
        if (d >= -1e-7).all(): hi.append(t); continue
        for sgn, out in ((-1, lo), (1, hi)):
            poly = []
            for i in range(3):
                a, c = t[i], t[(i + 1) % 3]; da, dc = d[i] * sgn, d[(i + 1) % 3] * sgn
                if da >= 0: poly.append(a)
                if da * dc < 0: poly.append(a + (c - a) * (da / (da - dc)))
            for i in range(1, len(poly) - 1): out.append(np.array([poly[0], poly[i], poly[i + 1]]))
    return np.array(lo).reshape(-1, 3, 8), np.array(hi).reshape(-1, 3, 8)
PAL = [(28, 28, 30), (150, 152, 156), (176, 137, 66), (150, 34, 28), (62, 62, 66), (92, 90, 86)]; DARK, STEEL, BRASS, RED, GREY, TIN = range(6)
def uv(c): return [(c + 0.5) / len(PAL), 0.5]
def quad(p, c):
    p = np.array(p, 'f8'); nn = np.cross(p[1] - p[0], p[2] - p[0]); nn /= np.linalg.norm(nn); v = [np.concatenate([q, nn, uv(c)]) for q in p]
    return np.array([[v[0], v[1], v[2]], [v[0], v[2], v[3]]])
def box(lo, hi, c, skew=0.0):       # skew: how much further back (z) the top is
    P = lambda x, y, z: (lo[0] if x == 0 else hi[0], lo[1] if y == 0 else hi[1], (lo[2] if z == 0 else hi[2]) + (skew if y else 0))
    F = [[(0,0,1),(1,0,1),(1,1,1),(0,1,1)], [(1,0,0),(0,0,0),(0,1,0),(1,1,0)], [(0,1,1),(1,1,1),(1,1,0),(0,1,0)], [(0,0,0),(1,0,0),(1,0,1),(0,0,1)], [(1,0,1),(1,0,0),(1,1,0),(1,1,1)], [(0,0,0),(0,0,1),(0,1,1),(0,1,0)]]
    return np.concatenate([quad([P(*q) for q in f], c) for f in F])
def tube(x, y, z0, z1, r, c, ends=(True, True), seg=12):
    out = []; A = [2 * np.pi * i / seg for i in range(seg + 1)]
    for a0, a1 in zip(A, A[1:]):
        p = lambda a, z: (x + r * np.cos(a), y + r * np.sin(a), z); q = quad([p(a0, z1), p(a1, z1), p(a1, z0), p(a0, z0)], c)
        if np.dot(q[0, 0, 3:6], [np.cos(a0), np.sin(a0), 0]) < 0: q = q[:, ::-1]; q[:, :, 3:6] *= -1
        out.append(q)
        for z, s, on in ((z0, -1, ends[0]), (z1, 1, ends[1])):
            if on:
                t = [(x, y, z), p(a0, z), p(a1, z)]; t = t if s > 0 else t[::-1]; out.append(np.array([[np.concatenate([q_, [0, 0, s], uv(c)]) for q_ in t]]))
    return np.concatenate(out)
def outline(T, z):            # the convex outline of a cut at z
    q = T[:, :, :3].reshape(-1, 3); P = sorted({(round(x, 5), round(y, 5)) for x, y, w in q if abs(w - z) < 1e-6})
    def half(P):
        h = []
        for p in P:
            while len(h) > 1 and (h[-1][0] - h[-2][0]) * (p[1] - h[-2][1]) - (h[-1][1] - h[-2][1]) * (p[0] - h[-2][0]) <= 1e-9: h.pop()
            h.append(p)
        return h[:-1]
    return half(P) + half(P[::-1])
def prism(H, z0, z1, c, k=1.0):     # H pushed from z0 to z1, k x its size about its middle; z1 None: only a face, towards -z (or +z if k < 0)
    s = 1 if k > 0 else -1; k = abs(k); m = np.mean(H, 0); P = [tuple(m + (np.array(p) - m) * k) for p in H]; out = []
    for i in range(1, len(P) - 1):
        t = [P[0], P[i], P[i + 1]]; t = t[::-1] if s > 0 else t; out.append(np.array([[np.array([x, y, z0, 0, 0, -s, *uv(c)]) for x, y in t]]))
    if z1 is not None:
        for a, b_ in zip(P, P[1:] + P[:1]): out.append(quad([(*a, z0), (*a, z1), (*b_, z1), (*b_, z0)][::-1], c))
    return np.concatenate(out)
NEW = {}      # name -> [(triangles, material or 'pal')]
if kind == 'deagle':
    Y, Z0 = -0.0297, 0.0275; slide = []
    for node in list(M):
        if node.startswith(('Grip', 'Magazine', 'Bore')): continue
        T, m = M[node]; r = islands(T); keep = []; got = []
        for k in set(r):
            q = T[r == k]; lo, hi = q[:, :, :3].reshape(-1, 3).min(0), q[:, :, :3].reshape(-1, 3).max(0)
            # the frame's own: tang, hammer, what sits behind the slide, the lever under it
            if (hi[2] > 0.2375 and lo[2] > 0.22) or hi[1] < Y + 0.004 or hi[2] <= Z0 + 0.006: keep.append(q); continue
            low, up = clip(q, 1, Y); front, back = clip(up, 2, Z0); in_, tail = clip(back, 2, 0.2368); keep += [low, front, tail]; got.append(in_)
        M[node][0] = np.concatenate(keep) if keep else T[:0]
        if got: slide.append((np.concatenate(got), m))
    hammer = take('Parts_black', lambda lo, hi: lo[2] > 0.228 and hi[2] > 0.25)
    allp = np.concatenate([q for q, _ in slide]); F, R = outline(allp, Z0), outline(allp, 0.2368); X = max(p[0] for p in F)
    slide.append((np.concatenate([prism(F, Z0 + 0.0002, None, GREY), prism(R, 0.2362, None, GREY, -0.97), quad([(-X, Y, Z0), (X, Y, Z0), (X, Y, 0.236), (-X, Y, 0.236)], DARK)]), 'pal'))
    NEW['Slide'] = slide; NEW['Hammer'] = [(hammer, M['Parts_black'][1])]
    NEW['Barrel'] = [(np.concatenate([prism([(x * 0.76, Y + (y - Y) * 0.72) for x, y in F], Z0 - 0.002, 0.075, STEEL), prism(F, Z0 - 0.0002, None, GREY, -0.99), quad([(-X, Y - 0.0002, 0.236), (X, Y - 0.0002, 0.236), (X, Y - 0.0002, Z0), (-X, Y - 0.0002, Z0)], DARK)]), 'pal')]
    # its magazine was a base plate only. Not named "mag...": Gun Attachments measures those parts to place its own magazines
    NEW['Magazine_body'] = [(np.concatenate([box((-0.0092, -0.1335, 0.1925), (0.0092, -0.045, 0.229), GREY, -0.010), box((-0.005, -0.0452, 0.182), (0.005, -0.041, 0.211), BRASS)]), 'pal')]
elif kind == 'machine_pistol':
    m = M['Body'][1]; near = lambda a, c: abs(a - c) < 0.0006
    knobs = take('Body', lambda lo, hi: near(lo[0], -0.0193) and near(lo[2], 0.0849) and near(hi[2], 0.0992)); bolt = take('Body', lambda lo, hi: near(lo[2], 0.0949) and near(hi[2], 0.1767)); assert len(knobs) and len(bolt)
    NEW['Bolt'] = [(np.concatenate([knobs, bolt]), m)]
    NEW['Inside'] = [(quad([(-0.0125, -0.0045, 0.19), (0.0125, -0.0045, 0.19), (0.0125, -0.0045, 0.06), (-0.0125, -0.0045, 0.06)], DARK), 'pal')]     # under the bolt: seen once it is back
elif kind == 'homemade_pistol':
    rod = take('Receiver_dark_metal', lambda lo, hi: hi[2] > 0.21); knob = M.pop('Receiver_knurl_metal'); assert len(rod)
    NEW['Striker'] = [(rod, M['Receiver_dark_metal'][1]), (knob[0], knob[1]), (box((-0.0035, 0.0055, 0.165), (0.0035, 0.0145, 0.199), DARK), 'pal')]
elif kind == 'sawn_off':
    m = M['Body'][1]
    br = take('Body', lambda lo, hi: lo[2] < 0.36 and hi[2] < 0.3587 and lo[1] > -0.021 or (hi[2] < 0.3587 and lo[2] < 0.04)); fence = None
    # the open breech: a dark end with the two chambers in it
    ends = [quad([(-0.0315, -0.0165, 0.3580), (0.0315, -0.0165, 0.3580), (0.0315, 0.0155, 0.3580), (-0.0315, 0.0155, 0.3580)], GREY)]
    for x in (-0.0148, 0.0148): ends.append(tube(x, 0.0, 0.3575, 0.3584, 0.0112, DARK, (False, True)))
    NEW['Barrels'] = [(br, m), (np.concatenate(ends), 'pal')]
    sh = []
    for x in (-0.0148, 0.0148): sh += [tube(x, 0.0, 0.300, 0.3465, 0.0096, RED), tube(x, 0.0, 0.3465, 0.3575, 0.0099, BRASS), tube(x, 0.0, 0.3575, 0.3590, 0.0112, BRASS)]
    NEW['Cartridges'] = [(np.concatenate(sh), 'pal')]
# ---- written anew: images and materials as they were, meshes from the triangles
def png(px):
    raw = b''.join(b'\0' + bytes(c for q in px for c in q) for _ in range(2)); ch = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    return b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', len(px), 2, 8, 2, 0, 0, 0)) + ch(b'IDAT', zlib.compress(raw)) + ch(b'IEND', b'')
blob = bytearray(); views = []; accs = []
def view(data, target=None):
    while len(blob) % 4: blob.append(0)
    views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(data), **({'target': target} if target else {})}); blob.extend(data); return len(views) - 1
for im in j.get('images', []): v = j['bufferViews'][im['bufferView']]; o = v.get('byteOffset', 0); im['bufferView'] = view(B[o:o + v['byteLength']])
j.setdefault('samplers', []).append({'magFilter': 9728, 'minFilter': 9728}); j.setdefault('images', []).append({'mimeType': 'image/png', 'bufferView': view(png(PAL)), 'name': 'moving_parts'})
j.setdefault('textures', []).append({'sampler': len(j['samplers']) - 1, 'source': len(j['images']) - 1})
j.setdefault('materials', []).append({'name': 'moving_parts', 'pbrMetallicRoughness': {'baseColorTexture': {'index': len(j['textures']) - 1}, 'metallicFactor': 0.0, 'roughnessFactor': 0.9}}); PALM = len(j['materials']) - 1
def prim(T, m):
    bare = not T[:, :, 3:6].any()      # no normals in the original: none here either (Godot makes them)
    V, inv = np.unique(np.round(T.reshape(-1, 8), 6), axis=0, return_inverse=True); V = V.astype('f4'); at = {}
    for name, c0, c1, ty in (('POSITION', 0, 3, 'VEC3'), ('NORMAL', 3, 6, 'VEC3'), ('TEXCOORD_0', 6, 8, 'VEC2')):
        if bare and c0 == 3: continue
        d = np.ascontiguousarray(V[:, c0:c1])
        if ty == 'VEC3' and c0 == 3: d = d / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9)
        a = {'bufferView': view(d.astype('f4').tobytes(), 34962), 'componentType': 5126, 'count': len(V), 'type': ty}
        if c0 == 0: a['min'] = [float(x) for x in d.min(0)]; a['max'] = [float(x) for x in d.max(0)]
        accs.append(a); at[name] = len(accs) - 1
    accs.append({'bufferView': view(inv.ravel().astype('u4').tobytes(), 34963), 'componentType': 5125, 'count': inv.size, 'type': 'SCALAR'})
    return {'attributes': at, 'indices': len(accs) - 1, **({'material': PALM if m == 'pal' else m} if m is not None else {})}
home = next((x for x in j['nodes'] if any('mesh' in j['nodes'][c] for c in x.get('children', []))), None); names = {x['name']: x for x in j['nodes'] if 'mesh' in x}; meshes = []
for name, x in names.items():
    if name in M and len(M[name][0]): meshes.append({'name': name, 'primitives': [prim(*M[name])]}); x['mesh'] = len(meshes) - 1
    else: del x['mesh']
for name, ps in NEW.items():
    ps = [p for p in ps if len(p[0])]; meshes.append({'name': name, 'primitives': [prim(*p) for p in ps]}); j['nodes'].append({'name': name, 'mesh': len(meshes) - 1})
    (home.setdefault('children', []) if home else j['scenes'][j.get('scene', 0)]['nodes']).append(len(j['nodes']) - 1)
    q = np.concatenate([p[0] for p in ps])[:, :, :3].reshape(-1, 3); print('  ', name, sum(len(p[0]) for p in ps), 'triangles', q.min(0).round(4), q.max(0).round(4))
while len(blob) % 4: blob.append(0)
j['asset'].setdefault('extras', {})['note'] = 'moving parts cut free (tools/build_moving_parts.py)'
j.update(meshes=meshes, bufferViews=views, accessors=accs, buffers=[{'byteLength': len(blob)}]); js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
open(dst, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(blob)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(blob), 0x004E4942) + bytes(blob)); print(kind, len(b), '->', 28 + len(js) + len(blob), 'bytes')
