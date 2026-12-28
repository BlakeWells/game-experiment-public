class_name ItsHunt
extends RefCounted
## How the Mimic gets at people who stay in their rooms. It keeps a list of rooms in which it takes somebody to be, from what it
## saw, heard and smelled, from light under a door and from doors that held, and it goes through them one after the other,
## and through whatever else lies around its nest. It goes in through the grille; only angry, or where there is none, it takes
## the door. It hunts for as long as it is short of bodies: one to eat, and one to turn when it is time for that.
##
## It never asks who lives where. The survivor's own home is left out, see Mimic._comes_by_vent.

## What makes a room suspicious, from 0 to 1, and in how many hours half of that is forgotten.
const SAW := 1.0
const HEARD := 0.7
const SMELLED := 0.6
const HELD := 0.5
const LIGHT := 0.35
const FADES := 10.0
## Any other room near its nest, and so much less for each floor in between. After having looked through one it leaves it alone for so
## many hours, unless there is something new.
const ANY := 0.12
const FARTHER := 0.05
const LEAVES_ALONE := 14.0
const FAR := 0.75
## How likely it smells through a door that somebody is in there, when it comes by. How near it has to come to that door.
const SMELLS := 0.5
const AT_DOOR := 24.0
## Where many live it smells of them, up and down the stairs. Each person there is smelled so likely while it is in a stairwell or a
## hall next to that floor, once for each time it comes by, and it keeps in mind for so many hours how many that were.
const CROWD_SMELLS := 0.35
const CROWD_FOR := 24.0
const CROWD := 3
const EACH := 0.05
## At a door that is shut in its face it takes the grille instead so often. Boards, and each time the door held, add to that.
const LIKES := 0.6
const BOARDS := 0.25
const MORE := 0.2
const MOST := 0.95
const COUNTS := 0.3
## With nobody to be found for so many hours it goes for a body where nobody lives, as a last resort.
const LAST_RESORT := 40.0
## Seconds that it scrapes at the grille, how loud that is, how long it takes at the most to get there, and how fast it crawls.
const SCRAPES := 1.6
const LOUD := 0.6
const LONGEST := 170.0
const FAST := 84.0
## Seconds between two looks at what it knows, and hours that it spends in a room.
const THINKS := 0.5
const STAYS := 0.6
## Somebody it lost in a room and finds there again within so many hours hid from it. After that it opens closets.
const FOOLED := 1.0
## So many hours it hunts after it was driven off and has healed.
const OUT_FOR := 3.0

## By room, the short name: {score, at, held, looked}.
var rooms := {}
## Since when it is short of somebody, or INF, and how many it has killed on which day.
var short_since := INF
## Where it last knew of whoever drove it off: [place, x], or ["", 0] when it had no idea. Empty once it has been there.
var goes_back := []
## It is on a hunt until then, whatever it has in its nest, or until it killed somebody.
var out_until := -INF
## By floor: {n, at}, how many people it smelled there.
var crowds := {}
## Nobody was to be found for LAST_RESORT hours. True until it senses somebody again.
var gave_up := false
var killed := {}
## In hours, when the last resident died by one of them. And whom it goes for all the same, an id.
var last_kill := -INF
var fancies := ""
var respects_until := -INF
var off_floor := 0
## How often it came in by a grille and by a door, for the console.
var came := {vent = 0, door = 0}
var room := ""
var _who := ""
var _duct := ""
var _spot := 0.0
var _left := 0.0
var _scrapes := 0.0
var _beat := 0.0
var _thinks := 0.0
var _news := {}
var _door := ""
var _by := ""
## Rooms with a closet in which it found nobody, and when.
var _found_nobody := {}
## What it knows about grilles that are welded shut.
var welds: ItsWelds
## And about the elevator shaft to floor 20.
var shaft: ItsShaft
## And about violet lamps.
var lamps: ItsLamps
## And about the battery lights that people set up.
var smashing: ItsSmashing
## Where it takes people to sleep.
var sleepers: ItsSleepers
## Whom it leaves to a convert.
var envoys: ItsEnvoys
var _it: Mimic
var _game: Game


