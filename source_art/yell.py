"""Yells of pain (audio/yell_0..2.wav), made out of the groans: higher, longer, strained, and with a breath at the end."""
import wave
from pathlib import Path

import numpy as np

AUDIO = Path(__file__).parent.parent / "audio"
RATE = 32000
PEAK = 0.7
# How much higher each of them is, and how long it lasts, in seconds.
KINDS = [(1.5, 1.05), (1.68, 0.8), (1.36, 1.3)]


def read(path):
    with wave.open(str(path)) as file:
        return np.frombuffer(file.readframes(file.getnframes()), np.int16) / 32768.0


def stretched(sound, times):
    """As high as before, but so many times as long: overlapping pieces, each where it fits the last one best."""
    size, step = 1600, 800
    window = np.hanning(size)
    count = int((len(sound) * times - size) / step)
    done = np.zeros(count * step + size)
    at = 0
    for i in range(count):
        wanted = int(i * step / times)
        if i:
            ahead = sound[at + step:at + step + size]
            tries = [t for t in range(max(0, wanted - 400), min(len(sound) - size, wanted + 400), 8)]
            if not tries or len(ahead) < size:
                break
            wanted = max(tries, key=lambda t: float(np.dot(sound[t:t + size], ahead)))
        at = wanted
        done[i * step:i * step + size] += sound[at:at + size] * window
    return done


def make(number, higher, lasts):
    sound = read(AUDIO / f"groan_{number}.wav")
    sound = np.interp(np.arange(0, len(sound) - 1, higher), np.arange(len(sound)), sound)
    sound = np.pad(sound, (0, 1600))
    sound = stretched(sound, lasts * RATE / len(sound))
    time = np.arange(len(sound)) / RATE
    sound /= np.abs(sound).max()
    sound = np.tanh(sound * (2.2 + 0.8 * np.sin(time * TAU * 27.0)))  # a voice at its limit is rough
    fade = np.minimum(1.0, time / 0.03) * np.minimum(1.0, (time[-1] - time) / 0.22)
    sound *= fade * PEAK / np.abs(sound).max()
    with wave.open(str(AUDIO / f"yell_{number}.wav"), "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", ""))
        file.writeframes((sound * 32767).astype(np.int16).tobytes())


TAU = 2.0 * np.pi
for number, (higher, lasts) in enumerate(KINDS):
    make(number, higher, lasts)
