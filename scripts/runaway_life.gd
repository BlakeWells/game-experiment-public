class_name RunawayLife
extends Living
## What Alice and Kathrine Vance do with a day, in place of Living, as long as their way is "runs_off": they sit at home for a while,
## have a quarrel with their father and run, one up and one down. On each floor they ask at some doors whether they may stay. Mostly
## nobody opens. Whoever does has them for some hours, then they go on. At floor 20 they go to the police.
##
## How far they are is in their memory, `Runaway.run_of`, so it goes along when they follow somebody. They know nothing about who
## lives where: they knock and see.

## Game hours after the beginning, at the earliest and at the latest, by the way they run.
const RUNS_AFTER := {"up": Vector2(1.0, 3.0), "down": Vector2(2.0, 6.0)}
## The floors that each of them wants to ask on, in that order. What is shut to them they leave out.
const FLOORS := {"up": [23, 24, 25, 26], "down": [21, 20, 23, 21, 20]}
const LAST := 20
## At so many doors of a floor at the most, and how long somebody has them.
const DOORS := Vector2i(3, 5)
const STAYS_FOR := Vector2(3.0, 8.0)
## Hours until she knocks at the same door again.
const SAME_DOOR := 9.0
## Hours until she tries the police again when they had no room for her.
const TRIES_POLICE := 5.0
## Hours after which she runs when those who hold her are not to be seen: on the way, and in their flat.
const LOSES_HOLDER := 0.1
const LEFT_ALONE := 2.5


func girl() -> Runaway:
	return band.leader() as Runaway


func _runs() -> bool:
	return way == "runs_off" and girl() != null


func has_to_go() -> bool:
	return not _runs() and super()


func choose() -> void:
	if not _runs():
		super()
		return
	var one := girl()
	if game.alife.partners.holds(one):
		return
	stop()
	if one.mind.madness: # that is for grown-ups
		one.mind.madness = ""
	if one.needs.levels.food < Person.EATS_BELOW and one.kit.rations > 0 or one.needs.levels.water < Person.EATS_BELOW and one.kit.water > 0:
		_rest(0.05)
		return
	if Person.is_in(one.schedule[0], game.clock.hour) and one.run_of().stage != "walks_home":
		_rest(0.3)
		return
	var next := what_next(one)
	if next:
		_begin(next)
	else:
		_rest(0.15)


## The next thing to do as a job, or {} when she stays where she is.
func what_next(one: Runaway) -> Dictionary:
	var about := one.run_of()
	match about.stage:
		"home":
			if not about.has("from"):
				var span: Vector2 = RUNS_AFTER[one.data.family]
				about.from = now() + randf_range(span.x, span.y)
			if now() < about.from:
				return {}
			_runs_off(one, about)
			return _on_her_way(one, about)
		"goes":
			band.home = ""
			return _on_her_way(one, about)
		"hides":
			return _stays_inside(one, about)
		"held":
			return _is_held(one, about)
		"walks_home":
			band.home = VanceFamily.HOME
			if one.place == home_path():
				one.is_home_again()
				return {}
			return _way_to(home_path(), band.spot_at_home(one), "home")
	return {}


## She does not leave the flat as long as somebody has her there. If something chased her out of it, she goes back.
func _stays_inside(one: Runaway, about: Dictionary) -> Dictionary:
	var room: String = about.get("room", "")
	if one.place == Building.place(room):
		return {deed = "hides_out", place = one.place, x = one.x, worth = 1.0}
	var next := _way_to(Building.place(Building.ROOMS[room][1]), Building.ROOMS[room][2] - Deed.ARM, "room") if room and now() < about.until else {}
	if next.is_empty():
		about.stage = "goes"
		return _on_her_way(one, about)
	return next


## At that door again.
func is_let_in_again(one: Runaway) -> void:
	var about := one.run_of()
	var host := game.alife.who_is(about.get("host", ""))
	var room: String = about.room
	if about.stage == "hides" and (host is Survivor or host is Civilian and host.is_fit() and host.place == Building.place(room)):
		game.place_called(Building.place(room))
		game.sounds.play_from(one.place, game.building.door_sound(one.place, Building.place(room)), game, one.x, 0.5)
		one.enter(Building.place(room), Building.ROOMS[room][3])
		return
	about.stage = "goes"


