extends "res://dev/visit.gd"
## Development only: what is seen of the city in the first week. More helicopters, fires on roofs, the gunfight of day 6 and
## the silence after it. After `--`: a folder for pictures, and "war" for the gunfight alone.

const LOOKS := [[1, 12.0], [1, 20.5], [2, 12.0], [4, 21.5], [5, 13.0], [5, 21.5], [6, 18.6], [6, 20.4], [7, 21.0]]

var came: Array[String] = []


func _ready() -> void:
	SaveGame.file = "user://skyline_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	squad = game.squad
	game.mimic.comes = false
	game.mimic.state = Mimic.State.AWAY
	game.blackout.happened = true
	game.story.war.sounded.connect(func(what: String, _loud: float) -> void: came.append(what))
	_days()
	if OS.get_cmdline_user_args()[-1] == "war":
		await _war()
		get_tree().quit()
		return
	await _look("office_apartment", 1060.0, "home")
	await _look("roof", 700.0, "roof")
	await _look("balcony", 300.0, "balcony")
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func _days() -> void:
	check("many in the air on the first two days and every seventh day", CityStory.at(1, 12.0).helicopters == 5 and CityStory.at(2, 12.0).helicopters == 4 and CityStory.at(3, 12.0).helicopters == 0 and CityStory.at(14, 12.0).helicopters >= 5)
	check("fires on a few roofs from the fourth evening, most on the fifth", CityStory.at(4, 12.0).campfires == 0.0 and CityStory.at(4, 21.0).campfires > 0.2 and CityStory.at(5, 21.0).campfires == 1.0)
	var hours := 0.0
	for i in 24 * 10 * 9:
		hours += 0.1 if CityStory.at(1 + i / 240, fmod(i * 0.1, 24.0)).war > 0.0 else 0.0
	check("a gunfight of %.1f hours" % hours, hours > 3.0 and hours < 5.0 and CityStory.at(6, 19.0).war == 1.0)
	check("then silence, and no fires", CityStory.at(7, 0.5).war == 0.0 and CityStory.at(7, 21.0).campfires == 0.0 and CityStory.at(7, 21.0).lights == 0.0)
	var war := CityWar.new()
	var bright := 0.0
	var flashes := 0
	var most := 0
	var second := []
	for i in 60 * 600:
		war.run(1.0 / 60.0, 1.0)
		var now := 0.0
		for one in war.glows():
			now += one.z
		if now > 0.1 and bright <= 0.1:
			second.append(i / 60.0)
			flashes += 1
		bright = now
		second = second.filter(func(when: float) -> bool: return i / 60.0 - when < 1.0)
		most = maxi(most, second.size())
	check("never more than one flash in a second (%d in ten minutes)" % flashes, most <= 1 and flashes > 60)
	check("nothing goes on once it is over", _runs_out(war))


func _runs_out(war: CityWar) -> bool:
	for i in 300:
		war.run(1.0 / 60.0, 0.0)
	return war._glows.is_empty() and war._tracers.is_empty() and war._heard.is_empty()


func _look(where: String, x: float, called: String) -> void:
	if where == "balcony":
		game._show(Building.place(where))
		game.survivor.place(x)
	else:
		await go(where, x)
	for one: Array in LOOKS:
		game.clock.day = one[0]
		game.clock.hour = one[1]
		await wait(0.6)
		if CityStory.at(one[0], one[1]).war > 0.0:
			came.clear()
			check("tracers, %s" % called, await until(func() -> bool: return game.story.war.tracers()[2].x > 0.0, 40.0))
			RenderingServer.force_draw()
			get_viewport().get_texture().get_image().save_png("%s/sky_%s_%d_%d.png" % [OS.get_cmdline_user_args()[0], called, one[0], int(one[1])])
			check("and the shots are heard after them", await until(func() -> bool: return not came.is_empty(), 4.0))
		else:
			await picture("sky_%s_%d_%d" % [called, one[0], int(one[1])])


## Only for pictures: one burst after the other, from the balcony.
func _war() -> void:
	game._show(Building.place("balcony"))
	game.survivor.place(300.0)
	game.clock.day = 6
	game.clock.hour = 20.4
	for i in 6:
		await until(func() -> bool: return game.story.war.tracers()[1].x > 0.0, 40.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/war_%d.png" % [OS.get_cmdline_user_args()[0], i])
		print("      ", game.story.war.tracers().slice(0, 3), game.story.war.glows()[0])
		await wait(1.5)
