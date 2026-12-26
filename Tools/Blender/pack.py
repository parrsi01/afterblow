"""Turns renders into the picture files the game reads.

    python pack.py fighters <renders> <out folder> juno,bram|all [<folder with replacements>]
    python pack.py portraits <renders> <out folder> juno,bram|all
    python pack.py cutins <renders> <out folder> juno,bram|all
    python pack.py stages <renders> <out folder> mill,cove|all
    python pack.py things|goods <renders> <out folder>

A file is the letters AFB1, the length of what follows once unpacked, and one DEFLATE
stream holding: the length of a JSON header, the header, and one byte per pixel. Pixels
are numbers in a palette; number 0 is empty. Fighters have two palettes for the same
pixels, one per colour set.
"""
import json, os, struct, sys, zlib
import numpy as np

COLORS = 176


def sharpen(rgb, solid, amount=0.5):
    """Brings back the crispness that smoothing took, inside the figure only."""
    w = solid.astype(np.float32)[..., None]
    total, weight = rgb * w * 4, w * 4
    for dy, dx, k in ((0, 1, 2), (0, -1, 2), (1, 0, 2), (-1, 0, 2), (1, 1, 1), (1, -1, 1), (-1, 1, 1), (-1, -1, 1)):
        total += np.roll(rgb * w, (dy, dx), (0, 1)) * k
        weight += np.roll(w, (dy, dx), (0, 1)) * k
    soft = total / np.maximum(weight, 1e-6)
    return np.where(w > 0, np.clip(rgb + (rgb - soft) * amount, 0, 255), rgb)


def palette(samples, count, seed=1, rounds=14):
    """k-means over rows of numbers, started from points far apart."""
    rng = np.random.default_rng(seed)
    rows, weights = np.unique((samples / 3).astype(np.int16), axis=0, return_counts=True)
    rows = rows.astype(np.float32) * 3 + 1.0
    weights = weights.astype(np.float32) ** 0.72       # rare colours count for more than their area
    if len(rows) <= count:
        return rows
    if len(rows) > 60000:
        pick = rng.choice(len(rows), 60000, replace=False, p=weights / weights.sum())
        rows, weights = rows[pick], weights[pick]
    centers = [rows[np.argmax(weights)]]
    near = ((rows - centers[0]) ** 2).sum(1)
    for _ in range(count - 1):
        p = near * weights
        k = rng.choice(len(rows), p=p / p.sum())
        centers.append(rows[k])
        near = np.minimum(near, ((rows - rows[k]) ** 2).sum(1))
    centers = np.array(centers)
    from scipy.spatial import cKDTree
    for _ in range(rounds):
        _, who = cKDTree(centers).query(rows)
        total = np.zeros_like(centers)
        np.add.at(total, who, rows * weights[:, None])
        mass = np.bincount(who, weights, len(centers))
        alive = mass > 0
        centers[alive] = total[alive] / mass[alive, None]
    return centers


