extends "res://dev/hunted.gd"
## Development only: what people say can be read to its end, opened with a click or a key, scrolled, and fits every window. After
## `--`: a folder for pictures.
const LINES := ["Valkyrie-Two, this is Rynn. We need a new spark plug for the box in the west hall, the old one is burnt through.",
	"New spark plug, two field dressings and water for three days. Tell her we hold the stairs until she is back.",
	"Copy. I'll bring it with the next run."]


func _ready() -> void:
	SaveGame.file = "user://said_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	game.keys_work = false
	game.help.visible = false
	get_window().size = Vector2i(1280, 720) # without a screen it is tiny
	await wait(0.5)
	game.clock.running = false
	for one: Node in [game.squad, game.flight, game.factions, game.mimic, game.alife]:
		one.set_process(false)
	game._show(Building.place("hallway"))
	game.level.set_power(true)
	game.survivor.place(700.0)
	await _reading()
	await _calm()
	await _opening()
	await _sizes()
	print("WRONG in total: ", bad)
	get_tree().quit()


func _say_all() -> void:
	var speech := game.speech
	speech._shown.clear()
	for i in 3:
		speech.say_from(LINES[i], game.level.scene_file_path, 640.0 + i * 60.0, Speech.SHOUT, Speech.How.VOICE, ["HM1 James Rynn", "PFC Conner Wells", "Radio"][i])
		await wait(0.2)


func _is_whole(one: Speech.Heard) -> bool:
	var speech := game.speech
	return one.ink > 0.5 and one.tall >= 15.0 + speech._lines_of(one).size() * Speech.ROW - 1.0


func _click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var zoom := BagScreen.zoom_for(game.size)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.position = at * zoom
		e.global_position = e.position
		get_viewport().push_input(e, true)
	await wait(0.1)


func _reading() -> void:
	var speech := game.speech
	await _say_all()
	await wait(2.0)
	check("three at once can all be read", speech._shown.size() == 3 and speech._shown.all(_is_whole))
	await picture("said_three")
	var first := speech._shown[0]
	await wait(6.0)
	check("a long line is still whole after 8 seconds", _is_whole(first))
	check("and makes room once there was time to read it", await until(func() -> bool: return first.tall <= 14.5 or not first in speech._shown, 8.0))
	await picture("said_read")
	check("the last one stays whole", _is_whole(speech._shown[-1]))
	for i in 7:
		speech.say_from("%d. %s" % [i, LINES[0]], game.level.scene_file_path, 760.0, Speech.SHOUT, Speech.How.VOICE, "Somebody")
	await wait(0.5)
	var foot := speech._handle.end.y * BagScreen.zoom_for(game.size) / game.size.y
	check("seven at once stay in the upper part (%.2f)" % foot, foot < 0.5)
	check("and it says how many there are more (%d)" % speech._hidden, speech._hidden > 0)
	await picture("said_many")


## Loud enough for a voice from further off, and no louder.
func _just(x: float) -> float:
	var loud := 0.0
	while game.speech.reaches(game.level.scene_file_path, x, loud)[0] < 0.4:
		loud += 0.05
	return loud


