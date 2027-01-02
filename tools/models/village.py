"""Piezas propias del exterior y de las paredes de la segunda taberna. python village.py"""
import json, hashlib, struct, numpy as np
from PIL import Image
OUT = 'skins/tavern/models/'
# nombre: (arriba, abajo). El juego aclara mucho lo que da el sol: van más oscuros de como se ven.
COLORS = {
    'leaf': ('6d9a3e', '35602f'), 'leaf2': ('8a9f3a', '4c6a2b'), 'pine': ('3f7a52', '23493a'), 'trunk': ('7a5238', '4a2f22'),
    'grass': ('7c9f45', '4f7a35'), 'dark': ('527738', '527738'), 'light': ('668c43', '668c43'), 'petal_w': ('f4ead8', 'd8c8b0'),
    'petal_r': ('d8574a', 'a83a34'), 'petal_y': ('f0c04a', 'd0902a'), 'rock': ('98a2a6', '5f6a70'), 'rock2': ('7f8a8f', '4e585e'),
    'earth': ('8c6c4c', '8c6c4c'), 'rut': ('76583d', '76583d'), 'stone': ('8f8a80', '6a665f'), 'stone2': ('7c7870', '5a5751'),
    'plaster': ('c2b49c', 'a2927a'), 'beam': ('6a4331', '4a2d22'), 'beam2': ('7d5039', '573628'), 'cap': ('4c5256', '383d41'),
    'body': ('879297', '6f7a80'), 'pale': ('aab8be', '8c9aa0'), 'roof': ('a8503a', '78342a'), 'roof2': ('5d7480', '3d505c'),
    'glass': ('9fd0dc', '6fa6bc'), 'lit': ('ffd88a', 'f0a848'), 'hay': ('d8b054', 'a87c30'), 'iron': ('4a4f55', '2c3034'),
    'cabbage': ('8fb85a', '5a8a3c'), 'soil': ('5e4230', '4a3326'), 'water': ('5aa0b8', '3c7c98'), 'seam': ('5c5a55', '5c5a55'),
    'plank': ('80563b', '5f3d2a'), 'plank2': ('6f4a33', '523425'),
}
NAMES = list(COLORS); COLS, ROWS, SIZE = 8, 8, 256
assert len(NAMES) <= COLS * ROWS
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)
def palette():
    im = np.zeros((SIZE, SIZE, 3)); w, h = SIZE // COLS, SIZE // ROWS
    for i, n in enumerate(NAMES):
        a, b = map(rgb, COLORS[n]); t = np.linspace(0, 1, h)[:, None, None]; im[i // COLS * h:(i // COLS + 1) * h, i % COLS * w:(i % COLS + 1) * w] = a * (1 - t) + b * t
    Image.fromarray(im.round().astype('u1')).save(OUT + 'village_texture.png', optimize=True)
class M:
    def __init__(s): s.p, s.n, s.t, s.i, s.o = [], [], [], [], 0
    def add(s, v, tris, col, smooth=False, up=None):
        v = np.array(v, float); c = NAMES.index(col); lo, hi = v[:, 1].min(), v[:, 1].max(); center = v.mean(0)
        f = np.clip((hi - v[:, 1]) / max(hi - lo, 1e-6), .06, .94) if hi - lo > 1e-4 else np.full(len(v), .1)
        uv = np.stack([np.full(len(v), (c % COLS + .5) / COLS), (c // COLS + f) / ROWS], 1); tris = np.array(tris)
        a, b, d = (v[tris[:, k]] for k in range(3)); n = np.cross(b - a, d - a); flip = ((n * ((a + b + d) / 3 - center)).sum(1) < 0) if up is None else (n[:, 1] < 0)
        tris[flip] = tris[flip][:, ::-1]; n[flip] *= -1; n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
        if smooth:
            N = np.zeros_like(v)
            for k in range(3): np.add.at(N, tris[:, k], n)
            N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
        else: v, uv, N, tris = v[tris].reshape(-1, 3), uv[tris].reshape(-1, 2), np.repeat(n, 3, 0), np.arange(len(tris) * 3).reshape(-1, 3)
        s.p.append(v); s.n.append(N); s.t.append(uv); s.i.append(tris + s.o); s.o += len(v)
    def box(s, c, size, col, b=.03, turn=0, tilt=0):
        """Caja con cantos. turn gira en el suelo y tilt, en el plano de la pared (z)."""
        h = np.array(size, float) / 2; b = min(b, h.min() * .6); v = []
        for ax in range(3):
            for g in np.array(np.meshgrid((-1, 1), (-1, 1), (-1, 1))).T.reshape(-1, 3): v.append([g[k] * (h[k] - (0 if k == ax else b)) for k in range(3)])
        from scipy.spatial import ConvexHull
        v = np.unique(np.round(v, 5), axis=0); H = ConvexHull(v); s.add(v @ R(turn, tilt).T + c, H.simplices, col)
    def hull(s, pts, col):
        from scipy.spatial import ConvexHull
        s.add(pts, ConvexHull(np.array(pts)).simplices, col)
    def ball(s, c, r, col, seed=0, rough=.1, cut=None):
        v, t = ico(1); g = np.random.default_rng(seed); v = v * (1 + g.uniform(-rough, rough, (len(v), 1))) * np.array(r if np.ndim(r) else (r,) * 3) + c
        if cut is not None: v[:, 1] = np.maximum(v[:, 1], cut)
        s.add(v, t, col, True)
    def cone(s, c, r0, r1, h, col, n=7, smooth=False):
        a = np.arange(n) * 2 * np.pi / n; ring = lambda r, y: np.stack([np.cos(a) * r + c[0], np.full(n, y + c[1]), np.sin(a) * r + c[2]], 1)
        v = np.concatenate([ring(r0, 0), ring(max(r1, .001), h), [[c[0], c[1] + h, c[2]], [c[0], c[1], c[2]]]]); t = []
        for i in range(n): j = (i + 1) % n; t += [(i, j, n + j), (i, n + j, n + i), (n + i, n + j, 2 * n), (i, j, 2 * n + 1)]
        s.add(v, t, col, smooth)
    def flat(s, pts, y, col):
        """Una mancha plana en el suelo."""
        v = [(np.mean([p[0] for p in pts]), y, np.mean([p[1] for p in pts]))] + [(p[0], y, p[1]) for p in pts]; n = len(pts); s.add(v, [(0, i + 1, (i + 1) % n + 1) for i in range(n)], col, up=True)
    def save(s, name):
        P, N, T, I = (np.concatenate(x) for x in (s.p, s.n, s.t, s.i)); parts = [P.astype('<f4').tobytes(), N.astype('<f4').tobytes(), T.astype('<f4').tobytes(), I.astype('<u2').tobytes()]; parts[3] += b'\0' * (-len(parts[3]) % 4); assert len(P) < 65535
        views, o = [], 0
        for p, t in zip(parts, (34962,) * 3 + (34963,)): views.append({'buffer': 0, 'byteOffset': o, 'byteLength': len(p), 'target': t}); o += len(p)
        raw = b''.join(parts); open(OUT + name + '.bin', 'wb').write(raw); acc = lambda i, n, t, c=5126, **k: {'bufferView': i, 'componentType': c, 'count': n, 'type': t, **k}
        g = {'asset': {'version': '2.0', 'generator': 'TabernaGame', 'extras': {'bin': hashlib.md5(raw).hexdigest()}}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'mesh': 0, 'name': name}],
             'meshes': [{'name': name, 'primitives': [{'attributes': {'POSITION': 0, 'NORMAL': 1, 'TEXCOORD_0': 2}, 'indices': 3, 'material': 0}]}],
             'materials': [{'name': 'village', 'pbrMetallicRoughness': {'baseColorTexture': {'index': 0}, 'metallicFactor': 0, 'roughnessFactor': 1}}], 'textures': [{'source': 0}], 'images': [{'uri': 'village_texture.png'}],
             'buffers': [{'uri': name + '.bin', 'byteLength': o}], 'bufferViews': views, 'accessors': [acc(0, len(P), 'VEC3', min=P.min(0).tolist(), max=P.max(0).tolist()), acc(1, len(P), 'VEC3'), acc(2, len(P), 'VEC2'), acc(3, I.size, 'SCALAR', 5123)]}
        json.dump(g, open(OUT + name + '.gltf', 'w', newline='\n'), indent=1); print(name, len(I), end=' · ')
def R(turn=0, tilt=0):
    a, b = np.radians(turn), np.radians(tilt); return np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]) @ np.array([[np.cos(b), -np.sin(b), 0], [np.sin(b), np.cos(b), 0], [0, 0, 1]])
