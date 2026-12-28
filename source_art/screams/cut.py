"""Makes the screams of the Mimic and of converts. Run it from the main folder: python3 source_art/screams/cut.py
The recording holds three, each swelling and fading: the first from 2 to 6 seconds, the second from 7 to 11, the third and loudest
from 12 to 19. The designer: the first is that of converts, the third the Mimic's when it is angry or hurt, and the second is what they
sound like from two to five floors away. They begin where they are loud already, or they would come after what caused them."""
import subprocess


def cut(file, begins, lasts, rises, fades, louder):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", "source_art/screams/scream-horror-sfx.mp3", "-af",
        "pan=mono|c0=0.5*c0+0.5*c1,atrim=start=%s:duration=%s,asetpts=PTS-STARTPTS,volume=%sdB,alimiter=limit=0.95:attack=2:release=60:level=false,afade=t=in:d=%s,afade=t=out:st=%s:d=%s"
        % (begins, lasts, louder, rises, lasts - fades, fades),
        "-ar", "44100", "-map_metadata", "-1", "-fflags", "+bitexact", "-c:a", "pcm_s16le", "audio/%s.wav" % file], check=True)


cut("convert_screams", 2.6, 3.5, 0.06, 1.0, 21)
cut("convert_hurt", 3.0, 1.2, 0.02, 0.6, 16)
cut("far_scream", 7.4, 3.9, 0.25, 1.1, 9)
# All it has: when it has seen somebody, in its rage, and at the first wound and the last.
cut("screech", 12.9, 4.8, 0.03, 1.5, 4)
# It goes for somebody.
cut("mimic_hunts", 13.4, 2.9, 0.03, 1.0, 4)
# The loudest moment, short, for every other wound.
cut("mimic_hurt", 14.3, 1.9, 0.01, 0.8, 4)
