"""Makes the sounds of bodies that are hit. Run it from the main folder: python3 source_art/gore_sound/cut.py
They have no echo in them: that depends on where somebody is hit, and scripts/impacts.gd adds it in the game."""
import subprocess

RATE = 44100
# Milliseconds that a bullet is heard after it has gone in. Without them the shot drowns the blow.
LATER = 45


def cut(name, file, begins, lasts, fades, louder, sounds="", later=0):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", "source_art/gore_sound/impact-%d.wav" % name, "-af",
        "pan=mono|c0=0.5*c0+0.5*c1,atrim=start=%s:duration=%s,asetpts=PTS-STARTPTS,%safade=t=in:d=0.002,afade=t=out:st=%s:d=%s,volume=%sdB,alimiter=limit=0.95:attack=1:release=30:level=false,adelay=%d"
        % (begins, lasts, sounds + "," if sounds else "", lasts - fades, fades, louder, later),
        "-ar", str(RATE), "-map_metadata", "-1", "-fflags", "+bitexact", "-c:a", "pcm_s16le", "audio/%s.wav" % file], check=True)


# A bullet in flesh. Each begins with the blow itself, or it would come late behind the shot.
cut(1, "flesh_hit_0", 0.012, 0.34, 0.12, 5, later=LATER)
cut(2, "flesh_hit_1", 0.010, 0.40, 0.14, 7, later=LATER)
cut(3, "flesh_hit_2", 0.058, 0.42, 0.14, 5, later=LATER)
# The one that ends it, and a load of shot: the longest, with what drips off afterwards.
cut(4, "flesh_breaks", 0.072, 0.95, 0.3, 5, later=LATER)
# The Mimic: the same flesh, but a lot more of it, so lower and slower.
DEEPER = "asetrate=%d*%s,aresample=%d"
cut(3, "it_is_hit_0", 0.058, 0.46, 0.14, 6, DEEPER % (RATE, 0.72, RATE), later=LATER)
cut(4, "it_is_hit_1", 0.072, 0.90, 0.3, 6, DEEPER % (RATE, 0.78, RATE), later=LATER)
# Stopped by a vest: the blow without anything wet.
cut(1, "vest_hit_0", 0.012, 0.22, 0.12, 2, "lowpass=f=420:p=2", later=LATER)
cut(3, "vest_hit_1", 0.058, 0.24, 0.12, 2, "lowpass=f=420:p=2", later=LATER)
# A blade: only what is wet, without the blow.
cut(2, "blade_in_0", 0.010, 0.40, 0.16, 5, "highpass=f=260:p=2")
cut(4, "blade_in_1", 0.072, 0.50, 0.2, 5, "highpass=f=260:p=2")
