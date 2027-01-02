"""Personajes y animaciones propios, hechos con piezas de KayKit (CC0). Se lanza desde la raíz del proyecto."""
import json, os, struct, base64, hashlib, sys
import numpy as np
from PIL import Image
OUT = 'skins/tavern/models/'
KEPT = os.path.dirname(os.path.abspath(__file__)) + '/'
CT = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}

# ---------------------------------------------------------------- colores: de claro (arriba) a oscuro (abajo)
COLORS = {
    'skin': ('f8cba8', 'efa57c'), 'skin_tan': ('dba27a', 'b87852'), 'skin_dark': ('a87250', '7a4a33'),
    'black': ('24343a', '000000'), 'lash': ('2b2326', '120d10'), 'lips': ('d9707a', 'b04a5c'), 'blush': ('f2a08c', 'ea8f78'),
    'hair_brown': ('7d5138', '4b2c20'), 'hair_red': ('c2643a', '7d3420'), 'hair_blond': ('f0cf86', 'c48f45'),
    'hair_black': ('45393c', '171214'), 'hair_gray': ('b3aaa4', '71645f'), 'hair_chestnut': ('96592f', '552c17'),
    'blue': ('3f7fd6', '1b3c86'), 'blue_dark': ('2f5ba6', '152c63'), 'gold': ('ffdf6b', 'd98a1e'), 'feather': ('fff07c', 'ffab1f'),
    'white': ('ffffff', 'b9c6cf'), 'cream': ('fbf3e2', 'cbb698'), 'wine': ('a5394c', '5c1830'), 'wine_dark': ('7f2a3f', '431023'),
    'leather': ('7c5a43', '45301f'), 'leather_dark': ('564033', '2c1f18'), 'metal': ('b2c0c8', '626d73'),
    'green': ('3f9468', '1d5643'), 'wood': ('b8764a', '7c4528'), 'wood_dark': ('8f5636', '57301d'), 'pants': ('5b5560', '322e38'),
    'bread': ('e6a765', 'a8622c'), 'red': ('cf4a3c', '7c2424'), 'felt': ('4a444c', '231f27'), 'paper': ('f3e2b8', 'c9a873'),
}
NAMES = list(COLORS); COLS, ROWS, SIZE = 8, 4, 512
assert len(NAMES) <= COLS * ROWS
def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)
def palette():
    im = np.zeros((SIZE, SIZE, 3)); w, h = SIZE // COLS, SIZE // ROWS
    for i, n in enumerate(NAMES):
        a, b = map(rgb, COLORS[n]); t = np.linspace(0, 1, h)[:, None, None]
        im[i // COLS * h:(i // COLS + 1) * h, i % COLS * w:(i % COLS + 1) * w] = a * (1 - t) + b * t
    Image.fromarray(im.round().astype('u1')).save(OUT + 'people_texture.png', optimize=True)
def uv_of(cols, f):
    i = np.array([NAMES.index(c) for c in cols]); f = np.clip(f, .05, .95)
    return np.stack([(i % COLS + .5) / COLS, (i // COLS + f) / ROWS], 1)

# ---------------------------------------------------------------- leer KayKit
class Glb:
    def __init__(s, file):
        b = open((KEPT if file == 'Rogue.glb' else OUT) + file, 'rb').read(); n = struct.unpack_from('<I', b, 12)[0]
        s.g, s.d = json.loads(b[20:20 + n]), b[28 + n:]
    def acc(s, i):
        a = s.g['accessors'][i]; v = s.g['bufferViews'][a['bufferView']]; k = NC[a['type']]
        o = v.get('byteOffset', 0) + a.get('byteOffset', 0); assert 'byteStride' not in v
        r = np.frombuffer(s.d, CT[a['componentType']], a['count'] * k, o).reshape(a['count'], k)
        if a.get('normalized'): r = r / np.iinfo(r.dtype).max
        return r
BASE = Glb('Mage.glb'); NODES = BASE.g['nodes']; SKIN = BASE.g['skins'][0]
JOINTS = [NODES[j]['name'] for j in SKIN['joints']]; IBM = BASE.acc(SKIN['inverseBindMatrices'])
_cache = {}
class Piece:
    """Un trozo de malla suelto: posiciones, normales, huesos y color por vértice."""
    def __init__(s, pos, nrm, j, w, col, f, tri, cells=()):
        s.pos, s.nrm, s.j, s.w, s.col, s.f, s.tri, s.cells = pos, nrm, j, w, list(col), f, tri, set(cells)
    lo = property(lambda s: s.pos.min(0)); hi = property(lambda s: s.pos.max(0)); mid = property(lambda s: (s.lo + s.hi) / 2)
    def copy(s): return Piece(s.pos.copy(), s.nrm.copy(), s.j.copy(), s.w.copy(), list(s.col), s.f.copy(), s.tri.copy(), s.cells)
    def scale(s, k, about=None):
        c = s.mid if about is None else np.array(about, float); s.pos = c + (s.pos - c) * np.array(k, float); return s
    def move(s, d): s.pos = s.pos + np.array(d, float); return s
    def paint(s, c): s.col = [c] * len(s.pos); return s
    def without(s, cells):
        keep = ~np.array([any(s.cell[v] in cells for v in t) for t in s.tri]); s.tri = s.tri[keep]; return s
def pieces(file, mesh):
    if (file, mesh) not in _cache:
        a = Glb(file + '.glb'); g = a.g; jn = [g['nodes'][j]['name'] for j in g['skins'][0]['joints']]; order = np.array([JOINTS.index(x) for x in jn])
        mine = a.acc(g['skins'][0]['inverseBindMatrices']); assert np.allclose(mine, IBM[order], atol=2e-3), file
        node = next(n for n in g['nodes'] if 'mesh' in n and n['name'].endswith('_' + mesh)); out = []
        for p in g['meshes'][node['mesh']]['primitives']:
            at = p['attributes']; pos, nrm, uv, j, w = (a.acc(at[k]).astype(float) for k in ('POSITION', 'NORMAL', 'TEXCOORD_0', 'JOINTS_0', 'WEIGHTS_0'))
            tri = a.acc(p['indices']).reshape(-1, 3).astype(int); _, weld = np.unique(np.round(pos, 4), axis=0, return_inverse=True); weld = weld.ravel()
            par = list(range(weld.max() + 1))
            def find(x):
                while par[x] != x: par[x] = par[par[x]]; x = par[x]
                return x
            for t in weld[tri]:
                r = [find(x) for x in t]; par[r[0]] = r[1]; par[find(r[1])] = find(r[2])
            comp = np.array([find(x) for x in weld]); cell = [(int(min(u * 8, 7)), int(min(v * 4, 3))) for u, v in uv]
            for c in np.unique(comp):
                m = np.where(comp == c)[0]; new = -np.ones(len(pos), int); new[m] = range(len(m)); t = tri[np.isin(tri[:, 0], m)]
                q = Piece(pos[m], nrm[m], order[j[m].astype(int)], w[m], [None] * len(m), (uv[m, 1] * 4) % 1, new[t], [cell[i] for i in m]); q.cell = [cell[i] for i in m]; out.append(q)
        _cache[file, mesh] = out
    r = []
    for q in _cache[file, mesh]:
        c = q.copy(); c.cell = list(q.cell); r.append(c)
    return r
def dress(ps, colors):
    for p in ps: p.col = [colors[c] for c in p.cell]
    return ps

# ---------------------------------------------------------------- formas propias
def rigid(pos, tri, col, bone, smooth=True, f=None):
    """Una forma nueva, pegada a un hueso. El tono sale de la altura, como en KayKit."""
    pos = np.array(pos, float); tri = np.array(tri, int)
    if not smooth: pos = pos[tri.ravel()]; tri = np.arange(len(pos)).reshape(-1, 3)
    n = np.zeros_like(pos); fn = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]])
    for k in range(3): np.add.at(n, tri[:, k], fn)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); y = pos[:, 1]
    if f is None: f = .15 + .6 * (y.max() - y) / max(np.ptp(y), 1e-6)
    j = np.zeros((len(pos), 4), int); j[:, 0] = JOINTS.index(bone); w = np.zeros((len(pos), 4)); w[:, 0] = 1
    return Piece(pos, n, j, w, [col] * len(pos), np.array(f, float) * np.ones(len(pos)), tri)
