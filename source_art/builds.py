"""Another body than those of the survivor: "old" (thin, bent). Run it from anywhere:

    python3 source_art/builds.py [game folder]

It writes
  art/clothes/<build>_head.png  their head in every picture, laid out like all sheets of clothes
  art/builds/<build>.png        where each pixel of a dressed person moves to, see Wardrobe.reshape()

Clothes are never drawn again for them: somebody is dressed as usual and then reshaped as a whole, so a new piece of
clothing fits by itself. Only new pictures of the survivor (a new clip) mean running this again.

"heavy" is only a head by now, for ordinary bodies: Wardrobe.LOOKS redbeard and blackbeard, see looks.py. The belly that he
had moved hands and knees to where no pose expected them.

The heads come from source_art/people: four views each (side, front, back, bent), drawn over the pictures in VIEWS.
"""
import functools
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(HERE)
CLOTHES = GAME + "/art/clothes/"
W, H, COLUMNS = 100, 140, 12
CLIPS = {"idle": [0, 8], "start": [8, 5], "walk": [13, 16], "stop_a": [29, 4], "stop_b": [33, 4], "turn": [37, 9],
         "pivot_a": [46, 7], "pivot_b": [53, 10], "run": [63, 7], "run_stop": [70, 7], "crouch": [77, 3], "sneak": [80, 8],
         "sneak_turn": [88, 6], "hide": [94, 4], "hide_breath": [98, 3], "breath": [101, 3], "low_breath": [104, 3],
         "toward": [107, 4], "to_back": [111, 4], "away": [115, 4], "lean": [119, 3], "hide_idle": [122, 4], "rail": [126, 2],
         "rest": [128, 2], "raise": [129, 3], "mouth": [131, 1], "cut": [132, 5], "skid": [137, 6], "step": [143, 5],
         "drink": [148, 7], "throw": [155, 8], "kick": [163, 6], "chop": [169, 5], "climb": [174, 4], "cringe": [180, 5],
         "knock": [185, 2], "sit": [187, 3]}
FRONTS = {39, 40, 41, 42, 43, 49, 54, 90, 91, *range(94, 101), *range(107, 111), *range(122, 126)}
BENT = set(range(149, 155))
SIDEWAYS = ("drink", "throw", "kick", "chop", "climb", "hide_breath", "cringe", "knock", "sit")
# A hand may be in front of the face in these.
HANDS = ("hide_breath", "breath", "low_breath", "rest", "mouth", "climb", "cringe", "chop", "rail", "knock")
# The second picture of knocking has them out in front.
REACHES_OUT = 186
VIEWS = {"side": 0, "front": 41, "back": 117, "bent": 150}
# How many rows of each view are head. What is below is neck, and comes from the survivor.
JAWS = {"old": {"side": 21, "front": 21, "back": 18, "bent": 24}, "heavy": {"side": 25, "front": 25, "back": 20, "bent": 26}}
SHIRTS = {"old": [(168, 140, 108), (142, 117, 90), (112, 91, 71), (80, 65, 52)], "heavy": [(78, 108, 140), (64, 90, 119), (49, 70, 95), (35, 50, 70)]}


@functools.cache
def sheet(name):
    return np.array(Image.open(CLOTHES + name + ".png").convert("RGBA"))


