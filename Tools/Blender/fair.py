"""3. Moonrise Fair: a big wheel, a carousel and ten thousand bulbs under a summer moon."""
from places import *

GOLD, PINK, AQUA, LEMON, VIOLET = 0xFFC83A, 0xFF4F9E, 0x3FE0E8, 0xFFF07A, 0x9A5CFF


def lit(color, strength=2.4):
    return Mat(color, glow=strength, rough=0.5)


def striped(n_, r, top, mats, fr, m, lift=0.0, wave=0.0, ring=2, curve_=1.5):
    """A round roof of coloured panels, with a scalloped edge hanging from it."""
    for i in range(n_):
        t0, t1 = 2 * PI * i / n_, 2 * PI * (i + 1) / n_
        g = np.array([[fr.at(math.cos(mix(t0, t1, u)) * r * v, math.sin(mix(t0, t1, u)) * r * v, lift + top * (1 - v ** curve_)) for u in np.linspace(0, 1, 4)] for v in np.linspace(0.03, 1, 7)])
        m.sheet(g, 0.6, mats[i % len(mats)], out=np.tile(fr.u, (7, 4, 1)))
        a = (t0 + t1) / 2
        g = np.array([[fr.at(math.cos(mix(t0, t1, u)) * r * 1.01, math.sin(mix(t0, t1, u)) * r * 1.01, lift - v * top * 0.17 * (0.55 + 0.45 * math.sin(PI * u))) for u in np.linspace(0, 1, 6)] for v in (0, 1)])
        m.sheet(g, 0.6, mats[(i + 1) % len(mats)], out=np.tile(vec(math.cos(a), -math.sin(a), 0), (2, 6, 1)))