def lathe(profile, col, bone='head', at=(0, 0, 0), n=14, squash=(1, 1), smooth=True):
    """Da la vuelta a un perfil [(radio, altura)], de abajo arriba."""
    pos, tri = [], []
    for r, y in profile:
        for i in range(n): a = 2 * np.pi * i / n; pos.append((r * np.cos(a) * squash[0] + at[0], y + at[1], r * np.sin(a) * squash[1] + at[2]))
    for k in range(len(profile) - 1):
        for i in range(n):
            a, b = k * n + i, k * n + (i + 1) % n; tri += [(a, a + n, b), (b, a + n, b + n)]
    return rigid(pos, tri, col, bone, smooth)
def ball(c, r, col, bone='head', n=10, m=6):
    r = np.array(r, float) * np.ones(3); p = [(max(np.sin(np.pi * k / m), 1e-3), -np.cos(np.pi * k / m)) for k in range(m + 1)]
    q = lathe(p, col, bone, n=n); q.pos = q.pos * r + np.array(c, float); return q
def turn(p, deg, axis, about):
    R = axis_rot(axis, np.radians(deg)); c = np.array(about, float); p.pos = (p.pos - c) @ R.T + c; p.nrm = p.nrm @ R.T; return p
def axis_rot(ax, a):
    ax = np.array(ax, float); ax /= np.linalg.norm(ax); K = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]])
    return np.eye(3) + np.sin(a) * K + (1 - np.cos(a)) * K @ K
