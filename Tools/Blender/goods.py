"""What is in the shop and in the gym bag, one picture each.

    python goods.py <out folder> [name,...]

Seen from a little above. The game shrinks them to the size it needs.
"""
from things import *
from scenery import poly
from cast import clock_face

SIZE = 144


def facing(angle, tip=0.0):
    """Upright axes turned round by `angle`: f to the right, r to the viewer, u up."""
    c, s = math.cos(angle), math.sin(angle)
    return Frame(vec(0, 0, 0), vec(c, -s, 0), vec(-s, -c, 0), vec(0, 0, 1)).pitched(tip)


def prism(m, fr, points, front, back, mat, side=None):
    """A flat shape with some thickness: `points` go round it, seen from the viewer's side."""
    n = len(points)
    for at, way in ((front, fr.r), (back, -fr.r)):
        for i in range(n):
            a, b = points[i], points[(i + 1) % n]
            poly(m, [fr.at(0, at, 0), fr.at(a[0], at, a[1]), fr.at(b[0], at, b[1])], mat, way)
    for i in range(n):
        a, b = points[i], points[(i + 1) % n]
        out = unit(fr.f * (b[1] - a[1]) - fr.u * (b[0] - a[0]))
        mid = fr.f * (a[0] + b[0]) + fr.u * (a[1] + b[1])
        poly(m, [fr.at(a[0], front, a[1]), fr.at(b[0], front, b[1]), fr.at(b[0], back, b[1]), fr.at(a[0], back, a[1])], side or mat,
             out if np.dot(out, mid) > 0 else -out)


def sweater(m):
    fr = facing(-0.14, 0.0).moved(0, 0, -1.5)
    wool, rib, cream, zig = Mat(0xE0452E, rough=0.95), Mat(0xA82A24, rough=0.95), Mat(0xFFF0D0, rough=0.95), Mat(0x2C9C8E, rough=0.95)
    c = Clay(0.5)
    c.box(fr.at(0, 0, 0), (10.6, 4.6, 13.0), wool, fr, round=3.6)
    for s in (-1, 1):
        # The arms hang down beside it, a little bent.
        c.cone(fr.at(s * 9.4, 0, 9.0), fr.at(s * 17.0, 1.0, -1.0), 5.0, 4.4, wool, k=1.6, flat=(1, 0.86), side=fr.r)
        c.cone(fr.at(s * 17.0, 1.0, -1.0), fr.at(s * 17.4, 2.2, -8.6), 4.4, 3.9, wool, k=1.2, flat=(1, 0.86), side=fr.r)
        c.cone(fr.at(s * 17.4, 2.2, -8.6), fr.at(s * 17.4, 2.4, -12.4), 3.7, 3.7, rib, k=0.4, flat=(1, 0.86), side=fr.r)
    c.ball(fr.at(0, 0, 15.2), (5.4, 5.6, 4.4), None, k=0.5, op=CUT, frame=fr)
    m.clay(c)
    m.box(fr.at(0, 0, -12.6), (10.2, 4.6, 2.6), rib, fr, round=1.6)
    # A rolled collar that leans back.
    ring = [fr.at(6.0 * math.cos(a), 4.6 * math.sin(a), 12.4 - 1.5 * math.sin(a)) for a in np.linspace(0, 2 * PI, 25)]
    m.tube(ring, 1.9, rib, sides=12)
    # Two stripes with a zigzag between them.
    for z in (5.4, -5.2):
        m.tube([fr.at(-10.2, 3.2, z), fr.at(-8.0, 4.7, z), fr.at(0, 5.0, z), fr.at(8.0, 4.7, z), fr.at(10.2, 3.2, z)], 0.95, cream, sides=8)
    peaks = [fr.at(-9.2 + i * 2.3, 4.6 + 0.5 * (1 - abs(i - 4) / 4), 2.7 if i % 2 else -2.6) for i in range(9)]
    for a, b in zip(peaks, peaks[1:]):
        m.tube([a, b], 1.25, cream, sides=8)
    for i in range(4):
        m.ball(fr.at(-6.9 + i * 4.6, 5.0, -2.0), (1.0, 0.8, 1.0), zig, fr, sides=10)
    for s in (-1, 1):
        m.tube([fr.at(s * 12.4, 3.9, 0.6), fr.at(s * 17.0, 5.1, 3.4)], 1.1, cream, sides=8)