def ico(k):
    f = (1 + 5 ** .5) / 2; v = [(-1, f, 0), (1, f, 0), (-1, -f, 0), (1, -f, 0), (0, -1, f), (0, 1, f), (0, -1, -f), (0, 1, -f), (f, 0, -1), (f, 0, 1), (-f, 0, -1), (-f, 0, 1)]
    t = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    v = [np.array(p) / np.linalg.norm(p) for p in v]
    for _ in range(k):
        mid, nt = {}, []
        def m(a, b):
            q = (min(a, b), max(a, b))
            if q not in mid: p = v[a] + v[b]; v.append(p / np.linalg.norm(p)); mid[q] = len(v) - 1
            return mid[q]
        for a, b, c in t: x, y, z = m(a, b), m(b, c), m(c, a); nt += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
        t = nt
    return np.array(v), t
def blot(r, seed, n=11, sx=1.4):
    g = np.random.default_rng(seed); a = np.arange(n) * 2 * np.pi / n; q = r * g.uniform(.75, 1.1, n); return [(np.cos(x) * y * sx, np.sin(x) * y) for x, y in zip(a, q)]

def nature():
    m = M(); m.cone((0, -.1, 0), .24, .15, 1.5, 'trunk'); m.ball((0, 2.25, 0), (1.15, 1.05, 1.15), 'leaf', 1); m.ball((.65, 1.8, .35), .68, 'leaf', 2); m.ball((-.6, 1.9, -.3), .66, 'leaf', 3); m.save('tree_1')
    m = M(); m.cone((0, -.1, 0), .2, .13, 1.3, 'trunk'); m.ball((0, 2.3, 0), (.9, 1.45, .9), 'leaf2', 4, .07); m.save('tree_2')
    m = M(); m.cone((0, -.1, 0), .2, .15, .9, 'trunk')
    for i, (r, y, h) in enumerate(((1.15, .7, 1.5), (.92, 1.5, 1.35), (.66, 2.3, 1.25))): m.cone((0, y, 0), r, 0, h, 'pine', 8)
    m.save('tree_3')
    m = M(); m.ball((0, .28, 0), (.62, .5, .55), 'leaf', 5, cut=-.05); m.ball((.48, .2, .18), (.4, .36, .38), 'leaf', 6, cut=-.05); m.ball((-.4, .2, .1), (.36, .32, .36), 'leaf2', 7, cut=-.05); m.save('bush_1')
    def blades(m, n, seed, h=.34, sp=.22):
        g = np.random.default_rng(seed)
        for i in range(n):
            a = i * 2.4; c = np.array((np.cos(a) * sp * g.uniform(.1, 1), 0, np.sin(a) * sp * g.uniform(.1, 1))); d = np.array((-np.sin(a), 0, np.cos(a))) * .055; tip = c * 1.9 + (0, h * g.uniform(.7, 1.1), 0); m.hull([c - d, c + d, c + np.array((np.cos(a), 0, np.sin(a))) * .05, tip], 'grass')
    m = M(); blades(m, 7, 1); m.save('tuft_1')
    for k, col in enumerate(('petal_w', 'petal_r', 'petal_y')):
        m = M(); blades(m, 4, k + 2, .24, .2); g = np.random.default_rng(k)
        for i in range(4):
            a = i * 1.7 + k; c = (np.cos(a) * .27, .3 + g.uniform(-.06, .08), np.sin(a) * .27); m.cone((c[0], 0, c[2]), .018, .018, c[1], 'grass', 3); m.cone((c[0], c[1] - .02, c[2]), .05, .11, .06, col, 5); m.cone((c[0], c[1] + .03, c[2]), .04, .03, .03, 'petal_y' if col != 'petal_y' else 'petal_w', 4)
        m.save('flowers_%d' % (k + 1))
    m = M(); g = np.random.default_rng(9)
    for c, r in (((0, .1, 0), .5), ((.52, .03, .2), .27), ((-.3, .02, .42), .2)): v, _ = ico(0); m.hull(v * r * (1, .72, .9) * (1 + g.uniform(-.14, .14, (12, 1))) + c, 'rock' if r > .3 else 'rock2')
    m.save('rock_1')
    for k, c in enumerate(('dark', 'light')): m = M(); m.flat(blot(1.9, k + 3), 0, c); m.save('patch_%d' % (k + 1))

