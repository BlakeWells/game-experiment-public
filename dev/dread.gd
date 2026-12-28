extends Node
## Development only: films the mimic at full speed and measures how fast the picture changes, because fast
## flashing can cause seizures. Counted are brightness changes of more than a tenth of full brightness, each in
## the opposite direction of the one before: for the whole picture and for 16 parts of it. Also the seconds
## between two sags of the same lamp. After `--`: hallway or office_apartment, to film only one place.
const STEP := 0.1
const MOST := 3
const SAG := 0.08
const LEAST_GAP := 1.0
const LASTS := 7.0

var game: Game
var bad := 0


func check(what: String, ok: bool) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	game.clock.running = false
	seed(7)
	await wait(0.5)
	_try_counting()
	_try_lamps()
	var only := OS.get_cmdline_user_args()
	for shot: Array in [
		["hallway", "walks past", 1000.0, 1250.0], ["hallway", "hunts", 1000.0, 1560.0], ["hallway", "bangs", 420.0, 300.0], ["hallway", "turns", 700.0, 1100.0],
		["office_apartment", "walks past", 700.0, 1000.0], ["office_apartment", "bangs", 1000.0, 0.0], ["office_apartment", "turns", 1000.0, 1300.0], ["office_apartment", "hunts", 1000.0, 300.0],
		["hall_24_north", "walks past", 700.0, 950.0], ["hall_24_north", "hunts", 700.0, 1260.0], ["hall_24_north", "turns", 700.0, 1100.0],
		["hall_25_west", "walks past", 500.0, 750.0], ["hall_25_west", "hunts", 500.0, 1000.0], ["hall_25_west", "turns", 500.0, 800.0],
		["apt_2502", "walks past", 500.0, 750.0], ["apt_2502", "turns", 500.0, 800.0],
	]:
		if only.is_empty() or shot[0] in only:
			await _film(shot)
	print("WRONG in total: ", bad)
	get_tree().quit()


## The counting itself, on brightness that is made up.
func _try_counting() -> void:
	var fast := []
	var slow := []
	var faint := []
	for i in 300: # three seconds
		var t := i / 100.0
		fast.append([t, 0.5 + 0.2 * sin(t * TAU * 5.0)])
		slow.append([t, 0.5 + 0.2 * sin(t * TAU * 0.5)])
		faint.append([t, 0.5 + 0.04 * sin(t * TAU * 5.0)])
	check("counting: 5 flashes a second are %d changes, slow ones %d, faint ones %d" % [_worst(fast), _worst(slow), _worst(faint)], _worst(fast) >= 9 and _worst(slow) <= 2 and _worst(faint) == 0)


## A lamp on its own, with a mimic that comes by at every speed and moment, stays near, and goes away.
func _try_lamps() -> void:
	var least := INF
	for flicker: float in [0.0, 0.35, 1.0]:
		for way: Vector2 in [Vector2(-120, 0), Vector2(-200, 0), Vector2(-280, 0), Vector2(-450, 36), Vector2(-450, 58), Vector2(-450, 168)]:
			for i in 120:
				var lamp := PixelLight.new()
				lamp._seed = i / 120.0 * 7.0
				lamp.flicker = flicker
				var curve := []
				for k in 750: # calm at first, and calm for two seconds in between
					var t := k / 60.0 - 3.5
					lamp._time += 1.0 / 60.0
					lamp.falter(smoothstep(PixelLight.FALTERS.x, PixelLight.FALTERS.y, absf(way.x + way.y * t)) if t > 0.0 and (t < 5.5 or t > 7.5) else 0.0, 1.0 / 60.0)
					curve.append([t, lamp.current_energy()])
				least = minf(least, _least_gap(curve))
				lamp.free()
	check("2160 lamps that a mimic comes near: at least %.2f s between two sags" % least, least >= LEAST_GAP)
	# One that cannot make up its mind: it runs to and fro and changes its speed all the time.
	least = INF
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for i in 1500:
		var lamp := PixelLight.new()
		lamp._seed = dice.randf() * 100.0
		lamp.flicker = [0.0, 0.35, 1.0][i % 3]
		var curve := []
		var at := dice.randf_range(-450.0, 450.0)
		var speed := 0.0
		var left := 0.0
		for k in 900:
			left -= 1.0 / 60.0
			if left < 0.0:
				left = dice.randf_range(0.1, 1.2)
				speed = dice.randf_range(-400.0, 400.0)
			at = clampf(at + speed / 60.0, -500.0, 500.0)
			lamp._time += 1.0 / 60.0
			lamp.falter(smoothstep(PixelLight.FALTERS.x, PixelLight.FALTERS.y, absf(at)), 1.0 / 60.0)
			curve.append([k / 60.0, lamp.current_energy()])
		least = minf(least, _least_gap(curve))
		lamp.free()
	check("1500 lamps near a restless one: at least %.2f s" % least, least >= LEAST_GAP)


