extends "res://dev/ragdolls.gd"
## Development only: what it sounds like when somebody is hit, see Impacts. Without anything: the checks, which measure the mix
## of them. "film" and one of FILMS: that scene, with words on what is heard. Record it with --write-movie <file.avi> --fixed-fps 30.

const FILMS := ["near", "shotgun", "burst", "left", "right", "door", "stairs", "vent", "vest", "it", "kill", "only"]
var says := {
	"near": "Pistol, close by", "shotgun": "Shotgun, close by", "burst": "MP5, a burst", "left": "Down the hall, on the left",
	"right": "Down the hall, on the right", "door": "Behind the door of a flat", "stairs": "In the stairwell", "vent": "In a vent",
	"vest": "A soldier: the vest stops it", "it": "The Mimic: deeper", "kill": "A convert kills somebody", "only": "",
}
## Whoever is shot at in the film stands still there.
var _holds: Object
var _holds_at := 0.0
var _ear := AudioEffectCapture.new()


func _ready() -> void:
	process_priority = 100
	get_tree().create_timer(100.0).timeout.connect(get_tree().quit)
	await begin()
	game.converts.turning.wants_from = INF
	game.clock.running = false
	for node: Node in [game.squad, game.flight, game.factions, game.mimic]:
		node.set_process(false)
	var args := OS.get_cmdline_user_args()
	if args and args[0] == "film":
		films = true
		await _film_of(args[1])
	else:
		_ear.buffer_length = 3.0
		AudioServer.add_bus(1) # only the impacts, without the hum of the building
		AudioServer.set_bus_name(1, "Test")
		AudioServer.add_bus_effect(1, _ear)
		for i in Impacts.LINES:
			AudioServer.set_bus_send(AudioServer.get_bus_index(Impacts.LINE % i), "Test")
		await _checks()
		print("WRONG in total: ", bad)
	get_tree().quit()


func _process(delta: float) -> void:
	super(delta)
	if films and game:
		game.bullets.update(delta) # the squad does it otherwise
		game.heard.visible = true
		if _holds is Convert:
			game.converts.set_process(_holds.does == Convert.Does.DEAD)
			if _holds.does != Convert.Does.DEAD:
				_holds.does = Convert.Does.HUNTS
				_holds.x = _holds_at
				_holds.show_themselves()
		elif _holds is Mimic:
			_holds.x = _holds_at
			_holds.state = Mimic.State.ROAM
			_holds._show()
		elif _holds:
			_holds.x = _holds_at
			_holds.show_himself(delta)


func _checks() -> void:
	_which()
	_once()
	_empty() # or they kill each other meanwhile, which is heard
	await _sides()
	await _far()
	await _places()
	await _shot()


# --- checks ------------------------------------------------------------------------------------------------------------------

func _lines() -> Array:
	return game.sounds.impacts._voices.filter(func(one: AudioStreamPlayer) -> bool: return one.playing)


func _hush() -> void:
	for one in game.sounds.impacts._voices + game.sounds._voices:
		one.stop()
	game.sounds.impacts._last.clear()


func _which() -> void:
	var guns := Bullets.GUNS
	makes(PLACE)
	check("a bullet in a convert is flesh", Impacts.hits(it, guns.p12) == "flesh_hit")
	check("a load of shot is more", Impacts.hits(it, guns.shotgun) == "flesh_breaks")
	it.hits = it.bears() - 1.0
	check("and so is the last bullet", Impacts.hits(it, guns.p12) == "flesh_breaks")
	check("the Mimic is deeper", Impacts.hits(game.mimic, guns.p12) == "it_is_hit")
	var one := victim("bare", PLACE + 60.0)
	check("a resident is flesh", Impacts.hits(one, guns.mp5) == "flesh_hit")
	one.data.vest = true
	check("unless they wear a vest", Impacts.hits(one, guns.mp5) == "vest_hit")
	check("like a soldier", Impacts.hits(game.squad.men[0], guns.mp5) == "vest_hit")
	check("a door is no body", Impacts.hits(SideDoor.new(), guns.mp5) == "")
	for what: String in Impacts.KINDS:
		check("%s is there" % what, game.sounds.has_sound(what))


