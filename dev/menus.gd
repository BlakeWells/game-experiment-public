extends "res://dev/flats.gd"
## Development only: goes through the menu at the start and the one behind Esc with real key and mouse events.
## After `--`: the folder for pictures. Uses a save and settings of its own.
const FILE := "user://test_menu.save"


func _ready() -> void:
	SaveGame.file = FILE
	Settings.file = FILE + ".cfg"
	_clean()
	get_tree().current_scene = null # else this node is thrown away with it
	get_window().unfocusable = true
	await _first()
	await _pause()
	await _second()
	await _third()
	AudioServer.set_bus_volume_linear(0, 1.0)
	print("WRONG in total: ", bad)
	game.clock.day = 7
	game.menu.open()
	game.menu._press("quit")
	print("quitting saved day ", SaveGame.read().get("day"))
	_clean()


func _clean() -> void:
	SaveGame.forget(FILE)
	if FileAccess.file_exists(FILE + ".before"):
		DirAccess.remove_absolute(FILE + ".before")
	if FileAccess.file_exists(Settings.file):
		DirAccess.remove_absolute(Settings.file)


## As if the program had just been started.
func launch() -> void:
	Menu.shown = false
	SaveGame._begun = false
	SaveGame.pending = {}
	if game:
		game.queue_free()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await arrive()


func arrive() -> void:
	await wait(0.6)
	game = get_tree().current_scene as Game


func mean() -> float:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.resize(256, 256, Image.INTERPOLATE_BILINEAR)
	for i in 8:
		img.shrink_x2()
	return img.get_pixel(0, 0).get_luminance()


func point(row: String, across := 0.5) -> void:
	var i := game.menu.rows().find(row)
	var box := game.menu._bar(i) if row in ["volume", "brightness"] else game.menu.box(i)
	await click((box.position + box.size * Vector2(across, 0.5)) * BagScreen.zoom_for(game.size))


func _first() -> void:
	await launch()
	var menu := game.menu
	check("the first start shows the menu, without Continue", menu.visible and menu.at_start and get_tree().paused and not "continue" in menu.rows())
	check("and saves nothing yet", not SaveGame.exists())
	var hour := game.clock.hour
	await wait(0.4)
	check("time stands still", game.clock.hour == hour)
	await picture("menu_first")
	await press(KEY_ESCAPE)
	check("Esc does not skip it", menu.visible)
	await press(KEY_ENTER)
	check("New game asks who to be", menu.page == Menu.Page.CAREER and menu.careers.career == "police")
	await press(KEY_ENTER)
	await press(KEY_ENTER)
	await arrive()
	menu = game.menu
	check("New game begins and is saved", not menu.visible and not get_tree().paused and game.clock.running and Careers.chosen == "police" and SaveGame.exists())


func _pause() -> void:
	var menu := game.menu
	await press(KEY_TAB)
	await wait(0.3)
	var was_open := game.bag_screen.visible
	await press(KEY_ESCAPE)
	await wait(0.3)
	check("with the bag open, Esc only closes the bag", was_open and not game.bag_screen.visible and not menu.visible)
	await key(KEY_D, true)
	await wait(0.4)
	await press(KEY_ESCAPE)
	await key(KEY_D, false)
	var x := game.survivor.world_x
	await wait(0.3)
	check("Esc stops everything", menu.visible and not menu.at_start and get_tree().paused and game.survivor.world_x == x)
	await picture("menu_pause")
	await point("settings")
	check("the mouse opens the settings", menu.page == Menu.Page.SETTINGS)
	await point("volume", 0.5)
	check("half volume (%.2f)" % AudioServer.get_bus_volume_linear(0), absf(AudioServer.get_bus_volume_linear(0) - 0.5) < 0.02)
	await press(KEY_LEFT)
	check("a little less with the keys", absf(Settings.volume - 0.4) < 0.01)
	await wait(0.1)
	var plain := await mean()
	await point("brightness", 1.0)
	await wait(0.1)
	var bright := await mean()
	await point("brightness", 0.0)
	await wait(0.1)
	var dark := await mean()
	check("brightness is seen (%.3f, %.3f, %.3f)" % [dark, plain, bright], dark < plain and plain < bright)
	await point("calm")
	check("less flicker halves the unrest", PixelLight.restless == 0.5)
	await point("developer")
	check("without developer keys their line is gone", not game.help.visible)
	await picture("menu_settings")
	await press(KEY_ESCAPE)
	await point("keys")
	await wait(0.1)
	await picture("menu_keys")
	await press(KEY_ESCAPE)
	check("Esc goes back first", menu.visible and menu.page == Menu.Page.MAIN)
	await press(KEY_ESCAPE)
	check("and then on with the game", not menu.visible and not get_tree().paused)
	await press(KEY_SPACE)
	var day := game.clock.day
	await key(KEY_ALT, true)
	await press(KEY_5)
	await key(KEY_ALT, false)
	check("the test keys do nothing now", game.clock.running and game.clock.day == day)
	game.mimic.place = game.level.scene_file_path
	game.mimic.state = Mimic.State.GRAB
	game.mimic._wait = 60.0
	await press(KEY_ESCAPE)
	check("it can also be stopped in its arms, and says what quitting does", menu.visible and "not save" in menu._head()[1])
	game.mimic.state = Mimic.State.ROAM
	game.mimic.settle()
	await press(KEY_ESCAPE)
	game.clock.day = 3
	game.save()


