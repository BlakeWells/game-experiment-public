extends "res://dev/gun_lights.gd"
## Development only: the light on the player's gun in a dark hall, without and with what the walls throw back, and the
## flashlight on the shoulder beside it. After `--`: a folder for pictures.


func _mine() -> void:
	for hall: Array in [["hall_20_west", 900.0], ["hall_25_south", 900.0]]:
		await _in(hall[0], hall[1])


func _in(hall: String, x: float) -> void:
	game.resume(Building.place(hall), x)
	game.building.live[int(hall.get_slice("_", 1))] = false
	game.inventory.worn[Item.SLOTS.find("shoulder")] = null
	game.inventory.hands = [null, null]
	game.inventory.pockets = [Item.new("p12:8"), null, null, null]
	game.survivor.facing = -1.0
	await wait(0.4)
	await _one()
	game._switch_flashlight()
	await wait(1.2)
	_mouse(InputEventMouseMotion.new())
	await wait(0.1)
	_mouse(InputEventMouseButton.new())
	await wait(0.8)
	var beam: PixelLight = game.pistol.hands._lamp._beam
	check("only the eye gets more light", beam.lights_up() == Vector2(1.0, 0.0))
	for much: float in [0.0, GunLamp.BOUNCES]:
		beam.halo = much
		await wait(0.2)
		await picture("%s_%s" % [hall, "after" if much else "before"])
	_mouse(InputEventMouseButton.new(), false)
	await wait(0.5)
	await _one()
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	game._switch_flashlight()
	await wait(1.2)
	await picture(hall + "_shoulder")
	game._switch_flashlight()


## Level ahead, with the right button for aiming.
func _mouse(event: InputEventMouse, down := true) -> void:
	event.position = Vector2(100, 390)
	event.global_position = event.position
	if event is InputEventMouseButton:
		event.button_index = MOUSE_BUTTON_RIGHT
		event.pressed = down
	event.button_mask = MOUSE_BUTTON_MASK_RIGHT if down and event is InputEventMouseButton else 0
	Input.parse_input_event(event)


func _theirs() -> void:
	pass
