class_name HeardSounds
extends Control
## Every sound that reaches the survivor, as one small line each at the left edge: what it was, from where, how long ago. A mark
## sits over the spot it came from, or at the edge of the picture on that side. Words that people say are not here, see Speech.
##
## Nobody has to call this: `game.sounds` does it for whatever it plays. A new sound only needs a line in KINDS, or it stays
## unshown. What the survivor does with their own hands and feet has no line, see `hear`.
##
## A line names the sound and never who made it. The mimic walks, knocks and rings too, and steps are steps.

enum Sort {
	## Steps and rustling: gone soon, and not shown for somebody in plain sight.
	QUIET,
	THING,
	## A voice or a body.
	ALIVE,
	## Knuckles on a door, or a ring: somebody wants an answer. Also right beside the survivor.
	KNOCK,
	## Shots, screams, whatever nobody misses: stays longest, is never pushed out by the others, and is kept on the phone.
	ALARM,
}

## What each sound in the folder audio is called.
const KINDS := {
	"step": ["Footsteps", Sort.QUIET], "sneak": ["Footsteps", Sort.QUIET], "mimic_step": ["Footsteps", Sort.QUIET], "mimic_run": ["Footsteps", Sort.QUIET],
	"soft": ["Rustling", Sort.QUIET], "cloth": ["Rustling", Sort.QUIET], "paper": ["Paper", Sort.QUIET], "crunch": ["Crunching", Sort.QUIET],
	"flesh_hit": ["A wet blow", Sort.QUIET], "flesh_breaks": ["A wet blow", Sort.QUIET], "it_is_hit": ["A wet blow", Sort.QUIET], "blade_in": ["A wet blow", Sort.QUIET], "vest_hit": ["A dull blow", Sort.QUIET],
	"door": ["A door", Sort.THING], "door_opens": ["A door", Sort.THING], "locked": ["A lock rattles", Sort.THING], "pin_sets": ["A click", Sort.THING], "pin_slips": ["A click", Sort.THING],
	"sparks": ["Sparks", Sort.QUIET], "switch": ["A switch", Sort.THING], "drag": ["Dragging", Sort.THING], "cans": ["Cans rattle", Sort.THING], "lands": ["Something falls", Sort.THING],
	"glass": ["Glass breaks", Sort.THING], "wall_falls": ["Something collapses", Sort.THING], "grate": ["A grate scrapes", Sort.THING],
	"vent_crawl": ["Crawling in the vents", Sort.ALIVE], "vent_breaks": ["A vent breaks", Sort.ALARM], "hammer": ["Hammering", Sort.THING],
	"chop": ["Chopping", Sort.THING], "scrap": ["Metal scrapes", Sort.THING], "screw": ["A screwdriver", Sort.THING], "weld": ["Welding", Sort.THING],
	"plug_out": ["Sparks", Sort.THING], "sizzle": ["Hissing", Sort.THING], "cord": ["A starter cord", Sort.THING], "generator": ["A generator", Sort.THING],
	"hum": ["Humming", Sort.THING], "washing": ["A washing machine", Sort.THING], "beep": ["Beeping", Sort.THING], "clock_rings": ["An alarm clock", Sort.THING],
	"intercom_ring": ["An intercom rings", Sort.KNOCK], "siren": ["An alarm", Sort.ALARM], "warn_static": ["Static", Sort.ALIVE], "warn_words": ["Letters, one after the other", Sort.ALIVE], "warn_search": ["Somebody searches the dial", Sort.ALIVE],
	"radio_click": ["A radio clicks", Sort.THING], "lift_bell": ["The elevator bell", Sort.THING], "lift_runs": ["The elevator", Sort.THING],
	"piano": ["A piano", Sort.THING], "guitar": ["A guitar", Sort.THING], "record": ["Music", Sort.THING], "helicopter": ["A helicopter", Sort.ALARM], "helicopter_passes": ["A helicopter passes", Sort.ALARM],
	"bang": ["Banging", Sort.THING], "door_bang": ["Banging", Sort.THING], "bang_metal": ["Banging on metal", Sort.THING], "kick": ["A heavy blow", Sort.THING], "thud": ["A dull thud", Sort.THING], "door_breaks": ["A door breaks", Sort.ALARM],
	"knock_wood": ["Knock on wood", Sort.KNOCK], "knock_metal": ["Knock on metal", Sort.KNOCK],
	"knock_fast": ["Fast knocking", Sort.KNOCK], "knock_fast_metal": ["Fast knocking", Sort.KNOCK],
	"mimic_breath": ["Heavy breathing", Sort.ALIVE], "mimic_click": ["Clicking", Sort.ALIVE], "mimic_hiss": ["Hissing", Sort.ALIVE],
	"mimic_near": ["Humming", Sort.ALIVE], "leave": ["Rattling", Sort.ALIVE], "tears": ["Tearing", Sort.ALIVE], "squelch": ["Something wet", Sort.ALIVE],
	"parasite_legs": ["Many small legs", Sort.QUIET], "parasite_slips": ["Something wet", Sort.ALIVE], "parasite_lands": ["Something wet", Sort.ALIVE],
	"cocoon_wraps": ["Rustling", Sort.QUIET], "cocoon_rises": ["Dragging", Sort.THING], "cocoon_twitches": ["Creaking", Sort.QUIET], "cocoon_shakes": ["Cracking", Sort.ALIVE], "cocoon_bursts": ["Tearing", Sort.ALIVE], "cocoon_is_hit": ["Something wet", Sort.ALIVE],
	"lash_flies": ["A small shriek", Sort.ALIVE], "vanishes": ["Static", Sort.ALIVE],
	"parasite_click": ["Clicking", Sort.ALIVE], "parasite_winds": ["A rattle", Sort.ALIVE], "parasite_leaps": ["A small shriek", Sort.ALIVE],
	"parasite_hurt": ["A squeal", Sort.ALARM], "parasite_holds": ["Somebody can't breathe", Sort.ALARM], "parasite_static": ["Static", Sort.ALIVE], "parasite_twitch": ["Creaking", Sort.QUIET],
	"bones": ["Cracking", Sort.ALIVE], "cough": ["Coughing", Sort.ALIVE], "groan": ["A groan", Sort.ALIVE],
	"mimic_hunts": ["A roar", Sort.ALARM], "mimic_hurt": ["A shriek", Sort.ALARM], "screech": ["A screech", Sort.ALARM], "scream": ["A scream", Sort.ALARM], "convert_screams": ["A scream", Sort.ALARM], "convert_hurt": ["A shriek", Sort.ALARM], "far_scream": ["A distant scream", Sort.ALARM], "yell": ["A yell of pain", Sort.ALARM],
	"shot": ["Gunshots", Sort.ALARM], "p12_shot": ["Gunshots", Sort.ALARM], "p12_silenced": ["A dull pop", Sort.THING], "mp5_shot": ["Gunshots", Sort.ALARM], "mp5_single": ["Gunshots", Sort.ALARM],
	"mp5_burst": ["Gunshots", Sort.ALARM], "mp5_long": ["Gunshots", Sort.ALARM], "shotgun_shot": ["Gunshots", Sort.ALARM], "pops": ["An explosion", Sort.ALARM],
	"flashbang": ["An explosion", Sort.ALARM], "flashbang_far": ["An explosion", Sort.ALARM],
	"mp5_reload": ["A gun is loaded", Sort.THING], "mp5_bolt": ["A gun is loaded", Sort.THING], "p12_slide": ["A gun is loaded", Sort.THING],
	"shotgun_pump": ["A gun is loaded", Sort.THING], "shotgun_cock": ["A gun is loaded", Sort.THING], "shotgun_shell": ["A gun is loaded", Sort.THING],
	"far_shots": ["Shots in the city", Sort.QUIET], "far_thud": ["A blast in the city", Sort.QUIET],
}
## By sort: the color, and for how many seconds a line stays after the last time it was heard.
const COLORS := [Color("8e9490"), Color("b4aa94"), Color("c0a4b8"), Color("e0c27a"), Color("e07a5a")]
const STAYS := [3.5, 6.0, 7.0, 12.0, 20.0]
const FADES := 1.2
## The mark over the spot goes sooner. It beats this often a second, softly.
const MARKED := 2.6
const BEATS := 0.8

