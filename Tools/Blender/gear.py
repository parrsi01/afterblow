"""The tools of the trade: what each fighter hits with in their signature blow.

`hold` puts one into the hands of a finished figure. Where it points is part of the pose:
`aim` in degrees (0 forwards, 90 up) and `cant` towards the viewer. `LONG` is how far the
tool reaches from the grip, for the streak it leaves and for the hit box in the game.
"""
from kit import *
from body import *

# How much larger than life it is, how far it then reaches from the grip, and which hands hold it.
SIZE = dict(juno=1.32, bram=1.2, rook=1.35, mika=1.2, ines=1.25, tobias=1.25, nova=1.2, wen=1.36, bolt=1.25, ash=1.18, silas=1.25, warden=1.35)
LONG = {who: long * SIZE.get(who, 1) for who, long in dict(
    juno=24, bram=24, sable=37, rook=18, mika=28, ines=22, tobias=28, vesper=44, kato=40, nova=30, wen=20, dex=11, ysolde=39, bolt=20,
    odile=40, pim=42, ash=24, silas=19, lumen=37, warden=18.5).items()}
ONE_HAND = ("vesper", "pim", "tobias", "silas", "warden", "ines")


def direction(pose):
    a, b = math.radians(pose.get("aim", 0)), math.radians(pose.get("cant", 0))
    return unit(vec(math.cos(a) * math.cos(b), -math.sin(b), math.sin(a) * math.cos(b)))


def grasp(who, hand_near, hand_far):
    """The point the tool is held by."""
    return np.asarray(hand_near, float) if who in ONE_HAND else (np.asarray(hand_near, float) + np.asarray(hand_far, float)) / 2


def edge(who, rig):
    """The outer and the inner end of what cuts through the air."""
    along = lambda a, b: unit(b - a)
    near, far = rig.handB + along(rig.elbowB, rig.handB) * 2.4, rig.handF + along(rig.elbowF, rig.handF) * 2.4
    p, d = grasp(who, near, far), direction(rig.pose)
    return p + d * LONG[who], p + d * LONG[who] * 0.35


class Bench:
    """Where a tool is built, before it goes into somebody's hands at its full size."""

    def __init__(self, f):
        self.m, self.pose, self.trail = Model(), f.pose, f.trail

    def clay(self, cell=0.5):
        return Clay(cell)


def hold(who, f):
    if who not in TOOLS:
        return
    if who == "dex":
        return cymbals(f)
    d = direction(f.pose)
    p = grasp(who, f.grip(True).o, f.grip(False).o)
    # Broad sides look at the viewer.
    r = vec(0, -1, 0)
    r = unit(r - d * np.dot(r, d)) if abs(np.dot(r, d)) < 0.96 else vec(1, 0, 0)
    bench = Bench(f)
    TOOLS[who](bench, Frame(vec(0, 0, 0), vec(1, 0, 0), vec(0, 1, 0), vec(0, 0, 1)))
    f.m.moved(bench.m, Frame(p, unit(np.cross(r, d)), r, d, SIZE.get(who, 1)))


# Each of these builds along `g.u`, with the grip at the origin.

def mailbag(f, g):
    canvas, stripe, rope = cloth(0xF1E3BE, alt=0xF1E3BE, rough=0.95), cloth(0x2F62D8), leather(0x6B4426)
    c = f.clay(0.5)
    c.cone(g.at(0, 0, 1.0), g.at(0, 0, 6.0), 1.9, 3.4, canvas, flat=(1, 0.8), side=g.f)
    c.ball(g.at(0.3, 0, 14.5), (8.6, 6.2, 9.4), canvas, k=3.0, frame=g)
    c.ball(g.at(-2.2, 0, 19.5), (5.6, 5.0, 5.2), canvas, k=2.4, frame=g)
    c.ball(g.at(3.4, 0, 18.8), (4.8, 4.6, 5.0), canvas, k=2.4, frame=g)
    f.m.clay(c)
    c = f.clay(0.42)
    c.drum(g.at(0.2, 0, 11.6), g.at(0.2, 0, 15.2), 8.75, 8.95, stripe, round=0.4, flat=(1, 0.74), side=g.f)
    f.m.clay(c)
    f.m.tube([g.at(0, 0, 4.4), g.at(0, 0, 5.6)], 3.1, rope, sides=12)
    f.m.tube([g.at(0, 0, 3.6), g.at(1.4, 0.4, -1.0), g.at(1.0, 0, -4.4)], 0.6, rope, sides=8)
    # A letter that did not want to stay inside.
    e = g.moved(-1.8, 5.6, 9.2).rolled(0.35)
    f.m.box(e.o, (2.9, 0.3, 2.0), fixed(0xFFFFFF), e, round=0.12)
    f.m.ball(e.at(0, 0.45, 0), (0.8, 0.3, 0.8), fixed(0xD12B3F), e, sides=10)


