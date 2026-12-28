extends "res://dev/hunted.gd"
## Development only: what comes through radios and intercoms when the Mimic is near, the static around voices, and the sound of a
## television, and what it does to voices on a radio. After `--`: "film" to only play it, for --write-movie <file.avi> --fixed-fps 20.

const FAR_HALL := "hall_25_south"
var radio := Item.new("receiver")


func _ready() -> void:
	SaveGame.file = "user://interference_test.save"
	PixelLight.restless = 0.0
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	game.keys_work = false
	game.help.visible = false
	seed(5)
	await wait(0.4)
	game.clock.running = false
	for one: Node in [game.squad, game.flight, game.factions, game.mimic, game.alife]:
		one.set_process(false)
	radio.charge = 1.0
	if "film" in OS.get_cmdline_user_args():
		await _film()
	else:
		await _check_all()
		print("WRONG in total: ", bad)
	get_tree().quit()


func _it_is(where: String, x: float) -> void:
	game.mimic.place = Building.place(where)
	game.mimic.x = x
	game.mimic.state = Mimic.State.LISTEN
	game.mimic._wait = 99.0


func _nowhere() -> void:
	game.mimic.state = Mimic.State.AWAY


func _from() -> Array:
	return Interference.sources(game).filter(func(one: Dictionary) -> bool: return not one.has("words")).map(func(one: Dictionary) -> int: return one.from)


## Where only the voice with the letters comes from.
func _letters() -> Array:
	return Interference.sources(game).filter(func(one: Dictionary) -> bool: return one.has("words")).map(func(one: Dictionary) -> int: return one.from)


## What begins within so many seconds, counted without waiting.
func _begins(seconds: float) -> Array:
	var it := game.sounds.interference
	var all := []
	it.player.stop()
	while seconds > 0.0:
		it.update(game, 0.1)
		if it.player.playing:
			all.append([it.plays, it.from])
			it.player.stop()
			seconds -= 4.0 # about as long as one lasts
		seconds -= 0.1
	return all


func _check_all() -> void:
	const R := Interference.From
	game.set_process(false) # nothing but what is called here
	var set_here := game.level.get_node("Radio") as Radio
	var intercom := RoomCalls.intercom_in(game.level)
	intercom.broken = true
	set_here._switch(false)
	_nowhere()
	check("nothing while it is away", _from() == [])
	_it_is("hallway", 400.0)
	check("nor right outside the door without a radio, but faint letters", _from() == [] and _letters() == [R.ROOM])
	game.inventory.pockets[1] = radio
	check("nor with one that is off", _from() == [])
	radio.runs = true
	check("one that is on gets it", _from() == [R.CARRIED])
	_it_is("hall_24_south", 400.0)
	check("from the next floor only the letters", _from() == [] and _letters() == [R.CARRIED])
	_it_is("hall_23_south", 400.0)
	var got_far := _begins(900.0)
	check("from two floors away too, and nothing else: %d in 15 minutes" % got_far.size(), got_far.size() >= 5 and got_far.size() <= 15 and got_far.all(func(one: Array) -> bool: return one == ["warn_words", R.CARRIED]))
	game.sounds.interference._words_in = 0.0
	_it_is("hall_22_south", 400.0)
	check("not from three", _from() == [] and _letters() == [])
	_it_is("hallway", 400.0)
	radio.runs = false
	set_here._switch(true)
	check("so does the one in the room that is on: %s" % [_from()], _from() == [R.SET])
	set_here._switch(false)
	intercom.broken = false
	intercom.volume = 2
	game.building.camp = false
	var line := intercom.can_speak(game)
	check("an intercom that works, one door away (line: %s): %s" % [line, _from()], line and _from() == [R.INTERCOM])
	var two := game.building.ways(Building.place("hallway")).map(func(way: Array) -> String: return way[0]).filter(func(path: String) -> bool: return path != game.level.scene_file_path)
	_it_is(Building.short(two[0]), 400.0)
	check("two away only the letters: %s" % [_letters()], _from() == [] and _letters() == [R.INTERCOM])
	_it_is("hallway", 400.0)
	intercom.volume = 0
	check("not turned off", _from() == [] and not R.INTERCOM in _letters())
	_it_is("office_apartment", game.survivor.world_x + 200.0)
	check("in the same room with bare ears", _from() == [R.ROOM])
	var got := _begins(300.0)
	var words := got.filter(func(one: Array) -> bool: return one[0] == "warn_words").size()
	check("first static, then of all kinds, with rests: %d in 5 minutes" % got.size(), got[0] == ["warn_static", R.ROOM] and got.size() > 8 and got.size() < 40 and ["warn_static", "warn_words", "warn_search"].all(func(kind: String) -> bool: return [kind, R.ROOM] in got))
	check("the alphabet only once in a while: %d" % words, words >= 1 and words <= 5)
	radio.runs = true
	_it_is(FAR_HALL, 700.0)
	var far := _begins(600.0).size()
	_it_is("hallway", 400.0)
	var near := _begins(600.0).size()
	check("seldom far away, often close: %d and %d in 10 minutes" % [far, near], far > 3 and near > far)
	_nowhere()
	game.sounds.interference.update(game, 0.1)
	var loops := game.sounds._loops
	for i in 60:
		game.sounds.update(game, 0.05)
	check("a radio that is on is silent", loops.am_static.volume_linear == 0.0)
	game.speech.say_from("All stations, this is a test.", game.level.scene_file_path, game.survivor.world_x, Speech.TALK, Speech.How.RADIO, "Pocket radio")
	for i in 20:
		game.sounds.update(game, 0.05)
	check("static around a voice", loops.am_static.volume_linear > 0.1)
	for i in 200:
		game.sounds.update(game, 0.05)
	check("and not after it", loops.am_static.volume_linear == 0.0)
	_check_voices()
	check("a television that is off is silent", loops.tv.volume_linear == 0.0)
	await _to_a_tv()
	for i in 40:
		game.sounds.update(game, 0.05)
	check("one that is on is not", loops.tv.volume_linear > 0.1)


