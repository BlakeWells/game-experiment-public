"""The police backpack (the designer's pick of three, "Slim black") and the military duffel bag on every pose: python3 source_art/police_pack.py
It is drawn twice, from its side and from behind, and laid along the spine of each picture. What sticks out behind the back
goes in a sheet of its own (*_behind), which Wardrobe puts below the body. The straps and the pack seen from behind go on top."""
from heads import *

INK = (18, 21, 26)
BLACK = [INK, (29, 31, 35), (39, 41, 46), (53, 55, 60)]
OLIVE = [(47, 50, 36), (66, 71, 48), (86, 92, 62), (106, 112, 77)]
WHITE, GREY = (196, 201, 206), (120, 126, 134)
# POLICE, nineteen columns wide.
SIGN = ["111.111.1..1.11.111",
        "1.1.1.1.1..1.1..1..",
        "111.1.1.1..1.1..11.",
        "1...1.1.1..1.1..1..",
        "1...111.11.1.11.111"]
# How deep and high it is from the side, how wide from behind.
KINDS = {
    "police_pack": dict(deep=12, high=29, wide=21),
    "duffel": dict(deep=16, high=16, wide=31, down=15),  # a roll across the back, from the side its round end
}
NECK = 20  # so far below the top of the hair the pack begins
BACK = 8  # so far behind the middle of the neck
STILL = 7.0  # less than so many degrees is no lean


def plate(wide, high, round_=3):
    y, x = np.mgrid[0:high, 0:wide]
    on = np.ones((high, wide), bool)
    for cy, cx in ((round_, round_), (round_, wide - 1 - round_), (high - 1 - round_, round_), (high - 1 - round_, wide - 1 - round_)):
        out = ((y < round_) if cy == round_ else (y > cy)) & ((x < round_) if cx == round_ else (x > cx))
        on &= ~(out & ((y - cy) ** 2 + (x - cx) ** 2 > (round_ + .3) ** 2))
    return on


def paint(a, x0, y0, x1, y1, ink):
    a[y0:y1 + 1, x0:x1 + 1] = (*ink, 255)


def pocket(a, x0, y0, x1, y1, ramp=BLACK):
    """A pouch with a dark line round it, a lit top and a flap."""
    paint(a, x0, y0, x1, y1, ramp[0])
    paint(a, x0 + 1, y0 + 1, x1 - 1, y1 - 1, ramp[1])
    paint(a, x0 + 1, y0 + 1, x1 - 1, y0 + 2, ramp[2])
    paint(a, x0 + 1, y0 + 1, x1 - 2, y0 + 1, ramp[3])


def roll(w, h, ramp, bands=()):
    """The duffel bag: lit from above, with a band round it at each end."""
    a = np.zeros((h, w, 4), np.uint8)
    y, x = np.mgrid[0:h, 0:w]
    u, v = abs(x - (w - 1) / 2) / (w / 2), (y - (h - 1) / 2) / (h / 2)
    on = u ** 3 + abs(v) ** 2.4 <= 1
    for tone, here in ((2, on), (3, on & (v < -.45)), (1, on & (v > .4))):
        a[here] = (*ramp[tone], 255)
    for at in bands:
        a[on & (abs(x - at) < 1)] = (*ramp[0], 255)
    return a


def from_side(kind):
    """Column 0 is at the back of whoever wears it, the last one is furthest behind."""
    if kind == "duffel":
        a = roll(16, 16, OLIVE)
        inner = roll(10, 10, [OLIVE[0], OLIVE[1], OLIVE[1], OLIVE[2]])
        a[3:13, 3:13][inner[..., 3] > 0] = inner[inner[..., 3] > 0]
        a[7:9, 6:10] = (*OLIVE[0], 255)  # the grip
        return a
    w, h = KINDS[kind]["deep"], KINDS[kind]["high"]
    a = np.zeros((h, w, 4), np.uint8)
    a[plate(w, h, 4)] = (*BLACK[1], 255)
    paint(a, 3, 0, w - 5, 1, BLACK[3])
    paint(a, 2, 2, w - 3, 3, BLACK[2])
    a[4:h - 3, w - 3] = (*BLACK[2], 255)
    paint(a, 0, 10, w - 1, 10, BLACK[0])
    pocket(a, w - 7, 15, w - 1, h - 3)
    paint(a, w - 6, 20, w - 1, 20, WHITE)
    paint(a, w - 6, 21, w - 1, 21, GREY)
    a[~plate(w, h, 4)] = 0
    return a