def rolling_pin(f, g):
    wood, dark = fixed(0xD9A05E, rough=0.5, spec=0.5), fixed(0xA8683A, rough=0.5)
    c = f.clay(0.42)
    c.drum(g.at(0, 0, 4.5), g.at(0, 0, 20.5), 4.0, 4.0, wood, round=0.9)
    c.cone(g.at(0, 0, -3.5), g.at(0, 0, 4.0), 1.3, 1.5, dark)
    c.cone(g.at(0, 0, 21.0), g.at(0, 0, 25.0), 1.4, 1.7, dark)
    f.m.clay(c)
    for up in (8.0, 17.0):
        f.m.tube([g.at(0, 0, up), g.at(0, 0, up + 0.7)], 4.1, dark, sides=18)


def clock_hand(f, g):
    iron, gold = metal(0x3A3160, rough=0.4), metal(0xF2C14E)
    c = f.clay(0.42)
    c.cone(g.at(0, 0, -6), g.at(0, 0, 20), 1.5, 1.2, iron, flat=(1, 0.6), side=g.f)
    c.ring(g.at(0, 0, 13.0), 3.4, 1.0, iron, axis=g.r)
    # The spade at the end of an old hour hand.
    c.cone(g.at(-3.2, 0, 24.6), g.at(0, 0, 36.5), 3.3, 0.35, iron, k=1.4, flat=(1, 0.5), side=g.f)
    c.cone(g.at(3.2, 0, 24.6), g.at(0, 0, 36.5), 3.3, 0.35, iron, k=1.4, flat=(1, 0.5), side=g.f)
    c.ball(g.at(0, 0, 24.0), (1.7, 3.0, 1.7), None, k=0.3, op=CUT, frame=g)
    f.m.clay(c)
    f.m.ball(g.at(0, 0.6, 13.0), (1.5, 1.2, 1.5), gold, g, sides=12)
    f.m.tube([g.at(0, 0, 18.8), g.at(0, 0, 20.4)], 1.9, gold, sides=12)


def paperback(f, g):
    cover, spine, page = fixed(0xD8362E, rough=0.45), fixed(0xF6C93C, rough=0.45), fixed(0xFFF6DC, rough=0.9)
    b = g.moved(0, 0, 9.4)
    c = f.clay(0.36)
    c.box(b.at(0, 1.9, 0), (6.6, 0.55, 9.0), cover, b, round=0.4)
    c.box(b.at(0, -1.9, 0), (6.6, 0.55, 9.0), cover, b, round=0.4)
    c.box(b.at(-6.3, 0, 0), (0.6, 2.3, 9.0), spine, b, round=0.4)
    f.m.clay(c)
    f.m.box(b.at(0.2, 0, 0), (6.1, 1.6, 8.6), page, b, round=0.2)
    f.m.box(b.at(0.2, 2.6, 3.2), (4.4, 0.25, 1.9), spine, b, round=0.15)
    f.m.box(b.at(0.2, 2.6, -2.6), (3.4, 0.25, 0.7), page, b, round=0.15)
    f.m.box(b.at(0.2, 2.6, -4.8), (2.6, 0.25, 0.7), page, b, round=0.15)


