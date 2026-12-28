extends "res://dev/eyes.gd"
## Development only: nobody knows what they have not seen, heard, smelled or been told. Whoever is hunted is moved away here
## without a sound. Each of them has to go to where they last knew somebody, and never to where that one really is now.
## Then somebody stands near them, in the dark and without a sound, and nobody may notice.


func _ready() -> void:
	SaveGame.file = "user://no_cheats_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0 # a lamp that dims for a moment would stay dim, as no frame passes in here
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	await wait(0.4)
	seed(3)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic, game.alife]:
		one.set_process(false)
	await _mimic_goes_by_what_it_knew()
	await _mimic_and_people()
	await _soldiers_go_by_what_they_knew()
	await _door()
	_wounded()
	await _convert()
	await _folk()
	_bodies()
	_moved_body()
	_no_faster_unseen()
	_climbs_blindly()
	_dens()
	_breath()
	_raid()
	_convert_makes_do()
	_deaths()
	_shot_by_nobody()
	_homes()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func dark() -> void:
	game.building.live[25] = false
	game.level.set_power(false)
	game.flashlight.on = false


## Without a step and without a door.
func whisk(place: String, x: float) -> void:
	await go(place, x)
	game.survivor.velocity = 0.0
	game.survivor.crouching = true
	dark()


## It at that spot of the hall, awake and knowing nothing.
func it_stands(x: float) -> void:
	mimic.settle()
	put_it(x, Mimic.State.LISTEN)
	mimic.senses.forget()
	mimic.knows.erase("player")
	mimic._heard_there.clear()
	mimic._sensed_ago = INF
	mimic.sure = 0.0
	mimic.roused = 0.0
	mimic.met = 3
	mimic._wait = 60.0


func _mimic_goes_by_what_it_knew() -> void:
	stand()
	squad._go(Squad.Task.AWAY)
	await whisk(HALL, 420.0)
	it_stands(900.0)
	mimic.be_told(Building.place(HALL), 420.0)
	mimic.roused = 1.5
	mimic.state = Mimic.State.HUNT
	mimic._chase = 15.0
	await whisk("apt_2408", 600.0)
	game.traces.marks.clear()
	var least := INF
	for i in 160:
		mimic._live(STEP)
		if mimic.place == Building.place(HALL):
			least = minf(least, absf(mimic.x - 420.0))
	check("the monster goes to where it last knew them (%.0f away)" % least, least < 80.0)
	var known := mimic.senses.last_known("player")
	check("and does not know that they are a floor below", known.is_empty() or game.building.floor_of(known.place) == 25)
	# Near, but silent, round a shut door.
	await whisk("apt_2408", 600.0)
	it_stands(700.0)
	mimic.place = Building.place("hall_24_west") if game.building.knows(Building.place("hall_24_west")) else mimic.place
	for i in 60:
		mimic._use_senses(STEP)
	check("nor somebody who is quiet behind a shut door", not mimic._has_them() and mimic.sure <= 0.0)


## Where it goes for people it must have noticed one of them.
func _mimic_and_people() -> void:
	await whisk("apt_2408", 600.0)
	stand(300.0)
	it_stands(1000.0)
	check("it knows of no soldier without a sound", mimic._quarry().is_empty())
	game.alife.people.clear()


func _soldiers_go_by_what_they_knew() -> void:
	stand()
	dark()
	await whisk(HALL, 700.0)
	squad.senses.of(man).be_told(SoldierSenses.PERSON, Building.place(HALL), 700.0, 1.0)
	squad.outlaw = "runaway"
	squad.turn_against("runaway")
	check("they hunt somebody from where they last saw them", squad._after == Building.place(HALL) and absf(squad._after_x - 700.0) < 1.0)
	await whisk("apt_2408", 600.0)
	game.traces.marks.clear()
	var near := INF
	for i in 160:
		squad._process(STEP)
		near = minf(near, absf(man.x - 700.0) if man.place == Building.place(HALL) else INF)
	check("go there (%.0f away)" % near, near < 80.0)
	check("and do not turn to where that one is now", game.building.floor_of(squad.senses.last_known(SoldierSenses.PERSON).get("place", Building.place(HALL))) == 25)
	squad.outlaw = ""
	# It yells far away, and nearby.
	stand()
	squad.hear_it(Building.place("apt_2408"), 600.0, 0.3)
	check("a yell that does not get to them does not stop them", squad._still_for <= 0.0)
	squad.hear_it(Building.place(HALL), 900.0)
	check("one in their hall does", squad._still_for > 0.0 and squad._hears_at > 0.0)
	# The monster hangs there in the dark, behind them.
	stand()
	for one in squad.men:
		one.gun_light_on = false
		one.facing = 1.0
	put_it(60.0, Mimic.State.LISTEN)
	man.x = 700.0
	squad.men[1].x = 640.0
	for i in 60:
		squad.senses.run(STEP)
	check("nobody knows of the monster behind them", squad.senses.last_known(SoldierSenses.IT).is_empty() and squad._gap() == INF)
	away_it()


