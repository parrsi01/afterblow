"""Things that stand in the background scenes, and the camera that looks at them.

Scenes use the same units as the fighters: x to the right, y away from the viewer, z up.
The fighters stand at y = 0 on a floor at z = 0. Every piece adds itself to a `Model`.
"""
from kit import *

PI = math.pi


# MARK: Painted surfaces

class Nodes:
    """A short way to write Blender shader nodes."""

    def __init__(self, tree, bsdf):
        self.t, self.bsdf = tree, bsdf

    def node(self, kind, **values):
        n = self.t.nodes.new("ShaderNode" + kind)
        for k, v in values.items():
            setattr(n, k, v)
        return n

    def link(self, a, b):
        self.t.links.new(a, b)

    def put(self, socket, value):
        if hasattr(value, "links") or hasattr(value, "is_output"):
            self.link(value, socket)
        else:
            socket.default_value = value

    def color(self, h):
        return (*linear(h), 1)

    def pos(self, plane="xy", scale=1.0, angle=0.0, shift=(0, 0), squash=1.0):
        """Position in the world, laid flat on one of the main planes."""
        g = self.node("NewGeometry")
        s = self.node("SeparateXYZ")
        self.link(g.outputs["Position"], s.inputs[0])
        c = self.node("CombineXYZ")
        for i, axis in enumerate(plane):
            self.link(s.outputs[axis.upper()], c.inputs[i])
        m = self.node("Mapping")
        self.link(c.outputs[0], m.inputs["Vector"])
        m.inputs["Scale"].default_value = (scale, scale * squash, scale)
        m.inputs["Rotation"].default_value = (0, 0, angle)
        m.inputs["Location"].default_value = (*shift, 0)
        return m.outputs[0]

    def solid(self, scale=1.0):
        g = self.node("NewGeometry")
        m = self.node("Mapping")
        self.link(g.outputs["Position"], m.inputs["Vector"])
        m.inputs["Scale"].default_value = (scale,) * 3
        return m.outputs[0]

    def up(self):
        """1 where the surface faces the sky, 0 where it faces sideways, -1 below."""
        g = self.node("NewGeometry")
        s = self.node("SeparateXYZ")
        self.link(g.outputs["Normal"], s.inputs[0])
        return s.outputs["Z"]

    def height(self):
        g = self.node("NewGeometry")
        s = self.node("SeparateXYZ")
        self.link(g.outputs["Position"], s.inputs[0])
        return s.outputs["Z"]

    def noise(self, vector, scale=1.0, detail=3.0, rough=0.5, warp=0.0):
        n = self.node("TexNoise")
        self.link(vector, n.inputs["Vector"])
        n.inputs["Scale"].default_value, n.inputs["Detail"].default_value = scale, detail
        n.inputs["Roughness"].default_value, n.inputs["Distortion"].default_value = rough, warp
        return n.outputs[0]

    def cells(self, vector, scale=1.0, feature="F1", jitter=1.0):
        n = self.node("TexVoronoi", feature=feature)
        self.link(vector, n.inputs["Vector"])
        n.inputs["Scale"].default_value = scale
        n.inputs["Randomness"].default_value = jitter
        return n

    def ramp(self, fac, stops, hard=False):
        n = self.node("ValToRGB")
        self.put(n.inputs[0], fac)
        r = n.color_ramp
        if hard:
            r.interpolation = "CONSTANT"
        while len(r.elements) < len(stops):
            r.elements.new(0.5)
        for e, (at, c) in zip(r.elements, stops):
            e.position = at
            e.color = self.color(c) if isinstance(c, int) else (c, c, c, 1)
        return n.outputs[0]

    def mix(self, a, b, fac, blend="MIX"):
        n = self.node("Mix", data_type="RGBA", blend_type=blend)
        ins = [i for i in n.inputs if i.enabled]
        self.put(ins[0], fac)
        self.put(ins[1], self.color(a) if isinstance(a, int) else a)
        self.put(ins[2], self.color(b) if isinstance(b, int) else b)
        return [o for o in n.outputs if o.enabled][0]

    def math(self, op, a, b=0.0, c=None):
        n = self.node("Math", operation=op)
        self.put(n.inputs[0], a)
        self.put(n.inputs[1], b)
        if c is not None:
            self.put(n.inputs[2], c)
        return n.outputs[0]

    def brick(self, vector, a, b, mortar, wide=1.0, tall=0.5, gap=0.03, offset=0.5, bias=0.0, every=2):
        n = self.node("TexBrick", offset=offset, offset_frequency=every)
        self.link(vector, n.inputs["Vector"])
        for name, c in (("Color1", a), ("Color2", b), ("Mortar", mortar)):
            self.put(n.inputs[name], self.color(c) if isinstance(c, int) else c)
        n.inputs["Scale"].default_value = 1.0
        n.inputs["Mortar Size"].default_value = gap
        n.inputs["Mortar Smooth"].default_value = 0.2
        n.inputs["Bias"].default_value = bias
        n.inputs["Brick Width"].default_value, n.inputs["Row Height"].default_value = wide, tall
        return n.outputs["Color"], n.outputs[1]

    def checker(self, vector, a, b, scale=1.0):
        n = self.node("TexChecker")
        self.link(vector, n.inputs["Vector"])
        n.inputs["Color1"].default_value, n.inputs["Color2"].default_value = self.color(a), self.color(b)
        n.inputs["Scale"].default_value = scale
        return n.outputs[0]

    def base(self, color):
        self.put(self.bsdf.inputs["Base Color"], color)

    def bump(self, height, strength=0.5, distance=1.0):
        n = self.node("Bump")
        n.inputs["Strength"].default_value, n.inputs["Distance"].default_value = strength, distance
        self.link(height, n.inputs["Height"])
        self.link(n.outputs[0], self.bsdf.inputs["Normal"])

    def glow(self, color, strength):
        self.put(self.bsdf.inputs["Emission Color"], color)
        self.put(self.bsdf.inputs["Emission Strength"], strength)