def skateboard(f, g):
    g = g.yawed(-1.05)
    deck, grip, wheel, truck = fixed(0xF0509A, rough=0.4), fixed(0x2A2440, rough=0.9), fixed(0xFFE24A, rough=0.35), metal(0xC8D0E4)
    c = f.clay(0.42)
    c.box(g.at(0, 0, 13.0), (1.0, 4.0, 11.0), deck, g, round=0.8)
    c.cone(g.at(-0.2, 0, 23.0), g.at(-2.6, 0, 27.4), 3.9, 3.2, deck, k=0.8, flat=(0.28, 1), side=g.f)
    c.cone(g.at(-0.2, 0, 3.0), g.at(-2.6, 0, -1.4), 3.9, 3.2, deck, k=0.8, flat=(0.28, 1), side=g.f)
    f.m.clay(c)
    f.m.box(g.at(-1.0, 0, 13.0), (0.3, 3.5, 10.6), grip, g, round=0.2)
    for up in (6.4, 19.6):
        f.m.tube([g.at(2.4, -4.4, up), g.at(2.4, 4.4, up)], 0.8, truck, sides=8)
        f.m.box(g.at(1.6, 0, up), (0.9, 1.7, 1.3), truck, g, round=0.3)
        for y in (-4.6, 4.6):
            f.m.tube([g.at(3.0, y - 0.9, up), g.at(3.0, y + 0.9, up)], 2.1, wheel, sides=14, ends="flat")


def big_flask(f, g):
    glass, soup, cork = Mat(0xBFF2E4, 0xBFF2E4, rough=0.08, spec=1.0, glow=0.12), Mat(0x5CE83C, 0x5CE83C, rough=0.15, glow=0.8), fixed(0xC08A50)
    c = f.clay(0.42)
    c.drum(g.at(0, 0, -2.0), g.at(0, 0, 5.4), 2.2, 2.2, glass, round=0.4)
    c.ring(g.at(0, 0, 5.4), 2.3, 0.8, glass, axis=g.u)
    c.ball(g.at(0, 0, 13.6), (8.2, 8.2, 8.2), glass, k=1.8, frame=g)
    f.m.clay(c)
    f.m.lathe(g, [(0.2, 21.9), (4.0, 21.2), (6.8, 18.8), (8.35, 14.8), (8.35, 12.4)], soup, sides=26)
    f.m.lathe(g, [(8.35, 12.4), (8.0, 10.8), (0.2, 10.8)], Mat(0xB8FF70, 0xB8FF70, glow=1.0), sides=26)
    for x, up, big in ((3.4, 16.8, 1.3), (-2.8, 18.6, 1.0), (0.6, 13.6, 1.5), (-4.6, 14.2, 0.8)):
        f.m.ball(g.at(x, 7.0, up), big, Mat(0xE8FFC0, 0xE8FFC0, glow=1.2), sides=9)
    f.m.tube([g.at(0, 0, -2.0), g.at(0, 0, -5.2)], [2.1, 2.6], cork, sides=12, ends="flat")