func _once() -> void:
	_hush()
	for i in 8:
		game.sounds.play_from(Mimic.HALLWAY, "flesh_breaks", game, PLACE + i)
	check("eight pellets are one sound", _lines().size() == 1)


## Loudness on each side, and how much of all of it is above 1500 Hz.
func _hears(what: String, where: String, x: float, seconds := 0.5) -> Dictionary:
	_hush()
	await wait(1.2)
	seed(7)
	_ear.clear_buffer()
	game.sounds.play_from(where, what, game, x)
	await wait(seconds)
	var sum := Vector2.ZERO
	var high := 0.0
	var low := 0.0
	var tail := 0.0
	var frames := _ear.get_buffer(_ear.get_frames_available())
	var share := 1.0 - exp(-TAU * 1500.0 / AudioServer.get_mix_rate())
	for i in frames.size():
		var frame := frames[i]
		sum += frame * frame
		var both := frame.x + frame.y
		low += (both - low) * share
		high += (both - low) * (both - low)
		tail += both * both if i > frames.size() * 0.6 else 0.0
	return {left = sqrt(sum.x), right = sqrt(sum.y), high = high / maxf(1e-9, sum.x + sum.y), tail = tail / maxf(1e-9, sum.x + sum.y), all = sqrt(sum.x + sum.y)}


func _sides() -> void:
	game.survivor.place(PLACE)
	var left: Dictionary = await _hears("flesh_breaks", Mimic.HALLWAY, PLACE - 450.0)
	var right: Dictionary = await _hears("flesh_breaks", Mimic.HALLWAY, PLACE + 450.0)
	check("on the left it comes from the left (%.2f, %.2f), on the right from the right (%.2f, %.2f)" % [left.left, left.right, right.left, right.right], left.left > left.right * 2.0 and right.right > right.left * 2.0)


func _far() -> void:
	var near: Dictionary = await _hears("flesh_breaks", Mimic.HALLWAY, PLACE + 40.0)
	var far: Dictionary = await _hears("flesh_breaks", Mimic.HALLWAY, PLACE - 800.0)
	var room: Array = Building.ROOMS.apt_2504
	game.survivor.place(room[2])
	var wall: Dictionary = await _hears("flesh_breaks", Building.place("apt_2504"), float(room[3]) + 60.0)
	print("      near %s\n      far %s\n      wall %s" % [near, far, wall])
	check("far off it is quieter", far.all < near.all * 0.6)
	check("  and duller", far.high < near.high * 0.9)
	check("behind a door it still gets through", wall.all > near.all * 0.05 and wall.all < near.all * 0.7)
	check("  and is duller than anything in here", wall.high < far.high)
	game.survivor.place(PLACE)


func _places() -> void:
	var kinds := {"hallway": "hall", "stairs_25": "stairs", "duct_25": "duct", "apt_2504": "room", "roof": "open", "balcony": "open", "site_west": "site", "escape_24": "open"}
	for short: String in kinds:
		var got := Impacts.kind_of(Building.place(short), game)
		check("%s sounds like %s" % [short, got], got == kinds[short])
	var tails := {}
	for short: String in ["apt_2504", "hallway", "stairs_25"]:
		game._show(Building.place(short))
		await wait(0.3)
		game.survivor.place(400.0)
		tails[short] = (await _hears("flesh_hit", Building.place(short), 420.0, 1.0)).tail
	print("      what is left of it after 0.6 seconds: %s" % tails)
	check("it goes on longer in a hall than in a flat, and longest on the stairs", tails.apt_2504 < tails.hallway and tails.hallway < tails.stairs_25)
	game._show(Mimic.HALLWAY)
	await wait(0.3)


