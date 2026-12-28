extends "res://dev/police.gd"
## Development only: an officer shoots the lock out of a door, as pictures. Give a folder ending in "/", with --fixed-fps 30 in a
## window. In the environment: ROOM (2404 or 2401), WHO (index in the roster), STILLS=1 for a few moments only.

const FPS := 30.0


func _pictures() -> void:
	await _set_up()
	var room: String = "apt_" + (OS.get_environment("ROOM") if OS.has_environment("ROOM") else "2404")
	var hall := Building.place(Building.ROOMS[room][1])
	game.resume(hall, Building.ROOMS[room][2] + 60.0)
	game.level.set_power(true)
	for node: Node in game.level.get_children():
		if node is PixelLight and node.name.begins_with("Lamp"):
			node.switched_on = true
	game.survivor.visible = false
	game.survivor.process_mode = Node.PROCESS_MODE_DISABLED
	var door := DoorPass.door_to(game.level, Building.place(room), Building.ROOMS[room][2])
	var one := first
	for other: Officer in [second, third]:
		other.enter(post, 500.0)
	one.enter(hall, DoorBreach.stand(door))
	one.start(Soldier.Does.STANDS)
	one.set_process(false)
	one.facing = -1.0
	await wait(0.8)
	for node: Node in game.level.get_children():
		if node is Interactable:
			node.reach = 0.0 # no hints in the picture
	var breach := DoorBreach.new(game, game.level, door, Building.place(room), Building.is_metal(room), -1.0)
	one.gun_light_on = true
	game.label.modulate.a = 0.0
	for i in 40:
		one.show_himself(1.0 / FPS)
	one.breaching = breach
	var number := 0
	for i in int((BreachLook.lasts(breach.shots) + 1.4) * FPS):
		if i > int(0.4 * FPS) and not breach.is_over():
			if breach.live(1.0 / FPS) == "shot":
				one._blaze = 1.0
		one._blaze = move_toward(one._blaze, 0.0, 1.6 / FPS)
		if breach.is_over() and one.breaching:
			one.breaching = null
			one.x -= BreachLook.STEPS_IN
		one.show_himself(1.0 / FPS)
		for node: Node in get_tree().get_nodes_in_group("alive"): # nobody looks on in here
			if one.is_ancestor_of(node):
				node.remove_from_group("alive")
				node.self_modulate.a = 1.0
				node.modulate.a = 1.0
		await RenderingServer.frame_post_draw
		if not OS.has_environment("STILLS") or i % 5 == 0:
			get_viewport().get_texture().get_image().save_jpg("%s%03d.jpg" % [folder, number], 0.93)
			number += 1