def fresh_catch(f, g):
    back, belly, fin = fixed(0x3F86C8, rough=0.22, spec=0.9), fixed(0xEAF4F8, rough=0.25, spec=0.9), fixed(0xF08A3C, rough=0.4)
    c = f.clay(0.42)
    c.cone(g.at(0, 0, 0.5), g.at(0, 0, 9.0), 1.7, 4.6, back, flat=(1, 0.62), side=g.f)
    c.ball(g.at(0, 0, 14.6), (6.0, 3.9, 8.6), back, k=2.6, frame=g)
    c.cone(g.at(0.2, 0, 21.0), g.at(0.6, 0, 27.0), 4.4, 2.2, back, k=2.4, flat=(1, 0.75), side=g.f)
    c.ball(g.at(3.6, 0, 14.6), (3.6, 3.7, 8.2), belly, k=1.2, frame=g)
    c.cone(g.at(0.9, 0, 28.4), g.at(4.4, 0, 27.0), 0.7, 0.5, None, k=0.3, op=CUT)
    f.m.clay(c)
    for lean in (-0.5, 0.55):
        t = g.moved(0, 0, 0.4).pitched(lean + math.pi)
        c = f.clay(0.36)
        c.cone(t.at(0, 0, 0), t.at(0, 0, 7.2), 1.1, 2.7, fin, flat=(1, 0.3), side=t.f)
        f.m.clay(c)
    c = f.clay(0.36)
    c.cone(g.at(-4.6, 0, 11.0), g.at(-8.4, 0, 15.8), 3.0, 0.5, fin, flat=(1, 0.24), side=g.u)
    f.m.clay(c)
    for y in (-1, 1):
        f.m.ball(g.at(-1.2, 3.0 * y, 23.4), (1.5, 0.9, 1.5), fixed(0xFFFFFF), g, sides=12)
        f.m.ball(g.at(-1.3, 3.8 * y, 23.6), (0.75, 0.4, 0.75), fixed(0x161020), g, sides=10)
        c = f.clay(0.36)
        c.cone(g.at(2.4, 3.4 * y, 16.0), g.at(5.2, 4.4 * y, 11.4), 1.5, 0.5, fin, flat=(1, 0.4), side=g.u)
        f.m.clay(c)


def silk(f, g):
    """Scarves knotted together, and there is always one more."""
    colors = (0xF0304E, 0xFFC23A, 0x3FD08A, 0x3A9CF4, 0xE05BF6, 0xFF7A3A)
    wave = lambda t: 3.4 * math.sin(t * 7.4 + 0.6) * (0.25 + t)
    at = lambda t: g.at(wave(t), 0.8 * math.sin(t * 5), 1.0 + 43 * t)
    n = len(colors)
    for i, color in enumerate(colors):
        a, b = i / n, (i + 1) / n
        mat = fixed(color, rough=0.45, spec=0.5)
        pts = [at(a), at(a + (b - a) * 0.35), at(a + (b - a) * 0.7), at(b)]
        f.m.ribbon(pts, [1.6, 5.2, 5.6, 1.6], g.r, mat, 0.8)
        f.m.ball(at(b), 1.5, mat, sides=10)
    tip = at(1.0)
    f.m.ribbon([tip, tip + g.u * 3 + g.f * 1.6, tip + g.u * 6.4 - g.f * 0.8], [1.6, 4.6, 5.4], g.r, fixed(colors[0], rough=0.45), 0.8)


def hot_stick(f, g):
    pole, rubber, brass = fixed(0xFFD21E, rough=0.35, spec=0.6), fixed(0x2A2434, rough=0.8), metal(0xE88A2E)
    f.m.tube([g.at(0, 0, -16), g.at(0, 0, 33)], 1.5, pole, sides=12, ends="flat")
    for up in (-9, 3, 14, 25):
        f.m.tube([g.at(0, 0, up), g.at(0, 0, up + 2.2)], 1.9, rubber, sides=12, ends="flat")
    c = f.clay(0.36)
    c.drum(g.at(0, 0, 32), g.at(0, 0, 35), 2.4, 2.0, brass, round=0.4)
    c.ring(g.at(1.0, 0, 38.0), 2.9, 0.95, brass, axis=g.r)
    c.box(g.at(4.2, 0, 38.0), (1.5, 3, 1.0), None, g, round=0.1, op=CUT)
    f.m.clay(c)
    f.m.ball(g.at(1.0, 0, 38.0), 1.5, glowing(0x9CF4FF, 4), sides=12)


