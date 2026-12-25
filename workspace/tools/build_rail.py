#!/usr/bin/env python3
"""0.37.0: flashlight, light + laser, bipod, stubby grip, home-made grip, micro dot, prism sight, marksman scope.
build_rail.py <out dir>, then paint_model.py on each. Uses build_optics.py's shapes. Real metres, +Z forward, +Y up, +X the gun's left.
Lasers and grips: the rail clamp's top at the origin, body below. Sights: the mount's bottom middle at the origin."""
import os, sys
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'build_optics.py')).read(); exec(src[:src.index('# ---------------------------------------------------------------- reflex')])
WOOD = ('wood', (0.44, 0.29, 0.16)); TAPE = ('tape', (0.16, 0.16, 0.17)); BULB = ('bulb', (0.98, 0.95, 0.82)); CHROME = ('steel_shiny', (0.62, 0.63, 0.65)); GREEN = ('lens', (0.12, 0.85, 0.25))
def top_clamp(z0, z1, low=-0.0085, w=0.0145):
    b = box(-w, w, low, 0.0020, z0, z1, 0.0008) - box(-0.0105, 0.0105, -0.0016, 0.01, z0 - 0.01, z1 + 0.01, 0)
    for z in np.arange(z0 + 0.004, z1 - 0.004, 0.0055): b -= box(-w - 0.001, -w + 0.0005, low * 0.8, -0.0010, z, z + 0.0022, 0)
    m = (z0 + z1) / 2; return b, U(to_x(screw(0.0034, 0.0026)).translate((w - 0.0002, low * 0.45, m)), to_x(cyl(0.0027, 0, 0.0018, 0.0004, 20), -1).translate((-w + 0.0002, low * 0.45, m)))
def bead(r, z0, z1, n, d=0.0008):
    m = cyl(r, z0, z1, 0.0008, 40)
    for z in np.linspace(z0 + 0.002, z1 - 0.004, n): m -= ring(r + 0.002, r - d, z, z + 0.0017, 0, 40)
    return m
def flashlight():
    y = -0.0225; t = lambda m: m.translate((0, y, 0)); c, s = top_clamp(-0.016, 0.014)
    tube = t(cyl(0.0112, -0.030, 0.026, 0.0006, 40)); grip = t(bead(0.0118, -0.028, -0.004, 6)); coll = t(ring(0.0132, 0.0100, -0.0015, 0.0115, 0.0010, 40)); neck = box(-0.0085, 0.0085, -0.014, -0.0075, -0.0015, 0.0115, 0.0008)
    head = t(rev([(0.0115, 0.020), (0.0115, 0.023), (0.0152, 0.033), (0.0152, 0.052), (0.0146, 0.0530), (0.0130, 0.0530), (0.0130, 0.047), (0, 0.047), (0, 0.020)], 48))
    for i in range(5): head -= t(ring(0.0170, 0.0142, 0.0345 + i * 0.0026, 0.0358 + i * 0.0026, 0, 48))
    for i in range(6): a = i * pi / 3; head -= t(cyl(0.0019, -0.01, 0.01, 0, 16).rotate((90, 0, 0)).translate((0, 0, 0)).translate((0.0152 * math.cos(a), 0.0152 * math.sin(a), 0.054)))
    dish = t(rev([(0.0032, 0.0474), (0.0128, 0.0520), (0.0128, 0.0474)], 40)); bulb = t(cyl(0.0032, 0.0472, 0.0486, 0.0005, 24)); tail = t(U(gear(0.0118, 0.0008, 26, -0.042, -0.030), cyl(0.0112, -0.0435, -0.0415, 0.0006, 32))); btn = t(cyl(0.0066, -0.0462, -0.043, 0.0010, 28))
    write('flashlight', [('clamp', U(c, neck), DARK), ('bolt', s, STEEL), ('tube', tube, BLACK), ('grip', grip, KN), ('collar', coll, DARK), ('head', head, BLACK), ('reflector', dish, CHROME), ('bulb', bulb, BULB), ('tail', tail, KN), ('button', btn, RUB),
        ('label', Decal(text(['800 LM'], 0.012, 0.0030, BLACK[1]), (0.01165, y, 0.0165), L, UP, 0.0085, 0.0024), None), ('glass', t(cyl(0.0131, 0.0521, 0.0526, 0.0001, 36)), G((0.85, 0.92, 1.0), 0.25))])