func _init(it: Mimic, game: Game) -> void:
	_it = it
	_game = game
	welds = ItsWelds.new(it, game)
	shaft = ItsShaft.new(it, game)
	lamps = ItsLamps.new(it, game)
	smashing = ItsSmashing.new(it, game)
	sleepers = ItsSleepers.new(it, game)
	envoys = ItsEnvoys.new(it, game)


# --- what it suspects ---------------------------------------------------------------------------------------------

func suspect(where: String, how_much: float) -> void:
	if where == "" or not Building.ROOMS.has(where) or Building.place(where) == Mimic.APARTMENT or Building.place(where) == _it.nest:
		return
	var one := _of(where)
	one.score = clampf(maxf(score(where), how_much) + 0.1 * minf(score(where), how_much), 0.0, 1.5)
	one.at = _game.traces.now()


func _of(where: String) -> Dictionary:
	return rooms.get_or_add(where, {score = 0.0, at = -INF, held = 0, looked = -INF})


## What is left of that by now.
func score(where: String) -> float:
	var one: Dictionary = rooms.get(where, {})
	return one.score * pow(0.5, (_game.traces.now() - one.at) / FADES) if one and one.score > 0.0 else 0.0


## Every room that it or a convert has anything on.
func rooms_in_mind() -> Array:
	return rooms.keys() + sleepers.signs.keys().filter(func(where: String) -> bool: return not rooms.has(where))


## That somebody is in there now, or sleeps there.
func how_sure(where: String) -> float:
	return maxf(score(where), sleepers.chance(where))


## Whom it takes to be in there, or "".
func who_is_in(where: String) -> String:
	var best := ""
	var last := Mimic.FORGETS_MEN
	for who: String in _it.senses.knows:
		var known: Dictionary = _it.senses.knows[who]
		if known.place != "" and Building.home_of(Building.short(known.place)) == where and _game.traces.now() - known.at < last:
			best = who
			last = _game.traces.now() - known.at
	return best


## Called all the time: what its senses told it goes on the list.
func mind(delta: float) -> void:
	welds.mind()
	envoys.mind(delta)
	_thinks -= delta
	if _thinks > 0.0:
		return
	_thinks = THINKS
	lamps.mind()
	shaft.mind()
	var now := _game.traces.now()
	for who: String in _it.senses.knows:
		var known: Dictionary = _it.senses.knows[who]
		if known.place == "" or known.at <= _news.get(who, -INF) or _game.building.is_hall(known.place):
			continue
		_news[who] = known.at
		if who != "player":
			gave_up = false
		suspect(Building.home_of(Building.short(known.place)), {"saw": SAW, "went": SAW, "track": SAW, "told": SAW, "heard": HEARD, "felt": HEARD}.get(known.how, SMELLED))
	_mind_doors()
	_mind_crowds()
	if _it.senses.has("player") and _it.is_here():
		for where: String in _found_nobody:
			if now - _found_nobody[where] < FOOLED and (_it.place == where or _it.place == _game.building.section_of(where)):
				_it.learned["closets"] = maxf(_it.learned.get("closets", 0.0), Mimic.LEARNED)
	if not is_short():
		short_since = INF
	elif short_since == INF:
		short_since = now
	sleepers.mind()


## On its way through a hall: a smell under a door, and light.
func _mind_doors() -> void:
	if not _game.building.is_hall(_it.place) or _it.looks_human():
		return
	var at := ""
	for way: Array in _game.building.ways(_it.place):
		if way[3] == Building.Way.DOOR and absf(way[1] - _it.x) < AT_DOOR:
			at = way[0]
	if at == _door:
		return
	_door = at
	if at == "":
		return
	if _it._is_lit(at):
		suspect(Building.short(at), LIGHT)
		sleepers.add_sign(at, "light")
	if randf() < SMELLS * (1.4 if _it.hunger.is_hungry() else 1.0) and _game.alife.alive().any(func(one: Folk) -> bool: return one.place == at):
		suspect(Building.short(at), SMELLED)
		sleepers.add_sign(at, "night" if ItsSleepers.is_night(_game.clock.hour) else "day")


