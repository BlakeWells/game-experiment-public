"""The things on the construction site, as flat blocks at true size (one pixel of the game each), seen strictly from the front.

python3 source_art/construction/pieces.py draw   writes the block sheets to /tmp/site
python3 source_art/construction/pieces.py make   sends each sheet to PixelLab (one generation each)
python3 source_art/construction/pieces.py cut    cuts the answers into art/site_*.png
The style is the one the designer picked: clean and flat, no outlines, few colours.
"""
import base64, io, json, os, sys, urllib.request
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__)) + "/"
ART = HERE + "../../art/"
OUT = "/tmp/site/"
W, H = 400, 176
C = dict(steel="8f9aa6", steel2="77828e", steel3="aab4bd", dark="1b1f26", dark2="2b313a", grey="565f6a", wood="8a6146", wood2="6d4a36",
    woodl="a3765a", ply="b08a62", ply2="8e6c4a", yellow="c49a3c", yellow2="96742c", orange="b8683a", orange2="8c4c2a", white="c9c8c0", white2="a9aaa4",
    paper="b8a988", paper2="97886a", brick="8c5444", brick2="6f4135", blue="4a6a80", blue2="37505f", red="93453a", red2="6c322b", pink="b98a86", pink2="98706d", green="5f7160", glass="7f98a0", glass2="9db3b8", concrete="8b8d8a", concrete2="6d706e")