## What has to be left of a sound to be made out.
const HEARD := 0.08
## Things this near are at the survivor's own hands, living ones this near are nobody else.
const AT_HAND := 70.0
const ONESELF := 26.0
## The same sound from about the same spot goes on in the same line. Somebody who walks takes theirs along.
const SAME_SPOT := 170.0
const PERSON_AT := 34.0
## A hum that comes and goes counts as new after so many seconds, and the city is only worth a line now and then.
const NEW_AGAIN := 60.0
const CITY_EVERY := 45.0
## From how loud on a sound tells how many floors away it was.
const TELLS_FLOORS := 0.87
## Good perception makes the guess one floor narrower.
const SHARP_EARS := 4
const ROOF := 28
## Loud and far enough to find the way of a sound that came through the walls, and for how many seconds that way is kept.
const ANYHOW := [8.0, 4.0]
const WAYS_KEPT := 5.0

const MOST := 4
const LEFT := 8.0
const TOP := 30.0
## Between the minimap and the first line.
const BELOW_MAP := 16.0
const TOP_OF_BAG := 18.0
const ABOVE_BAG := 3
const ROW := 12.0
const ARROW := 11.0
const MARK_ABOVE := 96.0
const STEPS_ABOVE := 22.0
const EDGE := 12.0


class Sound:
	extends RefCounted
	var words := ""
	var sort := Sort.QUIET
	## Where it was made.
	var place := ""
	var from_x := 0.0
	## Where it came from in the place where the survivor is, and whether that is known at all.
	var x := 0.0
	var has_way := true
	## Floors above (or below, less than zero), and what the survivor makes of it: [at least, at most].
	var floors := 0
	var guess := [0, 0]
	## "through a door", "2-3 floors up"...
	var where := ""
	var left := 1.0
	var at := 0.0
	var times := 1
	var ink := 0.0
	var top := -1.0
	## A newer line reads the same: only the mark is shown.
	var is_double := false


