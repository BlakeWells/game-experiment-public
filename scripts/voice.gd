class_name Voice
extends RefCounted
## How loud somebody says a line, as one of the kinds in Loudness, from LOW to LOUDEST. The line sets where it begins:
## whispered, talking, or shouted, which is any line with a "!". From there it goes up or down with who says it:
## - `Person.voice()`, from 0 for quiet people to 1 for loud ones,
## - their sanity: the less they have left the more they yell, quiet people much less than loud ones,
## - `Person.keeps_voice_down()`, for whoever hides or goes quietly, as long as they have hold of themselves.
## Speech asks for all of this by itself. Nobody who writes a line has to.

const Kind := Loudness.Kind
## What each kind is as a noise, and how far its words get in Speech.
const NOISE := [0.0, 0.3, 0.5, 0.7, 0.9, 1.15]
const REACH := [0.0, 0.55, 0.9, 1.7, 2.1, 2.5]
## Below so much sanity it begins to show. With nothing left it is so many kinds more, for quiet and for loud people.
const SHAKEN := 0.5
const YELLS := Vector2(0.6, 2.0)
## So much do quiet and loud people differ when all is well, and one line from the next.
const DIFFERS := 1.2
const VARIES := 0.35
## Face to face people talk lower than across a hall.
const FACE_TO_FACE := 0.7


static func kind(line: String, person: Person, loud := Speech.TALK) -> Kind:
	var from := 2.0
	if loud > Speech.SHOUT: # at the top of their voice
		return Kind.LOUDEST
	if "!" in line or loud >= Speech.SHOUT:
		from = 3.0
	elif loud <= Speech.LOW:
		from = 1.0
	elif loud <= FACE_TO_FACE:
		from = 1.5
	var varies := (absi(hash(line)) % 1000 / 999.0 * 2.0 - 1.0) * VARIES # always the same for the same line
	if person == null:
		return clampi(roundi(from + varies), Kind.LOW, Kind.LOUDEST) as Kind
	var shaken := panic(person)
	if from < 3.0 and shaken < 0.5 and person.keeps_voice_down():
		return Kind.LOW
	var is_loud := clampf(person.voice(), 0.0, 1.0)
	return clampi(roundi(from + varies + (is_loud - 0.5) * DIFFERS + shaken * lerpf(YELLS.x, YELLS.y, is_loud)), Kind.LOW, Kind.LOUDEST) as Kind


## 0 for whoever is all right, 1 for whoever has lost their mind.
static func panic(person: Person) -> float:
	return clampf(1.0 - person.needs.levels.get("sanity", 1.0) / SHAKEN, 0.0, 1.0)


## Five small bars that grow, as many of them lit as it is loud. From LOUD on the last ones are warm, as on the meter for the
## survivor's own noise. Returns how wide it is.
static func draw_sign(on: CanvasItem, at: Vector2, how: Kind, ink: float) -> float:
	for i in 5:
		var lit := i < how
		var color: Color = (NoiseMeter.WARM if i >= Kind.LOUD - 1 else BagScreen.INK) if lit else BagScreen.LINE
		on.draw_rect(Rect2(at.x + i * 2.0, at.y - 2.0 - i, 1, 2 + i), Color(color, (0.75 if lit else 0.5) * ink))
	return 9.0