hx = lambda c: tuple(int(C.get(c, c)[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


class P:
    def __init__(s, w, h): s.i = Image.new("RGBA", (w, h), (0, 0, 0, 0)); s.d = ImageDraw.Draw(s.i)
    def b(s, x0, y0, x1, y1, c, e=None): s.d.rectangle((x0, y0, x1 - 1, y1 - 1), fill=hx(c), outline=hx(e) if e else None)
    def e(s, x0, y0, x1, y1, c): s.d.ellipse((x0, y0, x1 - 1, y1 - 1), fill=hx(c))
    def p(s, pts, c): s.d.polygon(pts, fill=hx(c))
    def l(s, x0, y0, x1, y1, c, w=2): s.d.line((x0, y0, x1, y1), fill=hx(c), width=w)


D = {}
def piece(w, h):
    def f(g): D[g.__name__] = (w, h, g); return g
    return f


@piece(128, 168)
def scaffold(s):
    for x in (4, 118): s.b(x, 0, x + 5, 164, "steel"); s.b(x, 0, x + 1, 164, "steel3"); s.b(x - 3, 164, x + 8, 168, "dark2")
    s.l(8, 150, 120, 84, "steel2", 3); s.l(8, 84, 120, 150, "steel2", 3); s.l(8, 68, 120, 8, "steel2", 3)
    for y in (70, 156): s.b(4, y, 124, y + 3, "steel")
    s.b(0, 74, 128, 81, "ply", "ply2"); s.b(43, 74, 44, 81, "ply2"); s.b(86, 74, 87, 81, "ply2")
    for y in (18, 40): s.b(4, y, 124, y + 3, "steel")
@piece(78, 92)
def mixer(s):
    s.p([(16, 50), (22, 14), (52, 4), (68, 34), (44, 60)], "orange"); s.p([(22, 14), (52, 4), (56, 11), (24, 23)], "orange2"); s.e(48, 2, 72, 38, "dark2"); s.e(52, 7, 69, 34, "dark")
    s.b(8, 46, 40, 74, "yellow", "yellow2"); s.b(13, 52, 34, 56, "yellow2"); s.b(6, 74, 72, 78, "grey"); s.l(46, 58, 66, 90, "grey", 4); s.l(18, 76, 12, 90, "grey", 4); s.e(6, 72, 28, 92, "dark"); s.e(13, 79, 21, 87, "steel2")
@piece(112, 48)
def drywall(s):
    for i in range(7): y = 36 - i * 5; s.b(2 + i % 2 * 3, y, 108 + i % 2 * 3, y + 4, "white"); s.b(2 + i % 2 * 3, y + 4, 108 + i % 2 * 3, y + 5, "white2")
    s.b(8, 41, 22, 48, "wood"); s.b(48, 41, 62, 48, "wood"); s.b(90, 41, 104, 48, "wood")
@piece(98, 66)
def cement(s):
    for j, n in enumerate((3, 3, 2)):
        for i in range(n): x = 6 + i * 29 + (14 if n == 2 else 0); y = 42 - j * 15; s.b(x, y, x + 28, y + 14, "paper", "paper2"); s.b(x + 7, y + 4, x + 21, y + 9, "blue" if (i + j) % 2 else "red")
    s.b(0, 56, 98, 59, "wood"); s.b(4, 59, 16, 66, "wood2"); s.b(42, 59, 56, 66, "wood2"); s.b(82, 59, 94, 66, "wood2")
@piece(86, 60)
def bricks(s):
    for j in range(6):
        for i in range(6): x = 4 + i * 14 - (j % 2) * 5; s.b(max(x, 3), 44 - j * 8 + 0, min(x + 13, 83), 51 - j * 8, "brick" if (i * 3 + j) % 4 else "brick2")
    s.b(0, 51, 86, 54, "wood"); s.b(4, 54, 14, 60, "wood2"); s.b(38, 54, 48, 60, "wood2"); s.b(72, 54, 82, 60, "wood2")
@piece(98, 56)
def barrow(s):
    s.p([(18, 8), (82, 8), (68, 34), (34, 34)], "green"); s.p([(18, 8), (82, 8), (80, 12), (20, 12)], "steel2"); s.p([(28, 8), (44, 0), (62, 2), (74, 8)], "concrete"); s.l(66, 26, 98, 16, "wood", 4); s.l(34, 34, 16, 44, "grey", 3); s.l(66, 34, 72, 56, "grey", 4); s.e(2, 32, 26, 56, "dark"); s.e(10, 40, 18, 48, "steel2")
@piece(130, 84)
def skip(s):
    s.p([(0, 18), (130, 18), (114, 80), (16, 80)], "yellow"); s.b(0, 14, 130, 20, "yellow2"); s.p([(20, 14), (34, 2), (58, 8), (76, 0), (98, 6), (112, 14)], "concrete2"); s.b(44, 4, 70, 12, "white2"); s.l(82, 14, 108, 0, "wood", 4)
    for x in (30, 62, 94): s.b(x, 22, x + 5, 80, "yellow2")
    s.b(20, 80, 34, 84, "dark"); s.b(96, 80, 110, 84, "dark")
@piece(124, 78)
def plan_table(s):
    s.b(0, 28, 124, 33, "ply", "ply2"); s.l(12, 33, 4, 78, "wood", 4); s.l(20, 33, 30, 78, "wood", 4); s.l(104, 33, 96, 78, "wood", 4); s.l(112, 33, 120, 78, "wood", 4); s.b(10, 56, 28, 59, "wood2"); s.b(98, 56, 116, 59, "wood2")
    s.b(20, 22, 84, 28, "blue"); s.b(24, 24, 78, 25, "glass2"); s.b(88, 18, 118, 28, "white", "white2"); s.e(92, 6, 114, 22, "yellow"); s.b(90, 16, 118, 19, "yellow2"); s.b(34, 12, 42, 22, "red")
@piece(84, 150)
def site_toilet(s):
    s.b(4, 8, 80, 144, "blue", "blue2"); s.p([(0, 10), (8, 0), (76, 0), (84, 10)], "white2"); s.b(14, 18, 70, 140, "blue2"); s.b(16, 20, 68, 138, "5a7c92"); s.b(20, 26, 64, 34, "blue2"); s.b(58, 78, 64, 90, "dark"); s.b(26, 50, 48, 66, "white"); s.b(0, 144, 84, 150, "dark2")
@piece(132, 36)
def rebar(s):
    for y, x0, x1, c in ((26, 0, 128, "red2"), (21, 4, 132, "brick"), (16, 2, 126, "red2"), (11, 8, 130, "brick"), (6, 10, 120, "red2")): s.b(x0, y, x1, y + 4, c)
    s.b(24, 4, 29, 32, "steel2"); s.b(98, 4, 103, 32, "steel2"); s.b(14, 30, 26, 36, "wood2"); s.b(104, 30, 116, 36, "wood2")
@piece(94, 76)
def table_saw(s):
    s.b(0, 26, 94, 32, "steel3"); s.b(0, 31, 94, 33, "steel2"); s.b(14, 33, 80, 58, "yellow", "yellow2"); s.b(22, 40, 40, 50, "dark2"); s.e(62, 38, 74, 50, "dark"); s.l(16, 58, 6, 76, "grey", 4); s.l(78, 58, 88, 76, "grey", 4); s.p([(34, 26), (38, 12), (48, 6), (58, 12), (62, 26)], "steel"); s.b(66, 16, 90, 26, "ply", "ply2")
@piece(76, 58)
def buckets(s):
    for x, y, c in ((0, 34, "white"), (26, 34, "white2"), (52, 34, "white"), (13, 10, "white"), (39, 10, "orange")): s.p([(x, y), (x + 24, y), (x + 21, y + 24), (x + 3, y + 24)], c); s.b(x - 0, y, x + 24, y + 3, "grey"); s.b(x + 6, y + 9, x + 18, y + 17, "blue" if c != "orange" else "orange2")
@piece(96, 66)
def insulation(s):
    for x, y in ((0, 34), (32, 34), (64, 34), (16, 3), (48, 3)): s.e(x, y, x + 32, y + 32, "pink"); s.e(x + 6, y + 6, x + 26, y + 26, "pink2"); s.e(x + 12, y + 12, x + 20, y + 20, "red2")
@piece(56, 92)
def gas_bottles(s):
    for x, c in ((2, "red"), (30, "blue")): s.b(x, 22, x + 23, 88, c); s.e(x, 12, x + 23, 34, c); s.b(x + 8, 4, x + 15, 16, "steel2"); s.b(x + 4, 2, x + 19, 6, "dark2"); s.b(x, 48, x + 23, 54, "white2")
    s.b(0, 62, 56, 65, "steel3"); s.b(0, 88, 56, 92, "dark2")
@piece(84, 104)
def site_hooks(s):
    s.b(0, 0, 84, 6, "ply", "ply2")
    for x, c in ((6, "yellow"), (32, "white"), (60, "orange")): s.e(x, 4, x + 20, 22, c); s.b(x - 2, 14, x + 22, 17, c)
    for x, c, l in ((4, "orange", 48), (31, "yellow", 54), (58, "orange", 44)): s.p([(x + 4, 24), (x + 20, 24), (x + 24, 34), (x + 24, 24 + l), (x, 24 + l), (x, 34)], c); s.b(x + 3, 24, x + 7, 24 + l, "white"); s.b(x + 17, 24, x + 21, 24 + l, "white"); s.b(x, 46, x + 24, 50, "white")
    s.b(6, 92, 26, 104, "dark"); s.b(34, 92, 56, 104, "wood2")
@piece(118, 118)
def panes(s):
    s.p([(6, 112), (14, 0), (108, 0), (116, 112)], "wood"); s.p([(12, 106), (19, 6), (102, 6), (109, 106)], "glass"); s.p([(24, 100), (52, 6), (68, 6), (40, 100)], "glass2"); s.b(0, 106, 118, 112, "wood2"); s.b(8, 112, 24, 118, "wood2"); s.b(94, 112, 110, 118, "wood2"); s.b(58, 6, 61, 106, "wood")
@piece(92, 58)
def compressor(s):
    s.e(6, 20, 86, 50, "red"); s.b(18, 20, 74, 50, "red"); s.b(22, 6, 52, 20, "dark2"); s.b(56, 10, 70, 20, "steel2"); s.b(6, 34, 86, 37, "red2"); s.e(14, 38, 34, 58, "dark"); s.e(20, 44, 28, 52, "steel2"); s.b(72, 46, 77, 58, "grey"); s.l(80, 30, 91, 8, "grey", 3); s.b(28, 0, 46, 6, "steel2")
@piece(104, 44)
def cones(s):
    for x in (0, 78): s.p([(x + 10, 2), (x + 15, 2), (x + 22, 38), (x + 3, 38)], "orange"); s.b(x + 6, 14, x + 19, 22, "white"); s.b(x, 38, x + 26, 44, "orange2")
    s.b(24, 10, 80, 18, "red")
    for x in range(30, 80, 16): s.p([(x, 10), (x + 8, 10), (x + 4, 18), (x - 4, 18)], "white")
@piece(66, 40)
def rubble_pile(s):
    s.p([(0, 40), (10, 26), (22, 20), (32, 8), (46, 14), (56, 28), (66, 40)], "concrete2"); s.b(12, 24, 28, 34, "concrete"); s.b(34, 14, 48, 24, "concrete"); s.b(38, 28, 54, 38, "brick"); s.l(20, 20, 6, 4, "red2", 2); s.l(44, 12, 60, 0, "red2", 2)


SHEETS = [("scaffold", "site_toilet", "panes"), ("mixer", "barrow", "cement", "bricks"), ("skip", "plan_table", "table_saw"), ("drywall", "rebar", "insulation"), ("buckets", "gas_bottles", "site_hooks", "compressor"), ("cones", "rubble_pile")]
WHAT = ["steel scaffold tower with plywood platform, blue portable toilet cabin, wooden frame with new window panes", "orange cement mixer, green wheelbarrow with concrete, pallet of cement bags, pallet of bricks",
    "yellow rubble skip full of debris, trestle table with blueprints and a yellow helmet, yellow table saw", "stack of white plasterboard sheets, bundle of rusty steel rebar, pink insulation rolls",
    "stack of plastic buckets, red and blue gas bottles, hooks with helmets and orange safety vests, red air compressor", "two orange traffic cones with a striped red and white bar, pile of concrete rubble with bent rebar"]


def sheet(i):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); at = {}
    names = SHEETS[i]; gap = (W - sum(D[n][0] for n in names)) // (len(names) + 1); x = gap
    for n in names:
        w, h, g = D[n]; s = P(w, h); g(s); im.paste(s.i, (x, H - 4 - h)); at[n] = (x, H - 4 - h, w, h); x += w + gap
    return im, at


def b64(im): f = io.BytesIO(); im.save(f, "PNG"); return {"type": "base64", "base64": base64.b64encode(f.getvalue()).decode(), "format": "png"}


def make(i, seed=1):
    ask = dict(description=WHAT[i] + ", clean minimalist, flat straight front view, plain smooth surfaces with very few colours, muted realistic colours, construction site, side-scrolling game props, no floor, no shadow, pixel art",
        image_size={"width": W, "height": H}, no_background=True, outline="lineless", shading="flat shading", detail="low detail", view="side", init_image=b64(sheet(i)[0]), init_image_strength=200,
        color_image=b64(Image.open(HERE + "palette2.png").convert("RGB")), seed=seed)
    q = urllib.request.Request("https://api.pixellab.ai/v2/create-image-pixflux", json.dumps(ask).encode(), {"Content-Type": "application/json", "Authorization": "Bearer dummy"})
    got = json.load(urllib.request.urlopen(q, timeout=300))
    im = got.get("image") or got["data"]["image"]
    open(OUT + f"made_{i}.png", "wb").write(base64.b64decode(im["base64"].split(",")[-1]))


def cut(i):
    blocks, at = sheet(i); a = np.array(Image.open(OUT + f"made_{i}.png").convert("RGBA"))
    shape = np.array(blocks)[..., 3] > 0; wide = nd.binary_dilation(shape, iterations=1); x = at.get("scaffold", (0, 0, 0, 0))
    wide[:, :x[0] + x[2]] &= shape[:, :x[0] + x[2]] | (x[2] == 0) # one must see through the scaffold
    a[~wide] = 0
    a[..., 3] = (a[..., 3] > 127) * 255
    lab, _ = nd.label(a[..., 3] > 0, np.ones((3, 3))); z = np.bincount(lab.ravel()); z[0] = 0; a[z[lab] < 30] = 0
    c = a[..., :3].astype(float); g = c.mean(2, keepdims=True); a[..., :3] = ((g + (c - g) * .85) * .94).clip(0, 255)
    for n, (x, y, w, h) in at.items():
        p = a[y - 1:y + h + 1, x - 1:x + w + 1]; on = np.argwhere(p[..., 3] > 0); (t, l), (b, r) = on.min(0), on.max(0)
        Image.fromarray(p[t:b + 1, l:r + 1]).save(ART + ("site_" + n.removeprefix("site_")) + ".png")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); which = [int(k) for k in sys.argv[2:]] or range(len(SHEETS))
    if sys.argv[1] == "draw": [sheet(i)[0].save(OUT + f"block_{i}.png") for i in which]
    if sys.argv[1] == "make":
        from concurrent.futures import ThreadPoolExecutor
        with ThreadPoolExecutor(6) as e: list(e.map(make, which))
    if sys.argv[1] == "cut": [cut(i) for i in which]