def light_laser():
    c, s = top_clamp(-0.018, 0.018); b = M.batch_hull([box(-0.0190, 0.0190, -0.0300, -0.0085, -0.030, 0.026, 0.0026), box(-0.0150, 0.0150, -0.0300, -0.0070, -0.034, 0.030, 0.0020)])
    b -= box(-0.030, -0.0180, -0.0235, -0.0150, -0.020, 0.012, 0.0004); b -= box(0.0180, 0.030, -0.0235, -0.0150, -0.020, 0.012, 0.0004)
    for i in range(5): b -= box(-0.0125, 0.0125, -0.032, -0.0290, -0.020 + i * 0.008, -0.0165 + i * 0.008, 0.0002)
    hx, hy = -0.0062, -0.0192; h = lambda m: m.translate((hx, hy, 0)); head = h(rev([(0, 0.024), (0.0122, 0.024), (0.0126, 0.0246), (0.0126, 0.0400), (0.0120, 0.0408), (0.0108, 0.0408), (0.0108, 0.036), (0, 0.036)], 44))
    for i in range(3): head -= h(ring(0.014, 0.0118, 0.0285 + i * 0.0032, 0.0300 + i * 0.0032, 0, 44))
    lx, ly = 0.0120, -0.0165; las = cyl(0.0055, 0.024, 0.0350, 0.0007, 32).translate((lx, ly, 0)) - cyl(0.0034, 0.0335, 0.04, 0, 24).translate((lx, ly, 0)); eye = cyl(0.0033, 0.0320, 0.0341, 0.0004, 24).translate((lx, ly, 0))
    pad = U(*[box(sx * 0.0182 - 0.0009, sx * 0.0182 + 0.0009, -0.0228, -0.0157, z, z + 0.0115, 0.0005) for sx in (-1, 1) for z in (-0.018, -0.0035)]); adj = U(to_x(slot(0.0022, 0.0009)).translate((0.0189, -0.0190, 0.0185)), to_y(slot(0.0022, 0.0009)).rotate((0, 0, 180)).translate((0.0110, -0.0299, 0.0215)))
    write('light_laser', [('clamp', c, DARK), ('bolt', s, STEEL), ('body', b, POLY), ('head', head, BLACK), ('reflector', h(rev([(0.0028, 0.0363), (0.0107, 0.0400), (0.0107, 0.0363)], 36)), CHROME), ('bulb', h(cyl(0.0028, 0.0361, 0.0374, 0.0004, 24)), BULB), ('laser', las, BLACK), ('lens', eye, FIB), ('buttons', pad, RUB), ('screws', adj, STEEL),
        ('label', Decal(text(['TLR DUO'], 0.022, 0.0036, POLY[1]), (0.01915, -0.0262, -0.004), L, UP, 0.0200, 0.0030), None), ('glass', h(cyl(0.0109, 0.0401, 0.0405, 0.0001, 32)), G((0.85, 0.92, 1.0), 0.25))])
def bipod():      # legs folded forward along the barrel; leg_L / leg_R turn round the hinge (y -0.0175, z 0.004) when crouched
    c, s = top_clamp(-0.018, 0.018, -0.0095); hy, hz = -0.0175, 0.004
    yoke = U(box(-0.0125, 0.0125, -0.0165, -0.0090, -0.012, 0.014, 0.0012), box(-0.0225, 0.0225, hy - 0.0062, hy + 0.0060, hz - 0.0066, hz + 0.0066, 0.0018)) - box(-0.0055, 0.0055, hy - 0.02, hy - 0.0025, -0.03, 0.03, 0)
    pins = U(to_x(screw(0.0040, 0.0022)).translate((0.0222, hy, hz)), to_x(screw(0.0040, 0.0022), -1).translate((-0.0222, hy, hz))); parts = [('clamp', c, DARK), ('yoke', yoke, BLACK), ('bolt', U(s, pins), STEEL)]
    for n, sx in (('L', 1), ('R', -1)):
        x = sx * 0.0158; p = lambda m: m.rotate((0, sx * 3.0, 0)).translate((x, hy, hz))
        leg = U(cyl(0.0056, 0.004, 0.092, 0.0008, 28), box(-0.0052, 0.0052, -0.0058, 0.0058, -0.0058, 0.016, 0.0016), ring(0.0072, 0.004, 0.084, 0.095, 0.0008, 28))
        for z in np.arange(0.026, 0.080, 0.009): leg -= box(-0.0022, 0.0022, 0.0042, 0.01, z, z + 0.0055, 0)
        parts += [(f'leg_{n}', p(leg), BLACK), (f'leg_{n}_tube', p(cyl(0.0040, 0.090, 0.142, 0.0004, 24)), CHROME), (f'leg_{n}_foot', p(U(gear(0.0074, 0.0010, 14, 0.140, 0.156), cyl(0.0066, 0.154, 0.1585, 0.0014, 24))), RUB), (f'leg_{n}_knob', p(to_y(gear(0.0034, 0.0005, 14, 0.0060, 0.0090)).translate((0, 0, 0.0895))), KN)]
    write('bipod', parts)
