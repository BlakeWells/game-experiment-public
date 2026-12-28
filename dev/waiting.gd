extends "res://dev/residents_saved.gd"
## Development only: where people wait whom the soldiers look after, see WaitingPlaces. Everybody has a place of their own, also
## when many come, in the camp of every floor and on the roof. After `--`: parts to run only those.

const WAITS := ["laid_out", "camp", "goes", "roof", "night", "door"]
const MANY := 12
const LOOKS := [{career = "office"}, {career = "nurse", woman = true}, {career = "office", body = "old"}, {career = "maintenance"}, {wears = {top = "shirt", jacket = "suit", trousers = "slacks", shoes = "felt_shoes", bag = "bag"}}]

var all: Array[Civilian] = []


func _parts() -> Array:
	return WAITS


func _people(many: int, more := {}) -> void:
	_set_up(CAMP, 700.0, more)
	all = [one]
	for i in many - 1:
		all.append(put("test_%d" % randi(), "survivors", CAMP, 900.0 + 30.0 * i, {name = "Nr %d" % i, room = "2404", does = "settles", home = "", pack = ["water"], sleeps = [23.0, 5.0], loud = 0.2, careful = 0.2, temper = 0.3, papers = true}.merged(LOOKS[i % LOOKS.size()]).merged(more, true)) as Civilian)
	for other in all:
		squad.rescue._go_along(other)
		squad.rescue._take_along(other, james)
		for man: Soldier in [james, conner]:
			man.mind.senses.be_told(other.id_of(), other.place, other.x)
			other.mind.senses.be_told(man.id_of(), man.place, man.x)


## Pairs that are nearer to each other than they are wide. Those on their way pass each other.
func _on_top() -> Array:
	var wrong := []
	for i in all.size():
		if all[i].waits_how == "": # on the way with a soldier
			continue
		for k in range(i + 1, all.size()):
			var a := all[i]
			var b := all[k]
			if a.place != b.place or b.waits_how == "" or Soldier.Does.WALKS in [a.does, b.does] or not a.is_out() or not b.is_out() or alife.who_is(a.id_of()) == null or alife.who_is(b.id_of()) == null:
				continue
			var need: float = (WaitingPlaces.HOW.get(a.waits_how, 44.0) + WaitingPlaces.HOW.get(b.waits_how, 44.0)) / 2.0 - 16.0
			if absf(a.x - b.x) < need:
				wrong.append("%s %d %s, %s %d %s" % [a.called, a.x, a.waits_how, b.called, b.x, b.waits_how])
	return wrong


func _laid_out() -> void:
	_set_up()
	for number: int in Building.SHAFT_AT:
		if number != 26:
			game.building.posts[number] = true
		squad.sweep.camp_floor = number
		for place: String in [squad.camp().place] + ([Squad.ROOF] if number == 26 else []):
			var got: Array = squad.rescue.places.slots(place)
			var near := []
			for i in got.size():
				for k in i:
					if absf(got[i].x - got[k].x) < (got[i].wide + got[k].wide) / 2.0:
						near.append([got[i], got[k]])
			check("%s: %d places, none on another" % [Building.short(place), got.size()], got.size() >= (10 if place == Squad.ROOF else ({20: 9, 25: 9}.get(number, WaitingPlaces.ENOUGH) as int)) and near.is_empty())
			print("      ", got.map(func(it: Dictionary) -> String: return "%s %d" % [it.how, it.x]))
	for number: int in Building.SHAFT_AT:
		game.building.posts.erase(number)
	squad.sweep.camp_floor = 26


func _camp() -> void:
	_people(MANY)
	var worst := []
	for i in 12:
		goes(15.0)
		if i > 3 and _on_top().size() > worst.size():
			worst = _on_top()
	check("%d in the camp, nobody on top of anybody %s" % [MANY, worst], worst.is_empty())
	var seated := all.filter(func(other: Civilian) -> bool: return not other.waits_how in ["", "stands", "warms"]).size()
	check("most of them sit, those in line stand: %d" % seated, seated >= 5 and seated < MANY)
	print("      ", all.map(func(other: Civilian) -> String: return "%d %s %s" % [other.x, other.waits_how, Soldier.Does.keys()[other.does]]))


## Behind a soldier who stands at the end of a hall.
func _goes() -> void:
	_people(6)
	game.building.camp = false
	var level := game.place_called(Building.place(CAMP))
	for end: float in [level.walk_from + 40.0, level.walk_to - 40.0]:
		var got := []
		for i in 6:
			got.append(squad.rescue._beside(end, -1.0 if end < 500.0 else 1.0, Rescue.BEHIND, i, level))
		got.sort()
		var near := INF
		for i in 5:
			near = minf(near, got[i + 1] - got[i])
		check("at the end of the hall they stand %d apart" % near, near >= Rescue.EACH - 1.0)


func _roof() -> void:
	_people(MANY)
	for other in all:
		squad.rescue.with[other.id_of()].merge({up = true, clean = true}, true)
		other.enter(Squad.ROOF, RoofCamp.FIRE_AT)
	goes(40.0)
	check("up at the fire: %s" % [_on_top()], _on_top().is_empty() and all.all(func(other: Civilian) -> bool: return other.place == Squad.ROOF))
	print("      ", all.map(func(other: Civilian) -> String: return "%d %s %s" % [other.x, other.waits_how, Soldier.Does.keys()[other.does]]))


func _night() -> void:
	_people(MANY)
	goes(60.0)
	game.clock.hour = 23.5
	for other in all:
		if other.waits_how and other.place == squad.camp().place:
			other.start(Soldier.Does.SLEEPS)
	goes(20.0)
	var asleep := all.filter(func(other: Civilian) -> bool: return other.does == Soldier.Does.SLEEPS)
	print("      ", all.map(func(other: Civilian) -> String: return "%s %d %s %s" % [Building.short(other.place), other.x, other.waits_how, Soldier.Does.keys()[other.does]]))
	check("asleep as well: %d, %s" % [asleep.size(), _on_top()], asleep.size() >= 3 and _on_top().is_empty())


func _door() -> void:
	_people(4)
	squad.test_kit.is_lost()
	for other in all:
		other.enter(Squad.ROOF, squad.door_x() - 300.0)
	var spots := all.map(func(other: Civilian) -> float: return squad.rescue._door_spot(other))
	check("they stand one behind the other for the last test: %s" % [spots], spots[0] == squad.door_x() and spots[3] == squad.door_x() - 3 * Rescue.EACH)
