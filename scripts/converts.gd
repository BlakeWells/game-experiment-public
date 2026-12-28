class_name Converts
extends Node
## The Father's own, at most four at a time: half of them hunt above the hive, the other half below. That is all they are bound
## to. On its side each goes from floor to floor, to where it takes people to be, and keeps off a floor that another one has.
## They come from bodies: the Father goes to one and works on it, see Turning. When one dies it hears that, wherever it is.

const MOST := 6
## So many of them are out in the building at any time, if there are that many: when too many hide after a kill, the one that has been in
## the lair longest comes out again. It is a danger to the survivor then and to whoever is armed, and has had its resident for that day.
const OUT := 2
## So many of them are in the building when a new game begins, on both sides of the hive, and they count like any other. With 0
## the Father has to make the first one itself. More are only for testing them.
const STARTS_WITH := 0
## Badly hurt, the Father calls them to where it was hurt, not more often than every so many hours. They go about there for so many
## hours, one a bit longer than the other.
const CALLS_AGAIN := 2.0
const STAYS_THERE := 1.5
const ROAMS_THERE := Vector2(0.75, 1.25)
## Hours between two visits at a door.
const ASKS_EVERY := 5.0
## With no suspicion on its floor and all doors there tried it goes on to another one of its side, where most people should be, and
## in any case after so many hours. Each of the many that the Mimic smells on a floor counts so much, and each floor of the way
## counts against it.
const HUNTS_FROM := 0.4
const STAYS := Vector2(3.0, 7.0)
const EACH_OF_MANY := 0.15
const EACH_FLOOR := 0.05
## Hours at once: how likely one finds somebody on its floor in an hour.
const FINDS := 0.05
## How dark it is around the open face of one, next to the Father itself.
const HAUNTS := 0.4

var all: Array[Convert] = []
var used := []
## By day: how many people they have killed. And how many of those they got to the nest.
var killed := {}
var brought := 0
var last_kill := -INF
var _called_at := -INF
## They have seen that a lamp which one of them folded up comes back, and break them from now on.
var shatters := false
## Everybody who is being killed right now where one can see it, and which kind the console wants next, or "".
var kills: Array[ConvertKill] = []
var wanted_kill := ""
## How much static is in the picture because of one that nobody can look at, see TurnedSoldier.torments.
var unrest := 0.0
var _game: Game
## The Father's part in it.
var turning: Turning
## What they do to the picture and to lamps, and what becomes of them when they are dead.
var distortion: Distortion
var melting: Melting


func setup(game: Game) -> void:
	_game = game
	turning = Turning.new(game, self)
	distortion = Distortion.new(game)
	melting = Melting.new(game)


func alive() -> Array:
	return all.filter(func(one: Convert) -> bool: return one.is_out())


## Those that count for how many there may be. The daughters of Garret Vance come on top of that: The designer wants them special.
func counted() -> Array:
	return alive().filter(func(one: Convert) -> bool: return not one is TurnedDaughter)


## Where one of them shows its real face in the place on the screen: the lamps go out around it. INF if nowhere.
func haunts() -> float:
	for one in all:
		if one.is_out() and one.is_open() and one.is_here():
			return one.x
	return _game.parasites.haunts()


## How dark it gets around that one.
func haunts_how() -> float:
	for one in all:
		if one.is_out() and one.is_open() and one.is_here():
			return one.haunts()
	return Parasites.HAUNTS


## The floor that it is about for now.
func floor_for(one: Convert) -> int:
	return one.own.called_to.floor if one.own.is_called_to() else home_floor(one)


## The one it goes back to when the Father has called it somewhere.
func home_floor(one: Convert) -> int:
	return int(one.memory.get("floor", 25 if one.memory.get("above", true) else 23)) # saved before there were five


## Floors where one can live: all but that of the hive.
func floors() -> Array:
	return Building.HALLS.keys().filter(func(number: int) -> bool: return number != _game.mimic.lives_on)


