"""2. Lantern Cove: high noon by the sea, a striped lighthouse and Odile's ferry at the quay."""
from places import *


def palm(m, x, y, tall, lean, seed=1, z=0.0, big=1.0):
    rng = np.random.default_rng(seed)
    bark, ring = Mat(0xB07C4A, rough=0.9), Mat(0x7E5230, rough=0.9)
    pts = [vec(x, y, z - 3), vec(x + lean * tall * 0.10, y, z + tall * 0.35), vec(x + lean * tall * 0.42, y, z + tall * 0.75), vec(x + lean * tall * 0.75, y, z + tall)]
    m.tube(pts, [tall * 0.052, tall * 0.036, tall * 0.030, tall * 0.028], bark, sides=10)
    path = curve(pts, 9)
    for i in range(2, len(path) - 1):
        r = tall * np.interp(i / len(path), [0, 0.35, 1], [0.052, 0.036, 0.028])
        d = unit(path[i + 1] - path[i])
        m.tube([path[i], path[i] + d * tall * 0.012], r * 1.18, ring, sides=10, ends="flat")
    top = pts[-1]
    greens = [Mat(0x9ADA4A, rough=0.6, spec=0.5), Mat(0x5EBA44, rough=0.6, spec=0.5), Mat(0x2F8E44, rough=0.7)]
    for i in range(11):
        a = 2 * PI * i / 11 + rng.uniform(-0.15, 0.15)
        out = vec(math.cos(a), 0.55 * math.sin(a), 0)
        long = tall * 0.46 * big * rng.uniform(0.9, 1.1)
        rise = 0.42 if i % 2 == 0 else 0.12
        spine = curve([top, top + out * long * 0.42 + vec(0, 0, long * rise), top + out * long * 0.85 + vec(0, 0, long * (rise - 0.18)), top + out * long + vec(0, 0, long * (rise - 0.62))], 7)
        green = greens[0 if out[1] < -0.1 else (1 if rise > 0.3 else 2)]
        m.tube(spine, [tall * 0.008, tall * 0.003], greens[2], sides=5)
        for k in range(2, len(spine) - 1):
            t = k / (len(spine) - 1)
            along = unit(spine[k + 1] - spine[k])
            side = unit(np.cross(along, vec(0, 0, 1)))
            blade = long * 0.34 * math.sin(PI * min(1, 0.18 + t * 0.86)) ** 0.7
            for s in (-1, 1):
                d = unit(side * s + along * 0.75 + vec(0, 0, -0.55))
                p0, p1 = spine[k] - along * long * 0.030, spine[k] + along * long * 0.030
                tip = spine[k] + d * blade
                g = np.array([[p0, p1], [mix(p0, tip, 0.55) - along * long * 0.01, mix(p1, tip, 0.55) + along * long * 0.012], [tip, tip + along * 0.3]])
                m.sheet(g, 0.35, green, out=np.tile(vec(0, -0.7, 0.7), (3, 2, 1)))
    for i in range(4):
        a = i * 1.7
        m.ball(top + vec(math.cos(a) * tall * 0.035, -tall * 0.03, -tall * 0.035), tall * 0.028, Mat(0x8A4A22, rough=0.6), sides=10)


def gull(at, s, step, flip=1):
    """White wings on the wind."""
    m = Model()
    white, grey, beak = Mat(0xFFFFFF, rough=0.8), Mat(0x9AA8C0, rough=0.8), Mat(0xFFA62E, rough=0.6)
    at = np.asarray(at, float)
    p = lambda x, y, z: at + vec(x * flip, y, z) * s
    m.ball(at, (5.2 * s, 2.0 * s, 1.9 * s), white, sides=12)
    m.ball(p(5.0, 0, 1.0), 1.8 * s, white, sides=10)
    m.tube([p(6.2, 0, 0.9), p(8.4, 0, 0.5)], [0.7 * s, 0.2 * s], beak, sides=6)
    up = (0.9, 0.35, -0.5, 0.2)[step % 4]
    for side in (-1, 1):
        root, elbow = p(0, side, 1.0), p(-0.6 + side * 3.6, side * 3, 4.6 * up + 1.2)
        tip = p(-2.6 + side * 11.5, side * 5, 3.2 * up + 1.0 + (2.0 if up > 0 else -2.4))
        for a, b, w0, w1, c in ((root, elbow, 3.4, 3.0, white), (elbow, tip, 3.0, 0.7, grey)):
            m.ribbon([a, (a + b) / 2, b], [w0 * s, (w0 + w1) / 2 * s, w1 * s], vec(0.3, -0.55, 1), c, 0.6 * s)
    return m


