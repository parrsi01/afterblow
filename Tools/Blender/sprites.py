"""Renders every drawing of the fighters to pixel art.

    python sprites.py <out folder> juno,bram [action[:frame],...]

Each fighter becomes one .npz with the colours of both sets.
"""
import json, os, sys, time
from PIL import Image, ImageDraw
from cast import *
import acts
import gear
import pixels as px

DENSITY = 1.8                 # art pixels per game unit
WIDTH, HEIGHT = 320, 288
ANCHOR = (138, 266)           # the pixel on the floor between the feet
PITCH = 0.13


def studio(sc, density=DENSITY, width=WIDTH, height=HEIGHT, anchor=ANCHOR, pitch=PITCH):
    """The light every fighter is shot in: warm from the front, cold from behind."""
    ambient(sc, 0xC9D6FF, 0x6A4A5E, 0.78)
    sun((0.55, -0.75, 0.85), 0xFFF0D8, 3.3, 0.15)
    sun((-0.75, 0.65, 0.45), 0x9EC4FF, 4.4, 0.1)
    sun((0.2, -0.3, -0.8), 0xFFC9A0, 0.35, 0.5)
    cx = (width / 2 - anchor[0]) / density
    cz = (anchor[1] - height / 2) / density
    flat_camera(sc, (cx, 0, cz / math.cos(pitch)), width / density, pitch)


def turner(pose, rig):
    """Turns points the way the whole body is turned: head over heels first, then round."""
    flip, spin = math.radians(pose.get("flip", 0)), math.radians(pose.get("spin", 0))
    c = vec(rig.hip[0], 0, rig.hip[2] + 7 * rig.tall)
    cf, sf, cs, ss = math.cos(flip), math.sin(flip), math.cos(spin), math.sin(spin)
    m = np.array([[cs, -ss, 0], [ss, cs, 0], [0, 0, 1]]) @ np.array([[cf, 0, sf], [0, 1, 0], [-sf, 0, cf]])
    if abs(flip) + abs(spin) < 1e-6:
        return None
    return lambda p: (np.asarray(p, float) - c) @ m.T + c, m


def settle(model, pose, rig):
    """Turns the figure and rests loose things on the floor."""
    t = turner(pose, rig)
    for v, n in zip(model.v, model.n):
        if t:
            v[:] = t[0](v)
            n[:] = n @ t[1].T
        np.maximum(v[:, 2], -1.3, out=v[:, 2])


def take(sc, model, path):
    """Renders one model and cleans up after itself."""
    import bpy
    ob = model.object()
    try:
        return render(sc, path)
    finally:
        mesh = ob.data
        bpy.data.objects.remove(ob)
        bpy.data.meshes.remove(mesh)


# How far each weapon reaches from the hand, and where it points.
WEAPONS = dict(ysolde=(lambda f: unit(f * 0.8 + vec(0.62, 0, 0.16)), 39), tobias=(lambda f: unit(vec(0.55, 0.12, 0.84) + f * 0.25), 30),
               odile=(lambda f: unit(f + vec(0.2, 0, 0.35)), 17), ash=(lambda f: unit(f + vec(0.1, 0, 0.1)), 13), dex=(lambda f: unit(vec(0.7, 0, 0.6)), 15),
               wen=(lambda f: f, 8), sable=(lambda f: vec(0, 0, 1), 15), lumen=(lambda f: vec(-0.3, 0, 0.95), 22))


def edge(who, kind, rig):
    """The outer and inner end of what cuts through the air."""
    r = rig
    if kind == "gear":
        return gear.edge(who, rig)
    along = lambda a, b: unit(b - a)
    if kind in ("handF", "handB", "weaponF", "weaponB"):
        e, h = (r.elbowF, r.handF) if kind[-1] == "F" else (r.elbowB, r.handB)
        f = along(e, h)
        if kind.startswith("weapon") and who in WEAPONS:
            d, long = WEAPONS[who]
            return h + d(f) * long, h + d(f) * long * 0.3
        return h + f * 7, mix(e, h, 0.45)
    if kind in ("footF", "footB"):
        k, a, fr = (r.kneeF, r.ankleF, r.footF) if kind[-1] == "F" else (r.kneeB, r.ankleB, r.footB)
        return a + along(k, a) * 3.5 + fr.f * 3, mix(k, a, 0.25)
    if kind == "kneeB":
        return r.kneeB + vec(5, 0, 2), mix(r.hipB, r.kneeB, 0.4)
    if kind == "shoulder":
        return r.shoulderB + vec(5, 0, 6), r.hip + vec(3, 0, 0)
    if kind == "head":
        return r.head.at(6, 0, 8), r.head.at(0, 0, -6)
    if kind == "body":
        return r.head.at(8, 0, 2), r.hip + vec(0, 0, -6)
    return r.ankleF + vec(5, 0, -3), r.ankleB + vec(-5, 0, -3)


