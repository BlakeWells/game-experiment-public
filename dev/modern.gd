extends "res://dev/belongings.gd"
## Development only: the modern set and the glowing pieces where they stand in the building: with the lamps on, and in the dark
## with a flashlight. Lamps, signs, mirrors and storage work. After `--`: a folder, and which of SEEN if not all.

const SEEN := {
	"students": ["flat_students", 610.0], "gamer": ["flat_gamer", 700.0], "guard": ["flat_guard", 800.0], "rental": ["flat_rental", 420.0],
	"laundry": ["laundry_22", 360.0], "drinks": ["vending_22", 230.0], "machines": ["machine_22", 500.0], "exit": ["storage_24", 640.0], "stairs": ["stairs_24", 600.0], "board": ["hall_25_south", 1040.0],
	"hacker": ["flat_hacker", 1660.0], "bar": ["apt_2603", 1330.0], "noodles": ["flat_chef", 840.0], "moon": ["flat_family", 1310.0], "tools": ["maintenance_23", 1090.0],
	"alarm": ["apt_2601", 1690.0],
	"pilot": ["flat_pilot", 860.0], "study": ["apt_2601_up", 1380.0], "gym": ["apt_2602", 460.0], "bedroom": ["apt_2606", 160.0], "family": ["flat_family", 1580.0],
}


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.keys_work = false
	await wait(0.4)
	game.clock.running = false
	for one: Node in [game.squad, game.flight, game.factions, game.mimic, game.alife]:
		one.set_process(false)
	for floor_number: int in game.building.live:
		game.building.live[floor_number] = true
	for hall: String in game.building.plugs:
		game.building.plugs[hall] = true
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	var only := OS.get_cmdline_user_args().slice(1)
	for called: String in SEEN:
		if only and not called in only:
			continue
		game._show(Building.place(SEEN[called][0]))
		game.survivor.place(SEEN[called][1])
		game.clock.hour = 22.0
		_works(called)
		if called == "alarm":
			game.alarms.ringing["apt_2601"] = Alarms.RINGS
			await wait(0.3)
			var panel := game.level.get_node("AlarmPanel") as AlarmPanel
			check("alarm: a red light swells while it rings", panel._light.switched_on and panel._light.pulse >= PixelLight.SWELLS_IN)
		await _shot(called + "_lamps", true)
		await _shot(called + "_dark", false)
	print("%d WRONG in total: %d" % [bad, bad])
	get_tree().quit()


## Every switch on a lamp or a sign turns its own light, and its lit picture goes with it.
func _works(called: String) -> void:
	for node in game.level.get_children():
		if node is LightSwitch and not node.on_wall and str(node.name).begins_with("Modern"):
			var light := node.get_node(node.lights[0]) as PixelLight
			var was := light.switched_on
			light.powered = true
			node.use(game)
			check("%s: the %s can be switched" % [called, node.what], light.switched_on != was and node.seen_as() != "")
			light.switched_on = true
		elif node is Stash and str(node.name).begins_with("Modern"):
			check("%s: one can look into the %s" % [called, node.what], node.prompt() != "")


func _shot(file: String, lamps: bool) -> void:
	for light: PixelLight in game.level.find_children("*", "PixelLight", true, false):
		if light.kind == PixelLight.Kind.LAMP:
			light.switched_on = lamps
	game.flashlight.on = not lamps
	game.thought.self_modulate.a = 0.0
	await wait(1.0)
	await picture(file)
