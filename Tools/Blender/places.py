"""The scenes: what they share, Miller's Hill, and the command that renders them all.

    python places.py <out folder> all|mill,cove,fair,garden,frost,clock [quick] [only=layer,...]
"""
from stages import *
from crowd import person, stand, FOLK
from body import darker, cloth, leather, metal, fixed, glowing


def spectators(stage, spots, y, z=0.0, scale=1.0, detail=0.62, haze=None, pace=16):
    """People along a line: `spots` is a list of (x, who). They face the fight."""
    for i, (x, who) in enumerate(spots):
        aim = -0.45 if x > 60 else (0.45 if x < -60 else 0.0)       # look towards the middle
        frames, cheers = [], []
        for cheer in (False, True):
            for frame in (0, 1):
                f = person(who, stand(cheer, frame, turn_=PI / 2 - 0.25, look=PI / 2 - 0.35, seed=who + i), detail)
                m = Model()
                spin = world((x, y, z), scale).yawed(-aim if x > 0 else aim)
                m.moved(f.m, Frame(vec(x, y, z), spin.f, -spin.r, spin.u, scale))
                (cheers if cheer else frames).append(m)
        stage.actor(f"person{i}", y, frames, pace=pace + i % 3 * 3, cheers=cheers, phase=i % 2, haze=haze)


def smoke(stage, name, at, mat, size=9.0, rise=70.0, drift=24.0, count=8, y=None, pace=9, haze=None):
    """Puffs that climb and thin out."""
    frames = []
    for k in range(count):
        m = Model()
        for i in range(4):
            t = ((i + k / count) / 4) % 1.0
            r = size * (0.35 + 0.9 * t) * (1 - 0.75 * max(0, t - 0.6) / 0.4)
            p = np.asarray(at) + vec(drift * t * t + 3 * math.sin(t * 7), 0, rise * t)
            m.ball(p, (r, r, r * 0.92), mat, sides=14)
            m.ball(p + vec(r * 0.7, -r * 0.2, -r * 0.2), r * 0.66, mat, sides=12)
        frames.append(m)
    stage.actor(name, at[1], frames, pace=pace, haze=haze)


def great_clock(m, x, y, z, s, wall, trim, roof_, face, ink, lit=None):
    """Tollhaven's clock tower. It can be seen from everywhere."""
    w = 13 * s
    block(m, x - w, x + w, y - w, y + w, z, z + 100 * s, wall)
    for k in (0, 34, 66, 98):
        block(m, x - w * 1.14, x + w * 1.14, y - w * 1.14, y + w * 1.14, z + k * s, z + (k + 3.5) * s, trim)
    block(m, x - w * 1.18, x + w * 1.18, y - w * 1.18, y + w * 1.18, z + 100 * s, z + 132 * s, wall)
    block(m, x - w * 1.36, x + w * 1.36, y - w * 1.36, y + w * 1.36, z + 131 * s, z + 135 * s, trim)
    c = vec(x, y - w * 1.18, z + 116 * s)
    fr = Frame(c, vec(1, 0, 0), vec(0, 0, 1), vec(0, -1, 0), s)
    m.lathe(fr, [(12.6, 0), (12.6, 1.6), (11.0, 1.8), (11.0, 0.8), (0.1, 0.8)], trim, sides=30)
    m.lathe(fr, [(11.0, 0.9), (0.1, 1.0)], face, sides=30)
    for i in range(12):
        a = i * PI / 6
        d = vec(math.sin(a), 0, math.cos(a))
        m.tube([c + (d * 8.2 + vec(0, -1.6, 0)) * s, c + (d * 9.8 + vec(0, -1.6, 0)) * s], 0.55 * s, ink, sides=6)
    m.tube([c + vec(0, -1.8, 0) * s, c + vec(0, -1.8, 6.2) * s], 0.9 * s, ink, sides=6)
    m.tube([c + vec(0, -1.8, 0) * s, c + vec(-0.5, -1.8, 8.8) * s], 0.6 * s, ink, sides=6)
    pts = [(w * 1.42, 0), (w * 1.3, 4 * s), (w * 0.75, 20 * s), (w * 0.34, 44 * s), (0.2, 62 * s)]
    m.lathe(Frame(vec(x, y, z + 135 * s), unit(vec(1, 1, 0)), unit(vec(-1, 1, 0)), vec(0, 0, 1)), [(r * 1.2, h) for r, h in pts], roof_, sides=4)
    for sx in (-1, 1):
        m.lathe(world((x + sx * w * 1.2, y - w * 1.2, z + 135 * s)), [(3.6 * s, 0), (3.6 * s, 7 * s), (0.2, 19 * s)], roof_, sides=10)
    m.ball(vec(x, y, z + 198 * s), 1.8 * s, trim, sides=8)