func _second() -> void:
	PixelLight.restless = 1.0
	Settings.volume = 1.0
	Settings.calm = false
	await launch()
	var menu := game.menu
	check("the next start offers Continue, on day 3", menu.visible and menu.rows()[0] == "continue" and "Day 3" in menu._head()[0])
	check("and remembers the settings", absf(Settings.volume - 0.4) < 0.01 and Settings.calm and PixelLight.restless == 0.5 and not Settings.developer_keys)
	await picture("menu_second")
	await point("new")
	check("a new game asks who to be, and says the old one stays", menu.page == Menu.Page.CAREER and "Day 3" in menu.careers.note)
	await picture("menu_careers")
	await press(KEY_ESCAPE)
	check("Esc goes back and loses nothing", menu.page == Menu.Page.MAIN and SaveGame.read().day == 3)
	await point("new")
	for i in 7:
		await press(KEY_DOWN)
	check("the keys walk down the list", menu.careers.career == "criminal" and Careers.PLAYED.size() == 8)
	await picture("menu_criminal")
	await press(KEY_UP)
	check("and up again", menu.careers.career == "soldier")
	await press(KEY_RIGHT)
	await press(KEY_RIGHT)
	check("right leads to the choices, where it changes them", menu.careers.is_woman)
	await press(KEY_DOWN)
	await press(KEY_LEFT)
	check("so does left (%s)" % menu.careers.look.get("top"), menu.careers.look.get("top") == Careers.ALL.soldier.tops[-1])
	await picture("menu_soldier")
	await point("random")
	check("the mouse picks as well", menu.careers.career == "random")
	await picture("menu_random")
	await point("police")
	await picture("menu_police")
	await point("start")
	await arrive()
	check("the game starts as the one that was picked", Careers.chosen == "police" and Careers.is_woman and game.inventory.wearing("jacket").id == "police_vest")
	check("with flats dealt anew (seed %d)" % Flats.seed_now, Flats.seed_now > 0 and SaveGame.read().career.chosen == "police")
	check("Start over goes straight into day 1", game.clock.day == 1 and not game.menu.visible and not get_tree().paused and SaveGame.read().day == 1)


