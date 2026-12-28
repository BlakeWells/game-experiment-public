extends Node
## Development only: when helicopters fly, what the radio says, the way out from the roof, and the city through the days.
## Run with `godot res://dev/rescue.tscn -- <folder for pictures>`.

const ROOF := "res://scenes/roof.tscn"
var game: Game
var bad := 0


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.keys_work = false
	game.mimic.comes = false
	await wait(0.6)
	_calendar()
	await _city()
	await _comes()
	print("WRONG in total: ", bad)
	get_tree().paused = false
	get_tree().quit()


func check(what: String, right: bool) -> void:
	print("%s %s" % ["ok   " if right else "WRONG", what])
	bad += 0 if right else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func picture(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], called])


func at(day: int, hour: float) -> void:
	game.clock.day = day
	game.clock.hour = hour
	game.story.setup(game.clock)


func _calendar() -> void:
	var on := []
	for day in range(1, 33):
		if Evacuation.is_on(day, 12.0):
			on.append(day)
	check("flights on days %s" % [on], on == [7, 14, 21, 28])
	check("not at night", not Evacuation.is_on(14, 3.0) and not Evacuation.is_on(7, 21.0))
	var told := {}
	for day: int in [1, 3, 7, 8, 28, 29]:
		told[day] = Evacuation.says(day, 12.0)
		print("      day %d: %s" % [day, told[day]])
	var all := " ".join(Evacuation.RECORDED)
	check("it says that they pull back, and that only a signal flare brings one", "pulling back" in all and "signal flare" in all and "roof" in all and told[3] in Evacuation.RECORDED)
	check("and nobody after the last", told[29] == "")
	var skies := [5, 7, 13, 14, 21].map(func(day: int) -> int: return CityStory.at(day, 12.0).helicopters)
	print("      helicopters over the city on days 5, 7, 13, 14, 21: %s" % [skies])
	check("many of them on days of flights only", skies[1] >= 5 and skies[3] >= 5 and skies[4] >= 5 and skies[0] <= 1 and skies[2] <= 1)
	var five := CityStory.at(5, 22.0)
	check("on day 5 no window is lit and nothing burns", five.lights == 0.0 and five.fires.values().all(func(fire: Vector2) -> bool: return fire.x == 0.0))
	check("every day until then is darker", CityStory.at(2, 22.0).lights > CityStory.at(3, 22.0).lights and CityStory.at(3, 22.0).lights > CityStory.at(4, 22.5).lights and CityStory.at(4, 22.5).lights > 0.0)
	check("it rains on some days only", CityStory.at(4, 12.0).rain == 1.0 and CityStory.at(5, 12.0).rain == 0.0 and CityStory.at(6, 9.0).fog == 1.0)


func _city() -> void:
	game.resume(ROOF, 900.0)
	await wait(0.8)
	for one: Array in [[2, 13.0], [3, 13.0], [4, 13.0], [5, 13.0], [6, 9.0], [7, 13.0], [2, 22.0], [3, 22.0], [5, 22.0]]:
		at(one[0], one[1])
		await wait(0.5)
		await picture("city_%d_%d" % one)


func _comes() -> void:
	game.inventory.worn[Item.SLOTS.find("face")] = Item.new("n95") # without one they shoot
	at(5, 12.0)
	game.resume(ROOF, 1430.0)
	await wait(0.6)
	var craft := game.level.get_node("Helicopter") as Helicopter
	var flight := game.flight
	check("nothing is here on day 5", flight.state == Flight.State.GONE and craft.prompt() == "" and not game.squad.is_out())
	check("the floodlights are off", not (game.level.get_node("Flood1") as PixelLight).switched_on)
	at(14, 9.0)
	await wait(0.4)
	check("it does not come by itself on day 14", flight.state == Flight.State.GONE)
	check("it does for a flare, once", flight.call_in(0.0) and not flight.call_in(0.0))
	await wait(0.4)
	check("it comes on day 14: \"%s\"" % game.thought.text, flight.state == Flight.State.COMES)
	Engine.time_scale = 4.0
	await wait(Flight.COMES_FOR * 0.7)
	Engine.time_scale = 1.0
	await picture("comes")
	check("it is heard on the roof", game.sounds._loops.helicopter.playing)
	Engine.time_scale = 4.0
	await wait(Flight.COMES_FOR * 0.3 + 0.6)
	check("nobody gets in before it stands", flight.is_landed() and craft.prompt() == "")
	await wait(Flight.SETTLES + 0.5)
	Engine.time_scale = 1.0
	check("then somebody can get in", craft.prompt() == "Get in")
	check("the floodlights are on", (game.level.get_node("Flood1") as PixelLight).switched_on)
	check("both soldiers are out", game.squad.men.all(func(man: Soldier) -> bool: return man.is_out()))
	game.survivor.place(1900.0)
	await wait(2.5)
	await picture("rescue")
	Engine.time_scale = 4.0
	await wait(Flight.COOLS + Flight.SPINS_UP)
	Engine.time_scale = 1.0
	check("the engine is off", flight.spin == 0.0)
	await picture("parked")
	flight.leave_now()
	await wait(0.4)
	check("it can leave at once", flight.state == Flight.State.LEAVES and craft.prompt() == "")
	at(14, 4.0)
	flight.from_save({here = false})
	flight.stay(72.0)
	flight._back_at = game.traces.now() + 4.0
	await wait(0.3)
	at(14, 13.0)
	await wait(0.5)
	check("after hours that nobody saw it stands there", flight.is_open())
	game.squad.cleared = {name = "Marsh", room = "2503", day = 14} # the pilot has seen the ID
	craft.use(game)
	await wait(0.4)
	check("nobody flies without a clean test: %s" % game.speech.last, not get_tree().paused and "blood test" in game.speech.last)
	game.squad.screening.stage = Screening.Stage.CLEAN
	game.squad.screening._ready_at = game.traces.now()
	craft.use(game)
	await wait(0.3)
	var asks := Conversation.current(game)
	check("she asks whether I am ready to go", asks != null and asks._answers.size() == 2 and not get_tree().paused)
	asks.pick(1)
	await wait(0.3)
	check("and I may stay", not get_tree().paused and not game.get_children().any(func(node: Node) -> bool: return node is Ending))
	craft.use(game)
	await wait(0.3)
	Conversation.current(game).pick(0)
	await get_tree().create_timer(4.6, true, false, true).timeout
	var ending: Ending
	for node in game.get_children():
		if node is Ending:
			ending = node
	check("that ends the game: %s" % [ending._lines if ending else null], ending != null and get_tree().paused and ending.is_readable())
	await picture("ending")
