class_name Loudness
extends RefCounted
## How far a sound gets. Every sound belongs to one of these kinds, and each kind gets through so many ways: a door, a
## corner, a flight of stairs. However good somebody's ears are, nothing beyond that is heard.

enum Kind { SILENT, LOW, NORMAL, LOUD, VERY_LOUD, LOUDEST, GUNFIRE }

## From how loud on a sudden sound is of each kind: sneaking; walking, eating, climbing; crafting, cooking, a shower;
## a noise trap, knocking, the bell of the lift; a kick, a door that breaks, a ceiling that falls; boards nailed up; shots.
const FROM := [0.0, 0.15, 0.45, 0.65, 0.87, 1.1, 2.0]
## Somebody yells as loud as they can: that goes up and down the stairs, through so many ways. About two floors.
const YELL := 1.85
const YELL_WAYS := 5
## Steps this loud are a sprint.
const SPRINT := 0.55
const WAYS := [0, 0, 1, 1, 2, 3, 99]
const NAMES := ["silent", "low", "normal", "loud", "very loud", "as loud as it gets", "gunfire"]


static func kind(loudness: float, sudden: bool) -> Kind:
	if not sudden and loudness >= SPRINT and loudness < FROM[Kind.GUNFIRE]:
		return Kind.LOUD
	for i in range(FROM.size() - 1, -1, -1):
		if loudness >= FROM[i]:
			return i as Kind
	return Kind.SILENT


## How many ways it gets through.
static func ways(loudness: float, sudden: bool) -> int:
	if sudden and loudness >= YELL and loudness < FROM[Kind.GUNFIRE]:
		return YELL_WAYS
	return WAYS[kind(loudness, sudden)]
