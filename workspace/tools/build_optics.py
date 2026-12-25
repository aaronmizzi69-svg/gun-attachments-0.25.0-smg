#!/usr/bin/env python3
"""0.35.0: the six optics (and the LMG's riser) modelled again. build_optics.py <out dir>, then paint_model.py on each.
Real metres; the mount's bottom middle at the origin, +Z forward, +Y up, +X the gun's left (the side you see from the hip).
Kept from the old models: length, where the mount sits, the height you look along ("eye")."""
import sys, os, io, math, json, struct
import numpy as np
from manifold3d import Manifold as M, CrossSection as C, OpType
from PIL import Image, ImageDraw, ImageFont
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); pi = math.pi
def PG(p):      # a shape from its outline, whichever way round it was written
    p = np.array(p, float); x, y = p.T; return C(p if (x * np.roll(y, -1) - y * np.roll(x, -1)).sum() > 0 else p[::-1])
def box(x0, x1, y0, y1, z0, z1, c=0.0006):       # edges cut off by c
    a = np.array([x0, y0, z0]); b = np.array([x1, y1, z1]); c = min(c, (b - a).min() * 0.45); parts = []
    for k in range(3):
        s = np.full(3, c); s[k] = 0; parts.append(M.cube(tuple(b - a - 2 * s)).translate(tuple(a + s)))
    return M.batch_hull(parts)
def rev(prof, n=44): return PG(prof).revolve(n)       # [(r, z)...] round the z axis
def cyl(r, z0, z1, c=0.0005, n=36): c = min(c, r * 0.4, (z1 - z0) * 0.4); return rev([(0, z0), (r - c, z0), (r, z0 + c), (r, z1 - c), (r - c, z1), (0, z1)], n)
def poly(pts, z0, z1, c=0.0): 
    return slab(PG(pts), z0, z1, c)
def slab(s, z0, z1, c=0.0):      # a flat shape pushed along z, its end edges cut off by c (round convex shapes only)
    if c <= 0: return s.extrude(z1 - z0).translate((0, 0, z0))
    i = s.offset(-c); return M.batch_hull([s.extrude(z1 - z0 - 2 * c).translate((0, 0, z0 + c)), i.extrude(z1 - z0).translate((0, 0, z0))])
def rr(x0, x1, y0, y1, r, n=20): return C.square((x1 - x0 - 2 * r, y1 - y0 - 2 * r)).translate((x0 + r, y0 + r)).offset(r, quality=n)
def gear(r, d, n, z0, z1, c=0.0004):      # a knurled ring or cap
    p = [(rr_ * math.cos(a), rr_ * math.sin(a)) for i in range(n) for rr_, a in ((r, 2 * pi * (i + 0.05) / n), (r, 2 * pi * (i + 0.5) / n), (r - d, 2 * pi * (i + 0.62) / n), (r - d, 2 * pi * (i + 0.93) / n))]
    return PG(p).extrude(z1 - z0).translate((0, 0, z0)) ^ cyl(r, z0, z1, c + d * 0.6, 48)
def to_x(m, s=1): return m.rotate((0, 90 * s, 0))        # +z -> +x (s=1), -x (s=-1)
def to_y(m): return m.rotate((-90, 0, 0))                 # +z -> +y
def hexs(r, z0, z1): return M.cylinder(z1 - z0, r, r, 6).translate((0, 0, z0))
def screw(r, h, hole=0.52): return cyl(r, 0, h, r * 0.16, 28) - hexs(r * hole, h - h * 0.55, h + 0.001)         # sticks out along +z
def slot(r, h): return cyl(r, 0, h, r * 0.14, 28) - M.cube((r * 3, r * 0.32, h), True).translate((0, 0, h))
def U(*a): return M.batch_boolean([x for x in a], OpType.Add)
def ring(ro, ri, z0, z1, c=0.0004, n=44): return rev([(ri, z0), (ro - c, z0), (ro, z0 + c), (ro, z1 - c), (ro - c, z1), (ri, z1)], n)
def lens(r, z, bulge, n=32): k = 4; return rev([(0, z - 0.0002)] + [(r * i / k, z - 0.0002) for i in range(1, k + 1)] + [(r * i / k, z + bulge * (1 - (i / k) ** 2)) for i in range(k, -1, -1)], n) if bulge > 0 else rev([(0, z + 0.0002), ] + [(r * i / k, z + bulge * (1 - (i / k) ** 2)) for i in range(0, k + 1)][::1] + [(r, z + 0.0002)], n)
FN = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def text(lines, w, h, bg, fg=(196, 198, 200)):
    k = 24; im = Image.new('RGB', (int(w * 1000 * k), int(h * 1000 * k)), tuple(int(255 * b) for b in bg)); d = ImageDraw.Draw(im); n = len(lines)
    for i, t in enumerate(lines):
        s = int(im.height / n * 0.92); f = ImageFont.truetype(FN, s)
        while f.getlength(t) > im.width * 0.96: s -= 1; f = ImageFont.truetype(FN, s)
        d.text((im.width / 2, im.height * (i + 0.5) / n), t, font=f, fill=fg, anchor='mm')
    return im
