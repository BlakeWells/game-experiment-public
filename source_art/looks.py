#!/usr/bin/env python3
"""Other faces for the bodies there are: hair, beards and glasses as heads of their own (Wardrobe.LOOKS).

    python3 source_art/looks.py

Everything else of a person stays, so every pose and all clothes fit. It writes
  art/clothes/look_<name>.png  the head with its hair in every picture, laid out like all sheets of clothes
  art/clothes/open_<skin>_<2 to 4>.png  the open faces of converts with darker skin
  art/builds/skin.png          where bare skin can be on any sheet of a head or a top, see Wardrobe._tan()
  art/builds/crumbs.png, w_    bits of tops that only show beside other hair, see Wardrobe._clear_crumbs()

source_art/people/looks holds four views of each (side, front, back, bent), made by PixelLab's edit-image-pixen from the
survivor in a green shirt with "change only the hair", 1 generation each. Skin gets the exact tones of the survivor's
here. Darker skin is made by the game, from the numbers in Wardrobe.SKINS. The old man's head and the bearded one
(builds.py) only get other colours.

After a new clip run builds.py, then this. A new look: its four views, a line in LOOKS here and one in Wardrobe.LOOKS.
outline.py and shading.py leave these sheets alone: they are drawn with both.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.argv = sys.argv[:1]
import builds as b

W, H = b.W, b.H
INK = (18, 21, 26)
# The tones of bare skin on all sheets, from light to dark. Wardrobe.SKIN_INKS says the same.
RAMP = np.array([(214, 178, 150), (202, 168, 136), (199, 166, 140), (188, 156, 126), (184, 153, 129), (174, 144, 117), (171, 142, 120),
                 (169, 132, 102), (162, 134, 109), (157, 123, 95), (145, 114, 88), (135, 106, 82), (117, 91, 76), (103, 78, 63), (84, 64, 52), (68, 52, 42)])
MAIN = [0, 1, 2, 4, 5, 7, 9, 10]  # these are enough for a face
# By name: the body they were drawn over, how many rows of each view are head and hair, and how much of its colour hair keeps.
LOOKS = {
    "buzz": ("", (22, 22, 20, 24), .9), "glasses": ("", (22, 22, 20, 24), .8), "blond": ("", (27, 27, 27, 25), .62),
    "moustache": ("", (22, 22, 20, 24), .9), "grey": ("", (22, 22, 20, 24), .9),
    "crop": ("w_", (23, 23, 20, 24), .9), "bob": ("w_", (26, 26, 26, 26), .6), "bun": ("w_", (22, 22, 20, 24), .9),
    "ponytail": ("w_", (22, 22, 20, 24), .65), "pixie": ("w_", (22, 22, 20, 24), .85),
    "watchman": ("", (22, 22, 20, 24), .9), "freckles": ("w_", (40, 38, 27, 36), .8),
    "red_bob": ("w_", (25, 25, 26, 26), .8), "black_bob": ("w_", (25, 25, 26, 26), .9),
    "silver": ("", (22, 22, 20, 24), .8), "shades": ("", (22, 22, 20, 24), .9), "fade": ("", (22, 22, 20, 24), .9),
    "inspector": ("", (22, 22, 20, 24), .9), "lieutenant": ("w_", (22, 22, 20, 24), .9), "veteran": ("w_", (27, 22, 27, 24), .85),
}
# The heads of builds.py in other colours: from which, and what their hair is multiplied with once it is grey.
RECOLOURED = {"old_dark": ("old", (1, 1, 1)), "redbeard": ("heavy", None), "blackbeard": ("heavy", (.62, .62, .68))}
LIGHT = np.array([.3, .59, .11])
# Sheets that are no tops: what is worn on the head, and by how they begin everything else.
HEADGEAR = {"neck", "neck_covered", "head", "head_covered", "old_head", "heavy_head", "n95", "gas_mask", "rag_mask", "sewn_mask", "bandana", "balaclava", "face_mask", "navy_cap", "hood"}
NO_TOPS = ("floor_", "icon_", "look_", "hair_", "beard_", "open_", "claws_", "under_", "hood_", "bag", "axe_swing", "flashlight", "duffel", "trek_pack", "navy_", "swat", "flight_collar",
           "legs", "feet", "jeans", "slacks", "cargo", "sweatpants", "scrub_trousers", "boots", "sneakers", "slippers", "felt_shoes", "dress", "overalls", "flight_trousers", "flight_boots", "police_trousers", "police_boots", "police_gloves")
# Darker skin, as in Wardrobe.SKINS, for the open faces of converts. Those have tones of their own.
SKINS = {"brown": (.78, .69, .62), "dark": (.56, .46, .41)}
FLAPS = [(210, 171, 142), (205, 161, 133), (199, 154, 126), (194, 144, 118), (192, 136, 114), (181, 136, 110), (183, 120, 103), (178, 114, 96), (173, 128, 105)]


def skin_tones(a, where):
    far = np.abs(a[where][:, None, :3].astype(int) - RAMP[MAIN]).sum(-1)
    a[where, :3] = RAMP[MAIN][far.argmin(-1)]


def figure(woman, i):
    """The one that was edited, as it stood on the sheet: where its picture lies there."""
    on = np.zeros((H, W), bool)
    for name in ("slacks", "boots", "tee_white", "neck", "head", "hair_black"):
        on |= b.cell(b.sheet(woman + name), i)[..., 3] > 0
    ys, xs = np.nonzero(on)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def is_green(a):
    r, g, bl = (a[..., i].astype(int) for i in range(3))
    return (g > r + 18) & (g > bl + 10)


def views_of(name):
    woman, rows, keeps = LOOKS[name]
    drawn = np.array(Image.open(f"{b.HERE}/people/looks/{name}.png").convert("RGBA"))
    found = {}
    for k, (view, i) in enumerate(b.VIEWS.items()):
        x0, y0, x1, y1 = figure(woman, i)
        left, top = k * 64 + 32 - (x1 - x0) // 2, 140 - (y1 - y0)
        a = np.zeros((H, W, 4), np.uint8)
        part = drawn[top - min(top, y0):140, k * 64:k * 64 + 64]
        a[y0 - min(top, y0):y0 - min(top, y0) + part.shape[0], x0 - (left - k * 64):x0 - (left - k * 64) + 64] = part
        a[a[..., 3] < 128] = 0
        a[a[..., 3] > 0, 3] = 255
        # It may have been moved by a pixel or two: the shirt says so.
        shirt = b.cell(b.sheet(woman + "tee_white"), i)
        shirt = (shirt[..., 3] > 0) & (np.ptp(shirt[..., :3].astype(int), axis=-1) < 14) & (shirt[..., :3].max(-1) > 60)
        green = is_green(a) & (a[..., 3] > 0)
        best = max(((dx, dy) for dx in range(-4, 5) for dy in range(-4, 5)), key=lambda by: (np.roll(green, by, (1, 0)) & shirt).sum() - .01 * (abs(by[0]) + abs(by[1])))
        a = b.moved(a, *best)
        head = b.FOUND[i]
        near = np.zeros((H, W), bool)
        near[:head.top + rows[k], max(0, head.x0 - 14):head.x1 + 13] = True
        near &= (a[..., 3] > 0) & ~is_green(a)
        r, g, bl = (a[..., n].astype(int) for n in range(3))
        bare = (b.is_skin(a) | (np.abs(a[..., :3].astype(int) - np.array(RAMP[0])).sum(-1) < 60)) & (g - bl < .2 * r) # blond is yellower
        if view != "bent": # what hangs down beside the neck is hair, the neck itself comes from the survivor
            near &= ~(bare & (np.arange(H)[:, None] > head.top + 20))
        # and no thin line of the shirt
        solid = ndimage.binary_dilation(ndimage.binary_opening(near, np.ones((2, 2))), np.ones((3, 3)))
        near &= solid | (view != "bent") & (np.arange(H)[:, None] <= head.top + 18)
        parts, _ = ndimage.label(near, np.ones((3, 3)))
        sizes = np.bincount(parts.ravel())
        sizes[0] = 0
        a[parts != sizes.argmax()] = 0
        near, bare = a[..., 3] > 0, bare & (parts == sizes.argmax())
        skin_tones(a, bare)
        if name == "buzz": # what is shaved is skin with a shade
            stubble = near & ~bare & (a[..., :3] @ LIGHT > 90)
            tone = a[stubble][:, :3] @ LIGHT
            a[stubble, :3] = RAMP[MAIN][np.abs(tone[:, None] - RAMP[MAIN] @ LIGHT).argmin(-1)]
            bare |= stubble
        hair = near & ~bare
        colour = a[..., :3].astype(float)
        grey = (colour @ LIGHT)[..., None]
        colour = (colour * keeps + grey * (1 - keeps)) * .92
        a[hair, :3] = colour[hair].round()
        dark = near & (a[..., :3].max(-1) < 24)
        a[dark, :3] = INK
        # the black line around everybody, but not between head and neck
        inside = ndimage.binary_erosion(near)
        edge = near & ~inside
        edge &= ~(bare & (np.arange(H)[:, None] > head.top + 17))
        a[edge, :3] = INK
        # no tone of hair may be one of skin, or it would turn dark with it
        same = near & ~bare & (np.abs(a[..., None, :3].astype(int) - RAMP).sum(-1).min(-1) == 0)
        a[same, 2] -= 1
        if max(map(abs, best)):
            print(f"{name} {view}: moved by {best}")
        found[view] = a
    return found


def heads(name):
    woman = LOOKS[name][0]
    out, views = np.zeros_like(b.HEADS), views_of(name)
    necks, torso = b.sheet(woman + "neck"), b.sheet(woman + "torso")
    for i, head in b.FOUND.items():
        was, original = b.FOUND[b.VIEWS[head.view]], b.cell(b.HEADS, i)
        a, middle = views[head.view], was.middle
        if head.looks < 0:
            a, middle = a[:, ::-1], W - 1 - was.middle
        a = b.moved(a, int(round(head.middle - middle)), head.top - was.top)
        neck = original.copy()
        neck[:head.top + 16] = 0
        neck[~b.is_skin(neck) & (np.abs(neck[..., :3].astype(int) - INK).sum(-1) > 0)] = 0
        behind = b.cell(necks, i)
        if head.back:
            put = b.is_skin(behind) & (np.arange(H)[:, None] > head.top + 14)
            neck[put] = behind[put]
        if head.view == "bent":
            neck[:] = 0
        put = b.cell(out, i)
        put[:] = neck
        put[a[..., 3] > 0] = a[a[..., 3] > 0]
        if b.clip_of(i) in b.HANDS and i != b.REACHES_OUT:
            box = np.zeros((H, W), bool)
            box[head.top + 8:head.top + 21, head.x0 - 2:head.x1 + 6] = True
            put[box & ~head.on & b.is_skin(b.cell(torso, i))] = 0
    Image.fromarray(out).save(f"{b.CLOTHES}look_{name}.png")


def recoloured(name):
    of, times = RECOLOURED[name]
    a = b.sheet(of + "_head").copy()
    if times is None: # as it is
        Image.fromarray(a).save(f"{b.CLOTHES}look_{name}.png")
        return
    on = a[..., 3] > 0
    r, g, bl = (a[..., i].astype(int) for i in range(3))
    hot = (r > 1.45 * g) | (r - g > 45) # ginger
    bare = on & (r - bl > 22) & (r > g) & (g > bl) & ~hot
    if of == "heavy":
        bare &= r > 90
        hair = on & ~bare & (r - bl > 12)
        grey = (a[..., :3] @ LIGHT)[..., None] * np.array(times)
        a[hair, :3] = grey[hair].round()
    far = np.abs(a[bare][:, None, :3].astype(int) - RAMP).sum(-1)
    a[bare, :3] = RAMP[far.argmin(-1)]
    Image.fromarray(a).save(f"{b.CLOTHES}look_{name}.png")


def skin():
    """The numbers of all pixels that can be skin, as colours: 24 bits each."""
    may = np.zeros(b.HEADS.shape[:2], bool)
    tones = {int(r) << 16 | int(g) << 8 | int(bl) for r, g, bl in RAMP}
    for file in sorted(os.listdir(b.CLOTHES)):
        name = file.removesuffix(".png").removeprefix("w_")
        if not file.endswith(".png") or name.startswith(("floor_", "icon_", "bag", "legs", "feet", "flight_collar")):
            continue
        a = np.array(Image.open(b.CLOTHES + file).convert("RGBA")).astype(np.uint32)
        if a.shape != b.HEADS.shape:
            continue
        ink = a[..., 0] << 16 | a[..., 1] << 8 | a[..., 2]
        may |= (a[..., 3] > 0) & np.isin(ink, list(tones))
    save_numbers("skin", may)


def crumbs():
    """Bits of line on tops around the head, that do not show beside the survivor's dark hair but do beside other hair."""
    for woman in ("", "w_"):
        loose, whole = np.zeros(b.HEADS.shape[:2], bool), np.zeros(b.HEADS.shape[:2], bool)
        for file in sorted(os.listdir(b.CLOTHES)):
            name = file.removesuffix(".png")
            plain = name.removeprefix("w_")
            if not file.endswith(".png") or name.startswith("w_") != bool(woman) or plain in HEADGEAR or plain.startswith(NO_TOPS):
                continue
            drawn = np.array(Image.open(b.CLOTHES + file).convert("RGBA"))
            of = drawn[..., 3] > 0
            if of.shape != loose.shape:
                continue
            for i, head in b.FOUND.items():
                parts, _ = ndimage.label(b.cell(of, i), np.ones((3, 3)))
                sizes = np.bincount(parts.ravel())
                small = (parts > 0) & (sizes[parts] <= 40)
                small &= ~b.is_skin(b.cell(drawn, i))
                around = np.zeros((H, W), bool)
                around[max(0, head.top - 6):head.top + 17, max(0, head.x0 - 6):head.x1 + 10] = True
                small &= around
                b.cell(loose, i)[small] = True
                b.cell(whole, i)[(parts > 0) & ~small] = True
        save_numbers(woman + "crumbs", loose & ~whole)


def save_numbers(name, where):
    at = np.nonzero(where.ravel())[0]
    wide = 512 if len(at) > 9999 else 64
    at = np.concatenate([at, np.full(-len(at) % wide, at[-1])])
    out = np.stack([at & 255, at >> 8 & 255, at >> 16], -1).astype(np.uint8).reshape(-1, wide, 3)
    Image.fromarray(out).save(f"{b.GAME}/art/builds/{name}.png")
    print(f"{name}: {len(at)} pixels")


def open_faces():
    for k in range(2, 5):
        for skin_of, times in SKINS.items():
            a = np.array(Image.open(f"{b.CLOTHES}open_{k}.png").convert("RGBA"))
            on = (a[..., 3] > 0) & (np.abs(a[..., None, :3].astype(int) - np.array(FLAPS)).sum(-1).min(-1) == 0)
            a[on, :3] = (a[on, :3] * np.array(times)).round()
            Image.fromarray(a).save(f"{b.CLOTHES}open_{skin_of}_{k}.png")


if __name__ == "__main__":
    for name in LOOKS:
        heads(name)
    for name in RECOLOURED:
        recoloured(name)
    open_faces()
    skin()
    crumbs()
