"""How everybody moves: stances, blows, specials, being hit, winning.

Every drawing starts as a pose. A move is a handful of key poses (wind-up, blow, follow-
through, recovery) and the drawings between them are worked out here, with the speed of
the body thrown into its hair and coat.

A pose is a dictionary. Lengths are game units for a figure 78 tall, angles are degrees:
    hip     where the hips are (x, height)
    lean    upper body tipped forwards; side: tipped towards the viewer
    twist   chest turned towards the viewer (36 at rest, negative shows the back shoulder leading)
    hips    pelvis, the same way; look: the head, the same way
    hf, hb  far (leading) and near hand from their shoulders, (forward, up[, depth])
    ff, fb  far and near foot, (x, height[, depth])
    ef, eb  which way the elbows point; kf, kb: the knees
    of, ob  hands open; tf, tb: toes pointed down by this much
    spin    whole body turned round its own axis; flip: head over heels, forwards
    aim     where the tool of a signature blow points: 0 forwards, 90 up; cant: towards the viewer
    face, held, gear (that tool instead of the usual one), tall (stretch)
"""
import json, math, sys

NUMBERS = ("lean", "side", "twist", "hips", "look", "spin", "flip", "tall", "aim", "cant")
PLACES = ("hip", "hf", "hb", "ff", "fb", "head")
WAYS = ("ef", "eb", "kf", "kb")
FLAGS = ("of", "ob", "face", "held", "tf", "tb", "gear")

REST = dict(hip=(0, 37), lean=7, side=0, twist=36, hips=32, look=35, spin=0, flip=0, tall=1.0, head=(0, 0),
            hf=(13, -7), hb=(9, -3), ff=(12, 3), fb=(-11, 3), ef=None, eb=None, kf=None, kb=None,
            of=False, ob=False, tf=None, tb=None, face="neutral", held=True, gear=False, aim=0, cant=0)


def pose(base, **change):
    p = dict(base)
    for k, v in change.items():
        assert k in REST, k
        p[k] = v
    return p


def nudge(base, **by):
    """The same pose with some numbers moved."""
    p = dict(base)
    for k, v in by.items():
        p[k] = tuple(a + b for a, b in zip(p[k], v)) if isinstance(v, (tuple, list)) else p[k] + v
    return p


def blend(a, b, t):
    out = {}
    near = a if t < 0.5 else b
    for k in NUMBERS:
        out[k] = a[k] + (b[k] - a[k]) * t
    for k in PLACES:
        x, y = a[k], b[k]
        if len(x) == len(y):
            out[k] = tuple(p + (q - p) * t for p, q in zip(x, y))
        else:
            out[k] = tuple(p + (q - p) * t for p, q in zip(x[:2], y[:2])) + ((near[k][2],) if len(near[k]) > 2 else ())
    for k in WAYS:
        x, y = a[k], b[k]
        out[k] = tuple(p + (q - p) * t for p, q in zip(x, y)) if x and y else near[k]
    for k in FLAGS:
        out[k] = near[k]
    return out


def ease_out(t):
    return 1 - (1 - t) ** 2.2


def ease_in(t):
    return t ** 2.0


def ease(t):
    return t * t * (3 - 2 * t)


# MARK: Stances

def stance(style):
    s = dict(REST)
    if style == "brawler":
        return s
    if style == "heavy":
        return pose(s, lean=9, hip=(-1, 36), hf=(13, -8), hb=(10, -5), ff=(14, 3), fb=(-13, 3), twist=40)
    if style == "nimble":
        return pose(s, lean=11, hip=(0, 35), hf=(14, -7), hb=(8, -4), ff=(14, 3), fb=(-12, 3), twist=30)
    if style == "upright":
        return pose(s, lean=2, hip=(0, 38), hf=(12, -10), hb=(1, -18), ff=(9, 3), fb=(-8, 3), twist=42, of=True)
    if style == "fencer":
        return pose(s, lean=3, hip=(-1, 34), hf=(17, -7), hb=(-9, 5), eb=(-0.4, -0.75, 1.0), ff=(16, 3), fb=(-13, 3), twist=52, hips=44, ob=True)
    if style == "elder":
        return pose(s, lean=20, hip=(-2, 35), hf=(12, -11), hb=(9, -12), head=(1.5, -1.5), ff=(8, 3), fb=(-8, 3), twist=34)
    if style == "robot":
        return pose(s, lean=3, hip=(0, 37), hf=(14, -11), hb=(7, -10), ff=(12, 3), fb=(-12, 3), twist=38)
    if style == "tall":
        return pose(s, lean=1, hip=(0, 39), hf=(9, -15), hb=(-3, -20), ff=(9, 3), fb=(-9, 3), twist=44, of=True)
    raise KeyError(style)