def sailboat(at, s, hull, sail):
    m = Model()
    at = np.asarray(at, float)
    wood = Mat(hull, rough=0.6)
    rings = []
    for x, w, z0, z1 in ((-15, 2.6, -1, 5.0), (-9, 5.4, -3, 4.6), (0, 6.2, -3.4, 4.4), (9, 4.6, -2.8, 5.2), (16, 0.5, 1.0, 7.0)):
        rings.append([at + vec(x, y, z) * s for y, z in ((-w, z1), (-w * 0.7, z0), (w * 0.7, z0), (w, z1))])
    m.loft(rings, wood, caps=(True, True))
    m.tube([at + vec(-1, 0, 2) * s, at + vec(-1, 0, 40) * s], 0.7 * s, Mat(0x8A5A36), sides=7)
    for pts, c in (([(0.5, 7), (15, 8), (0.5, 38)], sail), ([(-2.5, 7), (-13, 8.5), (-2.5, 33)], 0xFFFFFF)):
        a, b, c_ = [at + vec(x, 0, z) * s for x, z in pts]
        g = np.array([[mix(mix(a, b, u), c_, v) + vec(0, -2.6 * s * math.sin(PI * u) * (1 - v), 0) for u in np.linspace(0, 1, 5)] for v in np.linspace(0, 0.98, 6)])
        m.sheet(g, 0.4 * s, Mat(c, rough=0.9), out=np.tile(vec(0, -1, 0), (6, 5, 1)))
    return m


def parasol(m, at, r, tall, a, b, tip=0.25):
    at = np.asarray(at, float)
    fr = world(at + vec(0, 0, tall)).pitched(tip)
    m.tube([at + vec(-3, 0, -2), fr.o], 0.9, Mat(0xFFF6E0), sides=7)
    n = 12
    for i in range(n):
        t0, t1 = 2 * PI * i / n, 2 * PI * (i + 1) / n
        g = np.array([[fr.at(math.cos(mix(t0, t1, u)) * r * v, math.sin(mix(t0, t1, u)) * r * v, r * 0.42 * (1 - v ** 1.8)) for u in (0, 0.5, 1)] for v in np.linspace(0.02, 1, 6)])
        m.sheet(g, 0.5, a if i % 2 else b, out=np.tile(fr.u, (6, 3, 1)))
    m.ball(fr.at(0, 0, r * 0.44), 1.3, b, sides=8)


def flag(at, s, colors, step, count=6):
    """A pennant that waves: `count` steps make one wave."""
    m = Model()
    at = np.asarray(at, float)
    k = 2 * PI * step / count
    for band, c in enumerate(colors):
        z0, z1 = -band * 7 / len(colors), -(band + 1) * 7 / len(colors)
        g = np.array([[at + vec(u * 17, 1.7 * math.sin(k - u * 5) * u, z + 1.0 * math.sin(k - u * 5 + 0.8) * u) * s for u in np.linspace(0, 1, 9)] for z in (z0, z1)])
        m.sheet(g, 0.3 * s, Mat(c, rough=0.9), out=np.tile(vec(0, -1, 0), (2, 9, 1)))
    return m


