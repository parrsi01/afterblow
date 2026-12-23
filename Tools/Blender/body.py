"""The fighters' skeleton, body, face, hair and clothes.

A figure is about eighty units tall and faces right (+x). The viewer looks along +y, so
the fighter's right side is the near one. `r` in every frame points to that side.
"""
from kit import *

WHITE, DARK = 0xF7F4FF, 0x1E1628


def hsv(h):
    import colorsys
    return colorsys.rgb_to_hsv(((h >> 16) & 255) / 255, ((h >> 8) & 255) / 255, (h & 255) / 255)


def hexed(h, s, v):
    import colorsys
    r, g, b = colorsys.hsv_to_rgb(h % 1.0, min(1, max(0, s)), min(1, max(0, v)))
    return int(round(r * 255)) << 16 | int(round(g * 255)) << 8 | int(round(b * 255))


def alternate(color, whites=None):
    """Cloth in the second colour set: hues move round the wheel, dark greys turn teal.
    White stays white, unless there is another colour for it."""
    h, s, v = hsv(color)
    if s >= 0.22:
        return hexed(h + 150 / 360, s * 0.95, v)
    if v < 0.85:
        return hexed(188 / 360, s + 0.36, v * 1.1 + 0.05)
    return color if whites is None else whites


def darker(color, by=0.7):
    h, s, v = hsv(color)
    return hexed(h, s * 1.08, v * by)


# The second colour of white cloth on whoever is being built, see `Look.whites`.
dressing = {"whites": None}


def cloth(color, alt=None, rough=0.82):
    return Mat(color, alternate(color, dressing["whites"]) if alt is None else alt, rough=rough, spec=0.2)


def leather(color, alt=None):
    return Mat(color, alternate(color) if alt is None else alt, rough=0.42, spec=0.5)


def metal(color, rough=0.28):
    return Mat(color, color, rough=rough, metal=0.85, spec=0.6)


def fixed(color, rough=0.6, **more):
    return Mat(color, color, rough=rough, **more)


def glowing(color, strength=2.2):
    return Mat(color, color, glow=strength, rough=0.5)


class Look:
    """How one fighter is built and dressed."""
    height = 1.0
    bulk = 1.0
    shoulders = 1.0
    head = 1.0
    reach = 1.0
    belly = 0.0
    hands = 1.0
    feet = 1.0
    slim = False          # narrower waist and shoulders
    skin = 0xE8B48C
    eyes = 0x2A1C30
    eye_size = 1.0
    hair = None
    hair_color = 0x3A2A28
    lips = None
    top = 0x3C6E8F
    sleeves = "long"      # long, rolled, short, bare
    sleeve_color = None
    legs = "trousers"     # trousers, baggy, shorts
    leg_color = 0x34344A
    whites = None         # for those who wear mostly white: its colour in the second set
    shoes = 0x2A2430
    boots = False
    sole = 0x1E1628
    gloves = None
    accent = 0xF2B35A
    hat = None            # hair above this height is under a hat

    def __init__(self, **values):
        for key, value in values.items():
            assert hasattr(Look, key), key
            setattr(self, key, value)


def bend(root, target, a, b, pole):
    """Where the elbow or knee goes so that a two part limb reaches its target."""
    d = target - root
    length = np.linalg.norm(d)
    if length > (a + b) * 0.998:
        grow = length / ((a + b) * 0.998)
        a, b = a * grow, b * grow
    length = max(length, abs(a - b) + 0.6)
    along = unit(d)
    x = (a * a + length * length - b * b) / (2 * length)
    out = math.sqrt(max(0, a * a - x * x))
    side = unit(np.asarray(pole, float) - along * np.dot(pole, along))
    return root + along * x + side * out


class Rig:
    """The joints for one body in one pose, and frames to build on."""

    def __init__(self, look, pose):
        self.look, self.pose = look, pose
        tall = look.height * pose["stretch"]
        wide = 1 / math.sqrt(max(0.8, pose["stretch"]))
        self.tall, self.wide = tall, wide
        self.b = look.bulk * wide
        lean = math.radians(pose["lean"])
        self.lean = lean
        flat = lambda x, z, y=0.0: vec(x, y, z)
        up = flat(math.sin(lean), math.cos(lean))
        ahead = flat(math.cos(lean), -math.sin(lean))
        self.hip = flat(pose["hip"][0] * tall, pose["hip"][1] * tall)

        # Flat joints: what the game's rules expect to see on screen.
        half = 5.2 * look.shoulders * wide
        shF = self.hip + up * (19.6 * tall) + ahead * (half * 0.62)
        shB = self.hip + up * (20.8 * tall) - ahead * (half * 1.02)
        upper, fore = 13.5 * tall * look.reach, 13.0 * tall * look.reach

        def reach_to(s, hand):
            d = flat(hand[0] * tall, hand[1] * tall)
            n = np.linalg.norm(d)
            return s + d * min(1, (upper + fore - 0.01) / max(n, 1e-6))
        handF, handB = reach_to(shF, pose["handF"]), reach_to(shB, pose["handB"])

        # The chest turns with the punch: the far shoulder leads at rest.
        lead = (pose["handF"][0] - pose["handB"][0]) - 4
        self.chest_yaw = pose.get("twist", math.radians(np.clip(36 + lead * 1.25, -16, 58)))
        step = (pose["footF"][0] - pose["footB"][0]) - 23
        self.hip_yaw = pose.get("hips", math.radians(np.clip(32 + step * 0.7, -4, 50)))
        self.pelvis = Frame(self.hip, *self._turned(up, ahead, self.hip_yaw))
        chest_at = self.hip + up * (15 * tall)
        self.chest = Frame(chest_at, *self._turned(up, ahead, self.chest_yaw))
        self.up = up
        roll = math.radians(pose.get("side", 0.0))
        if roll:
            up = unit(up * math.cos(roll) + vec(0, -1, 0) * math.sin(roll))
            self.up = up
            self.chest = Frame(self.hip + up * (15 * tall), self.chest.f, unit(np.cross(self.chest.f, up)) * 1.0, up)
            if self.chest.r[1] > 0 and math.cos(self.chest_yaw) > 0:
                self.chest = Frame(self.chest.o, self.chest.f, -self.chest.r, up)
        neck = self.hip + up * (23.6 * tall)
        head_lean = lean * 0.35 + math.radians(pose.get("nod", 0.0))
        head_up = flat(math.sin(head_lean), math.cos(head_lean))
        head_ahead = flat(math.cos(head_lean), -math.sin(head_lean))
        hs = look.head * look.height
        self.hs = hs
        head_at = neck + head_up * (7.4 * tall * look.head) + flat(pose["head"][0], pose["head"][1]) * tall
        head_yaw = pose.get("look", 0.55 + self.chest_yaw * 0.1)
        self.neck = neck
        self.head = Frame(head_at, *self._turned(head_up, head_ahead, head_yaw), s=hs)

        # Shoulders in depth. F is the far side, B the near one.
        w = (7.4 if look.slim else 8.2) * look.shoulders * wide
        line = self.hip + up * (20.0 * tall) - self.chest.f * 0.6
        shrug = lambda hand: max(0, hand[1]) * 0.09
        self.shoulderF = line - self.chest.r * w + up * shrug(pose["handF"])
        self.shoulderB = line + self.chest.r * w + up * shrug(pose["handB"])

        def hand_depth(target, shoulder, pose_hand, far):
            if len(pose_hand) > 2:
                return vec(target[0], pose_hand[2] * tall, target[2])
            side = shoulder[1]
            outer = (7.6 if far else -7.6) * self.b
            dx = pose_hand[0]
            t = smooth(-4, 15, dx)
            y = mix(side * 0.45 + outer * 0.8, side * 0.42, t)
            y = mix(y, 0.6 if far else -0.6, smooth(18, 28, dx))
            return vec(target[0], y, target[2])
        self.handF = hand_depth(handF, self.shoulderF, pose["handF"], True)
        self.handB = hand_depth(handB, self.shoulderB, pose["handB"], False)
        poleF = vec(-0.4, 0.75, 1.0) if pose["elbowFUp"] else vec(-0.35, 0.75, -0.9)
        poleB = vec(-0.4, -0.75, 1.0) if pose["elbowBUp"] else vec(-0.5, -0.75, -0.9)
        poleF = np.array(pose["poleF"], float) if pose.get("poleF") is not None else poleF
        poleB = np.array(pose["poleB"], float) if pose.get("poleB") is not None else poleB
        self.elbowF = bend(self.shoulderF, self.handF, upper, fore, poleF)
        self.elbowB = bend(self.shoulderB, self.handB, upper, fore, poleB)

        # Legs.
        h = 4.3 * self.b
        self.hipF = self.hip - self.pelvis.r * h - up * 1.0
        self.hipB = self.hip + self.pelvis.r * h - up * 1.0
        thigh, shin = 20.0 * tall, 19.0 * tall

        def foot(target, far, other):
            x, z = target[0] * tall, target[1] * tall
            lifted = smooth(6, 30, z)
            y = (4.8 if far else -4.8) * self.b * (1 - 0.55 * lifted)
            if len(target) > 2:
                y = target[2] * tall
            return vec(x, y, z)
        self.ankleF, self.ankleB = foot(pose["footF"], True, pose["footB"]), foot(pose["footB"], False, pose["footF"])

        def leg(hip, ankle, far, pole=None):
            # A leg never reaches further than it is long.
            d = ankle - hip
            n = np.linalg.norm(d)
            if n > (thigh + shin) * 1.02:
                ankle = hip + d / n * (thigh + shin) * 1.02
            knee = bend(hip, ankle, thigh, shin, vec(1, 0.28 if far else -0.34, 0.35) if pole is None else np.array(pole, float))
            return knee, ankle
        self.kneeF, self.ankleF = leg(self.hipF, self.ankleF, True, pose.get("kneeF"))
        self.kneeB, self.ankleB = leg(self.hipB, self.ankleB, False, pose.get("kneeB"))
        toes = pose.get("toes")
        self.footF = self._foot(self.ankleF, self.kneeF, math.radians(14) if toes is None else toes - 0.25, pose.get("tipF"))
        self.footB = self._foot(self.ankleB, self.kneeB, math.radians(38) if toes is None else toes + 0.25, pose.get("tipB"))
        # Whatever lands the blow grows for a moment.
        self.swell = pose.get("swell") or {}
        self.footF.s *= self.swell.get("footF", 1.0)
        self.footB.s *= self.swell.get("footB", 1.0)

        flow = pose["flow"]
        # Loose cloth and hair trail behind a moving body.
        self.trail = vec(*flow) if isinstance(flow, (list, tuple)) else vec(-flow * 6, 0, flow * 2.5)
        # A turning body throws its coat outwards.
        self.swirl = pose.get("swirl", 0.0)

    @staticmethod
    def _turned(up, ahead, yaw):
        near = vec(0, -1, 0)
        return ahead * math.cos(yaw) + near * math.sin(yaw), near * math.cos(yaw) - ahead * math.sin(yaw), up

    def _foot(self, ankle, knee, yaw, tip=None):
        """Feet lie flat on the floor and point with the shin in the air. `tip` sets the
        angle by hand: degrees the toes point down from level."""
        size = self.look.feet * self.look.height
        flat_f = vec(math.cos(yaw), -math.sin(yaw), 0)
        if tip is not None:
            a = math.radians(tip)
            f = unit(flat_f * math.cos(a) + vec(0, 0, -math.sin(a)))
        elif ankle[2] < 6.5:
            tip = smooth(3.2, 6.5, ankle[2]) * 0.35
            f = unit(flat_f + vec(0, 0, -tip))
        else:
            shin = unit(ankle - knee)
            front = unit(vec(-shin[2], 0, shin[0]))
            if front[0] < 0 and shin[2] < 0:
                front = -front
            elif shin[2] >= 0:
                front = unit(vec(-shin[2], 0, shin[0])) if shin[0] > 0 else front
            f = unit(front * 0.85 + shin * 0.5 + vec(0, -math.sin(yaw) * 0.5, 0))
        r = unit(np.cross(f, vec(0, 0, 1))) if abs(f[2]) < 0.95 else vec(0, -1, 0)
        if r[1] > 0:
            r = -r
        u = np.cross(r, f)
        if np.dot(u, knee - ankle) < 0:
            u, r = -u, -r
        return Frame(ankle, f, r, u, size)

    # The trunk as a surface: heights in units above the hips, angle from the front
    # towards the near side.
    TABLE = [  # up, half width, front, back
        (-5.0, 4.6, 3.6, 4.0), (-2.5, 6.4, 4.8, 5.4), (0.0, 7.0, 5.2, 5.9), (3.0, 6.8, 5.1, 5.4),
        (6.0, 6.3, 5.0, 4.9), (9.5, 6.6, 5.5, 5.0), (13.0, 7.4, 6.2, 5.5), (16.5, 8.1, 6.3, 6.0),
        (19.5, 8.0, 5.4, 6.0), (21.6, 6.6, 4.4, 5.2), (23.2, 4.6, 3.6, 4.1), (24.6, 3.5, 3.1, 3.3)]
    SLIM = [
        (-5.0, 4.6, 3.6, 4.2), (-2.5, 6.5, 4.8, 5.8), (0.0, 7.2, 5.0, 6.2), (3.0, 6.5, 4.8, 5.2),
        (6.5, 5.3, 4.4, 4.2), (9.5, 5.6, 4.9, 4.3), (13.0, 6.6, 6.2, 4.8), (16.0, 7.2, 6.4, 5.4),
        (19.5, 7.0, 4.8, 5.4), (21.6, 5.6, 3.8, 4.6), (23.2, 3.9, 3.1, 3.6), (24.6, 3.0, 2.7, 2.9)]

    def _girth(self, up):
        rows = self.SLIM if self.look.slim else self.TABLE
        us = [r[0] for r in rows]
        w, f, b = (float(np.interp(up, us, [r[i] for r in rows])) for i in (1, 2, 3))
        high = smooth(9, 17, up)
        side = mix(self.b, 0.35 * self.b + 0.65 * self.look.shoulders * self.wide, high)
        deep = mix(self.b, 0.75 * self.b + 0.25, high)
        f *= deep
        if self.look.belly:
            f += self.look.belly * 4.6 * math.exp(-((up - 8.5) / 6.0) ** 2)
            w += self.look.belly * 1.2 * math.exp(-((up - 8.0) / 7.0) ** 2)
        return w * side, f, b * deep

    def trunk(self, up, angle=0.0, out=0.0, degrees=True):
        """A point on the body's surface, `out` units outside it."""
        a = math.radians(angle) if degrees else angle
        w, f, b = self._girth(up)
        t = float(smooth(0, 16, up))
        yaw = mix(self.hip_yaw, self.chest_yaw, t)
        ff, rr, uu = self._turned(self.up, vec(math.cos(self.lean), 0, -math.sin(self.lean)), yaw)
        c, s = math.cos(a), math.sin(a)
        # A little squarer than an ellipse.
        e = 0.86
        cc, ss = math.copysign(abs(c) ** e, c), math.copysign(abs(s) ** e, s)
        depth = (f if c >= 0 else b) + out
        spine = self.hip + uu * (up * self.tall) - ff * (0.9 * math.sin(math.pi * min(1, max(0, up / 24))))
        return spine + ff * (cc * depth) + rr * (ss * (w + out))

    def trunk_frame(self, up, angle=0.0, out=0.0):
        p = self.trunk(up, angle, out)
        a, b = self.trunk(up, angle + 4, out), self.trunk(up + 0.8, angle, out)
        r = unit(a - p)
        u = unit(b - p)
        f = unit(np.cross(u, r))
        c = self.trunk(up, angle, out + 1)
        if np.dot(f, c - p) < 0:
            f = -f
        u = unit(u - f * np.dot(u, f))
        return Frame(p, f, r, u)