STYLE = dict(juno="nimble", bram="heavy", sable="upright", rook="heavy", mika="nimble", ines="upright", tobias="heavy", vesper="upright",
             kato="heavy", nova="upright", wen="elder", dex="brawler", ysolde="fencer", bolt="robot", odile="heavy", pim="nimble",
             ash="heavy", silas="tall", lumen="tall", warden="tall")


def low(s):
    """Crouching."""
    return pose(s, hip=(-2, 21.5), lean=18, hf=(13, -5), hb=(9, -1), ff=(14, 3), fb=(-12, 3, -7), kb=(1, -0.6, 0.1), head=(0, 0), ef=None, eb=None)


# MARK: Putting a blow together

class Blow:
    """Key poses of one attack: `wind` (one or more), `hit`, `through`, `back`."""

    def __init__(self, wind, hit, through=None, back=None, arc=None, trail=None, rest=None, over=1.0):
        self.wind = wind if isinstance(wind, list) else [wind]
        self.hit = hit if isinstance(hit, list) else [hit]
        self.through, self.back, self.arc, self.trail, self.rest, self.over = through, back, arc, trail, rest, over

    def frames(self, start, counts):
        """(wind, strike, settle) counts of drawings, from and back to the pose `start`."""
        n_wind, n_hit, n_back = counts
        rest = self.rest or start
        keys, out = [start] + self.wind, []
        for i in range(n_wind):
            t = ease_out((i + 1) / n_wind) * (len(keys) - 1)
            k = min(len(keys) - 2, int(t))
            out.append((blend(keys[k], keys[k + 1], t - k), None))
        last = self.wind[-1]
        hits = self.hit
        for i in range(n_hit):
            if len(hits) == 1:
                # The first drawing is still arriving, at full speed; then it lands and pushes on.
                if n_hit == 1:
                    p = hits[0]
                elif i == 0:
                    p = blend(last, hits[0], 0.72)
                else:
                    p = blend(hits[0], self.through or hits[0], 0.22 * (i - 1) / max(1, n_hit - 1))
            else:
                t = i / max(1, n_hit - 1) * (len(hits) - 1)
                k = min(len(hits) - 2, int(t))
                p = blend(hits[k], hits[k + 1], t - k)
            out.append((p, self.trail))
        through = self.through or hits[-1]
        back = self.back or blend(through, rest, 0.55)
        for i in range(n_back):
            t = (i + 1) / (n_back + 0.6)
            if t < 0.36:
                p = blend(hits[-1], through, ease_out(t / 0.36))
            elif t < 0.72:
                p = blend(through, back, ease((t - 0.36) / 0.36))
            else:
                p = blend(back, rest, ease((t - 0.72) / 0.28) * 0.85)
            out.append((p, self.trail if i == 0 and self.trail else None))
        return out


# MARK: Hands

def straight(s, near=False, reach=30, up=0, step=5, big=1.0):
    """A straight punch from either shoulder, with the whole body behind it."""
    x, z = s["hip"]
    if not near:
        wind = pose(s, hip=(x - 3, z - 0.5), lean=s["lean"] - 4, twist=20, hips=24, hf=(4, -7), hb=(9, -1), face="fierce")
        hit = pose(s, hip=(x + step, z - 1.5), lean=s["lean"] + 9 * big, twist=60, hips=46, hf=(reach, up, 0.5), hb=(4, -5), ff=(s["ff"][0] + step, 3), fb=(s["fb"][0] - 1, 4.5), face="fierce")
        thru = nudge(hit, hip=(1.0, -0.5), lean=2, hf=(-1, -0.6, 0), twist=3)
        back = pose(s, hip=(x + 2, z), lean=s["lean"] + 3, hf=(17, -4), twist=42)
        return Blow(wind, hit, thru, back, trail="handF")
    wind = pose(s, hip=(x - 3, z - 1), lean=s["lean"] - 3, twist=58, hips=44, hb=(-4, -5), hf=(14, -2), face="fierce")
    hit = pose(s, hip=(x + step + 3, z - 2.5), lean=s["lean"] + 13 * big, twist=-22, hips=-6, hb=(reach + 2, up - 1, -0.5), hf=(4, -7), ff=(s["ff"][0] + step + 1, 3), fb=(s["fb"][0] - 1, 5.5), tb=38, face="fierce", look=30)
    thru = nudge(hit, hip=(1.5, -0.5), lean=3, twist=-7)
    back = pose(s, hip=(x + 3, z - 0.5), lean=s["lean"] + 5, hb=(17, -5), twist=20)
    return Blow(wind, hit, thru, back, trail="handB")