def tape(m):
    fr = facing(-0.55, 0.0)
    cloth, edge, card = Mat(0xFFFFFF, rough=0.85), Mat(0xE4E6F0, rough=0.9), Mat(0xD8944E, rough=0.9)
    axis = Frame(vec(-1.5, 0, 1.5), fr.f, fr.u, fr.r)
    m.lathe(axis, [(7.0, -6.6), (14.2, -6.6), (15, -5.8), (15, 5.8), (14.2, 6.6), (7.0, 6.6)], cloth, sides=48)
    m.lathe(axis, [(7.2, -7.0), (5.9, -7.0), (5.9, 7.0), (7.2, 7.0), (7.2, -7.0)], card, sides=40)
    for r in (9.2, 11.4, 13.4):
        m.lathe(axis, [(r, 6.6), (r + 0.5, 6.95), (r + 1.0, 6.6)], edge, sides=48)
    m.ribbon([axis.at(14.8, 0, 0), axis.at(15.4, -8, 0), axis.at(17.6, -15.4, 0), axis.at(23, -16.6, 0)], 12.6, [fr.f, fr.f, fr.u, fr.u], cloth, thickness=0.8)
    m.tube([fr.at(3, 10.5, -14), fr.at(9, 10.0, -13.0)], 0.01, cloth)


def laces(m):
    fr = facing(-0.35).moved(-1, 0, -3)
    skin, white, dark, lace = Mat(0x2E8CF0, rough=0.4, spec=0.6), Mat(0xFFFFFF, rough=0.5), Mat(0x1A2A58, rough=0.6), Mat(0xFFD23A, rough=0.6)
    c = Clay(0.5)
    c.cone(fr.at(-9, 0, -4), fr.at(10.5, 0, -7.2), 7.0, 5.6, skin, flat=(1, 0.9), side=fr.r)
    c.cone(fr.at(-9.5, 0, -4), fr.at(-8.0, 0, 11), 6.6, 6.8, skin, k=3.0, flat=(1, 0.92), side=fr.r)
    c.cone(fr.at(-8.0, 0, 8), fr.at(-7.8, 0, 16), 5.2, 5.4, None, k=0.6, op=CUT, flat=(1, 0.92), side=fr.r)
    m.clay(c)
    m.box(fr.at(0.2, 0, -12.2), (16.6, 6.9, 2.3), white, fr, round=2.0)
    m.box(fr.at(12.6, 0, -8.4), (4.2, 5.9, 2.4), white, fr, round=2.2)
    m.lathe(fr.moved(-8.0, 0, 10.4), [(6.9, -1.2), (7.5, 0), (6.9, 1.2)], dark, sides=30)
    for i in range(4):
        x, z = -2.6 + i * 3.3, 6.0 - i * 3.0
        m.tube([fr.at(x - 1.0, 5.6 - i * 0.1, z - 1.4), fr.at(x + 0.4, 0, z + 1.4), fr.at(x + 1.4, -5.6, z - 2.2)], 1.15, lace, sides=8)
        m.tube([fr.at(x + 1.6, 5.4 - i * 0.1, z - 3.4), fr.at(x + 0.6, 0, z + 1.2), fr.at(x - 1.0, -5.6, z - 1.0)], 1.15, lace, sides=8)
    for s in (-1, 1):
        m.tube([fr.at(-3.4, 1, 8.0), fr.at(2.2, 3 + 5 * s, 14.5), fr.at(5.8, 3 + 6 * s, 9.6), fr.at(-2.6, 2, 7.6)], 1.2, lace, sides=8)
    m.ball(fr.at(-3.0, 1.6, 8.0), 2.1, lace, sides=12)


