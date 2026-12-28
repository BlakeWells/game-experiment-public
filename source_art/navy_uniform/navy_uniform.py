"""The uniforms of Rynn and Wells as the survivor wears them, whole figures in the soldiers' own style, in every picture:
art/clothes/navy_olive*.png and navy_grey*.png. One set for the man and the woman, nothing of them shows. No generations.

    python3 source_art/navy_uniform/navy_uniform.py

drawn.png is what PixelLab made (edit-animation-v2, 10 generations for 3 pictures of 128 x 128): the first frame was Rynn
from his own sheet, with his gun taken away, the others the survivor in the simple uniform of before. DERIVED are pictures that
hardly differ from another one and are made from it. Here every drawing gets the colours of Rynn's sheet, in the same
shares, so that nothing flickers, and is taken apart: legs with boots, the rest, and the collar in front of the neck.
The heads are those of navy_kit.py: run that first. Wells wears the same in the colours of his own sheet.

After new pictures of the survivor: draw them the same way, add them to drawn.png, then run this."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
from navy_kit import *

WIDE = 128  # of a drawing; the picture of the survivor is in its middle
SIDE = (WIDE - FW) // 2
DERIVED = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0, 74: 73, 98: 97, 99: 97, 100: 97, 105: 104, 106: 104, 122: 97, 123: 97, 124: 97,
           125: 97, 129: 128, 185: 101}
MIRROR = {91: 90, 92: 89, 93: 88}
CLOTH = [((43, 44, 32), .13), ((55, 54, 39), .16), ((67, 65, 47), .21), ((91, 88, 63), .50)]
GEAR = [((18, 21, 26), .62), ((29, 31, 33), .12), ((37, 38, 42), .15), ((50, 50, 50), .07), ((57, 57, 57), .04)]
RAISED = ("breath", "mouth", "climb", "cringe", "knock", "drink", "raise", "rest", "hide_breath", "low_breath", "throw", "chop")  # a hand is near the head
WHITE, CROSS = (176, 178, 170), (150, 52, 44)
PATCH = ["wwwww", "wwrww", "wrrrw", "wwrww", "wwwww"]
# Rynn's head in the first picture of his sheet, and in it the rows of the helmet and what else belongs to that.
HEAD_BOX = (54, 6, 80, 32)
BRIM = 11
EAR = [[12, 9], [13, 9], [14, 9], [15, 9], [16, 9]]  # rows below the brim, up to which column
AT = (20, 3)  # so far left of the front of the hair, and above its top, that box begins


def before():
    """The simple uniform that the drawings were made over: only its shape counts."""
    parts = {}
    parts["legs"] = [sheet("cargo")[..., 3] > 0, sheet("boots")[..., 3] > 0]
    parts["chest"] = [sheet("army_shirt")[..., 3] > 0, sheet("police_vest")[..., 3] > 0]
    parts["hands"] = [sheet("work_gloves")[..., 3] > 0]
    parts["head"] = [sheet(n)[..., 3] > 0 for n in ("head_covered", "gas_mask")]
    return {k: np.any(v, 0) for k, v in parts.items()}


def clean(a, least=120):
    """No loose pixels, and no threads that stick out."""
    on = a[..., 3] > 127
    on &= nd.convolve(on.astype(int), np.ones((3, 3), int), mode="constant") > 3
    parts, many = nd.label(on, np.ones((3, 3)))
    if many:
        size = np.bincount(parts.ravel())
        size[0] = 0
        on &= size[parts] > least
    a = a.copy()
    a[~on] = 0
    a[on, 3] = 255
    return a


def shares(a, on, ramp):
    """The pixels `on` get the colours of the ramp by how bright they are, each colour as much of them as it should."""
    if not on.any():
        return
    bright = light(a[..., :3].astype(float))
    rank = np.argsort(np.argsort(bright[on], kind="stable"), kind="stable") / on.sum()
    ends = np.cumsum([s for _, s in ramp])
    a[on, :3] = np.array([c for c, _ in ramp])[np.minimum(np.searchsorted(ends, rank, "right"), len(ramp) - 1)]


def painted(a, hands):
    """The colours of Rynn's sheet, and where the middle of the red cross on the sleeve is."""
    on = a[..., 3] > 0
    r, g, b = (a[..., k].astype(int) for k in range(3))
    red = on & (r > 90) & (r > 1.7 * g)
    pale = on & (np.minimum(np.minimum(r, g), b) > 140)
    parts, many = nd.label(red | pale, np.ones((3, 3)))
    patches = []
    for k in range(1, many + 1):
        part = parts == k
        if (part & red).any() and part.sum() > 5:
            patches.append(part)
    rest = on & ~np.any(patches, 0) if patches else on
    cloth = rest & ((r + g) / 2 - b > 9) & ~red & ~pale & ~hands
    a[hands & on & ((r + g) / 2 - b > 9), :3] = (37, 38, 42)
    shares(a, cloth, CLOTH)
    shares(a, rest & ~cloth, GEAR)
    for part in patches:
        ys, xs = np.nonzero(part)
        a[part, :3] = WHITE
        a[part & red, :3] = CROSS
        if np.ptp(xs) >= 4 and np.ptp(ys) >= 4:  # seen as a whole
            y, x = round(ys.mean()) - 2, round(xs.mean()) - 2
            around = nd.binary_dilation(part) & cloth
            ink = np.median(a[around][:, :3], 0) if around.any() else CLOTH[3][0]
            a[part, :3] = min((c for c, _ in CLOTH), key=lambda c: abs(np.array(c) - ink).sum())
            for Y, row in enumerate(PATCH):
                for X, k in enumerate(row):
                    if on[y + Y, x + X]:
                        a[y + Y, x + X, :3] = CROSS if k == "r" else WHITE
    return a