## Above the hive is 1, below it -1.
func side_of(number: int) -> int:
	return 1 if number > _game.mimic.lives_on else -1


func _many_on(side: int) -> int:
	return alive().filter(func(one: Convert) -> bool: return side_of(home_floor(one)) == side).size()


## A floor for one more, in that order: one that nobody has, on the side of the hive that has fewer, no further from the hive than
## the Father goes by itself, and the one where it gets up.
func _floor_for_new(from: String) -> int:
	var here := _game.building.floor_of(from) if from else -1
	var all_floors := floors()
	all_floors.shuffle()
	var best := -1
	var least := INF
	for number: int in all_floors:
		var worth := 100.0 * _many_on(side_of(number)) + 1000.0 * float(_is_taken(number))
		worth += 2.0 if absi(number - _game.mimic.lives_on) > Mimic.JUMPS else 0.0
		worth -= 1.0 if number == here else 0.0
		if worth < least:
			least = worth
			best = number
	return best


## Another one is there, or on its way there. They do not hunt side by side.
func _is_taken(number: int, by: Convert = null) -> bool:
	return alive().any(func(other: Convert) -> bool: return other != by and home_floor(other) == number and not other.own.is_in_hiding())


## Nearly all of them hide, and that one is the next to come out. The daughters neither wait for the others nor keep them in.
func lets_out(one: Convert) -> bool:
	if one is TurnedDaughter:
		return true
	var hidden := counted().filter(func(other: Convert) -> bool: return other.own.is_in_hiding())
	if counted().size() - hidden.size() >= int(Cast.of("convert", "out")):
		return false
	hidden.sort_custom(func(a: Convert, b: Convert) -> bool: return a.own._enough_until < b.own._enough_until)
	return hidden[0] == one


## The Father lives on another floor now. Whoever was there goes to the one that it left.
func hive_moved(from: int, to: int) -> void:
	for one: Convert in alive():
		if home_floor(one) == to:
			one.memory.floor = from
	for side: int in [1, -1]: # and as many go up as down
		for one: Convert in alive():
			if side_of(home_floor(one)) == side and _many_on(side) > _many_on(-side) + 1 and floors().any(func(number: int) -> bool: return side_of(number) == -side):
				one.memory.erase("floor")
				one.memory.floor = _floor_for_new(one.place)


## There is no way to its own floor: another one that it gets to, on its side if there is one. False when there is none at all.
func takes_other_floor(one: Convert) -> bool:
	if one.own.is_called_to():
		one.own.called_to.clear()
		one.own.guards = null
		return true
	var own := home_floor(one)
	var best := 0
	var least := INF
	for number: int in floors():
		var hall := Building.place(Building.HALLS[number][0])
		var worth := absf(number - own) + (10.0 if side_of(number) != side_of(own) else 0.0) + (5.0 if _is_taken(number, one) else 0.0)
		if number != own and worth < least and one.own.gets_to(hall, _game.building.width(hall) / 2.0):
			least = worth
			best = number
	if best == 0:
		return false
	_goes_to(one, best)
	return true


func _goes_to(one: Convert, number: int) -> void:
	one.memory.floor = number
	one.memory.leaves_at = _game.traces.now() + randf_range(STAYS.x, STAYS.y)


## On to another floor of its side, once there is nothing left to do on this one or it has been here for long enough.
func moves_on(one: Convert) -> void:
	if one.own.is_called_to():
		return
	var now := _game.traces.now()
	if not one.memory.has("leaves_at"):
		one.memory.leaves_at = now + randf_range(STAYS.x, STAYS.y)
	if now < one.memory.get("hunts_from", 0.0):
		return
	one.memory.hunts_from = now + 0.25
	var own := home_floor(one)
	if now < one.memory.leaves_at and (_people_on(own) >= HUNTS_FROM or one.own.doors_left()):
		return
	var best := -1
	var most := -INF
	for number: int in floors():
		if number == own or side_of(number) != side_of(own) or _is_taken(number, one):
			continue
		var worth := _people_on(number) + randf() * 0.3 - EACH_FLOOR * absi(number - own)
		var hall := Building.place(Building.HALLS[number][0])
		if worth > most and one.own.gets_to(hall, _game.building.width(hall) / 2.0):
			best = number
			most = worth
	if best >= 0:
		_goes_to(one, best)
	else:
		one.memory.leaves_at = now + 1.0