def telescope(f, g):
    brass, blue, glass = metal(0xF0B840, rough=0.25), fixed(0x2A3FB0, rough=0.4), Mat(0xCFF4FF, 0xCFF4FF, rough=0.05, spec=1.0, glow=0.5)
    c = f.clay(0.42)
    c.drum(g.at(0, 0, -4.0), g.at(0, 0, 7.0), 1.9, 2.1, brass, round=0.3)
    c.drum(g.at(0, 0, 7.0), g.at(0, 0, 17.0), 2.8, 3.0, blue, round=0.3)
    c.drum(g.at(0, 0, 17.0), g.at(0, 0, 28.6), 3.7, 4.2, blue, round=0.3)
    for up, big in ((-4.2, 2.5), (6.6, 3.2), (16.6, 4.2), (28.0, 5.0)):
        c.drum(g.at(0, 0, up), g.at(0, 0, up + 2.0), big, big, brass, round=0.4)
    f.m.clay(c)
    f.m.ball(g.at(0, 0, 29.8), (4.1, 4.1, 1.0), glass, g, sides=16)


def watering_can(f, g):
    tin, rim, water = metal(0x4CC07A, rough=0.35), metal(0xF2D25A), Mat(0x7CD8FF, 0x7CD8FF, rough=0.05, spec=1.0, glow=0.5)
    c = f.clay(0.42)
    c.drum(g.at(0, 0, 4.6), g.at(0, 0, 15.6), 6.6, 5.6, tin, round=0.7)
    c.cone(g.at(4.4, 0, 6.6), g.at(12.0, 0, 15.8), 1.7, 1.15, tin, k=0.6)
    c.ring(g.at(-5.6, 0, 9.6), 4.3, 0.95, tin, axis=g.r)
    f.m.clay(c)
    rose = Frame(g.at(12.8, 0, 16.8), g.to(0.77, 0, -0.64), g.r, g.to(0.64, 0, 0.77))
    f.m.lathe(rose, [(1.1, -1.4), (3.3, 1.2), (3.3, 1.9), (0.2, 2.2)], rim, sides=16)
    f.m.tube([g.at(-4.6, 0, 15.6), g.at(0, 0, 19.4), g.at(4.6, 0, 15.6)], 0.95, rim, sides=9)
    f.m.tube([g.at(0, 0, 5.2), g.at(0, 0, 6.6)], 6.9, rim, sides=22, ends="flat")
    for k, (x, up) in enumerate(((16.4, 20.4), (18.8, 22.4), (17.2, 24.2), (20.6, 25.0))):
        f.m.ball(g.at(x, (k % 2) * 1.6 - 0.8, up), 1.5 - 0.2 * k, water, sides=9)


def cymbals(f):
    """One on each hand. They meet in front of him, with somebody in between."""
    gold, felt = metal(0xFFCB3A, rough=0.18), fixed(0xE8307A, rough=0.8)
    for near in (True, False):
        h = f.grip(near)
        out = unit(vec(0.35, -1 if near else 1, 0.1))
        face = Frame(h.o + h.f * 2.0 - out * 0.4, unit(np.cross(vec(0, 0, 1), out)), unit(np.cross(out, np.cross(vec(0, 0, 1), out))), -out)
        f.m.lathe(face, [(0.2, 2.6), (2.0, 2.3), (3.2, 1.0), (9.4, -0.3), (9.8, -0.6), (9.4, -0.9), (3.0, 0.2), (0.2, 1.2)], gold, sides=30)
        for r in (5.0, 7.2):
            f.m.lathe(face, [(r, 0.75 - 0.085 * r), (r + 0.45, 0.9 - 0.085 * r), (r + 0.9, 0.67 - 0.085 * r)], metal(0xC88A1E), sides=30)
        f.m.ball(h.o + h.f * 1.0, 1.6, felt, sides=10)


def rubber_stamp(f, g):
    wood, steel, rubber, ink = fixed(0xB4703A, rough=0.4, spec=0.6), metal(0x5A6690), fixed(0x2A2434, rough=0.8), Mat(0xE8203A, 0xE8203A, rough=0.3, glow=0.35)
    c = f.clay(0.42)
    c.ball(g.at(0, 0, -5.4), (3.6, 3.6, 3.2), wood, frame=g)
    c.cone(g.at(0, 0, -4.0), g.at(0, 0, 9.0), 1.8, 2.3, wood, k=1.0)
    c.drum(g.at(0, 0, 9.0), g.at(0, 0, 12.6), 4.4, 5.4, wood, k=0.8, round=0.5)
    c.box(g.at(0, 0, 14.6), (9.2, 6.4, 2.2), steel, g, round=0.7)
    f.m.clay(c)
    f.m.box(g.at(0, 0, 17.6), (8.6, 5.8, 1.2), rubber, g, round=0.3)
    f.m.box(g.at(0, 0, 19.2), (8.2, 5.4, 0.6), ink, g, round=0.2)


