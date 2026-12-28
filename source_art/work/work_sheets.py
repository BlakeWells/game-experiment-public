"""Reyes at work: kneeling with a wrench, reaching up with it, and handling boxes at the height of a table.
python3 work_sheets.py <game folder>   Can run again. Run it after ../crawl/crawl_sheets.py, its pictures come behind those.

The raw pictures beside this script came from PixelLab, 16 for each movement and the one it started from. The places are "work",
"load_up", "load", "fix_up" and "fix" in Pilot.HERS."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)) + '/'
exec(open(HERE + '../radio/radio_sheets.py').read().split('\ncj = ')[0]) # its tools, without what it draws
HERE = os.path.dirname(os.path.abspath(__file__)) + '/'
P = load(A + 'pilot.png'); cp = colors_of(P[:10 * H])

# Where the end of the wrench is in each picture, away from all skin: from the belt up, then above her cap and fists.
WRENCH = {3: (58, 70, 75, 85), 4: (54, 64, 71, 79), 5: (70, 57, 85, 71), 6: (83, 34, 98, 51), 7: (86, 9, 103, 27)}
LIGHT = np.sort(cp[(np.ptp(cp, axis=1) < 16) & (cp.max(1) > 90)], axis=0)
def steel(f, i):
    """The wrench changed between white and tan from picture to picture. It is grey now, as light as it was."""
    x0, y0, x1, y1 = WRENCH.get(i, (74, 0, W, 18)); f = f.copy(); part = f[y0:y1, x0:x1]
    for a, b in np.argwhere((part[..., 3] > 0) & (part[..., :3].max(-1) > 80)): part[a, b, :3] = LIGHT[np.abs(LIGHT.sum(1) - part[a, b, :3].astype(int).sum()).argmin()]
    return f

def frames(name, numbers): return [clean(load(f'{HERE}{name}_{i:02}.png'), cp) for i in numbers]
# There and back in eight pictures. That sheet place looks to the left, see Soldier.LOOKS_BACK.
for i, f in enumerate(frames('kneel', [1, 3, 5, 7, 8, 6, 4, 2])): P = put(P, 101 + i, f[:, ::-1])
load_all = frames('load', range(1, 17)); load_all[-1][68:, 92:] = 0 # she has let go of the box, and it is wherever it belongs
for i, f in enumerate(load_all + [steel(f, i) for i, f in enumerate(frames('fix', range(1, 15)), 1)]): P = put(P, 193 + i, f)
Image.fromarray(P).save(A + 'pilot.png'); print(P.shape)
