"""Projectiles and power-ups, six drawings each.

    python things.py <out folder> [name,...]

Every thing is built round the middle of the box that hurts, travelling to the right.
Things that lie on the floor or grow out of it have the floor at -h/2, h being the height
of their box in `Roster.swift`.
"""
from sprites import *
from scenery import leafy, rock
from clockwork import cog

PI = math.pi
FRAMES = 6
GOLD = 0xFFC83A


def lit(color, strength=2.0):
    return Mat(color, glow=strength, rough=0.5)


def tumbled(angle, tip=0.0):
    """Axes turned head over heels as the thing flies."""
    return world().pitched(angle).rolled(tip)


def parcel(m, f):
    fr = tumbled(2 * PI * f / 6, 0.25)
    card, tape, string, stamp = Mat(0xD8944E, rough=0.9), Mat(0xF6E0A8, rough=0.7), Mat(0xE8402E, rough=0.8), Mat(0xFFFFFF)
    m.box(fr.o, (9.4, 7.4, 7.6), card, fr, round=0.9)
    m.box(fr.o, (9.6, 1.7, 7.8), tape, fr, round=0.4)
    m.box(fr.o, (0.9, 7.8, 8.1), string, fr, round=0.4)
    m.box(fr.at(4.8, 7.4, 2.6), (2.4, 0.4, 2.9), stamp, fr, round=0.2)
    m.box(fr.at(4.8, 7.8, 2.6), (1.5, 0.3, 1.9), Mat(0x2E7CE0), fr, round=0.2)
    for s in (-1, 1):
        m.ball(fr.at(0, s * 2.4, 8.8), (1.0, 2.4, 1.5), string, fr, sides=10)


def dough(m, f):
    c = Clay(0.55)
    mat = Mat(0xFFE2A4, rough=0.75)
    a = 2 * PI * f / 6
    c.ball(vec(0, 0, 0), (9.5 + 0.8 * math.sin(a), 8, 8.4 - 0.8 * math.sin(a)), mat)
    for i in range(5):
        b = a + i * 2 * PI / 5
        c.ball(vec(6.4 * math.cos(b), -1.5, 5.6 * math.sin(b)), 4.2, mat, k=2.4)
    m.clay(c)
    for i in range(12):
        b = -a * 1.3 + i * 2.399
        r = 11 + 4 * ((i * 7) % 5) / 4
        m.ball(vec(r * math.cos(b) - 2, -2, r * math.sin(b)), 0.9 + 0.5 * (i % 2), Mat(0xFFFFFF, rough=1.0), sides=8)


def flask(m, f):
    fr = tumbled(2 * PI * f / 6, 0.15)
    juice, glass, cork = Mat(0x5CF07A, rough=0.1, spec=1.0, glow=0.55), Mat(0xD8FFF0, rough=0.08, spec=1.0), Mat(0xB8743E, rough=0.9)
    low = fr.moved(0, 0, -3)
    m.ball(low.o, 7.6, juice, low, sides=22)
    m.lathe(low, [(7.7 * math.cos(t), 7.7 * math.sin(t)) for t in np.linspace(0.45, 1.15, 5)] + [(2.6, 8.4), (2.5, 12.5), (3.4, 13), (3.4, 14.2), (2.4, 14.4)], glass, sides=22)
    m.lathe(low, [(2.4, 13), (2.7, 17), (0.1, 17.4)], cork, sides=14)
    m.ball(low.at(-2.6, 6.6, 2.4), (1.5, 0.8, 2.2), Mat(0xFFFFFF, glow=0.8), low, sides=9)
    for i in range(4):
        b = i * 1.7 + f
        m.ball(low.at(3.4 * math.cos(b), 6.6, 3.0 * math.sin(b) - 1), 1.0, Mat(0xE0FFC0, glow=0.8), sides=8)


def gas(m, f):
    """Box 44 high: a bubbling cloud that sits on the floor."""
    rng = np.random.default_rng(4)
    greens = [Mat(0xD8FF7A, rough=1.0, glow=0.25), Mat(0x8CE84A, rough=1.0, glow=0.12), Mat(0x4EB848, rough=1.0)]
    for i in range(26):
        a, h = rng.uniform(0, 2 * PI), rng.uniform(0, 1)
        r = 9.5 * (1 - 0.45 * h) * rng.uniform(0.8, 1.15)
        d = 12 * (1 - 0.4 * h) * rng.uniform(0.3, 1)
        s = math.sin(2 * PI * f / 6 + i * 1.9)
        p = vec(d * math.cos(a) + 1.3 * s, d * 0.6 * math.sin(a), -22 + 6 + 32 * h + 1.6 * s)
        m.ball(p, r * (1 + 0.06 * s), greens[0 if h > 0.62 else 1 if h > 0.25 else 2], sides=16)
    for i in range(6):
        t = ((f + i * 1.7) / 6) % 1.0
        m.ball(vec(-11 + 4.4 * i, -13, -14 + 40 * t), 1.9 * (1 - 0.5 * t), Mat(0xF4FFC0, glow=0.7), sides=9)


def gear(m, f):
    cog(m, (0, 0, 0), 12.2, 12, 2 * PI * f / 10, Mat(0xF2B23A, rough=0.3, metal=0.5, spec=0.8), Mat(0x9A5A22, rough=0.5), thick=4.6, spokes=5)


