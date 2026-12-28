"""audio/sparks.wav: a torn cable that spits. Run from the root of the project."""
import random
import struct
import wave

RATE = 22050
random.seed(20)
out = [0.0] * int(RATE * 0.5)
at = 0.0
while at < 0.38:  # short clicks, closer together at first
    start = int(at * RATE)
    loud = random.uniform(0.35, 1.0) * (1.0 - at / 0.45)
    last = 0.0
    for i in range(random.randint(30, 160)):
        noise = random.uniform(-1, 1)
        out[start + i] += (noise - last * 0.6) * loud * 0.97 ** i  # no lows
        last = noise
    at += random.uniform(0.006, 0.018 + at * 0.12)
top = max(abs(one) for one in out)
with wave.open("audio/sparks.wav", "wb") as file:
    file.setnchannels(1)
    file.setsampwidth(2)
    file.setframerate(RATE)
    file.writeframes(b"".join(struct.pack("<h", int(one / top * 24000)) for one in out))
