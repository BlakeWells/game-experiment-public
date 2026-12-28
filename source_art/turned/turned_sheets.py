"""The sheets of a dead soldier whom the Father has turned: art/turned_james.png, turned_conner.png and turned_pilot.png, and what is left
of each, art/dead_turned_<name>.png.   python3 turned_sheets.py <game folder>   Can run again.

The raw pictures beside this script came from PixelLab, drawn for Rynn. Wells gets the same in his own colours. Those that begin with p are of
Reyes, who has the same clips. While they
still have the rifle and look like themselves the game uses their ordinary sheets. The places are TurnedSoldier.CLIPS."""
import os, sys
import numpy as np
from collections import Counter, defaultdict
from PIL import Image
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__)) + '/'; ART = sys.argv[1].rstrip('/') + '/art/'
W, H, C, SOLE = 208, 184, 12, 179
load = lambda p: np.array(Image.open(p).convert('RGBA'))
raw = lambda n, *which: [load(f'{HERE}{n}_{i:02}.png') for i in which]

def clean(f, pieces=1):
    """Hard edges, no crumbs and no drops in the air, and whoever stands or lies touches the floor line."""
    f = f.copy(); f[..., 3] = np.where(f[..., 3] > 127, 255, 0)
    lab, n = nd.label(f[..., 3] > 0, np.ones((3, 3))); size = np.bincount(lab.ravel()); size[0] = 0
    keep = np.argsort(size)[::-1][:pieces]; f[~np.isin(lab, keep)] = 0
    dy = SOLE - np.nonzero(f[..., 3].any(1))[0].max(); f = np.roll(f, dy, 0)
    return f

def smaller(f, share):
    """On their back they came out longer than anybody is tall, with a head like a barrel. Takes out whole columns and rows, those that
    differ least from the next one and none beside another, so that lines and teeth stay whole."""
    for axis in (1, 0):
        a = f if axis else f.transpose(1, 0, 2)
        there = np.nonzero(a[..., 3].any(0))[0]; lo, hi = there.min(), there.max()
        cost = np.abs(a[:, lo:hi].astype(int) - a[:, lo + 1:hi + 1]).sum((0, 2)).astype(float)
        out = []
        many = round((hi - lo + 1) * (1 - share)); each = (hi - lo) / max(many, 1)
        for i in range(many): # one out of each stretch, so that nothing shrinks more than the rest
            a0, a1 = int(i * each), max(int(i * each) + 1, int((i + 1) * each))
            free = [k for k in range(a0, a1) if k - 1 not in out] or [a0]
            out.append(min(free, key=lambda k: cost[k]))
        kept = np.delete(a, [lo + k for k in out], 1)
        gone = a.shape[1] - kept.shape[1]; before = gone // 2 if axis else gone
        a = np.concatenate([np.zeros((a.shape[0], before, 4), np.uint8), kept, np.zeros((a.shape[0], gone - before, 4), np.uint8)], 1)
        f = a if axis else a.transpose(1, 0, 2)
    return clean(f, 2)

LIES = .82 # and it gets there bit by bit while it falls
falls = lambda pictures: [smaller(f, 1 - (1 - LIES) * i / 8) if 0 < i < 8 else smaller(f, LIES) if i else f for i, f in enumerate(pictures)]

CLIPS = [
    ('drop', [clean(f, 2) for f in raw('drop', 1, 2)] + [clean(f) for f in raw('drop', 3, 4)]),
    ('turn', [clean(f) for f in raw('t1', 2, 5, 6, 8) + raw('t2', 1, 2, 3, 6) + raw('t3b', 1, 2, 3, 4, 6, 7, 8, 9, 11)]),
    ('stand', [clean(f) for f in raw('cidle', *range(3, 12))]),
    ('stalk', [clean(f) for f in raw('cwalk', *range(2, 10))]),
    ('run', [clean(f) for f in raw('crun', *range(3, 16))]),
    ('bite', [clean(f) for f in raw('cbite', 4, 5, 6, 7, 8, 9, 10)]),
    ('cower', [clean(f) for f in raw('cstun', *range(4, 16))]),
    ('die', falls([clean(f) for f in raw('cdie', *range(5, 17))])),
    ('down', [clean(f) for f in raw('ccrawl', 4, 6)]),
    ('crawl', [clean(f) for f in raw('ccrawl', *range(9, 16))]),
    ('bare', [clean(f) for f in raw('uknock', 0)]),
    ('bare_walk', [clean(f) for f in raw('uwalk', *range(3, 12))]),
    ('bare_knock', [clean(f) for f in raw('uknock', *range(3, 16))]),
]

