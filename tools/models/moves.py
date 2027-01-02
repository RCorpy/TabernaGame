"""Las animaciones propias: llevar cosas, sentarse a la mesa, beber y comer. La usa people.py."""
import numpy as np
from people import Glb, NODES, JOINTS, rigid, write, axis_rot
IDX = {n['name']: i for i, n in enumerate(NODES)}; PARENT = {}
for n in NODES:
    for c in n.get('children', []): PARENT[NODES[c]['name']] = n['name']
def q2m(q): x, y, z, w = q; return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
def m2q(m):
    K = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0], [m[0, 1] + m[1, 0], m[1, 1] - m[0, 0] - m[2, 2], 0, 0], [m[0, 2] + m[2, 0], m[1, 2] + m[2, 1], m[2, 2] - m[0, 0] - m[1, 1], 0], [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], np.trace(m)]]) / 3
    w, v = np.linalg.eigh(K); q = v[:, -1]; return q if q[3] >= 0 else -q
def unit(v): v = np.array(v, float); return v / np.linalg.norm(v)
def basis(x, y):
    """Ejes con esa x (hacia donde apunta la mano) y esa y (hacia donde mira el pulgar), corregida."""
    x = unit(x); y = np.array(y, float); y = unit(y - x * (x @ y)); return np.stack([x, y, np.cross(x, y)], 1)
def swing(a, b):
    """El giro más corto que lleva la dirección a hasta b."""
    a, b = unit(a), unit(b); v = np.cross(a, b); s = np.linalg.norm(v); return np.eye(3) if s < 1e-7 else axis_rot(v, np.arctan2(s, a @ b))
REST = {n: (np.array(NODES[IDX[n]].get('translation', (0, 0, 0)), float), q2m(NODES[IDX[n]].get('rotation', (0, 0, 0, 1)))) for n in JOINTS}
class Pose(dict):
    """hueso -> (posición, giro), respecto a su padre."""
    def __init__(s, other=REST): super().__init__({k: (v[0].copy(), v[1].copy()) for k, v in other.items()})
    def world(s, n):
        t, r = s[n]; p = PARENT[n]
        if p not in s: return t, r
        T, R = s.world(p); return T + R @ t, R @ r
    def rotate(s, n, axis, deg): s[n] = (s[n][0], axis_rot(axis, np.radians(deg)) @ s[n][1])
    def reach(s, side, at, hand, elbow):
        """Lleva la mano a un punto, con esa postura. elbow: hacia dónde cae el codo."""
        S, _ = s.world('upperarm' + side); _, C = s.world('chest'); st, sr = REST['handslot' + side]; ht, hr = REST['hand' + side]
        H = hand @ sr.T; hp = np.array(at, float) - H @ st; W = H @ hr.T; wp = hp - W @ ht
        l1, l2 = np.linalg.norm(REST['lowerarm' + side][0]), np.linalg.norm(REST['wrist' + side][0]); d = wp - S; D = np.linalg.norm(d); far = D - (l1 + l2)
        D = min(D, (l1 + l2) * .999); d = unit(d); wp = S + d * D; a = (l1 * l1 - l2 * l2 + D * D) / (2 * D); e = np.array(elbow, float); e = unit(e - d * (d @ e)); E = S + d * a + e * np.sqrt(max(l1 * l1 - a * a, 0))
        U0 = C @ REST['upperarm' + side][1]; U = swing(U0 @ REST['lowerarm' + side][0], E - S) @ U0; L0 = U @ REST['lowerarm' + side][1]; L = swing(L0 @ REST['wrist' + side][0], wp - E) @ L0
        # El brazo gira sobre sí mismo la mitad de lo que gira la muñeca: no se retuerce en un solo sitio.
        rel = (L @ REST['wrist' + side][1]).T @ W; ax = unit(REST['wrist' + side][0]); M = L.T @ W @ REST['wrist' + side][1].T; tw = 2 * np.arctan2(m2q(M)[:3] @ ax, m2q(M)[3]); tw = (tw + np.pi) % (2 * np.pi) - np.pi; L = L @ axis_rot(ax, tw * .6)
        s['upperarm' + side] = (s['upperarm' + side][0], C.T @ U); s['lowerarm' + side] = (s['lowerarm' + side][0], U.T @ L); s['wrist' + side] = (s['wrist' + side][0], L.T @ W); s['hand' + side] = (s['hand' + side][0], hr)
        s.far = max(getattr(s, 'far', 0), far)
