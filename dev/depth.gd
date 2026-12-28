extends Node
## Development only: checks that the dark shapes close to the camera never cover a door, the survivor or what
## they stand at, and saves pictures in the folder that follows after `--`.
var game: Game
var bad := 0


func check(what: String, ok: bool) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1


func stand(x: float) -> void:
	game.survivor.place(x)
	game.screen._follow = INF
	await get_tree().process_frame
	await get_tree().process_frame


func picture(file: String) -> void:
	if OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], file])


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	game.clock.running = false
	game.clock.hour = 21.5
	game.help.visible = false
	var near := game.foreground
	for place: String in ["hallway", "office_apartment"]:
		game.resume("res://scenes/%s.tscn" % place, 700.0)
		game.level.set_power(true)
		var view := Vector2(game.screen.view_size())
		var things: Array[Interactable] = []
		for thing: Interactable in get_tree().get_nodes_in_group("interactables"):
			if thing.reach > 0.0:
				things.append(thing)
		var covered := {}
		for thing in things:
			var spot := thing.global_position + thing.mark_at
			await stand(clampf(thing.global_position.x, game.level.walk_from, game.level.walk_to))
			var body := Rect2(game.survivor.world_x - 22.0, 185, 44, 120)
			for box in near.covers():
				if box.has_point(spot) or box.intersects(body):
					covered[thing.name] = box
		check("%s: nothing covers the survivor or what they stand at %s" % [place, covered], covered.is_empty())
		var doors := things.filter(func(thing: Interactable) -> bool: return thing is RoomDoor or thing is SideDoor or thing is BalconyDoor or "Door" in thing.name or thing.name in ["LookLift", "LookStairs"])
		var over_doors := {}
		var steps := 0
		var several := 0
		var none := 0
		var x := game.level.walk_from
		while x < game.level.walk_to:
			await stand(x)
			var from := game.screen.to_room(game.screen.position).x
			var shown := near.covers().filter(func(box: Rect2) -> bool: return box.end.x > from + 6.0 and box.position.x < from + view.x - 6.0)
			steps += 1
			several += 1 if shown.size() > 1 else 0
			none += 1 if shown.is_empty() else 0
			for box: Rect2 in shown:
				for door: Interactable in doors:
					var at := door.global_position.x
					if box.intersects(Rect2(at - 28.0, 150, 56, 140)):
						over_doors[door.name] = true
			x += 24.0
		check("%s: never in front of a door on the way past %s" % [place, over_doors.keys()], over_doors.is_empty())
		check("%s: mostly one at a time (%d%% several, %d%% none)" % [place, 100 * several / steps, 100 * none / steps], several * 4 < steps)
		for shot: float in ([330.0, 560.0, 960.0, 1120.0, 1600.0] if place == "hallway" else [330.0, 800.0, 1250.0]):
			await stand(shot)
			await get_tree().create_timer(0.5).timeout
			await picture("%s_%d" % [place, shot])
	await stand(700.0)
	var before := near.covers()[0].position.x - game.screen.to_room(game.screen.position).x
	await stand(740.0)
	var moved := before - (near.covers()[0].position.x - game.screen.to_room(game.screen.position).x)
	check("they slide faster than the room (%.1f for 40)" % moved, absf(moved - 64.0) < 1.5)
	near.show_near(game.screen, game.level, false, 1.0, 0.1)
	check("and are gone while looking closely", not near.visible)
	print("WRONG in total: ", bad)
	get_tree().quit()
