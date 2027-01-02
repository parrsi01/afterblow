"""Who does what: every fighter's own blows and specials, and the moments between them."""
from moves import *


# MARK: Pieces of specials

def throw_over(s, near=True, high=24, deep=1.0):
    """Overarm, from behind the ear."""
    x, z = s["hip"]
    me, other = ("hb", "hf") if near else ("hf", "hb")
    d = -9 if near else 9
    wind = pose(s, hip=(x - 3, z - 1), lean=-4, twist=68 if near else 20, hips=50, face="fierce", **{me: (-9, 8, d), other: (14, 2)}, **({"eb": (-0.6, -0.9, 0.5)} if near else {"ef": (-0.6, 0.9, 0.5)}))
    cock = pose(wind, hip=(x - 6, z - 2), lean=-14, ff=(s["ff"][0] + 4, 10), tf=-20, **{me: (-13, 14, d), other: (17, 6)})
    mid = pose(s, hip=(x + 5, z - 2), lean=14, twist=10 if near else 50, hips=6, ff=(s["ff"][0] + 9 * deep, 3), face="fierce", **{me: (12, high, d * 0.6), other: (4, -8)})
    hit = pose(s, hip=(x + 9 * deep, z - 5), lean=30, twist=-26 if near else 62, hips=-14, ff=(s["ff"][0] + 11 * deep, 3), fb=(s["fb"][0] - 3, 7), tb=48, face="fierce",
               **{me: (27, 2, 0), other: (-2, -12)}, **({"ob": True} if near else {"of": True}))
    thru = pose(hit, lean=42, twist=-40 if near else 66, hip=(x + 10 * deep, z - 7), **{me: (18, -16, 5 if near else -5)})
    return Blow([wind, cock], [mid, hit], thru, None, trail="handB" if near else "handF")


def throw_side(s, near=True, flat_=4):
    """Backhand and level, as one skims a stone."""
    x, z = s["hip"]
    wind = pose(s, hip=(x - 4, z - 5), lean=16, twist=-30, hips=-6, hb=(12, -8, 12), hf=(8, -10), face="fierce", look=24)
    coil = pose(wind, twist=-52, hips=-22, hb=(4, -9, 15), hip=(x - 5, z - 7), lean=22)
    mid = pose(s, hip=(x + 4, z - 5), lean=16, twist=8, hips=10, hb=(26, flat_ - 5, 0), eb=(-0.2, -1, 0.1), hf=(4, -8), ff=(s["ff"][0] + 7, 3), face="fierce")
    hit = pose(s, hip=(x + 6, z - 4), lean=12, twist=62, hips=46, hb=(20, flat_, -20), eb=(-0.2, -1, 0.1), ob=True, hf=(-4, -10), ff=(s["ff"][0] + 8, 3), fb=(s["fb"][0] - 2, 4), face="fierce")
    return Blow([wind, coil], [mid, hit], pose(hit, twist=80, hb=(4, flat_ + 3, -25)), None, trail="handB")


def throw_under(s):
    """Two hands, low to high, with the back in it."""
    x, z = s["hip"]
    wind = pose(s, hip=(x - 3, z - 8), lean=28, twist=30, hf=(4, -20, 5), hb=(0, -20, -6), of=True, ob=True, face="fierce")
    coil = pose(wind, hip=(x - 5, z - 10), hf=(-6, -20, 6), hb=(-10, -19, -7), lean=32)
    mid = pose(s, hip=(x + 4, z - 4), lean=12, hf=(20, -12, 5), hb=(18, -12, -6), of=True, ob=True, ff=(s["ff"][0] + 7, 3), face="fierce")
    hit = pose(s, hip=(x + 6, z + 1), lean=-6, hf=(24, 12, 5), hb=(22, 13, -6), of=True, ob=True, ff=(s["ff"][0] + 8, 3), fb=(s["fb"][0], 6), tb=40, face="fierce", tall=1.03)
    return Blow([wind, coil], [mid, hit], nudge(hit, hf=(-6, 9, 0), hb=(-6, 9, 0), lean=-6), None, trail="handF")


def aim(s, hands="both", up=0, kick=1.0, stand=(17, -17)):
    """Braces and holds something pointed at them, shaking with it."""
    x, z = s["hip"]
    both = hands == "both"
    wind = pose(s, hip=(x - 2, z - 4), lean=-2, twist=60, hf=(2, -9, 4), hb=(-4, -9, -8), face="fierce")
    coil = pose(wind, hip=(x - 4, z - 6), hf=(-3, -8, 4), hb=(-7, -7, -9), lean=-6)
    hit = pose(s, hip=(x + 2, z - 7), lean=9, twist=24 if both else (62 if hands == "far" else -14), hips=20, ff=(stand[0], 3), fb=(stand[1], 3), face="fierce",
               hf=(25, up, 1) if both or hands == "far" else (0, -14), hb=((23, up + 1, -2) if both else ((26, up, -1) if hands == "near" else (-9, -13))),
               of=both, ob=both)
    a = nudge(hit, hip=(-1.4 * kick, 0.5), lean=-3 * kick, hf=(-1.0, 0.8, 0) if both or hands == "far" else (0, 0))
    b = nudge(hit, hip=(0.8 * kick, -0.7), lean=1.5 * kick, hb=(-0.8, -0.8, 0) if both or hands == "near" else (0, 0))
    return Blow([wind, coil], [hit, a, b], hit, None)


def slam(s, high=22, tool=False):
    """Up on the toes, then everything into the ground."""
    x, z = s["hip"]
    lift = pose(s, hip=(x - 1, z + 2), lean=-8, hf=(6, high, 4), hb=(4, high, -4), ef=(-0.6, 0.6, 0.5), eb=(-0.6, -0.6, 0.5), face="fierce", tall=1.05)
    top = pose(lift, hip=(x - 3, z + 5), lean=-16, fb=(s["fb"][0], 8), tb=40, hf=(-2, high + 2, 3), hb=(-4, high + 2, -3))
    mid = pose(s, hip=(x + 5, z - 6), lean=22, hf=(20, 8, 3), hb=(18, 8, -3), ff=(s["ff"][0] + 5, 3), face="fierce")
    hit = pose(s, hip=(x + 5, z - 19), lean=48, hf=(17, -19, 5), hb=(15, -20, -6), ff=(s["ff"][0] + 6, 3), fb=(s["fb"][0] - 4, 3, -8), kb=(1, -0.6, 0.1), of=not tool, ob=not tool, face="fierce", tall=0.96)
    return Blow([lift, top], [mid, hit], nudge(hit, hip=(0, -1.5), lean=3), pose(s, hip=(x + 2, z - 9), lean=28, hf=(14, -14), hb=(10, -14)), trail="handB")


def plant(s):
    """Quickly down on one knee to set something on the floor."""
    x, z = s["hip"]
    wind = pose(s, hip=(x - 2, z - 3), lean=14, twist=54, hb=(-6, -6, -9), hf=(10, -8), face="fierce")
    mid = pose(s, hip=(x + 1, z - 12), lean=32, twist=20, hb=(12, -14, -4), hf=(8, -12), ff=(s["ff"][0] + 5, 3), face="fierce")
    hit = pose(s, hip=(x + 1, z - 17), lean=44, twist=6, hips=10, hb=(20, -19, -1), hf=(12, -16, 5), ob=True, ff=(s["ff"][0] + 6, 3), fb=(s["fb"][0] - 3, 3, -8), kb=(1, -0.6, 0.0), face="fierce")
    return Blow([wind], [mid, hit], hit, pose(s, hip=(x, z - 8), lean=22), trail="handB")


def sky(s, hands="near", fast=True):
    """An arm to the sky, then down at them."""
    x, z = s["hip"]
    both = hands == "both"
    wind = pose(s, hip=(x - 1, z - 6), lean=16, hf=(8, -14, 5), hb=(4, -14, -6), face="closed", nod=0) if False else pose(s, hip=(x - 1, z - 6), lean=16, hf=(8, -14, 5), hb=(4, -14, -6), face="closed")
    up = pose(s, hip=(x, z + 2), lean=-12, twist=40, hb=(6, 27, -6), hf=(4, 27, 7) if both else (-6, -12), ob=True, of=both, face="fierce", look=30, tall=1.05, head=(-1, 0))
    hold = nudge(up, hip=(0, 1), lean=-2)
    if both:
        return Blow([wind, up], [hold, nudge(up, hip=(0, -1), lean=2), hold], up, None, trail="handB")
    down = pose(s, hip=(x + 6, z - 4), lean=18, twist=-14, hips=-6, hb=(29, -2, -1), hf=(-6, -10), ob=True, ff=(s["ff"][0] + 6, 3), fb=(s["fb"][0] - 2, 4), face="fierce")
    return Blow([wind, up], [blend(up, down, 0.55), down, nudge(down, hip=(1, -1), lean=2)], down, None, trail="handB")


