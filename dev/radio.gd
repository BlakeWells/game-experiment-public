extends "res://dev/hunted.gd"
## Development only: the soldiers on the radio: who lifts it, who listens, what of it the survivor hears, and that it is gone at
## once in a fight. After `--`: a folder for pictures, or "film" to only play it.

var squad: Squad
var wells: Soldier
var rynn: Soldier
var reyes: Soldier


func _ready() -> void:
	SaveGame.file = "user://radio_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	await wait(0.5)
	game.clock.running = false
	game.clock.hour = 12.0
	squad = game.squad
	for one: Node in [squad, game.flight, game.factions, game.mimic, game.alife]:
		one.set_process(false)
	wells = squad.called("conner")
	rynn = squad.called("james")
	reyes = squad.pilot
	squad.task = Squad.Task.CAMP
	if "film" in OS.get_cmdline_user_args():
		await _film()
		get_tree().quit()
		return
	await _across_floors()
	await _in_a_fight()
	await _on_foot()
	await _by_themselves()
	await _on_the_roof()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _process(delta: float) -> void:
	if squad == null or game.level == null:
		return
	for man in squad.everybody():
		if man.is_out():
			man._time += delta
			man._for += delta
			man._mind_radio(delta)
			man.show_himself(delta)


func _put(man: Soldier, place: String, x: float, facing := 1.0, does := Soldier.Does.STANDS) -> void:
	man.enter(place, x)
	man.does = does
	man.facing = facing
	man._on_air = ""
	man._air_up = 0.0
	man._listens_on = 0.0


func _look(place: String, x: float) -> void:
	game._show(place)
	game.level.set_power(true)
	game.survivor.place(x)
	await wait(0.9)


func _clip_of(man: Soldier) -> String:
	for clip: String in man.clips:
		if man._body.frame >= man.clips[clip][0] and man._body.frame < man.clips[clip][0] + man.clips[clip][1]:
			return clip
	return ""


func _take(file: String, seconds: float) -> void:
	await wait(seconds)
	await picture(file)


## For `--write-movie`: Wells calls from floor 25, then Rynn and Reyes, standing and seated.
func _film() -> void:
	await _look(Mimic.HALLWAY, 730.0)
	_put(wells, Mimic.HALLWAY, 850.0, -1.0)
	_put(rynn, Building.place(Building.HALLS[26][0]), 500.0)
	await wait(0.5)
	squad.radio.talk([["conner", "Doc, Wells. Hall is empty. Too empty."], ["james", "Copy. Eyes on the vents."]])
	await _runs(6.5)
	squad.radio._talk.clear()
	await _look(Squad.ROOF, 700.0)
	_put(wells, Mimic.HALLWAY, 850.0)
	for does: Soldier.Does in [Soldier.Does.STANDS, Soldier.Does.READS]:
		_put(rynn, Squad.ROOF, 610.0, 1.0, does)
		_put(reyes, Squad.ROOF, 790.0, -1.0, does)
		await wait(0.4)
		squad._say("\"Wells, radio check.\"" if does == Soldier.Does.STANDS else "\"Wells, still there?\"", rynn, "all")
		reyes.use_radio("ear", 2.4)
		await wait(3.0)
		squad._say("\"Wells, Valkyrie-Two. Fuel is good.\"", reyes, "conner")
		rynn.use_radio("ear", 2.6)
		await wait(3.6)


func _runs(seconds: float) -> void:
	while seconds > 0.0:
		await get_tree().process_frame
		seconds -= get_process_delta_time()
		squad.radio.update(get_process_delta_time())


