extends "res://dev/flats.gd"
## Development only: pictures of the soldiers' camp on floor 26, with somebody in front of the big window: by day, at dusk and
## by night, with and without their lamps. Then the room with the elevator below the roof and the lamps of an outpost.
## After `--`: a folder for pictures, and "window" for the camp only.


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	await wait(0.4)
	game.clock.day = 3
	game.clock.hour = 23.0
	game.building.army_rope = true
	game.building.camp = true
	game.building.posts[24] = true
	game._show(Building.place("hall_26_north"))
	for hour: float in [8.0, 13.0, 19.2, 23.0]:
		game.clock.hour = hour
		for camp: bool in [true, false]:
			game.building.camp = camp
			game.level.set_power(camp)
			game.survivor.place(1040.0)
			await wait(0.7)
			await picture("window_%02d_%s" % [hour, "lamps" if camp else "bare"])
	if "window" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	game.building.camp = true
	for power: bool in [false, true]:
		game.level.set_power(power)
		for x: float in [1013.0, 1300.0]:
			game.survivor.place(x)
			await wait(0.9)
			await picture("camp_%s_%d" % ["power" if power else "dark", x])
	game.building.lift_work = Building.LIFT_TAKES
	game._show(Building.place("roof_access"))
	game.survivor.place(330.0)
	await wait(0.9)
	await picture("camp_roof_access")
	game.level.get_node("LookLift").arrive()
	game.survivor.place(258.0)
	await wait(0.9)
	await picture("camp_roof_lift")
	game._show(Building.place(Lift.FLOORS[24]))
	game.level.set_power(false)
	game.survivor.place(Building.SHAFT_AT[24][1])
	await wait(0.9)
	await picture("camp_outpost")
	get_tree().quit()