## How much there is to find on that floor, as far as the Mimic and its own know.
func _people_on(number: int) -> float:
	var hunt := _game.mimic.hunt
	var sum := EACH_OF_MANY * hunt.crowd_on(number)
	for room: String in hunt.rooms:
		if _game.building.floor_of(Building.place(room)) == number:
			sum += hunt.score(room)
	return sum


## Hours in which nobody looked: whoever is on a floor with one of them may meet it. See Alife.pass_hours.
func meet_in_passing(hours: float) -> void:
	for one: Convert in alive():
		if one.place == _game.shown_place() or one.does == Convert.Does.RISES or one.own.has_enough():
			continue
		for band: Band in _game.alife.bands:
			if not band.is_alive() or band.place() == _game.shown_place() or _game.building.floor_of(band.place()) != _game.building.floor_of(one.place) or band.members.any(func(who: Folk) -> bool: return who.can_shoot()):
				continue
			if randf() < FINDS * hours * (2.0 if band.wants != Band.Wants.REST else 1.0) * (band.living.hidden() if band.living else 1.0) / (0.6 + band.strength()):
				band.is_found_by_convert(one)
				break


## A new game begins.
func begin() -> void:
	for i in int(Cast.of("convert", "starts")):
		make(0, true)


## One more, at once and out of nothing, in a hall of that floor, or of any when it is 0. Returns null when there are enough.
func make(number := 0, at_start := false) -> Convert:
	var one := _new_one("", number)
	if one == null:
		return null
	var halls: Array = Building.HALLS[floor_for(one)].filter(func(hall: String) -> bool: return Building.place(hall) != _game.level.scene_file_path)
	halls.shuffle()
	var home := Building.place(Building.HALLS[_game.mimic.lives_on][0])
	for hall: String in halls: # not where a shutter or a chain keeps it in, if there is anywhere else
		one.enter(Building.place(hall), 0.0)
		one.x = _game.building.width(one.place) * randf_range(0.3, 0.7)
		if one.own.gets_to(home, _game.building.width(home) / 2.0):
			break
	_game.event_log.has_turned(one, one.place, at_start)
	return one


## That body gets up. What was in its pockets stays behind, and it walks to its own floor.
func rise(from: Carrion.Remains) -> Convert:
	turning.changing.erase(from.id)
	var one := _new_soldier(from) if TurnedSoldier.can_become(from) else _new_one(from.place, 0, from.id)
	if one == null:
		return null
	one.memory.rose = [Building.short(from.place), _game.traces.now()]
	_game.event_log.has_turned(one, from.place)
	one.enter(from.place, from.x)
	_use_up(from, one)
	one.start(Convert.Does.RISES)
	return one


func _use_up(from: Carrion.Remains, one: Convert) -> void:
	var level := _game.place_called(from.place)
	from.body._fill()
	for item: Item in from.body.items:
		if item:
			Stash.drop(level, item, from.x)
	for i in 3:
		_game.traces.add_strange(from.place, from.x + 40.0 * (i - 1), "ooze", 1.0, 0.0, 0.0, one.id_of())
	_game.mimic.forgets_body(from.id)
	turning.done.erase(from.id)
	for node: Node2D in [from.picture, from.body]:
		if node:
			node.get_parent().remove_child(node)
			node.queue_free()


## A dead soldier does not have to wait for his day: nobody else is that good at getting a door opened.
func _new_soldier(from: Carrion.Remains) -> Convert:
	if not GameMap.has_converts() or is_full():
		return null
	var number := _floor_for_new(from.place)
	var one := _add(from.id.get_slice(":", 1), true) as TurnedSoldier
	from.body._fill()
	one.take_gun(from.body)
	Blood.stain(one.stains, 4)
	one.memory.floor = number
	one.asks_from = _game.traces.now() + randf_range(0.2, 0.8)
	turning.has_made_one()
	return one