## With those who took her along. In their flat she sits around. Once nobody is there any more to hold her she goes home.
func _is_held(one: Runaway, about: Dictionary) -> Dictionary:
	var who := one.holder()
	var is_there := one.is_in_that_room()
	if who == null or not who.is_fit() or not is_there and who.place != one.place and now() - about.get("saw_holder", now()) > LOSES_HOLDER:
		one.goes_free("nobody holds her any more")
		return what_next(one)
	if who.place == one.place:
		about.saw_holder = now()
	about.get_or_add("saw_holder", now())
	if is_there:
		band.home = about.room
		if now() - about.saw_holder > LEFT_ALONE:
			one.goes_free("they left her alone")
			return what_next(one)
		return {}
	return {deed = "is_led", place = one.place, x = one.x, worth = 1.0}


## Everybody on 22 hears why.
func _runs_off(one: Runaway, about: Dictionary) -> void:
	about.merge({stage = "goes", ran_at = now(), floors = FLOORS[one.data.family].duplicate(), asked = {}, denied = 0, accepted = 0}, true)
	about.erase("doors")
	about.stubborn_until = now() + 1.0 # he is right behind her, and she does not turn round
	var him := game.alife.family.father()
	if him and him.place == one.place and him.is_awake():
		game.speech.exchange(FamilyTalk.QUARRELS[one.who()].pick_random().map(func(said: Array) -> Array: return [him if said[0] == "f" else one, said[1]]))
	else:
		one.say(one.line(FamilyTalk.ALONE), "", 0.0)
	game.alife.family.misses(one.who())
	game.event_log.note("daughter", "%s has run away from home" % one.called, one.place)
	band.home = ""


## The next door on this floor, else the next floor.
func _on_her_way(one: Runaway, about: Dictionary) -> Dictionary:
	var here := game.building.floor_of(one.place)
	for i in 12: # not for ever
		if about.floors.is_empty():
			about.floors = (FLOORS[one.data.family] as Array).duplicate()
			if one.data.family == "up":
				about.floors.shuffle()
		var number: int = about.floors[0]
		if here != number:
			var to := EscapeWay.landing(number) if number != 26 else [Building.place("hall_26_south"), 300.0]
			var next := _way_to(to[0], to[1], "floor") if to else {}
			if next:
				return next
			about.floors.pop_front()
			continue
		if number == LAST:
			var police := _to_police(one, about)
			if police:
				return police
		if not about.has("doors"):
			about.doors = _doors_on(number, one, about)
		while about.doors:
			var room: String = about.doors.pop_front()
			var next := _way_to(Building.place(Building.ROOMS[room][1]), Building.ROOMS[room][2] - Deed.ARM, "door")
			if next:
				next.deed = "ask_shelter"
				next.room = room
				return next
		about.erase("doors")
		about.floors.pop_front()
	return {}


## {} when there is no way there.
func _way_to(place: String, x: float, why: String) -> Dictionary:
	if not Flats.exists(place) or not band.is_way_to(place, x):
		return {}
	return {deed = "run_on", place = place, x = x, worth = 1.0, why = why}


func _doors_on(number: int, one: Runaway, about: Dictionary) -> Array:
	var rooms: Array = Building.ROOMS.keys().filter(func(room: String) -> bool:
		return Building.is_apartment(room) and room != VanceFamily.HOME and Building.ROOMS[room][1] in Building.HALLS.get(number, []) and Flats.exists(Building.place(room)) and now() - about.asked.get(room, -INF) > SAME_DOOR)
	rooms.shuffle()
	rooms = rooms.slice(0, randi_range(DOORS.x, DOORS.y))
	rooms.sort_custom(func(a: String, b: String) -> bool: return _far(one, a) < _far(one, b))
	return rooms


func _far(one: Runaway, room: String) -> float:
	return Deed.distance(self, one, Building.place(Building.ROOMS[room][1]), Building.ROOMS[room][2])


func _to_police(_one: Runaway, about: Dictionary) -> Dictionary:
	var post := Police.post()
	if post == "" or now() - about.get("at_police", -INF) < TRIES_POLICE:
		return {}
	var place := Building.place(post)
	var next := _way_to(place, game.building.width(place) * 0.5, "police")
	return next