class Paint(Mat):
    """A surface whose colour is worked out by `build(nodes)`."""

    def __init__(self, build, color=0x808080, **more):
        super().__init__(color, **more)
        self.build = build

    def key(self):
        return ("paint", id(self))


def dusty(color, other=None, scale=0.05, amount=0.18, rough=0.85, plane=None, bump=0.0, **more):
    """One colour with a little life in it."""
    from body import darker
    other = other if other is not None else darker(color, 1 - amount)

    def build(n):
        f = n.noise(n.solid(1.0), scale, 4, 0.6)
        n.base(n.ramp(f, [(0.36, other), (0.62, color)]))
        if bump:
            n.bump(n.noise(n.solid(1.0), scale * 6, 3), bump, 1.0)
    return Paint(build, color, rough=rough, **more)


# MARK: Camera and layers

class Lens:
    """Looks straight ahead from `far` units in front of the fighters and `high` above the floor."""

    def __init__(self, far=520.0, high=104.0, floor_row=272, tall=320):
        self.far, self.high, self.floor_row, self.tall = far, high, floor_row, tall

    @property
    def horizon(self):
        return self.floor_row - self.high

    def depth(self, y):
        """How fast something `y` units behind the fighters slides past when they walk."""
        return self.far / (self.far + y)

    def at_row(self, row):
        return (row - self.horizon) / self.high

    def y_of(self, depth):
        return self.far / depth - self.far

    def spot(self, p):
        """Where a point lands on the stage picture, 640 wide with x = 0 in the middle."""
        d = self.depth(p[1])
        return 320 + p[0] * d, self.floor_row - ((p[2] - self.high) * d + self.high)

    def place(self, column, row, y):
        """The point at depth y that lands on this spot of the stage picture."""
        d = self.depth(y)
        return vec((column - 320) / d, y, (self.floor_row - row - self.high) / d + self.high)

    def camera(self, sc, wide=640.0, tall=None, density=1.8):
        import bpy
        tall = tall or self.tall
        for ob in [o for o in bpy.data.objects if o.type == "CAMERA"]:
            bpy.data.objects.remove(ob)
        data = bpy.data.cameras.new("cam")
        data.sensor_fit, data.sensor_width = "HORIZONTAL", 36
        data.lens = self.far * 36 / wide
        data.shift_y = (self.horizon - tall / 2) / wide
        data.clip_start, data.clip_end = 10, 60000
        ob = bpy.data.objects.new("cam", data)
        ob.location = (0, -self.far, self.high)
        ob.rotation_euler = (PI / 2, 0, 0)
        sc.collection.objects.link(ob)
        sc.camera = ob
        sc.render.resolution_x, sc.render.resolution_y = int(round(wide * density)), int(round(tall * density))
        return ob


