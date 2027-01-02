"""What each of the twenty wears and carries."""
from body import *


def gear_shape(m, at, axis, radius, mat, teeth=9, thick=1.2, hole=0.32, turn_=0.0, detail=0.4, spokes=0):
    """A toothed wheel facing along `axis`."""
    axis = unit(axis)
    side = unit(np.cross(axis, vec(0, 0, 1))) if abs(axis[2]) < 0.9 else vec(1, 0, 0)
    other = np.cross(axis, side)
    c = Clay(detail)
    c.drum(at - axis * thick / 2, at + axis * thick / 2, radius * 0.82, radius * 0.82, mat, round=min(0.25, thick / 4))
    for i in range(teeth):
        a = turn_ + 2 * math.pi * i / teeth
        d = side * math.cos(a) + other * math.sin(a)
        fr = Frame(at + d * radius * 0.86, d, np.cross(axis, d), axis)
        c.box(fr.o, (radius * 0.17, radius * 0.15, thick / 2), mat, fr, round=thick * 0.12)
    c.drum(at - axis * thick, at + axis * thick, radius * hole, radius * hole, None, round=0.05, op=CUT)
    if spokes:
        for i in range(spokes):
            a = turn_ + 2 * math.pi * (i + 0.5) / spokes
            d = side * math.cos(a) + other * math.sin(a)
            c.drum(at + d * radius * 0.54 - axis * thick, at + d * radius * 0.54 + axis * thick, radius * 0.17, radius * 0.17, None, round=0.05, op=CUT)
    m.clay(c)


def clock_face(m, at, axis, up, radius, rim, minutes=59.95, thick=1.0, glow=0.0, detail=0.35):
    """Three seconds short of midnight."""
    axis, up = unit(axis), unit(up - unit(axis) * np.dot(up, unit(axis)))
    right = np.cross(up, axis)
    face = Mat(0xFBF4DC, 0xFBF4DC, rough=0.5, glow=glow)
    ink = fixed(0x2A1C2E)
    c = Clay(detail)
    c.drum(at - axis * thick, at + axis * thick * 0.5, radius, radius, rim, round=0.3)
    c.drum(at + axis * thick * 0.1, at + axis * thick * 3, radius * 0.82, radius * 0.82, None, round=0.05, op=CUT)
    m.clay(c)
    c = Clay(detail)
    c.drum(at - axis * thick * 0.4, at + axis * thick * 0.18, radius * 0.84, radius * 0.84, face, round=0.05)
    m.clay(c)
    top = at + axis * thick * 0.4
    for i in range(12):
        a = i * math.pi / 6
        d = up * math.cos(a) + right * math.sin(a)
        m.tube([top + d * radius * 0.64, top + d * radius * 0.76], radius * (0.045 if i % 3 else 0.075), ink, sides=6)
    m.tube([top, top + up * radius * 0.46], [radius * 0.09, radius * 0.05], ink, sides=6)
    d = up * math.cos(-0.05) + right * math.sin(-0.05)
    m.tube([top, top + d * radius * 0.68], [radius * 0.075, radius * 0.03], ink, sides=6)
    d = up * math.cos(-0.314) + right * math.sin(-0.314)
    m.tube([top + axis * 0.15, top + axis * 0.15 + d * radius * 0.7], radius * 0.03, fixed(0xC4473E), sides=6)


# MARK: Pieces for one or two of them

def jacket(f, color, low=5.0, gap=20, out=1.15, trim=None, collar=True, thick=0.8, high=23.4):
    """An open jacket over whatever the torso shows."""
    f.shell(low, high, cloth(color), out=lambda t, a: out + 0.25 * (1 - t), start=gap / 2, stop=360 - gap / 2, rows=16, cols=44, thickness=thick,
            inner=cloth(darker(color, 0.6)))
    if trim is not None:
        f.shell(low - 0.4, low + 1.6, cloth(trim), out=out + 0.35, start=gap / 2, stop=360 - gap / 2, rows=4, cols=44, thickness=0.9)
    if collar:
        f.standing_collar(color if trim is None else trim, tall=3.4, out=out + 0.1, gap=gap / 2 + 6)


def band(f, color, low, high, out=1.55, gap=20):
    f.shell(low, high, cloth(color, alt=color), out=out, start=gap / 2, stop=360 - gap / 2, rows=3, cols=44, thickness=0.5)


def epaulettes(f, color, big=1.0):
    r = f.rig
    for s, side in ((r.shoulderF, -1), (r.shoulderB, 1)):
        fr = Frame(s + r.up * 3.4 * r.b ** 0.8, r.chest.f, r.chest.r, r.up)
        c = f.clay(0.4)
        c.ball(fr.at(0, 0.8 * side, 0), np.array([3.3, 3.7, 1.25]) * big, metal(color), frame=fr.rolled(-0.45 * side))
        f.m.clay(c)
        for i in range(7):
            a = mix(-1.5, 1.5, i / 6)
            p = fr.at(3.1 * math.sin(a) * big, (0.6 + 3.5 * math.cos(a)) * side * big, -1.2)
            f.m.tube([p, p - r.up * 1.7 * big], 0.5 * big, metal(color, rough=0.4), sides=7)


def pouch(f, color, up, angle, size=(1.6, 2.4, 2.6), out=1.6):
    fr = f.rig.trunk_frame(up, angle, out)
    c = f.clay(0.4)
    c.box(fr.o, size, leather(color), fr, round=0.7)
    c.box(fr.at(0.5, 0, size[2] * 0.6), (size[0], size[1] * 1.06, size[2] * 0.5), leather(darker(color, 1.2)), fr, round=0.5)
    f.m.clay(c)
    return fr


def cuff(f, near, color, start=0.62, stop=0.92, big=3.4, mat=None):
    r = f.rig
    e, h = (r.elbowB, r.handB) if near else (r.elbowF, r.handF)
    c = f.clay(0.42)
    c.drum(mix(e, h, start), mix(e, h, stop), big * r.b ** 0.8, big * 0.86 * r.b ** 0.8, mat or cloth(color), round=0.5)
    f.m.clay(c)


def leg_band(f, color, start, stop, big, shin=True, alt=None):
    r = f.rig
    for hip, knee, ankle in ((r.hipF, r.kneeF, r.ankleF), (r.hipB, r.kneeB, r.ankleB)):
        a, b = (knee, ankle) if shin else (hip, knee)
        c = f.clay(0.42)
        c.drum(mix(a, b, start), mix(a, b, stop), big * r.b, big * 0.97 * r.b, cloth(color, alt=color if alt is None else alt), round=0.3)
        f.m.clay(c)


def knee_pads(f, color, near=True, far=True):
    r = f.rig
    for use, hip, knee, ankle in ((far, r.hipF, r.kneeF, r.ankleF), (near, r.hipB, r.kneeB, r.ankleB)):
        if not use:
            continue
        front = unit(unit(hip - knee) + unit(ankle - knee)) * -1
        if np.linalg.norm(unit(hip - knee) + unit(ankle - knee)) < 0.15:
            front = vec(1, 0, 0)
        fr = Frame(knee + front * 1.6 * r.b, front, np.cross(front, unit(hip - ankle)), unit(hip - ankle))
        c = f.clay(0.42)
        c.ball(fr.o, np.array([3.2, 3.9, 4.2]) * r.b, leather(color), frame=fr)
        f.m.clay(c)


def juno(f, held):
    jacket(f, 0xFF6A1F, low=6.4, gap=26, trim=0xC8480E)
    band(f, 0xFFF3DC, 12.6, 14.6, gap=26)
    f.belt(0x2A2334, 0xF2B35A, at=4.4)
    bag = f.satchel(0x9A6238, 0x5C3B24)
    # The letter that is late.
    f.m.box(bag.at(-0.2, 0.8, 4.6), (0.35, 2.9, 1.9), fixed(0xFFF8E6), bag.rolled(0.16), round=0.12)
    f.m.ball(bag.at(0.2, 1.1, 5.1), (0.3, 0.75, 0.75), fixed(0xD12B3F), bag, sides=10)
    f.scarf(0xE02A42)
    h = f.rig.head
    f.m.box(h.at(4.2, 6.6, 4.4), np.array([1.7, 0.5, 0.55]) * h.s, metal(0xF2C14E), h.pitched(0.5), round=0.3)


def bram(f, held):
    f.apron(0xE4D8BC, length=25, high=15.5, wide=98)
    f.beard(0x231817, long=0.25, full=1.12)
    f.mustache(0x231817)
    h = f.rig.head
    q = lambda *r: np.array(r) * h.s
    linen = cloth(0xFFFBF0, rough=0.85)
    c = f.clay(0.4)
    c.drum(h.at(-0.8, 0, 4.6), h.at(-1.0, 0, 9.4), 7.95 * h.s, 8.2 * h.s, linen, round=0.5)
    f.m.clay(c)
    c = f.clay(0.45)
    c.ball(h.at(-1.2, 0, 12.0), q(8.4, 8.2, 4.6), linen, frame=h)
    for a in np.linspace(0, 2 * np.pi, 8, endpoint=False):
        c.ball(h.at(-1.2 + 6.4 * math.cos(a), 6.2 * math.sin(a), 12.8 + 0.5 * math.sin(a * 3)), q(4.0, 4.0, 3.9), linen, k=0.5, frame=h)
    c.ball(h.at(-1.8, 0, 15.4), q(5.4, 5.4, 3.0), linen, k=1.2, frame=h)
    f.m.clay(c)


def sable(f, held):
    f.skirt(0x7B3FBE, 28, front_gap=66, flare=0.95, lining=0x3A2060, folds=0.9)
    jacket(f, 0x8748C8, low=5.2, gap=40, trim=None, collar=False)
    f.lapels(0xA66BE2, low=10.5, wide=34)
    f.collar(0xA66BE2, wide=0.9)
    f.buttons(0xF2C14E, (7.0, 10.6, 14.2), angle=9, out=1.0)
    f.belt(0x8A5228, 0xF2C14E, at=5.0, out=1.8)
    f.goggles(0xD9983A, 0x7FF0E2, lifted=True)
    pouch(f, 0x8A5228, 3.4, 96, out=2.6)
    if held:
        g = f.grip(True)
        shaft = g.r * (1 if g.r[2] > 0 else -1)
        f.pole([g.o - shaft * 5, g.o + shaft * 9], 0.85, metal(0x9AA2B8))
        gear_shape(f.m, g.o + shaft * 12.4, unit(vec(0.25, -1, 0.1)), 5.2, metal(0xE0A03C), teeth=8, thick=1.6)


