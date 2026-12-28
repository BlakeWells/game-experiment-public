"""The uniform of the SWAT officers (NYPD Emergency Service): art/clothes/swat*.png, one set for the man and the woman. No
generations: it is Rynn's uniform (navy_uniform) in navy, so they have the soldiers' shoulders, neck, helmet, gloves, pouches
and knee pads (the designer, 27 Dec), with a police patch in place of the red cross and POLICE on the chest.

Run it again after navy_uniform.py:  python3 source_art/police_kit.py, then outline.py, shading.py, navy_uniform/holster.py and navy_uniform/armed_chest.py
"""
from navy_kit import *

OLIVES = [(43, 44, 32), (55, 54, 39), (67, 65, 47), (91, 88, 63)]
NAVY = [(21, 25, 35), (27, 33, 46), (35, 42, 58), (49, 58, 79)]
CROSS, PALE = (150, 52, 44), (176, 178, 170)
PATCH, STAR, MIDDLE = (58, 76, 120), (92, 112, 160), (206, 174, 92)
WHITE = (196, 201, 206)
LETTER = (19, 21, 26)
SWINGS = ("turn", "pivot_a", "pivot_b", "to_back", "cut", "skid", "step", "sneak_turn", "run_stop", "throw")  # the chest turns away in these
AIMED = 160  # ArmedLook.FROM: there an arm is in front of the chest
ON_ARMED = (46, 41, 5)  # on the body without arms it is on the pack: on the chest the arms would leave only bits of it


def in_navy(name):
    a = sheet(name)
    c = a[..., :3].astype(int)
    on = a[..., 3] > 0
    cloth = on & (c[..., :2].sum(-1) / 2 - c[..., 2] > 7) & (c[..., 0] < 140) & (abs(c[..., 0] - c[..., 1]) < 14)
    bright = light(c.astype(float))
    for k in range(3):
        a[..., k] = np.where(cloth, np.interp(bright, [light(np.array(o, float)) for o in OLIVES], [n[k] for n in NAVY]).round(), a[..., k])
    pale, cross = ((c == ink).all(-1) & on for ink in (PALE, CROSS))
    middle = cross & nd.binary_erosion(cross)
    for spot, ink in ((pale, PATCH), (cross, STAR), (middle, MIDDLE)):
        a[spot, :3] = ink
    return a


def seated(legs):
    """In Rynn's sitting pictures the hips belong to the jacket. Whoever lies wounded has another upper body on these legs
    (scripts/knife_look.gd), so here the trousers go all the way up, below the jacket."""
    shape = (sheet("cargo")[..., 3] > 0) | (sheet("boots")[..., 3] > 0)
    for i in range(CLIPS["sit"][0], sum(CLIPS["sit"])):
        q, whole = cell(legs, i), cell(shape, i)
        cloth = (q[..., 3] > 0) & (q[..., :3] == NAVY[3]).all(-1)
        missing = whole & (q[..., 3] == 0)
        rim = missing & ~nd.binary_erosion(whole | (q[..., 3] > 0))
        y, x = nd.distance_transform_edt(~cloth, return_distances=False, return_indices=True)
        q[missing] = q[y[missing], x[missing]]
        q[rim] = (*NAVY[0], 255)
    return legs


def label(q, spot):
    x, y, wide = spot
    for Y in range(4):
        for X in range(-wide, wide + 1):
            q[y + Y, x + X] = (*(LETTER if 0 < Y < 3 and X % 2 and abs(X) < wide else WHITE), 255)


def label_spot(on, mid, top, wide):
    """The nearest place where the whole label is on the carrier, or None."""
    best = None
    for dy in range(-3, 4):
        for dx in range(-6, 7):
            y, x = top - 1 + dy, mid + dx
            if y < 0 or x - wide < 0 or x + wide >= FW or on[y:y + 4, x - wide:x + wide + 1].mean() < .93:
                continue
            if best is None or abs(dx) + abs(dy) < best[0]:
                best = (abs(dx) + abs(dy), x, y)
    return best and (*best[1:], wide)


def labelled(top):
    """POLICE where the plain vest has it. All of it or nothing, for a whole movement: bits of it would flicker (the designer, 26 Dec)."""
    vest = sheet("police_vest")
    spots = {}
    for i in range(MANY):
        was, q = cell(vest, i), cell(top, i)
        badge = (was[..., :3] == BADGE).all(-1) & (was[..., 3] > 0)
        if not badge.any() or i == AIMED:
            continue
        ys, xs = np.nonzero(badge)
        black = (q[..., 3] > 0) & (q[..., 2].astype(int) - q[..., 0] < 13)
        behind = HEADS[i] is not None and HEADS[i].back
        spots[i] = next((s for wide in ((6,) if behind else (5, 3)) if (s := label_spot(black, int(round(xs.mean())), int(ys.min()), wide))), None)
    for i, spot in spots.items():
        clip = clip_of(i)
        if spot and clip not in LOW and (clip in SWINGS or all(spots.get(n) for n in range(CLIPS[clip][0], sum(CLIPS[clip])) if n != AIMED)):
            label(cell(top, i), spot)
    return top


if __name__ == "__main__":
    for part in ("", "_legs", "_boots", "_collar", "_mask", "_helmet", "_armed"):
        made = in_navy("navy_olive" + part)
        if not part:
            made = labelled(made)
        elif part == "_legs":
            made = seated(made)
        elif part == "_armed":
            label(made, ON_ARMED)
        save(made, "swat" + part)
