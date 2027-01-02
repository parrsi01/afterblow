"""Works out how far the drawing of every blow reaches, for the hit boxes in the game.

    python reach.py ../../Packages/AfterblowKit/Sources/AfterblowEngine/Reach.swift

A blow hits where its drawing is: the tip of the fist, the foot or the tool on the drawing
that lands, in the game's units in front of the fighter's middle and above their feet.
Run it again after changing a pose in `moves.py` or `acts.py`.
"""
import sys
from sprites import *

# In the order of the game's `MoveSlot`.
BLOWS = ("jab", "cross", "finisher", "heavy", "lowPoke", "sweep", "airKnee", "airKick", "signature")
# Specials that hit with the body itself, by the game's `MoveSlot`.
RUSHES = ("dash", "flurry", "grab", "rising")


def tip(who, drawing):
    p = acts.as_rig(drawing)
    look = CAST[who][1]
    rig = Rig(look, p)
    outer, _ = edge(who, drawing["trail"], rig)
    t = turner(p, rig)
    at = t[0](outer) if t else outer
    # In the air the drawing carries the height of the jump; the game adds its own.
    return float(at[0]), float(at[2])


def main():
    rows, far = [], {}
    for who in ORDER:
        landed = {}
        kinds = dict(zip(("special", "downSpecial", "superMove"), (k for k, _ in acts.specials(who, acts.stance(acts.STYLE[who])))))
        for d in acts.everything(who):
            wind, strike, _ = acts.NORMALS.get(d["action"], (0, 0, 0))
            if d["action"] in BLOWS and d["frame"] == wind + strike - 1:
                landed[d["action"]] = tip(who, d)
            kind = kinds.get(d["action"])
            if kind in RUSHES:
                wind, strike, _ = acts.COUNTS[kind]
                if wind <= d["frame"] < wind + strike:
                    mine = far.setdefault(who, {})
                    mine[d["action"]] = max(mine.get(d["action"], 0), tip(who, d)[0])
        rows.append((who, [landed[b] for b in BLOWS]))
    text = """/// How far the drawings of the blows reach: the tip of the fist, the foot or the tool, in front of
/// the middle of the body and above the feet. Worked out by `Tools/Blender/reach.py`, so that a
/// blow hits where it is seen to hit.
enum Reach {
    typealias Tip = (ahead: Double, up: Double)

    /// By fighter, then in this order: three light blows, heavy, low light, sweep, both air blows
    /// and the signature.
    static let tips: [FighterID: [Tip]] = [
"""
    for who, tips in rows:
        text += f"        .{who}: [" + ", ".join(f"({a:.0f}, {u:.0f})" for a, u in tips) + "],\n"
    text += """    ]

    /// The same for the specials that hit with the body itself, only how far ahead.
    static let rushes: [FighterID: [MoveSlot: Double]] = [
"""
    for who, slots in far.items():
        text += f"        .{who}: [" + ", ".join(f".{slot}: {a:.0f}" for slot, a in slots.items()) + "],\n"
    text += "    ]\n}\n"
    with open(sys.argv[1], "w") as f:
        f.write(text)
    print(text)


if __name__ == "__main__":
    main()