def indexed(images, count=COLORS, second=0.62):
    """Images as [first RGBA] or [first RGBA, second RGBA] to one palette per set and index pictures.

    Returns (palettes, pictures). See-through pixels keep their own few entries."""
    from scipy.spatial import cKDTree
    sets = len(images[0])
    weigh = np.concatenate([np.array([0.95, 1.15, 0.8]) * (1 if k == 0 else second) for k in range(sets)])
    solid, faint = [], []
    for im in images:
        a = im[0][..., 3]
        joint = np.concatenate([v[..., :3] for v in im], -1).astype(np.float32)
        solid.append(joint[a == 255])
        half = (a > 0) & (a < 255)
        faint.append(np.concatenate([joint[half], a[half][:, None]], 1))
    solid, faint = np.concatenate(solid), np.concatenate(faint)
    ghosts = np.zeros((0, solid.shape[1] + 1), np.float32)
    if len(faint):
        rows, many = np.unique((faint / 4).round() * 4, axis=0, return_counts=True)
        ghosts = rows[np.argsort(-many)][:24].astype(np.float32)
    count = min(count, 254 - len(ghosts))
    centers = palette(solid * weigh, count) / weigh
    tree = cKDTree(centers * weigh)
    ghost_tree = cKDTree(ghosts) if len(ghosts) else None
    pictures = []
    for im in images:
        a = im[0][..., 3]
        joint = np.concatenate([v[..., :3] for v in im], -1).astype(np.float32)
        out = np.zeros(a.shape, np.uint8)
        full, half = a == 255, (a > 0) & (a < 255)
        if full.any():
            out[full] = 1 + tree.query(joint[full] * weigh)[1]
        if half.any():
            out[half] = 1 + len(centers) + ghost_tree.query(np.concatenate([joint[half], a[half][:, None]], 1))[1]
        pictures.append(out)
    palettes = []
    for k in range(sets):
        c = np.clip(np.round(np.concatenate([centers[:, k * 3:k * 3 + 3], ghosts[:, k * 3:k * 3 + 3]])), 0, 255).astype(np.uint32)
        alpha = np.concatenate([np.full(len(centers), 255), ghosts[:, -1]]).astype(np.uint32) if len(ghosts) else np.full(len(centers), 255, np.uint32)
        palettes.append([0] + [int(v) for v in (c[:, 0] | c[:, 1] << 8 | c[:, 2] << 16 | alpha << 24)])
    return palettes, pictures


class File:
    """Collects pictures and writes them down."""

    def __init__(self):
        self.palettes, self.pictures, self.data, self.seen, self.size, self.extra = [], [], [], {}, 0, {}

    def add_palettes(self, sets):
        self.palettes.append(sets)
        return len(self.palettes) - 1

    def add(self, picture, x, y, palette):
        """Trims a picture whose top left corner is at (x, y) and stores it once."""
        rows, cols = np.nonzero(picture.any(1))[0], np.nonzero(picture.any(0))[0]
        if len(rows) == 0:
            picture, x, y = np.zeros((1, 1), np.uint8), 0, 0
        else:
            picture = picture[rows[0]:rows[-1] + 1, cols[0]:cols[-1] + 1]
            x, y = x + int(cols[0]), y + int(rows[0])
        raw = picture.tobytes()
        if (raw, picture.shape) not in self.seen:
            self.seen[(raw, picture.shape)] = self.size
            self.data.append(raw)
            self.size += len(raw)
        h, w = picture.shape
        self.pictures.append([w, h, int(x), int(y), palette, self.seen[(raw, picture.shape)]])
        return len(self.pictures) - 1

    def write(self, path):
        head = json.dumps(dict(palettes=self.palettes, pictures=self.pictures, **self.extra), separators=(",", ":")).encode()
        body = struct.pack("<I", len(head)) + head + b"".join(self.data)
        c = zlib.compressobj(9, zlib.DEFLATED, -15, 9)
        packed = c.compress(body) + c.flush()
        with open(path, "wb") as f:
            f.write(b"AFB1" + struct.pack("<I", len(body)) + packed)
        return len(packed), len(body)


def names(arg, order):
    return order if arg == "all" else arg.split(",")


def fighters(source, folder, who, patches=None):
    from sprites import ANCHOR
    os.makedirs(folder, exist_ok=True)
    total = 0
    for name in who:
        d = dict(np.load(os.path.join(source, name + ".npz")))
        keys, first, second = [str(k) for k in d["keys"]], d["first"], d["second"]
        if patches and os.path.exists(os.path.join(patches, name + ".npz")):
            p = np.load(os.path.join(patches, name + ".npz"))
            for k, a, b in zip(p["keys"], p["first"], p["second"]):
                first[keys.index(str(k))], second[keys.index(str(k))] = a, b
        images = []
        for a, b in zip(first, second):
            pair = []
            for im in (a, b):
                im = im.copy()
                low = im[ANCHOR[1] + 3:]
                low[(low[..., 3] > 0) & (low[..., 3] < 255)] = 0
                im[ANCHOR[1] + 8:] = 0
                solid = im[..., 3] == 255
                im[..., :3] = np.where(solid[..., None], np.round(sharpen(im[..., :3].astype(np.float32), solid)), im[..., :3])
                pair.append(im)
            images.append(pair)
        palettes, pictures = indexed(images)
        f = File()
        p = f.add_palettes(palettes)
        actions = {}
        for k, im in zip(keys, pictures):
            action = k.split(":")[0]
            index = f.add(im, -ANCHOR[0], -ANCHOR[1], p)
            actions.setdefault(action, [index, 0])[1] += 1
        f.extra["actions"] = actions
        size, raw = f.write(os.path.join(folder, name + ".art"))
        total += size
        print(f"{name}: {len(keys)} drawings, {size / 1024:.0f} KB ({raw / 1e6:.1f} MB unpacked)", flush=True)
    print(f"together {total / 1e6:.1f} MB")