def from_behind(kind):
    if kind == "duffel":
        return roll(31, 16, OLIVE, (7, 23))
    w, h = KINDS[kind]["wide"], KINDS[kind]["high"]
    a = np.zeros((h, w, 4), np.uint8)
    a[plate(w, h, 4)] = (*BLACK[1], 255)
    paint(a, 4, 0, w - 5, 0, BLACK[3])
    paint(a, 2, 1, w - 3, 3, BLACK[2])
    paint(a, 1, 4, 1, h - 4, BLACK[2])
    paint(a, w - 2, 4, w - 2, h - 4, BLACK[0])
    paint(a, 1, 14, w - 2, 14, BLACK[0])
    pocket(a, 2, 16, w - 3, h - 3)
    paint(a, 3, 21, w - 4, 21, WHITE)
    paint(a, 3, 22, w - 4, 22, GREY)
    paint(a, 0, 5, w - 1, 11, WHITE)
    for y, line in enumerate(SIGN):
        for x, c in enumerate(line):
            if c == "1":
                a[6 + y, 1 + x] = (*INK, 255)
    a[~plate(w, h, 4)] = 0
    return a


def lay(picture, at, spine, across, first):
    """The picture turned: `at` is where its row 0 and the spine meet, `across` is where its columns go."""
    out = np.zeros((FH, FW, 4), np.uint8)
    y, x = np.mgrid[0:FH, 0:FW]
    dx, dy = x - at[0], y - at[1]
    row = np.floor(dx * spine[0] + dy * spine[1] + .5).astype(int)
    col = np.floor(dx * across[0] + dy * across[1] - first + .5).astype(int)
    on = (row >= 0) & (row < picture.shape[0]) & (col >= 0) & (col < picture.shape[1])
    out[on] = picture[row[on], col[on]]
    full = out[..., 3] > 0
    ring = nd.binary_dilation(full) & ~full
    out[ring] = (*INK, 255)
    return out


def spine_of(i, h, vest):
    ys, xs = np.nonzero(vest)
    low = ys.max()
    foot = np.array([(xs[ys > low - 7].min() + xs[ys > low - 7].max()) / 2, low])
    top = np.array([h.cx, h.top + 25.])
    d = foot - top
    lean = np.degrees(np.arctan2(d[0], d[1]))
    return top, foot, lean


def bent(over, up):
    """Bowed so low that the hair says nothing about the neck: the pack lies on the back."""
    return lambda lean, at, d, view: (-over, up, 1, "side")


def half_away(lean, at, d, view):
    return lean, (at[0] + 5, at[1]), 1, "half"


def turning(lean, at, d, view):
    return lean, (at[0] - 3, at[1]), d, "back"


FIXES = {149: bent(38, (62, 43)), 150: bent(50, (64, 55)), **{i: bent(58, (66, i - 92)) for i in range(151, 155)},
         111: half_away, 112: half_away, 113: turning}


def places(of=""):
    chest, vests = sheet(of + "police_shirt"), sheet(of + "police_vest")
    for i, h in HEADS.items():
        if h is None:
            continue
        vest = cell(vests, i)[..., 3] > 0
        if vest.sum() < 30:
            continue
        top, foot, lean = spine_of(i, h, vest)
        yield i, h, vest, (cell(chest, i)[..., 3] > 0) & ~vest, top, foot, lean


