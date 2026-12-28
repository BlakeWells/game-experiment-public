extends Node
## Development only: the page for groups and people in the map maker, and whether the game then does what it says there. Its
## map is removed at the end. After `--` a folder for pictures.

var _wrong := 0
var _to := ""


func _ready() -> void:
	_to = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else ""
	SaveGame.file = "user://map_people_test.save"
	SaveGame.start_new()
	reparent.call_deferred(get_tree().root)
	await _wait(2)
	get_tree().current_scene = null
	MapEditor.enter(get_tree())
	await _wait(5)
	await _go_through()
	print("WRONG in total: %d" % _wrong)
	SaveGame.forget("user://map_people_test.save")
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func check(words: String, right: bool) -> void:
	_wrong += 0 if right else 1
	print("%s %s" % ["ok   " if right else "WRONG", words])


func _shoot(called: String) -> void:
	await _wait(4)
	if _to:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_to, called])


func _button(words: String, inside: Node) -> Button:
	for one: Button in inside.find_children("*", "Button", true, false):
		if one.text.strip_edges().begins_with(words):
			return one
	return null


func _press(words: String, inside: Node) -> void:
	var one := _button(words, inside)
	if one == null:
		check("there is a button \"%s\"" % words, false)
		return
	if one.toggle_mode:
		one.button_pressed = not one.button_pressed
	else:
		one.pressed.emit()
	await _wait(3)


func _write(words: String, editor: MapEditor) -> void:
	editor.asks._answer(words)
	await _wait(3)


func _go_through() -> void:
	var editor := get_tree().current_scene as MapEditor
	editor.new_original()
	await _wait(2)
	await _write("People check", editor)
	await _wait(5)
	var id: String = MapEditor.map.id
	await _press("People", editor._bar)
	var page := editor._people
	check("the page opens, with five groups and nobody in the building", editor.page == MapEditor.Page.PEOPLE and page.groups().size() == 5 and page.people().is_empty())
	await _shoot("people_empty")
	await _press("Add a group", page)
	await _write("Holdouts", editor)
	await _press("Add a group", page)
	await _write("Looters", editor)
	check("two groups are added", page.groups().has("holdouts") and page.groups().has("looters"))
	page.set_feeling("looters", "holdouts", -1.0)
	page.set_feeling("looters", "military", -1.0)
	await _shoot("people_group")
	page.add_person("Test One", "holdouts")
	page.set_person("test_one", "home", "apt_2404")
	page.set_person("test_one", "gun", "p12")
	page.set_person("test_one", "career", "nurse")
	page.set_person("test_one", "woman", true)
	page._give_body("old", "test_one")
	var her: Dictionary = page.person("test_one")
	check("another body from the list, and back to a woman", her.body == "old" and not her.woman)
	await _shoot("people_old")
	page._give_body("woman", "test_one")
	her = page.person("test_one")
	check("she is a woman again", her.woman and her.body == "")
	page.set_person("test_one", "lines", ["Who sent you?"])
	await _shoot("people_person")
	page.double_person("test_one")
	page.join("test_one", page.chosen[1])
	check("another one like her, and they go about together", page.people().size() == 2 and MapPeople.band_of(page.people()[1]) == "test_one" and page.people()[1].home == "apt_2404")
	page.add_person("Test Two", "looters")
	page.set_person("test_two", "does", "hunts")
	check("the check says that somebody hunts without a gun", MapPeople.problems(MapEditor.map).size() == 1)
	editor.undo()
	check("undo takes back one step", page.person("test_two").get("does", "") == "")
	editor.redo()
	page.remove_group("holdouts")
	check("a group that goes takes its people along", page.people().size() == 1)
	editor.undo()
	check("and undo brings them back", page.people().size() == 3 and page.feeling("looters", "holdouts") == 0)
	for one: Array in [["group", "military"], ["group", "mimics"], ["group", "survivors"], ["person", "test_two"]]:
		page.chosen = one
		page.fill()
		await _wait(1)
	await _change_the_cast(editor, page)
	editor.try_out("apt_2404")
	await _wait(40)
	var game := get_tree().current_scene as Game
	check("the game begins with all of them (%d)" % game.alife.people.size(), game.alife.people.size() == 3)
	var alife := game.alife
	var one := alife.person("test_one")
	check("each is at home, or on the way in from below", one.place == Building.place("apt_2404") and alife.person("test_two").is_out())
	check("they are each other's enemies, and the soldiers' too", alife.is_hostile(one, alife.person("test_two")) and game.factions.of("military").is_hostile_to("looters"))
	check("she says what was written for her", "Who sent you?" in one.lines())
	await _shoot("people_in_game")
	await _is_the_cast_changed(game)
	MapEditor.come_back(get_tree())
	await _wait(5)
	DirAccess.remove_absolute(GameMap.file_of(id))
	for ending: String in [".old", ".before"]:
		DirAccess.remove_absolute(GameMap.file_of(id) + ending)