def dash(s, how="run"):
    """Covers ground. The game moves the body; these are the shapes it makes."""
    x, z = s["hip"]
    coil = pose(s, hip=(x - 8, z - 8), lean=26, twist=50, hf=(2, -8), hb=(-8, -8), fb=(s["fb"][0] - 5, 5), tb=30, face="fierce", tall=0.95)
    if how == "run":          # a sprinter's lunge, forearm first
        a = pose(s, hip=(x + 6, z - 5), lean=36, twist=52, hips=40, hf=(17, 3, 0), ef=(1, 0.4, 0.4), hb=(-14, -8), ff=(24, 9), fb=(-22, 13), face="fierce")
        b = pose(s, hip=(x + 9, z - 6), lean=40, twist=-20, hips=-8, hf=(6, -10), hb=(24, 1, -2), ff=(-2, 8), fb=(16, 14, -4), face="fierce")
        c = pose(s, hip=(x + 11, z - 7), lean=36, twist=-30, hips=-16, hb=(29, 1, -1), hf=(-6, -8), ff=(26, 3), fb=(-20, 8), tb=50, face="fierce")
        hits, tr = [a, b, c], "handB"
    elif how == "shoulder":
        a = charge(s).hit[0]
        hits, tr = [blend(coil, a, 0.7), nudge(a, hip=(2, 1)), nudge(a, hip=(3, -1), lean=4)], "shoulder"
    elif how == "surf":       # sideways and low, arms out for balance
        a = pose(s, hip=(x - 2, 20), lean=-8, side=10, twist=86, hips=84, ff=(20, 4, 0), fb=(-14, 4, -2), kf=(0.9, -0.6, 0.6), kb=(0.4, -1, 0.5), hf=(20, 4, 4), hb=(-22, 6, -6), of=True, ob=True, face="fierce", look=30)
        hits, tr = [blend(coil, a, 0.8), nudge(a, lean=-4, hf=(0, 3, 0)), nudge(a, lean=4, hb=(0, -3, 0), hip=(1, -1))], "footF"
    elif how == "send":       # airborne, heel first
        a = flying_kick(s, 30, 45).hit[0]
        a = pose(a, hip=(x, 41))
        hits, tr = [blend(coil, a, 0.75), a, nudge(a, lean=-4, ff=(1, 1, 0))], "footF"
    elif how == "thrust":
        a = thrust(s, 1, 10, 32).hit[0]
        hits, tr = [blend(coil, a, 0.72), a, nudge(a, hip=(1.5, -1), lean=2)], "weaponF"
    else:                     # flat out in the air behind both fists
        a = pose(s, hip=(x - 4, 38), lean=80, twist=30, hf=(27, 3, 5), hb=(26, 2, -6), ff=(-40, 36, 5), fb=(-42, 31, -6), tf=80, tb=80, face="fierce", head=(1, 3), look=20)
        hits, tr = [blend(coil, a, 0.7), nudge(a, hip=(0, 1)), nudge(a, hip=(0, -1), lean=2)], "handF"
    end = pose(s, hip=(x + 6, z - 7), lean=16, ff=(s["ff"][0] + 8, 3), hf=(12, -8), hb=(-6, -6), face="fierce")
    return Blow(coil, hits, end, None, trail=tr)


def rising(s, how="fist"):
    x, z = s["hip"]
    squat = pose(s, hip=(x - 1, z - 15), lean=26, twist=52, hb=(2, -20, -7), hf=(10, -8), fb=(s["fb"][0], 3, -7), face="fierce", tall=0.93)
    if how == "fist":
        go = pose(s, hip=(x + 4, z + 2), lean=0, twist=0, hips=-4, hb=(18, 4, -3), hf=(2, -10), ff=(12, 14), fb=(-6, 6), tb=60, face="fierce", tall=1.06)
        top = pose(s, hip=(x + 4, z + 7), lean=-14, twist=-30, hips=-20, hb=(12, 27, 0), hf=(-2, -12), ff=(14, 24), kf=(1, 0.2, 0.7), fb=(-6, 8), tb=70, face="fierce", tall=1.08)
        spin1, spin2 = pose(top, spin=-150, hb=(8, 27, 0)), pose(top, spin=-290, hb=(8, 27, 0))
        hits = [go, top, spin1, spin2, pose(top, spin=-360, tall=1.0, hip=(x + 2, z + 5))]
        rest = pose(s, spin=-360)
        return Blow(squat, hits, pose(rest, hip=(x, z + 3), hb=(10, 6), ff=(10, 12), fb=(-6, 8)), rest, trail="handB", rest=rest)
    if how == "knee":
        go = pose(s, hip=(x + 4, z + 2), lean=6, twist=4, hips=-14, fb=(12, 22, -3), kb=(1, 0, 0.9), ff=(4, 5), tf=60, hf=(16, 8, 4), hb=(14, 10, -5), face="fierce", tall=1.05)
        top = pose(s, hip=(x + 5, z + 8), lean=-10, twist=-10, hips=-26, fb=(14, 32, -2), kb=(1, 0, 0.9), ff=(-2, 8), tf=70, hf=(12, 25, 4), hb=(14, 27, -4), face="fierce", tall=1.08)
        hits = [go, top, nudge(top, lean=-4, hip=(0, 1)), nudge(top, lean=-6), pose(top, fb=(6, 16, -4), tall=1.0)]
        return Blow(squat, hits, pose(s, hip=(x, z + 3), hf=(12, 10), hb=(8, 12), ff=(8, 10), fb=(-4, 10)), None, trail="kneeB")
    # Lifted by a kite: both hands up, legs streaming.
    go = pose(s, hip=(x + 2, z + 4), lean=-4, hf=(4, 26, 6), hb=(2, 26, -7), ff=(8, 12), fb=(-8, 8), tb=60, tf=40, face="fierce", tall=1.05)
    top = pose(go, hip=(x, z + 9), lean=-16, ff=(18, 26), fb=(-4, 14), tall=1.07)
    hits = [go, top, pose(top, ff=(34, 40, 3), fb=(8, 22, -4), lean=-28), pose(top, ff=(20, 44, 3), fb=(26, 36, -4), lean=-20), top]
    return Blow(squat, hits, pose(s, hip=(x, z + 3), hf=(8, 20), hb=(6, 20), ff=(8, 12), fb=(-6, 10)), None, trail="footF")


def spin_attack(s, how="kick", rounds=1, count=8):
    """A true turn on the spot: `count` drawings make one circle and then repeat."""
    x, z = s["hip"]
    wind = pose(s, hip=(x - 2, z - 6), lean=14, spin=50, hf=(4, -6), hb=(8, -6), face="fierce")
    if how == "kick":
        a = pose(s, hip=(x + 1, z + 1), lean=-24, twist=60, hips=66, ff=(41, 40, 0), tf=0, fb=(-2, 3), hf=(4, 4), hb=(-16, 2), of=True, ob=True, face="fierce")
        tr = "footF"
    elif how == "low":
        a = pose(s, hip=(x, z - 6), lean=-16, twist=60, hips=66, ff=(42, 24, 0), fb=(-3, 3), hf=(4, 6), hb=(-18, 4), of=True, ob=True, face="fierce")
        tr = "footF"
    elif how == "weapon":     # leaning away from something heavy
        a = pose(s, hip=(x - 1, z - 4), lean=-14, twist=34, hf=(27, 2, 2), hb=(22, 0, -3), ff=(9, 3), fb=(-12, 3), face="fierce")
        tr = "weaponF"
    else:                     # arms wide, upright, coat flying
        a = pose(s, hip=(x, z + 2), lean=0, twist=40, hf=(24, 6, 8), hb=(-22, 6, -8), of=True, ob=True, ff=(5, 5), fb=(-4, 7), tb=50, face="closed")
        tr = "handF"
    hits = [pose(a, spin=-360 * i / count, hip=(a["hip"][0], a["hip"][1] + 1.2 * math.sin(2 * math.pi * i / count))) for i in range(count)]
    rest = pose(s)
    b = Blow([wind, pose(a, spin=10)], hits, pose(rest, lean=12, hip=(x, z - 3)), None, trail=tr)
    b.loop = True
    return b


def flurry(s, how="fists", count=9):
    """A storm of blows that repeats while it lasts."""
    x, z = s["hip"]
    base = pose(s, hip=(x + 5, z - 4), lean=20, ff=(s["ff"][0] + 7, 3), fb=(s["fb"][0] - 4, 4), tb=20, face="fierce")
    wind = pose(s, hip=(x - 4, z - 4), lean=8, hf=(-2, -6), hb=(-6, -4), twist=40, face="fierce")
    L = lambda up, r=30: pose(base, twist=62, hips=44, hf=(r, up, 1), hb=(0, -4), hip=(x + 6, z - 4))
    R = lambda up, r=32: pose(base, twist=-24, hips=-6, hb=(r, up, -1), hf=(2, -5), hip=(x + 8, z - 5))
    if how == "fists":
        kick = roundhouse(s, 46, 42).hit
        hits = [L(2), R(-6), L(8), R(4), L(-8), R(12), kick[0], kick[1], pose(uppercut(s).hit[1], hip=(x + 7, z + 3))]
        tr = ["handF", "handB", "handF", "handB", "handF", "handB", "footB", "footB", "handB"]
    elif how == "sticks":     # left, right, left, right: counted in fours
        hits = []
        tr = []
        for i in range(count):
            near = i % 2 == 1
            high = i % 4 in (0, 1)
            up_ = (14, 14) if high else (6, 10)
            hits.append(pose(base, twist=-10 if near else 50, hb=(26, -2 - 4 * (i % 3), -3) if near else (12, up_[1] + 6, -6), hf=(12, up_[0] + 6, 6) if near else (26, -1 - 4 * (i % 3), 3), hip=(x + 6 + (i % 2), z - 4 - (i % 2) * 1.5), lean=22 + 5 * (i % 2)))
            tr.append("weaponB" if near else "weaponF")
    elif how == "points":     # the same hand, everywhere at once
        ups = (2, 13, -9, 7, -4, 16, -14, 4, 10)
        hits = [pose(base, twist=64, hips=54, lean=16 + ups[i] * -0.3, hf=(31 if i % 2 == 0 else 22, ups[i] if i % 2 == 0 else ups[i] * 0.4, 1), hb=(-19, 4, -6), ob=True, hip=(x + 7 + (i % 2) * -2.5, z - 5), ff=(s["ff"][0] + 12, 3), fb=(s["fb"][0] - 5, 4)) for i in range(count)]
        tr = ["weaponF"] * count
    else:                     # a different blow from a different side each time
        k1, k2 = crescent(s).hit[1], side_kick(s, 42, 44).hit[0]
        hits = [R(4), pose(L(8), spin=0), pose(k1), pose(backfist(s).hit[1], spin=0), L(-6), pose(k2), R(10), pose(palms(s, 28).hit[0]), pose(k1, fb=(39, 40, 4))]
        tr = ["handB", "handF", "footB", "handB", "handF", "footF", "handB", "handF", "footB"]
    b = Blow([wind], hits[:count], pose(base, hip=(x + 4, z - 4)), None, trail=None)
    b.trails, b.loop = tr, True
    return b


