extends "res://dev/points.gd"
## Development only: the pistol, with real keys and mouse buttons. After `--`: a folder for pictures.

var mimic: Mimic
var pistol := Item.new("p12")


func _ready() -> void:
	SaveGame.file = "user://pistol_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	mimic = game.mimic
	mimic.process_mode = Node.PROCESS_MODE_DISABLED # it stands where it is put
	await wait(0.5)
	game.clock.running = false
	game.clock.hour = 12.0
	_items()
	_places()
	await go("hallway", 700.0)
	if OS.get_cmdline_user_args(): # somewhere bright enough to see it
		await go("apt_2406", 460.0)
		await picture("p12_lies")
		await go("apt_2504", 700.0)
	game.inventory.pockets = [pistol, Item.new("bullets_45:4"), null, null]
	await _aims()
	await _shoots()
	await _walks_and_aims()
	await _points_there()
	await _reloads()
	await _old_way()
	await _steady_light()
	await _hits()
	await _leaves_other_things_alone()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func held(which: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.button_mask = (MOUSE_BUTTON_MASK_RIGHT if which == MOUSE_BUTTON_RIGHT else MOUSE_BUTTON_MASK_LEFT) if down else 0
	e.pressed = down
	e.position = game._mouse
	Input.parse_input_event(e)
	await get_tree().process_frame


func at(spot: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = game.screen.to_screen(spot)
	Input.parse_input_event(e)
	await get_tree().process_frame


func tap(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame


func pull() -> void:
	await held(MOUSE_BUTTON_LEFT, true)
	await held(MOUSE_BUTTON_LEFT, false)


func _items() -> void:
	var lot := Item.new("bullets_45:4")
	check("a lot of four", lot.count == 4 and lot.room == "" and lot.title() == "Bullets")
	check("the pistol is empty at first", pistol.rounds == 0 and "Empty." in pistol.details())
	pistol.rounds = 3
	var kept: Array = SaveGame.items_from(JSON.parse_string(JSON.stringify(SaveGame.items_of([pistol]))), 1)
	var plain: Array = SaveGame.items_from(SaveGame.items_of([pistol, lot]), 2)
	check("what is loaded is saved", plain[0].rounds == 3 and plain[1].count == 4 and kept[0] != null)
	pistol.rounds = 0
	var older := SaveGame.items_from([SaveGame.items_of([pistol])[0].merged({id = "colt45", rounds = 5}, true)], 1)
	check("a Colt from an old saved game is a P12 now", older[0] != null and older[0].id == "p12" and older[0].rounds == 5)
	var magazine := Item.new("p12_magazine:6")
	check("a magazine with six", magazine.rounds == 6 and magazine.room == "" and "Loaded: 6 of 12." in magazine.details())


func _places() -> void:
	for one: Array in Pistol.LIES:
		var path := Building.place(one[0])
		var level := (load(path) as PackedScene).instantiate() as Level
		Pistol.lay(level, path)
		var stash := level.get_node_or_null(one[1]) as Stash
		check("%s is in %s, %s" % [one[2], one[0], stash.what if stash else "nothing"], stash != null and one[2] in stash.holds)
		var door: Array = Building.ROOMS[one[0]]
		check("  and nothing in the room is in the way", not game.building.route(Building.place(door[1]), door[2], path, stash.position.x).is_empty())
		level.free()


func _aims() -> void:
	await tap(KEY_1)
	check("1 holds it ready", game.pistol.is_ready())
	await wait(0.1)
	var sheet := game.survivor.texture.get_size() / Vector2(game.survivor.hframes, game.survivor.vframes)
	check("the body with the gun has as many pictures as without", game.survivor.arms.visible and sheet == Vector2(Wardrobe.FRAME))
	check("the help line says how", game.help.text.begins_with("Pistol:") and "sprint" in game.help.text)
	if OS.get_cmdline_user_args():
		game.menu.open()
		game.menu._go(Menu.Page.KEYS)
		await get_tree().create_timer(0.3, true).timeout
		await picture("p12_keys")
		game.menu.close()
	await at(Vector2(900, 250))
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(0.7)
	check("the right button aims", game.pistol.is_aiming() and game.attention.amount == 0.0)
	await picture("p12_level")

	await at(Vector2(860, 130))
	await wait(0.4)
	check("higher", game.pistol.angle < -0.25)
	await picture("p12_up")
	await at(Vector2(500, 330))
	await wait(0.4)
	check("and round to the other side", game.survivor.facing < 0.0 and game.pistol.is_aiming())
	await picture("p12_left")
	await held(MOUSE_BUTTON_RIGHT, false)
	await wait(0.2)
	check("letting go puts it down", not game.pistol.is_busy() and game.survivor.is_free())


func _shoots() -> void:
	await at(Vector2(900, 250))
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(0.5)
	await pull()
	check("empty, it clicks", game.thought.text.begins_with("Empty.") and game.pistol._blaze == 0.0)
	await wait(0.9)
	pistol.rounds = 2
	await pull()
	check("a shot", pistol.rounds == 1 and game.pistol._blaze > 0.5)
	await pull()
	check("not twice at once", pistol.rounds == 1)
	await wait(0.1)
	await picture("p12_shot")
	await wait(0.15)
	await picture("p12_smoke")
	await wait(0.8)
	await pull()
	check("and another", pistol.rounds == 0)
	await wait(0.4)
	await held(MOUSE_BUTTON_RIGHT, false)
	await wait(0.2)
	check("the click did not walk anywhere", game._goal == null and absf(game.survivor.world_x - 700.0) < 6.0)


## Forward, back and crouched behind the raised gun. The body stays turned to the target.
func _walks_and_aims() -> void:
	var survivor := game.survivor
	await at(Vector2(survivor.world_x + 200.0, 250))
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(0.4)
	for way: Array in [[KEY_D, 1.0, "forward"], [KEY_A, -1.0, "backward"]]:
		var from := survivor.world_x
		key(way[0], true)
		for i in 12:
			await wait(0.05)
			await at(Vector2(survivor.world_x + 200.0, 250))
		check("walking %s while aiming" % way[2], (survivor.world_x - from) * way[1] > 15.0 and survivor.facing > 0.0 and game.pistol.is_aiming())
		check("  not at full speed", absf(survivor.velocity) < survivor.speed * 0.7)
		pistol.rounds = 1
		await wait(Guns.ALL.p12.again)
		await pull()
		check("  and a shot on the way", pistol.rounds == 0)
		key(way[0], false)
		await wait(0.3)
	key(KEY_CTRL, true)
	await wait(0.4)
	check("crouched as well", survivor.crouching and game.pistol.is_aiming() and survivor.arms.visible)
	key(KEY_CTRL, false)
	await wait(0.4)
	var worst := 0.0
	for i in 40: # the arms reach what they hold, wherever it points
		await at(Vector2(survivor.world_x + 160.0, 90.0 + 6.0 * i))
		var hand: Sprite2D = survivor.arms._near[2]
		worst = maxf(worst, (hand.position + Vector2.from_angle(survivor.arms.near_turn) * Arms.PALM).distance_to(survivor.arms.near))
	print("      at most %.1f pixels between hand and grip" % worst)
	check("the hand never leaves the grip", worst < 3.5)
	await held(MOUSE_BUTTON_RIGHT, false)
	await wait(0.2)
	pistol.rounds = 0


## The barrel points at the mouse, near and far, high and low.
func _points_there() -> void:
	var survivor := game.survivor
	await held(MOUSE_BUTTON_RIGHT, true)
	await at(Vector2(survivor.world_x + 60.0, 190.0))
	await wait(1.5) # until the view is back in the middle
	var worst := 0.0
	for off: Vector2 in [Vector2(120, 190), Vector2(250, 250), Vector2(300, 140), Vector2(-150, 280), Vector2(-280, 170)]:
		await at(Vector2(survivor.world_x + off.x, off.y))
		await wait(0.7)
		var from := game.pistol.muzzle()
		var to := game.screen.to_room(game._mouse) # the view has moved towards it meanwhile
		var goes := from.y + tan(game.pistol.angle) * absf(to.x - from.x)
		worst = maxf(worst, absf(goes - to.y))
	print("      at most %.1f pixels off" % worst)
	check("a shot goes where the mouse is", worst < Pistol.UNSTEADY * 1.5 + 4.0)
	await held(MOUSE_BUTTON_RIGHT, false)
	await wait(0.2)


func _reloads() -> void:
	var spare := Item.new("p12_magazine:9")
	game.inventory.pockets[2] = spare
	pistol.rounds = 2
	await tap(KEY_R)
	await wait(Guns.ALL.p12.swap.out + 0.1)
	check("R takes the magazine out", game.pistol.does == Pistol.Does.SWAPS and pistol.rounds == 2)
	await picture("p12_loads")
	key(KEY_D, true)
	await wait(0.3)
	check("also on the move", game.pistol.does == Pistol.Does.SWAPS and game.survivor.velocity > 10.0)
	key(KEY_D, false)
	await wait(Guns.ALL.p12.swap.done)
	check("the fuller one is in, the rest in the pocket", pistol.rounds == 10 and game.inventory.pockets[2].rounds == 1 and not game.pistol.is_busy())


## As it was before the arms could move: standing still.
func _old_way() -> void:
	Pistol.old_way = true
	pistol.rounds = 3
	await wait(0.4)
	check("the old way: the drawn arms are back", not game.survivor.arms.visible)
	await at(Vector2(game.survivor.world_x + 200.0, 250))
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(0.6)
	check("  it aims", game.pistol.is_aiming() and game.survivor.is_holding_out())
	await picture("p12_old_way")
	await pull()
	check("  and shoots", pistol.rounds == 2)
	await wait(0.6)
	await held(MOUSE_BUTTON_RIGHT, false)
	await wait(0.3)
	(game.inventory.pockets[2] as Item).rounds = 12
	pistol.rounds = 0
	await tap(KEY_R)
	await wait(Guns.ALL.p12.swap.done + 0.2)
	check("  and loads", pistol.rounds == 12 and not game.pistol.is_busy() and game.survivor.is_free())
	Pistol.old_way = false


## No more than three flashes in a second, each of them brighter and darker again, whatever somebody does with the button.
func _steady_light() -> void:
	pistol.rounds = 12
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(0.4)
	var changes := 0
	var rises := true
	var last := 0.0
	var most := 0.0
	var time := 0.0
	while time < 3.0:
		await held(MOUSE_BUTTON_LEFT, true)
		await held(MOUSE_BUTTON_LEFT, false)
		time += get_process_delta_time() * 2.0
		var now := game.pistol._light.energy
		most = maxf(most, now)
		if absf(now - last) > 0.001 and (now > last) != rises:
			rises = not rises
			changes += 1
		last = now
	print("      %d changes in %.1f s, at most %.2f bright" % [changes, time, most])
	check("the light never flickers", changes / 2.0 / time <= 3.0 and most < 0.5)
	await held(MOUSE_BUTTON_RIGHT, false)
	await wait(0.2)


func _hits() -> void:
	await go("hallway", 700.0)
	mimic.settle()
	mimic.place = Building.place("hallway")
	mimic.x = 1000.0
	mimic.state = Mimic.State.ROAM
	pistol.rounds = 6
	await at(Vector2(1000, 250))
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(1.4)
	var from := game.pistol.muzzle()
	check("a steady aim is on it", game.pistol.would_hit(from, game.pistol.angle) is Mimic)
	check("over its head is a miss", game.pistol.would_hit(from, -0.45) is not Mimic)
	mimic.x = 500.0
	check("behind the back too", game.pistol.would_hit(from, 0.0) is not Mimic)
	mimic.x = 1000.0
	await pull()
	await wait(0.2) # until the bullet is there
	print("      after the shot: %s at %d" % [Mimic.State.keys()[mimic.state], mimic.x])
	check("it is hurt and lives", mimic.wounds > 0.0 and mimic.state != Mimic.State.AWAY)
	mimic.settle()
	mimic.place = Building.place("hall_24_east")
	mimic.x = 400.0
	mimic.state = Mimic.State.ROAM
	mimic._angry_at_men = 0.0 # be_shot blames the soldiers for now, and then it hears nothing
	mimic.heard_in = ""
	await wait(0.9)
	await at(Vector2(900, 100))
	await pull()
	print("      a floor below: %s, heard it in %s" % [Mimic.State.keys()[mimic.state], Building.short(mimic.heard_in)])
	check("a shot is heard a floor below", mimic.state != Mimic.State.ROAM and mimic.heard_in == Building.place("hallway"))
	await wait(0.4)
	await held(MOUSE_BUTTON_RIGHT, false)
	mimic.settle()
	await wait(0.2)


func _leaves_other_things_alone() -> void:
	await tap(KEY_1)
	check("1 again puts it away", not game.pistol.is_ready())
	await wait(0.1)
	check("and the help line is the old one", game.help.text.begins_with("A / D"))
	await at(Vector2(900, 250))
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(0.6)
	check("then the right button looks closely again", game.attention.amount > 0.0 and not game.pistol.is_busy())
	await held(MOUSE_BUTTON_RIGHT, false)
