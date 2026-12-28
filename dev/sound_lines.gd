extends "res://dev/hunted.gd"
## Development only: which sounds get a line, from where, how they join, and that nothing in it gives the mimic away. After
## `--`: a folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://sound_lines_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	await wait(0.5)
	game.clock.running = false
	for one: Node in [game.squad, game.flight, game.factions, game.mimic, game.alife]:
		one.set_process(false)
	seed(3)
	_every_sound()
	_guesses()
	await _in_the_hall()
	await _alike()
	await _elsewhere()
	await _full()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _clear() -> void:
	game.heard.all.clear()
	game.heard._hums.clear()


func _newest() -> HeardSounds.Sound:
	return game.heard.all[-1] if game.heard.all else null


func _words(one: HeardSounds.Sound) -> String:
	return "nothing" if one == null else "%s, %s, side %d, times %d" % [one.words, one.where, game.heard.side_of(one), one.times]


## Whatever is in the folder has a name, or is known to need none.
func _every_sound() -> void:
	const OWN := ["heart", "breath_in", "breath_out", "ears_ring", "building", "tv", "am_static", "shower", "safe_opens",
		"power_comes", "power_goes", "p12_in", "p12_out", "mp5_in", "mp5_out"]
	var missing := []
	for file in DirAccess.get_files_at("res://audio"):
		var what := file.get_slice(".", 0)
		if HeardSounds.kind_of(what).is_empty() and not what in OWN and not what.rstrip("0123456789").trim_suffix("_") in OWN:
			missing.append(what)
	check("every sound has a name: %s" % [missing], missing.is_empty())


func _guesses() -> void:
	var right := true
	var widths := []
	for floors in range(1, 7):
		var wide := 0
		for luck: float in [0.0, 0.3, 0.6, 1.0]:
			var got := HeardSounds.guess(floors, 2, luck)
			right = right and got[0] <= floors and got[1] >= floors
			wide = maxi(wide, got[1] - got[0])
		widths.append(wide)
	check("a guess always holds the truth, and gets vaguer: %s" % [widths], right and widths[0] == 0 and widths[1] == 1 and widths[5] == 2)
	check("good ears guess better", HeardSounds.guess(3, 5, 0.5) == [3, 3])


func _in_the_hall() -> void:
	var hall := Building.place("hallway")
	game._show(hall)
	game.level.set_power(true)
	game.survivor.place(700.0)
	await wait(0.6)
	_clear()
	game.sounds.play("step", game, 700.0, 0.8)
	check("the survivor's own steps have no line", game.heard.all.is_empty())
	game.sounds.play_from(hall, "knock_wood", game, 860.0, 0.6)
	var one := _newest()
	check("a knock does: %s" % _words(one), one != null and one.words == "Knock on wood" and game.heard.side_of(one) > 0.0 and one.x == 860.0)
	await wait(0.4)
	await picture("sound_knock")
	var before := game.speech.history.size()
	for i in 5:
		game.sounds.play_shot(hall, "p12_shot", game, 300.0 + i * 20.0)
	check("a burst is one line: %s" % _words(_newest()), game.heard.all.size() == 2 and _newest().times == 5 and _newest().x == 380.0)
	check("and one on the phone: %s" % game.speech.history[-1].words, game.speech.history.size() == before + 1 and game.speech.history[-1].name == "Gunshots")
	_clear()
	var folk: Folk = game.alife.add({id = "Mara", name = "Mara"})
	game.alife._comes(folk)
	folk.enter(hall, 820.0)
	folk.start(Soldier.Does.STANDS)
	await wait(0.4)
	if game.speech.is_seen(folk):
		game.sounds.play_from(hall, "step", game, 820.0, 0.5)
		check("steps of somebody in plain sight have none", game.heard.all.is_empty())
	else:
		check("somebody in the light is seen", false)
	folk.x = 1300.0
	game.sounds.play_from(hall, "step", game, 1300.0, 0.8)
	folk.x = 1280.0
	game.sounds.play_from(hall, "step", game, 1280.0, 0.8)
	check("steps outside the picture are one line that follows: %s" % _words(_newest()), game.heard.all.size() == 1 and _newest().x == 1280.0 and _newest().times == 2)
	folk.enter(Building.place("hall_24_south"), 500.0)
	await wait(HeardSounds.STAYS[HeardSounds.Sort.QUIET] + HeardSounds.FADES + 0.3)
	check("and go away again", game.heard.all.is_empty())


## The mimic knocks and walks like anybody.
func _alike() -> void:
	var hall := Building.place("hallway")
	var seen := []
	for what: String in ["step", "mimic_step"]:
		_clear()
		game.sounds.play_from(hall, what, game, 1250.0, 0.8)
		var one := _newest()
		seen.append([one.words, one.sort, one.where, one.x, one.left])
	check("its steps look like any others: %s" % [seen[0]], seen[0] == seen[1])
	_clear()
	game.sounds.play_from(hall, "mimic_breath", game, 760.0, 0.6)
	check("breathing in the dark: %s" % _words(_newest()), _newest() != null)


