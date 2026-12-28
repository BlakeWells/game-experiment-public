extends "res://dev/hunted.gd"
## Development only: what can be heard, and from which side. Measures the finished mix.


func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	await wait(0.4)
	_all_exist()
	var ear := AudioEffectCapture.new()
	ear.buffer_length = 2.0
	AudioServer.add_bus_effect(0, ear)
	game._show(Mimic.HALLWAY)
	game.survivor.place(700.0)
	await wait(2.5)
	var quiet := await listen(ear, 0.6)
	check("an empty hallway is nearly silent (%.3f)" % quiet.length(), quiet.length() > 0.0005 and quiet.length() < 0.06)
	game.sounds.play("bang", game, 200.0)
	var left := await listen(ear, 0.6)
	game.sounds.play("bang", game, 1200.0)
	var right := await listen(ear, 0.6)
	check("a bang on the left comes from the left (%.3f, %.3f), on the right from the right (%.3f, %.3f)" % [left.x, left.y, right.x, right.y], left.x > left.y * 1.8 and right.y > right.x * 1.8)
	await wait(1.0)
	var m := game.mimic
	m.arrive()
	m.place = Mimic.HALLWAY
	m.state = Mimic.State.LISTEN
	m._wait = 60.0
	m.x = 1500.0
	await wait(2.0)
	var far: float = game.sounds._loops.mimic_near.volume_linear
	m.x = 900.0
	await wait(1.5)
	var near: float = game.sounds._loops.mimic_near.volume_linear
	check("a mimic in this hallway hums (%.2f), louder when near (%.2f)" % [far, near], far > 0.1 and near > far * 1.4)
	m.place = Building.place("hall_24_south")
	await wait(2.5)
	check("and not when it is elsewhere", game.sounds._loops.mimic_near.volume_linear == 0.0)
	game.survivor.place(1040.0)
	game.sounds.play_from(Building.place("apt_2504"), "bang", game, 1300.0, 1.0)
	var dull := game.sounds._voices.filter(func(v: AudioStreamPlayer) -> bool: return v.playing and v.bus.begins_with("Dull"))
	check("a bang behind a door comes dull", dull.size() >= 1)
	for i in 14:
		game.sounds.play("door_breaks", game, 1040.0)
	var loud := await listen(ear, 0.8)
	check("fourteen crashes at once stay below the limit (%.2f)" % most, most < 0.75 and loud.length() > 0.1)
	print("WRONG in total: ", bad)
	get_tree().quit()


var most := 0.0


## Average loudness of the mix on each side.
func listen(ear: AudioEffectCapture, seconds: float) -> Vector2:
	ear.clear_buffer()
	await wait(seconds)
	var sum := Vector2.ZERO
	var frames := ear.get_buffer(ear.get_frames_available())
	most = 0.0
	for frame in frames:
		sum += frame * frame
		most = maxf(most, maxf(absf(frame.x), absf(frame.y)))
	sum /= maxf(frames.size(), 1.0)
	return Vector2(sqrt(sum.x), sqrt(sum.y))


## Every sound that a script asks for is there.
func _all_exist() -> void:
	var asked := RegEx.create_from_string("(?:sounds\\.play|sounds\\.play_from|\\t_play|\\tplay|\\tplay_from)\\(.*")
	var words := RegEx.create_from_string("\"([a-z_]+)\"")
	var missing := []
	var count := 0
	for file in DirAccess.get_files_at("res://scripts"):
		if not file.ends_with(".gd") or file == "mimic_view.gd" or file == "survivor.gd":
			continue
		for line in asked.search_all(FileAccess.get_file_as_string("res://scripts/" + file)):
			if file in ["mimic.gd", "soldier.gd", "pilot.gd", "convert.gd"] and not "sounds" in line.get_string():
				continue
			for word in words.search_all(line.get_string()):
				count += 1
				if game.sounds._pick(word.get_string(1)) == null:
					missing.append(word.get_string(1))
	check("all %d sounds exist %s" % [count, missing], count > 30 and missing.is_empty())