## One out of nothing, for the console and the checks, or null when that one is about already.
func make_soldier(look: String, where: String, x: float) -> TurnedSoldier:
	if alive().any(func(one: Convert) -> bool: return one is TurnedSoldier and one.career == look):
		return null
	var one := _add(look, true) as TurnedSoldier
	Blood.stain(one.stains, 4)
	one.memory.floor = _game.building.floor_of(where)
	one.enter(where, x)
	one.x = one._within(x)
	_game.event_log.has_turned(one, where)
	return one


## One of the daughters of Garret Vance, out of the nest. She goes home first. See VanceFamily.
func make_daughter(career: String, where: String, x: float) -> TurnedDaughter:
	if alive().any(func(one: Convert) -> bool: return one.career == career):
		return null
	var one := _add(career) as TurnedDaughter
	one.memory.floor = 22 if _game.mimic.lives_on != 22 else _floor_for_new(where)
	one.enter(where, x)
	one.x = one._within(x)
	one.asks_from = _game.traces.now() + randf_range(0.2, 0.8)
	_game.event_log.has_turned(one, where)
	return one


## There are as many as there may be. Dead soldiers who got up count, too, and so do bodies that are about to, but not the daughters.
func is_full() -> bool:
	return counted().size() + turning.changing.size() + _game.parasites.pending() >= Cast.of("convert", "most")


func _new_one(from: String, number := 0, body := "") -> Convert:
	if is_full() or not GameMap.has_converts():
		return null
	var who := _whose(body)
	if who == "":
		return null
	if number == 0:
		number = _floor_for_new(from)
	var one := _add(who)
	one.memory.floor = number
	one.asks_from = _game.traces.now() + randf_range(0.5, 2.0)
	turning.has_made_one()
	return one


## Whose face it has: that of the resident who lies there, or of anybody from the building who is neither alive nor played.
## Nobody comes twice as long as there is somebody else.
func _whose(body: String) -> String:
	var all_of_them := Careers.ORDER.filter(func(career: String) -> bool: return career != Careers.chosen)
	all_of_them += Residents.all().map(Convert.key_for).filter(func(key: String) -> bool: return key != "")
	var free := all_of_them.filter(func(who: String) -> bool: return not Civilians.is_alive_as(_game, who) and not alive().any(func(one: Convert) -> bool: return one.career == who))
	var lies := body.trim_prefix("folk:" + Civilians.ID)
	if body and lies in free:
		return lies
	var new_ones := free.filter(func(who: String) -> bool: return not who in used)
	if new_ones:
		return new_ones.pick_random()
	return free.pick_random() if free else ""


## The pilot is a career and a soldier, so it has to be said which.
func _add(career: String, soldier := false) -> Convert:
	var one: Convert = TurnedSoldier.new() if soldier else TurnedDaughter.new() if TurnedDaughter.is_one(career) else Convert.new()
	one.setup(_game, self, career)
	used.append(career)
	all.append(one)
	_game.mimic.get_parent().add_child(one)
	return one


func _process(delta: float) -> void:
	if _game == null or _game.level == null:
		return
	turning.run(minf(delta, 0.1))
	for kill: ConvertKill in kills.duplicate():
		kill.run(minf(delta, 0.1))
	for one in all.duplicate():
		one.live(minf(delta, 0.1))
		one.show_themselves()
	for one in all:
		if one.get_ready(): # one step in each frame
			break
	melting.run(delta)
	distortion.run(minf(delta, 0.1))
	unrest = move_toward(unrest, maxf(distortion.worst * 0.7, _game.parasites.unrest), delta)


## One of them has hold of somebody before everybody's eyes.
func show_kill(by: Convert, who: Object) -> ConvertKill:
	var kill := ConvertKill.new(_game, by, who, wanted_kill)
	kills.append(kill)
	return kill