def stubby_grip():
    c, s = top_clamp(-0.019, 0.019, -0.0085, 0.0140); e = lambda m, y: m.rotate((90, 0, 0)).translate((0, y, 0))      # +z -> -y
    core = rev([(0, 0), (0.0155, 0), (0.0158, 0.003), (0.0136, 0.011), (0.0136, 0.026), (0.0150, 0.0345), (0.0156, 0.0375), (0.0140, 0.0415), (0, 0.0415)], 44).scale((0.92, 1.18, 1))
    for i in range(5): core -= (ring(0.03, 0.0126, 0.0098 + i * 0.0038, 0.0116 + i * 0.0038, 0, 44).scale((0.92, 1.18, 1)))
    cap = U(gear(0.0118, 0.0007, 30, 0.0410, 0.0462), cyl(0.0095, 0.0455, 0.0474, 0.0006, 30)) - box(-0.008, 0.008, -0.0008, 0.0008, 0.0464, 0.05, 0)
    write('stubby_grip', [('clamp', c, DARK), ('bolt', s, STEEL), ('grip_body', e(core, -0.0070), POLY), ('cap', e(cap, -0.0070), KN), ('label', Decal(text(['SHORTY'], 0.014, 0.0032, POLY[1]), (0.01455, -0.0108, 0), L, UP, 0.0135, 0.0028), None)])
def homemade_grip():      # a sawn-off broom handle in two hose clamps on a bent plate, taped where you hold it
    pl = box(-0.0135, 0.0135, -0.0050, -0.0020, -0.024, 0.020, 0.0004); side = U(box(0.0118, 0.0140, -0.0050, 0.0020, -0.024, 0.020, 0.0004), box(-0.0140, -0.0118, -0.0050, 0.0020, -0.022, 0.018, 0.0004)); br = U(pl, side, M.batch_hull([box(-0.0100, 0.0100, -0.0260, -0.0040, 0.0118, 0.0142, 0.0004)]))
    e = lambda m: m.rotate((90, 0, 0)).rotate((6, 0, 2)).translate((0, -0.0040, -0.001)); st = e(rev([(0, 0), (0.0122, 0), (0.0126, 0.004), (0.0124, 0.060), (0.0116, 0.0655), (0.0080, 0.0672), (0, 0.0668)], 32))
    tape = M.batch_boolean([e(ring(0.0131 + 0.0002 * (i % 3), 0.011, 0.0265 + i * 0.0052, 0.0322 + i * 0.0052, 0.0003, 32).rotate((1.2 * (-1) ** i, 1.5, 0))) for i in range(5)], OpType.Add); flap = e(box(0.0128, 0.0146, -0.0040, 0.0040, 0.0480, 0.0486, 0))
    cl = U(*[U(e(ring(0.0138, 0.0120, z, z + 0.0050, 0.0003, 36)), e(box(-0.0035, 0.0035, 0.0125, 0.0178, z - 0.0004, z + 0.0054, 0.0006)), e(to_x(screw(0.0026, 0.0060, 0.6)).translate((0.0030, 0.0152, z + 0.0025)))) for z in (0.0075, 0.0165)])
    wire = U(*[M.batch_hull([M.sphere(0.0008, 10).translate((0.0146 * math.cos(a), -0.0035 + 0.0062 * math.sin(a), 0.008 + 0.0003 * k)) for a in (q, q + 0.5)]) for k, q in enumerate(np.arange(0, 6.3, 0.5))])
    write('homemade_grip', [('bracket', br, ('scrap_rust', (0.43, 0.29, 0.19))), ('handle_wood', st, WOOD), ('tape', tape, TAPE), ('flap_tape', flap, TAPE), ('clips', cl, STEEL), ('wire', wire, STEEL)])
