class_name WaitingPlaces
extends RefCounted
## Where those wait whom the soldiers look after, see Rescue: everybody has a place of their own in the camp and at the fire on
## the roof, wide enough for how they spend the time there, and keeps it while others come and go. Nothing stands there and no
## soldier sits, eats or sleeps there. In front of the table only the first few stand in line, see TestLine.
##
## A place is {x, how, wide, side}. `how` is one of HOW, and says what they do there, see WaitLook, and `side` where they face.
## What they sit on is drawn by WaitingThings.

## How they wait, and how wide that is. Cots and blankets are for sleeping as well.
const HOW := {"crate": 62.0, "cot": 138.0, "hugs": 62.0, "blanket": 138.0, "wall": 66.0, "stands": 48.0, "warms": 46.0}
## In this order the places are given away, from the middle outward on both sides.
const IN_CAMP := ["crate", "hugs", "wall", "crate", "stands", "cot", "hugs", "blanket", "crate", "wall", "stands", "hugs", "wall", "stands"]
const AT_FIRE := ["warms", "crate", "crate", "blanket", "hugs", "wall", "stands", "crate", "hugs", "wall", "stands", "hugs", "wall", "stands"]
const MOST := 24
## As many as live in the building. In a short hall fewer of them lie down, so that they all have a place.
const ENOUGH := 11
const GOES_TO := 900.0
const STEP := 6.0
## How many of them may lie down, and how far they are from each other and from what stands there. The first of these that has ENOUGH
## places is taken. Below 0 nobody leans anywhere either.
const WAYS := [[3, 22.0], [2, 16.0], [2, 10.0], [2, 4.0], [1, 4.0], [0, 4.0], [-1, 4.0]]
## So far to each side it stays free: doors, somebody who stands or lies, and the things of the camp.
const DOOR := 34.0
const MAN := 20.0
const SLEEPER := 66.0
const IN_LINE := 3

var _game: Game
var _squad: Squad
var _has := {}
var _slots := {}
## So many soldiers there have been. Fewer of them later do not move anybody.
var _most_men := 2


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


## The place of somebody in the camp, or at the fire on the roof.
func of(id: String, at_fire := false) -> Dictionary:
	var place: String = Squad.ROOF if at_fire else _squad.camp().place
	var all := slots(place)
	var mine: Array = _has.get(id, ["", -1])
	if mine[0] == place and mine[1] < all.size():
		return all[mine[1]]
	var taken := {}
	for other: String in _has.keys():
		if other != id and not _squad.rescue.with.has(other) and not other in _squad.test_line.order:
			_has.erase(other)
		elif other != id and _has[other][0] == place:
			taken[_has[other][1]] = true
	for i in all.size():
		if not taken.has(i):
			_has[id] = [place, i]
			return all[i]
	var full: Dictionary = all[absi(hash(id)) % all.size()] # nobody ever saved so many: they stand half beside somebody
	return {x = full.x + full.wide / 2.0, how = "stands", wide = HOW.stands, side = full.side}


## Nobody waits or stands there, for whoever has a look round.
func is_free(who: Folk, x: float) -> bool:
	for id: String in _has:
		if id != who.id_of() and _has[id][0] == who.place:
			var slot := of(id, who.place == Squad.ROOF)
			if absf(slot.x - x) < (slot.wide + HOW.stands) / 2.0:
				return false
	return not _game.alife.people.any(func(other: Folk) -> bool: return other != who and other.is_out() and other.place == who.place and absf(other.x - x) < HOW.stands)


func forget(id: String) -> void:
	_has.erase(id)


## All places there, the best ones first. They stay the same as long as the camp is there.
func slots(place: String) -> Array:
	var from: float = RoofCamp.FIRE_AT if place == Squad.ROOF else _squad.camp().x
	var key := "%s %d %d" % [place, from, _men()]
	if not _slots.has(key):
		var order: Array = AT_FIRE if place == Squad.ROOF else IN_CAMP
		var best: Array = []
		for way: Array in WAYS:
			var other := _lay_out(place, from, _narrower(order, way[0]), way[1])
			if other.size() > best.size():
				best = other
			if best.size() >= ENOUGH:
				break
		_slots[key] = best
	return _slots[key]