## For the console: the nearest resident in the picture, and one of them that goes for them. Null when it is not possible.
func kill_here() -> Convert:
	var best: Folk
	for one: Folk in _game.alife.alive():
		if one.is_shown() and one.is_out() and (best == null or absf(one.x - _game.survivor.world_x) < absf(best.x - _game.survivor.world_x)):
			best = one
	var it: Convert = null if best == null else (alive().pick_random() if is_full() else make())
	if it == null:
		return null
	it.enter(best.place, best.x + (24.0 if best.x < _game.survivor.world_x else -24.0))
	if not ConvertKill.can(_game, it, best):
		return null
	it._prey = best
	it._prey_id = best.id_of()
	it.stage = 4
	it.memory.erase("among_them")
	it._take()
	return it


func is_drawing(one: Object) -> bool:
	return kills.any(func(kill: ConvertKill) -> bool: return kill.is_drawing(one))


## Somewhere on its floor to walk to next, and how long it stands there: [place, x, seconds].
func somewhere(one: Convert) -> Array:
	if one.own.is_called_to() and one.own.called_to.first: # to its own spot first, so that they don't stand in a heap
		var first: Array = one.own.called_to.first
		one.own.called_to.first = []
		return first
	if one.own.guards:
		return _game.parasites.watch.round_of(one.own.guards)
	var halls: Array = Building.HALLS[floor_for(one)]
	var to := Building.place(halls.pick_random())
	return [to, _game.building.width(to) * randf_range(0.12, 0.88), randf_range(4.0, 22.0)]


## One of them calls for help. Whoever hears it makes up their own mind: see Band.hears_plea and Squad.hears_plea. The Father
## knows the voices of its own.
func call_for_help(one: Convert, loud: float) -> void:
	for band: Band in _game.alife.bands:
		if band in one.told:
			continue
		for person: Folk in band.members:
			if person.is_awake() and person.is_out() and person.mind.senses.hears(one.place, one.x, loud, person.does == Soldier.Does.SLEEPS):
				one.told.append(band)
				band.hears_plea(one.place, one.x, one)
				break
	for man: Soldier in _game.squad.men:
		if man.is_awake() and man.is_out() and _game.squad.senses.hears(man, one.place, one.x, loud):
			_game.squad.hears_plea(man, one.place, one.x, one)
			break


## One of them screams because it goes for somebody. Those of the others who hear it come.
func rally(by: Convert, loud: float) -> void:
	for one: Convert in alive():
		if one != by and one.mind.senses.hears(by.place, by.x, loud, false, Convert.SCREAM_CARRIES):
			one.own.answers(by)


# --- sent by the Father -------------------------------------------------------------------------------------------------

## The Father has somebody in mind and sends one of its own after them: whoever is free, gets there and is nearest, or null.
## For the survivor it also calls one that hides after a kill, which only scares them then. `id` is whom, and the rest is where it last sensed them. The one that is after them already is only told the news.
func send(id: String, place: String, x: float) -> Convert:
	var best: Convert
	var least := INF
	for one: Convert in alive():
		if one.own.is_sent_after(id):
			one.own.is_sent(id, place, x)
			return one
		if one.own.guards or not one.own.is_free() and not (id == "player" and one.own.can_be_called()):
			continue
		var far := 4.0 * absi(_game.building.floor_of(one.place) - _game.building.floor_of(place)) + float(one.place != place) + (0.5 if side_of(_game.building.floor_of(place)) != side_of(floor_for(one)) else 0.0)
		if far < least and one.own.gets_to(place, x):
			least = far
			best = one
	if best:
		best.own.is_sent(id, place, x)
	return best