const LINE := "All units, somebody was seen on the stairs near floor twenty four. Stay inside and keep the doors locked."


func _check_voices() -> void:
	var it := game.sounds.interference
	var lost := func(line: String) -> int: return line.count("...")
	check("clear while it is away", it.over_the_air(game, LINE) == LINE)
	_it_is(FAR_HALL, 700.0)
	var far := it.over_the_air(game, LINE)
	_it_is("office_apartment", game.survivor.world_x + 100.0)
	var near := it.over_the_air(game, LINE)
	print(far, "\n", near)
	check("broken with it near, worse the closer it is", far != LINE and lost.call(near) > lost.call(far))
	_it_is("hall_22_south", 900.0)
	check("clear with it on another floor", it.over_the_air(game, LINE) == LINE)
	var man := game.squad.called("conner")
	man.enter(Building.place("hall_22_south"), 850.0)
	man.does = Soldier.Does.STANDS
	check("but not from somebody it stands beside", it.over_the_air(game, LINE, man) != LINE)
	check("its own voice is as clear as any", it.over_the_air(game, LINE, game.mimic) == LINE)
	_it_is("hallway", 400.0)
	var m := game.mimic
	m.met = 1
	m.sounds.clear()
	var radio_here := game.level.get_node("Radio") as Radio
	radio_here._switch(true)
	game.survivor.place(radio_here.position.x + 40.0)
	_it_is("office_apartment", radio_here.position.x + 300.0)
	for i in 10:
		radio_here.work(game, game.level.scene_file_path, 1.0)
	var from_set := m.sounds.size()
	radio_here._switch(false)
	_near_the_door()
	m.sounds.clear()
	it.player.stop()
	game.be_heard_by_radio(Handsets.SOUNDS)
	check("from the hall it hears a voice on the radio of somebody inside: %s, and the one in the room: %d" % [m.sounds, from_set], m.sounds.size() == 1 and from_set == 1)
	m.sounds.clear()
	game.be_heard_by_radio(0.2)
	check("not what is hardly there", m.sounds.is_empty())
	_it_is("hall_24_south", 400.0)
	game.be_heard_by_radio(1.0)
	_it_is(FAR_HALL, 400.0)
	game.be_heard_by_radio(1.0)
	check("nor from further off, however loud", m.sounds.is_empty())
	_near_the_door()
	radio.runs = true
	var plugged := func(on: bool) -> int:
		radio.quiet = on
		m.sounds.clear()
		it._begin(game, {from = Interference.From.CARRIED, near = 0.7, x = game.survivor.world_x, loud = 0.6}, "warn_static")
		it.player.stop()
		return m.sounds.size()
	check("static in a pocket is heard too, not with headphones", plugged.call(false) == 1 and plugged.call(true) == 0)
	radio.quiet = false
	var cuts := 0
	_it_is("office_apartment", game.survivor.world_x + 100.0)
	for i in 40:
		it.player.stop()
		it._quiet_for = INF
		it._cuts = false
		it.over_the_air(game, LINE)
		cuts += int(it._cuts)
	check("static often cuts in: %d of 40" % cuts, cuts > 15 and cuts < 40)
	it._quiet_for = 1.0
	it._cuts = false
	for i in 20:
		it.over_the_air(game, LINE)
	check("not right after the last", not it._cuts)
	_nowhere()


