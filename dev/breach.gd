extends "res://dev/police.gd"
## Development only: front doors that are shot open with the shotgun, see DoorBreach, DeedsOfBreach and MyBreach. After `--`: a
## part to run only that.

const BREACH_PARTS := ["doors", "mine", "ordered", "told", "knock", "learned", "asleep", "answers", "rounds", "unseen"]
const WOOD := "apt_2404"
const METAL := "apt_2401"


func _ready() -> void:
	SaveGame.file = "user://breach_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for node: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		node.set_process(false)
	post = Building.place(Police.post())
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in BREACH_PARTS:
		if what == "" or what == part:
			seed(5)
			await _set_up()
			squad_waits = true
			for one: Officer in [first, second, third]:
				_rests(one)
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _locks_up(room: String) -> void:
	game.building.doors[Building.place(room)] = Building.ROOMS[room][4]
	game.building.bolted[room] = true


## Whoever lives there is gone.
func _nobody_in(room: String) -> void:
	for one: Folk in alife.people.duplicate():
		if not one is Officer and (one.place == Building.place(room) or alife.band_of(one) and alife.band_of(one).home == room):
			one.enter(Building.place("hall_26_north"), 300.0)
			alife.band_of(one).home = ""


func _loads(one: Officer, shells := 8) -> void:
	if one.data.gun != "shotgun":
		one._takes({gun = "shotgun", rounds = 8, magazines = 0, loose = 0})
	one.kit.rounds = shells
	one.kit.loose = 0


func _at_door(one: Officer, room: String, off := -200.0) -> void:
	one.enter(DoorBreach.hall_of(room), Building.ROOMS[room][2] + off)


## Every front door in the building has room for it.
func _doors() -> void:
	var many := 0
	for room: String in Building.ROOMS:
		if not Building.is_apartment(room) or not Flats.exists(Building.place(room)):
			continue
		many += 1
		var level := game.place_called(DoorBreach.hall_of(room))
		var spot := DoorBreach.stand(game, room)
		var ends: float = spot[0] + spot[1] * BreachLook.STEPS_IN
		if spot[0] != level.within(spot[0]) or ends != level.within(ends) or DoorPass.door_to(level, Building.place(room), Building.ROOMS[room][2]) == null:
			check("%s has a door and room before it (%d, %d)" % [room, spot[0], ends], false)
	check("all front doors were looked at (%d)" % many, many > 20)
	check("metal takes more shells than wood", DoorBreach.shells(METAL) > DoorBreach.shells(WOOD))
	check("a hall is no front door: %s" % DoorBreach.trouble(game, "hall_24_north"), DoorBreach.trouble(game, "hall_24_north") != "")


func _my_door(room: String) -> RoomDoor:
	for node: Node in game.level.get_children():
		if node is RoomDoor and node.leads_to == Building.place(room):
			return node
	return null


func _mine() -> void:
	for room: String in [WOOD, METAL]:
		_locks_up(room)
		game.resume(DoorBreach.hall_of(room), Building.ROOMS[room][2] - 60.0)
		await wait(0.5)
		var door := _my_door(room)
		if door is LockedDoor:
			door.locked = true
		game.throwing.stow() if game.throwing.has_method("stow") else null
		game.inventory.pockets = [null, null, null, null]
		await wait(0.2)
		check("%s: without a shotgun nothing of the kind is offered" % room, game.breach.row_for(door).is_empty() and door.second_prompt() != MyBreach.WORDS)
		game.inventory.pockets = [Item.new("shotgun:1"), null, null, null]
		check("with one shell the list says what is missing: %s" % [game.breach.row_for(door)], "needs" in game.breach.row_for(door)[1])
		game.inventory.pockets[0].rounds = 6
		game.breach.start(door)
		check("I am at it", game.breach.is_going_on())
		var began := game.survivor.world_x
		var seen := false
		for i in 150:
			await wait(0.1)
			seen = seen or game.survivor.frame == DollArms.NOTHING and game.survivor._breach_look != null
			if not game.breach.is_going_on():
				break
		check("it is drawn, and I end up beside the door (%d to %d)" % [began, game.survivor.world_x], seen and absf(game.survivor.world_x - Building.ROOMS[room][2]) < 90.0)
		check("the door is open for good, for %d shells" % (6 - game.inventory.pockets[0].rounds), not game.is_locked(room) and 6 - game.inventory.pockets[0].rounds == DoorBreach.shells(room))
		await wait(0.2)
		check("and I am free again, with the breach over", game.survivor.is_free() and game.survivor._breach_look == null and door.second_prompt() != MyBreach.WORDS)
		var sprite := DoorPass.door_to(game.level, Building.place(room), Building.ROOMS[room][2])
		check("its lock is a hole: %s" % sprite.texture.resource_path.get_file(), sprite.texture.resource_path.ends_with("_shot.png"))