# MARK: Nature

def scatter(count, seed):
    return np.random.default_rng(seed).random((count, 4))


def cloud(m, at, wide, tall, mat, seed=1, cell=None):
    """A heap of soft balls with a flat underside."""
    rng = np.random.default_rng(seed)
    c = Clay(cell or wide / 70)
    n = 9
    for i in range(n):
        t = (i + 0.5) / n * 2 - 1
        r = tall * (0.34 + 0.34 * (1 - t * t)) * rng.uniform(0.8, 1.15)
        c.ball(at + vec(t * wide * 0.42, rng.uniform(-0.1, 0.1) * wide, r * 0.55 + rng.uniform(0, 0.1) * tall), (r * 1.25, r, r), mat, k=tall * 0.10)
    for i in range(7):
        t = rng.uniform(-0.55, 0.55)
        r = tall * rng.uniform(0.22, 0.36)
        c.ball(at + vec(t * wide * 0.5, -rng.uniform(0.02, 0.14) * wide, tall * rng.uniform(0.35, 0.8)), (r * 1.15, r, r), mat, k=tall * 0.08)
    c.box(at + vec(0, 0, -tall), (wide, wide, tall), None, round=1, k=tall * 0.10, op=CUT)
    m.clay(c)


def leafy(m, at, r, mats, seed=1, squash=0.85, puffs=70, size=0.26):
    """A crown of leaves: many small puffs over a big soft ball."""
    rng = np.random.default_rng(seed)
    m.ball(at, (r * 0.84, r * 0.84, r * 0.84 * squash), mats[-1], sides=18)
    golden = PI * (3 - math.sqrt(5))
    for i in range(puffs):
        z = 1 - 1.75 * (i + 0.5) / puffs
        q = math.sqrt(max(0, 1 - z * z))
        a = i * golden + rng.uniform(-0.2, 0.2)
        k = rng.uniform(0.84, 1.03)
        d = vec(q * math.cos(a), q * math.sin(a), z * squash)
        s = r * size * rng.uniform(0.75, 1.25)
        light = 0 if z + rng.uniform(-0.35, 0.35) > 0.35 else (1 if z + rng.uniform(-0.3, 0.3) > -0.2 else 2)
        m.ball(at + d * r * k, (s, s, s * 0.8), mats[min(light, len(mats) - 1)], sides=9)


def tree(m, x, y, tall, crown, leaves, bark, seed=1, z=0.0, lean=0.0, puffs=70, blobs=3):
    rng = np.random.default_rng(seed)
    top = vec(x + lean * tall, y, z + tall * 0.62)
    m.tube([vec(x - lean * 4, y, z - 3), vec(x + lean * tall * 0.4, y, z + tall * 0.3), top], [tall * 0.055, tall * 0.036, tall * 0.026], bark, sides=10)
    for i in range(3):
        a = rng.uniform(0, 2 * PI)
        m.tube([mix(vec(x, y, z), top, 0.72), top + vec(math.cos(a), 0.4 * math.sin(a), 0.5) * crown * 0.6], [tall * 0.02, tall * 0.008], bark, sides=7)
    spots = [(0, 0, 0.12, 1.0)] if blobs == 1 else [(-0.55, 0.1, -0.08, 0.72), (0.55, 0.1, -0.02, 0.74), (0.02, -0.1, 0.42, 0.86), (0.1, 0.3, -0.1, 0.7)][:blobs + 1]
    for i, (dx, dy, dz, k) in enumerate(spots):
        leafy(m, top + vec(dx, dy, dz + 0.25) * crown, crown * k, leaves, seed * 7 + i, puffs=puffs)