# MARK: 1. Miller's Hill

def mill():
    """Early morning, green hills, a big windmill and the smell of bread."""
    lens = Lens(far=520, high=104)
    st = Stage("mill", lens, weather="petals")
    st.tint = (0xFFF4DC, 0.05)
    sky = bands([(0, 0x2F7FE0), (70, 0x55A8F0), (120, 0x9AD6F8), (160, 0xE2F4E8), (176, 0xFFF0C4), (320, 0xFFF0C4)])
    halo(sky, 92, 122, 190, 0xFFF6D0, 0.75, 1.8)
    disc(sky, 92, 122, 15, 0xFFFDF0)
    st.sky = sky

    def light():
        sc = bpy_scene(60)
        ambient(sc, 0xA8CEFF, 0x9AB070, 0.95)
        sun((-0.62, -0.62, 0.80), 0xFFF0CC, 4.2, 0.03)
        return sc
    st.lighting = light

    bark, plaster, timber = dusty(0x8A5A36), dusty(0xFFF4DC, 0xF0DCB4), Mat(0x8A5230, rough=0.8)
    stone = Paint(lambda n: (lambda c: (n.base(c[0]), n.bump(c[1], 0.6)))(n.brick(n.pos("xz", 1 / 9), 0xE8D8BC, 0xD2BC98, 0xA88C68, 1.0, 0.5, 0.04)), 0xE0D0B0, rough=0.9)
    red_tiles = dusty(0xE8583A, 0xC03E28, 0.08, rough=0.7)
    red_edge = Mat(0x9A3020, rough=0.8)
    leaves = [Mat(0x8ED24A, rough=0.9), Mat(0x5CB43C, rough=0.9), Mat(0x3A8A38, rough=0.9)]
    white_wood = Mat(0xFFF8E8, rough=0.7)
    glass = Mat(0x5AA8D8, rough=0.1, spec=1.0)
    straw = dusty(0xF2C85A, 0xD8A03A, 0.3, bump=0.5)

    # Clouds drift on their own.
    puff = Mat(0xFFFFFF, rough=1.0, glow=0.12)
    for i, (col, row, w, h) in enumerate(((70, 74, 150, 34), (300, 60, 210, 48), (520, 92, 130, 30), (650, 66, 170, 40))):
        y = 3400
        k = 1 / lens.depth(y)
        m = Model()
        cloud(m, lens.place(col, row, y), w * k, h * k, puff, seed=11 + i)
        st.actor(f"cloud{i}", y, [m], drift=0.035 + 0.012 * (i % 3), haze=(0xCFE8FF, 0.12))

    # Mountains, the harbour city and its clock, far away.
    y = 3000
    k = 1 / lens.depth(y)
    far = st.layer("far", y, haze=(0xBFE0F4, 0.42), depth=0.07)
    P = lambda col, row: lens.place(col, row, y)
    def alps(n):
        f = n.noise(n.solid(1 / 700), 1.0, 4, 0.6)
        rock = n.ramp(f, [(0.35, 0x6A80C8), (0.65, 0x8CA4E0)])
        line = n.math("ADD", n.height(), n.math("MULTIPLY", f, 260))
        n.base(n.mix(rock, 0xFFFFFF, n.ramp(n.math("DIVIDE", n.math("SUBTRACT", line, 300), 100), [(0.45, 0.0), (0.55, 1.0)])))
    peaks(far, y + 900, [((c - 320) * k * 1.35, (168 - r) * k * 1.35 + 104) for c, r in ((-60, 146), (0, 122), (60, 140), (110, 118), (170, 138), (240, 108), (300, 132), (350, 116), (410, 138), (470, 104), (540, 134), (590, 118), (650, 138), (700, 124))],
          Paint(alps, 0x8CA4E0, rough=1.0), base=60, thick=1000, seed=4)
    base = P(196, 166)
    town = [Mat(c, rough=0.9) for c in (0xF2D8C0, 0xE8C4B8, 0xD8D0E8, 0xF6E6C8)]
    tops = [Mat(c, rough=0.9) for c in (0xD86A52, 0xB85A78, 0x7A6AB8, 0xE08A4A)]
    rng = np.random.default_rng(5)
    for i in range(30):
        col = 120 + i * 5.4 + rng.uniform(-2, 2)
        if abs(col - 196) < 8:
            continue
        w, h = rng.uniform(4, 7.5) * k, rng.uniform(8, 21) * k
        p = P(col, 168)
        dy = rng.uniform(0, 160)
        block(far, p[0] - w / 2, p[0] + w / 2, y + dy, y + dy + w, 60, 104 + h, town[i % 4])
        roof(far, p[0] - w / 2, p[0] + w / 2, y + dy, y + dy + w, 104 + h, rng.uniform(4, 8) * k, tops[(i * 3) % 4], over=0.6 * k, rows=2, thick=0.4 * k, along="y", gable=town[i % 4])
    great_clock(far, P(196, 168)[0], y - 60, 100, 0.38 * k, town[3], town[0], tops[2], Mat(0xFFFBE8, glow=0.3), Mat(0x4A3A5A))

    # Rolling hills with fields.
    def fields(n):
        v = n.pos("xy", 1 / 260, 0.35)
        cell = n.cells(v, 1.6)
        c = n.ramp(cell.outputs["Color"], [(0.2, 0x7CC84A), (0.4, 0xF2D24A), (0.55, 0x5CB23E), (0.72, 0xA8D85A), (0.86, 0x8AC04E)], hard=True)
        rows = n.node("TexWave", wave_type="BANDS")
        n.link(n.pos("xy", 1 / 16, 0.6), rows.inputs["Vector"])
        rows.inputs["Scale"].default_value = 1.0
        c = n.mix(c, 0x3E8A34, n.math("MULTIPLY", rows.outputs[1], 0.28))
        n.base(c)
    y = 1500
    k = 1 / lens.depth(y)
    hills = st.layer("hills", y, haze=(0xBFE6E0, 0.22))
    z = lambda row: (168 - row) * k + 104
    X = lambda col: (col - 320) * k
    hill = Paint(fields, 0x7CC84A, rough=0.95)
    ridge(hills, y + 700, [(X(c), z(r)) for c, r in ((-60, 156), (40, 138), (150, 158), (260, 146), (380, 160), (500, 134), (600, 148), (720, 140))], hill, base=-3, thick=900)
    ridge(hills, y + 60, [(X(c), z(r)) for c, r in ((-60, 150), (60, 162), (190, 168), (330, 158), (450, 166), (560, 152), (720, 160))], hill, base=-3, thick=1000)
    dark_leaves = [leaves[1], leaves[2]]
    for i in range(46):
        col = rng.uniform(-10, 650)
        yy = y + rng.uniform(-300, 350)
        r = rng.uniform(13, 26)
        zz = np.interp(col, [-60, 60, 190, 330, 450, 560, 720], [z(150), z(162), z(168), z(158), z(166), z(152), z(160)]) - max(0, (y + 60 - yy) * 0.13) - 6
        hills.ball(vec(X(col), yy, zz + r * 0.8), (r, r, r * 1.15), dark_leaves[i % 2], sides=12)
    for col, row, s in ((410, 163, 1.0), (438, 165, 0.85), (72, 160, 1.05), (100, 163, 0.8)):
        yy = y - 330
        x = (col - 320) / lens.depth(yy)
        zz = (168 - row) / lens.depth(yy) + 104 - 14
        block(hills, x - 20 * s, x + 20 * s, yy, yy + 30 * s, zz - 20, zz + 26 * s, plaster)
        roof(hills, x - 20 * s, x + 20 * s, yy, yy + 30 * s, zz + 26 * s, 22 * s, red_tiles, over=4, rows=3, thick=1.6, gable=plaster)

    # A second mill, far off on its hill.
    yy = 1050
    col, foot = 560, 159
    x, zz = (col - 320) / lens.depth(yy), (168 - foot) / lens.depth(yy) + 104
    small = st.layer("far mill", yy, haze=(0xC8E8E0, 0.15))
    ridge(small, yy + 160, [((c - 320) / lens.depth(yy), (168 - r) / lens.depth(yy) + 104) for c, r in ((470, 178), (510, 168), (560, 159), (612, 164), (680, 172))], hill, base=-3, thick=300)
    small.lathe(world((x, yy, zz - 8)), [(21, 0), (14, 62), (15.5, 64), (15.5, 67), (12, 69), (7, 80), (0.2, 84)], plaster, sides=20)
    small.lathe(world((x, yy, zz + 58)), [(15.8, 0), (16.4, 4), (13, 8), (7.4, 20), (0.2, 25)], red_tiles, sides=20)
    st.actor("far sails", yy - 1, [sails(vec(x, yy - 20, zz + 62), 46, white_wood, timber, step / 10 * PI / 2) for step in range(10)], pace=6, haze=(0xC8E8E0, 0.12))

    # The ground, from the horizon to the edge of the fighting green.
    def meadow(n):
        v = n.pos("xy", 1 / 120)
        f = n.noise(v, 1.0, 5, 0.6)
        c = n.ramp(f, [(0.32, 0x4EA83A), (0.5, 0x74C648), (0.68, 0xA6DC5C)])
        path = n.math("ABSOLUTE", n.math("SUBTRACT", n.pos("xy", 1), 0))
        n.base(c)

    def green(n):
        v = n.pos("xy", 1 / 46, 0.0, (0.5, 0.0), 1.15)
        c = n.checker(v, 0x86D04E, 0x68BC44, 1.0)
        soft = n.noise(n.pos("xy", 1 / 30), 1.0, 4, 0.6)
        c = n.mix(c, 0xA4E060, n.math("MULTIPLY", soft, 0.35))
        # Worn to the soil where the fighters meet.
        g = n.node("NewGeometry")
        s = n.node("SeparateXYZ")
        n.link(g.outputs["Position"], s.inputs[0])
        ex = n.math("DIVIDE", s.outputs["X"], 210)
        ey = n.math("DIVIDE", n.math("ADD", s.outputs["Y"], 0), 62)
        d = n.math("SQRT", n.math("ADD", n.math("MULTIPLY", ex, ex), n.math("MULTIPLY", ey, ey)))
        d = n.math("ADD", d, n.math("MULTIPLY", n.math("SUBTRACT", n.noise(n.pos("xy", 1 / 26), 1.0, 4, 0.65), 0.5), 1.1))
        soil = n.ramp(n.noise(n.pos("xy", 1 / 14), 1.0, 4), [(0.35, 0xC89A5E), (0.65, 0xE2BC7E)])
        mask = n.ramp(d, [(0.86, 1.0), (0.96, 0.0)])
        n.base(n.mix(c, soil, mask))
        n.bump(soft, 0.25, 2.0)
    st.floor([(-62, 152, 0, Paint(green, 0x74C648, rough=0.95)), (152, 1500, -1.5, Paint(meadow, 0x74C648, rough=0.95))], -62, 1500)

    # The great mill, the bakery and trees.
    y = 420
    mid = st.layer("mid", y, haze=(0xD4EEE4, 0.13))
    d = lens.depth(y)
    X = lambda col: (col - 320) / d
    mx = X(468)
    mid.lathe(world((mx, y, -4)), [(60, 0), (58, 22), (60, 24), (60, 28), (55, 30), (40, 142), (44, 144), (44, 150), (38, 152)], plaster, sides=36)
    mid.lathe(world((mx, y, -4)), [(61, 0), (59, 23), (55, 24)], stone, sides=36)
    for h, r in ((62, 51.2), (104, 45.6)):
        mid.lathe(world((mx, y, h)), [(r - 1.0, 0), (r + 1.4, 0.6), (r + 0.8, 5), (r - 1.4, 5.6)], timber, sides=36)
    mid.lathe(world((mx, y, 144)), [(46, 0), (47, 4), (42, 14), (27, 36), (9, 52), (0.3, 57)], red_tiles, sides=36)
    mid.ball(vec(mx, y, 203), 4, metal(0xF2C14E), sides=12)
    for h, a in ((46, -0.45), (84, 0.12), (122, -0.35)):
        r = np.interp(h, [30, 142], [55, 40])
        px_, py = mx + math.sin(a) * r, y - math.cos(a) * r
        window(mid, px_, py + 1.5, h, 11, 16, glass, white_wood, (1, 1))
    block(mid, mx - 13, mx + 13, y - 62, y - 52, 0, 40, timber)
    mid.lathe(Frame(vec(mx, y - 63, 40), vec(1, 0, 0), vec(0, 0, 1), vec(0, -1, 0)), [(13, -10), (13, 1.5), (0.1, 1.5)], timber, sides=24)
    block(mid, mx - 10, mx + 10, y - 64, y - 60, 0, 38, Mat(0x3A8AC8, rough=0.6))
    mid.ball(vec(mx + 6.5, y - 65, 19), 1.4, metal(0xF2C14E), sides=8)
    # Sacks of flour by the door.
    sack = dusty(0xF4E8CC, 0xE0CCA0, 0.2)
    for dx, dz, s in ((26, 0, 1.0), (39, 0, 1.05), (32, 13, 0.95)):
        c = Clay(1.0)
        c.ball(vec(mx + dx, y - 66, dz + 8 * s), (8 * s, 6 * s, 8.5 * s), sack)
        c.ball(vec(mx + dx, y - 66, dz + 17 * s), (3.2 * s, 2.6 * s, 2.4 * s), sack, k=2)
        mid.clay(c)
    st.actor("sails", y - 60, [sails(vec(mx, y - 58, 146), 100, white_wood, timber, step / 12 * PI / 2) for step in range(12)], pace=5)

    # Bram's bakery.
    x0, x1 = X(64), X(188)
    block(mid, x0, x1, y - 30, y + 60, 0, 74, plaster)
    block(mid, x0 - 1, x1 + 1, y - 31.5, y - 28, 0, 14, stone)
    roof(mid, x0, x1, y - 30, y + 60, 74, 62, red_tiles, over=9, edge=red_edge, rows=8, thick=3, gable=plaster)
    for q in np.linspace(x0, x1, 6):
        block(mid, q - 2.2, q + 2.2, y - 32, y - 29, 12, 74, timber)
    block(mid, x0, x1, y - 32, y - 29, 70, 74, timber)
    block(mid, x0, x1, y - 32, y - 29, 40, 43, timber)
    warm = Mat(0xFFD27A, glow=0.9)
    for q in (0.10, 0.30):
        window(mid, mix(x0, x1, q), y - 31, 27, 24, 17, warm, white_wood, (2, 0), shutters=None)
    for q in (0.10, 0.30, 0.50, 0.70, 0.90):
        window(mid, mix(x0, x1, q), y - 31, 57, 18, 16, glass, white_wood, (1, 1), shutters=Mat(0x3A8AC8, rough=0.7))
    dx = mix(x0, x1, 0.62)
    block(mid, dx - 12, dx + 12, y - 33, y - 28, 0, 36, Mat(0x3A8AC8, rough=0.6))
    block(mid, dx - 14, dx + 14, y - 33.5, y - 28, 36, 39, white_wood)
    # A striped awning over the counter.
    for i in range(9):
        a, b = mix(x0 + 4, dx - 18, i / 9), mix(x0 + 4, dx - 18, (i + 1) / 9)
        poly(mid, [vec(a, y - 31, 41), vec(b, y - 31, 41), vec(b, y - 56, 31), vec(a, y - 56, 31)], Mat(0xE8483F if i % 2 == 0 else 0xFFFFFF, rough=0.8), vec(0, -0.4, 1))
        poly(mid, [vec(a, y - 56, 31), vec(b, y - 56, 31), vec(b, y - 56, 27), vec(a, y - 56, 27)], Mat(0xE8483F if i % 2 == 0 else 0xFFFFFF, rough=0.8), vec(0, -1, 0))
    block(mid, x0 + 4, dx - 18, y - 52, y - 32, 0, 17, timber)
    loaf = dusty(0xD89040, 0xB06A28, 0.3)
    for i in range(7):
        mid.ball(vec(mix(x0 + 10, dx - 24, i / 6), y - 46, 19.5), (6.2, 4.0, 3.6), loaf, sides=12)
    # Sign: a pretzel on an iron arm.
    p = vec(dx + 24, y - 44, 56)
    mid.tube([p + vec(0, 14, 9), p + vec(0, -4, 9)], 0.9, Mat(0x3A3040), sides=7)
    mid.lathe(Frame(p, vec(1, 0, 0), vec(0, 0, 1), vec(0, -1, 0)), [(10, -1.4), (10.8, -0.6), (10.8, 0.6), (10, 1.4), (0.1, 1.4)], Mat(0x3A8AC8, rough=0.5), sides=28)
    for a, b, c_ in (((-5, 2), (0, -5), (5, 2)), ((5, 2), (3, 6), (-3, -3)), ((-5, 2), (-3, 6), (3, -3))):
        mid.tube([p + vec(q[0], -2.2, q[1]) for q in (a, b, c_)], 1.35, loaf, sides=8)
    cx = mix(x0, x1, 0.86)
    block(mid, cx - 8, cx + 8, y + 2, y + 18, 90, 152, stone)
    block(mid, cx - 9.6, cx + 9.6, y + 0.4, y + 19.6, 150, 155, timber)
    smoke(st, "smoke", vec(cx, y + 10, 158), Mat(0xFFFFFF, rough=1.0, glow=0.15), size=11, rise=86, drift=46)
    for col, tall, crown, seed in ((12, 150, 46, 3), (236, 128, 40, 4), (282, 158, 48, 9), (352, 120, 38, 5), (400, 104, 30, 6), (585, 150, 48, 7), (634, 128, 42, 8)):
        tree(mid, X(col), y + (30 if col != 352 else 60), tall, crown, leaves, bark, seed=seed, puffs=80)

    # Fence, hay, sunflowers and a cart just behind the green.
    y = 214
    near = st.layer("near", y, haze=(0xD4EEE4, 0.06))
    d = lens.depth(y)
    X = lambda col: (col - 320) / d
    fence(near, X(-20), X(118), y, 26, white_wood, gap=17, rails=2, thick=2.4)
    fence(near, X(522), X(660), y, 26, white_wood, gap=17, rails=2, thick=2.4)
    for x, z_, s, yaw in ((X(66), 0, 1, 0.1), (X(96), 0, 1, -0.1), (X(81), 25, 1, 0.05)):
        c = Clay(1.1)
        fr = world((x, y + 26, z_ + 13 * s)).yawed(yaw)
        c.drum(fr.at(-14, 0, 0), fr.at(14, 0, 0), 13.5 * s, 13.5 * s, straw, round=2.5)
        near.clay(c)
        for t in (-7, 7):
            c = Clay(0.8)
            c.drum(fr.at(t - 1, 0, 0), fr.at(t + 1, 0, 0), 13.9 * s, 13.9 * s, Mat(0xB87A2E), round=0.4)
            near.clay(c)
    petals, seeds, stalk = Mat(0xFFC81E, rough=0.8), Mat(0x6A3A1E, rough=0.9), Mat(0x4E9A34, rough=0.8)
    for i, col in enumerate((2, 14, 25, 36, 128, 140, 512, 604, 616, 627, 638)):
        h = 44 + 9 * math.sin(i * 2.3)
        x = X(col)
        near.tube([vec(x, y - 6, 0), vec(x + 1.5, y - 6, h * 0.6), vec(x, y - 7, h)], 1.1, stalk, sides=7)
        for s in (-1, 1):
            near.ball(vec(x + s * 5, y - 6, h * (0.42 + 0.14 * s)), (5.2, 1.6, 2.4), stalk, world().rolled(0), sides=9)
        fr = Frame(vec(x, y - 9, h), vec(1, 0, 0), unit(vec(0, 0.35, 1)), unit(vec(0, -1, 0.35)))
        for a in np.linspace(0, 2 * PI, 14, endpoint=False):
            near.ball(fr.at(7.4 * math.cos(a), 7.4 * math.sin(a), 0), (3.0, 1.7, 0.7), petals, Frame(fr.o, unit(fr.f * math.cos(a) + fr.r * math.sin(a)), unit(-fr.f * math.sin(a) + fr.r * math.cos(a)), fr.u), sides=8)
        near.ball(fr.at(0, 0, 0.8), (5.0, 5.0, 1.8), seeds, fr, sides=14)
    # A hand cart full of pumpkins.
    cart, wheel = Mat(0xB0683A, rough=0.8), Mat(0x7A4226, rough=0.8)
    cx, cy = X(566), y - 4
    block(near, cx - 25, cx + 25, cy - 11, cy + 11, 16, 19, cart)
    for s in (-1, 1):
        block(near, cx - 26, cx + 26, cy + s * 11 - 1, cy + s * 11 + 1, 16, 28, cart)
        block(near, cx + s * 25 - 1, cx + s * 25 + 1, cy - 11, cy + 11, 16, 28, cart)
    for dx in (-14, 14):
        fr = Frame(vec(cx + dx, cy - 13.5, 11), vec(1, 0, 0), vec(0, 0, 1), vec(0, -1, 0))
        c = Clay(0.7)
        c.ring(fr.o, 9.6, 1.7, wheel, axis=fr.u)
        c.cone(fr.o - fr.u * 1.6, fr.o + fr.u * 1.6, 2.4, 2.4, wheel)
        near.clay(c)
        for a in np.linspace(0, PI, 4, endpoint=False):
            e = (fr.f * math.cos(a) + fr.r * math.sin(a)) * 9
            near.tube([fr.o - e, fr.o + e], 0.9, wheel, sides=6)
    near.tube([vec(cx - 25, cy - 8, 19), vec(cx - 46, cy - 8, 30)], 1.5, cart, sides=7)
    for i, (dx, dz) in enumerate(((-17, 0), (-3, 1), (12, 0), (-10, 10), (5, 11))):
        pumpkin(near, vec(cx + dx, cy, 25 + dz), 8.4 + (i % 2))
    for col, r in ((150, 13), (168, 10), (494, 12), (478, 9), (330, 8)):
        leafy(near, vec(X(col), y + 14, r * 0.5), r * 1.25, leaves, seed=int(col), puffs=40, squash=0.8)
    yy = 300
    k = 1 / lens.depth(yy)
    spectators(st, [((c - 320) * k, who) for c, who in ((206, 1), (232, 0), (258, 5), (386, 7), (412, 2), (437, 9))], yy, haze=(0xD4EEE4, 0.14))
    # Sheep that have seen better fights.
    wool, face_ = Mat(0xFFFDF6, rough=1.0), Mat(0x3A2E3A, rough=0.8)
    for i, (col, flip) in enumerate(((300, 1), (344, -1))):
        st.actor(f"sheep{i}", y + 6, [sheep(vec(X(col), y + 6, 0), wool, face_, flip, step) for step in (0, 0, 1, 2, 1, 0)], pace=11, phase=i * 3)

    # The cut edge of the hill, with roots and stones, along the bottom of the screen.
    front = st.layer("front", -62, wide=760, depth=lens.depth(-62))

    def soil(n):
        v = n.pos("xz", 1 / 40, 0, (0, 0), 1.6)
        f = n.noise(v, 1.0, 5, 0.6, 0.4)
        c = n.ramp(f, [(0.30, 0x7A4A2C), (0.48, 0x9A6238), (0.68, 0xB87A48)])
        layers = n.math("FRACT", n.math("MULTIPLY", n.math("ADD", n.height(), n.math("MULTIPLY", f, 9)), 1 / 13))
        n.base(n.mix(c, 0x5E3620, n.ramp(layers, [(0.0, 0.5), (0.14, 0.0)])))
        n.bump(f, 0.8, 3)
    wide = 430
    block(front, -wide, wide, -62, -40, -80, -1.5, Paint(soil, 0x9A6238, rough=0.95))
    tuft = [Mat(0x8EDC50, rough=0.9), Mat(0x5CB43C, rough=0.9)]
    rng = np.random.default_rng(8)
    c = Clay(1.3)
    for x in np.arange(-wide, wide, 7.0):
        drop = 6.5 + 4.5 * math.sin(x * 0.21) + 3.0 * math.sin(x * 0.53 + 1)
        c.cone(vec(x, -60, -0.6), vec(x + rng.uniform(-1, 1), -63, -max(2.5, drop * 0.72)), 4.4, 1.9, tuft[0], k=1.4)
    front.clay(c)
    grey = [Mat(0xD8C8B0, rough=0.9), Mat(0xB8A48C, rough=0.9), Mat(0xE8DCC8, rough=0.9)]
    for i in range(70):
        x, zz = rng.uniform(-wide, wide), rng.uniform(-52, -17)
        r = rng.uniform(2.0, 5.2)
        front.ball(vec(x, -62, zz), (r * 1.3, r * 0.7, r), grey[i % 3], world().rolled(rng.uniform(-0.6, 0.6)), sides=11)
    for i in range(170):
        x = rng.uniform(-wide, wide)
        h = rng.uniform(4, 9)
        front.tube([vec(x, -58, -1), vec(x + rng.uniform(-1, 1), -60, h * 0.6), vec(x + rng.uniform(-3, 3), -61, h)], [0.9, 0.7, 0.15], tuft[i % 2], sides=5)
    blooms = [Mat(c_, rough=0.8) for c_ in (0xFFFFFF, 0xFF6A8A, 0xFFD23A, 0x7A8AF8)]
    for i in range(46):
        x = rng.uniform(-wide, wide)
        h = rng.uniform(5, 8)
        front.tube([vec(x, -59, -1), vec(x, -61, h)], 0.4, tuft[1], sides=5)
        for a in np.linspace(0, 2 * PI, 5, endpoint=False):
            front.ball(vec(x + 1.7 * math.cos(a), -62, h + 1.7 * math.sin(a)), (1.25, 0.6, 1.25), blooms[i % 4], sides=7)
        front.ball(vec(x, -62.7, h), 1.0, blooms[2] if i % 4 != 2 else blooms[0], sides=7)
    return st


