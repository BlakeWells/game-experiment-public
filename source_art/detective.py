#!/usr/bin/env python3
"""What the detective and Lt. Kowalski wear, in the style of the SWAT officers (the designer, 28 Dec). No generations:

    python3 source_art/detective.py

  police_vest      the SWAT officers' plate carrier, in the shape that the old vest had below the arms (vest_shape.png)
  detective_shirt  the white shirt in grey blue with its red tie, sleeves rolled up over the bare arms of the T-shirt
  police_shirt     the old one in the navy of SWAT, with their patch on the shoulder
  police_trousers  SWAT's trousers with knee pads and holster; hers are as slim as her other trousers
  police_boots, police_gloves
Each for the man and, as w_..., for the woman. Their heads are in looks.py: inspector, veteran and lieutenant.
They come with lines and tones, so outline.py and shading.py leave them alone. Run it again after the scripts for new poses
(cringe.py, knock_and_sit.py, kick_foot.py) and after police_kit.py. The vest and the shirt from before are in nypd/*_before.png: a
new pose has to be added there too.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = sys.argv[:1]
import builds as b

INK = np.array((18, 21, 26))
NAVY = [(21, 25, 35), (27, 33, 46), (35, 42, 58), (49, 58, 79)]
PATCHES = [(58, 76, 120), (92, 112, 160), (206, 174, 92)]
WHITE, LETTER = (196, 201, 206), (19, 21, 26)
SHIRT = [(52, 57, 70), (78, 84, 99), (100, 106, 121), (118, 124, 139)]
GLOVES = [(20, 22, 26), (30, 32, 36), (43, 45, 48)]
BARE = 15  # so many pixels of the arm above the wrist, where the long sleeve ended, are bare
CUFF = 5
EIGHT = np.ones((3, 3))
AIMED = 160  # ArmedLook.FROM: whoever holds a gun has this picture of the chest


def light(a):
    return a[..., :3].astype(float) @ (.3, .59, .11)


def solid(a):
    return a[..., 3] > 127


def same(a, inks):
    return solid(a) & (np.abs(a[..., None, :3].astype(int) - np.array(inks)).sum(-1).min(-1) == 0)


def nearest(a, frm, to):
    """The pixels `to` get the colour of the nearest of `frm`."""
    y, x = nd.distance_transform_edt(~frm, return_distances=False, return_indices=True)
    a[to] = a[y[to], x[to]]


def tones(a, where, inks, low, high):
    share = np.clip((light(a)[where] - low) / max(high - low, 1.), 0, .999)
    a[where, :3] = np.array(inks, np.uint8)[(share * len(inks)).astype(int)]


def vest(was, swat, tee, number):
    shape = solid(was)
    out = np.zeros_like(was)
    if number == AIMED:  # SWAT's body without arms shows the pouches there
        swat = _sheet("swat_armed")[:, :b.W]
    if not shape.any():
        return out
    c = swat[..., :3].astype(int)
    black = solid(swat) & (c[..., 2] - c[..., 0] < 13) & (c.max(-1) < 90)
    sign = same(swat, [WHITE])
    sign = nd.binary_closing(np.pad(sign, 3), np.ones((3, 3)))[3:-3, 3:-3] & solid(swat)
    if b.clip_of(number) == "knock":  # the old one ended below the arm
        chest = solid(tee) & ~b.is_skin(tee) & (np.arange(b.H)[:, None] > np.nonzero(solid(tee) & ~b.is_skin(tee))[0].min() + 5)
        shape |= nd.binary_opening(chest & nd.binary_closing(black | sign, EIGHT, 2), np.ones((3, 3)))
    good = shape & black & ~sign
    if good.sum() < 20:
        good = shape & solid(was)
        out[shape] = was[shape]
        tones(out, shape, [(24, 25, 28), (31, 32, 35), (40, 41, 44)], 15, 60)
        return out
    out[good] = swat[good]
    nearest(out, good, shape & ~good)
    if (sign & shape).sum() == sign.sum() and sign.sum() >= 28:  # all of POLICE or nothing
        out[sign] = swat[sign]
    out[shape, 3] = 255
    out[shape & ~nd.binary_erosion(shape) & ~sign, :3] = INK
    return out


def rolled(shirt, tee, torso):
    """The shirt with bare forearms."""
    out = shirt.copy()
    c = shirt[..., :3].astype(int)
    white = solid(shirt) & (np.ptp(c, axis=-1) < 26) & (light(shirt) > 42)
    tones(out, white, SHIRT, 60, 190)
    skin = b.is_skin(tee) & b.is_skin(torso)
    cloth = solid(tee) & ~b.is_skin(tee) & (light(tee) > 42) & (np.ptp(tee[..., :3].astype(int), axis=-1) < 26)
    cloth = nd.binary_opening(cloth, np.ones((2, 2)))
    parts, many = nd.label(skin, EIGHT)
    reach = np.full(skin.shape, 999)
    for k in range(1, many + 1):
        arm = parts == k
        if arm.sum() < 14:
            continue
        tip = b.is_skin(shirt) & arm
        if not tip.any():  # the hand is hidden
            start = arm & nd.binary_dilation(cloth, EIGHT, 2)
            if not start.any():
                continue
            away = walk(start, arm)
            away[away == 999] = -1
            tip = away == away.max()
        d = walk(tip, arm)
        reach[arm] = np.minimum(reach[arm], d[arm])
    if (reach == 999).all():
        return out
    y, x = nd.distance_transform_edt(reach == 999, return_distances=False, return_indices=True)
    far = np.hypot(*(np.indices(skin.shape) - (y, x)))
    along = np.where(far < 7, reach[y, x], 999)
    body = nd.binary_dilation(cloth) & (reach == 999)
    bare = (along <= BARE) & ~body
    keep_tie = solid(shirt) & (c[..., 0] - c[..., 1] > 40) & ~b.is_skin(shirt)
    bare &= ~keep_tie
    out[bare & solid(shirt)] = 0
    put = bare & solid(tee) & ~cloth
    out[put] = tee[put]
    cuff = (along > BARE) & (along <= BARE + CUFF) & solid(out) & ~body & ~b.is_skin(out)
    out[cuff & (light(out) > 40), :3] = SHIRT[3]
    out[(along > BARE + CUFF) & (along <= BARE + CUFF + 1) & solid(out) & ~body, :3] = SHIRT[0]
    out[(along > BARE) & (along <= BARE + 1) & solid(out) & ~body, :3] = SHIRT[0]
    return no_crumbs(out, 16)


def no_crumbs(a, least):
    """Without bits that lie apart from everything else."""
    parts, _ = nd.label(solid(a), EIGHT)
    small = np.bincount(parts.ravel()) < least
    small[0] = False
    a[small[parts]] = 0
    return a


def walk(start, inside):
    """How many steps each pixel inside is from the start, 999 for none."""
    steps = np.full(inside.shape, 999)
    front, n = start & inside, 0
    while front.any():
        steps[front] = n
        n += 1
        front = nd.binary_dilation(front, EIGHT if n % 2 else None) & inside & (steps == 999)
    return steps


def navy_shirt(was, swat):
    out = was.copy()
    c = was[..., :3].astype(int)
    gold = solid(was) & (c[..., 0] - c[..., 2] > 60) & (c[..., 0] - c[..., 1] < 70) & ~b.is_skin(was)
    out[gold, :3] = NAVY[2]  # the badge peeped out above the vest in some pictures
    blue = solid(was) & (c[..., 2] - c[..., 0] > 12)
    tones(out, blue, NAVY, 26, 62)
    patch = same(swat, PATCHES)
    patch &= nd.binary_dilation(blue)
    if patch.sum() > 8 and patch.sum() >= .9 * same(swat, PATCHES).sum():
        out[patch] = swat[patch]
    return out


def trousers(legs, hers=None):
    out = legs.copy()
    if hers is None or not solid(hers).any() or not solid(legs).any():
        return out
    c = legs[..., :3].astype(int)
    slim = solid(hers)
    gear = solid(legs) & (c[..., 2] - c[..., 0] < 8) & (c.max(-1) > 27)  # pads and holster
    gear = nd.binary_dilation(nd.binary_opening(gear, np.ones((2, 2))), EIGHT)
    feet = np.nonzero(slim)[0].max()
    shape = slim & solid(legs) | gear & solid(legs) | slim & (np.arange(b.H)[:, None] < feet - 6)
    out[~shape] = 0
    nearest(out, solid(legs) & (out[..., 3] > 0), shape & ~solid(legs))
    out[shape & ~nd.binary_erosion(shape, border_value=1), :3] = INK
    out[shape, 3] = 255
    return no_crumbs(out, 90)


def gloves(was, shirt):
    """All of the hand: no skin between glove and sleeve."""
    out = was.copy()
    on = solid(was) & (light(was) > 30)
    if on.any():
        tones(out, on, GLOVES, np.percentile(light(was)[on], 5), np.percentile(light(was)[on], 95))
        gap = b.is_skin(shirt) & ~solid(was) & nd.binary_dilation(on, EIGHT, 4)
        out[gap] = (*GLOVES[0], 255)
    return out


def every(make, *names):
    first = b.sheet(names[0])
    out = np.zeros_like(first)
    for i in range(b.MANY):
        b.cell(out, i)[:] = make(*(b.cell(b.sheet(n), i) for n in names), *([i] if make is vest else []))
    out[out[..., 3] == 0] = 0
    return out


def save(a, name):
    Image.fromarray(a).save(b.CLOTHES + name + ".png")


def keep(name, as_file):
    """The sheet as it was before this script changed it."""
    path = f"{HERE}/nypd/{as_file}.png"
    if not os.path.exists(path):
        Image.fromarray(b.sheet(name)).save(path)
    a = np.array(Image.open(path).convert("RGBA"))
    b_sheets[as_file] = a


def small(of, to, inks, low=8, high=92):
    """The pictures in the bag and on the floor, from those of something alike. The red of a tie stays."""
    for kind in ("icon_", "floor_"):
        a = np.array(Image.open(b.CLOTHES + kind + of + ".png").convert("RGBA"))
        c = a[..., :3].astype(int)
        on = solid(a) & (light(a) > 26) & (c[..., 0] - c[..., 1] < 40)
        if on.any():
            tones(a, on, inks, *np.percentile(light(a)[on], (low, high)))
        save(a, kind + to)


b_sheets = {}
_sheet = b.sheet
b.sheet = lambda name: b_sheets[name] if name in b_sheets else _sheet(name)

if __name__ == "__main__":
    for w in ("", "w_"):
        keep(w + "police_vest", w + "vest_before")
        keep(w + "police_shirt", w + "police_shirt_before")
        save(every(vest, w + "vest_before", "swat", w + "tee_white"), w + "police_vest")
        save(every(rolled, w + "shirt", w + "tee_white", w + "torso"), w + "detective_shirt")
        save(every(navy_shirt, w + "police_shirt_before", "swat"), w + "police_shirt")
        save(every(trousers, "swat_legs", *([w + "slacks"] if w else [])), w + "police_trousers")
        save(_sheet("swat_boots"), w + "police_boots")
        save(every(gloves, w + "latex_gloves", w + "police_shirt_before"), w + "police_gloves")
    small("cargo", "police_trousers", NAVY)
    small("boots", "police_boots", GLOVES)
    small("work_gloves", "police_gloves", GLOVES)
    small("shirt", "detective_shirt", SHIRT)
