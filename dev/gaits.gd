extends Node
## Development only: sprints, walks and stops from many leg positions, and measures how evenly the head
## moves. Then films a sprint that ends in a stop, when a folder is given and --fixed-fps 60 is set.
var game: Game
var n := 0
var heads := {}


func _ready() -> void:
	var picture := Wardrobe._sheet("head")
	for f in Wardrobe.COLUMNS * Wardrobe.ROWS:
		var part := picture.get_region(Rect2i(f % Wardrobe.COLUMNS * 100, f / Wardrobe.COLUMNS * 140, 100, 140))
		heads[f] = part.get_used_rect().get_center().x - 50.0
	# Each row: name, the keys before (direction, sprint) and the keys after.
	for change: Array in [["sprint to walk", 1, true, 1, false], ["sprint to stop", 1, true, 0, false], ["walk to sprint", 1, false, 1, true], ["walk to stop", 1, false, 0, false], ["stand to sprint", 0, false, 1, true], ["walk to turn", 1, false, -1, false], ["sprint to turn", 1, true, -1, true], ["stand to turn", 0, false, -1, false]]:
		var back := 0.0
		var pace := 0.0
		var longest := 0.0
		var far := 0.0
		for held in 60:
			var s := Survivor.new()
			add_child(s)
			s.set_process(false)
			s.direction = change[1]
			s.sprinting = change[2]
			for i in 60 + held:
				s._process(1.0 / 60.0)
			s.direction = change[3]
			s.sprinting = change[4]
			var from := s.world_x
			var last := _head(s)
			var last_step := NAN
			var turning := true
			for i in 70:
				s._process(1.0 / 60.0)
				var step := _head(s) - last
				last += step
				back = maxf(back, -step)
				if not is_nan(last_step):
					pace = maxf(pace, absf(step - last_step))
				last_step = step
				if change[3] == -1:
					turning = turning and s.velocity * s.facing > -60.0
					if turning:
						longest = maxf(longest, (i + 2) / 60.0)
				if s.velocity != 0.0 and change[3] == 0:
					longest = maxf(longest, (i + 1) / 60.0)
			far = maxf(far, s.world_x - from)
			s.free()
		print("%s: head goes back %.0f px at most, changes pace by %.0f px a frame, stops or walks the other way after %.2f s, %.0f px" % [change[0], back, pace, longest, far])
	if OS.get_cmdline_user_args().is_empty():
		get_tree().quit()
		return
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.keys_work = false
	game.help.visible = false
	game.clock.running = false
	game.survivor.place(620.0)
	process_priority = 10


func _head(s: Survivor) -> float:
	return (s.transform * Vector2(heads[s.frame] * s.facing, -60.0)).x


func _process(_delta: float) -> void:
	if game == null:
		return
	n += 1
	game.survivor.direction = 1.0 if n > 292 else 0.0 if n <= 30 or n > 250 else (1.0 if n < 110 or (n > 170 and n < 215) else -1.0)
	game.survivor.sprinting = n > 40 and n < 150
	if n > 30 and n % 2 == 0:
		var now := n
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/g%03d.png" % [OS.get_cmdline_user_args()[0], now])
	if n == 330:
		get_tree().quit()
