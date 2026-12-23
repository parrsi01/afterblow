"""The six places the fights are set, built as 3D scenes and shot layer by layer.

    python stages.py <out folder> mill,cove,... [quick]

Each scene is cut into layers by distance, so that the game can slide them past each other
at different speeds. The floor is drawn once in perspective; the game shifts each of its
rows by its own amount, which is exactly how a flat floor moves for a moving camera.
"""
import os, sys, time
from scenery import *
import pixels as px

DENSITY = 1.8


class Stage:
    def __init__(self, name, lens, weather="clear"):
        self.name, self.lens, self.weather = name, lens, weather
        self.layers, self.actors, self.lights = [], [], []
        self.tint = None          # (colour, amount): the light that falls on the fighters
        self.mirror = False       # still water: the floor shows what stands behind it

    def layer(self, name, y, haze=None, wide=640, grade=None, over=False, depth=None):
        """A new sheet of scenery at distance y. Build into the returned model."""
        m = Model()
        self.layers.append(dict(name=name, y=y, model=m, haze=haze, wide=wide, grade=grade, over=over, depth=depth or self.lens.depth(y)))
        return m

    def floor(self, mats, near, far, wide=900, haze=None):
        """The ground. `mats` is a list of (near y, far y, z, surface)."""
        m = Model()
        for a, b, z, mat in mats:
            ground(m, mat, a, b, max(wide, 760 / self.lens.depth(b) * 1.05), z)
        self.layers.append(dict(name="floor", y=near, model=m, haze=haze, wide=760, floor=(near, far), grade=None, over=False, depth=1.0))
        return m

    def actor(self, name, y, frames, pace=8, cheers=(), drift=0.0, phase=0, haze=None, soft=False, bob=(0, 0), depth=None):
        """Something that moves: a list of models, shown in turn. `drift` slides it sideways and
        brings it round again; `bob` is how far it goes up and down and how many ticks that takes."""
        self.actors.append(dict(name=name, y=y, frames=list(frames), cheers=list(cheers), pace=pace, drift=drift, phase=phase, haze=haze, soft=soft,
                                bob=bob, depth=depth or self.lens.depth(y)))

    def light(self, p, radius, color):
        """A glow the game adds on top and lets flicker."""
        column, row = self.lens.spot(p)
        self.lights.append(dict(x=column, y=row, radius=radius, color=color, depth=self.lens.depth(p[1])))


# MARK: Skies, painted directly

def bands(stops, wide=1152, tall=576, seed=1):
    """A smooth sky from (row, colour) stops, rows in stage units."""
    rows = np.arange(tall) / DENSITY
    c = np.stack([np.interp(rows, [s[0] for s in stops], [((s[1] >> k) & 255) / 255 for s in stops]) for k in (16, 8, 0)], 1)
    return np.repeat(c[:, None], wide, 1)


def halo(sky, column, row, radius, color, strength=0.6, power=2.0):
    h, w = sky.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w] / DENSITY
    d = np.hypot(xx - column, yy - row) / radius
    k = np.clip(1 - d, 0, 1) ** power * strength
    c = np.array([(color >> 16) & 255, (color >> 8) & 255, color & 255]) / 255
    sky += k[..., None] * (c - sky)


def disc(sky, column, row, radius, color, edge=1.0):
    h, w = sky.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w] / DENSITY
    k = np.clip((radius - np.hypot(xx - column, yy - row)) * DENSITY / edge + 0.5, 0, 1)
    c = np.array([(color >> 16) & 255, (color >> 8) & 255, color & 255]) / 255
    sky += k[..., None] * (c - sky)


def stars(sky, count, seed, bottom=150, bright=1.0):
    rng = np.random.default_rng(seed)
    h, w = sky.shape[:2]
    for _ in range(count):
        x, y = int(rng.uniform(2, w - 3)), int(rng.uniform(0, bottom * DENSITY))
        b = rng.uniform(0.35, 1.0) * bright * (1 - 0.6 * y / (bottom * DENSITY))
        tint = np.array([[1, 1, 1], [0.8, 0.9, 1], [1, 0.92, 0.75]][rng.integers(3)])
        sky[y, x] = np.maximum(sky[y, x], tint * b)
        if b > 0.75:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                sky[max(0, y + dy), x + dx] = np.maximum(sky[max(0, y + dy), x + dx], tint * b * 0.5)