def sails(hub, r, cloth_, wood, angle):
    """Four sails on a hub, turned by `angle`."""
    m = Model()
    for q in range(4):
        a = angle + q * PI / 2
        d, s = vec(math.sin(a), 0, math.cos(a)), vec(math.cos(a), 0, -math.sin(a))
        m.tube([hub, hub + d * r], [r * 0.022, r * 0.013], wood, sides=8)
        w = r * 0.21
        grid = np.array([[hub + d * r * mix(0.24, 0.97, v) + s * w * u + vec(0, -1.0 - r * 0.03 * math.sin(PI * u) + r * 0.05 * (u - 0.5) * (1 - v), 0) for u in np.linspace(0.04, 1, 6)] for v in np.linspace(0, 1, 10)])
        m.sheet(grid, r * 0.006, cloth_, out=np.tile(vec(0, -1, 0), (10, 6, 1)))
        for v in np.linspace(0.24, 0.97, 7):
            m.tube([hub + d * r * v + vec(0, -r * 0.02, 0), hub + d * r * v + s * w * 1.04 + vec(0, -r * 0.02, 0)], r * 0.0085, wood, sides=6)
        m.tube([hub + d * r * 0.23 + s * w * 1.03 + vec(0, -r * 0.02, 0), hub + d * r * 0.98 + s * w * 1.03 + vec(0, -r * 0.02, 0)], r * 0.0085, wood, sides=6)
    c = Clay(r * 0.02)
    c.drum(hub + vec(0, r * 0.06, 0), hub + vec(0, -r * 0.05, 0), r * 0.062, r * 0.055, wood, round=r * 0.012)
    m.clay(c)
    m.ball(hub + vec(0, -r * 0.06, 0), r * 0.032, metal(0xF2C14E), sides=10)
    return m