def burst(s, how="wide"):
    """Gathers everything in, then lets it all out at once."""
    x, z = s["hip"]
    tuck = pose(s, hip=(x, z - 13), lean=30, hf=(6, -12, -2), hb=(4, -12, 2), face="closed", head=(0, -2), tall=0.92)
    deeper = nudge(tuck, hip=(0, -2), lean=6)
    if how == "stomp":
        out = pose(s, hip=(x, z - 8), lean=6, twist=30, hf=(20, 2, 14), hb=(-20, 2, -14), of=True, ob=True, ff=(19, 3), fb=(-18, 3), face="fierce", tall=1.0)
    elif how == "clap":
        out = pose(s, hip=(x + 1, z + 1), lean=-6, twist=40, hf=(22, 6, 12), hb=(-20, 8, -14), of=True, ob=True, ff=(14, 3), fb=(-13, 3), face="fierce", tall=1.05)
        tuck = pose(s, hip=(x, z), lean=2, hf=(18, 4, 0), hb=(18, 4, 0), of=True, ob=True, face="fierce")
        deeper = pose(tuck, hf=(12, -2, 0), hb=(12, -2, 0), hip=(x, z - 3))
    elif how == "slam":
        out = pose(slam(s).hit[1], hf=(14, -18, 9), hb=(12, -18, -10))
    else:
        out = pose(s, hip=(x, z + 5), lean=-14, twist=38, hf=(20, 20, 9), hb=(-20, 19, -10), of=True, ob=True, ff=(12, 9), fb=(-11, 9), tf=40, tb=50, face="fierce", tall=1.07, head=(-1, 0))
    b = Blow([tuck, deeper], [out, nudge(out, hip=(0, 1.2)), nudge(out, hip=(0, -1.0))], out, None, trail="handB")
    b.loop = False
    return b


def guard_stance(s, how="arm"):
    """Waiting to be hit, on purpose."""
    x, z = s["hip"]
    if how == "blade":
        hit = pose(s, hip=(x - 4, z - 2), lean=-4, twist=66, hf=(14, 9, -4), hb=(-14, 2, -8), ob=True, face="fierce")
    else:
        hit = pose(s, hip=(x - 3, z - 4), lean=4, twist=56, hf=(13, 5, -5), ef=(0.4, 0.4, -0.9), hb=(6, -4, -6), ff=(s["ff"][0] + 3, 3), fb=(s["fb"][0] - 4, 3), face="fierce")
    return Blow(blend(s, hit, 0.7), [hit, nudge(hit, hip=(0, -0.8))], pose(s, hip=(x, z - 1)), None)


def hug(s, long=False):
    """Seize, lift, squeeze, drop."""
    x, z = s["hip"]
    wide = pose(s, hip=(x - 2, z - 1), lean=-4, twist=44, hf=(16, 8, 14), hb=(12, 10, -18), of=True, ob=True, face="fierce")
    r = 30 if long else 22
    grab = pose(s, hip=(x + (14 if long else 9), z - 3), lean=22 if long else 14, hf=(r, -2, 5), hb=(r - 2, 0, -6), of=True, ob=True, ff=(s["ff"][0] + 10, 3), fb=(s["fb"][0] - 4, 5), tb=30, face="fierce")
    lift = pose(s, hip=(x + 4, z + 2), lean=-14, hf=(16, 4 if not long else 14, 3), hb=(14, 4 if not long else 14, -4), face="fierce", tall=1.04)
    shake = nudge(lift, lean=-5, hip=(-1.5, 0), hf=(-1, 2, 0))
    end = overhead_throw(s).through if long else pose(s, hip=(x + 7, z - 6), lean=30, hf=(24, -9, 7), hb=(22, -9, -8), of=True, ob=True, ff=(s["ff"][0] + 7, 3), face="fierce")
    return Blow(wide, [grab, lift, shake, lift], end, None, trail="handB")


def vanish(s, how="cloak"):
    """Folds away; then appears in the middle of a blow."""
    x, z = s["hip"]
    fold = pose(s, hip=(x, z - 6), lean=16, twist=20, hf=(4, 2, -8), hb=(6, 0, 8), face="closed", spin=0)
    away = pose(fold, hip=(x, z - 14), lean=28, spin=-200, tall=0.9)
    gone = pose(away, hip=(x, z - 18), spin=-330, tall=0.82)
    k = crescent(s) if how == "cloak" else palms(s, 28)
    b = Blow([fold, away, gone], k.hit, k.through, k.back, trail=k.trail)
    b.dissolve = True
    return b


def bloom(s):
    """A moment for herself."""
    x, z = s["hip"]
    bow = pose(s, hip=(x, z - 3), lean=26, hf=(8, -8, -2), hb=(6, -8, 2), of=True, ob=True, face="closed")
    up = pose(s, hip=(x, z + 2), lean=0, hf=(10, 18, 9), hb=(-6, 19, -10), of=True, ob=True, face="happy", tall=1.04)
    return Blow([bow], [blend(bow, up, 0.6), up, nudge(up, hip=(0, 1))], up, None)


# Drawings per phase for every kind of special: wind-up, blow, settling.
COUNTS = dict(lob=(5, 2, 5), shot=(4, 2, 5), boomerang=(4, 2, 5), pull=(4, 2, 5), trap=(4, 2, 4), wave=(4, 2, 5), rain=(4, 3, 4), dash=(3, 3, 5),
              rising=(2, 5, 4), dive=(3, 2, 3), spin=(3, 8, 3), flurry=(2, 9, 4), grab=(3, 4, 6), beam=(4, 3, 4), counter=(2, 2, 3), burst=(4, 3, 4),
              warp=(4, 3, 4), buff=(4, 3, 3))
NORMALS = dict(jab=(2, 2, 4), cross=(2, 2, 4), finisher=(3, 3, 5), heavy=(4, 3, 6), lowPoke=(2, 2, 3), sweep=(4, 3, 5), airKnee=(2, 2, 2), airKick=(3, 2, 3),
               toss=(2, 4, 5), signature=(4, 3, 6))


def specials(who, s):
    """(kind, blow) for special, downSpecial and superMove."""
    return {
        "juno": (("lob", throw_over(s)), ("dash", dash(s, "run")), ("flurry", flurry(s, "fists"))),
        "bram": (("lob", throw_under(s)), ("grab", hug(s)), ("burst", burst(s, "stomp"))),
        "sable": (("boomerang", throw_side(s)), ("trap", plant(s)), ("beam", aim(s, "both", 2, 1.3))),
        "rook": (("beam", aim(s, "near", 1, 0.4, (13, -13))), ("counter", guard_stance(s)), ("wave", slam(s, 20))),
        "mika": (("spin", spin_attack(s, "kick")), ("dash", dash(s, "surf")), ("dash", dash(s, "send"))),
        "ines": (("lob", throw_over(s, high=26)), ("trap", plant(s)), ("rain", sky(s, "both"))),
        "tobias": (("pull", throw_over(s, near=False, high=26)), ("burst", burst(s, "clap")), ("wave", slash(s, (-4, -20, 10), (18, 22, 0), step=8, lean=(20, -10)))),
        "vesper": (("warp", vanish(s, "cloak")), ("shot", throw_side(s, flat_=8)), ("warp", vanish(s, "cloak"))),
        "kato": (("shot", palms(s, 28, 2)), ("wave", slam(s, 24)), ("beam", aim(s, "both", 0, 1.6))),
        "nova": (("rain", sky(s, "near")), ("spin", spin_attack(s, "orbit")), ("rain", sky(s, "both"))),
        "wen": (("trap", plant(s)), ("buff", bloom(s)), ("wave", slam(s, 22, tool=True))),
        "dex": (("shot", hammer(s, 24)), ("flurry", flurry(s, "sticks")), ("burst", burst(s, "slam"))),
        "ysolde": (("dash", dash(s, "thrust")), ("counter", guard_stance(s, "blade")), ("flurry", flurry(s, "points"))),
        "bolt": (("shot", straight(s, near=False, reach=31, up=1, step=2, big=0.6)), ("dive", stomp_dive(s)), ("dash", dash(s, "rocket"))),
        "odile": (("spin", spin_attack(s, "weapon")), ("pull", throw_over(s, near=False, high=22)), ("rain", sky(s, "both"))),
        "pim": (("boomerang", throw_side(s, flat_=6)), ("rising", rising(s, "kite")), ("rain", sky(s, "both"))),
        "ash": (("beam", aim(s, "both", -2, 1.8, (18, -18))), ("rising", rising(s, "knee")), ("burst", burst(s, "stomp"))),
        "silas": (("pull", straight(s, near=False, reach=32, up=2, step=3, big=0.7)), ("shot", straight(s, near=True, reach=29, up=4, step=1, big=0.5)), ("grab", hug(s, long=True))),
        "lumen": (("shot", throw_over(s, high=22, deep=0.7)), ("warp", vanish(s, "palms")), ("burst", burst(s, "wide"))),
        "warden": (("boomerang", throw_side(s, flat_=10)), ("burst", burst(s, "clap")), ("beam", aim(s, "far", 2, 0.7, (12, -12)))),
    }[who]