def hook(s, up=2, reach=23):
    """Round and into the ribs or the jaw, from the near side."""
    x, z = s["hip"]
    wind = pose(s, hip=(x - 4, z - 2.5), lean=s["lean"] + 2, twist=70, hips=52, hb=(-10, -3, -13), eb=(-0.5, -1, -0.1), hf=(13, -2), face="fierce")
    mid = pose(s, hip=(x + 4, z - 2), lean=s["lean"] + 8, twist=14, hips=8, hb=(15, up, -15), eb=(-0.2, -1, 0.1), hf=(6, -4), ff=(s["ff"][0] + 4, 3), face="fierce")
    hit = pose(s, hip=(x + 7, z - 2), lean=s["lean"] + 11, twist=-34, hips=-20, hb=(reach, up, 3), eb=(-0.1, -1, 0.15), hf=(2, -6), ff=(s["ff"][0] + 5, 3), fb=(s["fb"][0], 5.5), tb=40, face="fierce")
    thru = pose(hit, twist=-56, hips=-30, hb=(reach - 9, up - 1, 12), hip=(x + 8, z - 2.5), lean=s["lean"] + 13)
    return Blow(wind, [mid, hit], thru, None, trail="handB")


def uppercut(s, near=True, high=22):
    x, z = s["hip"]
    wind = pose(s, hip=(x - 1, z - 9), lean=s["lean"] + 14, twist=54, hips=42, hb=(2, -19, -8), hf=(12, 0), face="fierce")
    mid = pose(s, hip=(x + 4, z - 4), lean=s["lean"] + 8, twist=6, hips=4, hb=(17, -9, -5), hf=(8, -3), ff=(s["ff"][0] + 4, 3), face="fierce")
    hit = pose(s, hip=(x + 7, z + 3), lean=s["lean"] - 14, twist=-28, hips=-18, hb=(17, high, 0), hf=(1, -12), ff=(s["ff"][0] + 5, 3), fb=(s["fb"][0] + 2, 7), tb=55, face="fierce", tall=1.04)
    thru = nudge(hit, hb=(-5, 5, 2), lean=-5, twist=-8)
    return Blow(wind, [mid, hit], thru, None, trail="handB")


def hammer(s, reach=25):
    """Both fists up and over, down like a mallet."""
    x, z = s["hip"]
    lift = pose(s, hip=(x - 3, z + 1), lean=-10, twist=36, hf=(2, 22, 4), hb=(0, 22, -4), ef=(-0.6, 0.6, 0.6), eb=(-0.6, -0.6, 0.6), face="fierce", tall=1.03)
    top = pose(lift, hip=(x - 5, z), lean=-20, hf=(-7, 20, 3), hb=(-9, 20, -3))
    mid = pose(s, hip=(x + 5, z - 2), lean=12, hf=(20, 18, 2), hb=(18, 18, -2), ff=(s["ff"][0] + 6, 3), face="fierce")
    hit = pose(s, hip=(x + 9, z - 7), lean=40, hf=(reach, -10, 2), hb=(reach - 1, -11, -2), ff=(s["ff"][0] + 8, 3), fb=(s["fb"][0] - 2, 5), tb=30, face="fierce", tall=0.97)
    thru = nudge(hit, lean=8, hf=(-5, -7, 0), hb=(-5, -7, 0), hip=(1, -2))
    return Blow([lift, top], [mid, hit], thru, pose(s, hip=(x + 4, z - 5), lean=22, hf=(14, -14), hb=(11, -14)), trail="handB")


def backfist(s, reach=29, up=2):
    """A full turn that ends with the back of the near fist."""
    x, z = s["hip"]
    wind = pose(s, hip=(x - 2, z - 3), lean=s["lean"] + 4, twist=66, hips=50, hb=(2, -6), hf=(4, -4), face="fierce")
    turn1 = pose(wind, spin=-140, hip=(x + 2, z - 2), lean=8, hb=(4, -4), hf=(4, -4), ff=(6, 3), fb=(-6, 5))
    turn2 = pose(wind, spin=-275, hip=(x + 5, z - 1), lean=6, twist=30, hb=(20, 0, -10), eb=(-0.3, -1, 0.0), hf=(3, -5), ff=(8, 3), fb=(-8, 4))
    hit = pose(s, spin=-360, hip=(x + 7, z - 1.5), lean=s["lean"] + 6, twist=8, hips=0, hb=(reach, up, -5), eb=(-0.3, -1, 0.0), hf=(-6, -6), ff=(s["ff"][0] + 3, 3), fb=(s["fb"][0], 4), face="fierce")
    thru = nudge(hit, twist=30, hb=(-4, 0, -8), hips=16)
    return Blow([wind, turn1], [turn2, hit], thru, pose(s, spin=-360, hip=(x + 3, z)), trail="handB", rest=pose(s, spin=-360))


def palms(s, reach=27, up=0):
    """Both open hands thrust forward."""
    x, z = s["hip"]
    wind = pose(s, hip=(x - 5, z - 4), lean=s["lean"] - 2, twist=44, hf=(-2, -9, 6), hb=(-4, -9, -7), of=True, ob=True, face="fierce")
    hit = pose(s, hip=(x + 8, z - 5), lean=s["lean"] + 17, twist=20, hips=16, hf=(reach, up + 1, 3), hb=(reach, up, -3), of=True, ob=True, ff=(s["ff"][0] + 8, 3), fb=(s["fb"][0] - 4, 4.5), tb=30, face="fierce")
    return Blow(wind, hit, nudge(hit, hip=(1, -1), lean=2), None, trail="handF")