def stopwatch(m):
    fr = facing(-0.22, 0.0).moved(0, 0, -2)
    steel, gold = Mat(0xD8E0F0, rough=0.2, metal=0.5, spec=0.9), Mat(0xFFD04A, rough=0.25, metal=0.4, spec=0.9)
    axis = Frame(fr.o, fr.f, fr.u, fr.r)
    m.lathe(axis, [(0.1, -4), (13.5, -4), (15.6, -2.6), (16, 0), (15.6, 2.6), (14.0, 3.8), (13.0, 3.4), (12.6, 2.4), (0.1, 2.4)], steel, sides=52)
    m.lathe(axis, [(12.7, 2.5), (0.1, 2.55)], Mat(0xFFFFFF, rough=0.4, glow=0.2), sides=44)
    for i in range(12):
        a = 2 * PI * i / 12
        r0 = 8.8 if i % 3 == 0 else 10.2
        m.tube([axis.at(r0 * math.sin(a), r0 * math.cos(a), 2.9), axis.at(11.6 * math.sin(a), 11.6 * math.cos(a), 2.9)], 0.75 if i % 3 == 0 else 0.5, Mat(0x2A2450), sides=6)
    pts = [(0, 0)] + [(8.4 * math.sin(a), 8.4 * math.cos(a)) for a in np.linspace(0, 1.95, 12)]
    poly(m, [axis.at(x, z, 2.75) for x, z in pts], Mat(0x5CE8FF, glow=0.5), fr.r)
    m.tube([axis.at(-1.2, 0.5, 3.6), axis.at(10.0 * math.sin(1.95), 10.0 * math.cos(1.95), 3.6)], 0.8, Mat(0xF0402E), sides=8)
    m.ball(axis.at(0, 0, 3.8), 1.6, Mat(0xF0402E), sides=12)
    m.lathe(fr.moved(0, 0, 15.4), [(0.1, 0), (3.0, 0), (3.0, 3.4), (4.4, 3.4), (4.4, 6.6), (3.6, 7.2), (0.1, 7.2)], gold, sides=22)
    for s in (-1, 1):
        tilt = Frame(fr.at(s * 12.2, 0, 11.8), unit(fr.f * s - fr.u), fr.r, unit(fr.f * s + fr.u))
        m.lathe(tilt, [(0.1, -1), (2.2, -1), (2.2, 3.0), (1.6, 3.6), (0.1, 3.6)], gold, sides=16)


def sauce(m):
    fr = facing(-0.3, 0.12).moved(0, 0, -17.5)
    red, glass, cap, label = Mat(0xF0321E, rough=0.12, spec=1.0, glow=0.12), Mat(0xFF7A4A, rough=0.1, spec=1.0), Mat(0x2EB85A, rough=0.4), Mat(0xFFF4DC, rough=0.7)
    m.lathe(fr, [(0.1, 0), (8.4, 0), (9.4, 1.0), (9.4, 17), (8.6, 20), (4.6, 23.6), (3.7, 25), (3.5, 29)], red, sides=34)
    m.lathe(fr, [(3.4, 28.6), (4.6, 28.8), (4.7, 34.6), (3.9, 35.6), (0.1, 35.8)], cap, sides=24)
    m.lathe(fr, [(9.45, 3.6), (9.75, 3.8), (9.75, 15.4), (9.45, 15.6)], label, sides=34)
    at = lambda x, z, d=9.95: fr.at(math.sin(x / 9.9) * d, math.cos(x / 9.9) * d, z)
    for size, mat, lift in ((1.0, Mat(0xF0321E, glow=0.2), 0.0), (0.55, Mat(0xFFC02E, glow=0.6), 0.35)):
        flame = [(0, 14.2), (2.2, 11.2), (1.6, 10.6), (4.4, 7.4), (3.0, 4.9), (0, 4.4), (-3.0, 4.9), (-4.4, 7.6), (-3.0, 10.2), (-1.8, 9.2)]
        pts = [(x * size, 4.4 + (z - 4.4) * size + (0.4 if size < 1 else 0)) for x, z in flame]
        for i in range(len(pts)):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            poly(m, [at(0, 4.4 + 4.0 * size, 10.0 + lift), at(a[0], a[1], 10.0 + lift), at(b[0], b[1], 10.0 + lift)], mat, fr.r)
    m.tube([fr.at(-6.6, 7.4, 17.4), fr.at(-7.0, 6.6, 19.0)], 0.9, Mat(0xFFFFFF, glow=0.8), sides=8)
    m.tube([fr.at(-2.4, 3.0, 25.6), fr.at(-2.3, 2.8, 28.0)], 0.6, Mat(0xFFFFFF, glow=0.8), sides=8)


