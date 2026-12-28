class_name Leads
extends RefCounted
## What the soldiers go after: a noise, slime, blood, prints, a grille that hangs open, a door that is broken in. One of
## them follows it from mark to mark with his light on, looks to both sides where it ends, and then they go on with what
## they were doing. The other one stays behind him, or in the camp. Each trace is news to them only once.

## How far he makes out a mark on the floor: with light on it, with goggles, in the dark.
const MARKS := Vector3(190.0, 110.0, 40.0)
const LOOKS_EVERY := 0.5
## Older marks than this, in hours, lead nowhere.
const FRESH := 4.0
## Marks further apart than this are not one trail. He has read everything this close to him.
const GAP := 700.0
const READS := 60.0
## At the end of it he goes so far to each side and looks round for so many seconds.
const SEARCHES := 140.0
const LOOKS_FOR := 2.6
const LOOKS_AT_THING := 2.2
## Seconds until he has had enough, and until the next trail, and the next noise.
const TIRES := 70.0
const RESTS := 45.0
const RESTS_AFTER_NOISE := 6.0
const FACES_IT := 1.4

const MARK_WORDS := {
	"foot": "\"Bare footprints. Too long for a person. It came through here.\"", "ooze": "\"Black slime, still wet. Lights on.\"",
	"smear": "\"Drag marks. Follow them.\"", "drag": "\"Drag marks. Follow them.\"",
	"blood": "\"Fresh blood. Someone's hurt.\"", "run": "\"Skid marks. Someone ran this way.\"", "print": "\"Shoe prints. We may have a survivor.\"",
	"bloody": "\"Bloody shoe prints. Someone walked through it.\"",
	"wet": "\"Wet prints. Less than a minute old.\"", "dirt": "\"Boot prints, from today.\"",
	"litter": "\"Someone stepped on this. Recent.\"",
	"vent": "\"This grille was kicked out from the inside.\"", "hatch": "\"Ceiling hatch is open. Watch it.\"",
	"door": "\"This door was forced.\"",
}
const YOURS := ["\"Fresh tracks. That's the resident we talked to.\"", "\"I know those prints. Our resident came through here. Minutes ago.\""]
const WANTED := ["\"That's our target. Tracks are minutes old. Weapons up.\"", "\"Same prints. Target came through here. Follow them.\""]
const ITS_MARKS := ["foot", "ooze", "smear", "drag"]
const YOUR_MARKS := ["run", "blood", "bloody", "print", "wet", "dirt", "litter"]

## {place, x, kind, side, at, who}, or {}. `who` is "it", "person" or "" for a thing. `kind` is "noise", "seen" or one of
## those above.
var now := {}
## Marks and things they know about, by key, with the hour they saw them.
var _read := {}
var _spots := []
var _looks := 0.0
var _spent := 0.0
var _rests := 0.0
var _look_in := 0.0
var _said := {}
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


func start_over() -> void:
	drop()
	_read.clear()
	_rests = 0.0


func is_on() -> bool:
	return not now.is_empty()


func drop() -> void:
	now = {}
	_spots.clear()
	_looks = 0.0
	_spent = 0.0
	_said.clear()


## The one who goes and looks.
func follower() -> Soldier:
	return _squad.leader() if _squad.task == Squad.Task.SEARCH else _squad.sweep.scout()


func words() -> String:
	return "%s in %s at %d" % [now.kind, Building.short(now.place), now.x] if now else "no trail"


# --- what makes them go ---------------------------------------------------------------------------------------------

func _may(man: Soldier) -> bool:
	return man != null and man.is_out() and _squad.task in [Squad.Task.SEARCH, Squad.Task.CAMP, Squad.Task.CHECKPOINT] and not _squad._packs and _squad._visits == "" \
		and _squad._target.is_empty() and _squad._lamps_left == 0 and _squad.sweep.brings == null and not _squad.sweep.is_with_you() and Conversation.current(_game) == null and not _squad.screening.uses(man) and not _squad.rescue.uses(man) \
		and not _squad.objectives.guards(man) # whoever is alone with residents does not leave them for a trail


func _has_hands_free(man: Soldier) -> bool:
	return man.does in [Soldier.Does.STANDS, Soldier.Does.WALKS, Soldier.Does.GUARDS, Soldier.Does.AIMS, Soldier.Does.READS]


## Something was heard or seen there. False when he cannot go now.
func go_to(place: String, x: float, kind: String, who: String) -> bool:
	var man := follower()
	if not _may(man) or not _has_hands_free(man) and not is_on() or now.is_empty() and _rests > 0.0 and kind != "seen":
		return false
	if _squad._inside and place != man.place:
		return false
	if place != man.place:
		var home := Building.home_of(Building.short(place))
		if Building.ROOMS.has(home): # as far as the door
			place = Building.place(Building.ROOMS[home][1])
			x = Building.ROOMS[home][2]
	if _game.building.floor_of(place) != _game.building.floor_of(man.place) or not _can_get_to(man, place, x):
		return false
	if now.is_empty():
		_spent = 0.0
	now = {place = place, x = _inside_of(place, x), kind = kind, side = signf(x - man.x) if place == man.place else 0.0, at = _game.traces.now(), who = who}
	_spots.clear()
	_looks = 0.0
	return true


