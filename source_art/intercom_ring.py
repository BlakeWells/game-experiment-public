"""The intercom when somebody calls, audio/intercom_ring.wav: python3 source_art/intercom_ring.py"""
import os
import wave

import numpy as np

RATE = 32000
LONG = 1.15
t = np.arange(int(RATE * LONG)) / RATE
# Two short buzzes of a small, worn speaker, the second a little lower.
data = np.zeros_like(t)
for start, pitch in ((0.0, 610.0), (0.5, 548.0)):
    at = t - start
    on = np.interp(at, [0, 0.012, 0.3, 0.42], [0, 1, 0.8, 0], left=0, right=0)
    wobble = 0.75 + 0.25 * np.sign(np.sin(2 * np.pi * 24 * at))
    tone = sum(np.sin(2 * np.pi * pitch * k * at) / k for k in (1, 2, 3, 5))
    data += np.tanh(tone * 1.4) * on * wobble
data += np.random.default_rng(4).normal(0, 0.02, len(t)) * np.interp(t, [0, 0.02, 0.95, LONG], [0, 1, 1, 0])
data = np.convolve(data, np.ones(5) / 5, "same")
data = (data / np.abs(data).max() * 0.9 * 32767).astype("<i2")
with wave.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../audio/intercom_ring.wav"), "wb") as out:
    out.setparams((1, 2, RATE, 0, "NONE", ""))
    out.writeframes(data.tobytes())