func _ordered() -> void:
	for room: String in [WOOD, METAL]:
		_locks_up(room)
		_loads(first, 1)
		first.kit.loose = 0
		first.kit.magazines = 0
		check("%s: too few shells: %s" % [room, DeedsOfBreach.trouble(first, room)], "shells" in DeedsOfBreach.trouble(first, room))
		_loads(first)
		check("now it can be done", DeedsOfBreach.trouble(first, room) == "")
		_at_door(first, room)
		first.mind.learn("noise", 1.0)
		var life := first.living()
		life._begin({deed = "breach", place = DoorBreach.hall_of(room), x = Building.ROOMS[room][2] - 49.0, room = room, ordered = true, worth = 1.0})
		var seen := [false, 0.0]
		var gone := goes(30.0, func() -> bool:
			if OS.has_environment("SAY"):
				print("%s %s %s %s %.1f" % [first.living().job, first.does, first.pose, Band.Wants.find_key(alife.band_of(first).wants), first.x])
			if first.breaching:
				seen[0] = true
				seen[1] = first.x - Building.ROOMS[room][2]
			return not game.is_locked(room) and first.breaching == null)
		check("it is open after %.1f seconds, from %d beside it, for %d shells" % [gone, seen[1], 8 - first.kit.rounds], not game.is_locked(room) and seen[0] and 8 - first.kit.rounds == DoorBreach.shells(room))
		check("they said so: %s" % first.says, first.says != "")
		check("and there is nothing more to breach: %s" % DeedsOfBreach.trouble(first, room), DeedsOfBreach.trouble(first, room) != "")
	_locks_up(WOOD)
	_loads(first)
	_at_door(first, WOOD)
	first.living()._begin({deed = "breach", place = DoorBreach.hall_of(WOOD), x = 0.0, room = WOOD, ordered = true, worth = 1.0})
	goes(20.0, func() -> bool: return first.breaching != null and first.breaching.time > 1.0)
	first.living().stop()
	check("called off in the middle, the door stays shut", first.breaching == null and game.is_locked(WOOD))


## In the talk box and with a follower.
func _told() -> void:
	game.inventory.pockets = [null, null, null, null] # or they say first that the gun has to go
	_locks_up(WOOD)
	_loads(first)
	game.resume(DoorBreach.hall_of(WOOD), Building.ROOMS[WOOD][2] - 40.0)
	await wait(0.4)
	_at_door(first, WOOD, -120.0)
	alife.partners.add(first)
	check("a follower with a shotgun can be told to", alife.orders.can_be_given("breach", [first]))
	var tree := alife.orders.talk_of(first, first.talk())
	check("and the talk box offers it", JSON.stringify(tree).contains(OrdersTalk.SAYS.breach))
	print("   ", alife.orders.take(first, "breach"))
	check("they are at it", alife.orders.is_at_work(first))
	goes(40.0, func() -> bool:
		alife.orders.run(DEED_STEP)
		return not game.is_locked(WOOD) and first.breaching == null)
	check("the door is open", not game.is_locked(WOOD))
	goes(5.0)
	check("they have something to tell: %s" % alife.partners.with[first.id_of()].get("tells", first.says), not alife.orders.is_at_work(first))
	alife.partners.drop(first)

const DEED_STEP := 0.1


func _knocks(room: String, seconds := 60.0) -> void:
	_at_door(first, room, -60.0)
	second.enter(first.place, first.x - 80.0)
	first.living().did_at.erase("breach") if "did_at" in first.living() else null
	first.living()._begin({deed = "knock", place = DoorBreach.hall_of(room), x = Building.ROOMS[room][2] - Deed.ARM, room = room, worth = 1.0})
	goes(seconds, func() -> bool: return first.living().job.get("deed", "") != "knock")


func _knock() -> void:
	_nobody_in(WOOD)
	_locks_up(WOOD)
	_loads(first)
	_knocks(WOOD)
	check("nobody answers, so they breach it and look inside: %s, last seen in %s" % [first.says, Building.short(first.place)], not game.is_locked(WOOD) and first.kit.rounds == 6)
	_locks_up(WOOD)
	_knocks(WOOD)
	check("not twice within a few hours", game.is_locked(WOOD) and first.kit.rounds == 6)
	await _set_up(1)
	_nobody_in(WOOD)
	_locks_up(WOOD)
	_loads(first)
	_knocks(WOOD)
	check("and never on the first day", game.is_locked(WOOD) and first.kit.rounds == 8)


func _learned() -> void:
	_nobody_in(WOOD)
	_locks_up(WOOD)
	_loads(first)
	second.mind.learn("noise", 1.0)
	_knocks(WOOD)
	check("whoever knows that it comes to noise leaves the door alone", game.is_locked(WOOD) and first.kit.rounds == 8)


func _resident(awake: bool) -> Civilian:
	_nobody_in(WOOD)
	var one := _person(WOOD, 500.0)
	alife.band_of(one).home = WOOD
	if not awake:
		one.start(Soldier.Does.SLEEPS)
	return one


func _asleep() -> void:
	var one := _resident(false)
	_locks_up(WOOD)
	_loads(first)
	_knocks(WOOD)
	check("the knocking wakes somebody asleep, so they keep their door too", game.building.doors[Building.place(WOOD)] > 0 and first.kit.rounds == 8 and one.is_awake())


func _answers() -> void:
	_resident(true)
	_locks_up(WOOD)
	_loads(first)
	_knocks(WOOD, 30.0)
	check("somebody who answers keeps their door", game.building.doors[Building.place(WOOD)] > 0 and first.kit.rounds == 8)


func _rounds() -> void:
	_nobody_in(WOOD)
	_locks_up(WOOD)
	_loads(first)
	_at_door(first, WOOD, -60.0)
	first.living()._begin({deed = "check_doors", place = DoorBreach.hall_of(WOOD), x = Building.ROOMS[WOOD][2] - Deed.ARM, room = WOOD, number = 24, step = "knocks", there = false, worth = 1.0})
	goes(40.0, func() -> bool: return not game.is_locked(WOOD) and first.place == Building.place(WOOD))
	check("on their rounds too, and they go in", not game.is_locked(WOOD) and first.place == Building.place(WOOD))


func _unseen() -> void:
	_nobody_in(WOOD)
	_locks_up(WOOD)
	_loads(first)
	Deeds.of("knock").at_once(first.living(), first, {room = WOOD, place = DoorBreach.hall_of(WOOD)})
	check("while nobody watches as well", not game.is_locked(WOOD) and first.kit.rounds == 6)
	var kept: Dictionary = game.building.shot_out.duplicate()
	check("the game remembers which lock is gone", kept.has(WOOD))