## The Father is badly hurt, there. All that have nothing to do come, also those that hide after a kill, and go about on that floor for a
## while, spread out over it. They know the place from it and nothing about who is there: that they have to see or hear themselves.
## Returns how many come.
func come_to(place: String, x: float) -> int:
	var now := _game.traces.now()
	var number := _game.building.floor_of(place)
	if now < _called_at + Cast.of("convert", "calls_again") or not Building.HALLS.has(number):
		return 0
	var spots := [[place, x]] if _game.building.is_hall(place) else []
	for hall: String in Building.HALLS[number]:
		if Building.place(hall) != place:
			spots.append([Building.place(hall), _game.building.width(Building.place(hall)) * randf_range(0.3, 0.7)])
	var come := 0
	for one: Convert in alive():
		if one.own.guards or not one.own.is_idle():
			continue
		var spot: Array = spots[come % spots.size()]
		if one.own.gets_to(spot[0], spot[1]):
			one.own.is_called(number, spot, now + randf_range(ROAMS_THERE.x, ROAMS_THERE.y) * Cast.of("convert", "roams_there"))
			come += 1
	if come:
		_called_at = now
	return come


## The nearest one that has nothing to do sees to a violet lamp, which the Father cannot get near. False when none can.
func sabotages(light: UvLamps.Light) -> bool:
	var best: Convert
	var least := INF
	for one: Convert in alive():
		if not one.own.is_idle() or one is TurnedSoldier:
			continue
		var far := 4.0 * absi(_game.building.floor_of(one.place) - _game.building.floor_of(light.place)) + float(one.place != light.place)
		if far < least and one.own.gets_to(light.place, light.x):
			best = one
			least = far
	if best:
		best.own.is_sent_to_lamp(light)
	return best != null


func is_sent_after(id: String) -> bool:
	return alive().any(func(one: Convert) -> bool: return one.own.is_sent_after(id))


## Shots. One of those that hear it goes to see, the nearest: the rest stay where they are.
func hear_shots(place: String, x: float, loud: float, by: Object) -> void:
	var best: Convert
	var least := INF
	for one: Convert in alive():
		if one == by or not one.own.is_free() or one.mind.senses.hears(place, x, loud).is_empty():
			continue
		var far := absi(_game.building.floor_of(one.place) - _game.building.floor_of(place)) + 0.5 * float(one.place != place)
		if far < least and one.own.gets_to(place, x):
			least = far
			best = one
	if best:
		best.own.goes_after_shots(place, x)


## One of them has hold of that body, or is on its way back to it.
func drags(body: Carrion.Remains) -> bool:
	return alive().any(func(one: Convert) -> bool: return one.does == Convert.Does.DRAGS and one.own.body == body.id)


## Something was loud. `who` is the name of whoever made it.
func hear(place: String, x: float, loud: float, who: String) -> void:
	if not _game.building.knows(place):
		return
	for one: Convert in alive():
		if one.id_of() != who and who != Mind.IT and not who.begins_with("convert:"):
			one.hear(place, x, loud, who)


## The nearest closet to which it can lead somebody: [place, x].
func closet_for(one: Convert) -> Array:
	var best := []
	var least := INF
	for hall: String in Building.HALLS[floor_for(one)]:
		var path := Building.place(hall)
		var places := [path]
		for way: Array in _game.building.ways(path):
			if way[3] == Building.Way.DOOR and not one._is_shut(way[0]):
				places.append(way[0])
		for where: String in places:
			for node in _game.place_called(where).get_children():
				if not node is Closet or where != one.place and _game.building.route(one.place, one.x, where, node.position.x, false, floor_for(one)).is_empty() or _game.building.is_barred(where, node.position.x, node.position.x):
					continue
				var far := absf(node.position.x - one.x) if where == one.place else 1400.0 + absf(node.position.x - _game.building.width(where) / 2.0)
				if where == path and where != one.place:
					far += 700.0
				if far < least:
					least = far
					best = [where, clampf(node.position.x, 60.0, _game.building.width(where) - 60.0)]
	if best.is_empty(): # then the darkest corner
		best = [one.place, 120.0 if one.x > _game.building.width(one.place) / 2.0 else _game.building.width(one.place) - 120.0]
	return best