class Decal:      # a small flat picture: middle, right and up directions as you read it
    def __init__(s, im, at, right, up, w, h): s.im, s.at, s.r, s.u, s.w, s.h = im, *map(np.array, (at, right, up)), w, h
STEEL = ('steel_metal', (0.27, 0.275, 0.29)); BLACK = ('black_metal', (0.215, 0.22, 0.235)); DARK = ('dark_poly', (0.15, 0.153, 0.165)); IN = ('inside_hole', (0.06, 0.062, 0.07)); POLY = ('body_poly', (0.17, 0.172, 0.18)); RUB = ('rubber', (0.10, 0.10, 0.105)); KN = ('cap_knurl', (0.19, 0.193, 0.205)); BR = ('brass', (0.62, 0.50, 0.27))
TAN = ('tan_metal', (0.44, 0.375, 0.275)); RED = ('red', (0.62, 0.10, 0.07)); FIB = ('lens', (0.95, 0.13, 0.06))
G = lambda c, a: ('sightglass', c, a)
def lin(c): return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
def write(name, parts):
    blob = bytearray(); J = dict(asset=dict(version='2.0', generator='Gun Attachments build_optics.py'), scene=0, scenes=[{'nodes': []}], nodes=[], meshes=[], materials=[], accessors=[], bufferViews=[], images=[], textures=[]); mats = {}
    def view(b): 
        while len(blob) % 4: blob.append(0)
        J['bufferViews'].append(dict(buffer=0, byteOffset=len(blob), byteLength=len(b))); blob.extend(b); return len(J['bufferViews']) - 1
    def acc(a, ty, ct): d = dict(bufferView=view(a.tobytes()), componentType=ct, count=len(a), type=ty); (d.update(min=[float(x) for x in a.min(0)], max=[float(x) for x in a.max(0)]) if ty == 'VEC3' else 0); J['accessors'].append(d); return len(J['accessors']) - 1
    tris = 0
    for i, (nm, m, mat) in enumerate(parts):
        uv = None
        if isinstance(m, Decal):
            x, y = m.r * m.w / 2, m.u * m.h / 2; v = np.array([m.at - x - y, m.at + x - y, m.at + x + y, m.at - x + y]); f = np.array([[0, 1, 2], [0, 2, 3]]); uv = np.array([[0, 1], [1, 1], [1, 0], [0, 0]], 'f4'); b = io.BytesIO(); m.im.save(b, 'PNG')
            J['images'].append(dict(mimeType='image/png', bufferView=view(b.getvalue()))); J['textures'].append(dict(source=len(J['images']) - 1)); J['materials'].append(dict(name='decal', pbrMetallicRoughness=dict(baseColorTexture=dict(index=len(J['textures']) - 1), metallicFactor=0.0))); mi = len(J['materials']) - 1
        else:
            assert m.status().name == 'NoError' and m.num_tri() > 0, (name, nm); q = m.simplify(2e-5).to_mesh(); v = q.vert_properties[:, :3]; f = q.tri_verts
            if mat not in mats:
                g = mat[0] == 'sightglass'; J['materials'].append(dict(name=mat[0], pbrMetallicRoughness=dict(baseColorFactor=lin(mat[1]) + [mat[2] if g else 1.0], metallicFactor=0.2 if g else 0.0, roughnessFactor=0.1 if g else 0.6), **(dict(alphaMode='BLEND', doubleSided=True) if g else {}))); mats[mat] = len(J['materials']) - 1
            mi = mats[mat]
        v = np.asarray(v, 'f4'); f = np.asarray(f, 'u4'); a = dict(POSITION=acc(v, 'VEC3', 5126)); tris += len(f)
        if uv is not None: a['TEXCOORD_0'] = acc(uv, 'VEC2', 5126)
        J['meshes'].append(dict(name=nm, primitives=[dict(attributes=a, indices=acc(f.reshape(-1, 1), 'SCALAR', 5125), material=mi)])); J['nodes'].append(dict(name=nm, mesh=i)); J['scenes'][0]['nodes'].append(i)
    for k in ('images', 'textures'): 
        if not J[k]: del J[k]
    while len(blob) % 4: blob.append(0)
    J['buffers'] = [dict(byteLength=len(blob))]; t = json.dumps(J).encode(); t += b' ' * (-len(t) % 4)
    open(f'{OUT}/{name}.glb', 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(blob)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(blob), b'BIN\0') + bytes(blob)); print(name, tris, 'triangles', len(parts), 'parts')
L, UP = (0, 0, -1), (0, 1, 0)          # how writing on the gun's left side runs
def clamp(z0, z1, top, half=0.0135, nuts=2, lever=False):      # the rail clamp every mount stands on
    b = box(-half, half, 0, top, z0, z1, 0.0009) - box(-0.0085, 0.0085, -0.001, 0.0016, z0 - 0.01, z1 + 0.01, 0)
    jaw = box(half - 0.0008, half + 0.0022, 0, top * 0.72, z0 + 0.003, z1 - 0.003, 0.0009); hard = []
    for i in range(nuts):
        z = (z0 + z1) / 2 + (i - (nuts - 1) / 2) * (z1 - z0) * 0.5
        hard += [to_x(screw(min(0.0036, top * 0.42), 0.0026)).translate((half + 0.002, top * 0.42, z)), to_x(cyl(0.0026, 0, 0.0016, 0.0004, 20), -1).translate((-half, top * 0.42, z))]
    for z in np.arange(z0 + 0.006, z1 - 0.004, 0.006): b -= box(-half - 0.001, -half + 0.0005, top * 0.2, top * 0.85, z, z + 0.0022, 0)
    return U(b, jaw), U(*hard)
