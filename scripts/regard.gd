class_name Regard
extends RefCounted
## What somebody does when the survivor comes by: come over with what they have to say, say hi, only look up, or nothing. It follows from what they are
## like (`data`), what they think of the survivor (Opinions), how lonely, frightened and worn out they are, what they are at,
## and what kind of day they have. Greetings asks it for talks, Welcomes for the rest, and the console shows it with the reason.
## What they have to say is up to Openers, and a warning does not depend on any of this.

enum Does {TALKS, SAYS_HI, LOOKS_UP, IGNORES}

## From here on they say hi, and from here on they look up at least.
const HI := 0.36
const LOOKS := 0.22
## Above it they are glad to see the survivor.
const TALKS := 0.575
## How far a good or a bad day goes.
const MOOD := 0.15

const WHY := {
	"likes": ["Likes you", "Doesn't think much of you"],
	"lonely": ["Lonely", "Has had enough company"],
	"curious": ["Curious about people", "Keeps to themselves"],
	"temper": ["Even tempered", "Short tempered"],
	"careful": ["Not very careful", "Careful with people"],
	"afraid": ["", "Afraid here"],
	"worn": ["", "At the end of their nerves"],
	"busy": ["", "Has something to do"],
	"mood": ["Has a good day", "Has a bad day"],
}


## All that speaks for it and against it, by name.
static func parts(game: Game, one: Person) -> Dictionary:
	var all := {mood = _mood(game, one)}
	if one.mind == null:
		return all
	all.likes = clampf(one.mind.opinions.of("player") / 100.0, -0.6, 0.5)
	all.afraid = -0.4 * one.mind.fears(one.place)
	all.worn = -0.6 * maxf(0.0, 0.5 - one.needs.levels.get("sanity", 1.0))
	if one is Folk and one.data:
		all.curious = 0.35 * (one.data.get("curious", 0.6) - 0.6)
		all.temper = -0.25 * (one.data.get("temper", 0.4) - 0.4)
		all.careful = -0.25 * (one.data.get("careful", 0.5) - 0.5)
	if one is Civilian:
		all.lonely = 0.5 * (one.anxiety - Company.AT_FIRST)
		all.busy = -0.15 if one.does == Soldier.Does.WORKS or one.living() and one.living().job else 0.0
	return all


## Around a half for a stranger on an ordinary day.
static func how(game: Game, one: Person) -> float:
	var sum := 0.5
	for part: float in parts(game, one).values():
		sum += part
	return sum


## Whether they would come over for something of this kind, see Openers. The urgent does not depend on it.
static func comes_for(game: Game, one: Person, kind: String) -> bool:
	match does(game, one):
		Does.IGNORES: return kind == "urgent"
		Does.LOOKS_UP: return kind in ["urgent", "need", "duty", "job"]
	return true


static func does(game: Game, one: Person) -> Does:
	var much := how(game, one)
	if much > TALKS:
		return Does.TALKS
	return Does.SAYS_HI if much >= HI else (Does.LOOKS_UP if much >= LOOKS else Does.IGNORES)


## The same in words for the console: [what they do, why].
static func in_words(game: Game, one: Person) -> Array:
	var what := does(game, one)
	var all := parts(game, one)
	var is_good := what in [Does.TALKS, Does.SAYS_HI]
	var most := ""
	for part: String in all:
		if (all[part] > 0.02 if is_good else all[part] < -0.02) and (most == "" or absf(all[part]) > absf(all[most])):
			most = part
	return [["Glad to see you", "Says hi to you", "Only looks up", "Ignores you"][what], WHY[most][0 if is_good else 1] if most else ""]


## The same all day for one person, and another one tomorrow.
static func _mood(game: Game, one: Person) -> float:
	return lerpf(-MOOD, MOOD, float(absi(hash([Flats.seed_now, one.id_of(), game.clock.day])) % 1000) / 999.0)
