extends "res://dev/eyes.gd"
## Development only: whether the soldiers, and people of the A-Life system, keep after somebody who runs round the corners
## of the halls, and whether one can still get rid of them.

const RUN_SPEED := 210.0
const ROUND := ["hall_24_north", "hall_24_east", "hall_24_south"] # nothing in the way there


func _ready() -> void:
	SaveGame.file = "user://corners_test.save"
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
	seed(4)
	if OS.get_cmdline_user_args():
		await _picture_of_it()
	else:
		game.clock.running = false
		GameMap.now["cast"] = {james = {intelligence = 4}, conner = {intelligence = 4}} # who can tell which way somebody ran
		for one: Node in [game, squad, game.flight, game.factions, mimic, game.alife]:
			one.set_process(false)
		_runs()
		_asks()
		_sneaks()
		_wipes()
		_misleads()
		_folk()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## One moment for everybody, with the survivor on the move or not.
func moment(speed: float, sneaks := false) -> void:
	var survivor := game.survivor
	survivor.crouching = sneaks
	survivor.facing = signf(speed) if speed else survivor.facing
	survivor.velocity = absf(speed)
	survivor.state = Survivor.State.IDLE if speed == 0.0 else (Survivor.State.SNEAK if sneaks else Survivor.State.RUN)
	survivor.world_x += speed * STEP
	game.traces.follow(STEP)
	game.clock.hour += STEP / game.clock.seconds_per_hour
	game.needs.levels.health = 1.0
	squad._process(STEP)
	game.alife._process(STEP)


## Through these halls to a spot in the last of them.
func flee(halls: Array, to_x: float, sneaks := false) -> void:
	var speed := 45.0 if sneaks else RUN_SPEED
	for i in halls.size():
		var last := i == halls.size() - 1
		var way: Array = [] if last else game.building.way_to(Building.place(halls[i]), Building.place(halls[i + 1]))
		var goal: float = to_x if last else way[1]
		while absf(game.survivor.world_x - goal) > speed * STEP * 1.5:
			moment(speed * signf(goal - game.survivor.world_x), sneaks)
		if not last:
			game.resume(way[0], way[2])
			moment(0.0, sneaks)


func waits(seconds: float, done := Callable()) -> float:
	var gone := 0.0
	while gone < seconds and not (done and done.call()):
		moment(0.0)
		gone += STEP
	return gone


## The soldiers at the left end of the first hall, and the survivor in front of them.
func meet(outlaw := "runaway") -> void:
	game.resume(Building.place(ROUND[0]), 620.0)
	stand(400.0)
	for i in 2:
		squad.men[i].enter(Building.place(ROUND[0]), 400.0 - 58.0 * i)
		squad.men[i].facing = 1.0
	game.traces._place = Building.place(ROUND[0])
	for one in squad.men:
		one._choose_light()
		one.kit.rounds = 30
	game.factions.all.military.standing = 0.0
	if outlaw:
		squad.turn_against(outlaw)
	else:
		game.inventory.worn[Item.SLOTS.find("face")] = Item.new("n95")
	waits(3.0, func() -> bool: return squad.men.any(squad.senses.sees_person))


func where() -> String:
	return "; ".join(squad.men.map(func(one: Soldier) -> String: return "%s %d" % [Building.short(one.place), one.x])) + ", " + Squad.Task.keys()[squad.task]


func sees() -> bool:
	return squad.men.any(squad.senses.sees_person)


func _runs() -> void:
	meet()
	check("they have seen the survivor", sees())
	flee(ROUND, 700.0)
	var gone := waits(30.0, sees)
	check("round two corners they are still after them (%.0f s, %s)" % [gone, where()], sees() and squad.men.any(func(one: Soldier) -> bool: return one.place == game.level.scene_file_path))
	var skids := game.traces.in_place(Building.place(ROUND[1])).filter(func(mark: Dictionary) -> bool: return mark.kind == "run")
	check("the floor shows the way (%d marks)" % skids.size(), skids.size() >= 5 and skids.all(func(mark: Dictionary) -> bool: return mark.side == skids[0].side))
	check("and that is nothing to the monster", skids.all(func(mark: Dictionary) -> bool: return game.traces.smell(mark) < Traces.FAINT))


