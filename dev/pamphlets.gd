extends "res://dev/desk.gd"
## Development only: the Navy's leaflets. When they come down and where, who brings them in, that they can be read on the ground, on
## a wall and on the balcony, that they say what the article says and not where the flares lie, and that a save keeps them. Give a
## folder for pictures.


func _init() -> void:
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711} # people only live in a building that was dealt


func _desk() -> void:
	var event := game.factions.event("pamphlets")
	var them := game.pamphlets
	check("it comes on days 1 and 2 at 11", event.first_day == 1 and event.last_day == 2 and event.at_hour == 11.0)
	game.clock.day = 1
	game.clock.hour = 10.5
	await go("office_apartment", 700.0)
	event.update(0.25)
	check("nothing before that", them.all.is_empty())
	seed(3)
	game.clock.hour = 11.1
	event.update(0.25)
	var on := func(what: String) -> Array: return them.all.filter(func(one: Dictionary) -> bool: return one.on == what)
	print("      balconies %d of 31 or so, ground %s" % [on.call("balcony").size(), on.call("ground").map(func(one: Dictionary) -> String: return one.place)])
	check("then they lie on balconies, the roof and the fire escape", on.call("balcony").size() > 5 and on.call("ground").any(func(one: Dictionary) -> bool: return one.place == "roof") and on.call("ground").any(func(one: Dictionary) -> bool: return "escape" in one.place))
	check("none is inside yet", on.call("inside").is_empty() and on.call("wall").is_empty())
	check("one is on the balcony at home", not them.on_balcony("office_apartment").is_empty())
	await wait(3.0)
	check("the helicopter is heard inside, less than outside", them.nearness() > 0.0 and them.nearness() < 0.6 and game.sounds._loops.helicopter.volume_linear > 0.0)
	await _outside()
	await _on_the_roof()
	_people()
	await _walls()
	_words()
	_saved()
	them.since = INF
	game.clock.day = 2
	game.clock.hour = 16.0
	event.stop()
	event.update(0.25)
	var before := them.all.size()
	event.update(0.25)
	check("who slept through the second one hears nothing, but it was there", them.nearness() == 0.0 and them.all.size() >= before and not event.is_running or them.since == INF)
	game.clock.day = 3
	event.stop()
	before = them.all.size()
	for i in 8:
		event.update(0.25)
	check("none on day 3", them.all.size() == before)
	await _watched(event)


## The leaflets come while somebody else is watched, and the soldiers' own helicopter lands, stands there and leaves.
func _watched(event: WorldEvent) -> void:
	var them := game.pamphlets
	var flight := game.flight
	var loop: AudioStreamPlayer = game.sounds._loops.helicopter
	await go("office_apartment", 700.0)
	game.heard.all.clear()
	flight.stay(Flight.STAYS)
	flight._go(Flight.State.COMES)
	await wait(9.0)
	check("one that lands is heard at home (%.2f)" % loop.volume_linear, loop.volume_linear > 0.1)
	var line: Array = game.heard.all.filter(func(one: HeardSounds.Sound) -> bool: return one.words == "A helicopter")
	check("with a line: %s" % [line.map(func(one: HeardSounds.Sound) -> String: return one.where)], line.size() == 1)
	flight.lasts = Flight.COMES_FOR
	await wait(1.0)
	flight.lasts = Flight.COOLS
	await wait(8.0)
	check("once it stands there it is silent", flight.is_landed() and loop.volume_linear == 0.0)
	game.clock.day = 1
	game.clock.hour = 11.1
	event.start()
	check("no second one passes while it is there", them.nearness() == 0.0)
	event.stop()
	game.heard.all.clear()
	them.since = 0.0 # it passes right now
	check("somebody is watched", game.spectator.watch(4) and game.watching_someone())
	await wait(Pamphlets.PASSES + 1.0)
	game.spectator.stop()
	await wait(2.0)
	check("one that passed meanwhile is not heard afterwards", loop.volume_linear == 0.0 and game.heard.all.all(func(one: HeardSounds.Sound) -> bool: return not "helicopter" in one.words))
	flight._go(Flight.State.LEAVES)
	await wait(4.0)
	check("and one that takes off is", loop.volume_linear > 0.1)