def pumpkin(m, at, r):
    skin, stem = Mat(0xFF8A1E, rough=0.5), Mat(0x5E8A34, rough=0.8)
    c = Clay(r / 9)
    for a in np.linspace(0, 2 * PI, 8, endpoint=False):
        c.ball(at + vec(math.cos(a), math.sin(a), 0) * r * 0.42, (r * 0.58, r * 0.58, r * 0.78), skin, k=r * 0.05)
    m.clay(c)
    m.tube([at + vec(0, 0, r * 0.6), at + vec(r * 0.1, 0, r * 0.95), at + vec(r * 0.3, 0, r * 1.05)], r * 0.12, stem, sides=7)


def sheep(at, wool, dark, flip, step):
    m = Model()
    c = Clay(0.9)
    body_ = at + vec(0, 0, 15)
    golden = PI * (3 - math.sqrt(5))
    c.ball(body_, (12, 8.5, 8.5), wool)
    for i in range(34):
        z = 1 - 2 * (i + 0.5) / 34
        q = math.sqrt(1 - z * z)
        c.ball(body_ + vec(11 * q * math.cos(i * golden), 7.8 * q * math.sin(i * golden), 7.6 * z), 3.5, wool, k=0.8)
    m.clay(c)
    for dx, dy in ((-6, -4), (6, -4), (-6, 4), (6, 4)):
        m.tube([at + vec(dx, dy, 0), at + vec(dx, dy, 9)], 1.5, dark, sides=7)
    drop = (0, 5, 9)[step]
    h = body_ + vec(flip * 14, -3, 4 - drop)
    c = Clay(0.6)
    c.ball(h, (4.4, 3.5, 4.2), dark)
    c.ball(h + vec(flip * 3.6, -1, -1.4), (3.0, 2.6, 2.5), dark, k=1.2)
    for s in (-1, 1):
        c.ball(h + vec(-flip * 1.0, s * 3.8, 1.2), (1.4, 2.6, 1.1), dark, k=0.5)
    m.clay(c)
    m.ball(h + vec(-flip * 0.8, 0, 4.0), (3.6, 3.2, 2.3), wool, sides=12)
    m.ball(h + vec(flip * 2.0, -3.2, 0.8), 0.95, Mat(0xFFFFFF, glow=0.3), sides=8)
    m.ball(h + vec(flip * 2.4, -3.9, 0.7), 0.5, Mat(0x101010), sides=6)
    return m


