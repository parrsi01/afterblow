"""Paints the app icon: Juno and her echo in front of the stopped clock.

    python icon.py <icon.png>

256 pixels across, each four by four in the finished file.
"""
from portraits import *
from pack import sharpen

SIDE, BLOCK = 256, 4


def picture(model, size, center, wide, yaw=0.0):
    """One model as RGBA, shot like a fighter."""
    import bpy
    sc = fresh(size, size, int(os.environ.get("SAMPLES", 64)), threads=int(os.environ.get("THREADS", 2)))
    studio(sc)
    bpy.data.objects.remove(sc.camera)
    flat_camera(sc, center, wide, 0.05, yaw)
    scratch = f"/dev/shm/icon{os.getpid()}.exr"
    im = finish(take(sc, model, scratch))[0]
    os.remove(scratch)
    solid = im[..., 3] == 255
    im[..., :3] = np.where(solid[..., None], np.round(sharpen(im[..., :3].astype(np.float32), solid, 0.35)), im[..., :3])
    return im


def dial(size):
    m = Model()
    clock_face(m, vec(0, 0, 0), vec(0, -1, 0), vec(0, 0, 1), 30, Mat(0xFFBE2E, 0xFFBE2E, rough=0.4, glow=0.3), thick=1.6, glow=0.25, detail=0.5)
    return picture(m, size, (0, 0, 0), 62)


def hero(size, wide=31.0):
    """Head and shoulders; the picture is wider than `size` so that her scarf has room."""
    f = build("juno", bust("juno", "fierce"), detail=2.4)
    h = f.rig.head
    more = 1.5
    im = picture(f.m, int(size * more), (h.o[0] - 1.6, 0, h.o[2] - 14.5 * f.rig.hs + wide * more / 2), wide * more)
    return im


def echo(im, tint, strength):
    """The same drawing seen through a bad screen, as `EffectArt.ghost` does it."""
    rgb, solid = im[..., :3] / 255.0, im[..., 3] > 127
    light = (rgb @ np.array([0.3, 0.55, 0.15]))[..., None]
    tint, white = np.array(tint) / 255.0, np.ones(3)
    deep = tint * 0.28 + np.array([0x1A, 0x10, 0x60]) / 255.0 * 0.72
    body = np.where(light < 0.5, deep + (tint - deep) * light * 2, tint + (white - tint) * (light - 0.5) * 1.5)
    edge = solid & ~(np.roll(solid, 1, 0) & np.roll(solid, -1, 0) & np.roll(solid, 1, 1) & np.roll(solid, -1, 1))
    alpha = np.where(np.arange(len(im)) % 4 == 0, 0.45, 0.82)[:, None] * np.ones(solid.shape)
    body[edge], alpha[edge] = tint * 0.35 + white * 0.65, 1.0
    return np.concatenate([body, (alpha * solid * strength)[..., None]], -1)


def main():
    y, x = np.mgrid[0:SIDE, 0:SIDE].astype(float)
    # A sky that glows behind the clock, in steps that are broken up where they meet.
    d = np.hypot(x - 132, y - 108) / 190
    stops = np.array([[255, 178, 92], [244, 92, 108], [150, 44, 142], [74, 26, 112], [30, 14, 62]]) / 255.0
    at = np.clip(d, 0, 0.999) * (len(stops) - 1)
    at = np.clip(np.floor(at * 5 + np.tile(BAYER, (SIDE // 4, SIDE // 4))) / 5, 0, len(stops) - 1.001)
    low = at.astype(int)
    im = stops[low] + (stops[low + 1] - stops[low]) * (at - low)[..., None]

    def lay(part, left, top):
        x0, y0 = max(0, left), max(0, top)
        x1, y1 = min(SIDE, left + part.shape[1]), min(SIDE, top + part.shape[0])
        p = part[y0 - top:y1 - top, x0 - left:x1 - left]
        a = p[..., 3:]
        im[y0:y1, x0:x1] = im[y0:y1, x0:x1] * (1 - a) + p[..., :3] * a

    face = dial(212)
    shade = np.zeros((212, 212, 4))
    shade[..., 3] = (face[..., 3] > 0) * 0.35
    lay(shade, 30, 8)
    lay(face / 255.0, 26, 2)

    juno = hero(212)
    size = len(juno)
    top, left = SIDE - size, 38 - (size - 212) // 2
    lay(echo(juno, (0x5C, 0xE4, 0xFF), 0.55), left - 82, top + 8)
    lay(echo(juno, (0x5C, 0xE4, 0xFF), 0.92), left - 44, top + 4)
    rim = np.zeros((size, size, 4))
    solid = juno[..., 3] > 127
    reach = np.zeros_like(solid)
    for dy in range(-3, 4):
        for dx in range(-3, 4):
            if dx * dx + dy * dy <= 10:
                reach |= px.shifted(solid, dx, dy, False).astype(bool)
    rim[..., :3], rim[..., 3] = np.array([0x16, 0x0C, 0x2C]) / 255.0, reach
    lay(rim, left, top)
    lay(juno / 255.0, left, top)

    out = Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8))
    out.resize((SIDE * BLOCK, SIDE * BLOCK), Image.NEAREST).save(sys.argv[1])
    print("icon", out.size, flush=True)


if __name__ == "__main__":
    main()