## What lies there is a body, and the Father knows at once.
func has_died(one: Convert) -> void:
	if one is TurnedSoldier and one.is_shown() and Tumble.is_on():
		var side := one.facing if one.facing else 1.0
		var blast := one.blows.blast(_game)
		_game.bullets.scars.died_of(blast, one.place, one.x, -side, false)
		var fell := Tumble.begin(_game, one, {about = TurnedPieces.about_of(one.career), convert = true, id = one.id_of(), blows = one.blows.felt(_game, side), blast = blast}).body
		if one.has_gun:
			fell.items[0] = one.gun
			one.has_gun = false
	elif one is TurnedSoldier: # he has pictures of his own for that
		_game.bullets.scars.died_of(one.blows.blast(_game), one.place, one.x, -one.facing)
		var body := _game.carrion.leave(one.place, clampf(one.x, 90.0, _game.building.width(one.place) - 90.0), one.dead_picture(), one.id_of()).body
		if one.has_gun: # it never let go of it
			body.items[0] = one.gun
			one.has_gun = false
	else:
		ShotFall.leave_convert(_game, one)
	_game.mimic.revenge.feels(one)


## The one that a shot, a bottle or a light from there meets first, as far as `far` to that side. Or null.
func in_line(from_x: float, side: float, far: float) -> Convert:
	var best: Convert = null
	var space := _game.level.space_around(from_x)
	for one: Convert in alive():
		var gap := (one.x - from_x) * side
		if one.is_here() and gap > 0.0 and gap < far and one.x > space.x - 20.0 and one.x < space.y + 20.0 and (best == null or gap < absf(best.x - from_x)):
			best = one
	return best


func pass_hours(hours: float) -> void:
	turning.pass_hours(hours)
	for one: Convert in alive():
		if not one.is_here() and not one.cell.pass_hours() and one.is_out():
			one.own.pass_hours()
			if one is TurnedSoldier:
				(one as TurnedSoldier).pull_together()
			one.start(Convert.Does.HIDES if one.own.is_in_hiding() else Convert.Does.ROAMS)
			if one.does == Convert.Does.HIDES:
				one.enter(_game.mimic.nest, one.own.corner())
				continue
			one._goal = somewhere(one)
			one.enter(one._goal[0], one._goal[1])


func to_save() -> Dictionary:
	return {all = alive().map(func(one: Convert) -> Dictionary: return one.to_save()), used = used.duplicate(), killed = killed.duplicate(), brought = brought, called_at = maxf(_called_at, -999.0), shatters = shatters, turning = turning.to_save(), melting = melting.to_save()}


func from_save(kept: Dictionary) -> void:
	for kill: ConvertKill in kills.duplicate():
		kill.drop()
	for one in all:
		one.queue_free()
	all.clear()
	used.clear()
	for each: Dictionary in kept.get("all", []):
		if Careers.ALL.has(each.get("career", "")) or TurnedDaughter.is_one(each.get("career", "")) or Convert.resident(each.get("career", "")) or TurnedSoldier.LOOKS.has(each.get("career", "")):
			var one := _add(each.career, each.get("soldier", TurnedSoldier.LOOKS.has(each.career)))
			one.from_save(each)
			one.yields.from_save(each.get("yields", {}))
			one.hits = each.get("hits", 0.0)
			one.guilt.from_save(each.get("guilt", {}))
			one.stains.clear()
			for stain: Array in each.get("stains", []):
				one.stains.append(Vector3(stain[0], stain[1], stain[2]))
			one.asks_from = each.get("asks_from", 0.0)
			one.mind.from_save(each.get("mind", {}))
			one.own.from_save(each.get("own", {}))
	used = kept.get("used", used)
	killed = kept.get("killed", {}).duplicate()
	_called_at = kept.get("called_at", -INF)
	shatters = kept.get("shatters", false)
	brought = kept.get("brought", 0)
	turning.from_save(kept.get("turning", {}))
	melting.from_save(kept.get("melting", {}))