def ferry(m, x, y, z, s):
    """The old steam ferry, seen from the side, bow to the right."""
    white, navy, red, wood, brass = Mat(0xFFF9EC, rough=0.55), Mat(0x1E4E9E, rough=0.45, spec=0.5), Mat(0xE8402E, rough=0.5), Mat(0xB87A44, rough=0.8), metal(0xF2C14E)
    glass, dark = Mat(0x3A78B8, rough=0.12, spec=1.0), Mat(0x22304A, rough=0.7)
    at = lambda px_, py, pz: vec(x + px_ * s, y + py * s, z + pz * s)
    def ring(px_, w, top, low):
        return [at(px_, -w, top), at(px_, -w * 0.96, (top + low) / 2), at(px_, -w * 0.72, low), at(px_, w * 0.72, low), at(px_, w * 0.96, (top + low) / 2), at(px_, w, top)]
    def hull(mat, up, down):
        m.loft([ring(px_, w, mix(low, top, up), mix(low, top, down)) for px_, w, top, low in ((-92, 14, 30, -6), (-84, 21, 28, -8), (-40, 24, 25, -8), (20, 24, 25, -8), (62, 20, 29, -8), (88, 9, 34, -6), (100, 1.2, 38, 4))], mat, caps=(True, True))
    hull(red, 0.30, 0.0)
    hull(navy, 0.90, 0.30)
    hull(white, 1.0, 0.90)
    for px_ in np.arange(-72, 66, 15):
        fr = Frame(at(px_, -24.6, 13), vec(1, 0, 0), vec(0, 0, 1), vec(0, -1, 0), s)
        m.lathe(fr, [(4.2, 0), (4.2, 1.0), (3.0, 1.2)], brass, sides=16)
        m.lathe(fr, [(3.0, 1.0), (0.1, 1.0)], glass, sides=16)
    def deck(x0, x1, w, z0, z1, mat):
        block(m, x + x0 * s, x + x1 * s, y - w * s, y + w * s, z + z0 * s, z + z1 * s, mat)
    deck(-80, 66, 22, 25, 27, wood)
    deck(-66, 44, 17, 27, 47, white)
    for i in range(9):
        px_ = -63 + i * 12
        deck(px_, px_ + 8, 17.8, 33, 43, dark)
        deck(px_ + 0.8, px_ + 7.2, 18.1, 33.8, 42.2, glass)
    deck(-72, 52, 21, 47, 49, wood)
    deck(-20, 30, 13, 49, 66, white)
    for i in range(4):
        deck(-15 + i * 11, -7 + i * 11, 13.6, 54, 62, glass)
    deck(-25, 35, 16, 66, 68, red)
    for px_ in np.arange(-70, 52, 8):
        m.tube([at(px_, -20.5, 49), at(px_, -20.5, 56)], 0.5 * s, white, sides=6)
    m.tube([at(-72, -20.5, 56), at(50, -20.5, 56)], 0.6 * s, white, sides=6)
    m.tube([at(-72, -20.5, 52.5), at(50, -20.5, 52.5)], 0.4 * s, white, sides=6)
    # Funnel with a band and a life ring on the rail.
    fr = world(at(-42, 0, 49), s)
    m.lathe(fr, [(8.6, 0), (8.2, 16)], red, sides=22)
    m.lathe(fr, [(8.3, 16), (8.1, 23)], white, sides=22)
    m.lathe(fr, [(8.1, 23), (7.9, 33), (8.8, 33.6), (8.8, 35.4), (6.8, 35.4), (6.6, 30)], navy, sides=22)
    m.tube([at(42, 0, 49), at(42, 0, 96)], 1.0 * s, wood, sides=8)
    m.tube([at(42, 0, 92), at(97, 0, 38)], 0.35 * s, dark, sides=5)
    m.tube([at(42, 0, 92), at(-34, 0, 82), at(-88, 0, 34)], 0.35 * s, dark, sides=5)
    colors = [Mat(c, rough=0.9) for c in (0xFFC82E, 0xE8402E, 0xFFFFFF, 0x2E8CE0, 0x4FBF6A)]
    bunting(m, at(42, -1, 92), at(97, -1, 40), 5 * s, 11, colors, dark, 6.5 * s)
    bunting(m, at(42, -1, 91), at(-30, -1, 84), 5 * s, 13, colors, dark, 6.5 * s)
    for px_ in (-58, -6):
        c = Clay(0.5 * s)
        c.ring(at(px_, -21.5, 52.5), 4.4 * s, 1.5 * s, white, axis=vec(0, 1, 0))
        m.clay(c)
        for a in (0.4, 2.0, 3.55, 5.1):
            p = at(px_, -22.8, 52.5) + vec(math.cos(a), 0, math.sin(a)) * 4.4 * s
            m.ball(p, 1.7 * s, red, sides=8)
    return at(-42, 0, 86)


