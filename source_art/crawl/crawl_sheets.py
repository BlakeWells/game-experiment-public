"""Adds going down on all fours and crawling to the sheets of Rynn, Wells and Reyes.
python3 crawl_sheets.py <game folder>   Can run again. Run it after ../radio/radio_sheets.py, which cuts off what comes behind its own.

The raw pictures beside this script came from PixelLab, for Rynn and Reyes only. Wells gets Rynn's in his own colours, and both
get theirs with the goggles down. Hers look to the left and are turned round. The places are "down" and "crawl" in Soldier.CLIPS and Pilot.HERS."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)) + '/'
exec(open(HERE + '../radio/radio_sheets.py').read().split('\ncj = ')[0]) # its tools, without what it draws
HERE = os.path.dirname(os.path.abspath(__file__)) + '/'
# How far down the lowest hand is in the raw pictures: a hand or boot nearer to the viewer goes a little below the line.
UP = -2

def kept(f, colors):
    """`clean` without its shift: on all fours the lowest point changes from hand to boot."""
    low = np.nonzero((f[..., 3] > 127).any(1))[0].max()
    return shift(clean(f, colors), low - SOLE + UP)

def frames(name, colors, last): return [kept(load(f'{HERE}{name}_{i:02}.png'), colors) for i in range(1, last + 1)]
cj, cp = colors_of(J), colors_of(P)
knee, dark_j, knee_k, dark_k = cell(J, 121), cell(JN, 121), cell(K, 121), cell(KN, 121)
J, JN, K, KN, P = (load(A + n + '.png') for n in ('james', 'james_night', 'conner', 'conner_night', 'pilot'))
for i, f in enumerate(frames('rynn', cj, 14)):
    w = to_wells(f); at = 288 + i
    J = put(J, at, f); JN = put(JN, at, night(knee, dark_j, f)); K = put(K, at, w); KN = put(KN, at, night(knee_k, dark_k, w))
for i, f in enumerate(frames('reyes', cp, 13)): P = put(P, 180 + i, f[:, ::-1])
for n, s in zip(('james', 'james_night', 'conner', 'conner_night', 'pilot'), (J, JN, K, KN, P)): Image.fromarray(s).save(A + n + '.png'); print(n, s.shape)