func _asks() -> void:
	meet("")
	waits(1.5)
	check("they want to see an ID", squad.task == Squad.Task.CHECK)
	flee(ROUND, 700.0)
	var gone := waits(30.0, sees)
	check("whoever runs from that is followed as well (%.0f s, %s)" % [gone, where()], sees())


## Behind their backs and slowly: nobody knows.
func _sneaks() -> void:
	meet()
	squad._go(Squad.Task.SEARCH)
	squad.senses.forget()
	squad.men[0].facing = -1.0
	squad.men[1].facing = -1.0
	squad.outlaw = ""
	game.factions.all.military.standing = 0.0
	game.level.set_power(false)
	var known := false
	var way: Array = game.building.way_to(Building.place(ROUND[0]), Building.place(ROUND[1]))
	game.survivor.world_x = way[1] - 60.0
	game.traces.marks.clear()
	for one in squad.men:
		one.start(Soldier.Does.STANDS)
	flee(ROUND.slice(0, 2), 300.0, true)
	known = squad.men.any(func(one: Soldier) -> bool: return squad.senses.of(one).last_known("player").get("how", "") == "went")
	check("who sneaks off unseen is not followed (%s)" % where(), not known and not sees())
	check("and leaves no skid marks", game.traces.in_place(Building.place(ROUND[1])).filter(func(mark: Dictionary) -> bool: return mark.kind == "run").is_empty())


## Round the first corner, and there the floor is clean.
func _wipes() -> void:
	meet()
	flee(ROUND.slice(0, 2), 900.0)
	game.traces.marks.clear()
	game.resume(Building.place("office_apartment"), 300.0)
	game.traces._place = ""
	game.traces.marks.clear()
	var far := [0.0]
	waits(40.0, func() -> bool:
		for one in squad.men:
			if one.place == Building.place(ROUND[1]):
				far[0] = maxf(far[0], one.x)
		return squad.task != Squad.Task.HOSTILE)
	check("without tracks they get as far as the corner and a look round (%d, %s)" % [far[0], where()], far[0] > 0.0 and far[0] < 800.0 and not sees())


## They follow the marks to where those end, and the survivor is somewhere else.
func _misleads() -> void:
	meet()
	flee(ROUND, 900.0)
	game.resume(Building.place("office_apartment"), 300.0)
	game.traces._place = ""
	var got := [false]
	waits(40.0, func() -> bool:
		got[0] = got[0] or squad.men.any(func(one: Soldier) -> bool: return one.place == Building.place(ROUND[2]) and absf(one.x - 900.0) < 140.0)
		return got[0])
	check("tracks that lead nowhere take them there (%s)" % where(), got[0] and not sees())
	var gone := waits(60.0, func() -> bool: return squad.task != Squad.Task.HOSTILE)
	check("and then they have lost them (%.0f s)" % gone, squad.task != Squad.Task.HOSTILE)


func _folk() -> void:
	meet()
	squad._go(Squad.Task.AWAY)
	for one in squad.men:
		one.start(Soldier.Does.ABOARD)
		one.place = ""
	var alife := game.alife
	var one: Folk = alife.add({id = "chaser", name = "Chaser", faction = "test_hunters", brave = 1.0, aim = 0.0, gun = "colt", rounds = 40, intelligence = 4})
	alife._comes(one)
	one.enter(Building.place(ROUND[0]), 400.0)
	one.facing = 1.0
	one.mind.opinions.remember("robbed", "player", "me", "", "", -500.0)
	alife.band_of(one).home = ""
	waits(4.0, func() -> bool:
		one.facing = 1.0
		one.set_light(true) # it is dark there
		return one.mind.senses.has("player"))
	check("and has seen the survivor", one.mind.senses.has("player"))
	flee(ROUND, 700.0)
	var gone := waits(40.0, func() -> bool: return one.mind.senses.has("player"))
	check("they follow too (%.0f s, %s %d)" % [gone, Building.short(one.place), one.x], one.mind.senses.has("player") and one.place == game.level.scene_file_path)


func _picture_of_it() -> void:
	game.building.live[25] = true
	game.resume(Building.place("hallway"), 500.0)
	game.traces._place = Building.place("hallway")
	await wait(0.3)
	for i in 5:
		game.traces.add(Building.place("hallway"), 380.0 + Traces.SKIDS * i, "run", 0.9, 1.0)
	await wait(0.5)
	await picture("skids")