## The same order with only so many places for lying down. The others hug their knees, and below 0 nobody
## leans at the wall either.
static func _narrower(order: Array, lying: int) -> Array:
	var all := []
	var leans := lying >= 0
	for how: String in order:
		if how in ["cot", "blanket"]:
			lying -= 1
			all.append(how if lying >= 0 else "hugs")
		else:
			all.append("stands" if how == "wall" and not leans else how)
	return all


func _lay_out(place: String, from: float, order: Array, gap: float) -> Array:
	var level := _game.place_called(place)
	var taken := _in_the_way(level, place, from)
	var all := []
	var side := -1.0
	for i in MOST:
		var how: String = order[i % order.size()]
		var x := _free(level, taken, from, side, how, gap)
		if x == INF:
			x = _free(level, taken, from, -side, how, gap)
		if x == INF: # standing there is always some room
			how = "stands"
			x = _free(level, taken, from, side, how, gap)
			if x == INF:
				x = _free(level, taken, from, -side, how, gap)
			if x == INF:
				break
		var half: float = HOW[how] / 2.0 + gap / 2.0
		taken.append(Vector2(x - half, x + half))
		all.append({x = x, how = how, wide = HOW[how], side = signf(from - x)})
		side = -side
	return all if all else [{x = clampf(from, level.walk_from + 12.0, level.walk_to - 12.0), how = "stands", wide = HOW.stands, side = 1.0}]


## The nearest spot on that side where nothing is, or INF.
static func _free(level: Level, taken: Array, from: float, side: float, how: String, gap: float) -> float:
	var half: float = HOW[how] / 2.0 + gap / 2.0
	var away := half
	while away < GOES_TO:
		var x := from + side * away
		if x - half < level.walk_from or x + half > level.walk_to:
			return INF
		if level.height_at(x) == level.height_at(from) and not taken.any(func(span: Vector2) -> bool: return x + half > span.x and x - half < span.y):
			return x
		away += STEP
	return INF


func _men() -> int:
	_most_men = maxi(_most_men, _squad.men.size())
	return _most_men


## [from, to] of everything that has to stay free.
func _in_the_way(level: Level, place: String, from: float) -> Array:
	var all := []
	for node in level.get_children():
		if node is RoomDoor and not node is Vent or node is Lift or node is SideDoor or node is Vent and node.kind == "drop":
			all.append(_around(node.position.x, DOOR))
		elif node is Bed:
			all.append(_around(node.position.x, SLEEPER))
	if place == Squad.ROOF:
		all.append(_around(from, 34.0))
		all.append(_around(from + 40.0, MAN)) # Reyes warms her hands there
		for thing: String in ["Chair", "Table"]:
			var sprite := level.get_node_or_null(thing) as Sprite2D
			if sprite:
				var wide := sprite.texture.get_width()
				all.append(_around(sprite.position.x + (0.0 if sprite.centered else wide / 2.0), wide / 2.0))
		all.append(Vector2(_squad.door_x() - 90.0, INF)) # the helicopter
		for lamp: float in RoofCamp.LAMPS_AT:
			all.append(_around(lamp, MAN))
		for at: float in Squad.EATS_AT.slice(0, _men() + 1) + Squad.READS_AT.slice(0, _men() + 1) + [Squad.GUARDS_AT, Pilot.SITS_AT, Pilot.SLEEPS_AT]: # the pilot as well
			all.append(_around(_squad.door_x() + at, MAN))
		return all
	var camp := _squad.camp()
	for what: String in ["eats", "reads", "looks", "sleeps"]:
		for at: float in camp.get(what, []).slice(0, _men()):
			all.append(_around(from + at, SLEEPER if what == "sleeps" else MAN))
	var number := _squad.rests_on()
	var on_top := number == 26
	var table := Checkpoint.table_x(number)
	all.append(_around(table, Checkpoint.TABLE.get_width() / 2.0 + 6.0))
	all.append(Vector2(table, table + TestLine.FIRST + TestLine.EACH * (IN_LINE - 1) + MAN + 4.0))
	for at: float in [Checkpoint.CAMP_RATIONS_AT, Checkpoint.CAMP_AMMO_AT] if on_top else [Checkpoint.RATIONS_AT, Checkpoint.AMMO_AT, Checkpoint.LAMP_AT]:
		all.append(_around(from + at, 20.0))
	if not on_top:
		for bags: Array in Checkpoint.BAGS:
			all.append(_around(from + bags[1], 34.0))
	return all


static func _around(x: float, wide: float) -> Vector2:
	return Vector2(x - wide, x + wide)