## Many people smell farther than one. It smells how many there are on the floors next to it, not where.
func _mind_crowds() -> void:
	if _it.place == _by or not (_game.building.is_hall(_it.place) or _it.place.contains("stairs")):
		return
	_by = _it.place
	var here := _game.building.floor_of(_it.place)
	for other: int in [here - 1, here, here + 1]:
		var n := 0
		for one: Folk in _game.alife.alive():
			if _game.building.floor_of(one.place) == other and randf() < CROWD_SMELLS:
				n += 1
		var known: Dictionary = crowds.get(other, {n = 0, at = -INF})
		if n >= known.n or _game.traces.now() - known.at > CROWD_FOR:
			crowds[other] = {n = n, at = _game.traces.now()}


## How many it takes to be on that floor, if they are many.
func crowd_on(level: int) -> int:
	var known: Dictionary = crowds.get(level, {n = 0, at = -INF})
	return known.n if known.n >= CROWD and _game.traces.now() - known.at < CROWD_FOR else 0


## Nobody there after all, or nobody any more.
func looked_through(path: String) -> void:
	var where := Building.home_of(Building.short(path))
	if not Building.ROOMS.has(where):
		return
	sleepers.looked_through(where)
	var one := _of(where)
	one.score = 0.0
	one.looked = _game.traces.now()
	one.held = 0
	if _game.is_loaded(path) and _game.place_called(path).get_children().any(func(node: Node) -> bool: return node is Closet and not node.bare):
		_found_nobody[path] = _game.traces.now()


## It was in there and did not get through with it. It still suspects somebody, but it lets some time pass.
func looked_into(path: String) -> void:
	var where := Building.home_of(Building.short(path))
	if Building.ROOMS.has(where):
		sleepers.looked_into(where)
		_gives_less_for(where)


func _gives_less_for(where: String) -> void:
	_of(where).score = score(where) * 0.4
	_of(where).at = _game.traces.now()
	_of(where).looked = _game.traces.now()


# --- whether it hunts, and where ------------------------------------------------------------------------------------

## So many hours pass between two residents that it and its converts kill, whoever of them does it. With one resident on each floor
## that lasts into the second week (the designer: almost empty by then, half to three quarters of them dead).
## The converts are done with theirs sooner than it is itself, so most of the killing is up to them.
const EVERY := 36.0
const EVERY_OF_THEIRS := 24.0
## Armed people who drove it off it does not look for again before so many hours are over: it goes on its next hunt somewhere else.
## When they shoot at it before that it runs for the next grille, and fights only where there is none. For the survivor none of this holds.
const RESPECTS := 12.0
## With nothing left, no convert and no body, it is on the hunt day and night, one floor farther than else, breaks doors for it, and is
## back so soon after armed people drove it off. A flat that it looked through it leaves alone for only so long.
const RESPECTS_DESPERATE := 4.0
const LEAVES_ALONE_DESPERATE := 5.0
const EAGER := 2.0
const HELD_BACK := 0.5


## How many bodies it wants to have: one to eat. It turns what is left over, see Turning.
func wants_bodies() -> int:
	return 1


func bodies() -> int:
	return _game.carrion.food().filter(func(one: Carrion.Remains) -> bool: return one.id in _it.knows_food and one.body.left >= COUNTS and not _it.is_shut_out(_it.lies_at(one)[0])).size()


## It has converts that do the killing. It goes about, searches, watches people and sends its converts after them (ItsEnvoys), and
## only kills itself when it is hungry with nothing to eat, or when somebody tempts it, see Alife._mind_it.
func is_passive() -> bool:
	return not _game.converts.alive().is_empty()