# MARK: Shooting

def shoot_stage(stage, sc, folder, samples, only=None):
    import bpy
    os.makedirs(folder, exist_ok=True)
    lens, scratch = stage.lens, f"/dev/shm/stage{os.getpid()}.exr"
    sc.cycles.samples = samples
    objects = []
    for l in stage.layers:
        ob = l["model"].object(l["name"]) if l["model"].count else None
        objects.append(ob)
    out = dict(name=stage.name, horizon=lens.horizon, floor_row=lens.floor_row, high=lens.high, far=lens.far, weather=stage.weather,
               sky=stage.sky, layers=[], actors=[], lights=stage.lights, tint=stage.tint)

    def look_at(l, ob, passes):
        rgb, a = px.flatten(passes)
        rgb = px.grade(rgb, *(l.get("grade") or (1.05, 1.08)))
        if l.get("haze"):
            color, amount = l["haze"]
            c = np.array([(color >> 16) & 255, (color >> 8) & 255, color & 255]) / 255
            rgb = rgb + (c - rgb) * amount
        return rgb, a

    for l, ob in zip(stage.layers, objects):
        if ob is None or (only and l["name"] not in only):
            continue
        t = time.time()
        own = order_of(stage, l)
        for other, layer in zip(objects, stage.layers):
            if other is None:
                continue
            other.visible_camera = other is ob
            # Hills overlap the ground in front of them and would leave it in the dark.
            behind = not layer.get("floor") and order_of(stage, layer) < own
            other.visible_shadow = other.visible_diffuse = not behind
            other.visible_glossy = not behind or stage.mirror
        lens.camera(sc, wide=l["wide"], density=DENSITY)
        rgb, a = look_at(l, ob, render(sc, scratch))
        out["layers"].append(dict(name=l["name"], depth=l["depth"], order=order_of(stage, l), wide=l["wide"], over=l["over"], floor=l.get("floor"), rgb=rgb, alpha=a))
        print(f"  {stage.name} {l['name']} {time.time() - t:.1f}s", flush=True)
    for ob in objects:
        if ob is not None:
            ob.visible_camera = False
            ob.visible_shadow = ob.visible_diffuse = ob.visible_glossy = True
    for act in stage.actors:
        if only and act["name"] not in only:
            continue
        t = time.time()
        shots = {"frames": [], "cheers": []}
        for kind in ("frames", "cheers"):
            for model in act[kind]:
                shots[kind].append(shoot_part(stage, sc, model, act, scratch, look_at))
        out["actors"].append(dict(name=act["name"], depth=act["depth"], order=act["depth"] + 1e-4, pace=act["pace"], drift=act["drift"], phase=act["phase"], soft=act["soft"], bob=act["bob"], y=act["y"], **shots))
        print(f"  {stage.name} {act['name']} x{len(act['frames']) + len(act['cheers'])} {time.time() - t:.1f}s", flush=True)
    import pickle
    pickle.dump(out, open(os.path.join(folder, stage.name + ".pkl"), "wb"))
    if os.path.exists(scratch):
        os.remove(scratch)
    return out


def order_of(stage, layer):
    """What is drawn first. Scenery goes by distance; the floor covers whatever was built before it."""
    if not layer.get("floor"):
        return layer["depth"]
    before = [l["depth"] for l in stage.layers[:stage.layers.index(layer)]]
    return max(before, default=0.0) + 2e-4