def micro_dot():
    e = 0.0300; t = lambda m: m.translate((0, e, 0)); ri = 0.0112
    tube = rev([(ri, -0.019), (0.0136, -0.019), (0.0142, -0.0184), (0.0142, -0.013), (0.0134, -0.012), (0.0134, 0.012), (0.0142, 0.013), (0.0142, 0.0245), (0.0136, 0.0252), (0.0120, 0.0252), (0.0116, 0.021), (ri, 0.021)], 48)
    tube = U(tube, box(-0.0118, 0.0118, -0.0172, -0.0085, -0.0125, 0.0125, 0.0014) - cyl(0.0125, -0.05, 0.05, 0, 48)); inner = rev([(0.01110, -0.0184), (0.0114, -0.0184), (0.0114, 0.0205), (0.01110, 0.0205)], 48)
    kn = to_x(U(cyl(0.0088, 0.0100, 0.0172, 0.0006, 36), gear(0.0086, 0.0007, 24, 0.0166, 0.0212))) - cyl(0.0125, -0.05, 0.05, 0, 48); top = to_y(U(cyl(0.0062, 0.0108, 0.0160, 0.0005, 32), gear(0.0058, 0.0005, 20, 0.0156, 0.0178)) - box(-0.005, 0.005, -0.0005, 0.0005, 0.0172, 0.02, 0)) - cyl(0.0125, -0.05, 0.05, 0, 48)
    foot, nuts = clamp(-0.0175, 0.0175, 0.0100, 0.0128); post = box(-0.0098, 0.0098, 0.0090, 0.0150, -0.0145, 0.0145, 0.0010)
    write('micro_dot', [('tube', t(tube), BLACK), ('inside', t(inner), IN), ('knob', t(kn), KN), ('turret', t(top), KN), ('mount', U(foot, post), DARK), ('bolts', nuts, STEEL), ('dot', t(cyl(0.0008, -0.0150, -0.0146, 0.0001, 14).translate((0, -0.0106, 0))), GREEN),
        ('label', Decal(text(['MICRO G'], 0.016, 0.0032, DARK[1]), (0.01505, 0.0072, 0), L, UP, 0.0120, 0.0026), None), ('glass', t(U(lens(0.0114, 0.0196, 0.0008), lens(0.0111, -0.0174, 0.0))), G((0.60, 0.85, 0.70), 0.10))])
def scope_tube(ro, ri): return None
def prism_sight():
    e = 0.0360; t = lambda m: m.translate((0, e, 0))
    out = rev([(0, -0.040), (0.0150, -0.040), (0.0166, -0.0392), (0.0166, -0.029), (0.0150, -0.0265), (0.0150, 0.018), (0.0186, 0.026), (0.0186, 0.0450), (0.0180, 0.0458), (0.0164, 0.0458), (0.0160, 0.040), (0, 0.040)], 52); box_ = M.batch_hull([box(-0.0172, 0.0172, -0.0175, 0.0160, -0.0215, 0.0150, 0.0026), box(-0.0155, 0.0155, -0.0175, 0.0180, -0.0180, 0.0115, 0.0022)])
    body = U(out, box_) - cyl(0.0132, -0.05, -0.0365, 0, 44)
    for i in range(4): body -= box(-0.0125, 0.0125, 0.0172, 0.02, -0.0155 + i * 0.0072, -0.0118 + i * 0.0072, 0.0003)
    rub = U(gear(0.0174, 0.0007, 40, -0.0375, -0.0300)) - cyl(0.0140, -0.06, 0.06, 0, 44); tur = U(to_x(gear(0.0070, 0.0006, 24, 0.0168, 0.0215)).translate((0, 0, -0.003)), to_y(gear(0.0066, 0.0006, 24, 0.0176, 0.0222)).translate((0, 0, 0.0060)), to_x(cyl(0.0058, 0.0165, 0.0190, 0.0006, 28), -1).translate((0, 0, -0.003)))
    fib = box(-0.0017, 0.0017, 0.0178, 0.0194, -0.0165, -0.0010, 0.0006); foot, nuts = clamp(-0.0225, 0.0195, 0.0112); post = box(-0.0125, 0.0125, 0.0100, 0.0205, -0.0185, 0.0125, 0.0014) - box(-0.03, 0.03, 0.0128, 0.0178, -0.0100, 0.0040, 0.0008)
    write('prism_sight', [('body', t(body), TAN), ('rubber', t(rub), RUB), ('turrets', t(tur), DARK), ('fiber', t(fib), GREEN), ('mount', U(foot, post), DARK), ('bolts', nuts, STEEL), ('label', Decal(text(['PRISM 3X'], 0.024, 0.0050, TAN[1], (40, 36, 30)), (0.01735, e - 0.0100, -0.0040), L, UP, 0.0200, 0.0040), None),
        ('glass', t(U(lens(0.0160, 0.0424, 0.0014), lens(0.0131, -0.0376, 0.0))), G((0.55, 0.45, 0.80), 0.25))])
