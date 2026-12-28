class_name WatchGear
extends RefCounted
## What the police watch their floor with, besides the cameras on the walls (`game.alife.watch_gear`): three tripod cameras and
## three motion sensors, the same things that anybody can set up (see Gadgets). They lie in a case in the control room at first.
## Officers put one up every now and then where they think it matters (DeedsOfGear.SetUpGear), ask somebody they took in to do one
## (DeedsOfGear.AskToSetUp), and Kowalski asks the survivor (Quartermaster, "gear"). All of it is connected to the computer in the
## control room, and whoever sits there reads it: DeedsOfScreens.WatchScreens.
##
## Nobody knows more than what the gear shows. A camera shows who stands there. A sensor only says that something moved.

const CAMERA := "tripod_camera"
const SENSOR := "motion_sensor"
const CASE := "GearCase"
const CASE_AT := 356.0
## Beside the door of the control room, for those who are not let in there.
const HANDED_IN_AT := 800.0
## Where one makes sense: what goes there, the room, the spot, which way it looks, how much it matters by itself, what they call
## the place, and whether somebody without keys and without a gun can be sent there.
const SPOTS := {
	"stairs": [SENSOR, "stairs_20", 516.0, 1.0, 1.0, "in the stairwell", true],
	"generator": [CAMERA, "machine_20", 650.0, -1.0, 0.95, "at the generator", false],
	"lifts": [SENSOR, "hall_20_north", 452.0, 1.0, 0.8, "at the elevator", true],
	"mail_door": [CAMERA, "hall_20_north", 1700.0, 1.0, 0.7, "at the mailroom door", true],
	"east": [SENSOR, "hall_20_east", 540.0, 1.0, 0.65, "in the east hall", true],
	"south": [CAMERA, "hall_20_south", 250.0, 1.0, 0.6, "in the south hall", true],
	"west": [SENSOR, "hall_20_west", 500.0, 1.0, 0.55, "in the west hall", true],
	"east_end": [CAMERA, "hall_20_east", 640.0, -1.0, 0.5, "at the end of the east hall", true],
	"engine": [SENSOR, "machine_20", 560.0, 1.0, 0.45, "in the machine room", false],
	"mail": [CAMERA, "mailroom_20", 300.0, 1.0, 0.4, "in the mailroom", false],
	"mail_vent": [SENSOR, "mailroom_20", 1030.0, 1.0, 0.35, "at the vent in the mailroom", false],
	"above": [CAMERA, "stairs_21", 610.0, -1.0, 0.55, "on the landing of 21", false],
}
## Two of a kind closer together than this do the same job.
const SAME := 260.0
const SENSOR_AT := 226.0
## How much it counts that they fear a place or know that it was there, and for how many hours they think of that.
const FEARED := 0.4
const WAS_THERE := 0.5
const MOVED_THERE := 0.15
const RECENT := 48.0
## How much better another spot has to be before one is carried over there.
const WORTH_MOVING := 0.25
## So many entries they keep in mind, and how long.
const KEEPS := 40
const KEEPS_FOR := 96.0
## Who walks past a sensor says so on the radio, or in the room. So long before and after, in hours.
const ACCOUNTED := 0.1
## From so many movements on they see a habit in it.
const HABIT := 4

## Numbers of what is connected to their computer.
var tags := []
## What a sensor felt that none of theirs was: [{place, x, at}], the oldest first.
var moves := []
## Where it was on a screen: [{place, at, what}].
var seen := []
## By id: {place, at, woman} of everybody else who was on a screen.
var people := {}
## By number: until when that sensor was read.
var read := {}
## By number: what has gone dark and nobody replaced yet, as far as whoever watches has seen: {kind, place}.
var lost := {}
## What is pinned on the map in the office: [{place, x, at, what}], see SightingMap.
var pins := []
var _game: Game


func _init(game: Game) -> void:
	_game = game


static func room() -> String:
	return Building.place(Building.NYPD.screens.room)


static func is_gear(id: String) -> bool:
	return id in [CAMERA, SENSOR]


## In their words.
static func where(game: Game, place: String) -> String:
	for spot: String in SPOTS:
		if Building.place(SPOTS[spot][1]) == place and Building.HALLS.values().any(func(halls: Array) -> bool: return SPOTS[spot][1] in halls) == false:
			return SPOTS[spot][5]
	return "in the %s" % game.place_called(place).place_name.to_lower()


# --- where it is ----------------------------------------------------------------------------------------------------------

