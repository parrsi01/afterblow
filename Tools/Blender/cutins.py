"""One large picture of every fighter, for the moment a surge gets through.

    python cutins.py <out folder> juno,bram|all

Close by, from slightly below and with a real lens, so that whatever they are holding comes out
of the picture. They face right; the game turns them round for the other side. The lower edge
cuts them off at the hip, which is where the band ends that the game shows them on.
"""
from sprites import *

WIDE, TALL = 372, 256
UNIT = 5.3                    # at most this many art pixels per unit

# Which drawing of the signature blow each of them starts from, and what is different: words for
# the pose, or for the camera (`yaw` degrees round to their front, `pitch` up, `roll`, `away`, `cut`
# units above or below the hip where the picture ends).
SHOTS = dict(
    juno=dict(key=3, aim=16, lean=4, hf=(23, 0, 2), hb=(21, 0, -3)), bram=dict(key=3), sable=dict(key=2), rook=dict(key=3),
    mika=dict(key=3, aim=22, lean=2, hf=(22, 0, 2), hb=(20, 0, -3)), ines=dict(key=3), tobias=dict(key=3), vesper=dict(key=1), kato=dict(key=1),
    nova=dict(key=3, aim=20, lean=2, hf=(22, 2, 2), hb=(18, 1, -3)), wen=dict(key=3, aim=-24, lean=12, hf=(20, 2, 2), hb=(18, 2, -3)), dex=dict(key=1),
    ysolde=dict(key=2, yaw=50, look=42, hf=(31, -6, 1), pitch=-3), bolt=dict(key=3), odile=dict(key=2), pim=dict(key=1), ash=dict(key=1), silas=dict(key=3), lumen=dict(key=1), warden=dict(key=1),
)
LENS = ("yaw", "pitch", "roll", "away", "cut", "unit")


def shot(who):
    """(pose, camera) of one fighter."""
    own = dict(SHOTS[who])
    blow = acts.signature(who, acts.stance(acts.STYLE[who]))
    keys = blow.wind + blow.hit
    p = dict(keys[min(own.pop("key"), len(keys) - 1)])
    lens = {k: own.pop(k) for k in LENS if k in own}
    return acts.as_rig(acts.pose(p, **dict(dict(gear=True, face="fierce", look=34), **own))), lens


def frame(sc, f, scale=1.0, yaw=40.0, pitch=-9.0, roll=0.0, away=118.0, cut=-3.0, unit=UNIT):
    """Puts the camera there and turns its lens so that everything above the cut is in the picture."""
    import bpy
    from mathutils import Matrix, Vector
    y, p = math.radians(yaw), math.radians(pitch)
    back = vec(math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p))
    focus = np.asarray(f.rig.chest.o, float) + vec(0, 0, 6)
    turned = Vector([float(v) for v in back]).to_track_quat("Z", "Y").to_matrix() @ Matrix.Rotation(math.radians(roll), 3, "Z")
    right, up = np.array(turned.col[0]), np.array(turned.col[1])

    def seen(v):
        d = np.asarray(v, float) - focus
        k = away / (away - d @ back)
        return (d @ right) * k, (d @ up) * k
    low = seen(f.rig.hip + vec(0, 0, cut))[1]
    x, h = seen(np.concatenate(f.m.v))
    x, h = x[h > low], h[h > low]
    s = min(unit, (WIDE - 10) / (x.max() - x.min()), (TALL - 6) / (h.max() - low))
    wide = WIDE / s
    data = bpy.data.cameras.new("cam")
    data.sensor_fit, data.sensor_width, data.lens = "HORIZONTAL", 36, 36 * away / wide
    data.shift_x, data.shift_y = float((x.max() + x.min()) / 2 / wide), float((low + TALL / 2 / s) / wide)
    data.clip_start, data.clip_end = 1, 2000
    ob = bpy.data.objects.new("cam", data)
    sc.collection.objects.link(ob)
    ob.location = [float(v) for v in focus + back * away]
    ob.rotation_euler = turned.to_euler()
    sc.camera = ob
    return s


def shoot(who, samples, scale=1.0, detail=1.5):
    p, lens = shot(who)
    f = build(who, p, detail=detail)
    settle(f.m, p, f.rig)
    sc = fresh(int(WIDE * scale), int(TALL * scale), samples, threads=int(os.environ.get("THREADS", 1)))
    s = frame(sc, f, **lens)
    # The same light as always, only turned round with the camera.
    y = math.radians(lens.get("yaw", 40.0))
    turned = lambda a, b, c: (a * math.cos(y) - b * math.sin(y), a * math.sin(y) + b * math.cos(y), c)
    ambient(sc, 0xC9D6FF, 0x6A4A5E, 0.7)
    sun(turned(0.55, -0.75, 0.85), 0xFFF0D8, 3.4, 0.12)
    sun(turned(-0.85, 0.55, 0.40), 0x9EC4FF, 5.2, 0.1)
    sun(turned(0.2, -0.3, -0.8), 0xFFC9A0, 0.4, 0.5)
    return finish(take(sc, f.m, f"/dev/shm/cut{os.getpid()}.exr")), s


def main():
    folder, names = sys.argv[1], sys.argv[2].split(",")
    os.makedirs(folder, exist_ok=True)
    for who in ORDER if names == ["all"] else names:
        (a, b), s = shoot(who, int(os.environ.get("SAMPLES", 40)))
        np.savez_compressed(os.path.join(folder, who + ".npz"), keys=np.array(["cut"]), first=np.array([a]), second=np.array([b]))
        print(who, "cut", round(s, 2), flush=True)


if __name__ == "__main__":
    main()