## The buttons of the page, for those whom the game brings.
func _change_the_cast(editor: MapEditor, page: MapPeople) -> void:
	for who: String in Cast.WHO:
		page.chosen = ["cast", who]
		page.fill()
		await _shoot("cast_" + who)
		for part: Array in Cast.about(who):
			for one: Dictionary in part[1]:
				check("%s: %s, %s" % [who, one.words, Cast.words(one, one.first)], _button(one.words, page) != null or page.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text == one.words))
	page.chosen = ["cast", "james"]
	page.fill()
	await _wait(2)
	await _press("+", page._page)
	check("one press makes his health 110 percent", is_equal_approx(page.changed_of("james").get("health", 0.0), 1.1))
	await _press("Original", page._page)
	check("one press on the original, and the map keeps nothing of it", not editor.map.cast.has("james"))
	for one: Array in [["james", "health", 2.0], ["james", "aim", 1.5], ["james", "magazines", 9], ["james", "lines", ["First.", "Last."]], ["james", "knows", ["holes"]], ["conner", "pace", 1.2], ["conner", "far", 800.0], ["conner", "brave", 0.5],
			["pilot", "rounds", 5], ["father", "bears", 60.0], ["father", "abilities", ["climbs"]], ["father", "grows", false], ["convert", "most", 0]]:
		page.set_cast(one[0], one[1], one[2])
	page.chosen = ["cast", "james"]
	page.fill()
	await _shoot("cast_changed")
	var scroll := page._page.get_parent() as ScrollContainer
	scroll.scroll_vertical = 200
	await _wait(2)
	page.set_cast("james", "burst", 4)
	await _wait(4)
	check("the page stays where it was scrolled to (%d)" % scroll.scroll_vertical, scroll.scroll_vertical == 200)
	page.set_cast("james", "burst", 3)
	page.set_back("pilot")
	check("back to the original as a whole", page.changed_of("pilot").is_empty() and page.changed_of("james").size() == 5)


## The same in the game. Whatever was not changed is what the scripts say.
func _is_the_cast_changed(game: Game) -> void:
	var james := game.squad.called("james")
	var conner := game.squad.called("conner")
	var pilot := game.squad.pilot
	check("Rynn carries nine magazines, and the rest as before", james.kit.magazines == 9 and james.kit.rounds == Soldier.FULL.rounds and conner.kit == Soldier.FULL and pilot.kit == Pilot.CARRIES)
	james.be_hurt(0.4)
	conner.be_hurt(0.4)
	check("the same hit takes half as much from him", is_equal_approx(james.needs.levels.health, 0.8) and is_equal_approx(conner.needs.levels.health, 0.6))
	james.x = 0.0
	conner.x = 0.0
	james.walk_to(500.0, Person.WALKS, 1.0)
	conner.walk_to(500.0, Person.WALKS, 1.0)
	check("Wells is faster", is_equal_approx(conner.x, james.x * 1.2))
	check("Wells sees further, Rynn as before", game.squad.senses.of(conner).far == 800.0 and game.squad.senses.of(james).far == 640.0)
	check("one knows about the holes, the other can be scared now", james.mind.knows_that("holes") and not conner.mind.knows_that("holes") and conner.mind.brave == 0.5)
	game.squad.task = Squad.Task.POST
	game.squad.men.assign([james, conner])
	check("they stand for less long", game.squad._stands_for() < Squad.STANDS_FOR * 0.7)
	check("he says his own words", game.squad.lines_for(james)[0] == "First." and game.squad.lines_for(james)[-1] == "Last.")
	check("the Father stands more, climbs from the start and learns nothing else", game.mimic._toughness() > 55.0 and game.mimic.has_ability("climbs") and game.mimic.grow("shot") == "")
	game.converts.turning.pushed = true
	check("no converts, not even when it is asked to make one", not game.converts.turning.wants())
