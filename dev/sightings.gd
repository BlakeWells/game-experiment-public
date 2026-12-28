extends "res://dev/belongings.gd"
## Development only: whoever has seen the monster tells the others: soldiers and police over their radios, residents over the
## intercoms. Nobody may learn more than was said, and whoever is not told knows nothing. After `--` any of `soldiers police
## rooms residents`.

const STEP := 0.1


func parts() -> Array:
	return ["soldiers", "police", "rooms", "residents"]


func part(called: String) -> bool:
	return OS.get_cmdline_user_args().is_empty() or called in OS.get_cmdline_user_args()


func _ready() -> void:
	seed(5)
	SaveGame.file = "user://sightings_test.save"
	SaveGame.forget(SaveGame.file)
	PixelLight.restless = 0.0
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	await wait(0.4)
	game.help.visible = false
	game.clock.running = false
	game.clock.day = 3
	game.clock.hour = 12.0
	for one: Node in [game.squad, game.flight, game.factions, game.mimic, game.alife, game.room_calls]:
		one.set_process(false)
	for one: String in parts():
		if part(one):
			_quiet()
			await call("_" + one if has_method("_" + one) and one != "it" else "_it_")
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## Nobody knows anything, and nothing was said yet.
func _quiet() -> void:
	for one: Folk in game.alife.alive():
		one.does = Soldier.Does.ABOARD
		one.set_process(false)
	for man in game.squad.everybody():
		man.does = Soldier.Does.ABOARD
	game.sightings._said.clear()
	game.sightings._answers.clear()
	game.sightings.waiting.clear()
	game.clock.hour += 2.0


func _man(which: String, room: String, x: float) -> Soldier:
	var man := game.squad.pilot if which == "pilot" else game.squad.called(which)
	man.enter(Building.place(room), x)
	man.does = Soldier.Does.STANDS
	man.mind.senses.forget()
	return man


func _one(id: String, does: String, room: String, x: float, home := "") -> Folk:
	var one := game.alife.add({id = id, called = "Test " + id.capitalize(), faction = "police" if does == "patrols" else "residents", place = Building.place(room), x = x, brave = 0.9, home = home, does = does}) as Folk
	one.set_process(false)
	one.enter(Building.place(room), x)
	one.does = Soldier.Does.STANDS
	return one


func _it(room: String, x: float) -> void:
	game.mimic.settle()
	game.mimic.state = Mimic.State.LISTEN
	game.mimic.place = Building.place(room)
	game.mimic.x = x
	game.mimic.turned = 1.0


## They make it out with their own eyes.
func _sees(one: Person) -> void:
	one.mind.senses._of(Mind.IT).has_it = true
	one.mind.senses.knows[Mind.IT].place = game.mimic.place
	one.mind._saw_it_before = false
	one.mind._watch_it()
	one.mind.senses.knows[Mind.IT].has_it = false


func _after(seconds: float) -> void:
	for i in int(seconds / STEP):
		game.sightings.update(STEP)


func _where(one: Person) -> Array:
	var known := one.mind.senses.last_known(Mind.IT)
	return [Building.short(known.place), known.x] if known else []


func _soldiers() -> void:
	await go("hall_26_north", 900.0)
	var wells := _man("conner", "hall_24_north", 500.0)
	var rynn := _man("james", "hall_26_north", 700.0)
	var reyes := _man("pilot", "roof", 500.0)
	var neighbour := _one("neighbour", "settles", "hall_24_north", 1500.0)
	_it("hall_24_north", 900.0)
	_sees(wells)
	_after(1.0)
	check("he needs a moment before he speaks", _where(rynn).is_empty())
	game.mimic.x = 1700.0 # it goes on, and nobody sees that
	_after(1.5)
	check("then the medic knows where it was seen, not where it is now: %s" % [_where(rynn)], _where(rynn) == ["hall_24_north", 900.0])
	check("the pilot on the roof too", _where(reyes) == ["hall_24_north", 900.0])
	check("he has the radio at his mouth", wells._on_air == "radio" and rynn._on_air == "ear")
	check("somebody without a radio knows nothing", _where(neighbour).is_empty())
	print("      %s" % [_heard()])
	check("without a radio of their own the survivor hears nothing of it", not _heard().contains("Radio: "))
	check("somebody answers", game.sightings._answers.size() == 1)
	_after(12.0)
	check("once", game.sightings._answers.is_empty())
	# Again on the same floor, right after that.
	rynn.mind.senses.forget()
	_sees(wells)
	_after(3.0)
	check("the same floor again is no news", _where(rynn).is_empty())
	game.clock.hour += 0.5
	_sees(wells)
	_after(3.0)
	check("half an hour later it is", _where(rynn) == ["hall_24_north", 1700.0])
	# Three floors away nobody hears it, and he asks who did.
	_after(12.0)
	game.clock.hour += 1.0
	rynn.mind.senses.forget()
	wells.enter(Building.place("hall_22_north"), 500.0)
	_it("hall_22_north", 900.0)
	_sees(wells)
	_after(3.0)
	check("three floors away they don't hear it", _where(rynn).is_empty() and game.sightings._answers.size() == 1 and game.sightings._answers[0].by == wells)
	_after(12.0)
	wells.enter(Building.place("hall_24_north"), 500.0)
	_it("hall_24_north", 900.0)
	# Whoever dies first takes it with them.
	game.clock.hour += 1.0
	rynn.mind.senses.forget()
	_sees(wells)
	wells.does = Soldier.Does.ABOARD
	_after(3.0)
	check("who is gone before they could speak has told nobody", _where(rynn).is_empty())
	# Told is not seen.
	game.clock.hour += 1.0
	reyes.mind.senses.forget()
	rynn.mind.senses.be_told(Mind.IT, Building.place("hall_23_north"), 300.0)
	rynn.mind.remember_face("somebody", false)
	_after(3.0)
	check("nobody passes on what they only heard", game.sightings.waiting.is_empty() and _where(reyes).is_empty())