def street():
    g = np.random.default_rng(4); W = 1.75; xs = np.linspace(-2, 2, 9); e = g.uniform(-.16, .16, (2, 9)); e[:, -1] = e[:, 0]
    def bed(m, col):
        v = [(x, 0, s * W + e[k][i]) for k, s in enumerate((-1, 1)) for i, x in enumerate(xs)]; m.add(v, [t for i in range(8) for t in ((i, i + 1, i + 10), (i, i + 10, i + 9))], col, up=True)
    m = M(); bed(m, 'earth')
    for z in (-.62, .62):
        q = .05 * np.sin(np.linspace(0, 2 * np.pi, 9)); v = [(x, .012, z + s * .15 + q[i]) for s in (-1, 1) for i, x in enumerate(xs)]; m.add(v, [t for i in range(8) for t in ((i, i + 1, i + 10), (i, i + 10, i + 9))], 'rut', up=True)
    def stone(m, x, z, r, h, col, seed):
        q = np.random.default_rng(seed); a = np.arange(6) * np.pi / 3 + q.uniform(0, 1); rr = r * q.uniform(.8, 1.1, 6); p = [(x + np.cos(b) * y, 0, z + np.sin(b) * y) for b, y in zip(a, rr)]; m.hull(p + [(x + (u - x) * .78, h, z + (w - z) * .78) for u, _, w in p], col)
    for i in range(9): stone(m, -1.8 + i * .45, (-1) ** i * (W + g.uniform(-.1, .1)), g.uniform(.1, .2), g.uniform(.05, .11), ('stone', 'stone2')[i % 3 == 0], i)
    for i in range(4): stone(m, g.uniform(-1.7, 1.7), g.uniform(-.35, .35), .07, .03, 'stone', 20 + i)
    m.save('street_1')
    m = M(); m.box((0, -.02, 0), (4, .05, 3.5), 'seam', .001); k = 0
    for r in range(8):
        z = -1.5 + r * .43; off = .25 * (r % 2)
        for c in range(8):
            x = -2 + .25 + c * .5 + off - .125
            m.hull([(x + sx * u, y, z + sz * w) for sx in (-1, 1) for sz in (-1, 1) for u, w, y in ((.235, .2, 0), (.19, .155, .065 + .012 * ((k * 7) % 3)))], ('stone', 'stone2', 'stone')[(k * 5 + r) % 3]); k += 1
    for s in (-1, 1):
        for x in (-1.5, -.5, .5, 1.5): m.box((x, .03, s * 1.84), (.97, .18, .24), 'rock2', .04)
    m.save('street_2')