def elbow(s):
    x, z = s["hip"]
    wind = pose(s, hip=(x - 3, z - 2), twist=62, hips=46, hb=(-3, 0, -10), hf=(12, 0), face="fierce")
    hit = pose(s, hip=(x + 11, z - 4), lean=s["lean"] + 12, twist=-38, hips=-20, hb=(3, 1, -2), eb=(1, -0.5, 0.2), hf=(3, 0, 3), of=True, ff=(s["ff"][0] + 9, 3), fb=(s["fb"][0], 5), tb=34, face="fierce")
    return Blow(wind, hit, nudge(hit, hip=(1, 0), twist=-10), None, trail="handB")


def charge(s, near=True):
    """A shoulder barge."""
    x, z = s["hip"]
    wind = pose(s, hip=(x - 7, z - 4), lean=s["lean"] + 8, twist=60, hips=44, hb=(3, -10), hf=(9, -6), fb=(s["fb"][0] - 4, 3), face="fierce", tall=0.96)
    hit = pose(s, hip=(x + 14, z - 5), lean=30, twist=-46, hips=-26, hb=(1, -11, 2), hf=(4, -8), ff=(s["ff"][0] + 14, 3), fb=(s["fb"][0] - 6, 6), tb=42, face="fierce", look=24)
    return Blow(wind, hit, nudge(hit, hip=(2, 0), lean=3), pose(s, hip=(x + 5, z - 2), lean=16), trail="shoulder")


def headbutt(s):
    x, z = s["hip"]
    wind = pose(s, hip=(x - 4, z - 1), lean=-16, hf=(18, -2, 7), hb=(16, -2, -8), of=True, ob=True, face="fierce")
    hit = pose(s, hip=(x + 9, z - 3), lean=44, hf=(10, -14, 9), hb=(8, -14, -10), head=(4, -1), ff=(s["ff"][0] + 7, 3), fb=(s["fb"][0] - 2, 5), tb=30, face="fierce")
    return Blow(wind, hit, nudge(hit, lean=6), None, trail="head")


def slash(s, start, end, near=False, step=6, lean=(0, 12), twist=(66, -4)):
    """A weapon swept from one place to another."""
    x, z = s["hip"]
    hand = "hb" if near else "hf"
    a = {hand: start}
    wind = pose(s, hip=(x - 3, z - 1), lean=s["lean"] + lean[0], twist=twist[0], face="fierce", **a)
    m = tuple((p + q) / 2 * (1.12 if i == 0 else 1.05) for i, (p, q) in enumerate(zip(start, end)))
    mid = pose(s, hip=(x + step * 0.6, z - 1.5), lean=s["lean"] + (lean[0] + lean[1]) / 2, twist=(twist[0] + twist[1]) / 2, ff=(s["ff"][0] + step * 0.7, 3), face="fierce", **{hand: m})
    hit = pose(s, hip=(x + step, z - 2), lean=s["lean"] + lean[1], twist=twist[1], ff=(s["ff"][0] + step, 3), fb=(s["fb"][0] - 1, 4.5), tb=25, face="fierce", **{hand: end})
    return Blow(wind, [mid, hit], nudge(hit, twist=-8, lean=2), None, trail="weaponB" if near else "weaponF")


def thrust(s, up=0, deep=8, reach=31):
    """A fencer's lunge: the blade first, the body after it."""
    x, z = s["hip"]
    wind = pose(s, hip=(x - 4, z), hf=(8, -5), lean=s["lean"] - 3, face="fierce")
    hit = pose(s, hip=(x + deep, z - 6), lean=s["lean"] + 14, twist=66, hips=56, hf=(reach, up, 1), hb=(-20, 3, -6), ob=True, eb=None, ff=(s["ff"][0] + deep + 7, 3), fb=(s["fb"][0] - 6, 4), tb=22, face="fierce")
    return Blow(wind, hit, nudge(hit, hip=(1.5, -0.8), hf=(0, -1, 0)), pose(s, hip=(x + 3, z - 2), hf=(20, -5)), trail="weaponF")


# MARK: Feet

def chamber(s, near, x=9, z=27, lean=-6):
    """The knee comes up before the foot goes out."""
    h = s["hip"]
    if near:
        return pose(s, hip=(h[0] + 1, h[1] + 2), lean=lean, twist=16, hips=6, fb=(x, z, -3), kb=(1, -0.5, 0.6), ff=(4, 3), hf=(9, 0), hb=(4, -4), face="fierce")
    return pose(s, hip=(h[0] - 2, h[1] + 2), lean=lean, twist=50, hips=46, ff=(x, z, 2), fb=(-6, 3), hf=(8, -2), hb=(6, -2), face="fierce")


