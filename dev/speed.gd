extends Node
## Development only: how many pictures a second each situation manages. After `--`: a word from its name, for only those.
func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var game: Game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	for shot: Array in [["apartment", "office_apartment", 1290.0, false, true], ["apartment, flashlight", "office_apartment", 760.0, true, true], ["dark hallway", "hallway", 700.0, false, false], ["dark hallway, flashlight", "hallway", 700.0, true, false], ["balcony", "balcony", 312.0, false, true], ["lit hallway", "hallway", 700.0, false, true], ["dark hallway, mimic", "hallway", 700.0, true, false], ["floor 24, dark", "hall_24_north", 700.0, true, false], ["floor 24, lit", "hall_24_north", 700.0, false, true], ["2502", "apt_2502", 560.0, false, true], ["2502, watching the cameras", "apt_2502", 547.0, false, true]]:
		if OS.get_cmdline_user_args() and not OS.get_cmdline_user_args()[0] in shot[0]:
			continue
		game._show("res://scenes/%s.tscn" % shot[1])
		game.survivor.place(shot[2])
		game.flashlight.on = shot[3]
		if "mimic" in shot[0]: # close by, and staying there
			game.mimic.arrive()
			game.mimic.x = 800.0
			game.mimic._wait = 60.0
		game.level.set_power(shot[4])
		if "watching" in shot[0]:
			var laptop := game.level.get_node("Laptop1") as Laptop
			laptop.use(game)
			await get_tree().create_timer(1.0).timeout
			var page := game.computer._shown as LaptopScreen
			page.app = "Cameras"
			await get_tree().create_timer(0.5).timeout
			print("SPEED camera page runs: ", page.feed != null)
		for i in 5:
			await get_tree().process_frame
		var began := Time.get_ticks_msec()
		var frames := 0
		while Time.get_ticks_msec() - began < 2500:
			await get_tree().process_frame
			frames += 1
		print("SPEED %s: %d" % [shot[0], frames / 2.5])
	get_tree().quit()