def pockets(m):
    fr = facing(-0.12, 0.0).moved(0, 0, -1)
    denim, dark, stitch = Mat(0x3E6EC8, rough=0.95), Mat(0x26468C, rough=0.95), Mat(0xFFC04A, rough=0.7)
    coin = fr.moved(5.2, -1.5, 12.5)
    face = Frame(coin.o, coin.f, coin.u, coin.r)
    gold = Mat(0xFFD04A, rough=0.25, metal=0.4, spec=0.9)
    m.lathe(face, [(0.1, -1.6), (8.0, -1.6), (8.8, -0.8), (8.8, 0.9), (8.0, 1.7), (7.0, 1.7), (6.6, 1.0), (0.1, 1.0)], gold, sides=34)
    m.lathe(face, [(6.7, 1.1), (0.1, 1.15)], Mat(0x22B4F0, glow=0.3), sides=30)
    for a, b in (((1.6, 4.6), (-2.2, 0.2)), ((-2.2, 0.2), (2.2, 0.6)), ((2.2, 0.6), (-1.6, -4.0))):
        m.tube([face.at(*a, 1.9), face.at(*b, 1.9)], 1.05, Mat(0xFFFFFF, glow=0.4), sides=8)
    bun = fr.moved(-6.6, -2.2, 11.4)
    m.ball(bun.o, (7.0, 5.0, 6.2), Mat(0xE8A24E, rough=0.6), bun, sides=20)
    shape = [(-14.5, 11), (14.5, 11), (14.5, -9.5), (0, -17.5), (-14.5, -9.5)]
    prism(m, fr, shape, 5.0, 0.6, denim, dark)
    m.box(fr.at(0, 3.0, 9.4), (15.2, 3.0, 2.6), dark, fr, round=0.8)
    inner = [(-12.6, 5.6), (-12.6, -8.6), (0, -15.4), (12.6, -8.6), (12.6, 5.6)]
    for a, b in zip(inner, inner[1:]):
        long = math.hypot(b[0] - a[0], b[1] - a[1])
        for i in range(int(long / 2.6)):
            t0, t1 = (i + 0.15) * 2.6 / long, (i + 0.75) * 2.6 / long
            p, q = (a[0] + (b[0] - a[0]) * t0, a[1] + (b[1] - a[1]) * t0), (a[0] + (b[0] - a[0]) * t1, a[1] + (b[1] - a[1]) * t1)
            m.tube([fr.at(p[0], 5.3, p[1]), fr.at(q[0], 5.3, q[1])], 0.5, stitch, sides=6)
    m.tube([fr.at(-6, 5.3, 3.4), fr.at(0, 5.3, -2.4), fr.at(6, 5.3, 3.4)], 0.6, stitch, sides=6)
    for s in (-1, 1):
        m.ball(fr.at(s * 13.0, 6.0, 9.4), 1.5, Mat(0xE08A3A, rough=0.3, metal=0.5), sides=10)


def gymBag(m):
    fr = facing(-0.42, 0.0).moved(0, 0, -3)
    body, trim, strap = Mat(0xF0562E, rough=0.6, spec=0.5), Mat(0x26305E, rough=0.7), Mat(0x26305E, rough=0.8)
    along = Frame(fr.o, fr.u, fr.r, fr.f)
    m.lathe(along, [(0.1, -18.5), (8.8, -18.5), (11.0, -16.8), (11.4, -13), (11.4, 13), (11.0, 16.8), (8.8, 18.5), (0.1, 18.5)], body, sides=40)
    for z in (-17.0, 17.0):
        m.lathe(along, [(10.9, z - 1.4), (11.7, z), (10.9, z + 1.4)], trim, sides=40)
    for z in (-8.4, 8.4):
        m.lathe(along, [(11.3, z - 1.8), (11.95, z - 1.4), (11.95, z + 1.4), (11.3, z + 1.8)], strap, sides=40)
        hand = [along.at(9.5, 7.4, z), along.at(16.0, 6.4, z * 0.8), along.at(20.4, 3.0, z * 0.28)]
        m.tube(hand, 1.5, strap, sides=10)
        m.tube([along.at(9.5, -7.4, z), along.at(16.4, -3.0, z * 0.8), along.at(20.4, 2.2, z * 0.28)], 1.5, strap, sides=10)
    m.box(fr.at(0, 2.6, 20.4), (4.6, 2.4, 2.0), Mat(0xFFC83A, rough=0.6), fr, round=1.2)
    m.tube([along.at(11.6, 0, -14.4), along.at(11.8, 0, 0), along.at(11.6, 0, 14.4)], 0.9, Mat(0xE8ECF8, rough=0.3, metal=0.4), sides=8)
    # A glove stands for what is in it.
    p = along.moved(0, 11.4, 0)
    badge_ = Frame(fr.at(0, 11.6, -1.2), fr.f, fr.u, fr.r)
    m.lathe(badge_, [(0.1, 0), (6.2, 0), (6.8, 0.5), (6.2, 1.1), (0.1, 1.1)], Mat(0xFFF4DC, rough=0.5), sides=30)
    m.ball(badge_.at(0.4, 1.0, 1.4), (3.5, 3.1, 1.2), Mat(0xE8203A, rough=0.3, spec=0.8), badge_, sides=16)
    m.ball(badge_.at(-2.9, 0.2, 1.9), (1.4, 2.2, 1.0), Mat(0xE8203A, rough=0.3, spec=0.8), badge_, sides=12)
    m.box(badge_.at(0.4, -2.9, 1.2), (2.7, 1.2, 0.7), Mat(0xFFFFFF), badge_, round=0.4)


