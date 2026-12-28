extends "res://dev/locks.gd"
## Development only: how much walking, sprinting and sneaking leave behind, dirt on the shoes, a shower,
## and running through doors.


func _ready() -> void:
	seed(11)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	check("the game starts at 7:00 (%.2f)" % game.clock.hour, absf(game.clock.hour - 7.0) < 0.05)
	game.clock.running = false
	await wait(0.4)
	_marks()
	await _doors()
	print("WRONG in total: ", bad)
	get_tree().quit()


## Marks left on so many pixels, without waiting for them.
func left_by(state: Survivor.State, speed: float, dirt: float, crouching := false) -> int:
	var t := game.traces
	var s := game.survivor
	var before := t.count
	s.state = state
	s.crouching = crouching
	s.velocity = speed
	t.heat = 0.0
	game.needs.warmth = Needs.FINE
	for i in 6000:
		t.dirt = dirt
		s.world_x = 200.0 + fmod(i * speed / 60.0, 1200.0)
		t.follow(1.0 / 60.0)
	s.velocity = 0.0
	s.crouching = false
	s.state = Survivor.State.IDLE
	return roundi((t.count - before) * 10000.0 / (speed * 100.0)) # for 10000 pixels


func _marks() -> void:
	game._show(Mimic.HALLWAY)
	var runs := left_by(Survivor.State.RUN, 200.0, 0.3)
	var walks := left_by(Survivor.State.WALK, 92.0, 0.3)
	var sneaks := left_by(Survivor.State.SNEAK, 52.0, 0.3, true)
	print("marks on 10000 pixels: sprinting %d, walking %d, sneaking %d" % [runs, walks, sneaks])
	check("walking leaves much less than sprinting", walks > 0 and walks < runs * 0.45)
	check("sneaking next to nothing", sneaks <= maxi(runs * 0.08, 5))
	var clean := left_by(Survivor.State.WALK, 92.0, 0.0)
	var filthy := left_by(Survivor.State.WALK, 92.0, 1.0)
	check("dirty shoes leave more than clean ones (%d and %d)" % [filthy, clean], filthy > clean * 2)
	game.traces.dirt = 0.0
	game.traces.step_in("dirt")
	check("rubble makes them dirty", game.traces.dirt > 0.2)
	game.traces.clean_shoes()
	check("and they can be cleaned", game.traces.dirt == 0.0 and game.traces._soles_left == 0)
	game.traces.washed(12.0)
	var kept := game.traces.to_save()
	game.traces.washed_until = 0.0
	game.traces.from_save(kept)
	check("a shower lasts, also in a save", game.traces.is_washed())
	game.clock.hour += 12.5
	check("but not for ever", not game.traces.is_washed())
	game.clock.hour -= 12.5


func _doors() -> void:
	var s := game.survivor
	var gate: SideDoor = null
	for short: String in Building.ROOMS:
		for node in game.place_called(Building.place(short)).get_children():
			if gate == null and node is SideDoor and node.get_script().resource_path.ends_with("side_door.gd") and not node.locked:
				gate = node
				game._show(Building.place(short))
	await wait(0.3)
	gate.is_open = false
	gate.amount = 0.0
	var from := gate.middle() - 260.0
	await stand(from)
	s.facing = 1.0
	await key(KEY_D, true)
	await until(func() -> bool: return s.world_x > gate.middle() - 40.0, 6.0)
	await wait(0.4)
	check("walking, a shut door stays shut", not gate.is_open and s.world_x < gate.middle())
	await key(KEY_D, false)
	await stand(from)
	var loud := []
	game.noise_meter.add(0.0)
	game.mimic.comes = true
	await key(KEY_SHIFT, true)
	await key(KEY_D, true)
	await until(func() -> bool: return s.world_x > gate.middle() + 40.0, 4.0)
	check("sprinting, it flies open (at %d, door at %d)" % [s.world_x, gate.middle()], gate.is_open and s.world_x > gate.middle() + 30.0)
	await key(KEY_D, false)
	await key(KEY_SHIFT, false)