func _door() -> void:
	var room := Building.home_of("office_apartment")
	stand()
	await whisk("office_apartment", 900.0)
	squad._door = room
	check("they do not know that somebody is quiet behind the door", not squad._knows_somebody_in(room) and squad._waits_at_door() == Squad.LISTENS)
	squad._answered_in = room
	squad._answered_at = squad._seconds
	check("somebody who answers is in there", squad._knows_somebody_in(room))
	squad._answered_in = ""


func _wounded() -> void:
	stand()
	squad.casualty.knock_out(squad.men[1], 0.0)
	for one in squad.men:
		one.gun_light_on = false
	man.facing = 1.0
	put_it(40.0, Mimic.State.LISTEN)
	man.x = 700.0
	check("whoever helps a wounded man does not know that it lurks in the dark", not squad.casualty._is_it_here())
	squad.senses.of(man).be_told(SoldierSenses.IT, mimic.place, mimic.x, 1.0)
	check("once he has seen it, he does", squad.casualty._is_it_here())
	away_it()


func _convert() -> void:
	stand()
	squad._go(Squad.Task.AWAY)
	await whisk(HALL, 420.0)
	var one: Convert = game.converts.make(25)
	one.set_process(false)
	one.enter(Building.place(HALL), 900.0)
	one.mind.senses.forget()
	one.mind.senses.be_told("player", Building.place(HALL), 420.0, 1.0)
	one.open_up()
	await whisk("apt_2408", 600.0)
	game.traces.marks.clear()
	var least := INF
	for i in 160:
		one.live(STEP)
		if one.place == Building.place(HALL):
			least = minf(least, absf(one.x - 420.0))
	check("a convert runs to where it last knew them (%.0f away)" % least, least < 60.0)
	check("and no farther", one.place == Building.place(HALL) and not game._dying)
	for old in game.converts.all:
		old.queue_free()
	game.converts.all.clear()


func _folk() -> void:
	await whisk("apt_2408", 600.0)
	var who := game.alife.add({id = "Test", name = "Test", faction = "survivors", home = ""})
	game.alife._comes(who)
	who.enter(Building.place(HALL), 700.0)
	who.gun_light_on = false
	who.facing = 1.0
	put_it(300.0, Mimic.State.LISTEN)
	for i in 60:
		game.alife._process(STEP)
	check("a person does not know what stands behind them in the dark", who.mind.senses.last_known(Mind.IT).is_empty())
	check("and it knows of nobody whom it has not noticed", mimic.senses.last_known(who.id_of()).is_empty() == mimic._quarry().is_empty())
	game.alife.people.clear()
	game.alife.bands.clear()


## A body that it has neither smelled nor seen is not there for it.
func _bodies() -> void:
	it_stands(700.0)
	mimic.knows_food.clear()
	for one: Carrion.Remains in game.carrion.food():
		check("it takes no body from far away (%s)" % Building.short(one.place), mimic.smells_from_here(one.place) or _turning().body() != one)


func _turning() -> Object:
	return game.converts.turning