## Everything the survivor has heard so far, the newest last.
func _heard() -> String:
	return " | ".join(game.speech.history.map(func(one: Object) -> String: return "%s: %s" % [one.name, one.words]))


func _police() -> void:
	await go("office_apartment", 900.0)
	var here := _one("ann", "patrols", "hall_20_north", 500.0)
	var away := _one("ben", "patrols", "hall_22_north", 500.0)
	var wells := _man("conner", "hall_26_north", 500.0)
	check("they are officers", here is Officer and away is Officer)
	_it("hall_22_north", 900.0)
	_sees(away)
	_after(3.0)
	check("the other officer knows: %s" % [_where(here)], _where(here) == ["hall_22_north", 900.0])
	check("the soldiers do not, nothing links them", _where(wells).is_empty() or game.sightings.are_linked())


func _rooms() -> void:
	await go("office_apartment", 900.0)
	var radio := first(Radio) as Radio
	var wells := _man("conner", "hall_23_north", 500.0)
	_man("james", "hall_26_north", 700.0)
	var place := ""
	for room: String in Building.ROOMS:
		if Building.is_apartment(room) and room.contains("_24") and game.place_called(Building.place(room)).get_node_or_null("Radio") is Radio:
			place = room
			break
	var listener := _one("listener", "settles", place, 500.0)
	var other := game.place_called(Building.place(place)).get_node("Radio") as Radio
	radio.on = false
	other.on = false
	_it("hall_23_north", 900.0)
	var before := _heard().length()
	_sees(wells)
	_after(3.0)
	check("a radio that is off picks up nothing", _where(listener).is_empty() and _heard().length() == before)
	game.clock.hour += 1.0
	radio.on = true
	other.on = true
	_sees(wells)
	_after(3.0)
	check("whoever sits beside one that is on in %s knows it: %s" % [place, _where(listener)], _where(listener) == ["hall_23_north", 900.0])
	check("and the survivor hears it: " + _heard().right(120), _heard().length() > before)
	check("nobody can tell who speaks", _heard().get_slice(" | ", _heard().get_slice_count(" | ") - 1).begins_with("Radio: "))
	radio.haunted = true
	check("one that it plays with still picks it up, only broken, see dev/interference", not game.sightings._set_here().is_empty())
	radio.haunted = false
	radio.on = false


func _residents() -> void:
	await go("office_apartment", 900.0)
	var homes := []
	for number: int in game.building.live:
		game.building.live[number] = true
	for room in ["apt_2501", "apt_2502", "apt_2504", "apt_2402", "apt_2408", "apt_2201", "apt_2104"]:
		if Building.ROOMS.has(room) and RoomCalls.intercom_in(game.place_called(Building.place(room))):
			RoomCalls.intercom_in(game.place_called(Building.place(room))).broken = false
			if game.room_calls.can_ring(Building.place(room)):
				homes.append(room)
	print("      they ring in %s" % [homes])
	var writer := _one("writer", "settles", "hall_24_north", 500.0, homes[0]) as Civilian
	var near := _one("near", "settles", homes[1], 500.0, homes[1])
	var far_room: String = homes.back()
	var far := _one("far", "settles", far_room, 500.0, far_room)
	RoomCalls.intercom_in(game.level).broken = false
	_it("hall_24_north", 900.0)
	_sees(writer)
	_after(3.0)
	check("out there they can tell nobody", _where(near).is_empty())
	var warn := Deeds.of("warn")
	var job := warn.plan(writer.living(), writer)
	check("they want to say it at home: %s" % [job], job.get("place", "") == Building.place(homes[0]))
	writer.enter(Building.place(homes[0]), job.x)
	writer.does = Soldier.Does.STANDS
	game.mimic.x = 200.0
	var before := _heard().length()
	warn.work(writer.living(), writer, job, STEP)
	check("a neighbour one floor on knows it now: %s" % [_where(near)], _where(near) == ["hall_24_north", 900.0])
	check("far away it frightens nobody: " + far_room, _where(far).is_empty())
	check("the survivor hears it: " + _heard().right(120), _heard().length() > before)
	check("it is said only once", warn.plan(writer.living(), writer).is_empty())
	var robber := _one("robber", "robs", homes[1], 600.0, homes[1]) as Civilian
	_sees(robber)
	check("robbers keep it to themselves", not robber.is_robber() or game.sightings.to_warn(robber).is_empty())
	RoomCalls.intercom_in(game.place_called(Building.place(homes[0]))).broken = true
	game.clock.hour += 2.0
	_sees(writer)
	check("a broken one is of no use", warn.plan(writer.living(), writer).is_empty())
	# What only looked like somebody is no sighting.
	near.mind.untold.clear()
	game.mimic.turned = 0.0
	_sees(near)
	check("what looks like a neighbour is no sighting", near.mind.untold.is_empty())
