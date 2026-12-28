extends "res://dev/screech.gd"
## Development only: a film of one screech. Run with --write-movie <file.avi> --fixed-fps 30.


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.keys_work = false
	game.help.visible = false
	seed(4)
	await wait(0.4)
	game.travel(Mimic.HALLWAY, "OutsideMyDoor")
	await wait(1.2)
	game.level.set_power(true)
	game.flashlight.on = true
	meet_at(820.0, 970.0)
	game.mimic.roused = 0.5
	await screeches(3.0)
	for i in 75:
		game.survivor.sprinting = true
		game.survivor.direction = -1.0
		await get_tree().process_frame
	get_tree().quit()