def pine(m, x, y, tall, wide, green, snow=None, bark=None, seed=1, z=0.0, tiers=5):
    rng = np.random.default_rng(seed)
    bark = bark or Mat(0x5A3A2A)
    m.tube([vec(x, y, z - 2), vec(x, y, z + tall * 0.25)], [tall * 0.035, tall * 0.03], bark, sides=8)
    sides = 22
    for i in range(tiers):
        t = i / tiers
        low, high = z + tall * (0.12 + 0.80 * t), z + tall * (0.12 + 0.80 * t) + tall * 0.34 * (1 - 0.45 * t)
        r = wide * 0.5 * (1 - t) ** 0.85 + wide * 0.05
        turn_ = rng.uniform(0, 1)
        rings = []
        for k, (rr, zz) in enumerate(((0.55, low + tall * 0.02), (1.0, low), (0.62, mix(low, high, 0.36)), (0.28, mix(low, high, 0.7)), (0.02, high))):
            ring = []
            for s in range(sides):
                a = 2 * PI * (s + turn_) / sides
                jag = (1.10 if s % 2 else 0.84) if k == 1 else (1.03 if s % 2 else 0.95)
                drop = (-tall * 0.018 if s % 2 else tall * 0.012) if k == 1 else 0
                ring.append(vec(x + math.cos(a) * r * rr * jag, y + math.sin(a) * r * rr * jag, zz + drop))
            rings.append(ring)
        m.loft(rings, green, caps=(True, False))
        if snow is not None:
            rings = []
            for k, (rr, u) in enumerate(((0.80, 0.16), (0.90, 0.13), (0.62, 0.40), (0.29, 0.73), (0.03, 1.04))):
                ring = []
                for s in range(sides):
                    a = 2 * PI * (s + turn_) / sides
                    jag = (1.10 if s % 2 else 0.80) if k == 1 else 1.04
                    ring.append(vec(x + math.cos(a) * r * rr * jag, y + math.sin(a) * r * rr * jag, mix(low, high, u) + tall * 0.008))
                rings.append(ring)
            m.loft(rings, snow, caps=(False, False))


def rock(m, at, size, mat, seed=1, cell=None, flat=0.7):
    rng = np.random.default_rng(seed)
    c = Clay(cell or size / 14)
    for i in range(5):
        d = rng.uniform(-0.45, 0.45, 3) * size
        d[2] = abs(d[2]) * 0.5
        fr = world(at + d).yawed(rng.uniform(0, 3)).pitched(rng.uniform(-0.3, 0.3)).rolled(rng.uniform(-0.3, 0.3))
        c.box(fr.o, np.array([rng.uniform(0.35, 0.62), rng.uniform(0.35, 0.6), rng.uniform(0.35, 0.6) * flat]) * size, mat, fr, round=size * 0.14, k=size * 0.06)
    m.clay(c)


