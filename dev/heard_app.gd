extends "res://dev/hunted.gd"
## Development only: the app "Heard" with whatever can stand in it: a full list, long names, places and lines, old saves,
## speakers who are gone, and lines that come in while it is open. A text that never gets short enough used to freeze the
## game here. After `--`: a folder for pictures.

const LONG := "I heard that thing on the stairs an hour ago and I am not going back there, not for food, not for water and not for you, so stop asking me."


func _ready() -> void:
	SaveGame.file = "user://heard_app_test.save"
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
	_cuts()
	await _full()
	await _gone()
	await _while_open()
	await _old_save()
	print("WRONG in total: ", bad)
	get_tree().quit()


## No text and no width may keep it busy forever.
func _cuts() -> void:
	var fits := true
	for words: String in ["", "a", "...", "Somebody", LONG]:
		for wide in range(-40, 130):
			var got := PhonePage._cut(words, wide)
			fits = fits and (got == "" or PhonePage._wide(got) <= wide)
	check("whatever is cut fits, also where there is no room at all", fits)


func _open() -> PhonePage:
	var phone := Item.new("phone")
	phone.charge = 1.0
	game.bag_screen.open()
	await wait(0.3)
	game.bag_screen._open_phone(phone)
	var page: PhonePage = game.bag_screen.page
	page.app = "Heard"
	await wait(0.2)
	return page


## Everybody's name with every place, as long as the list may be.
func _full() -> void:
	var speech := game.speech
	speech.history.clear()
	var names := ["You", "?", "", "Another voice", "At the door", "Cockpit radio", "Intercom", "A neighbour with a very long name indeed"]
	for id: String in Careers.ALL:
		names.append(Careers.ALL[id].name)
	var rooms := ["", "Hallway"]
	for path: String in game._places:
		rooms.append((game._places[path] as Level).place_name)
	for i in Speech.KEEPS + 20:
		speech.note(names[i % names.size()], ["", "...", "Contact!", LONG, LONG + "\n" + LONG][i % 5], Speech.INK, ["", "", "through a door", "round the corner"][i % 4])
		speech.history[-1].room = rooms[i % rooms.size()]
		speech.history[-1].day = 1 + i / 40
	check("the list ends at %d lines" % Speech.KEEPS, speech.history.size() == Speech.KEEPS)
	var page := await _open()
	await picture("heard_full")
	var pages := 1
	while page.buttons().has("older") and pages < 500:
		page.click(page.buttons().older.get_center())
		pages += 1
		await get_tree().process_frame
		await get_tree().process_frame
	check("all %d pages turn, down to the oldest" % pages, pages > 20 and pages < 500)
	await picture("heard_oldest")
	while page.buttons().has("newer"):
		page.click(page.buttons().newer.get_center())
	await wait(0.1)
	check("and back to the newest", page.heard._turned == [0])
	game.bag_screen.close()


## Whoever spoke may be dead, turned or gone for good.
func _gone() -> void:
	game._show(Building.place("hallway"))
	game.level.set_power(true)
	game.survivor.place(500.0)
	var one := game.alife.add({id = "Mara", name = "Mara"})
	game.alife._comes(one)
	one.enter(Building.place("hallway"), 640.0)
	one.start(Soldier.Does.STANDS)
	await wait(0.3)
	game.speech.say("Did you hear that?", one)
	check("she is heard", game.speech.last == "Did you hear that?")
	game.alife.people.erase(one)
	one.free()
	await wait(0.3)
	await _open()
	check("the line of somebody who is gone still shows", game.speech.history[-1].words == "Did you hear that?")


func _while_open() -> void:
	var page: PhonePage = game.bag_screen.page
	page.click(page.buttons().older.get_center())
	await wait(0.1)
	for i in 30:
		game.speech.say_from(LONG, game.level.scene_file_path, 520.0, Speech.SHOUT, [Speech.How.RADIO, Speech.How.DOOR, Speech.How.VOICE][i % 3])
		await get_tree().process_frame
	await wait(0.2)
	check("lines come in while it is open", game.speech.history[-1].words == LONG and page.buttons().has("older"))
	game.bag_screen.close()


func _old_save() -> void:
	var kept: Array = JSON.parse_string(JSON.stringify(game.speech.to_save()))
	game.speech.from_save(kept)
	await _open()
	check("and a saved list opens", game.speech.history.size() == kept.size())
	game.speech.from_save([])
	await wait(0.1)
	check("an empty one too", not game.bag_screen.page.buttons().has("older"))
	game.bag_screen.close()
