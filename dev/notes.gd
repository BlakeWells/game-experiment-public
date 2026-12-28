extends "res://dev/flats.gd"
## Development only: the patch notes in the main menu. The newest ones have to be about the version in version.txt,
## all of them have to fit, and the page has to work with keys and mouse. After `--`: the folder for pictures.
const FILE := "user://test_notes.save"


func _ready() -> void:
	SaveGame.file = FILE
	Settings.file = FILE + ".cfg"
	Menu.shown = false
	SaveGame.pending = {}
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene = null # else this node is thrown away with it
	get_window().unfocusable = true
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await wait(0.8)
	game = get_tree().current_scene as Game
	await _page()
	SaveGame.forget(FILE)
	print("WRONG in total: ", bad)
	get_tree().quit(mini(bad, 1))


func _page() -> void:
	var menu := game.menu
	var notes := menu.notes
	check("the menu offers them", "notes" in menu.rows())
	check("the menu knows whether this version is rough", menu._is_rough == PatchNotes.is_rough())
	await picture("notes_menu")
	await click(menu.box(menu.rows().find("notes")).get_center() * menu.scale)
	check("a click opens them", menu.page == Menu.Page.NOTES and notes.visible)
	_texts(notes)
	await picture("notes_newest")
	await click(notes.box(2).get_center() * menu.scale)
	check("a click picks a version", notes.chosen == 2)
	await press(KEY_DOWN)
	check("the next one with a key", notes.chosen == 3)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	Input.parse_input_event(wheel)
	await get_tree().process_frame
	await get_tree().process_frame
	check("the wheel moves the list", notes.first == 3 and notes.chosen == 3)
	await press(KEY_END)
	check("down to the first version", notes.chosen == notes.all.size() - 1 and notes.box(notes.chosen).end.y < notes.back_box().position.y)
	await picture("notes_oldest")
	await press(KEY_ESCAPE)
	check("Esc goes back", menu.page == Menu.Page.MAIN and not notes.visible and menu.visible)
	menu._press("notes")
	await get_tree().process_frame
	await click(notes.back_box().get_center() * menu.scale)
	check("so does Back", menu.page == Menu.Page.MAIN and not notes.visible)


func _texts(notes: PatchNotes) -> void:
	check("there are notes", not notes.all.is_empty())
	if notes.all.is_empty():
		return
	check("the newest are about this version: %s, %s" % [notes.all[0].version, Menu._version()], notes.all[0].version == Menu._version())
	var named := {}
	for one: Dictionary in notes.all:
		if named.has(one.version) or not one.title or one.notes.is_empty():
			check("%s is there once, with a title and notes" % one.version, false)
		named[one.version] = true
		if PatchNotes.wide_of(one.title) > PatchNotes.room(one) or PatchNotes.wide_of(one.version) > PatchNotes.TITLE_AT - 12.0:
			check("the title of %s fits into the list" % one.version, false)
		if notes.depth(one) > 354.0: # the lowest window is 360 high
			check("the notes of %s fit on the page (%.0f)" % [one.version, notes.depth(one)], false)