def peaks(m, y, points, mat, base=0.0, thick=400.0, seed=1, steps=8, rows=14, rough=0.16):
    """Mountains with real faces: a ridge line that breaks up on its way down."""
    rng = np.random.default_rng(seed)
    p = np.array(points, float)
    n = (len(p) - 1) * steps + 1
    at = np.linspace(0, len(p) - 1, n)
    xs, tops = np.interp(at, np.arange(len(p)), p[:, 0]), np.interp(at, np.arange(len(p)), p[:, 1])
    tall = max(tops) - base
    tops = tops + rng.normal(0, 1, n) * tall * rough * 0.22
    grid = np.zeros((rows, n, 3))
    # Ribs run down from the ridge and wander as they go.
    ribs = np.zeros(n)
    for k in range(1, 5):
        ribs += np.sin(np.arange(n) * (0.55 * k + rng.uniform(0, 0.4)) + rng.uniform(0, 6)) / k
    for i in range(rows):
        t = i / (rows - 1)
        grid[i, :, 0] = xs + rng.normal(0, 1, n) * (xs[1] - xs[0]) * 0.18
        grid[i, :, 1] = y - thick * (1 - t) + ribs * thick * 0.13 * math.sin(math.pi * t) + rng.normal(0, 1, n) * thick * 0.02
        grid[i, :, 2] = base + (tops - base) * t ** 1.25 + rng.normal(0, 1, n) * tall * rough * 0.16 * math.sin(math.pi * t)
    tri = Model()
    idx = np.arange(rows * n).reshape(rows, n)
    v = grid.reshape(-1, 3)
    for a, b, c in ((idx[:-1, :-1], idx[:-1, 1:], idx[1:, 1:]), (idx[:-1, :-1], idx[1:, 1:], idx[1:, :-1])):
        f = np.stack([a, b, c], -1).reshape(-1, 3)
        w = v[f].reshape(-1, 3)
        nn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
        nn = np.where(nn[:, 1:2] > 0, -nn, nn)
        m.add(w, np.repeat(nn, 3, 0), np.arange(len(w)).reshape(-1, 3), mat)


def ridge(m, y, points, mat, base=-40.0, rough=0.0, seed=1, thick=200.0, steps=6, peaky=False):
    """A range of hills or mountains whose top follows the points (x, height)."""
    rng = np.random.default_rng(seed)
    p = np.array(points, float)
    path = curve(np.stack([p[:, 0], np.zeros(len(p)), p[:, 1]], 1), steps) if not peaky else None
    if peaky:
        xs = np.interp(np.linspace(0, len(p) - 1, (len(p) - 1) * steps + 1), np.arange(len(p)), p[:, 0])
        zs = np.interp(np.linspace(0, len(p) - 1, (len(p) - 1) * steps + 1), np.arange(len(p)), p[:, 1])
        path = np.stack([xs, np.zeros(len(xs)), zs], 1)
    count, rows = len(path), 12
    grid = np.zeros((rows, count, 3))
    jit = rng.normal(0, 1, (rows, count))
    for i in range(rows):
        t = i / (rows - 1)
        slope = t ** 0.8 if peaky else math.sin(t * PI / 2)
        grid[i, :, 0] = path[:, 0] + jit[i] * rough * 0.5
        grid[i, :, 1] = y - thick * (1 - t)
        grid[i, :, 2] = base + (path[:, 2] - base) * slope + jit[i] * rough * (0.3 + 0.7 * math.sin(PI * t))
    # A back side, so that it stands on its own.
    back = grid[-1].copy()
    back[:, 1] += thick * 0.5
    back[:, 2] = base
    grid = np.concatenate([grid, back[None]])
    m.sheet(grid, 0.01, mat, out=np.tile(vec(0, -0.6, 1), (*grid.shape[:2], 1)))


def ground(m, mat, near, far, wide, z=0.0, cuts=(1, 1)):
    xs, ys = np.linspace(-wide / 2, wide / 2, cuts[0] + 1), np.linspace(near, far, cuts[1] + 1)
    grid = np.array([[vec(x, y, z) for x in xs] for y in ys])
    m.sheet(grid, 0.01, mat, out=np.tile(vec(0, 0, 1), (*grid.shape[:2], 1)))