def stomp_dive(s):
    a = up_there(s)
    tuck = pose(a, hip=(0, 46), lean=16, ff=(6, 34), fb=(-2, 34), hf=(8, 16, 7), hb=(2, 16, -8), face="fierce", tall=0.95)
    hit = pose(a, hip=(2, 40), lean=8, ff=(10, 4), fb=(-2, 4), tf=0, tb=0, hf=(8, 20, 9), hb=(-8, 20, -10), of=True, ob=True, face="fierce", tall=1.05)
    land = pose(s, hip=(1, 24), lean=26, hf=(14, -14, 8), hb=(-6, -14, -10), of=True, ob=True, ff=(12, 3), fb=(-10, 3, -7), face="fierce", tall=0.93)
    b = Blow([tuck, nudge(tuck, hip=(0, 2))], [hit, nudge(hit, hf=(0, 2, 0), hb=(0, 2, 0))], land, None, trail="feet")
    b.loop = True
    return b


def normals(who, s):
    """Everybody's own punches, kicks and throw."""
    H, N, T, U = "heavy", "nimble", "tall", "upright"
    up_, lo = (4, 0)
    table = {
        "juno": (straight(s), backfist(s), uppercut(s), side_kick(s, 45, 46, turn_=True), low_kick(s), slide(s), air_knee(s), flying_kick(s), shoulder_throw(s)),
        "bram": (straight(s, reach=28), hook(s, -2, 22), hammer(s), push_kick(s, high=40, reach=42), low_jab(s, 28), spin_sweep(s, 36), air_knee(s), body_press(s), overhead_throw(s)),
        "sable": (straight(s, up=2), slash(s, (-8, 12, -10), (24, -4, 0), near=True), crescent(s), axe_kick(s), low_kick(s), spin_sweep(s), air_knee(s), heel_drop(s), boot_off(s)),
        "rook": (straight(s), straight(s, near=True), elbow(s), charge(s), low_jab(s), low_kick_long(s), air_knee(s), flying_kick(s, 14, 38), shoulder_throw(s)),
        "mika": (straight(s, reach=28, step=7), side_kick(s, 34, 40), split_rise(s), roundhouse(s, 50, 43), low_kick(s), spin_sweep(s, 40), air_knee(s), split_kick(s), boot_off(s)),
        "ines": (palms(s, 25, 3), slash(s, (-8, 6, -14), (26, 2, 0), near=True), uppercut(s), push_kick(s, high=46), low_jab(s), spin_sweep(s), air_knee(s), flying_kick(s), shoulder_throw(s)),
        "tobias": (slash(s, (0, 14, 6), (26, -2, 0), step=4), hook(s), hammer(s), slash(s, (-12, 18, 8), (27, -8, 0), step=9, lean=(-14, 26)), low_slash(s), low_slash(s), air_knee(s), air_chop(s), overhead_throw(s)),
        "vesper": (straight(s, up=4, reach=28), backfist(s, 28, 4), crescent(s), axe_kick(s), low_kick(s), spin_sweep(s, 40), air_knee(s), heel_drop(s), shoulder_throw(s)),
        "kato": (straight(s), hook(s, 4), uppercut(s), hammer(s, 26), low_jab(s), spin_sweep(s, 37), air_knee(s), air_chop(s), shoulder_throw(s)),
        "nova": (palms(s, 26, 4), straight(s, near=True, up=3), crescent(s), side_kick(s, 46, 46), low_kick(s), spin_sweep(s), air_knee(s), split_kick(s), boot_off(s)),
        "wen": (slash(s, (-6, 8, -10), (25, 0, 0), near=True, step=4), palms(s, 25), uppercut(s, high=20), hammer(s, 24), low_jab(s, 28), low_kick_long(s), air_knee(s), air_chop(s), shoulder_throw(s)),
        "dex": (straight(s), straight(s, near=True), hook(s, 6), roundhouse(s), low_jab(s), spin_sweep(s), air_knee(s), flying_kick(s), boot_off(s)),
        "ysolde": (thrust(s, 2, 5, 29), slash(s, (4, 18, 10), (26, -10, -4)), thrust(s, 8, 11, 32), slash(s, (-12, 20, 12), (27, -4, -6), step=10, lean=(-10, 24)), low_thrust(s), low_slash(s), air_knee(s), air_chop(s), boot_off(s)),
        "bolt": (straight(s, step=2, big=0.5), straight(s, near=True, step=2, big=0.6), palms(s, 27), push_kick(s, high=42, reach=43), low_jab(s), spin_sweep(s, 38), air_knee(s), drill(s), overhead_throw(s)),
        "odile": (slash(s, (4, 10, 8), (25, 0, 0), step=4), elbow(s), slash(s, (2, -20, 8), (18, 20, 0), step=7, lean=(16, -20)), slash(s, (-14, 20, 8), (26, -12, 0), step=9, lean=(-16, 34)), low_jab(s), low_slash(s), air_knee(s), air_chop(s), shoulder_throw(s)),
        "pim": (straight(s, reach=28, step=6), side_kick(s, 32, 40), uppercut(s), side_kick(s, 42, 44, turn_=True), low_kick(s), slide(s), air_knee(s), split_kick(s), boot_off(s)),
        "ash": (straight(s), hook(s, 0), charge(s), slash(s, (-10, 20, 8), (27, -6, 0), step=9, lean=(-14, 30)), low_jab(s), low_slash(s), air_knee(s), body_press(s), shoulder_throw(s)),
        "silas": (straight(s, up=6, reach=30), slash(s, (-10, 14, -10), (24, -2, 0), near=True), knee_strike(s), push_kick(s, near=False, high=48, reach=46), low_kick(s), low_kick_long(s), air_knee(s), heel_drop(s), overhead_throw(s)),
        "lumen": (palms(s, 26, 2), slash(s, (-10, 16, -10), (25, -2, 0), near=True), slash(s, (-4, -16, -10), (16, 22, 0), near=True, lean=(14, -16)), roundhouse(s, 46, 43), low_kick(s), spin_sweep(s, 40), air_knee(s), flying_kick(s), boot_off(s)),
        "warden": (straight(s, up=4, reach=30), backfist(s, 30, 4), hammer(s), stomp(s), low_jab(s), spin_sweep(s, 40), air_knee(s), air_chop(s), overhead_throw(s)),
    }
    return dict(zip(("jab", "cross", "finisher", "heavy", "lowPoke", "sweep", "airKnee", "airKick", "toss"), table[who]))


def low_kick_long(s):
    """A slow, heavy kick to the shins."""
    c = low(s)
    wind = pose(c, hip=(-3, 24), lean=10, twist=60, hips=46, fb=(-14, 6, -10), hb=(2, -4), face="fierce")
    mid = pose(c, hip=(1, 23), lean=-4, twist=10, hips=-8, fb=(16, 9, -18), kb=(0.4, -1, 0.3), ff=(8, 3), hf=(10, 0), hb=(-8, -8), face="fierce")
    hit = pose(c, hip=(3, 22), lean=-14, twist=-10, hips=-40, fb=(42, 7, -1), kb=(0.3, -0.8, 0.5), tb=30, ff=(6, 3), hf=(6, -2), hb=(-16, -12), ob=True, face="fierce")
    return Blow(wind, [mid, hit], pose(hit, hips=-56, fb=(30, 5, 16)), None, trail="footB", rest=c)


def low_thrust(s):
    c = low(s)
    wind = pose(c, hip=(-5, 21), hf=(4, -6), hb=(-10, 2), ob=True, face="fierce")
    hit = pose(c, hip=(5, 18), lean=30, twist=62, hips=50, hf=(30, -13, 1), hb=(-18, 3, -6), ob=True, ff=(26, 3), fb=(-18, 3, -7), face="fierce")
    return Blow(wind, hit, nudge(hit, hip=(1, 0)), None, trail="weaponF", rest=c)


def split_rise(s):
    """Off one foot, the other straight up."""
    x, z = s["hip"]
    wind = pose(s, hip=(x, z - 8), lean=18, hf=(6, -10), hb=(4, -8), face="fierce")
    mid = pose(s, hip=(x + 3, z + 1), lean=-10, twist=30, hips=24, ff=(34, 40, 3), fb=(-2, 3), hf=(4, 0), hb=(-10, -2), face="fierce")
    hit = pose(s, hip=(x + 3, z + 4), lean=-32, twist=44, hips=40, ff=(30, 72, 2), tf=-20, fb=(-1, 4), tb=30, hf=(0, 0), hb=(-16, -6), of=True, ob=True, face="fierce", tall=1.04)
    return Blow(wind, [mid, hit], nudge(hit, ff=(-6, 5, 0), lean=-5), pose(s, hip=(x + 1, z), ff=(16, 18, 2)), trail="footF")


# MARK: Signature blows, with the tools of the trade in `gear.py`

