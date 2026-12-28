extends "res://dev/soldiers.gd"
## Development only: pictures of what the mimic and the soldiers can do now, one after another, in a lit hall.
## After `--`: a folder.

func _ready() -> void:
	SaveGame.file = "user://poses_test.save"
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	game.inventory.worn[Item.SLOTS.find("face")] = Item.new("n95")
	await wait(0.4)
	game.clock.running = false
	game.building.live[26] = true
	await go("hall_26_north", 900.0)
	(game.level.get_node("JunctionBox") as JunctionBox).set_on(true)
	mimic.settle()
	mimic.set_process(false)
	mimic.met = 3
	var level := game.level
	for one: Array in [] if "faces" in OS.get_cmdline_user_args() else [["stun", Mimic.State.HURT], ["flinch", Mimic.State.HURT], ["peek", Mimic.State.WATCH], ["door", Mimic.State.LURK], ["scream", Mimic.State.HUNT], ["crouch", Mimic.State.WATCH], ["sniff", Mimic.State.TRACK]]:
		mimic.place = level.scene_file_path
		mimic.x = 1090.0
		mimic.facing = -1.0
		mimic.state = one[1]
		mimic._sniff = 1.0 if one[0] == "sniff" else 0.0
		mimic._bent = 1.0 if one[0] == "sniff" else 0.0
		mimic._clip = one[0] if one[0] != "sniff" else "walk"
		mimic._time = 1.6
		mimic._show()
		mimic._hide_itself(5.0)
		await wait(0.3)
		await picture("pose_" + one[0])
	mimic.visible = false
	game.building.hatches["hall_26_north"] = true
	mimic.place = Building.place("duct_26")
	mimic.x = 360.0
	mimic._hide_itself(5.0)
	mimic._spot = mimic._spot_above(level.scene_file_path, 0.0)
	mimic.state = Mimic.State.SPY
	mimic._show_face()
	check("a face at the ceiling", mimic._looks_out != null)
	game.survivor.place(800.0)
	await wait(3.0)
	await picture("pose_ceiling")
	mimic._leave_grille()
	await go("apt_2601", 1600.0)
	mimic._spot = mimic._spot_above(game.level.scene_file_path, 0.0)
	mimic._show_face()
	await wait(3.0)
	await picture("pose_grille")
	mimic._leave_grille()
	await go("duct_26", 200.0)
	mimic.x = 360.0
	mimic.facing = -1.0
	mimic.state = Mimic.State.HUNT
	mimic._clip = "walk"
	mimic._way = 30.0
	mimic._show()
	await wait(0.4)
	await picture("pose_duct")
	mimic.state = Mimic.State.AWAY
	mimic.visible = false
	game.clock.hour = 10.0
	at(1, 10.0)
	await go("roof", 1700.0)
	squad.pilot.start(Soldier.Does.AIMS)
	squad.men[0].start(Soldier.Does.AIMS)
	await wait(0.5)
	game.survivor.place(squad.pilot.x - 150.0)
	await wait(1.0)
	await picture("pose_pilot")
	print("WRONG in total: %d" % bad)
	get_tree().quit()