def props():
    def cottage(name, roof, w, d, h, floors, more=None):
        """Casa al tamaño de la gente: mide 2,4 de alto y la puerta, 3. La puerta mira hacia +z."""
        m = M(); m.box((0, .35, 0), (w + .3, .9, d + .3), 'body', .06); m.box((0, h / 2 + .3, 0), (w, h, d), 'plaster', .01); top = h + .3
        for sx in (-1, 1):
            for sz in (-1, 1): m.box((sx * w / 2, h / 2 + .3, sz * d / 2), (.34, h, .34), 'beam', .03)
        rows = [.9, top - .1] + ([h * .56 + .3] if floors > 1 else [])
        for y in rows:
            for s in (-1, 1): m.box((0, y, s * d / 2), (w, .24, .28), 'beam', .03); m.box((s * w / 2, y, 0), (.28, .24, d), 'beam', .03)
        H = d * .52; a, b = w / 2 + .6, d / 2 + .7
        m.hull([(sx * w / 2, top, sz * d / 2) for sx in (-1, 1) for sz in (-1, 1)] + [(sx * w / 2, top + H * .9, 0) for sx in (-1, 1)], 'plaster')
        for s in (-1, 1): m.box((s * w / 2, top + H * .42, 0), (.26, H * .84, .24), 'beam', .03)
        # El tejado, en tres hileras montadas unas sobre otras.
        for sz in (-1, 1):
            for r in range(3):
                f0, f1 = r / 3, (r + 1.12) / 3 if r < 2 else 1; q = lambda f, e: (top - .3 + (H + .5) * f + e, sz * b * (1 - f)); lift = .1 * (2 - r)
                m.hull([(sx * (a + .03 * (2 - r)), y, z) for sx in (-1, 1) for y, z in (q(f0, 0), q(f0, .26), q(f1, 0), q(f1, .2))], roof)
        m.box((0, top + H + .3, 0), (2 * a + .12, .28, .42), 'beam', .06)
        cx = w * .27; m.box((cx, top + H * .8, -d * .2), (.95, H * 1.1, .95), 'body', .05); m.box((cx, top + H * 1.36, -d * .2), (1.15, .24, 1.15), 'cap', .05)
        dx = -w * .22; f = d / 2
        m.box((dx, 1.8, f + .06), (1.85, 3.2, .22), 'beam', .04); m.box((dx, 1.75, f + .14), (1.5, 2.95, .2), 'beam2', .03)
        for x in (-.37, 0, .37): m.box((dx + x, 1.75, f + .245), (.05, 2.8, .03), 'beam', .005)
        m.box((dx + .52, 1.7, f + .29), (.14, .14, .1), 'iron', .03); m.box((dx, .14, f + .7), (2.3, .26, 1.1), 'rock', .07)
        def window(c, turn):
            r = R(turn); c = np.array(c, float); m.box(c, (1.5, 1.5, .18), 'beam', .04, turn); m.box(r @ (0, 0, .07) + c, (1.2, 1.2, .1), 'lit', .01, turn)
            for s in ((.1, 1.2, .08), (1.2, .1, .08)): m.box(r @ (0, 0, .12) + c, s, 'beam', .01, turn)
            for s in (-1, 1): m.box(r @ (s * 1.02, 0, .05) + c, (.5, 1.5, .12), 'beam2', .03, turn)
            m.box(r @ (0, -.84, .16) + c, (1.7, .14, .4), 'beam2', .03, turn)
        window((w * .22, 2.4, f + .05), 0)
        for z in (-d * .22, d * .22): window((w / 2 + .05, 2.4, z), 90)
        if floors > 1:
            y = h * .78 + .3
            for x in (-w * .22, w * .22): window((x, y, f + .05), 0)
            window((w / 2 + .05, y, 0), 90)
        if more: more(m, w, d, h)
        m.save(name)
    cottage('cottage_1', 'roof', 9, 6.8, 4.3, 1); cottage('cottage_2', 'roof2', 8, 6.6, 6.9, 2)
    def inn(m, w, d, h):
        """La taberna grande: un cuerpo a cada lado, el letrero de la jarra y banderas."""
        f = d / 2
        # Un ala más baja, con su tejado a dos aguas hacia delante.
        x, aw, z0, z1, top = -w / 2 - 2.1, 4.6, -d * .3, f + 1.7, 4.4
        m.box((x, .35, (z0 + z1) / 2), (aw + .3, .9, z1 - z0 + .3), 'body', .06); m.box((x, top / 2 + .15, (z0 + z1) / 2), (aw, top, z1 - z0), 'plaster', .01)
        for s in (-1, 1): m.box((x + s * aw / 2, top / 2 + .2, z1), (.34, top, .34), 'beam', .03)
        for y in (.9, top): m.box((x, y, z1), (aw, .24, .28), 'beam', .03)
        H = 2.5; m.hull([(x + s * aw / 2, top, z) for s in (-1, 1) for z in (z0, z1)] + [(x, top + H * .9, z) for z in (z0, z1)], 'plaster')
        for s in (-1, 1):
            for r in range(3):
                f0, f1 = r / 3, (r + 1.12) / 3 if r < 2 else 1; q = lambda k, e: (x + s * (aw / 2 + .6) * (1 - k), top - .3 + (H + .5) * k + e); lift = .03 * (2 - r)
                m.hull([(px, py, z) for z in (z0 - .5 - lift, z1 + .55 + lift) for px, py in (q(f0, 0), q(f0, .26), q(f1, 0), q(f1, .2))], 'roof')
        m.box((x, top + H + .3, (z0 + z1) / 2), (.42, .28, z1 - z0 + 1.3), 'beam', .06)
        m.box((x, 2.5, z1 + .05), (2.4, 1.7, .18), 'beam', .04); m.box((x, 2.5, z1 + .12), (2.1, 1.4, .1), 'lit', .01)
        for k in (-.35, .35): m.box((x + k, 2.5, z1 + .17), (.1, 1.4, .08), 'beam', .01)
        m.box((x, 2.5, z1 + .17), (2.1, .1, .08), 'beam', .01)
        # El letrero, grande: se tiene que ver en una foto pequeña.
        bx = w * .06; by = h * .5; g = 1.35; m.box((bx, by + 1.35 * g, f + 1.4), (.2, .2, 2.8), 'beam', .04)
        m.box((bx, by, f + 1.5), (.24, 2.1 * g, 1.9 * g), 'plank', .06); K = lambda y, z, s, c, b: m.box((bx + s * .16, by + y * g, f + 1.5 + (z - 1.35) * g), c, b, .05)
        for s in (-1, 1):
            K(-.05, 1.25, s, (.12, 1.55, 1.15), 'petal_y'); K(.62, 1.25, s, (.16, .43, 1.35), 'petal_w')
            for y in (.15, -.35): K(y, 1.85, s, (.12, .19, .49), 'petal_y')
            K(-.1, 2.0, s, (.12, .86, .19), 'petal_y')
        # Dos banderas en lo alto.
        for px, py, pz in ((w / 2 - .2, h + d * .52 + .5, 0), (x, top + H + .2, z1)):
            m.cone((px, py, pz), .09, .07, 1.7, 'beam2', 6); m.ball((px, py + 1.75, pz), .16, 'petal_y'); m.hull([(px + a, py + b, pz + c) for a, b in ((.05, 1.55), (.05, .45), (1.7, 1.0)) for c in (-.05, .05)], 'petal_r')
    cottage('inn', 'roof', 10, 7, 7.4, 2, inn)
    m = M()
    for x in (-1.95, 0): m.box((x, .5, 0), (.18, 1.05, .18), 'beam', .04)
    for y in (.4, .76): m.box((0, y, .1), (4, .15, .08), 'beam2', .02, 0, .8 if y < .5 else -.6)
    m.save('fence_1')
    m = M(); n = 10
    for i in range(n):
        for r in range(2): a = (i + .5 * r) * 2 * np.pi / n; m.box((np.cos(a) * .78, .2 + r * .34, np.sin(a) * .78), (.3, .33, .5), ('rock', 'rock2')[(i + r) % 2], .05, -np.degrees(a))
    m.cone((0, .1, 0), .66, .66, .32, 'water', 10)
    for s in (-1, 1): m.box((s * .82, 1.3, 0), (.15, 1.9, .15), 'beam', .03)
    for s in (-1, 1): m.hull([(x, y, z) for x in (-1.15, 1.15) for y, z in ((2.1, s * .85), (2.2, s * .88), (2.72, 0), (2.86, 0))], 'roof')
    m.box((0, 1.75, 0), (1.7, .1, .1), 'beam2'); m.cone((0, 1.05, 0), .15, .2, .3, 'beam2', 8); m.box((0, 1.55, 0), (.03, .5, .03), 'hay', .005); m.save('well')
    m = M(); m.cone((0, 0, 0), .26, .2, .22, 'rock2', 8); m.cone((0, .2, 0), .075, .06, 2.1, 'iron', 6); m.cone((0, 2.28, 0), .1, .2, .1, 'iron', 6); m.cone((0, 2.37, 0), .15, .19, .36, 'lit', 6); m.cone((0, 2.73, 0), .27, .03, .24, 'iron', 6); m.save('lamp')
    m = M(); m.box((0, .95, 0), (.17, 1.95, .17), 'beam', .04)
    for y, s, t in ((1.62, 1, 0), (1.2, -1, 0)): m.hull([(s * x, y + dy, .12 + z) for z in (-.045, .045) for x, dy in ((-.35, -.16), (-.35, .16), (.72, .16), (.72, -.16), (.95, 0))], 'beam2')
    m.save('signpost')
    m = M()
    for r, n in enumerate((5, 4, 3)):
        for i in range(n):
            x = (i - (n - 1) / 2) * .36; y = .17 + r * .3; a = np.arange(7) * 2 * np.pi / 7; p = [(x + np.cos(b) * .175, y + np.sin(b) * .175) for b in a]; m.hull([(u, w, z) for u, w in p for z in (-.6, .6)], ('trunk', 'beam2')[(i + r) % 2]); m.hull([(x + (u - x) * .8, y + (w - y) * .8, z) for u, w in p for z in (-.63, .63)], 'hay')
    m.cone((1.55, -.05, .25), .4, .36, .5, 'trunk', 9); m.cone((1.55, .44, .25), .32, .32, .03, 'hay', 9); m.box((1.7, .85, .25), (.07, .95, .07), 'beam2', .02, 0, -28); m.box((1.5, .5, .25), (.14, .3, .07), 'rock', .02, 0, -28); m.save('woodpile')
    m = M(); m.box((0, .62, 0), (2.3, .12, 1.25), 'beam2', .03)
    for s in (-1, 1): m.box((0, .88, s * .62), (2.3, .42, .09), 'beam', .03)
    m.box((-1.12, .88, 0), (.09, .42, 1.2), 'beam', .03); m.ball((0, 1.0, 0), (1.05, .52, .58), 'hay', 3, .08, .7)
    for s in (-1, 1):
        a = np.arange(12) * np.pi / 6
        for z in (s * .78,): m.hull([(-.2 + np.cos(b) * .52, .5 + np.sin(b) * .52, z + d) for b in a for d in (-.06, .06)], 'beam'); m.hull([(-.2 + np.cos(b) * .38, .5 + np.sin(b) * .38, z + d) for b in a for d in (-.075, .075)], 'beam2'); m.hull([(-.2 + np.cos(b) * .1, .5 + np.sin(b) * .1, z + d) for b in a for d in (-.12, .12)], 'iron')
        m.box((1.75, .5, s * .4), (1.35, .1, .1), 'beam', .02, 0, -14)
    m.save('cart')
    m = M(); m.box((0, .03, 0), (3.4, .14, 2.5), 'soil', .05)
    for r in range(3):
        m.box((0, .13, (r - 1) * .78), (3.1, .16, .46), 'soil', .07)
        for i in range(5):
            x = (i - 2) * .62
            if r == 1: m.cone((x, .2, 0), .03, .2, .3, 'grass', 5); m.cone((x, .17, 0), .09, .05, .08, 'petal_y', 5)
            else: m.ball((x, .31, (r - 1) * .78), (.22, .17, .22), 'cabbage', i + r, .12)
    m.save('garden')
    m = M(); m.box((0, .24, 0), (1.5, .48, .5), 'beam2', .04); m.box((0, .47, 0), (1.56, .08, .56), 'beam', .02); m.box((0, .5, 0), (1.36, .06, .38), 'soil', .01)
    for i in range(6): x = (i - 2.5) * .24; m.ball((x, .58, (-1) ** i * .07), (.16, .14, .16), 'leaf', i); m.ball((x, .71 + .03 * (i % 2), (-1) ** i * .08), .085, ('petal_r', 'petal_w', 'petal_y')[i % 3], i, .05)
    m.save('planter')