## Newest last.
var all: Array[Sound] = []
var _game: Game
var _now := 0.0
var _here := ""
## When each hum was last heard.
var _hums := {}
var _city := -INF
## By place and here: where a sound through the walls seems to come from.
var _ways := {}
var _ways_of := -INF
var _dice := RandomNumberGenerator.new()


func setup(game: Game) -> void:
	_game = game
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


# --- hearing --------------------------------------------------------------------------------------------------------

## The line of KINDS for a sound, also for one of its versions such as tears_1. Empty when it is not shown.
static func kind_of(what: String) -> Array:
	if KINDS.has(what):
		return KINDS[what]
	var cut := what.rfind("_")
	return KINDS.get(what.substr(0, cut), []) if cut > 0 and what.substr(cut + 1).is_valid_int() else []


## Something sounded in `place` at `from_x`. `loud` is how loud it was there, `left` what arrives. `x` is where it seems to
## come from here, INF when it came through the walls. `by_hand` is for sounds that are mostly made by the survivor: these
## only count from further off than an arm reaches.
func hear(what: String, place: String, from_x: float, loud: float, left: float, x: float, by_hand := false) -> void:
	var kind := kind_of(what)
	if kind.is_empty() or not _can_hear():
		return
	var here := _game.level.scene_file_path
	var sort: Sort = kind[1]
	if left - (0.0 if sort == Sort.ALARM else _covered()) < HEARD:
		return
	if place == here:
		var gap := absf(from_x - _game.survivor.world_x)
		if gap < (AT_HAND if by_hand or sort in [Sort.THING, Sort.QUIET] and not _is_somebody_at(from_x) else ONESELF) and sort != Sort.KNOCK:
			return
		if sort == Sort.QUIET and _is_in_sight(from_x):
			return
	var one := _same(kind[0], place, from_x)
	if one:
		one.times += 1
		all.erase(one)
	else:
		one = Sound.new()
		one.words = kind[0]
		one.sort = sort
	one.at = _now
	one.left = left
	one.from_x = from_x
	if one.place != place or here != _here or not one.has_way:
		one.place = place
		_find(one, x, loud >= TELLS_FLOORS)
	else:
		one.x = from_x if place == here else (x if x != INF else one.x)
	all.append(one)
	if one.times == 1:
		_make_room()
		if sort >= Sort.KNOCK:
			_game.speech.note(one.words, _in_words(one), COLORS[sort], "")