## Both on their side of the door of this flat.
func _near_the_door() -> void:
	var way := game.building.way_to(game.level.scene_file_path, Building.place("hallway"))
	game.survivor.place(way[1] + (60.0 if way[1] < 400.0 else -60.0))
	_it_is("hallway", way[2])


func _to_a_tv() -> void:
	for room: String in ["office_apartment"] + Building.ROOMS.keys():
		var all := game.place_called(Building.place(room)).get_children().filter(func(node: Node) -> bool: return node is Television)
		if all:
			game._show(Building.place(room))
			game.survivor.place(all[0].position.x - 50.0)
			game.level.set_power(true)
			await wait(0.3)
			var tv: Television = all[0]
			tv._light.switched_on = true
			tv._light.powered = true
			return
	check("there is a television", false)


# --- the film ------------------------------------------------------------------------------------------------------------------

var _title := Label.new()


func _says(words: String) -> void:
	_title.text = words


func _plays(what: String, source: int) -> void:
	var it := game.sounds.interference
	var all := Interference.sources(game).filter(func(one: Dictionary) -> bool: return one.from == source)
	if all.is_empty():
		print("WRONG nothing to play ", what, " from")
		return
	it._begin(game, all[0], what)
	it._in = 60.0 # the film decides what comes next
	print(what, " ", source, " ", it._loud)
	await wait(5.2)


func _speaks(line: String, how := -1.0) -> void:
	var it := game.sounds.interference
	it._cuts = false
	it._quiet_for = INF if how > 0.0 else 0.0
	var words := it.over_the_air(game, line)
	if how > 0.0: # the film does not leave it to chance
		it._cuts = true
		it._in = Speech.how_long(line) * how
	else:
		it._in = 60.0
	game.sounds.play("radio_click", game, game.survivor.world_x, 0.3)
	game.speech.say_from(words, game.level.scene_file_path, game.survivor.world_x, Speech.TALK, Speech.How.RADIO, "Pocket radio")


func _film() -> void:
	const R := Interference.From
	const CALL := "Any unit, this is Bataan. Two men are on the way up to floor twenty six. Say your position."
	var over := CanvasLayer.new()
	over.layer = 100
	add_child(over)
	_title.position = Vector2(0, 640)
	_title.size = Vector2(1280, 40)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_constant_override("outline_size", 8)
	_title.add_theme_color_override("font_outline_color", Color.BLACK)
	over.add_child(_title)
	_nowhere()
	RoomCalls.intercom_in(game.level).broken = true
	var door: float = Building.ROOMS.office_apartment[3]
	game.survivor.place(door - 160.0 if door > 400.0 else door + 160.0)
	game.level.set_power(true)
	game.inventory.pockets[1] = radio
	radio.runs = true
	_says("1. Radio, the Mimic is far away")
	await wait(1.0)
	_speaks(CALL)
	await wait(8.5)
	_says("2. The same call, the Mimic is on this floor")
	_it_is(FAR_HALL, 700.0)
	_speaks(CALL)
	await wait(8.5)
	_says("3. The same call, the Mimic is outside the door: static cuts in")
	_it_is("hallway", 400.0)
	_speaks(CALL, 0.45)
	await wait(10.0)
	for i in 3:
		_says("4. Now and then when it is close: the broken alphabet (%d of 3)" % (i + 1))
		await _plays("warn_words", R.CARRIED)
	_says("")
	_nowhere()
	await wait(1.0)
