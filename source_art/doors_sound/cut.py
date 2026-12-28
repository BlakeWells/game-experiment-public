"""Makes the sounds of doors that open and of blows against them. Run it from the main folder: python3 source_art/doors_sound/cut.py"""
import subprocess


def cut(name, file, begins, lasts, fades, louder):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", "source_art/doors_sound/%s.mp3" % name, "-af",
        "pan=mono|c0=0.5*c0+0.5*c1,atrim=start=%s:duration=%s,asetpts=PTS-STARTPTS,afade=t=in:d=0.004,afade=t=out:st=%s:d=%s,volume=%sdB"
        % (begins, lasts, lasts - fades, fades, louder),
        "-ar", "32000", "-map_metadata", "-1", "-fflags", "+bitexact", "-c:a", "pcm_s16le", "audio/%s.wav" % file], check=True)


# It begins at once, is over when the door has fallen shut again (DoorPass: about 1.1 seconds), and is as loud as door.wav.
cut("opening-door", "door_opens", 0.018, 1.2, 0.35, -5)
# Three blows in one recording. The Mimic strikes every 1.3 seconds, so each is a sound of its own. As loud as bang.wav.
for i, (begins, lasts, fades) in enumerate([(0.136, 0.40, 0.15), (0.536, 0.42, 0.15), (0.956, 0.67, 0.3)]):
    cut("door-bang-echo", "door_bang_%d" % i, begins, lasts, fades, -2)