def rook(f, held):
    f.shell(4.6, 23.6, f.top, out=0.9, rows=12)
    f.skirt(0x2A56C8, 7.5, front_gap=0, flare=0.35, folds=0.15, lining=0x1A3480)
    f.collar(0x1E3E9C, wide=0.8)
    f.shell(15, 23.4, fixed(0xF4F2FC), out=1.1, start=-15, stop=15, rows=6, cols=8)
    f.m.ribbon([f.rig.trunk(22.6, 0, 1.6), f.rig.trunk(18, 0, 1.7), f.rig.trunk(14, 0, 1.6)], [1.4, 2.0, 1.3],
               [f.rig.trunk_frame(u, 0).f for u in (22, 18, 14)], cloth(0x18203E, alt=0x18203E), 0.6)
    f.buttons(0xE8E6F4, (6.8, 10.0, 13.2), angle=15, out=1.35, both=True)
    f.belt(0x16121E, 0xD4D0E4, at=4.4, out=1.7, tall=2.2)
    badge = f.rig.trunk_frame(17.4, 38, 1.4)
    f.m.ball(badge.o, (0.6, 1.5, 1.8), metal(0xF2C14E), badge, sides=10)
    epaulettes(f, 0x9FB6F0, big=0.72)
    f.peaked_cap(0x2A56C8, 0x16204A, 0xF2C14E)
    f.mustache(0x8C8794, wide=1.05)
    pouch(f, 0x231C30, 3.6, 92, out=2.2)
    if held:
        g = f.grip(True)
        d = g.r * (1 if np.dot(g.r, g.f * 0.0 + vec(0.5, 0, 0.8)) > 0 else -1)
        c = f.clay(0.4)
        c.drum(g.o - d * 4.6, g.o + d * 5.0, 1.35, 1.35, metal(0x3A3F55), round=0.3)
        c.drum(g.o + d * 4.6, g.o + d * 8.0, 1.5, 2.5, metal(0x3A3F55), round=0.3)
        f.m.clay(c)
        f.m.ball(g.o + d * 7.9, 2.0, glowing(0xFFF3B8, 3), sides=12)


def mika(f, held):
    f.shell(3.4, 23.4, f.top, out=1.1, rows=14, wave=lambda u, a: 0.2 * math.sin(u * 2.2 + a / 40) * float(1 - smooth(8, 14, u)))
    f.shell(2.6, 4.8, cloth(0x0FA67E), out=1.35, rows=4)
    r = f.rig
    c = f.clay(0.45)
    # The hood lies on the back.
    hood = r.trunk(22.4, 180, 2.0)
    c.ring(hood + r.up * 1.4 + r.chest.f * 3.2, 5.0, 2.2, f.top, axis=r.up * 0.75 - r.chest.f * 0.65, flat=(1, 1.25, 1), side=r.chest.f)
    c.ball(hood - r.up * 1.6, (3.2, 5.6, 4.6), f.top, k=2.0, frame=r.chest)
    f.m.clay(c)
    pocket = r.trunk_frame(8.2, 0, 1.3)
    c = f.clay(0.42)
    c.box(pocket.o, (0.9, 4.6, 2.9), cloth(0x12BE90), pocket, round=0.9)
    f.m.clay(c)
    for side in (-1, 1):
        p = r.trunk(21.8, 14 * side, 1.7)
        f.m.tube([p, r.trunk(17.4, 13 * side, 1.7), r.trunk(14.4, 16 * side, 1.8) + f.trail * 0.05], 0.36, f.white, sides=7)
    f.stripe(0xFFF6DC, 15.6, 17.8, out=1.45)
    knee_pads(f, 0x2E2844, near=True, far=False)
    h = r.head
    q = lambda *v: np.array(v) * h.s
    wool, fold = cloth(0xFFCB2E), cloth(0xF09A14)
    c = f.clay(0.4)
    c.ball(h.at(-1.4, 0, 5.4), q(8.3, 7.9, 7.6), wool, frame=h)
    c.box(h.at(0, 0, -4.8), q(20, 20, 9), None, h.pitched(-0.16), round=0.1, op=CUT)
    f.m.clay(c)
    c = f.clay(0.4)
    fr = h.pitched(-0.16)
    c.ring(h.at(-1.2, 0, 4.9), 7.7 * h.s, 1.75 * h.s, fold, axis=fr.u, flat=(1.03, 0.97, 1.25), side=fr.f)
    f.m.clay(c)
    c = f.clay(0.4)
    for i in range(14):
        a = i * 2.4
        z = 1 - 2 * (i + 0.5) / 14
        rad = math.sqrt(1 - z * z)
        c.ball(h.at(-3.6 + 1.7 * rad * math.cos(a), 1.7 * rad * math.sin(a), 14.2 + 1.7 * z) + f.trail * 0.12, 1.25 * h.s, fold, k=0.3)
    f.m.clay(c)
    # Hair at the back and sides.
    c = f.clay(0.36)
    for y in (-1, 1):
        f.lock(c, [h.at(0.8, 6.4 * y, 4.0), h.at(1.6, 6.9 * y, -0.6), h.at(3.0, 6.1 * y, -4.4)], [1.6, 1.4, 0.2], f.hair)
        f.lock(c, [h.at(-4.0, 5.2 * y, 3.0), h.at(-5.6, 5.8 * y, -2.4), h.at(-7.6, 5.4 * y, -6.2) + f.trail * 0.2], [2.4, 2.4, 0.3], f.hair)
    f.lock(c, [h.at(-6.6, 0, 2.0), h.at(-8.2, 0, -3.0), h.at(-10.4, 0, -6.0) + f.trail * 0.2], [3.0, 2.8, 0.3], f.hair)
    for y1, z in ((-3.6, 1.9), (-0.8, 2.3), (2.6, 2.6)):
        f.lock(c, [h.at(5.2, y1 * 0.8, 5.6), h.at(7.4, y1, z + 1.4), h.at(6.9, y1 + 0.8, z - 0.6)], [1.7, 1.2, 0.2], f.hair)
    f.m.clay(c)


def ines(f, held):
    f.skirt(0xFAFAFF, 29, front_gap=84, flare=0.95, lining=0xB9BEDA, folds=0.7)
    jacket(f, 0xFAFAFF, low=5.0, gap=60, collar=False)
    f.lapels(0xFFFFFF, low=9.5, wide=38)
    f.collar(0xFFFFFF, wide=0.85)
    f.belt(0x5A3A22, 0xD9983A, at=4.8, out=0.9)
    p = f.rig.trunk_frame(14.8, 42, 1.7)
    f.m.box(p.o, (0.5, 2.1, 1.9), cloth(0xE4E8F8, alt=0xE4E8F8), p, round=0.3)
    for y, col in ((-0.9, 0xE8483F), (0.4, 0x2F8FE0)):
        f.m.tube([p.at(0.5, y, 0.5), p.at(0.5, y, 3.2)], 0.42, fixed(col), sides=7)
    # Flasks at her belt.
    for angle, col in ((58, 0x5BF08A), (92, 0xFF6BD0)):
        fr = f.rig.trunk_frame(1.8, angle, 3.0)
        fr = Frame(fr.o + f.trail * 0.1, fr.f, fr.r, unit(vec(0, 0, 1)))
        f.m.ball(fr.o, 2.5, Mat(col, col, glow=0.8, rough=0.1, spec=1.0), sides=16)
        f.m.tube([fr.at(0, 0, 2.0), fr.at(0, 0, 4.0)], 0.95, fixed(0xDDF8F0, rough=0.1), sides=10)
        f.m.tube([fr.at(0, 0, 3.8), fr.at(0, 0, 5.0)], 1.05, fixed(0x9A6A3C), sides=10)
    f.goggles(0x5A4F70, 0x9CFF6E, lifted=False)


def tobias(f, held):
    f.shell(4.6, 23.6, f.top, out=1.1, rows=12)
    f.skirt(0xFFC414, 19, front_gap=22, flare=0.75, folds=0.5, lining=0xA87A08)
    f.shell(5, 23, cloth(0xF2AE00), out=1.35, start=-7, stop=7, rows=8, cols=6)
    for up in (7.0, 11.4, 15.8, 20.0):
        fr = f.rig.trunk_frame(up, 9, 1.8)
        f.m.tube([fr.at(0, -1.8, 0), fr.at(0.2, 1.8, 0)], 0.62, fixed(0x6B4A1E), sides=8)
    f.collar(0xF2AE00, wide=1.1)
    f.beard(0xF4F2FA, long=0.9, full=1.15)
    f.mustache(0xF4F2FA)
    h = f.rig.head
    q = lambda *v: np.array(v) * h.s
    oil = Mat(0xFFC414, alternate(0xFFC414), rough=0.35, spec=0.6)
    c = f.clay(0.42)
    c.ball(h.at(-1.2, 0, 6.6), q(8.2, 7.9, 6.4), oil, frame=h)
    c.box(h.at(0, 0, -4.4), q(20, 20, 9), None, h, round=0.1, op=CUT)
    f.m.clay(c)
    # A brim that is short in front and long behind.
    rows = []
    for t in np.linspace(0, 1, 6):
        rows.append([h.at(-1.0 + (7.6 + t * mix(8.2, 3.6, (math.cos(a) + 1) / 2)) * math.cos(a), (7.4 + 3.0 * t) * math.sin(a),
                          4.9 - t * mix(4.6, 0.6, (math.cos(a) + 1) / 2)) for a in np.linspace(0, 2 * np.pi, 41)])
    g = np.array(rows)
    f.m.sheet(g, 0.8 * h.s, oil, out=np.tile(h.u, (*g.shape[:2], 1)))
    if held:
        g = f.grip(False)
        d = unit(vec(0.55, 0.12, 0.84) + g.f * 0.25)
        wood = fixed(0x8A5A34, rough=0.5)
        f.m.tube([g.o - d * 7, g.o + d * 14, g.o + d * 36 + vec(1.4, 0, -1.0)], [1.0, 0.85, 0.42], wood, sides=8, samples=8)
        c = f.clay(0.4)
        c.drum(g.o - d * 3.4 + vec(1.6, -1.2, 0), g.o - d * 3.4 + vec(1.6, 1.4, 0), 1.9, 1.9, metal(0xB8BED2), round=0.3)
        f.m.clay(c)
        tip = g.o + d * 36 + vec(1.4, 0, -1.0)
        f.m.tube([tip, tip + vec(0.5, 0, -8), tip + vec(0.0, 0, -14)], 0.22, fixed(0xF4F4FF), sides=6)
        f.m.ball(tip + vec(0, 0, -15.2), (1.3, 1.3, 1.6), fixed(0xE8483F), sides=10)


