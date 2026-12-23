"""6. The Heart of the Clock: inside the tower, where every hour in town is made."""
from places import *

BRASS, COPPER, STEEL = 0xE8AC40, 0xD8703A, 0x8C96C0


def facing(m, points, normal, mat):
    """A four-cornered face whose corners run the way its normal wants."""
    v = np.array(points, float)
    order = [0, 1, 2, 3] if np.dot(np.cross(v[1] - v[0], v[2] - v[0]), normal) > 0 else [3, 2, 1, 0]
    m.add(v, np.tile(unit(normal), (4, 1)), [order], mat)


def cog(m, c, r, teeth, turn_, mat, dark, thick=None, spokes=6, hub=None, rim=0.74, y0=0.0):
    """A gear facing the viewer, turned by `turn_`."""
    c = np.asarray(c, float) + vec(0, y0, 0)
    thick = thick or r * 0.16
    up = lambda a: vec(math.sin(a), 0, math.cos(a))
    # Teeth and rim in one outline.
    outline = []
    for i in range(teeth):
        a = turn_ + 2 * PI * i / teeth
        p = 2 * PI / teeth
        for da, k in ((-0.50, 0.90), (-0.26, 0.90), (-0.16, 1.03), (0.16, 1.03), (0.26, 0.90)):
            outline.append(c + up(a + da * p) * r * k)
    outline = np.array(outline)
    n = len(outline)
    inner = np.array([c + unit(p - c) * r * rim for p in outline])
    for off, ny in ((-thick / 2, -1), (thick / 2, 1)):
        a, b = outline + vec(0, off, 0), inner + vec(0, off, 0)
        q = np.stack([np.arange(n), np.roll(np.arange(n), -1), np.roll(np.arange(n), -1) + n, np.arange(n) + n], 1)
        # Corners run clockwise as seen by the viewer, so the near face is turned round.
        m.add(np.vstack([a, b]), np.tile(vec(0, ny, 0), (2 * n, 1)), q[:, ::-1] if ny < 0 else q, mat)
    for ring_, sign in ((outline, 1), (inner, -1)):
        for i in range(n):
            j = (i + 1) % n
            nn = unit(np.cross(ring_[j] - ring_[i], vec(0, 1, 0)))
            if np.dot(nn, ring_[i] - c) * sign < 0:
                nn = -nn
            facing(m, [ring_[i] + vec(0, -thick / 2, 0), ring_[j] + vec(0, -thick / 2, 0), ring_[j] + vec(0, thick / 2, 0), ring_[i] + vec(0, thick / 2, 0)], nn, dark)
    # A raised lip, spokes and a hub.
    fr = Frame(c, vec(1, 0, 0), vec(0, 0, 1), vec(0, -1, 0))
    m.lathe(fr, [(r * (rim + 0.01), thick / 2), (r * (rim + 0.015), thick * 0.72), (r * (rim + 0.055), thick * 0.72), (r * (rim + 0.06), thick / 2)], mat, sides=48)
    hub = hub or r * 0.24
    for i in range(spokes):
        a = turn_ + 2 * PI * i / spokes
        s = vec(math.cos(a), 0, -math.sin(a))
        p0, p1 = c + up(a) * hub * 0.8, c + up(a) * r * (rim + 0.02)
        w0, w1 = r * 0.085, r * 0.055
        for y in (-thick * 0.42,):
            poly(m, [p0 - s * w0 + vec(0, y, 0), p0 + s * w0 + vec(0, y, 0), p1 + s * w1 + vec(0, y, 0), p1 - s * w1 + vec(0, y, 0)], mat, vec(0, -1, 0))
        for sign in (-1, 1):
            poly(m, [p0 + s * w0 * sign + vec(0, -thick * 0.42, 0), p1 + s * w1 * sign + vec(0, -thick * 0.42, 0), p1 + s * w1 * sign + vec(0, thick * 0.42, 0), p0 + s * w0 * sign + vec(0, thick * 0.42, 0)], dark, s * sign)
    m.lathe(fr, [(hub, -thick * 0.5), (hub, thick * 0.9), (hub * 0.86, thick * 1.05), (hub * 0.5, thick * 1.05), (hub * 0.46, thick * 1.5), (0.1, thick * 1.55)], mat, sides=28)
    for i in range(6):
        a = turn_ + 2 * PI * (i + 0.5) / 6
        m.ball(c + up(a) * hub * 0.68 + vec(0, -thick * 1.05, 0), hub * 0.10, dark, sides=8)


