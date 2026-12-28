"""Cuts the recordings of knocking into the sounds of the game: python3 source_art/knocks/cut.py

knocking-door-1 is for wooden doors, knocking-door-2 for metal ones, fast-knocking for somebody in a panic. See TERMS.txt.
Nobody recorded a panic on metal, so that one is the single knocks of the metal door in the rhythm of the fast recording.
Prints when each knock begins: DoorVoice.BEGINS in scripts/door_voice.gd needs that to play only the last one or three."""
import subprocess, wave
from pathlib import Path
import numpy as np

RATE = 44100
AUDIO = Path(__file__).resolve().parent.parent.parent / 'audio'
PEAK = 0.89


def read(part):
    file = str(Path(__file__).resolve().parent / f'{part}.mp3')
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', file, '-ac', '1', '-ar', str(RATE), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).copy()


def knocks(a, apart):
    """Where the level jumps up, at least `apart` seconds from the one before."""
    step = RATE // 200
    level = np.array([np.abs(a[i:i + step]).max() for i in range(0, len(a) - step, step)])
    found = []
    for i in range(1, len(level)):
        before = level[max(0, i - 4):i].max()
        if level[i] > 0.09 and level[i] > before * 1.9 and level[i:i + 4].max() > 0.2 and (not found or i * step - found[-1] > apart * RATE):
            found.append(i * step)
    return found


def write(name, a, starts):
    a = a / np.abs(a).max() * PEAK
    fade = int(0.06 * RATE)
    a[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(str(AUDIO / f'{name}.wav'), 'wb') as out:
        out.setparams((1, 2, RATE, 0, 'NONE', ''))
        out.writeframes((a * 32767).astype('<i2').tobytes())
    print(f'"{name}": {[round(max(0.0, s / RATE - 0.004), 3) for s in starts]}, {len(a) / RATE:.2f} s')


def trimmed(a, first):
    """From just before the first knock to where nothing is left to hear."""
    a = a[max(0, first - 220):]
    loud = np.nonzero(np.abs(a) > 0.012)[0]
    return a[:min(len(a), loud[-1] + int(0.08 * RATE))]


wood, metal, fast = read('knocking-door-1'), read('knocking-door-2'), read('fast-knocking')
for name, a, apart in [('knock_wood', wood, .2), ('knock_fast', fast, .1)]:
    at = knocks(a, apart)
    write(name, trimmed(a, at[0]), [s - at[0] + 220 for s in at])

at = knocks(metal, .2)
one = metal[at[1] - 220:at[2] - 220] # a fifth knock, before the others
whole = np.concatenate([one, metal[at[0] - 220:]])
write('knock_metal', trimmed(whole, 220), [220] + [len(one) + s - at[0] + 220 for s in at])

hits = knocks(fast, .1)
out = np.zeros(hits[-1] - hits[0] + int(1.6 * RATE), np.float32)
ends = at[1:] + [len(metal)]
for i, hit in enumerate(hits):
    k = i % len(at)
    piece = metal[at[k] - 220:ends[k] - 220].copy() if i < len(hits) - 1 else metal[at[-1] - 220:].copy()
    if i < len(hits) - 1: # the next fist damps what still rings
        gone = int(0.1 * RATE)
        piece[-gone:] *= np.linspace(1, 0, gone)
    strength = np.abs(fast[hit:hit + 2000]).max() / np.abs(fast).max()
    start = hit - hits[0]
    room = min(len(piece), len(out) - start)
    out[start:start + room] += piece[:room] * (0.55 + 0.45 * strength)
write('knock_fast_metal', trimmed(out, 220), [h - hits[0] + 220 for h in hits])

hit = metal[at[-1] - 220:at[-1] + int(0.9 * RATE)] # a whole body against it: one knock, deeper and slower
slow = np.interp(np.arange(0, len(hit), 0.62), np.arange(len(hit)), hit).astype(np.float32)
write('bang_metal', trimmed(np.tanh(slow * 1.8), 220), [220])