func _can_get_to(man: Soldier, place: String, x: float) -> bool:
	if not _game.is_loaded(place):
		return false
	if place == man.place:
		return not _squad._is_barred(place, man.x, x) and Senses.doors_between(_game, place, man.x, x).is_empty()
	return not _squad._way_to(_squad._walks(man.place, man.x), place, x).is_empty()


func _inside_of(place: String, x: float) -> float:
	var level := _game.place_called(place)
	return clampf(x, level.walk_from + 24.0, level.walk_to - 24.0)


# --- every frame ------------------------------------------------------------------------------------------------------

## Looks at the floor in front of him, now and then.
func look(delta: float) -> void:
	_rests = maxf(0.0, _rests - delta)
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOKS_EVERY
	var man := follower()
	if is_on() or _rests > 0.0 or not _may(man) or not _has_hands_free(man) or not man.is_awake() or _squad.senses.are_off:
		return
	var reach := MARKS.x if man.gun_light_on or _game.building.is_bright(man.place) else (MARKS.y if man.sees == Soldier.Sees.NIGHT_VISION else MARKS.z)
	var best := {}
	for clue: Dictionary in signs_in(man.place):
		var gap: float = clue.x - man.x
		if gap * man.facing > -20.0 and absf(gap) < reach and (best.is_empty() or absf(gap) < absf(best.x - man.x)) and _can_get_to(man, man.place, clue.x):
			best = clue
	if best:
		_spent = 0.0
		_take(best, man)


## Everything there that is news to them, each as a lead.
func signs_in(place: String) -> Array:
	var building := _game.building
	var traces := _game.traces
	var level := _reads()
	var found := []
	for mark: Dictionary in traces.strange_in(place):
		if mark.kind in ITS_MARKS and Stats.notices(level, mark.kind, traces.age(mark)):
			found.append({place = place, x = mark.x, kind = mark.kind, side = mark.side, at = mark.at, who = "it"})
	if not _squad.is_cleared() and not _is_friend(): # else they know whose those are
		for mark: Dictionary in traces.in_place(place):
			if Traces.whose(mark) == "player" and mark.kind in YOUR_MARKS and not _watched_you(place, mark.at) and Stats.notices(level, mark.kind, traces.age(mark)) and traces.left(mark) * mark.strong > 0.25:
				found.append({place = place, x = mark.x, kind = mark.kind, side = mark.side, at = mark.at, who = "person"})
	found = found.filter(func(clue: Dictionary) -> bool: # how old it is and where it leads, as well as he can tell
		var told := Stats.read(level, traces.now() - clue.at, clue.side, Stats.seed_of(clue))
		clue.side = told.side
		return told.age < FRESH)
	for thing: Array in _things_in(place):
		found.append({place = place, x = thing[1], kind = thing[0], side = 0.0, at = 0.0, who = ""})
	return found.filter(func(clue: Dictionary) -> bool: return not _read.has(_key(clue)) or clue.at > _read[_key(clue)] + 0.5)


func _is_friend() -> bool:
	var man := follower()
	return _squad.outlaw == "" and man != null and man.mind != null and man.mind.tracks.is_friend("player")


## Whether one of them had the survivor before his eyes at that hour, and they have nothing against them.
func _watched_you(place: String, at: float) -> bool:
	return _squad.outlaw == "" and _squad.men.any(func(man: Soldier) -> bool: return man.mind != null and man.memory.get("met", false) and man.mind.tracks.has_watched("player", place, at))


## How well the one who looks reads tracks.
func _reads() -> int:
	var man := follower()
	return int(Cast.of(man.look, "intelligence")) if man else Stats.USUAL


## Holes and broken doors: [kind, x].
func _things_in(place: String) -> Array:
	var building := _game.building
	var short := Building.short(place)
	var found := []
	var level := _game.place_called(place)
	if building.hatches.has(short) and level.has_node("CeilingHatch"):
		found.append(["hatch", (level.get_node("CeilingHatch") as Node2D).position.x])
	for node in level.get_children():
		if node is Vent and building.vents_open.has(node.room) and not building.vents_sealed.has(node.room):
			found.append(["vent", node.position.x])
		elif node is SideDoor and node.broken:
			found.append(["door", node.middle()])
	for room: String in Building.ROOMS:
		if Building.ROOMS[room][1] == short and building.doors.get(Building.place(room), 1) == 0:
			found.append(["door", Building.ROOMS[room][2]])
	return found


static func _key(clue: Dictionary) -> String:
	return "%s %s %d" % [clue.place, clue.kind, roundi(clue.x)]