def vesper(f, held):
    f.cape(0x3A1E74, 0xE02CC0, 33, wide=1.05)
    f.shell(4.8, 23.4, f.top, out=0.7, rows=12)
    f.skirt(0x5626A0, 22, front_gap=150, flare=0.8, folds=0.4, lining=0x34145E)
    r = f.rig
    f.shell(6.0, 23.2, fixed(0xFFFFFF, rough=0.6), out=1.1, start=-24, stop=24, rows=8, cols=10)
    f.lapels(0x34145E, low=7.5, wide=26)
    f.buttons(0xF2C14E, (8.2, 11.4, 14.6), angle=0, out=1.4, size=0.6)
    tie = r.trunk_frame(21.2, 0, 1.9)
    c = f.clay(0.34)
    for s in (-1, 1):
        c.cone(tie.at(0.3, 0.3 * s, 0), tie.at(0.2, 2.9 * s, 0.15), 0.55, 1.45, cloth(0xE02CC0), k=0.2)
    c.ball(tie.at(0.6, 0, 0), 0.85, cloth(0xE02CC0), k=0.2)
    f.m.clay(c)
    top_hat(f, 0x2C1A54, 0xE02CC0)
    if held:
        g = f.grip(True)
        d = unit(g.r * (1 if g.r[2] > 0 else -1) + vec(0.3, 0, 0.5))
        f.pole([g.o - d * 3.5, g.o + d * 11], 0.62, fixed(0x1A1226))
        f.pole([g.o + d * 11, g.o + d * 13.4], 0.68, fixed(0xFFFFFF))


def top_hat(f, color, band_color):
    h = f.rig.head.pitched(-0.08)
    felt = cloth(color, rough=0.55)
    f.brim(felt, 5.2, 7.2, 12.4, curl=2.2, droop=0.6, squash=0.94)
    f.m.lathe(h.moved(-1.0, 0, 0), [(7.6, 4.9), (7.55, 6.0), (7.35, 11), (7.7, 16.5), (8.2, 19.0), (7.7, 19.8), (0.1, 19.9)], felt, squash=(1.0, 0.98), sides=32)
    f.m.lathe(h.moved(-1.0, 0, 0), [(7.75, 5.6), (7.95, 5.9), (7.8, 8.8), (7.5, 9.0)], cloth(band_color), squash=(1.0, 0.98), sides=32)


def hard_hat(f, color, lamp=None):
    h = f.rig.head
    shell = Mat(color, alternate(color), rough=0.28, spec=0.7)
    fr = h.moved(-0.9, 0, 0)
    f.m.lathe(fr, [(8.35, 4.4), (8.5, 5.4), (8.2, 8.0), (7.0, 10.6), (4.6, 12.4), (2.0, 13.1), (0.1, 13.3)], shell, squash=(1.05, 1.0), sides=34)
    c = f.clay(0.4)
    c.ring(h.at(-0.9, 0, 4.6), 8.0 * h.s, 0.8 * h.s, None, axis=h.u, op=ADD) if False else None
    for y in (-2.6, 0, 2.6):
        pts = [h.at(-0.9 + 8.3 * math.cos(a) * math.sqrt(max(0.05, 1 - (y / 9) ** 2)), y, 4.8 + 8.6 * math.sin(a)) for a in np.linspace(0.35, 2.8, 9)]
        f.m.tube(pts, 0.75 * h.s, shell, sides=8, samples=3)
    f.visor(shell, at=5.0, long=3.4, wide=74, drop=0.5)
    f.brim(shell, 4.7, 7.6, 9.5, squash=0.96, thick=0.8)
    if lamp is not None:
        p = h.at(8.2, 0, 8.4)
        c = f.clay(0.36)
        c.drum(p - h.f * 1.4 * h.s, p + h.f * 1.2 * h.s, 2.3 * h.s, 2.5 * h.s, metal(0x8C93AB), round=0.3)
        f.m.clay(c)
        f.m.ball(p + h.f * 1.0 * h.s, np.array([0.8, 1.9, 1.9]) * h.s, glowing(lamp, 3), h, sides=14)


def kato(f, held):
    f.shell(5.6, 23.2, cloth(0xFF7A14), out=1.15, start=17, stop=343, rows=14, cols=44, thickness=0.9)
    tape = Mat(0xF8FFB0, 0xF8FFB0, rough=0.3, glow=0.35)
    f.shell(9.2, 11.2, tape, out=1.7, start=17, stop=343, rows=3, cols=44, thickness=0.4)
    for side in (-1, 1):
        ups = [(11, 32), (16, 33), (21, 42), (23.2, 90), (21, 142), (16, 150), (11, 150)]
        f.m.ribbon([f.rig.trunk(u, a * side, 1.75) for u, a in ups], 1.8, [f.rig.trunk_frame(u, a * side).f for u, a in ups], tape, 0.35)
    f.belt(0x6E4427, 0xD4D0E4, at=4.4, out=1.3, tall=2.2)
    for angle, col in ((62, 0x8A5A30), (100, 0x7A4C26), (-70, 0x8A5A30)):
        fr = pouch(f, col, 1.6, angle, out=2.6)
        if angle != 100:
            f.m.tube([fr.at(0.2, 0.6, 2.4), fr.at(0.4, 0.8, 6.0)], 0.6, metal(0xB8BED2) if angle > 0 else fixed(0xE8483F), sides=8)
    knee_pads(f, 0x4A4458)
    f.beard(0x281A16, full=0.95)
    hard_hat(f, 0xFF9A14, lamp=0xFFF6C0)


def nova(f, held):
    f.skirt(0x2C36B0, 30, front_gap=70, flare=1.05, lining=0x7A4CE0, folds=0.6, trim=0xF2C14E)
    jacket(f, 0x2C36B0, low=5.0, gap=36, collar=False)
    f.standing_collar(0x4A56DC, tall=4.4, out=1.3, gap=26)
    f.belt(0xF2C14E, at=5.0, out=1.9, tall=1.4)
    f.buttons(0xF2C14E, (9.0, 12.6, 16.2), angle=14, out=1.5, both=True)
    star = glowing(0xFFF2B0, 2.6)
    for up, a in ((8.5, 60), (12.0, 96), (15.5, 52), (18.5, 100), (9.5, 130), (14.0, 160), (18.0, -48), (11.5, -60)):
        fr = f.rig.trunk_frame(up, a, 1.9)
        f.m.ball(fr.o, (0.3, 0.62, 0.62), star, fr, sides=6)
    r = f.rig
    for x, y, z in ((-4.5, -9.4, -7), (-8, -8.4, -14), (-2.0, -10.6, -18), (-10.5, -7.4, -23), (-6.0, -10.2, -26)):
        f.m.ball(r.hip + vec(x + f.trail[0] * 0.3 * -z / 26, y * r.b * 1.08, z * r.tall * 0.95), 0.62, star, sides=6)
    f.spectacles(0xF2C14E)
    h = r.head
    c = f.clay(0.36)
    f.lock(c, [h.at(-0.5, 1.6, 9.6), h.at(4.6, 4.6, 7.6), h.at(5.6, 6.4, 2.6), h.at(4.0, 6.8, -5.4)], [1.1, 1.4, 1.2, 0.2], fixed(0xF4F0FF, rough=0.45, spec=0.5))
    f.m.clay(c)
    # A telescope across the back.
    brass, tube = metal(0xE0A03C), leather(0x5A2A3E)
    a, b = r.trunk(2, 200, 3.4) + vec(-2, 0, -2), r.trunk(24, 170, 3.6) + r.up * 9 + vec(1.5, 0, 0)
    c = f.clay(0.42)
    c.drum(a, mix(a, b, 0.5), 2.0, 2.0, tube, round=0.3)
    c.drum(mix(a, b, 0.46), mix(a, b, 0.94), 2.6, 2.6, tube, round=0.3)
    for t, big in ((0.0, 2.3), (0.46, 2.9), (0.9, 3.0)):
        c.drum(mix(a, b, t), mix(a, b, t + 0.07), big, big, brass, round=0.2)
    f.m.clay(c)