## It has neither converts nor a body: nothing holds it back any more.
func is_desperate() -> bool:
	return not is_passive() and bodies() == 0


## How much sooner or later than else it goes for whom it watches.
func eagerness() -> float:
	return EAGER if is_desperate() else HELD_BACK if is_passive() else 1.0


## It goes out for somebody. Whoever drove it off gets no peace, whatever it has.
func is_short() -> bool:
	return _game.traces.now() < out_until or bodies() < wants_bodies() and not is_sated()


## It and its converts let residents live for a while, unless it is hungry with nothing to eat.
## The pace of the Mimic itself. `hours` is for its converts, who have their own.
func is_sated(hours := 0.0) -> bool:
	if hours <= 0.0:
		if is_passive():
			return not (_it.hunger.is_hungry() and bodies() == 0)
		if is_desperate():
			return false
		hours = EVERY
	return _game.traces.now() - last_kill < hours and not (_it.hunger.is_hungry() and bodies() == 0)


## Whom it has touched, and until when nothing makes it spare them.
const BUMPED_FOR := 0.2
## The same for whoever woke it.
const WOKEN_FOR := 0.5
var bumped := {}


func bumps_into(one: Soldier) -> void:
	bumped[one.id_of()] = _game.traces.now() + BUMPED_FOR


## Whom it lets go: unarmed residents while it is sated, but for the one it took a fancy to, and armed people for a while after they
## drove it off. The survivor never.
func spares(one: Soldier) -> bool:
	if _it.revenge.wants(one.id_of()) or _game.traces.now() < bumped.get(one.id_of(), -INF):
		return false
	if one is Folk and not one.can_shoot():
		return one.id_of() != fancies and is_sated()
	return respects()


func respects() -> bool:
	return _game.traces.now() < respects_until


## The floor where that was. Its own it never gives up.
func keeps_off(where: String) -> bool:
	return respects() and off_floor != _it.lives_on and _game.building.floor_of(where) == off_floor


## Somebody was killed, by it or by one of its converts.
func has_got(one: Soldier) -> void:
	killed[_game.clock.day] = killed.get(_game.clock.day, 0) + 1
	if one is Folk:
		last_kill = _game.traces.now()
		fancies = ""


func can_find_somebody() -> bool:
	return not has_no_hope()


## There is nobody left that it could find. Where nobody ever lived it knows that from the start.
func has_no_hope() -> bool:
	gave_up = gave_up or short_since < INF and _game.traces.now() - short_since > LAST_RESORT
	return gave_up or _game.alife.people.is_empty()


## It has had enough and runs for its nest. It keeps in mind where it last knew of somebody, before it forgets the rest.
func was_driven_off(by_men: bool) -> void:
	goes_back = ["", 0.0]
	out_until = -INF
	var last := _game.traces.now() - Mimic.FORGETS_MEN
	for who: String in _it.senses.knows:
		var known: Dictionary = _it.senses.knows[who]
		if known.place != "" and known.at > last:
			last = known.at
			goes_back = [known.place, known.x]
	if by_men:
		respects_until = _game.traces.now() + (RESPECTS_DESPERATE if is_desperate() else RESPECTS)
		off_floor = _game.building.floor_of(_it.place)
		goes_back = ["", 0.0]


## Driven off a while ago, and out for somebody again. It does not go to bed before that is over.
func is_out() -> bool:
	return not goes_back.is_empty() or _game.traces.now() < out_until