def make(kind, of=""):
    k = KINDS[kind]
    side, rear = from_side(kind), from_behind(kind)
    behind, over = empty(), empty()
    for i, h, vest, arms, top, foot, lean in places(of):
        lean, at, d, view = FIXES.get(i, lambda *a: a)(*((0. if abs(lean) < STILL else lean), (h.cx, h.top + NECK), h.dir, "back" if h.back else "side" if h.dir else "front"))
        s = np.array([np.sin(np.radians(lean)), np.cos(np.radians(lean))])
        at = np.array(at) + s * k.get("down", 0)
        if view == "side":
            b = np.array([-s[1], s[0]]) * d
            cell(behind, i)[:] = lay(side, at, s, b, BACK)
        elif view == "half":
            full = lay(side, at, s, np.array([-s[1], s[0]]), BACK)
            full[arms] = 0
            cell(over, i)[:] = full
        else:
            b = np.array([s[1], -s[0]])
            full = lay(rear, at, s, b, -rear.shape[1] / 2)
            if view == "back":
                if i < 114:
                    full[arms] = 0
                cell(over, i)[:] = full
            else:
                cell(behind, i)[:] = full
        if view in ("side", "front"):
            (sling if kind == "duffel" else strap)(cell(over, i), vest, h, d, view)
        elif kind == "duffel":
            under = empty_cell()
            sling(under, vest, h, -1, view)
            q = cell(over, i)
            q[q[..., 3] == 0] = under[q[..., 3] == 0]
    return behind, over


def empty_cell():
    return np.zeros((FH, FW, 4), np.uint8)


def sling(q, vest, h, d, view):
    """One strap across the chest, from the shoulder in front down to the back."""
    ys, xs = np.nonzero(vest)
    ahead = -1 if view == "side" and d < 0 else 1
    a, b = (xs.max() - 4, xs.min()) if ahead > 0 else (xs.min() + 4, xs.max())
    top, low = ys.min(), ys.min() + 27
    for y in range(top, min(low, FH)):
        x = round(a + (b - a) * (y - top) / (low - top))
        for k, ink in enumerate((OLIVE[0], OLIVE[2], OLIVE[1], OLIVE[0])):
            if 0 <= x - 1 + k < FW and vest[y, x - 1 + k]:
                q[y, x - 1 + k] = (*ink, 255)


def strap(q, vest, h, d, view):
    """Down from the shoulder to below the arm."""
    ys, xs = np.nonzero(vest)
    first = ys.min()
    for side in ((-1, 1) if view == "front" else (-d,)):
        for y in range(first, first + 21):
            row = np.nonzero(vest[y])[0] if y < FH else []
            if len(row) < 5:
                continue
            x = (row.min() + 2 if side < 0 else row.max() - 3)
            for k, ink in enumerate((BLACK[0], BLACK[3], BLACK[2], BLACK[0])):
                X = x - 1 + k
                if 0 <= X < FW and vest[y, X]:
                    q[y, X] = (*ink, 255)


def pictures():
    """The police backpack in the bag and on the floor, with a handle on top. Those of the duffel bag are in belt_and_duffel.py."""
    pack = from_behind("police_pack")
    h, w = pack.shape[:2]
    big = np.zeros((h + 6, w + 2, 4), np.uint8)
    paint(big, w // 2 - 3, 1, w // 2 + 4, 5, BLACK[2])
    big[3:5, w // 2 - 1:w // 2 + 3] = 0
    big[5:5 + h, 1:1 + w][pack[..., 3] > 0] = pack[pack[..., 3] > 0]
    full = big[..., 3] > 0
    big[nd.binary_dilation(full) & ~full] = (*INK, 255)
    save(big, "icon_police_pack")
    save(big, "floor_police_pack")


if __name__ == "__main__":
    for kind in KINDS:
        for of in ("", "w_"):
            behind, over = make(kind, of)
            save(behind, of + kind + "_behind")
            save(over, of + kind)
    pictures()
