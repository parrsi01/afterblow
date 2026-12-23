"""4. Maple Garden: late autumn light, a red bridge over still water and leaves coming down."""
from places import *

MAPLE = (0xFF6A2A, 0xE8402A, 0xB82A2E)
AMBER = (0xFFC83A, 0xF59A28, 0xD0701E)
ROSE = (0xFF8A5A, 0xF0563A, 0xC03A3A)


def leaves_of(colors):
    return [Mat(c, rough=0.9) for c in colors]


def tiled(m, x0, x1, y0, y1, z, rise, mat, ridge_, lift=7.0, over=12.0, cols=26):
    """A hipped roof whose corners sweep upwards, with ribs of round tiles."""
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    hx, hy = (x1 - x0) / 2 + over, (y1 - y0) / 2 + over
    top = max(hx - hy, hx * 0.30)
    def at(side, u, v):
        # u runs along the eave from -1 to 1, v from the eave up to the ridge.
        curve_ = v ** 0.72
        corner = abs(u) ** 5 * lift * (1 - v) ** 2
        zz = z + rise * (0.18 * v + 0.82 * v ** 1.7) + corner
        if side in (0, 2):
            half = mix(hx, top, v)
            return vec(cx + u * half, cy + (-1 if side == 0 else 1) * hy * (1 - v), zz)
        half = hy * (1 - v)
        return vec(cx + (1 if side == 1 else -1) * mix(hx, top, v), cy + u * half, zz)
    for side, out in ((0, vec(0, -1, 0.6)), (1, vec(1, 0, 0.6)), (2, vec(0, 1, 0.6)), (3, vec(-1, 0, 0.6))):
        g = np.array([[at(side, u, v) for u in np.linspace(-1, 1, 21)] for v in np.linspace(0, 1, 9)])
        m.sheet(g, 1.6, mat, out=np.tile(out, (9, 21, 1)))
        if side in (0, 1, 3):
            n = cols if side == 0 else cols // 2
            for i in range(n + 1):
                u = -1 + 2 * i / n
                m.tube([at(side, u, v) + unit(out) * 0.9 for v in np.linspace(0, 0.97, 6)], 1.25, mat, sides=6, samples=2)
            m.tube([at(side, u, 0) + vec(0, 0, 0.4) for u in np.linspace(-1, 1, 15)], 1.7, ridge_, sides=7, samples=2)
    for s in (-1, 1):
        m.tube([at(0, s, v) + vec(0, 0, 1.4) for v in np.linspace(0, 1, 9)], 2.2, ridge_, sides=8, samples=2)
    m.tube([vec(cx - top * 1.04, cy, z + rise + 2), vec(cx + top * 1.04, cy, z + rise + 2)], 3.0, ridge_, sides=10)
    for s in (-1, 1):
        m.tube([vec(cx + s * top * 1.0, cy, z + rise + 2), vec(cx + s * top * 1.08, cy, z + rise + 9)], [3.0, 1.0], ridge_, sides=8)


def stone_lamp(m, x, y, z, s, stone, glow_):
    fr = world((x, y, z), s)
    m.lathe(fr, [(9, 0), (9, 3), (7, 5), (3.6, 7), (3.2, 24), (5, 27), (8.6, 29.5), (8.6, 32)], stone, sides=6)
    m.lathe(fr, [(5.0, 32), (5.0, 43)], glow_, sides=6)
    for i in range(6):
        a = PI / 3 * i
        m.tube([fr.at(5.6 * math.cos(a), 5.6 * math.sin(a), 31.5), fr.at(5.6 * math.cos(a), 5.6 * math.sin(a), 43.5)], 1.2 * s, stone, sides=6)
    m.lathe(fr, [(13.5, 42), (13.8, 44.5), (6.5, 49.5), (3.0, 51.5), (3.4, 54), (1.6, 58), (0.2, 60)], stone, sides=6)