def turning(c, r, teeth, mat, dark, steps=12, flip=1, spokes=6, start=0.0, **more):
    """Drawings of a gear that repeat after one spoke's worth of turning."""
    frames = []
    for step in range(steps):
        m = Model()
        cog(m, c, r, teeth, start + flip * 2 * PI / spokes * step / steps, mat, dark, spokes=spokes, **more)
        frames.append(m)
    return frames


def tin_man(at, s, color, cheer, frame, key=0.0):
    """A clockwork onlooker."""
    m = Model()
    at = np.asarray(at, float) + vec(0, 0, 4 * frame if cheer else 0) * s
    paint, brass, dark, eye = Mat(color, rough=0.35, spec=0.7, metal=0.2), metal(BRASS), Mat(0x2A2238, rough=0.6), Mat(0xFFF0A0, glow=2.4)
    fr = world(at, s)
    for d in (-1, 1):
        m.lathe(world(at + vec(d * 5, 0, 0) * s, s), [(4.4, 0), (4.4, 2), (2.0, 3), (2.0, 13)], dark, sides=12)
    m.lathe(fr, [(9.0, 12), (10.5, 14), (10.5, 32), (8.0, 36), (3.0, 37)], paint, sides=22)
    for h in (14.5, 31):
        m.lathe(fr, [(10.6, h - 0.8), (11.2, h - 0.6), (11.2, h + 0.6), (10.6, h + 0.8)], brass, sides=22)
    m.lathe(Frame(at + vec(0, -10.4, 23) * s, vec(1, 0, 0), vec(0, 0, 1), vec(0, -1, 0), s), [(4.6, 0), (4.6, 1), (3.8, 1.2), (0.1, 1.2)], Mat(0xFFF6DC, rough=0.4), sides=18)
    a = key + frame * 0.9
    m.tube([at + vec(0, -12, 23) * s, at + vec(3.2 * math.sin(a), -12, 23 + 3.2 * math.cos(a)) * s], 0.55 * s, dark, sides=5)
    m.lathe(fr, [(3.0, 37), (3.0, 39), (8.0, 40), (8.2, 46), (6.6, 51), (3.0, 53.4), (0.1, 54)], paint, sides=22)
    m.lathe(fr, [(8.3, 40.5), (8.7, 41), (8.7, 42), (8.3, 42.5)], brass, sides=22)
    for d in (-1, 1):
        m.ball(at + vec(d * 3.0, -7.4, 46.4) * s, 1.7 * s, eye, sides=10)
    m.tube([at + vec(0, 0, 53) * s, at + vec(0, 0, 58) * s], 0.6 * s, brass, sides=6)
    m.ball(at + vec(0, 0, 59.4) * s, 1.7 * s, Mat(0xFF5A3A, glow=1.0), sides=9)
    for d in (-1, 1):
        shoulder = at + vec(d * 11, 0, 31) * s
        hand = at + (vec(d * (14 + 2 * frame), -2, 50 + 3 * frame) if cheer else vec(d * 14, -3, 15 + 1.4 * frame * d)) * s
        m.tube([shoulder, mix(shoulder, hand, 0.5) + vec(d * 2.6, 0, 0) * s, hand], 1.9 * s, dark, sides=8)
        m.ball(shoulder, 3.0 * s, brass, sides=10)
        m.ball(hand, 2.9 * s, brass, sides=10)
    return m