def walls():
    """Paredes de la segunda taberna, todas de madera: tablas abajo, yeso y vigas arriba. 4 de ancho y 4 de alto; +z es el lado de dentro."""
    def planks(m, h, depth):
        m.box((0, h / 2, 0), (4, h, depth - .06), 'beam', .001)
        for i in range(10): m.box((-1.8 + i * .4, h / 2, 0), (.37, h - .02, depth), ('plank', 'plank2', 'plank')[i * 7 % 3], .025)
        m.box((0, .09, 0), (4, .18, depth + .12), 'beam', .02)
    def base(m, studs):
        planks(m, 1.25, .42); m.box((0, 2.4, 0), (4, 2.7, .3), 'plaster', .001)
        m.box((0, 1.27, 0), (4, .2, .56), 'beam', .03); m.box((0, 3.5, 0), (4, .2, .44), 'beam', .025); m.box((0, 3.81, 0), (4, .38, .68), 'beam', .05)
        for x in studs: m.box((x, 2.4, 0), (.22, 2.1, .42), 'beam2', .025)
    m = M(); base(m, (-2, 2, -.67, .67))
    for s in (-1, 1): m.box((s * 1.33, 2.4, 0), (.15, 2.25, .38), 'beam2', .02, 0, s * 27)
    m.save('wall_timber')
    m = M(); base(m, (-2, 2, -.95, .95)); m.save('wall_timber_braced')
    m = M(); base(m, (-2, 2, -1, 1))
    m.box((0, 2.42, 0), (1.8, 1.5, .46), 'beam', .03); m.box((0, 2.42, 0), (1.54, 1.24, .48), 'glass', .005)
    for x in (-.38, 0, .38): m.box((x, 2.42, 0), (.06, 1.26, .53), 'beam', .01)
    for y in (2.12, 2.72): m.box((0, y, 0), (1.56, .06, .53), 'beam', .01)
    m.box((0, 1.66, .22), (2, .12, .4), 'beam2', .03); m.save('wall_timber_window')
    m = M(); m.box((0, 1.9, 0), (.62, 3.8, .62), 'beam', .06); m.box((0, .12, 0), (.78, .24, .78), 'beam2', .04); m.box((0, 1.27, 0), (.74, .2, .74), 'beam2', .04); m.box((0, 3.5, 0), (.74, .2, .74), 'beam2', .04); m.box((0, 3.84, 0), (.9, .46, .9), 'beam2', .07); m.save('wall_timber_corner')
    # Lo de la taberna cerrada: la telaraña de un rincón (hacia +x y hacia abajo), el polvo del suelo y el día que entra por la puerta.
    m = M(); ends = [(1.25 * np.cos(a), -1.25 * np.sin(a)) for a in np.linspace(0, np.pi / 2, 5)]
    for x, y in ends: m.box((x / 2, y / 2, 0), (1.25, .022, .022), 'petal_w', .004, 0, np.degrees(np.arctan2(y, x)))
    for r in (.35, .62, .92):
        for (x0, y0), (x1, y1) in zip(ends, ends[1:]):
            p, q = np.array((x0, y0)) * r, np.array((x1, y1)) * r; d = q - p; c = (p + q) / 2 * .95
            m.box((c[0], c[1], 0), (np.hypot(*d) * 1.03, .018, .018), 'petal_w', .004, 0, np.degrees(np.arctan2(d[1], d[0])))
    m.save('cobweb')
    for k in (1, 2): m = M(); m.flat(blot(.8, 30 + k, sx=1.5), .012, 'stone'); m.flat(blot(.35, 40 + k), .016, 'stone2'); m.save('dust_%d' % k)
    m = M(); m.box((0, 1.5, 0), (7, 4, .1), 'glass', .001); m.save('daylight')
    # La mudanza: el prado, el solar con sus estacas y su cuerda, y la carretilla. Quien la empuja está en el origen y mira hacia +z.
    m = M(); m.box((0, -.06, 0), (160, .1, 110), 'dark', .001); m.save('meadow')
    m = M(); g = np.random.default_rng(6); edge = [(x, -6) for x in range(-12, 12, 2)] + [(12, z) for z in range(-6, 6, 2)] + [(x, 6) for x in range(12, -12, -2)] + [(-12, z) for z in range(6, -6, -2)]
    m.flat([(x + g.uniform(-.35, .35), z + g.uniform(-.35, .35)) for x, z in edge], .012, 'earth')
    for k in range(9): px, pz = g.uniform(-9.5, 9.5), g.uniform(-4.5, 4.5); m.flat([(a + px, b + pz) for a, b in blot(.9, 60 + k)], .016, 'rut')
    posts = [(-11.5, -5.5), (-4, -5.5), (4, -5.5), (11.5, -5.5), (11.5, 0), (11.5, 5.5), (-11.5, 5.5), (-11.5, 0)]
    for x, z in posts: m.box((x, .5, z), (.16, 1.1, .16), 'plank', .03); m.box((x, .98, z), (.2, .16, .2), 'petal_r', .02)
    for (xa, za), (xb, zb) in list(zip(posts, posts[1:]))[:5] + [(posts[6], posts[7]), (posts[7], posts[0])]: m.box(((xa + xb) / 2, .78, (za + zb) / 2), (abs(xb - xa) + .04, .05, abs(zb - za) + .04), 'petal_w', .01)
    m.save('lot')
    m = M(); m.box((0, .62, 2.0), (1.25, .1, 1.7), 'plank', .02)
    for s in (-1, 1):
        m.box((s * .6, .82, 2.0), (.08, .34, 1.7), 'plank2', .02); m.box((s * .44, .8, .95), (.09, .09, 1.0), 'beam2', .02); m.box((s * .5, .3, 1.3), (.11, .6, .11), 'beam', .02)
        ring = lambda r, x: [(x, .48 + r * np.cos(a), 2.15 + r * np.sin(a)) for a in np.arange(16) * np.pi / 8]
        m.hull(ring(.48, s * .69) + ring(.48, s * .8), 'plank2'); m.hull(ring(.36, s * .795) + ring(.36, s * .82), 'plank'); m.hull(ring(.1, s * .8) + ring(.1, s * .88), 'iron')
    for z in (1.17, 2.83): m.box((0, .82, z), (1.25, .34, .08), 'plank2', .02)
    m.save('handcart')
    # El portón de la fiesta: un arco de piedra por el que caben dos personas, y una de sus hojas, que gira por la bisagra (x = 0).
    m = M(); m.box((0, 3.81, 0), (4, .38, .74), 'cap', .05); m.box((0, 3.42, 0), (4, .44, .6), 'body', .03)
    for s in (-1, 1):
        for i in range(8): m.box((s * (1.8 - .03 * (i % 2)), .21 + i * .42, 0), (.4 + .06 * (i % 2), .4, .62 + .04 * (i % 2)), ('body', 'pale', 'rock')[i * 5 % 3], .04)
        m.box((s * 1.42, 3.12, 0), (.5, .26, .5), 'body', .05, 0, s * -38)
    m.box((0, 3.42, .3), (.5, .56, .14), 'pale', .05); m.save('gate')
    m = M()
    for i in range(4): m.box((.2 + i * .4, 1.6, 0), (.385, 3.18, .14), ('plank', 'plank2')[i % 2], .025)
    for y in (.5, 1.65, 2.75): m.box((.78, y, 0), (1.5, .14, .2), 'iron', .02)
    for z in (-.14, .14): m.box((1.38, 1.5, z), (.1, .34, .1), 'petal_y', .03)
    m.save('gate_leaf')
    # Lo que queda delante: un murete de tablas, su poste y los de la entrada, con farol.
    m = M(); planks(m, .86, .36); m.box((0, .91, 0), (4, .15, .58), 'beam2', .035); m.save('wall_timber_low')
    m = M(); m.box((0, .55, 0), (.5, 1.1, .5), 'beam', .05); m.box((0, 1.1, 0), (.66, .16, .66), 'beam2', .05); m.box((0, .09, 0), (.64, .18, .64), 'beam2', .03); m.save('wall_timber_low_corner')
    m = M(); m.box((0, 1, 0), (.52, 2, .52), 'beam', .05); m.box((0, .11, 0), (.7, .22, .7), 'beam2', .04); m.box((0, 1.98, 0), (.72, .18, .72), 'beam2', .05); m.cone((0, 2.06, 0), .17, .2, .36, 'lit', 6); m.cone((0, 2.42, 0), .3, .05, .22, 'iron', 6); m.save('door_post')
    m = M(); m.box((0, .95, 0), (.3, 1.9, .3), 'beam', .04); m.box((0, .1, 0), (.44, .2, .44), 'beam2', .03); m.box((0, 1.92, 0), (.46, .16, .46), 'beam2', .04); m.save('board_post')
    # El cristal y el marco que van dentro del hueco de wall_window.gltf, en mitad del grueso del muro.
    m = M(); w, y0, ys, top = .72, 1.72, 2.45, 2.98; q = [(-w * np.cos(k * np.pi / 10), ys + (top - ys) * np.sin(k * np.pi / 10)) for k in range(11)]; ring = [(-w, y0)] + q + [(w, y0)]
    m.hull([(x, y, z) for x, y in ring for z in (-.02, .02)], 'glass')
    for (xa, ya), (xb, yb) in zip(ring, ring[1:] + ring[:1]): m.box(((xa + xb) / 2, (ya + yb) / 2, 0), (np.hypot(xb - xa, yb - ya) + .05, .15, .14), 'beam2', .01, 0, np.degrees(np.arctan2(yb - ya, xb - xa)))
    m.box((0, 2.35, 0), (.08, 1.22, .1), 'beam2', .01); m.box((0, 2.36, 0), (1.4, .08, .1), 'beam2', .01); m.save('window_small')
    m = M(); m.box((0, 1.9, 0), (.84, 3.8, .84), 'body', .05); m.box((0, .1, 0), (.98, .2, .98), 'cap', .04); m.box((0, 3.82, 0), (1.14, .5, 1.14), 'cap', .07)
    for s in (-1, 1):
        for y in (.9, 2.0, 2.9): m.box((.12 * s * (-1) ** int(y), y, s * .42), (.34, .16, .05), 'pale', .02); m.box((s * .42, y + .35, .1 * s), (.05, .16, .34), 'pale', .02)
    m.save('wall_stone_corner')
if __name__ == '__main__': palette(); nature(); street(); props(); walls(); print()
