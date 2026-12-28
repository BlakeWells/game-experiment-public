extends Node
## Development only: measures how quickly the survivor answers the keys, at good and bad frame rates.
func _ready() -> void:
	for rate: float in [144.0, 60.0, 30.0, 10.0]:
		var worst := {"answers a key": 0.0, "stands still": 0.0, "moves the other way": 0.0, "moves from standing": 0.0, "turns from standing": 0.0}
		var bad := 0
		for held in 40:
			for change: float in [0.0, -1.0]:
				var s := _make()
				for i in int((0.1 + held * 0.05) * rate):
					s._process(1.0 / rate)
				var was := s.state
				s.direction = change
				var answered := -1.0
				var t := 0.0
				while t < 3.0:
					s._process(1.0 / rate)
					t += 1.0 / rate
					if answered < 0.0 and s.state != was:
						answered = t
					if s.velocity == 0.0 if change == 0.0 else s.velocity * s.facing < -30.0:
						break
				if t > 1.0 or answered < 0.0:
					bad += 1
				worst["answers a key"] = maxf(worst["answers a key"], answered)
				var what := "stands still" if change == 0.0 else "moves the other way"
				worst[what] = maxf(worst[what], t)
				s.free()
		for way: float in [1.0, -1.0]:
			var s := _make()
			s.direction = way
			var t := 0.0
			while t < 3.0 and s.velocity * s.facing * way < 30.0:
				s._process(1.0 / rate)
				t += 1.0 / rate
			worst["moves from standing" if way > 0.0 else "turns from standing"] = t
			s.free()
		print("FPS ", rate, " failures ", bad, " ", worst)
	# Mashing keys at random must never leave the survivor stuck.
	seed(1)
	var s := _make()
	for i in 20000:
		if randf() < 0.1:
			s.direction = float(randi_range(-1, 1))
		s._process(1.0 / 60.0)
	s.direction = 1.0 if s.world_x < 800.0 else -1.0
	var x := s.world_x
	for i in 60:
		s._process(1.0 / 60.0)
	print("MASH moves afterwards ", (s.world_x - x) * s.direction, " px in a second")
	get_tree().quit()


func _make() -> Survivor:
	var s := Survivor.new()
	s.position.x = 800.0
	add_child(s)
	s.set_process(false)
	s.direction = 1.0
	return s