## A real bullet, from the barrel into somebody.
func _shot() -> void:
	_empty()
	_hush()
	game.survivor.place(PLACE)
	makes(PLACE + 200.0)
	it.process_mode = Node.PROCESS_MODE_DISABLED
	game.bullets.fire(game.survivor, Mimic.HALLWAY, Vector2(PLACE + 20.0, 200.0), Vector2(it.x, 200.0), "p12", 1, 1.0, true, it)
	var before := it.hits
	for i in 20:
		game.bullets.update(1.0 / 60.0)
	check("a bullet that goes in is heard", it.hits > before and _lines().size() == 1)
	before = _lines().size()
	_hush()
	game.bullets.fire(game.survivor, Mimic.HALLWAY, Vector2(PLACE + 20.0, 100.0), Vector2(it.x, 20.0), "p12", 1, 1.0, true, it)
	for i in 20:
		game.bullets.update(1.0 / 60.0)
	check("one that misses is not", _lines().is_empty())
	_hush()
	game.be_shot(0.1, PLACE + 300.0)
	check("the survivor hears it go in, too", _lines().size() == 1)


# --- the film ----------------------------------------------------------------------------------------------------------------

func _film_of(scene: String) -> void:
	var words := Label.new()
	words.text = says[scene]
	words.position = Vector2(0, 636)
	words.size = Vector2(1280, 48)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size", 30)
	words.add_theme_color_override("font_outline_color", Color.BLACK)
	words.add_theme_constant_override("outline_size", 10)
	var over := CanvasLayer.new()
	over.layer = 100
	add_child(over)
	over.add_child(words)
	for called: String in ["BurstCase", "Suitcase", "HandMarks", "BinPic", "Pushchair"]:
		if game.level.has_node(called):
			game.level.get_node(called).visible = false
	game.survivor.place(PLACE)
	game.survivor.facing = 1.0
	print("begins at frame %d" % Engine.get_process_frames())
	await call("_film_" + scene)
	await wait(1.4)


## Somebody who stands there until the last bullet.
func _target(where: String, x: float, side := -1.0) -> Convert:
	makes(PLACE)
	it.enter(where, x)
	it.facing = side
	_keep(it)
	return it


func _keep(who: Object) -> void:
	_holds_at = who.x
	_holds = who


## One pull of the trigger, `far` pixels from whoever is hit. The last one kills.
func _fires(gun: String, sound: String, who: Object, where: String, at_x: float, from_x: float, many := 1, last := false) -> void:
	if last and who is Convert:
		who.hits = who.bears() - 0.01
	elif who is Convert:
		who.hits = 0.0
	game.sounds.play_shot(where, sound, game, from_x)
	var feet := game.bullets.feet_at(where, at_x)
	game.bullets.fire(game.survivor if where == game.level.scene_file_path else null, where, Vector2(from_x, feet - 82.0), Vector2(at_x, feet - 78.0), gun, many, 1.0, true, who)


func _three(gun: String, sound: String, where: String, at_x: float, from_x: float) -> void:
	var one := _target(where, at_x, signf(from_x - at_x))
	await wait(0.5)
	for i in 3:
		_fires(gun, sound, one, where, at_x, from_x, 1, i == 2)
		await wait(1.0)


## The gun in the survivor's hands, pointed at whoever stands there.
func _armed(gun: String, at_x: float) -> void:
	game.inventory.pockets = [Item.new(gun), null, null, null]
	game.keys_work = true
	await press(KEY_1)
	await _at(Vector2(at_x, 232))
	await _button(MOUSE_BUTTON_RIGHT, true)
	await wait(0.5)
	await _at(Vector2(at_x, 232)) # the picture has followed the mouse
	await wait(0.6)


