"""Alice and Kathrine Vance with their faces open: art/spider_alice_vance.png and art/spider_kathrine_vance.png.

    python3 source_art/school/spider.py [folder for a picture of each movement]

Six legs have grown out of the back. Four carry her, two hang over her shoulders like blades, and she hangs below them like a puppet. Cut out
of art/turned_*.png (see turned.py), and the legs are drawn here: black shell, raw cords between the joints, thorns, an edge of
bone. The uniform stays whole and the skirt as long as it is. Prints where the face is in each picture, for TurnedDaughter.FACES.
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, "..", "..", "art")
# A picture, and where her feet would be in it if she stood.
W, H, COLUMNS = 320, 224, 10
OX, OY = 160, 218
CLIPS = {"opens": 14, "stand": 8, "walk": 8, "run": 8, "scream": 4, "reach": 4, "sink": 6, "low": 8}
HIP, NECK = (71, 94), (71, 56)
# Where the legs come out, between the shoulder blades.
BACK = (63, 67)
SHELL = [(14, 11, 16), (36, 29, 38), (62, 51, 62), (98, 84, 94), (150, 136, 142)]
CORD = [(56, 14, 18), (104, 28, 32), (146, 50, 48)]
BONE = [(84, 76, 68), (150, 140, 124), (206, 198, 180)]
LIFT = 44


# --- her, in pieces -------------------------------------------------------------------------------------------------------

def solid(im):
    """The largest piece only."""
    a = np.array(im)
    named, n = ndimage.label(a[..., 3] > 0)
    sizes = ndimage.sum(a[..., 3] > 0, named, range(1, n + 1))
    a[named != 1 + int(np.argmax(sizes))] = 0
    return Image.fromarray(a)


def cut(im, outline):
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).polygon(outline, fill=255)
    out = Image.new("RGBA", im.size)
    out.paste(im, (0, 0), Image.composite(im.getchannel("A"), Image.new("L", im.size, 0), mask))
    return out


def without(im, *parts):
    a = np.array(im)
    for part in parts:
        a[np.array(part)[..., 3] > 0] = 0
    return Image.fromarray(a)


def split(im, y):
    top, bottom = np.array(im), np.array(im)
    top[y:], bottom[:y] = 0, 0
    return Image.fromarray(top), Image.fromarray(bottom)


class Girl:
    def __init__(self, who):
        sheet = Image.open(os.path.join(ART, "turned_%s.png" % who)).convert("RGBA")
        whole = sheet.crop((0, 450, 140, 600))
        back = solid(cut(whole, [(44, 108), (44, 84), (52, 64), (58, 57), (63, 57), (62, 74), (57, 94), (57, 108)]))
        front = solid(cut(whole, [(76, 60), (81, 57), (88, 68), (96, 92), (96, 108), (85, 108), (86, 94), (80, 76)]))
        self.head = cut(whole, [(55, 28), (85, 28), (85, 56), (75, 58), (68, 57), (55, 56)])
        rest = without(whole, back, front, self.head)
        self.torso = solid(cut(rest, [(40, 50), (100, 50), (100, 95), (40, 95)]))
        self.skirt = solid(cut(rest, [(57, 93), (84, 93), (86, 121), (54, 121)]))
        # Each leg below the skirt by itself, so that they dangle.
        self.shins = [solid(cut(rest, [(56, 117), (67.5, 117), (69, 150), (54, 150)])), solid(cut(rest, [(69, 117), (84, 117), (92, 150), (69.5, 150)]))]
        self.arms = [split(back, 77), split(front, 77)]


def turned(part, about, angle, to):
    a = math.radians(angle)
    c, s = math.cos(a), math.sin(a)
    return part.transform((W, H), Image.AFFINE, (c, s, about[0] - c * to[0] - s * to[1], -s, c, about[1] + s * to[0] - c * to[1]), Image.NEAREST)


def carried(about, angle, to, p):
    a = math.radians(angle)
    x, y = p[0] - about[0], p[1] - about[1]
    return to[0] + x * math.cos(a) - y * math.sin(a), to[1] + x * math.sin(a) + y * math.cos(a)


# --- the legs --------------------------------------------------------------------------------------------------------------

def mix(a, b, f):
    return a + (b - a) * f


def ease(f):
    f = max(0.0, min(1.0, f))
    return f * f * (3 - 2 * f)


def bone(cv, a, b, wide, bend, seed, far, kind):
    """One piece of a leg from a to b: `wide` at both ends, bent by so many pixels. kind: "arm", "shin" or "blade"."""
    length = math.dist(a, b)
    if length < 3:
        return
    n = max(6, int(length * 1.6))
    t = np.linspace(0, 1, n)
    nx, ny = -(b[1] - a[1]) / length, (b[0] - a[0]) / length
    arch = 4 * t * (1 - t) * bend
    px, py = mix(a[0], b[0], t) + nx * arch, mix(a[1], b[1], t) + ny * arch
    rng = random.Random(seed)
    rough = np.interp(t, np.linspace(0, 1, 12), [rng.uniform(-0.7, 0.7) for _ in range(12)])
    if kind == "blade":
        half = wide[0] * (0.62 + 0.75 * np.sin(np.minimum(t * 1.5, 1) * math.pi) ** 2) * (1 - t ** 3) + 0.5
    else: # thick at the joints and thin between them, with a muscle near the upper end
        half = mix(wide[0], wide[1], t) * (0.62 + 0.55 * np.abs(2 * t - 1) ** 3 + 0.42 * np.exp(-((t - 0.24) / 0.14) ** 2)) + rough * 0.8
    yy, xx = np.mgrid[0:H, 0:W]
    x0, x1 = int(max(0, px.min() - 9)), int(min(W, px.max() + 10))
    y0, y1 = int(max(0, py.min() - 9)), int(min(H, py.max() + 10))
    if x1 <= x0 or y1 <= y0:
        return
    xs, ys = xx[y0:y1, x0:x1], yy[y0:y1, x0:x1]
    d = (xs[..., None] - px) ** 2 + (ys[..., None] - py) ** 2
    near = d.argmin(-1)
    away = np.sqrt(d.min(-1))
    side = np.sign((xs - px[near]) * nx + (ys - py[near]) * ny) * away / np.maximum(half[near], 0.5)
    along = t[near] * length
    inside = away <= half[near]
    edge = (away <= half[near] + 1.0) & ~inside
    # Light comes from above.
    up = -np.sign(ny if abs(ny) > 0.05 else nx) or 1
    lit = np.clip(2.1 + side * up * 1.7 - 0.9 * (np.sin(along * 0.85 + seed) > 0.72), 0, 4).astype(int)
    palette = np.array(SHELL)
    color = palette[lit]
    if kind == "arm": # raw cords along the underside
        cord = (np.abs(side * up + 0.35) < 0.3) & (t[near] > 0.12) & (t[near] < 0.88)
        color[cord] = np.array(CORD)[((along[cord] * 0.5).astype(int) % 3)]
    if kind == "blade": # a cutting edge
        sharp = (side * up < -0.25) & (t[near] > 0.34) | (t[near] > 0.8)
        color[sharp] = np.array(BONE)[np.clip((t[near][sharp] * 3.3 - 0.6).astype(int), 0, 2)]
    if far:
        color = (color * 0.62).astype(int)
    px_ = np.array(cv)
    part = px_[y0:y1, x0:x1]
    part[edge] = (0, 0, 0, 255)
    part[inside, :3], part[inside, 3] = color[inside], 255
    cv.paste(Image.fromarray(px_))
    draw = ImageDraw.Draw(cv)
    for k in range(int(length / 13)): # thorns on the upper side
        i = min(n - 1, int(n * (0.14 + 0.72 * (k + rng.random() * 0.7) / max(1, int(length / 13)))))
        long = rng.uniform(3, 6.5) * (0.7 if kind == "blade" else 1)
        root = (px[i] + nx * up * half[i] * 0.7, py[i] + ny * up * half[i] * 0.7)
        tip = (root[0] + nx * up * long + (b[0] - a[0]) / length * long * 0.6, root[1] + ny * up * long + (b[1] - a[1]) / length * long * 0.6)
        draw.line([root, tip], fill=(0, 0, 0, 255), width=3)
        draw.line([root, tip], fill=tuple(SHELL[2 if far else 3]) + (255,), width=1)


def knot(cv, p, r, far):
    draw = ImageDraw.Draw(cv)
    draw.ellipse((p[0] - r - 1, p[1] - r - 1, p[0] + r + 1, p[1] + r + 1), fill=(0, 0, 0, 255))
    draw.ellipse((p[0] - r, p[1] - r, p[0] + r, p[1] + r), fill=tuple(SHELL[1 if far else 2]) + (255,))
    draw.ellipse((p[0] - r * 0.6, p[1] - r * 0.9, p[0] + r * 0.2, p[1] - r * 0.2), fill=tuple(SHELL[2 if far else 4]) + (255,))


def bent(a, b, one, two, way):
    """The knee between a and b for two pieces of these lengths."""
    d = max(1e-3, min(math.dist(a, b), one + two - 0.01))
    d = max(d, abs(one - two) + 0.01)
    at = math.atan2(b[1] - a[1], b[0] - a[0])
    c = math.acos(max(-1, min(1, (one * one + d * d - two * two) / (2 * one * d))))
    return a[0] + math.cos(at + way * c) * one, a[1] + math.sin(at + way * c) * one


def leg(cv, root, tip, size, way, seed, far, blade=False):
    """Up out of the back, over a high knee, and down on a point."""
    one, two = size
    knee = bent(root, tip, one, two, way)
    ankle = (mix(knee[0], tip[0], 0.42), mix(knee[1], tip[1], 0.42))
    out = 1 if tip[0] > root[0] else -1
    ankle = (ankle[0] + out * two * 0.07, ankle[1])
    thick = 0.8 if far else 1.0
    bone(cv, ankle, tip, (3.4 * thick, 0.5), out * 3 * (2 if blade else 1), seed + 2, far, "blade")
    bone(cv, knee, ankle, (3.6 * thick, 2.6 * thick), -out * 2, seed + 1, far, "shin")
    bone(cv, root, knee, (5.4 * thick, 3.8 * thick), -out * 3, seed, far, "arm")
    knot(cv, ankle, 2.6 * thick, far)
    knot(cv, knee, 4.0 * thick, far)


# (far, where its tip stands, length of both parts, when in its step it is, when it comes out)
LEGS = [(True, -58, (72, 126), 0.5, 0.22), (True, 66, (76, 122), 0.0, 0.1), (False, -108, (88, 132), 0.0, 0.0), (False, 100, (82, 136), 0.5, 0.3)]


def picture(girl, clip, i, n):
    f = i / n
    whole = 2 * math.pi
    rng = random.Random(hash((len(clip), i)) & 0xffff)
    grown, lift, lean, head, arms, fores, sway, bob = [1.0] * 4, 1.0, 13.0, 58.0, (-16, -24), (-4, -10), 4.0, 0.0
    blades, trembles, curls, stride, high = 0.0, 0.0, 0.0, 0.0, 0.0
    if clip == "opens":
        f = i / (n - 1)
        grown = [ease((f - when) / 0.3) for *_, when in LEGS]
        lift = ease((f - 0.62) / 0.34)
        jerk = [0, -16, 8, -22, -10, -26, 12, -30][i % 8] * (1 - lift)
        lean, head = mix(-4 + jerk * 0.5, 13, lift), mix(jerk * 2.2, 58, lift)
        arms, fores, sway = (mix(26 + jerk, -16, lift), mix(-26 + jerk, -24, lift)), (mix(10, -4, lift), mix(-14, -10, lift)), 4 * lift
        blades, trembles = ease((f - 0.45) / 0.35), 5 * (1 - lift)
    elif clip == "stand": # still, but for a breath, a finger of a leg that tries the floor, and the head that rolls over
        blades, bob = 1.0, 2.5 * math.sin(f * whole)
        head = [58, 60, 60, 62, 20, -34, -34, 40][i]
        sway = 4 + 3 * math.sin(f * whole)
    elif clip == "walk":
        blades, stride, high, bob = 1.0, 22.0, 20.0, 3 * math.sin(f * 2 * whole)
        sway, head = 6 + 5 * math.sin(f * whole), 52 + 14 * math.sin(f * whole)
        arms = (-16 + 9 * math.sin(f * whole), -24 + 9 * math.sin(f * whole + 0.6))
    elif clip == "run": # the head comes up, and the blades are out
        blades, stride, high, bob = 1.6, 40.0, 34.0, 6 * math.sin(f * 2 * whole)
        lean, sway, head = 24, 17 + 8 * math.sin(f * 2 * whole), [-24, -18, -30, 34, -24, -20, -52, -24][i]
        arms, fores = (48 + 16 * math.sin(f * whole), 30 - 16 * math.sin(f * whole)), (20, 12)
    elif clip == "scream":
        blades, trembles, bob, lean = 1.9, 4.0, 6, -6
        head, arms, fores = [-34, -48, -30, -54][i], (34, -34), (30, -30)
    elif clip == "reach":
        blades, lean, bob, head = [1.9, 2.6, 3.0, 2.4][i], 22, -4, [-10, -26, 20, -30][i]
        arms = (-40, -60)
    elif clip == "low": # in closets: the legs drawn in, and her feet drag over the floor
        lift, stride, high, bob = 0.1, 14.0, 9.0, 1.5 * math.sin(f * 2 * whole)
        sway, head, lean = 5 + 4 * math.sin(f * whole), 50 + 12 * math.sin(f * whole), 12
    elif clip == "sink": # like a dead spider
        curls = ease(i / (n - 1))
        blades, lift, lean, head, trembles = 1 - curls, 1 - 0.9 * curls, 13 + 14 * curls, 58 + 20 * curls, 3
    cv = Image.new("RGBA", (W, H))
    base = (OX, OY - 52 - LIFT * lift - bob)
    at = lambda p: carried(HIP, lean, base, p)
    root = at(BACK)
    for far in (True, False):
        for k, (is_far, stands, size, when, _) in enumerate(LEGS):
            if is_far != far or grown[k] <= 0.02:
                continue
            g, out = grown[k], 1 if stands > 0 else -1
            if clip == "low":
                stands, size = stands * 0.52, (size[0] * 0.52, size[1] * 0.68)
            p = (f + when) % 1.0
            step = 0.0 if not stride else (1 - 2 * p / 0.6 if p < 0.6 else -1 + 2 * (p - 0.6) / 0.4) * stride
            air = 0.0 if p < 0.6 else math.sin((p - 0.6) / 0.4 * math.pi) * high
            if clip == "stand" and k == 3:
                air = [0, 0, 9, 14, 3, 0, 0, 0][i]
            ground = (OX + stands + step, OY - 1 - air)
            up = (root[0] + out * (16 + abs(stands) * 0.62) * g, root[1] - (60 + 48 * g) * g) # first they stand up out of the back
            down = lift if clip == "opens" else 1.0
            tip = (mix(up[0], ground[0], down), mix(up[1], ground[1], down))
            if curls:
                tip = (mix(tip[0], root[0] + out * 26, curls), mix(tip[1], root[1] + 48, curls))
            tip = (tip[0] + rng.uniform(-1, 1) * trembles, tip[1] + rng.uniform(-1, 0.4) * trembles)
            start = (root[0] + out * 3, root[1] + (4 if far else -2))
            leg(cv, start, tip, (size[0] * mix(0.25, 1, g), size[1] * mix(0.25, 1, g)), out if down < 0.35 else -out, 11 * k + 5, far)
    # The two blades come over her shoulders, folded like the arms of a mantis, and stab when she charges.
    if blades > 0.02:
        for k, far in ((1, True), (0, False)):
            b = min(blades, 1.0)
            start = at((58 + k * 5, 60))
            raised = (start[0] + 66 - k * 14, start[1] - 26 - k * 14 + 3 * math.sin(f * whole + k))
            stabs = (start[0] + 104 - k * 12, start[1] + 26 - k * 22)
            s = max(0.0, min(1.0, (blades - 1) / 2 + (0.18 * math.sin(f * 2 * whole + k * 2.2) if clip == "run" else 0)))
            tip = (mix(raised[0], stabs[0], s), mix(raised[1], stabs[1], s))
            tip = (mix(start[0] + 8, tip[0], b) + rng.uniform(-1, 1) * trembles, mix(start[1] - 20, tip[1], b))
            leg(cv, start, tip, (62 * b + 4, 80 * b + 4), -1, 70 + k * 9, far, True)
    # her: legs, skirt, body, arms, head
    hang = sway + lean * 0.35
    for k, shin in enumerate(girl.shins):
        about = ((62, 119), (76, 119))[k]
        cv.alpha_composite(turned(shin, about, hang + sway * (0.9 if k else 0.3) + (0 if lift < 0.5 else (9 if k else 3)), carried(HIP, hang, base, about)))
    cv.alpha_composite(turned(girl.skirt, HIP, hang, base))

    def arm(k):
        shoulder, elbow = ((59, 61), (56, 77)) if k == 0 else ((81, 61), (85, 77))
        a, to = lean + arms[k], at(shoulder)
        cv.alpha_composite(turned(girl.arms[k][0], shoulder, a, to))
        cv.alpha_composite(turned(girl.arms[k][1], elbow, a + fores[k], carried(shoulder, a, to, elbow)))

    arm(0)
    cv.alpha_composite(turned(girl.torso, HIP, lean, base))
    neck = at((71, 57))
    cv.alpha_composite(turned(girl.head, NECK, head, neck))
    arm(1)
    face = carried(NECK, head, neck, (72, 45))
    a = np.array(cv)
    a[a[..., 3] < 128] = 0
    return Image.fromarray(a), (round(face[0] - OX), round(face[1] - OY))


def main():
    for who in ("alice_vance", "kathrine_vance"):
        girl, faces, pictures = Girl(who), [], []
        for clip, n in CLIPS.items():
            for i in range(n):
                one, face = picture(girl, clip, i, n)
                pictures.append(one)
                faces.append(face)
        rows = -(-len(pictures) // COLUMNS)
        sheet = Image.new("RGBA", (W * COLUMNS, H * rows))
        for i, one in enumerate(pictures):
            sheet.paste(one, (i % COLUMNS * W, i // COLUMNS * H))
        sheet.save(os.path.join(ART, "spider_%s.png" % who))
        if len(sys.argv) > 1:
            shown = Image.new("RGBA", sheet.size, (96, 100, 96, 255))
            shown.alpha_composite(sheet)
            shown.save(os.path.join(sys.argv[1], "spider_%s.png" % who))
    print(COLUMNS, rows, "FACES :=", "[%s]" % ", ".join("Vector2(%d, %d)" % face for face in faces))


if __name__ == "__main__":
    main()
