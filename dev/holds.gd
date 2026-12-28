extends "res://dev/police.gd"
## Development only: how the officers hold their guns, with the lights on, on floor 20. After `--`: a folder ending in "/".
## In the environment: FILM=long or FILM=pistol for pictures of a whole film, ME=1 for the survivor. Run with --fixed-fps 30.


const STARTS := 640.0
var _spot := Vector2.ZERO


## Nothing is drawn while time passes, except for the last pictures of it. Needs --fixed-fps.
func wait(seconds: float) -> void:
	RenderingServer.render_loop_enabled = false
	for i in maxi(int(seconds * 30.0) - 4, 0):
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame


func _pictures() -> void:
	_set_up()
	alife.are_still = true
	game.clock.hour = 13.0
	game.survivor.modulate.a = 0.0
	game.survivor.visible = false
	for node: Node in game.get_children():
		if node is Control and not node is PixelRenderer:
			node.modulate.a = 0.0
	alife.set_process(true)
	game.resume(_hall(), 700.0)
	for node: Node in game.level.get_children():
		if node is PixelLight and node.name.begins_with("Lamp"):
			node.switched_on = true
	game.level.set_power(OS.get_environment("DARK") == "")
	await wait(0.6)
	for one: Officer in [first, second, third]:
		one.set_light(true)
		one.facing = 1.0
	if OS.get_environment("FILM"):
		await _film(third if OS.get_environment("FILM") == "pistol" else first)
		return
	if OS.get_environment("ME"):
		await _me()
		return
	for how: Array in [["ready", Soldier.Does.STANDS], ["walk", Soldier.Does.WALKS], ["aim", Soldier.Does.AIMS]]:
		first.enter(_hall(), STARTS)
		first.start(how[1])
		first._kind = "walk"
		first._way = 12.0
		third.enter(_hall(), STARTS + 210.0)
		third.start(how[1] if how[0] != "walk" else Soldier.Does.STANDS)
		await wait(0.8)
		await _picture(folder.path_join(how[0] + ".png"))


## Walks, stops, takes aim, shoots and lets the gun down again. Run with `--fixed-fps 30`.
func _film(one: Officer) -> void:
	one.enter(_hall(), 735.0)
	one._kind = "walk"
	one.start(Soldier.Does.WALKS)
	for i in 165:
		var t := i / 30.0
		if t < 2.0:
			one.x += 62.0 / 30.0
			one._way += 62.0 / 30.0
		elif t < 2.8 or t > 4.8:
			if one.does != Soldier.Does.STANDS:
				one.start(Soldier.Does.STANDS)
		elif one.does == Soldier.Does.STANDS:
			one.start(Soldier.Does.AIMS)
		if i == 108:
			one._since_shot = 0.0
			one._blaze = 1.0
		elif i > 108:
			one._since_shot += 1.0 / 30.0
			one._blaze = maxf(0.0, one._blaze - 0.2)
		else:
			one._since_shot = 9.0
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s%s_%03d.jpg" % [folder, OS.get_environment("FILM"), i], 0.93)


## The survivor with the pistol: at the ready, and up.
func _me() -> void:
	game.survivor.visible = true
	game.survivor.modulate.a = 1.0
	game.survivor.place(700.0)
	game.inventory.pockets = [Item.new("p12:8"), null, null, null]
	await key(KEY_1, true)
	await key(KEY_1, false)
	await key(KEY_F, true)
	await key(KEY_F, false)
	await look(Vector2(1100, 330))
	await wait(0.8)
	await _picture(folder + "me_ready.png")
	await button(MOUSE_BUTTON_RIGHT, true)
	await look(Vector2(1100, 330))
	await wait(0.8)
	await _picture(folder + "me_aim.png")


func key(which: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = which
	event.physical_keycode = which
	event.pressed = down
	Input.parse_input_event(event)
	await wait(0.2)


func button(which: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = which
	event.pressed = down
	event.position = _spot
	Input.parse_input_event(event)
	await wait(0.2)


func look(spot: Vector2) -> void:
	_spot = spot
	var event := InputEventMouseMotion.new()
	event.position = spot
	event.global_position = spot
	Input.parse_input_event(event)
	await wait(0.2)