def oar(f, g):
    wood, white, blue = fixed(0xC08648, rough=0.45, spec=0.5), fixed(0xFFFFFF, rough=0.5), fixed(0x2A5FC8, rough=0.5)
    f.m.tube([g.at(0, 0, -14), g.at(0, 0, 24)], 1.45, wood, sides=11)
    f.m.tube([g.at(0, 0, -16.5), g.at(0, 0, -11)], 2.0, leather(0x3A2A4A), sides=11)
    c = f.clay(0.42)
    c.box(g.at(0, 0, 32.0), (4.8, 1.0, 8.6), white, g, round=0.95)
    c.cone(g.at(0, 0, 21.0), g.at(0, 0, 27.0), 1.5, 3.4, white, k=1.4, flat=(1, 0.34), side=g.f)
    f.m.clay(c)
    f.m.box(g.at(0, 0, 32.4), (4.95, 1.2, 2.2), blue, g, round=0.3)


def spool(f, g):
    """A reel of kite string, thrown like a yo-yo. The string stays in his hand."""
    wood, string, red = fixed(0xD89048, rough=0.45, spec=0.5), fixed(0xFFF6E0, rough=0.9), fixed(0xF03A4A, rough=0.5)
    m = g.moved(0, 0, 35.0)
    sag = lambda t: g.at(3.0 * math.sin(t * math.pi), 0, 35 * t)
    f.m.tube([sag(t) for t in (0, 0.25, 0.5, 0.75, 0.96)], 0.42, string, sides=6)
    c = f.clay(0.42)
    c.drum(m.at(0, -3.4, 0), m.at(0, 3.4, 0), 4.6, 4.6, string, round=0.5)
    c.drum(m.at(0, -4.8, 0), m.at(0, -3.2, 0), 7.0, 7.0, wood, round=0.4)
    c.drum(m.at(0, 3.2, 0), m.at(0, 4.8, 0), 7.0, 7.0, wood, round=0.4)
    f.m.clay(c)
    for y in (-5.0, 5.0):
        f.m.ball(m.at(0, y, 0), (2.4, 0.7, 2.4), red, m, sides=14)
        for a in np.linspace(0, 2 * np.pi, 5, endpoint=False):
            f.m.ball(m.at(4.7 * math.cos(a), y * 0.98, 4.7 * math.sin(a)), (0.9, 0.5, 0.9), red, m, sides=8)


def extinguisher(f, g):
    red, black, steel, foam = Mat(0xF0281E, 0xF0281E, rough=0.2, spec=0.9), fixed(0x1C1826, rough=0.6), metal(0xDDE4F2), Mat(0xFFFFFF, 0xFFFFFF, rough=0.9, glow=0.35)
    c = f.clay(0.42)
    c.drum(g.at(0, 0, -9.0), g.at(0, 0, 7.0), 5.4, 5.4, red, round=1.8)
    c.cone(g.at(0, 0, 7.0), g.at(0, 0, 10.4), 3.0, 1.6, steel, k=0.8)
    c.box(g.at(1.6, 0, 11.4), (3.4, 1.1, 0.9), black, g, round=0.5)
    c.box(g.at(2.2, 0, 13.6), (3.6, 1.0, 0.7), black, g, round=0.5)
    f.m.clay(c)
    f.m.box(g.at(0.2, 5.0, -1.0), (3.2, 0.7, 4.2), fixed(0xFFFFFF), g, round=0.3)
    f.m.tube([g.at(-1.0, 0, 11.2), g.at(-5.4, 0, 12.6), g.at(-4.0, 0, 17.4), g.at(0, 0, 19.6)], 1.15, black, sides=10)
    horn = g.moved(0.4, 0, 19.6)
    f.m.lathe(horn, [(1.2, -0.6), (1.7, 1.2), (3.6, 5.0), (3.2, 5.2), (0.3, 3.0)], black, sides=16)
    c = f.clay(0.5)
    for x, y, up, big in ((0, 0, 27.0, 3.4), (3.6, 1.0, 30.0, 3.8), (-3.4, -1.0, 30.6, 3.4), (0.4, 0.6, 33.6, 3.8)):
        c.ball(horn.at(x, y, up - 20.0), big, foam, k=1.2)
    if f.pose.get("aim", 0) < 40 and f.pose.get("cant", 0) < 40 and f.pose["face"] == "fierce":
        f.m.clay(c)


