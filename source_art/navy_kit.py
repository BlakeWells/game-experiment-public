"""The outfit of the pilot for whoever takes it off a body: art/clothes/navy_flight*.png and its vest, boots, gloves and cap,
for the man and the woman in every picture, and the bodies without their uniforms. No generations: the army shirt, work trousers,
boots, vest and gloves are recoloured in the soldiers' own colours, the cap is cut from the pilot's sheet and laid along the head.
Those of Rynn and Wells are drawn: see navy_uniform. Some of what is here is only used from there, and by police_kit.py.

Run it again after new pictures of the survivor (add their clip to heads.py first):  python3 source_art/navy_kit.py
"""
import heapq
from heads import *

ART = C + "../"
BLACK = dict(d=(14, 16, 20), s=(18, 21, 26), b=(29, 31, 36), l=(41, 42, 46), h=(57, 57, 60))
OLIVE = [(43, 44, 32), (67, 65, 47), (77, 75, 53), (91, 88, 63)]
GREY = [(39, 44, 46), (54, 61, 64), (65, 73, 77), (76, 86, 91)]
FLIGHT = [(49, 48, 33), (69, 69, 49), (78, 80, 56), (89, 90, 64)]
TAN = [(66, 44, 26), (109, 70, 41), (130, 97, 63), (173, 129, 90)]
SKIN = {(214, 178, 150), (169, 132, 102), (202, 168, 136), (118, 86, 66)}
SKIN |= {tuple(int(round(k * part)) for k in one) for one in SKIN for part in (.80, .86, .93)}  # the tones of shading.py
BADGE = (208, 212, 214)
RED = (150, 42, 40)
KNEE = (30, 37)  # so far below the belt, along the leg
KNEE_LOW = (17, 24)  # the same with bent knees, where the thigh begins further down
LOW = ("crouch", "sneak", "sneak_turn", "hide_idle", "low_breath")


def light(ink):
    return .3 * ink[..., 0] + .59 * ink[..., 1] + .11 * ink[..., 2]


def recolour(name, ramp, skip=()):
    """Every colour of the sheet becomes one of the ramp, darkest to brightest, by how bright it is."""
    a = sheet(name)
    on = a[..., 3] > 0
    for one in skip:
        on &= ~(a[..., :3] == one).all(-1)
    colours = np.unique(a[on][:, :3], axis=0)
    much = np.array([(a[on][:, :3] == one).all(-1).sum() for one in colours])
    bright = light(colours.astype(float))
    top = bright[much > much.sum() * .02].max()
    low = bright.min()
    out = a.copy()
    for one, b in zip(colours, bright):
        k = min(len(ramp) - 1, int(round((b - low) / max(1., top - low) * (len(ramp) - 1))))
        out[on & (a[..., :3] == one).all(-1)] = (*ramp[k], 255)
    return out


def knees(legs):
    """A pad on each knee, found by going down the leg from the belt, so it bends with it."""
    for i in range(MANY):
        q = cell(legs, i)
        on = q[..., 3] > 0
        if not on.any():
            continue
        ys, xs = np.nonzero(on)
        far = np.full(on.shape, 999.)
        belt = ys.min() + 2
        heap = [(0., y, x) for y, x in zip(ys, xs) if y <= belt]
        for d, y, x in heap:
            far[y, x] = 0
        heapq.heapify(heap)
        while heap:
            d, y, x = heapq.heappop(heap)
            if d > far[y, x]:
                continue
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
                Y, X = y + dy, x + dx
                n = d + (1.41 if dx and dy else 1)
                if 0 <= Y < FH and 0 <= X < FW and on[Y, X] and n < far[Y, X]:
                    far[Y, X] = n
                    heapq.heappush(heap, (n, Y, X))
        from_, to = KNEE_LOW if clip_of(i) in LOW and on.any(1).sum() < 58 else KNEE
        pad = on & (far >= from_) & (far < to)
        parts, many = nd.label(pad)
        for k in range(1, many + 1):
            part = parts == k
            if part.sum() < 14:
                continue
            q[part] = (*BLACK["b"], 255)
            q[part & ((far < from_ + 1.2) | (far >= to - 1.2))] = (*BLACK["s"], 255)
            mid = part & (far >= from_ + 2) & (far < from_ + 4)
            X = np.nonzero(mid)[1]
            if len(X):
                q[mid & (np.arange(FW) >= X.max() - 3) & (np.arange(FW) < X.max())] = (*BLACK["h"], 255)
    return legs


def is_skin(q):
    return (q[..., 3] > 0) & np.any([(q[..., :3] == one).all(-1) for one in SKIN], 0)