## All that lies there within `reach` is no news any more.
func know(place: String, x: float, reach := READS) -> void:
	for clue: Dictionary in signs_in(place):
		if absf(clue.x - x) < reach:
			_read[_key(clue)] = _game.traces.now()


func _take(clue: Dictionary, man: Soldier) -> void:
	now = clue
	_spots.clear()
	_looks = 0.0
	if not man.is_shown() or _squad._says_wait > 0.0:
		return
	var is_yours: bool = clue.who == "person" and Stats.is_recent(_game.traces.now() - clue.at) and (_squad.outlaw != "" or man.memory.get("met", false))
	if is_yours and not _said.has("yours"): # fresh as that is, he can tell whose it is
		_said.yours = true
		_said[clue.kind] = true
		_squad._say((WANTED if _squad.outlaw else YOURS).pick_random(), man)
	elif not _said.has(clue.kind) and MARK_WORDS.has(clue.kind):
		_said[clue.kind] = true
		_squad._say(MARK_WORDS[clue.kind], man)


## In place of whatever they were doing. True while he follows something.
func follow(delta: float) -> bool:
	if not is_on():
		return false
	var man := follower()
	if not _may(man) or not man.is_awake() or _squad._inside and now.place != man.place:
		drop()
		return false
	_spent += delta
	var comes_along := _squad.task == Squad.Task.SEARCH and not _squad.sweep.solo and not _squad._inside
	if comes_along: # all of them at once, or each would walk as often as there are others
		_squad._follow(delta)
	for other in _squad.men:
		if other != man and other.is_awake() and not _squad.screening.uses(other) and not comes_along:
			if not _squad._inside or _squad.sweep.solo:
				_squad._have_day(_squad.men.find(other), delta)
			else:
				other.start(Soldier.Does.GUARDS)
	if man.does in [Soldier.Does.RELOADS, Soldier.Does.FLINCHES, Soldier.Does.LANDS, Soldier.Does.FALLS]:
		return true
	if _spent > TIRES:
		_end(man)
		return false
	if _looks > 0.0:
		_looks -= delta
		if _looks <= 0.0:
			_go_on(man)
		return is_on()
	var to: float = _spots[0] if _spots else now.x
	if not _squad._travel(man, now.place, to, Soldier.HURRIES if now.kind == "noise" and not _spots else Soldier.WALKS, delta):
		return true
	if man.place != now.place: # the way is gone
		_end(man)
		return false
	know(now.place, to)
	if now.kind in ITS_MARKS + YOUR_MARKS and _spots.is_empty(): # he does not stop at every step of it
		_go_on(man)
		return is_on()
	man.start(Soldier.Does.AIMS)
	_looks = LOOKS_AT_THING if now.who == "" else LOOKS_FOR
	return true


## The next mark, or else a look to both sides, or else that was all.
func _go_on(man: Soldier) -> void:
	var next := _next(man)
	if next:
		_take(next, man)
		return
	if _spots:
		_spots.pop_front()
	elif not now.has("searched"):
		now.searched = true
		var first: float = now.side if now.side else man.facing
		for side: float in [first, -first]:
			var to := _inside_of(man.place, now.x + side * SEARCHES)
			if absf(to - now.x) > 40.0 and _can_get_to(man, man.place, to):
				_spots.append(to)
	if _spots.is_empty():
		_end(man)


## The nearest mark that is news, rather ahead than behind, also round the corner or on the stairs.
func _next(man: Soldier) -> Dictionary:
	var best := {}
	var least := INF
	for clue: Dictionary in signs_in(man.place):
		var gap: float = clue.x - man.x
		var cost := absf(gap) + (500.0 if now.side and gap * now.side < -20.0 else 0.0)
		if absf(gap) < GAP and cost < least and (now.who == "" or clue.who in ["", now.who]) and _can_get_to(man, man.place, clue.x):
			least = cost
			best = clue
	if best or _squad._inside:
		return best
	for way: Array in _game.building.ways(man.place):
		if not way[3] in [Building.Way.CORNER, Building.Way.STAIRS] or _squad._is_rope(way[0], man.place) or absf(way[1] - man.x) > GAP or not _game.is_loaded(way[0]) or now.side and (way[1] - man.x) * now.side < -20.0:
			continue
		for clue: Dictionary in signs_in(way[0]):
			var cost := absf(way[1] - man.x) + absf(clue.x - way[2])
			if clue.who != "" and cost < minf(least, GAP * 1.3) and (now.who == "" or clue.who == now.who) and _can_get_to(man, way[0], clue.x):
				least = cost
				best = clue
	return best


func _end(man: Soldier) -> void:
	know(man.place, man.x, GAP)
	_rests = RESTS_AFTER_NOISE if now.kind == "noise" else RESTS
	if man.is_shown() and _squad._says_wait <= 0.0:
		_squad._say(["\"Trail ends here. Back to the search.\"", "\"Nothing. Moving on.\"", "\"Lost the trail. Stay alert.\""].pick_random(), man)
	drop()
	man.start(Soldier.Does.STANDS)