def wen(f, held):
    f.apron(0x5FB04A, length=24, high=14.5, wide=98, strap=False)
    r = f.rig
    rows = []
    for t in np.linspace(0, 1, 8):
        up = 23.0 - 9.5 * t
        rows.append([r.trunk(up + 1.6 * abs(math.cos(math.radians(a))) * t * (-1 if abs(a - 180) < 90 else 0.6), a, 1.3 + 2.6 * t) + r.chest.r * (3.4 * math.sin(math.radians(a)) * math.sin(math.pi * min(1, t + 0.25)))
                     for a in np.linspace(24, 336, 40)])
    g = np.array(rows)
    f.m.sheet(g, 0.8, cloth(0xA8C24A), out=g - r.trunk(16, 0) - 0, inner=cloth(0x6E8A2E))
    f.m.sheet(g[-2:] + 0.02, 1.4, cloth(0xF2E27A), out=(g - r.trunk(16, 0))[-2:])
    p = r.trunk_frame(18.6, 6, 2.6)
    f.m.ball(p.o, (0.9, 1.5, 1.5), metal(0xF2C14E), p, sides=12)
    f.spectacles(0xB07A2E)
    h = r.head
    pin = metal(0xF2C14E)
    f.m.tube([h.at(-12.0, -3.4, 12.6), h.at(-1.2, 3.4, 7.8)], 0.5 * h.s, pin, sides=7)
    c = f.clay(0.34)
    at = h.at(-2.2, 5.6, 9.0)
    fl = Frame(at, unit(h.r + h.f * 0.5 + h.u * 0.3), h.f, h.u, h.s)
    for i in range(6):
        a = i * math.pi / 3
        c.ball(at + (h.f * math.cos(a) + h.u * math.sin(a)) * 1.9 * h.s, 1.35 * h.s, fixed(0xFF4A5E), k=0.1)
    c.ball(at + fl.f * 0.9 * h.s, 1.2 * h.s, fixed(0xFFD84A), k=0)
    f.m.clay(c)
    if held:
        g_ = f.grip(True)
        floor = vec(g_.o[0] + 6, g_.o[1] - 1.5, 0.4)
        d = unit(g_.o - floor)
        wood = fixed(0x9A5A2C, rough=0.4, spec=0.6)
        top = g_.o + d * 3.4
        if np.linalg.norm(g_.o - floor) < 40:
            f.m.tube([floor, mix(floor, g_.o, 0.5) + vec(0.8, 0, 0), top, top + vec(-2.0, 0, 2.2), top + vec(-5.0, 0, 1.2)], [0.95, 1.0, 1.1, 1.3, 1.4], wood, sides=9)


def dex(f, held):
    f.stripe(0xFF2E9C, 13.0, 15.4, out=0.6)
    f.belt(0x4A3222, 0xE8E6F4, at=4.4, out=1.0, tall=2.0)
    stud = metal(0xE8E6F4)
    for a in range(20, 341, 20):
        fr = f.rig.trunk_frame(4.4, a, 1.2)
        f.m.ball(fr.o, (0.5, 0.55, 0.55), stud, fr, sides=7)
    r = f.rig
    # Headphones resting round the neck.
    band_, cup = fixed(0x2A2436, rough=0.35), Mat(0xFF2E9C, alternate(0xFF2E9C), rough=0.35, spec=0.6)
    n = r.neck + r.up * 1.2
    pts = [n + r.chest.f * (5.6 * math.cos(a)) * r.hs + r.chest.r * (6.4 * math.sin(a)) * r.hs - r.up * (1.2 * math.cos(a)) for a in np.radians(np.linspace(65, 295, 14))]
    f.m.tube(pts, 0.95 * r.hs, band_, sides=9, samples=3)
    for side in (-1, 1):
        at = n + r.chest.f * 4.6 * r.hs + r.chest.r * 5.4 * side * r.hs - r.up * 1.4
        ax = unit(r.chest.f * 0.8 + r.chest.r * side * 0.5)
        c = f.clay(0.4)
        c.drum(at - ax * 1.2, at + ax * 1.4, 2.7 * r.hs, 2.4 * r.hs, cup, round=0.6)
        c.drum(at - ax * 2.2, at - ax * 0.8, 2.4 * r.hs, 2.4 * r.hs, band_, round=0.6)
        f.m.clay(c)
    # Ink on the near arm, holes in the knees.
    s, e = r.shoulderB, r.elbowB
    for t in (0.42, 0.56, 0.70):
        c = f.clay(0.4)
        c.drum(mix(s, e, t), mix(s, e, t + 0.05), 3.85 * r.b ** 0.8, 3.75 * r.b ** 0.8, fixed(0x31456E), round=0.1)
        f.m.clay(c)
    knee_pads_skin(f)
    ear = r.head
    for y in (-1, 1):
        f.m.ball(ear.at(-0.6, 7.9 * y, -2.6), 0.6 * ear.s, metal(0xF2C14E), sides=8)
    if held:
        wood = fixed(0xF0CE90, rough=0.5)
        for near in (True, False):
            g = f.grip(near)
            d = unit(g.r * (1 if g.r[2] > 0 else -1) * 0.7 + vec(0.55, 0, 0.55))
            f.m.tube([g.o - d * 4, g.o + d * 14], [0.85, 0.6], wood, sides=8)
            f.m.ball(g.o + d * 14.6, 0.95, wood, sides=8)


def knee_pads_skin(f):
    r = f.rig
    for hip, knee, ankle in ((r.hipF, r.kneeF, r.ankleF), (r.hipB, r.kneeB, r.ankleB)):
        bend_ = unit(hip - knee) + unit(ankle - knee)
        front = unit(bend_) * -1 if np.linalg.norm(bend_) > 0.15 else vec(1, 0, 0)
        front = unit(front + vec(0, -0.5, 0))
        fr = Frame(knee + front * 2.4 * r.b, front, unit(np.cross(front, unit(hip - ankle))), unit(hip - ankle))
        c = f.clay(0.4)
        c.ball(fr.o, np.array([1.9, 2.7, 1.5]) * r.b, f.skin, frame=fr)
        f.m.clay(c)
        for z in (-1.7, 1.7):
            f.m.tube([fr.at(1.2, -2.6, z), fr.at(1.8, 0, z * 0.9), fr.at(1.2, 2.6, z)], 0.4, fixed(0xDDE8FF), sides=6)


def ysolde(f, held):
    r = f.rig
    f.shell(4.0, 23.6, f.top, out=0.8, rows=14)
    f.skirt(0xF6F4FF, 8.5, front_gap=0, flare=0.45, folds=0.25, lining=0xB8B0D8, trim=0xF2C14E)
    f.standing_collar(0xF6F4FF, tall=4.2, out=1.0, gap=8)
    f.belt(0x2A2334, 0xF2C14E, at=4.6, out=1.4)
    # Slanted fastening and a sash.
    ups = [(5.5, 40), (12, 34), (18, 24), (22.6, 10)]
    f.m.ribbon([r.trunk(u, a, 1.2) for u, a in ups], 0.8, [r.trunk_frame(u, a).f for u, a in ups], cloth(0xD02E48, alt=0x2A6AE0), 0.5)
    ups = [(22.8, -78), (19, -46), (13, 0), (8, 44), (5.0, 76)]
    f.m.ribbon([r.trunk(u, a, 1.35) for u, a in ups], 3.0, [r.trunk_frame(u, a).f for u, a in ups], cloth(0x2E2844, alt=0xC9364F), 0.6)
    ups = [(22.8, -78), (19, -120), (13, -175), (8, -230), (5.0, -284)]
    f.m.ribbon([r.trunk(u, a, 1.35) for u, a in ups], 3.0, [r.trunk_frame(u, a).f for u, a in ups], cloth(0x2E2844, alt=0xC9364F), 0.6)
    crest = r.trunk_frame(17.4, 40, 1.4)
    f.m.ball(crest.o, (0.6, 1.7, 1.9), metal(0xF2C14E), crest, sides=12)
    epaulettes(f, 0xF2C14E, big=0.62)
    if held:
        g = f.grip(False)
        d = unit(g.f * 0.8 + vec(0.62, 0, 0.16))
        steel, gold = metal(0xE8EEFF, rough=0.15), metal(0xF2C14E)
        f.pole([g.o - d * 3, g.o + d * 2.4], 0.9, leather(0x5A1E2C))
        fr = Frame(g.o + d * 2.6, unit(np.cross(d, vec(0, 1, 0))), vec(0, -1, 0), d)
        f.m.lathe(fr, [(0.4, 1.2), (2.4, 0.9), (3.8, -0.2), (4.2, -1.8), (3.8, -1.6), (2.2, 0.3), (0.4, 0.6)], gold, sides=18)
        f.m.tube([g.o + d * 3, g.o + d * 38], [0.72, 0.4], steel, sides=7)
        f.m.ball(g.o + d * 38.4, 0.75, fixed(0xE8483F), sides=8)


def odile(f, held):
    r = f.rig
    f.shell(4.6, 23.6, f.top, out=1.0, rows=12)
    f.skirt(0x1E3C80, 26, front_gap=46, flare=0.9, lining=0xC9364F, folds=0.8, trim=0xF2C14E)
    f.shell(6.0, 23.0, cloth(0x2A4FA8), out=1.35, start=-34, stop=34, rows=8, cols=12)
    f.buttons(0xFFD24E, (8.0, 12.2, 16.4), angle=24, out=1.8, both=True, size=0.95)
    f.collar(0x2A4FA8, wide=1.15)
    f.belt(0x221826, 0xFFD24E, at=5.0, out=1.9, tall=2.0)
    epaulettes(f, 0xFFD24E, big=1.0)
    f.peaked_cap(0xFFFFFF, 0x1E3C80, 0xFFD24E, flat=True)
    for near in (True, False):
        cuff(f, near, 0x2A4FA8, 0.52, 0.78, big=3.9)
    if held:
        g = f.grip(False)
        d = unit(g.f + vec(0.2, 0, 0.35))
        anchor(f, g.o + d * 7.5, d, 1.0)


def anchor(f, at, d, size):
    iron = metal(0x8A94B8, rough=0.35)
    side = unit(np.cross(d, vec(0, 1, 0)))
    c = f.clay(0.42)
    s = size
    c.cone(at - d * 9 * s, at + d * 7 * s, 1.25 * s, 1.35 * s, iron)
    c.cone(at - d * 4.6 * s - side * 4.4 * s, at - d * 4.6 * s + side * 4.4 * s, 1.0 * s, 1.0 * s, iron, k=0.4)
    c.ring(at - d * 10.6 * s, 1.9 * s, 0.7 * s, iron, axis=vec(0, 1, 0), k=0.2)
    pts = curve([at + side * -8.2 * s - d * 0.2 * s, at + side * -5.6 * s + d * 5.4 * s, at + d * 7.6 * s, at + side * 5.6 * s + d * 5.4 * s, at + side * 8.2 * s - d * 0.2 * s], 4)
    for a, b in zip(pts[:-1], pts[1:]):
        c.cone(a, b, 1.25 * s, 1.25 * s, iron)
    for e in (-1, 1):
        tip = at + side * 8.4 * e * s - d * 1.0 * s
        c.cone(tip + d * 2.4 * s, tip - d * 2.4 * s, 2.1 * s, 0.3 * s, iron, k=0.3)
    f.m.clay(c)