def card(m, f):
    a = 2 * PI * f / 6
    fr = world().rolled(0.35).pitched(0.35).yawed(a)
    m.box(fr.o, (5.4, 0.55, 8.0), Mat(0xFFFFFF, rough=0.5), fr, round=0.5)
    m.box(fr.at(0, 0.55, 0), (4.4, 0.25, 7.0), Mat(0x9A2EE0, rough=0.4, glow=0.2), fr, round=0.2)
    m.box(fr.at(0, 0.85, 0), (2.2, 0.2, 3.6), Mat(0xFF5AD0, rough=0.4, glow=0.4), fr, round=0.2)
    for z, s in ((0, 1.0),):
        for dx in (-1.3, 1.3):
            m.ball(fr.at(dx, -0.6, 1.0), (1.7, 0.5, 1.7), Mat(0xF0304A, rough=0.4), fr, sides=12)
        g = [fr.at(-2.9, -0.8, 0.6), fr.at(2.9, -0.8, 0.6), fr.at(0, -0.8, -3.4)]
        from scenery import poly
        poly(m, g, Mat(0xF0304A, rough=0.4), -fr.r)
    for i in range(3):
        m.ball(vec(-10 - 4 * i, 0, 2.4 * math.sin(a + i * 2)), 1.5 - 0.35 * i, lit(0xE88CFF, 1.6), sides=8)


def wire(m, f):
    """Box 16 high: two brass posts and a singing wire."""
    brass, dark = Mat(0xF2B23A, rough=0.3, metal=0.5, spec=0.8), Mat(0x9A5A22, rough=0.5)
    for s in (-1, 1):
        fr = world((s * 16, 0, -8))
        m.lathe(fr, [(4.2, 0), (4.2, 1.6), (1.8, 2.6), (1.5, 11), (2.6, 12), (2.6, 14), (0.1, 15.4)], brass, sides=14)
        cog(m, (s * 16, -3, 0.6), 4.6, 8, s * 2 * PI * f / 8 / 6 * 2, brass, dark, thick=1.8, spokes=4)
    glow_ = lit(0x9CF4FF, 2.2)
    m.tube([vec(-15, -1, 3), vec(0, -1, 2.4 + 0.6 * math.sin(f * 2.1)), vec(15, -1, 3)], 0.75, glow_, sides=7)
    x = -15 + 30 * ((f + 0.5) / 6)
    m.ball(vec(x, -2, 3), 2.2, lit(0xFFFFFF, 3), sides=10)
    for k in range(4):
        a = PI / 4 + k * PI / 2
        m.tube([vec(x, -2, 3), vec(x + 4.6 * math.cos(a), -2, 3 + 4.6 * math.sin(a))], [0.7, 0.1], lit(0xFFFFFF, 3), sides=5)


def meteor(m, f):
    """Falls straight down with its fire above it."""
    rng = np.random.default_rng(60 + f)
    for i in range(16):
        h = i / 15
        r = 7.6 * (1 - h) ** 0.8 + 1.0
        p = vec(rng.uniform(-3.4, 3.4) * (1 - 0.3 * h), rng.uniform(0, 2), 2 + 32 * h)
        m.ball(p, (r, r * 0.8, r * 1.5), lit((0xFF5A1E, 0xFF8A1E, 0xE8341E)[i % 3], 1.5), sides=12)
    for i in range(8):
        h = i / 7
        m.ball(vec(rng.uniform(-1.6, 1.6), -5, 1 + 20 * h), (4.4 * (1 - h) + 0.8, 2, 5 * (1 - h) + 1.6), lit(0xFFE25A, 2.4), sides=11)
    c = Clay(0.6)
    mat = Mat(0x8A5A5E, rough=0.9)
    fr = world((0, -5, -4)).pitched(f * PI / 3)
    c.ball(fr.o, 8.4, mat)
    for i in range(7):
        a = i * 2.399
        c.ball(fr.at(6.2 * math.cos(a), 5 * math.sin(a * 1.7), 6.2 * math.sin(a)), 4.0, mat, k=1.6)
    for i in range(4):
        a = 0.7 + i * 1.6
        c.ball(fr.at(6.8 * math.cos(a), 5.4, 6.8 * math.sin(a)), 2.2, None, k=0.6, op=CUT)
    m.clay(c)
    for i in range(5):
        a = i * 1.26
        m.ball(fr.at(5.4 * math.cos(a), 7.4, 5.4 * math.sin(a)), 1.2, lit(0xFFB02E, 2.4), sides=8)


def soundRing(m, f):
    a = 2 * PI * f / 6
    for i, (x, r, c) in enumerate(((5, 11.5, 0xFF3FA0), (-1, 8.6, 0x4CE4FF), (-6.5, 5.8, 0xFFE23A))):
        q = r * (1 + 0.09 * math.sin(a + i * 1.3))
        k = Clay(0.55)
        k.ring(vec(x, 0, 0), q, 1.75, lit(c, 1.5), axis=unit(vec(1, -0.52, 0.10)))
        m.clay(k)
    m.ball(vec(-11, 0, 0), 2.8 + 0.5 * math.sin(a), lit(0xFFFFFF, 2.6), sides=12)


def piston(m, f):
    steel, band, dark = Mat(0xD8E0F4, rough=0.25, metal=0.4, spec=0.9), Mat(0xFF7A1E, rough=0.4), Mat(0x4A527A, rough=0.5)
    rng = np.random.default_rng(80 + f)
    c = Clay(0.5)
    c.box(vec(3, 0, 0), (5.4, 6.6, 6.4), steel, round=2.4)
    for i, z in enumerate((-4.6, -1.5, 1.6, 4.7)):
        c.ball(vec(9.2, 0, z), (3.0, 5.8, 1.9), steel, k=0.3)
    c.ball(vec(4, -6.4, -1), (4.2, 2.6, 2.4), steel, k=0.6)
    c.drum(vec(-9, 0, 0), vec(-3, 0, 0), 5.6, 5.6, band, round=0.8)
    c.drum(vec(-11.4, 0, 0), vec(-9, 0, 0), 4.4, 4.4, dark, round=0.5)
    m.clay(c)
    for i in range(3):
        m.ball(vec(-6, -5.7, -3 + 3 * i), 0.9, Mat(0xFFF0C0), sides=8)
    for i in range(9):
        h = i / 8
        m.ball(vec(-13 - 15 * h, rng.uniform(-1, 1), rng.uniform(-1.6, 1.6)), (4.2 * (1 - h) + 1, 3.4 * (1 - h) + 0.8, 3.6 * (1 - h) + 0.7), lit(0xFF6A1E if i % 2 else 0xFF9A2E, 1.8), sides=10)
    for i in range(4):
        m.ball(vec(-13 - 3.4 * i, -3.6, 0), (2.6 - 0.5 * i, 1.6, 1.9 - 0.4 * i), lit(0xFFF2A0, 2.8), sides=9)