def marksman_scope():
    e = 0.0420; t = lambda m: m.translate((0, e, 0))
    body = rev([(0, -0.108), (0.0190, -0.108), (0.0200, -0.1068), (0.0200, -0.078), (0.0175, -0.070), (0.0150, -0.063), (0.0150, 0.044), (0.0175, 0.056), (0.0215, 0.070), (0.0215, 0.1120), (0.0208, 0.1130), (0.0190, 0.1130), (0.0186, 0.105), (0, 0.105)], 56) - cyl(0.0160, -0.12, -0.1030, 0, 48)
    hub = U(box(-0.0165, 0.0165, -0.0165, 0.0165, -0.0170, 0.0130, 0.0040)); rub = U(gear(0.0211, 0.0008, 44, -0.1050, -0.0950), gear(0.0196, 0.0008, 44, -0.0740, -0.0640)) - cyl(0.0140, -0.2, 0.2, 0, 44); lev = box(-0.0030, 0.0030, 0.0180, 0.0290, -0.0715, -0.0665, 0.0010)
    tw = U(cyl(0.0098, 0.0150, 0.0200, 0.0006, 36), gear(0.0100, 0.0007, 30, 0.0195, 0.0300)); tur = U(to_y(tw), to_x(tw), to_x(U(cyl(0.0100, 0.0150, 0.0215, 0.0008, 36)), -1)).translate((0, 0, -0.002))
    m = lambda z: [ring(0.0186, 0.0148, z - 0.0085, z + 0.0085, 0.0010, 48) + box(-0.0205, 0.0205, -0.0030, 0.0030, z - 0.0085, z + 0.0085, 0.0010) - cyl(0.0149, -1, 1, 0, 48)]; rings = t(U(*(m(-0.040) + m(0.030)))); post = U(*[box(-0.0115, 0.0115, 0.0085, e - 0.0142, z - 0.0085, z + 0.0085, 0.0012) for z in (-0.040, 0.030)])
    foot, nuts = clamp(-0.0520, 0.0420, 0.0105, nuts=2); post = U(post, foot) - t(cyl(0.0149, -1, 1, 0, 48))
    for z in np.arange(-0.026, 0.016, 0.014): post -= box(-0.0090, 0.0090, 0.0060, 0.02, z, z + 0.009, 0.0006)
    scr = U(nuts, *[to_y(screw(0.0019, 0.0016)).translate((x, e + 0.0026, z + d)) for x in (-0.0194 + 0.001, 0.0194 - 0.001) for z in (-0.040, 0.030) for d in (-0.005, 0.005)])
    write('marksman_scope', [('tube', t(body), BLACK), ('hub', t(hub), BLACK), ('rubber', t(rub), RUB), ('lever', t(lev), DARK), ('turrets', t(tur), KN), ('rings', rings, DARK), ('mount', post, DARK), ('screws', scr, STEEL), ('band', t(ring(0.02175, 0.020, 0.0985, 0.1000, 0.0002, 56)), RED),
        ('label', Decal(text(['3-6x40 MIL'], 0.030, 0.0046, BLACK[1]), (0.02005, e, -0.0865), L, UP, 0.0150, 0.0040), None), ('glass', t(U(lens(0.0186, 0.1085, 0.0018), lens(0.0159, -0.1045, 0.0))), G((0.45, 0.35, 0.75), 0.30))])
for f in (flashlight, light_laser, bipod, stubby_grip, homemade_grip, micro_dot, prism_sight, marksman_scope): f()