# ---------------------------------------------------------------- reflex: open window in a one-piece hood, slim deck
def reflex():
    e = 0.024; hood = slab(rr(-0.0142, 0.0142, 0.006, 0.0372, 0.0042), 0.0052, 0.0190, 0.0009)
    deck = M.batch_hull([box(-0.0135, 0.0135, 0.004, 0.0126, -0.023, 0.012, 0.0014), box(-0.0118, 0.0118, 0.004, 0.0138, -0.0195, 0.012, 0.0010)])
    cheeks = [M.batch_hull([box(s * 0.0128 - 0.0013, s * 0.0128 + 0.0013, 0.008, 0.0290, 0.0045, 0.012, 0.0006), box(s * 0.0122 - 0.0012, s * 0.0122 + 0.0012, 0.008, 0.0130, -0.0125, 0.0, 0.0006)]) for s in (-1, 1)]
    win = slab(rr(-0.0116, 0.0116, 0.0146, 0.0346, 0.0032), -0.03, 0.03); flare = M.batch_hull([slab(rr(-0.0116, 0.0116, 0.0146, 0.0346, 0.0032), 0.0065, 0.0066), slab(rr(-0.0127, 0.0127, 0.0143, 0.0357, 0.0036), 0.0049, 0.0050)])
    base = box(-0.0138, 0.0138, 0, 0.0058, -0.0215, 0.0205, 0.0011) - box(-0.0085, 0.0085, -0.001, 0.0014, -0.05, 0.05, 0)
    body = U(hood, deck, *cheeks) - win - flare - box(-0.0062, 0.0062, 0.0118, 0.03, -0.0166, -0.0070, 0.0004)
    for i in range(6): body -= box(-0.0090, 0.0090, 0.0364, 0.04, 0.0068 + i * 0.0019, 0.0077 + i * 0.0019, 0)
    for s in (-1, 1): body -= box(s * 0.0142 - 0.0007, s * 0.0142 + 0.0007, 0.0175, 0.0315, 0.0088, 0.0158, 0)
    em = M.batch_hull([box(-0.0036, 0.0036, 0.0112, 0.0128, -0.0158, -0.0085, 0.0003), box(-0.0030, 0.0030, 0.0112, 0.0142, -0.0125, -0.0088, 0.0003)])
    dot = cyl(0.0008, 0, 0.0004, 0.0001, 16).translate((0, 0.0128, -0.0089))
    btn = U(to_x(cyl(0.0024, 0, 0.0012, 0.0003, 28)).translate((0.0129, 0.0094, -0.0030)), to_x(cyl(0.0024, 0, 0.0012, 0.0003, 28)).translate((0.0129, 0.0094, -0.0100)))
    scr = U(*[to_y(screw(0.0021, 0.0011)).translate((x, 0.0133, -0.0178)) for x in (-0.0085, 0.0085)], to_y(slot(0.0016, 0.0010)).translate((0.0088, 0.0133, -0.0035)), to_x(slot(0.0019, 0.0010), -1).translate((-0.0131, 0.0094, -0.004)), to_x(screw(0.0026, 0.0016)).translate((0.0134, 0.0029, 0.0125)), to_x(screw(0.0026, 0.0016)).translate((0.0134, 0.0029, -0.0135)))
    seal = slab(rr(-0.0121, 0.0121, 0.0141, 0.0351, 0.0035), 0.0105, 0.0135) - slab(rr(-0.0114, 0.0114, 0.0148, 0.0344, 0.0030), -0.03, 0.03)
    write('reflex', [('body', body, BLACK), ('mount', base, DARK), ('emitter', em, IN), ('dot', dot, FIB), ('buttons', btn, RUB), ('screws', scr, STEEL), ('seal', seal, IN),
        ('label', Decal(text(['RX-3'], 0.010, 0.0038, BLACK[1]), (0.01392, 0.0031, -0.0005), L, UP, 0.0110, 0.0036), None), ('glass', slab(rr(-0.0117, 0.0117, 0.0145, 0.0347, 0.0032), 0.0116, 0.0122), G((0.55, 0.75, 0.85), 0.10))])