def portraits(source, folder, who):
    os.makedirs(folder, exist_ok=True)
    total = 0
    for name in who:
        d = np.load(os.path.join(source, name + ".npz"))
        images = []
        for a, b in zip(d["first"], d["second"]):
            pair = []
            for im in (a, b):
                im = im.copy()
                solid = im[..., 3] == 255
                im[..., :3] = np.where(solid[..., None], np.round(sharpen(im[..., :3].astype(np.float32), solid, 0.35)), im[..., :3])
                pair.append(im)
            images.append(pair)
        palettes, pictures = indexed(images, 200)
        f = File()
        p = f.add_palettes(palettes)
        f.extra["actions"] = {str(k): [f.add(im, 0, 0, p), 1] for k, im in zip(d["keys"], pictures)}
        total += f.write(os.path.join(folder, name + ".face.art"))[0]
    print(f"{len(who)} portraits, {total / 1024:.0f} KB")


def cutins(source, folder, who):
    """The large pictures of `cutins.py`, measured from the middle of their lower edge."""
    os.makedirs(folder, exist_ok=True)
    total = 0
    for name in who:
        d = np.load(os.path.join(source, name + ".npz"))
        pair = []
        for im in (d["first"][0], d["second"][0]):
            im = im.copy()
            solid = im[..., 3] == 255
            im[..., :3] = np.where(solid[..., None], np.round(sharpen(im[..., :3].astype(np.float32), solid, 0.4)), im[..., :3])
            pair.append(im)
        palettes, pictures = indexed([pair], 220)
        f = File()
        tall, wide = pictures[0].shape
        f.extra["actions"] = {"cut": [f.add(pictures[0], -(wide // 2), -tall, f.add_palettes(palettes)), 1]}
        total += f.write(os.path.join(folder, name + ".cut.art"))[0]
    print(f"{len(who)} cut-ins, {total / 1024:.0f} KB")


def unpack(path, variant=0):
    """Reads a file back, for checking: (header, [RGBA pictures])."""
    raw = open(path, "rb").read()
    assert raw[:4] == b"AFB1"
    body = zlib.decompress(raw[8:], -15)
    n = struct.unpack("<I", body[:4])[0]
    head, data = json.loads(body[4:4 + n]), np.frombuffer(body, np.uint8, offset=4 + n)
    out = []
    for w, h, x, y, p, at in head["pictures"]:
        colors = np.array(head["palettes"][p][min(variant, len(head["palettes"][p]) - 1)], np.uint32)
        out.append(colors[data[at:at + w * h].reshape(h, w)].view(np.uint8).reshape(h, w, 4))
    return head, out


if __name__ == "__main__":
    what, source, folder = sys.argv[1:4]
    if what == "fighters":
        from cast import ORDER
        fighters(source, folder, names(sys.argv[4], ORDER), sys.argv[5] if len(sys.argv) > 5 else None)
    elif what == "portraits":
        from cast import ORDER
        portraits(source, folder, names(sys.argv[4], ORDER))
    elif what == "cutins":
        from cast import ORDER
        cutins(source, folder, names(sys.argv[4], ORDER))
    else:
        from packstage import stages, things
        stages(source, folder, sys.argv[4]) if what == "stages" else things(source, folder, what)