func _at(spot: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = game.screen.to_screen(spot)
	Input.parse_input_event(e)
	await get_tree().process_frame


func _button(which: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.button_mask = (MOUSE_BUTTON_MASK_RIGHT if which == MOUSE_BUTTON_RIGHT else MOUSE_BUTTON_MASK_LEFT) if down else 0
	e.pressed = down
	e.position = game._mouse
	Input.parse_input_event(e)
	await get_tree().process_frame


## Real shots of the survivor. The last one kills a convert.
func _shoots(who: Object, times: int, holds := 0.05, rests := 1.0) -> void:
	for i in times:
		if who is Convert:
			who.hits = 0.0 if i < times - 1 else who.bears() - (1.0 if holds < 0.2 else 4.5)
		await _button(MOUSE_BUTTON_LEFT, true)
		await wait(holds)
		await _button(MOUSE_BUTTON_LEFT, false)
		await wait(rests)


func _film_near() -> void:
	var one := _target(Mimic.HALLWAY, PLACE + 170.0)
	await _armed("p12:12", one.x)
	await _shoots(one, 3)


func _film_shotgun() -> void:
	var one := _target(Mimic.HALLWAY, PLACE + 150.0)
	await _armed("shotgun:8", one.x)
	await _shoots(one, 2, 0.05, 1.5)


func _film_burst() -> void:
	var one := _target(Mimic.HALLWAY, PLACE + 150.0)
	await _armed("mp5:30", one.x)
	await _shoots(one, 2, 0.5, 1.0)


func _film_left() -> void:
	await _three("p12", "p12_shot", Mimic.HALLWAY, PLACE - 480.0, PLACE - 640.0)


func _film_right() -> void:
	await _three("p12", "p12_shot", Mimic.HALLWAY, PLACE + 480.0, PLACE + 640.0)


func _film_door() -> void:
	var room: Array = Building.ROOMS.apt_2504
	game.survivor.place(float(room[2]) - 60.0)
	await _three("p12", "p12_shot", Building.place("apt_2504"), float(room[3]) - 60.0, float(room[3]) - 200.0)


func _film_stairs() -> void:
	game._show(Building.place("stairs_25"))
	game.survivor.place(300.0)
	await wait(0.3)
	await _three("p12", "p12_shot", Building.place("stairs_25"), 470.0, 330.0)


func _film_vent() -> void:
	game._show(Building.place("duct_25"))
	game.survivor.place(300.0)
	await wait(0.3)
	await _three("p12", "p12_shot", Building.place("duct_25"), 440.0, 330.0)


func _film_vest() -> void:
	var man: Soldier = game.squad.men[0]
	man.enter(Mimic.HALLWAY, PLACE + 150.0)
	man.start(Soldier.Does.STANDS)
	man.facing = -1.0
	man.needs.levels.health = 1.0
	_keep(man)
	await _armed("p12:12", man.x)
	await _shoots(man, 2)


func _film_it() -> void:
	var m := game.mimic
	m.arrive()
	m.turned = 1.0
	m.place = Mimic.HALLWAY
	m.x = PLACE + 190.0
	m.facing = -1.0
	_keep(m)
	await _armed("p12:12", m.x)
	await _shoots(m, 3)


func _film_kill() -> void:
	game.mimic.set_process(true)
	game.survivor.place(PLACE - 250.0)
	game.converts.wanted_kill = "guts"
	makes(PLACE - 190.0)
	var one := victim("film", PLACE)
	await wait(1.0)
	goes_for(one)
	it.x = PLACE - 120.0
	it.facing = 1.0
	while it.kill == null and one.is_out():
		one.does = Soldier.Does.STANDS
		one.facing = -1.0
		await get_tree().process_frame
	print("begins at frame %d" % Engine.get_process_frames())
	await wait(5.0)


## The blows without the shots: close by, left, right, behind a door, on the stairs, in a vent. Three of each.
func _film_only() -> void:
	var room: Array = Building.ROOMS.apt_2504
	game.mimic.set_process(false)
	for one: Array in [["hallway", 60.0], ["hallway", -480.0], ["hallway", 480.0], ["apt_2504", INF], ["stairs_25", 80.0], ["duct_25", 80.0]]:
		var where := Building.place(one[0])
		if one[1] == INF:
			game.survivor.place(float(room[2]))
		elif where != game.level.scene_file_path:
			game._show(where)
			game.survivor.place(400.0)
		await wait(0.4)
		for what: String in ["flesh_hit", "flesh_hit", "flesh_breaks"]:
			game.sounds.play_from(where, what, game, game.survivor.world_x + one[1] if one[1] != INF else float(room[3]) - 60.0, 0.9)
			await wait(0.8)