def arc(start, stop, count):
    return np.linspace(start, stop, count)


class Figure:
    """One fighter being put together."""

    def __init__(self, look, pose, detail=1.0):
        self.look, self.pose, self.rig = look, pose, Rig(look, pose)
        self.m = Model()
        self.detail = detail
        l = look
        self.skin = fixed(l.skin, rough=0.55, spec=0.3)
        self.top = cloth(l.top)
        self.sleeve = cloth(l.sleeve_color) if l.sleeve_color is not None else self.top
        self.pants = cloth(l.leg_color)
        self.shoe = leather(l.shoes)
        self.sole = fixed(l.sole)
        self.glove = leather(l.gloves) if l.gloves is not None else None
        self.hand = self.glove or self.skin
        self.hair = fixed(l.hair_color, rough=0.45, spec=0.5)
        self.white = fixed(WHITE, rough=0.35, glow=0.16)
        self.dark = fixed(DARK, rough=0.6)
        self.trail = self.rig.trail

    def clay(self, cell=0.5):
        return Clay(cell / self.detail)

    # MARK: Body

    def shell(self, low, high, mat, out=0.0, start=0.0, stop=360.0, rows=14, cols=36, thickness=None, inner=None, wave=None):
        """Cloth that follows the trunk between two heights. Closed unless given a gap."""
        r = self.rig
        closed = stop - start >= 359.9
        ups = np.linspace(low, high, rows)
        angles = np.linspace(start, stop, cols, endpoint=not closed)
        o = (lambda t, a: out) if np.isscalar(out) else out
        grid = [[r.trunk(u, a, o((u - low) / (high - low), a) + (wave(u, a) if wave else 0)) for a in angles] for u in ups]
        if closed:
            self.m.loft(grid, mat, caps=(True, True))
        else:
            g = np.array(grid)
            mid = g.mean((0, 1))
            self.m.sheet(g, thickness or 0.7, mat, inner, out=g - mid - (self.rig.hip * 0))

    def torso(self, hem=4.0):
        """Trousers up to the waist, the top above."""
        folds = lambda u, a: 0.16 * math.sin(u * 2.6 + math.sin(math.radians(a) * 2) * 1.5) * float(1 - smooth(9, 15, u))
        self.shell(-5.0, 6.0, self.pants, rows=9)
        self.shell(hem, 24.6, self.top, out=0.35, rows=22, wave=folds)

    def neck(self):
        r = self.rig
        c = self.clay(0.45)
        c.cone(r.neck - r.up * 2.5, r.head.at(-1.4, 0, -4.0), 3.2 * r.b ** 0.7 * (0.86 if self.look.slim else 1.05) * r.hs, 3.1 * r.hs * (0.86 if self.look.slim else 1.05), self.skin)
        self.m.clay(c)

    def limb(self, a, b, c, radii, mat, cell=0.5, bulge=None, extra=None):
        """Upper part, joint and lower part. `radii` is (top, above joint, below joint, end)."""
        k = self.clay(cell)
        r0, r1, r2, r3 = radii
        k.cone(a, b, r0, r1, mat)
        k.cone(b, c, r2, r3, mat, k=1.6)
        if bulge:
            for at, r in bulge:
                k.ball(at, r, mat, k=2.2)
        if extra:
            extra(k)
        self.m.clay(k)

    def arm(self, near):
        r, l = self.rig, self.look
        s, e, h = (r.shoulderB, r.elbowB, r.handB) if near else (r.shoulderF, r.elbowF, r.handF)
        b = r.b ** 0.8 * (0.86 if l.slim else 1.0) * l.height ** 0.5
        along = unit(h - e)
        wrist = h - along * 0.6
        side = r.chest.r if near else -r.chest.r
        deltoid = s + side * 0.7 - r.up * 0.6
        biceps = mix(s, e, 0.52) + unit(np.cross(unit(e - s), np.cross(unit(e - s), h - e) + 1e-6)) * -0.0
        calf = mix(e, h, 0.26)
        kind = l.sleeves
        if kind == "long":
            def folds(k):
                out = unit(np.cross(np.cross(unit(e - s), along) + vec(0, 1e-3, 0), unit(e - s)))
                for t, big in ((0.80, 3.35), (0.93, 3.3)):
                    k.ring(mix(s, e, t), big * b - 0.45, 0.62, self.sleeve, axis=e - s, k=0.7)
                for t, big in ((0.14, 3.35), (0.72, 2.75)):
                    k.ring(mix(e, h, t), big * b - 0.45, 0.6, self.sleeve, axis=h - e, k=0.7)
            self.limb(s, e, mix(e, wrist, 0.92), (4.0 * b, 3.35 * b, 3.35 * b, 2.7 * b), self.sleeve,
                      bulge=[(deltoid, 4.5 * b)], extra=folds)
            cuff = self.clay(0.45)
            cuff.drum(mix(e, wrist, 0.80), mix(e, wrist, 0.96), 3.1 * b, 3.2 * b, self.sleeve, round=0.5)
            self.m.clay(cuff)
        elif kind == "rolled":
            self.limb(s, e, wrist, (3.5 * b, 2.9 * b, 3.0 * b, 2.0 * b), self.skin, bulge=[(calf, 3.3 * b)])
            k = self.clay(0.5)
            k.ball(deltoid, 4.6 * b, self.sleeve)
            k.cone(s, mix(s, e, 0.92), 4.1 * b, 3.7 * b, self.sleeve, k=1.5)
            self.m.clay(k)
            roll = self.clay(0.45)
            for t in (0.90, 0.99):
                roll.ring(mix(s, e, t), 3.1 * b, 0.95, self.sleeve, axis=e - s, k=0.4)
            self.m.clay(roll)
        else:
            self.limb(s, e, wrist, (3.6 * b, 2.9 * b, 3.0 * b, 2.0 * b), self.skin,
                      bulge=[(deltoid, 4.2 * b), (biceps, 3.7 * b), (calf, 3.3 * b)])
            if kind == "short":
                k = self.clay(0.5)
                k.ball(deltoid, 4.7 * b, self.sleeve)
                k.drum(mix(s, e, 0.1), mix(s, e, 0.62), 4.4 * b, 4.6 * b, self.sleeve, round=0.6, k=1.5)
                self.m.clay(k)
        self.fist(near, open=self.pose["openB"] if near else self.pose["openF"])
        if self.glove:
            k = self.clay(0.42)
            size = l.hands * l.height * r.swell.get("handB" if near else "handF", 1.0) ** 0.6
            k.drum(mix(e, h, 0.70), h - along * 0.4, 3.5 * size, 2.5 * size, self.glove, round=0.5)
            self.m.clay(k)

    def hand_frame(self, near):
        """At the wrist: forward along the forearm, up is the back of the hand."""
        r = self.rig
        e, h = (r.elbowB, r.handB) if near else (r.elbowF, r.handF)
        f = unit(h - e)
        out = vec(0, -1, 0) if near else vec(0, 1, 0)
        back = out * 0.8 + vec(-f[2], 0, f[0]) * 0.75
        u = unit(back - f * np.dot(back, f))
        return Frame(h, f, np.cross(u, f), u, self.look.hands * self.look.height * r.swell.get("handB" if near else "handF", 1.0))

    def fist(self, near, open=False, mat=None):
        fr = self.hand_frame(near)
        thumb = 1 if fr.r[2] > 0 else -1
        mat = mat or self.hand
        c = self.clay(0.36)
        if open:
            c.box(fr.at(2.4, 0, 0), np.array([2.5, 2.5, 1.15]) * fr.s, mat, fr, round=1.1 * fr.s)
            for i, y in enumerate((-1.95, -0.65, 0.65, 1.95)):
                long = (3.3, 4.2, 4.0, 3.0)[i]
                c.cone(fr.at(4.2, y, 0), fr.at(4.2 + long * 0.6, y * 1.18, -0.3), 0.95 * fr.s, 0.85 * fr.s, mat, k=0.35)
                c.cone(fr.at(4.2 + long * 0.6, y * 1.18, -0.3), fr.at(4.2 + long, y * 1.26, -1.2), 0.85 * fr.s, 0.7 * fr.s, mat, k=0.3)
            c.cone(fr.at(0.8, 2.0 * thumb, -0.4), fr.at(3.8, 4.6 * thumb, -1.0), 1.15 * fr.s, 0.85 * fr.s, mat, k=0.7)
        else:
            c.box(fr.at(1.9, 0, 0), np.array([2.2, 2.55, 1.9]) * fr.s, mat, fr, round=1.4 * fr.s)
            for i, y in enumerate((-1.95, -0.66, 0.66, 1.95)):
                big = (0.98, 1.08, 1.08, 1.0)[i]
                c.cone(fr.at(3.3, y, 1.1), fr.at(4.0, y, -0.7), big * fr.s, 0.98 * fr.s, mat, k=0.3)
                c.cone(fr.at(4.0, y, -0.7), fr.at(2.0, y, -2.1), 0.95 * fr.s, 0.85 * fr.s, mat, k=0.3)
            c.cone(fr.at(0.6, 2.5 * thumb, -0.4), fr.at(2.8, 2.5 * thumb, -1.9), 1.2 * fr.s, 1.05 * fr.s, mat, k=0.5)
            c.cone(fr.at(2.8, 2.5 * thumb, -1.9), fr.at(4.3, 0.6 * thumb, -2.3), 1.0 * fr.s, 0.85 * fr.s, mat, k=0.3)
        self.m.clay(c)

    def hips(self):
        r = self.rig
        b = r.b
        c = self.clay(0.55)
        c.ball(r.pelvis.at(-0.4, 0, 0.2), (5.5 * b, 6.9 * b, 5.2 * r.tall), self.pants)
        for hip, knee in ((r.hipF, r.kneeF), (r.hipB, r.kneeB)):
            c.cone(hip, mix(hip, knee, 0.3), 5.2 * b, 4.8 * b, self.pants, k=2.0)
        self.m.clay(c)

    def leg(self, near):
        r, l = self.rig, self.look
        h, k_, a = (r.hipB, r.kneeB, r.ankleB) if near else (r.hipF, r.kneeF, r.ankleF)
        b = r.b * (0.95 if l.slim else 1.0)
        shin = unit(a - k_)
        back = unit(np.cross(np.cross(shin, h - k_), shin)) if np.linalg.norm(np.cross(shin, h - k_)) > 1e-3 else vec(-1, 0, 0)
        calf = mix(k_, a, 0.3) + back * 0.9 * b
        if l.legs == "shorts":
            self.limb(h, k_, a, (4.6 * b, 3.4 * b, 3.3 * b, 2.2 * b), self.skin, bulge=[(calf, 3.4 * b)])
            c = self.clay(0.5)
            c.drum(mix(h, k_, 0.02), mix(h, k_, 0.80), 5.6 * b, 5.2 * b, self.pants, round=0.6)
            self.m.clay(c)
        elif l.legs == "baggy":
            def folds(k):
                for t, big in ((0.62, 5.2), (0.80, 5.3), (0.93, 5.0)):
                    k.ring(mix(k_, a, t), big * b - 0.8, 0.9, self.pants, axis=a - k_, k=0.9)
                k.ring(mix(h, k_, 0.86), 5.0 * b - 0.6, 0.8, self.pants, axis=k_ - h, k=0.8)
            self.limb(h, k_, mix(k_, a, 0.9), (5.9 * b, 5.2 * b, 5.0 * b, 4.6 * b), self.pants, bulge=[(calf, 4.7 * b)], extra=folds)
        else:
            def folds(k):
                k.ring(mix(h, k_, 0.86), 4.15 * b - 0.5, 0.65, self.pants, axis=k_ - h, k=0.7)
                if not l.boots:
                    for t, big in ((0.70, 3.35), (0.84, 3.25)):
                        k.ring(mix(k_, a, t), big * b - 0.5, 0.7, self.pants, axis=a - k_, k=0.7)
            end = 0.52 if l.boots else 0.93
            self.limb(h, k_, mix(k_, a, end), (5.1 * b, 4.0 * b, 3.9 * b, 3.5 * b if l.boots else 3.0 * b), self.pants,
                      bulge=[] if l.boots else [(calf, 3.9 * b)], extra=folds)
        self.footwear(near, k_, a, b)

    def footwear(self, near, knee, ankle, b):
        fr = self.rig.footB if near else self.rig.footF
        s = fr.s
        c = self.clay(0.42)
        c.cone(fr.at(-1.2, 0, 0.2), fr.at(4.4, 0, -1.0), 2.75 * s, 2.15 * s, self.shoe, k=0, flat=(1, 1))
        c.ball(fr.at(5.4, 0, -1.2), np.array([3.3, 2.65, 1.95]) * s, self.shoe, k=1.2, frame=fr)
        c.ball(fr.at(-1.8, 0, -0.9), np.array([2.4, 2.3, 2.3]) * s, self.shoe, k=1.0, frame=fr)
        c.box(fr.at(2.0, 0, -8.6), np.array([12, 8, 6.0]) * s, None, fr, round=0.2, op=CUT)
        self.m.clay(c)
        under = self.clay(0.42)
        under.box(fr.at(2.3, 0, -2.75), np.array([6.2, 2.65, 0.8]) * s, self.sole, fr, round=0.7 * s)
        under.ball(fr.at(6.6, 0, -2.75), np.array([2.4, 2.6, 0.8]) * s, self.sole, k=0.5, frame=fr)
        self.m.clay(under)
        if self.look.boots:
            top = mix(ankle, knee, 0.52)
            shaft = self.clay(0.45)
            shaft.cone(fr.at(-0.9, 0, 0.6), top, 3.0 * s, 3.75 * b, self.shoe)
            shaft.cone(fr.at(-0.9, 0, 0.4), fr.at(1.8, 0, 0.2), 2.9 * s, 2.4 * s, self.shoe, k=1.2)
            shaft.drum(top, top + unit(knee - ankle) * 4, 9, 9, None, round=0.1, op=CUT)
            self.m.clay(shaft)
            cuff = self.clay(0.42)
            axis = unit(knee - ankle)
            cuff.drum(top - axis * 2.6, top + axis * 0.4, 4.15 * b, 4.5 * b, self.boot_cuff(), round=0.55)
            self.m.clay(cuff)
        else:
            # Collar, tongue and laces.
            c = self.clay(0.4)
            c.ring(fr.at(-0.9, 0, 1.7), 2.35 * s, 0.75 * s, self.shoe, axis=fr.u, flat=(1.12, 1, 1), side=fr.f)
            self.m.clay(c)
            lace = fixed(0xF4F1FF if hsv(self.look.shoes)[2] < 0.75 else 0x8A86A4)
            for x, z in ((1.7, 1.55), (2.9, 1.0), (4.0, 0.6)):
                self.m.tube([fr.at(x, -1.5, z - 0.35), fr.at(x + 0.1, 0, z + 0.25), fr.at(x, 1.5, z - 0.35)], 0.33 * s, lace, sides=8)

    def boot_cuff(self):
        return leather(darker(self.look.shoes, 1.35))

    # MARK: Head

    def skull(self):
        """Skull, jaw, nose, brow and ears in one soft piece."""
        h, l = self.rig.head, self.look
        s = h.s
        c = self.clay(0.36)
        q = lambda *r: np.array(r) * s
        c.ball(h.at(-0.9, 0, 1.7), q(7.3, 6.7, 7.2), self.skin, frame=h)
        c.ball(h.at(1.1, 0, -2.2), q(5.4, 5.3, 5.7), self.skin, k=3 * s, frame=h)
        jaw = 0.9 if l.slim else 1.12
        c.ball(h.at(3.3, 0, -6.0), q(2.6, 2.6 * jaw, 2.1), self.skin, k=2.8 * s, frame=h)
        if not l.slim:
            for y in (-1, 1):
                c.ball(h.at(0.6, 4.3 * y, -4.6), q(2.4, 1.3, 1.9), self.skin, k=2.2 * s, frame=h)
        for y in (-1, 1):
            c.ball(h.at(3.7, 3.2 * y, -2.7), q(2.0, 1.9, 1.7), self.skin, k=2.0 * s, frame=h)
        c.cone(h.at(5.1, -2.6, 2.5), h.at(5.1, 2.6, 2.5), 1.25 * s, 1.25 * s, self.skin, k=1.8 * s)
        for y in (-1, 1):
            c.ball(h.at(7.0, 2.75 * y, 0.1), q(1.5, 1.9, 1.9), None, k=1.0 * s, op=CUT, frame=h)
        big = 0.82 if l.slim else 1.12
        c.cone(h.at(5.9, 0, 0.9), h.at(7.2, 0, -1.5), 0.62 * s * big, 0.95 * s * big, self.skin, k=0.9 * s)
        c.ball(h.at(7.35, 0, -1.65), q(1.05, 1.15, 0.95) * big, self.skin, k=0.5 * s, frame=h)
        for y in (-1, 1):
            c.ball(h.at(6.5, 0.95 * y * big, -1.9), q(0.8, 0.7, 0.62) * big, self.skin, k=0.4 * s, frame=h)
            c.ball(h.at(-1.1, 6.7 * y, -0.7), q(1.65, 0.85, 2.35), self.skin, k=0.5 * s, frame=h)
            c.ball(h.at(-0.8, 7.5 * y, -0.5), q(0.85, 0.5, 1.4), None, k=0.3 * s, op=CUT, frame=h)
        self.m.clay(c)

    def face(self):
        h, l = self.rig.head, self.look
        s = h.s
        mood = self.pose["face"]
        size = l.eye_size * (1.24 if l.slim else 1.08)
        q = lambda *r: np.array(r) * s
        eye = fixed(l.eyes, rough=0.2, spec=0.8)
        pupil = fixed(0x120C18, rough=0.15, spec=0.9)
        shine = glowing(0xFFFFFF, 1.4)
        lash = fixed(DARK if l.slim else darker(l.skin, 0.32))
        brow = fixed(darker(l.hair_color, 0.62) if hsv(l.hair_color)[2] > 0.35 else l.hair_color, rough=0.7)
        for y in (-1, 1):
            at = lambda f, r, u: h.at(f, (2.75 + r) * y, u)
            if mood in ("neutral", "fierce"):
                self.m.ball(at(5.25, 0, 0.2), q(1.45, 1.85 * size, 2.05 * size), self.white, h)
                gaze = -0.42 * y      # towards the opponent
                iris = lambda f, u, r=0.0: h.at(f, 2.75 * y + gaze + r, u)
                self.m.ball(iris(6.12, 0.05), q(0.75, 1.12 * size, 1.42 * size), eye, h)
                self.m.ball(iris(6.45, 0.02), q(0.55, 0.66 * size, 0.92 * size), pupil, h)
                self.m.ball(iris(6.95, 0.72, 0.36), q(0.22, 0.38, 0.42), shine, h, sides=10)
                drop = 0.75 if mood == "fierce" else 0.0
                k = self.clay(0.3)
                lid = lambda grow: q(1.45 + grow, 1.85 * size + grow, 2.05 * size + grow)
                k.ball(at(5.25, 0, 0.2), lid(0.24), self.skin, frame=h)
                slope = (0.55 if mood == "fierce" else 0.06) * y
                cut = Frame(at(5.25, 0, 0.2 + 1.35 * size - drop), h.f, unit(h.r + h.u * slope), unit(h.u - h.r * slope), s)
                k.box(cut.at(0, 0, 6), q(9, 9, 6), None, cut, round=0.05, op=KEEP)
                self.m.clay(k)
                a, b = 1.3 * size + 0.2 - drop, 1.05 * size + 0.2 - drop
                inner, outer = (-0.95, 0.35) if mood == "fierce" else (-0.1, -0.15)
                self.m.tube([at(6.25, -1.75 * size, a - 0.35 + inner), at(6.95, 0, a + 0.28), at(5.7, 1.95 * size, b - 0.1 + outer)],
                            [0.22 * s, 0.36 * s, 0.3 * s], lash, sides=8)
            else:
                # Shut: a lid and a thick line, bent up when happy.
                k = self.clay(0.3)
                k.ball(at(5.25, 0, 0.1), q(1.55, 1.95 * size, 1.9 * size), self.skin, frame=h)
                self.m.clay(k)
                bow = {"happy": 0.95, "hurt": 0.0, "closed": -0.75}[mood]
                if mood == "hurt":
                    for end in (0.95, -0.95):
                        self.m.tube([at(5.9, 1.6, end), at(6.95, -0.9, 0.05)], [0.34 * s, 0.4 * s], lash, sides=8)
                else:
                    self.m.tube([at(6.2, -1.6, -bow * 0.55), at(7.0, 0, bow * 0.6), at(5.9, 1.7, -bow * 0.55)], [0.26 * s, 0.4 * s, 0.26 * s], lash, sides=8)
            lift = {"neutral": (3.05, 3.7, 3.2), "fierce": (1.75, 3.35, 4.0), "hurt": (4.3, 3.9, 2.7), "happy": (3.9, 4.5, 3.8), "closed": (3.2, 3.5, 2.9)}[mood]
            thick = 0.62 if l.slim else 0.95
            if l.hair_color is not None and l.eye_size > 0:
                self.m.tube([at(6.65, -1.95, lift[0]), at(6.95, 0.2, lift[1]), at(5.3, 2.3, lift[2])],
                            np.array([0.8, 0.95, 0.35]) * thick * s, brow, sides=10, flat=0.7, up=h.f)
        # Mouth: thin shapes laid on the curve of the face.
        lip = fixed(l.lips if l.lips is not None else darker(l.skin, 0.55), rough=0.4)
        inside, teeth, tongue = fixed(0x4A1220), fixed(0xFFFDF4, rough=0.3, glow=0.12), fixed(0xE0586A)
        front = lambda r, u: 1.1 + 5.4 * math.sqrt(max(0.05, 1 - (r / 5.3) ** 2 - ((u + 2.2) / 5.7) ** 2)) + 0.42

        def patch(wide, high, low, mat, lift, count=11):
            rows = []
            for t in np.linspace(0, 1, 5):
                rows.append([h.at(front(r, u) + lift, r, u) for r in np.linspace(-wide, wide, count) for u in [mix(low(r / wide), high(r / wide), t)]])
            g = np.array(rows)
            self.m.sheet(g, 0.22 * s, mat, out=np.tile(h.f, (*g.shape[:2], 1)))

        def line(wide, shape, mat, thick):
            self.m.tube([h.at(front(r, shape(r / wide)) + 0.1, r, shape(r / wide)) for r in np.linspace(-wide, wide, 9)],
                        np.array([0.5, 1, 1, 1, 0.5]) * thick * s, mat, sides=7, samples=2)
        bowl = lambda x: math.sqrt(max(0, 1 - x * x))
        if mood in ("neutral", "closed"):
            sag = 0.25 if mood == "neutral" else -0.35
            if l.lips is not None:
                patch(1.55, lambda x: -4.25 + 0.1 * abs(x) - 0.45 * x * x, lambda x: -5.25 + 0.75 * x * x, lip, 0.02)
                line(1.7, lambda x: -4.72 + sag * x * x, fixed(darker(l.lips, 0.55)), 0.17)
            else:
                line(2.1, lambda x: -4.75 + sag * x * x, lip, 0.3)
        elif mood == "fierce":
            patch(2.55, lambda x: -3.85 - 0.45 * x * x, lambda x: -5.75 + 0.25 * x * x, inside, 0.02)
            patch(2.2, lambda x: -4.1 - 0.42 * x * x, lambda x: -5.45 + 0.2 * x * x, teeth, 0.14)
            line(2.2, lambda x: -4.82 - 0.1 * x * x, inside, 0.13)
            for r in (-1.1, 0, 1.1):
                self.m.tube([h.at(front(r, -4.2) + 0.22, r, -4.2), h.at(front(r, -5.4) + 0.22, r, -5.4)], 0.07 * s, inside, sides=5)
        elif mood == "hurt":
            patch(1.75, lambda x: -4.75 + 1.35 * bowl(x), lambda x: -4.75 - 1.6 * bowl(x), inside, 0.02)
            patch(1.25, lambda x: -3.62 + 0.0 * x, lambda x: -4.05 - 0.1 * x, teeth, 0.14)
            patch(1.1, lambda x: -5.3 + 0.35 * bowl(x), lambda x: -5.95 + 0.2 * x * x, tongue, 0.14)
        else:
            patch(2.75, lambda x: -4.1 + 0.55 * x * x, lambda x: -4.1 + 0.55 * x * x - 2.0 * bowl(x), inside, 0.02)
            patch(2.3, lambda x: -4.15 + 0.42 * x * x, lambda x: -4.85 + 0.72 * x * x, teeth, 0.14)
            patch(1.2, lambda x: -5.2 + 0.3 * bowl(x), lambda x: -5.75 + 0.35 * x * x, tongue, 0.14)

    # MARK: Hair

    def scalp(self, c, mat, grow=0.0, hairline=3.6, sides=-3.0):
        """A cap of hair cut away in front of the face."""
        h = self.rig.head
        s = h.s
        q = lambda *r: np.array(r) * s
        c.ball(h.at(-1.2, 0, 2.2), q(7.7 + grow, 7.25 + grow, 7.35 + grow), mat, frame=h)
        c.ball(h.at(-3.4, 0, -1.2), q(5.3 + grow, 6.1 + grow, 5.6 + grow), mat, k=1.6 * s, frame=h)
        face = h.moved(7.4, 0, hairline - 7.6)
        c.ball(face.o, q(8.2, 8.6, 7.6), None, k=0.7 * s, op=CUT, frame=h)
        c.box(h.at(0, 0, -14 + sides), q(20, 20, 8), None, h, round=0.2, op=CUT)

    def lock(self, c, points, radii, mat=None, k=0.5, flat=(1, 1)):
        """A tapering strand through the given points."""
        mat = mat or self.hair
        p = curve(points, 6) if len(points) > 2 else np.array(points)
        r = spread(radii, len(p)) * self.rig.head.s
        for i in range(len(p) - 1):
            c.cone(p[i], p[i + 1], max(0.12, r[i]), max(0.12, r[i + 1]), mat, k=k if i == 0 else 0.0, flat=flat)

    def hairstyle(self):
        kind = self.look.hair
        if kind is None:
            return
        h, t = self.rig.head, self.trail
        c = self.clay(0.36)
        L = lambda pts, radii, **more: self.lock(c, pts, radii, **more)
        if kind == "crop":
            self.scalp(c, self.hair)
            for y, z in ((-4.4, 4.9), (-2.0, 5.8), (0.6, 6.0), (3.0, 5.5), (5.0, 4.4)):
                L([h.at(1.0, y * 0.9, 8.2 - abs(y) * 0.25), h.at(5.0, y, z + 1.6), h.at(7.0, y * 1.02 + 0.7, z)], [2.2, 1.8, 0.4])
            for y in (-1, 1):
                L([h.at(1.2, 6.2 * y, 2.0), h.at(1.6, 6.3 * y, -2.6)], [1.5, 0.5])
        elif kind == "under":
            # What shows below a hat: sides and back only.
            self.scalp(c, self.hair)
            c.box(h.at(0, 0, 14.2), np.array([20, 20, 9]) * h.s, None, h, round=0.2, op=CUT)
            for y in (-1, 1):
                L([h.at(1.4, 6.3 * y, 3.4), h.at(1.8, 6.4 * y, -2.8)], [1.5, 0.5])
        elif kind == "bob":
            self.scalp(c, self.hair, grow=0.5, sides=-1.0)
            for y in (-1, 1):
                L([h.at(-0.5, 5.6 * y, 6.0), h.at(1.6, 7.6 * y, 0.5), h.at(2.4, 6.6 * y, -5.0), h.at(4.6, 5.4 * y, -7.2)], [2.6, 2.9, 2.4, 0.4])
                L([h.at(-3.0, 5.4 * y, 5.0), h.at(-3.2, 7.4 * y, -1.0), h.at(-2.6, 6.8 * y, -6.0), h.at(-1.0, 6.2 * y, -8.6)], [3.0, 3.4, 2.8, 0.5])
            L([h.at(-6.0, 0, 4.0), h.at(-8.0, 0, -1.0), h.at(-7.2, 0, -6.0) + t * 0.15, h.at(-8.6, 0, -9.2) + t * 0.5], [4.2, 4.6, 3.6, 0.5])
            for y in (-3.2, 3.2):
                L([h.at(-5.2, y, 3.0), h.at(-6.8, y * 1.3, -3.0), h.at(-7.2, y * 1.4, -9.0) + t * 0.4], [3.6, 3.6, 0.5])
            for y0, y1, z in ((-1.0, -4.9, 3.4), (-0.2, -2.3, 3.6), (0.5, 0.5, 3.9), (1.0, 3.1, 3.5), (1.6, 5.4, 2.6)):
                L([h.at(-0.5, y0, 8.8), h.at(4.6, y1 * 0.8, 7.4), h.at(7.1, y1, z + 1.3), h.at(7.0, y1 * 1.05 - 0.6, z - 0.3)], [2.1, 1.8, 1.05, 0.2])
        elif kind in ("long", "ponytail", "braid", "back"):
            self.scalp(c, self.hair, grow=0.35, sides=-1.5)
            if kind != "back":
                for y0, y1, z in ((-0.6, -4.9, 2.2), (0.0, -2.4, 3.4), (0.8, 2.4, 3.6), (1.2, 4.9, 2.4)):
                    L([h.at(-0.5, y0, 8.8), h.at(4.6, y1 * 0.8, 7.4), h.at(7.1, y1, z + 1.2), h.at(6.2, y1 * 1.2, z - 1.6)], [2.2, 1.9, 1.2, 0.2])
                for y in (-1, 1):
                    L([h.at(1.6, 5.8 * y, 4.6), h.at(3.0, 6.7 * y, -1.0), h.at(2.6, 6.2 * y, -7.2)], [1.6, 1.3, 0.25])
            if kind in ("long", "back"):
                for y, long, back in ((-5.2, 19, 0.6), (-2.6, 23, 0.9), (0, 25, 1.0), (2.6, 23, 0.9), (5.2, 19, 0.6)):
                    L([h.at(-3.4, y, 5.0), h.at(-6.6, y * 1.35, -1.0), h.at(-7.4, y * 1.4, -long * 0.5) + t * 0.55 * back, h.at(-8.0, y * 1.2, -long) + t * 1.5 * back],
                      [3.4, 3.7, 3.2, 0.4])
            elif kind == "ponytail":
                L([h.at(-6.4, 0, 5.0), h.at(-11.0, 0, 5.4) + t * 0.3, h.at(-13.0, 0, -2.0) + t, h.at(-13.0, 0, -12.0) + t * 1.8], [2.2, 3.4, 3.2, 0.4])
            else:
                spine = curve([h.at(-6.6, 0, 1.0), h.at(-8.6, 0.8, -5.0) + t * 0.3, h.at(-8.4, 1.6, -12.0) + t * 0.9, h.at(-9.0, 1.2, -19.0) + t * 1.8], 4)
                n = 9
                at = spread(spine, n)
                for i in range(n):
                    big = mix(2.9, 1.5, i / (n - 1)) * h.s
                    side = h.r * (0.9 if i % 2 else -0.9) * h.s
                    c.ball(at[i] + side * 0.6, big, self.hair, k=0.25)
                L([at[-1], at[-1] + unit(at[-1] - at[-2]) * 4.4 * h.s], [1.6, 0.3])
                band = self.clay(0.36)
                band.ring(mix(at[-2], at[-1], 0.9), 1.15 * h.s, 0.6 * h.s, cloth(self.look.accent), axis=at[-1] - at[-2])
                self.m.clay(band)
        elif kind == "bun":
            self.scalp(c, self.hair, grow=0.2, hairline=4.0)
            for y1 in (-4.2, -1.6, 1.4, 4.2):
                L([h.at(5.9, y1, 4.7), h.at(3.0, y1 * 0.9, 8.4), h.at(-3.0, y1 * 0.5, 9.8), h.at(-6.0, 0, 8.6)], [0.9, 1.9, 1.9, 1.2], k=0.3)
            for y in (-1, 1):
                L([h.at(3.2, 5.7 * y, 4.0), h.at(3.8, 6.2 * y, -0.6), h.at(3.3, 5.9 * y, -4.2)], [0.9, 0.7, 0.15])
            c.ball(h.at(-6.2, 0, 10.6), np.array([4.3, 4.6, 4.1]) * h.s, self.hair, k=0.3, frame=h.pitched(-0.6))
            for i, big in enumerate((4.0, 3.0, 1.7)):
                c.ring(h.at(-6.4 - i * 0.5, 0, 10.8 + i * 1.5), big * h.s, 1.05 * h.s, self.hair, axis=h.u * 0.85 - h.f * 0.5, k=0.25)
        elif kind == "mohawk":
            stubble = self.clay(0.36)
            self.scalp(stubble, fixed(darker(self.look.hair_color, 0.42), rough=0.8), grow=-0.35, sides=-1.5)
            self.m.clay(stubble)
            for i, a in enumerate(np.linspace(-0.55, 2.35, 9)):
                f, u = 7.0 * math.sin(-a + 1.05) - 1.0, 7.0 * math.cos(-a + 1.05) + 2.0
                long = (6.0, 8.6, 10.2, 10.6, 10.2, 9.2, 7.8, 6.4, 5.0)[i]
                d = unit(vec(math.sin(-a + 1.05), 0, math.cos(-a + 1.05)) + vec(-0.35, 0, 0.1))
                base = h.at(f, 0, u)
                tip = base + (h.f * d[0] + h.u * d[2]) * long * h.s + t * 0.12 * i / 4
                L([base - (h.f * d[0] + h.u * d[2]) * 1.5 * h.s, mix(base, tip, 0.5), tip], [2.3, 2.2, 0.3], flat=(1, 0.8))
        elif kind == "curls":
            c = self.clay(0.4)
            self.scalp(c, self.hair, grow=0.2, sides=-1.0)
            golden = math.pi * (3 - math.sqrt(5))
            for i in range(58):
                z = 1 - 2 * (i + 0.5) / 58
                rad = math.sqrt(1 - z * z)
                f, r = rad * math.cos(i * golden), rad * math.sin(i * golden)
                if (f > 0.35 and z < 0.52) or z < -0.75:
                    continue
                if z < -0.2 and f > -0.15:
                    continue
                size = 2.25 + 0.55 * math.sin(i * 2.4)
                c.ball(h.at(-1.4 + 8.0 * f, 7.7 * r, 1.8 + 8.1 * z) + t * (0.12 if f < -0.4 else 0), size * h.s, self.hair, k=0.35)
        elif kind == "spikes":
            self.scalp(c, self.hair, grow=0.2)
            for f, r, u, tf, tr, tu in (
                    (-5.5, 0, 5.0, -13.0, 0, 7.0), (-4.0, 0, 8.0, -9.0, 0.5, 13.5), (-0.5, -1.0, 9.0, -2.0, -2.0, 16.2),
                    (2.8, 1.0, 8.6, 4.4, 2.2, 15.0), (5.0, -1.6, 6.8, 10.2, -2.6, 10.0), (4.6, 2.6, 6.2, 9.4, 5.2, 8.0),
                    (-1.6, 5.0, 6.8, -2.4, 10.8, 11.2), (-1.6, -5.0, 6.8, -2.4, -10.8, 11.2), (-5.4, 4.0, 2.4, -11.0, 7.6, 2.0),
                    (-5.4, -4.0, 2.4, -11.0, -7.6, 2.0), (-6.4, 0, -1.0, -12.6, 0, -2.4), (2.6, 5.2, 4.8, 5.4, 9.2, 5.6)):
                L([h.at(f, r, u), h.at((f + tf) / 2, (r + tr) / 2, (u + tu) / 2 + 0.6), h.at(tf, tr, tu) + t * 0.18], [3.0, 2.0, 0.25])
        if self.look.hat is not None:
            c.box(h.at(0, 0, self.look.hat + 9), np.array([30, 30, 9]) * h.s, None, h, round=0.2, op=CUT)
        self.m.clay(c)

    # MARK: Clothes that several share

    def belt(self, color, buckle=None, at=4.6, tall=1.7, out=0.95):
        mat = leather(color)
        self.shell(at - tall / 2, at + tall / 2, mat, out=out, rows=4, cols=40)
        if buckle is not None:
            fr = self.rig.trunk_frame(at, 0, out + 0.35)
            c = self.clay(0.3)
            c.box(fr.o, (0.55, 1.75, 1.45), metal(buckle), fr, round=0.4)
            c.box(fr.at(0.6, 0, 0), (0.8, 1.0, 0.7), None, fr, round=0.2, op=CUT)
            self.m.clay(c)

    def stripe(self, color, low, high, out=0.62):
        self.shell(low, high, cloth(color), out=out, rows=4, cols=44)

    def collar(self, color, wide=1.0, tall=2.6, gap=26):
        """A turned-down collar round the neck."""
        r = self.rig
        mat = cloth(color)
        rows = []
        for t in np.linspace(0, 1, 5):
            up = 22.6 + 1.8 * math.sin(t * math.pi * 0.9) * (tall / 2.6) - t * 1.6
            rows.append([r.trunk(up, a, 0.35 + 3.4 * wide * t * (1.0 - 0.25 * abs(math.cos(math.radians(a))))) for a in np.linspace(gap, 360 - gap, 30)])
        g = np.array(rows)
        self.m.sheet(g, 0.7, mat, out=g - r.neck)

    def standing_collar(self, color, tall=3.2, out=0.9, gap=24):
        r = self.rig
        rows = [[r.trunk(21.6 + t * 1.4, a, out + 0.9 * t) + r.up * (t * tall * 0.7) for a in np.linspace(gap, 360 - gap, 30)] for t in np.linspace(0, 1, 4)]
        g = np.array(rows)
        self.m.sheet(g, 0.7, cloth(color), out=g - r.neck)

    def lapels(self, color, low=9.0, wide=36, inner=None):
        """Folded edges of an open coat, and optionally what is worn under it."""
        r = self.rig
        if inner is not None:
            self.shell(low - 1, 23.6, cloth(inner, alt=inner), out=0.62, start=-30, stop=30, rows=8, cols=12)
        for side in (-1, 1):
            rows = []
            for t in np.linspace(0, 1, 9):
                up = mix(low, 23.2, t)
                a0 = mix(2, 20, t)
                a1 = a0 + wide * math.sin(math.pi * min(1, t * 0.86 + 0.02)) * 0.9 + 3
                rows.append([r.trunk(up, side * a, 1.25 + 0.3 * s) for s, a in zip(np.linspace(0, 1, 5), np.linspace(a0, a1, 5))])
            g = np.array(rows)
            self.m.sheet(g, 0.5, cloth(color), out=g - r.trunk(16, 180))

    def buttons(self, color, ups, angle=0.0, out=0.9, size=0.75, both=False):
        mat = metal(color, rough=0.35)
        for up in ups:
            for a in ((-angle, angle) if both else (angle,)):
                fr = self.rig.trunk_frame(up, a, out)
                self.m.ball(fr.o, (0.45, size, size), mat, fr, sides=10)

    def skirt(self, color, length, front_gap=0.0, flare=1.0, folds=0.5, lining=None, start=5.6, thick=0.7, trim=None, swing=1.0,
              between=None, out=0.9):
        """Cloth hanging from the waist: coat tails, skirts and robes. It lies over the legs."""
        r = self.rig
        mat = cloth(color)
        inner = cloth(lining if lining is not None else darker(color, 0.62))
        cols = 52
        rows = 14
        half = front_gap / 2
        angles = np.radians(np.linspace(*(between or (half, 360 - half)), cols))
        limbs = [(r.hipF, r.kneeF, r.ankleF), (r.hipB, r.kneeB, r.ankleB)]
        top_z = r.trunk(start, 0)[2]
        low_z = max(2.6, r.hip[2] - length * r.tall)
        yaw = r.hip_yaw
        ff, rr = vec(math.cos(yaw), -math.sin(yaw)), vec(-math.sin(yaw), -math.cos(yaw))
        dirs = np.outer(np.cos(angles), ff) + np.outer(np.sin(angles), rr)
        ts = np.linspace(0, 1, rows)
        zs = mix(top_z, low_z, ts)
        waist = r.trunk(start, 0) * 0.5 + r.trunk(start, 180) * 0.5
        centers = np.stack([mix(waist[0], r.hip[0] - 0.5, np.minimum(1, ts * 1.6)), np.zeros(rows)], 1)
        need = np.zeros((rows, cols))
        for i, (t, z) in enumerate(zip(ts, zs)):
            circles = []
            dz = (z - r.hip[2]) / (5.6 * r.tall)
            if abs(dz) < 1:
                circles.append((r.hip[:2], 6.9 * r.b * math.sqrt(1 - dz * dz)))
            for hip, knee, ankle in limbs:
                # A leg swung high comes out through the opening; a bent knee lifts the cloth.
                ahead = 14 * r.b if knee[2] > r.hip[2] - 9 * r.tall else 25 * r.b
                for a, b, ra, rb in ((hip, knee, 5.4 * r.b, 4.7 * r.b), (knee, ankle, 4.7 * r.b, 3.7 * r.b)):
                    tilt = abs(b[2] - a[2]) / max(1e-6, np.linalg.norm(b - a))
                    reach = max(ra, rb) * math.sqrt(max(0, 1 - tilt * tilt))
                    lo, hi = min(a[2], b[2]), max(a[2], b[2])
                    if hi - lo < 1e-3 or not lo - reach <= z <= hi + reach:
                        continue
                    for off in (-0.5, 0, 0.5):
                        k = np.clip((z + off * reach - a[2]) / (b[2] - a[2]), 0, 1)
                        p = mix(a, b, k)
                        rad = mix(ra, rb, k)
                        gap = abs(z - p[2]) * tilt
                        rad = math.sqrt(max(0, rad * rad - gap * gap)) / max(0.55, tilt)
                        if rad > 0 and -15 * r.b < p[0] - r.hip[0] < ahead:
                            circles.append((p[:2], min(rad, max(ra, rb) * 1.3)))
            for p, rad in circles:
                need[i] = np.maximum(need[i], (p - centers[i]) @ dirs.T + rad + out)
        flare_ = r.b * (6.6 + (5.4 * flare + 13.0 * r.swirl) * ts ** 0.8)[:, None] * np.where(np.cos(angles) > 0, 0.94, 1.0)[None]
        radius = np.maximum(flare_, need)
        for _ in range(10):
            soft = radius.copy()
            soft[1:-1] = radius[1:-1] * 0.4 + (radius[:-2] + radius[2:]) * 0.3
            soft[:, 1:-1] = soft[:, 1:-1] * 0.5 + (soft[:, :-2] + soft[:, 2:]) * 0.25
            radius = np.maximum(soft, need)
        radius += folds * ts[:, None] * (np.sin(angles * 9 + 0.6) + 0.5 * np.sin(angles * 5 + 2.0))[None] + 0.3
        behind = np.maximum(0, -dirs[:, 0])
        grid = np.zeros((rows, cols, 3))
        for i, (t, z) in enumerate(zip(ts, zs)):
            blown = t ** 1.4 * swing * (0.35 + 1.3 * behind)
            grid[i, :, 0] = centers[i, 0] + dirs[:, 0] * radius[i] + self.trail[0] * blown
            grid[i, :, 1] = dirs[:, 1] * radius[i] * 0.95
            grid[i, :, 2] = z + self.trail[2] * blown * behind
            k = float(smooth(0, 0.22, t))
            if k < 1:
                top = np.array([r.trunk(start - t * 14, math.degrees(a), out) for a in angles])
                grid[i] = mix(top, grid[i], k)
        self._seat(grid, dirs, out)
        if not front_gap:
            for limb in limbs:
                self._drape(grid, limb, top_z - low_z, out)
        g = grid
        middle = np.array([[mix(r.trunk(start, 0)[0] * 0.5 + r.trunk(start, 180)[0] * 0.5, r.hip[0] - 0.5, 1), 0, 0]])
        away = (g - middle) * np.array([1, 1, 0])
        self.m.sheet(g, thick, mat, inner, out=away)
        if trim is not None:
            edge = g[-2:].copy()
            self.m.sheet(np.array([edge[0] * 0.35 + edge[1] * 0.65, edge[1]]), thick + 0.5, cloth(trim), out=away[-2:])

    def _seat(self, grid, dirs, out):
        """Keeps what is underneath from showing through the back when the body leans far forward."""
        r = self.rig
        balls = [(r.pelvis.at(-0.4, side * 1.6 * r.b, 0.2), 5.6 * r.b) for side in (-1, 1)]
        for hip, knee in ((r.hipF, r.kneeF), (r.hipB, r.kneeB)):
            balls += [(mix(hip, knee, t), 5.3 * r.b) for t in (0, 0.15, 0.3)]
        for up in (-4.0, -1.0, 2.0, 5.0):
            back, deep = r.trunk(up, 180), r._girth(up)[2]
            balls.append((back + unit(r.trunk(up, 0) - back) * deep, deep + 0.2))
        rows = int(len(grid) * 0.7)
        weight = np.array([1 - float(smooth(0.05, 0.35, d)) for d in dirs[:, 0]])[None, :, None]
        g = grid[:rows]
        for center, big in balls:
            d = g - center
            far = np.linalg.norm(d, axis=-1, keepdims=True)
            inside = far < big + out + 0.4
            g += np.where(inside, d / np.maximum(far, 1e-6) * (big + out + 0.4) - d, 0) * weight

    def _drape(self, grid, limb, long, out):
        """Lays closed cloth over a raised thigh: along it, over the knee and straight down."""
        r = self.rig
        hip, knee, _ = limb
        lift = float(smooth(-10, -3, (knee[2] - r.hip[2]) / r.tall))
        ahead = np.array([knee[0] - hip[0], knee[1] - hip[1]])
        reach = np.linalg.norm(ahead)
        if lift <= 0 or ahead[0] < 5:
            return
        ahead, rad = ahead / reach, 5.9 * r.b + out
        side = np.array([-ahead[1], ahead[0]])
        rows, cols = grid.shape[:2]
        weight = np.zeros(cols)
        laid = grid.copy()
        for j in range(cols):
            s = grid[0, j]
            off = s[:2] - hip[:2]
            l, f = float(off @ side), float(off @ ahead)
            w = lift * float(1 - smooth(0.95 * rad, 1.6 * rad, abs(l))) * float(smooth(-1.5, 1.5, f))
            if w <= 0:
                continue
            weight[j] = w
            l = max(-rad * 0.96, min(rad * 0.96, l))
            crown = math.sqrt(rad * rad - l * l)
            points = [s]
            for d in np.linspace(max(f + 1.5, reach * 0.3), reach, 5):
                z = mix(hip[2], knee[2], d / reach) + crown + 1.1
                points.append(vec(*(hip[:2] + ahead * d + side * l), z))
            for a in (35, 65, 90):
                a = math.radians(a)
                points.append(vec(*(hip[:2] + ahead * (reach + crown * math.sin(a)) + side * l), knee[2] + crown * math.cos(a)))
            points.append(points[-1] - vec(-0.4, 0, long * 1.5))
            points = np.array(points)
            way = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))])
            at = np.linspace(0, min(way[-1], long * 1.02), rows)
            laid[:, j] = np.stack([np.interp(at, way, points[:, i]) for i in range(3)], 1)
        grid[:] = mix(grid, laid, weight[None, :, None])
        for _ in range(2):
            grid[1:, 1:-1] = grid[1:, 1:-1] * 0.5 + (grid[1:, :-2] + grid[1:, 2:]) * 0.25
        # Nowhere closer to the leg than its own thickness.
        for t in np.linspace(0.1, 1.05, 10):
            big = mix(5.6, 5.3, t) * r.b + out + 0.3
            d = grid - mix(hip, knee, t)
            far = np.linalg.norm(d, axis=-1, keepdims=True)
            grid += np.where(far < big, d / np.maximum(far, 1e-6) * big - d, 0) * (weight > 0.05)[None, :, None]
        np.maximum(grid[..., 2], 1.8, out=grid[..., 2])

    def apron(self, color, length, high=15.0, wide=74, strap=True):
        r = self.rig
        mat = cloth(color)
        bib = [[r.trunk(u, a, 1.15) for a in np.linspace(-34, 34, 9)] for u in np.linspace(high, 4.5, 8)]
        self.m.sheet(bib, 0.55, mat, out=np.array(bib) - r.trunk(9, 180))
        self.skirt(color, length, flare=0.35, folds=0.25, start=5.2, between=(-wide, wide), out=1.3, swing=0.3)
        self.shell(3.9, 5.3, mat, out=1.25, rows=3, cols=40)
        if strap:
            for side in (-1, 1):
                self.m.ribbon([r.trunk(high - 0.4, 28 * side, 1.3), r.trunk(20, 34 * side, 1.4), r.trunk(23.2, 80 * side, 1.3), r.trunk(20, 150 * side, 1.3)],
                              1.7, [r.trunk_frame(u, a * side).f for u, a in ((14, 28), (20, 34), (23, 80), (20, 150))], mat, 0.5)

    def cape(self, color, lining, length, wide=1.0, collar=True):
        r = self.rig
        mat, inner = cloth(color), cloth(lining)
        t = self.trail
        cols, rows = 26, 14
        low = max(3.0, r.hip[2] - length * r.tall)
        grid = []
        for i in range(rows):
            s = i / (rows - 1)
            row = []
            for j in range(cols):
                a = mix(62, 298, j / (cols - 1))
                top = r.trunk(21.5, a, 1.6) + (r.chest.r * (2.6 * r.look.shoulders * math.sin(math.radians(a))))
                rad = math.radians(a)
                d = r.pelvis.f * math.cos(rad) + r.pelvis.r * math.sin(rad)
                fall = 8.0 + (10.0 * wide + 14.0 * r.swirl) * s
                foot = vec(r.hip[0], 0, low) + vec(d[0], d[1], 0) * fall + vec(-3.0, 0, 0)
                foot = foot + vec(t[0] * 2.4, 0, max(t[2], -1) * 3.0) * (0.5 + 0.5 * max(0, -d[0]))
                bulge = r.pelvis.f * -3.0 * math.sin(math.pi * s)
                wave = 1.0 * s * math.sin(j * 1.25 + 0.4)
                p = mix(top, foot, s ** 1.05) + bulge + vec(d[0], d[1], 0) * wave
                p[2] = mix(top[2], foot[2], s)
                row.append(p)
            grid.append(row)
        g = np.array(grid)
        for _ in range(2):
            g[1:-1] = g[1:-1] * 0.5 + (g[:-2] + g[2:]) * 0.25
        middle = np.stack([mix(r.trunk(20, 0, 0), vec(r.hip[0] + 2, 0, low), i / (rows - 1)) for i in range(rows)])[:, None, :]
        self.m.sheet(g, 0.7, mat, inner, out=g - middle)
        if collar:
            rows_ = [[r.trunk(21.4 + 2.2 * q_, a, 1.8 + 1.8 * q_) + r.up * (3.4 * q_) + r.chest.r * (1.8 * (1 - q_) * math.sin(math.radians(a))) for a in np.linspace(48, 312, 30)] for q_ in np.linspace(0, 1, 5)]
            g = np.array(rows_)
            self.m.sheet(g, 0.7, mat, inner, out=g - r.neck)

    def scarf(self, color, tail=1.0):
        r, t = self.rig, self.trail
        mat = cloth(color)
        c = self.clay(0.45)
        n = r.neck + r.up * 0.6
        c.ring(n + r.up * 0.6, 4.6 * r.hs, 2.0 * r.hs, mat, axis=r.up * 1.0 - r.chest.f * 0.25, flat=(1.0, 1.12, 1), side=r.chest.f)
        c.ring(n + r.up * 2.7, 4.2 * r.hs, 1.6 * r.hs, mat, axis=r.up + r.chest.f * 0.1, k=0.4, flat=(1.0, 1.1, 1), side=r.chest.f)
        c.ball(r.chest.at(6.4, 3.4, 8.4 * r.tall), 2.3, mat, k=0.6)
        self.m.clay(c)
        if tail:
            start = r.trunk(22.6, 160, 1.6) + r.up * 1.6
            pts = [start, start + vec(-4.6, -1.0, -1.0) + t * 0.5, start + vec(-8.0, -0.6, -5.4) + t * 1.3, start + vec(-9.4, 0.6, -11.5) + t * 2.3]
            self.m.ribbon(pts, [3.4, 4.4, 4.8, 4.2], [vec(0, -1, 0.35), vec(-0.2, -1, 0.15), vec(0.2, -1, 0.1), vec(-0.2, -1, 0.3)], mat, 0.9)
            pts2 = [start + vec(0, 1.6, -0.6), start + vec(-4.0, 2.4, -3.0) + t * 0.45, start + vec(-6.2, 2.6, -8.6) + t * 1.1]
            self.m.ribbon(pts2, [3.0, 3.8, 3.2], [vec(0.2, -1, 0.2), vec(-0.1, -1, 0.3), vec(0.3, -1, 0.1)], mat, 0.9)

    def satchel(self, color, strap, near=True):
        r = self.rig
        side = 1 if near else -1
        mat, dark = leather(color), leather(strap)
        # Strap from the far shoulder across the chest to the hip.
        ups = [(23.0, -64), (19.0, -38), (13.0, 4), (7.5, 48), (3.4, 82)]
        self.m.ribbon([r.trunk(u, a * side, 1.0) for u, a in ups], 1.9, [r.trunk_frame(u, a * side).f for u, a in ups], dark, 0.5)
        ups = [(23.0, -64), (20.0, -120), (13.0, -170), (7.0, -220), (3.4, -262)]
        self.m.ribbon([r.trunk(u, a * side, 1.0) for u, a in ups], 1.9, [r.trunk_frame(u, a * side).f for u, a in ups], dark, 0.5)
        fr = r.trunk_frame(-0.6, 104 * side, 2.8)
        fr = Frame(fr.o + self.trail * 0.12, fr.f, fr.r, unit(vec(0, 0, 1) + r.up * 0.4))
        fr = Frame(fr.o, unit(np.cross(fr.u, fr.r) * (1 if np.dot(np.cross(fr.u, fr.r), fr.f) > 0 else -1)), fr.r, fr.u)
        c = self.clay(0.42)
        c.box(fr.o, (2.0, 5.0, 4.0), mat, fr, round=1.1)
        self.m.clay(c)
        c = self.clay(0.42)
        c.box(fr.at(0.7, 0, 1.4), (1.9, 5.25, 2.9), leather(darker(color, 1.18)), fr, round=0.9)
        self.m.clay(c)
        self.m.ball(fr.at(2.7, 0, -1.0), (0.4, 0.8, 0.8), metal(0xF2C14E), fr, sides=10)
        return fr

    # MARK: Hats. Heights are in head units; the crown of the head is near 9.

    def head_lathe(self, profile, mat, squash=(1.04, 1.0), forward=-0.9, tip=0.0, caps=(True, True), sides=32):
        fr = self.rig.head.moved(forward, 0, 0).pitched(tip)
        self.m.lathe(fr, profile, mat, squash=squash, sides=sides, caps=caps)

    def peaked_cap(self, crown, band, badge, flat=False):
        h = self.rig.head
        q = lambda *r: np.array(r) * h.s
        c = self.clay(0.4)
        if flat:
            c.ball(h.at(-0.8, 0, 9.9), q(9.6, 9.0, 3.0), cloth(crown), frame=h.pitched(-0.12))
            c.drum(h.at(-0.9, 0, 5.4), h.at(-0.9, 0, 9.0), 7.7 * h.s, 8.3 * h.s, cloth(crown), round=0.3, k=1.0)
        else:
            c.ball(h.at(-1.2, 0, 8.6), q(8.9, 8.4, 4.0), cloth(crown), frame=h.pitched(-0.1))
            c.drum(h.at(-0.9, 0, 5.2), h.at(-0.9, 0, 8.4), 7.7 * h.s, 8.2 * h.s, cloth(crown), round=0.3, k=1.4)
        self.m.clay(c)
        b = self.clay(0.36)
        b.drum(h.at(-0.8, 0, 4.4), h.at(-0.8, 0, 6.6), 8.05 * h.s, 8.15 * h.s, leather(band), round=0.4)
        self.m.clay(b)
        self.visor(leather(0x1A1624, alt=0x1A1624), at=4.6, long=4.6)
        fr = h.moved(7.5, 0, 6.9)
        self.m.ball(fr.o, q(0.7, 1.6, 1.9), metal(badge), h, sides=12)

    def visor(self, mat, at=4.6, long=4.6, wide=66, drop=0.9):
        h = self.rig.head
        rows = []
        for t in np.linspace(0, 1, 5):
            rows.append([h.at(-0.8 + (7.9 + long * t * math.cos(a * 0.92) ** 0.6) * math.cos(a), (7.9 + long * 0.55 * t) * math.sin(a), at - drop * t * 1.4 - 0.5 * (1 - math.cos(a)) * t)
                         for a in np.radians(np.linspace(-wide, wide, 17))])
        g = np.array(rows)
        self.m.sheet(g, 0.55 * h.s, mat, out=np.tile(h.u, (*g.shape[:2], 1)))

    def brim(self, mat, at, inner, outer, curl=0.0, droop=0.0, squash=1.0, thick=0.6):
        """A flat ring round the head. `curl` lifts the sides, `droop` drops front and back."""
        h = self.rig.head
        rows = []
        for t in np.linspace(0, 1, 5):
            r = mix(inner, outer, t)
            rows.append([h.at(-0.9 + r * math.cos(a), r * squash * math.sin(a), at + curl * t * t * math.sin(a) ** 2 - droop * t * t * math.cos(a) ** 2)
                         for a in np.linspace(0, 2 * np.pi, 41)])
        g = np.array(rows)
        self.m.sheet(g, thick * h.s, mat, out=np.tile(h.u, (*g.shape[:2], 1)))

    def goggles(self, frame, glass, lifted):
        h = self.rig.head
        up = 5.9 if lifted else 0.3
        q = lambda *r: np.array(r) * h.s
        strap = leather(0x4A2E22, alt=0x4A2E22)
        out = 0.55 if lifted else 0.2
        ring = [h.at(-1.1 + (7.75 + out) * math.cos(a), (7.2 + out) * math.sin(a), up + 0.6 * math.cos(a) * -1 + 0.5) for a in np.radians(np.linspace(52, 308, 26))]
        nrm = [h.to(math.cos(a), math.sin(a), 0) for a in np.radians(np.linspace(52, 308, 26))]
        self.m.ribbon(ring, 1.7 * h.s, nrm, strap, 0.5, samples=2)
        rim, lens = metal(frame), Mat(glass, glass, rough=0.12, spec=1.0, glow=0.35)
        tilt = -0.35 if lifted else 0.0
        for y in (-1, 1):
            fr = h.moved(6.1 if not lifted else 5.7, 2.9 * y, up).yawed(0.0).pitched(tilt)
            f = unit(fr.f + fr.r * 0.28 * y)
            c = self.clay(0.34)
            c.drum(fr.o - f * 1.4 * h.s, fr.o + f * 1.1 * h.s, 2.5 * h.s, 2.65 * h.s, rim, round=0.35)
            c.drum(fr.o + f * 0.6 * h.s, fr.o + f * 3 * h.s, 1.95 * h.s, 1.95 * h.s, None, round=0.1, op=CUT)
            self.m.clay(c)
            c = self.clay(0.34)
            c.ball(fr.o + f * 0.35 * h.s, 2.0 * h.s, lens, k=0)
            c.drum(fr.o + f * -2 * h.s, fr.o + f * 1.0 * h.s, 2.05 * h.s, 2.05 * h.s, None, round=0.1, op=KEEP)
            self.m.clay(c)
        self.m.tube([h.at(6.6 if not lifted else 6.4, -0.8, up + 0.4), h.at(6.9 if not lifted else 6.7, 0, up + 0.55), h.at(6.6 if not lifted else 6.4, 0.8, up + 0.4)], 0.45 * h.s, rim, sides=8)

    def spectacles(self, frame, round_=True):
        h = self.rig.head
        rim = metal(frame, rough=0.3)
        for y in (-1, 1):
            pts = [h.at(7.35 - 0.10 * abs(2.35 * math.cos(a) * y + 2.75) ** 1.25, 2.85 * y + 2.35 * math.cos(a), 0.1 + 2.3 * math.sin(a)) for a in np.linspace(0, 2 * np.pi, 21)]
            self.m.tube(pts, 0.3 * h.s, rim, sides=7, samples=2)
            self.m.tube([h.at(6.2, 5.2 * y, 0.7), h.at(3.0, 6.6 * y, 0.6), h.at(-1.0, 7.1 * y, 0.2)], 0.28 * h.s, rim, sides=7)
        self.m.tube([h.at(7.25, -0.6, 0.6), h.at(7.6, 0, 0.9), h.at(7.25, 0.6, 0.6)], 0.28 * h.s, rim, sides=7)

    def beard(self, color, long=0.0, full=1.0):
        h = self.rig.head
        mat = fixed(color, rough=0.75)
        c = self.clay(0.36)
        for y in (-1, 1):
            self.lock(c, [h.at(0.8, 5.9 * y, 0.4), h.at(1.6, 5.4 * y, -4.2), h.at(3.8, 2.6 * y, -7.4)], [1.1 * full, 2.0 * full, 2.4 * full], mat)
        c.ball(h.at(4.0, 0, -7.1), np.array([2.9, 3.4, 2.2]) * h.s * full, mat, k=0.8, frame=h)
        for y in (-1, 1):
            self.lock(c, [h.at(6.7, 0.3 * y, -3.1), h.at(6.0, 2.2 * y, -3.7), h.at(4.6, 3.6 * y, -5.4)], [0.95, 1.05, 0.7], mat, k=0.4)
        c.ball(h.at(6.4, 0, -4.7), np.array([1.6, 1.8, 0.75]) * h.s, None, k=0.2, op=CUT, frame=h)
        if long:
            for y, drop in ((-1.8, 0.7), (0, 1.0), (1.8, 0.7)):
                self.lock(c, [h.at(4.0, y, -7.6), h.at(4.4, y * 1.1, -9.0 - 3 * long * drop), h.at(3.8, y * 0.7, -10.0 - 7 * long * drop) + self.trail * 0.15], [2.4, 2.2, 0.3], mat)
        self.m.clay(c)

    def mustache(self, color, wide=1.0):
        h = self.rig.head
        mat = fixed(color, rough=0.75)
        c = self.clay(0.32)
        for y in (-1, 1):
            self.lock(c, [h.at(6.9, 0.2 * y, -3.0), h.at(6.4, 2.0 * y, -3.5), h.at(4.9, 4.0 * y * wide, -4.1), h.at(4.4, 5.0 * y * wide, -3.4)], [1.05, 1.2, 0.8, 0.2], mat, k=0.3)
        self.m.clay(c)

    # MARK: Holding things

    def grip(self, near):
        """Middle of the closed hand and frames for what it holds."""
        fr = self.hand_frame(near)
        return fr.moved(2.4, 0, -0.6)

    def pole(self, points, radius, mat, sides=10):
        self.m.tube(points, radius, mat, sides=sides, samples=3, ends="flat")

    # MARK: All of it

    def base(self):
        self.hips()
        self.torso()
        self.leg(False)
        self.leg(True)
        self.neck()
        self.arm(False)
        self.arm(True)
        self.skull()
        self.face()
        self.hairstyle()
