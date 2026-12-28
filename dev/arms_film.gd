extends "res://dev/points.gd"
## Development only: a film of holding, aiming on the move, shooting and changing the magazine. Run with
## `--write-movie <file.avi> --fixed-fps 30`. After `--`: "mp5" or "shotgun" for that gun, "old" for the old way, or a folder for single pictures.

var _folder := ""
var _number := 0
## Seconds that each shot is held down.
var _pulls := 0.0
## Seconds after it for the pump.
var _rests := 0.0


func _ready() -> void:
	SaveGame.file = "user://arms_film.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	var words := OS.get_cmdline_user_args()
	Pistol.old_way = "old" in words
	for word in words:
		_folder = word if word.contains("/") else _folder
	await wait(0.4)
	game.clock.running = false
	await go("apt_2504", 560.0)
	var gun := Item.new("mp5:24" if "mp5" in words else "shotgun:4" if "shotgun" in words else "p12:3")
	_pulls = 0.55 if "mp5" in words else 0.0
	_rests = 0.5 if "shotgun" in words else 0.0
	game.inventory.pockets = [gun, Item.new("mp5_magazine:30" if "mp5" in words else "shells_12:3" if "shotgun" in words else "p12_magazine:12"), Item.new("bullets_45:3"), null]
	await key(KEY_1, true)
	await key(KEY_1, false)
	await look(Vector2(900, 230))
	await wait(0.6)
	await shot("ready")
	await key(KEY_D, true)
	await wait(0.7)
	await shot("ready_walks")
	await key(KEY_SHIFT, true)
	await wait(0.7)
	await shot("ready_runs")
	await key(KEY_SHIFT, false)
	await key(KEY_D, false)
	await wait(0.5)
	await button(MOUSE_BUTTON_RIGHT, true)
	await look(Vector2(game.survivor.world_x + 300, 250))
	await wait(0.6)
	await shot("aims")
	await key(KEY_A, true)
	await wait(0.5)
	await shot("aims_back")
	await fire("aims_back_shot")
	await wait(0.6)
	await fire("shot_2")
	await key(KEY_A, false)
	await key(KEY_D, true)
	for i in 30:
		await look(Vector2(game.survivor.world_x + 260, 250 - 5.0 * i), false)
	await shot("aims_up")
	for i in 30:
		await look(Vector2(game.survivor.world_x + 220, 100 + 8.0 * i), false)
	await shot("aims_down")
	await key(KEY_D, false)
	await look(Vector2(game.survivor.world_x - 300, 220))
	await wait(0.12)
	await shot("swings_round")
	await wait(0.5)
	await fire("left_shot")
	await wait(0.5)
	await fire("empty")
	await button(MOUSE_BUTTON_RIGHT, false)
	await key(KEY_R, true)
	await key(KEY_R, false)
	for i in 9:
		await wait(0.2)
		await shot("reload_%d" % i)
	await key(KEY_CTRL, true)
	await wait(0.8)
	await shot("low")
	await button(MOUSE_BUTTON_RIGHT, true)
	await key(KEY_A, true)
	await wait(0.8)
	await shot("low_aims")
	await fire("low_shot")
	await key(KEY_A, false)
	await key(KEY_CTRL, false)
	await wait(0.6)
	await button(MOUSE_BUTTON_RIGHT, false)
	await wait(0.5)
	get_tree().quit()


func fire(called: String) -> void:
	await button(MOUSE_BUTTON_LEFT, true)
	if _pulls > 0.0:
		await wait(_pulls)
	await shot(called)
	await button(MOUSE_BUTTON_LEFT, false)
	await get_tree().process_frame
	if _rests > 0.0:
		await wait(_rests)
		await shot(called + "_pumps")


func button(which: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.button_mask = (MOUSE_BUTTON_MASK_RIGHT if which == MOUSE_BUTTON_RIGHT else MOUSE_BUTTON_MASK_LEFT) if down else 0
	e.pressed = down
	e.position = game._mouse
	Input.parse_input_event(e)
	await get_tree().process_frame


func key(which: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = which
	e.pressed = down
	Input.parse_input_event(e)
	await get_tree().process_frame


func look(spot: Vector2, _still := true) -> void:
	var e := InputEventMouseMotion.new()
	e.position = game.screen.to_screen(spot)
	Input.parse_input_event(e)
	await get_tree().process_frame


## The part around the survivor, three times as large.
func shot(called: String) -> void:
	if _folder == "":
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var middle := game.screen.to_screen(game.survivor.position)
	var part := image.get_region(Rect2i(Vector2i(middle) - Vector2i(170, 170), Vector2i(340, 330)))
	part.save_png("%s/%02d_%s.png" % [_folder, _number, called])
	_number += 1