def pim(f, held):
    r = f.rig
    f.shell(4.4, 23.0, cloth(0xFF7A2E), out=1.1, start=26, stop=334, rows=14, cols=40, thickness=0.9)
    for up, a in ((8.0, 60), (8.0, -60)):
        p = r.trunk_frame(up, a, 1.8)
        f.m.box(p.o, (0.6, 2.4, 2.2), cloth(0xE05E14), p, round=0.4)
    f.belt(0x8A5228, 0xF2C14E, at=4.2, out=1.0)
    h = r.head
    red = cloth(0xE8304A)
    ring = [h.at(-1.0 + 8.1 * math.cos(a), 7.7 * math.sin(a), 4.6 + 0.5 * math.cos(a)) for a in np.linspace(0, 2 * np.pi, 33)]
    nrm = [h.to(math.cos(a), math.sin(a), 0.12) for a in np.linspace(0, 2 * np.pi, 33)]
    f.m.ribbon(ring, 2.5 * h.s, nrm, red, 0.8, samples=2)
    knot = h.at(-8.8, 0.6, 4.2)
    f.m.ball(knot, 1.5 * h.s, red, sides=10)
    t = f.trail
    f.m.ribbon([knot, knot + vec(-4, -1, -1) + t * 0.4, knot + vec(-7.5, -0.4, -4.5) + t * 1.2], [1.4, 2.4, 2.2], [vec(0, -1, 0.3), vec(-0.2, -1, 0.2), vec(0.2, -1, 0.3)], red, 0.6)
    f.m.ribbon([knot, knot + vec(-2.6, 0.6, -3) + t * 0.4, knot + vec(-4.4, 0.8, -8.0) + t * 1.0], [1.4, 2.2, 1.8], [vec(0.2, -1, 0.1), vec(-0.2, -1, 0.2), vec(0.2, -1, 0.1)], red, 0.6)
    # Socks.
    leg_band(f, 0xFFFFFF, 0.66, 0.90, 3.1)
    leg_band(f, 0xE8304A, 0.70, 0.75, 3.25)
    kite(f, r.trunk(17, 186, 5.2) + t * 0.35, 1.0)


def kite(f, p, s):
    r = f.rig
    n = unit(vec(0.25, -1, 0.12))
    up = unit(vec(-0.32, 0, 1))
    side = unit(np.cross(up, n))
    up = np.cross(n, side)
    at = lambda x, y, z=0: p + side * x * s + up * y * s + n * z * s
    top, right, bottom, left, mid = at(0, 15), at(10, 4), at(0, -15), at(-10, 4), at(0, 4, 1.8)
    red, gold = cloth(0xF03A4A), cloth(0xFFCB2E)
    for tri, mat in (((top, right, mid), red), ((top, mid, left), gold), ((left, mid, bottom), red), ((mid, right, bottom), gold)):
        a, b, c = tri
        grid = np.array([[mix(mix(a, b, u), c, v) for u in np.linspace(0, 1, 5)] for v in np.linspace(0, 0.995, 5)])
        f.m.sheet(grid, 0.5, mat, out=np.tile(n, (5, 5, 1)))
    wood = fixed(0x8A5A34)
    f.m.tube([top, mid, bottom], 0.55, wood, sides=7)
    f.m.tube([left, mid, right], 0.55, wood, sides=7)
    t = f.trail
    tail = [bottom, bottom + vec(-3.5, 0, -4) + t * 0.6, bottom + vec(-3.0, 0, -9) + t * 1.4, bottom + vec(-7.0, 0, -13.5) + t * 2.2]
    f.m.tube(tail, 0.3, f.white, sides=6)
    path = curve(tail, 6)
    for i, m in ((6, gold), (11, red), (16, gold)):
        for e in (-1, 1):
            f.m.ball(path[min(i, len(path) - 1)] + side * 1.3 * e, (1.4, 0.5, 0.9), m, sides=8)


def ash(f, held):
    r = f.rig
    coat = 0xE0A838
    f.shell(4.6, 23.6, f.top, out=1.2, rows=12)
    f.skirt(coat, 15, front_gap=16, flare=0.55, folds=0.35, lining=0x7A5614)
    shine = Mat(0xF6FF7A, 0xF6FF7A, rough=0.3, glow=0.4)
    grey = fixed(0xE8EEF8, rough=0.25)
    f.shell(11.0, 13.4, shine, out=1.6, rows=3, cols=44)
    f.shell(11.8, 12.6, grey, out=1.85, rows=3, cols=44)
    for near in (True, False):
        cuff(f, near, 0, 0.44, 0.58, big=3.75, mat=shine)
    leg_band(f, 0xF6FF7A, 0.24, 0.36, 4.35)
    f.belt(0x2A2334, 0xE8E6F4, at=4.8, out=1.9, tall=2.0)
    f.collar(0x7A3A1E, wide=1.0)
    f.beard(0x221614, full=0.82)
    for side in (-1, 1):
        ups = [(5, 40), (14, 34), (21, 38), (23.4, 90), (20, 146), (12, 158)]
        f.m.ribbon([r.trunk(u, a * side, 1.95) for u, a in ups], 1.7, [r.trunk_frame(u, a * side).f for u, a in ups], leather(0x2A2334, alt=0x2A2334), 0.6)
    # Helmet with a long back brim, a crest and a front plate.
    h = r.head
    shell = Mat(0xF03028, alternate(0xF03028), rough=0.25, spec=0.7)
    fr = h.moved(-0.9, 0, 0)
    f.m.lathe(fr, [(8.3, 4.2), (8.5, 5.2), (8.3, 8.4), (7.0, 11.4), (4.4, 13.4), (0.1, 14.3)], shell, squash=(1.05, 1.0), sides=34)
    rows = []
    for t in np.linspace(0, 1, 5):
        rows.append([h.at(-1.0 + (8.0 + t * mix(8.6, 4.2, (math.cos(a) + 1) / 2)) * math.cos(a), (8.0 + 2.4 * t) * math.sin(a),
                          4.9 - t * mix(4.8, 0.4, (math.cos(a) + 1) / 2)) for a in np.linspace(0, 2 * np.pi, 41)])
    g = np.array(rows)
    f.m.sheet(g, 0.8 * h.s, shell, out=np.tile(h.u, (*g.shape[:2], 1)))
    crest = [h.at(-1.0 + 9.2 * math.cos(a), 0, 4.4 + 10.6 * math.sin(a)) for a in np.linspace(0.5, 2.9, 12)]
    f.m.tube(crest, 1.15 * h.s, metal(0xF2C14E), sides=8, samples=2, flat=1.0)
    plate = h.moved(8.2, 0, 8.6).pitched(-0.3)
    c = f.clay(0.36)
    c.ball(plate.o, np.array([0.9, 2.9, 3.6]) * h.s, metal(0xF2C14E), frame=plate)
    f.m.clay(c)
    f.m.ball(plate.at(0.8, 0, 0.3), np.array([0.5, 1.4, 1.7]) * h.s, fixed(0xF03028), plate, sides=10)
    tank = metal(0xD8DEEC, rough=0.3)
    c = f.clay(0.45)
    base = r.trunk(6, 180, 3.8)
    c.cone(base, r.trunk(19, 180, 3.8), 3.5, 3.5, Mat(0xF2C414, alternate(0xF2C414), rough=0.3, spec=0.6))
    f.m.clay(c)
    c = f.clay(0.4)
    top = r.trunk(19, 180, 3.8) + r.up * 3.2
    c.drum(top, top + r.up * 2.0, 1.5, 1.5, tank, round=0.3)
    f.m.clay(c)
    if held:
        g = f.grip(False)
        d = unit(g.f + vec(0.1, 0, 0.1))
        brass = metal(0xF2B83C)
        c = f.clay(0.4)
        c.drum(g.o - d * 3.5, g.o + d * 5.0, 1.7, 1.7, brass, round=0.3)
        c.drum(g.o + d * 4.6, g.o + d * 9.6, 2.0, 2.9, brass, round=0.4)
        c.drum(g.o + d * 8.8, g.o + d * 12, 2.1, 2.1, None, round=0.1, op=CUT)
        f.m.clay(c)
        start = g.o - d * 3.2
        f.m.tube([start, start - d * 5 + vec(0, -2, -5), r.trunk(3, 60, 4.5), r.trunk(4, 130, 4.0)], 1.35, fixed(0xC8B48C, rough=0.8), sides=9)