def block(m, x0, x1, y0, y1, z0, z1, mat, round=0.0, frame=None):
    """A plain box from corner to corner."""
    if round:
        half = np.array([(x1 - x0) / 2, (y1 - y0) / 2, (z1 - z0) / 2])
        c = Clay(max(0.4, min(half) / 4, max(half) / 60))
        c.box(vec((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), half, mat, round=round)
        m.clay(c)
        return
    c = np.array([[x0, y0, z0], [x1, y0, z0], [x1, y1, z0], [x0, y1, z0], [x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1]], float)
    if frame is not None:
        c = np.array([frame.at(*p) for p in c * np.array([1, 1, 1])])
    for face in ((0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (3, 2, 1, 0)):
        v = c[list(face)]
        n = unit(np.cross(v[1] - v[0], v[3] - v[0]))
        m.add(v, np.tile(n, (4, 1)), [[0, 1, 2, 3]], mat)


def poly(m, points, mat, out):
    """A flat many-sided face."""
    v = np.array(points, float)
    n = unit(np.cross(v[1] - v[0], v[2] - v[0]))
    order = list(range(len(v)))
    if np.dot(n, out) < 0:
        n, order = -n, order[::-1]
    tris = [[order[0], order[i], order[i + 1]] for i in range(1, len(order) - 1)]
    m.add(v, np.tile(n, (len(v), 1)), tris, mat)


# MARK: Buildings

def roof(m, x0, x1, y0, y1, z, rise, mat, over=5.0, edge=None, along="x", rows=7, thick=2.2, gable=None):
    """A pitched roof with rows of tiles. The ridge runs `along` x or y; `gable` fills its ends."""
    if gable is not None:
        if along == "x":
            for x, out in ((x0, -1), (x1, 1)):
                poly(m, [vec(x, y0, z), vec(x, y1, z), vec(x, (y0 + y1) / 2, z + rise)], gable, vec(out, 0, 0))
        else:
            for y, out in ((y0, -1), (y1, 1)):
                poly(m, [vec(x0, y, z), vec(x1, y, z), vec((x0 + x1) / 2, y, z + rise)], gable, vec(0, out, 0))
    x0, x1, y0, y1 = x0 - over, x1 + over, y0 - over, y1 + over
    drop = over * rise / max(1, ((y1 - y0) if along == "x" else (x1 - x0)) / 2)
    z -= drop
    rise += drop
    for side in (0, 1):
        for i in range(rows):
            t0, t1 = i / rows, (i + 1.18) / rows
            t1 = min(t1, 1.0)
            if along == "x":
                yy = (y0, (y0 + y1) / 2) if side == 0 else (y1, (y0 + y1) / 2)
                a0, a1 = mix(yy[0], yy[1], t0), mix(yy[0], yy[1], t1)
                p = [vec(x0, a0, z + rise * t0), vec(x1, a0, z + rise * t0), vec(x1, a1, z + rise * t1), vec(x0, a1, z + rise * t1)]
                n = unit(vec(0, (-1 if side == 0 else 1) * rise, abs(yy[1] - yy[0])))
            else:
                xx = (x0, (x0 + x1) / 2) if side == 0 else (x1, (x0 + x1) / 2)
                a0, a1 = mix(xx[0], xx[1], t0), mix(xx[0], xx[1], t1)
                p = [vec(a0, y0, z + rise * t0), vec(a0, y1, z + rise * t0), vec(a1, y1, z + rise * t1), vec(a1, y0, z + rise * t1)]
                n = unit(vec((-1 if side == 0 else 1) * rise, 0, abs(xx[1] - xx[0])))
            lift = n * thick * (1.0 - 0.0)
            tilt = n * thick * 0.55
            q = [p[0] + lift, p[1] + lift, p[2] + tilt, p[3] + tilt]
            poly(m, q, mat, n)
            poly(m, [p[0], p[1], q[1], q[0]], edge or mat, vec(0, 0, -1) - n * 0.2 + (p[0] - p[3]))
            poly(m, [p[0], q[0], q[3], p[3]], edge or mat, p[0] - p[1])
            poly(m, [p[1], q[1], q[2], p[2]], edge or mat, p[1] - p[0])
    # Ridge tiles.
    if along == "x":
        m.tube([vec(x0, (y0 + y1) / 2, z + rise + thick * 0.4), vec(x1, (y0 + y1) / 2, z + rise + thick * 0.4)], thick * 1.0, edge or mat, sides=10, ends="flat")
    else:
        m.tube([vec((x0 + x1) / 2, y0, z + rise + thick * 0.4), vec((x0 + x1) / 2, y1, z + rise + thick * 0.4)], thick * 1.0, edge or mat, sides=10, ends="flat")


def window(m, x, y, z, w, h, glass, frame, bars=(1, 1), sill=True, arch=False, depth=1.2, shutters=None):
    """A window in a wall that faces the viewer; (x, z) is its middle."""
    block(m, x - w / 2 - 1.4, x + w / 2 + 1.4, y - depth, y + 1, z - h / 2 - 1.4, z + h / 2 + 1.4, frame)
    poly(m, [vec(x - w / 2, y - depth - 0.05, z - h / 2), vec(x + w / 2, y - depth - 0.05, z - h / 2), vec(x + w / 2, y - depth - 0.05, z + h / 2), vec(x - w / 2, y - depth - 0.05, z + h / 2)], glass, vec(0, -1, 0))
    for i in range(1, bars[0] + 1):
        q = x - w / 2 + w * i / (bars[0] + 1)
        block(m, q - 0.5, q + 0.5, y - depth - 0.5, y, z - h / 2, z + h / 2, frame)
    for i in range(1, bars[1] + 1):
        q = z - h / 2 + h * i / (bars[1] + 1)
        block(m, x - w / 2, x + w / 2, y - depth - 0.5, y, q - 0.5, q + 0.5, frame)
    if sill:
        block(m, x - w / 2 - 2.6, x + w / 2 + 2.6, y - depth - 2.2, y, z - h / 2 - 2.8, z - h / 2 - 1.2, frame)
    if shutters is not None:
        for s in (-1, 1):
            a, b = sorted((x + s * (w / 2 + 1.6), x + s * (w / 2 + 1.6 + w * 0.42)))
            block(m, a, b, y - depth - 0.6, y, z - h / 2 - 1, z + h / 2 + 1, shutters)


def fence(m, x0, x1, y, tall, mat, gap=14.0, rails=2, thick=1.7, pointed=True):
    n = max(1, int((x1 - x0) / gap))
    for i in range(n + 1):
        x = mix(x0, x1, i / n)
        block(m, x - thick, x + thick, y - thick * 0.6, y + thick * 0.6, 0, tall, mat)
        if pointed:
            poly(m, [vec(x - thick, y - thick * 0.6, tall), vec(x + thick, y - thick * 0.6, tall), vec(x, y - thick * 0.6, tall + thick * 1.6)], mat, vec(0, -1, 0))
    for r in range(rails):
        z = tall * (0.36 + 0.44 * r / max(1, rails - 1))
        block(m, x0, x1, y - thick * 1.1, y - thick * 0.4, z - thick * 0.7, z + thick * 0.7, mat)


def barrel(m, at, r, tall, wood, hoop):
    fr = world(at)
    m.lathe(fr, [(r * 0.80, 0), (r * 0.94, tall * 0.2), (r, tall * 0.5), (r * 0.94, tall * 0.8), (r * 0.80, tall), (r * 0.72, tall), (r * 0.70, tall * 0.94), (0.1, tall * 0.94)], wood, sides=20)
    for t in (0.12, 0.34, 0.66, 0.88):
        k = r * (0.80 + 0.20 * math.sin(PI * t) ** 0.8)
        m.lathe(fr, [(k + 0.1, tall * (t - 0.035)), (k + 0.8, tall * (t - 0.02)), (k + 0.8, tall * (t + 0.02)), (k + 0.1, tall * (t + 0.035))], hoop, sides=20)


def crate(m, at, size, wood, trim, yaw=0.0):
    fr = world(at + vec(0, 0, size / 2)).yawed(yaw)
    h = size / 2
    c = lambda a, b, d, e, f, g, mat: _oriented(m, fr, a, b, d, e, f, g, mat)
    c(-h, h, -h, h, -h, h, wood)
    t = size * 0.09
    for s in (-1, 1):
        for a0, a1 in ((-h, -h + t * 1.6), (h - t * 1.6, h)):
            _oriented(m, fr, a0, a1, s * h - (0.0 if s > 0 else t * 0.6), s * h + (t * 0.6 if s > 0 else 0.0), -h, h, trim)
            _oriented(m, fr, -h, h, s * h - (0.0 if s > 0 else t * 0.6), s * h + (t * 0.6 if s > 0 else 0.0), a0, a1, trim)
            _oriented(m, fr, s * h - (0.0 if s > 0 else t * 0.6), s * h + (t * 0.6 if s > 0 else 0.0), a0, a1, -h, h, trim)


def _oriented(m, fr, f0, f1, r0, r1, u0, u1, mat):
    """A box in a frame's own directions."""
    c = np.array([fr.at(f, r, u) for u in (u0, u1) for f, r in ((f0, r0), (f1, r0), (f1, r1), (f0, r1))])
    middle = c.mean(0)
    for face in ((0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (3, 2, 1, 0)):
        v = c[list(face)]
        poly(m, v, mat, v.mean(0) - middle)


def lamp_post(m, x, y, tall, iron, glow, z=0.0, arms=1):
    fr = world((x, y, z))
    m.lathe(fr, [(4.4, 0), (4.4, 2), (2.6, 4), (1.5, 8), (1.2, tall * 0.55), (1.9, tall * 0.57), (1.0, tall * 0.6), (0.9, tall)], iron, sides=12)
    heads = [vec(x, y, z + tall)] if arms == 1 else [vec(x - 9, y, z + tall - 3), vec(x + 9, y, z + tall - 3)]
    if arms == 2:
        m.tube([heads[0] + vec(0, 0, 9), vec(x, y, z + tall + 3), heads[1] + vec(0, 0, 9)], 0.8, iron, sides=8)
    for h in heads:
        f = world(h)
        m.lathe(f, [(1.2, 0), (2.6, 1.2), (3.9, 9.5)], iron, sides=6)
        m.ball(h + vec(0, 0, 5.4), (2.7, 2.7, 3.9), glow, sides=12)
        m.lathe(f, [(4.9, 9.4), (4.6, 10.2), (1.4, 14), (0.6, 15.6), (0.1, 16)], iron, sides=6)
    return heads


def bulbs(m, a, b, sag, count, mats, wire, size=1.6):
    """A string of lights between two points."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    line = [mix(a, b, t) - vec(0, 0, sag * 4 * t * (1 - t)) for t in np.linspace(0, 1, 17)]
    m.tube(line, 0.45, wire, sides=6, samples=2)
    out = []
    for i in range(count):
        t = (i + 0.5) / count
        p = mix(a, b, t) - vec(0, 0, sag * 4 * t * (1 - t) + size * 1.2)
        m.ball(p, (size, size, size * 1.25), mats[i % len(mats)], sides=10)
        out.append(p)
    return out


def bunting(m, a, b, sag, count, mats, wire, size=7.0):
    a, b = np.asarray(a, float), np.asarray(b, float)
    at = lambda t: mix(a, b, t) - vec(0, 0, sag * 4 * t * (1 - t))
    m.tube([at(t) for t in np.linspace(0, 1, 17)], 0.4, wire, sides=6, samples=2)
    for i in range(count):
        t = (i + 0.5) / count
        w = 0.42 / count
        p, q = at(t - w), at(t + w)
        tip = (p + q) / 2 - vec(0, 0.6, size * 1.25)
        grid = np.array([[mix(mix(p, q, u), tip, v) + vec(0, -0.7 * math.sin(PI * v) * math.sin(PI * u), 0) for u in np.linspace(0, 1, 4)] for v in np.linspace(0, 0.98, 4)])
        m.sheet(grid, 0.3, mats[i % len(mats)], out=np.tile(vec(0, -1, 0), (4, 4, 1)))
