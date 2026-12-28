extends "res://dev/navy.gd"
## Development only: the Knighthawk by day, coming in by night with its searchlight on, and the thing in that light.


func _ready() -> void:
	SaveGame.file = "user://bird_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	await wait(0.4)
	game.clock.running = false
	squad.set_process(false)
	game.flight.set_process(false)
	game.factions.set_process(false)
	mimic.set_process(false)
	at(7, 12.0)
	away()
	await go("roof", 1840.0)
	await wait(0.6)
	check("by day it needs no light", not game.flight.has_sun_on())
	await picture("bird_day")
	game.clock.hour = 23.0
	game.flight.spin = 1.0
	game.flight.state = Flight.State.COMES
	for part: Array in [["bird_comes_1", 6.6], ["bird_comes_2", 8.6]]:
		game.flight.lasts = part[1]
		await wait(1.8)
		await picture(part[0])
	check("by night its searchlight burns", game.flight.has_sun_on())
	game.flight.state = Flight.State.LANDED
	mimic.settle()
	mimic.place = Squad.ROOF
	mimic.x = 1690.0
	mimic.state = Mimic.State.LISTEN
	check("the thing is in that light", game.flight.lights(Squad.ROOF, mimic.x) and mimic.light_on_it() == 1.0)
	for i in 60:
		mimic._show()
		await get_tree().process_frame
	await wait(0.8)
	await picture("bird_burns")
	game.flight.spin = 0.0
	check("with the engine off it does not burn", not game.flight.lights(Squad.ROOF, mimic.x))
	print("WRONG in total: %d" % bad)
	get_tree().quit()