def gloved(shirt, neck_too):
    """No bare hand looks out from under a glove. What is close to the head is the neck, which
    is under a hood with a gas mask."""
    for i, h in HEADS.items():
        q = cell(shirt, i)
        bare = is_skin(q)
        if h and not neck_too:
            bare[max(0, h.top + 4):h.top + 34, max(0, int(h.cx) - 13):int(h.cx) + 14] = False
        bright = light(q[..., :3].astype(float))
        for low, high, ink in ((0, 110, "s"), (110, 165, "b"), (165, 256, "l")):
            q[bare & (bright >= low) & (bright < high)] = (*BLACK[ink], 255)
    return shirt


def hooded(helmets):
    """Black cloth over all of the head and neck that the helmet and the gas mask leave free."""
    parts = [sheet(n) for n in ("head", "neck", "army_shirt", "w_army_shirt")]
    mask = sheet("gas_mask")
    for i, h in HEADS.items():
        if h is None:
            continue
        q = cell(helmets, i)
        free = (q[..., 3] == 0) & (cell(mask, i)[..., 3] == 0)
        head = (cell(parts[0], i)[..., 3] > 0) | (cell(parts[1], i)[..., 3] > 0)
        throat = is_skin(cell(parts[2], i)) | is_skin(cell(parts[3], i))
        throat[:max(0, h.top + 14)] = throat[h.top + 34:] = False
        throat[:, :max(0, int(h.cx) - 9)] = throat[:, int(h.cx) + 10:] = False
        cloth = free & (head | throat)
        q[cloth] = (*BLACK["b"], 255)
        rim = cloth & ~nd.binary_erosion(cloth | (q[..., 3] > 0) & ~cloth | (cell(mask, i)[..., 3] > 0))
        q[rim] = (*BLACK["s"], 255)
    return helmets


def raised_hands(caps):
    """Some pictures of the head hold a hand that is up beside it. It wears a glove as well."""
    for name in ("head", "w_head"):
        for i, h in HEADS.items():
            if h and h.clip in ("throw", "chop"):
                hand = cell(sheet(name), i)[..., 3] > 0
                hand[:, max(0, int(h.cx) - 17):int(h.cx) + 18] = False
                cell(caps, i)[hand] = (*BLACK["b"], 255)
    return caps


def carrier(name, medic):
    """The vest in black. Where the police had their name, a patch: a red cross for the medic."""
    a = sheet(name)
    out = recolour(name, [BLACK["d"], BLACK["s"], BLACK["b"], BLACK["l"], BLACK["h"]], [BADGE])
    for i in range(MANY):
        q, was = cell(out, i), cell(a, i)
        spot = (was[..., :3] == BADGE).all(-1) & (was[..., 3] > 0)
        if not spot.any():
            continue
        ys, xs = np.nonzero(spot)
        q[ys.min():ys.max() + 1, xs.min():xs.max() + 1][was[ys.min():ys.max() + 1, xs.min():xs.max() + 1, 3] > 0] = (*BLACK["l"], 255)
        if not medic or i == 160:  # there the arm would leave only its edge: see ArmedLook.FROM
            continue
        x, y = (int(xs.min()) + int(xs.max())) // 2 - 2, int(ys.min()) - 2
        if len(xs) < 4:
            continue
        for Y in range(5):
            for X in range(5):
                if was[y + Y, x + X, 3] > 0:
                    q[y + Y, x + X] = (*(RED if X == 2 and 0 < Y < 4 or Y == 2 and 0 < X < 4 else (206, 206, 198)), 255)
    return out


def cut(name, box, below, ear, gone=()):
    """A piece of the first picture of somebody's sheet: all of it down to the row `below`, and only the ear under that."""
    a = np.array(Image.open(ART + name).convert("RGBA"))[:140, :128]
    piece = a[box[1]:box[3], box[0]:box[2]].copy()
    piece[below - box[1] + 1:, ear - box[0] + 1:] = 0
    return np.delete(piece, [x - box[0] for x in gone], 1)


# From the front, with the light in the middle, and from behind. Letters: o edge, d dark, m middle, b bright, k black.
FRONT = ["......kkkkkkkk......", "....kkmmmkkmmmkk....", "...kdmmmkggkmmmdk...", "..kdmmmmkggkmmmmdk..", "..kdmmmmkkkkmmmmdk..",
         ".kdmmmmmmkkmmmmmmdk.", ".kdmmmmmmmmmmmmmmdk.", ".kdmmmmmmmmmmmmmmdk.", ".kbbbbbbbbbbbbbbbbk.", ".kkkkkkkkkkkkkkkkkk.",
         ".kdk............kdk.", ".kdk............kdk.", ".kdk............kdk.", "..kk............kk.."]
