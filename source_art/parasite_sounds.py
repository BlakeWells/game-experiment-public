"""What the parasites sounded like until the designer asked for silence. Two of these are still used, for others, see KEPT: python3 source_art/parasite_sounds.py"""
import os
import wave

import numpy as np

RATE = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../audio")
dice = np.random.default_rng(7)


def seconds(long):
    return np.arange(int(RATE * long)) / RATE


def band(noise, low, high):
    """Only what lies between the two pitches."""
    parts = np.fft.rfft(noise)
    pitch = np.fft.rfftfreq(len(noise), 1 / RATE)
    parts *= 1 / (1 + (low / np.maximum(pitch, 1)) ** 4) / (1 + (pitch / high) ** 4)
    return np.fft.irfft(parts, len(noise))


def hiss(long, low, high):
    made = band(dice.standard_normal(int(RATE * long)), low, high)
    return made / np.abs(made).max()


def tick(pitch, fades=0.006):
    t = seconds(0.03)
    return (np.sin(2 * np.pi * pitch * t) * 0.6 + dice.standard_normal(len(t)) * 0.4) * np.exp(-t / fades)


def ticks(long, spots, low, high, fades=0.006):
    made = np.zeros(int(RATE * (long + 0.05)))
    for spot in spots:
        one = tick(dice.uniform(low, high), fades) * dice.uniform(0.5, 1.0)
        at = int(spot * RATE)
        made[at:at + len(one)] += one
    return made


def voice(long, frm, to, rough, wobble=31.0):
    """A small throat: a pitch that slides, torn by a second one."""
    t = seconds(long)
    pitch = np.interp(t, np.linspace(0, long, len(frm if isinstance(frm, list) else [frm, to])), frm if isinstance(frm, list) else [frm, to])
    turn = 2 * np.pi * np.cumsum(pitch) / RATE
    tone = np.sign(np.sin(turn)) * 0.4 + np.sin(turn * 1.503) * 0.4 + np.sin(turn * 2.01) * 0.2
    return tone * (1 - rough + rough * np.sign(np.sin(2 * np.pi * wobble * t + 3 * np.sin(2 * np.pi * 7 * t))))


def broken(sound, how):
    """The glitch of the Mimic: short pieces come twice or not at all."""
    sound = sound.copy()
    size = int(RATE * 0.028)
    for at in range(size, len(sound) - size, size):
        luck = dice.random()
        if luck < how:
            sound[at:at + size] = sound[at - size:at]
        elif luck < how * 1.4:
            sound[at:at + size] *= 0.05
    return np.round(sound * 24) / 24 * 0.5 + sound * 0.5


# The arm of the Mimic, and people who turn to static.
KEPT = {"parasite_leaps": "lash_flies", "parasite_static": "vanishes"}


def write(name, sound, loud):
    kind = name.rstrip("0123456789").rstrip("_")
    if kind not in KEPT:
        return
    name = name.replace(kind, KEPT[kind])
    fade = int(RATE * 0.004)
    sound[:fade] *= np.linspace(0, 1, fade)
    sound[-fade:] *= np.linspace(1, 0, fade)
    data = (sound / np.abs(sound).max() * loud * 32767).astype("<i2")
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as out:
        out.setparams((1, 2, RATE, 0, "NONE", ""))
        out.writeframes(data.tobytes())


for i in range(4):
    write("parasite_legs_%d" % i, ticks(0.17, np.sort(dice.uniform(0, 0.16, 7)), 1400, 3400), 0.5)
for i in range(2):
    spots = np.concatenate([np.arange(0, 0.12, 0.017), 0.2 + np.arange(0, 0.2, 0.021)])
    write("parasite_click_%d" % i, broken(ticks(0.45, spots, 900, 1900, 0.004), 0.1), 0.6)
    t = seconds(0.42)
    write("parasite_leaps_%d" % i, broken(band(voice(0.42, [900, 1700, 1300, 700], 0, 0.5), 500, 5200) * np.exp(-t * 3.2) + hiss(0.42, 1500, 6000) * 0.35 * np.exp(-t * 6), 0.16), 0.7)
    t = seconds(0.62)
    write("parasite_hurt_%d" % i, broken(band(voice(0.62, [1500, 2300, 1100, 1700, 600], 0, 0.7, 43.0), 600, 6000) * np.exp(-t * 2.6), 0.2), 0.8)
    t = seconds(0.9)
    gate = (np.sin(2 * np.pi * np.cumsum(np.repeat(dice.uniform(3, 26, 30), 960)) / RATE) > -0.1).astype(float)
    write("parasite_static_%d" % i, broken(hiss(0.9, 500, 7000) * (0.25 + 0.75 * gate[:len(t)]) * np.sin(np.pi * t / 0.9) ** 0.5, 0.2), 0.5)
    t = seconds(0.4)
    write("parasite_twitch_%d" % i, hiss(0.4, 90, 420) * np.abs(np.sin(2 * np.pi * 9 * t)) * np.exp(-t * 4) + ticks(0.36, dice.uniform(0, 0.3, 5), 300, 700)[:len(t)] * 0.4, 0.5)
t = seconds(0.6)
rattle = ticks(0.55, np.cumsum(np.linspace(0.045, 0.012, 20)), 700, 1500, 0.005)[:len(t)]
write("parasite_winds", broken(rattle + hiss(0.6, 900, 5000) * 0.5 * (t / 0.6) ** 2, 0.12), 0.65)
t = seconds(1.3)
suck = hiss(1.3, 200, 1500) * np.clip(np.sin(2 * np.pi * 3.4 * t), 0, 1) ** 2
write("parasite_holds", broken(suck + band(voice(1.3, [420, 260, 380, 240], 0, 0.6), 200, 2600) * 0.35 * np.exp(-t), 0.1), 0.75)