## Several saved games, the way back to the first menu, and the debug mode.
func _third() -> void:
	var menu := game.menu
	var names := SaveGame.shelved().map(func(one: Dictionary) -> int: return one.day)
	check("the game before that is kept (%s)" % [names], 3 in names)
	game.clock.day = 5
	await press(KEY_ESCAPE)
	await point("save")
	check("a game can be saved by hand", menu._head()[1] == "Saved." and SaveGame.shelved()[0].day == 5)
	await point("save")
	check("the same moment only once", SaveGame.shelved().filter(func(one: Dictionary) -> bool: return one.day == 5).size() == 1)
	await picture("menu_pause_new")
	await point("load")
	await picture("menu_load")
	var row := "save_%d" % SaveGame.shelved().map(func(one: Dictionary) -> int: return one.day).find(3)
	await point(row)
	await arrive()
	check("and an older one loaded", game.clock.day == 3 and not game.menu.visible and not get_tree().paused)
	menu = game.menu
	Settings.developer_keys = false
	await press(KEY_ESCAPE)
	check("without debug mode there is no teleport", not "teleport" in menu.rows())
	await point("settings")
	await point("developer")
	await press(KEY_ESCAPE)
	check("with it there is", "teleport" in menu.rows())
	await point("teleport")
	await picture("menu_teleport")
	var page := menu.teleports
	check("teleport shows the floor one is on", page.level == game.building.floor_of(game.level.scene_file_path))
	var places := {}
	var hidden := []
	for number: int in page._levels:
		await point("level_%d" % number)
		await wait(0.1)
		await picture("menu_teleport_%d" % number)
		for thing: Dictionary in page._things:
			var whole := page._whole()
			if thing != page._things[page._at(thing.box.get_center())] and not thing.hall or not Rect2(Vector2.ZERO, whole).encloses(thing.box):
				hidden.append(thing.row)
			if thing.has("path"):
				places[thing.path] = true
	var missing := (menu._places + Building.CLOSETS.keys().map(Building.place)).filter(func(path: String) -> bool: return not places.has(path))
	check("every place is on some plan, and can be clicked (%d places, missing %s, hidden %s)" % [places.size(), missing, hidden], not missing and not hidden)
	await point("level_24")
	await press(KEY_RIGHT)
	check("the keys lead onto the plan, and back to the same floor", page.chosen >= page._levels.size())
	await press(KEY_LEFT)
	await press(KEY_UP)
	check("up in the list is the floor above", page.level == 25)
	var hall: Dictionary = page._things[page.rows().find("to_" + Building.place("hall_25_south"))]
	await click(page._on_plan(hall, 300.0) * BagScreen.zoom_for(game.size))
	await wait(0.3)
	check("a click in a hall leads to that spot (%.0f)" % game.survivor.world_x, game.level.scene_file_path == Building.place("hall_25_south") and absf(game.survivor.world_x - 300.0) < 8.0)
	await press(KEY_ESCAPE)
	await point("teleport")
	await picture("menu_teleport_you")
	for to: Array in [[26, "to_", "apt_2601_up_closet"], [26, "to_", "stairs_26"], [22, "to_", "escape_22"], [1001, "to_", "roof"], [21, "lift_", "hall_21_north"], [20, "to_", "apt_2006"]]:
		await point("level_%d" % to[0])
		var called: String = to[1] + (Building.place(to[2]) if to[1] == "to_" else to[2])
		var where: Vector2 = menu.box(menu.rows().find(called)).get_center() * BagScreen.zoom_for(game.size)
		var move := InputEventMouseMotion.new()
		move.position = where
		Input.parse_input_event(move)
		await wait(0.1)
		await picture("menu_teleport_on_" + to[2])
		await click(where)
		await wait(0.3)
		check("a click leads to %s" % to[2], game.level.scene_file_path == Building.place(to[2]) and not menu.visible and game.survivor.world_x >= game.level.walk_from and game.survivor.world_x <= game.level.walk_to)
		await press(KEY_ESCAPE)
		await point("teleport")
	await point("level_24")
	await point("to_" + Building.place("apt_2408"))
	await wait(0.3)
	check("it leads into 2408", game.level.scene_file_path == Building.place("apt_2408") and not menu.visible and not get_tree().paused)
	await press(KEY_ESCAPE)
	await point("title")
	await arrive()
	menu = game.menu
	check("back to the first menu, with the game kept", menu.visible and menu.at_start and menu.rows()[0] == "continue" and "load" in menu.rows() and "quit" in menu.rows())
	await wait(0.3)
	await picture("menu_title")
	await point("continue")
	await arrive()
	menu = game.menu
	check("and on from there", not menu.visible and game.level.scene_file_path == Building.place("apt_2408") and game.clock.day == 3)
	for one: Dictionary in SaveGame.shelved():
		DirAccess.remove_absolute(one.file)
	DirAccess.remove_absolute(SaveGame.shelf())