BEHIND = ["......kkkkkkkk......", "....kkmmmmmmmmkk....", "...kdmmmmmmmmmmdk...", "..kdmmmmmmmmmmmmdk..", "..kdmmmmmmmmmmmmdk..",
          ".kdmmmmmmmmmmmmmmdk.", ".kdmmmmmmmmmmmmmmdk.", ".kdmmmmkkkkkkmmmmdk.", ".kdmmmmkddddkmmmmdk.", ".kdmmmmkkkkkkmmmmdk.",
          ".kddmmmmmmmmmmmmddk.", ".kkddddddddddddddkk.", "..kkkkkkkkkkkkkkkk.."]


def drawn(rows, ramp, light_on=True):
    ink = {"k": BLACK["s"], "d": ramp[1], "m": ramp[2], "b": ramp[3], "g": (150, 158, 146) if light_on else ramp[2]}
    q = np.zeros((len(rows), len(rows[0]), 4), np.uint8)
    for y, row in enumerate(rows):
        for x, k in enumerate(row):
            if k != ".":
                q[y, x] = (*ink[k], 255)
    if not light_on:
        lamp = (q[..., :3] == BLACK["s"]).all(-1)
        lamp[:, :8] = lamp[:, 12:] = False
        lamp[0] = lamp[-5:] = False
        q[lamp] = (*ramp[2], 255)
    return q


def put(q, piece, x, y):
    for Y, X in zip(*np.nonzero(piece[..., 3])):
        if 0 <= y + Y < FH and 0 <= x + X < FW:
            q[y + Y, x + X] = piece[Y, X]


