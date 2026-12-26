"""Packs the scenes, and the things that fly about in a fight. Used by pack.py."""
import json, os, pickle
import numpy as np
from pack import File, indexed, sharpen

DENSITY = 1.8
WIDE, TALL = 1152, 576
BAYER = (np.array([[0, 32, 8, 40, 2, 34, 10, 42], [48, 16, 56, 24, 50, 18, 58, 26], [12, 44, 4, 36, 14, 46, 6, 38], [60, 28, 52, 20, 62, 30, 54, 22],
                   [3, 35, 11, 43, 1, 33, 9, 41], [51, 19, 59, 27, 49, 17, 57, 25], [15, 47, 7, 39, 13, 45, 5, 37], [63, 31, 55, 23, 61, 29, 53, 21]]) + 0.5) / 64 - 0.5


def solid(rgb, alpha, crisp=0.4, cut=0.5):
    """A render with hard edges as RGBA bytes."""
    a = alpha > cut
    c = np.clip(rgb, 0, 1) * 255
    if crisp:
        c = sharpen(c.astype(np.float32), a, crisp)
    out = np.zeros((*a.shape, 4), np.uint8)
    out[..., :3] = np.clip(np.round(c), 0, 255)
    out[..., 3] = a * 255
    out[~a] = 0
    return out


def gradient(rgb, strength=3.0):
    """A sky as bytes, with the steps between its colours broken up."""
    h, w = rgb.shape[:2]
    noise = np.tile(BAYER, (h // 8 + 1, w // 8 + 1))[:h, :w, None] * strength
    out = np.full((h, w, 4), 255, np.uint8)
    out[..., :3] = np.clip(np.round(np.clip(rgb, 0, 1) * 255 + noise), 0, 255)
    return out


def stages(source, folder, which):
    os.makedirs(folder, exist_ok=True)
    names = [f[:-4] for f in sorted(os.listdir(source)) if f.endswith(".pkl")] if which == "all" else which.split(",")
    total = 0
    for name in names:
        shot = pickle.load(open(os.path.join(source, name + ".pkl"), "rb"))
        f = File()
        bottom = TALL - 8                                     # nothing shows below this row
        sky = gradient(shot["sky"][:int(200 * DENSITY)])
        palettes, pictures = indexed([[sky]], 240)
        layers, actors = [], []
        layers.append(dict(picture=f.add(pictures[0], 0, 0, f.add_palettes(palettes)), depth=0.0, order=-1.0, floor=False, over=False))
        for l in shot["layers"]:
            im = solid(l["rgb"], l["alpha"])[:bottom]
            if l["floor"]:
                im[:int(shot["horizon"] * DENSITY) + 1] = 0
            left = -(im.shape[1] - WIDE) // 2
            palettes, pictures = indexed([[im]], 250)
            layers.append(dict(picture=f.add(pictures[0], left, 0, f.add_palettes(palettes)), depth=round(l["depth"], 5), order=round(l["order"], 5),
                               floor=bool(l["floor"]), over=bool(l["over"])))
        for a in shot["actors"]:
            shots = a["frames"] + a["cheers"]
            seen, ids = {}, []
            images = [[solid(s["rgb"], s["alpha"])] for s in shots]
            if not any(i[0][..., 3].any() for i in images):
                continue
            palettes, pictures = indexed(images, 200)
            p = f.add_palettes(palettes)
            for s, im in zip(shots, pictures):
                ids.append(f.add(im, s["x"], s["y"], p))
            n = len(a["frames"])
            actors.append(dict(frames=ids[:n], cheers=ids[n:], depth=round(a["depth"], 5), order=round(a["order"], 5), pace=int(a["pace"]), phase=int(a["phase"]),
                               drift=float(a["drift"]), lift=float(a["bob"][0]), beat=int(a["bob"][1])))
        lights = [dict(x=int(round(l["x"])), y=int(round(l["y"])), radius=int(l["radius"]), color=l["color"], depth=round(l["depth"], 5)) for l in shot["lights"]]
        tint = shot.get("tint") or (0xFFFFFF, 0.0)
        f.extra["stage"] = dict(weather=shot["weather"], tint=tint[0], tintAmount=tint[1], layers=layers, actors=actors, lights=lights)
        size, raw = f.write(os.path.join(folder, name + ".art"))
        total += size
        print(f"{name}: {len(layers)} layers, {len(actors)} moving things, {len(f.pictures)} pictures, {size / 1024:.0f} KB ({raw / 1e6:.1f} MB unpacked)", flush=True)
    print(f"together {total / 1e6:.1f} MB")


def things(source, folder, what="things"):
    """Projectiles and power-ups, or the goods in the shop: one file, one or more drawings each,
    measured from their middle."""
    d = np.load(os.path.join(source, what + ".npz"))
    f = File()
    actions = {}
    keys = [str(k) for k in d["keys"]]
    names = list(dict.fromkeys(k.split(":")[0] for k in keys))
    for name in names:
        images = [[d[k]] for k in keys if k.split(":")[0] == name]
        palettes, pictures = indexed(images, 96 if what == "things" else 200)
        p = f.add_palettes(palettes)
        first = None
        for im in pictures:
            i = f.add(im, -im.shape[1] // 2, -im.shape[0] // 2, p)
            first = i if first is None else first
        actions[name] = [first, len(pictures)]
    f.extra["actions"] = actions
    size, raw = f.write(os.path.join(folder, what + ".art"))
    print(f"{what}: {len(names)} kinds, {len(f.pictures)} pictures, {size / 1024:.0f} KB")