def cell(of, i):
    return of[i // COLUMNS * H:i // COLUMNS * H + H, i % COLUMNS * W:i % COLUMNS * W + W]


def clip_of(i):
    return next((clip for clip, (first, many) in CLIPS.items() if first <= i < first + many), "")


HEADS, TORSO, LEGS = sheet("head"), sheet("torso"), sheet("legs")
MANY = HEADS.shape[0] // H * COLUMNS


def is_skin(a):
    r, g, b = (a[..., i].astype(int) for i in range(3))
    return (a[..., 3] > 0) & (r - b > 38) & (r > 110) & (r - g < 70) & (g > b)


class Head:
    """Where the survivor's head is in a picture, and where it looks: 1 right, -1 left, 0 to us or away."""

    def __init__(self, i):
        a = cell(HEADS, i)
        on = a[..., 3] > 0
        value = a[..., :3].max(-1) / 255
        span = a[..., :3].max(-1).astype(int) - a[..., :3].min(-1)
        coloured = span > .2 * np.maximum(a[..., :3].max(-1), 1)
        parts, many = ndimage.label(on & (value < .24), np.ones((3, 3)))
        sizes = np.bincount(parts.ravel())
        sizes[0] = 0
        ys, xs = np.nonzero(parts == sizes.argmax())
        self.top, self.x0, self.x1 = int(ys.min()), int(xs.min()), int(xs.max())
        band = np.zeros_like(on)
        band[max(0, self.top - 1):self.top + 22, max(0, self.x0 - 4):self.x1 + 6] = True
        skin = on & band & (value > .45) & coloured
        parts, many = ndimage.label(skin)
        sizes = np.bincount(parts.ravel())
        sizes[0] = 0
        skin = parts == sizes.argmax() if many else skin
        self.back = skin[:self.top + 15].sum() < 26
        self.middle = (self.x0 + self.x1) / 2
        across = np.nonzero(skin[self.top + 6:self.top + 18])[1]
        off = across.mean() - self.middle if len(across) else 0
        self.looks = 0 if i in FRONTS or self.back else 1 if off >= .3 or clip_of(i) in SIDEWAYS else -1
        if clip_of(i) == "cringe":
            self.back, self.looks = False, 1
        self.view = "bent" if i in BENT else "back" if self.back else "side" if self.looks else "front"
        self.on = on


FOUND = {i: Head(i) for i in range(MANY) if cell(HEADS, i)[..., 3].any()}


# --- heads --------------------------------------------------------------------------------------------------------------

def dressed_box(i, shoes):
    on = np.zeros((H, W), bool)
    for name in ("slacks", shoes, "shirt", "neck", "head", "hair_black"):
        on |= cell(sheet(name), i)[..., 3] > 0
    ys, xs = np.nonzero(on)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


# The designer's drawing of him from behind: the colours of his hair, beard and skin in it, light to dark, and what they are in the
# other views.
HAIR = [((215, 95, 48), (152, 74, 28)), ((190, 78, 41), (130, 58, 20)), ((165, 66, 37), (114, 50, 17)), ((147, 63, 38), (98, 42, 14)), ((117, 52, 37), (80, 34, 12))]
SKIN = [((240, 187, 152), (216, 176, 147)), ((239, 175, 140), (209, 166, 136)), ((218, 141, 110), (190, 142, 110)), ((189, 116, 88), (160, 114, 86)), ((153, 90, 66), (130, 84, 60))]


def drawn_back():
    """His head, beard and neck out of the drawing, down to the collar, with its top where the survivor's is."""
    drawing = np.array(Image.open(f"{HERE}/people/heavy_back.png").convert("RGBA"))
    ys, xs = np.nonzero(drawing[..., 3])
    top = int(ys.min())
    head = drawing[top:top + 26].copy()
    head[head[..., 0].astype(int) < head[..., 2].astype(int) + 20] = 0 # the shirt
    on = head[..., 3] > 0
    known = np.array([one[0] for one in HAIR + SKIN])
    wanted = np.array([one[1] for one in HAIR + SKIN], np.uint8)
    nearest = np.abs(head[on][:, None, :3].astype(int) - known).sum(-1).argmin(1)
    head[on, :3] = wanted[nearest]
    was = FOUND[VIEWS["back"]]
    at = int(round(was.middle - (xs.min() + xs.max()) / 2))
    a = np.zeros((H, W, 4), np.uint8)
    y, x = np.nonzero(on)
    a[y + was.top, x + at] = head[y, x]
    return a


def masters(build):
    """Each view of the head alone, in the place where it was drawn over the picture of the survivor."""
    views = np.array(Image.open(f"{HERE}/people/{build}_views.png").convert("RGBA"))
    found = {}
    for k, (view, i) in enumerate(VIEWS.items()):
        x0, y0, x1, y1 = dressed_box(i, "felt_shoes" if build == "old" else "boots")
        source, at = views, k * 64 + 32 - (x1 - x0) // 2
        if build == "heavy" and view == "back":
            found[view] = drawn_back()
            continue
        a = np.zeros((H, W, 4), np.uint8)
        for y in range(H):
            for x in range(W):
                sy, sx = y - y0 + 140 - (y1 - y0), x - x0 + at
                if 0 <= sy < source.shape[0] and (k * 64 if source is views else 0) <= sx < (k * 64 + 64 if source is views else source.shape[1]):
                    a[y, x] = source[sy, sx]
        a[a[..., 3] < 128] = 0
        a[a[..., 3] > 0, 3] = 255
        a[..., :3] = np.minimum(a[..., :3], (226, 225, 217)) # pure white glows in the dark
        head = FOUND[i]
        shirt = np.min([np.abs(a[..., :3].astype(int) - c).sum(-1) for c in SHIRTS[build]], 0) < (26 if build == "old" else 60)
        near = np.zeros((H, W), bool)
        ys = np.nonzero((a[..., 3] > 0)[:, max(0, head.x0 - 3):head.x1 + 4])[0]
        top = int(ys.min())
        near[top:top + JAWS[build][view], max(0, head.x0 - 6):head.x1 + 9] = True
        near &= a[..., 3] > 0
        near &= ~(shirt & (np.arange(H)[:, None] > top + 13))
        parts, _ = ndimage.label(near, np.ones((3, 3)))
        sizes = np.bincount(parts.ravel())
        sizes[0] = 0
        a[parts != sizes.argmax()] = 0
        found[view] = a
    return found


def moved(a, dx, dy):
    out = np.zeros_like(a)
    ys, xs = np.nonzero(a[..., 3])
    keep = (ys + dy >= 0) & (ys + dy < H) & (xs + dx >= 0) & (xs + dx < W)
    out[ys[keep] + dy, xs[keep] + dx] = a[ys[keep], xs[keep]]
    return out


def heads(build):
    out = np.zeros_like(HEADS)
    views = masters(build)
    for i, head in FOUND.items():
        was, original = FOUND[VIEWS[head.view]], cell(HEADS, i)
        a = views[head.view]
        middle = was.middle
        if head.looks < 0:
            a, middle = a[:, ::-1], W - 1 - was.middle
        a = moved(a, int(round(head.middle - middle)), head.top - was.top)
        neck = original.copy()
        neck[:head.top + 16] = 0
        neck[~is_skin(neck)] = 0
        if head.view == "bent":
            neck[:] = 0
        if build == "heavy": # as wide as the jaw
            for side in (-1, 1):
                wider = np.roll(neck, side, 1)
                neck[neck[..., 3] == 0] = wider[neck[..., 3] == 0]
        put = cell(out, i)
        put[:] = neck
        put[a[..., 3] > 0] = a[a[..., 3] > 0]
        if clip_of(i) in HANDS and i != REACHES_OUT:
            box = np.zeros((H, W), bool)
            box[head.top + 8:head.top + 21, head.x0 - 2:head.x1 + 6] = True
            put[box & ~head.on & is_skin(cell(TORSO, i))] = 0
    Image.fromarray(out).save(f"{CLOTHES}{build}_head.png")


# --- bodies -------------------------------------------------------------------------------------------------------------

def spine(i):
    head, body = FOUND[i], (cell(TORSO, i)[..., 3] > 0) | (cell(LEGS, i)[..., 3] > 0) | (cell(FEET, i)[..., 3] > 0)
    foot = int(np.nonzero(body.any(1))[0].max())
    chin = head.top + 20
    belt = np.nonzero(cell(LEGS, i)[..., 3].any(1))[0]
    hip = max(int(belt.min()) + 4, chin + 12)
    return chin, min(hip, foot - 10), foot


FEET = sheet("feet")


def stooped(i):
    """Bent forward from the hips up, and a few rows shorter. Returns the source column and row of each pixel."""
    head = FOUND[i]
    chin, hip, foot = spine(i)
    clip = clip_of(i)
    much = 0 if i in BENT else .5 if clip in ("run", "crouch", "sneak", "low_breath", "sneak_turn", "cringe", "climb", "sit") else 1
    if i == REACHES_OUT:
        much = .4 # the hand has to stay in the picture
    lean = 8 * much * head.looks
    # rows that are left out, from the soles up: shins, thighs, belly
    standing = foot - chin > 85
    out = [foot - 16, foot - 26, hip + 10, hip - 5, chin + 16, chin + 9] if standing else [foot - 14, chin + 12]
    rows = [y for y in range(H) if y not in out]
    rows = [0] * (H - len(rows)) + rows
    sx, sy = np.zeros((H, W), int), np.zeros((H, W), int)
    for y in range(H):
        from_row = rows[y]
        up = np.clip((hip - from_row) / max(1, hip - chin - 3), 0, 1)
        shift = int(round(lean * up ** 1.4))
        sx[y] = np.clip(np.arange(W) - shift, -1, W)
        sy[y] = from_row
    bad = (sx < 0) | (sx >= W)
    sx[bad], sy[bad] = 0, 0
    for y in range(len(out)):
        sx[y], sy[y] = 0, 0
    return sx, sy


def loose_bits(i, build):
    """Crumbs of clothes round the head that the survivor's hair used to hide."""
    head, torso = FOUND[i], cell(TORSO, i)[..., 3] > 0
    parts, _ = ndimage.label(torso)
    sizes = np.bincount(parts.ravel())
    torso &= sizes[parts] > 40
    box = np.zeros((H, W), bool)
    box[max(0, head.top - 6):head.top + 9, max(0, head.x0 - 4):head.x1 + 9] = True
    return box & ~torso & (cell(sheet(build + "_head"), i)[..., 3] == 0)


def body(build):
    """Red and green: 128 plus how many columns and rows away the pixel comes from."""
    out = np.full(HEADS.shape[:2] + (3,), 128, np.uint8)
    for i in FOUND:
        ys, xs = np.mgrid[:H, :W]
        sx, sy = stooped(i)
        gone = loose_bits(i, build)[sy, sx]
        sx, sy = np.where(gone, 0, sx), np.where(gone, 0, sy)
        put = cell(out, i)
        put[..., 0] = 128 + sx - xs
        put[..., 1] = np.clip(128 + sy - ys, 0, 255)
    os.makedirs(GAME + "/art/builds", exist_ok=True)
    Image.fromarray(out).save(f"{GAME}/art/builds/{build}.png")


if __name__ == "__main__":
    heads("old")
    heads("heavy")
    body("old")