def nearest(parts, on):
    """For every pixel `on`, which of the shapes it is closest to."""
    far = [nd.distance_transform_edt(~p) if p.any() else np.full(on.shape, 999.) for p in parts]
    return np.argmin(far, 0)


def moved(a, was, to):
    """The drawing `a` for a picture whose shape is `to` instead of `was`: every row goes along with the rows of the two."""
    out = np.zeros_like(a)
    rows = slice(34, 90)
    down = min(range(-3, 4), key=lambda d: ((np.roll(was, d, 0) != to)[rows].sum(), abs(d)))
    by = []
    for y in range(FH):
        s = was[y]
        if not s.any() or not 0 <= y + down < FH:
            by.append(None)
            continue
        by.append(min(range(-4, 5), key=lambda d: ((np.roll(s, d) != to[y + down if y < 100 else y]).sum(), abs(d))))
    known = [y for y in range(FH) if by[y] is not None]
    smooth = [int(np.median([by[k] for k in known if abs(k - y) <= 4] or [0])) for y in range(FH)]
    for y in range(FH):
        # the feet stay on the floor, and what comes down is taken up around the knees
        d = down if y < 90 else 0
        if 0 <= y + d < FH:
            out[y + d] = np.roll(a[y], smooth[y], 0)
    if down < 0:
        for y in range(90 + down, 90):
            out[y] = np.roll(a[y], smooth[y], 0)
    return out


def behind_hands(leg, on):
    """With a gun the arms are gone, and one sees the leg that a hand was in front of."""
    has = leg[..., 3] > 0
    padded = np.pad(has, 12)
    whole = nd.binary_closing(padded, np.ones((3, 3)), iterations=8)[12:-12, 12:-12] & on & ~has
    if not whole.any() or not has.any():
        return
    cloth = has & (leg[..., :2].astype(int).sum(-1) / 2 - leg[..., 2] > 9)
    if not cloth.any():
        return
    y, x = nd.distance_transform_edt(~cloth, return_distances=False, return_indices=True)
    leg[whole] = leg[y[whole], x[whole]]