func case() -> Stash:
	var it := _game.place_called(room()).get_node_or_null(CASE) as Stash if Flats.exists(room()) else null
	if it:
		it._fill() # nobody was in that room yet
	return it


func in_case(kind: String) -> int:
	return case().items.filter(func(item: Item) -> bool: return item != null and item.id == kind).size() if case() else 0


## Out of the case. It keeps the number it had. Null when there is none.
func take_out(kind: String) -> Item:
	for i in case().items.size() if case() else 0:
		var item: Item = case().items[i]
		if item and item.id == kind:
			case().items[i] = null
			case().changed()
			return item
	return null


func put_back(kind: String) -> bool:
	if case() == null or not null in case().items:
		return false
	case().items[case().items.find(null)] = Item.new(kind)
	case().changed()
	return true


## All of theirs that stands and works: [path, row].
func up() -> Array:
	return _game.gadgets.all().filter(func(found: Array) -> bool: return found[1][4].tag in linked() and not found[1][4].broken)


static func middle_of(row: Array) -> float:
	return row[1] + Gadgets.picture(row[4].id).get_width() / 2.0


## What does the job of a spot, no matter who set it up, or [].
func at_spot(spot: String) -> Array:
	var about: Array = SPOTS[spot]
	for found: Array in up():
		if found[1][4].id == about[0] and found[0] == Building.place(about[1]) and absf(middle_of(found[1]) - about[2]) < SAME:
			return found
	return []


## Theirs, and whatever the survivor has connected to that computer.
func linked() -> Array:
	var all := tags.duplicate()
	var links := _links()
	for tag: int in links.get("tags", []):
		if not tag in all:
			all.append(tag)
	return all


func _links() -> Dictionary:
	if not _game.is_loaded(room()):
		return {}
	var computer := _game.place_called(room()).get_node_or_null("Computer") as Laptop
	return computer.links() if computer else {}


## Their computer shows it from now on. It makes no sound for that: somebody walks there all day.
func connect_to(tag: int) -> void:
	if not tag in tags:
		tags.append(tag)
	_game.place_called(room())
	var links := _links()
	if links and not tag in links.tags:
		links.tags.append(tag)
		links.quiet = true


# --- where it goes --------------------------------------------------------------------------------------------------------

## By itself, by what they are afraid of, by where they know it was, and by where something moved.
func worth(spot: String, one: Civilian) -> float:
	var about: Array = SPOTS[spot]
	var place := Building.place(about[1])
	var much: float = about[4] + FEARED * one.mind.fears(place)
	var known := one.mind.senses.last_known(Mind.IT)
	if known and known.place == place and now() - known.at < RECENT:
		much += WAS_THERE
	return much + MOVED_THERE * minf(3.0, moves.filter(func(move: Dictionary) -> bool: return move.place == place and now() - move.at < RECENT).size())


func _is_open(spot: String) -> bool:
	var place := Building.place(SPOTS[spot][1])
	return Flats.exists(place) and (not _game.building.post_shut or _game.building.floor_of(place) == Police.FLOOR)


## The best place for one of these that has none yet, or "". `kind` can be "" for either. `safe` leaves out what takes a key or a gun.
func free_spot(one: Civilian, kind := "", safe := false) -> String:
	var best := ""
	for spot: String in SPOTS:
		if (kind == "" or SPOTS[spot][0] == kind) and (not safe or SPOTS[spot][6]) and _is_open(spot) and not _is_promised(spot) and at_spot(spot).is_empty() and (best == "" or worth(spot, one) > worth(best, one)):
			best = spot
	return best


## What to set up next out of the case: the spot, or "".
func next(one: Civilian, safe := false) -> String:
	var best := ""
	for kind: String in [CAMERA, SENSOR]:
		var spot := free_spot(one, kind, safe) if in_case(kind) > 0 else ""
		if spot and (best == "" or worth(spot, one) > worth(best, one)):
			best = spot
	return best


## Somebody is on the way there with one: the survivor, or somebody they took in.
func _is_promised(spot: String) -> bool:
	return _game.alife.quartermaster.open == "gear" and _game.alife.quartermaster.spot == spot or _game.alife.alive().any(func(one: Folk) -> bool: return one.memory.get("sets_gear", "") == spot)