# Reyes: the open creature is the picture that the designer chose, pidle_00, and all others came from it. As herself she walks as in her own sheet, and the pistol falls out of the drawn hand.
own = load(ART + 'soldier_pilot.png')
def hers(k):
    f = np.zeros((H, W, 4), np.uint8); f[42:182, 40:168] = own[k // 12 * 140:k // 12 * 140 + 140, k % 12 * 128:k % 12 * 128 + 128]
    return clean(f, 2 if k in (30, 31, 32) else 1)
PILOT = [
    ('drop', [hers(k) for k in (31, 29, 27, 0)]),
    ('turn', [clean(f) for f in raw('pt1', 1, 2, 4, 5, 6, 7) + raw('pt2', 5, 7) + raw('pt3', 1, 2, 3, 4, 6, 7, 8, 9, 11)]),
    ('stand', [clean(f) for f in raw('pidle', 0, 2, 4, 6, 7, 8, 9, 10, 12)]),
    ('stalk', [clean(f) for f in raw('pwalk', *range(6, 14))]),
    ('run', [clean(f) for f in raw('prun', *range(2, 15))]),
    ('bite', [clean(f) for f in raw('pbite', 4, 5, 6, 7, 8, 9, 10)]),
    ('cower', [clean(f) for f in raw('pstun', *range(5, 17))]),
    ('die', falls([clean(f) for f in raw('pdie', *range(5, 17))])),
    ('down', [clean(f) for f in raw('pcrawl', 3, 5)]),
    ('crawl', [clean(f) for f in raw('pcrawl', *range(9, 16))]),
    ('bare', [hers(0)]),
    ('bare_walk', [hers(2 + i * 16 // 9) for i in range(9)]),
    ('bare_knock', [clean(f) for f in raw('pknock', *range(3, 16))]),
]
assert [(n, len(f)) for n, f in PILOT] == [(n, len(f)) for n, f in CLIPS]

# Wells: every olive becomes the grey that he wears where Rynn wears that olive.
J, K = load(ART + 'soldier_james.png')[:140], load(ART + 'soldier_conner.png')[:140]
seen = defaultdict(Counter)
on = J[..., 3] > 0
for a, b in zip(map(tuple, J[on][:, :3]), map(tuple, K[on][:, :3])): seen[a][b] += 1
pairs = [(tuple(map(int, a)), b.most_common(1)[0][0]) for a, b in seen.items()]
pairs = [(a, b) for a, b in pairs if max(a) > 40 and a[2] < .8 * a[0] and abs(a[0] - a[1]) < 24 and b[2] >= b[0]]
OLIVE = np.array([a for a, _ in pairs]).astype(int); GREY = np.array([b for _, b in pairs])
def to_wells(f, has_patch):
    f = f.copy(); v = f[..., :3].astype(int); r, g, b = v[..., 0], v[..., 1], v[..., 2]; there = f[..., 3] > 0
    cloth = there & (v.max(-1) > 34) & (b < .8 * v.max(-1)) & (abs(r - g) < 20) & (r < 135)
    near = np.abs(v[:, :, None] - OLIVE[None, None]).sum(-1).argmin(-1); f[cloth, :3] = GREY[near][cloth]
    if has_patch:
        y, x = np.mgrid[0:H, 0:W]; sleeve = (y > 72) & (y < 104) & (x < 98)
        red = there & sleeve & ((r > g + 40) | (v.min(-1) > 110)); f[nd.binary_closing(red, np.ones((3, 3))) & there, :3] = PATCH
    return f
y, x = np.mgrid[0:140, 0:128]; j0, k0 = J[:, :128], K[:, :128]
PATCH = Counter(map(tuple, k0[(j0[..., :3].min(-1) > 130) & (x < 56) & (y > 34) & (y < 60)][:, :3])).most_common(1)[0][0]

at = 0; frames = []
for name, pictures in CLIPS:
    print(f'\t"{name}": [{at}, {len(pictures)}],'); at += len(pictures); frames += [(name, i, f) for i, f in enumerate(pictures)]
for who in ('james', 'conner', 'pilot'):
    if who == 'pilot': frames = [(name, i, f) for name, pictures in PILOT for i, f in enumerate(pictures)]
    s = np.zeros((-(-len(frames) // C) * H, C * W, 4), np.uint8)
    for k, (name, i, f) in enumerate(frames):
        f = f if who != 'conner' else to_wells(f, name.startswith(('bare', 'drop')) or name == 'turn' and i < 14)
        s[k // C * H:k // C * H + H, k % C * W:k % C * W + W] = f
        if name == 'die' and i == 11: Image.fromarray(f).crop(Image.fromarray(f).getbbox()).save(ART + f'dead_turned_{who}.png')
    Image.fromarray(s).save(ART + f'turned_{who}.png'); print(who, s.shape)
