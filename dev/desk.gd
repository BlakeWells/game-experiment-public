extends "res://dev/boxes.gd"
## Development only: the desktop of the computers. Icons, menu and bar open programs, windows move, shrink and close,
## articles come out of the text file, notes and marks are kept in a saved game. Give a folder for pictures.

const NEWS := "// not shown\n# First headline\nby: Somebody\ndate: Tuesday\nThe first line: with a colon.\nThe second.\n\n# Later\nday: 3\nOnly from day three.\n"


func _ready() -> void:
	SaveGame.file = "user://desk_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	await wait(0.6)
	game.mimic.state = Mimic.State.AWAY
	game.mimic.set_process(false)
	game.clock.running = false
	await _desk()
	print("WRONG in total: %d" % bad)
	SaveGame.forget(SaveGame.file)
	get_tree().quit()


func screen() -> DesktopScreen:
	return game.computer._shown


func to_window(where: Vector2) -> Vector2:
	return at_screen(where)


func tap(id: Variant) -> void:
	if not screen().buttons().has(id):
		check("there is a button %s" % id, false)
		return
	await press_at(to_window((screen().buttons()[id] as Rect2).get_center()), MOUSE_BUTTON_LEFT)
	await wait(0.05)


func _desk() -> void:
	await go("office_apartment", 906.0)
	game.use_nearest()
	await wait(0.2)
	if not game.computer.visible:
		(all(func(node: Node) -> bool: return node is ComputerDesk)[0] as ComputerDesk).use(game)
	screen()._go(DesktopScreen.Page.SIGN_IN)
	await wait(0.2)
	await picture("os_sign_in")
	screen().typed = DesktopScreen.PASSWORD
	screen()._try_password()
	await wait(2.6)
	check("signed in", screen().is_signed_in())
	await picture("os_desktop")
	var desktop := screen().desktop
	check("the Navy's article is there on day 1, and the file says how to write more", DeskNews.articles().any(func(one: Dictionary) -> bool: return "Navy" in one.by and one.day == 1) and "headline" in FileAccess.get_file_as_string(DeskNews.FILE))
	await tap("News")
	check("an icon opens a window", desktop.top().title == "News")
	await picture("os_news")
	DeskNews._articles = DeskNews.parse(NEWS)
	var news := desktop.top() as DeskNews
	check("articles are read from the text", DeskNews._articles.size() == 2 and DeskNews._articles[0].by == "Somebody" and DeskNews._articles[0].text == "The first line: with a colon.\nThe second." and DeskNews._articles[1].day == 3)
	check("a later one waits for its day", news.entries().size() == 1)
	await wait(0.1)
	await tap(0)
	check("an article opens", news.item == 0)
	await picture("os_article")
	await tap("start")
	check("the menu opens", desktop.is_menu_open)
	await picture("os_menu")
	await tap("menu:Notes")
	check("and starts a program", desktop.top().title == "Notes" and not desktop.is_menu_open and desktop.open.size() == 2)
	await type("Salt")
	var notes := desktop.top() as DeskNotes
	check("notes can be written", notes.words == "Salt")
	# Moving it by its title bar.
	var from := notes.at
	var held := to_window(from + Vector2(80, 7))
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = held
	Input.parse_input_event(e)
	await wait(0.05)
	var m := InputEventMouseMotion.new()
	m.position = held + Vector2(30, 20) * game.computer._picture.size.x / DesktopScreen.SIZE.x
	Input.parse_input_event(m)
	await wait(0.1)
	e = e.duplicate()
	e.pressed = false
	e.position = m.position
	Input.parse_input_event(e)
	await wait(0.1)
	check("a window can be moved (%s)" % (notes.at - from), (notes.at - from).distance_to(Vector2(30, 20)) < 3.0 and desktop._dragged == null)
	await tap("Mail")
	await tap("Calendar")
	await tap(9)
	check("a day can be marked", (desktop.top() as DeskCalendar).marks.has(9))
	await picture("os_windows")
	await tap("small:Calendar")
	check("a window can be put away", desktop.top().title == "Mail" and desktop.open.size() == 4)
	await tap("bar:Calendar")
	check("and the bar brings it back", desktop.top().title == "Calendar")
	await tap("close:Calendar")
	check("or closed", desktop.open.size() == 3 and desktop.called("Calendar") not in desktop.open)
	await tap("Settings")
	await picture("os_settings")
	var bright: float = game.computer._glow.energy
	await tap("dark")
	check("a dark screen lights up less of the room", game.computer._glow.energy < bright * 0.6)
	await tap("paper1")
	check("another background", desktop.paper == 1)
	await picture("os_dark")
	var kept := game.computer._desk.to_save()
	var other := DesktopScreen.new()
	other.from_save(JSON.parse_string(JSON.stringify(kept)))
	check("a saved game keeps notes, marks and settings", (other.desktop.called("Notes") as DeskNotes).words == "Salt" and (other.desktop.called("Calendar") as DeskCalendar).marks.has(9) and other.desktop.paper == 1 and other.desktop.is_dark and other.is_signed_in())
	other.free()
	await tap("start")
	await tap("out")
	check("signing out closes everything", screen().page == DesktopScreen.Page.SIGN_IN and desktop.open.is_empty())
	game.level.set_power(false)
	await wait(0.3)
	check("without power it goes dark", not game.computer.visible)
	game.level.set_power(true)
	await wait(0.3)
	(all(func(node: Node) -> bool: return node is ComputerDesk)[0] as ComputerDesk).use(game)
	check("and has to start again", screen().page == DesktopScreen.Page.STARTING)