ARM = lambda side: ['upperarm' + side, 'lowerarm' + side, 'wrist' + side, 'hand' + side]
def clip(poses, seconds, bones, places=()):
    times = np.linspace(0, seconds, len(poses)); tracks = {}
    for b in bones:
        q = np.array([m2q(p[b][1]) for p in poses])
        for i in range(1, len(q)):
            if q[i] @ q[i - 1] < 0: q[i] = -q[i]
        tracks[b, 'rotation'] = q
    for b in places: tracks[b, 'translation'] = np.array([p[b][0] for p in poses])
    print('   alcance: faltan', round(max(getattr(p, 'far', 0) for p in poses), 3)); return times, tracks
FWD, UP, IN_R, IN_L = np.array((0, 0, 1.)), np.array((0, 1., 0)), np.array((1., 0, 0)), np.array((-1., 0, 0))
# La mano derecha apunta a donde mira el brazo (x) y la izquierda, al revés: su x es la contraria.
def right(point, thumb): return basis(point, thumb)
def left(point, thumb): return basis(-np.array(point, float), thumb)

def hold(w, y, z, low=False):
    """Las dos manos a los lados de algo. Solo lleva los brazos: sirve andando y parado."""
    p = Pose(); p.reach('.r', (-w, y, z), right((.35, 0, 1), UP), (-1, -.6, -.3)); p.reach('.l', (w, y, z), left((-.35, 0, 1), UP), (1, -.6, -.3)); return [p, p]
def one_hand():
    p = Pose(); p.reach('.r', (-.3, .88, .5), right((.25, .1, 1), UP), (-1, -.8, -.5)); return [p, p]

# ------------------------------------------------ sentados a la mesa
SIT = Glb('Rig_Medium_Simulation.glb'); ALL = ['hips', 'spine', 'chest', 'head'] + ARM('.r') + ARM('.l') + [b + s for b in ('upperleg', 'lowerleg', 'foot', 'toes') for s in ('.l', '.r')]
def seated():
    a = next(x for x in SIT.g['animations'] if x['name'] == 'Sit_Chair_Idle'); p = Pose()
    for c in a['channels']:
        n = SIT.g['nodes'][c['target']['node']]['name']; v = SIT.acc(a['samplers'][c['sampler']]['output'])[0].astype(float)
        if n not in p: continue
        if c['target']['path'] == 'translation': p[n] = (v, p[n][1])
        if c['target']['path'] == 'rotation': p[n] = (p[n][0], q2m(v))
    # El original se sienta detrás de donde está: aquí, encima de su taburete y cerca de la mesa.
    t = p['hips'][0]; p['hips'] = (np.array((t[0], t[1], FORWARD)), p['hips'][1]); return p
FORWARD = .04; TABLE = 1.0
def ease(t, keys):
    """Valor en t de [(tiempo, valor)], con arranques y paradas suaves."""
    for (a, u), (b, v) in zip(keys, keys[1:]):
        if a <= t <= b: k = (t - a) / (b - a); k = k * k * (3 - 2 * k); return np.array(u, float) * (1 - k) + np.array(v, float) * k
    return np.array(keys[-1][1], float)
def frames(seconds, make, rate=12):
    n = int(seconds * rate) + 1; ps = []
    for i in range(n): p = seated(); make(p, seconds * i / (n - 1), seconds); ps.append(p)
    return ps
def lean(p, deg, nod, breath=0):
    p.rotate('spine', (1, 0, 0), deg * .6); p.rotate('chest', (1, 0, 0), deg * .4); p.rotate('head', (1, 0, 0), nod - deg * .5 + breath)
def rest_left(p, x=.34, z=.56): p.reach('.l', (x, TABLE + .07, z), left((-.75, 0, .7), (0, .35, 1)), (1, -.5, -.2))
def sit(p, t, T):
    b = np.sin(2 * np.pi * t / T); lean(p, 5 + b, 1, 0); p.rotate('head', (0, 1, 0), 9 * np.sin(2 * np.pi * t / T))
    p.reach('.r', (-.3, TABLE + .07, .55), right((.75, 0, .7), (0, .35, 1)), (-1, -.5, -.2)); rest_left(p, .3, .55)
