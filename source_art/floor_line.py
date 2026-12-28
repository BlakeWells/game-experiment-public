"""Puts everybody's soles on the survivor's floor line, row 137 of a picture, and what they sit on as well.
python3 floor_line.py <game folder>   After true_size.py. Run ONCE: the seated ones would get longer shins every time.

Seated people came in a view from slightly above: the far boot and the ends of the crate stood three to eight rows higher than the
near boot, which beside the survivor looked as if they floated. The far boot comes down on a longer shin, and the crate gets a
straight bottom, one row behind the soles."""
import sys
import numpy as np
from PIL import Image
A = sys.argv[1].rstrip('/') + '/art/'; W, H, C, SOLE = 128, 140, 12, 137
load = lambda n: np.array(Image.open(A + n + '.png').convert('RGBA'))
def cell(s, i): return s[i // C * H:i // C * H + H, i % C * W:i % C * W + W]
def span(a, n): return range(a, a + n)
def bottom(f): return np.nonzero(f[..., 3].any(1))[0].max()
def move(f, down):
    o = np.zeros_like(f); a = max(down, 0); b = min(down, 0); o[a:H + b] = f[-b:H - a]; f[:] = o
def stand(f): move(f, SOLE - bottom(f))
def seat(f, far, shin, crates):
    """far: first column of the far leg; shin: the row where it grows; crates: columns with nothing but crate at the bottom."""
    stand(f); leg = f[:, far:]; d = SOLE - 1 - bottom(leg)
    leg[shin + d:] = leg[shin:H - d].copy(); leg[shin:shin + d] = leg[shin]
    for a, b in crates:
        for x in range(a, b):
            on = np.nonzero(f[:, x, 3])[0]
            if not len(on): continue
            low = min(on.max(), SOLE - 2); edge = f[on.max(), x].copy(); fill = f[low - 2, x].copy()
            f[low - 1:, x] = 0; f[low - 1:SOLE - 1, x] = fill; f[SOLE - 1, x] = edge

P = load('soldier_pilot')
for i in [*span(51, 12), *span(63, 2), *span(78, 2)]: seat(cell(P, i), 84, 116, [(20, 67)])
for i in span(66, 12): cell(P, i)[:] = 0 # her meal: she only has the cup now, whether she eats or drinks
Image.fromarray(P).save(A + 'soldier_pilot.png')
for n in ('james', 'conner', 'james_night', 'conner_night'):
    s = load('soldier_' + n)
    for i in [*span(65, 12), *span(98, 10)]: seat(cell(s, i), 82, 115, [(20, 61), (77, 82)])
    for i in span(77, 14): seat(cell(s, i), 81, 115, [(20, 64), (80, 81)])
    # not "walk": there it would double the bobbing of the head
    for i in [*span(20, 27), *span(93, 5)]: stand(cell(s, i))
    Image.fromarray(s).save(A + f'soldier_{n}.png')
