"""Puts games of dev/weeks.tscn together: python3 dev/weeks.py a.txt b.txt ... Who is left on which day, on average, and who died of what."""
import re
import sys
from collections import Counter

GROUPS = ["resident", "robber", "police", "soldier", "convert", "turnedsoldier"]
days, causes, places, deaths_on, began, escaped, notes = {}, {}, Counter(), Counter(), Counter(), Counter(), Counter()
games = 0
stuck, still = Counter(), Counter()
for path in sys.argv[1:]:
    text = open(path).read()
    if "DAY 0" not in text:
        continue
    games += 1
    if "SCRIPT ERROR" in text:
        print("ERRORS", path, Counter(re.findall(r"SCRIPT ERROR.*", text)).most_common(3))
    stuck.update(re.findall(r"^STUCK \S+ \S+ (.*?) in ", text, re.M))
    still.update(re.findall(r"^STILL \S+ \S+ (\w+) in ", text, re.M))
    for day, sums in re.findall(r"^DAY (\d+) \{(.*?)\}", text, re.M):
        one = {name: int(n) for name, n in re.findall(r'"(\w+)":(\d+)', sums)}
        days.setdefault(int(day), []).append(one)
        if day == "0":
            began.update(one)
    for day, who, group, how, where in re.findall(r"^LOG (\d+) \S+ death \| (.*?) \((.*?)\) (.*?) \| (.*)$", text, re.M):
        if "convert" in group or "turned" in group:
            group = "convert"
        how = re.sub(r" by (?!the Mimic).*?\(convert\)", " by a convert", how)
        how = re.sub(r" by (?!the Mimic|a convert)[^,]*", " by somebody", how)
        causes.setdefault(group, Counter())[how] += 1
        deaths_on[int(day)] += group != "convert"
    for kind, words in re.findall(r"^LOG \d+ \S+ (\w+) \| (.*?) \|", text, re.M):
        if kind == "saved" and "flown out" in words:
            escaped["flown out"] += 1
        elif kind == "escape" and "got to the police" in words:
            escaped["got to the police"] += 1
        elif kind == "mimic":
            notes[re.sub(r" by .*", " by somebody", words)] += 1
print(games, "games; began with", dict(began))
print("day   " + "  ".join("%13s" % name for name in GROUPS) + "   games")
for day in sorted(days):
    all_of = days[day]
    print("%3d   " % day + "  ".join("%13.1f" % (sum(one.get(name, 0) for one in all_of) / len(all_of)) for name in GROUPS) + "   %d" % len(all_of))
for group, sums in causes.items():
    print(group, sum(sums.values()), "dead:", dict(sums.most_common(9)))
print("stuck", dict(stuck.most_common(12)))
print("still", dict(still.most_common(12)))
print("escaped", dict(escaped), " the Mimic", dict(notes), " deaths by day", dict(sorted(deaths_on.items())))