func _outside() -> void:
	var them := game.pamphlets
	game.go_out(game.level.get_node("BalconyDoor") as BalconyDoor)
	await wait(3.5)
	check("on the balcony, with paper in the air", game.level.scene_file_path == Game.BALCONY and game.level.has_node("FallingPaper"))
	var paper := game.level.get_node("Pamphlet") as Pamphlet
	check("the leaflet lies there", paper.visible)
	check("there is a line for it", game._balcony_lines().any(func(line: Array) -> bool: return line[0] == "V"))
	await picture("pamphlet_balcony")
	await press(KEY_V)
	await wait(0.3)
	check("V opens it", game._is_close_up() and not game.inventory.find("phone").notes.filter(func(note: Array) -> bool: return note[0] == Pamphlet.TITLE).is_empty())
	await picture("pamphlet_read")
	await press(KEY_E)
	await wait(0.3)
	check("E puts it away, and I stay out here", not game._is_close_up() and game.level.scene_file_path == Game.BALCONY)
	them.all.erase(them.on_balcony("office_apartment"))
	them.dress_balcony(game.level)
	check("without one there is nothing to read", not paper.visible and not game._balcony_lines().any(func(line: Array) -> bool: return line[0] == "V"))
	await game.go_in()
	await wait(0.5)


func press(key: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		await wait(0.05)


func _papers(level: Level) -> Array:
	return level.get_children().filter(func(node: Node) -> bool: return node is Pamphlet)


func _on_the_roof() -> void:
	await go("roof", 900.0)
	var lie := _papers(game.level)
	check("two lie on the roof", lie.size() == 2)
	await go("roof", lie[0].position.x - 30.0)
	await wait(0.5)
	await picture("pamphlet_roof")
	game.survivor.place(lie[0].position.x)
	await wait(0.2)
	check("that is what is used there", game._selected() == lie[0])
	lie[0].use(game)
	await wait(0.2)
	check("and it opens", game._is_close_up())
	await press(KEY_E)


## Only those who live there and are at home bring one in.
func _people() -> void:
	var them := game.pamphlets
	var lives := {}
	for one: Folk in game.alife.alive():
		var band := game.alife.band_of(one)
		if band and band.home and one.place == Building.place(band.home):
			lives[band.home] = true
	for one: Dictionary in them.all:
		one.at = 0.0
	seed(1)
	them.bring_in()
	var inside := them.all.filter(func(one: Dictionary) -> bool: return one.on == "inside").map(func(one: Dictionary) -> String: return one.place)
	print("      brought in: %s of %s" % [inside, lives.keys()])
	check("somebody who is at home brings one in", not inside.is_empty() and inside.all(func(room: String) -> bool: return lives.has(room)))
	check("each hangs in its flat", inside.all(func(room: String) -> bool: return _papers(game.place_called(Building.place(room))).size() == 1))
	var size := them.all.size()
	them.bring_in()
	check("only once", them.all.size() == size)
	if not them.all.any(func(one: Dictionary) -> bool: return one.on == "wall"):
		var hung := []
		them._hang_up(inside[0], hung)
		them.all.append_array(hung)


func _walls() -> void:
	var one: Dictionary = game.pamphlets.all.filter(func(it: Dictionary) -> bool: return it.on == "wall")[0]
	await go(one.place, one.x)
	check("one hangs in the hall beside a front door (%s)" % one.place, _papers(game.level).size() >= 1 and _papers(game.level)[0].pinned)
	await wait(0.4)
	await picture("pamphlet_hall")


func _words() -> void:
	var words := Pamphlet.TEXT.to_lower()
	var paper := Pamphlet.new()
	check("it teaches the evacuation and the flare", Array(paper.tells) == ["evacuation", "flare"])
	paper.free()
	check("it asks for a flare and an ID", "signal flare" in words and "photo id" in words and "tested" in words)
	check("it does not say where flares lie", not "locker" in words and not "kept" in words)
	print("      %d lines" % Words.wrap(Pamphlet.TEXT, Pamphlet.PamphletPaper.BROAD - 20.0).size())
	check("it fits on one paper", Words.wrap(Pamphlet.TEXT, Pamphlet.PamphletPaper.BROAD - 20.0).size() <= 24)


func _saved() -> void:
	var them := game.pamphlets
	var before := them.all.duplicate(true)
	var papers := _papers(game.level).size()
	them.from_save(JSON.parse_string(JSON.stringify(them.to_save())))
	check("a save keeps them", them.all.size() == before.size() and _papers(game.level).size() == papers)
