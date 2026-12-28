"""The night guard's own vest: the cut of the police vest in charcoal, with SECURITY in yellow in front and behind.

    python3 source_art/guard_vest.py

Writes guard_vest.png, w_guard_vest.png, icon_ and floor_guard_vest.png from those of police_vest, in every picture. Nothing is
generated. The vest already has its line and shading, so run this after outline.py and shading.py when police_vest changes.
"""
import os

import numpy as np
from PIL import Image

CLOTHES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "clothes", "")
YELLOW = np.array([226, 178, 52])


def recoloured(name):
    a = np.array(Image.open(CLOTHES + name + ".png").convert("RGBA"))
    rgb = a[..., :3].astype(float)
    grey = rgb.mean(-1)
    label = (a[..., 3] > 0) & (grey > 120)
    cloth = (a[..., 3] > 0) & ~label & (grey > 24)
    a[cloth, :3] = np.clip(grey[cloth][:, None] * [1.12, 1.08, 1.02] + 4, 0, 255)
    a[label, :3] = (YELLOW * (grey[label][:, None] / 215).clip(.6, 1.05)).clip(0, 255)
    return Image.fromarray(a)


for before in ("", "w_", "icon_", "floor_"):
    recoloured(before + "police_vest").save(CLOTHES + before + "guard_vest.png")