func _film(shot: Array) -> void:
	var m := game.mimic
	var s := game.survivor
	m.leave()
	s.let_go()
	game._show("res://scenes/%s.tscn" % shot[0])
	game.level.set_power(true)
	s.place(shot[2])
	s.wants_to_hold = true
	m.arrive()
	m.place = game.level.scene_file_path
	m.x = shot[3]
	match shot[1]:
		"walks past":
			m.state = Mimic.State.ROAM
			m._goal = shot[2] * 2.0 - shot[3]
			m._goal_in = m.place
		"turns":
			m._wait = 60.0
		"hunts":
			m.roused = 1.6
			m.sure = 1.0
			m._sensed_ago = 0.0
			m.heard_x = shot[2] + signf(shot[2] - shot[3]) * 420.0
			m.heard_in = m.place
			m.state = Mimic.State.HUNT
		"bangs":
			if shot[3] == 0.0:
				for door: SideDoor in get_tree().get_nodes_in_group("side_doors"):
					if game.level.is_ancestor_of(door) and door.is_blocking():
						m._door = door
						m._room_doors[door] = 99
						m.x = door.middle() + 30.0
						s.place(door.middle() + 160.0)
			else:
				m._door = null
				m.front_door = 99
			m._blows = int(m._time / Mimic.BLOW)
			m._tried = -99
			m.state = Mimic.State.BANG
	await wait(0.4)
	var parts := [] # the whole picture, then its 16 parts
	for i in 17:
		parts.append([])
	var lamps := {}
	var began := Time.get_ticks_usec()
	var now := 0.0
	var frames := 0
	var states := {}
	while now < LASTS:
		await RenderingServer.frame_post_draw
		now = (Time.get_ticks_usec() - began) / 1000000.0
		frames += 1
		states[Mimic.State.keys()[m.state]] = true
		s.breath = 1.0
		if shot[1] == "turns": # as fast as the keys can go
			s.direction = -s.look_side() if s.state != Survivor.State.TURN else s.direction
		var small := _small(get_viewport().get_texture().get_image())
		var whole := 0.0
		for i in 16:
			var bright := small.get_pixel(i % 4, i / 4).get_luminance()
			parts[i + 1].append([now, bright])
			whole += bright / 16.0
		parts[0].append([now, whole])
		for light: PixelLight in get_tree().get_nodes_in_group("pixel_lights"):
			if game.level.is_ancestor_of(light) and light.energy > 0.0 and light.can_falter:
				if not lamps.has(light):
					lamps[light] = []
				lamps[light].append([now, light.current_energy() / light.energy])
	s.direction = 0.0
	var worst := 0
	for i in range(1, 17):
		worst = maxi(worst, _worst(parts[i]))
	var gap := INF
	var where := ""
	for light: PixelLight in lamps:
		var least := _least_gap(lamps[light])
		if least < gap:
			gap = least
			where = light.name
	print("      %s, %s: %d pictures a second, %s" % [shot[0], shot[1], frames / now, " ".join(states.keys())])
	check("%s, %s: whole picture %d changes in the worst second" % [shot[0], shot[1], _worst(parts[0])], _worst(parts[0]) <= MOST)
	check("%s, %s: worst sixteenth %d" % [shot[0], shot[1], worst], worst <= MOST)
	check("%s, %s: %.2f s between two sags of a lamp %s" % [shot[0], shot[1], gap, where], gap >= LEAST_GAP)


## Four by four, each the average of its part of the picture.
func _small(img: Image) -> Image:
	img.convert(Image.FORMAT_RGB8)
	img.resize(256, 256, Image.INTERPOLATE_BILINEAR) # a power of two, so that halving it is a true average
	for i in 6:
		img.shrink_x2()
	return img


## The most changes within any one second. A change counts once it is larger than STEP and goes the other way
## than the last one.
func _worst(curve: Array) -> int:
	var turns := _turns(curve, STEP)
	var most := 0
	for i in turns.size():
		var many := 0
		for k in range(i, turns.size()):
			many += int(turns[k][0] - turns[i][0] < 1.0)
		most = maxi(most, many)
	return most


## Every change: when it had grown past `step`, and its direction.
func _turns(curve: Array, step: float) -> Array:
	var all := []
	var low: float = curve[0][1]
	var high := low
	var way := 0
	for point: Array in curve:
		low = minf(low, point[1])
		high = maxf(high, point[1])
		if way <= 0 and point[1] - low >= step:
			way = 1
			high = point[1]
			all.append([point[0], way])
		elif way >= 0 and high - point[1] >= step:
			way = -1
			low = point[1]
			all.append([point[0], way])
	return all


func _least_gap(curve: Array) -> float:
	var sags := _turns(curve, SAG).filter(func(turn: Array) -> bool: return turn[1] < 0)
	var least := INF
	for i in range(1, sags.size()):
		least = minf(least, sags[i][0] - sags[i - 1][0])
	return least