def clockwork():
    lens = Lens(far=520, high=104)
    st = Stage("clock", lens, weather="sparks")
    sky = bands([(0, 0x1C1238), (90, 0x32204E), (170, 0x5A3454), (320, 0x5A3454)])
    st.sky = sky
    st.tint = (0xFFC890, 0.12)

    def light():
        sc = bpy_scene(60)
        ambient(sc, 0x8C7CD8, 0xC86A40, 0.74)
        sun((-0.35, -0.70, 0.80), 0xFFE0B0, 2.9, 0.06)
        sun((0.15, 0.75, 0.55), 0xFFC060, 1.7, 0.1)
        return sc
    st.lighting = light
    rng = np.random.default_rng(21)
    brass, brass2, copper, steel, iron = (Mat(BRASS, rough=0.34, metal=0.55, spec=0.7), Mat(0xA86E2C, rough=0.45, metal=0.45), Mat(COPPER, rough=0.38, metal=0.5, spec=0.7),
                                          Mat(STEEL, rough=0.36, metal=0.5, spec=0.7), Mat(0x4A3E6E, rough=0.6, metal=0.2))
    dark = Mat(0x5A3A2E, rough=0.7)
    pewter = Mat(0x5A628C, rough=0.5, metal=0.4)

    # The great dial seen from behind, with the daylight coming through it.
    y = 2300
    k = 1 / lens.depth(y)
    far = st.layer("far", y, haze=(0x7A4468, 0.14), depth=0.10)
    c = lens.place(320, 130, y)
    r = 50 * k
    wall = Paint(lambda n: (lambda q: (n.base(q[0]), n.bump(q[1], 0.6, 6)))(n.brick(n.pos("xz", 1.0), 0x4E3A72, 0x443264, 0x2A1E46, wide=30 * k, tall=17 * k, gap=0.55 * k, offset=0.5)), 0x4A3870, rough=0.85)
    # A wall with a round hole in it.
    outer = 460 * k
    ring_ = np.array([[c + vec(math.sin(a) * q, 0, math.cos(a) * q) for a in np.linspace(0, 2 * PI, 73)] for q in (r * 1.02, r * 1.6, r * 4, outer)])
    far.sheet(ring_, 1.0, wall, out=np.tile(vec(0, -1, 0), (4, 73, 1)))
    fr = Frame(c, vec(1, 0, 0), vec(0, 0, 1), vec(0, -1, 0))
    far.lathe(fr, [(r * 1.15, 0), (r * 1.15, 34), (r * 1.10, 46), (r * 1.02, 46), (r * 0.99, 20), (r * 0.99, -30)], brass, sides=72)
    far.lathe(fr, [(r * 1.0, -20), (0.1, -20)], Paint(lambda n, low=float(c[2] - r), tall=float(2 * r): n.glow(n.ramp(n.math("DIVIDE", n.math("SUBTRACT", n.height(), low), tall), [(0.0, 0xFF9A4A), (0.45, 0xFFD890), (1.0, 0xFFF6D8)]), 1.0), 0xFFE0A0, rough=1.0), sides=72)
    for i in range(12):
        a = PI / 6 * i
        d_ = vec(math.sin(a), 0, math.cos(a))
        s_ = vec(math.cos(a), 0, -math.sin(a))
        far.tube([c + d_ * r * 0.16, c + d_ * r * 0.70], r * 0.011, iron, sides=5)
        for q in ((-1, 0, 1) if i % 3 == 0 else (-0.5, 0.5)):
            p = c + d_ * r * 0.86 + s_ * q * r * 0.055 + vec(0, -12, 0)
            far.tube([p - d_ * r * 0.075, p + d_ * r * 0.075], r * 0.018, iron, sides=6, ends="flat")
    for q in (0.70, 0.98):
        far.lathe(fr, [(r * (q - 0.012), 0), (r * (q - 0.012), 14), (r * (q + 0.012), 14), (r * (q + 0.012), 0)], iron, sides=72)
    far.lathe(fr, [(r * 0.16, 0), (r * 0.16, 14), (r * 0.13, 14), (r * 0.13, 0)], iron, sides=36)
    for a, long, w in ((0.0, 0.92, 0.030), (-0.16, 0.60, 0.044)):
        d_ = vec(math.sin(a), 0, math.cos(a))
        s_ = vec(math.cos(a), 0, -math.sin(a))
        pts = [c - d_ * r * 0.18 - s_ * r * w * 0.8, c - d_ * r * 0.18 + s_ * r * w * 0.8, c + d_ * r * long * 0.80 + s_ * r * w, c + d_ * r * long, c + d_ * r * long * 0.80 - s_ * r * w]
        poly(far, [p + vec(0, -30, 0) for p in pts], Mat(0x2A1E40, rough=0.8), vec(0, -1, 0))
    far.lathe(Frame(c + vec(0, -30, 0), vec(1, 0, 0), vec(0, 0, 1), vec(0, -1, 0)), [(r * 0.07, 0), (r * 0.07, 14), (0.1, 16)], brass, sides=24)
    # Arched windows either side, and iron ribs.
    for col in (34, 606):
        p = lens.place(col, 118, y - 20)
        g = [vec(p[0] + math.cos(a) * 15 * k, p[1], p[2] + 16 * k + math.sin(a) * 15 * k) for a in np.linspace(0, PI, 13)] + [vec(p[0] - 15 * k, p[1], p[2] - 40 * k), vec(p[0] + 15 * k, p[1], p[2] - 40 * k)]
        poly(far, g, Mat(0xFFC878, glow=0.85), vec(0, -1, 0))
        for q in (-7.5, 0, 7.5):
            far.tube([vec(p[0] + q * k, p[1] - 4, p[2] - 40 * k), vec(p[0] + q * k, p[1] - 4, p[2] + 30 * k)], 0.8 * k, iron, sides=5)
        for h in (-22, -4, 14):
            far.tube([vec(p[0] - 15 * k, p[1] - 4, p[2] + h * k), vec(p[0] + 15 * k, p[1] - 4, p[2] + h * k)], 0.8 * k, iron, sides=5)
    for col in (-4, 74, 150, 490, 566, 644):
        p = lens.place(col, 40, y - 60)
        block(far, p[0] - 5 * k, p[0] + 5 * k, y - 80, y - 20, -80, p[2], iron)
        for h in range(16):
            for s_ in (-3.4, 3.4):
                far.ball(vec(p[0] + s_ * k, y - 82, 20 + h * 9 * k), 0.9 * k, pewter, sides=7)

    # The train of great wheels.
    y = 1250
    d = lens.depth(y)
    def wheel_at(name, col, row, rr, teeth, mat, flip, pace, start=0.0, spokes=6, yy=y, shade=dark, **more):
        p = lens.place(col, row, yy)
        st.actor(name, yy, turning(p, rr / lens.depth(yy), teeth, mat, shade, steps=12, flip=flip, start=start, spokes=spokes, **more), pace=pace, haze=(0x7A4468, 0.10))
    wheel_at("wheel a", 96, 88, 62, 30, brass, 1, 7)
    wheel_at("wheel b", 196, 142, 46, 24, steel, -1, 6, start=0.05, shade=pewter, yy=y + 60)
    wheel_at("wheel c", 556, 84, 66, 30, copper, -1, 7)
    wheel_at("wheel d", 452, 146, 44, 24, brass, 1, 6, start=0.08, yy=y + 60)
    wheel_at("wheel e", 26, 168, 34, 18, copper, -1, 5, start=0.1, yy=y - 40)
    wheel_at("wheel f", 622, 172, 36, 18, steel, 1, 5, shade=pewter, yy=y - 40)

    # The pendulum.
    y = 860
    d = lens.depth(y)
    pivot, long = lens.place(320, -36, y), 196 / d
    swing = []
    for step in range(16):
        m = Model()
        a = 0.30 * math.sin(2 * PI * step / 16)
        d_ = vec(math.sin(a), 0, -math.cos(a))
        bob = pivot + d_ * long
        for off in (-3.2, 3.2):
            s_ = vec(math.cos(a), 0, math.sin(a)) * off / d
            m.tube([pivot + s_, bob + s_], 1.1 / d, brass, sides=8)
        for q in (0.55, 0.70, 0.84):
            p = pivot + d_ * long * q
            s_ = vec(math.cos(a), 0, math.sin(a)) * 4.6 / d
            m.tube([p - s_, p + s_], 1.4 / d, steel, sides=8)
        f = Frame(bob, vec(math.cos(a), 0, math.sin(a)), -d_, vec(0, -1, 0), 1 / d)
        m.lathe(f, [(18.5, -3), (19, 0), (18.5, 3), (15, 4.6), (14.4, 4.0), (0.1, 6.4)], brass, sides=40)
        m.lathe(f, [(10.5, 5.0), (10.8, 6.6), (9.0, 6.8), (8.8, 5.4)], copper, sides=32)
        m.lathe(f, [(4.2, 5.8), (3.8, 8.2), (0.1, 9.0)], Mat(0xFFF0B0, glow=1.1), sides=18)
        swing.append(m)
    st.actor("pendulum", y, swing, pace=8, haze=(0x7A4468, 0.05))

    # Brass plates with a dial let into them, and a channel of molten metal behind.
    def plates(n):
        g = n.node("NewGeometry")
        s = n.node("SeparateXYZ")
        n.link(g.outputs["Position"], s.inputs[0])
        x, y_ = s.outputs["X"], s.outputs["Y"]
        c_, gap = n.brick(n.pos("xy", 1.0, 0, (0, 8)), 0xD8983E, 0xC4843A, 0x4A2A2A, wide=64, tall=44, gap=1.3, offset=0.5)
        f = n.noise(n.pos("xy", 1 / 34), 1.0, 5, 0.62)
        c_ = n.mix(c_, 0xF6C868, n.ramp(f, [(0.55, 0.0), (0.74, 0.55)]))
        c_ = n.mix(c_, 0x8A5632, n.ramp(f, [(0.26, 0.6), (0.42, 0.0)]))
        fx, fy = n.math("ABSOLUTE", n.math("SUBTRACT", n.math("PINGPONG", n.math("ADD", x, 32000 + 6), 16), 8)), n.math("ABSOLUTE", n.math("SUBTRACT", n.math("PINGPONG", n.math("ADD", y_, 4400 + 8), 22), 16.5))
        rivet = n.math("LESS_THAN", n.math("SQRT", n.math("ADD", n.math("MULTIPLY", fx, fx), n.math("MULTIPLY", fy, fy))), 1.7)
        c_ = n.mix(c_, 0xFFE9A8, rivet)
        r_ = n.math("SQRT", n.math("ADD", n.math("MULTIPLY", x, x), n.math("MULTIPLY", y_, y_)))
        a = n.math("ARCTAN2", y_, x)
        band = lambda q0, q1: n.math("MULTIPLY", n.math("GREATER_THAN", r_, q0), n.math("LESS_THAN", r_, q1))
        plate = n.math("LESS_THAN", r_, 60)
        c_ = n.mix(c_, 0x3A2A58, plate)
        c_ = n.mix(c_, 0x4A3870, n.math("MULTIPLY", plate, n.ramp(f, [(0.45, 0.0), (0.6, 0.8)])))
        marks = n.math("LESS_THAN", n.math("MULTIPLY", n.math("PINGPONG", n.math("ADD", a, 0.0), PI / 12), r_), 2.4)
        hours = n.math("GREATER_THAN", n.math("PINGPONG", n.math("ADD", a, 0.0), PI / 12), PI / 12 - 0.055)
        for mask in (band(56, 60), band(36, 38), n.math("MULTIPLY", hours, band(41, 53))):
            c_ = n.mix(c_, 0xFFD45A, mask)
        ray = n.math("LESS_THAN", r_, n.math("ADD", 8, n.math("MULTIPLY", 25, n.math("POWER", n.math("SUBTRACT", 1.0, n.math("DIVIDE", n.math("PINGPONG", n.math("ADD", a, PI / 2), PI / 8), PI / 8)), 2.0))))
        c_ = n.mix(c_, 0xFF8A3A, ray)
        n.base(c_)
        n.bump(n.math("SUBTRACT", 1.0, gap), 0.6, 1.4)

    def molten(n):
        f = n.noise(n.pos("xy", 1 / 40, 0, (0, 0), 3.0), 1.0, 5, 0.6, 0.8)
        n.glow(n.ramp(f, [(0.34, 0xE8401A), (0.50, 0xFF8A1E), (0.64, 0xFFD85A), (0.76, 0xFFFAD0)]), 1.25)
        n.base(n.color(0x401008))

    def deck(n):
        c_, gap = n.brick(n.pos("xy", 1.0), 0x5A4A84, 0x4C3E74, 0x281C40, wide=90, tall=60, gap=2.4, offset=0.5)
        n.base(n.mix(c_, 0xFF8A4A, n.ramp(n.noise(n.pos("xy", 1 / 190), 1.0, 3), [(0.50, 0.0), (0.72, 0.35)])))
    st.floor([(-62, 126, 0, Paint(plates, 0xD0903C, rough=0.32, metal=0.25, spec=0.7)), (126, 178, -6, Paint(molten, 0xFF8A1E)),
              (178, 1500, 0, Paint(deck, 0x54467C, rough=0.7))], -62, 1500)

    # Furnace, columns, pipes and a glass that never runs out.
    y = 420
    mid = st.layer("mid", y, haze=(0x7A4468, 0.05))
    d = lens.depth(y)
    X = lambda col: (col - 320) / d
    for col in (8, 150, 490, 632):
        fr = world((X(col), y, 0))
        mid.lathe(fr, [(22, 0), (22, 8), (15, 12), (12, 20), (12, 230)], iron, sides=20)
        for h in (20, 78, 136, 194):
            mid.lathe(fr, [(12.4, h), (14.4, h + 1), (14.4, h + 8), (12.4, h + 9)], brass, sides=20)
            for i in range(8):
                a = 2 * PI * i / 8
                mid.ball(fr.at(14.6 * math.cos(a), 14.6 * math.sin(a), h + 4.5), 1.4, brass2, sides=7)
    fx = X(76)
    c = Clay(1.6)
    c.drum(vec(fx, y, 0), vec(fx, y, 92), 42, 42, copper, round=16)
    mid.clay(c)
    for h in (12, 46, 80):
        mid.lathe(world((fx, y, h)), [(42.4, -3), (44.4, -2.4), (44.4, 2.4), (42.4, 3)], brass, sides=40)
    fr = Frame(vec(fx, y - 42, 34), vec(1, 0, 0), vec(0, 0, 1), vec(0, -1, 0))
    mid.lathe(fr, [(20, -4), (20, 4), (15.5, 4.6), (15.5, 1)], iron, sides=30)
    mid.lathe(fr, [(15.5, 1.5), (0.1, 1.5)], Mat(0xFF9A2E, glow=2.4), sides=30)
    for q in (-9, -3, 3, 9):
        h = math.sqrt(15.5 ** 2 - q * q)
        mid.tube([fr.at(q, -h, 3), fr.at(q, h, 3)], 1.3, iron, sides=6)
    fr = Frame(vec(fx + 14, y - 42, 72), vec(1, 0, 0), vec(0, 0, 1), vec(0, -1, 0))
    mid.lathe(fr, [(8.5, 0), (8.5, 3), (7, 3.4), (0.1, 3.4)], Mat(0xFFF6DC, rough=0.4), sides=22)
    mid.tube([fr.at(0, 0, 4), fr.at(3.6, 4.0, 4)], 0.7, Mat(0xE8402A), sides=5)
    for pts, rr, mat in (([(-20, 92), (-20, 126), (-52, 142), (-52, 240)], 7, copper), ([(16, 92), (16, 150), (52, 168), (120, 168)], 6, brass2)):
        mid.tube([vec(fx + a, y + 4, b) for a, b in pts], rr, mat, sides=14, samples=8)
        for a, b in pts[1:-1]:
            mid.ball(vec(fx + a, y + 4, b), rr * 1.32, brass, sides=14)
    smoke(st, "steam", vec(fx + 118, y - 4, 172), Mat(0xF0E0F0, rough=1.0, glow=0.12), size=9, rise=66, drift=22, haze=(0x7A4468, 0.05))
    # Hourglass as tall as a man.
    gx = X(560)
    glassy, sand = Mat(0xBFE8F4, rough=0.05, spec=1.0), Mat(0xFFC84A, rough=0.8, glow=0.25)
    for h0, h1 in ((0, 9), (105, 114)):
        c = Clay(1.2)
        c.drum(vec(gx, y - 20, h0), vec(gx, y - 20, h1), 34, 34, brass, round=2.5)
        mid.clay(c)
    for a in (-2.5, -0.6, 0.6, 2.5):
        q = vec(gx + 28 * math.sin(a), y - 20 - 28 * math.cos(a), 0)
        mid.lathe(world(q), [(2.4, 9), (1.8, 30), (3.0, 57), (1.8, 84), (2.4, 105)], brass, sides=12)
    prof = [(23, 10), (24, 22), (20, 38), (8, 52), (3.0, 57), (8, 62), (20, 76), (24, 92), (23, 104)]
    mid.lathe(world((gx, y - 20, 0)), [(rr * 0.92, h) for rr, h in prof[:3]] + [(0.1, 44)], sand, sides=30)
    mid.lathe(world((gx, y - 20, 0)), [(3.0, 57), (8 * 0.94, 62), (20 * 0.94, 76), (0.1, 78)], sand, sides=30)
    for i in range(3):
        mid.tube([vec(gx - 21 + i * 2.2, y - 42 - i * 0.6, 88 - i * 3), vec(gx - 22 + i * 2.2, y - 43 - i * 0.6, 74)], 0.7, glassy, sides=5)
    g = [[world((gx, y - 20, 0)).at(rr * math.cos(a), rr * math.sin(a), h) for a in np.linspace(0, 2 * PI, 26)] for rr, h in ((24.5, 88), (24.8, 92), (24.4, 96))]
    mid.sheet(np.array(g), 0.4, glassy, out=np.array(g) - vec(gx, y - 20, 92))
    # A walkway above, with a rail, and chains that hang from the dark.
    for a, b in ((-30, 152), (488, 670)):
        block(mid, X(a), X(b), y + 30, y + 74, 150, 157, iron)
        block(mid, X(a), X(b), y + 28, y + 31, 149, 159, brass)
        for x in np.arange(X(a) + 6, X(b), 21):
            mid.tube([vec(x, y + 30, 157), vec(x, y + 30, 184)], 1.5, brass2, sides=7)
        for h in (171, 184):
            mid.tube([vec(X(a), y + 30, h), vec(X(b), y + 30, h)], 1.8, brass, sides=7)
    for col, bottom in ((206, 128), (434, 138), (238, 172), (402, 178)):
        x = X(col)
        c = Clay(0.8)
        for i in range(int((250 - bottom) / 7.4)):
            h = bottom + i * 7.4
            c.ring(vec(x, y + 40, h), 3.6, 1.15, steel, axis=vec(1, 0, 0) if i % 2 else vec(0, 1, 0), flat=(1, 1, 1))
        mid.clay(c)
        mid.lathe(world((x, y + 40, bottom - 26)), [(0.1, 0), (7, 3), (8.5, 14), (6, 21), (2, 24)], brass2, sides=16)

    # Railings with gauges and little wheels that never stop.
    y = 206
    near = st.layer("near", y)
    d = lens.depth(y)
    X = lambda col: (col - 320) / d
    for a, b in ((-20, 128), (512, 660)):
        for h, rr in ((36, 2.6), (20, 1.5), (8, 1.5)):
            near.tube([vec(X(a), y, h), vec(X(b), y, h)], rr, brass, sides=10)
        for x in np.linspace(X(a), X(b), 6):
            near.lathe(world((x, y, 0)), [(5, 0), (5, 2.4), (2.4, 4), (2.0, 34), (3.6, 36), (3.6, 40), (1.6, 43), (0.2, 44)], brass, sides=14)
    for col, needle in ((36, -0.7), (94, 0.5), (546, 0.9), (604, -0.2)):
        x = X(col)
        near.tube([vec(x, y - 4, 0), vec(x, y - 4, 44)], 2.6, copper, sides=10)
        fr = Frame(vec(x, y - 5, 54), vec(1, 0, 0), vec(0, 0, 1), vec(0, -1, 0))
        near.lathe(fr, [(13.5, -4), (13.5, 3), (11.2, 4), (11.2, 2.4)], brass, sides=30)
        near.lathe(fr, [(11.2, 2.4), (0.1, 2.4)], Mat(0xFFF8E4, rough=0.35, glow=0.15), sides=30)
        for i in range(7):
            a = -1.5 + i * 0.5
            near.tube([fr.at(8.0 * math.sin(a), 8.0 * math.cos(a), 3), fr.at(10.0 * math.sin(a), 10.0 * math.cos(a), 3)], 0.55, Mat(0x3A2A4A), sides=5)
        near.tube([fr.at(0, 0, 3.4), fr.at(8.4 * math.sin(needle), 8.4 * math.cos(needle), 3.4)], 0.7, Mat(0xE8302A), sides=6)
    yy = 290
    k = 1 / lens.depth(yy)
    for i, (col, c_, s) in enumerate(((202, 0x3E8CE0, 1.0), (228, 0xE8503A, 0.86), (254, 0x4FB86A, 1.06), (386, 0xF0A02E, 0.94), (412, 0x9A5CE0, 1.05), (440, 0x3EB8C8, 0.88))):
        at = vec((col - 320) * k, yy, 0)
        st.actor(f"tin{i}", yy, [tin_man(at, s, c_, False, f, i) for f in (0, 1)], cheers=[tin_man(at, s, c_, True, f, i) for f in (0, 1)], pace=20 + 3 * (i % 3), phase=i % 2, haze=(0x7A4468, 0.04))
    for col, row, rr, c_ in ((320, 130, 62, 0xFFD890), (118, 208, 40, 0xFF8A2E), (60, 196, 30, 0xFF9A3A), (520, 206, 40, 0xFF8A2E)):
        st.light(lens.place(col, row, 2300 if row == 130 else 420), rr, c_)

    # The edge of the platform: girder, rivets and a row of turning cogs.
    front = st.layer("front", -62, wide=760, depth=lens.depth(-62))
    wide = 434
    block(front, -wide, wide, -56, -46, -90, 0, Mat(0x34264E, rough=0.8))
    block(front, -wide, wide, -68, -50, -9, 0.6, brass)
    block(front, -wide, wide, -69, -50, -11, -9, copper)
    block(front, -wide, wide, -68, -50, -52, -46, brass)
    for x in np.arange(-wide + 8, wide, 15.5):
        front.ball(vec(x, -68.4, -4.2), (2.0, 1.2, 2.0), Mat(0xFFDC8A, rough=0.3, metal=0.4), sides=10)
    for x in np.arange(-wide, wide, 62):
        block(front, x - 4, x + 4, -66, -50, -46, -11, iron)
        for h in (-18, -28, -38):
            front.ball(vec(x, -66.4, h), (1.8, 1.0, 1.8), steel, sides=9)
    cogs = []
    for step in range(8):
        m = Model()
        for i, x in enumerate(np.arange(-wide + 31, wide, 62)):
            mat, shade = ((brass, dark), (steel, pewter), (copper, dark))[i % 3]
            cog(m, vec(x - 9, -60, -29), 16.5, 12, PI / 3 * step / 8, mat, shade, thick=4, spokes=6)
            mat, shade = ((steel, pewter), (copper, dark), (brass, dark))[i % 3]
            cog(m, vec(x + 15.5, -61, -30), 9.6, 8, -PI / 2 * step / 8, mat, shade, thick=4, spokes=4)
        cogs.append(m)
    st.actor("cogs", -63, cogs, pace=8)
    return st