def briefcase(f, g):
    hide, trim, gold = leather(0x7A3E22), leather(0x4A2414), metal(0xF2C14E)
    c = f.clay(0.42)
    c.box(g.at(0, 0, 11.6), (10.4, 3.2, 7.6), hide, g, round=1.2)
    c.ring(g.at(0, 0, 2.6), 2.7, 0.85, trim, axis=g.r)
    f.m.clay(c)
    f.m.box(g.at(0, 0, 10.4), (10.6, 3.45, 0.45), trim, g, round=0.2)
    for x in (-8.6, 8.6):
        for up in (5.4, 17.8):
            f.m.box(g.at(x, 0, up), (1.9, 3.5, 1.5), gold, g, round=0.4)
    for x in (-4.4, 4.4):
        f.m.box(g.at(x, 3.0, 9.4), (1.1, 0.8, 1.5), gold, g, round=0.3)
    f.m.ball(g.at(2.0, 1.0, 20.0), (2.0, 0.7, 2.0), gold, g, sides=14)
    f.m.ball(g.at(-2.8, -0.6, 19.6), (2.0, 0.7, 2.0), gold, g, sides=14)


def lamp_pole(f, g):
    from cast import lantern
    wood, iron = fixed(0x7A5232, rough=0.6), metal(0x4A4660)
    f.m.tube([g.at(0, 0, -16), g.at(0, 0, 29)], [1.15, 1.0], wood, sides=9)
    f.m.tube([g.at(0, 0, 29), g.at(0.6, 0, 32), g.at(3.4, 0, 33.6)], 0.9, iron, sides=8)
    lantern(f, g.at(5.2, 0, 33.0), iron, glowing(0xFFD25A, 3.4), 1.7)


def hand_bell(f, g):
    bronze, dark, wood = metal(0xE8A83A, rough=0.22), metal(0x9A6420), fixed(0x5A2E8A, rough=0.45, spec=0.5)
    f.m.tube([g.at(0, 0, -5.0), g.at(0, 0, 5.4)], [1.7, 1.3], wood, sides=12)
    f.m.ball(g.at(0, 0, -5.8), 2.1, wood, sides=12)
    f.m.lathe(g, [(0.3, 5.2), (3.0, 5.6), (4.4, 7.4), (4.9, 10.4), (5.8, 13.6), (8.4, 17.0), (9.0, 18.4), (8.4, 18.8), (5.0, 14.4), (0.3, 9.0)], bronze, sides=28)
    f.m.lathe(g, [(5.05, 10.6), (5.4, 11.0), (5.45, 11.8), (5.25, 12.2)], dark, sides=28)
    f.m.tube([g.at(0, 0, 9), g.at(0.8, 0, 17.4)], 0.6, dark, sides=8)
    f.m.ball(g.at(0.9, 0, 18.6), 2.0, dark, sides=12)


TOOLS = dict(juno=mailbag, bram=rolling_pin, sable=clock_hand, rook=paperback, mika=skateboard, ines=big_flask, tobias=fresh_catch, vesper=silk,
             kato=hot_stick, nova=telescope, wen=watering_can, dex=cymbals, bolt=rubber_stamp, odile=oar, pim=spool, ash=extinguisher,
             silas=briefcase, lumen=lamp_pole, warden=hand_bell)