def silas(f, held):
    r = f.rig
    f.skirt(0x44608C, 30, front_gap=56, flare=0.75, lining=0x8A2430, folds=0.45)
    jacket(f, 0x44608C, low=5.0, gap=44, collar=False)
    f.shell(6.4, 23.0, cloth(0x2A3048, alt=0x2A3048), out=0.9, start=-30, stop=30, rows=8, cols=12)
    f.shell(15.5, 23.4, fixed(0xFFFFFF), out=1.05, start=-17, stop=17, rows=6, cols=8)
    f.lapels(0x5C7CB0, low=11, wide=32)
    f.collar(0x5C7CB0, wide=0.85)
    f.m.ribbon([r.trunk(22.4, 0, 1.5), r.trunk(18.4, 0, 1.7), r.trunk(14.4, 0, 1.6)], [1.4, 2.3, 1.0], [r.trunk_frame(u, 0).f for u in (22, 18, 14)], fixed(0xE02A3C), 0.6)
    f.buttons(0xF2C14E, (8.0, 11.0), angle=0, out=1.2, size=0.6)
    # A watch chain, because time is money.
    f.m.tube([r.trunk(8.4, 6, 1.4), r.trunk(6.6, 24, 1.5), r.trunk(8.0, 42, 1.9)], 0.36, metal(0xF2C14E), sides=7)
    h = r.head
    felt = cloth(0x2A2438, alt=0x2A2438, rough=0.55)
    f.m.lathe(h.moved(-1.0, 0, 0).pitched(0.05), [(7.9, 4.6), (8.0, 6.0), (7.8, 9.2), (6.4, 12.0), (3.6, 13.6), (0.1, 14.1)], felt, squash=(1.05, 0.98), sides=32)
    f.brim(felt, 5.2, 7.4, 11.4, curl=2.4, droop=0.2, squash=0.92)
    f.m.lathe(h.moved(-1.0, 0, 0).pitched(0.05), [(8.0, 5.4), (8.35, 5.6), (8.3, 7.4), (8.0, 7.6)], fixed(0xE02A3C), squash=(1.05, 0.98), sides=32)
    c = f.clay(0.32)
    dark = fixed(0x3C3252)
    f.lock(c, [h.at(5.2, 0, -6.6), h.at(6.4, 0, -9.2), h.at(6.8, 0, -12.6)], [1.7, 1.2, 0.2], dark)
    for y in (-1, 1):
        f.lock(c, [h.at(6.9, 0.2 * y, -3.2), h.at(6.4, 2.6 * y, -3.6), h.at(6.2, 5.4 * y, -2.2)], [0.6, 0.6, 0.15], dark)
    f.m.clay(c)
    if held:
        g = f.grip(True)
        fr = Frame(g.o + g.f * 1.0, unit(vec(0.35, -0.92, 0.12)), unit(vec(-0.92, -0.35, 0)), vec(0.1, 0, 1))
        fr = Frame(fr.o, fr.f, unit(np.cross(fr.u, fr.f)), unit(np.cross(fr.f, unit(np.cross(fr.u, fr.f)))))
        c = f.clay(0.42)
        c.box(fr.at(1.6, 0, 1.5), (1.7, 4.6, 6.2), fixed(0xC42434, rough=0.4), fr, round=0.5)
        f.m.clay(c)
        f.m.box(fr.at(1.6, 0.45, 1.5), (1.2, 4.55, 6.35), fixed(0xFFF3D8), fr, round=0.2)
        f.m.box(fr.at(3.35, 0, 2.0), (0.15, 2.4, 1.0), metal(0xF2C14E), fr, round=0.1)


def lumen(f, held):
    r = f.rig
    f.shell(4.6, 23.4, f.top, out=0.8, rows=12)
    f.skirt(0x0E7884, 32, front_gap=0, flare=0.95, folds=1.2, lining=0x083C48, trim=0xF2C14E)
    f.belt(0x3A2468, 0xFFC65C, at=5.0, out=1.7, tall=2.2)
    glow = glowing(0xFFD25A, 3)
    for up in (9.0, 13.0, 17.0):
        fr = r.trunk_frame(up, 0, 1.0)
        c = f.clay(0.34)
        c.box(fr.o, (0.5, 1.15, 1.15), glow, fr.rolled(math.pi / 4), round=0.2)
        f.m.clay(c)
    h = r.head
    q = lambda *v: np.array(v) * h.s
    outer, inner = cloth(0x12909C), fixed(0x0A1826)
    # A deep hood with a point that trails.
    c = f.clay(0.42)
    c.ball(h.at(-1.6, 0, 2.2), q(9.8, 9.3, 10.4), outer, frame=h)
    c.cone(h.at(-4.0, 0, 9.0), h.at(-13.0, 0, 8.4) + f.trail * 0.5, 4.8 * h.s, 0.7 * h.s, outer, k=3.0)
    c.cone(h.at(-1.0, 0, -5.0), h.at(-1.6, 0, -10.5), 7.6 * h.s, 9.4 * h.s, outer, k=3.0)
    c.ball(h.at(8.6, 0, -0.4), q(8.6, 6.2, 8.2), None, k=1.2, op=CUT, frame=h)
    f.m.clay(c)
    f.m.ball(h.at(0.6, 0, 0.0), q(6.4, 7.0, 8.0), inner, h)
    c = f.clay(0.36)
    rim = [h.at(2.4 - 0.05 * (6.4 * math.sin(a)) ** 2 * 0.35 + 1.6 * math.cos(a), 6.5 * math.sin(a), 0.4 + 9.0 * math.cos(a)) for a in np.linspace(-2.3, 2.3, 20)]
    f.m.tube(rim, 0.75 * h.s, metal(0xF2C14E), sides=8, samples=2)
    mood = f.pose["face"]
    for y in (-1, 1):
        tall = {"neutral": 1.7, "fierce": 1.25, "hurt": 0.5, "happy": 0.6, "closed": 0.35}[mood]
        eye = h.moved(6.1, 2.6 * y, 0.4).rolled(0.3 * y if mood == "fierce" else (-0.3 * y if mood == "hurt" else 0))
        f.m.ball(eye.o, q(0.8, 1.5, tall), glow, eye, sides=14)
    if held:
        g = f.grip(True)
        wood, iron = fixed(0x7A5232, rough=0.6), metal(0x4A4660)
        d = unit(vec(-0.30, -0.06, 0.95))
        top = g.o + d * 34
        f.m.tube([g.o - d * 17, top], [1.05, 0.95], wood, sides=9)
        hook = [top, top + vec(-1.0, 0, 3.0), top + vec(-5.0, 0, 3.6), top + vec(-7.4, 0, 1.0)]
        f.m.tube(hook, 0.75, iron, sides=8)
        lantern(f, top + vec(-7.4, -0.2, -6.2), iron, glow)


def lantern(f, p, iron, glow, s=1.0):
    fr = Frame(p, vec(1, 0, 0), vec(0, -1, 0), vec(0, 0, 1), s)
    f.m.lathe(fr, [(3.4, -4.8), (3.8, -4.2), (3.4, -3.6), (0.2, -3.5)], iron, sides=14)
    f.m.lathe(fr, [(0.4, 6.6), (1.0, 5.8), (3.9, 3.9), (4.0, 3.2), (0.2, 3.1)], iron, sides=14)
    f.m.ball(p, (2.6 * s, 2.6 * s, 3.5 * s), glow, sides=14)
    for a in np.linspace(0, 2 * np.pi, 6, endpoint=False):
        f.m.tube([fr.at(3.3 * math.cos(a), 3.3 * math.sin(a), -4), fr.at(3.4 * math.cos(a), 3.4 * math.sin(a), 3.6)], 0.4 * s, iron, sides=6)
    f.m.tube([fr.at(0, 0, 6.2), fr.at(0, 0, 7.6)], 0.5 * s, iron, sides=6)


def warden(f, held):
    r = f.rig
    gold = metal(0xFFC93A)
    f.cape(0x4A2C92, 0x1E1040, 39, wide=1.35)
    f.shell(4.6, 23.4, f.top, out=1.0, rows=12)
    f.skirt(0x3A2080, 33, front_gap=0, flare=0.9, folds=1.1, lining=0x1E1040, trim=0xFFC93A)
    # A long panel down the front.
    ups = np.linspace(22, 6, 6)
    f.shell(5.0, 22.5, cloth(0x6A42C8), out=1.4, start=-22, stop=22, rows=8, cols=10)
    f.belt(0xFFC93A, at=5.2, out=2.0, tall=2.4)
    clock_face(f.m, r.trunk(15.4, 0, 1.9), r.trunk_frame(15.4, 0).f, r.up, 5.4, gold, glow=0.5, detail=0.35)
    for s, side in ((r.shoulderF, -1), (r.shoulderB, 1)):
        fr = Frame(s + r.up * 2.0, r.chest.f, r.chest.r, r.up)
        for i, (big, up) in enumerate(((7.0, 0.0), (5.9, 2.0), (4.4, 3.6))):
            c = f.clay(0.45)
            c.ball(fr.at(0, 1.4 * side, up - 0.6), (big, big * 1.04, big * 0.72), gold if i % 2 == 0 else Mat(0x6A42C8, alternate(0x6A42C8), rough=0.4), frame=fr.rolled(-0.35 * side))
            c.box(fr.at(0, 0, up - 8.2), (12, 12, 8), None, fr.rolled(-0.35 * side), round=0.1, op=CUT)
            f.m.clay(c)
        f.m.tube([fr.at(0, 5.0 * side, 4.0), fr.at(-1.0, 9.6 * side, 9.0)], [1.7, 0.2], gold, sides=9)
    # A white mask, clock hands on its brow, and a crown of iron hands.
    h = r.head
    q = lambda *v: np.array(v) * h.s
    mask = fixed(0xFCF8FF, rough=0.25, spec=0.7)
    c = f.clay(0.34)
    c.ball(h.at(1.6, 0, -0.6), q(6.6, 6.7, 8.6), mask, frame=h)
    c.cone(h.at(6.4, 0, 1.6), h.at(8.4, 0, -2.2), 0.7 * h.s, 1.1 * h.s, mask, k=1.2)
    for y in (-1, 1):
        fr = h.moved(7.6, 2.9 * y, 0.5).rolled(0.36 * y)
        c.ball(fr.o, q(2.6, 2.1, 1.5), None, k=0.3, op=CUT, frame=fr)
    c.box(h.at(-7.6, 0, 0), q(8, 12, 12), None, h, round=0.1, op=CUT)
    f.m.clay(c)
    mood = f.pose["face"]
    glow = glowing(0xFFD25A, 3.5) if mood != "closed" else fixed(0x5A4A2A)
    f.m.ball(h.at(1.2, 0, -0.2), q(5.6, 6.0, 6.6), fixed(0x1A1030), h)
    for y in (-1, 1):
        fr = h.moved(6.5, 2.9 * y, 0.5).rolled(0.36 * y)
        f.m.ball(fr.o, q(0.8, 1.5, 0.45 if mood in ("hurt", "closed") else 1.0), glow, fr, sides=12)
        f.m.tube([h.at(7.5, 3.1 * y, -1.8), h.at(7.0, 3.4 * y, -5.4)], [0.5 * h.s, 0.12 * h.s], fixed(0x6A42C8), sides=7)
    f.m.tube([h.at(6.9, -1.6, -5.6), h.at(7.5, 0, -5.2), h.at(6.9, 1.6, -5.6)], 0.34 * h.s, fixed(0x3A2080), sides=7)
    # The hands of the clock on its brow: midnight, almost.
    f.m.tube([h.at(8.0, 0, 1.4), h.at(6.6, 0, 6.4)], [0.55 * h.s, 0.2 * h.s], gold, sides=7)
    f.m.tube([h.at(8.0, 0, 1.4), h.at(6.9, -1.9, 4.6)], [0.5 * h.s, 0.2 * h.s], gold, sides=7)
    f.m.lathe(h.moved(-0.9, 0, 0), [(8.0, 4.6), (8.5, 5.0), (8.5, 7.6), (8.0, 8.0)], gold, squash=(1.03, 0.98), sides=32)
    for i, a in enumerate(np.radians([0, 38, 76, 114, 152, 190, 228, 266, 304, 342])):
        base = h.at(-0.9 + 8.4 * math.cos(a), 8.0 * math.sin(a), 7.4)
        long = 9.6 if i in (0,) else (7.4 if i % 2 else 5.4)
        tip = base + (h.u * long + (h.f * math.cos(a) + h.r * math.sin(a)) * 1.4) * h.s
        f.m.tube([base, mix(base, tip, 0.5), tip], [0.7 * h.s, 1.0 * h.s, 0.15 * h.s], gold, sides=8)