def shoot_part(stage, sc, model, act, scratch, look_at):
    """Renders one moving thing, only the part of the picture it covers."""
    import bpy
    lens = stage.lens
    v = np.concatenate(model.v)
    d = lens.far / (lens.far + v[:, 1])
    cols, rows = 320 + v[:, 0] * d, lens.floor_row - ((v[:, 2] - lens.high) * d + lens.high)
    pad = 3
    wide = act.get("wide", 1200)
    x0, x1 = max(-280, cols.min() - pad), min(920, cols.max() + pad)
    y0, y1 = max(-60, rows.min() - pad), min(320, rows.max() + pad)
    # Whole art pixels, on the same grid as the layers.
    px0, py0 = math.floor(x0 * DENSITY), math.floor(y0 * DENSITY)
    w, h = max(4, math.ceil(x1 * DENSITY) - px0), max(4, math.ceil(y1 * DENSITY) - py0)
    ob = model.object("actor")
    try:
        lens.camera(sc, wide=w / DENSITY, tall=h / DENSITY, density=DENSITY)
        cam = sc.camera.data
        big = max(w, h) if False else w
        cam.shift_x = (px0 + w / 2 - 576) / w
        cam.shift_y = (lens.horizon * DENSITY - (py0 + h / 2)) / w
        rgb, a = look_at(act, ob, render(sc, scratch))
        return dict(x=px0, y=py0, rgb=rgb, alpha=a)
    finally:
        mesh = ob.data
        bpy.data.objects.remove(ob)
        bpy.data.meshes.remove(mesh)


# MARK: Looking at the result the way the game shows it

def compose(shot, camera=0.0, tick=0, view=(473, 218), cheering=False, fighters=()):
    """A picture of the stage as a phone shows it, for checking."""
    W, H = 1152, 576
    pad = 400
    out = np.zeros((H, W + pad * 2, 3), np.float32)
    sky = shot["sky"]
    out[:, pad:pad + W] = sky[:H, :W]

    def lay(rgb, a, x, y, hard=True):
        x, y = int(round(x)) + pad, int(round(y))
        h, w = a.shape
        x0, y0, x1, y1 = max(0, x), max(0, y), min(out.shape[1], x + w), min(H, y + h)
        if x0 >= x1 or y0 >= y1:
            return
        s = (slice(y0 - y, y1 - y), slice(x0 - x, x1 - x))
        k = (a[s] > 0.5).astype(np.float32)[..., None] if hard else a[s][..., None]
        t = out[y0:y1, x0:x1]
        t += k * (rgb[s] - t)

    things = [("layer", l["order"], l) for l in shot["layers"] if not l["over"]] + [("actor", a["order"], a) for a in shot["actors"]]
    for kind, _, it in sorted(things, key=lambda t: t[1]):
        if kind == "layer" and it["floor"]:
            off = (it["alpha"].shape[1] - W) / 2
            hr, fr = shot["horizon"], shot["floor_row"]
            for r in range(0, H, 2):
                dd = ((r + 1) / DENSITY - hr) / (fr - hr)
                if dd > 0:
                    lay(it["rgb"][r:r + 2], it["alpha"][r:r + 2], -off - camera * dd * DENSITY, r)
        elif kind == "layer":
            off = (it["alpha"].shape[1] - W) / 2
            lay(it["rgb"], it["alpha"], -off - camera * it["depth"] * DENSITY, 0)
        else:
            f = it["cheers"] if cheering and it["cheers"] else it["frames"]
            k = f[(tick // it["pace"] + it["phase"]) % len(f)]
            lift = it["bob"][0] * math.sin(2 * PI * tick / it["bob"][1]) * DENSITY if it["bob"][1] else 0
            lay(k["rgb"], k["alpha"], k["x"] - camera * it["depth"] * DENSITY + tick * it["drift"] * DENSITY, k["y"] + lift, hard=not it["soft"])
    for im, x, flip in fighters:
        im = im[:, ::-1] if flip else im
        ax = 138 if not flip else 320 - 138
        lay(im[..., :3] / 255, im[..., 3] / 255, 576 + (x - camera) * DENSITY - ax, shot["floor_row"] * DENSITY - 266)
    for l in shot["layers"]:
        if l["over"]:
            off = (l["alpha"].shape[1] - W) / 2
            lay(l["rgb"], l["alpha"], -off - camera * l["depth"] * DENSITY, 0)
    vw, vh = int(view[0] * DENSITY), int(view[1] * DENSITY)
    bottom = int((shot["floor_row"] + view[1] * 0.17) * DENSITY)
    x0 = pad + 576 - vw // 2
    return np.clip(out[max(0, bottom - vh):bottom, x0:x0 + vw], 0, 1)