def bpy_scene(samples):
    sc = fresh(1152, 576, samples, threads=int(os.environ.get("THREADS", 2)), fine=True)
    sc.render.use_persistent_data = False
    return sc


def scenes():
    from cove import cove
    from fair import fair
    from garden import garden
    from frost import frost
    from clockwork import clockwork
    return dict(mill=mill, cove=cove, fair=fair, garden=garden, frost=frost, clock=clockwork)


def main():
    SCENES = scenes()
    folder, names = sys.argv[1], sys.argv[2].split(",")
    quick = "quick" in sys.argv[3:]
    only = next((a[5:].split(",") for a in sys.argv[3:] if a.startswith("only=")), None)
    for name in (SCENES if names == ["all"] else names):
        t = time.time()
        import bpy
        bpy.ops.wm.read_factory_settings(use_empty=True)
        stage = SCENES[name]()
        sc = stage.lighting()
        if quick:
            sc.cycles.denoising_quality, sc.cycles.denoising_prefilter = "FAST", "NONE"
        shoot_stage(stage, sc, folder, int(os.environ.get("SAMPLES", 12 if quick else 64)), only)
        print(name, "done", round(time.time() - t, 1), "s", flush=True)


if __name__ == "__main__":
    # The scenes import this file by its name, so run it under that name too.
    import places
    places.main()
