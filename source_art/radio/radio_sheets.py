"""Adds the radio to the sheets of Rynn, Wells and Reyes: standing, walking and seated, talking into it and listening.
python3 radio_sheets.py <game folder>   Can run again: it always writes the same places at the end of the sheets.

The raw pictures beside this script came from PixelLab, 16 for each movement, drawn for Rynn and Reyes only. Wells gets Rynn's
in his own colours, and both get theirs with the goggles down. The places are Soldier.CLIPS and Pilot.HERS."""
import os, sys
from collections import Counter, defaultdict
import numpy as np
from PIL import Image
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__)) + '/'; A = sys.argv[1].rstrip('/') + '/art/soldier_'
W, H, C, SOLE = 128, 140, 12, 137
DARK, METAL = (18, 21, 26), (54, 54, 54)
load = lambda p: np.array(Image.open(p).convert('RGBA'))
def cell(s, i): return s[i // C * H:i // C * H + H, i % C * W:i % C * W + W]
def shift(f, dy, dx=0):
    o = np.zeros_like(f); o[max(dy, 0):H + min(dy, 0), max(dx, 0):W + min(dx, 0)] = f[max(-dy, 0):H - max(dy, 0), max(-dx, 0):W - max(dx, 0)]; return o
def near(f, colors, d=8): return np.any([np.abs(f[..., :3].astype(int) - c).sum(-1) < d for c in colors], 0) & (f[..., 3] > 0)

def clean(f, colors):
    """Hard edges, no crumbs, only colours of the sheet, and the soles on the floor line."""
    f = f.copy(); f[..., 3] = np.where(f[..., 3] > 127, 255, 0)
    lab, n = nd.label(f[..., 3] > 0, np.ones((3, 3))); size = np.bincount(lab.ravel()); size[0] = 0
    f[lab != size.argmax()] = 0
    v = f[..., :3].astype(int); at = np.abs(v[:, :, None] - colors[None, None]).sum(-1).argmin(-1)
    f[..., :3] = colors[at]; f[f[..., 3] == 0] = 0
    return shift(f, SOLE - np.nonzero(f[..., 3].any(1))[0].max())

def antenna(f, raw, box):
    """The antenna came as loose dots: one line from the lowest to the highest of them."""
    x0, y0, x1, y1 = box; on = raw[..., 3] > 60; thin = on & ~nd.binary_opening(on, np.ones((3, 3)))
    m = np.zeros((H, W), bool); m[y0:y1, x0:x1] = thin[y0:y1, x0:x1]
    p = np.argwhere(m)
    if len(p) < 3: return f
    top, low = p[0], p[-1]; n = max(abs(top - low)) + 1
    for y, x in zip(np.linspace(top[0], low[0], n).round().astype(int), np.linspace(top[1], low[1], n).round().astype(int)): f[y, x] = (*DARK, 255)
    return f

def glove_off(f, dy=0):
    """The far hand holds the radio now, so it can't be on the barrel as well: what is dark below the gun goes."""
    f = f.copy(); y, x = np.mgrid[0:H, 0:W]
    dark = (f[..., 3] > 0) & (f[..., :3].max(-1) < 48)
    # the lower edge of the gun, from its magazine to the muzzle
    below = (y - dy > 74 + (x - 78) * 1.36) & (x >= 77) & (x < 92) & (y - dy > 72) & (y - dy < 92)
    f[below & dark] = 0; return f

def night(day, dark, f):
    """The goggles over the eyes, as far as nothing is in front of them."""
    m = (day != dark).any(-1); ys, xs = np.nonzero(m); f0 = f; best = None
    for dy in range(-4, 12):
        for dx in range(-8, 12):
            a = f[ys + dy, xs + dx].astype(int); d = np.abs(a - day[ys, xs]).sum(-1); s = np.minimum(d, 90).sum()
            if best is None or s < best[0]: best = (s, dy, dx, d < 60)
    _, dy, dx, _ = best; f = f.copy(); f[ys + dy, xs + dx] = dark[ys, xs]
    return f

def night_bowed(day, dark, f):
    """The same for a bowed head with a hand on the ear: all of the head in front of that hand is the one with the goggles."""
    best = min(((np.minimum(np.abs(shift(day, dy, dx)[8:36].astype(int) - f[8:36]).sum(-1), 90)[:, 66:92].sum()), dy, dx) for dy in range(-1, 9) for dx in range(-3, 9))
    _, dy, dx = best; g = shift(dark, dy, dx); o = f.copy(); y, x = np.mgrid[0:H, 0:W]
    at = (x >= 67) & (y < 33 + dy); o[at] = 0; o[at] = g[at]; return o

def put(s, i, f):
    lab, n = nd.label(f[..., 3] > 0, np.ones((3, 3))); size = np.bincount(lab.ravel()); size[0] = 0; f = f.copy(); f[size[lab] < 6] = 0
    rows = i // C + 1
    if s.shape[0] < rows * H: s = np.concatenate([s, np.zeros((rows * H - s.shape[0], C * W, 4), np.uint8)])
    cell(s, i)[:] = f; return s
def raw(n, a, k): return [load(f'{HERE}{n}_{i:02}.png') for i in range(a, a + k)]
def colors_of(s): return np.unique(s[s[..., 3] > 0][:, :3], axis=0).astype(int)

J, JN, K, KN, P = (load(A + n + '.png') for n in ('james', 'james_night', 'conner', 'conner_night', 'pilot'))
J, JN, K, KN = (s[:18 * H] for s in (J, JN, K, KN)); P = P[:10 * H]
# Rynn's colours in Wells' picture: by brightness of the neighbourhood there is no doubt, only his patch is something else.
on = (J[..., 3] > 0); seen = defaultdict(Counter)
for a, b in zip(map(tuple, J[on][:, :3]), map(tuple, K[on][:, :3])): seen[a][b] += 1
TO_WELLS = {a: b.most_common(1)[0][0] for a, b in seen.items()}
PATCH = [(176, 178, 170), (150, 52, 44), (158, 163, 153), (104, 51, 49), (94, 38, 36), (125, 32, 27), (82, 27, 27)]
def to_wells(f):
    f = f.copy(); y, x = np.mgrid[0:H, 0:W]
    top = np.nonzero(f[..., 3].any(1))[0][0]
    red = near(f, PATCH, 40); lab, n = nd.label(nd.binary_closing(red, np.ones((3, 3))) & (y > top + 26) & (y < top + 56) & (x < 56), np.ones((3, 3))); o = f.copy()
    for a, b in TO_WELLS.items(): o[(f[..., :3] == a).all(-1) & (f[..., 3] > 0), :3] = b
    for k in range(1, n + 1):
        if 5 < (lab == k).sum() < 150: o[(lab == k) & (f[..., 3] > 0), :3] = PATCH_OF_WELLS
    o[(o[..., :3].min(-1) > 110) & (y > top + 24) & (y < top + 56) & (x < 58), :3] = PATCH_OF_WELLS
    return o
patch = near(cell(J, 0), PATCH, 12); patch[:34] = False; patch[60:] = False; patch[:, 60:] = False
PATCH_OF_WELLS = Counter(map(tuple, cell(K, 0)[patch][:, :3])).most_common(1)[0][0]

cj = colors_of(J); cp = colors_of(P)
stand, sit = cell(J, 0), cell(J, 89)
talk = [glove_off(antenna(clean(f, cj), f, (84, 10, 108, 46))) for f in raw('jt1', 1, 14)]
ear = [clean(f, cj) for f in raw('jl3', 1, 12)]
def walking(upper):
    """His legs and gun go on as always, everything above the belt is that of somebody who stands."""
    out = []
    for i in range(10):
        w = cell(J, 2 + i); f = upper[6 + i % 8] if len(upper) == 14 else upper[4 + i % 8]
        dy = min((np.abs(shift(w, -d)[4:66].astype(int) - stand[4:66]).sum(), d) for d in range(-2, 6))[1]
        u = shift(f, dy); cut = 66 + dy; o = w.copy(); o[:cut] = u[:cut]
        out.append(glove_off(o, dy) if len(upper) == 14 else o)
    return out
seat_talk = [antenna(clean(f, cj), f, (84, 30, 112, 74)) for f in raw('sjt2', 2, 13)]
seat_ear = [clean(f, cj) for f in raw('sjl1', 1, 11)]
AT = 216
for i, f in enumerate(talk + ear + walking(talk) + walking(ear) + seat_talk + seat_ear):
    is_seated = i >= 46; day, dark = (sit, cell(JN, 89)) if is_seated else (stand, cell(JN, 0)); w = to_wells(f)
    over = night_bowed if 15 <= i < 26 or 36 <= i < 46 else night
    J = put(J, AT + i, f); JN = put(JN, AT + i, over(day, dark, f)); K = put(K, AT + i, w)
    KN = put(KN, AT + i, over(cell(K, 89 if is_seated else 0), cell(KN, 89 if is_seated else 0), w))

def hers(f, box):
    """Her radio came out reddish, like the belt."""
    g = antenna(clean(f, cp), f, box); y, x = np.mgrid[0:H, 0:W]; v = g[..., :3].astype(int)
    red = (g[..., 3] > 0) & (v[..., 0] - v[..., 2] > 14) & (v.max(-1) < 90) & (x >= 72) & (y < 88)
    g[red, :3] = DARK; return g
AT = 120
for i, f in enumerate([hers(f, (76, 4, 112, 42) if i > 2 else (0, 0, 1, 1)) for i, f in enumerate(raw('pt1', 2, 14))] + [clean(f, cp) for f in raw('pl5', 3, 13)]
        + [hers(f, (66, 10, 116, 42) if i > 1 else (0, 0, 1, 1)) for i, f in enumerate(raw('spt1', 1, 12))] + [clean(f, cp) for f in raw('spl1', 1, 10)]):
    P = put(P, AT + i, f)
for n, s in zip(('james', 'james_night', 'conner', 'conner_night', 'pilot'), (J, JN, K, KN, P)): Image.fromarray(s).save(A + n + '.png'); print(n, s.shape)
