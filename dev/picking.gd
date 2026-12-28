extends "res://dev/points.gd"
## Development only: the gate of the hall, picked the way it is played, with the mouse alone or with E. After `--`: a
## folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://picking_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	await wait(0.5)
	for way: String in ["right button held", "click only", "E"]:
		await _pick(way)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func button(which: MouseButton, down: bool, at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.pressed = down
	e.position = at
	Input.parse_input_event(e)
	await wait(0.05)


func move(at: Vector2, by := Vector2.ZERO) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.relative = by
	Input.parse_input_event(e)
	await get_tree().process_frame


func panel() -> Lockpick:
	for node in game.get_children():
		if node is Lockpick and not node.is_queued_for_deletion():
			return node
	return null


func _pick(way: String) -> void:
	game.inventory.hands = [Item.new("lockpick"), null]
	await go("hallway", 900.0)
	var gate := game.level.get_node("Gate") as Gate
	gate.locked = true
	gate.is_open = false
	gate.lock.pins_set = 0
	game.building.chained = true
	var side := 1.0 if gate.position.x < 800.0 else -1.0
	game.survivor.place(gate.position.x + side * 40.0)
	await wait(0.6)
	var spot := gate.global_position + gate.mark_at
	var at: Vector2 = game.screen.to_screen(spot)
	await move(at)
	if way == "right button held":
		await button(MOUSE_BUTTON_RIGHT, true, at)
	await wait(0.8)
	await move(game.screen.to_screen(spot))
	await wait(0.2)
	print("      %s: %s, picked %d, %s" % [way, words(), game.pointing.picked, game.pointing.title])
	if way == "E":
		var e := InputEventKey.new()
		e.physical_keycode = KEY_E
		e.pressed = true
		Input.parse_input_event(e)
	else:
		await button(MOUSE_BUTTON_LEFT, true, at)
		await button(MOUSE_BUTTON_LEFT, false, at)
	await wait(1.3)
	check("%s: the picking starts" % way, panel() != null)
	if panel() == null:
		await button(MOUSE_BUTTON_RIGHT, false, at)
		return
	await picture("pick_start")
	var done := 0
	for i in 1500:
		var pick := panel()
		if pick == null:
			break
		if pick._lock.pins_set > done:
			done = pick._lock.pins_set
			await picture("pick_one")
		var off: float = pick._lock.sets_at[pick._lock.pins_set] - pick.tip()
		if pick.is_warm() and i % 20 == 0 and way == "click only":
			await picture("pick_warm")
		if absf(off) > 0.02:
			await move(at, Vector2(0, -signf(off) * 2.0))
		else:
			await get_tree().process_frame
	await wait(0.3)
	check("%s: the mouse alone opens it" % way, not gate.locked)
	await button(MOUSE_BUTTON_RIGHT, false, at)