func _across_floors() -> void:
	await _look(Mimic.HALLWAY, 700.0)
	_put(wells, Mimic.HALLWAY, 830.0, -1.0)
	_put(rynn, Building.place("hall_26a") if Building.HALLS[26].has("hall_26a") else Building.place(Building.HALLS[26][0]), 500.0)
	_put(reyes, Squad.ROOF, 900.0)
	squad._shout("\"Floor 25 is done.\"", wells, "james")
	await _take("talks", 1.2)
	check("he lifts the radio: %s" % _clip_of(wells), _clip_of(wells) == "radio")
	check("he is still only standing", wells.does == Soldier.Does.STANDS)
	check("the other one has his hand on his ear", rynn._on_air == "ear" and rynn._air_shown == "ear")
	check("and she was not meant", reyes._on_air == "")
	check("whoever stands beside him hears him, not a radio", game.speech.history[-1].name != "Radio")
	await wait(3.0)
	check("then the gun is in both hands again: %s" % _clip_of(wells), _clip_of(wells) == "idle")
	_put(rynn, wells.place, wells.x + 90.0, -1.0)
	squad._shout("\"Floor 25 is done.\"", wells, "james")
	check("no radio for somebody who stands there", wells._on_air == "" and rynn._on_air == "")
	_put(rynn, Building.place(Building.HALLS[26][0]), 500.0)
	squad._shout("\"Wells, where are you?\"", rynn, "conner")
	check("without a radio the survivor hears nothing of it: %s" % game.speech.last, not "where are you" in game.speech.last)
	await _take("listens", 1.2)
	check("he listens: %s" % _clip_of(wells), _clip_of(wells) == "ear")


func _in_a_fight() -> void:
	squad._shout("\"Wells, where are you?\"", rynn, "conner")
	await wait(0.5)
	squad.task = Squad.Task.CONTACT
	wells.start(Soldier.Does.AIMS)
	await wait(0.1)
	check("in a fight he drops it at once: %s" % _clip_of(wells), _clip_of(wells) in ["raise", "aim"] and wells._air_up == 0.0)
	squad.task = Squad.Task.CAMP


func _on_foot() -> void:
	for how: String in ["radio", "ear"]:
		_put(wells, Mimic.HALLWAY, 640.0)
		wells.use_radio(how, 4.0)
		var seen := {}
		var from := wells.x
		var gone := 0.0
		while gone < 2.4:
			await get_tree().process_frame
			var delta := get_process_delta_time()
			gone += delta
			wells.walk_to(900.0, Soldier.WALKS, delta)
			seen[_clip_of(wells)] = true
		check("he walks on with it: %s" % [seen.keys()], seen.has(how + "_walk") and wells.x > from + 60.0)
		await picture("walks_" + how)


func _by_themselves() -> void:
	_put(wells, Mimic.HALLWAY, 830.0, -1.0)
	_put(rynn, Building.place(Building.HALLS[26][0]), 500.0)
	reyes.does = Soldier.Does.SLEEPS
	squad._says_wait = 0.0
	squad._wary = 0.0
	squad.radio._wait = 0.0
	squad.radio.update(0.1)
	check("apart and with nothing to do they check on each other", squad.radio.is_on())
	var said := game.speech.history.size()
	var talked := false
	var listened := false
	for i in 90:
		squad.radio.update(0.1)
		talked = talked or _clip_of(wells) == "radio"
		listened = listened or _clip_of(wells) == "ear"
		await wait(0.1)
	check("he talks and he listens", talked and listened)
	check("only the one beside them is heard", game.speech.history.size() > said and not game.speech.history.slice(said).any(func(one: Speech.Heard) -> bool: return one.name == "Radio"))


func _on_the_roof() -> void:
	await _look(Squad.ROOF, 700.0)
	_put(wells, Mimic.HALLWAY, 830.0)
	squad._shout("\"Rynn! Wells! Anybody?\"", reyes, "all") # asleep: nothing to see
	for part: Array in [["stands", Soldier.Does.STANDS], ["sits", Soldier.Does.READS]]:
		_put(reyes, Squad.ROOF, 790.0, -1.0, part[1])
		_put(rynn, Squad.ROOF, 610.0, 1.0, part[1])
		for how: String in ["radio", "ear"]:
			reyes.use_radio(how, 2.4)
			rynn.use_radio("ear" if how == "radio" else "radio", 2.4)
			await _take("%s_%s" % [part[0], how], 1.4)
			var seat := "_seat" if part[0] == "sits" else ""
			check("she %s with it: %s" % [part[0], _clip_of(reyes)], _clip_of(reyes) == how + seat)
			await wait(1.9)
	_put(reyes, Squad.ROOF, 790.0, -1.0)
	squad.radio.calls("Rynn? Wells? Anybody?", reyes, "nobody", true)
	await wait(5.0)
	check("without an answer she goes on listening: %s" % _clip_of(reyes), _clip_of(reyes) == "ear")