## A picture like the one with six boxes: two people right here, the survivor, and voices from further off.
func _calm() -> void:
	var speech := game.speech
	var here := game.level.scene_file_path
	speech._shown.clear()
	speech._far.clear()
	game.survivor.place(700.0)
	speech.say_from("I didn't get close enough to ask.", here, 780.0, Speech.TALK, Speech.How.VOICE, "Officer Marcus Boyd")
	speech.say_mine("Hey, Officer.")
	var loud := _just(100.0)
	speech.say_from("I said out. Now.", here, 100.0, loud)
	check("a voice from further off has no box", speech._shown.size() == 2 and speech._far.size() == 1)
	await wait(1.0)
	speech.say_from("Then we aren't the only ones, and nobody up there has told us a word about it since the day before.", here, 100.0, loud)
	speech.say_from("We are still holding. That makes three of us.", here, 1300.0, _just(1300.0))
	check("the next words from there take its place", speech._far.size() == 2 and speech._far[0].words.begins_with("Then"))
	await wait(0.6)
	check("whole, not cut", speech._far.all(func(one: Speech.Heard) -> bool: return one.ink > 0.5 and " ".join(speech._lines_of(one)).ends_with(one.words)))
	await picture("said_calm")
	check("what I said goes soon", await until(func() -> bool: return speech._shown.size() == 1, 2.5))
	check("what is far goes once it was read", await until(func() -> bool: return speech._far.is_empty(), 14.0))
	check("all of it is in the list", speech.history.slice(-5).any(func(one: Speech.Heard) -> bool: return one.words == "I said out. Now."))
	speech.say_from("Where did I put it? No. No, that was before.", Building.place("hall_24_south"), 400.0, 8.0)
	await wait(0.6)
	check("out of another room as well, and it says so", speech._far.size() == 1 and speech._far[0].source != "")
	await picture("said_door")


func _opening() -> void:
	var speech := game.speech
	game.keys_work = true
	game.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var goal := game.survivor.world_x
	await _click(speech._handle.get_center())
	check("a click on the handle opens the list", speech.list.is_open)
	check("and does nothing in the room", game._goal == null and absf(game.survivor.world_x - goal) < 1.0)
	await picture("said_open")
	check("it can be scrolled", speech.list.most() > 0.0)
	await _click(speech.list.frame.get_center(), MOUSE_BUTTON_WHEEL_DOWN)
	var at := speech.list._scroll
	check("with the wheel", at > 0.0)
	speech.say_from("Quiet.", game.level.scene_file_path, 760.0, Speech.SHOUT, Speech.How.VOICE, "Somebody")
	await wait(0.1)
	check("a new line does not move what I read", speech.list._scroll > at)
	await press(KEY_DOWN)
	check("with the keys", speech.list._scroll > at)
	await _click(Vector2(speech.list.frame.end.x - 5.0, speech.list.frame.end.y - 6.0))
	check("and with the bar to the end", absf(speech.list._scroll - speech.list.most()) < 2.0)
	await _click(speech.list.close_box().get_center())
	check("the cross closes it", not speech.list.is_open)
	await _click(Vector2(speech._left() + 40.0, speech._shown[-1].top + 6.0))
	check("a click on a box opens it", speech.list.is_open)
	await press(KEY_ESCAPE)
	check("Esc closes it, and not the menu opens", not speech.list.is_open and not game.menu.visible)
	await press(KEY_L)
	check("L opens it", speech.list.is_open)
	await press(KEY_L)
	check("and closes it", not speech.list.is_open)
	check("and hides the boxes as well", speech.is_off)
	await press(KEY_L)
	check("until the next one", not speech.is_off and not speech.list.is_open)
	speech._shown.clear()
	await wait(0.2)
	await _click(speech._handle.get_center())
	check("also when nobody spoke for a while", speech.list.is_open)
	speech.open_list(false)
	game.keys_work = false


func _sizes() -> void:
	var speech := game.speech
	for window: Vector2i in [Vector2i(640, 360), Vector2i(1024, 600), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
		get_window().size = window
		await wait(0.3)
		await _say_all()
		await wait(0.8)
		var room := game.size / BagScreen.zoom_for(game.size)
		var name := "%dx%d" % [window.x, window.y]
		check("%s: whole, inside and in the upper part (%d wide of %d)" % [name, speech._wide, room.x], Vector2i(game.size) == window and speech._shown.all(_is_whole) and speech._handle.end.y < room.y * 0.5 and speech._left() > 0.0)
		await picture("said_%s" % name)
		speech.open_list()
		await wait(0.2)
		check("%s: the list as well" % name, Rect2(Vector2.ZERO, room).encloses(speech.list.frame))
		await picture("said_%s_open" % name)
		speech.open_list(false)
