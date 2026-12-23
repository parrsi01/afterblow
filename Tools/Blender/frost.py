"""5. Comet Peak: a frozen lake under the northern lights, an observatory and a long-tailed star."""
from places import *


def aurora(sky, seed, color, low, base, tall, strength):
    """Curtains of light that hang in folds."""
    h, w = sky.shape[:2]
    rng = np.random.default_rng(seed)
    x = np.arange(w) / DENSITY
    a, b, c = rng.uniform(0, 6, 3)
    edge = base + 13 * np.sin(x * 0.011 + a) + 7 * np.sin(x * 0.027 + b) + 3 * np.sin(x * 0.07 + c)
    folds = 0.55 + 0.45 * np.sin(x * 0.055 + 2.2 * np.sin(x * 0.013 + b)) * np.sin(x * 0.021 + c)
    rays = 0.78 + 0.22 * np.sin(x * 0.62 + 3 * np.sin(x * 0.05))
    yy = np.arange(h)[:, None] / DENSITY
    up = edge[None] - yy
    k = np.where(up >= 0, np.exp(-np.maximum(up, 0) / (tall * (0.6 + 0.6 * folds[None]))), np.exp(np.minimum(up, 0) / 2.2))
    k = np.clip(k * folds[None] * rays[None] * strength, 0, 1)
    top, bottom = [np.array([(v >> 16) & 255, (v >> 8) & 255, v & 255]) / 255 for v in (color, low)]
    t = np.clip(up / tall, 0, 1)[..., None]
    sky += k[..., None] * ((bottom * (1 - t) + top * t) - sky)


def comet(sky, column, row, long, angle):
    h, w = sky.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w] / DENSITY
    dx, dy = xx - column, yy - row
    c, s = math.cos(angle), math.sin(angle)
    along, across = dx * c + dy * s, -dx * s + dy * c
    for color, spread_, bend_, k in ((0x5CB8FF, 0.16, 0.0009, 0.65), (0xBFF0FF, 0.075, 0.0004, 0.8), (0xFFFFFF, 0.026, 0.0, 0.9)):
        width = 1.6 + along * spread_
        q = np.clip(1 - np.abs(across - bend_ * along ** 2) / np.maximum(width, 0.01), 0, 1) * np.clip(1 - along / long, 0, 1) ** 1.3 * (along > -1)
        col = np.array([(color >> 16) & 255, (color >> 8) & 255, color & 255]) / 255
        sky += (np.clip(q * 1.3, 0, 1) * k)[..., None] * (col - sky)
    halo(sky, column, row, 17, 0xE8FBFF, 0.95, 1.6)
    disc(sky, column, row, 4.2, 0xFFFFFF)


def snowman(m, x, y, z, s, step=0):
    snow_, coal = Mat(0xF8FBFF, rough=0.9), Mat(0x2A2238, rough=0.8)
    p = lambda a, b, c: vec(x + a * s, y + b * s, z + c * s)
    for h, r in ((8, 10), (22.5, 7.6), (33.5, 5.6)):
        m.ball(p(0, 0, h), r * s, snow_, sides=22)
    for a in (-1.9, 1.9):
        m.ball(p(a, -5.0, 35.2), 0.9 * s, coal, sides=8)
    m.tube([p(0, -5.2, 33.4), p(0.6, -11.5, 32.8)], [1.3 * s, 0.2 * s], Mat(0xFF8A1E, rough=0.6), sides=8)
    for h in (18.5, 22.5, 26.5):
        m.ball(p(0, -7.4, h), 0.95 * s, coal, sides=8)
    c = Clay(0.6 * s)
    c.ring(p(0, 0, 28.8), 5.2 * s, 1.9 * s, Mat(0xF0384E, rough=0.9), axis=vec(0, 0, 1))
    c.cone(p(3.4, -5.2, 28), p(4.6, -6.6, 19), 1.9 * s, 1.7 * s, Mat(0xF0384E, rough=0.9), k=1)
    m.clay(c)
    m.lathe(world(p(0, 0, 37.6), s), [(8.6, 0), (8.6, 1.2), (5.2, 1.6), (5.4, 10), (0.1, 10)], Mat(0x3A3068, rough=0.7), sides=20)
    m.lathe(world(p(0, 0, 37.6), s), [(5.5, 1.6), (5.5, 4)], Mat(0xF2C14E), sides=20)
    lift = (0, 5)[step]
    m.tube([p(-6.6, 0, 24), p(-14, -1, 28 + lift), p(-17, -1, 34 + lift)], [0.9 * s, 0.7 * s, 0.4 * s], Mat(0x6A4632), sides=6)
    m.tube([p(6.6, 0, 24), p(14, -1, 27 + lift), p(18, -1, 32 + lift)], [0.9 * s, 0.7 * s, 0.4 * s], Mat(0x6A4632), sides=6)


