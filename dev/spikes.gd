extends Node
## Development only: how long the slowest picture takes around a click on the card and around E, for the same thing.
## Run with `godot res://dev/spikes.tscn`.

const HALL := "res://scenes/hall_24_north.tscn"
## Slower than this many times the usual picture is a stall that can be felt.
const STALL := 0.12

var game: Game
var bad := 0
var _worst := 0.0
var _since := 0


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	game.mimic.comes = false
	await wait(1.0)
	for round_ in 1:
		for way: String in ["E", "right button", "right button, walking there"]:
			await _picks_up(way)
		for way: String in ["E", "right button"]:
			await _searches(way)
	await _gate()
	print("WRONG in total: ", bad)
	get_tree().quit()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	_worst = maxf(_worst, (now - _since) / 1000000.0)
	_since = now


func told(what: String) -> void:
	print("%s %s: %d ms for the slowest picture" % ["ok   " if _worst < STALL else "WRONG", what, _worst * 1000.0])
	bad += 0 if _worst < STALL else 1


func button(which: MouseButton, down: bool, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = which
	event.pressed = down
	event.position = at
	Input.parse_input_event(event)


func look_at_it(thing: Interactable) -> Vector2:
	var at: Vector2 = game.screen.to_screen(thing.global_position + thing.mark_at + thing.grab_at)
	var moved := InputEventMouseMotion.new()
	moved.position = at
	Input.parse_input_event(moved)
	return at


func _go(place: String, x: float) -> void:
	if game.level.scene_file_path != place:
		game.resume(place, x)
	game.survivor.place(x)
	game.survivor.velocity = 0.0
	await wait(1.0)


func _picks_up(way: String) -> void:
	await _go(HALL, 700.0 if "walking" in way else 752.0)
	var can := Litter.new()
	can.kind = "can"
	game.level.add_child(can)
	can.position = Vector2(760, 304)
	await _act(can, way)
	told("picking up a can with %s%s" % [way, "" if not is_instance_valid(can) else " (NOT PICKED UP)"])


func _searches(way: String) -> void:
	await _go(Game.APARTMENT, 600.0)
	var stash: Stash
	for node in game.level.get_children():
		if node is Stash and node.is_known() and not node.on_floor and node.grab.x > 0.0:
			stash = node
			break
	game.survivor.place(stash.position.x)
	await wait(0.6)
	await _act(stash, way)
	var box := game.bag_screen.searched()
	told("searching %s with %s%s" % [stash.name, way, "" if box else " (NOT OPEN)"])
	if box:
		var moved := InputEventMouseMotion.new()
		moved.position = game.bag_screen.on_screen((game.bag_screen.spots().filter(func(one: Array) -> bool: return one[2] == BagScreen.HERE)[0][3] as Rect2).get_center()) if game.bag_screen.is_known() else game.size / 2.0
		Input.parse_input_event(moved)
		await wait(1.2)
		if game.cursor._look == Cursor.Look.NONE if "_look" in game.cursor else false:
			print("WRONG the mouse cannot be seen in the box")
			bad += 1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/search_%s.png" % [OS.get_cmdline_user_args()[0], way.left(1)])
		game.bag_screen.close()
	await wait(0.6)


func _act(thing: Interactable, way: String) -> void:
	if way == "E":
		_worst = 0.0
		thing.use(game)
		await wait(1.5)
		return
	var at := look_at_it(thing)
	button(MOUSE_BUTTON_RIGHT, true, at)
	_worst = 0.0
	await wait(0.8)
	at = look_at_it(thing)
	print("      looking: %d ms, the card says %s" % [_worst * 1000.0, game.pointing.row().get("words", "nothing")])
	_worst = 0.0
	button(MOUSE_BUTTON_LEFT, true, at)
	await wait(0.1)
	button(MOUSE_BUTTON_LEFT, false, at)
	await wait(1.6)
	button(MOUSE_BUTTON_RIGHT, false, at)
	await wait(0.3)


## The locked gate: the card offers to pick it, and a line of the card can be clicked itself.
func _gate() -> void:
	game.inventory.take([Item.new("lockpick")], 0)
	await _go("res://scenes/hallway.tscn", 300.0)
	var gate: Gate
	for node in game.level.get_children():
		if node is Gate and node.locked:
			gate = node
	game.survivor.place(gate.middle() + 40.0)
	await wait(0.5)
	var at := look_at_it(gate)
	button(MOUSE_BUTTON_RIGHT, true, at)
	await wait(0.8)
	look_at_it(gate)
	await wait(0.4)
	var words := game.pointing.rows.map(func(one: Dictionary) -> String: return one.words)
	_is("the card of \"%s\" says %s" % [game.pointing.title, words], words.has("Pick the lock") and words.has("Kick"))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/gate.png" % OS.get_cmdline_user_args()[0])
	for line in [1, 0]:
		var card := game.attention.card()
		var to: Vector2 = (Vector2(card.get_center().x, card.end.y - 4.0 - (game.pointing.rows.size() - line - 0.5) * Attention.ROW)) * game.attention.scale
		var from := game._mouse
		for i in 12:
			var moved := InputEventMouseMotion.new()
			moved.position = from.lerp(to, (i + 1) / 12.0)
			Input.parse_input_event(moved)
			await wait(0.03)
		await wait(0.2)
		_is("the mouse on line %d picks it: %s" % [line, game.pointing.row().get("words", "nothing")], game.pointing.picked == line)
	button(MOUSE_BUTTON_LEFT, true, game._mouse)
	await wait(0.1)
	button(MOUSE_BUTTON_LEFT, false, game._mouse)
	await wait(1.6)
	button(MOUSE_BUTTON_RIGHT, false, game._mouse)
	_is("a click there starts on the lock", game.get_children().any(func(node: Node) -> bool: return node is Lockpick))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/lock.png" % OS.get_cmdline_user_args()[0])


func _is(what: String, right: bool) -> void:
	print("%s %s" % ["ok   " if right else "WRONG", what])
	bad += 0 if right else 1