## A hum that goes on: only its beginning is worth a line.
func hum(what: String, place: String, from_x: float, left: float, x: float) -> void:
	if left < HEARD:
		return
	var key := what + place
	var is_new: bool = _now - _hums.get(key, -INF) > NEW_AGAIN
	if is_new and not _can_hear():
		return
	_hums[key] = _now
	if is_new:
		hear(what, place, from_x, 0.5, left, x)


## From the city, which is on every side.
func hear_city(what: String, left: float) -> void:
	var kind := kind_of(what)
	if kind.is_empty() or left - _covered() < HEARD or _now - _city < CITY_EVERY or not _can_hear():
		return
	_city = _now
	var one := Sound.new()
	one.words = kind[0]
	one.sort = kind[1]
	one.at = _now
	one.left = left
	one.has_way = false
	all.append(one)
	_make_room()


func _can_hear() -> bool:
	return _game != null and _game.level != null and not _game.watching_someone() and not _game.is_at_start() and (_game.fade.color.a <= 0.95 or _game.is_waking)


func _covered() -> float:
	return _game.covered * 0.5 + (Speech.SHOWER if _game.washing else 0.0)


func _same(words: String, place: String, from_x: float) -> Sound:
	for i in range(all.size() - 1, -1, -1):
		var one := all[i]
		if one.words == words and one.place == place and absf(one.from_x - from_x) < SAME_SPOT and _now - one.at < STAYS[one.sort]:
			return one
	return null


func _is_somebody_at(x: float) -> bool:
	return _someone_at(x) != null


## Anybody with a body, the mimic too: it must not make a difference here.
func _someone_at(x: float) -> Node2D:
	if _game.mimic.is_shown() and absf(_game.mimic.x - x) < PERSON_AT:
		return _game.mimic
	for body: Node in get_tree().get_nodes_in_group("interactables"):
		if body is Person and body.is_shown() and absf(body.x - x) < PERSON_AT:
			return body
	return null


func _is_in_sight(x: float) -> bool:
	var body := _someone_at(x)
	return body != null and _game.speech.is_seen(body)


## Where it comes from as seen from here, and what that looks like in words.
func _find(one: Sound, x: float, tells: bool) -> void:
	_here = _game.level.scene_file_path
	var building := _game.building
	var known := building.knows(one.place) and building.knows(_here)
	one.has_way = true
	one.x = x
	if one.place == _here:
		one.x = one.from_x
	elif x == INF:
		one.x = way_from(one.place, one.from_x)
		one.has_way = one.x != INF
	one.floors = _floor(one.place) - _floor(_here) if known and one.place != _here else 0
	one.guess = guess(one.floors, Stats.mine("perception"), _dice.randf()) if tells else [0, 0]
	_mind_ends(one)
	one.where = _where(one)


## The roof belongs to the floor below the construction site for everybody else, but it sounds from higher up.
func _floor(place: String) -> int:
	return ROOF if Building.short(place).begins_with("roof") and not GameMap.is_own() else _game.building.floor_of(place)


## What goes through walls and floors is so loud that its way through doors and stairs is heard as well: where that comes in,
## or INF when there is none.
func way_from(place: String, from_x: float) -> float:
	var here := _game.level.scene_file_path
	if not _game.building.knows(place) or not _game.building.knows(here):
		return INF
	if _now - _ways_of > WAYS_KEPT:
		_ways_of = _now
		_ways.clear()
	var key := [place, here]
	if not _ways.has(key):
		var got := _game.building.carry(place, from_x, ANYHOW[0], here, _game.survivor.world_x, ANYHOW[1])
		_ways[key] = got[1] if got[0] > 0.0 else INF
	return _ways[key]


## How many floors away it seems: the next floor for certain, and the further the vaguer. `luck`, from 0 to 1, is where in it
## the truth lies.
static func guess(floors: int, perception: int, luck: float) -> Array:
	var far := absi(floors)
	if far == 0:
		return [0, 0]
	var wide := maxi(0, (0 if far == 1 else (1 if far <= 3 else 2)) - int(perception >= SHARP_EARS))
	var least := maxi(1, far - roundi(luck * wide))
	return [least, least + wide]


## Nobody guesses a floor above the roof or below the lowest one there is.
func _mind_ends(one: Sound) -> void:
	var floors: Array = Building.HALLS.keys()
	var here := _floor(_here)
	var end: int = maxi(ROOF if not GameMap.is_own() else 0, floors.max()) - here if one.floors > 0 else here - floors.min()
	one.guess[1] = clampi(one.guess[1], one.guess[0], maxi(one.guess[0], end))


