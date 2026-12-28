extends Node
## Development only: walks past every light and reports any that switches on or off with distance.
## Two pictures one camera step apart are laid over each other, so only sudden changes remain.
const JUMP := 0.05


func _ready() -> void:
	var game: Game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	game.keys_work = false
	game.clock.running = false
	game.help.visible = false
	var jumps := 0
	var only := OS.get_cmdline_user_args() # one place at a time, or all of them
	for place: Array in [["office_apartment", 21.5], ["office_apartment", 16.0], ["hallway", 21.5], ["hall_25_west", 21.5], ["hall_24_north", 21.5], ["hall_24_east", 21.5], ["apt_2502", 21.5]]:
		if only and only[0] != place[0]:
			continue
		game._enter("res://scenes/%s.tscn" % place[0], game.level.get_path_to(game.level.get_child(0)))
		game.clock.hour = place[1]
		game.level.set_power(true)
		for node: PixelLight in get_tree().get_nodes_in_group("pixel_lights"):
			node.flicker = 0.0
			node.switched_on = true
		await get_tree().process_frame
		Engine.time_scale = 0.0 # swaying plants would count as changes
		var before: Image
		var x := 320.0
		var worst := 0.0
		while x < game.level.width - 320.0:
			game.survivor.place(x)
			game.screen._follow = INF
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var now := game.screen._tex("light").get_image()
			if before:
				for part in 16: # upright strips of the light, away from the survivor in the middle
					if part in [6, 7, 8, 9]:
						continue
					var change := absf(_mean(now, part * 40) - _mean(before, part * 40 + 4))
					worst = maxf(worst, change)
					if change > JUMP:
						jumps += 1
						print("JUMP %s %.0f h, survivor at %.0f, strip %d: %.3f" % [place[0], place[1], x, part, change])
			before = now
			x += 4.0
		Engine.time_scale = 1.0
		print("%s %.0f h: biggest sudden change %.4f" % [place[0], place[1], worst])
	print("lights that switch with distance: %d" % jumps)
	get_tree().quit()


func _mean(image: Image, from: int) -> float:
	var total := 0.0
	for x in range(from, from + 36, 6):
		for y in range(80, 300, 11):
			total += image.get_pixel(x, y).get_luminance()
	return total / 120.0