def kite(m, f):
    fr = world().pitched(2 * PI * f / 6)
    colors = (0xFF5A2E, 0xFFC83A, 0x2EB8E8, 0x7CDC4A)
    top, right, low, left = fr.at(0, 0, 14), fr.at(10.5, 0, 3), fr.at(0, 0, -15), fr.at(-10.5, 0, 3)
    mid = fr.at(0, 2.4, 3)
    from scenery import poly
    for (a, b), c in zip(((top, right), (right, low), (low, left), (left, top)), colors):
        poly(m, [mid, a, b], Mat(c, rough=0.7), fr.r)
        poly(m, [mid - fr.r * 0.4, a - fr.r * 0.4, b - fr.r * 0.4], Mat(c, rough=0.7), -fr.r)
    wood = Mat(0x8A5A36)
    m.tube([top, low], 0.8, wood, sides=7)
    m.tube([left, fr.at(0, 0.6, 3), right], 0.8, wood, sides=7)
    for a, b in ((top, right), (right, low), (low, left), (left, top)):
        m.tube([a, b], 0.75, Mat(0xFFFFFF), sides=6)
    tail = [low, fr.at(3, 0, -20), fr.at(-2, 0, -25), fr.at(2.4, 0, -31)]
    m.tube(tail, 0.45, Mat(0xFFFFFF), sides=5)
    for i, p in enumerate(tail[1:]):
        for s in (-1, 1):
            m.ball(p + fr.f * s * 2.2, (2.3, 0.7, 1.3), Mat(colors[i], rough=0.7), fr, sides=9)


def lantern(m, f):
    a = 2 * PI * f / 6
    fr = world((0, 0, 0.8 * math.sin(a))).pitched(0.12 * math.sin(a))
    iron = Mat(0x4A3A62, rough=0.5)
    m.lathe(fr, [(5.8, -8), (8.4, -5.5), (9.0, 0), (8.4, 5.5), (5.8, 8)], lit(0xFFC24A, 1.25), sides=22)
    for i in range(8):
        b = i * PI / 4
        m.tube([fr.at(5.9 * math.cos(b), 5.9 * math.sin(b), -8), fr.at(9.2 * math.cos(b), 9.2 * math.sin(b), 0), fr.at(5.9 * math.cos(b), 5.9 * math.sin(b), 8)], 0.55, iron, sides=5)
    m.ball(fr.at(0, 7.6, -1), (3.0, 1.6, 4.0), lit(0xFFFFE0, 3), sides=12)
    m.lathe(fr, [(0.1, 14), (2.2, 12.5), (7.4, 8.6), (6.4, 7.6)], iron, sides=18)
    m.lathe(fr, [(6.4, -7.6), (7.0, -8.6), (5.0, -10.4), (0.1, -10.8)], iron, sides=18)
    c = Clay(0.5)
    c.ring(fr.at(0, 0, 16), 2.6, 0.8, iron, axis=vec(0, 1, 0))
    m.clay(c)
    for i in range(5):
        b = -a + i * 2 * PI / 5
        m.ball(vec(15 * math.cos(b), -2, 13 * math.sin(b)), 1.3 if i % 2 else 0.9, lit(0xFFF0A0, 2.4), sides=8)


def coin(m, f):
    a = PI * f / 6
    n = vec(math.sin(a), -math.cos(a), 0)
    s = vec(math.cos(a), math.sin(a), 0)
    fr = Frame(vec(0, 0, 0), s, vec(0, 0, 1), n)
    gold, deep = Mat(0xFFC428, rough=0.25, metal=0.4, spec=0.9), Mat(0xD88A18, rough=0.4, metal=0.3)
    m.lathe(fr, [(8.2, -1.3), (8.6, -0.8), (8.6, 0.8), (8.2, 1.3), (7.0, 1.3), (6.8, 0.9), (0.1, 0.9)], gold, sides=30)
    m.lathe(fr, [(0.1, -0.9), (6.8, -0.9), (7.0, -1.3), (8.2, -1.3)], gold, sides=30)
    for d in (-1, 1):
        m.tube([fr.at(0, -4, d * 1.1), fr.at(0, 4, d * 1.1)], 1.0, deep, sides=6)
        m.tube([fr.at(-2.6, 2.2, d * 1.1), fr.at(2.6, 2.2, d * 1.1)], 0.8, deep, sides=6)
        m.tube([fr.at(-2.6, -2.2, d * 1.1), fr.at(2.6, -2.2, d * 1.1)], 0.8, deep, sides=6)
    if f in (0, 3):
        for k in range(4):
            b = PI / 4 * (2 * k)
            m.tube([vec(-4, -9, 5), vec(-4 + 4.6 * math.cos(b), -9, 5 + 4.6 * math.sin(b))], [0.9, 0.1], lit(0xFFFFFF, 3), sides=5)