# ---------------------------------------------------------------- red dot: a tube sight in a ring mount
def red_dot():
    e = 0.044; t = lambda m: m.translate((0, e, 0)); ri = 0.0160
    tube = rev([(ri, -0.046), (0.0184, -0.046), (0.0188, -0.0455), (0.0188, -0.0375), (0.0180, -0.0362), (0.0176, -0.034), (0.0176, 0.030), (0.0181, 0.0330), (0.0190, 0.0350), (0.0190, 0.0515), (0.0186, 0.052), (0.0172, 0.052), (0.0166, 0.0475), (ri, 0.0470)], 48)
    for z in (-0.0300, 0.0268): tube -= ring(0.02, 0.0171, z, z + 0.0009, 0, 48)
    inner = rev([(0.01595, -0.0452), (0.0163, -0.0452), (0.0163, 0.0465), (0.01595, 0.0465)] , 48)
    for z in np.arange(-0.0380, 0.040, 0.0110): inner = U(inner, ring(0.0162, 0.01568, z, z + 0.0008, 0, 48))
    rings = U(gear(0.0196, 0.0007, 40, -0.0445, -0.0385), gear(0.0197, 0.0007, 40, 0.0380, 0.0440)) - cyl(0.0170, -0.06, 0.06, 0)
    tw = U(rev([(0, 0), (0.0088, 0), (0.0088, 0.0168), (0.0080, 0.0180), (0, 0.0180)], 40)) - cyl(0.0171, -0.03, 0.03, 0, 48).rotate((90, 0, 0)).translate((0, 0, 0)) 
    hub = U(to_y(tw).translate((0, 0, 0.004)), to_x(tw, -1).translate((0, 0, 0.004))); hub = t(hub - cyl(0.0171, -0.05, 0.05, 0, 48))
    cap = U(gear(0.0076, 0.0006, 26, 0.0178, 0.0236), cyl(0.0060, 0.0230, 0.0243, 0.0004, 32)) - box(-0.0045, 0.0045, -0.0006, 0.0006, 0.0237, 0.03, 0)
    caps = t(U(to_y(cap).translate((0, 0, 0.004)), to_x(cap, -1).translate((0, 0, 0.004))))
    batt = t(to_x(U(rev([(0, 0), (0.0082, 0), (0.0082, 0.0174), (0, 0.0174)], 40), gear(0.0079, 0.0006, 22, 0.0172, 0.0215)) - box(-0.005, 0.005, -0.0007, 0.0007, 0.0208, 0.03, 0)).translate((0, 0, 0.004)) - cyl(0.0171, -0.05, 0.05, 0, 48))
    strap = t(ring(0.0202, 0.0174, -0.0215, -0.0085, 0.0008, 48)); ear = box(-0.0060, 0.0060, 0.0625, 0.0685, -0.0212, -0.0088, 0.0008); strap2 = U(strap, ear) - box(-0.02, 0.02, 0.0652, 0.0660, -0.03, 0, 0)
    post = M.batch_hull([box(-0.0125, 0.0125, 0.0085, 0.0100, -0.0235, 0.0145, 0.0006), box(-0.0080, 0.0080, 0.0245, 0.0285, -0.0215, 0.0010, 0.0008)]) - t(cyl(0.0174, -0.05, 0.05, 0, 48)); post -= box(-0.02, 0.02, 0.0135, 0.0205, -0.0145, -0.0030, 0.0008)
    foot, nuts = clamp(-0.0255, 0.0175, 0.0098)
    ss = U(nuts, *[to_y(screw(0.0019, 0.0014)).translate((x, 0.0683, z)) for x in (-0.0035, 0.0035) for z in (-0.0182, -0.0118)])
    write('red_dot', [('tube', t(tube), BLACK), ('inside', t(inner), IN), ('rings', t(rings), RUB), ('turrets', hub, BLACK), ('caps', caps, KN), ('battery', batt, DARK), ('strap', strap2, DARK), ('mount', U(post, foot), DARK), ('bolts', ss, STEEL),
        ('glass', t(U(lens(0.0165, 0.0452, 0.0012), lens(0.0159, -0.0432, 0.0))) , G((0.55, 0.75, 0.85), 0.10))])
