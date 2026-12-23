"""People who watch the fights: made from the same parts as the fighters."""
from cast import *


def stand(cheer=False, frame=0, turn_=1.25, look=1.2, seed=0):
    """Facing the viewer, arms down, or arms up and jumping."""
    base = dict(hip=[0, 37], lean=0.0, head=[0, 0], handF=[7, -21], handB=[-6, -21], footF=[5, 3], footB=[-5, 3],
                elbowFUp=False, elbowBUp=False, openF=True, openB=True, face="neutral", turned=False, flow=0.0,
                stretch=1.0, smear="none", held=False, hips=turn_, twist=turn_, look=look, toes=turn_)
    style = seed % 4
    if not cheer:
        base["hip"][1] -= 0.9 * frame
        if style == 1:       # hands on hips
            base.update(handF=[7, -13], handB=[-7, -13], openF=False, openB=False)
        elif style == 2:     # hands clasped
            base.update(handF=[-3, -12 - 0.6 * frame], handB=[5, -12 - 0.6 * frame], openF=False, openB=False)
        elif style == 3:     # one hand raised to the chin
            base.update(handF=[1, -3 - 0.5 * frame], handB=[5, -14], openF=False, openB=False)
        return base
    up = 4.5 if frame else 0.0
    base.update(face="happy", hip=[0, 38 + up], footF=[6, 3 + up * 1.1], footB=[-6, 3 + up * 0.9])
    if style in (0, 2):      # both arms up
        base.update(handF=[9 - 3 * frame, 20 + 3 * frame], handB=[-9 + 3 * frame, 20 + 3 * frame])
    else:                    # one fist pumping
        base.update(handF=[6, 22 + 3 * frame], handB=[-7, -6 + 6 * frame], openF=False, openB=False)
    return base


HATS = {}


def hat(fn):
    HATS[fn.__name__] = fn
    return fn


@hat
def straw(f, c):
    h = f.rig.head
    m = Mat(0xF0C860, rough=0.9)
    f.brim(m, 5.0, 7.2, 13.0, curl=1.0, droop=1.0, thick=0.7)
    f.m.lathe(h.moved(-0.9, 0, 0), [(7.8, 4.8), (7.9, 6.5), (7.2, 10.0), (4.2, 12.0), (0.1, 12.4)], m, sides=24)
    f.m.lathe(h.moved(-0.9, 0, 0), [(8.0, 5.4), (8.2, 5.7), (8.0, 7.6), (7.8, 7.8)], cloth(c), sides=24)


@hat
def cap(f, c):
    h = f.rig.head
    k = f.clay(0.45)
    k.ball(h.at(-1.0, 0, 4.6), np.array([8.1, 7.7, 7.0]) * h.s, cloth(c), frame=h)
    k.box(h.at(0, 0, -5.0), np.array([20, 20, 9]) * h.s, None, h, round=0.1, op=CUT)
    f.m.clay(k)
    f.visor(cloth(darker(c, 0.75)), at=4.4, long=4.0)


@hat
def knit(f, c):
    h = f.rig.head
    k = f.clay(0.45)
    k.ball(h.at(-1.4, 0, 5.4), np.array([8.3, 7.9, 7.6]) * h.s, cloth(c), frame=h)
    k.box(h.at(0, 0, -4.8), np.array([20, 20, 9]) * h.s, None, h.pitched(-0.12), round=0.1, op=CUT)
    f.m.clay(k)
    k = f.clay(0.45)
    k.ring(h.at(-1.2, 0, 4.7), 7.6 * h.s, 1.7 * h.s, cloth(darker(c, 0.8)), axis=h.u, flat=(1.03, 0.97, 1.2), side=h.f)
    k.ball(h.at(-2.0, 0, 13.6), 2.4 * h.s, fixed(0xFFFFFF, rough=0.9))
    f.m.clay(k)