def lunchBox(m):
    fr = facing(-0.5, 0.0).moved(0, 0, -4)
    tin, band, latch = Mat(0x2EB4A0, rough=0.25, spec=0.9), Mat(0xFFF4DC, rough=0.5), Mat(0xD8E0F0, rough=0.2, metal=0.5)
    m.box(fr.at(0, 0, -3.4), (17, 8.6, 8.0), tin, fr, round=2.4)
    m.box(fr.at(0, 0, 7.6), (17, 8.6, 4.4), tin, fr, round=2.8)
    m.box(fr.at(0, 0, 4.0), (17.3, 8.9, 0.8), band, fr, round=0.4)
    for x in (-8.6, 8.6):
        m.box(fr.at(x, 9.0, 3.6), (1.9, 0.9, 3.4), latch, fr, round=0.5)
        m.ball(fr.at(x, 0, 12.0), (2.0, 2.0, 1.4), latch, fr, sides=12)
    m.tube([fr.at(-8.6, 0, 12), fr.at(-7.4, 0, 17.6), fr.at(0, 0, 19.4), fr.at(7.4, 0, 17.6), fr.at(8.6, 0, 12)], 1.6, Mat(0xE8402E, rough=0.4), sides=12)
    seal = Frame(fr.at(0, 8.7, -4.0), fr.f, fr.u, fr.r)
    m.lathe(seal, [(0.1, 0), (5.6, 0), (5.6, 0.8), (0.1, 0.9)], band, sides=30)
    m.ball(seal.at(0, 0.4, 1.0), (3.8, 2.8, 1.0), Mat(0xE8A24E, rough=0.5), seal, sides=16)
    for x in (-1.6, 0, 1.6):
        m.tube([seal.at(x - 0.5, -0.4, 2.0), seal.at(x + 0.5, 1.4, 2.0)], 0.4, Mat(0xA8602A), sides=6)
    apple = fr.moved(16.5, 10.5, -7.4)
    c = Clay(0.4)
    c.ball(apple.o, (4.9, 4.9, 4.6), Mat(0xE8303A, rough=0.2, spec=0.9), frame=apple)
    c.ball(apple.at(0, 0, 5.0), (1.8, 1.8, 1.6), None, k=1.2, op=CUT, frame=apple)
    m.clay(c)
    m.tube([apple.at(0, 0, 3.4), apple.at(0.8, 0, 7.0)], 0.6, Mat(0x6A4424), sides=8)
    m.ball(apple.at(2.8, 0, 6.4), (2.4, 0.6, 1.2), Mat(0x5CC85A), apple, sides=10)