# ---------------------------------------------------------------- holographic: a big window under a steel hood
def holographic():
    e = 0.034
    low = M.batch_hull([box(-0.0168, 0.0168, 0.0070, 0.0180, -0.046, 0.040, 0.0016), box(-0.0150, 0.0150, 0.0070, 0.0200, -0.0400, 0.046, 0.0012)])
    win = lambda z0, z1, g=0.0: slab(rr(-0.0156 - g, 0.0156 + g, 0.0208 - g, 0.0472 + g, 0.0036 + g), z0, z1)
    hood = slab(rr(-0.0196, 0.0196, 0.0120, 0.0528, 0.0062, 28), -0.0345, 0.0185, 0.0010) - win(-0.1, 0.1) - M.batch_hull([win(-0.0352, -0.0351, 0.0016), win(-0.0325, -0.0324)]) - M.batch_hull([win(0.0191, 0.0192, 0.0016), win(0.0165, 0.0166)])
    core = slab(rr(-0.0181, 0.0181, 0.0100, 0.0502, 0.0050, 28), -0.0300, 0.0150) - win(-0.1, 0.1, -0.0003)
    for s in (-1, 1): hood -= slab(rr(-0.0200, 0.0052, 0.0250, 0.0430, 0.0030), -0.004, 0.004).rotate((0, 90, 0)).translate((s * 0.0196, 0, -0.0115)) 
    hood -= box(-0.0110, 0.0110, 0.0518, 0.06, -0.0290, 0.0130, 0.0003); rib = U(*[box(-0.0108, 0.0108, 0.0505, 0.0525, z, z + 0.0016, 0.0002) for z in np.arange(-0.0280, 0.0125, 0.0034)])
    btn = U(*[M.batch_hull([box(x - 0.0040, x + 0.0040, 0.0100, 0.0166, -0.0476, -0.0450, 0.0007)]) for x in (-0.0060, 0.0060)]); plate = box(-0.0125, 0.0125, 0.0082, 0.0186, -0.0466, -0.0440, 0.0008)
    arrows = U(*[poly([(x - 0.0019, 0.0122), (x + 0.0019, 0.0122), (x, 0.0146)] if x < 0 else [(x - 0.0019, 0.0146), (x + 0.0019, 0.0146), (x, 0.0122)], -0.0480, -0.0474) for x in (-0.0060, 0.0060)])
    cap = to_x(U(gear(0.0066, 0.0006, 24, 0, 0.0052), cyl(0.0050, 0.0048, 0.0060, 0.0004, 32)) - box(-0.004, 0.004, -0.0006, 0.0006, 0.0054, 0.01, 0), -1).translate((-0.0158, 0.0135, 0.0300)); tube_ = to_x(cyl(0.0074, 0, 0.0335, 0.0010, 40), 1).translate((-0.0165, 0.0132, 0.0300)) 
    foot, nuts = clamp(-0.030, 0.034, 0.0085, 0.0140, 1)
    lev = U(to_x(cyl(0.0048, 0, 0.0030, 0.0005, 32)).translate((0.0156, 0.0042, -0.018)), M.batch_hull([box(0.0162, 0.0186, 0.0012, 0.0070, -0.021, -0.016, 0.0006), box(0.0166, 0.0190, 0.0020, 0.0056, 0.0020, 0.0065, 0.0006)]))
    sc = U(nuts, *[to_x(slot(0.0022, 0.0009), s).translate((s * 0.0190, y, z)) for s in (-1, 1) for y, z in ((0.0165, -0.030), (0.0165, 0.0135), (0.0478, -0.0290), (0.0478, 0.0130))], to_x(slot(0.0026, 0.0010), -1).translate((-0.0163, 0.0130, -0.0200)), to_x(slot(0.0026, 0.0010), -1).translate((-0.0163, 0.0130, -0.0100)))
    write('holographic', [('body', U(low, tube_), POLY), ('hood', hood, BLACK), ('frame', core, IN), ('ribs', rib, BLACK), ('rear', plate, RUB), ('buttons', btn, POLY), ('arrows', arrows, STEEL), ('cap', cap, KN), ('mount', foot, DARK), ('lever', lev, STEEL), ('bolts', sc, STEEL),
        ('label', Decal(text(['HOLO 65'], 0.02, 0.0045, POLY[1]), (0.01686, 0.0134, -0.0060), L, UP, 0.0220, 0.0050), None),
        ('glass', U(win(0.0110, 0.0118, 0.0004), win(-0.0278, -0.0270, 0.0004)), G((0.55, 0.75, 0.85), 0.08))])