def thorns(m, f):
    """Box 16 high."""
    rng = np.random.default_rng(12)
    stem, stem2, tip, bloom = Mat(0x7CCC4A, rough=0.8), Mat(0x4A9C44, rough=0.8), Mat(0xFFF0E0, rough=0.4), Mat(0xFF3A68, rough=0.7)
    sway = math.sin(2 * PI * f / 6)
    for i in range(6):
        x = -17 + 6.8 * i
        h = rng.uniform(17, 26)
        lean = rng.uniform(-5, 5) + sway * 0.9
        pts = [vec(x, rng.uniform(-3, 3), -8.5), vec(x + lean * 0.7 + 3 * (-1) ** i, -1, -8 + h * 0.5), vec(x + lean, -2, -8 + h)]
        m.tube(pts, [2.3, 1.8, 0.4], stem if i % 2 else stem2, sides=9)
        path = curve(pts, 5)
        for j in range(2, len(path) - 1, 2):
            s = 1 if (i + j) % 4 < 2 else -1
            m.tube([path[j], path[j] + vec(s * 4.4, -1.5, 1.6)], [1.2, 0.1], tip, sides=6)
    for a, b in ((-18, 4), (-4, 18)):
        m.tube([vec(a, -4, -8), vec((a + b) / 2, -5, -1 + sway * 0.4), vec(b, -4, -8)], [1.9, 1.7, 1.5], stem2, sides=9)
    for x, z in ((-11, 1), (3, 4), (13, -1)):
        for k in range(6):
            b = 2 * PI * k / 6
            m.ball(vec(x + 2.0 * math.cos(b), -7, z + 2.0 * math.sin(b)), (1.7, 1.2, 1.7), bloom, sides=9)
        m.ball(vec(x, -8.4, z), 1.3, Mat(0xFFD83A), sides=8)


def wave(m, f):
    """Box 82 high: a breaker taller than a fighter, curling over to the right."""
    a = 2 * PI * f / 6
    deep, mid, light, foam = Mat(0x1458B8, rough=0.2, spec=0.9), Mat(0x1E94E4, rough=0.18, spec=1.0), Mat(0x6CE4F4, rough=0.2, spec=1.0, glow=0.10), Mat(0xFFFFFF, rough=0.9, glow=0.18)
    c = Clay(1.1)
    path = [(-14, -41, 24), (-14, -24, 21), (-13, -6, 17.5), (-9, 10, 14), (-2, 23, 10.5), (7, 31, 8.0), (16, 32, 6.2), (22, 27, 4.8), (24.5, 20, 3.4)]
    for i, (x, z, r) in enumerate(path):
        t = i / (len(path) - 1)
        c.ball(vec(x + 0.8 * math.sin(a + i), 2, z), (r, 9, r), deep if t < 0.25 else mid if t < 0.62 else light, k=5)
    c.box(vec(0, 0, -71), (80, 60, 30), None, round=0.5, op=CUT)
    m.clay(c)
    for i in range(7):
        # Streaks that run up the face.
        x0 = -27 + 6 * i
        pts = [vec(x0 * 0.7, -8, -40), vec(x0 * 0.55 + 2, -9.4, -14 + 2 * math.sin(a + i)), vec(x0 * 0.35 + 5, -8.6, 10 + 2 * math.sin(a + i * 2))]
        m.tube(pts, [0.7, 1.5, 0.4], light if i % 2 else foam, sides=7)
    rng = np.random.default_rng(31)
    for i in range(30):
        t = i / 29
        x, z = np.interp(t, np.linspace(0, 1, 7), [-22, -16, -6, 6, 17, 26, 28]), np.interp(t, np.linspace(0, 1, 7), [10, 24, 35, 40.5, 40, 31, 18])
        s = math.sin(a + i * 2.1)
        m.ball(vec(x + rng.uniform(-2, 2) + s, -4 + rng.uniform(-3, 3), z + rng.uniform(-2, 2) - s), rng.uniform(2.4, 4.6) * (1 + 0.1 * s), foam, sides=11)
    for i in range(12):
        s = math.sin(a + i * 1.7)
        m.ball(vec(-30 + 5 * i, -6, -39 + 2.2 * s), (5.2, 4, 3.6 + 0.8 * s), foam, sides=11)
    for i in range(6):
        t = ((f + i * 2.3) / 6) % 1
        m.ball(vec(24 + 10 * t + 2 * i % 5, -4, 30 - 40 * t * t - 3 * i % 7), 1.6 - 0.7 * t, foam, sides=8)