func reaches_police(one: Runaway) -> void:
	var about := one.run_of()
	about.at_police = now()
	one.say(one.line(FamilyTalk.REACHES_POLICE), "", 0.0)
	if game.alife.custody.receives(one):
		about.stage = "police"
		game.event_log.note("daughter", "%s is with the police now" % one.called, one.place)


## Whether somebody opens for her. None of that is up to her.
func asks_at(one: Runaway, room: String) -> Civilian:
	var about := one.run_of()
	about.asked[room] = now()
	var holder := game.alife.holder_of(Building.place(room))
	if holder == null:
		return null
	for who: Folk in holder.fit():
		if who is Civilian and who.is_awake() and Building.home_of(Building.short(who.place)) == room and not who.is_in_fight():
			return who
	return null


## Nobody trusts a voice at the door any more, least of all those who have seen a face open. The timid pity her more than the short-tempered.
static func opens_for_her(host: Civilian, girl_: Runaway) -> bool:
	if host.is_robber() or host is Officer:
		return false
	var chance: float = 0.42 - 0.3 * host.data.temper - (0.25 if host.mind.knows_that("faces") else 0.0) - (0.15 if host.mind.is_afraid() else 0.0) - (0.1 if host.mind.knows_that("noise") else 0.0)
	chance += clampf(host.mind.opinions.of(girl_.id_of()) / 100.0, -0.3, 0.4)
	return randf() < clampf(chance, 0.04, 0.6)


func is_let_in(one: Runaway, room: String, host: Object) -> void:
	var about := one.run_of()
	about.accepted += 1
	about.stage = "hides"
	about.until = now() + randf_range(STAYS_FOR.x, STAYS_FOR.y)
	about.host = Alife.id_of(host)
	game.event_log.note("daughter", "%s may stay with %s for a while" % [one.called, host.called if host is Folk else "the survivor"], Building.place(room))
	about.room = room
	var path := Building.place(room)
	game.alife.family.is_seen_going_in(one, room, Building.place(Building.ROOMS[room][1]))
	var level := game.place_called(path)
	var door: float = Building.ROOMS[room][3]
	game.sounds.play_from(one.place, game.building.door_sound(one.place, path), game, one.x, 0.5)
	one.enter(path, door)
	about.x = clampf(door + (160.0 if door < game.building.width(path) / 2.0 else -160.0), level.walk_from + 40.0, level.walk_to - 40.0)
	if host is Civilian:
		one.mind.opinions.remember("took_in", host.id_of())
	if one.kit.rations == 0 and host is Civilian and host.kit.rations > 1: # nobody lets a child go hungry
		var meal: String = host.a_meal()
		host.loses(meal)
		one.gets(meal)


## Out of there again, or because nobody is left who wants her there.
func moves_on(one: Runaway) -> void:
	var about := one.run_of()
	var host := game.alife.who_is(about.get("host", ""))
	if host is Civilian and host.is_out() and host.is_awake() and host.place == one.place:
		game.speech.exchange([[one, one.line(FamilyTalk.MOVES_ON)], [host, FamilyTalk.LETS_HER_GO.pick_random()]])
	else:
		one.say(one.line(FamilyTalk.MOVES_ON), "", 0.0)
	about.stage = "goes"


# --- hours at once ------------------------------------------------------------------------------------------------------------------

func skip(hours: float, hour: float) -> void:
	var one := girl()
	if not _runs() or game.alife.partners.has(one) or game.squad.rescue.has(one) or game.alife.custody.has(one) or game.alife.holding.has(one):
		super(hours, hour)
		return
	stop()
	var asleep := Person.is_in(one.schedule[0], hour)
	if not asleep and one.is_fit():
		for i in 3:
			var next := what_next(one)
			if next.is_empty():
				break
			Deeds.of(next.deed).at_once(self, one, next)
			if one.run_of().stage in ["hides", "police", "held"]:
				break
	one.does = Soldier.Does.SLEEPS if asleep else Soldier.Does.STANDS
	one.pass_time(hours)
	one.have_meals()
	game.records.lived(one, hours, "", asleep)
	band.want(Band.Wants.REST)