## Somebody took a body away behind its back: it goes to where it lay, and only then knows.
func _moved_body() -> void:
	it_stands(700.0)
	var one: Carrion.Remains = game.carrion.leave(Building.place("hall_25_south"), 600.0, "")
	one.bleeds = false # nothing to smell any more
	mimic._knows_food(one)
	game.carrion.put(one, Building.place("hall_23_west"), 300.0)
	mimic._mind_bodies(1.0)
	check("it does not know that a body was taken away", mimic.lies_at(one) == [Building.place("hall_25_south"), 600.0])
	mimic._go_to_body(one)
	check("and goes to where it lay", mimic._goal_in == Building.place("hall_25_south"))
	mimic.place = Building.place("hall_25_south")
	mimic.x = 640.0
	mimic._mind_bodies(1.0)
	check("there it sees that it is gone", not one.id in mimic.knows_food)
	mimic._knows_food(one)
	var kept := mimic.lies.duplicate()
	check("a save keeps where it takes them to lie", "lies" in SaveGame.MIMIC and kept.has(one.id))
	mimic.forgets_body(one.id)


func _no_faster_unseen() -> void:
	var went := []
	for there: String in [game.level.scene_file_path, Building.place(HALL)]:
		mimic.settle()
		mimic.place = there
		mimic.x = 900.0
		mimic._way_for = []
		mimic._move(1200.0, there, 60.0, 0.5)
		went.append(mimic.x - 900.0)
	check("it is no faster where nobody sees it (%.1f and %.1f)" % went, game.level.scene_file_path != Building.place(HALL) and went[1] > 0.0 and absf(went[0] - went[1]) < 1.0)


## With the blinds down it comes all the same, and finds that out at the glass.
func _climbs_blindly() -> void:
	it_stands(700.0)
	game.clock.hour = 23.5
	mimic.home_known = Mimic.HOME_KNOWN
	mimic.abilities["climbs"] = 1
	mimic._home_in = 0.0
	for node in game.place_called(Mimic.APARTMENT).get_children():
		if node is BalconyDoor:
			node.is_open = false
			node.broken = false
			node._blinds().raised = false
	check("it does not know from afar that the blinds are down", mimic._open_window() == null and mimic._climbs_in())
	for i in 100:
		if not mimic._climb(0.5):
			break
	check("it hangs there, finds them down, and stays out", mimic.place != Mimic.APARTMENT and mimic._on_wall == 0.0)
	check("and does not try again right away", not mimic._climbs_in())
	mimic.home_known = 0.0
	mimic.glass_shut_until = -1000.0


## It does not know where people live, only whom it noticed.
func _dens() -> void:
	mimic.settle()
	mimic.hunt.rooms.clear()
	mimic.senses.forget()
	var rooms := mimic._dens_on(25)
	var room: String = rooms[0]
	var who := game.alife.add({id = "Test", name = "Test", faction = "survivors", home = room})
	check("it would lie down in a flat whose tenant it never noticed (%s)" % room, room in mimic._dens_on(25))
	mimic.senses.be_told(who.id_of(), Building.place(room), 200.0)
	check("but not where it knows of somebody", not room in mimic._dens_on(25))
	mimic.senses.forget()
	game.alife.people.clear()
	game.alife.bands.clear()


func _breath() -> void:
	mimic.settle()
	mimic.place = game.level.scene_file_path
	mimic.x = game.survivor.world_x + 60.0
	game.survivor.holding_breath = false
	var hears := mimic._hears_breathing()
	game.survivor.holding_breath = true
	check("it hears somebody breathe next to it, and nobody who holds their breath", hears and not mimic._hears_breathing())
	game.survivor.holding_breath = false


func _raid() -> void:
	stand()
	var raid: Object = game.factions.event("night_raid")
	mimic.senses.forget()
	squad.pilot.enter(Squad.ROOF, 700.0)
	raid._on_roof = 0.0
	check("at night it looks beside the helicopter first, wherever the pilot is", absf(raid._where_to_look() - squad.door_x()) < 1.0)
	raid._on_roof = raid.LOOKS + 1.0
	check("then at the fire", absf(raid._where_to_look() - RoofCamp.FIRE_AT) < 1.0)
	mimic.senses.be_told(squad.pilot.id_of(), Squad.ROOF, 720.0)
	check("and where it noticed her", absf(raid._where_to_look() - 720.0) < 1.0)
	mimic.settle()
	var was := mimic.place
	mimic.climbs_to(Squad.ROOF, 20.0)
	mimic._climb(19.0)
	var is_out := mimic.place == was and mimic.is_on_wall()
	mimic._climb(1.5)
	check("the way up the wall takes its time", is_out and mimic.place == Squad.ROOF and not mimic.is_on_wall())
	mimic.settle()