def body_parts():
    drawn_ = np.array(Image.open(os.path.join(HERE, "drawn.png")).convert("RGBA"))
    was = before()
    tops, legs, boots, collars = empty(), empty(), empty(), empty()
    shape = np.any([was["legs"], was["chest"]], 0)
    soles = sheet("boots")[..., 3] > 0
    for i in range(MANY):
        n = MIRROR.get(i, DERIVED.get(i, i))
        a = drawn_[n // COLS * FH:n // COLS * FH + FH, n % COLS * WIDE + SIDE:n % COLS * WIDE + SIDE + FW]
        if not a[..., 3].any() or HEADS[i] is None:
            continue
        if n == 103:  # the lamp, which came out at the other end of the picture
            a = a.copy()
            a[137:] = 0
        at = {k: cell(v, n) for k, v in was.items()}
        a = painted(clean(a), at["hands"])
        if i in MIRROR:
            a, at = a[:, ::-1], {k: v[:, ::-1] for k, v in at.items()}
        # the drawn head goes, except for what is in front of it: a hand, or a sleeve
        h = HEADS[n]
        front = at["hands"] | at["chest"] & ~at["head"]
        jaw = h.top + 21
        gone = nd.binary_dilation(at["head"], iterations=5) & (np.arange(FH)[:, None] < jaw) & ~front
        gone |= (np.arange(FH)[:, None] < h.top + 9) & ~nd.binary_dilation(front, iterations=3) & (abs(np.arange(FW) - (h.cx if i not in MIRROR else FW - 1 - h.cx)) < 15)
        body = a.copy()
        body[gone] = 0
        body = clean(body, 40)
        if h.dir and h.clip not in RAISED:  # what is left of the drawn mask in front of the throat
            ahead = (np.arange(FW) - h.cx) * h.dir * (-1 if i in MIRROR else 1) > 7
            body[ahead & (np.arange(FH)[:, None] < jaw + 8) & ~nd.binary_dilation(at["chest"] | at["hands"], iterations=2)] = 0
        collar = body.copy()
        near = nd.binary_dilation(at["head"], iterations=4) & ((np.arange(FH)[:, None] >= jaw) | (nd.binary_dilation(front, iterations=1) if h.clip in RAISED else False))
        collar[~near] = 0
        low = nearest([at["chest"] | at["hands"], at["legs"]], a[..., 3] > 0) == 1
        if i in DERIVED:
            old = cell(shape, n)
            new = cell(shape, i)
            body, collar = (moved(q, old, new) for q in (body, collar))
            body, collar = clean(body, 40), clean(collar, 3)
            low = moved(low[..., None], old, new)[..., 0]
        top = body.copy()
        top[low] = 0
        leg = body.copy()
        leg[~low] = 0
        shoe = leg.copy()
        behind_hands(leg, body[..., 3] > 0)
        shoe[~nd.binary_dilation(cell(soles, i), iterations=3)] = 0
        for out, q in ((tops, top), (legs, leg), (boots, shoe), (collars, collar)):
            cell(out, i)[:] = q
    return dict(navy_olive=tops, navy_olive_legs=legs, navy_olive_boots=boots, navy_olive_collar=collars)


def heads():
    """Helmet, and gas mask with the hood below it, as Rynn wears them, laid along the head of every picture."""
    a = np.array(Image.open(ART + "soldier_james.png").convert("RGBA"))[HEAD_BOX[1]:HEAD_BOX[3], HEAD_BOX[0]:HEAD_BOX[2]]
    helmet, mask = a.copy(), a.copy()
    helmet[BRIM + len(EAR) + 1:] = 0
    helmet[BRIM:, EAR[0][1]:] = 0
    mask[:BRIM] = 0
    mask[BRIM:BRIM + len(EAR) + 1, :EAR[0][1]] = 0
    cloth = (mask[..., 0].astype(int) + mask[..., 1]) / 2 - mask[..., 2] > 9
    mask[23:][cloth[23:]] = 0  # that is the collar
    mask[23:, :9] = 0
    masks = empty()
    plain = sheet("gas_mask")
    for i, h in HEADS.items():
        if h and (h.dir == 0 or h.back):
            cell(masks, i)[:] = cell(plain, i)
    helmets = empty()
    for i, h in HEADS.items():
        if h is None:
            continue
        if h.dir == 0 and h.clip != "cringe":
            put(cell(helmets, i), drawn(BEHIND if h.back else FRONT, OLIVE), int(round(h.cx)) - 9, h.top - 2)
        elif h.tilt:
            both = [np.array(Image.fromarray(q).rotate(-44, Image.NEAREST, expand=True)) for q in (helmet, mask)]
            ys, xs = np.nonzero(both[0][..., 3])
            Y, X = np.nonzero(h.hair)
            y = int(round(Y.mean() - np.ptp(ys) / 2)) - 1 - ys.min()
            x = int(round(X.mean() - np.ptp(xs) / 2)) + 2 - xs.min()
            put(cell(helmets, i), both[0], x, y)
            put(cell(masks, i), both[1], x, y)
        else:
            f = np.nonzero(h.on[h.top + 1:h.top + 8].any(0))[0]
            way = 1 if h.clip == "cringe" else h.dir
            for out, q in ((helmets, helmet), (masks, mask)):
                if way > 0:
                    put(cell(out, i), q, int(f.max()) - AT[0], h.top - AT[1])
                else:
                    put(cell(out, i), q[:, ::-1], int(f.min()) + AT[0] + 1 - q.shape[1], h.top - AT[1])
    covered = sheet("head_covered")
    for i in range(MANY):  # a bare hand that was drawn with the head
        spot = is_skin(cell(covered, i)) | (cell(covered, i)[..., 3] > 0) & (cell(covered, i)[..., 0] > 120)
        q = cell(masks, i)
        q[spot & (q[..., 3] == 0)] = (*GEAR[2][0], 255)
    return dict(navy_olive_helmet=helmets, navy_olive_mask=masks)


def limb(long, thick, high, paint):
    """A straight piece of an arm with round ends for Arms, as ArmedLook cuts them: `paint(x, v)` gives the colour, x from the
    joint, v from 0 at the upper edge to 1."""
    ends = [t // 2 for t in thick]
    q = np.zeros((high, ends[0] + long + ends[1] + 2, 4), np.uint8)
    for x in range(-ends[0], long + ends[1]):
        t = int(round(thick[0] + (thick[1] - thick[0]) * min(1, max(0, x / long))))
        past = max(-x - .5, x + .5 - long)
        if past > 0:
            t = min(t, 2 * int(round(max(0., (t / 2) ** 2 - past * past) ** .5)))
        for k in range(t):
            edge = k in (0, t - 1) or x in (-ends[0], long + ends[1] - 1)
            q[high // 2 - t // 2 + k, ends[0] + 1 + x] = (*paint(x, k / max(1, t - 1), edge), 255)
    return q


def for_guns(top):
    """What ArmedLook needs, side by side: the upper body of picture 160 without arms, and the arm in pieces: upper arm, forearm
    and, as three colours, the fist."""
    a = cell(top, 160).copy()
    y, x = np.mgrid[0:FH, 0:FW]
    cloth = (a[..., :2].astype(int).sum(-1) / 2 - a[..., 2] > 9) | (a[..., :3] == WHITE).all(-1) | (a[..., :3] == CROSS).all(-1)
    a[(y >= 50) & (x < 38) | (y >= 58) & (x < 44) & cloth | (y >= 65) & (x < 46)] = 0  # the arm behind him
    front = np.interp(np.arange(FH), [31, 34, 40, 48, 50], [60, 64, 67, 69, 70])[:, None]
    raised = (y >= 31) & (y < 50) & (x >= 56) & (cloth | (x > front) | (a[..., 3] == 0))
    a[raised] = 0
    a[raised & (x <= front)] = (*GEAR[0][0], 255)
    a[(x > 70) & (y >= 31)] = 0
    for x0, y0, w, h, ink in ((62, 37, 4, 1, 2), (62, 41, 5, 1, 1), (57, 44, 1, 5, 1), (61, 44, 1, 5, 2), (66, 44, 1, 5, 1), (62, 46, 3, 1, 3)):
        a[y0:y0 + h, x0:x0 + w] = (*GEAR[ink][0], 255)  # pouches
    a[(y > 73) & (x < 44)] = 0
    dark, shade, mid, lit = (c for c, _ in CLOTH)
    black, _, soft, _, shine = (c for c, _ in GEAR)

    def upper(x, v, edge):
        if 3 <= x <= 7 and .25 <= v <= .75:
            row, col = int(round((v - .25) / .5 * 4)), x - 3
            return CROSS if PATCH[row][col] == "r" else WHITE
        if x >= 16:
            return black if edge or x == 16 else shine if x == 19 and .3 < v < .6 else soft
        if edge:
            return dark
        if x in (11, 12) and .5 < v < .8 or x == 1 and v > .6:
            return shade
        return lit if v < .62 else mid if v < .8 else shade

    def fore(x, v, edge):
        if x < 3:
            return black if edge or x == 2 else soft
        if x >= 15:
            return black if edge or x == 15 else soft
        if edge:
            return dark
        if x in (7, 8) and v > .5 or x == 12 and v < .5:
            return shade
        return lit if v < .6 else mid if v < .8 else shade

    out = np.zeros((FH, 2 * FW, 4), np.uint8)
    out[:, :FW] = a
    one = limb(18, (12, 10), 16, upper)
    two = limb(17, (10, 8), 14, fore)
    out[:16, FW:FW + one.shape[1]] = one
    out[20:34, FW:FW + two.shape[1]] = two
    for k, ink in enumerate((shine, soft, black)):
        out[40, FW + k] = (*ink, 255)
    return out


def of_wells(a):
    """His sheet is Rynn's, pixel by pixel, in other colours. He is no medic: his patch has the colour of the sleeve."""
    one, other = (np.array(Image.open(ART + "soldier_%s.png" % n).convert("RGBA")) for n in ("james", "conner"))
    on = one[..., 3] > 0
    key = lambda q: q[..., 0].astype(int) << 16 | q[..., 1].astype(int) << 8 | q[..., 2]
    out = a.copy()
    k, was, new = key(a), key(one), key(other)
    for ink in np.unique(k[a[..., 3] > 0]):
        spot = on & (was == ink)
        if spot.any():
            c = np.bincount(new[spot]).argmax()
            out[(k == ink) & (a[..., 3] > 0), :3] = (c >> 16, c >> 8 & 255, c & 255)
    for ink, to in ((WHITE, (57, 64, 68)), (CROSS, (39, 44, 46))):
        out[(a[..., :3] == ink).all(-1) & (a[..., 3] > 0), :3] = to
    return out


if __name__ == "__main__":
    made = heads()
    lamps(made["navy_olive_helmet"])
    made.update(body_parts())
    made["navy_olive_armed"] = for_guns(made["navy_olive"])
    for name, a in made.items():
        save(a, name)
        save(of_wells(a), name.replace("olive", "grey"))
