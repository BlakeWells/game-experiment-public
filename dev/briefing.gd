extends "res://dev/flats.gd"
## Development only: the first morning of the detective. The officers form up, the Lieutenant comes over and asks what to do next, and what the
## detective answers is done. Then L, the ID and the tablet in the talk box.

var boss: Officer
var troopers: Array


func _ready() -> void:
	SaveGame.file = "user://briefing_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	SaveGame.pending = {}
	Careers.next = {chosen = "police", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.help.visible = false
	await wait(0.2)
	var part: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else "start"
	check("the detective comes first in the menu", CareerPage.new().career == "police")
	boss = game.alife.quartermaster.head()
	troopers = game.alife.briefing._troopers()
	await call(part)
	Careers.begin({})
	SaveGame.forget(SaveGame.file)
	print("WRONG in total: ", bad)
	get_tree().quit()


func _place_of(one: Folk) -> String:
	return "%s %.0f" % [Building.short(one.place), one.x]


func start() -> void:
	print("   ", ([boss] + troopers).map(_place_of))
	check("they form up", game.alife.briefing.is_on)
	check("she comes and asks", await until(func() -> bool: return Conversation.current(game) != null, 40.0))
	var box := Conversation.current(game)
	if box == null:
		print("   ", ([boss] + troopers).map(func(one: Folk) -> String: return _place_of(one)))
		return
	print("   ", ([boss] + troopers).map(_place_of), " me %.0f  " % game.survivor.world_x, box._said)
	for line: String in box._answers:
		print("      ", line)
	await wait(1.5)
	await shot("briefing")
	check("it is the Lieutenant", box.with == boss)
	var spots := ([boss] + troopers).map(func(one: Folk) -> float: return one.x)
	spots.sort()
	check("both troopers are in line and nobody stands on another", troopers.all(func(one: Folk) -> bool: return one.place == boss.place and absf(one.x - boss.x) < 220.0) and spots[1] - spots[0] > 25.0 and spots[2] - spots[1] > 25.0)
	_says("What do we know so far?")
	_says("How much food and water do we have?")
	check("what was asked is gone", not box._answers.has("How much food and water do we have?") and not box._answers.has("What do we know so far?"))
	_says(box._answers.filter(func(line: String) -> bool: return "guards the base" in line and "patrols" in line)[0])
	print("   ", troopers.map(func(one: Officer) -> Array: return [one.says, game.alife.orders.order_of(one).get("what", "")]))
	check("both have their orders", game.alife.orders.order_of(troopers[0]).get("what", "") == "stay" and game.alife.orders.order_of(troopers[1]).get("what", "") == "patrol")
	box.close()
	await wait(4.0)
	check("the line breaks up", not game.alife.briefing.is_on and not game.alife.briefing.is_open)
	await wait(12.0)
	print("   ", ([boss] + troopers).map(_place_of))
	check("she does not ask again", Conversation.current(game) == null)
	boss.enter(game.level.scene_file_path, game.survivor.world_x + 60.0)
	boss.use(game)
	box = Conversation.current(game)
	check("it can be planned again", box != null and box._answers.has("Let's plan what we do next."))
	_says("Let's plan what we do next.")


func _says(line: String) -> void:
	var box := Conversation.current(game)
	box.pick(box._answers.find(line))
	print("      %s  ->  %s" % [line, box._said])


## The detective walks off at once: they break up, and she asks later.
func leaves() -> void:
	game.teleport(Building.place("hall_20_north"), 600.0)
	check("they give up", await until(func() -> bool: return not game.alife.briefing.is_on, 90.0))
	print("   ", _place_of(boss), " ", game.alife.greetings._soon)
	check("she still wants to know", game.alife.briefing.is_open)
	check("not at once", not game.alife.briefing.is_ready() or game.alife.briefing._next == 0.0)
	game.alife.briefing._next = 0.0
	game.teleport(boss.place, clampf(boss.x + 120.0, 60.0, 2000.0))
	await wait(1.0)
	print("   ", _place_of(boss), " me %.0f " % game.survivor.world_x, Openers.choose(game, boss), " ", game.alife.greetings._soon, " at ", game.traces.now())
	for i in 12: # she has other things to do, so I come by where she is
		if Conversation.current(game):
			break
		if boss.place == game.level.scene_file_path and absf(boss.x - game.survivor.world_x) > 200.0:
			game.teleport(boss.place, clampf(boss.x + 120.0, 60.0, 2000.0))
		await wait(3.0)
	check("and asks", await until(func() -> bool: return Conversation.current(game) != null, 40.0))
	print("   ", Conversation.current(game)._said if Conversation.current(game) else "nothing")
	check("what to do next", not game.alife.briefing.is_open)


func shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shot_%s.png" % file)


func _press(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
	await wait(0.4)


## L, the ID and the tablet.
func papers() -> void:
	game.alife.briefing.is_on = false
	game.alife.briefing.is_open = false
	game.teleport(Building.place("hall_23_west"), 500.0)
	await wait(0.6)
	var all: Array = game.alife.alive().filter(func(who: Folk) -> bool: return Requests.can_ask(who) and who.mind.madness == "" and who is not Outlaw and Residents.called(who.called) and not Residents.called(who.called).career)
	var one: Civilian = all.filter(func(who: Folk) -> bool: return game.alife.holding.has_papers(who))[0]
	var other: Civilian = all.filter(func(who: Folk) -> bool: return not game.alife.holding.has_papers(who))[0]
	for who: Civilian in [other, one]:
		who.enter(game.level.scene_file_path, game.survivor.world_x + 60.0)
		who.x = game.survivor.world_x + 60.0
		who.memory.met = true
		who.mind.opinions.all.clear()
		await wait(0.1)
		if Conversation.current(game):
			Conversation.current(game).close()
		who.use(game)
		var box := Conversation.current(game)
		check("the detective can ask %s for the ID" % Names.shown(who), box != null and box._answers.has(Papers.POLICE))
		check("without turning a page (%d)" % box.rows().find(box._answers.find(Papers.POLICE)), box._topics.is_empty() or box._of("Ask").find(box._answers.find(Papers.POLICE)) < Conversation.ROWS - 1)
		if who == other:
			_says(Papers.POLICE)
			check("that one has none, and stays a stranger", box._theirs.is_empty() and not Names.knows(who))
			who.enter(Building.place("hall_24_west"), 300.0)
			continue
		await _press(KEY_T)
		check("the tablet opens and does not say who it is", box.register.is_open and Register.all()[Register.chosen].name != who.called)
		_says(Papers.POLICE)
		check("the ID has the name on it, the tablet turns to it", box._theirs.name == who.called and Names.knows(who) and Register.all()[Register.chosen].name == who.called)
		check("it is not asked twice", not box._answers.has(Papers.POLICE))
		await wait(1.0)
		await shot("papers")
		await _press(KEY_PAGEDOWN)
		check("the list turns", Register.all()[Register.chosen].name != who.called)
		await _press(KEY_L)
		check("L puts the box away, and what is said with it", box.is_away and game.speech._is_away() and Conversation.current(game) == box)
		var said := box._said
		await _press(KEY_1)
		check("nothing is answered unseen", box._said == said)
		await shot("away")
		await _press(KEY_L)
		check("L brings it back", not box.is_away and not game.speech._is_away())
		await _press(KEY_ESCAPE)
		check("Escape ends it", Conversation.current(game) == null)
	await _press(KEY_L)
	check("L opens what was heard", game.speech.list.is_open)
	await _press(KEY_L)
	check("L again hides everything that is said", not game.speech.list.is_open and game.speech.is_off)
	await _press(KEY_L)
	check("and once more shows it", not game.speech.is_off)
	var it := game.converts.make(0)
	check("what only looks like a resident is asked the same", it != null and Papers.talk_of(game, it, it.talk()).nodes.has("papers_back") and Papers.asks(game, it).has("answers_of"))
	print("   ", it.called, " ", Papers.asks(game, it), " says it lives in ", it.words().get("wrong"), ", the list says ", Residents.called(it.called).get("room"))
