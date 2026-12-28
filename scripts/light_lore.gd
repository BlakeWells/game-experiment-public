class_name LightLore
extends RefCounted
## What somebody who watches the Mimic understands about light, in three steps (the designer's rule): light hurts it, sunlight hurts it more, and
## UV light keeps it away. Seeing that once proves nothing. Each time counts for WORTH, needs TAKES seconds of watching, and the next one
## only counts AGAIN hours later. Whoever does not know the first step yet takes everything for that. Mind has one for each person, and
## Findings has that of the survivor. From others, notes and computers they can learn any of it at once.

const TAKES := 2.0
const AGAIN := 0.5
const WORTH := {"light": 0.25, "sun": 0.2, "uv": 0.2}
## What a time with UV light is worth to somebody who does not know about the sun.
const WITHOUT_SUN := 0.125
## Such a note hangs in the home of whoever found it out.
const TITLES := {"light": "About the light", "sun": "About the sun", "uv": "About the violet light"}
const NOTES := {
	"light": "I have seen that thing in the light twice now. It smokes, and it gets slow. Light hurts it. Keep your lamps on.",
	"sun": "I watched it cross a patch of sunlight. A lamp only slows it down. The sun burns it. Open your blinds in the morning and stay near the windows.",
	"uv": "I have watched this several times now, so I am sure. That thing turns around when it gets to a UV light, one of those violet lamps. It doesn't go through. If you find one, take it home and keep it running.",
}

var _seen := {}
var _at := {}


## They see it for so many seconds. Returns what they have understood of it now, as rows [lesson, how much].
func watches(game: Game, seconds: float, knows: Callable) -> Array:
	var mimic := game.mimic
	var got := []
	var happens := {"sun": mimic.sun_on_it() > 1.0, "uv": game.glowsticks.burns_it(mimic.place, mimic.x)}
	happens.light = happens.sun or happens.uv or mimic.light_on_it() > 0.5
	for what: String in ["light", "sun", "uv"]:
		if not happens[what] or knows.call(what) or what != "light" and not knows.call("light"):
			_seen[what] = 0.0
			continue
		_seen[what] = _seen.get(what, 0.0) + seconds
		if _seen[what] < TAKES or game.traces.now() - _at.get(what, -INF) < AGAIN:
			continue
		_seen[what] = 0.0
		_at[what] = game.traces.now()
		got.append([what, WITHOUT_SUN if what == "uv" and not knows.call("sun") else WORTH[what]])
	return got


## Whoever found it out writes it down at home, for whoever comes there.
static func writes_down(game: Game, one: Person, what: String) -> void:
	game.left_notes.leave(one.id_of(), one.place, one.x, TITLES[what], game.left_notes.signed(NOTES[what], one.called), ["learned:" + what])