def hit(ps, y, a):
    """Hasta dónde llega el cuerpo en esa dirección, a esa altura."""
    d = np.array([np.sin(a), 0, np.cos(a)]); o = np.array([0, y, 0.]); best = 0.
    for p in ps:
        A, B, C = (p.pos[p.tri[:, k]] for k in range(3)); e1, e2 = B - A, C - A; h = np.cross(d, e2); det = (e1 * h).sum(1)
        ok = abs(det) > 1e-9; inv = np.where(ok, 1 / np.where(ok, det, 1), 0); s = o - A; u = (s * h).sum(1) * inv; q = np.cross(s, e1)
        v = (q @ d) * inv; t = (e2 * q).sum(1) * inv; m = ok & (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (t > 0)
        if m.any(): best = max(best, t[m].max())
    return best
def cloth(ps, col, top, low, wide, gap=.022, rows=7, cols=9, half=None):
    """Tela ceñida al cuerpo por delante: el delantal. half(t) estrecha cada fila."""
    pos = []; src = np.concatenate([p.pos for p in ps]); J = np.concatenate([p.j for p in ps]); Wt = np.concatenate([p.w for p in ps])
    rad = np.zeros((rows, cols)); ang = np.zeros((rows, cols)); ys = np.linspace(top, low, rows)
    for r, y in enumerate(ys):
        for c in range(cols):
            ang[r, c] = np.radians(wide) * (half(r / (rows - 1)) if half else 1) * (c / (cols - 1) * 2 - 1); rad[r, c] = hit(ps, y, ang[r, c])
    # Lisa: sin los bultos del cinturón. El cuerpo que asome se mete para dentro.
    for _ in range(3):
        q = np.pad(rad, 1, mode='edge'); rad = np.median(np.stack([q[1 + a:rows + 1 + a, 1 + b:cols + 1 + b] for a in (-1, 0, 1) for b in (-1, 0, 1)]), axis=0)
    for r in range(1, rows): rad[r] = np.maximum(rad[r], rad[r - 1] * .97)
    a_max = ang[-1, -1]
    for p in ps:
        for i, (x, y, z) in enumerate(p.pos):
            a = np.arctan2(x, z); k = (top - y) / (top - low) * (rows - 1)
            if z <= 0 or abs(a) > a_max * 1.06 or not -.2 < k < rows - .6: continue
            row = int(np.clip(round(k), 0, rows - 1)); lim = min(np.interp(a, ang[q], rad[q]) for q in {row, max(row - 1, 0), min(row + 1, rows - 1)}) - .012; now = np.hypot(x, z)
            if now > lim: p.pos[i, [0, 2]] *= lim / now
    rad += gap
    pos = [(rad[r, c] * np.sin(ang[r, c]), ys[r], rad[r, c] * np.cos(ang[r, c])) for r in range(rows) for c in range(cols)]
    tri = []
    for r in range(rows - 1):
        for c in range(cols - 1):
            a = r * cols + c; tri += [(a, a + cols, a + 1), (a + 1, a + cols, a + cols + 1)]
    p = rigid(pos, tri, col, 'chest')
    for i, q in enumerate(p.pos): k = ((src - q) ** 2).sum(1).argmin(); p.j[i] = J[k]; p.w[i] = Wt[k]
    return p

# ---------------------------------------------------------------- escribir
class Out:
    def __init__(s): s.b = bytearray(); s.views = []; s.accs = []
    def add(s, a, kind, ct, target=None, box=False):
        a = np.ascontiguousarray(a, CT[ct]);
        while len(s.b) % 4: s.b.append(0)
        v = {'buffer': 0, 'byteOffset': len(s.b), 'byteLength': a.nbytes}
        if target: v['target'] = target
        s.views.append(v); s.b += a.tobytes(); d = {'bufferView': len(s.views) - 1, 'componentType': ct, 'count': len(a), 'type': kind}
        if box: d['min'] = a.reshape(len(a), -1).min(0).tolist(); d['max'] = a.reshape(len(a), -1).max(0).tolist()
        s.accs.append(d); return len(s.accs) - 1
def write(name, ps, skinned=True, clips=None):
    o = Out(); at = {}
    pos = np.concatenate([p.pos for p in ps]); base = np.cumsum([0] + [len(p.pos) for p in ps]); tri = np.concatenate([p.tri + b for p, b in zip(ps, base)])
    nrm = np.concatenate([p.nrm for p in ps]); uv = np.concatenate([uv_of(p.col, p.f) for p in ps])
    used = np.unique(tri); m = -np.ones(len(pos), int); m[used] = range(len(used)); tri = m[tri]
    at['POSITION'] = o.add(pos[used], 'VEC3', 5126, 34962, True); at['NORMAL'] = o.add(nrm[used], 'VEC3', 5126, 34962); at['TEXCOORD_0'] = o.add(uv[used], 'VEC2', 5126, 34962)
    if skinned:
        at['JOINTS_0'] = o.add(np.concatenate([p.j for p in ps])[used], 'VEC4', 5121, 34962); at['WEIGHTS_0'] = o.add(np.concatenate([p.w for p in ps])[used], 'VEC4', 5126, 34962)
    idx = o.add(tri.reshape(-1, 1), 'SCALAR', 5123, 34963)
    g = {'asset': {'version': '2.0', 'generator': 'TabernaGame'}, 'scene': 0,
         'materials': [{'name': 'people', 'doubleSided': True, 'pbrMetallicRoughness': {'baseColorTexture': {'index': 0}, 'metallicFactor': 0, 'roughnessFactor': .6}}],
         'textures': [{'source': 0, 'sampler': 0}], 'samplers': [{'magFilter': 9729, 'minFilter': 9987}], 'images': [{'uri': 'people_texture.png'}],
         'meshes': [{'name': name, 'primitives': [{'attributes': at, 'indices': idx, 'material': 0}]}]}
    if skinned:
        nodes = []; old = [i for i, n in enumerate(NODES) if 'mesh' not in n]; new = {a: b for b, a in enumerate(old)}
        for i in old:
            n = {k: v for k, v in NODES[i].items() if k != 'children'}; ch = [new[c] for c in NODES[i].get('children', []) if c in new]
            if NODES[i]['name'] == 'Rig_Medium': ch.append(len(old)); root = new[i]
            if ch: n['children'] = ch
            nodes.append(n)
        nodes.append({'name': name + '_body', 'mesh': 0, 'skin': 0}); g['nodes'] = nodes; g['scenes'] = [{'nodes': [root]}]
        g['skins'] = [{'joints': [new[j] for j in SKIN['joints']], 'inverseBindMatrices': o.add(IBM, 'MAT4', 5126)}]
        if clips:
            byname = {n['name']: i for i, n in enumerate(nodes)}; g['animations'] = []
            for cn, (times, tracks) in clips.items():
                t = o.add(np.array(times)[:, None], 'SCALAR', 5126, None, True); sam, ch = [], []
                for (bone, path), v in tracks.items():
                    sam.append({'input': t, 'output': o.add(v, 'VEC4' if path == 'rotation' else 'VEC3', 5126), 'interpolation': 'LINEAR'}); ch.append({'sampler': len(sam) - 1, 'target': {'node': byname[bone], 'path': path}})
                g['animations'].append({'name': cn, 'samplers': sam, 'channels': ch})
    else: g['nodes'] = [{'name': name, 'mesh': 0}]; g['scenes'] = [{'nodes': [0]}]
    g['accessors'] = o.accs; g['bufferViews'] = o.views; g['buffers'] = [{'uri': name + '.bin', 'byteLength': len(o.b)}]; g['extras'] = {'bin': hashlib.md5(bytes(o.b)).hexdigest()}
    open(OUT + name + '.bin', 'wb').write(bytes(o.b)); open(OUT + name + '.gltf', 'w', newline='\n').write(json.dumps(g, separators=(',', ':')) + '\n'); print(name, len(tri), 'triángulos', len(o.b) // 1024, 'KB')

# ---------------------------------------------------------------- personajes
is_eye = lambda p: p.cells == {(2, 0)}
is_nose = lambda p: p.cells == {(0, 0)} and p.hi[0] < .2 and p.lo[0] > -.2
is_brow = lambda p: p.cells == {(1, 0)} and p.hi[1] < 1.9 and p.lo[1] > 1.6 and abs(p.mid[0]) < .25 and p.hi[0] - p.lo[0] < .35
is_beard = lambda p: p.cells == {(1, 0)} and p.hi[1] < 1.55 and p.hi[0] - p.lo[0] < .25
def head(file, hair, skin='skin', woman=False, beard=True):
    out = []
    for p in dress(pieces(file, 'Head'), {(0, 0): skin, (1, 0): hair, (2, 0): 'black', (3, 0): 'gold'}):
        if is_beard(p) and not beard: continue
        if woman:
            side = np.sign(p.mid[0])
            if is_brow(p): turn(p.scale((.85, .42, 1)), -side * 7, (0, 0, 1), p.mid).move((0, .035, 0))
            if is_nose(p): p.scale((.72, .7, .8), (0, 1.5, .42))
            if is_eye(p):
                p.scale((1.12, 1.18, 1)); c = p.mid
                # Una pestaña hacia fuera, que se ve también de lejos.
                out.append(rigid([c + (side * .02, .075, .05), c + (side * .065, .045, .04), c + (side * .095, .088, .02), c + (side * .05, .085, .045)], [(0, 1, 2), (0, 2, 3)], 'lash', 'head', f=.5))
        out.append(p)
    if woman:
        out.append(ball((0, 1.385, .438), (.062, .026, .03), 'lips'))
        for s in (-1, 1): out.append(ball((s * .29, 1.45, .375), (.06, .036, .03), 'blush'))
    return out
def legs(file, colors): return [p for m in ('LegLeft', 'LegRight') for p in dress(pieces(file, m), colors)]
def arms(file, colors): return [p for m in ('ArmLeft', 'ArmRight') for p in dress(pieces(file, m), colors)]

def boss():
    c = {(0, 1): 'blue', (3, 0): 'gold', (4, 0): 'gold', (5, 0): 'leather', (7, 1): 'pants', (0, 2): 'cream', (2, 2): 'green'}
    ps = dress(pieces('Mage', 'Body'), c) + arms('Mage', {(0, 1): 'white', (4, 0): 'blue', (7, 2): 'skin'}) + legs('Mage', {(3, 2): 'leather_dark', (7, 1): 'pants'})
    h = head('Knight', 'hair_chestnut')
    for p in h:
        if is_brow(p): p.scale((1, 1.2, 1)); continue
        # El pelo de arriba cabe dentro del sombrero.
        up = p.pos[:, 1] > 1.9; p.pos[up, 1] = 1.9 + (p.pos[up, 1] - 1.9) * .3
    for p in dress(pieces('Ranger', 'Head'), {(0, 0): 'skin', (1, 0): 'hair_chestnut', (2, 0): 'black'}):
        if is_beard(p) and p.lo[1] > 1.4: h.append(p.scale((1.65, 1.6, 1.5), (0, 1.47, .42)).move((0, -.012, .03)))
    hat = [lathe([(.44, .0), (.74, .015), (.78, .05), (.74, .085), (.5, .1)], 'blue', n=18), lathe([(.505, .07), (.525, .1), (.525, .2), (.5, .22)], 'gold', n=18),
           lathe([(.5, .2), (.6, .3), (.6, .42), (.45, .53), (.2, .57), (.001, .575)], 'blue', n=18)]
    # La pluma: una hoja larga que se dobla hacia atrás.
    line = [np.array(q, float) for q in [(.53, .16, .22), (.66, .36, .1), (.72, .56, -.12), (.7, .7, -.4), (.6, .72, -.7), (.5, .62, -.95)]]; wide = [.04, .13, .19, .2, .15, .02]
    pos, tri = [], []
    for i, q in enumerate(line):
        d = line[min(i + 1, 5)] - line[max(i - 1, 0)]; n = np.cross(d, (1, .15, .2)); n /= np.linalg.norm(n); s = np.array((.055, 0, .02)) * (wide[i] / .2)
        pos += [q - n * wide[i], q + s, q + n * wide[i], q - s]
    for i in range(5):
        for k in range(4): a, b = i * 4 + k, i * 4 + (k + 1) % 4; tri += [(a, a + 4, b), (b, a + 4, b + 4)]
    hat.append(rigid(pos, tri, 'feather', 'head', False)); hat.append(ball((.53, .15, .22), .075, 'white'))
    for p in hat: turn(p, -7, (0, 0, 1), (0, 0, 0)); turn(p, -6, (1, 0, 0), (0, 0, 0)); p.move((0, 1.9, -.01))
    write('boss', ps + h + hat)

def innkeeper():
    '''El mismo hombre, antes de prosperar: remangado, con mandil de cuero, gorra y un trapo al hombro.'''
    c = {(0, 1): 'blue', (1, 1): 'cream', (3, 0): 'metal', (5, 0): 'leather_dark', (6, 0): 'leather_dark', (7, 1): 'leather_dark'}
    body = [p for p in dress(pieces('Rogue', 'Body'), c) if p.cells != {(5, 0)}]
    ps = body + arms('Rogue', {(0, 0): 'skin', (0, 1): 'cream', (1, 1): 'cream', (3, 0): 'skin', (5, 0): 'cream', (7, 2): 'skin'}) + legs('Rogue', {(3, 2): 'leather_dark', (7, 1): 'pants'})
    ps += [cloth(body, 'leather', .92, .34, 64, half=lambda t: .6 if t < .3 else 1)]
    ps += [turn(rigid(*slab((.25, 1.19, .02), (.2, .035, .5)), 'white', 'chest', False), -14, (0, 0, 1), (.25, 1.19, 0)), rigid(*slab((.25, 1.04, .28), (.19, .3, .035)), 'white', 'chest', False), rigid(*slab((.25, 1.08, -.23), (.19, .24, .035)), 'white', 'chest', False)]
    h = head('Knight', 'hair_chestnut')
    for p in h:
        if is_brow(p): p.scale((1, 1.2, 1)); continue
        up = p.pos[:, 1] > 1.95; p.pos[up, 1] = 1.95 + (p.pos[up, 1] - 1.95) * .45
    for p in dress(pieces('Ranger', 'Head'), {(0, 0): 'skin', (1, 0): 'hair_chestnut', (2, 0): 'black'}):
        if is_beard(p) and p.lo[1] > 1.4: h.append(p.scale((1.65, 1.6, 1.5), (0, 1.47, .42)).move((0, -.012, .03)))
    cap = [lathe([(.5, 0), (.53, .03), (.53, .1), (.5, .12)], 'blue_dark', n=18), lathe([(.5, .1), (.585, .17), (.57, .27), (.42, .35), (.2, .385), (.001, .39)], 'blue', n=18), ball((0, .39, 0), (.06, .045, .06), 'blue_dark')]
    for p in cap: turn(p, 7, (0, 0, 1), (0, 0, 0)); turn(p, -7, (1, 0, 0), (0, 0, 0)); p.move((0, 1.93, -.02))
    write('innkeeper', ps + h + cap)

def crier():
    '''El pregonero: casaca roja, tricornio y un pergamino bajo el cinturón. La campana va aparte.'''
    c = {(0, 1): 'red', (3, 0): 'gold', (4, 0): 'gold', (5, 0): 'leather_dark', (7, 1): 'felt', (0, 2): 'red', (2, 2): 'red'}
    body = [p for p in dress(pieces('Mage', 'Body'), c)]
    for p in body: p.without({(0, 2), (2, 2)})
    ps = body + arms('Mage', {(0, 1): 'red', (4, 0): 'gold', (7, 2): 'skin'}) + legs('Mage', {(3, 2): 'leather_dark', (7, 1): 'cream'})
    # La chorrera: tres volantes blancos.
    for y, r in ((1.13, .15), (1.02, .125), (.92, .1)): ps.append(ball((0, y, hit(body, y, 0) + .01), (r, .075, .055), 'white', 'chest'))
    h = head('Knight', 'hair_gray')
    for p in h:
        if is_brow(p): turn(p, -np.sign(p.mid[0]) * 24, (0, 0, 1), p.mid).move((0, .03, 0)); continue
        up = p.pos[:, 1] > 1.9; p.pos[up, 1] = 1.9 + (p.pos[up, 1] - 1.9) * .3
    for p in dress(pieces('Ranger', 'Head'), {(0, 0): 'skin', (1, 0): 'hair_gray', (2, 0): 'black'}):
        if is_beard(p) and p.lo[1] > 1.4: h.append(p.scale((1.8, 1.5, 1.5), (0, 1.47, .42)).move((0, -.012, .03)))
    # El tricornio: el ala sube por tres lados y deja tres picos, uno delante.
    n = 36; a = np.arange(n) * 2 * np.pi / n; k = (1 + np.cos(3 * a)) / 2
    def brim(r0, r1, y1, col, lift=0):
        pos = [(r0 * np.sin(t), .02, r0 * np.cos(t)) for t in a] + [(r * np.sin(t), y, r * np.cos(t)) for t, r, y in zip(a, r1, y1)]
        return rigid(pos, [q for i in range(n) for q in ((i, i + n, (i + 1) % n), ((i + 1) % n, i + n, (i + 1) % n + n))], col, 'head')
    rad = .6 + .3 * k ** 1.5; high = .34 - .24 * k
    hat = [brim(.5, rad, high, 'felt'), lathe([(.5, 0), (.52, .05), (.5, .26), (.4, .36), (.2, .41), (.001, .42)], 'felt', n=18)]
    line = [np.array((r * np.sin(t), y, r * np.cos(t))) for t, r, y in zip(a, rad, high)]; pos = []; tri = []
    for q in line:
        o = np.array((q[0], 0, q[2])) / np.hypot(q[0], q[2]) * .03; pos += [q - o, q + (0, .035, 0), q + o, q - (0, .035, 0)]
    for i in range(n):
        for s in range(4): b, d = i * 4 + s, i * 4 + (s + 1) % 4; e, g = (b + 4) % (4 * n), (d + 4) % (4 * n); tri += [(b, e, d), (d, e, g)]
    hat.append(rigid(pos, tri, 'gold', 'head'))
    for p in hat: turn(p, -5, (1, 0, 0), (0, 0, 0)); p.move((0, 1.9, -.01))
    # El pergamino, enrollado y con su cinta.
    roll = [lathe([(.001, -.24), (.075, -.24), (.075, .24), (.001, .24)], 'paper', 'hips', n=10), lathe([(.08, -.035), (.08, .035)], 'gold', 'hips', n=10)]
    for p in roll: turn(p, 28, (0, 0, 1), (0, 0, 0)); p.move((.3, .62, .3))
    write('crier', ps + h + hat + roll)

def waiter(name, file, hair, skin='skin', beard=False):
    c = {(0, 1): 'wine', (1, 1): 'cream', (3, 0): 'metal', (5, 0): 'leather', (6, 0): 'leather', (7, 1): 'leather_dark'}
    body = [p for p in dress(pieces('Rogue', 'Body'), c) if p.cells != {(5, 0)}]
    ps = body + arms('Rogue', {(0, 0): skin, (0, 1): 'cream', (1, 1): 'cream', (3, 0): skin, (5, 0): 'cream', (7, 2): skin}) + legs('Rogue', {(3, 2): 'leather_dark', (7, 1): 'leather'})
    ps += [cloth(body, 'white', .9, .36, 62, half=lambda t: .55 if t < .3 else 1)]
    write(name, ps + head(file, hair, skin, beard=beard))

def waitress(name, file, hair, skin='skin', style='bun'):
    c = {(0, 1): 'wine', (3, 0): 'white', (4, 0): 'cream', (5, 0): 'white', (7, 1): 'wine_dark', (0, 2): 'wine', (2, 2): 'wine'}
    body = [p for p in dress(pieces('Mage', 'Body'), c) if p.cells != {(3, 0)}]
    for p in body:
        p.without({(0, 2), (2, 2)}); t = np.clip((.66 - p.pos[:, 1]) / .31, 0, 1)
        # La falda: más larga y más ancha que la túnica.
        p.pos[:, 0] *= 1 + .2 * t; p.pos[:, 2] *= 1 + .2 * t; p.pos[:, 1] -= .13 * t
        waist = np.exp(-((p.pos[:, 1] - .74) / .1) ** 2); p.pos[:, 0] *= 1 - .1 * waist; p.pos[:, 2] *= 1 - .08 * waist
    ps = body + arms('Mage', {(0, 1): 'cream', (4, 0): 'wine', (7, 2): skin}) + legs('Mage', {(3, 2): 'leather', (7, 1): 'cream'})
    ps += [cloth(body, 'white', 1.0, .27, 60, half=lambda t: .5 if t < .33 else 1)]
    h = head(file, hair, skin, True)
    if style == 'bun': h += [ball((0, 2.27, -.2), (.25, .23, .25), hair), lathe([(.17, 2.12), (.235, 2.14), (.17, 2.2)], 'white', at=(0, 0, -.18))]
    if style == 'scarf':
        # Un pañuelo que recoge el pelo.
        h += [lathe([(.545, 0), (.57, .07), (.5, .25), (.3, .37), (.001, .41)], 'white', n=16, squash=(1.03, 1)).move((0, 1.86, -.06)), ball((-.09, 1.84, -.63), (.11, .08, .05), 'white'), ball((.09, 1.84, -.63), (.11, .08, .05), 'white')]
        turn(h[-3], -10, (1, 0, 0), (0, 1.9, 0))
    if style == 'flower': h += [ball((.47 + .085 * np.cos(a), 1.93 + .085 * np.sin(a), .2), .06, 'lips') for a in np.arange(5) * 2 * np.pi / 5] + [ball((.5, 1.93, .22), .055, 'gold')]
    write(name, ps + h)

def crown(r=.47, y=1.93, points=8, high=.3):
    """Un aro de oro con puntas y una piedra en cada una."""
    a = np.arange(points * 2) * np.pi / points; pos, tri = [], []; n = len(a)
    for k, (rr, lo) in enumerate(((r, 0), (r + .035, 0))):
        pos += [(rr * np.sin(t), lo, rr * np.cos(t)) for t in a] + [((rr + .05) * np.sin(t), high if i % 2 == 0 else high * .42, (rr + .05) * np.cos(t)) for i, t in enumerate(a)]
        for i in range(n): j = (i + 1) % n; b = k * 2 * n; tri += [(b + i, b + i + n, b + j), (b + j, b + i + n, b + j + n)]
    out = [rigid(pos, tri, 'gold', 'head', False), lathe([(r + .03, -.02), (r + .075, .0), (r + .075, .07), (r + .03, .09)], 'gold', n=20)]
    for i, t in enumerate(a[::2]): out += [ball(((r + .05) * np.sin(t), high + .02, (r + .05) * np.cos(t)), .045, 'white', n=8, m=5), ball(((r + .08) * np.sin(t + np.pi / points), .035, (r + .08) * np.cos(t + np.pi / points)), (.045, .04, .045), ('red', 'green')[i % 2], n=8, m=5)]
    for p in out: turn(p, -5, (1, 0, 0), (0, 0, 0)); p.move((0, y, -.02))
    return out
def cape(col, low=.14):
    """Una capa que cae de los hombros por detrás, con su vuelta de armiño."""
    rows, cols = 7, 11; pos, tri = [], []
    for r in range(rows):
        t = r / (rows - 1); y = 1.2 - (1.2 - low) * t; w = .36 + .2 * t; d = .27 + .15 * t
        for c in range(cols): u = np.radians(78) * (c / (cols - 1) * 2 - 1); pos.append((w * np.sin(u), y, -d * np.cos(u) * (1 + .05 * np.cos(u * 9) * t) - .02))
    for r in range(rows - 1):
        for c in range(cols - 1): a = r * cols + c; tri += [(a, a + 1, a + cols), (a + 1, a + cols + 1, a + cols)]
    edge = [ball(pos[(rows - 1) * cols + c], (.085, .06, .07), 'white', 'chest', 7, 5) for c in range(cols)]
    fur = lathe([(.25, 1.12), (.41, 1.1), (.43, 1.17), (.36, 1.25), (.25, 1.27)], 'white', 'chest', n=16, squash=(1, .84))
    spots = [ball((.42 * np.sin(t), 1.175, .355 * np.cos(t)), (.018, .034, .018), 'black', 'chest', 6, 4) for t in np.arange(9) * 2 * np.pi / 9 + .2]
    return [rigid(pos, tri, col, 'chest')] + edge + [fur] + spots

def king():
    '''El rey: casaca roja, capa con armiño, bigote, perilla blanca y corona.'''
    c = {(0, 1): 'red', (3, 0): 'gold', (4, 0): 'gold', (5, 0): 'leather_dark', (7, 1): 'felt', (0, 2): 'red', (2, 2): 'red'}
    body = dress(pieces('Mage', 'Body'), c)
    for p in body: p.without({(0, 2), (2, 2)})
    ps = body + arms('Mage', {(0, 1): 'red', (4, 0): 'white', (7, 2): 'white'}) + legs('Mage', {(3, 2): 'leather_dark', (7, 1): 'cream'})
    h = head('Knight', 'hair_gray')
    for p in h:
        if is_brow(p): turn(p, -np.sign(p.mid[0]) * 22, (0, 0, 1), p.mid).move((0, .03, 0)); continue
        up = p.pos[:, 1] > 1.95; p.pos[up, 1] = 1.95 + (p.pos[up, 1] - 1.95) * .45
    for p in dress(pieces('Ranger', 'Head'), {(0, 0): 'skin', (1, 0): 'hair_gray', (2, 0): 'black'}):
        if is_beard(p): h.append(p.scale((1.55, 1.45, 1.5), (0, 1.47, .42)).move((0, -.012, .03)))
    write('king', ps + cape('red') + h + crown())

def noble_1():
    '''Un noble: casaca granate, cuello de encaje y boina con pluma. Sin corona: esa es del rey.'''
    c = {(0, 1): 'wine', (3, 0): 'gold', (4, 0): 'gold', (5, 0): 'leather_dark', (7, 1): 'felt', (0, 2): 'wine', (2, 2): 'wine'}
    body = dress(pieces('Mage', 'Body'), c)
    for p in body: p.without({(0, 2), (2, 2)})
    ps = body + arms('Mage', {(0, 1): 'wine', (4, 0): 'cream', (7, 2): 'skin'}) + legs('Mage', {(3, 2): 'leather_dark', (7, 1): 'cream'})
    ps.append(lathe([(.24, 1.13), (.4, 1.12), (.42, 1.17), (.36, 1.22), (.24, 1.24)], 'cream', 'chest', n=16, squash=(1, .84)))
    h = head('Knight', 'hair_black')
    for p in h:
        if not is_brow(p): up = p.pos[:, 1] > 1.9; p.pos[up, 1] = 1.9 + (p.pos[up, 1] - 1.9) * .3
    for p in dress(pieces('Ranger', 'Head'), {(0, 0): 'skin', (1, 0): 'hair_black', (2, 0): 'black'}):
        if is_beard(p) and p.lo[1] > 1.4: h.append(p.scale((1.5, 1.4, 1.5), (0, 1.47, .42)).move((0, -.012, .03)))
    hat = [lathe([(.47, .0), (.52, .03), (.5, .09)], 'gold', n=18), lathe([(.5, .06), (.66, .12), (.68, .2), (.5, .3), (.2, .34), (.001, .345)], 'wine', n=18), ball((.5, .1, .2), .07, 'gold')]
    hat.append(turn(ball((.5, .42, -.02), (.05, .34, .13), 'white', n=10, m=8), 28, (1, 0, 0), (.5, .1, .1)))
    for p in hat: turn(p, 9, (0, 0, 1), (0, 0, 0)); turn(p, -6, (1, 0, 0), (0, 0, 0)); p.move((0, 1.88, -.01))
    write('noble_1', ps + h + hat)

def queen(): lady('queen', 'green', 'hair_black', 'skin_tan', [p.move((0, .05, .0)) for p in crown(.5, 1.9, 6, .2)])
def noble_2(): lady('noble_2', 'blue_dark', 'hair_blond', 'skin', [])
def lady(name, col, hair, skin, on_head):
    '''Una dama: vestido largo con oro, moño y collar. La reina, además, con corona.'''
    c = {(0, 1): col, (3, 0): 'gold', (4, 0): 'gold', (5, 0): 'gold', (7, 1): col, (0, 2): col, (2, 2): col}
    body = [p for p in dress(pieces('Mage', 'Body'), c) if p.cells != {(3, 0)}]
    for p in body:
        p.without({(0, 2), (2, 2)}); t = np.clip((.66 - p.pos[:, 1]) / .31, 0, 1)
        # El vestido, hasta casi el suelo y con vuelo.
        p.pos[:, 0] *= 1 + .34 * t; p.pos[:, 2] *= 1 + .34 * t; p.pos[:, 1] -= .2 * t
        waist = np.exp(-((p.pos[:, 1] - .74) / .1) ** 2); p.pos[:, 0] *= 1 - .12 * waist; p.pos[:, 2] *= 1 - .1 * waist
    ps = body + arms('Mage', {(0, 1): col, (4, 0): 'gold', (7, 2): skin}) + legs('Mage', {(3, 2): 'gold', (7, 1): 'cream'})
    ps += [cloth(body, 'feather', 1.0, .2, 30, half=lambda t: .55 + .45 * t)]
    ps += [ball((.3 * np.sin(t), 1.17 - .07 * np.cos(t), hit(body, 1.1, 0) * np.cos(t) + .0), .038, 'white', 'chest', 7, 5) for t in np.linspace(-1.1, 1.1, 9)]
    h = head('Mage', hair, skin, True) + [ball((0, 2.27, -.2), (.25, .25, .25), hair), lathe([(.17, 2.1), (.24, 2.12), (.17, 2.2)], 'gold', at=(0, 0, -.18))]
    write(name, ps + h + on_head)

def regalia():
    """Lo del rey: el trono, su mesa, el banquete y la alfombra."""
    # El trono: el cojín, a la altura de los taburetes. Mira hacia +z
    t = [box((0, .05, .02), (1.3, .1, 1.3), 'wine_dark'), box((0, .105, .02), (1.18, .02, 1.18), 'gold'), box((0, .34, .0), (.86, .24, .8), 'wood'), box((0, .24, .41), (.86, .07, .03), 'gold')]
    t += [box((0, .49, .02), (.74, .09, .72), 'red'), box((0, 1.25, -.38), (.92, 1.7, .14), 'wood'), box((0, 1.24, -.3), (.66, 1.3, .06), 'red')]
    for s in (-1, 1):
        t += [box((s * .44, .28, .37), (.13, .38, .13), 'wood_dark'), box((s * .45, 1.12, -.38), (.13, 2.1, .18), 'gold'), ball((s * .45, 2.25, -.38), .1, 'gold'), box((s * .47, .82, .02), (.14, .09, .78), 'gold'), box((s * .47, .64, .34), (.11, .32, .11), 'wood'), ball((s * .47, .83, .43), (.095, .085, .085), 'gold')]
        for y in (.95, 1.55): t.append(ball((s * .17, y, -.265), (.03, .03, .02), 'gold', n=8, m=5))
    for y in (.8, 1.25, 1.7): t.append(ball((0, y, -.265), (.03, .03, .02), 'gold', n=8, m=5))
    # Lo alto del respaldo: una corona en relieve.
    t.append(rigid(*_plate([(-.45, 2.05), (.45, 2.05), (.5, 2.5), (.24, 2.3), (0, 2.66), (-.24, 2.3), (-.5, 2.5)], -.45, -.31), 'gold', 'head', False))
    t += [ball((0, 2.25, -.3), (.075, .09, .05), 'red'), ball((0, 2.7, -.38), .06, 'white'), ball((.5, 2.53, -.38), .05, 'white'), ball((-.5, 2.53, -.38), .05, 'white')]
    static('throne', t)
    m = [box((0, .95, 0), (2.0, .1, 1.0), 'wood_dark'), box((0, 1.005, 0), (1.9, .012, .94), 'gold'), box((0, 1.012, 0), (1.78, .012, .84), 'red'), box((0, .78, .505), (1.9, .34, .012), 'red'), box((0, .63, .512), (1.9, .05, .012), 'gold'), box((0, .78, -.505), (1.9, .3, .012), 'red')]
    for x in (-.86, .86):
        m += [lathe([(.11, 0), (.07, .1), (.1, .4), (.06, .62), (.1, .9)], 'gold', at=(x, 0, z), n=8) for z in (-.36, .36)]
    m += candles(.72, .06, 1.02) + [lathe([(.07, 0), (.08, .02), (.025, .05), (.025, .13), (.085, .18), (.1, .31), (.085, .31), (.07, .2), (.001, .19)], 'gold', at=(-.62, 1.02, .1), n=10)]
    static('throne_table', m)
    # La mesa larga del rey, con el mantel hasta casi el suelo.
    r = [box((0, .95, 0), (6.2, .1, 1.2), 'wood_dark'), box((0, 1.005, 0), (6.1, .012, 1.14), 'gold'), box((0, 1.012, 0), (5.96, .012, 1.02), 'cream'), box((0, .58, .605), (6.1, .74, .012), 'red'), box((0, .25, .612), (6.1, .06, .012), 'gold')]
    for x in (-2.95, 2.95): r += [box((x, .45, z), (.14, .9, .14), 'wood_dark') for z in (-.45, .45)]
    for x in (-2, 0, 2): r.append(rigid(*_plate([(x - .38, .92), (x + .38, .92), (x + .38, .55), (x, .3), (x - .38, .55)], .61, .625), 'gold', 'head', False))
    static('royal_table', r)
    # El banquete: un asado enorme en su fuente, con copas, pan y velas
    f = [lathe([(.001, .0), (.95, .0), (1.12, .07), (1.14, .1), (1.08, .1), (.94, .04), (.001, .04)], 'gold', n=26, squash=(1, .74))]
    for i in range(16): a = i * np.pi / 8; f.append(ball((.84 * np.cos(a), .1, .6 * np.sin(a)), (.17, .07, .13), 'green', n=7, m=4))
    f += [ball((0, .44, 0), (.56, .38, .42), 'bread', n=18, m=10), ball((.34, .5, 0), (.34, .31, .33), 'bread', n=14, m=8)]
    for s in (-1, 1):
        leg = [ball((0, 0, 0), (.3, .2, .19), 'bread', n=12, m=7), lathe([(.07, 0), (.05, .12), (.05, .26)], 'cream', n=8), ball((-.04, .3, 0), .07, 'white', n=8), ball((.04, .3, 0), .07, 'white', n=8)]
        for p in leg[1:]: turn(p, 90, (0, 0, 1), (0, 0, 0)); p.move((-.26, 0, 0))
        for p in leg: turn(p, -28, (0, 0, 1), (0, 0, 0)); turn(p, s * 16, (0, 1, 0), (0, 0, 0)); p.move((-.42, .42, s * .3))
        f += leg + [turn(ball((.12, .47, s * .41), (.27, .15, .09), 'bread', n=10, m=6), 14, (0, 0, 1), (.12, .47, s * .41))]
    f += [ball((.7, .2, .22), .14, 'red', n=12), ball((.72, .2, -.2), .13, 'red', n=12), ball((.05, .17, .55), .12, 'red', n=12), ball((-.28, .17, .56), .11, 'feather', n=10)]
    for x, z in ((.34, .62), (.43, .54), (.4, .66), (.49, .62), (.42, .6)): f.append(ball((x, .2 + .06 * (x == .42), z), .075, 'wine', n=8, m=5))
    static('feast', f)
    static('feast_goblet', [lathe([(.11, 0), (.12, .03), (.035, .07), (.035, .2), (.13, .28), (.15, .48), (.13, .48), (.11, .31), (.001, .3)], 'gold', n=12), lathe([(.001, .42), (.135, .42), (.135, .425), (.001, .425)], 'wine', n=12)])
    static('feast_candles', candles(0, 0, 0))
    static('carpet', [box((0, .012, 0), (2.4, .024, 4), 'red'), box((1.08, .026, 0), (.12, .012, 4), 'gold'), box((-1.08, .026, 0), (.12, .012, 4), 'gold')])
def candles(x, z, y):
    """Un candelabro de tres velas."""
    out = [lathe([(.13, 0), (.14, .03), (.03, .07), (.03, .42), (.05, .45)], 'gold', at=(x, y, z), n=10), box((x, y + .3, z), (.38, .035, .035), 'gold')]
    for s, h in ((-1, .32), (0, .45), (1, .32)):
        c = (x + s * .19, y + h, z); out += [lathe([(.05, 0), (.06, .03)], 'gold', at=c, n=8), lathe([(.035, .02), (.032, .2), (.001, .2)], 'cream', at=c, n=8), lathe([(.001, .2), (.035, .25), (.02, .31), (.001, .36)], 'feather', at=c, n=7)]
    return out
def _plate(pts, z0, z1):
    """Un contorno con grueso, en estrella desde su centro."""
    n = len(pts); cx = sum(p[0] for p in pts) / n; cy = min(p[1] for p in pts) + .08; pos = [(x, y, z) for z in (z0, z1) for x, y in pts] + [(cx, cy, z0), (cx, cy, z1)]; tri = []
    for i in range(n): j = (i + 1) % n; tri += [(i, 2 * n, j), (i + n, j + n, 2 * n + 1), (i, j, i + n), (j, j + n, i + n)]
    return pos, tri

def front(ps, x, y):
    """Dónde está la cara en ese punto, mirándola de frente."""
    best = 0.
    for p in ps:
        a, b, c = (p.pos[p.tri[:, k]] for k in range(3)); d = (b[:, 1] - c[:, 1]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 1] - c[:, 1]); ok = abs(d) > 1e-9; d = np.where(ok, d, 1)
        u = ((b[:, 1] - c[:, 1]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (y - c[:, 1])) / d; v = ((c[:, 1] - a[:, 1]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (y - c[:, 1])) / d
        m = ok & (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6); z = u * a[:, 2] + v * b[:, 2] + (1 - u - v) * c[:, 2]
        if m.any(): best = max(best, z[m].max())
    return best
def happy(file, name, texture):
    """El mismo personaje de KayKit, contento: cejas levantadas y una sonrisa abierta. Conserva su textura."""
    a = Glb(file + '.glb'); g = a.g; ps = pieces(file, 'Head'); im = np.array(Image.open(OUT + texture).convert('RGB')).astype(float)
    mesh = next(g['meshes'][n['mesh']] for n in g['nodes'] if 'mesh' in n and n['name'].endswith('_Head')); old = mesh['primitives'][0]; at = old['attributes']
    pos = a.acc(at['POSITION']).astype('<f4').copy(); key = {tuple(q): i for i, q in enumerate(map(tuple, pos.round(5)))}
    for p in ps:
        if not is_brow(p): continue
        was = [tuple(q) for q in p.pos.astype('<f4').round(5)]; side = np.sign(p.mid[0]); turn(p.scale((.92, .72, 1)), -side * 30, (0, 0, 1), p.mid).move((0, .045, .01))
        now = {w: q for w, q in zip(was, p.pos)}
        for i, q in enumerate(map(tuple, pos.round(5))):
            if q in now: pos[i] = now[q]
    face = [p for p in ps if p.cells == {(0, 0)} and not is_nose(p)]
    def colour(h):
        y, x = np.unravel_index(((im - rgb(h)) ** 2).sum(2).argmin(), im.shape[:2]); return ((x + .5) / im.shape[1], (y + .5) / im.shape[0])
    P, T, U = [], [], []
    def shape(top, low, wide, lift, col, n=14, rows=5):
        b = len(P)
        for r in range(rows + 1):
            for i in range(n + 1):
                t = i / n * 2 - 1; x = t * wide; y = top(t) + (low(t) - top(t)) * r / rows; P.append((x, y, front(face, x, y) + lift)); U.append(colour(col))
        for r in range(rows):
            for i in range(n): k = b + r * (n + 1) + i; T.extend([(k, k + n + 1, k + 1), (k + 1, k + n + 1, k + n + 2)])
    shape(lambda t: 1.418 + .03 * t * t, lambda t: 1.448 - .125 * np.sqrt(max(1 - t * t, 0)), .135, .012, '2a1a1c')
    shape(lambda t: 1.37 - .012 * t * t, lambda t: 1.358 - .028 * np.sqrt(max(1 - t * t, 0)), .06, .018, 'd04a60')
    P, T, U = np.array(P), np.array(T), np.array(U); k = JOINTS.index('head'); jn = [g['nodes'][j]['name'] for j in g['skins'][0]['joints']]
    o = Out(); o.b = bytearray(a.d); o.views = g['bufferViews']; o.accs = g['accessors']
    at['POSITION'] = o.add(pos, 'VEC3', 5126, 34962, True); J = np.zeros((len(P), 4)); J[:, 0] = jn.index('head'); We = np.zeros((len(P), 4)); We[:, 0] = 1
    mesh['primitives'].append({'attributes': {'POSITION': o.add(P, 'VEC3', 5126, 34962, True), 'NORMAL': o.add(np.tile([0, .1, .995], (len(P), 1)), 'VEC3', 5126, 34962), 'TEXCOORD_0': o.add(U, 'VEC2', 5126, 34962),
        'JOINTS_0': o.add(J, 'VEC4', 5121, 34962), 'WEIGHTS_0': o.add(We, 'VEC4', 5126, 34962)}, 'indices': o.add(T.reshape(-1, 1), 'SCALAR', 5123, 34963), 'material': old['material']})
    g['images'] = [{'uri': texture}]; g['buffers'] = [{'uri': name + '.bin', 'byteLength': len(o.b)}]
    open(OUT + name + '.bin', 'wb').write(bytes(o.b)); open(OUT + name + '.gltf', 'w', newline='\n').write(json.dumps(g, separators=(',', ':')) + '\n'); print(name, len(o.b) // 1024, 'KB')

# ---------------------------------------------------------------- objetos
def static(name, ps): write(name, ps, skinned=False)
def slab(c, s):
    c, s = np.array(c, float), np.array(s, float) / 2; v = [c + s * (x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    return v, [(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)]
def box(c, s, col): return rigid(*slab(c, s), col, 'head', False)
def things():
    static('bell', [lathe([(.001, -.07), (.045, -.06), (.04, .12), (.055, .16), (.001, .17)], 'wood_dark', n=8), lathe([(.235, -.46), (.25, -.43), (.19, -.33), (.16, -.19), (.1, -.1), (.001, -.07)], 'gold', n=16), ball((0, -.45, 0), .06, 'metal', n=8)])
    static('tray', [lathe([(.001, 0), (.4, 0), (.46, .05), (.46, .075), (.42, .075), (.39, .035), (.001, .035)], 'wood', n=18, squash=(1, .78), smooth=False),
                    lathe([(.001, .0), (.37, .0), (.37, .003), (.001, .003)], 'wood_dark', n=18, squash=(1, .78), smooth=False).move((0, .036, 0))])
    static('spoon', [lathe([(.001, -.06), (.022, -.05), (.018, .2), (.014, .26)], 'metal', n=6), ball((0, .33, .0), (.062, .088, .026), 'metal', n=8)])
    static('fork', [lathe([(.001, -.06), (.022, -.05), (.018, .2), (.014, .26)], 'metal', n=6), box((0, .275, 0), (.11, .04, .025), 'metal')] + [box((x, .34, 0), (.024, .11, .02), 'metal') for x in (-.043, 0, .043)])

if __name__ == '__main__':
    palette(); boss(); innkeeper(); crier()
    waiter('waiter_1', 'Knight', 'hair_brown'); waitress('waitress_1', 'Rogue', 'hair_red', style='bun')
    waiter('waiter_2', 'Ranger', 'hair_black', 'skin_tan', beard=True); waitress('waitress_2', 'Mage', 'hair_blond', style='scarf')
    waiter('waiter_3', 'Knight', 'hair_black', 'skin_dark'); waitress('waitress_3', 'Mage', 'hair_black', 'skin_tan', style='flower')
    king(); queen(); noble_1(); noble_2()
    happy('Mage', 'mage_happy', 'mage_texture.png')
    things(); regalia()
    if len(sys.argv) < 2:
        import moves; moves.main()