## Cut off from its own floor it goes to another one, on its own feet.
func _convert_makes_do() -> void:
	var one: Convert = game.converts.make(25)
	one.set_process(false)
	var chained: bool = game.building.chained
	game.building.chained = true
	one.enter(Building.place("hall_22_south"), 700.0)
	var could: bool = game.converts.takes_other_floor(one)
	var number: int = game.converts.floor_for(one)
	var hall := Building.place(Building.HALLS[number][0])
	check("a convert without a way to its floor takes one that it gets to (%d), and is not put there" % number, could and number != 25 and one.own.gets_to(hall, game.building.width(hall) / 2.0) and one.place == Building.place("hall_22_south"))
	game.building.chained = chained
	for old in game.converts.all:
		old.queue_free()
	game.converts.all.clear()


func _someone(called: String, x: float, facing := 1.0) -> Folk:
	var who := game.alife.add({id = called, name = called, faction = "survivors", home = ""})
	game.alife._comes(who)
	who.enter(Building.place(HALL), x)
	who.gun_light_on = false
	who.facing = facing
	return who


## Whoever stands in the same dark hall with their back to it does not know that somebody died at the other end.
func _deaths() -> void:
	stand()
	squad._go(Squad.Task.AWAY)
	for man_here in squad.men:
		man_here.enter(Squad.ROOF, 900.0)
	dark()
	put_it(140.0, Mimic.State.LISTEN)
	var far := _someone("Far", 900.0)
	var near := _someone("Near", 240.0)
	var dies := _someone("Dies", 120.0)
	game.alife.lose(dies, mimic)
	check("far off in the dark nobody knows of a death", not far.mind.found.has("body folk:Dies"))
	check("right beside it they do", near.mind.found.has("body folk:Dies"))
	check("but not who did it, if they saw nobody", not near.mind.knows_that("alone") and near.mind.senses.last_known(Mind.IT).is_empty())
	game.alife.people.clear()
	game.alife.bands.clear()
	away_it()


func _shot_by_nobody() -> void:
	stand()
	check("the survivor is somewhere else", game.shown_place() != Building.place(HALL))
	squad.was_shot(man)
	check("shot by nobody they saw, they blame nobody at once", squad.outlaw == "" and not squad._shot_at.is_empty())
	squad._mind_shot(60.0)
	check("then they look where it happened", squad.task == Squad.Task.HOSTILE and squad._after == Building.place(HALL))
	stand()
	squad.senses.of(man).notice(SoldierSenses.PERSON, Building.place(HALL), 500.0, "saw")
	squad.was_shot(man)
	check("whoever they had before their eyes is another matter", squad.task == Squad.Task.HOSTILE)
	squad.outlaw = ""


## Who lives behind a door on another floor nobody knows before they were in there.
func _homes() -> void:
	game.alife.people.clear()
	game.alife.bands.clear()
	var rooms := Building.ROOMS.keys().filter(func(room: String) -> bool: return Building.is_apartment(room) and Flats.exists(Building.place(room)) and not Band._is_theirs(Building.place(room)))
	var up: String = rooms.filter(func(room: String) -> bool: return game.building.floor_of(Building.place(room)) == 25)[0]
	var beside: String = rooms.filter(func(room: String) -> bool: return game.building.floor_of(Building.place(room)) == 25)[1]
	var below: String = rooms.filter(func(room: String) -> bool: return game.building.floor_of(Building.place(room)) == 24)[0]
	var who := []
	for home: String in [up, beside, below]:
		var one := game.alife.add({id = home, name = home, faction = "survivors", home = home})
		game.alife._comes(one)
		one.enter(Building.place(home), 300.0)
		who.append(game.alife.band_of(one))
	who[0]._mind_homes()
	check("they know their neighbours", who[0].lived_in(Building.place(beside)))
	check("and not who lives a floor below", not who[0].lived_in(Building.place(below)))
	who[0].leader().enter(Building.place(below), 200.0)
	who[0]._mind_homes()
	check("until they stand in that flat", who[0].lived_in(Building.place(below)))
	who[0].home = below
	who[0]._mind_homes()
	check("whoever was there first keeps it", who[0].home == "" and who[2].home == below)
	game.alife.people.clear()
	game.alife.bands.clear()
