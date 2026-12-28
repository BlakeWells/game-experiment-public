extends "res://dev/friendly_fire.gd"
## Development only: locks of gates that are shot off. See Gate.be_shot.
## After `--`: a part to run only that, or a folder for pictures.

const LOCK_PARTS := ["guns", "aims", "list", "others", "chain", "kept"]


func _ready() -> void:
	SaveGame.file = "user://shot_locks_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		one.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in LOCK_PARTS:
		if what == "" or what == part:
			await call("_lock_" + part)
	if what and not what in LOCK_PARTS:
		await _lock_shots(what)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## The bullets fly although the squad, which moves them, stands still.
func _process(delta: float) -> void:
	if game and game.is_processing():
		game.bullets.update(delta)


func _at_gate(room: String, gate: String, off: float) -> Gate:
	var place := Building.place(room)
	if game.level.scene_file_path != place:
		game.resume(place, 300.0)
		await wait(0.3)
	var one := game.level.get_node(gate) as Gate
	one.locked = true
	one.broken = false
	one.is_open = false
	one.amount = 0.0
	one._shot_up = 0.0
	game.survivor.world_x = one.middle() + off
	mimic.state = Mimic.State.AWAY
	return one


func _gun(id: String, rounds := 8) -> void:
	var item := Item.new(id)
	item.rounds = rounds
	game.inventory.pockets[0] = item
	game.throwing.ready_up(item)