def wheel(c, r, step, steps, cabins=12):
    """The big wheel, turned by one cabin over `steps` drawings."""
    m = Model()
    c = np.asarray(c, float)
    steel, white = Mat(0x7A6AD8, rough=0.5, metal=0.3), Mat(0xEDE6FF, rough=0.5)
    turn_ = 2 * PI / cabins * step / steps
    p = lambda a, k, y=0.0: c + vec(math.sin(a) * r * k, y, math.cos(a) * r * k)
    for y in (-r * 0.07, r * 0.07):
        for k, thick in ((1.0, 0.020), (0.80, 0.013)):
            m.tube([p(a, k, y) for a in np.linspace(0, 2 * PI, 61)], r * thick, white if k == 1 else steel, sides=6, samples=1)
        for i in range(cabins):
            a = turn_ + 2 * PI * i / cabins
            m.tube([c + vec(0, y, 0), p(a, 1.0, y)], r * 0.011, white, sides=5)
            m.tube([p(a, 0.80, y), p(a + PI / cabins, 1.0, y)], r * 0.008, steel, sides=5)
            m.tube([p(a, 0.80, y), p(a - PI / cabins, 1.0, y)], r * 0.008, steel, sides=5)
    colors = [PINK, LEMON, AQUA]
    for i in range(cabins * 3):
        a = turn_ + 2 * PI * i / (cabins * 3)
        m.ball(p(a, 1.0, -r * 0.10), r * 0.030, lit(colors[(i + step) % 3], 3.0), sides=8)
    for i in range(cabins):
        a = turn_ + 2 * PI * i / cabins
        for k in (0.24, 0.42, 0.60):
            m.ball(p(a, k, -r * 0.10), r * 0.020, lit(colors[(i + step // 2) % 3], 2.6), sides=7)
    cab = [0xFF5A6E, 0xFFC83A, 0x3FC8E8, 0x7CDC5A]
    for i in range(cabins):
        a = turn_ + 2 * PI * i / cabins
        q = p(a, 1.0) - vec(0, r * 0.02, r * 0.115)
        shell = Mat(cab[i % 4], rough=0.5)
        fr = world(q, r / 100)
        m.lathe(fr, [(0.5, -9), (6.5, -8), (8.6, -3), (8.6, 0)], shell, sides=14)
        m.lathe(fr, [(7.6, 0), (7.6, 6)], lit(0xFFE9A8, 1.5), sides=14)
        m.lathe(fr, [(9.6, 6), (8.0, 8.4), (3.0, 11), (0.2, 12)], shell, sides=14)
    m.ball(c + vec(0, -r * 0.10, 0), r * 0.085, lit(GOLD, 1.8), sides=14)
    return m


def horse(m, at, s, color, saddle, face):
    """A carousel horse; `face` is +1 when it runs to the right."""
    at = np.asarray(at, float)
    body_, mane, gold = Mat(color, rough=0.35, spec=0.6), Mat(saddle, rough=0.6), metal(GOLD)
    p = lambda x, y, z: at + vec(x * face, y, z) * s
    m.tube([p(0, 0, -16), p(0, 0, 40)], 0.9 * s, gold, sides=8)
    c = Clay(0.7 * s)
    c.ball(p(0, 0, 0), (9.5 * s, 4.4 * s, 5.2 * s), body_)
    c.cone(p(6, 0, 2), p(11, 0, 11), 4.0 * s, 2.7 * s, body_, k=1.5 * s)
    c.cone(p(10.5, 0, 11.5), p(16, 0, 8.4), 2.9 * s, 1.8 * s, body_, k=0.8 * s)
    for x0, x1, x2, y in ((6.5, 12, 9.5, 2.6), (6.5, 9.5, 14, -2.6), (-7, -11, -14, 2.6), (-7, -9.5, -8.5, -2.6)):
        c.cone(p(x0, y, -2), p(x1, y, -8), 2.3 * s, 1.5 * s, body_, k=0.8 * s)
        c.cone(p(x1, y, -8), p(x2, y, -13.5), 1.5 * s, 1.3 * s, body_, k=0.4 * s)
    m.clay(c)
    for i in range(6):
        m.ball(p(5.2 + i * 1.0, 0, 6.5 + i * 1.9), (2.0 * s, 1.5 * s, 2.0 * s), mane, sides=8)
    m.tube([p(-9, 0, 2), p(-14, 0, 1), p(-16, 0, -6)], [1.9 * s, 1.7 * s, 0.4 * s], mane, sides=8)
    m.ball(p(-0.5, 0, 4.2), (4.6 * s, 4.7 * s, 1.8 * s), mane, sides=12)
    m.ball(p(13.3, -2.0, 10.4), 0.6 * s, Mat(0x1A1020), sides=6)


def carousel(at, r, step, steps, horses=8):
    m = Model()
    at = np.asarray(at, float)
    red, cream, gold = Mat(0xF0384E, rough=0.7), Mat(0xFFF3D8, rough=0.7), metal(GOLD)
    fr = world(at)
    m.lathe(fr, [(r * 1.04, 0), (r * 1.04, r * 0.10), (r * 0.98, r * 0.12), (0.1, r * 0.12)], Mat(0x5A2EA8, rough=0.6), sides=40)
    m.lathe(fr, [(r * 1.06, r * 0.10), (r * 1.06, r * 0.125), (r * 0.98, r * 0.13)], gold, sides=40)
    m.lathe(fr, [(r * 0.26, r * 0.12), (r * 0.26, r * 0.98)], lit(0xFFDC8A, 0.85), sides=14)
    for i in range(14):
        a = 2 * PI * (i + step / steps * 14 / horses) / 14
        m.tube([fr.at(r * 0.268 * math.cos(a), r * 0.268 * math.sin(a), r * 0.12), fr.at(r * 0.268 * math.cos(a), r * 0.268 * math.sin(a), r * 0.98)], r * 0.012, Mat(0xC8386A), sides=5)
    turn_ = 2 * PI / horses * step / steps
    coats = [0xFFFFFF, 0xFFD8E8, 0xC8E8FF, 0xFFF0C0]
    saddles = [0xF0384E, 0x2E8CE0, 0xFF8A2E, 0x9A5CFF]
    for i in range(horses):
        a = -turn_ - 2 * PI * i / horses + 0.2
        q = fr.at(r * 0.76 * math.cos(a), r * 0.76 * math.sin(a), r * (0.46 + 0.07 * math.sin(2 * (a + turn_) + 2 * PI * step / steps)))
        near_ = math.sin(a) > 0
        horse(m, q, r / 74, coats[i % 4], saddles[i % 4], 1 if near_ else -1)
    striped(16, r * 1.16, r * 0.46, [red, cream], fr, m, lift=r * 1.0)
    m.lathe(world(at + vec(0, 0, r * 1.45)), [(r * 0.05, 0), (r * 0.09, r * 0.05), (r * 0.03, r * 0.10), (r * 0.02, r * 0.2), (0.1, r * 0.22)], gold, sides=12)
    colors = [LEMON, PINK, AQUA]
    for i in range(30):
        a = 2 * PI * (i + 0.5) / 30
        m.ball(fr.at(r * 1.17 * math.cos(a), r * 1.17 * math.sin(a), r * 1.005), r * 0.030, lit(colors[(i + step) % 3], 2.8), sides=8)
    return m


def firework(at, r, step, color, other):
    """A burst that opens, hangs and falls apart. Step 0 is the darkness before it."""
    m = Model()
    at = np.asarray(at, float)
    if step == 0:
        m.ball(at, r * 0.001, Mat(color), sides=6)
        return m
    t = step / 9
    grow = 1 - (1 - t) ** 2.6
    for ring_, (n_, k, c) in enumerate(((14, 1.0, color), (10, 0.62, other), (6, 0.28, 0xFFFFFF))):
        for i in range(n_):
            a = 2 * PI * (i + 0.5 * ring_) / n_
            d = vec(math.cos(a), 0, math.sin(a)) * r * k * grow - vec(0, 0, r * 0.32 * t * t)
            back = vec(math.cos(a), 0, math.sin(a)) * r * k * max(0, grow - 0.34 * (1 - t * 0.6)) - vec(0, 0, r * 0.22 * t * t)
            size = r * 0.040 * (1.15 - t * 0.75)
            if t < 0.72:
                m.tube([at + back, at + d], [size * 0.25, size * 0.9], lit(c, 2.4), sides=6)
            if t < 0.9 or i % 2 == 0:
                m.ball(at + d, size * 1.2, lit(c, 3.4), sides=7)
    return m


def booth(m, x0, x1, y, colors, sign, prizes, seed=1):
    """A stall with a striped awning, a counter and a wall of prizes."""
    a, b = Mat(colors[0], rough=0.8), Mat(colors[1], rough=0.8)
    wood, dark = Mat(0x7A3E9A, rough=0.8), Mat(0x2A1650, rough=0.9)
    block(m, x0, x1, y - 4, y + 30, 0, 70, dark)
    block(m, x0 + 3, x1 - 3, y - 6, y - 3, 24, 68, Mat(0x5A2E9E, glow=0.35))
    n = max(4, int((x1 - x0) / 11))
    for i in range(n):
        u0, u1 = mix(x0 - 3, x1 + 3, i / n), mix(x0 - 3, x1 + 3, (i + 1) / n)
        mat = a if i % 2 else b
        poly(m, [vec(u0, y - 4, 82), vec(u1, y - 4, 82), vec(u1, y - 40, 66), vec(u0, y - 40, 66)], mat, vec(0, -0.5, 1))
        g = np.array([[vec(mix(u0, u1, u), y - 40, 66 - v * (6 + 3.5 * math.sin(PI * u))) for u in np.linspace(0, 1, 6)] for v in (0, 1)])
        m.sheet(g, 0.5, mat, out=np.tile(vec(0, -1, 0), (2, 6, 1)))
        block(m, u0, u1, y - 30, y - 28, 2, 24, mat)
    block(m, x0 - 2, x1 + 2, y - 33, y - 8, 24, 27.5, Mat(0xFFE9B0, rough=0.6))
    for x in (x0, x1):
        m.tube([vec(x, y - 36, 0), vec(x, y - 36, 67)], 1.7, Mat(0xFFFFFF, rough=0.6), sides=8)
    rng = np.random.default_rng(seed)
    for row, z in enumerate((34, 47, 60)):
        block(m, x0 + 5, x1 - 5, y - 9, y - 5, z - 5.5, z - 4.4, wood)
        for x in np.arange(x0 + 11, x1 - 8, 12):
            prizes(m, vec(x + rng.uniform(-1, 1), y - 11, z), rng)
    if sign:
        block(m, (x0 + x1) / 2 - 30, (x0 + x1) / 2 + 30, y - 12, y - 8, 84, 104, Mat(sign, rough=0.6))
        for i in range(24):
            t = i / 24 * 4
            q = [(-30 + 60 * t, 84), (30, 84 + 20 * (t - 1)), (30 - 60 * (t - 2), 104), (-30, 104 - 20 * (t - 3))][int(t)]
            m.ball(vec((x0 + x1) / 2 + q[0], y - 13, q[1]), 1.7, lit(LEMON if i % 2 else 0xFFFFFF, 2.6), sides=8)


def plush(m, at, rng):
    c = Mat((0xFF8AB8, 0xFFD23A, 0x7CDCF0, 0xB48CFF, 0x8CE07A, 0xFFFFFF)[rng.integers(6)], rough=0.95)
    m.ball(at, (3.7, 3.0, 3.6), c, sides=11)
    m.ball(at + vec(0, -0.4, 4.6), 3.0, c, sides=11)
    for s in (-1, 1):
        m.ball(at + vec(s * 2.2, -0.4, 7.2), 1.25, c, sides=8)
        m.ball(at + vec(s * 1.1, -3.1, 5.0), 0.5, Mat(0x1A1020), sides=6)


def fair():
    lens = Lens(far=520, high=104)
    st = Stage("fair", lens, weather="clear")
    sky = bands([(0, 0x100A3C), (60, 0x1E1460), (110, 0x3A2288), (148, 0x6A3AA8), (170, 0xA050B0), (320, 0xA050B0)])
    stars(sky, 260, 4, bottom=150)
    halo(sky, 178, 104, 120, 0xFFF0C0, 0.55, 2.2)
    disc(sky, 178, 104, 25, 0xFFF4D0)
    for dx, dy, r, c in ((-8, -6, 5.5, 0xF0DCA8), (7, 3, 7, 0xF2E0B0), (-4, 11, 4, 0xEED8A0), (11, -10, 3.4, 0xF0DCA8), (-14, 5, 3, 0xEED8A0)):
        disc(sky, 178 + dx, 104 + dy, r, c)
    st.sky = sky
    st.tint = (0xE8D0FF, 0.10)

    def light():
        sc = bpy_scene(60)
        ambient(sc, 0x8A78E8, 0xA04A98, 0.80)
        sun((-0.45, -0.65, 0.80), 0xFFDCB0, 2.4, 0.06)
        sun((0.7, 0.3, 0.5), 0xFF7AC8, 1.3, 0.1)
        return sc
    st.lighting = light
    rng = np.random.default_rng(6)

    # The town asleep on its hills, with the clock tower lit up.
    y = 3000
    k = 1 / lens.depth(y)
    far = st.layer("far", y, haze=(0x7A48B8, 0.34), depth=0.09)
    X, Z = lambda c: (c - 320) * k, lambda r: (168 - r) * k + 104
    ridge(far, y + 500, [(X(c), Z(r)) for c, r in ((-60, 150), (40, 138), (150, 152), (270, 142), (400, 156), (520, 140), (640, 150), (720, 142))], Mat(0x3A2A86, rough=1.0), base=-40, thick=900)
    glowing_, wall = lit(0xFFD070, 1.6), [Mat(c, rough=0.95) for c in (0x4A3A9E, 0x3E308E, 0x5A46AE)]
    for i in range(60):
        c = -10 + i * 11 + rng.uniform(-3, 3)
        if abs(c - 268) < 9:
            continue
        w, h = rng.uniform(6, 10) * k, rng.uniform(9, 24) * k
        x0 = X(c)
        block(far, x0 - w / 2, x0 + w / 2, y, y + w, 20, 60 + h, wall[i % 3])
        roof(far, x0 - w / 2, x0 + w / 2, y, y + w, 60 + h, rng.uniform(3, 7) * k, Mat((0x7A3A9A, 0x4A2E8E)[i % 2], rough=0.95), over=0.5 * k, rows=2, thick=0.4 * k, along="y", gable=wall[i % 3])
        for q in range(4):
            if rng.random() < 0.62:
                xx, zz = x0 + (q % 2 - 0.5) * w * 0.46, 60 + h - (3.2 + 4.4 * (q // 2)) * k
                block(far, xx - 0.75 * k, xx + 0.75 * k, y - 3, y, zz, zz + 1.7 * k, glowing_)
    great_clock(far, X(268), y - 80, 60, 0.46 * k, Mat(0x6A54C0), Mat(0x8A70D8), Mat(0x4A2E8E), lit(0xFFE9A8, 1.8), Mat(0x3A2050))

    for i, (col, row, r, c, o) in enumerate(((92, 92, 30, PINK, LEMON), (330, 80, 34, AQUA, 0xFFFFFF), (585, 96, 30, LEMON, 0xFF7A3A), (236, 112, 20, 0x8CFF8A, AQUA))):
        yy = 6000
        p = lens.place(col, row, yy)
        frames = [firework(p, r / lens.depth(yy), step, c, o) for step in range(10)]
        st.actor(f"rocket{i}", yy, frames + [frames[0]] * 8, pace=6, phase=i * 5, depth=0.05)

    # Fairground floor, then the painted dance floor.
    def yard(n):
        f = n.noise(n.pos("xy", 1 / 70), 1.0, 5, 0.6)
        c = n.ramp(f, [(0.32, 0x4A2A86), (0.52, 0x5E3698), (0.72, 0x7A48AE)])
        light_ = n.noise(n.pos("xy", 1 / 210, 0.3), 1.0, 2, 0.5)
        n.base(n.mix(c, 0xFFA85A, n.ramp(light_, [(0.50, 0.0), (0.74, 0.45)])))

    def dance(n):
        g = n.node("NewGeometry")
        s = n.node("SeparateXYZ")
        n.link(g.outputs["Position"], s.inputs[0])
        x, y_ = s.outputs["X"], s.outputs["Y"]
        c = n.checker(n.pos("xy", 1 / 42, 0, (0.5, 0.03), 1.0), 0x7A44D8, 0x5A2CB4, 1.0)
        grain = n.noise(n.pos("xy", 1 / 20, 0, (0, 0), 5.0), 1.0, 4, 0.6)
        c = n.mix(c, 0x3E1C90, n.ramp(grain, [(0.30, 0.40), (0.46, 0.0)]))
        r_ = n.math("SQRT", n.math("ADD", n.math("MULTIPLY", x, x), n.math("MULTIPLY", y_, y_)))
        a = n.math("ARCTAN2", y_, x)
        t = n.math("DIVIDE", n.math("PINGPONG", n.math("ADD", a, PI / 2), PI / 5), PI / 5)
        star_ = n.math("LESS_THAN", r_, n.math("ADD", 25, n.math("MULTIPLY", 31, n.math("POWER", n.math("SUBTRACT", 1.0, t), 1.5))))
        inner = n.math("LESS_THAN", r_, n.math("ADD", 17, n.math("MULTIPLY", 26, n.math("POWER", n.math("SUBTRACT", 1.0, t), 1.5))))
        ring_ = n.math("MULTIPLY", n.math("GREATER_THAN", r_, 60), n.math("LESS_THAN", r_, 66))
        c = n.mix(c, 0xFF5AA8, ring_)
        c = n.mix(c, 0xFFC83A, star_)
        c = n.mix(c, 0xFFF07A, inner)
        grid = n.brick(n.pos("xy", 1.0, 0, (21, 1.2)), 0xFFFFFF, 0xFFFFFF, 0x000000, wide=42, tall=42, gap=0.6, offset=0.0)[1]
        n.base(n.mix(c, 0x2E1470, n.math("MULTIPLY", grid, 0.8)))
    st.floor([(-62, 128, 0, Paint(dance, 0x6A38C8, rough=0.22, spec=0.7)), (128, 4200, -5, Paint(yard, 0x5E3698, rough=0.9))], -62, 4200)

    # The big wheel on its legs.
    y = 900
    d = lens.depth(y)
    X = lambda col: (col - 320) / d
    hub = lens.place(468, 118, y)
    r = 62 / d
    back = st.layer("back", y + 20, haze=(0x8A54C0, 0.16))
    legs = Mat(0xEDE6FF, rough=0.5)
    for s in (-1, 1):
        for dy in (-r * 0.16, r * 0.16):
            back.tube([hub + vec(0, dy, 0), vec(hub[0] + s * r * 0.62, y + dy * 2, -8)], r * 0.030, legs, sides=8)
    back.tube([vec(hub[0] - r * 0.40, y, hub[2] - r * 0.76), vec(hub[0] + r * 0.40, y, hub[2] - r * 0.76)], r * 0.020, legs, sides=7)
    # Striped tents behind the stalls.
    for col, rr, tall, cs in ((318, 118, 104, (0xF0384E, 0xFFF3D8)), (596, 92, 88, (0x2E9CE0, 0xFFF3D8)), (62, 104, 92, (0x8A4CE0, 0xFFD87A))):
        fr = world((X(col), y + 130, 58))
        mats = [Mat(c, rough=0.85, glow=0.10) for c in cs]
        n = 18
        for i in range(n):
            t0, t1 = 2 * PI * i / n, 2 * PI * (i + 1) / n
            g = np.array([[fr.at(math.cos(mix(t0, t1, u)) * rr, math.sin(mix(t0, t1, u)) * rr, z_) for u in (0, 0.5, 1)] for z_ in (0, -70)])
            back.sheet(g, 0.6, mats[i % 2], out=np.tile(vec(math.cos((t0 + t1) / 2), -math.sin((t0 + t1) / 2), 0), (2, 3, 1)))
        striped(n, rr * 1.12, tall, mats, fr, back, curve_=0.78)
        back.tube([fr.at(0, 0, tall - 2), fr.at(0, 0, tall + 26)], 1.4, Mat(0xFFFFFF), sides=6)
        g = np.array([[fr.at(u * 26, 0, tall + 25 - v * 13 * (1 - u)) for u in np.linspace(0, 1, 6)] for v in (0, 1)])
        back.sheet(g, 0.6, Mat(GOLD), out=np.tile(vec(0, -1, 0), (2, 6, 1)))
        for i in range(24):
            a = 2 * PI * i / 24
            back.ball(fr.at(rr * 1.13 * math.cos(a), rr * 1.13 * math.sin(a), 0), 3.2, lit(LEMON, 2.4), sides=8)
    st.actor("wheel", y, [wheel(hub, r, step, 8) for step in range(8)], pace=9, haze=(0x8A54C0, 0.08))

    # Carousel and stalls.
    y = 470
    d = lens.depth(y)
    X = lambda col: (col - 320) / d
    st.actor("carousel", y, [carousel((X(196), y, -5), 84, step, 6) for step in range(6)], pace=9, haze=(0x9A5CC8, 0.05))
    y = 330
    mid = st.layer("mid", y, haze=(0x9A5CC8, 0.05))
    d = lens.depth(y)
    X = lambda col: (col - 320) / d
    booth(mid, X(-8), X(78), y, (0xFF5A6E, 0xFFF3D8), 0xF0384E, plush, 3)
    booth(mid, X(498), X(584), y, (0x2EB8D8, 0xFFF3D8), 0x2E7CE0, plush, 7)
    booth(mid, X(606), X(700), y, (0xFFB02E, 0xFFF3D8), 0xFF7A2E, plush, 9)
    # Popcorn cart.
    cx, cy = X(438), y - 20
    red, gold = Mat(0xF0384E, rough=0.45), metal(GOLD)
    block(mid, cx - 17, cx + 17, cy - 11, cy + 11, 10, 32, red)
    block(mid, cx - 15, cx + 15, cy - 10, cy + 10, 32, 54, Mat(0xFFF0B0, glow=1.0))
    for i in range(60):
        mid.ball(vec(cx + rng.uniform(-13, 13), cy - 10.4 + rng.uniform(-0.6, 0.6), 33 + rng.uniform(0, 11)), 1.7, Mat((0xFFF6D0, 0xFFE07A)[i % 2], rough=0.9, glow=0.3), sides=7)
    for x in (-15.5, 15.5):
        block(mid, cx + x - 1.2, cx + x + 1.2, cy - 11, cy - 9, 32, 54, gold)
    roof(mid, cx - 17, cx + 17, cy - 11, cy + 11, 54, 11, red, over=3, rows=3, thick=1.6, gable=red)
    for x in (-11, 11):
        c = Clay(0.6)
        c.ring(vec(cx + x, cy - 13, 9), 8.2, 1.3, gold, axis=vec(0, 1, 0))
        mid.clay(c)
        for a in np.linspace(0, PI, 4, endpoint=False):
            e = vec(math.cos(a), 0, math.sin(a)) * 8
            mid.tube([vec(cx + x, cy - 13, 9) - e, vec(cx + x, cy - 13, 9) + e], 0.7, gold, sides=5)
    # Balloons for sale.
    bx, by = X(112), y - 30
    for i in range(13):
        a, h = i * 2.4, 66 + 13 * math.sin(i * 1.7) + i * 1.4
        q = vec(bx + 15 * math.cos(a) * (0.4 + 0.6 * ((i * 7) % 5) / 4), by + 6 * math.sin(a), h)
        mid.ball(q, (6.2, 6.2, 7.6), Mat((0xFF5A6E, 0xFFC83A, 0x3FC8E8, 0x8CE07A, 0xB48CFF, 0xFF8AD8)[i % 6], rough=0.18, spec=0.9, glow=0.12), sides=14)
        mid.tube([q - vec(0, 0, 7.6), vec(bx, by, 40)], 0.3, Mat(0xFFFFFF), sides=4)
    mid.tube([vec(bx, by, 0), vec(bx, by, 41)], 1.4, Mat(0xFFFFFF, rough=0.6), sides=8)

    yy = 262
    k = 1 / lens.depth(yy)
    spectators(st, [((c - 320) * k, who) for c, who in ((100, 0), (124, 9), (236, 3), (262, 8), (288, 2), (352, 5), (378, 11), (404, 10), (476, 1), (500, 6))], yy, z=-5, haze=(0x9A5CC8, 0.05))

    # Poles with strings of lights over the dance floor.
    y = 146
    near = st.layer("near", y)
    d = lens.depth(y)
    X = lambda col: (col - 320) / d
    white, wire = Mat(0xFFF3E4, rough=0.6), Mat(0x2A1650)
    bright = [lit(c, 2.8) for c in (LEMON, PINK, AQUA, 0xFFFFFF, 0xFF8A3A)]
    poles = [X(c) for c in (-28, 100, 540, 668)]
    for x in poles:
        near.tube([vec(x, y, -5), vec(x, y, 172)], 2.6, white, sides=10)
        for h in np.arange(8, 170, 18):
            near.tube([vec(x, y, h), vec(x, y, h + 8)], 2.75, Mat(0xFF4F9E, rough=0.6), sides=10, ends="flat")
        near.ball(vec(x, y, 176), 4.6, lit(GOLD, 1.6), sides=12)
    for a, b, sag, n in ((poles[0], poles[1], 14, 9), (poles[1], poles[2], 30, 26), (poles[2], poles[3], 14, 9)):
        bulbs(near, (a, y, 170), (b, y, 170), sag, n, bright, wire, size=2.7)
    bulbs(near, (poles[1], y, 150), (poles[0], y, 118), 12, 9, bright, wire, size=2.5)
    bulbs(near, (poles[2], y, 150), (poles[3], y, 118), 12, 9, bright, wire, size=2.5)
    # A low picket rail with lamps either side.
    for a, b in ((-20, 92), (548, 660)):
        fence(near, X(a), X(b), y - 6, 24, Mat(0xFF7AB8, rough=0.7), gap=13, rails=2, thick=2.1)

    # The front of the dance floor: panels, gold trim and a row of footlights.
    front = st.layer("front", -62, wide=760, depth=lens.depth(-62))
    wide = 434
    block(front, -wide, wide, -66, -50, -90, -9, Mat(0x3A1C8A, rough=0.7))
    block(front, -wide, wide, -69, -50, -10, 0.6, Mat(0xFF4F9E, rough=0.45))
    block(front, -wide, wide, -70, -50, -12.4, -10, gold)
    block(front, -wide, wide, -69.6, -50, -0.6, 0.9, gold)
    for i, x in enumerate(np.arange(-wide + 31, wide, 62)):
        c = (0x5A2CC4, 0x2E5AD0)[i % 2]
        block(front, x - 27, x + 27, -68.5, -64, -44, -16, Mat(c, rough=0.6))
        for z0, z1 in ((-45.6, -44), (-16, -14.4)):
            block(front, x - 28.6, x + 28.6, -69, -64, z0, z1, gold)
        for q in (-28.6, 27):
            block(front, x + q, x + q + 1.6, -69, -64, -45, -15, gold)
        pts = [vec(x + math.sin(PI * j / 5) * (10.5 if j % 2 == 0 else 4.4), -69, -30 + math.cos(PI * j / 5) * (10.5 if j % 2 == 0 else 4.4)) for j in range(10)]
        for j in range(10):
            poly(front, [vec(x, -70.4, -30), pts[j], pts[(j + 1) % 10]], Mat(GOLD, rough=0.35, spec=0.7), vec(0, -1, 0.2 if j < 5 else -0.2))
    lamps = []
    for step in range(3):
        m = Model()
        for i, x in enumerate(np.arange(-wide + 5, wide, 13.4)):
            on = (i + step) % 3 == 0
            m.ball(vec(x, -71, -5), 3.0, lit(0xFFFBD0, 3.2) if on else Mat(0xFFB43A, glow=0.7, rough=0.4), sides=10)
        lamps.append(m)
    st.actor("footlights", -64, lamps, pace=10)
    st.light(lens.place(178, 104, 9000), 46, 0xFFF0C0)
    for col, row in ((54, 118), (590, 118)):
        st.light(lens.place(col, row, 300), 30, 0xFFB060)
    return st
