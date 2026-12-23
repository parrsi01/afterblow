"""Modelling and rendering helpers shared by the fighters, the stages and the objects.

Everything is built in code and rendered with Blender's Cycles. `bpy` comes from
`pip install bpy`; `sculpt.c` is compiled once for the soft shapes.
"""
import ctypes, math, os, subprocess
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))


def vec(*v):
    return np.array(v, dtype=np.float64)


def unit(v):
    v = np.asarray(v, dtype=np.float64)
    n = np.linalg.norm(v)
    return v / n if n > 1e-9 else v * 0


def mix(a, b, t):
    return a + (b - a) * t


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def turn(v, axis, angle):
    """Rotates a vector round an axis (radians)."""
    axis = unit(axis)
    return v * math.cos(angle) + np.cross(axis, v) * math.sin(angle) + axis * np.dot(axis, v) * (1 - math.cos(angle))


class Frame:
    """A place with three directions: forward, right and up of whatever lives there."""

    def __init__(self, o, f, r, u, s=1.0):
        self.o, self.f, self.r, self.u, self.s = np.asarray(o, float), unit(f), unit(r), unit(u), s

    def at(self, f=0.0, r=0.0, u=0.0):
        return self.o + (self.f * f + self.r * r + self.u * u) * self.s

    def to(self, f=0.0, r=0.0, u=0.0):
        return self.f * f + self.r * r + self.u * u

    def moved(self, f=0.0, r=0.0, u=0.0):
        return Frame(self.at(f, r, u), self.f, self.r, self.u, self.s)

    def yawed(self, angle):
        return Frame(self.o, turn(self.f, self.u, angle), turn(self.r, self.u, angle), self.u, self.s)

    def pitched(self, angle):
        """Positive tips forwards."""
        return Frame(self.o, turn(self.f, self.r, -angle), self.r, turn(self.u, self.r, -angle), self.s)

    def rolled(self, angle):
        return Frame(self.o, self.f, turn(self.r, self.f, angle), turn(self.u, self.f, angle), self.s)


def world(o=(0, 0, 0), s=1.0):
    return Frame(vec(*o), vec(1, 0, 0), vec(0, -1, 0), vec(0, 0, 1), s)


# MARK: Materials

class Mat:
    """Colour and surface. `alt` is the colour in the second colour set."""
    count = 0

    def __init__(self, color, alt=None, rough=0.7, metal=0.0, glow=0.0, spec=0.35, soft=0.0, bump=0.0):
        self.color, self.alt = color, color if alt is None else alt
        self.rough, self.metal, self.glow, self.spec, self.soft, self.bump = rough, metal, glow, spec, soft, bump

    def key(self):
        return (self.color, self.alt, self.rough, self.metal, self.glow, self.spec, self.soft, self.bump)


def linear(hex_or_rgb):
    if isinstance(hex_or_rgb, (int, np.integer)):
        h = int(hex_or_rgb)
        c = np.array([(h >> 16) & 255, (h >> 8) & 255, h & 255]) / 255
    else:
        c = np.array(hex_or_rgb[:3], float)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


# MARK: Soft shapes

class _Shape(ctypes.Structure):
    _fields_ = [("type", ctypes.c_int), ("op", ctypes.c_int), ("mat", ctypes.c_int), ("k", ctypes.c_float),
                ("m", ctypes.c_float * 12), ("s", ctypes.c_float), ("p", ctypes.c_float * 6),
                ("reach", ctypes.c_float), ("c", ctypes.c_float * 3)]


_lib = None


def _library():
    global _lib
    if _lib is None:
        path = os.environ.get("SCULPT_LIB", os.path.join(HERE, "sculpt.so"))
        if not os.path.exists(path):
            subprocess.check_call(["cc", "-O3", "-march=native", "-ffast-math", "-shared", "-fPIC",
                                   os.path.join(HERE, "sculpt.c"), "-o", path, "-lm"])
        _lib = ctypes.CDLL(path)
        _lib.sculpt.restype = ctypes.c_int
    return _lib