def smash(s, down=-26, deep=9, two=True):
    """Up behind the head and down on somebody."""
    x, z = s["hip"]
    hands = lambda f, b: dict(hf=f, hb=b) if two else dict(hf=(7, -10), hb=b)
    lift = pose(s, hip=(x - 3, z + 1), lean=-10, twist=40, ef=(-0.6, 0.6, 0.6), eb=(-0.6, -0.6, 0.6), face="fierce", tall=1.04, gear=True, aim=112, **hands((3, 21, 4), (0, 22, -4)))
    top = pose(lift, hip=(x - 6, z + 1), lean=-21, twist=52, aim=158, fb=(s["fb"][0] - 2, 3), **hands((-7, 19, 3), (-10, 19, -4)))
    mid = pose(s, hip=(x + 5, z), lean=8, twist=18, ff=(s["ff"][0] + 6, 5), face="fierce", tall=1.03, gear=True, aim=66, **hands((18, 19, 2), (16, 19, -3)))
    hit = pose(s, hip=(x + deep, z - 8), lean=37, twist=6, hips=8, ff=(s["ff"][0] + deep, 3), fb=(s["fb"][0] - 3, 5.5), tb=36, face="fierce", tall=0.97, gear=True, aim=down, **hands((25, -9, 2), (24, -8, -3)))
    thru = nudge(hit, lean=6, hip=(1, -2), aim=-9, hb=(-2, -4, 0), **(dict(hf=(-2, -4, 0)) if two else {}))
    return Blow([lift, top], [mid, hit], thru, pose(s, hip=(x + 4, z - 5), lean=20, gear=True, aim=8, **hands((15, -13), (12, -13))), trail="gear")


def swat(s, two=True, up=-1, end=2, deep=8):
    """Level, from behind the near shoulder, like hitting a ball out of the park."""
    x, z = s["hip"]
    hands = lambda f, b: dict(hf=f, hb=b) if two else dict(hf=(12, -4), hb=b)
    wind = pose(s, hip=(x - 3, z - 2), lean=-1, twist=76, hips=58, eb=(-0.5, -1, 0.3), face="fierce", gear=True, aim=128, cant=10, **hands((0, 6, -6), (-9, 7, -12)))
    coil = pose(wind, hip=(x - 6, z - 4), lean=-5, twist=90, hips=66, aim=160, cant=16, **hands((-5, 5, -8), (-13, 6, -13)))
    mid = pose(s, hip=(x + 3, z - 3), lean=8, twist=34, hips=16, ff=(s["ff"][0] + 6, 4), eb=(-0.2, -1, 0.1), face="fierce", gear=True, aim=26, cant=66, **hands((15, up + 2, -9), (8, up + 1, -15)))
    hit = pose(s, hip=(x + deep, z - 4), lean=14, twist=-22, hips=-12, ff=(s["ff"][0] + deep, 3), fb=(s["fb"][0] - 1, 5.5), tb=42, face="fierce", gear=True, aim=end, cant=0, **hands((25, up, 1), (22, up, -3)))
    thru = pose(hit, twist=-50, hips=-28, aim=end - 6, cant=-42, hip=(x + deep + 1, z - 5), lean=17, **hands((20, up, 12), (18, up - 1, 8)))
    return Blow([wind, coil], [mid, hit], thru, pose(s, hip=(x + 3, z - 2), twist=0, lean=12, gear=True, aim=-20, **hands((12, -12, 6), (12, -12, 2))), trail="gear")


def scoop(s, two=True, end=60):
    """From the floor to the sky, and whoever is in between goes along."""
    x, z = s["hip"]
    hands = lambda f, b: dict(hf=f, hb=b) if two else dict(hf=(14, -4), hb=b)
    wind = pose(s, hip=(x - 2, z - 8), lean=20, twist=60, hips=46, face="fierce", tall=0.97, gear=True, aim=-118, cant=8, **hands((3, -18, -3), (-5, -18, -9)))
    coil = pose(wind, hip=(x - 4, z - 12), lean=27, twist=70, aim=-150, **hands((-3, -18, -5), (-12, -16, -10)))
    mid = pose(s, hip=(x + 4, z - 8), lean=20, twist=26, ff=(s["ff"][0] + 6, 3), face="fierce", gear=True, aim=-46, **hands((19, -17, 1), (16, -18, -4)))
    hit = pose(s, hip=(x + 8, z + 2), lean=-12, twist=-8, hips=-4, ff=(s["ff"][0] + 7, 3), fb=(s["fb"][0] + 1, 7), tb=55, face="fierce", tall=1.05, gear=True, aim=end, **hands((22, 11, 2), (20, 11, -3)))
    thru = pose(hit, lean=-20, aim=end + 52, hip=(x + 7, z + 4), **hands((8, 23, 3), (6, 23, -4)))
    return Blow([wind, coil], [mid, hit], thru, pose(s, hip=(x + 3, z), lean=-2, gear=True, aim=70, **hands((14, 4), (11, 4))), trail="gear")


def poke(s, up=-2, long=30, aim_=1, deep=11):
    """Both hands on it and the whole weight behind it."""
    x, z = s["hip"]
    wind = pose(s, hip=(x - 5, z - 3), lean=0, twist=70, hips=54, hf=(8, -8, 1), hb=(-9, -9, -10), face="fierce", gear=True, aim=aim_ + 5)
    coil = pose(wind, hip=(x - 8, z - 5), lean=-5, hf=(3, -7, 1), hb=(-14, -8, -10), aim=aim_ + 8)
    hit = pose(s, hip=(x + deep, z - 7), lean=21, twist=48, hips=40, hf=(long, up, 1), hb=(13, up - 5, -5), ff=(s["ff"][0] + deep + 7, 3), fb=(s["fb"][0] - 7, 4), tb=26, face="fierce", gear=True, aim=aim_)
    return Blow([wind, coil], hit, nudge(hit, hip=(1.5, -0.6), lean=2), pose(s, hip=(x + 3, z - 2), hf=(16, -7), hb=(0, -10), gear=True, aim=8), trail="gear")


def crack(s, end=3):
    """One hand, over the shoulder and out. What is in it does the rest."""
    x, z = s["hip"]
    wind = pose(s, hip=(x - 3, z - 1), lean=-6, twist=70, hips=52, hb=(-11, 12, -10), eb=(-0.6, -0.9, 0.4), hf=(13, 2), face="fierce", gear=True, aim=128)
    coil = pose(wind, hip=(x - 4, z - 2), lean=-9, twist=80, hb=(-11, 17, -9), aim=150)
    mid = pose(s, hip=(x + 4, z - 2), lean=10, twist=10, hips=6, hb=(14, 20, -7), hf=(5, -8), ff=(s["ff"][0] + 6, 3), face="fierce", gear=True, aim=62)
    hit = pose(s, hip=(x + 9, z - 5), lean=22, twist=-28, hips=-14, hb=(29, 2, -1), hf=(-4, -11), ob=True, ff=(s["ff"][0] + 9, 3), fb=(s["fb"][0] - 2, 5.5), tb=42, face="fierce", gear=True, aim=end)
    return Blow([wind, coil], [mid, hit], nudge(hit, lean=4, hb=(-1, -3, 0), aim=-7), pose(s, hip=(x + 3, z - 2), hb=(14, -6), lean=12, gear=True, aim=-40), trail="gear")


def clap(s):
    """Arms as wide as they go, then together, with somebody in between."""
    x, z = s["hip"]
    wide = pose(s, hip=(x - 3, z - 2), lean=-4, twist=52, hips=40, hf=(2, 4, 24), hb=(-12, 4, -22), face="fierce", gear=True)
    coil = pose(wide, hip=(x - 5, z - 3), lean=-9, hf=(-2, 6, 26), hb=(-16, 6, -23))
    mid = pose(s, hip=(x + 5, z - 3), lean=12, twist=34, hf=(21, 2, 15), hb=(18, 2, -16), ff=(s["ff"][0] + 7, 3), face="fierce", gear=True)
    hit = pose(s, hip=(x + 9, z - 4), lean=17, twist=24, hips=18, hf=(29, 1, 3.4), hb=(28, 1, -3.4), ff=(s["ff"][0] + 9, 3), fb=(s["fb"][0] - 3, 5), tb=34, face="fierce", gear=True)
    thru = pose(hit, hf=(25, 5, 9), hb=(24, 5, -9), lean=10)
    return Blow([wide, coil], [mid, hit], thru, pose(s, hip=(x + 3, z - 1), hf=(15, 0, 12), hb=(8, 0, -12), gear=True), trail="gear")


def balestra(s):
    """A hop, both feet at once, and the longest lunge there is."""
    x, z = s["hip"]
    wind = pose(s, hip=(x - 4, z - 4), lean=-2, hf=(9, -3), hb=(-14, 8, -7), ob=True, face="fierce")
    hop = pose(s, hip=(x + 2, z + 6), lean=8, twist=60, hips=50, hf=(20, 2, 1), hb=(-16, 9, -7), ob=True, ff=(19, 13), fb=(-9, 11), tb=40, face="fierce", tall=1.03)
    hit = pose(s, hip=(x + 16, z - 13), lean=26, twist=70, hips=60, hf=(33, 1, 1), hb=(-23, 5, -6), ob=True, ff=(s["ff"][0] + 28, 3), fb=(s["fb"][0] - 10, 3), tb=14, face="fierce")
    return Blow([wind, hop], [blend(hop, hit, 0.7), hit], nudge(hit, hip=(1.6, -0.8), hf=(0, -1, 0)), pose(s, hip=(x + 5, z - 4), hf=(20, -4), ff=(s["ff"][0] + 8, 3)), trail="weaponF")