def cove():
    lens = Lens(far=520, high=104)
    st = Stage("cove", lens, weather="clear")
    sky = bands([(0, 0x0F7FE6), (70, 0x35A6F4), (120, 0x7FD2FA), (158, 0xC8F2FA), (172, 0xEAFBF4), (320, 0xEAFBF4)])
    halo(sky, 470, 40, 230, 0xFFFFE8, 0.55, 1.6)
    st.sky = sky
    st.tint = (0xFFF6E0, 0.04)

    def light():
        sc = bpy_scene(60)
        ambient(sc, 0xB8E4FF, 0xD8C8A0, 1.0)
        sun((0.45, -0.60, 0.95), 0xFFF6DC, 4.4, 0.03)
        return sc
    st.lighting = light
    rng = np.random.default_rng(3)

    puff = Mat(0xFFFFFF, rough=1.0, glow=0.14)
    for i, (col, row, w, h) in enumerate(((60, 118, 170, 46), (250, 98, 150, 36), (430, 126, 190, 40), (640, 104, 150, 38))):
        y = 5200
        k = 1 / lens.depth(y)
        m = Model()
        cloud(m, lens.place(col, row, y), w * k, h * k, puff, seed=31 + i)
        st.actor(f"cloud{i}", y, [m], drift=0.03 + 0.01 * (i % 3), haze=(0xC8F0FF, 0.10), depth=0.05)

    # Islands and the headland with the lighthouse.
    grass, cliff = dusty(0x7FC84A, 0x4FA03E, 0.004, rough=0.95), dusty(0xF2DCB8, 0xD0A880, 0.01, rough=0.95)
    y = 4200
    k = 1 / lens.depth(y)
    far = st.layer("far", y, haze=(0xBFEAFB, 0.42), depth=0.09)
    ridge(far, y, [((c - 320) * k, (168 - r) * k + 104) for c, r in ((-40, 172), (20, 158), (70, 150), (120, 156), (160, 163), (205, 172))], grass, base=60, thick=900)
    ridge(far, y + 600, [((c - 320) * k * 1.12, (168 - r) * k + 104) for c, r in ((210, 173), (250, 164), (290, 158), (330, 163), (380, 172))], grass, base=60, thick=700)
    great_clock(far, (92 - 320) * k, y - 300, 0.085 * 1000 + 104 + (168 - 156) * k - 60, 0.34 * k, Mat(0xF6E6C8), Mat(0xE8C4B8), Mat(0x7A6AB8), Mat(0xFFFBE8, glow=0.3), Mat(0x4A3A5A))
    for i in range(16):
        c = 40 + i * 7 + rng.uniform(-2, 2)
        if abs(c - 92) < 7:
            continue
        w, h = rng.uniform(4, 6) * k, rng.uniform(5, 11) * k
        base = np.interp(c, [20, 70, 120, 160], [158, 150, 156, 163])
        p = lens.place(c, base + 5, y - 420)
        block(far, p[0] - w / 2, p[0] + w / 2, p[1], p[1] + w, p[2] - 80, p[2] + h, Mat((0xFFFFFF, 0xF8E4C8, 0xFFD8C8)[i % 3], rough=0.9))
        roof(far, p[0] - w / 2, p[0] + w / 2, p[1], p[1] + w, p[2] + h, 3.4 * k, Mat((0xE86A4A, 0x3A9AD0, 0xE89A3A)[i % 3], rough=0.9), over=0.5 * k, rows=2, thick=0.4 * k)
    y = 1700
    k = 1 / lens.depth(y)
    head = st.layer("head", y, haze=(0xC6EEFB, 0.16))
    X, Z = lambda c: (c - 320) * k, lambda r: (168 - r) * k + 104
    top = [(430, 186), (446, 168), (470, 152), (505, 143), (560, 139), (620, 142), (700, 134)]
    ridge(head, y + 160, [(X(c), Z(r)) for c, r in top], grass, base=-60, thick=260)
    c_ = Clay(9)
    for i in range(34):
        c = 440 + i * 8.0
        t = np.interp(c, [a for a, _ in top], [b for _, b in top])
        h = Z(t) + 30
        c_.box(vec(X(c), y - 110 + rng.uniform(-22, 22), h / 2 - 32), (rng.uniform(17, 26), 40, h / 2), cliff, world().yawed(rng.uniform(-0.5, 0.5)), round=10, k=7)
    head.clay(c_)
    for i in range(26):
        c = rng.uniform(452, 690)
        t = np.interp(c, [a for a, _ in top], [b for _, b in top])
        r = rng.uniform(9, 19)
        head.ball(vec(X(c), y - 96, Z(t) - 6 + r * 0.3), (r, r, r * 0.9), [Mat(0x5CB43C, rough=0.9), Mat(0x3A8A38, rough=0.9)][i % 2], sides=11)
    lx, lz = X(524), Z(143) - 8
    tower = lambda z0, z1, mat: head.lathe(world((lx, y - 60, lz)), [(mix(24, 15, z0 / 170), z0), (mix(24, 15, z1 / 170), z1)], mat, sides=30)
    for i in range(6):
        tower(i * 28.4, (i + 1) * 28.4, Mat(0xF04030, rough=0.6) if i % 2 == 0 else Mat(0xFFFFFF, rough=0.6))
    fr = world((lx, y - 60, lz + 170))
    head.lathe(fr, [(21, 0), (21, 4), (15, 4)], Mat(0x2A3A5A), sides=26)
    head.lathe(fr, [(11, 4), (11, 24)], Mat(0xFFF3B0, glow=1.6), sides=20)
    for i in range(10):
        a = 2 * PI * i / 10
        head.tube([fr.at(11.5 * math.cos(a), 11.5 * math.sin(a), 4), fr.at(11.5 * math.cos(a), 11.5 * math.sin(a), 24)], 0.9, Mat(0x2A3A5A), sides=5)
        head.tube([fr.at(20 * math.cos(a), 20 * math.sin(a), 4), fr.at(20 * math.cos(a), 20 * math.sin(a), 13)], 0.8, Mat(0xFFFFFF), sides=5)
    head.lathe(fr, [(16, 24), (15, 27), (8, 37), (2, 42), (0.2, 50)], Mat(0xF04030, rough=0.5), sides=24)
    for z_, a in ((46, -0.3), (98, 0.25), (140, -0.1)):
        r = mix(24, 15, z_ / 170)
        block(head, lx + math.sin(a) * r - 3.6, lx + math.sin(a) * r + 3.6, y - 60 - math.cos(a) * r - 2, y - 60, lz + z_ - 6, lz + z_ + 6, Mat(0x2A3A5A))
    block(head, lx + 22, lx + 78, y - 80, y - 30, lz - 12, lz + 28, Mat(0xFFFFFF, rough=0.8))
    roof(head, lx + 22, lx + 78, y - 80, y - 30, lz + 28, 22, Mat(0xF06A3A, rough=0.8), over=5, rows=4, thick=2.4)

    # Sea, sand and the wooden quay.
    def sea(n):
        far_ = n.math("DIVIDE", n.pos("yx", 1), 1.0)
        g = n.node("NewGeometry")
        s = n.node("SeparateXYZ")
        n.link(g.outputs["Position"], s.inputs[0])
        away = n.math("DIVIDE", s.outputs["Y"], 5200)
        c = n.ramp(away, [(0.04, 0x5CE8DC), (0.10, 0x2CC8E0), (0.30, 0x1C98DC), (1.0, 0x2A78D0)])
        w = n.noise(n.pos("xy", 1 / 260, 0, (0, 0), 6.0), 1.0, 5, 0.62, 0.4)
        c = n.mix(c, 0xE8FFFF, n.ramp(w, [(0.60, 0.0), (0.66, 0.75)]))
        c = n.mix(c, 0x1466B4, n.ramp(w, [(0.30, 0.45), (0.42, 0.0)]))
        n.base(c)

    def sand(n):
        f = n.noise(n.pos("xy", 1 / 60), 1.0, 5, 0.6)
        c = n.ramp(f, [(0.3, 0xF2D08A), (0.55, 0xFFE6A8), (0.75, 0xFFF2C8)])
        ripple = n.noise(n.pos("xy", 1 / 36, 0.12, (0, 0), 4.0), 1.0, 3, 0.5, 0.6)
        n.base(n.mix(c, 0xE0B070, n.ramp(ripple, [(0.40, 0.35), (0.50, 0.0)])))

    def planks(n):
        g = n.node("NewGeometry")
        s = n.node("SeparateXYZ")
        n.link(g.outputs["Position"], s.inputs[0])
        v = n.pos("yx", 1.0)
        c, gap = n.brick(v, 0xE0A062, 0xC07E42, 0x6A3E22, wide=88, tall=15.5, gap=0.7, offset=0.41, every=3)
        grain = n.noise(n.pos("yx", 1 / 26, 0, (0, 0), 9.0), 1.0, 5, 0.6)
        c = n.mix(c, 0x9A5E30, n.ramp(grain, [(0.34, 0.55), (0.55, 0.0)]))
        c = n.mix(c, 0xF6C888, n.ramp(grain, [(0.62, 0.0), (0.78, 0.55)]))
        # A compass rose painted where the fighters meet.
        x, y_ = s.outputs["X"], n.math("MULTIPLY", s.outputs["Y"], 1.0)
        r = n.math("SQRT", n.math("ADD", n.math("MULTIPLY", x, x), n.math("MULTIPLY", y_, y_)))
        a = n.math("ARCTAN2", y_, x)
        def star(count, big, small, turn_):
            t = n.math("PINGPONG", n.math("ADD", a, turn_), PI / count)
            return n.math("LESS_THAN", r, n.math("ADD", small, n.math("MULTIPLY", big - small, n.math("POWER", n.math("SUBTRACT", 1.0, n.math("DIVIDE", t, PI / count)), 2.6))))
        def band(r0, r1):
            return n.math("MULTIPLY", n.math("GREATER_THAN", r, r0), n.math("LESS_THAN", r, r1))
        worn = n.math("MULTIPLY", n.math("SUBTRACT", 1.0, gap), n.ramp(grain, [(0.24, 0.45), (0.42, 0.92)]))
        for mask, color in ((band(50, 55), 0xFFFFFF), (band(46.5, 48), 0x1E5EB0), (star(4, 44, 12, PI / 4), 0x1E5EB0), (star(4, 58, 13, 0.0), 0xF04030), (n.math("LESS_THAN", r, 7), 0xFFD23A)):
            c = n.mix(c, color, n.math("MULTIPLY", mask, worn))
        n.base(c)
        n.bump(n.math("SUBTRACT", 1.0, gap), 0.5, 1.0)
    st.floor([(-62, 118, 0, Paint(planks, 0xD09050, rough=0.75)), (118, 560, -9, Paint(sand, 0xFFE6A8, rough=0.95)), (560, 30000, -13, Paint(sea, 0x2CC8E0, rough=0.25, spec=0.8))], -62, 30000)

    # Surf that rolls up the beach.
    foam = Mat(0xFFFFFF, rough=0.9, glow=0.2)
    shallow = Mat(0x9CF4EC, rough=0.4, glow=0.08)
    frames = []
    for step in range(10):
        m = Model()
        a = 2 * PI * step / 10
        push = 26 * math.sin(a)
        xs = np.linspace(-560, 560, 70)
        edge = lambda x, q: 556 - push - 9 * math.sin(x * 0.018 + q) - 5 * math.sin(x * 0.047 + 2 * q)
        g = np.array([[vec(x, edge(x, 0.6) + d, -8.3) for x in xs] for d in (0, 60)])
        m.sheet(g, 0.2, shallow, out=np.tile(vec(0, 0, 1), (2, 70, 1)))
        g = np.array([[vec(x, edge(x, 0.6) - 3 + d * (7 + 4 * math.sin(x * 0.03)), -7.9) for x in xs] for d in (0, 1)])
        m.sheet(g, 0.2, foam, out=np.tile(vec(0, 0, 1), (2, 70, 1)))
        frames.append(m)
    st.actor("surf", 556, frames, pace=11)
    glitter = []
    grng = np.random.default_rng(12)
    spots = [(grng.uniform(-10, 650), grng.uniform(172, 200)) for _ in range(150)]
    for step in range(6):
        m = Model()
        for i, (col, row) in enumerate(spots):
            if (i + step) % 6 < 2:
                yy = min(9000, 520 * 104 / (row - 168) - 520)
                p = lens.place(col, row, yy)
                q = 1.3 * (1 + (row - 170) / 16) / lens.depth(yy)
                m.ball(p, (q * 1.7, q, q * 0.42), foam, sides=7)
        glitter.append(m)
    st.actor("glitter", 9000, glitter, pace=9, depth=0.16)
    for i, (col, row, s, hull, sail_) in enumerate(((300, 175, 1.0, 0xC8402E, 0xFF8A2E), (394, 178, 1.25, 0x2A62B0, 0xFFD23A), (250, 172, 0.7, 0x8A5A36, 0xF04A6A))):
        yy = 520 * 104 / (row - 168) - 520
        st.actor(f"boat{i}", yy, [sailboat(lens.place(col, row, yy), s * 0.72 / lens.depth(yy), hull, sail_)], bob=(0.7, 150 + 30 * i), drift=(0.018, -0.014, 0.010)[i], haze=(0xBFEAFB, 0.12))

    # The ferry at the quay on the left, huts and parasols on the beach.
    y = 640
    d = lens.depth(y)
    boat = Model()
    chimney = ferry(boat, (106 - 320) / d, y, -13, 1.62)
    st.actor("ferry", y, [boat], bob=(0.8, 190), haze=(0xD0F2FA, 0.05))
    smoke(st, "steam", chimney + vec(0, 0, 4), Mat(0xFFFFFF, rough=1.0, glow=0.2), size=14, rise=92, drift=-64, count=8, haze=(0xD0F2FA, 0.05))

    y = 400
    mid = st.layer("mid", y, haze=(0xE4F6F0, 0.06))
    d = lens.depth(y)
    X = lambda col: (col - 320) / d
    base = -9
    for i, (col, c, e) in enumerate(((452, 0x2E9CE0, 0xFFFFFF), (488, 0xFF7A3A, 0xFFF4DC), (524, 0x3FBF7A, 0xFFFFFF), (560, 0xF04A7A, 0xFFF4DC))):
        x0, x1 = X(col) - 24, X(col) + 24
        block(mid, x0, x1, y - 24, y + 24, base, base + 58, Mat(e, rough=0.8))
        for q in range(4):
            block(mid, x0 + 3 + q * 12, x0 + 9 + q * 12, y - 25, y - 23, base, base + 58, Mat(c, rough=0.8))
        roof(mid, x0, x1, y - 24, y + 24, base + 58, 24, Mat(c, rough=0.8), over=5, rows=4, thick=2.2, along="y", gable=Mat(e, rough=0.8))
        block(mid, X(col) - 9, X(col) + 9, y - 26.5, y - 24, base, base + 40, Mat(darker(c, 0.72), rough=0.7))
        mid.ball(vec(X(col) + 6, y - 27.5, base + 20), 1.3, metal(0xF2C14E), sides=8)
        mid.lathe(Frame(vec(X(col), y - 30, base + 66), vec(1, 0, 0), vec(0, 0, 1), vec(0, -1, 0)), [(6.4, 0), (6.4, 1), (0.1, 1)], Mat(0xFFFFFF), sides=18)
    parasol(mid, (X(250), y - 60, base), 34, 52, Mat(0xF04030, rough=0.9), Mat(0xFFFFFF, rough=0.9))
    parasol(mid, (X(334), y - 10, base), 31, 48, Mat(0xFFC82E, rough=0.9), Mat(0x2E9CE0, rough=0.9), -0.2)
    parasol(mid, (X(408), y - 70, base), 32, 50, Mat(0x3FBF7A, rough=0.9), Mat(0xFFFFFF, rough=0.9), 0.18)
    for col, dy, c in ((238, -78, 0x2E9CE0), (322, -30, 0xF04A7A), (420, -88, 0xFFC82E)):
        fr = world((X(col), y + dy, base)).yawed(0.2)
        g = np.array([[fr.at(a, b, z_) for a, z_ in ((-26, 14), (-12, 3), (18, 3), (22, 0.5))] for b in (-7, 7)])
        mid.sheet(g, 1.6, Mat(c, rough=0.9), out=np.tile(vec(0, 0, 1), (2, 4, 1)))
    for col, dy, tall, lean, seed in ((24, 40, 176, 0.10, 3), (214, 60, 150, -0.16, 5), (612, -20, 190, -0.14, 8), (436, 90, 128, 0.12, 13)):
        palm(mid, X(col), y + dy, tall, lean, seed, z=base)

    # Quay rail, crates of fruit, a rowing boat pulled up on the sand.
    y = 150
    near = st.layer("near", y, haze=(0xE4F6F0, 0.02))
    d = lens.depth(y)
    X = lambda col: (col - 320) / d
    post, rope = Mat(0xA8683A, rough=0.85), Mat(0xF2DCA8, rough=0.9)
    cols = [-6, 40, 86, 132, 508, 554, 600, 646]
    for i, col in enumerate(cols):
        near.lathe(world((X(col), y, -9)), [(4.6, 0), (4.4, 38), (5.2, 38.6), (5.2, 42), (3.0, 45), (0.2, 45.6)], post, sides=14)
        c = Clay(0.5)
        for h in (26, 29):
            c.ring(vec(X(col), y, h), 4.7, 1.3, rope, axis=vec(0, 0, 1))
        near.clay(c)
    for a, b in zip(cols[:-1], cols[1:]):
        if b - a > 60:
            continue
        near.tube([vec(X(a), y - 3, 27), vec(X((a + b) / 2), y - 3, 18), vec(X(b), y - 3, 27)], 1.5, rope, sides=8)
    wood, trim = dusty(0xE0A860, 0xC08848, 0.2), Mat(0x9A6030, rough=0.8)
    for x, z_, s, yaw in ((X(18), 0, 25, 0.1), (X(47), 0, 23, -0.14), (X(30), 25, 20, 0.2), (X(592), 0, 26, -0.1), (X(624), 0, 23, 0.16)):
        crate(near, vec(x, y + 26, z_), s, wood, trim, yaw)
    for i in range(9):
        a = i * 0.7
        near.ball(vec(X(592) + 8.6 * math.cos(a) * (0.4 + 0.6 * (i % 2)), y + 24 + 6 * math.sin(a), 28 + 3.4 * (i % 3 == 0)), 4.6, Mat((0xFF9A2E, 0xFF7A1E)[i % 2], rough=0.5), sides=11)
    for i in range(7):
        a = i * 0.9
        near.ball(vec(X(624) + 6.4 * math.cos(a), y + 24 + 5 * math.sin(a), 25.5), (3.6, 3.6, 5.2), Mat((0xB8E04A, 0xFFE04A)[i % 2], rough=0.5), sides=10)
    barrel(near, (X(76), y + 26, 0), 12, 30, dusty(0xB87A44, 0x96602E, 0.2), Mat(0x5A6A8A, rough=0.4, metal=0.5))
    for i, (col, c, e) in enumerate(((112, 0xFF7A3A, 0xFFF4DC), (124, 0x2E9CE0, 0xFFD23A), (534, 0xF04A7A, 0xFFFFFF))):
        fr = world((X(col), y + 20, 30)).rolled(0.10 * (1 if i % 2 else -1)).pitched(0.06)
        near.ball(fr.o, (8.2, 1.7, 33), Mat(c, rough=0.35, spec=0.7), fr, sides=22)
        near.ball(fr.at(0, 0.6, 0), (3.0, 1.6, 31), Mat(e, rough=0.35, spec=0.7), fr, sides=16)
    st.actor("pennant", y - 4, [flag((X(132), y - 5, 66), 1.35, (0xF04030, 0xFFFFFF, 0x2E8CE0), step) for step in range(6)], pace=6)
    near.tube([vec(X(132), y - 4, 34), vec(X(132), y - 4, 68)], 0.9, Mat(0xFFFFFF), sides=7)

    yy = 300
    k = 1 / lens.depth(yy)
    spectators(st, [((c - 320) * k, who) for c, who in ((196, 10), (222, 2), (286, 4), (372, 7), (396, 9), (428, 0), (470, 6))], yy, z=-9, haze=(0xE4F6F0, 0.08))
    for i, (col, row, s, v) in enumerate(((120, 112, 1.5, 0.42), (360, 98, 1.25, 0.34), (520, 124, 1.0, -0.30))):
        yy = 900 + 200 * i
        p = lens.place(col, row, yy)
        fr = [gull(p, s / lens.depth(yy), step, 1 if v > 0 else -1) for step in range(4)]
        st.actor(f"gull{i}", yy, fr, pace=8 + i, drift=v, bob=(2.0, 170 + 40 * i), phase=i)

    # The face of the quay with the sea slapping against it.
    front = st.layer("front", -62, wide=760, depth=lens.depth(-62))
    wide = 430
    beam, pile = dusty(0xB87440, 0x9A5C30, 0.15), dusty(0x9A6236, 0x7A4A26, 0.15)
    block(front, -wide, wide, -66, -52, -11, 0.6, beam)
    for x in np.arange(-wide, wide, 31):
        block(front, x - 0.5, x + 0.5, -66.4, -65, -11, 0.6, Mat(0x5E3820))
        for q in (-11, 11):
            front.ball(vec(x + q, -66.4, -5), (1.5, 0.8, 1.5), Mat(0x4A5470, rough=0.4, metal=0.6), sides=9)
    for x in np.arange(-wide + 20, wide, 62):
        front.lathe(world((x, -58, -90)), [(8.2, 0), (8.2, 80)], pile, sides=16)
        c = Clay(0.8)
        for h in (-16, -19.5, -23):
            c.ring(vec(x, -58, h), 8.4, 2.0, rope, axis=vec(0, 0, 1))
        front.clay(c)
        for i in range(12):
            a = rng.uniform(-1.3, 1.3)
            front.ball(vec(x + 8.4 * math.sin(a), -58 - 8.4 * math.cos(a), -33 - rng.uniform(0, 12)), rng.uniform(1.0, 2.0), Mat((0xF0F0E4, 0xC8D0C8)[i % 2], rough=0.9), sides=7)
    block(front, -wide, wide, -50, -46, -90, -10, Mat(0x1A4A66, rough=0.9))
    sea_mat = Mat(0x22B4D0, rough=0.2, spec=0.9)
    tides = []
    for step in range(8):
        m = Model()
        a = 2 * PI * step / 8
        xs = np.linspace(-wide, wide, 180)
        top_ = np.array([-39 + 2.4 * math.sin(x * 0.06 + a) + 1.6 * math.sin(x * 0.13 - a) for x in xs])
        for dy, mat, lo, hi in ((-69, sea_mat, -90, 0.0), (-69.5, Mat(0x6FE6E4, rough=0.3), -6.2, -2.0), (-70, foam, -2.4, 0.2)):
            g = np.array([[vec(x, dy, (t + q) if q > -50 else q) for x, t in zip(xs, top_)] for q in (lo, hi)])
            m.sheet(g, 0.2, mat, out=np.tile(vec(0, -1, 0), (2, 180, 1)))
        tides.append(m)
    st.actor("tide", -63, tides, pace=9)
    return st