def push_kick(s, near=True, high=44, reach=44):
    c = chamber(s, near, 10, 32, -8)
    h = s["hip"]
    if near:
        hit = pose(s, hip=(h[0] + 6, h[1] + 2), lean=-22, twist=6, hips=-8, fb=(reach, high, -1), tb=-50, ff=(5, 3), hf=(3, -6), hb=(-9, -8), face="fierce")
        return Blow(c, hit, nudge(hit, hip=(1.5, 0), lean=-3), pose(c, fb=(16, 18, -3)), trail="footB")
    hit = pose(s, hip=(h[0] + 3, h[1] + 3), lean=-26, twist=62, hips=60, ff=(reach, high, 1), tf=-45, fb=(-5, 3), hf=(4, -8), hb=(-10, -4), face="fierce")
    return Blow(c, hit, nudge(hit, hip=(1.5, 0), lean=-3), pose(c, ff=(16, 16, 2)), trail="footF")


def roundhouse(s, high=48, reach=43):
    """The near leg comes all the way round; the hips turn over and the arms swing back."""
    h = s["hip"]
    load = pose(s, hip=(h[0] + 1, h[1] - 3), lean=s["lean"] + 4, twist=64, hips=48, hb=(3, -4), hf=(13, -2), ff=(8, 3), face="fierce")
    lift = pose(s, hip=(h[0] + 4, h[1] + 2), lean=-6, twist=22, hips=10, fb=(-4, 26, -17), kb=(0.7, -1, 0.5), ff=(6, 3), hf=(12, 2), hb=(4, 2, -14), face="fierce")
    sweep = pose(s, hip=(h[0] + 5, h[1] + 3), lean=-18, side=-8, twist=-6, hips=-24, fb=(28, high - 8, -26), kb=(0.4, -0.8, 0.9), ff=(5, 3), hf=(6, 0), hb=(-8, 0, -16), face="fierce")
    hit = pose(s, hip=(h[0] + 6, h[1] + 3.5), lean=-26, side=-12, twist=-20, hips=-46, fb=(reach, high, -2), tb=35, kb=(0.2, -0.6, 1), ff=(4, 3), hf=(2, -4), hb=(-16, -4, -12), ob=True, face="fierce", look=42)
    thru = pose(hit, hips=-66, twist=-36, fb=(reach - 14, high - 6, 22), hip=(h[0] + 6, h[1] + 3))
    back = pose(s, hip=(h[0] + 4, h[1] + 1), lean=2, twist=0, hips=-16, fb=(12, 16, 6), ff=(5, 3), hf=(10, -3), hb=(2, -8), face="fierce")
    return Blow([load, lift], [sweep, hit], thru, back, trail="footB")


def side_kick(s, high=44, reach=46, turn_=False):
    """The body goes flat behind the heel. With `turn_`, after a full spin."""
    h = s["hip"]
    c = pose(s, hip=(h[0] - 1, h[1] + 2), lean=-10, twist=64, hips=70, ff=(8, 30, 2), fb=(-4, 3), hf=(6, 0), hb=(7, -2), face="fierce")
    hit = pose(s, hip=(h[0] + 5, h[1] + 3), lean=-44, side=6, twist=78, hips=84, ff=(reach, high, 1), tf=-8, fb=(-1, 3), hf=(8, 3), hb=(-10, -10), face="fierce", look=30)
    if not turn_:
        return Blow(c, hit, nudge(hit, hip=(1.5, 0), ff=(1.5, 0, 0)), pose(c, ff=(14, 18, 2)), trail="footF")
    w1 = pose(s, spin=-90, hip=(h[0] + 1, h[1] - 3), lean=10, hf=(6, -3), hb=(4, -4), ff=(7, 3), fb=(-7, 3), face="fierce")
    w2 = pose(c, spin=-225, hip=(h[0] + 3, h[1] + 1), ff=(6, 22, 2))
    first = pose(hit, spin=-320, ff=(reach * 0.78, high - 6, 1), lean=-30)
    last = pose(hit, spin=-360)
    return Blow([w1, w2], [first, last], pose(last, hip=(h[0] + 7, h[1] + 3)), pose(c, spin=-360, ff=(14, 16, 2)), trail="footF", rest=pose(s, spin=-360))


def axe_kick(s, reach=34):
    """Straight up and down on top of them."""
    h = s["hip"]
    lift = pose(s, hip=(h[0] + 1, h[1] + 3), lean=-14, twist=20, hips=0, fb=(22, 62, -5), tb=-20, ff=(2, 3), hf=(8, -4), hb=(-6, -6), face="fierce")
    top = pose(lift, hip=(h[0] + 2, h[1] + 5), lean=-18, fb=(18, 78, -3), tall=1.03)
    mid = pose(s, hip=(h[0] + 5, h[1] + 3), lean=-6, twist=8, hips=-8, fb=(36, 58, -2), tb=0, ff=(3, 3), hf=(6, -4), hb=(-8, -2), face="fierce")
    hit = pose(s, hip=(h[0] + 8, h[1] - 1), lean=8, twist=0, hips=-12, fb=(reach + 3, 26, -2), tb=-15, ff=(3, 3), hf=(4, -6), hb=(-10, 0), face="fierce")
    thru = pose(hit, fb=(reach - 4, 5, -3), hip=(h[0] + 9, h[1] - 4), lean=16)
    return Blow([lift, top], [mid, hit], thru, None, trail="footB")