def signature(who, s):
    return {
        "juno": lambda: scoop(s), "bram": lambda: smash(s), "sable": lambda: swat(s, end=4), "rook": lambda: smash(s, down=-14), "mika": lambda: scoop(s, end=50),
        "ines": lambda: swat(s, two=False, up=2), "tobias": lambda: swat(s, two=False, up=4, end=6), "vesper": lambda: crack(s), "kato": lambda: poke(s, long=28),
        "nova": lambda: scoop(s, end=56), "wen": lambda: scoop(s, end=34), "dex": lambda: clap(s), "ysolde": lambda: balestra(s),
        "bolt": lambda: smash(s, down=-8, deep=11), "odile": lambda: swat(s, end=0), "pim": lambda: crack(s, end=16), "ash": lambda: poke(s, up=-1, long=25, aim_=4, deep=9),
        "silas": lambda: swat(s, two=False, up=0, end=-2), "lumen": lambda: smash(s, down=-16), "warden": lambda: smash(s, down=-4, two=False),
    }[who]()


def step(s):
    """Quickly closer, low over the front foot."""
    x, z = s["hip"]
    push = pose(s, hip=(x + 3, z - 4), lean=20, hf=(8, -9), hb=(-6, -9), ff=(s["ff"][0] + 6, 8), fb=(s["fb"][0] - 6, 6), tb=48, face="fierce")
    far = pose(s, hip=(x + 6, z - 6), lean=27, hf=(4, -12), hb=(-12, -7), ff=(s["ff"][0] + 14, 5), fb=(s["fb"][0] - 14, 10), tb=62, face="fierce")
    land = pose(s, hip=(x + 4, z - 5), lean=15, hf=(12, -7), hb=(4, -6), ff=(s["ff"][0] + 8, 3), fb=(s["fb"][0] - 4, 5), tb=30, face="fierce")
    return [(push, None), (far, None), (land, None)]


def hop(s):
    """Back and out of reach, eyes to the front."""
    x, z = s["hip"]
    push = pose(s, hip=(x - 3, z - 3), lean=-6, ff=(s["ff"][0] + 6, 6), fb=(s["fb"][0] - 4, 3), hf=(15, -3), hb=(10, -1), face="fierce")
    far = pose(s, hip=(x - 5, z + 1), lean=-14, ff=(s["ff"][0] + 7, 13), fb=(s["fb"][0] - 6, 9), tf=20, tb=30, hf=(17, 0), hb=(12, 1), face="fierce")
    land = pose(s, hip=(x - 3, z - 6), lean=8, ff=(s["ff"][0] + 2, 4), fb=(s["fb"][0] - 5, 3), hf=(15, -5), hb=(10, -2), face="fierce")
    return [(push, None), (far, None), (land, None)]


# MARK: Between the blows

def idle(style, s, n=8):
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n
        b = (1 - math.cos(a)) / 2
        x, z = s["hip"]
        if style in ("brawler", "nimble"):      # on the balls of the feet
            hop = abs(math.sin(a))
            p = pose(s, hip=(x + 1.2 * math.sin(a), z - 1.8 + 2.6 * hop), hf=(s["hf"][0] + 1.0 * math.cos(a), s["hf"][1] + 1.6 * math.sin(a)), hb=(s["hb"][0] - 0.8 * math.cos(a), s["hb"][1] - 1.4 * math.sin(a)),
                     lean=s["lean"] + 1.6 * math.sin(a), ff=(s["ff"][0], 3 + 1.4 * max(0, math.sin(a))), fb=(s["fb"][0], 3 + 1.4 * max(0, -math.sin(a))), twist=s["twist"] + 3 * math.sin(a))
        elif style == "heavy":                   # the chest does the work
            p = pose(s, hip=(x, z - 1.4 * b), lean=s["lean"] + 2.0 * b, hf=(s["hf"][0] + 0.6 * b, s["hf"][1] - 1.6 * b), hb=(s["hb"][0], s["hb"][1] - 1.2 * b), twist=s["twist"] + 4 * b)
        elif style == "fencer":
            p = pose(s, hip=(x + 1.6 * math.sin(a), z - 1.0 * b), hf=(s["hf"][0] + 1.4 * math.cos(a), s["hf"][1] + 1.8 * math.sin(a)), hb=(s["hb"][0], s["hb"][1] + 1.0 * b), lean=s["lean"] + 1.4 * math.sin(a))
        elif style == "elder":
            p = pose(s, hip=(x + 0.8 * math.sin(a), z - 1.0 * b), lean=s["lean"] + 2.4 * b, hf=(s["hf"][0], s["hf"][1] - 1.2 * b), head=(s["head"][0], s["head"][1] - 0.8 * b))
        elif style == "robot":                   # in steps, not in curves
            q = (0, 0, 1, 1, 1, 1, 0, 0)[i]
            p = pose(s, hip=(x, z - 1.6 * q), hf=(s["hf"][0], s["hf"][1] + 1.6 * (i in (3, 4))), hb=(s["hb"][0], s["hb"][1] + 1.6 * (i in (6, 7))), look=s["look"] + (8 if i in (2, 3) else 0))
        else:                                    # tall and upright ones sway
            p = pose(s, hip=(x + 1.3 * math.sin(a), z - 1.2 * b), lean=s["lean"] - 1.4 * math.sin(a), hf=(s["hf"][0] + 0.8 * math.sin(a), s["hf"][1] - 1.0 * b), hb=(s["hb"][0], s["hb"][1] - 0.8 * b), twist=s["twist"] + 3 * math.sin(a))
        out.append((p, None))
    return out


def walk(style, s, n=8):
    out = []
    big = dict(heavy=1.1, elder=0.62, tall=0.9, robot=0.95).get(style, 1.0)
    for i in range(n):
        a = 2 * math.pi * i / n
        c, q = math.cos(a), math.sin(a)
        bounce = abs(q)
        x, z = s["hip"]
        p = pose(s, hip=(x, z - 1.4 + 2.0 * bounce * big), ff=(c * 13 * big + 1.5, 3 + max(0, q) * 7.5 * big), fb=(-c * 13 * big - 1.5, 3 + max(0, -q) * 7.5 * big),
                 tf=(-16 if c > 0.6 and q <= 0.1 else (34 if q > 0.2 and c < 0 else None)), tb=(-16 if c < -0.6 and q >= -0.1 else (34 if q < -0.2 and c > 0 else None)),
                 hf=(s["hf"][0] - 3.4 * c, s["hf"][1] + 0.8 * bounce), hb=(s["hb"][0] + 3.4 * c, s["hb"][1] + 0.8 * bounce), twist=s["twist"] - 7 * c, hips=s["hips"] + 9 * c, lean=s["lean"] + 2)
        out.append((p, None))
    return out