## One that stands where it matters much less than somewhere else: [the spot it is at, the spot it should go to], or [].
func to_move(one: Civilian) -> Array:
	for kind: String in [CAMERA, SENSOR]:
		var to := free_spot(one, kind)
		if to == "" or in_case(kind) > 0:
			continue
		var least := ""
		for spot: String in SPOTS:
			if SPOTS[spot][0] == kind and at_spot(spot) and at_spot(spot)[1][4].tag in tags and at_spot(spot)[1][4].get("by", "") != "player" and (least == "" or worth(spot, one) < worth(least, one)):
				least = spot
		if least and worth(to, one) - worth(least, one) > WORTH_MOVING:
			return [least, to]
	return []


## Stands there from now on, and is connected.
func set_up(spot: String) -> void:
	var about: Array = SPOTS[spot]
	var wide := Gadgets.picture(about[0]).get_size()
	var gadgets := _game.gadgets
	gadgets.last_tag += 1
	var row := [Gadgets.KIND, roundf(about[2] - wide.x / 2.0), (SENSOR_AT if about[0] == SENSOR else Gadgets.FOOT - wide.y), about[3], {id = about[0], tag = gadgets.last_tag, broken = false, log = []}]
	var path := Building.place(about[1])
	if about[0] == SENSOR:
		gadgets.fill_up(row)
	_sweep_up(path, about)
	(_game.hauling.stands.get_or_add(path, []) as Array).append(row)
	if _game.is_loaded(path):
		Gadgets.put_up(_game.place_called(path), row)
	connect_to(row[4].tag)


## What is left of the one that stood there before.
func _sweep_up(path: String, about: Array) -> void:
	for found: Array in _game.gadgets.all():
		if found[0] == path and found[1][4].broken and found[1][4].id == about[0] and absf(middle_of(found[1]) - about[2]) < SAME:
			_take_away(found)


func _take_away(found: Array) -> void:
	(_game.hauling.stands[found[0]] as Array).erase(found[1])
	if _game.is_loaded(found[0]):
		for node in _game.place_called(found[0]).get_children():
			if (node is MotionSensor or node is TripodCamera) and node.kept == found[1]:
				node.remove_from_group("interactables")
				node.queue_free()


## Whoever stands before it takes it along.
func take_down(spot: String) -> bool:
	var found := at_spot(spot)
	if found.is_empty():
		return false
	_take_away(found)
	return true


# --- reading it -----------------------------------------------------------------------------------------------------------

func now() -> float:
	return _game.traces.now()


## The tripods that show something, for whoever sits there.
func cameras() -> Array:
	var all := []
	for found: Array in up():
		if found[1][4].id == CAMERA:
			all.append_array(_game.place_called(found[0]).get_children().filter(func(node: Node) -> bool: return node is TripodCamera and node.kept == found[1]))
	return all


## Sensors of theirs that will be empty in that many hours, the one that matters most first: [spot]. They see it on the computer.
func empty_ones(within := 0.0) -> Array:
	return SPOTS.keys().filter(func(spot: String) -> bool: return SPOTS[spot][0] == SENSOR and at_spot(spot) != [] and at_spot(spot)[1][4].tag in tags and at_spot(spot)[1][4].get("runs_out", INF) - now() <= within)


## A picture that stays black although it had one, or a sensor that does not answer any more. The one that is new, or {}.
func misses() -> Dictionary:
	var new := {}
	var there := {}
	for found: Array in _game.gadgets.all():
		if not found[1][4].broken:
			there[found[1][4].tag] = true
		elif found[1][4].tag in tags and not lost.has(found[1][4].tag):
			new = {kind = found[1][4].id, place = found[0]}
			lost[found[1][4].tag] = new
	for tag: int in lost.keys():
		if there.has(tag): # somebody has only carried it elsewhere
			lost.erase(tag)
	return new


## Somebody brought a new one, or what makes one.
func is_replaced(kind: String) -> void:
	for tag: int in lost:
		if lost[tag].kind == kind:
			lost.erase(tag)
			tags.erase(tag)
			return


## What nobody has pinned on the map yet, of all that whoever does it knows.
func unpinned(one: Civilian) -> Array:
	var since: float = pins[-1].at if pins else -INF
	var all := seen.filter(func(it: Dictionary) -> bool: return it.at > since)
	all.append_array(moves.filter(func(it: Dictionary) -> bool: return it.at > since).map(func(it: Dictionary) -> Dictionary: return it.merged({what = "moved"})))
	var known := one.mind.senses.last_known(Mind.IT)
	if known and known.at > since and known.how != "heard" and not all.any(func(it: Dictionary) -> bool: return it.what == "it" and it.place == known.place and absf(it.at - known.at) < 0.5):
		all.append({place = known.place, x = known.x, at = known.at, what = "it"})
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	return all