def crescent(s):
    """A high, sweeping kick that opens the coat."""
    h = s["hip"]
    load = pose(s, hip=(h[0], h[1] - 2), twist=56, hips=46, hb=(-2, -8), hf=(12, -4), face="fierce")
    up = pose(s, hip=(h[0] + 3, h[1] + 3), lean=-12, twist=4, hips=-10, fb=(20, 50, -22), ff=(4, 3), hf=(8, 4), hb=(-10, -2, -14), of=True, ob=True, face="fierce")
    mid = pose(s, hip=(h[0] + 4, h[1] + 4), lean=-20, side=-6, twist=-16, hips=-34, fb=(35, 60, -8), tb=20, ff=(4, 3), hf=(5, 4), hb=(-16, 0, -10), of=True, ob=True, face="fierce")
    hit = pose(mid, hips=-60, twist=-34, fb=(40, 50, 8), hip=(h[0] + 6, h[1] + 3))
    thru = pose(hit, hips=-78, fb=(24, 30, 24))
    return Blow([load, up], [mid, hit], thru, pose(s, hip=(h[0] + 4, h[1]), twist=-4, hips=-20, fb=(8, 10, 6)), trail="footB")


def knee_strike(s):
    h = s["hip"]
    wind = pose(s, hip=(h[0] - 1, h[1] - 3), lean=s["lean"] + 8, twist=48, hf=(21, 6, 4), hb=(19, 6, -5), of=True, ob=True, face="fierce")
    hit = pose(s, hip=(h[0] + 10, h[1] + 5), lean=-12, twist=0, hips=-22, fb=(12, 26, -2), kb=(1, -0.1, 0.9), ff=(8, 3), tf=20, hf=(10, -12, 5), hb=(8, -12, -7), face="fierce", tall=1.03)
    return Blow(wind, hit, nudge(hit, hip=(1, 1), lean=-4), None, trail="kneeB")


def stomp(s):
    h = s["hip"]
    lift = pose(s, hip=(h[0], h[1] + 4), lean=-6, twist=24, hips=10, fb=(16, 36, -5), kb=(1, -0.4, 0.8), ff=(2, 3), hf=(12, 6), hb=(-4, 6, -14), face="fierce", tall=1.03)
    hit = pose(s, hip=(h[0] + 9, h[1] - 9), lean=24, twist=4, hips=-6, fb=(28, 3, -5), ff=(-4, 3), hf=(8, -12), hb=(-8, -6), face="fierce", tall=0.95)
    return Blow(lift, hit, nudge(hit, hip=(0, -2), lean=5), None, trail="footB")


# MARK: Low blows

def low_jab(s, reach=30):
    c = low(s)
    wind = pose(c, hip=(-4, 21), hf=(5, -5), twist=24, face="fierce")
    hit = pose(c, hip=(3, 20), lean=26, twist=58, hf=(reach, -11, 1), hb=(5, -2), ff=(18, 3), face="fierce")
    return Blow(wind, hit, nudge(hit, hip=(1, -0.4)), None, trail="handF", rest=c)


def low_kick(s, reach=42):
    c = low(s)
    wind = pose(c, hip=(-4, 21), lean=6, ff=(10, 9, 3), hf=(10, -4), face="fierce")
    hit = pose(c, hip=(-1, 21), lean=-6, twist=54, hips=56, ff=(reach, 9, 2), tf=-30, hf=(6, -8), hb=(-12, -15), ob=True, face="fierce")
    return Blow(wind, hit, nudge(hit, hip=(1, 0), ff=(1, 0, 0)), None, trail="footF", rest=c)


def spin_sweep(s, reach=39, rounds=1):
    """One hand on the floor and the leg right round."""
    c = low(s)
    drop = pose(c, hip=(-3, 15), lean=26, spin=60, hf=(12, -20, 4), of=True, hb=(-8, -8), ff=(8, 3), fb=(-10, 3), face="fierce")
    far = pose(c, hip=(-4, 13), lean=20, spin=-90, hf=(9, -21, 6), of=True, hb=(-16, -4, -10), ob=True, ff=(reach, 4, 0), tf=10, fb=(-9, 3, -4), kb=(1, -1, 0.2), face="fierce")
    hits = [pose(far, spin=-245), pose(far, spin=-318), pose(far, spin=-362)]
    thru = pose(far, spin=-430, ff=(reach - 8, 4, 0))
    return Blow([drop, far], hits, thru, pose(c, spin=-400, hip=(-3, 18), lean=16), trail="footF", rest=pose(c, spin=-360))


