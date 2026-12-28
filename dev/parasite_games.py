"""Puts games of dev/parasite_games.tscn together: python3 dev/parasite_games.py a.txt b.txt ... What the parasites did, beside all other deaths."""
import re
import sys
from collections import Counter

total = Counter()
for path in sys.argv[1:]:
    text = open(path, errors="replace").read()
    log = [(int(day), float(hour), kind, words, place) for day, hour, kind, words, place in re.findall(r"^LOG (\d+) (\S+) (\S+) \| (.*?) \| (.*)$", text, re.M)]
    one, turned = Counter(), set()
    for day, hour, kind, words, place in log:
        at = "day %d" % day
        if m := re.match(r"The parasite is on the head of (.*)", words):
            one["leapt at"] += 1
            one["leapt at on " + at] += 1
        elif words.startswith("The parasite has broken"):
            one["masks broken"] += 1
        elif words.startswith("The parasite wraps up"):
            one["wrapped up"] += 1
        elif "blows up" in words or "blown up" in words or "cut open" in words:
            one["cocoons destroyed"] += 1
        elif "has killed a parasite" in words:
            one["parasites killed"] += 1
        elif kind == "death":
            who = words.split(" (")[0]
            if "(convert)" in words.split(") ")[0] + ")":
                one["converts dead"] += 1
                continue
            by = re.search(r"killed by (.*?)(?:,|$)", words)
            cause = "parasite" if "parasite" in words or "cocoon" in words else "Mimic" if "by the Mimic" in words else "convert" if by and "(convert)" in by[1] else "others"
            if cause == "convert" and by[1].replace(" (convert)", "") in turned:
                cause = "convert that a parasite had made"
            one["dead by " + cause] += 1
            one["dead on " + at] += 1
            if cause == "parasite":
                turned.add(who)
    print(path, "until day %d %05.2f" % log[-1][:2])
    for name, many in sorted(one.items()):
        print("   %3d %s" % (many, name))
    for line in re.findall(r"^(?:DAY|SMALL) .*$", text, re.M):
        print("   " + line)
    if "SCRIPT ERROR" in text:
        print("   ERRORS", Counter(re.findall(r"SCRIPT ERROR.*", text)).most_common(3))
    total += one
print("TOGETHER")
for name, many in sorted(total.items()):
    print("   %3d %s" % (many, name))