def on_heads(side, front, behind, at):
    """`at`: how far left of the front of the hair, and above its top, the piece from the side begins."""
    out = empty()
    for i, h in HEADS.items():
        if h is None:
            continue
        q = cell(out, i)
        if h.back:
            put(q, behind, int(round(h.cx)) - 9, h.top - 2)
        elif h.tilt:
            turned = np.array(Image.fromarray(side).rotate(-44, Image.NEAREST, expand=True))
            ys, xs = np.nonzero(turned[..., 3])
            turned = turned[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
            ys, xs = np.nonzero(h.hair)
            put(q, turned, int(round(xs.mean() - turned.shape[1] / 2)) + 2, int(round(ys.mean() - turned.shape[0] / 2)) - 1)
        elif h.dir == 0:
            put(q, front, int(round(h.cx)) - 9, h.top - 2)
        else:
            f = np.nonzero(h.on[h.top + 1:h.top + 8].any(0))[0]
            if h.dir > 0:
                put(q, side, int(f.max()) - at[0], h.top - at[1])
            else:
                put(q, side[:, ::-1], int(f.min()) + at[0] + 1 - side.shape[1], h.top - at[1])
    return out


def lamps(helmets):
    """Where the lamp on the helmet shines from in every picture."""
    spots = []
    for i in range(COLS * ROWS):
        q = cell(helmets, i)
        lit = (q[..., 3] > 0) & (light(q[..., :3].astype(float)) > 135)
        ys, xs = np.nonzero(lit)
        if not len(xs):  # from behind, or an empty place
            ys, xs = np.nonzero(q[..., 3])
            ys, xs = (ys[:1], xs[:1]) if len(xs) else (np.array([8]), np.array([50]))
        spots.append("Vector2i(%d, %d)" % (round(xs.mean()), round(ys.mean())))
    with open(ART + "../scripts/helmet_spots.gd", "w") as f:
        f.write("class_name HelmetSpots\n## Where the lamp on a soldier's helmet shines from in every picture of the survivor. Made by source_art/navy_uniform.\n\n"
                "const AT: Array[Vector2i] = [\n" + "".join("\t" + ", ".join(spots[k:k + 6]) + ",\n" for k in range(0, len(spots), 6)) + "]\n")


def stripped(who, of, hair, pool):
    """Somebody lying there without the uniform, in a plain undershirt and shorts, in the same blood as before."""
    a = np.zeros((FH, FW, 4), np.uint8)
    for name in ("legs", "feet", "torso", "head", *(["hair_black"] if of else [])):
        c = cell(sheet(of + name), 0)
        a[c[..., 3] > 0] = c[c[..., 3] > 0]
    h = HEADS[0]
    top = np.zeros((FH, FW), bool)
    top[:34 if of else 24] = True
    dark = (a[..., 3] > 0) & (light(a[..., :3].astype(float)) < 62) & top
    for y, x in zip(*np.nonzero(dark)):
        k = .6 + light(a[y, x, :3].astype(float)) / 55
        a[y, x, :3] = [min(255, int(c * k)) for c in hair]
    skin = is_skin(a) | (a[..., 3] > 0) & (a[..., 0] > a[..., 2] + 25)
    a[skin & ~dark, :3] = (a[skin & ~dark, :3] * (.86, .9, .96)).astype(np.uint8)  # no colour left in them
    for x, y, r in ((52, 46, 5), (47, 51, 3), (55, 54, 3)):  # what killed them
        Y, X = np.mgrid[0:FH, 0:FW]
        far = np.hypot(X - x, Y - y) + ((X * 7 + Y * 3) % 5) * .3
        on = a[..., 3] > 0
        a[on & (far < r + 1)] = (112, 30, 30, 255)
        a[on & (far < r - 1.4)] = (70, 16, 20, 255)
    body = np.rot90(a, 1)
    ys, xs = np.nonzero(body[..., 3])
    body = body[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    was = np.array(Image.open(ART + "dead_%s.png" % who).convert("RGBA"))
    red = (was[..., 3] > 0) & (was[..., 0] > 50) & (was[..., 0] > 2.2 * was[..., 1].astype(int)) & (was[..., 0] > 2.2 * was[..., 2].astype(int))
    red[:-9] = False
    high, wide = body.shape[:2]
    out = np.zeros((high + pool, max(wide, was.shape[1]), 4), np.uint8)
    ys, xs = np.nonzero(red)
    down = out.shape[0] - 1 - ys.max()
    for y, x in zip(ys, xs):
        out[y + down, x] = was[y, x]
        for up in range(1, 10):  # it goes on below the body
            if y + down - up >= 0 and out[y + down - up, x, 3] == 0:
                out[y + down - up, x] = was[y, x]
    on = body[..., 3] > 0
    out[:high, :wide][on] = body[on]
    Image.fromarray(out).save(ART + "dead_%s_bare.png" % who)


def pictures():
    """Folded, for the bag and for the floor: the helmet on top of the vest, the trousers and the boots."""
    from PIL import ImageDraw
    for name, ramp, helmet, box in (("olive", OLIVE, "navy_olive_helmet", 22), ("grey", GREY, "navy_grey_helmet", 22), ("flight", FLIGHT, "navy_cap", 24)):
        q = cell(sheet(helmet), 0)[:box]
        ys, xs = np.nonzero(q[..., 3])
        top = Image.fromarray(q[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
        boots = TAN if name == "flight" else [BLACK[k] for k in "dsbl"]
        i = Image.new("RGBA", (38, 38))
        d = ImageDraw.Draw(i)
        d.rounded_rectangle([3, 21, 34, 31], 2, fill=ramp[1])
        d.rectangle([4, 21, 33, 23], fill=ramp[3])
        d.rectangle([4, 26, 33, 26], fill=ramp[0])
        d.rounded_rectangle([5, 15, 32, 22], 2, fill=BLACK["b"])
        d.rectangle([6, 15, 31, 16], fill=BLACK["l"])
        for x in (9, 15, 21, 27):
            d.rectangle([x, 18, x + 3, 21], fill=BLACK["s"])
        for x in (5, 20):
            d.rectangle([x, 31, x + 6, 35], fill=boots[2])
            d.rectangle([x, 34, x + 12, 36], fill=boots[1])
            d.rectangle([x, 37, x + 12, 37], fill=boots[0])
        if name == "olive":
            d.rectangle([26, 24, 30, 28], fill=(206, 206, 198))
            d.rectangle([28, 25, 28, 27], fill=RED)
            d.rectangle([27, 26, 29, 26], fill=RED)
        i.alpha_composite(top, ((38 - top.width) // 2, max(0, 16 - top.height)))
        i.save(C + "icon_navy_%s.png" % name)
        i.crop(i.getbbox()).resize((26, 24), Image.NEAREST).save(C + "floor_navy_%s.png" % name)


if __name__ == "__main__":
    for of in ("", "w_"):
        for name, ramp in (("flight", FLIGHT),):
            save(gloved(recolour(of + "army_shirt", ramp, SKIN), name != "flight"), of + "navy_" + name)
            legs = recolour(of + "cargo", ramp)
            save(legs if name == "flight" else knees(legs), of + "navy_%s_legs" % name)
        save(carrier(of + "police_vest", False), of + "navy_vest")
    ramp = [BLACK["d"], BLACK["s"], BLACK["b"], BLACK["l"]]
    save(recolour("boots", TAN), "navy_boots_tan")
    for of in ("", "w_"):
        save(recolour(of + "work_gloves", ramp), of + "navy_gloves")
    stripped("james", "", (74, 52, 38), 4)
    stripped("conner", "", (122, 92, 58), 3)
    stripped("pilot", "w_", (66, 31, 17), 4)
    pictures()
    side = cut("soldier_pilot.png", (54, 6, 82, 26), 15, 62, (60, 64))
    save(raised_hands(on_heads(side, drawn(FRONT, FLIGHT, False), drawn(BEHIND, FLIGHT, False), (19, 3))), "navy_cap")