def slide(s, reach=42):
    """Feet first along the floor."""
    c = low(s)
    wind = pose(c, hip=(-6, 24), lean=14, hf=(10, -4), hb=(-6, -8), ff=(8, 6), face="fierce")
    hit = pose(c, hip=(-6, 9), lean=-38, twist=58, hips=60, ff=(reach, 4, 2), tf=-30, fb=(8, 4, -8), kb=(0.6, -1, 0.5), hf=(6, 4), hb=(-14, -12), ob=True, face="fierce", look=24)
    return Blow(wind, hit, nudge(hit, hip=(2, -0.5), ff=(1, 0, 0)), pose(c, hip=(-4, 15), lean=-8, ff=(24, 3)), trail="footF", rest=c)


def low_slash(s):
    c = low(s)
    wind = pose(c, hip=(-5, 20), twist=66, hf=(-2, -4, 10), hb=(-8, 2), face="fierce")
    mid = pose(c, hip=(0, 17), lean=26, twist=40, hf=(24, -14, 8), hb=(-14, 0), ff=(18, 3), face="fierce")
    hit = pose(c, hip=(3, 15), lean=32, twist=0, hf=(27, -19, -8), hb=(-16, -2), ff=(20, 3), face="fierce")
    return Blow(wind, [mid, hit], nudge(hit, twist=-14, hf=(-6, 0, -6)), None, trail="weaponF", rest=c)


# MARK: In the air

def up_there(s):
    return pose(s, hip=(0, 40), lean=8, ff=(12, 16), fb=(-8, 12), hf=(13, 0), hb=(2, 2))


def air_knee(s):
    a = up_there(s)
    wind = pose(a, fb=(-2, 18, -5), lean=14, hf=(18, 4), hb=(14, 4), face="fierce")
    hit = pose(a, hip=(4, 42), lean=-10, twist=4, hips=-20, fb=(14, 25, -2), kb=(1, 0, 0.8), ff=(-4, 14), hf=(4, -10), hb=(-2, -10), face="fierce")
    return Blow(wind, hit, nudge(hit, lean=-3), None, trail="kneeB", rest=a)


def flying_kick(s, high=15, reach=41):
    a = up_there(s)
    tuck = pose(a, hip=(-2, 41), lean=-8, twist=58, hips=62, ff=(12, 28, 2), fb=(-6, 24, -4), hf=(8, 4), hb=(-4, 4), face="fierce")
    hit = pose(a, hip=(0, 41), lean=-40, twist=72, hips=78, ff=(reach, high, 1), tf=-20, fb=(4, 30, -6), kb=(1, -0.7, 0.3), hf=(2, 8), hb=(-18, 2), ob=True, face="fierce", look=26)
    return Blow([tuck], hit, nudge(hit, ff=(1, -1, 0)), pose(a, ff=(18, 18, 2)), trail="footF", rest=a)


def split_kick(s):
    a = up_there(s)
    tuck = pose(a, hip=(0, 43), lean=10, ff=(8, 28), fb=(-6, 28), hf=(6, 6), hb=(2, 6), face="fierce")
    hit = pose(a, hip=(0, 44), lean=12, twist=20, hips=10, ff=(37, 40, 4), tf=10, fb=(-35, 34, -6), tb=30, hf=(12, 12), hb=(-14, 12), of=True, ob=True, face="fierce")
    return Blow(tuck, hit, nudge(hit, lean=4), None, trail="footF", rest=a)


def body_press(s):
    """Belly first."""
    a = up_there(s)
    tuck = pose(a, hip=(-2, 44), lean=26, ff=(4, 26), fb=(-10, 24), hf=(8, 14), hb=(0, 14), of=True, ob=True, face="fierce")
    hit = pose(a, hip=(0, 34), lean=78, twist=24, hips=20, ff=(-34, 38, 7), fb=(-36, 32, -8), tf=60, tb=60, hf=(22, 12, 14), hb=(20, 6, -18), of=True, ob=True, face="fierce", head=(0, 2))
    return Blow(tuck, hit, nudge(hit, lean=6, hip=(0, -2)), pose(a, lean=40), trail="body", rest=a)


def air_chop(s):
    """Down with both hands, or with whatever is in them."""
    a = up_there(s)
    top = pose(a, hip=(-2, 43), lean=-14, hf=(-2, 24, 4), hb=(-4, 24, -4), face="fierce", ff=(10, 22), fb=(-8, 20))
    mid = pose(a, hip=(1, 41), lean=14, hf=(24, 14, 2), hb=(22, 14, -2), face="fierce", ff=(4, 20), fb=(-12, 20))
    hit = pose(a, hip=(3, 38), lean=42, hf=(24, -14, 2), hb=(22, -15, -2), face="fierce", ff=(-4, 22), fb=(-18, 24))
    return Blow(top, [mid, hit], nudge(hit, lean=6), None, trail="handB", rest=a)