## Healed: out on a new hunt, first to where that was. True when it sets out there.
func comes_back() -> bool:
	if goes_back.is_empty() or _it.is_hurt():
		return false
	var where: String = goes_back[0]
	var at: float = goes_back[1]
	if _game.traces.now() >= out_until: # it just woke
		out_until = _game.traces.now() + OUT_FOR
	elif out_until - _game.traces.now() < OUT_FOR / 2.0: # it takes too long
		where = ""
	if where == "" or where == _it.place or _it._is_too_bright_for_it(where) or Building.is_duct(where) or _it._route(_it.place, _it.x, where, at).is_empty():
		goes_back = []
		return false
	var room := Building.home_of(Building.short(where))
	if where != Mimic.APARTMENT and _game.building.is_apartment(room):
		goes_back = []
		suspect(room, SAW)
		return begin(room)
	_it._floor = _game.building.floor_of(where)
	_it._visit = maxf(_it._visit, 120.0)
	_it.state = Mimic.State.ROAM
	_it._goal_in = where
	_it._goal = at
	return true


## Its next walk, if it is short of somebody. True when it sets out.
func sets_out() -> bool:
	if not is_short() or _it.is_hurt() or _it.looks_human() or _it.calm > 0.0 or _game.alife.people.is_empty():
		return false
	if lamps.goes_for_engine():
		return true
	var all := []
	var now := _game.traces.now()
	var desperate := is_desperate()
	for where: String in Building.ROOMS:
		var path := Building.place(where)
		var far := absi(_game.building.floor_of(path) - _it.lives_on)
		var many := crowd_on(_game.building.floor_of(path))
		if far > Mimic.JUMPS + int(many > 0 or desperate) or path in [_it.nest, Mimic.APARTMENT] or not Flats.exists(path) or _game.building.is_shut_in(path) or lamps.bar(where):
			continue
		var how_much := maxf(score(where), sleepers.worth(where))
		if how_much < 0.05:
			if now - rooms.get(where, {looked = -INF}).looked < (LEAVES_ALONE_DESPERATE if desperate else LEAVES_ALONE) or sleepers.is_ruled_out(where) or not _game.building.is_apartment(where):
				continue
			how_much = maxf(0.02, ANY - FARTHER * far) + EACH * many
		how_much *= pow(FAR, absi(_game.building.floor_of(path) - _game.building.floor_of(_it.place)))
		all.append([how_much + randf_range(0.0, 0.06), where])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for one: Array in all.slice(0, 5):
		if begin(one[1]):
			return true
	return false


## In by the grille, or by the door. False when there is no way in.
func begin(where: String) -> bool:
	var path := Building.place(where)
	if _is_inside(where): # not out by the grille and in again
		_it.calls.visit.begin(path, _it.has_learned("closets"), STAYS)
		_it.calls.visit.is_inside()
		_it._floor = _game.building.floor_of(path)
		_it._visit = maxf(_it._visit, 60.0)
		_it.state = Mimic.State.VISIT
		return true
	if _game.building.is_welded(where):
		if (welds.can and not _gets_through_door(path) or not welds.can and welds.is_worth_it() and randf() < LIKES) and by_grille(where, true):
			return true
	elif not (_it.is_angry() and _game.building.doors.get(path, 0) > 0) and by_grille(where):
		return true
	if not _it._is_unlocked(path) and not _it.is_angry() and not is_desperate() and maxf(score(where), sleepers.worth(where)) < LIGHT and not _it.hunger.is_hungry(): # not worth the noise
		return false
	if _it._route(_it.place, _it.x, path, Building.ROOMS[where][3]).is_empty():
		return false
	_it.calls.visit.begin(path, _it.has_learned("closets"), STAYS * 2.0)
	_it._floor = _game.building.floor_of(path)
	_it._visit = maxf(_it._visit, 90.0)
	_it.state = Mimic.State.VISIT
	return true


## In that flat, upstairs and in its closets as well.
func _is_inside(where: String) -> bool:
	return Building.home_of(Building.short(_it.place)) == where


## Nothing in that way that it would have to break.
func _gets_through_door(path: String) -> bool:
	return _it._is_unlocked(path) and not _it._route(_it.place, _it.x, path, Building.ROOMS[Building.short(path)][3]).is_empty()


# --- at a door that is shut -------------------------------------------------------------------------------------------