def bolt_body(f):
    """The robot is built from plates rather than muscle."""
    r, l = f.rig, f.look
    b = r.b
    steel = Mat(0xA8B8DC, alternate(0xA8B8DC), rough=0.32, metal=0.55, spec=0.6)
    dark_ = Mat(0x3E4668, 0x3E4668, rough=0.4, metal=0.4)
    orange = Mat(0xFF7A14, alternate(0xFF7A14), rough=0.3, spec=0.6)
    light = glowing(0x62E6FF, 3)
    # Pelvis and joints.
    c = f.clay(0.5)
    c.box(r.pelvis.at(0, 0, 0.6), (4.6, 5.8, 3.2), dark_, r.pelvis, round=1.4)
    c.cone(r.pelvis.at(0, 0, 2), r.chest.at(0, 0, -5), 3.6, 3.8, dark_, k=0.5)
    f.m.clay(c)
    for t in (0.25, 0.6):
        p = mix(r.pelvis.at(0, 0, 3), r.chest.at(0, 0, -5), t)
        c = f.clay(0.45)
        c.ring(p, 4.0, 1.0, dark_, axis=r.up)
        f.m.clay(c)
    ch = r.chest.moved(0, 0, 2.0)
    c = f.clay(0.5)
    c.box(ch.at(0, 0, 0), (6.6, 9.4 * l.shoulders ** 0.5, 6.4), steel, ch, round=3.0)
    c.box(ch.at(0, 0, 5.4), (5.4, 10.6 * l.shoulders ** 0.5, 2.6), steel, ch, round=2.2, k=1.2)
    f.m.clay(c)
    c = f.clay(0.42)
    c.box(ch.at(5.6, 0, 0.8), (1.9, 6.0, 4.0), orange, ch, round=1.2)
    f.m.clay(c)
    c = f.clay(0.36)
    c.drum(ch.at(7.0, 0, 1.4), ch.at(8.1, 0, 1.4), 2.7, 2.5, dark_, round=0.3)
    f.m.clay(c)
    f.m.ball(ch.at(7.9, 0, 1.4), (0.8, 1.9, 1.9), light, ch, sides=16)
    for y in (-4.6, 4.6):
        for z in (-1.6, 3.6):
            f.m.ball(ch.at(7.3, y, z), 0.55, metal(0xE8ECFA), sides=8)
    for z in (-3.6, -4.9):
        f.m.box(ch.at(6.2, 0, z), (0.5, 3.6, 0.35), dark_, ch, round=0.15)
    # Backpack for parcels.
    c = f.clay(0.5)
    c.box(ch.at(-8.4, 0, 0.4), (3.4, 6.6, 6.2), fixed(0xC08A52, rough=0.85), ch, round=0.7)
    f.m.clay(c)
    f.m.box(ch.at(-8.4, 0, 0.4), (3.55, 1.2, 6.35), fixed(0xEBD9A8), ch, round=0.2)
    # Limbs: thin rods in thick shells.
    size = l.hands * l.height
    for near, s, e, h_ in ((False, r.shoulderF, r.elbowF, r.handF), (True, r.shoulderB, r.elbowB, r.handB)):
        side = 1 if near else -1
        c = f.clay(0.45)
        c.ball(s + r.chest.r * side * 1.8 + r.up * 0.4, (5.7, 5.5, 5.6), orange, frame=r.chest)
        c.drum(s + r.chest.r * side * 5.6 + r.up * 0.4, s + r.chest.r * side * 8.0 + r.up * 0.4, 2.2, 2.0, steel, round=0.4)
        f.m.clay(c)
        c = f.clay(0.45)
        c.cone(s, e, 2.4, 2.4, dark_)
        c.ball(e, 3.3, dark_, k=0.3)
        c.cone(e, h_, 2.3, 2.3, dark_, k=0.3)
        f.m.clay(c)
        c = f.clay(0.45)
        c.drum(mix(e, h_, 0.26), mix(e, h_, 0.92), 3.6, 4.7, steel, round=1.0)
        f.m.clay(c)
        c = f.clay(0.42)
        c.drum(mix(e, h_, 0.74), mix(e, h_, 0.86), 4.75, 4.95, orange, round=0.4)
        f.m.clay(c)
        f.fist(near, open=f.pose["openB"] if near else f.pose["openF"], mat=steel)
    for near, hip, knee, ankle, fr in ((False, r.hipF, r.kneeF, r.ankleF, r.footF), (True, r.hipB, r.kneeB, r.ankleB, r.footB)):
        c = f.clay(0.45)
        c.cone(hip, knee, 2.7, 2.6, dark_)
        c.ball(knee, 3.7, dark_, k=0.3)
        c.cone(knee, ankle, 2.5, 2.5, dark_, k=0.3)
        f.m.clay(c)
        c = f.clay(0.45)
        c.drum(mix(hip, knee, 0.12), mix(hip, knee, 0.74), 4.9, 4.2, steel, round=1.2)
        c.drum(mix(knee, ankle, 0.22), mix(knee, ankle, 0.92), 4.0, 5.2, steel, round=1.2)
        f.m.clay(c)
        front = unit(fr.f - unit(ankle - knee) * np.dot(fr.f, unit(ankle - knee)))
        kn = Frame(knee + front * 2.0, front, unit(np.cross(front, unit(hip - ankle))), unit(hip - ankle))
        c = f.clay(0.42)
        c.ball(kn.o, (2.6, 3.4, 3.6), orange, frame=kn)
        f.m.clay(c)
        s_ = fr.s
        c = f.clay(0.45)
        c.box(fr.at(2.0, 0, -1.6), np.array([6.4, 3.4, 1.9]) * s_, steel, fr, round=1.5 * s_)
        c.ball(fr.at(-0.6, 0, 0.0), np.array([3.4, 3.1, 2.7]) * s_, steel, k=1.0, frame=fr)
        c.box(fr.at(2, 0, -9.3), np.array([12, 8, 6.0]) * s_, None, fr, round=0.1, op=CUT)
        f.m.clay(c)
        f.m.box(fr.at(6.4, 0, -1.3), np.array([2.4, 3.0, 1.3]) * s_, orange, fr, round=0.8 * s_)
        f.m.box(fr.at(2.2, 0, -3.1), np.array([6.6, 3.3, 0.6]) * s_, dark_, fr, round=0.4 * s_)
    # Head: a dome with a dark visor and two lamps for eyes.
    h = r.head
    q = lambda *v: np.array(v) * h.s
    c = f.clay(0.42)
    c.drum(r.neck - r.up * 1.5, h.at(0, 0, -6), 2.8, 2.8, dark_, round=0.3)
    c.ring(h.at(-0.6, 0, -6.6), 3.4 * h.s, 1.0 * h.s, dark_, axis=h.u, k=0.2)
    f.m.clay(c)
    c = f.clay(0.4)
    c.box(h.at(-0.4, 0, 0.6), q(7.6, 8.0, 7.2), steel, h, round=5.2 * h.s)
    c.ball(h.at(-0.8, 0, 3.6), q(7.8, 8.0, 6.4), steel, k=1.0, frame=h)
    c.box(h.at(8.4, 0, 0.8), q(3.2, 6.6, 3.5), None, h, round=1.8 * h.s, op=CUT)
    f.m.clay(c)
    visor = Mat(0x101830, 0x101830, rough=0.12, spec=1.0)
    c = f.clay(0.4)
    c.box(h.at(2.6, 0, 0.8), q(4.2, 6.7, 3.6), visor, h, round=2.0 * h.s)
    f.m.clay(c)
    mood = f.pose["face"]
    tall = {"neutral": 2.0, "fierce": 1.4, "hurt": 0.5, "happy": 1.0, "closed": 0.35}[mood]
    for y in (-1, 1):
        eye = h.moved(6.4, 2.9 * y, 0.8).rolled(0.38 * y if mood == "fierce" else (-0.4 * y if mood == "hurt" else 0))
        f.m.ball(eye.o, q(0.7, 1.5, tall), light, eye, sides=14)
        c = f.clay(0.4)
        c.drum(h.at(-0.6, 7.2 * y, 0.6), h.at(-0.6, 9.4 * y, 0.6), 3.0 * h.s, 2.6 * h.s, orange, round=0.5)
        f.m.clay(c)
    if mood == "happy":
        f.m.tube([h.at(6.7, -1.4, -1.2), h.at(7.0, 0, -1.8), h.at(6.7, 1.4, -1.2)], 0.35 * h.s, light, sides=7)
    f.m.box(h.at(6.4, 0, -4.8), q(1.6, 3.4, 0.45), dark_, h, round=0.2)
    top = h.at(-3.0, 0, 9.6)
    tip = h.at(-5.0, 0, 16.0) + f.trail * 0.35
    f.m.tube([top, mix(top, tip, 0.6) + h.f * 0.4, tip], 0.55 * h.s, dark_, sides=8)
    f.m.ball(tip, 1.75 * h.s, glowing(0xFF9A3C, 1.6), sides=14)


