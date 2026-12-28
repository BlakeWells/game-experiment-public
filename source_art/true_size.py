"""Brings the sitting, kneeling and working pictures of the people down to the size of their standing ones.
python3 true_size.py <game folder>   Run ONCE on the sheets of commit 5500f72: every run makes them smaller.

A picture isn't resampled, which would smear the pixels. Whole rows and columns are taken out, those that differ least from
their neighbours over all pictures of a clip, so outlines and faces stay and nothing flickers. How many rows go is said for each
part of the body, because the pictures came with a head that was nearly right on legs that were a third too long."""
import sys, json
import numpy as np
from PIL import Image
A = sys.argv[1].rstrip('/') + '/art/'; W, H, C, FLOOR = 128, 140, 12, 138
load = lambda n: np.array(Image.open(A + n + '.png').convert('RGBA'))
def cell(s, i, c=C): return s[i // c * H:i // c * H + H, i % c * W:i % c * W + W]
def pick(cost, a, b, n, gap):
    """The n cheapest of a..b with at least gap between them, by dynamic programming."""
    INF = 1e18; L = b - a; best = np.full((n + 1, L + gap + 1), INF); best[0] = 0; took = np.zeros((n + 1, L + 1), bool)
    for k in range(1, n + 1):
        for i in range(1, L + 1):
            t = cost[a + i - 1] + best[k - 1, max(i - gap, 0)] if i > 0 else INF; o = best[k, i - 1] if i > 1 else INF
            best[k, i] = min(t, o); took[k, i] = t <= o
        best[k, 0] = INF
    out, i, k = [], L, n
    while k:
        if took[k, i]: out.append(a + i - 1); i = max(i - gap, 0); k -= 1
        else: i -= 1
    return out
def cost_of(cells, axis):
    p = np.stack(cells).astype(float); p[..., 3] *= 1.5
    if axis: p = p.swapaxes(1, 2)
    patch = np.any([np.abs(p[..., :3] - c).sum(-1) < 4 for c in ((150, 52, 44), (176, 178, 170))], 0).sum((0, 2)) # the medic's cross stays whole
    d = np.abs(np.diff(p, axis=1)).sum((0, 2, 3)); return np.minimum(np.r_[d, 0], np.r_[0, d]) + .25 * (np.r_[d, 0] + np.r_[0, d]) + 400.0 * patch
def squeeze(sheets, frames, rows, cols, c=C, model=None):
    """rows, cols: [from, to, how many go]. The feet stay on the floor, and the column `keep` (the first of cols) where it is."""
    look = [cell(model if model is not None else sheets[0], i, c) for i in frames]; keep, cols = cols[0], cols[1:]
    ry = sum((pick(cost_of(look, 0), a, b, n, 2 if n * 2 < b - a else 1) for a, b, n in rows if n), [])
    rx = sum((pick(cost_of(look, 1), a, b, n, 2) for a, b, n in cols if n), [])
    left = sum(x < keep for x in rx)
    for s in sheets:
        for i in frames:
            f = np.delete(np.delete(cell(s, i, c), ry, 0), rx, 1); o = np.zeros((H, W, 4), np.uint8)
            o[len(ry):, left:left + f.shape[1]] = f; cell(s, i, c)[:] = o
    return len(ry)

P = load('soldier_pilot')
span = lambda a, n: list(range(a, a + n))
squeeze([P], span(51, 12) + span(63, 2) + span(66, 12) + span(78, 2), [[10, 38, 1], [40, 84, 5], [86, 100, 3], [100, 124, 12], [124, 138, 2]], [54, [20, 42, 4], [42, 72, 3], [72, 104, 4]])
squeeze([P], span(101, 8), [[36, 72, 5], [72, 104, 5], [104, 137, 6]], [70, [8, 42, 5], [42, 84, 6], [84, 126, 5]])
Image.fromarray(P).save(A + 'soldier_pilot.png')

names = ['soldier_james', 'soldier_conner', 'soldier_james_night', 'soldier_conner_night']; S = [load(n) for n in names]
SEAT = [48, [18, 40, 3], [40, 66, 2], [66, 104, 4]]
squeeze(S, span(65, 12) + span(98, 10), [[10, 38, 2], [40, 80, 3], [82, 96, 3], [97, 124, 11], [124, 138, 1]], SEAT)
squeeze(S, span(77, 14), [[8, 34, 2], [36, 78, 3], [80, 94, 3], [94, 122, 11], [122, 138, 1]], SEAT)
squeeze(S, [117], [[70, 134, 7]], [60])
squeeze(S, [118], [[14, 40, 1], [42, 82, 4], [84, 116, 8], [116, 136, 2]], [60, [8, 36, 3], [36, 66, 2]])
squeeze(S, span(119, 19), [[12, 38, 1], [42, 82, 5], [84, 116, 10], [116, 136, 3]], [60, [8, 36, 4], [36, 66, 3]])
squeeze(S, span(191, 8), [[41, 74, 4], [74, 106, 5], [106, 136, 4]], [70, [8, 42, 4], [42, 84, 5], [84, 122, 4]])
for n, s in zip(names, S): Image.fromarray(s).save(A + n + '.png')
for n in ('girl', 'nurse', 'old', 'worker'):
    s = load('refugee_' + n); squeeze([s], span(0, 8), [[68, 98, 11], [98, 134, 3]], [54, [4, 36, 4]], 8); Image.fromarray(s).save(A + f'refugee_{n}.png')
