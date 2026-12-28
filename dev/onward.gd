extends "res://dev/points.gd"
## Development only: E goes on by itself. What was done once makes room for what is left at the same thing, then for the
## next thing nearby. What can be switched stays. After `--`: a folder for pictures.

var s: Survivor
var body: Corpse
var switch: LightSwitch


func _ready() -> void:
	SaveGame.file = "user://onward_test.save"
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	game.help.visible = false
	game.clock.running = false
	s = game.survivor
	for hall: String in game.building.plugs:
		game.building.plugs[hall] = true
	await _hall()
	for with_mouse: bool in [false, true]:
		await _body(with_mouse)
	await _drawer()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _hall() -> void:
	game._enter(Mimic.HALLWAY, "OutsideMyDoor")
	game.level.set_power(true)
	await wait(0.3)


## A body and a switch in an empty stretch of the hall, and nothing else in reach.
func _body(with_mouse: bool) -> void:
	print("      with the mouse" if with_mouse else "      with the keys")
	var x := 700.0
	for node in game.level.get_children():
		if node is Interactable:
			node.reach = 0.0
	body = Corpse.new()
	body.fresh = true
	body.position = Vector2(x, 316)
	body.items[0] = Item.new("bandage")
	game.level.add_child(body)
	switch = LightSwitch.new()
	switch.position = Vector2(x + 26.0, 230)
	var lamp := PixelLight.new()
	lamp.name = "Lamp"
	switch.add_child(lamp)
	switch.lights = [^"Lamp"] as Array[NodePath]
	game.level.add_child(switch)
	lamp.switched_on = false
	s.place(x + 4.0)
	s.facing = 1.0
	game._mouse_rests = INF
	await _still(with_mouse)
	check("first its pockets: %s" % [_label()], _label()[0] == "Search the pockets")
	await picture("onward_pockets_%s" % with_mouse)
	await _e(with_mouse)
	check("E searches them", game.bag_screen.visible and game.bag_screen.searched() == body)
	await wait(3.0)
	await _tap()
	await _still(with_mouse)
	check("as long as something is in there it stays: %s" % [_label()], _label()[0] == "Search the pockets")
	body.items.fill(null)
	await wait(0.6)
	await _still(with_mouse)
	check("emptied, the next thing comes: %s" % [_label()], _label()[0] == switch.prompt())
	await picture("onward_next_%s" % with_mouse)
	var was := switch.prompt()
	await _e(with_mouse)
	check("which E does: %s" % switch.prompt(), switch.prompt() != was)
	check("and stays there: %s" % [_label()], _label()[0] == switch.prompt())
	await _e(with_mouse)
	check("so that a second time undoes it", switch.prompt() == was)
	if with_mouse:
		check("the body is still in the list: %s" % [words()], "Look at the body" in words() and "Search the pockets" in words())
		await look_at(body.global_position, 0.6)
		check("and looking closely is about it alone: %s" % [words()], not game.pointing.rows.any(func(one: Dictionary) -> bool: return one.thing == switch))
		right_mouse(false)
		await wait(0.3)
	# Hurried presses right after the last useful thing do nothing.
	var lone := LookAt.new()
	lone.lines = PackedStringArray(["That is all."])
	lone.position = Vector2(x + 4.0, 250)
	game.level.add_child(lone)
	body.queue_free()
	game._chosen = null
	game._mouse_rests = INF
	await wait(0.1)
	check("something to look at: %s" % game._selected().name, game._selected() == lone)
	was = switch.prompt()
	game.use_nearest()
	game.use_nearest()
	check("a hurried second press does not reach the next thing", switch.prompt() == was and lone.is_done())
	await wait(0.6)
	check("a calm one does", game._selected() == switch)
	lone.queue_free()
	switch.queue_free()
	await wait(0.1)


func _drawer() -> void:
	await go("office_apartment", 560.0)
	var drawer: Stash
	for node in game.level.get_children():
		if node is Stash and not node.on_floor and not node.by_mouse_only and node.reach > 0.0:
			drawer = node
	drawer.items.fill(null)
	drawer.set_meta("seen", true)
	s.place(drawer.global_position.x)
	await point_at(drawer.global_position + drawer.mark_at + drawer.grab_at, 0.5)
	check("coming back to an empty drawer with the mouse still opens it: %s" % [words()], game.pointing.thing == drawer and game.pointing.row().thing == drawer)


func _label() -> Array:
	return game.label._lines.map(func(line: Array) -> String: return line[1]) if game.label.visible else [""]


func _still(with_mouse: bool) -> void:
	if with_mouse:
		await point_at(body.global_position + body.mark_at, 0.4)
	else:
		game._mouse_rests = INF
		await wait(0.3)


func _tap() -> void:
	key(KEY_E, true)
	await wait(0.08)
	key(KEY_E, false)
	await wait(0.1)


func _e(with_mouse: bool) -> void:
	await wait(0.5)
	await _tap()
	if not game.bag_screen.visible:
		await _still(with_mouse)