def snowy_roof(m, x0, x1, y0, y1, z, rise, wood, snow_, over=9.0):
    """A cabin roof under a deep soft blanket of snow, its gable to the viewer."""
    cx = (x0 + x1) / 2
    hx = (x1 - x0) / 2 + over
    for s in (-1, 1):
        a, b = vec(cx, 0, z + rise), vec(cx + s * hx, 0, z - over * rise / (hx - over))
        g = np.array([[vec(p[0], yy, p[2]) for yy in (y0 - over, y1 + over)] for p in (a, b)])
        m.sheet(g, 3.0, wood, out=np.tile(vec(s * 0.6, 0, 1), (2, 2, 1)))
    c = Clay(1.7)
    for s in (-1, 1):
        for t in np.linspace(0, 1, 9):
            p = mix(vec(cx, 0, z + rise + 3.5), vec(cx + s * hx * 0.96, 0, z - over * rise / (hx - over) + 5.0), t)
            r = 6.2 + 1.2 * math.sin(t * 9)
            c.cone(vec(p[0], y0 - over + 1, p[2]), vec(p[0], y1 + over, p[2]), r, r, snow_, k=4)
    m.clay(c)


def frost():
    lens = Lens(far=520, high=104)
    st = Stage("frost", lens, weather="snow")
    sky = bands([(0, 0x081238), (70, 0x102A66), (120, 0x1E4E92), (156, 0x3E86BC), (172, 0x7CC4DC), (320, 0x7CC4DC)])
    stars(sky, 340, 7, bottom=150, bright=1.05)
    aurora(sky, 3, 0x7A4CF0, 0x3CF0B0, 126, 34, 0.72)
    aurora(sky, 8, 0x3C6CF0, 0x5CFFD0, 104, 30, 0.60)
    comet(sky, 252, 116, 190, math.radians(-24))
    st.sky = sky
    st.tint = (0xC8E4FF, 0.12)

    def light():
        sc = bpy_scene(60)
        ambient(sc, 0x7CB8F0, 0x5A7AC0, 0.92)
        sun((-0.40, -0.62, 0.86), 0xE4F2FF, 2.7, 0.04)
        sun((0.6, 0.35, 0.35), 0x5CFFC8, 1.1, 0.2)
        return sc
    st.lighting = light
    rng = np.random.default_rng(14)

    y = 4600
    k = 1 / lens.depth(y)
    far = st.layer("far", y, haze=(0x5A9AD0, 0.30), depth=0.08)
    X, Z = lambda c: (c - 320) * k, lambda r: (168 - r) * k + 104
    def ice(n):
        f = n.noise(n.solid(1 / 700), 1.0, 4, 0.6)
        c = n.ramp(f, [(0.38, 0xDCEEFF), (0.62, 0xFFFFFF)])
        n.base(n.mix(0x4A6CB4, c, n.ramp(n.up(), [(0.18, 0.0), (0.40, 1.0)])))
    peaks(far, y + 700, [(X(c) * 1.2, Z(r)) for c, r in ((-60, 144), (10, 120), (70, 140), (150, 106), (220, 138), (300, 126), (360, 142), (440, 112), (510, 136), (590, 104), (660, 140), (720, 122))], Paint(ice, 0xDCEEFF, rough=1.0), base=30, thick=1100, seed=6)
    ridge(far, y - 700, [(X(c), Z(r)) for c, r in ((-60, 160), (60, 154), (180, 163), (320, 158), (460, 164), (600, 154), (720, 160))], Mat(0xA8CCF0, rough=1.0), base=30, thick=900)
    great_clock(far, X(338), y - 1300, 90, 0.30 * k, Mat(0x8AB0E0), Mat(0xDCEEFF), Mat(0x5A7CC4), Mat(0xFFF0B0, glow=1.6), Mat(0x2A3A6A))

    # The observatory on its shoulder of rock.
    y = 1500
    k = 1 / lens.depth(y)
    hill = st.layer("hill", y, haze=(0x6AA8D8, 0.16))
    X, Z = lambda c: (c - 320) * k, lambda r: (168 - r) * k + 104
    snow_, shade = Mat(0xF4FAFF, rough=0.95), Mat(0xBCD8F4, rough=0.95)
    def slope(n):
        f = n.noise(n.solid(1 / 130), 1.0, 5, 0.6)
        c = n.ramp(f, [(0.36, 0xCCE2F8), (0.58, 0xFFFFFF)])
        n.base(n.mix(0x5A74B0, c, n.ramp(n.up(), [(0.22, 0.0), (0.42, 1.0)])))
    drift_ = Paint(slope, 0xF4FAFF, rough=0.95)
    ridge(hill, y + 260, [(X(c), Z(r)) for c, r in ((-60, 152), (60, 158), (180, 166), (300, 164), (400, 152), (468, 141), (540, 143), (640, 154), (720, 150))], drift_, base=-60, thick=560, rough=5)
    ox, oy, oz = X(500), y - 20, Z(143) - 34
    white, trim, brass = Mat(0xF4F0FF, rough=0.6), Mat(0x8C94D8, rough=0.6), metal(0xF2C14E)
    fr = world((ox, oy, oz))
    hill.lathe(fr, [(74, 0), (74, 46), (80, 47), (80, 54), (70, 55)], white, sides=40)
    hill.lathe(fr, [(75, 0), (75, 8)], trim, sides=40)
    hill.lathe(fr, [(81, 48), (81, 53)], trim, sides=40)
    dome = Mat(0x5C86E0, rough=0.3, spec=0.8, metal=0.3)
    hill.lathe(fr, [(70 * math.cos(t), 55 + 66 * math.sin(t)) for t in np.linspace(0, PI / 2 - 0.02, 14)], dome, sides=40)
    for i in range(14):
        a = 2 * PI * i / 14
        hill.tube([fr.at(70.8 * math.cos(t) * math.cos(a), 70.8 * math.cos(t) * math.sin(a), 55 + 66.8 * math.sin(t)) for t in np.linspace(0, PI / 2 - 0.05, 9)], 1.3, trim, sides=6, samples=2)
    slot = -0.62
    def on(t, w):
        d_ = vec(math.sin(slot) * math.cos(t), -math.cos(slot) * math.cos(t), math.sin(t))
        side = vec(math.cos(slot), math.sin(slot), 0)
        return fr.o + vec(0, 0, 55) + d_ * vec(71.6, 71.6, 67.6) + side * w
    g = np.array([[on(t, w) for w in (-11, -4, 4, 11)] for t in np.linspace(0.12, 1.50, 14)])
    hill.sheet(g, 0.8, Mat(0xFFD880, glow=1.7), out=np.tile(vec(math.sin(slot), -math.cos(slot), 0.6), (14, 4, 1)))
    for w in (-12, 12):
        hill.tube([on(t, w) for t in np.linspace(0.08, 1.52, 10)], 2.3, white, sides=7, samples=2)
    base = fr.o + vec(0, 0, 74)
    aim = unit(vec(-0.62, -0.60, 0.62))
    for a, b, r0, r1, mat in ((20, 96, 11, 11, Mat(0xFFF6E4, rough=0.4)), (94, 104, 14, 14, brass), (30, 38, 12.6, 12.6, brass), (62, 68, 12.2, 12.2, brass)):
        c = Clay(1.4)
        c.drum(base + aim * a, base + aim * b, r0, r1, mat, round=1.0)
        hill.clay(c)
    for a in (-0.95, -0.35, 0.25, 0.85):
        px_, py = ox + 74 * math.sin(a), oy - 74 * math.cos(a)
        block(hill, px_ - 6, px_ + 6, py - 2.5, py + 4, oz + 18, oz + 38, Mat(0xFFD880, glow=1.5))
    c = Clay(4)
    c.ball(vec(ox, oy + 6, oz - 62), (168, 118, 72), snow_)
    c.ball(vec(ox - 96, oy + 20, oz - 70), (110, 90, 58), snow_, k=20)
    c.ball(vec(ox + 104, oy + 20, oz - 72), (112, 90, 60), snow_, k=20)
    for i in range(26):
        a = -1.9 + 3.8 * i / 25
        c.ball(vec(ox + 79 * math.sin(a), oy - 79 * math.cos(a), oz + 1), (13, 10, 9), snow_, k=8)
    hill.clay(c)
    pine_, dark_pine = Mat(0x2E7C6A, rough=0.9), Mat(0x1E5A5E, rough=0.9)
    for i in range(40):
        c_ = rng.uniform(-10, 650)
        if 440 < c_ < 560:
            continue
        yy = y + rng.uniform(-220, 60)
        gz = np.interp(c_, [-60, 60, 180, 300, 400, 468, 540, 640, 720], [Z(r) for r in (152, 158, 166, 164, 152, 141, 143, 154, 150)])
        pine(hill, X(c_), yy, rng.uniform(56, 88), rng.uniform(30, 40), dark_pine if i % 2 else pine_, snow_, seed=i, z=gz - max(0, (y + 260 - yy)) * 0.17 - 6, tiers=4)

    # Snowfield, and the lake frozen hard and swept for the fight.
    def field(n):
        f = n.noise(n.pos("xy", 1 / 90), 1.0, 5, 0.6)
        n.base(n.ramp(f, [(0.34, 0xB8D8F4), (0.55, 0xE8F4FF), (0.70, 0xFFFFFF)]))
        n.bump(f, 0.5, 8)

    def lake(n):
        g = n.node("NewGeometry")
        s = n.node("SeparateXYZ")
        n.link(g.outputs["Position"], s.inputs[0])
        x, y_ = s.outputs["X"], s.outputs["Y"]
        f = n.noise(n.pos("xy", 1 / 70, 0.3), 1.0, 5, 0.6, 0.6)
        c = n.ramp(f, [(0.30, 0x6CC4E8), (0.50, 0x9CE0F6), (0.70, 0xD0F6FF)])
        scratch = n.noise(n.pos("xy", 1 / 9, 0.5, (0, 0), 18.0), 1.0, 3, 0.5)
        c = n.mix(c, 0xFFFFFF, n.ramp(scratch, [(0.62, 0.0), (0.68, 0.6)]))
        scratch = n.noise(n.pos("xy", 1 / 9, -0.7, (3, 1), 18.0), 1.0, 3, 0.5)
        c = n.mix(c, 0xFFFFFF, n.ramp(scratch, [(0.63, 0.0), (0.69, 0.6)]))
        crack = n.cells(n.pos("xy", 1 / 110, 0.2), 1.0, feature="DISTANCE_TO_EDGE")
        c = n.mix(c, 0x4AA4D8, n.ramp(crack.outputs[0], [(0.010, 0.65), (0.022, 0.0)]))
        r_ = n.math("SQRT", n.math("ADD", n.math("MULTIPLY", x, x), n.math("MULTIPLY", y_, y_)))
        band = lambda a, b: n.math("MULTIPLY", n.math("GREATER_THAN", r_, a), n.math("LESS_THAN", r_, b))
        for mask, col, k_ in ((band(43, 58), 0x2E7CE0, 0.72), (band(17, 30), 0xF0425A, 0.72), (n.math("LESS_THAN", r_, 6), 0xFFFFFF, 0.9), (n.math("MULTIPLY", n.math("LESS_THAN", n.math("ABSOLUTE", y_), 1.3), n.math("GREATER_THAN", n.math("ABSOLUTE", x), 58)), 0xF0425A, 0.6)):
            c = n.mix(c, col, n.math("MULTIPLY", mask, k_))
        n.base(c)
    st.floor([(-62, 140, 0, Paint(lake, 0x9CE0F6, rough=0.10, spec=0.9)), (140, 1500, 3, Paint(field, 0xE8F4FF, rough=0.95))], -62, 1500)

    # A cabin with a fire inside, tall pines, a snowman.
    y = 400
    mid = st.layer("mid", y, haze=(0x8CC4E8, 0.07))
    d = lens.depth(y)
    X = lambda col: (col - 320) / d
    log, plank, amber = dusty(0xB8683A, 0x8E4A2A, 0.10), dusty(0x8A4A2E, 0x6A3422, 0.1), Mat(0xFFC45A, glow=1.9)
    x0, x1 = X(84), X(196)
    cx = (x0 + x1) / 2
    block(mid, x0, x1, y - 40, y + 50, 0, 62, plank)
    for h in np.arange(5, 62, 9.5):
        for a, b in ((x0 - 7, cx - 15), (cx + 15, x1 + 7)) if h < 50 else ((x0 - 7, x1 + 7),):
            mid.tube([vec(a, y - 42, h), vec(b, y - 42, h)], 5.2, log, sides=12, ends="flat")
    poly(mid, [vec(x0, y - 40, 62), vec(x1, y - 40, 62), vec(cx, y - 40, 118)], plank, vec(0, -1, 0))
    for h in np.arange(66, 110, 9.5):
        half = (118 - h) / 56 * (x1 - x0) / 2 - 3
        if half > 6:
            mid.tube([vec(cx - half, y - 42, h), vec(cx + half, y - 42, h)], 4.8, log, sides=12, ends="flat")
    block(mid, cx - 14, cx + 14, y - 47, y - 40, 3, 50, Mat(0x3E9AC8, rough=0.7))
    block(mid, cx - 8, cx + 8, y - 48.5, y - 46, 28, 43, amber)
    mid.ball(vec(cx + 10, y - 49, 22), 1.5, metal(0xF2C14E), sides=8)
    for q in (mix(x0, cx, 0.40), mix(cx, x1, 0.60)):
        window(mid, q, y - 47, 30, 20, 20, amber, Mat(0xFFFFFF, rough=0.7), (1, 1))
        c = Clay(0.9)
        c.cone(vec(q - 12, y - 51, 17.5), vec(q + 12, y - 51, 17.5), 2.8, 2.8, snow_)
        mid.clay(c)
    window(mid, cx, y - 47, 82, 15, 15, amber, Mat(0xFFFFFF, rough=0.7), (1, 1))
    snowy_roof(mid, x0, x1, y - 40, y + 50, 62, 58, plank, snow_)
    hx = mix(x0, x1, 0.80)
    stone = dusty(0x9A8CB0, 0x76688E, 0.12)
    block(mid, hx - 10, hx + 10, y, y + 20, 70, 136, stone)
    c = Clay(1.2)
    c.box(vec(hx, y + 10, 138), (12, 12, 4), snow_, round=3)
    mid.clay(c)
    smoke(st, "smoke", vec(hx, y + 10, 144), Mat(0xD8E8FF, rough=1.0, glow=0.15), size=11, rise=80, drift=40, haze=(0x8CC4E8, 0.06))
    for dx in (-10, 10):
        mid.tube([vec(x0 - 20 + dx * 0.3, y - 58, 0), vec(x0 - 16 + dx * 0.3, y - 48, 72)], 1.7, Mat((0xF0425A, 0xFFC83A)[dx > 0], rough=0.5), sides=7, flat=0.4)
    for col, dy, tall, wide_, seed in ((14, 20, 196, 84, 3), (52, 90, 150, 64, 4), (236, 80, 158, 66, 5), (274, 150, 122, 52, 6), (404, 130, 134, 56, 7), (560, 40, 200, 86, 8), (612, 90, 160, 70, 9), (650, 10, 186, 80, 10), (512, 140, 128, 54, 11)):
        pine(mid, X(col), y + dy, tall, wide_, pine_ if seed % 2 else dark_pine, snow_, seed=seed, z=2, tiers=6)
    logs = Mat(0xC87C4A, rough=0.9)
    for i, (dx, h) in enumerate(((0, 6), (11, 6), (22, 6), (5.5, 15.5), (16.5, 15.5), (11, 25))):
        mid.tube([vec(x1 + 18 + dx, y - 58, h), vec(x1 + 18 + dx, y - 30, h)], 5.4, logs, sides=12, ends="flat")
        mid.lathe(Frame(vec(x1 + 18 + dx, y - 58.4, h), vec(1, 0, 0), vec(0, 0, 1), vec(0, -1, 0)), [(4.6, 0), (0.1, 0.2)], Mat(0xF2C68C, rough=0.9), sides=14)

    # Lanterns on posts round the ice, and drifts pushed up by the shovels.
    y = 158
    near = st.layer("near", y)
    d = lens.depth(y)
    X = lambda col: (col - 320) / d
    iron, warm = Mat(0x3A3A6A, rough=0.6), Mat(0xFFD070, glow=2.3)
    for col in (30, 118, 522, 610):
        lamp_post(near, X(col), y - 4, 58, iron, warm, z=2)
        near.ball(vec(X(col), y - 4, 77), (5.2, 5.2, 2.2), snow_, sides=12)
        st.light((X(col), y, 66), 28, 0xFFB45A)
    wire, bright = Mat(0x2A2A50), [Mat(c, glow=2.4) for c in (0xFFD070, 0xFF6A7A, 0x7CE8FF, 0x8CFFA0)]
    for a, b in ((30, 118), (522, 610)):
        bulbs(near, (X(a), y - 4, 64), (X(b), y - 4, 64), 9, 9, bright, wire, size=2.1)
    c = Clay(2.0)
    for i in range(60):
        col = -20 + i * 11.6
        r = 7 + 4.5 * math.sin(i * 1.3) + rng.uniform(0, 3) + (5 if col < 130 or col > 510 else -2.5)
        c.ball(vec(X(col), y + 6 + rng.uniform(-4, 4), 0), (13, 10, max(4.0, r)), snow_, k=5)
    near.clay(c)
    snowman(near, X(560), y - 12, 6, 1.15)
    fr = world((X(76), y - 8, 6))
    for s in (-1, 1):
        near.tube([fr.at(-20, s * 6, 2.5), fr.at(14, s * 6, 2.5), fr.at(22, s * 6, 6), fr.at(22, s * 6, 11)], 1.2, Mat(0xF0425A, rough=0.5), sides=7)
        for x in (-12, 6):
            near.tube([fr.at(x, s * 6, 2.5), fr.at(x, s * 5, 9)], 1.0, Mat(0xC87C4A), sides=6)
    for i in range(4):
        near.tube([fr.at(-20, -7 + i * 4.6, 10), fr.at(17, -7 + i * 4.6, 10)], 2.1, Mat(0xF2B46A, rough=0.8), sides=7, flat=0.45)

    yy = 250
    k = 1 / lens.depth(yy)
    spectators(st, [((c - 320) * k, who) for c, who in ((208, 9), (234, 3), (260, 1), (386, 9), (412, 11), (438, 5))], yy, z=3, haze=(0x8CC4E8, 0.05))

    # The bank of the lake with ice hanging from it.
    front = st.layer("front", -62, wide=760, depth=lens.depth(-62))
    wide = 434
    block(front, -wide, wide, -62, -48, -90, 0.4, Paint(lambda n: n.base(n.ramp(n.math("ADD", n.math("MULTIPLY", n.height(), 1 / 60), n.math("MULTIPLY", n.noise(n.pos("xz", 1 / 30, 0, (0, 0), 3.0), 1.0, 4), 0.5)), [(-0.0, 0x1E5AA8), (0.12, 0x2E8CD0), (0.26, 0x8CDCF4)])), 0x5CB8E8, rough=0.15, spec=0.9))
    c = Clay(1.5)
    for x in np.arange(-wide, wide, 8.5):
        c.ball(vec(x, -62, 0.2 - rng.uniform(0, 2)), (8.4, 6.4, rng.uniform(3.4, 5.6)), snow_, k=3)
    front.clay(c)
    icicle = Mat(0xD8F6FF, rough=0.08, spec=1.0, glow=0.12)
    for x in np.arange(-wide, wide, 5.6):
        long = 5 + 9 * abs(math.sin(x * 0.17)) + rng.uniform(0, 8)
        front.tube([vec(x, -66, -2), vec(x + rng.uniform(-0.4, 0.4), -66, -2 - long)], [2.1, 0.15], icicle, sides=7)
    for i in range(46):
        x, z_ = rng.uniform(-wide, wide), rng.uniform(-50, -22)
        front.ball(vec(x, -62.4, z_), (rng.uniform(1, 3.4), 0.5, rng.uniform(0.8, 2.4)), Mat(0xC8F2FF, rough=0.3), sides=9)
    return st