# ---------------------------------------------------------------- ACOG: a cast body, a wide front bell, a lit fibre on top
def acog():
    e = 0.032; t = lambda m: m.translate((0, e, 0)); 
    bell = rev([(0, 0.020), (0.0165, 0.020), (0.0190, 0.030), (0.0218, 0.044), (0.0225, 0.050), (0.0225, 0.0765), (0.0219, 0.078), (0.0207, 0.078), (0.0203, 0.0765), (0.0203, 0.0700), (0, 0.0700)], 48)
    mid = M.batch_hull([slab(rr(-0.0152, 0.0152, -0.0170, 0.0165, 0.0055), -0.030, 0.012, 0.001), slab(C.circle(0.0165, 48), 0.022, 0.024)]); neck = M.batch_hull([slab(rr(-0.0150, 0.0150, -0.0160, 0.0160, 0.0060), -0.031, -0.029), slab(C.circle(0.0158, 48), -0.048, -0.046)])
    eye_ = rev([(0, -0.0500), (0.0158, -0.0500), (0.0158, -0.0470), (0, -0.0470)], 48); oc = rev([(0, -0.0650), (0.0145, -0.0650), (0.0145, -0.0710), (0.0162, -0.0710), (0.0170, -0.0700), (0.0170, -0.0490), (0.0160, -0.0475), (0, -0.0475)][::-1], 48)
    body = U(bell, mid, neck, eye_, oc)
    for z in (0.0560, 0.0605): body -= ring(0.024, 0.0216, z, z + 0.0012, 0, 48)
    cup = rev([(0.0142, -0.0800), (0.0180, -0.0800), (0.0187, -0.0790), (0.0184, -0.0700), (0.0176, -0.0640), (0.0166, -0.0640), (0.0166, -0.0705), (0.0142, -0.0705)], 48)
    for z in (-0.0765, -0.0735): cup -= ring(0.02, 0.0177, z, z + 0.0010, 0, 48)
    spine = M.batch_hull([box(-0.0062, 0.0062, 0.0130, 0.0212, -0.0290, 0.0180, 0.0010), box(-0.0052, 0.0052, 0.0130, 0.0262, 0.0400, 0.0480, 0.0010)]) - to_y(M.cube((0.0001, 0.0001, 0.0001)))
    groove = M.batch_hull([M.cylinder(0.0001, 0.0024, 0.0024, 16).translate((0, 0.0218, -0.0240)), M.cylinder(0.0001, 0.0024, 0.0024, 16).translate((0, 0.0262, 0.0440))]); fib = M.batch_hull([M.cylinder(0.0002, 0.0018, 0.0018, 16).translate((0, 0.0214, -0.0236)), M.cylinder(0.0002, 0.0018, 0.0018, 16).translate((0, 0.0256, 0.0436))])
    body = U(body, spine) - groove
    hub = rev([(0, 0), (0.0076, 0), (0.0076, 0.0186), (0.0070, 0.0194), (0, 0.0194)], 40); hubs = U(to_y(hub).translate((0, 0, -0.0120)) ^ box(-1, 1, 0, 0.0205, -1, 1, 0), to_x(hub, -1).translate((0, 0, -0.0120)), )
    cap = U(gear(0.0070, 0.0006, 24, 0.0192, 0.0246), cyl(0.0055, 0.0240, 0.0254, 0.0004, 32)) - box(-0.004, 0.004, -0.0006, 0.0006, 0.0247, 0.03, 0); caps = to_x(cap, -1).translate((0, 0, -0.0120))
    foot, nuts = clamp(-0.0350, 0.0350, 0.0090); post = M.batch_hull([box(-0.0100, 0.0100, 0.0080, 0.0092, -0.0320, 0.0280, 0.0004), box(-0.0085, 0.0085, 0.0150, 0.0185, -0.0270, 0.0190, 0.0006)]); post -= box(-0.02, 0.02, 0.0100, 0.0140, -0.0130, 0.0060, 0.0005)
    knob = U(*[to_x(gear(0.0062, 0.0007, 18, 0, 0.0060)).translate((0.0150, 0.0045, z)) for z in (-0.0175, 0.0175)])
    back = U(cyl(0.0202, 0.0690, 0.0712, 0, 48), cyl(0.0141, -0.0712, -0.0690, 0, 48))
    write('acog', [('body', t(body), BLACK), ('eyecup', t(cup), RUB), ('fibre_rod', t(fib), FIB), ('turrets', t(hubs), BLACK), ('caps', t(caps), KN), ('mount', U(foot, post), DARK), ('bolt', nuts, STEEL), ('knobs', knob, KN), ('inside', t(back), IN),
        ('label', Decal(text(['4x32 COMBAT'], 0.03, 0.0044, BLACK[1]), (0.01532, 0.0345, -0.0090), L, UP, 0.0300, 0.0044), None),
        ('glass', t(U(lens(0.0203, 0.0722, 0.0030), lens(0.0141, -0.0724, -0.0020))), G((0.30, 0.42, 0.75), 0.30))])
