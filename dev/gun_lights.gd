extends "res://dev/police.gd"
## Development only: the lights on guns: the switch, batteries, what they do to the Mimic and who sees them.


func _ready() -> void:
	SaveGame.file = "user://gun_lights_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	for node: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		node.set_process(false)
	_clear_all()
	post = Building.place(Police.post())
	game.resume(_hall(), 700.0)
	await wait(0.4)
	await _mine()
	await _theirs()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _mine() -> void:
	var survivor := game.survivor
	survivor.facing = 1.0
	var gun := Item.new("p12:8")
	var torch := Item.new("flashlight")
	game.inventory.worn[Item.SLOTS.find("shoulder")] = null
	game.inventory.hands = [null, null]
	game.inventory.pockets = [gun, null, null, null]
	await wait(0.3)
	game._switch_flashlight()
	check("no light without anything that has one", not game.flashlight.on)
	await _one()
	check("the pistol is in the hands", game.pistol.hands.has_lamp())
	game._switch_flashlight()
	await wait(0.3)
	check("F: its light is on, from the gun", game.flashlight.on and game.flashlight.from_gun)
	check("  it sits at the gun, not on the shoulder", game.flashlight.at.x > survivor.world_x + 15.0)
	check("  whoever looks sees it", game.exposure() == 1.0)
	var had := gun.charge
	await wait(0.5)
	check("  it takes from the batteries", gun.charge < had)
	mimic.settle()
	mimic.place = game.level.scene_file_path
	mimic.x = survivor.world_x + 120.0
	mimic.state = Mimic.State.LISTEN
	check("the Mimic ahead is in the light", mimic.light_on_it() == 1.0)
	mimic.x = survivor.world_x - 120.0
	check("  and behind me it is not", mimic.light_on_it() < 1.0)
	mimic.state = Mimic.State.AWAY
	await _one()
	check("without the gun it is off", not game.flashlight.on)
	game.inventory.worn[Item.SLOTS.find("shoulder")] = torch
	game._switch_flashlight()
	await wait(0.3)
	check("the one on the shoulder as before", game.flashlight.on and not game.flashlight.from_gun)
	await _one()
	check("the gun in the hands takes over", game.flashlight.on and game.flashlight.from_gun)
	gun.charge = 0.0
	await wait(0.3)
	check("empty: the shoulder shines again", game.flashlight.on and not game.flashlight.from_gun)
	torch.charge = 0.0
	await wait(0.3)
	check("both empty: dark", not game.flashlight.on)
	await _one()


## Takes what is in the first pocket, or puts it away again.
func _one() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_1
		event.pressed = down
		Input.parse_input_event(event)
		await wait(0.1)
	await wait(0.7)


func _theirs() -> void:
	_set_up()
	alife.are_still = true
	alife.set_process(true)
	game.flashlight.on = false
	for one: Officer in [first, third]:
		one.enter(_hall(), 760.0)
		one.facing = 1.0
		one.start(Soldier.Does.STANDS)
		one.set_light(true)
	await wait(0.6)
	for one: Officer in [first, third]:
		var called := "%s with the %s" % [one.called, one.data.gun]
		check("%s has the light on, on the gun" % called, one._arms != null and one._arms.visible and one._arms.lamp._beam.current_energy() > 0.5)
	it_at(Police.post(), 0.0) # the violet lamps at the door count on their own
	mimic.place = _hall()
	mimic.x = 900.0
	third.set_light(false)
	for one: Officer in [first, third]: # they look at each other now and then
		one.facing = 1.0
	check("carried level at the waist, it already weakens the Mimic", mimic._lamps_on_it() == 1.0)
	check("  and lights the hall ahead, not behind them", alife.light_at(_hall(), 900.0) == 1.0 and first.light_on(first.x - 100.0) == 0.0)
	first.start(Soldier.Does.AIMS)
	check("aimed at the Mimic, it weakens it", mimic._lamps_on_it() == 1.0)
	check("  and others see by it", alife.light_at(_hall(), 900.0) == 1.0)
	first.start(Soldier.Does.STANDS)
	third.set_light(true)
	first.set_light(false)
	check("the pistol points ahead, so its light counts on the way too", mimic._lamps_on_it() == 1.0)
	third.set_light(false)
	await wait(0.6)
	check("light off: the pistol is in the holster again", not third._arms.visible)
	mimic.state = Mimic.State.AWAY