func pin_all(one: Civilian) -> void:
	for it: Dictionary in unpinned(one):
		pins.append({place = it.place, x = it.get("x", -1.0), at = it.at, what = it.what})
	while pins.size() > KEEPS:
		pins.pop_front()


## What the sensors have felt since somebody last read them, and nobody of theirs can explain. The newest one, or {}.
func reads_sensors(by: Civilian) -> Dictionary:
	var news := {}
	for found: Array in up():
		if found[1][4].id != SENSOR:
			continue
		var tag: int = found[1][4].tag
		var since: float = read.get(tag, -INF)
		read[tag] = now()
		for entry: Array in found[1][4].log:
			if entry[1] <= since or _was_one_of_us(found[0], entry, by):
				continue
			if moves and moves[-1].place == found[0] and entry[0] - moves[-1].at < ACCOUNTED:
				continue
			var move := {place = found[0], x = middle_of(found[1]), at = entry[1]}
			moves.append(move)
			if news.is_empty() or move.at > news.at:
				news = move
	while moves and (moves.size() > KEEPS or now() - moves[0].at > KEEPS_FOR):
		moves.pop_front()
	return news


## They ask on the radio who that was. Only those who are still alive can answer, and they say where they were.
func _was_one_of_us(place: String, entry: Array, by: Civilian) -> bool:
	if _game.alife.holding.is_colleague() and entry[3]:
		return true
	for one: Folk in _game.alife.alive():
		if one != by and (one is Officer or one is Civilian and Custody._is_here(one)) and one.is_awake() and one.mind.been.get(place, -INF) > entry[0] - ACCOUNTED:
			return true
	return by.mind.been.get(place, -INF) > entry[0] - ACCOUNTED


func saw_it(place: String, what: String, x := -1.0) -> void:
	if seen and seen[-1].place == place and now() - seen[-1].at < 0.5:
		seen[-1].at = now()
		return
	seen.append({place = place, x = x, at = now(), what = what})
	if seen.size() > KEEPS:
		seen.pop_front()


func saw_person(one: Person, place: String) -> void:
	people[one.id_of()] = {place = place, at = now(), woman = one.is_woman() if one is Convert else one.get("data") != null and one.data.get("woman", false)}


## Where most of what nobody can explain happens, and between which hours: {place, from, to, many}, or {}.
func habit() -> Dictionary:
	var all := (moves + seen).filter(func(one: Dictionary) -> bool: return now() - one.at < KEEPS_FOR)
	if all.size() < HABIT:
		return {}
	var places := {}
	for one: Dictionary in all:
		places[one.place] = places.get(one.place, 0) + 1
	var most: String = places.keys().reduce(func(a: String, b: String) -> String: return a if places[a] >= places[b] else b)
	var best := {}
	for from in 24: # six hours of the day with the most of it
		var many := all.filter(func(one: Dictionary) -> bool: return fposmod(fposmod(one.at, 24.0) - from, 24.0) < 6.0).size()
		if best.is_empty() or many > best.many:
			best = {place = most, from = from, to = (from + 6) % 24, many = many}
	return best if best.many * 3 >= all.size() * 2 else {}


# --- keeping it -----------------------------------------------------------------------------------------------------------

func words() -> String:
	return "%d cameras and %d sensors up, %d and %d in the case" % [cameras().size(), up().size() - cameras().size(), in_case(CAMERA), in_case(SENSOR)]


func to_save() -> Dictionary:
	return {tags = tags.duplicate(), moves = moves.duplicate(true), seen = seen.duplicate(true), people = people.duplicate(true), read = read.duplicate(), lost = lost.duplicate(true), pins = pins.duplicate(true)}


func from_save(kept: Dictionary) -> void:
	tags = kept.get("tags", []).map(func(tag: Variant) -> int: return int(tag))
	moves = kept.get("moves", []).duplicate(true)
	seen = kept.get("seen", []).duplicate(true)
	people = kept.get("people", {}).duplicate(true)
	pins = kept.get("pins", []).duplicate(true)
	lost = {}
	for tag: Variant in kept.get("lost", {}):
		lost[int(tag)] = kept.lost[tag]
	read = {}
	for tag: Variant in kept.get("read", {}):
		read[int(tag)] = kept.read[tag]