# ---------------------------------------------------------------- sniper scope: a long 34 mm tube in two rings
def sniper_scope():
    e = 0.046; t = lambda m: m.translate((0, e, 0)); r = 0.0140
    body = rev([(0, -0.1580), (0.0190, -0.1580), (0.0190, -0.1610), (0.0204, -0.1650), (0.0212, -0.1640), (0.0212, -0.1370), (0.0205, -0.1300), (0.0205, -0.1150), (0.0190, -0.1050), (r + 0.0010, -0.0880), (r, -0.0860), (r, 0.0580), (r + 0.0010, 0.0610), (0.0225, 0.1010), (0.0250, 0.1100), (0.0262, 0.1120), (0.0262, 0.1630), (0.0255, 0.1650), (0.0243, 0.1650), (0.0240, 0.1620), (0.0240, 0.1540), (0, 0.1540)][::1], 48)
    if body.volume() < 0: raise SystemExit('inside out')
    for z in (0.1160, 0.1200, 0.1560): body -= ring(0.03, 0.0255, z, z + 0.0012, 0, 48)
    body -= ring(0.03, 0.0205, -0.1345, -0.1335, 0, 48)
    sad = slab(rr(-0.0178, 0.0178, -0.0168, 0.0178, 0.0055), -0.0215, 0.0065, 0.0012)
    zoom = U(gear(0.0214, 0.0008, 44, -0.1300, -0.1160), box(-0.0022, 0.0022, 0.0190, 0.0262, -0.1290, -0.1170, 0.0008)); foc = gear(0.0222, 0.0008, 44, -0.1590, -0.1440)
    hub = rev([(0, 0), (0.0098, 0), (0.0098, 0.0205), (0.0090, 0.0214), (0, 0.0214)], 44); cap = U(gear(0.0092, 0.0007, 32, 0.0216, 0.0300, 0.0005), cyl(0.0080, 0.0290, 0.0312, 0.0005, 40)) - box(-0.006, 0.006, -0.0007, 0.0007, 0.0305, 0.04, 0)
    z = -0.0075; hubs = U(to_y(hub), to_x(hub, -1), to_x(hub)).translate((0, 0, z)); caps = U(to_y(cap), to_x(cap, -1), to_x(cap)).translate((0, 0, z)); marks = U(*[rev([(0.00985, 0), (0.0101, 0), (0.0101, 0.0030 if i % 3 else 0.0046), (0.00985, 0.0030 if i % 3 else 0.0046)], 24) ^ box(0, 0.02, -0.0003, 0.0003, -1, 1, 0).rotate((0, 0, i * 15)) for i in range(24)])
    marks = to_y(marks.translate((0, 0, 0.0155))).translate((0, 0, z)); rings, sc = [], []
    for zc in (-0.0640, 0.0440):
        q = ring(0.0182, r - 0.0002, zc - 0.0085, zc + 0.0085, 0.0008, 48); ear = box(-0.0222, 0.0222, -0.0048, 0.0048, zc - 0.0085, zc + 0.0085, 0.0010) - cyl(r - 0.0002, -1, 1, 0, 48); q = U(q, ear) - box(-0.03, 0.03, -0.0004, 0.0004, zc - 0.02, zc + 0.02, 0); rings.append(t(q))
        rings.append(M.batch_hull([box(-0.0140, 0.0140, 0.0085, 0.0100, zc - 0.0110, zc + 0.0110, 0.0006), box(-0.0110, 0.0110, e - 0.0165, e - 0.0135, zc - 0.0085, zc + 0.0085, 0.0008)]) - t(cyl(r - 0.0002, -1, 1, 0, 48)) - box(-0.03, 0.03, 0.0150, 0.0240, zc - 0.0045, zc + 0.0045, 0.0008))
        f_, n_ = clamp(zc - 0.0125, zc + 0.0125, 0.0095, nuts=1); rings.append(f_); sc.append(n_); sc += [t(to_y(screw(0.0022, 0.0016)).translate((x, 0.0044, zc + d))) for x in (-0.0196, 0.0196) for d in (-0.0048, 0.0048)]
    back = U(cyl(0.0238, 0.1530, 0.1552, 0, 48), cyl(0.0189, -0.1592, -0.1570, 0, 48))
    write('sniper_scope', [('body', t(U(body, sad)), BLACK), ('zoom', t(zoom), RUB), ('focus', t(foc), RUB), ('turrets', t(hubs), BLACK), ('caps', t(caps), KN), ('marks', t(marks), ('mark_metal', (0.75, 0.75, 0.74))), ('rings', U(*rings), DARK), ('ring_screws', U(*sc), STEEL), ('inside', t(back), IN),
        ('label', Decal(text(['8x56  TACTICAL'], 0.04, 0.005, BLACK[1]), (0.02635, 0.046, 0.1390), L, UP, 0.0280, 0.0036), None),
        ('glass', t(U(lens(0.0240, 0.1562, 0.0036), lens(0.0189, -0.1603, -0.0024))), G((0.30, 0.42, 0.75), 0.30))])