def red_bridge(m, x, y, z, half, rise, deep):
    """An arched bridge crossing the picture."""
    red, dark, gold = Mat(0xF0402A, rough=0.45, spec=0.5), Mat(0x8E2420, rough=0.7), metal(0xF2C14E)
    arc_ = lambda u: vec(x + u * half, 0, z + rise * (1 - u * u))
    us = np.linspace(-1, 1, 31)
    g = np.array([[vec(arc_(u)[0], y + dy, arc_(u)[2]) for u in us] for dy in (-deep, deep)])
    m.sheet(g, 3.4, dusty(0xD88A4A, 0xB8683A, 0.1), out=np.tile(vec(0, 0, 1), (2, 31, 1)))
    for dy in (-deep, deep):
        g = np.array([[vec(arc_(u)[0], y + dy, arc_(u)[2] + h) for u in us] for h in (-7.5 , 1.8)])
        m.sheet(g, 2.4, red, out=np.tile(vec(0, -1, 0), (2, 31, 1)))
        for h, r in ((13, 1.3), (21, 1.8)):
            m.tube([vec(arc_(u)[0], y + dy, arc_(u)[2] + h) for u in np.linspace(-1, 1, 15)], r, red, sides=8, samples=3)
        for i, u in enumerate(np.linspace(-1, 1, 11)):
            p = vec(arc_(u)[0], y + dy, arc_(u)[2])
            tall = 27 if i % 5 == 0 else 21
            m.tube([p - vec(0, 0, 3), p + vec(0, 0, tall)], 2.3 if i % 5 == 0 else 1.5, red, sides=8)
            if i % 5 == 0:
                m.lathe(world(p + vec(0, 0, tall)), [(3.0, 0), (3.4, 2), (2.4, 5), (0.8, 7.5), (0.1, 8.5)], gold, sides=12)
    for u in (-0.42, 0.42):
        for dy in (-deep * 0.8, deep * 0.8):
            m.tube([vec(x + u * half, y + dy, z - 18), vec(x + u * half, y + dy, arc_(u)[2])], 2.6, dark, sides=8)


def fish(at, s, step, count=12):
    """A koi jumps; for the first drawings there is only the water."""
    m = Model()
    at = np.asarray(at, float)
    if step == 0:
        m.ball(at, 0.01, Mat(0xFFFFFF), sides=6)
        return m
    t = (step - 0.5) / (count - 1)
    x, z = (t - 0.5) * 40 * s, 30 * s * 4 * t * (1 - t) - 4 * s
    a = math.atan2(30 * 4 * (1 - 2 * t), 40)
    f = vec(math.cos(a), 0, math.sin(a))
    fr = Frame(at + vec(x, 0, z), f, vec(0, -1, 0), np.cross(vec(0, -1, 0), f), s)
    white, red = Mat(0xFFFFFF, rough=0.3, spec=0.8), Mat(0xFF5A1E, rough=0.3, spec=0.8)
    if z > -2 * s:
        m.ball(fr.o, (8.4 * s, 2.8 * s, 3.5 * s), white, fr, sides=14)
        m.ball(fr.at(2.4, 0.5, 0.8), (3.8 * s, 2.8 * s, 3.2 * s), red, fr, sides=12)
        m.ball(fr.at(-4.4, 0.5, 0.8), (2.6 * s, 2.3 * s, 2.6 * s), red, fr, sides=12)
        wag = 2.4 * math.sin(step * 1.8)
        for d in (-1, 1):
            m.tube([fr.at(-7.6, 0, 0), fr.at(-12, wag * 0.6, d * 1.8), fr.at(-15, wag, d * 4.4)], [1.5 * s, 1.4 * s, 0.3 * s], red, sides=6)
        m.tube([fr.at(0, 0, 3), fr.at(-3.4, 0, 6)], [1.3 * s, 0.3 * s], red, sides=6)
    drop = Mat(0xE8FFFF, rough=0.2, glow=0.25)
    for side, near in ((-1, t < 0.45), (1, t > 0.72)):
        if near:
            q = (t / 0.45) if side < 0 else (t - 0.72) / 0.28
            for i in range(7):
                b = -1.2 + 0.4 * i
                m.ball(at + vec(side * 20 + 9 * math.sin(b) * q, 0, 15 * math.cos(b) * 4 * q * (1 - q) * 0.9 - 2) * s, 1.5 * s * (1 - 0.6 * q), drop, sides=7)
    return m