ADD, CUT, KEEP = 0, 1, 2


class Clay:
    """Shapes that melt into each other. `k` is how softly each joins what came before."""

    def __init__(self, cell=0.45):
        self.cell, self.shapes, self.mats = cell, [], []
        self.low, self.high = np.full(3, 1e9), np.full(3, -1e9)

    def _mat(self, mat):
        for i, m in enumerate(self.mats):
            if m is mat:
                return i
        self.mats.append(mat)
        return len(self.mats) - 1

    def _add(self, kind, c, axes, scale, params, reach, center, mat, k, op):
        s = _Shape()
        s.type, s.op, s.k = kind, op, k
        s.mat = self._mat(mat) if op == ADD else 0
        for i in range(3):
            row = np.asarray(axes[i]) / scale[i]
            for j in range(3):
                s.m[i * 4 + j] = row[j]
            s.m[i * 4 + 3] = -float(np.dot(row, c))
        s.s = float(min(scale))
        for i, p in enumerate(params):
            s.p[i] = float(p)
        s.reach = float(reach)
        for i in range(3):
            s.c[i] = float(center[i])
        self.shapes.append(s)
        if op == ADD:
            self.low = np.minimum(self.low, center - reach)
            self.high = np.maximum(self.high, center + reach)

    @staticmethod
    def _axes(z, side=None):
        z = unit(z)
        if side is None or np.linalg.norm(np.cross(z, side)) < 1e-4:
            side = vec(1, 0, 0) if abs(z[0]) < 0.8 else vec(0, 1, 0)
        x = unit(np.asarray(side) - z * np.dot(side, z))
        return [x, np.cross(z, x), z]

    def cone(self, a, b, r1, r2, mat=None, k=0.0, op=ADD, flat=(1, 1), side=None):
        """A tapered capsule. `flat` squeezes it along `side` and across it."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        h = np.linalg.norm(b - a)
        z = b - a if h > 1e-6 else vec(0, 0, 1)
        r = max(r1, r2) * max(1, flat[0], flat[1])
        self._add(0, a, self._axes(z, side), (flat[0], flat[1], 1), (h, r1, r2), h / 2 + r, (a + b) / 2, mat, k, op)
        return self

    def ball(self, c, r, mat=None, k=0.0, op=ADD, frame=None):
        """An ellipsoid; `r` is one size or (forward, right, up)."""
        r = (r, r, r) if np.isscalar(r) else r
        axes = [frame.f, frame.r, frame.u] if frame is not None else [vec(1, 0, 0), vec(0, -1, 0), vec(0, 0, 1)]
        self._add(1, np.asarray(c, float), axes, (1, 1, 1), r, max(r), np.asarray(c, float), mat, k, op)
        return self

    def box(self, c, half, mat=None, frame=None, round=0.3, k=0.0, op=ADD):
        axes = [frame.f, frame.r, frame.u] if frame is not None else [vec(1, 0, 0), vec(0, -1, 0), vec(0, 0, 1)]
        self._add(2, np.asarray(c, float), axes, (1, 1, 1), (*half, min(round, min(half) * 0.98)),
                  float(np.linalg.norm(half)), np.asarray(c, float), mat, k, op)
        return self

    def ring(self, c, big, small, mat=None, axis=None, k=0.0, op=ADD, flat=(1, 1, 1), side=None):
        axis = vec(0, 0, 1) if axis is None else axis
        self._add(3, np.asarray(c, float), self._axes(axis, side), flat, (big, small), (big + small) * max(flat),
                  np.asarray(c, float), mat, k, op)
        return self

    def drum(self, a, b, r1, r2, mat=None, round=0.3, k=0.0, op=ADD, flat=(1, 1), side=None):
        a, b = np.asarray(a, float), np.asarray(b, float)
        h = np.linalg.norm(b - a)
        r = max(r1, r2) * max(1, *flat)
        self._add(4, a, self._axes(b - a, side), (flat[0], flat[1], 1), (h, r1, r2, round), math.hypot(h / 2, r),
                  (a + b) / 2, mat, k, op)
        return self

    def mesh(self):
        if not self.shapes:
            return None
        pad = self.cell * 3
        low, high = (self.low - pad).astype(np.float32), (self.high + pad).astype(np.float32)
        array = (_Shape * len(self.shapes))(*self.shapes)
        size = 1 << 17
        while True:
            v = np.empty((size, 3), np.float32)
            n = np.empty((size, 3), np.float32)
            m = np.empty(size, np.int32)
            q = np.empty((size * 2, 4), np.int32)
            count = ctypes.c_int(0)
            f = lambda a: a.ctypes.data_as(ctypes.c_void_p)
            got = _library().sculpt(array, len(self.shapes), f(low), f(high), ctypes.c_float(self.cell), f(v), f(n), f(m),
                                    size, f(q), size * 2, ctypes.byref(count))
            if got >= 0:
                break
            size *= 4
        return v[:got], n[:got], q[:count.value], m[:got]


# MARK: Built surfaces

def curve(points, samples=6, closed=False):
    """A smooth line through the points."""
    p = np.asarray(points, float)
    if len(p) < 3:
        t = np.linspace(0, 1, samples * (len(p) - 1) + 1)[:, None]
        return p[0] + (p[-1] - p[0]) * t
    q = np.vstack([p[-1], p, p[0], p[1]]) if closed else np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1], q[i], q[i + 1], q[i + 2]
        for t in np.linspace(0, 1, samples, endpoint=False):
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed:
        out.append(p[-1])
    return np.array(out)


def spread(values, count):
    """Stretches a short list of numbers over `count` places."""
    values = np.asarray(values, float)
    at = np.linspace(0, len(values) - 1, count)
    if values.ndim == 1:
        return np.interp(at, np.arange(len(values)), values)
    return np.stack([np.interp(at, np.arange(len(values)), values[:, i]) for i in range(values.shape[1])], 1)


class Model:
    """One thing made of many surfaces, turned into a single Blender object."""

    def __init__(self):
        self.v, self.n, self.starts, self.totals, self.loops, self.m = [], [], [], [], [], []
        self.mats, self.count, self.loop_count = [], 0, 0

    def mat(self, m):
        for i, other in enumerate(self.mats):
            if other is m or other.key() == m.key():
                return i
        self.mats.append(m)
        return len(self.mats) - 1

    def add(self, v, n, faces, mat):
        """`faces` is an (m, 3) or (m, 4) array; `mat` one material or one index per face."""
        faces = np.asarray(faces, np.int32)
        if len(faces) == 0:
            return
        k = faces.shape[1]
        self.v.append(np.asarray(v, np.float32))
        self.n.append(np.asarray(n, np.float32))
        self.loops.append((faces + self.count).ravel())
        self.starts.append(self.loop_count + np.arange(len(faces), dtype=np.int32) * k)
        self.totals.append(np.full(len(faces), k, np.int32))
        if isinstance(mat, Mat):
            mat = np.full(len(faces), self.mat(mat), np.int32)
        self.m.append(mat)
        self.count += len(v)
        self.loop_count += faces.size

    def clay(self, clay):
        got = clay.mesh()
        if got is None:
            return
        v, n, q, vm = got
        table = np.array([self.mat(m) for m in clay.mats], np.int32)
        self.add(v, n, q, table[vm[q[:, 0]]])

    def moved(self, other, frame, at=None):
        """Adds another model that was built in unit axes, placed in `frame`."""
        basis = np.stack([frame.f, frame.r, frame.u]).astype(np.float32)
        table = [self.mat(m) for m in other.mats]
        for v, n, starts, totals, loops, m in zip(other.v, other.n, other.starts, other.totals, other.loops, other.m):
            self.v.append((v @ basis) * frame.s + frame.o.astype(np.float32))
            self.n.append(n @ basis)
            self.m.append(np.asarray(table, np.int32)[m])
        base, lbase = self.count, self.loop_count
        for loops, starts, totals in zip(other.loops, other.starts, other.totals):
            self.loops.append(loops + base)
            self.starts.append(starts + lbase)
            self.totals.append(totals)
        self.count += other.count
        self.loop_count += other.loop_count

    # Lofts

    def loft(self, rings, mat, caps=(True, True), closed=True, double=False):
        """Skin over a stack of rings, each a row of points."""
        rings = np.asarray(rings, float)
        m, s, _ = rings.shape
        idx = np.arange(m * s).reshape(m, s)
        nxt = np.roll(idx, -1, 1) if closed else None
        if closed:
            a, b, c, d = idx[:-1], nxt[:-1], nxt[1:], idx[1:]
        else:
            a, b, c, d = idx[:-1, :-1], idx[:-1, 1:], idx[1:, 1:], idx[1:, :-1]
        quads = np.stack([a, b, c, d], -1).reshape(-1, 4)
        along = np.gradient(rings, axis=0)
        around = (np.roll(rings, -1, 1) - np.roll(rings, 1, 1)) if closed else np.gradient(rings, axis=1)
        n = np.cross(around, along)
        l = np.linalg.norm(n, axis=2, keepdims=True)
        n = n / np.maximum(l, 1e-9)
        # Point outwards from the middle line.
        if closed:
            mid = rings.mean(1, keepdims=True)
            if ((rings - mid) * n).sum() < 0:
                n = -n
                quads = quads[:, ::-1]
        self.add(rings.reshape(-1, 3), n.reshape(-1, 3), quads, mat)
        if closed:
            for end, want in ((0, caps[0]), (m - 1, caps[1])):
                if not want:
                    continue
                ring = rings[end]
                center = ring.mean(0)
                away = unit(center - rings[1 if end == 0 else m - 2].mean(0))
                v = np.vstack([ring, center])
                tri = np.stack([np.arange(s), np.roll(np.arange(s), -1), np.full(s, s)], 1)
                normal = np.cross(ring[1] - ring[0], center - ring[0])
                if np.dot(normal, away) < 0:
                    tri = tri[:, ::-1]
                self.add(v, np.tile(away, (s + 1, 1)), tri, mat)

    def tube(self, points, radii, mat, sides=14, flat=1.0, up=None, samples=5, ends="round", twist=0.0):
        """A tube along a smooth line. `flat` squeezes it along `up`."""
        path = curve(points, samples) if len(points) > 2 else curve(points, max(3, samples))
        count = len(path)
        r = spread(radii, count) if not np.isscalar(radii) else np.full(count, float(radii))
        f = spread(flat, count) if not np.isscalar(flat) else np.full(count, float(flat))
        tangent = np.gradient(path, axis=0)
        tangent /= np.maximum(np.linalg.norm(tangent, axis=1, keepdims=True), 1e-9)
        ref = np.asarray(up, float) if up is not None else (vec(0, 0, 1) if abs(tangent[0][2]) < 0.8 else vec(1, 0, 0))
        normal = unit(ref - tangent[0] * np.dot(ref, tangent[0]))
        frames = []
        for i in range(count):
            if up is not None:
                normal = unit(ref - tangent[i] * np.dot(ref, tangent[i])) if abs(np.dot(unit(ref), tangent[i])) < 0.98 else normal
            else:
                normal = unit(normal - tangent[i] * np.dot(normal, tangent[i]))
            frames.append((normal, np.cross(tangent[i], normal)))
        angle = np.linspace(0, 2 * np.pi, sides, endpoint=False)
        rings = []

        def ring(i, scale, shift):
            a, b = frames[i]
            tw = angle + twist * i / max(1, count - 1)
            return path[i] + tangent[i] * shift + (np.outer(np.cos(tw), a) * f[i] + np.outer(np.sin(tw), b)) * r[i] * scale

        if ends == "round":
            for t in (0.05, 0.45, 0.8):
                rings.append(ring(0, math.sin(t * math.pi / 2) if t > 0.06 else 0.05, -r[0] * min(1, f[0] + 0.2) * math.cos(t * math.pi / 2)))
        for i in range(count):
            rings.append(ring(i, 1, 0))
        if ends == "round":
            for t in (0.8, 0.45, 0.05):
                rings.append(ring(count - 1, math.sin(t * math.pi / 2) if t > 0.06 else 0.05, r[-1] * min(1, f[-1] + 0.2) * math.cos(t * math.pi / 2)))
        self.loft(rings, mat, caps=(ends == "flat", ends == "flat"))

    def lathe(self, frame, profile, mat, squash=(1, 1), sides=28, shift=None, caps=(False, False)):
        """Turns a profile of (radius, height) round the frame's up axis."""
        angle = np.linspace(0, 2 * np.pi, sides, endpoint=False)
        rings = []
        for i, (r, z) in enumerate(profile):
            sf, sr = (0, 0) if shift is None else shift[i]
            rings.append([frame.at(math.cos(a) * r * squash[0] + sf, math.sin(a) * r * squash[1] + sr, z) for a in angle])
        self.loft(rings, mat, caps=caps)

    def sheet(self, grid, thickness, mat, inner=None, out=None):
        """Cloth: a grid of points given some thickness. `inner` colours the back."""
        g = np.asarray(grid, float)
        m, s, _ = g.shape
        n = np.cross(np.gradient(g, axis=1), np.gradient(g, axis=0))
        n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)
        if out is not None and (n * np.asarray(out)).sum() < 0:
            n = -n
        idx = np.arange(m * s).reshape(m, s)
        q = np.stack([idx[:-1, :-1], idx[:-1, 1:], idx[1:, 1:], idx[1:, :-1]], -1).reshape(-1, 4)
        face_n = np.cross(g[0, 1] - g[0, 0], g[1, 0] - g[0, 0])
        flip = np.dot(face_n, n[0, 0]) < 0
        front, back = g + n * thickness / 2, g - n * thickness / 2
        self.add(front.reshape(-1, 3), n.reshape(-1, 3), q[:, ::-1] if flip else q, mat)
        self.add(back.reshape(-1, 3), -n.reshape(-1, 3), q if flip else q[:, ::-1], inner or mat)
        # The edge all the way round.
        rim = np.concatenate([idx[0, :], idx[1:, -1], idx[-1, -2::-1], idx[-2:0:-1, 0]])
        a, b = front.reshape(-1, 3)[rim], back.reshape(-1, 3)[rim]
        k = len(rim)
        middle = g.reshape(-1, 3).mean(0)
        rn = np.array([unit(p - middle) for p in g.reshape(-1, 3)[rim]])
        quads = np.stack([np.arange(k), np.roll(np.arange(k), -1), np.roll(np.arange(k), -1) + k, np.arange(k) + k], 1)
        self.add(np.vstack([a, b]), np.vstack([rn, rn]), quads, mat)

    def ribbon(self, points, width, normal, mat, thickness=0.5, inner=None, samples=6):
        """A flat strip along a line. `normal` is which way its face looks, one or one per point."""
        path = curve(points, samples)
        count = len(path)
        w = spread(width, count) if not np.isscalar(width) else np.full(count, float(width))
        nn = np.asarray(normal, float)
        nn = np.tile(nn, (count, 1)) if nn.ndim == 1 else spread(nn, count)
        tangent = np.gradient(path, axis=0)
        across = np.cross(tangent, nn)
        across /= np.maximum(np.linalg.norm(across, axis=1, keepdims=True), 1e-9)
        cols = np.linspace(-0.5, 0.5, 4)
        grid = np.stack([path + across * (w * c)[:, None] for c in cols], 1)
        self.sheet(grid, thickness, mat, inner, out=np.tile(nn[:, None, :], (1, 4, 1)))

    def box(self, c, half, mat, frame=None, round=0.3, cell=None):
        clay = Clay(cell or max(0.12, min(half) / 3))
        clay.box(c, half, mat, frame, round)
        self.clay(clay)

    def ball(self, c, r, mat, frame=None, sides=16):
        r = (r, r, r) if np.isscalar(r) else r
        fr = frame or world()
        lat = np.linspace(0.02, np.pi - 0.02, max(6, sides * 2 // 3))
        lon = np.linspace(0, 2 * np.pi, sides, endpoint=False)
        rings, normals = [], []
        for t in lat:
            ring = np.array([fr.f * math.sin(t) * math.cos(a) * r[0] + fr.r * math.sin(t) * math.sin(a) * r[1] + fr.u * math.cos(t) * r[2] for a in lon])
            rings.append(np.asarray(c) + ring)
        self.loft(rings, mat, caps=(True, True))

    # Out to Blender

    def object(self, name="thing", smooth_normals=True):
        import bpy
        mesh = bpy.data.meshes.new(name)
        v = np.concatenate(self.v)
        n = np.concatenate(self.n)
        loops, starts, totals = np.concatenate(self.loops), np.concatenate(self.starts), np.concatenate(self.totals)
        mats = np.concatenate(self.m)
        mesh.vertices.add(len(v))
        mesh.vertices.foreach_set("co", v.ravel())
        mesh.loops.add(len(loops))
        mesh.loops.foreach_set("vertex_index", loops)
        mesh.polygons.add(len(starts))
        mesh.polygons.foreach_set("loop_start", starts)
        mesh.polygons.foreach_set("material_index", mats)
        mesh.update(calc_edges=True)
        for m in self.mats:
            mesh.materials.append(blender_material(m))
        if smooth_normals:
            mesh.shade_smooth()
            mesh.normals_split_custom_set_from_vertices(n)
        ob = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(ob)
        return ob


_materials = {}


def blender_material(m):
    import bpy
    key = m.key()
    if key in _materials:
        try:
            _materials[key].name
            return _materials[key]
        except ReferenceError:
            pass
    mat = bpy.data.materials.new("m")
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*linear(m.color), 1)
    bsdf.inputs["Roughness"].default_value = m.rough
    bsdf.inputs["Metallic"].default_value = m.metal
    bsdf.inputs["Specular IOR Level"].default_value = m.spec
    if hasattr(m, "build"):
        from scenery import Nodes
        m.build(Nodes(mat.node_tree, bsdf))
        _materials[key] = mat
        return mat
    if m.soft:
        bsdf.inputs["Subsurface Weight"].default_value = m.soft
        bsdf.inputs["Subsurface Radius"].default_value = (1.6, 0.6, 0.3)
        bsdf.inputs["Subsurface Scale"].default_value = 1.0
    if m.glow:
        bsdf.inputs["Emission Color"].default_value = (*linear(m.color), 1)
        bsdf.inputs["Emission Strength"].default_value = m.glow
    if m.bump:
        noise = nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = m.bump
        noise.inputs["Detail"].default_value = 3
        bump = nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.35
        links.new(noise.outputs["Fac"], bump.inputs["Height"])
        links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    for name, color in (("own", m.color), ("alt", m.alt)):
        out = nodes.new("ShaderNodeOutputAOV")
        out.aov_name = name
        out.inputs["Color"].default_value = (*linear(color), 1)
    _materials[key] = mat
    return mat


# MARK: Rendering

def fresh(width, height, samples=48, threads=2, fine=False):
    """An empty scene ready for Cycles. `fine` spends more time on clean shadows."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _materials.clear()
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    c = sc.cycles
    c.device, c.samples = "CPU", samples
    c.use_adaptive_sampling = False
    c.max_bounces, c.diffuse_bounces, c.glossy_bounces = 3, 2, 2
    c.transparent_max_bounces, c.transmission_bounces = 4, 2
    c.caustics_reflective = c.caustics_refractive = False
    c.use_denoising = True
    c.denoising_input_passes = "RGB_ALBEDO_NORMAL"
    c.denoising_prefilter = "ACCURATE" if fine else "NONE"
    c.denoising_quality = "HIGH" if fine else "FAST"
    c.pixel_filter_type = "BLACKMAN_HARRIS"
    c.filter_width = 1.1
    r = sc.render
    r.threads_mode, r.threads = "FIXED", threads
    r.resolution_x, r.resolution_y, r.resolution_percentage = width, height, 100
    r.film_transparent = True
    r.use_persistent_data = not fine
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    layer = sc.view_layers[0]
    layer.use_pass_z = True
    for name in ("own", "alt"):
        a = layer.aovs.add()
        a.name, a.type = name, "COLOR"
    return sc


def ambient(sc, sky, ground, strength=1.0):
    """Soft light from everywhere: one colour above, another below."""
    import bpy
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    nodes, links = w.node_tree.nodes, w.node_tree.links
    nodes.clear()
    out, bg = nodes.new("ShaderNodeOutputWorld"), nodes.new("ShaderNodeBackground")
    coord, sep, ramp = nodes.new("ShaderNodeTexCoord"), nodes.new("ShaderNodeSeparateXYZ"), nodes.new("ShaderNodeValToRGB")
    remap = nodes.new("ShaderNodeMapRange")
    remap.inputs["From Min"].default_value = -1
    links.new(coord.outputs["Generated"], sep.inputs[0])
    links.new(sep.outputs["Z"], remap.inputs["Value"])
    links.new(remap.outputs[0], ramp.inputs[0])
    ramp.color_ramp.elements[0].color = (*linear(ground), 1)
    ramp.color_ramp.elements[1].color = (*linear(sky), 1)
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.35, 0.75
    links.new(ramp.outputs[0], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = strength
    links.new(bg.outputs[0], out.inputs["Surface"])
    return w


def sun(direction, color, strength, soft=0.05):
    """Light travelling from `direction` (where it comes from) towards the scene."""
    import bpy
    from mathutils import Vector
    data = bpy.data.lights.new("sun", "SUN")
    data.color = linear(color)
    data.energy = strength
    data.angle = soft
    ob = bpy.data.objects.new("sun", data)
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = Vector([float(x) for x in direction]).to_track_quat("Z", "Y")
    bpy.context.scene.collection.objects.link(ob)
    return ob


def lamp(at, color, power, size=2.0):
    import bpy
    data = bpy.data.lights.new("lamp", "POINT")
    data.color, data.energy, data.shadow_soft_size = linear(color), power, size
    ob = bpy.data.objects.new("lamp", data)
    ob.location = [float(x) for x in at]
    bpy.context.scene.collection.objects.link(ob)
    return ob


def flat_camera(sc, center, wide, pitch=0.0, yaw=0.0):
    """A camera without perspective, looking along +y, tipped down by `pitch` radians."""
    import bpy
    data = bpy.data.cameras.new("cam")
    data.type, data.ortho_scale = "ORTHO", wide
    data.clip_start, data.clip_end = 1, 2000
    data.sensor_fit = "HORIZONTAL"
    ob = bpy.data.objects.new("cam", data)
    sc.collection.objects.link(ob)
    ob.rotation_euler = (math.pi / 2 - pitch, 0, yaw)
    back = vec(0, -math.cos(pitch), math.sin(pitch)) * 400
    ob.location = [float(x) for x in np.asarray(center, float) + back]
    sc.camera = ob
    return ob


def render(sc, path):
    """Renders to a layered EXR and returns its passes as arrays, top row first."""
    import bpy, OpenEXR
    s = sc.render.image_settings
    s.media_type = "MULTI_LAYER_IMAGE"
    s.file_format = "OPEN_EXR_MULTILAYER"
    s.color_depth = "16"
    s.exr_codec = "NONE"
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    out = {}
    with OpenEXR.File(path) as f:
        for part in f.parts:
            for name, channel in part.channels.items():
                out[f"{part.header.get('name', '')}.{name}".split("ViewLayer.")[-1].split(".")[0]] = np.array(channel.pixels, np.float32)
    return out


def to_srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)