func _elsewhere() -> void:
	var room: Array = Building.ROOMS.office_apartment
	var hall := Building.place(room[1])
	game._show(Mimic.APARTMENT)
	game.survivor.place(float(room[3]) + 90.0)
	await wait(0.6)
	_clear()
	game.sounds.play_from(hall, "knock_metal", game, room[2], 0.6)
	var one := _newest()
	check("a knock from outside sits on my door: %s" % _words(one), one != null and absf(one.x - float(room[3])) < 30.0 and one.where == "through a door")
	await wait(0.4)
	await picture("sound_door")
	_clear()
	for floor_number: int in [24, 23, 22, 20]:
		var there: String = Building.HALLS[floor_number][0]
		game.sounds.play_shot(Building.place(there), "mp5_burst", game, 400.0)
		one = _newest()
		var off := floor_number - game.building.floor_of(Mimic.APARTMENT)
		check("shots on floor %d: %s" % [floor_number, _words(one)], one != null and one.floors == off and one.guess[0] <= -off and one.guess[1] >= -off and "down" in one.where)
	_bangs(hall)
	_doors(hall)
	game.sounds.play_shot(Squad.ROOF, "screech", game, 400.0, 1.0)
	check("a screech on the roof: %s" % _words(_newest()), "up" in _newest().where)
	await wait(0.4)
	await picture("sound_floors")
	game.sounds.play_shot(Building.place("hall_24_south"), "mp5_burst", game, 400.0)
	var down := _newest()
	game._show(Building.place("hall_24_south"))
	await wait(0.3)
	check("from another floor the same shots lie elsewhere: %s" % _words(down), down.where == "" or down.floors == 0)


## A flashbang: one recording on this floor, another from one to five floors away, always quieter with the way.
func _bangs(hall: String) -> void:
	var before := INF
	var said := []
	var right := true
	var spots := [[hall, Building.ROOMS.office_apartment[2]], [Mimic.APARTMENT, game.survivor.world_x + 400.0],
		[hall, Building.ROOMS.office_apartment[2] + 500.0], [Building.place(Building.HALLS[25][2]), 400.0]]
	for floor_number: int in [24, 23, 22, 21, 20]:
		spots.append([Building.place(Building.HALLS[floor_number][0]), 400.0])
	for spot: Array in spots:
		_clear()
		for voice in game.sounds._voices:
			voice.stop()
		game.sounds.play_flashbang(spot[0], game, spot[1])
		var file: String = game.sounds._voices[0].stream.resource_path.get_file().get_basename()
		var loud: float = game.sounds._voices[0].volume_linear
		var one := _newest()
		said.append("%s %s %.2f" % [Building.short(spot[0]), file, loud])
		right = right and game.sounds._voices[0].playing and one != null and one.words == "An explosion" and loud < before
		right = right and file == ("flashbang" if game.building.floor_of(spot[0]) == game.building.floor_of(Mimic.APARTMENT) else "flashbang_far")
		before = loud
	check("flashbangs, near and far: %s" % [said], right)
	_clear()
	for voice in game.sounds._voices:
		voice.stop()
	game.sounds.play_flashbang(Squad.ROOF, game, 400.0)
	check("one on the roof is three floors away", game.sounds._voices[0].stream.resource_path.ends_with("flashbang_far.wav") and is_equal_approx(game.sounds._voices[0].volume_linear, Sounds.FLOORS_AWAY[3]))


## Which door sounds like what, and that all who go through one use that.
func _doors(hall: String) -> void:
	var build := game.building
	var metal := Building.place("apt_2508")
	check("a wooden door from both sides", build.door_sound(hall, Mimic.APARTMENT) == "door_opens" and build.door_sound(Mimic.APARTMENT, hall) == "door_opens")
	check("metal and stairs keep theirs", build.door_sound(Building.place(Building.ROOMS.apt_2508[1]), metal) == "door" and build.door_sound(hall, Building.place("stairs_low")) == "door")
	var door: SideDoor = null
	for one in game.level.side_doors():
		if one.get_script() == SideDoor and not one.locked and not one.bolted and not one.broken and absf(one.middle() - game.survivor.world_x) > SideDoor.CLEARANCE:
			door = one
	var heard := []
	for i in 2:
		for voice in game.sounds._voices:
			voice.stop()
		door.use(game)
		heard.append([door.is_open, game.sounds._voices[0].stream.resource_path.get_file()])
	heard.sort()
	var blows := []
	for steel: bool in [false, true]:
		for voice in game.sounds._voices:
			voice.stop()
		game.mimic.place = game.level.scene_file_path
		game.mimic.x = game.survivor.world_x + 100.0
		game.mimic._sound_blow(steel, not steel)
		blows.append(game.sounds._voices.filter(func(one: AudioStreamPlayer) -> bool: return one.playing).map(func(one: AudioStreamPlayer) -> String: return one.stream.resource_path.get_file().rstrip("_0123456789.wav")))
	check("the Mimic's last blow at wood and one at metal: %s" % [blows], blows == [["door_bang", "door_breaks"], ["bang_metal"]])
	check("a door between rooms opens and closes with its own sound: %s" % [heard], heard == [[false, "door.wav"], [true, "door_opens.wav"]])


func _full() -> void:
	var hall := Building.place("hallway")
	game._show(hall)
	game.survivor.place(700.0)
	await wait(0.5)
	_clear()
	game.sounds.play_shot(Building.place("hall_24_south"), "p12_shot", game, 400.0)
	var began := Time.get_ticks_usec()
	for i in 200:
		game.heard.hear("step", hall, 1200.0 + (i % 3) * 300.0, 0.8, 0.5, 1200.0 + (i % 3) * 300.0)
	print("one sound takes ", (Time.get_ticks_usec() - began) / 200.0, " microseconds")
	for what: String in ["door", "glass", "scream", "mimic_breath", "drag", "vent_breaks"]:
		game.sounds.play_from(hall, what, game, 480.0 if what in ["door", "scream"] else 940.0, 0.9)
	check("never more than %d lines" % HeardSounds.MOST, game.heard.all.size() == HeardSounds.MOST)
	check("the shots are still among them", game.heard.all.any(func(it: HeardSounds.Sound) -> bool: return it.words == "Gunshots"))
	game.speech.say_from("Is somebody there? I heard shots.", hall, 1000.0)
	await wait(0.5)
	await picture("sound_full")
	game.bag_screen.open()
	await wait(0.6)
	await picture("sound_bag")