def garden():
    lens = Lens(far=520, high=104)
    st = Stage("garden", lens, weather="leaves")
    sky = bands([(0, 0x4E9EDC), (60, 0x8CC4E4), (104, 0xF6DCB0), (140, 0xFFC890), (170, 0xFFB47A), (320, 0xFFB47A)])
    halo(sky, 430, 122, 200, 0xFFF4C8, 0.85, 1.7)
    disc(sky, 430, 122, 17, 0xFFFBE8)
    st.sky = sky
    st.tint = (0xFFD8A8, 0.10)
    st.mirror = True

    def light():
        sc = bpy_scene(60)
        ambient(sc, 0xC8D8F8, 0xE8A070, 0.92)
        sun((0.62, -0.52, 0.72), 0xFFDCA0, 4.0, 0.04)
        sun((-0.5, 0.5, 0.4), 0xFF9AB0, 0.8, 0.2)
        return sc
    st.lighting = light
    rng = np.random.default_rng(9)

    # Long thin clouds and blue hills standing in mist.
    puff = Mat(0xFFF0DC, rough=1.0, glow=0.2)
    for i, (col, row, w) in enumerate(((120, 104, 150), (330, 92, 190), (560, 108, 160))):
        y = 6000
        k = 1 / lens.depth(y)
        m = Model()
        for j in range(3):
            p = lens.place(col + (j - 1) * w * 0.24, row + (j % 2) * 5, y)
            m.ball(p, (w * k * (0.34 + 0.08 * j), 40, (3.6 + j) * k), puff, sides=22)
        st.actor(f"cloud{i}", y, [m], drift=0.02, haze=(0xFFD8B0, 0.2), depth=0.045)
    y = 4200
    k = 1 / lens.depth(y)
    far = st.layer("far", y, haze=(0xF8C8A8, 0.36), depth=0.08)
    X, Z = lambda c: (c - 320) * k, lambda r: (168 - r) * k + 104
    ridge(far, y + 1500, [(X(c) * 1.3, Z(r)) for c, r in ((-60, 134), (30, 116), (110, 132), (200, 104), (290, 128), (360, 112), (470, 136), (560, 118), (650, 134), (720, 126))], Mat(0x7A8ACC, rough=1.0), base=40, thick=900)
    ridge(far, y, [(X(c), Z(r)) for c, r in ((-60, 146), (60, 136), (170, 150), (280, 140), (400, 152), (520, 138), (640, 150), (720, 142))], dusty(0x9A86B8, 0x8A74A8, 0.003), base=40, thick=900)
    great_clock(far, X(286), y - 500, 104 + 4 * k, 0.36 * k, Mat(0xF6E0C8), Mat(0xE0B8A8), Mat(0xA85A5A), Mat(0xFFFBE8, glow=0.4), Mat(0x4A3A5A))
    # Woods in every shade of autumn, and a waterfall between them.
    y = 1700
    k = 1 / lens.depth(y)
    woods = st.layer("woods", y, haze=(0xFFD0A0, 0.24))
    X, Z = lambda c: (c - 320) * k, lambda r: (168 - r) * k + 104
    tops = [(-60, 146), (40, 134), (120, 142), (200, 154), (252, 150), (300, 158), (420, 156), (520, 142), (610, 136), (720, 146)]
    ridge(woods, y + 160, [(X(c), Z(r) - 30) for c, r in tops], dusty(0xC8743A, 0xA8583A, 0.02), base=-40, thick=500)
    tones = [[Mat(c, rough=0.95) for c in t] for t in (MAPLE, AMBER, ROSE, (0xA8C84A, 0x7CA83E, 0x5A8A3A))]
    for i in range(150):
        c = rng.uniform(-20, 660)
        yy = y + rng.uniform(-260, 160)
        base = np.interp(c, [a for a, _ in tops], [b for _, b in tops])
        r = rng.uniform(20, 38)
        zz = Z(base) - (y + 160 - yy) * 0.20 - 26
        t = tones[(0, 1, 2, 0, 1, 3)[rng.integers(6)]]
        p = vec(X(c), yy, zz + r)
        woods.ball(p, (r, r, r * 1.08), t[1], sides=12)
        for j in range(5):
            a, h = rng.uniform(0, 2 * PI), rng.uniform(-0.2, 0.8)
            woods.ball(p + vec(math.cos(a) * 0.7, -0.6 - 0.2 * h, h * 0.75) * r, r * rng.uniform(0.3, 0.46), t[0 if h > 0.25 else 2], sides=9)
    # A far pagoda.
    px_, base = X(150), Z(150)
    wall, tile_, cap = Mat(0xFFF0DC, rough=0.8), Mat(0x4A6A9A, rough=0.6), Mat(0x3A4A72, rough=0.6)
    for i in range(4):
        w = (40 - i * 6.4)
        z0 = base - 10 + i * 40
        block(woods, px_ - w * 0.62, px_ + w * 0.62, y - 300 - w * 0.6, y - 300 + w * 0.6, z0, z0 + 28, wall)
        for q in (-0.6, -0.2, 0.2, 0.6):
            block(woods, px_ + q * w - 1.6, px_ + q * w + 1.6, y - 302 - w * 0.6, y - 300 - w * 0.6, z0, z0 + 28, Mat(0xD8402E))
        tiled(woods, px_ - w * 0.62, px_ + w * 0.62, y - 300 - w * 0.6, y - 300 + w * 0.6, z0 + 26, 15, tile_, cap, lift=5, over=12, cols=12)
    woods.tube([vec(px_, y - 300, base + 160), vec(px_, y - 300, base + 206)], [2.2, 0.7], metal(0xF2C14E), sides=8)
    falls = []
    white, blue = Mat(0xFFFFFF, rough=0.6, glow=0.25), Mat(0xB8E4F8, rough=0.5, glow=0.1)
    fx, ftop, fbase = X(352), Z(136), Z(170)
    # A broken cliff with a notch in it for the water.
    crag = [dusty(0xB08A80, 0x8A6A6E, 0.03), dusty(0x9A7674, 0x765A66, 0.03)]
    for shade in (0, 1):
        c = Clay(5)
        for i in range(34):
            side = -1 if i % 2 else 1
            out = 26 + 104 * rng.random() ** 1.15
            tall = (ftop + 16 - fbase + 40) * (1 - (out / 150) ** 1.9) * rng.uniform(0.86, 1.04)
            half = rng.uniform(13, 21)
            if (i // 2) % 2 != shade:
                continue
            c.box(vec(fx + side * out, y - 318 + out * 0.30 + rng.uniform(-10, 10), fbase - 40 + tall / 2), (half, 24, tall / 2), crag[shade], world().yawed(rng.uniform(-0.5, 0.5)), round=8, k=5)
        if shade == 0:
            c.box(vec(fx, y - 300, (ftop - 8 + fbase - 40) / 2), (30, 24, (ftop - 8 - fbase + 40) / 2), crag[1], round=6, k=5)
        woods.clay(c)
    for i in range(16):
        side = -1 if i % 2 else 1
        out = 34 + 100 * rng.random()
        r = rng.uniform(12, 20)
        t = tones[i % 3]
        zz = fbase - 40 + (ftop + 16 - fbase + 40) * (1 - (out / 150) ** 1.9)
        p = vec(fx + side * out, y - 322 + out * 0.3, zz + r * 0.5)
        woods.ball(p, r, t[1], sides=11)
        for j in range(4):
            a = rng.uniform(0, 2 * PI)
            woods.ball(p + vec(math.cos(a) * 0.7, -0.6, 0.5 * math.sin(a) + 0.2) * r, r * 0.42, t[0 if j % 2 else 2], sides=8)
    for step in range(6):
        m = Model()
        for i in range(11):
            x = fx - 15 + 3 * i
            m.tube([vec(x, y - 334, ftop - 4), vec(x + math.sin(i) * 1.2, y - 340, (ftop + fbase) / 2), vec(x + math.sin(i * 2) * 2, y - 344, fbase - 34)], 2.0, blue if i % 2 else white, sides=6)
            for q in range(4):
                t = ((q + step / 6) / 4 + i * 0.37) % 1.0
                m.ball(vec(x + math.sin(i) * t, y - 347, mix(ftop - 4, fbase - 30, t)), (1.7, 1.0, 7), white, sides=7)
        for i in range(12):
            a = i * 0.9 + step
            m.ball(vec(fx - 22 + i * 4, y - 350, fbase - 30 + 5 * abs(math.sin(a))), 5.4, white, sides=9)
        falls.append(m)
    st.actor("falls", y - 340, falls, pace=6, haze=(0xFFD0A0, 0.16))

    # Water that mirrors everything, moss, and the stone terrace.
    def pond(n):
        w = n.noise(n.pos("xy", 1 / 120, 0, (0, 0), 7.0), 1.0, 4, 0.6, 0.3)
        c = n.ramp(w, [(0.36, 0x2A88A8), (0.52, 0x46B4C4), (0.70, 0x9CE4DC)])
        n.base(c)
        n.bump(w, 0.12, 1.0)

    def moss(n):
        f = n.noise(n.pos("xy", 1 / 40), 1.0, 5, 0.62)
        c = n.ramp(f, [(0.30, 0x6A8A34), (0.50, 0x94AE42), (0.70, 0xC4C658)])
        fallen = n.cells(n.pos("xy", 1 / 7), 1.0)
        pick = n.ramp(fallen.outputs["Color"], [(0.0, 0xE8402A), (0.35, 0xF59A28), (0.7, 0xFFC83A)], hard=True)
        spot = n.math("MULTIPLY", n.math("LESS_THAN", fallen.outputs["Distance"], 0.26), n.math("GREATER_THAN", n.noise(n.pos("xy", 1 / 60, 0.7), 1.0, 2), 0.46))
        n.base(n.mix(c, pick, spot))

    def terrace(n):
        g = n.node("NewGeometry")
        s = n.node("SeparateXYZ")
        n.link(g.outputs["Position"], s.inputs[0])
        x, y_ = s.outputs["X"], s.outputs["Y"]
        c, gap = n.brick(n.pos("xy", 1.0, 0, (13, 4)), 0xE8DCCC, 0xCCBCB0, 0x6E7A3A, wide=74, tall=34, gap=1.5, offset=0.5)
        f = n.noise(n.pos("xy", 1 / 24), 1.0, 5, 0.65)
        c = n.mix(c, 0xFFF6E6, n.ramp(f, [(0.56, 0.0), (0.72, 0.5)]))
        c = n.mix(c, 0xA8988E, n.ramp(f, [(0.28, 0.5), (0.42, 0.0)]))
        c = n.mix(c, 0x8CA03E, n.math("MULTIPLY", n.ramp(n.noise(n.pos("xy", 1 / 54, 0.4), 1.0, 4), [(0.60, 0.0), (0.68, 0.75)]), 1.0))
        # A great leaf in darker stone.
        r_ = n.math("SQRT", n.math("ADD", n.math("MULTIPLY", x, x), n.math("MULTIPLY", y_, y_)))
        ring_ = n.math("MULTIPLY", n.math("GREATER_THAN", r_, 56), n.math("LESS_THAN", r_, 61))
        a = n.math("ARCTAN2", y_, x)
        t = n.math("DIVIDE", n.math("PINGPONG", n.math("ADD", a, PI / 2), PI / 7), PI / 7)
        leaf = n.math("LESS_THAN", r_, n.math("ADD", 14, n.math("MULTIPLY", 36, n.math("POWER", n.math("SUBTRACT", 1.0, t), 1.4))))
        c = n.mix(c, 0xD8583A, n.math("MULTIPLY", n.math("MAXIMUM", ring_, leaf), n.math("MULTIPLY", n.math("SUBTRACT", 1.0, gap), 0.80)))
        fallen = n.cells(n.pos("xy", 1 / 8.5, 0.2), 1.0)
        pick = n.ramp(fallen.outputs["Color"], [(0.0, 0xF04A2A), (0.4, 0xF59A28), (0.75, 0xFFC83A)], hard=True)
        spot = n.math("MULTIPLY", n.math("LESS_THAN", fallen.outputs["Distance"], 0.24), n.math("GREATER_THAN", n.noise(n.pos("xy", 1 / 80, 0.9), 1.0, 2), 0.56))
        n.base(n.mix(c, pick, spot))
        n.bump(n.math("SUBTRACT", 1.0, gap), 0.5, 1.2)
    st.floor([(-62, 132, 0, Paint(terrace, 0xDCCCC0, rough=0.85)), (132, 250, -7, Paint(moss, 0x94AE42, rough=0.95)),
              (250, 1340, -14, Paint(pond, 0x4AA0AC, rough=0.10, spec=0.62))], -62, 1340)

    # Pavilion on the left, bridge on the right, maples leaning in.
    y = 430
    mid = st.layer("mid", y, haze=(0xFFD8A8, 0.10))
    d = lens.depth(y)
    X = lambda col: (col - 320) / d
    red, paper, stone = Mat(0xE8402A, rough=0.5, spec=0.5), Mat(0xFFF0C8, glow=0.55, rough=0.8), dusty(0xD8CCC0, 0xB0A49C, 0.05)
    x0, x1 = X(74), X(196)
    block(mid, x0 - 14, x1 + 14, y - 58, y + 58, -16, 6, stone)
    block(mid, x0 - 9, x1 + 9, y - 53, y + 53, 6, 11, dusty(0xC8844A, 0xA8683A, 0.1))
    for q in np.linspace(x0, x1, 5):
        for yy in (y - 44, y + 44):
            mid.lathe(world((q, yy, 11)), [(4.4, 0), (4.4, 3), (3.4, 4), (3.4, 74), (5.2, 78)], red, sides=12)
    block(mid, x0 - 4, x1 + 4, y - 47, y - 41, 78, 84, red)
    block(mid, x0 - 4, x1 + 4, y - 46, y - 42, 70, 73, red)
    for a, b in ((0, 1), (3, 4)):
        qs = np.linspace(x0, x1, 5)
        block(mid, qs[a] + 3.4, qs[b] - 3.4, y - 43, y - 41, 14, 68, paper)
        for t in np.linspace(0, 1, 5):
            q = mix(qs[a] + 3.4, qs[b] - 3.4, t)
            block(mid, q - 0.6, q + 0.6, y - 44, y - 42, 14, 68, Mat(0x7A3A2A))
        for h in (14, 27.5, 41, 54.5, 67):
            block(mid, qs[a] + 3.4, qs[b] - 3.4, y - 44, y - 42, h - 0.6, h + 0.6, Mat(0x7A3A2A))
    tiled(mid, x0, x1, y - 48, y + 48, 84, 44, Mat(0x3E6A9E, rough=0.55, spec=0.5), Mat(0x2C4A78, rough=0.55), lift=13, over=20, cols=30)
    for q in (mix(x0, x1, 0.25), mix(x0, x1, 0.75)):
        c = Clay(0.8)
        c.ball(vec(q, y - 52, 63), (6.6, 6.6, 8.4), Mat(0xFF8A3A, glow=0.9, rough=0.7))
        mid.clay(c)
        for h in (54.5, 71.5):
            mid.lathe(world((q, y - 52, h)), [(3.4, 0), (3.4, 1.8)], Mat(0x5A2A20), sides=10, caps=(True, True))
        mid.tube([vec(q, y - 52, 73), vec(q, y - 52, 80)], 0.5, Mat(0x5A2A20), sides=5)
    red_bridge(mid, X(462), y - 90, -8, 112, 40, 15)
    bark = dusty(0x7A4A3A, 0x5A3430, 0.1)
    for col, dy, tall, crown, cs, seed in ((20, 40, 170, 54, MAPLE, 3), (238, 90, 132, 44, AMBER, 4), (336, 130, 120, 40, ROSE, 5), (584, 60, 176, 58, MAPLE, 7), (652, 20, 150, 50, AMBER, 8), (392, 160, 110, 36, AMBER, 11)):
        tree(mid, X(col), y + dy, tall, crown, leaves_of(cs), bark, seed=seed, z=-10, lean=0.06 if col < 320 else -0.06, puffs=95)
    # Three of them stand on islets in the pond, with stones along the shore.
    shore, turf = np.random.default_rng(31), dusty(0xA0B848, 0x7E9A3C, 0.05)
    for col, dy, wide in ((238, 90, 62), (336, 130, 70), (392, 160, 58)):
        c, at = Clay(1.6), vec(X(col), y + dy, -15)
        c.ball(at, (wide, 27, 9), turf)
        for i in range(5):
            c.ball(at + vec(wide * shore.uniform(-0.8, 0.8), shore.uniform(-12, 10), 0), (wide * 0.36, 16, 8), turf, k=8)
        mid.clay(c)
        for i in range(9):
            a = PI + PI * (i + shore.uniform(0.1, 0.9)) / 9
            rock(mid, at + vec(wide * 1.02 * math.cos(a), 29 * math.sin(a), 0), shore.uniform(3.4, 6.8), stone, seed=i + 40)
        for i in range(16):
            a, q = shore.uniform(0, 2 * PI), shore.uniform(0.1, 0.8) ** 0.5
            mid.ball(at + vec(wide * q * math.cos(a), 24 * q * math.sin(a), 9.2 * math.sqrt(1 - q * q)), (2.6, 2.0, 0.7), leaves_of((MAPLE, AMBER)[i % 2])[i % 3], sides=6)
    # Reeds and lily pads.
    for i in range(26):
        yy = rng.uniform(262, 470)
        col = rng.choice([rng.uniform(210, 330), rng.uniform(350, 560)])
        x = (col - 320) / lens.depth(yy)
        mid.lathe(world((x, yy, -13.4)), [(0.1, 0.3), (rng.uniform(6, 10), 0.3)], Mat((0x5CA83E, 0x7CC04A)[i % 2], rough=0.6), sides=14)
        if i % 5 == 0:
            for a in np.linspace(0, 2 * PI, 7, endpoint=False):
                mid.ball(vec(x + 2.6 * math.cos(a), yy + 2.6 * math.sin(a), -9.6), (1.7, 1.7, 3.0), Mat(0xFFB0CC, rough=0.7), sides=7)
    st.actor("koi", 300, [fish((-34, 300, -13), 1.0, step) for step in range(12)] + [fish((0, 300, -13), 1.0, 0)] * 26, pace=4)

    # Stone lamps, bamboo rail and clipped bushes at the edge of the terrace.
    y = 176
    near = st.layer("near", y, haze=(0xFFD8A8, 0.02))
    d = lens.depth(y)
    X = lambda col: (col - 320) / d
    glow_ = Mat(0xFFD27A, glow=1.5)
    for col in (112, 528):
        stone_lamp(near, X(col), y, -7, 1.25, stone, glow_)
    st.light((X(112), y, 40), 26, 0xFFB45A)
    st.light((X(528), y, 40), 26, 0xFFB45A)
    cane, tie = Mat(0xD8C05A, rough=0.6), Mat(0x4A3A2A, rough=0.9)
    for a, b in ((-16, 92), (548, 656)):
        for x in np.arange(X(a), X(b), 9.5):
            near.tube([vec(x, y + 4, -7), vec(x, y + 4, 26)], 1.9, cane, sides=8)
        for h in (4, 18):
            near.tube([vec(X(a) - 2, y + 1.6, h), vec(X(b), y + 1.6, h)], 2.0, cane, sides=8)
            for x in np.arange(X(a), X(b), 19):
                near.ball(vec(x, y - 0.2, h), (1.5, 1.4, 2.4), tie, sides=7)
    green = [Mat(0xA8CC4A, rough=0.9), Mat(0x78A63A, rough=0.9), Mat(0x4E7E34, rough=0.9)]
    for col, r, cs in ((66, 17, None), (138, 13, ROSE), (22, 20, MAPLE), (574, 16, None), (500, 12, ROSE), (622, 21, AMBER), (156, 9, None), (484, 9, None)):
        leafy(near, vec(X(col), y - 14, -7 + r * 0.55), r * 1.2, leaves_of(cs) if cs else green, seed=int(col), puffs=60, squash=0.8)
    for col, s in ((186, 8), (454, 9), (172, 5.5), (470, 6)):
        rock(near, vec(X(col), y - 8, -6), s, stone, seed=int(col))
    yy = 236
    k = 1 / lens.depth(yy)
    spectators(st, [((c - 320) * k, who) for c, who in ((196, 8), (222, 3), (246, 6), (394, 11), (420, 0), (446, 4))], yy, z=-7, haze=(0xFFD8A8, 0.06))

    # The face of the terrace: fitted stones, moss and ferns.
    front = st.layer("front", -62, wide=760, depth=lens.depth(-62))
    wide = 434
    c = Clay(1.6)
    rows = ((-3.6, 9, 46), (-20, 22, 33), (-44, 24, 41), (-70, 26, 37))
    tones_ = [dusty(0xD8CCC0, 0xB4A8A0, 0.06), dusty(0xC4B4AC, 0xA0948E, 0.06), dusty(0xE4D8C8, 0xC0B4A8, 0.06)]
    j = 0
    for z_, h, w in rows:
        x = -wide - rng.uniform(0, 20)
        while x < wide:
            ww = w * rng.uniform(0.75, 1.3)
            c.box(vec(x + ww / 2, -56 + rng.uniform(-1, 1), z_), (ww / 2 - 0.9, 9, h / 2 - 0.9), tones_[j % 3], round=2.4)
            x += ww
            j += 1
    front.clay(c)
    block(front, -wide, wide, -61, -46, -90, 0.2, Mat(0x7C8C3E, rough=1.0))
    for x in np.arange(-wide, wide, 9):
        if rng.random() < 0.6:
            r = rng.uniform(2.6, 5.4)
            front.ball(vec(x, -63, rng.uniform(-2, 1.5)), (r * 1.7, 2.6, r * 0.6), green[rng.integers(2)], sides=9)
    for x in np.arange(-wide + 15, wide, 47):
        for i in range(9):
            a = -1.15 + 2.3 * i / 8
            tip = vec(x + 14 * math.sin(a), -70, -12 + 11 * math.cos(a) - 6 * abs(math.sin(a)))
            root = vec(x, -65, -16)
            front.tube([root, mix(root, tip, 0.5) + vec(0, -2, 3.6), tip], [1.6, 1.8, 0.2], green[i % 3], sides=6)
    for i in range(70):
        x = rng.uniform(-wide, wide)
        z_ = rng.choice([rng.uniform(0.8, 2.2), rng.uniform(-34, -8)])
        fr = world((x, -66.5, z_)).rolled(rng.uniform(-1, 1)).pitched(rng.uniform(-1.2, 1.2))
        mat = Mat((0xF04A2A, 0xF59A28, 0xFFC83A)[i % 3], rough=0.9)
        for a in (-1.0, 0, 1.0):
            front.ball(fr.at(1.8 * math.sin(a), 0, 1.8 * math.cos(a)), (0.95, 0.5, 2.1), mat, fr.pitched(a), sides=7)

    # Branches reaching in at the top corners, closer than the fighters.
    y = -150
    over = st.layer("branches", y, wide=760, over=True, depth=lens.depth(y))
    d = lens.depth(y)
    for col, row, reach, cs, s in ((-52, 66, 1, MAPLE, 1), (702, 60, -1, AMBER, 1)):
        root = lens.place(col, row, y)
        for i, (dx, dz) in enumerate(((66, -6), (52, -26), (38, 14))):
            tip = root + vec(reach * dx, 0, dz)
            over.tube([root, mix(root, tip, 0.5) + vec(0, 0, 4), tip], [2.6, 1.8, 0.6], Mat(0x5A3430, rough=0.9), sides=8)
            for j in range(44):
                t = rng.uniform(0.18, 1.12)
                q = mix(root, tip, t) + vec(rng.uniform(-9, 9), rng.uniform(-6, 6), rng.uniform(-9, 7))
                mat = Mat(cs[rng.integers(3)], rough=0.9)
                fr = world(q).rolled(rng.uniform(-0.5, 0.5)).pitched(rng.uniform(-0.9, 0.9) + PI * 0.9)
                for a in (-1.15, -0.55, 0, 0.55, 1.15):
                    k_ = 1 - 0.22 * abs(a)
                    over.ball(fr.at(2.5 * k_ * math.sin(a), 0, 2.5 * k_ * math.cos(a)), (0.95, 0.5, 2.7 * k_), mat, fr.pitched(a), sides=7)
    return st
