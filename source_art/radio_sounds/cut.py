"""Makes the sounds of televisions, of radios and of what comes through when the Mimic is near.
Run it from the main folder: python3 source_art/radio_sounds/cut.py"""
import subprocess
import wave

import numpy as np

RATE = 32000
HERE = "source_art/radio_sounds/%s.mp3"


def load(name):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", HERE % name, "-af", "aresample=%d,aformat=channel_layouts=stereo" % RATE,
        "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, "f4").reshape(-1, 2).mean(axis=1)


def as_loud(a, level):
    """`level` is the mean loudness. Single clicks above the rest are rounded off."""
    a = a * (level / np.sqrt((a ** 2).mean()))
    return np.tanh(a / 0.9) * 0.9


def save(name, a):
    with wave.open("audio/%s.wav" % name, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes((np.clip(a, -1, 1) * 32767).astype("<i2").tobytes())


def loop(name, file, begins, lasts, level, over=1.0):
    """Its end runs into its beginning."""
    a, n = load(name)[int(begins * RATE):int((begins + lasts) * RATE)], int(over * RATE)
    part = np.linspace(0, 1, n)
    body = a[:-n].copy()
    body[:n] = body[:n] * np.sqrt(part) + a[-n:] * np.sqrt(1 - part)
    save(file, as_loud(body, level))


def cut(name, file, begins, ends, level, comes=0.15, goes=0.5):
    fade(file, as_loud(load(name)[int(begins * RATE):int(ends * RATE)], level), comes, goes)


def fade(file, a, comes, goes):
    n, m = int(comes * RATE), int(goes * RATE)
    a[:n] *= np.linspace(0, 1, n)
    a[-m:] *= np.linspace(1, 0, m)
    save(file, a)


def band(a, low, high):
    parts = np.fft.rfft(a)
    at = np.fft.rfftfreq(len(a), 1 / RATE)
    parts *= 1 / (1 + (low / np.maximum(at, 1)) ** 6) / (1 + (at / high) ** 6)
    return np.fft.irfft(parts, len(a))


def broken(name, file, begins, ends, level, seed):
    """A voice on a set that hardly receives it: thin, crushed, drifting in pitch, with syllables that stick or go under in static."""
    dice = np.random.default_rng(seed)
    a = load(name)[int(begins * RATE):int(ends * RATE)]
    n = len(a)
    a = a / np.sqrt((a ** 2).mean())
    # The pitch drifts, and sags now and then.
    knots = np.linspace(0, n, 12)
    speed = np.interp(np.arange(n), knots, dice.choice([0.72, 0.84, 0.92, 0.97, 1.04], 12))
    a = np.interp(np.cumsum(speed), np.arange(n), a, right=0.0)
    # Syllables stick.
    for _ in range(2):
        loud = np.flatnonzero(np.abs(a) > 1.0)
        at = int(dice.choice(loud[loud < n - RATE]))
        size, times = int(dice.uniform(0.06, 0.12) * RATE), int(dice.integers(3, 6))
        bit = a[at:at + size] * np.minimum(1, np.minimum(np.arange(size), np.arange(size)[::-1]) / 120)
        a = np.concatenate([a[:at], np.tile(bit, times), a[at + size:]])[:n]
    # Few steps in time and in height, and a metallic ring.
    a = band(a, 380, 2600)
    a = np.repeat(a[::5], 5)[:n]
    a = np.round(np.tanh(a * 1.6) * 9) / 9
    a = 0.7 * a + 0.3 * a * np.sin(np.arange(n) * 2 * np.pi * 57 / RATE)
    a = band(a, 300, 4200)
    a = a / np.sqrt((a ** 2).mean())
    # It goes under, and static is louder wherever it does.
    there = np.ones(n)
    at = dice.uniform(0.2, 0.5)
    while at < n / RATE:
        lasts = dice.uniform(0.08, 0.35)
        there[int(at * RATE):int((at + lasts) * RATE)] = 0.04
        at += lasts + dice.uniform(0.25, 0.8)
    there = np.convolve(there, np.ones(160) / 160, "same")
    hiss = load("radio-static")
    hiss = np.resize(hiss[int(0.3 * RATE):int(3.5 * RATE)], n)
    hiss = hiss / np.sqrt((hiss ** 2).mean())
    fade(file, as_loud(a * there + hiss * (0.22 + 0.75 * (1 - there)), level), 0.05, 0.4)


loop("white-noise", "tv", 0.6, 7.0, 0.12)
loop("am-radio-static-part", "am_static", 0.5, 12.0, 0.12)
cut("radio-static", "warn_static", 0.12, 5.4, 0.14, 0.02, 1.8)
# Three words of the alphabet each, broken, cut where it is quiet between two of them.
WORDS = [2.12, 6.62, 10.88, 15.37, 19.87, 24.37, 28.87, 33.37]
for i in range(len(WORDS) - 1):
    broken("phonetic-alphabet", "warn_words_%d" % i, WORDS[i], WORDS[i + 1], 0.14, i)
for i, (begins, ends) in enumerate([(1.0, 6.0), (5.5, 10.5), (22.5, 27.5), (27.5, 33.5), (48.0, 54.0)]):
    cut("searching-the-radio", "warn_search_%d" % i, begins, ends, 0.14, 0.4, 1.2)