CAST = {
    "juno": (juno, Look(height=76 / 78, bulk=1.06, shoulders=1.06, slim=True, head=1.16, hands=1.26, feet=1.2, skin=0xF2B58A, eyes=0x2A5CAC,
                        hair="bob", hair_color=0x2F78DC, lips=0xC04A48, top=0xFFF0D2, sleeve_color=0xFF6A1F, leg_color=0x2F5FD0,
                        shoes=0xF8F8FF, sole=0xE02A42, gloves=0xF8F8FF, accent=0xFF7A45)),
    "bram": (bram, Look(height=82 / 78, bulk=1.36, shoulders=1.34, belly=0.95, head=1.10, hands=1.30, feet=1.22, skin=0xA06838, eyes=0x3A2418,
                        hair="under", hair_color=0x231817, top=0xFFFBF0, whites=0x9A3450, sleeves="rolled", leg_color=0xB0562E, shoes=0x6E4422, accent=0xF2D7A0)),
    "sable": (sable, Look(height=1.0, bulk=1.02, shoulders=1.04, slim=True, head=1.14, hands=1.22, feet=1.16, skin=0xF8D0B8, eyes=0x7A3AC0,
                          hair="bun", hair_color=0xE8E6FA, lips=0xA83A6A, top=0xF6E8FF, sleeve_color=0x8748C8, leg_color=0x3E3470,
                          shoes=0x7A4628, boots=True, gloves=0xD07A34, accent=0xC08CFF)),
    "rook": (rook, Look(height=84 / 78, bulk=1.2, shoulders=1.26, head=1.10, hands=1.26, feet=1.2, skin=0xE6AC86, eyes=0x32507A,
                        hair="under", hair_color=0x9A96A8, top=0x2A56C8, leg_color=0x243E90, shoes=0x2A2038, boots=True, gloves=0xF4F2FC, accent=0x6C9CFF)),
    "mika": (mika, Look(height=70 / 78, bulk=1.02, shoulders=1.02, slim=True, head=1.22, hands=1.26, feet=1.34, skin=0xF8C8A0, eyes=0x1E7A64, eye_size=1.08,
                        hair=None, hair_color=0x2C2258, top=0x16D4A0, legs="baggy", leg_color=0x6A4AD0, shoes=0xF8384A, sole=0xFFFFFF, accent=0x58E0BC)),
    "ines": (ines, Look(height=74 / 78, bulk=1.02, shoulders=1.02, slim=True, head=1.16, hands=1.24, feet=1.16, skin=0xF6BE98, eyes=0x2A7A3A,
                        hair="curls", hair_color=0xF05A22, lips=0xC04A48, top=0x10A8B0, sleeve_color=0xFAFAFF, whites=0x35A08E, leg_color=0x4A3A92, shoes=0x4A2E6A,
                        gloves=0x55D648, accent=0x8CE07A)),
    "tobias": (tobias, Look(height=82 / 78, bulk=1.24, shoulders=1.18, belly=0.35, head=1.10, hands=1.28, feet=1.24, skin=0xE8A880, eyes=0x2E6A9A,
                            hair="under", hair_color=0xF0EEF8, top=0xFFC414, leg_color=0x244A92, shoes=0x1F9A54, boots=True, accent=0xF5CE4C)),
    "vesper": (vesper, Look(height=80 / 78, bulk=0.98, shoulders=1.02, slim=True, head=1.12, hands=1.18, feet=1.14, skin=0xFCDCCC, eyes=0xB02AA0,
                            hair="long", hat=5.4, hair_color=0x4A2C8C, lips=0xD02A7A, top=0x5626A0, leg_color=0x34246A, shoes=0x24183C, gloves=0xFFFFFF, accent=0xE05BF6)),
    "kato": (kato, Look(height=80 / 78, bulk=1.16, shoulders=1.18, head=1.10, hands=1.28, feet=1.2, skin=0xB87846, eyes=0x3A2418,
                        hair="under", hair_color=0x281A16, top=0x2878DC, sleeves="rolled", leg_color=0xC2903E, shoes=0x7A4A26, boots=True,
                        gloves=0x5A566E, accent=0xFF9F2E)),
    "nova": (nova, Look(height=76 / 78, bulk=1.0, shoulders=1.02, slim=True, head=1.15, hands=1.18, feet=1.14, skin=0xC88A60, eyes=0x4A3AC0,
                        hair="long", hair_color=0x2A1E54, lips=0xA84050, top=0xE8E4FF, sleeve_color=0x2C36B0, leg_color=0x281E62, shoes=0x7A3880, boots=True, accent=0x8D9BFF)),
    "wen": (wen, Look(height=66 / 78, bulk=1.12, shoulders=1.02, slim=True, head=1.26, hands=1.26, feet=1.22, reach=1.04, skin=0xF4C49A, eyes=0x4A3A2A,
                      hair="bun", hair_color=0xE4E0F0, lips=0xB84A4A, top=0xE84A72, leg_color=0x42528A, shoes=0x8A3A3E, accent=0x8FE27A)),
    "dex": (dex, Look(height=1.0, bulk=1.08, shoulders=1.14, head=1.12, hands=1.26, feet=1.2, skin=0xD89668, eyes=0x3A6A2A,
                      hair="mohawk", hair_color=0xFF2E9C, top=0x2E2844, sleeves="bare", leg_color=0x2E62C0, shoes=0x2E2234, boots=True, gloves=0xFF2E9C, accent=0xFF57B0)),
    "ysolde": (ysolde, Look(height=80 / 78, bulk=1.0, shoulders=1.04, slim=True, head=1.12, hands=1.2, feet=1.14, skin=0xFAD2B0, eyes=0x2A6AB0,
                            hair="braid", hair_color=0xFFCB3A, lips=0xC04A58, top=0xF6F4FF, whites=0x3E3A8A, leg_color=0xE4E0F6, shoes=0x35243E, boots=True, gloves=0xD02E48, accent=0xE8E2FF)),
    "bolt": (None, Look(height=1.0, bulk=1.16, shoulders=1.24, head=1.14, hands=1.42, feet=1.24, skin=0xA8B8DC, hair=None, top=0x8496C4, leg_color=0x546096, accent=0x62E6FF)),
    "odile": (odile, Look(height=84 / 78, bulk=1.1, shoulders=1.16, slim=True, head=1.10, hands=1.26, feet=1.18, skin=0xB06A3C, eyes=0x3A2418,
                          hair="braid", hat=4.8, hair_color=0x3A2430, lips=0x9A3040, top=0x1E3C80, leg_color=0x2E2E50, shoes=0x2A1E30, boots=True, gloves=0xF8F6FF, accent=0x4FC0E0)),
    "pim": (pim, Look(height=70 / 78, bulk=1.0, shoulders=1.0, slim=True, head=1.26, hands=1.26, feet=1.26, skin=0xF0AE7E, eyes=0x2A6A3A, eye_size=1.1,
                      hair="spikes", hair_color=0x8E4A24, top=0xFFF2D0, sleeves="short", legs="shorts", leg_color=0x1FA85C, shoes=0xB0602E, sole=0xFFF2D0, accent=0xFF8C5A)),
    "ash": (ash, Look(height=84 / 78, bulk=1.24, shoulders=1.24, head=1.08, hands=1.32, feet=1.24, skin=0xC4824E, eyes=0x3A2418,
                      hair="under", hair_color=0x221614, top=0xE0A838, leg_color=0x3E3452, shoes=0x2A2030, boots=True, gloves=0x9A4426, accent=0xFF5A36)),
    "silas": (silas, Look(height=88 / 78, bulk=0.94, shoulders=1.04, head=1.02, hands=1.16, feet=1.12, reach=1.08, skin=0xF2D0C2, eyes=0x8A2430, eye_size=0.9,
                          hair="under", hair_color=0x4A3E66, top=0xFFFFFF, sleeve_color=0x44608C, leg_color=0x394C74, shoes=0x2A2038, accent=0xE04850)),
    "lumen": (lumen, Look(height=82 / 78, bulk=1.04, shoulders=1.04, head=1.08, hands=1.22, feet=1.16, skin=0x2C2046, hair=None, top=0x0E7884, leg_color=0x0E4658,
                          shoes=0x2A1E3E, boots=True, gloves=0x6A4490, accent=0xFFC65C)),
    "warden": (warden, Look(height=90 / 78, bulk=1.18, shoulders=1.36, head=1.0, hands=1.28, feet=1.18, skin=0xE2DCEE, hair="back", hair_color=0xD8D2EE,
                            top=0x4A2C92, leg_color=0x35226E, shoes=0x2E1E5A, boots=True, gloves=0x6A46B0, accent=0xFFC93A)),
}
ORDER = list(CAST)


def build(who, pose, detail=1.0):
    """A finished figure, ready to become a Blender object."""
    dress, look = CAST[who]
    dressing["whites"] = look.whites
    f = Figure(look, pose, detail)
    held = pose.get("held", True)
    if pose.get("gear"):
        # The usual tool makes room for the big one.
        import gear
        gear.hold(who, f)
        held = held and who not in gear.TOOLS
    if who == "bolt":
        bolt_body(f)
        return f
    if who in ("lumen", "warden"):
        # Their faces are hidden.
        f.hips(); f.torso(); f.leg(False); f.leg(True); f.neck(); f.arm(False); f.arm(True)
        if who == "warden":
            f.skull(); f.hairstyle()
    else:
        f.base()
    dress(f, held)
    return f