@hat
def bowler_(f, c):
    h = f.rig.head
    felt = cloth(c, rough=0.6)
    f.m.lathe(h.moved(-1.0, 0, 0), [(7.9, 4.6), (8.0, 6.0), (7.8, 9.2), (6.4, 12.0), (3.6, 13.6), (0.1, 14.1)], felt, squash=(1.05, 0.98), sides=26)
    f.brim(felt, 5.2, 7.4, 11.0, curl=2.0, squash=0.95)


@hat
def none_(f, c):
    pass


# skin, hair, hair colour, top, sleeves, trousers, shoes, hat, hat colour, slim, height, extra
FOLK = [
    (0xF2B58A, "bob", 0x8A3A1E, 0xE8483F, "long", 0x3A4A8C, 0x4A2E22, "none_", 0, True, 0.95, "skirt"),
    (0x9C6238, "under", 0x1E1614, 0xF2C233, "rolled", 0x2E5A8C, 0x3A2A22, "cap", 0x2E8C5A, False, 1.06, None),
    (0xF8D0B0, "braid", 0xF2B83C, 0x3FA8D9, "short", 0x5A3A8C, 0x7A3A2A, "none_", 0, True, 0.98, "skirt"),
    (0xE0A57E, "under", 0xD8D4E4, 0x8A5CC8, "long", 0x4A4458, 0x2A2030, "bowler_", 0x3A3246, False, 1.02, "beard"),
    (0xB87846, "curls", 0x2A1A16, 0xFF8C3A, "short", 0x1F8A6A, 0xF4F0E4, "none_", 0, True, 0.92, None),
    (0xF6C6A2, "crop", 0x5A3420, 0x4FBF6A, "rolled", 0x7A5230, 0x3A2A22, "none_", 0, False, 1.0, "suspenders"),
    (0xC88A60, "long", 0x1E1430, 0xF2F0FA, "long", 0xC93A6A, 0x4A1E32, "none_", 0, True, 1.0, "skirt"),
    (0xF2B48C, "under", 0xC05A2A, 0x2F6FC0, "long", 0x8A6A3A, 0x3A2A22, "straw", 0xD9342B, False, 1.04, None),
    (0x7A4A2E, "bun", 0x1A1214, 0xFFD23A, "short", 0x3E3470, 0x2A2030, "none_", 0, True, 0.97, "skirt"),
    (0xFAD8C0, "under", 0x3A2A6A, 0xFF6FA8, "long", 0x2E3A6E, 0xF4F0FF, "knit", 0x35C8E0, True, 0.86, None),
    (0xD89668, "spikes", 0x2A1A3A, 0xF4F4FF, "short", 0xE8483F, 0x2A2030, "none_", 0, True, 0.82, None),
    (0xEAB890, "under", 0xF0EEF8, 0x6A8A4A, "long", 0x5A4A3A, 0x3A2A22, "cap", 0x6A4A3A, False, 0.98, "beard"),
]


def person(index, pose, detail=0.7):
    skin, hair, hair_color, top, sleeves, legs, shoes, hat_, hat_color, slim, tall, extra = FOLK[index % len(FOLK)]
    look = Look(height=tall, bulk=1.02 if slim else 1.16, shoulders=1.0 if slim else 1.12, slim=slim, head=1.18, hands=1.15, feet=1.14,
                skin=skin, eyes=0x2A1C30, eye_size=0.95, hair=hair, hair_color=hair_color, top=top, sleeves=sleeves,
                leg_color=legs, shoes=shoes, lips=0xB84A4A if slim else None)
    f = Figure(look, pose, detail)
    f.base()
    if extra == "skirt":
        f.skirt(legs, 21, flare=0.9, folds=0.7)
    elif extra == "beard":
        f.beard(hair_color, long=0.3)
    elif extra == "suspenders":
        for side in (-1, 1):
            ups = [(5, 24), (14, 28), (21, 34), (23.4, 88), (20, 150), (10, 156)]
            f.m.ribbon([f.rig.trunk(u, a * side, 0.9) for u, a in ups], 1.5, [f.rig.trunk_frame(u, a * side).f for u, a in ups], leather(0x7A3A22), 0.4)
    HATS[hat_](f, hat_color)
    return f