def heel_drop(s):
    a = up_there(s)
    top = pose(a, hip=(0, 42), lean=-16, twist=12, hips=-6, fb=(20, 70, -3), ff=(-2, 18), hf=(8, 0), hb=(-8, -2), face="fierce")
    mid = pose(a, hip=(1, 41), lean=-4, twist=4, hips=-10, fb=(38, 46, -2), ff=(-6, 18), hf=(6, 2), hb=(-10, 2), face="fierce")
    hit = pose(a, hip=(3, 39), lean=16, twist=0, hips=-14, fb=(33, 12, -2), tb=-10, ff=(-10, 20), hf=(4, 2), hb=(-12, 6), face="fierce")
    return Blow(top, [mid, hit], nudge(hit, fb=(-4, -5, 0)), None, trail="footB", rest=a)


def drill(s):
    """Bolt's feet, spinning."""
    a = up_there(s)
    tuck = pose(a, hip=(-3, 42), lean=-20, ff=(8, 26), fb=(4, 26), hf=(6, 8), hb=(-4, 8), face="fierce")
    hit = pose(a, hip=(-4, 40), lean=-46, twist=40, ff=(36, 20, 3), fb=(34, 15, -3), tf=20, tb=20, hf=(-6, 14), hb=(-14, 10), face="fierce")
    return Blow(tuck, hit, nudge(hit, ff=(1, -1, 0), fb=(1, -1, 0)), None, trail="footF", rest=a)


# MARK: Throws

def shoulder_throw(s):
    x, z = s["hip"]
    grab = pose(s, hip=(x + 6, z - 3), lean=16, hf=(24, -1, 4), hb=(22, 1, -5), of=True, ob=True, ff=(s["ff"][0] + 6, 3), face="fierce")
    hold = pose(grab, of=False, ob=False, hip=(x + 7, z - 6), lean=22)
    turn1 = pose(s, spin=-120, hip=(x + 4, z - 9), lean=34, hf=(10, 10, 5), hb=(8, 12, -6), ff=(9, 3), fb=(-7, 3), face="fierce")
    turn2 = pose(s, spin=-240, hip=(x + 2, z - 4), lean=52, hf=(20, -8, 5), hb=(18, -6, -6), ff=(10, 3), fb=(-10, 3), face="fierce")
    end = pose(s, spin=-360, hip=(x + 4, z - 5), lean=34, hf=(24, -12, 4), hb=(20, -10, -5), of=True, ob=True, ff=(s["ff"][0] + 4, 3), face="fierce")
    return Blow(pose(s, hip=(x - 2, z - 2), hf=(10, 2), hb=(8, 3), of=True, ob=True, face="fierce"), [grab, hold, turn1, turn2], end, pose(s, spin=-360, hip=(x + 2, z - 3), lean=18), trail="handB", rest=pose(s, spin=-360))


def overhead_throw(s):
    x, z = s["hip"]
    grab = pose(s, hip=(x + 6, z - 4), lean=20, hf=(24, -4, 6), hb=(22, -2, -7), of=True, ob=True, ff=(s["ff"][0] + 6, 3), face="fierce")
    scoop = pose(s, hip=(x + 4, z - 10), lean=30, hf=(20, -12, 6), hb=(18, -12, -7), ff=(s["ff"][0] + 4, 3), face="fierce", tall=0.95)
    lift = pose(s, hip=(x, z + 3), lean=-8, hf=(6, 25, 7), hb=(4, 25, -8), of=True, ob=True, face="fierce", tall=1.05)
    slam = pose(s, hip=(x + 9, z - 7), lean=44, hf=(27, -6, 5), hb=(25, -6, -6), of=True, ob=True, ff=(s["ff"][0] + 8, 3), fb=(s["fb"][0] - 3, 5), tb=30, face="fierce")
    return Blow(pose(s, hip=(x - 2, z - 2), hf=(12, 4), hb=(10, 5), of=True, ob=True, face="fierce"), [grab, scoop, lift, blend(lift, slam, 0.55)], slam, None, trail="handB")


def boot_off(s):
    """Seizes them and kicks them away."""
    x, z = s["hip"]
    grab = pose(s, hip=(x + 5, z - 2), lean=14, hf=(25, 0, 4), hb=(23, 2, -5), of=True, ob=True, ff=(s["ff"][0] + 5, 3), face="fierce")
    pull = pose(s, hip=(x - 3, z + 1), lean=-12, hf=(12, -2, 5), hb=(10, 0, -6), face="fierce", fb=(4, 26, -4), kb=(1, -0.4, 0.7), ff=(4, 3))
    k = push_kick(s, near=True, high=40, reach=44)
    return Blow(pose(s, hip=(x - 2, z - 1), hf=(10, 2), hb=(8, 3), of=True, ob=True, face="fierce"), [grab, blend(grab, pull, 0.6), pull, k.hit[0]], k.through, k.back, trail="footB")