def nightKit(m):
    fr = facing(-0.2, 0.0).moved(-5.4, 0, -15.5)
    iron, glass, flame = Mat(0x2A3254, rough=0.45, metal=0.3), Mat(0xFFD88A, rough=0.2, glow=1.1), lit(0xFFF4C0, 3.0)
    m.lathe(fr, [(0.1, 0), (9.6, 0), (10.0, 1.2), (9.6, 3.6), (7.6, 4.4), (0.1, 4.4)], iron, sides=30)
    m.lathe(fr, [(6.4, 4.4), (7.6, 9), (7.6, 14), (6.0, 18.6)], glass, sides=26)
    m.ball(fr.at(0, 5.4, 11), (2.4, 2.2, 4.2), flame, fr, sides=12)
    for i in range(5):
        a = 2 * PI * i / 5 + 0.4
        p = lambda r, z: fr.at(r * math.sin(a), r * math.cos(a), z)
        m.tube([p(8.4, 4), p(8.9, 11.5), p(7.2, 19)], 0.8, iron, sides=8)
    m.lathe(fr, [(7.8, 18.4), (8.6, 19.4), (5.4, 23.4), (2.6, 24.4), (2.6, 26.6), (0.1, 27)], iron, sides=28)
    m.tube([fr.at(-7.8, 0, 19.6), fr.at(-7.0, 0, 29), fr.at(0, 0, 33.4), fr.at(7.0, 0, 29), fr.at(7.8, 0, 19.6)], 0.95, Mat(0xC8D0E4, rough=0.25, metal=0.5), sides=10)
    can = fr.moved(16.0, 3.4, 0)
    m.lathe(can, [(0.1, 0), (5.2, 0), (5.6, 0.8), (5.6, 14.4), (4.6, 16.2)], Mat(0xE8402E, rough=0.3, spec=0.8), sides=26)
    for z in (4.0, 6.4):
        m.lathe(can, [(5.55, z), (5.95, z + 0.3), (5.95, z + 1.3), (5.55, z + 1.6)], Mat(0xFFF4DC), sides=26)
    m.lathe(can, [(4.4, 16), (5.0, 16.2), (5.0, 21.4), (4.2, 22.4), (0.1, 22.6)], Mat(0xD8E0F0, rough=0.2, metal=0.5), sides=24)


def star(m):
    fr = facing(-0.16, 0.0).moved(0, 0, 2)
    gold, deep = Mat(0xFFD23A, rough=0.2, metal=0.35, spec=1.0, glow=0.12), Mat(0xE08A1E, rough=0.3, metal=0.4)
    for s in (-1, 1):
        m.ribbon([fr.at(s * 3, -2, -6), fr.at(s * 7.0, -2.5, -14), fr.at(s * 9.4, -1.5, -22.5)], 7.4, fr.r, Mat(0x7A3AD0 if s < 0 else 0x9A5AF0, rough=0.6), thickness=0.8)
    pts = [((18 if i % 2 == 0 else 8.2) * math.sin(PI * i / 5), (18 if i % 2 == 0 else 8.2) * math.cos(PI * i / 5)) for i in range(10)]
    for i in range(10):
        a, b = pts[i], pts[(i + 1) % 10]
        poly(m, [fr.at(0, 6.4, 0), fr.at(a[0], 1.6, a[1]), fr.at(b[0], 1.6, b[1])], gold, fr.r)
        out = unit(fr.f * (a[0] + b[0]) + fr.u * (a[1] + b[1]))
        poly(m, [fr.at(a[0], 1.6, a[1]), fr.at(b[0], 1.6, b[1]), fr.at(b[0], -2.6, b[1]), fr.at(a[0], -2.6, a[1])], deep, out)


GOODS = dict(sweater=sweater, tape=tape, laces=laces, stopwatch=stopwatch, sauce=sauce, pockets=pockets, gymBag=gymBag, lunchBox=lunchBox, nightKit=nightKit, star=star)


def main():
    folder = sys.argv[1]
    names = sys.argv[2].split(",") if len(sys.argv) > 2 else list(GOODS)
    os.makedirs(folder, exist_ok=True)
    scratch, out = f"/dev/shm/good{os.getpid()}.exr", {}
    for name in names:
        sc = fresh(SIZE, SIZE, int(os.environ.get("SAMPLES", 40)), threads=int(os.environ.get("THREADS", 1)))
        # All of them fit into 48 units.
        studio(sc, density=SIZE / 48, width=SIZE, height=SIZE, anchor=(SIZE / 2, SIZE / 2), pitch=0.32)
        m = Model()
        GOODS[name](m)
        out[name + ":0"] = finish(take(sc, m, scratch))[0]
        print(name, flush=True)
    np.savez_compressed(os.path.join(folder, "goods.npz"), keys=np.array(list(out)), **out)
    if os.path.exists(scratch):
        os.remove(scratch)


if __name__ == "__main__":
    main()
