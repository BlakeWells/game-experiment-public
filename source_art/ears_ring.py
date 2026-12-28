"""What rings in the ears after a screech, audio/ears_ring.wav: python3 source_art/ears_ring.py"""
import os
import wave

import numpy as np

RATE = 32000
t = np.arange(int(RATE * 3.4)) / RATE
tone = sum(np.sin(2 * np.pi * f * t + p) * a for f, p, a in ((3150, 0, 1), (3163, 1, 0.6), (4720, 2, 0.18)))
tone *= np.interp(t, [0, 0.25, 0.7, 3.4], [0, 1, 0.8, 0]) ** 1.6
data = (tone / np.abs(tone).max() * 0.35 * 32767).astype("<i2")
with wave.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../audio/ears_ring.wav"), "wb") as out:
    out.setparams((1, 2, RATE, 0, "NONE", ""))
    out.writeframes(data.tobytes())