## True when it goes round by the grille instead.
func instead_of_door(where: String) -> bool:
	if who_is_in(where) == "" or _it.is_angry() or _it.place == Building.place(where):
		return false
	var boards := _it._barricade(Building.place(where))
	var likes: float = LIKES + (BOARDS if boards and boards.is_up() else 0.0) + MORE * rooms.get(where, {held = 0}).held
	return randf() < minf(MOST, likes) and by_grille(where)


## The door stood all of its blows. It remembers that, and tries the grille.
func door_held(where: String) -> bool:
	if where == "" or not Building.ROOMS.has(where) or Building.place(where) in [Mimic.APARTMENT, _it.place]:
		return false
	suspect(where, HELD)
	sleepers.add_sign(where, "held")
	_of(where).held += 1
	return by_grille(where)


# --- through the grille ---------------------------------------------------------------------------------------------------

## [the duct, x of the grille in it, x of it in the room], or [] when nothing gets in that way.
## A welded one only counts once it can break those, or `also_welded`.
func grille_of(where: String, also_welded := false) -> Array:
	if not Building.VENTS.has(where) or Building.place(where) == Mimic.APARTMENT or _game.building.is_hall(Building.place(where)):
		return []
	var duct := Building.place(Building.duct_of(where))
	for vent: Array in _game.building.vents_from(duct):
		if vent[0] == where and (vent[1] in ["open", "loose", "tight"] or vent[1] == "blocked" and (also_welded or welds.can)):
			return [duct, vent[3], vent[4]]
	return []


func by_grille(where: String, also_welded := false) -> bool:
	if _is_inside(where):
		return false
	var grille := grille_of(where, also_welded)
	if grille.is_empty() or _it.place != grille[0] and _it._route(_it.place, _it.x, grille[0], grille[1], false, -1, true, true).is_empty():
		return false
	room = where
	_who = who_is_in(where)
	_duct = grille[0]
	_spot = grille[1]
	_left = LONGEST + (ItsWelds.TAKES if _game.building.is_welded(where) else 0.0)
	welds.begin(where)
	_scrapes = SCRAPES
	_beat = 0.0
	_it._after_men = false
	_it._ambushes = false
	_it._lured = false
	_it._door = null
	_it._search = 0.0
	_it._looks = 0
	_it.calm = 0.0
	_it._way_for = []
	_it._floor = _game.building.floor_of(_duct)
	_it._visit = maxf(_it._visit, 60.0)
	_it.state = Mimic.State.SLIPS
	return true


func do(delta: float) -> void:
	_left -= delta
	var way: Array = _it._way_on if _it._way_for else []
	if _left <= 0.0 or grille_of(room, true).is_empty() or way and way[3] == Building.Way.DOOR and _it._door_between(_it.place, way[0]) != "": # somebody shut one
		_give_up()
		return
	if _scrapes <= 0.0 and _it.place == Building.place(room): # where somebody sees it, it takes a while to squeeze through, see Mimic._squeeze
		_is_in()
		return
	_it._play("walk")
	if _it.place != _duct or absf(_it.x - _spot) > 2.0 and _scrapes > 0.0:
		if _it._move(_spot, _duct, FAST, delta) and _it.state == Mimic.State.SLIPS and _it.place != _duct:
			_give_up()
		return
	if _game.building.is_welded(room):
		if welds.work(room, grille_of(room, true)[2], delta):
			_scrapes = 0.0
			if _game.building.is_welded(room): # it only looked
				_give_up()
		return
	if _scrapes > 0.0:
		_scrape(delta)
		return
	_game.building.known_vents[room] = true
	for vent: Array in _game.building.vents_from(_duct):
		if vent[0] == room and vent[1] != "drop":
			_it._way_on = [vent[2], vent[3], vent[4], Building.Way.VENT]
			_it._way_for = [_duct, vent[2]]
			_it._way_old = 0.0
			_it._move(vent[4], vent[2], FAST, delta)
	if _it.place == Building.place(room):
		_is_in()