# ---------------------------------------------------------------- home-made: a dented tin pipe on a bent scrap bracket
def homemade_scope():
    e = 0.032; rng = np.random.default_rng(5); t = lambda m: m.translate((0, e, 0)); ro, ri = 0.0142, 0.0128
    seg, zs = 40, np.linspace(-0.062, 0.062, 26); a = np.linspace(0, 2 * pi, seg, endpoint=False)
    def shell(r, dent):
        P = []
        for z in zs:
            w = r + (0.00035 * np.sin(a * 2 + z * 60) + 0.00018 * np.sin(a * 5 - z * 170)) 
            for az, zz, d, s in ((0.7, 0.034, 0.0016, 0.012), (2.4, -0.024, 0.0014, 0.010), (3.6, 0.012, 0.0012, 0.012), (1.6, -0.052, 0.0010, 0.008)): w = w - dent * d * np.exp(-((z - zz) / s) ** 2 - ((np.angle(np.exp(1j * (a - az)))) / 0.42) ** 2)
            P.append(np.stack([w * np.cos(a), w * np.sin(a), np.full(seg, z)], 1))
        V = np.concatenate(P + [[[0, 0, zs[0]], [0, 0, zs[-1]]]]); F = []; n = len(zs); c0, c1 = n * seg, n * seg + 1
        for i in range(n - 1):
            for k in range(seg): q = (k + 1) % seg; A, B, C_, D = i * seg + k, i * seg + q, (i + 1) * seg + q, (i + 1) * seg + k; F += [[A, B, C_], [A, C_, D]]
        for k in range(seg): q = (k + 1) % seg; F += [[c0, q, k], [c1, (n - 1) * seg + k, (n - 1) * seg + q]]
        from manifold3d import Mesh; return M(Mesh(vert_properties=V.astype('f4'), tri_verts=np.array(F, 'u4')))
    pipe = shell(ro, 1.0) - shell(ri, 1.0).scale((1, 1, 1.02)); seam = box(-0.0014, 0.0014, -ro - 0.0007, -ro + 0.0006, -0.0615, 0.0615, 0.0004).rotate((0, 0, 28))
    lip = U(ring(0.0148, ri - 0.0001, -0.0628, -0.0605, 0.0006, 40), ring(0.0148, ri - 0.0001, 0.0605, 0.0628, 0.0006, 40))
    br = U(box(-0.0150, 0.0150, 0, 0.0022, -0.042, 0.042, 0.0004), *[M.batch_hull([box(s * 0.0143 - 0.0009, s * 0.0143 + 0.0009, 0, 0.0220, z - 0.010, z + 0.010, 0.0003), box(s * 0.0143 - 0.0009, s * 0.0143 + 0.0009, 0.0200, 0.0300, z - 0.0065, z + 0.0065, 0.0003)]) for s in (-1, 1) for z in (-0.026, 0.026)]).rotate((0, 0, 0.0))
    br -= U(*[to_y(cyl(0.0022, -0.01, 0.01, 0, 20)).translate((0.004, 0, z)) for z in (-0.012, 0.009)])
    def clip(z, tilt):
        b = ring(0.0154, 0.0138, z - 0.0042, z + 0.0042, 0.0003, 48); s = U(box(-0.0062, 0.0062, 0.0142, 0.0192, z - 0.0050, z + 0.0050, 0.0006)); w = to_x(U(gear(0.0026, 0.0004, 10, 0, 0.0050, 0.0002)) - M.cube((0.01, 0.0008, 0.002), True).translate((0, 0, 0.005))).translate((0.0060, 0.0168, z)); sl = U(*[box(-0.0005, 0.0005, 0.0148, 0.02, z - 0.003, z + 0.003, 0).rotate((0, 0, k)) for k in range(40, 330, 14)])
        return [t((b - sl).rotate((0, 0, tilt))), t(s.rotate((0, 0, tilt))), t(w.rotate((0, 0, tilt)))]
    A_, B_ = clip(-0.026, 24), clip(0.026, -18); clips = U(A_[0], A_[1], B_[0], B_[1]); wor = U(A_[2], B_[2])
    tape = U(*[ring(0.0151 + 0.0003 * i, ro - 0.0008, -0.0075 + i * 0.0022, 0.0045 + i * 0.0018, 0.0003, 36).rotate((2.0 * (i - 1), 1.5 * i, 9 * i)) for i in range(3)], box(0.0100, 0.0108, -0.0135, -0.0060, -0.0070, 0.0010, 0.0002).rotate((0, 0, -24)))
    riv = U(*[to_x(rev([(0, 0), (0.0026, 0), (0.0022, 0.0009), (0.0012, 0.0014), (0, 0.0015)], 20), s).translate((s * 0.0150, y, z + d)) for s in (-1, 1) for z in (-0.026, 0.026) for y, d in ((0.0070, -0.0062), (0.0070, 0.0062))])
    wire = U(M.cylinder(0.0268, 0.00045, 0.00045, 10, True).rotate((90, 0, 0)), M.cylinder(0.0268, 0.00045, 0.00045, 10, True).rotate((0, 90, 0))).rotate((0, 0, 3)).translate((0, 0, 0.040))
    pig = U(*[M.batch_hull([M.sphere(0.0007, 10).translate((0.0162 * math.cos(x), 0.0162 * math.sin(x), 0.044 + 0.0011 * math.sin(x * 3))) for x in (q, q + 0.42)]) for q in np.arange(0, 6.2, 0.42)])
    write('homemade_scope', [('pipe', t(U(pipe, seam)), ('scrap_tin', (0.47, 0.455, 0.42))), ('lips', t(lip), ('scrap_rust', (0.43, 0.29, 0.19))), ('bracket', br, ('scrap_plate', (0.40, 0.27, 0.18))), ('clips', clips, STEEL), ('worms', wor, BR), ('rivets', riv, STEEL), ('tape', t(tape), ('tape', (0.36, 0.37, 0.38))), ('wire', t(U(wire, pig)), ('copper', (0.66, 0.38, 0.22))),
        ('glass', t(U(cyl(0.0128, -0.0592, -0.0584, 0, 40), cyl(0.0128, 0.0584, 0.0592, 0, 40))), G((0.70, 0.75, 0.60), 0.30))])
# ---------------------------------------------------------------- a riser under the LMG's reflex: its cover stands higher behind the sight
def riser():
    h = 0.012; b = M.batch_hull([box(-0.0145, 0.0145, 0, 0.0030, -0.0225, 0.0215, 0.0008), box(-0.0125, 0.0125, 0.0030, h, -0.0215, 0.0205, 0.0008)]) - box(-0.03, 0.03, 0.0042, 0.0088, -0.0130, -0.0025, 0.0008) - box(-0.03, 0.03, 0.0042, 0.0088, 0.0015, 0.0120, 0.0008)
    write('riser', [('body', b, DARK), ('bolts', U(*[to_x(screw(0.0024, 0.0018)).translate((0.0134, 0.0028, z)) for z in (-0.017, 0.016)]), STEEL)])
for f in (reflex, red_dot, holographic, acog, sniper_scope, homemade_scope, riser): f()