def swoosh(who, look, drawing, density, anchor, color, shape=(HEIGHT, WIDTH), steps=10):
    """The path a blow cut through the air on its way here, as (rgb, alpha)."""
    kind, way = drawing.get("trail"), drawing.get("path")
    if not kind or not way:
        return None
    poses = way + [drawing]
    rows = []
    for k in range(len(poses) - 1):
        for i in range(steps + (k == len(poses) - 2)):
            p = acts.as_rig(acts.blend(poses[k], poses[k + 1], i / steps))
            rig = Rig(look, p)
            a, b = edge(who, kind, rig)
            turn_ = turner(p, rig)
            if turn_:
                a, b = turn_[0](a), turn_[0](b)
            to = lambda q: np.array((anchor[0] + q[0] * density, anchor[1] - (q[2] * math.cos(PITCH) + q[1] * math.sin(PITCH)) * density))
            rows.append((to(a), to(b)))
    n = len(rows) - 1
    # Round off the corners between key poses.
    path_ = np.array(rows)                                  # (n + 1, outer/inner, xy)
    for _ in range(3):
        path_[1:-1] = path_[1:-1] * 0.4 + (path_[:-2] + path_[2:]) * 0.3
    way_ = np.gradient(path_[:, 0], axis=0)
    way_ /= np.maximum(1e-6, np.linalg.norm(way_, axis=1, keepdims=True))
    across = np.stack([-way_[:, 1], way_[:, 0]], 1)
    span = ((path_[:, 1] - path_[:, 0]) * across).sum(1)
    # An arc seen from its edge still has some body.
    least = 4.5 * density
    for i in np.nonzero(np.abs(span) < least)[0]:
        side = 1 if span[i] >= 0 else -1
        path_[i, 1] = path_[i, 0] + across[i] * side * least
    rows = [(r[0], r[1]) for r in path_]
    lengths = [np.linalg.norm(rows[i + 1][0] - rows[i][0]) for i in range(n)]
    whole = sum(lengths)
    if whole < 9 * density:
        return None
    # How old each point of the path is, by distance: 0 at the tail, 1 at the blow.
    age = np.concatenate([[0], np.cumsum(lengths)]) / whole
    k = 3
    h, w = shape
    im = Image.new("F", (w * k, h * k), 0)
    d = ImageDraw.Draw(im)
    for i in range(n):
        t0, t1 = age[i], age[i + 1]
        lift0, lift1 = 1 - t0, 1 - t1          # the tail closes to a point at the outer edge
        a0, a1 = rows[i][0], rows[i + 1][0]
        b0, b1 = a0 + (rows[i][1] - a0) * (1 - 0.9 * lift0), a1 + (rows[i + 1][1] - a1) * (1 - 0.9 * lift1)
        for band, strength in ((1.0, 0.45), (0.62, 0.75), (0.28, 1.0)):
            c0, c1 = a0 + (b0 - a0) * band, a1 + (b1 - a1) * band
            d.polygon([tuple(a0 * k), tuple(a1 * k), tuple(c1 * k), tuple(c0 * k)], fill=float(strength * (0.2 + 0.8 * t1)))
    alpha = np.asarray(im.resize((w, h), Image.BOX))
    level = np.where(alpha > 0.66, 0.90, np.where(alpha > 0.38, 0.62, np.where(alpha > 0.15, 0.32, 0.0)))
    # Nothing cuts through the floor.
    level[anchor[1] + 3:] = 0
    c = np.array([(color >> 16) & 255, (color >> 8) & 255, color & 255]) / 255
    rgb = np.where((alpha > 0.66)[..., None], 0.18 * c + 0.82, np.where((alpha > 0.38)[..., None], 0.55 * c + 0.45, c))
    return rgb, level


BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16


def finish(passes, streaks=(None, None), fade=0.0):
    """Both colour sets of one drawing as RGBA bytes."""
    out = []
    first, cover = px.flatten(passes)
    h, w = cover.shape
    for variant, rgb in enumerate((first, px.recolored(passes))):
        im = px.lines(px.grade(rgb), cover, passes["Depth"])
        if fade > 0:
            # Comes apart into dots.
            im[..., 3] *= np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w] >= fade * 0.94
        streak = streaks[variant]
        if streak is not None:
            under = im[..., 3] < 0.5
            im[under, :3] = streak[0][under]
            im[under, 3] = streak[1][under]
        out.append((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8))
    return out


def main():
    folder, names = sys.argv[1], sys.argv[2].split(",")
    only = [tuple(x.split(":")) for x in sys.argv[3].split(",")] if len(sys.argv) > 3 else None
    os.makedirs(folder, exist_ok=True)
    names = ORDER if names == ["all"] else names
    sc = fresh(WIDTH, HEIGHT, int(os.environ.get("SAMPLES", 20)), threads=int(os.environ.get("THREADS", 1)))
    studio(sc)
    scratch = f"/dev/shm/sprite{os.getpid()}.exr"
    for who in names:
        t, keys, first, second = time.time(), [], [], []
        spent = [0.0, 0.0, 0.0]
        look = CAST[who][1]
        for drawing in acts.everything(who):
            if only and not any(o[0] == drawing["action"] and (len(o) == 1 or int(o[1]) == drawing["frame"]) for o in only):
                continue
            t0 = time.time()
            p = acts.as_rig(drawing)
            f = build(who, p, detail=0.75)
            settle(f.m, p, f.rig)
            t1 = time.time()
            passes = take(sc, f.m, scratch)
            t2 = time.time()
            streaks = [swoosh(who, look, drawing, DENSITY, ANCHOR, c) for c in (look.accent, alternate(look.accent))]
            a, b = finish(passes, streaks, p["fade"])
            spent = [spent[0] + t1 - t0, spent[1] + t2 - t1, spent[2] + time.time() - t2]
            keys.append(f"{drawing['action']}:{drawing['frame']}")
            first.append(a)
            second.append(b)
        np.savez_compressed(os.path.join(folder, who + ".npz"), keys=np.array(keys), first=np.array(first), second=np.array(second))
        print(who, len(keys), "drawings", round(time.time() - t, 1), "s  (model %.1f, render %.1f, pixels %.1f)" % tuple(spent), flush=True)
    if os.path.exists(scratch):
        os.remove(scratch)


if __name__ == "__main__":
    main()