def vines(m, f):
    """Box 64 high."""
    a = 2 * PI * f / 6
    greens, leaf, bloom = [Mat(0x5CB43C, rough=0.7), Mat(0x2F8640, rough=0.75), Mat(0x8CD84A, rough=0.7)], [Mat(0xA0EC5A, rough=0.8), Mat(0x5CC048, rough=0.8)], Mat(0xFF6AA8, rough=0.7)
    for s in range(4):
        pts = []
        for i in range(8):
            t = i / 7
            pts.append(vec((s - 1.5) * 7 * (1 - 0.35 * t) + 8 * t * math.sin(t * 5.2 + s * 1.9 + a), 6 * math.cos(t * 6 + s * 2), -33 + (62 - 5 * s) * t))
        m.tube(pts, [4.8, 4.0, 3.2, 0.5], greens[s % 3], sides=11, samples=4)
        path = curve(pts, 4)
        for j in range(3, len(path) - 2, 3):
            side = 1 if (j // 3 + s) % 2 else -1
            fr = world(path[j] + vec(side * 4.6, -3, 1.6)).pitched(-side * 0.6)
            m.ball(fr.o, (4.6, 1.2, 2.3), leaf[(j + s) % 2], fr, sides=11)
            if j % 2:
                m.tube([path[j], path[j] + vec(-side * 4.6, -2, 2.2)], [1.2, 0.1], Mat(0xFFF0D8), sides=5)
    for x, z in ((-7, 6), (8, 18), (-2, 30), (9, -10), (-10, -16)):
        q = vec(x + 1.5 * math.sin(a + z), -9, z)
        for k in range(5):
            b = 2 * PI * k / 5
            m.ball(q + vec(2.6 * math.cos(b), 0, 2.6 * math.sin(b)), (2.2, 1.3, 2.2), bloom, sides=9)
        m.ball(q + vec(0, -1.4, 0), 1.6, Mat(0xFFE04A), sides=9)
    for i in range(7):
        m.ball(vec(-17 + 5.6 * i, -7, -31), (4.4, 4, 3.0), Mat(0x9A6238, rough=0.95), sides=10)


def water(m, f):
    """A slug of falling water."""
    body_, light, foam = Mat(0x2EA4F0, rough=0.12, spec=1.0, glow=0.10), Mat(0x9CF0FF, rough=0.12, spec=1.0, glow=0.2), Mat(0xFFFFFF, glow=0.4)
    c = Clay(0.6)
    for x, z, r, long in ((0, -6, 7.0, 25), (-7, 2, 4.2, 17), (7.4, 5, 3.8, 16)):
        wob = 0.8 * math.sin(2 * PI * f / 6 + x)
        c.ball(vec(x + wob, 0, z), r, body_, k=1.5)
        c.cone(vec(x + wob, 0, z + r * 0.3), vec(x, 0, z + long), r * 0.8, 0.5, body_, k=1.5)
    m.clay(c)
    for x, z, s in ((-2.4, -5, 1.0), (-8.4, 3, 0.6), (6.4, 6, 0.6)):
        m.ball(vec(x, -6.4, z), (1.7 * s, 1.0, 3.0 * s), light, sides=9)
    for i in range(6):
        t = ((f + i * 1.9) / 6) % 1
        m.ball(vec(-9 + 3.6 * i, -3, -10 + 26 * t), 1.5 - 0.8 * t, foam, sides=8)


def hook(m, f):
    steel, red, line_ = Mat(0xE4ECFA, rough=0.2, metal=0.5, spec=0.9), Mat(0xF0402E, rough=0.4), Mat(0xFFFFFF, glow=0.3)
    s = math.sin(2 * PI * f / 6)
    m.tube([vec(-26, 0, 2 + s), vec(-18, 0, 1.4 - s), vec(-12, 0, 1.6)], 0.6, line_, sides=6)
    m.ball(vec(-9, 0, 1.6), (4.0, 3.4, 3.4), red, sides=16)
    m.lathe(Frame(vec(-9, 0, 1.6), vec(0, 0, 1), vec(0, -1, 0), vec(1, 0, 0)), [(3.5, -0.6), (3.7, -0.4), (3.7, 0.4), (3.5, 0.6)], Mat(0xFFFFFF), sides=18)
    m.tube([vec(-5, 0, 1.6), vec(4, 0, 1.6), vec(10.5, 0, 0), vec(12.5, 0, -5), vec(8.6, 0, -9.4), vec(3, 0, -8.6), vec(1.4, 0, -4.4)], [1.3, 1.5, 1.5, 1.3], steel, sides=11)
    m.tube([vec(1.4, 0, -4.4), vec(4.6, 0, -6.4)], [1.3, 0.1], steel, sides=8)
    m.tube([vec(1.8, 0, -5), vec(1.2, 0, -1.6)], [1.2, 0.1], steel, sides=8)


def chain(m, f):
    iron, claw = Mat(0xB8C4E8, rough=0.3, metal=0.5, spec=0.8), Mat(0xF0F4FF, rough=0.2, metal=0.5, spec=0.9)
    c = Clay(0.5)
    for i in range(5):
        flat_ = (i + f) % 2 == 0
        z = 0.7 * math.sin(2 * PI * f / 6 + i)
        c.ring(vec(-24 + 6.2 * i, 0, z), 3.3, 1.15, iron, axis=vec(0, 1, 0) if flat_ else vec(0, 0.35, 1), flat=(1, 1, 1))
    m.clay(c)
    m.ball(vec(5.4, 0, 0), 3.6, iron, sides=14)
    for s in (-1, 0, 1):
        m.tube([vec(6, -1 if s == 0 else 0, s * 2), vec(11, -2 if s == 0 else 0, s * 7.4), vec(17, 0, s * 4.6)], [2.1, 1.9, 0.2], claw, sides=9)


def clockHand(m, f):
    fr = world().pitched(2 * PI * f / 6)
    gold, deep = Mat(0xFFC83A, rough=0.25, metal=0.45, spec=0.9), Mat(0x5A3AB0, rough=0.4)
    from scenery import poly
    for d in (-1, 1):
        y = d * 1.1
        poly(m, [fr.at(-2.4, y, 0), fr.at(2.4, y, 0), fr.at(1.5, y, 12), fr.at(-1.5, y, 12)], gold, fr.r * d)
        poly(m, [fr.at(-4.8, y, 12), fr.at(4.8, y, 12), fr.at(0, y, 22)], gold, fr.r * d)
        poly(m, [fr.at(-2.2, y, 0), fr.at(2.2, y, 0), fr.at(1.6, y, -9), fr.at(-1.6, y, -9)], gold, fr.r * d)
    c = Clay(0.5)
    c.ring(fr.at(0, 0, -13), 4.0, 1.5, gold, axis=fr.r)
    c.drum(fr.at(0, -2.2, 0), fr.at(0, 2.2, 0), 4.2, 4.2, deep, round=0.8)
    c.ring(fr.at(0, 0, 0), 4.3, 1.3, gold, axis=fr.r)
    m.clay(c)
    m.ball(fr.at(0, 2.8, 0), 1.7, lit(0xFFF6C0, 2), sides=10)


def blast(m, f):
    """Box 56 high: a wall of light, bowed towards where it is going."""
    a = 2 * PI * f / 6
    zs = np.linspace(-28, 30, 25)
    for dx, wide, c, y in ((-6, 9.5, 0x6A3CE8, 3), (-1, 7.0, 0xFFA82E, 0), (3, 4.4, 0xFFE88A, -3), (5.4, 1.9, 0xFFFFFF, -6)):
        rings = []
        for i, z in enumerate(zs):
            t = (z + 28) / 58
            bow = math.sin(PI * min(1, t * 0.86 + 0.14)) ** 0.7
            x = -16 + 24 * bow + dx + 1.2 * math.sin(a + i * 0.9)
            w = max(0.15, wide * bow * (1 + 0.16 * math.sin(a * 2 + i * 1.4)))
            rings.append([vec(x - w, y, z), vec(x, y - 1.4, z), vec(x + w * 0.5, y, z), vec(x, y + 1.4, z)])
        m.loft(rings, lit(c, 1.7), caps=(True, True))
    for i in range(9):
        t = ((f + i * 1.31) / 6) % 1
        z = -24 + 5.8 * i
        m.ball(vec(-20 - 14 * t, -4, z), (2.6 * (1 - t) + 0.6, 1, 1.0), lit(0xFFD86A if i % 2 else 0xC8A0FF, 2.2), sides=8)


def spark(m, f):
    rng = np.random.default_rng(100 + f)
    core, glow_, bolt = lit(0xFFFFFF, 2), lit(0x1E9CF4, 0.9), lit(0x8CEAFF, 0.95)
    m.ball(vec(0, 2, 0), 9.4 + 0.6 * (f % 2), glow_, sides=18)
    m.ball(vec(0, -5, 0), 6.4, lit(0x7CE4FF, 0.9), sides=16)
    m.ball(vec(0, -9, 0), 3.6, core, sides=14)
    for i in range(6):
        a = 2 * PI * i / 6 + rng.uniform(-0.3, 0.3)
        pts = [vec(4 * math.cos(a), -5, 4 * math.sin(a))]
        for k, r in enumerate((8.4, 12.4, 16.4)):
            b = a + rng.uniform(-0.42, 0.42)
            pts.append(vec(r * math.cos(b), -5, r * math.sin(b)))
        for p, q, w in zip(pts[:-1], pts[1:], (1.9, 1.5, 1.0)):
            m.tube([p, q], [w, w * 0.7], bolt, sides=6)
            m.tube([p - vec(0, 2, 0), q - vec(0, 2, 0)], [w * 0.42, w * 0.3], core, sides=5)


def cat(m, f):
    """Box 22 high: the mill's cat at a gallop."""
    t = 2 * PI * f / 6
    fur, ginger, dark, pink = Mat(0xFFFAF0, rough=0.9), Mat(0xF08A34, rough=0.9), Mat(0x54485E, rough=0.9), Mat(0xF48AA0, rough=0.6)
    lift, stretch = 1.5 * max(0.0, math.sin(t)), 1.6 * math.sin(t + 0.5)
    tip = 0.10 * math.cos(t)
    fr = world((0, 0, -1.2 + lift)).pitched(-tip)
    c = Clay(0.45)
    c.ball(fr.at(0, 0, 0), (10.4 + stretch * 0.5, 4.6, 4.7), fur, k=1.0, frame=fr)
    c.ball(fr.at(-7.6 - stretch, 0, 0.3), (5.6, 4.8, 5.2), fur, k=2.0, frame=fr)
    c.ball(fr.at(7.6 + stretch, 0, 0.4), (5.0, 4.6, 5.4), fur, k=2.0, frame=fr)
    c.cone(fr.at(9 + stretch, 0, 2), fr.at(13 + stretch, 0, 6), 3.8, 3.4, fur, k=1.5)
    c.ball(fr.at(-5.4 - stretch, 1.4, 2.6), (5.8, 4.8, 3.4), ginger, k=0.4, frame=fr)
    c.ball(fr.at(4.6, 1.8, 2.6), (3.4, 3.9, 2.8), dark, k=0.4, frame=fr)
    head = fr.moved(15 + stretch, 0, 8.6)
    c.ball(head.o, (6.8, 6.2, 6.2), fur, k=1.0, frame=head)
    c.ball(head.at(-2.6, 1.8, 2.8), (4.8, 5.0, 4.0), ginger, k=0.4, frame=head)
    c.ball(head.at(5.2, 0.8, -1.9), (3.0, 3.4, 2.6), fur, k=1.0, frame=head)
    m.clay(c)
    for s, mat in ((1, ginger), (-1, fur)):
        a, b, top = head.at(-4.0, s * 3.2, 3.8), head.at(2.0, s * 3.2, 4.4), head.at(-1.6 - s * 0.8, s * 4.0, 12.0)
        e = Clay(0.35)
        e.cone((a + b) / 2, top, 3.1, 0.6, mat)
        m.clay(e)
    m.ball(head.at(3.3, 5.3, 0.9), (1.7, 1.0, 2.3), Mat(0x2E2438, rough=0.2, spec=1.0), head, sides=12)
    m.ball(head.at(3.8, 6.1, 1.9), 0.8, lit(0xFFFFFF, 2.0), sides=8)
    m.ball(head.at(7.9, 1.0, -0.7), (1.0, 1.2, 0.9), pink, head, sides=8)
    m.tube([fr.at(8.6 + stretch, 4.4, 4.6), fr.at(11.4 + stretch, 5.0, 2.6), fr.at(13.6 + stretch, 3.4, 1.8)], 1.2, Mat(0xE8402E, rough=0.5), sides=8)
    m.ball(fr.at(12.4 + stretch, 5.6, 1.0), 1.7, Mat(0xFFC83A, rough=0.25, metal=0.4, spec=0.9, glow=0.3), sides=10)
    # Both hind legs push together, then both front legs reach.
    for along, phase in ((-8.4 - stretch, 0.0), (8.0 + stretch, 2.5)):
        for s, late in ((1, 0.45), (-1, 0.0)):
            swing = math.sin(t + phase - late)
            hip = fr.at(along, -s * 2.8, -2.4)
            foot = vec(hip[0] + 9.0 * swing, s * 2.9 - 0.4, -10.2 + 3.4 * max(0.0, math.cos(t + phase - late)))
            knee = (hip + foot) / 2 + vec(-1.8 if along < 0 else 1.0, 0, 0.8)
            m.tube([hip, knee, foot], [2.5, 1.9, 1.5], fur if s < 0 or along > 0 else dark, sides=10)
            m.ball(foot + vec(0.8, 0, 0), (2.1, 1.6, 1.3), fur, sides=10)
    sway = 2.4 * math.sin(t + 1.2)
    m.tube([fr.at(-12 - stretch, 0, 2.4), fr.at(-18 - stretch, 0, 4.6 + sway * 0.4), fr.at(-22.5 - stretch, 0, 9.4 + sway), fr.at(-22.0 - stretch, 0, 14.4 + sway)],
           [2.0, 1.9, 1.8, 1.5], dark, sides=10)


def badge(m, f, color, build):
    """A thick coin with a sign on it, rocking from side to side."""
    a = 0.62 * math.sin(2 * PI * f / 6)
    n, s = vec(math.sin(a), -math.cos(a), 0), vec(math.cos(a), math.sin(a), 0)
    fr = Frame(vec(0, 0, 0), s, vec(0, 0, 1), n)
    gold = Mat(0xFFD04A, rough=0.25, metal=0.4, spec=0.9)
    m.lathe(fr, [(0.1, -2), (12.0, -2), (12.8, -1.2), (12.8, 1.4), (12.0, 2.2), (10.4, 2.2), (10.0, 1.4), (0.1, 1.4)], gold, sides=36)
    m.lathe(fr, [(10.2, 1.5), (0.1, 1.55)], Mat(color, rough=0.3, spec=0.8, glow=0.28), sides=36)
    build(m, fr, Mat(0xFFFFFF, rough=0.35, glow=0.35))
    k = (f * 60 + 40) * PI / 180
    for i in range(3):
        b = k + i * 2 * PI / 3
        m.ball(vec(17 * math.cos(b), -3 * math.sin(b), 15.5 * math.sin(b)), 1.3, lit(0xFFFFFF, 2.6), sides=8)


def bar(m, fr, a, b, r, mat):
    m.tube([fr.at(*a, 2.6), fr.at(*b, 2.6)], r, mat, sides=9)


def mend(m, fr, w):
    bar(m, fr, (-5.6, 0), (5.6, 0), 2.1, w)
    bar(m, fr, (0, -5.6), (0, 5.6), 2.1, w)


def overdrive(m, fr, w):
    for z in (-3.4, 2.2):
        bar(m, fr, (-5.2, z - 1.6), (0, z + 3.4), 1.7, w)
        bar(m, fr, (5.2, z - 1.6), (0, z + 3.4), 1.7, w)


def quicksilver(m, fr, w):
    for a, b in (((2.6, 6.6), (-3.4, -0.2)), ((-3.4, -0.2), (3.4, 0.4)), ((3.4, 0.4), (-2.6, -6.6))):
        bar(m, fr, a, b, 1.6, w)


def bulwark(m, fr, w):
    from scenery import poly
    pts = [(-5.6, 5.4), (0, 7), (5.6, 5.4), (5.2, -1.4), (0, -7.2), (-5.2, -1.4)]
    poly(m, [fr.at(x, z, 2.8) for x, z in pts], w, fr.u)
    for a, b in zip(pts, pts[1:] + pts[:1]):
        bar(m, fr, a, b, 0.9, w)
    bar(m, fr, (0, 5), (0, -5), 1.0, Mat(0x2E6AE0, rough=0.4))
    bar(m, fr, (-3.6, 1.4), (3.6, 1.4), 1.0, Mat(0x2E6AE0, rough=0.4))


def doubleEcho(m, fr, w):
    c = Clay(0.5)
    for x in (-3.0, 3.0):
        c.ring(fr.at(x, 0, 2.6), 4.4, 1.35, w, axis=fr.u)
    m.clay(c)


def surgeSpark(m, fr, w):
    from scenery import poly
    pts = [((7.6 if i % 2 == 0 else 3.0) * math.sin(PI * i / 5), (7.6 if i % 2 == 0 else 3.0) * math.cos(PI * i / 5)) for i in range(10)]
    for i in range(10):
        a, b = pts[i], pts[(i + 1) % 10]
        poly(m, [fr.at(0, 0, 4.2), fr.at(*a, 2.0), fr.at(*b, 2.0)], w, fr.u)


def warmBun(m, fr, w):
    from scenery import poly
    dome = [(6.8 * math.cos(PI * i / 10), -4.4 + 6.4 * math.sin(PI * i / 10)) for i in range(11)]
    poly(m, [fr.at(x, z, 2.8) for x, z in dome], w, fr.u)
    bar(m, fr, (-6.4, -4.6), (6.4, -4.6), 1.1, w)
    for x in (-3.0, 0.4, 3.8):
        m.tube([fr.at(x, 3.4, 2.6), fr.at(x + 1.1, 5.0, 2.6), fr.at(x - 0.6, 6.4, 2.6), fr.at(x + 0.6, 8.0, 2.6)], 0.75, w, sides=7)
    for x in (-3.0, 0.4, 3.6):
        bar(m, fr, (x - 0.9, -1.8), (x + 0.9, 0.2), 0.75, Mat(0xC8743A, rough=0.5))


def springHeels(m, fr, w):
    turns = [(-4.2, -6.8), (4.2, -5.0), (-4.2, -3.0), (4.2, -1.0), (-4.2, 1.0)]
    for a, b in zip(turns, turns[1:]):
        bar(m, fr, a, b, 1.15, w)
    bar(m, fr, (-4.6, 3.2), (0, 7.8), 1.5, w)
    bar(m, fr, (4.6, 3.2), (0, 7.8), 1.5, w)


def thistleCoat(m, fr, w):
    from scenery import poly
    for i in range(9):
        a = 2 * PI * i / 9
        far, half = 8.4, 0.24
        poly(m, [fr.at(far * math.sin(a), far * math.cos(a), 2.4), fr.at(3.2 * math.sin(a - half * 2), 3.2 * math.cos(a - half * 2), 3.0),
                 fr.at(3.2 * math.sin(a + half * 2), 3.2 * math.cos(a + half * 2), 3.0)], w, fr.u)
    m.ball(fr.at(0, 0, 2.6), (3.6, 3.6, 1.6), w, fr, sides=16)


def slowHour(m, fr, w):
    from scenery import poly
    for s in (-1, 1):
        poly(m, [fr.at(-4.4, s * 5.8, 2.8), fr.at(4.4, s * 5.8, 2.8), fr.at(0.7, 0, 2.8), fr.at(-0.7, 0, 2.8)], w, fr.u)
        bar(m, fr, (-5.4, s * 6.6), (5.4, s * 6.6), 1.2, w)
    poly(m, [fr.at(-2.0, 4.0, 3.3), fr.at(2.0, 4.0, 3.3), fr.at(0, 1.4, 3.3)], Mat(0x5A6478, rough=0.5), fr.u)


def borrowedEcho(m, fr, w):
    for z, s in ((3.0, 1), (-3.0, -1)):
        bar(m, fr, (-6.0 * s, z), (5.4 * s, z), 1.2, w)
        bar(m, fr, (6.4 * s, z), (2.8 * s, z + 3.2), 1.2, w)
        bar(m, fr, (6.4 * s, z), (2.8 * s, z - 3.2), 1.2, w)


def millCat(m, fr, w):
    from scenery import poly
    m.ball(fr.at(0, -1.2, 2.2), (6.4, 5.4, 1.4), w, fr, sides=20)
    for s in (-1, 1):
        poly(m, [fr.at(s * 6.2, 0.6, 2.9), fr.at(s * 5.8, 8.0, 2.9), fr.at(s * 1.2, 3.4, 2.9)], w, fr.u)
        m.ball(fr.at(s * 2.6, -0.6, 3.6), (1.1, 1.6, 0.6), Mat(0x2E3A5E, rough=0.4), fr, sides=10)
    m.ball(fr.at(0, -3.4, 3.6), (0.9, 0.7, 0.5), Mat(0xF48AA0, rough=0.4), fr, sides=8)


# name: (builder, canvas in pixels)
THINGS = {f.__name__: (f, size) for f, size in (
    (parcel, (72, 72)), (dough, (80, 72)), (flask, (80, 80)), (gas, (112, 120)), (gear, (64, 64)), (card, (80, 64)), (wire, (96, 56)), (meteor, (80, 128)),
    (soundRing, (80, 64)), (piston, (128, 56)), (kite, (136, 136)), (lantern, (80, 88)), (coin, (56, 56)), (thorns, (112, 72)), (wave, (176, 192)),
    (vines, (128, 160)), (water, (80, 96)), (cat, (128, 96)), (hook, (120, 64)), (chain, (120, 56)), (clockHand, (104, 104)), (blast, (128, 144)), (spark, (80, 80)))}
SIGNS = dict(mend=(0x2EC45A, mend), overdrive=(0xF0402E, overdrive), quicksilver=(0x22B4F0, quicksilver), bulwark=(0x3E6AF0, bulwark),
             doubleEcho=(0x9A4CF0, doubleEcho), surgeSpark=(0xFF9A1E, surgeSpark), warmBun=(0xC8743A, warmBun),
             springHeels=(0x18B4A0, springHeels), thistleCoat=(0xC83AB4, thistleCoat), slowHour=(0x5A6478, slowHour),
             borrowedEcho=(0xF05A8C, borrowedEcho), millCat=(0x2E3A5E, millCat))


def main():
    folder = sys.argv[1]
    names = sys.argv[2].split(",") if len(sys.argv) > 2 else list(THINGS) + ["pickup." + n for n in SIGNS]
    os.makedirs(folder, exist_ok=True)
    scratch = f"/dev/shm/thing{os.getpid()}.exr"
    out, t = {}, time.time()
    for name in names:
        if name.startswith("pickup."):
            color, sign = SIGNS[name[7:]]
            build_, size = (lambda m, f, c=color, s=sign: badge(m, f, c, s)), (72, 64)
        else:
            build_, size = THINGS[name]
        sc = fresh(*size, int(os.environ.get("SAMPLES", 32)), threads=int(os.environ.get("THREADS", 1)))
        # Measured from the middle of the canvas.
        studio(sc, width=size[0], height=size[1], anchor=(size[0] / 2, size[1] / 2), pitch=0.10)
        for f in range(FRAMES):
            m = Model()
            build_(m, f)
            out[f"{name}:{f}"] = finish(take(sc, m, scratch))[0]
        print(name, flush=True)
    np.savez_compressed(os.path.join(folder, "things.npz"), keys=np.array(list(out)), **out)
    print(len(out), "drawings", round(time.time() - t, 1), "s")
    if os.path.exists(scratch):
        os.remove(scratch)


if __name__ == "__main__":
    main()
