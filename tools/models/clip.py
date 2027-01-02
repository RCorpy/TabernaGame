"""Cuánto se mete lo que lleva en la mano dentro de la cabeza o el cuerpo, en cada momento."""
import json, os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import people as P, moves as M
skin = json.load(open('skins/tavern/skin.json', encoding='utf8'))
def static(file):
    g = json.load(open(P.OUT + file)); d = open(P.OUT + g['buffers'][0]['uri'], 'rb').read(); out = []
    for n in g['nodes']:
        if 'mesh' not in n: continue
        R = M.q2m(n.get('rotation', (0, 0, 0, 1))) * np.array(n.get('scale', (1, 1, 1))); T = np.array(n.get('translation', (0, 0, 0)))
        for p in g['meshes'][n['mesh']]['primitives']:
            a = g['accessors'][p['attributes']['POSITION']]; v = g['bufferViews'][a['bufferView']]
            out.append(np.frombuffer(d, '<f4', a['count'] * 3, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, 3) @ R.T + T)
    return np.concatenate(out)
def held(id):
    out = []
    for p in skin['models'][id + '_hand']:
        a, b = np.radians(p.get('turn', 0)), np.radians(p.get('tilt', 0)); R = P.axis_rot((0, 1, 0), a) @ P.axis_rot((1, 0, 0), b); out.append(static(p['file']) * p['scale'] @ R.T + np.array(p['position']))
    return np.concatenate(out)
def body(file, parts):
    ps = [q for m in parts for q in P.pieces(file, m)]; return [np.concatenate([getattr(q, k) for q in ps]) for k in ('pos', 'j', 'w')] + [np.concatenate([q.tri + o for q, o in zip(ps, np.cumsum([0] + [len(q.pos) for q in ps]))])]
WHO = {'Knight': ['Body', 'Head', 'Helmet', 'HelmetVisor'], 'Mage': ['Body', 'Head', 'Hat'], 'Barbarian': ['Body', 'Head', 'BearHat'], 'Rogue_Hooded': ['Body', 'Head', 'Mask']}
if __name__ == '__main__':
    BODY = {k: body(k, v) for k, v in WHO.items()}
def posed(b, p):
    pos, j, w, tri = b; out = np.zeros_like(pos)
    for i, n in enumerate(P.JOINTS):
        m = (w * (j == i)).sum(1)
        if m.any():
            T, R = p.world(n); I = P.IBM[i].reshape(4, 4).T; out += m[:, None] * ((pos @ I[:3, :3].T + I[:3, 3]) @ R.T + T)
    return out, tri
def depth(points, v, tri):
    """Por cada punto, cuánto habría que sacarlo hacia delante (z) para que no esté dentro. 0 si está fuera."""
    A, B, C = v[tri[:, 0]], v[tri[:, 1]], v[tri[:, 2]]; best = np.zeros(len(points))
    d = (B[:, 1] - C[:, 1]) * (A[:, 0] - C[:, 0]) + (C[:, 0] - B[:, 0]) * (A[:, 1] - C[:, 1]); ok = abs(d) > 1e-9
    for i, q in enumerate(points):
        with np.errstate(divide='ignore', invalid='ignore'):
            a = ((B[:, 1] - C[:, 1]) * (q[0] - C[:, 0]) + (C[:, 0] - B[:, 0]) * (q[1] - C[:, 1])) / d; b = ((C[:, 1] - A[:, 1]) * (q[0] - C[:, 0]) + (A[:, 0] - C[:, 0]) * (q[1] - C[:, 1])) / d
        m = ok & (a >= 0) & (b >= 0) & (a + b <= 1)
        if m.any():
            z = (a * A[:, 2] + b * B[:, 2] + (1 - a - b) * C[:, 2])[m]
            if (z < q[2]).any() and (z > q[2]).any(): best[i] = z.max() - q[2]
    return best
def report(make, T, ids, steps=13):
    for id in ids:
        pts = held(id); pts = pts[np.linspace(0, len(pts) - 1, min(len(pts), 160)).astype(int)]
        for who, b in BODY.items():
            row = []
            for t in np.linspace(0, T, steps):
                p = M.seated(); make(p, t, T); tr, r = p.world('handslot.r'); v, tri = posed(b, p); row.append(int(round(100 * depth(pts @ r.T + tr, v, tri).max())))
            print(f'{make.__name__:6}{id:10}{who:13}cm dentro:', row)
if __name__ == '__main__':
    report(M.drink, 4, ['product_1']); report(M.eat, 2.6, ['spoon', 'bite'])
    for make, T in ((M.drink, 4), (M.eat, 2.6)):
        f = []
        for t in np.linspace(0, T, 13): p = M.seated(); make(p, t, T); f.append(round(100 * p.far))
        print(make.__name__, 'le falta brazo (cm)', f)