func _where(one: Sound) -> String:
	if one.place == _here:
		return ""
	if one.floors != 0:
		var way := "up" if one.floors > 0 else "down"
		if one.guess[1] == 0:
			return "above" if one.floors > 0 else "below"
		if one.guess[1] == 1:
			return "1 floor " + way
		return ("%d" % one.guess[0] if one.guess[0] == one.guess[1] else "%d-%d" % one.guess) + " floors " + way
	if Building.is_duct(one.place) or not one.has_way:
		return ""
	return "round the corner" if _game.building.is_hall(one.place) and _game.building.is_hall(_here) else "through a door"


## For the list on the phone, where no arrow helps.
func _in_words(one: Sound) -> String:
	var side := side_of(one)
	var parts := PackedStringArray()
	if side != 0.0:
		parts.append("from the left" if side < 0.0 else "from the right")
	if one.where:
		parts.append(one.where)
	var words := ", ".join(parts) if parts else "close by"
	return words[0].to_upper() + words.substr(1) + "."


func _make_room() -> void:
	while all.size() > MOST:
		var least := all[0]
		for one in all:
			if one.sort < least.sort:
				least = one
		all.erase(least)


# --- every frame ----------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _game == null or _game.level == null:
		return
	_now += delta
	if all.is_empty():
		visible = false
		return
	if _game.level.scene_file_path != _here: # the same sound lies in another direction from here
		_here = _game.level.scene_file_path
		for one in all:
			if one.place:
				var before := one.guess
				_find(one, INF, false)
				if before[1] > 0 and one.floors != 0: # what they made of it goes along
					one.guess = guess(one.floors, Stats.mine("perception"), _dice.randf())
					_mind_ends(one)
					one.where = _where(one)
	all = all.filter(func(one: Sound) -> bool: return _now - one.at < STAYS[one.sort] + FADES)
	visible = not (_game.watching_someone() or _game.computer.visible or _game.is_at_start())
	var narrow := _game._is_looking_after_things() # above the bag there is only room for a few
	var y := TOP_OF_BAG if narrow else maxf(TOP, _game.minimap.bottom() + BELOW_MAP)
	var lines := {}
	for i in range(all.size() - 1, -1, -1):
		var one := all[i]
		var line := [one.words, one.where, side_of(one)] # two that would read the same are one line, each with its own mark
		one.is_double = lines.has(line)
		lines[line] = true
		if narrow and i < all.size() - ABOVE_BAG:
			one.ink = 0.0
			continue
		one.ink = move_toward(one.ink, 1.0 if _now - one.at < STAYS[one.sort] else 0.0, delta * (6.0 if one.times == 1 else 1.0 / FADES))
		if one.is_double:
			one.top = -1.0
			continue
		one.top = y if one.top < 0.0 else lerpf(one.top, y, 1.0 - exp(-delta * 14.0))
		if absf(one.top - y) < 0.6:
			one.top = y
		y += ROW
	queue_redraw()


## -1 for the left, 1 for the right, 0 for right here or nobody knows.
func side_of(one: Sound) -> float:
	if not one.has_way:
		return 0.0
	var gap := one.x - _game.survivor.world_x
	return signf(gap) if absf(gap) > 24.0 else 0.0


func is_marked(one: Sound) -> bool:
	return _now - one.at < MARKED and (one.has_way or one.floors != 0)


# --- drawing --------------------------------------------------------------------------------------------------------

func _draw() -> void:
	var zoom := BagScreen.zoom_for(_game.size)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * zoom)
	var room := (_game.size / zoom).floor()
	for one in all:
		if not one.is_double:
			_draw_line(one)
	var marked := all.filter(is_marked)
	marked.sort_custom(func(a: Sound, b: Sound) -> bool: return a.at > b.at if a.sort == b.sort else a.sort > b.sort)
	var taken: Array[Vector2] = []
	for one: Sound in marked:
		_draw_mark(one, room, zoom, taken)