## Whoever is in there and hears it can still get away.
func _scrape(delta: float) -> void:
	_it._play("listen")
	_scrapes -= delta
	_beat -= delta
	if _beat <= 0.0:
		_beat = 0.8
		_game.sounds.play_from(_duct, "kick", _game, _spot, LOUD)
		_game.alife.noise(Building.place(room), grille_of(room)[2], LOUD, _it)


## In there it goes by its senses again, and looks through all of it.
func _is_in() -> void:
	came.vent += 1
	_it.calls.visit.begin(_it.place, _it.has_learned("closets"), STAYS)
	_it.calls.visit.is_inside()
	if _who == "player":
		_it.heard_in = _it.place
		_it.sure = 0.8
		_it.roused = maxf(_it.roused, 1.0)
		_it._hunt()
	elif _who != "" and who_is_in(room) == _who:
		_it._angry_at_men = Mimic.PURSUES
		_it._seeks_for = -1.0
		_it.state = Mimic.State.PURSUE
	else:
		_it.state = Mimic.State.VISIT


func _give_up() -> void:
	_gives_less_for(room)
	_it._way_for = []
	_it._next_walk()


# --- what it has done ---------------------------------------------------------------------------------------------------------

func has_killed(one: Folk) -> void:
	out_until = -INF
	goes_back = []
	has_got(one)
	var body := _game.carrion.called("folk:" + str(one.data.id))
	if body:
		_it._knows_food(body)


## For the console: what it is up to, and which rooms it has in mind.
func words() -> String:
	var all := rooms_in_mind().filter(func(where: String) -> bool: return how_sure(where) >= 0.05)
	all.sort_custom(func(a: String, b: String) -> bool: return how_sure(a) > how_sure(b))
	var names := ", ".join(all.slice(0, 5).map(func(where: String) -> String: return "%s %d%%" % [Building.ROOMS[where][0], 100.0 * minf(1.0, how_sure(where))]))
	return "%s, %d of %d bodies; %s; suspects %s" % ["desperate" if is_desperate() else "hunts" if is_short() else "leaves it to its converts" if is_passive() else "has enough", bodies(), wants_bodies(), welds.words() + ", " + shaft.words() + (", " + lamps.words() if lamps.knows else "") + (", smashes lights that people set up" if _it.has_learned(ItsSmashing.HABIT) else ""), names if names else "nobody"]


func to_save() -> Dictionary:
	return {sleepers = sleepers.to_save(), envoys = envoys.to_save(), welds = welds.to_save(), shaft = shaft.to_save(), lamps = lamps.to_save(), smashing = smashing.to_save(), goes_back = goes_back.duplicate(), out_until = out_until, rooms = rooms.duplicate(true), short_since = short_since, gave_up = gave_up, killed = killed.duplicate(), last_kill = last_kill, fancies = fancies, respects_until = respects_until, off_floor = off_floor, crowds = crowds.duplicate(true), came = came.duplicate()}


func from_save(kept: Dictionary) -> void:
	welds.from_save(kept.get("welds", {}))
	shaft.from_save(kept.get("shaft", {}))
	lamps.from_save(kept.get("lamps", {}))
	smashing.from_save(kept.get("smashing", {}))
	sleepers.from_save(kept.get("sleepers", {}))
	envoys.from_save(kept.get("envoys", {}))
	goes_back = kept.get("goes_back", []).duplicate()
	out_until = kept.get("out_until", -INF)
	rooms = kept.get("rooms", {}).duplicate(true)
	short_since = kept.get("short_since", INF)
	gave_up = kept.get("gave_up", false)
	killed = kept.get("killed", {}).duplicate()
	last_kill = kept.get("last_kill", -INF)
	fancies = kept.get("fancies", "")
	respects_until = kept.get("respects_until", -INF)
	off_floor = kept.get("off_floor", 0)
	crowds = kept.get("crowds", {}).duplicate(true)
	came = kept.get("came", came).duplicate()
