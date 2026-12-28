"""A head or a fist against a wall: the banging that the game already has, cut short and heard through the plaster.
Run it from the root of the project: python3 source_art/thud.py"""
import wave

import numpy as np

LOUDEST = 0.9

for i in range(3):
    with wave.open(f"audio/bang_{i}.wav") as was:
        rate = was.getframerate()
        sound = np.frombuffer(was.readframes(was.getnframes()), np.int16).reshape(-1, was.getnchannels()).mean(axis=1) / 32768.0
    begins = int(np.argmax(np.abs(sound) > 0.1))
    sound = sound[max(0, begins - rate // 200):][:int(rate * 0.42)]
    waves = np.fft.rfft(sound)
    pitches = np.fft.rfftfreq(len(sound), 1.0 / rate)
    sound = np.fft.irfft(waves / (1.0 + (pitches / (240.0 + 40.0 * i)) ** 3), len(sound))
    sound *= np.exp(-np.arange(len(sound)) / rate * 9.0)
    sound[-rate // 50:] *= np.linspace(1.0, 0.0, rate // 50)
    sound *= LOUDEST / np.abs(sound).max()
    with wave.open(f"audio/thud_{i}.wav", "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(rate)
        out.writeframes((sound * 32767).astype(np.int16).tobytes())