def basics(who, style, s):
    c = low(s)
    a = up_there(s)
    x, z = s["hip"]
    acts = {"idle": idle(style, s), "walk": walk(style, s)}
    acts["crouch"] = [(blend(s, c, 0.5), None), (nudge(c, hip=(0, -1.6)), None), (c, None)]
    jump0 = pose(s, hip=(x + 1, z + 5), lean=2, ff=(8, 7), fb=(-9, 4), tb=60, tf=40, hf=(11, -13), hb=(2, -13), tall=1.07)
    jump1 = pose(a, hip=(0, 42), ff=(13, 20), fb=(-6, 16), hf=(12, 1), hb=(4, 3))
    if style in ("nimble", "fencer"):
        # Head over heels at the top.
        ball = pose(a, hip=(0, 43), lean=30, ff=(10, 30), fb=(4, 30), hf=(9, -8), hb=(6, -8), tall=0.94)
        acts["rise"] = [(jump0, None), (jump1, None), (pose(ball, flip=70), None), (pose(ball, flip=160), None)]
        acts["fall"] = [(pose(ball, flip=250), None), (pose(blend(ball, a, 0.5), flip=330), None), (pose(a, flip=360, ff=(13, 9), fb=(-9, 7), hf=(14, 3), hb=(-6, 6), lean=10), None)]
    else:
        acts["rise"] = [(jump0, None), (jump1, None), (nudge(jump1, hip=(0, 1), ff=(1, 3), fb=(1, 3)), None), (nudge(jump1, hip=(0, 1), ff=(1, 2), fb=(-1, 1), hf=(1, 2)), None)]
        fall0 = pose(a, ff=(14, 15), fb=(-9, 13), hf=(15, 4), hb=(-5, 6), eb=(-0.4, -0.75, 1.0), lean=10)
        acts["fall"] = [(fall0, None), (nudge(fall0, ff=(-1, -4), fb=(0, -4), hf=(1, 2)), None), (nudge(fall0, ff=(-2, -9), fb=(-1, -9), hf=(1, 3), hb=(-1, 2), lean=2), None)]
    g = pose(s, hip=(x - 3, z - 2), lean=-2, hf=(10, 3, -2), hb=(9, 6, 0), head=(-1, -1), face="fierce", ff=(11, 3), fb=(-14, 3), twist=30)
    gl = pose(c, hip=(-3, 20.5), lean=12, hf=(11, 1, -2), hb=(10, 5, 0), head=(-1, -1), face="fierce", twist=30)
    if who == "ysolde":
        g, gl = pose(g, hf=(14, 5, -3), hb=(-10, 2)), pose(gl, hf=(14, 3, -3), hb=(-10, 2))
    acts["guardHigh"] = [(blend(s, g, 0.6), None), (g, None), (nudge(g, hip=(-4, -1), lean=-7, hf=(-2, 1, 0), hb=(-2, 1, 0)), None)]
    acts["guardLow"] = [(blend(c, gl, 0.6), None), (gl, None), (nudge(gl, hip=(-4, -0.6), lean=-6, hf=(-2, 1, 0), hb=(-2, 1, 0)), None)]

    # Being hit. A light blow snaps the head back; a heavy one folds the body or spins it.
    snap = pose(s, hip=(x - 3, z - 1), lean=-20, twist=62, head=(-3.5, -0.5), hf=(3, -13), hb=(-8, -9), of=True, ob=True, face="hurt", ff=(11, 3), fb=(-14, 3))
    acts["hurt"] = [(snap, None), (nudge(snap, hip=(-3.5, -0.5), lean=-9, head=(-1, 0), hf=(-4, 5)), None), (nudge(snap, hip=(-2, -1), lean=9, head=(1.5, 0)), None), (blend(pose(snap, face="hurt"), s, 0.62), None)]
    fold = pose(s, hip=(x - 8, z - 2), lean=46, twist=20, head=(2, -3), hf=(9, -14, -3), hb=(8, -13, 2), ff=(6, 3), fb=(-15, 5), tb=20, face="hurt")
    reel = pose(s, hip=(x - 9, z - 3), lean=-26, side=-10, twist=-10, hips=8, spin=0, head=(-3, -1), hf=(-6, 6, 10), hb=(-16, 4, -14), of=True, ob=True, face="hurt", ff=(8, 6), tf=-26, fb=(-19, 3))
    acts["jolt"] = [(pose(fold, tall=0.97), None), (nudge(fold, hip=(-4, -2), lean=8, hf=(3, -3, 0), hb=(3, -3, 0)), None), (reel, None), (nudge(reel, hip=(1, -3), lean=16, hf=(6, -12, 0), hb=(6, -10, 0)), None), (blend(reel, s, 0.7), None)]
    lh = pose(c, hip=(-6, 22), lean=-12, twist=56, head=(-3, -1.5), hf=(6, -10), hb=(-6, -9), of=True, ob=True, face="hurt")
    acts["hurtLow"] = [(lh, None), (nudge(lh, hip=(-2, -1), lean=-5), None), (blend(lh, c, 0.6), None)]

    # Knocked off the feet: a slow back flip that ends on the shoulders.
    f0 = pose(s, hip=(-2, 38), lean=-30, twist=50, hf=(2, 14, 8), hb=(-14, 8, -10), of=True, ob=True, ff=(20, 16), fb=(10, 8), face="hurt", head=(-2, 0))
    f1 = pose(f0, hip=(-3, 40), lean=-24, flip=-34, ff=(24, 24, 5), fb=(16, 16, -5), hf=(4, 20, 8), hb=(-10, 16, -10))
    f2 = pose(f1, flip=-68, ff=(22, 22, 6), fb=(12, 12, -6))
    f3 = pose(f1, flip=-96, lean=-14, ff=(18, 14, 7), fb=(8, 6, -6), hf=(6, 22, 10), hb=(-4, 21, -12), hip=(-3, 38))
    f4 = pose(f3, flip=-112, lean=4, hip=(-3, 32), face="hurt")
    f5 = pose(f3, flip=-122, lean=16, hip=(-3, 24), ff=(14, 10, 7), fb=(6, 4, -6), face="hurt")
    acts["launched"] = [(p, None) for p in (f0, f1, f2, f3, f4, f5)]
    flat = pose(s, hip=(2, 7), lean=-88, twist=62, hips=56, head=(-0.5, 0.5), hf=(-4, -5, 10), hb=(-12, -3, -12), of=True, ob=True, ff=(36, 6, 5), fb=(30, 3, -6), face="closed", look=60, held=False)
    bounce = pose(flat, hip=(2, 15), lean=-74, ff=(33, 24, 6), fb=(27, 17, -6), hf=(-2, 7, 12), hb=(-14, 7, -12), face="hurt")
    acts["down"] = [(bounce, None), (pose(flat, hip=(2, 9), ff=(36, 12, 5), fb=(30, 7, -6)), None), (flat, None)]
    sit = pose(s, hip=(-5, 9), lean=-22, twist=56, hf=(2, -12, 9), hb=(-12, -16, -10), of=True, ob=True, ff=(26, 4, 5), fb=(12, 4, -7), kb=(0.8, -0.8, 0.8), face="hurt")
    kneel = pose(s, hip=(-5, 16), lean=22, hf=(8, -16, 6), hb=(-4, -16, -8), ob=True, ff=(12, 3), fb=(-14, 3, -7), kb=(1, -0.5, -0.1), face="fierce")
    acts["getUp"] = [(sit, None), (blend(sit, kneel, 0.6), None), (kneel, None), (pose(c, hip=(-3, 26), lean=26, face="fierce"), None), (blend(pose(c, face="fierce"), s, 0.65), None)]
    acts["victory"], acts["defeat"] = victory(who, s), defeat(s)
    return acts


def victory(who, s):
    """Six drawings to get there, four that repeat."""
    x, z = s["hip"]
    calm = pose(s, hip=(0, 38), lean=0, twist=48, hips=44, look=48, ff=(8, 3), fb=(-7, 3), hf=(6, -20), hb=(-4, -20), face="happy", ef=None, eb=None)
    kind = dict(juno="point", mika="jump", pim="jump", dex="drum", bram="arms", tobias="arms", ash="arms", rook="salute", odile="salute", kato="fist", ysolde="blade",
                vesper="bow", silas="tip", sable="fist", ines="point", nova="sky", wen="nod", bolt="robot", lumen="sky", warden="still").get(who)
    if kind == "jump":
        crouch_ = pose(calm, hip=(0, 28), lean=16, hf=(4, -14), hb=(-4, -14))
        up_ = pose(calm, hip=(0, 48), hf=(10, 22), hb=(-10, 22), of=True, ob=True, ff=(12, 20), fb=(-10, 24), tall=1.04)
        end = pose(calm, hip=(0, 37), hf=(8, 22), hb=(-6, -13), face="happy")
        keys = [calm, crouch_, up_, crouch_, end]
        loop = [end, nudge(end, hip=(0, 1.6), hf=(0, 2)), nudge(end, hip=(0, 2.2), hf=(1, 3)), nudge(end, hip=(0, 1.0), hf=(0, 1))]
    elif kind == "drum":
        a = pose(calm, hip=(0, 34), hf=(16, 12, 8), hb=(12, 2, -9), lean=8)
        b = pose(calm, hip=(0, 35), hf=(16, 2, 8), hb=(12, 12, -9), lean=6)
        end = pose(calm, hip=(0, 38), hf=(9, 24, 6), hb=(-7, 24, -8), face="happy")
        keys = [calm, a, b, a, end]
        loop = [end, nudge(end, hf=(2, 2, 0), hb=(2, 2, 0)), nudge(end, hip=(0, 1)), nudge(end, hf=(-2, 1, 0), hb=(-2, 1, 0))]
    elif kind == "arms":
        end = pose(calm, hip=(0, 38), hf=(13, 14, 10), hb=(-14, 14, -10), ef=(0.8, 0.5, -0.4), eb=(-0.8, -0.5, -0.4), lean=-6, face="happy")
        keys = [calm, pose(calm, hip=(0, 32), lean=14, hf=(8, -12), hb=(0, -12)), end]
        loop = [end, nudge(end, hf=(-2, 1.5, 0), hb=(2, 1.5, 0), lean=-2), nudge(end, hip=(0, 0.8)), nudge(end, hf=(1, -1, 0), hb=(-1, -1, 0))]
    elif kind in ("salute", "tip"):
        end = pose(calm, hip=(0, 38.5), hf=(1, 13, 3), ef=(0.9, 0.6, 0.1), of=True, hb=(-4, -20), lean=-2, face="happy", twist=56)
        if kind == "tip":
            end = pose(end, lean=14, hip=(0, 37), head=(1, -1))
        keys = [calm, pose(calm, hf=(14, 4, 6), of=True), end]
        loop = [end, end, nudge(end, hip=(0, -0.8)), nudge(end, hip=(0, -0.8))]
    elif kind == "blade":
        end = pose(calm, hip=(0, 38), hf=(6, 3, 0), hb=(-10, -14), twist=60, lean=-2, face="happy")
        keys = [calm, pose(calm, hf=(22, -14, 8), lean=8), pose(calm, hf=(20, 14, 6)), end]
        loop = [end, end, nudge(end, hip=(0, -0.8)), nudge(end, hip=(0, -0.8))]
    elif kind == "bow":
        end = pose(calm, hip=(-3, 36), lean=44, hf=(-2, -10, -6), hb=(-17, 6, -12), ob=True, of=True, ff=(12, 3), fb=(-9, 3), face="happy")
        keys = [calm, pose(calm, hf=(14, 18, 10), hb=(-14, 18, -12), of=True, ob=True, lean=-6), end]
        loop = [end, nudge(end, lean=2), nudge(end, lean=3), nudge(end, lean=1)]
    elif kind == "sky":
        end = pose(calm, hip=(0, 39), hb=(4, 26, -6), ob=True, hf=(4, -18), lean=-7, look=34, face="happy", tall=1.02)
        keys = [calm, pose(calm, spin=-180, hip=(0, 38), hf=(14, 0, 8), hb=(-14, 0, -8), of=True, ob=True), pose(end, spin=-360)]
        loop = [pose(end, spin=-360), nudge(pose(end, spin=-360), hip=(0, 0.8)), nudge(pose(end, spin=-360), hip=(0, 1.2)), nudge(pose(end, spin=-360), hip=(0, 0.6))]
    elif kind == "nod":
        end = pose(calm, hip=(-1, 35), lean=14, hf=(6, -10, -2), hb=(6, -12, 1), face="happy")
        keys = [calm, end]
        loop = [end, nudge(end, lean=4, head=(0, -1)), nudge(end, lean=6, head=(0, -1.5)), nudge(end, lean=2)]
    elif kind == "robot":
        end = pose(calm, hip=(0, 38), hf=(13, 15, 9), hb=(-13, 15, -9), ef=(0.9, 0.5, -0.3), eb=(-0.9, -0.5, -0.3), face="happy")
        keys = [calm, pose(calm, look=-30), pose(calm, look=80), end]
        loop = [end, pose(end, hf=(13, 21, 9)), end, pose(end, hb=(-13, 21, -9))]
    elif kind == "still":
        end = pose(calm, hip=(0, 39), hf=(8, -12, -6), hb=(8, -13, 3), lean=2, look=44, face="neutral")
        keys = [calm, pose(calm, hf=(18, 8, 12), hb=(-16, 8, -14), of=True, ob=True), end]
        loop = [end, nudge(end, hip=(0, 0.7)), nudge(end, hip=(0, 1.2)), nudge(end, hip=(0, 0.6))]
    elif kind == "point":
        end = pose(calm, hip=(1, 37), hf=(26, 4, 2), of=False, hb=(-6, -12, -9), eb=(-0.9, -0.6, 0), lean=4, twist=58, face="happy")
        keys = [calm, pose(calm, spin=-170, hip=(0, 36), hf=(6, -4), hb=(4, -4)), pose(end, spin=-360)]
        loop = [pose(end, spin=-360), nudge(pose(end, spin=-360), hip=(0, 0.8), hf=(0, 1, 0)), nudge(pose(end, spin=-360), hip=(0, 1.2), hf=(0, 1.6, 0)), nudge(pose(end, spin=-360), hip=(0, 0.6), hf=(0, 0.6, 0))]
    else:
        end = pose(calm, hip=(0, 38), hf=(9, 25, 4), hb=(-6, -12, -9), eb=(-0.9, -0.6, 0), lean=-5, twist=52, face="happy")
        keys = [calm, pose(calm, hip=(0, 32), hf=(6, -12, 6), lean=14, face="fierce"), end]
        loop = [end, nudge(end, hf=(-1, -4, 0)), nudge(end, hf=(0, 1, 0), hip=(0, 0.8)), nudge(end, hf=(0, 1, 0), hip=(0, 0.6))]
    out = []
    for i in range(6):
        t = (i + 1) / 6 * (len(keys) - 1)
        k = min(len(keys) - 2, int(t))
        out.append((blend(keys[k], keys[k + 1], ease(t - k)), None))
    return out + [(p, None) for p in loop]