func _till(what: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if what.call():
			return true
		await get_tree().process_frame
	return what.call()


## How many shots until it is open.
func _shoot_at(gate: Gate, id: String) -> int:
	_gun(id, 12)
	game.pistol.opens = gate
	game.pistol._opens_for = 0.0
	await _till(func() -> bool: return not gate.locked, 6.0)
	game.pistol.opens = null
	return 12 - game.throwing.item.rounds


func _lock_guns() -> void:
	for off: float in [-40.0, -110.0, 70.0]:
		for id: String in ["p12", "mp5", "shotgun"]:
			var gate: Gate = await _at_gate("hall_23_west", "SecurityGate1", off)
			var shots := await _shoot_at(gate, id)
			print("      %s from %d pixels: %d shots" % [id, off, shots])
			check("the %s opens it from %d pixels" % [id, off], not gate.locked and gate.broken and gate.is_open)
			if off == -40.0: # from further away some miss
				check("and not with more than it says", shots <= Pistol.shots_for_lock(game.throwing.item) + 1)
			await wait(0.4)
			check("nothing can be locked there any more", gate.prompt() == "" and not gate.is_known() and not gate.stops_mimics() and not gate.is_blocking())


func _lock_aims() -> void:
	var gate: Gate = await _at_gate("hall_23_west", "SecurityGate1", -110.0)
	_gun("p12", 12)
	await wait(0.6)
	game.set_process(false)
	game.pistol.kind = Guns.ALL.p12
	_point()
	var line := game.bullets.line
	var at := gate.lock_box().get_center()
	game.aim = at
	game.pistol.angle = atan2(at.y - game.pistol.muzzle().y, at.x - game.pistol.muzzle().x)
	check("the mouse on the lock marks it", line.would_hit() == gate)
	game.pistol._since_shot = 9.0
	game.pistol._for = 9.0
	game.pistol.shoot()
	_fly()
	check("one bullet of the pistol is not enough", gate.locked and gate._shot_up > 0.3)
	game.aim = at + Vector2(100, -30)
	check("past the lock it goes through the bars", line.would_hit() == null)
	for i in 6:
		game.pistol._since_shot = 9.0
		game.pistol._for = 9.0
		game.pistol.shoot()
		_fly()
	check("and does nothing to it", gate.locked and gate._shot_up < 0.4)
	game.aim = at
	mimic.place = game.level.scene_file_path
	mimic.x = gate.middle() + 90.0
	mimic.turned = 1.0
	mimic.state = Mimic.State.ROAM
	if game.findings._makes_out(mimic.x):
		check("with the Mimic right behind it the shot is for the Mimic", line.would_hit() == mimic)
	mimic.state = Mimic.State.AWAY
	_lower()
	game.set_process(true)


func _lock_list() -> void:
	var gate: Gate = await _at_gate("hall_23_west", "SecurityGate1", -45.0)
	var row := func() -> Array: return game.actions.rows_for(null, [gate] as Array[Interactable]).filter(func(one: Array) -> bool: return one[0] == "Shoot the lock")
	game.inventory.pockets[0] = null
	game.throwing.ready_up(null)
	check("without a gun there is no such choice", row.call().is_empty())
	_gun("p12", 0)
	check("nor with an empty one", row.call().is_empty())
	_gun("p12", 7)
	game.throwing.ready_up(null)
	check("with one in the pocket there is: %s" % [row.call().map(func(one: Array) -> String: return one[1])], row.call().size() == 1)
	row.call()[0][2].call()
	await _till(func() -> bool: return not gate.locked, 8.0)
	check("it takes the gun out and shoots until it is open (%d left)" % game.throwing.item.rounds, gate.broken and game.throwing.item.rounds in [3, 4])
	await wait(0.4)
	check("then the gun comes down", not game.pistol.is_aiming() and game.pistol.opens == null)
	check("and the choice is gone", row.call().is_empty())
	gate = await _at_gate("hall_23_west", "SecurityGate1", -45.0)
	_gun("p12", 1)
	game.pistol.shoot_open(gate)
	await wait(2.5)
	check("with one bullet it stays shut and he stops: %s" % game.said[-1], gate.locked and game.pistol.opens == null and "still holds" in game.said[-1])


func _lock_others() -> void:
	var gate: Gate = await _at_gate("hallway", "Gate", 60.0)
	await _shoot_at(gate, "p12")
	check("the plain gate on 25 as well", gate.broken)
	gate = await _at_gate("escape_25", "EscapeGate", -50.0)
	check("not the steel gate of the fire escape, which has no gap in its lock", not gate.can_be_shot())


func _lock_chain() -> void:
	game.building.chained = true
	var gate: Gate = await _at_gate("stairs_25", "ChainGate", 60.0)
	game.building.chained = true
	await _shoot_at(gate, "p12")
	await wait(0.2)
	check("the padlock on the chain opens the stairs", not gate.locked and not game.building.chained)


func _lock_kept() -> void:
	var gate: Gate = await _at_gate("hall_23_west", "SecurityGate1", -60.0)
	await _shoot_at(gate, "shotgun")
	var kept := SaveGame._keep(gate)
	check("a broken lock is saved: %s" % kept, kept.broken and not kept.locked and kept.is_open)


func _lock_shots(where: String) -> void:
	DirAccess.make_dir_recursive_absolute(where)
	var gate: Gate = await _at_gate("hall_23_west", "SecurityGate1", -90.0)
	_gun("p12", 12)
	await wait(0.6)
	var hold := func(yes: bool) -> void:
		var at := _to_screen(gate.lock_box().get_center())
		var move := InputEventMouseMotion.new()
		move.position = at
		move.global_position = at
		Input.parse_input_event(move)
		for button in [MOUSE_BUTTON_RIGHT]:
			var press := InputEventMouseButton.new()
			press.button_index = button
			press.pressed = yes
			press.position = at
			press.global_position = at
			Input.parse_input_event(press)
	hold.call(true)
	await wait(1.0)
	hold.call(true)
	await wait(0.3)
	check("marked with the real mouse", _marked() == gate)
	await _save(where, "1_aimed")
	for i in 4:
		for yes: bool in [true, false]:
			var press := InputEventMouseButton.new()
			press.button_index = MOUSE_BUTTON_LEFT
			press.pressed = yes
			press.position = _to_screen(gate.lock_box().get_center())
			press.global_position = press.position
			Input.parse_input_event(press)
			await wait(0.05)
		await wait(0.8)
		if i == 0:
			await _save(where, "2_one_shot")
	check("and shot open with it", gate.broken)
	hold.call(false)
	await wait(0.3)
	await _save(where, "3_open")


func _save(where: String, to: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(where.path_join(to + ".png"))