## An arrow, what it was, and where from and how long ago in a fainter ink.
func _draw_line(one: Sound) -> void:
	var fresh := clampf(1.0 - (_now - one.at) / STAYS[one.sort], 0.0, 1.0)
	var ink := one.ink * lerpf(0.5, 1.0, fresh)
	var color: Color = COLORS[one.sort]
	var at := Vector2(LEFT, roundf(one.top))
	_arrow(at + Vector2(3, -4), Vector2(side_of(one), -signi(one.floors)), Color(color, ink))
	at.x += ARROW
	_write(at, one.words, Color(color, ink))
	at.x += Words.width(one.words) + 5.0
	if one.where:
		_write(at, one.where, Color(BagScreen.INK, ink * 0.8))
		at.x += Words.width(one.where) + 5.0
	_write(at, Speech.age_words(_now - one.at), Color(BagScreen.DIM, ink))


func _write(at: Vector2, words: String, color: Color) -> void:
	for off: Vector2 in [Vector2.ONE, Vector2.ZERO]: # it stands on the bare picture
		draw_string(BagScreen.FONT, at + off, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, color.a * 0.75) if off == Vector2.ONE else color)


## A small arrow head in one of eight directions around `middle`, or a dot for right here.
func _arrow(middle: Vector2, to: Vector2, color: Color) -> void:
	for off: Vector2 in [Vector2.ONE, Vector2.ZERO]:
		var shade := Color(0, 0, 0, color.a * 0.75) if off == Vector2.ONE else color
		var at := middle + off
		if to == Vector2.ZERO:
			draw_rect(Rect2(at - Vector2.ONE, Vector2(3, 3)), shade)
		elif to.x != 0.0 and to.y != 0.0: # a corner that points there
			for i in 5:
				draw_rect(Rect2(at + Vector2(to.x * (2 - i), to.y * 2.0), Vector2.ONE), shade)
				draw_rect(Rect2(at + Vector2(to.x * 2.0, to.y * (2 - i)), Vector2.ONE), shade)
			for i in 3:
				draw_rect(Rect2(at + to * (1 - i), Vector2.ONE), shade)
		else:
			for i in 4:
				var across := Vector2(absf(to.y), absf(to.x))
				var from := at + to * (2 - i) - across * i
				draw_rect(Rect2(from, Vector2.ONE + across * i * 2.0), shade)


## Over the spot when that is in the picture, otherwise at the edge on its side. The arrow points up or down for another
## floor. One mark for each spot is enough: `taken` has those of the more important ones.
func _draw_mark(one: Sound, room: Vector2, zoom: float, taken: Array[Vector2]) -> void:
	var age := _now - one.at
	var ink := one.ink * (1.0 - smoothstep(MARKED * 0.6, MARKED, age)) * (0.85 + 0.15 * cos(age * BEATS * TAU)) # softly, never a flash
	var color := Color(COLORS[one.sort], ink)
	var above := STEPS_ABOVE if one.sort == Sort.QUIET and one.place == _here else MARK_ABOVE
	var at := (_game.screen.to_screen(Vector2(one.x if one.has_way else 0.0, Stash.FLOOR - above)) / zoom).floor()
	var to := Vector2(0, -signi(one.floors) if one.floors != 0 else 1)
	var side := 0.0
	if not one.has_way:
		at.x = floorf(room.x / 2.0)
	elif at.x < EDGE or at.x > room.x - EDGE:
		side = -1.0 if at.x < EDGE else 1.0
		at.x = 9.0 if side < 0.0 else room.x - 10.0
		to = Vector2(side, -signi(one.floors))
	if taken.any(func(other: Vector2) -> bool: return absf(other.x - at.x) < 16.0 and absf(other.y - at.y) < 16.0):
		return
	taken.append(at)
	_arrow(at, to, color)
	var many := 1 + int(one.left > 0.25) + int(one.left > 0.6)
	var grows := 4.0 if one.sort >= Sort.KNOCK else 3.0
	for way: float in ([-1.0, 1.0] if side == 0.0 else [-side]):
		for i in many: # bars like a sound that spreads, more of them the louder it is
			var tall := 3.0 + i * grows
			var bar := Rect2(at.x + way * (7.0 + i * 3.0), at.y - floorf(tall / 2.0), 1, tall)
			draw_rect(Rect2(bar.position + Vector2.ONE, bar.size), Color(0, 0, 0, ink * 0.6))
			draw_rect(bar, color)