def defeat(s):
    a = pose(s, hip=(-4, 28), lean=20, hf=(6, -18), hb=(0, -18), head=(1, -3), face="hurt", ff=(9, 3), fb=(-14, 3))
    b = pose(s, hip=(-7, 17), lean=30, hf=(8, -21, 6), hb=(2, -21, -8), of=True, ob=True, head=(2, -4), ff=(8, 3), fb=(-20, 4, -6), kb=(1, -0.3, -0.4), face="closed")
    return [(a, None), (b, None), (nudge(b, lean=3, hip=(0, -0.6)), None), (nudge(b, lean=5, hip=(0, -1.0)), None)]


# MARK: All of it, with the cloth following

DRIVE = dict(walk=(2.0, 0), rise=(0, 4.0), fall=(0, -4.5), launched=(-3.0, 0.5), airKnee=(1.0, -1.0), step=(6.0, 0), hop=(-4.5, 1.5), airKick=(1.5, -2.0), hurt=(-1.6, 0), jolt=(-2.6, 0),
             dash=(5.5, 0), rising=(1.0, 4.5), dive=(3.0, -5.0), spin=(2.0, 0), flurry=(1.2, 0), getUp=(0, 0.5))


def everything(who):
    """Every drawing of one fighter: a list of dictionaries, in order."""
    style = STYLE[who]
    s = stance(style)
    acts = basics(who, style, s)
    for name, blow in normals(who, s).items():
        start = up_there(s) if name.startswith("air") else (low(s) if name in ("lowPoke", "sweep") else s)
        acts[name] = strip(blow, start, NORMALS[name])
    acts["signature"] = strip(signature(who, s), s, NORMALS["signature"])
    acts["step"], acts["hop"] = step(s), hop(s)
    kinds = {}
    for slot, (kind, blow) in zip(("special", "downSpecial", "superMove"), specials(who, s)):
        start = up_there(s) if kind == "dive" else s
        acts[slot] = strip(blow, start, COUNTS[kind])
        kinds[slot] = kind
    out = []
    for name, frames in acts.items():
        drive = DRIVE.get(kinds.get(name, name), (0, 0))
        follow(frames, drive, loop=name in ("idle", "walk"), first=frames[-1][0] if name in ("idle", "walk") else (up_there(s) if name.startswith("air") else s))
        busy = name in ("toss", "down", "launched") or kinds.get(name) == "grab"
        if name in ("sweep", "airKick"):
            busy = not any(t and t.startswith("weapon") for _, t in frames) and not (name == "airKick" and who in ("tobias", "ysolde", "odile"))
        for i, (p, trail) in enumerate(frames):
            if busy:
                p = dict(p, held=False)
            out.append(dict(action=name, frame=i, trail=trail, path=path(frames, i, kinds.get(name, name)), swell=swell(frames, i, trail), **p))
    return out


def path(frames, i, kind):
    """The poses the blow came through, oldest first, for the arc it leaves in the air."""
    trail = frames[i][1]
    if not trail or i == 0:
        return []
    far = 1 if kind == "flurry" else (3 if kind == "spin" else 2)
    out = []
    for k in range(i - 1, max(-1, i - 1 - far), -1):
        out.insert(0, frames[k][0])
        if frames[k][1] != trail:
            break
    if i + 1 == len(frames) or not frames[i + 1][1]:
        # The last of it: only the end is still there.
        out = out[-1:]
    return out


def swell(frames, i, trail):
    """Fists and feet grow a little on their way and most when they land."""
    if not trail or trail[:-1] not in ("hand", "foot"):
        return {}
    landed = i + 1 < len(frames) and frames[i + 1][1] == trail
    first = i == 0 or frames[i - 1][1] != trail
    size = 1.14 if first else (1.26 if landed else 1.1)
    return {trail: size}


def strip(blow, start, counts):
    frames = blow.frames(start, counts)
    n = counts[0]
    if getattr(blow, "loop", False):
        # Repeating blows show each key pose exactly.
        for i in range(counts[1]):
            tr = blow.trails[i] if getattr(blow, "trails", None) else blow.trail
            frames[n + i] = (blow.hit[i % len(blow.hit)], tr)
    if getattr(blow, "dissolve", False):
        for i, amount in zip(range(n), (0.0, 0.25, 0.6, 1.0)):
            p = dict(frames[i][0])
            p["fade"] = amount
            frames[i] = (p, None)
    return frames


def middle(p):
    """The chest and how the body is turned."""
    a = math.radians(p["lean"])
    return p["hip"][0] + 15 * math.sin(a), p["hip"][1] + 15 * math.cos(a)


def follow(frames, drive, loop, first):
    """Hair and cloth lag behind the chest, and fly out when the body turns."""
    flow, before = [0.0, 0.0], first
    swirl = 0.0
    rounds = 2 if loop else 1
    for _ in range(rounds):
        for i, (p, trail) in enumerate(frames):
            m0, m1 = middle(before), middle(p)
            dt = 3.0
            vx, vz = (m1[0] - m0[0]) / dt + drive[0], (m1[1] - m0[1]) / dt + drive[1]
            want = [max(-13, min(13, -vx * 2.6 - 1.2)), max(-9, min(13, -vz * 2.4))]
            flow = [flow[k] * 0.42 + want[k] * 0.58 for k in (0, 1)]
            turn_ = abs(p["spin"] - before["spin"]) / dt
            swirl = max(swirl * 0.6, min(1.0, turn_ / 14))
            q = dict(p)
            a = math.radians(-p["spin"])
            # The figure is built first and turned afterwards, so the wind is turned back.
            q["flow"] = [round(flow[0] * math.cos(a), 3), round(flow[0] * -math.sin(a), 3), round(flow[1], 3)]
            q["swirl"] = round(swirl, 3)
            frames[i] = (q, trail)
            before = p


def as_rig(p):
    """From the words used here to the ones the body understands."""
    rad = math.radians
    return dict(hip=list(p["hip"]), lean=p["lean"], side=p["side"], head=list(p["head"]), handF=list(p["hf"]), handB=list(p["hb"]), footF=list(p["ff"]), footB=list(p["fb"]),
                elbowFUp=False, elbowBUp=False, openF=p["of"], openB=p["ob"], face=p["face"], turned=False, stretch=p["tall"], smear="none", held=p["held"],
                twist=rad(p["twist"]), hips=rad(p["hips"]), look=rad(p["look"]), poleF=p["ef"], poleB=p["eb"], kneeF=p["kf"], kneeB=p["kb"], tipF=p["tf"], tipB=p["tb"],
                spin=p["spin"], flip=p["flip"], aim=p["aim"], cant=p["cant"], gear=p["gear"], flow=p.get("flow", [0, 0, 0]), swirl=p.get("swirl", 0.0), fade=p.get("fade", 0.0), swell=p.get("swell"))


if __name__ == "__main__":
    for who in STYLE:
        e = everything(who)
        print(who, len(e))