# La jarra va delante de la mano, cogida por el asa: así no se mete en el cuerpo. Medidas, con la mano en el origen.
MUG = np.array((.2, -.02, -.19)); MUG_TOP, MUG_LOW, MUG_WIDE = .27, .22, .175
def mouth(p): T, R = p.world('head'); return T + R @ np.array((0, .17, .475))
def twist(p, deg):
    """Adelanta el hombro derecho, sin girar la cara: los brazos son cortos."""
    p.rotate('chest', (0, 1, 0), deg); p.rotate('head', (0, 1, 0), -deg)
UPP = [9, 16, 26, 45, .012]
def drink(p, t, T):
    # u: cuánto ha subido la jarra; v: cuánto se ha volcado.
    u = float(ease(t, [(0, 0), (.6, 0), (1.3, 1), (2.7, 1), (3.3, 0), (T, 0)])); v = float(ease(t, [(0, 0), (1.15, 0), (2.2, 1), (2.5, 1), (2.9, 0), (T, 0)]))
    lean(p, 3 * (1 - u) + UPP[0] * u, 3 - UPP[1] * v); twist(p, 14 * (1 - u) + UPP[2] * u)
    rest = np.array((-.47, TABLE + MUG_LOW + .02, .53)); tip = np.radians(12 * u + UPP[3] * v); side = .18 * (1 - u) + .1 * u
    f = unit((side, np.sin(tip), np.cos(tip))); up = np.array((0, np.cos(tip), -np.sin(tip))); H = right(f, up)
    # Con la jarra arriba, el borde toca la boca.
    drinking = mouth(p) + np.array((0, 0, UPP[4])) - H @ (MUG + np.array((-MUG_WIDE, MUG_TOP, 0))); at = rest * (1 - u) + drinking * u + np.array((0, .03, .05)) * u * (1 - u) * 4
    p.reach('.r', at, H, (-1, -.6, -.3)); rest_left(p, .32, .5)
LOW = [-.44, .54, .08, -.42, 4]
def eat(p, t, T):
    # u: la cuchara, del plato a la boca; dip: hundida en el plato.
    u = float(ease(t, [(0, 0), (.3, 0), (.95, 1), (1.3, 1), (1.85, 0), (T, 0)])); dip = float(ease(t, [(0, 1), (.35, 0), (1.85, 0), (2.25, 1), (T, 1)])); chew = 3 * np.sin((t - 1.35) * 17) if 1.35 < t < 2.4 else 0
    lean(p, 5 - 3 * u, LOW[4] * (1 - u) - u, chew * np.sin(np.pi * np.clip((t - 1.35) / 1.05, 0, 1))); twist(p, 18 + 6 * u)
    # Manda el cubierto: la mano se acomoda a él.
    low = unit((LOW[2], LOW[3] - .2 * dip, .8)); high = unit((.93, .1, -.12)); spoon = unit(low * (1 - u) + high * u); point = np.array((.9, 0, .35)) * (1 - u) + np.array((.2, .1, 1)) * u; point = unit(point - spoon * (point @ spoon))
    a = np.array((LOW[0], TABLE + LOW[1] - .06 * dip, .6)); b = mouth(p) + np.array((0, 0, .05)) - high * .5; at = a * (1 - u) + b * u + np.array((-.02, .04, .08)) * u * (1 - u) * 4
    p.reach('.r', at, right(point, spoon), (-1, -.3 + .2 * u, -.3)); rest_left(p, .42, .5)

def main():
    tri = rigid([(0, 0, 0), (.001, 0, 0), (0, .001, 0)], [(0, 1, 2)], 'black', 'root'); both = ARM('.r') + ARM('.l')
    clips = {'Hold_Tray': clip(hold(.42, .84, .46), 1, both), 'Hold_Arms': clip(hold(.37, .8, .46), 1, both), 'Hold_Hand': clip(one_hand(), 1, ARM('.r')),
             'Sit_Table': clip(frames(4, sit), 4, ALL, ['hips']), 'Drink': clip(frames(4, drink), 4, ALL, ['hips']), 'Eat': clip(frames(2.6, eat), 2.6, ALL, ['hips'])}
    write('moves', [tri], clips=clips)
if __name__ == '__main__': main()
