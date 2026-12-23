"""Head and shoulders of every fighter, for menus, dialogue and the life bars.

    python portraits.py <out folder> juno,bram|all [neutral,fierce,...]
"""
from sprites import *

SIZE = 144
MOODS = ("neutral", "fierce", "hurt", "happy", "closed")


def bust(who, mood):
    """A calm upright pose with the fists out of the picture."""
    s = acts.stance(acts.STYLE[who])
    # Chins go down in anger, and up in triumph.
    lean = min(s["lean"], 5) + dict(fierce=4, hurt=7, happy=-3).get(mood, 0)
    p = acts.pose(s, hip=(0, 37), lean=lean, twist=41, hips=34, look=49, hf=(5, -24), hb=(-6, -24), ff=(8, 3), fb=(-8, 3),
                  ef=None, eb=None, kf=None, kb=None, head=dict(fierce=(1, -0.5), hurt=(1, -1)).get(mood, (0, 0)), held=False, face=mood)
    return dict(acts.as_rig(p), flow=[-1.0, 0.0, 0.3], side=dict(hurt=5, happy=-3).get(mood, 0))


def main():
    folder, names = sys.argv[1], sys.argv[2].split(",")
    moods = sys.argv[3].split(",") if len(sys.argv) > 3 else MOODS
    os.makedirs(folder, exist_ok=True)
    names = ORDER if names == ["all"] else names
    scratch = f"/dev/shm/bust{os.getpid()}.exr"
    for who in names:
        look = CAST[who][1]
        first, second = [], []
        for mood in moods:
            pose = bust(who, mood)
            f = build(who, pose, detail=1.7)
            # From the collar to the top of the hair, or of the hat unless it is a very tall one.
            v = np.concatenate(f.m.v)
            above = v[np.abs(v[:, 0] - f.rig.head.o[0]) < 12 * f.rig.hs]
            top = min(float(above[:, 2].max()), f.rig.head.o[2] + 21 * f.rig.hs)
            low = f.rig.head.o[2] - 14.5 * f.rig.hs
            wide = min(38 * f.rig.hs, max(29 * f.rig.hs, top + 1.6 - low))
            center = max(low + wide / 2, top + 1.2 - wide / 2)
            sc = fresh(SIZE, SIZE, int(os.environ.get("SAMPLES", 40)), threads=int(os.environ.get("THREADS", 1)))
            studio(sc)
            import bpy
            bpy.data.objects.remove(sc.camera)
            flat_camera(sc, (f.rig.head.o[0] - 0.5, 0, center), wide, 0.05)
            a, b = finish(take(sc, f.m, scratch))
            first.append(a)
            second.append(b)
        np.savez_compressed(os.path.join(folder, who + ".npz"), keys=np.array(moods), first=np.array(first), second=np.array(second))
        print(who, "portraits", flush=True)
    if os.path.exists(scratch):
        os.remove(scratch)


if __name__ == "__main__":
    main()
