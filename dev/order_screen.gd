extends "res://dev/flats.gd"
## Development only: the screen where orders are put together, as police detective with two officers beside me. After `--`: the
## folder for pictures, which needs a window and --fixed-fps 60.


func _screen() -> OrderScreen:
	return OrderScreen.current(game)


func _click(id: String) -> void:
	await get_tree().process_frame
	_screen().queue_redraw()
	await RenderingServer.frame_post_draw
	_screen().clicked((_screen()._keys[id] as Rect2).get_center())
	await wait(0.1)


func _officer(id: String, x: float) -> Officer:
	var one := game.alife.person(id) as Officer
	one.enter(game.level.scene_file_path, x)
	one.needs.levels.merge({food = 0.95, water = 0.95, rest = 0.95}, true)
	return one


func _ready() -> void:
	SaveGame.file = "user://order_screen_test.save"
	SaveGame.forget(SaveGame.file)
	Menu.shown = true
	SaveGame.pending = {}
	Briefing.happens = false
	Careers.next = {chosen = "police", woman = false, look = {}, seed = 4711}
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.help.visible = false
	await wait(1.0)
	for place: String in ["hall_20_north", "hall_20_east", "hall_20_south", "hall_20_west", "hall_21_north", "hall_21_west", "hall_22_north", "hall_22_east", "apt_2204", "apt_2006", "apt_2001"]:
		game.visited[place] = true
	var boyd := _officer("nypd_boyd", game.survivor.world_x + 90.0)
	var delgado := _officer("nypd_delgado", game.survivor.world_x - 90.0)
	await wait(0.2)
	await press(KEY_V)
	await wait(0.4)
	check("V opens it, for all of them", _screen() != null and _screen().whom.size() >= 2)
	await picture("1_opened")
	await _click("floor:22")
	await _click("whole")
	await _click("hours:3")
	await _click("after:base")
	check("in words: %s" % OrderPlan.sentence(_screen().plan), OrderPlan.sentence(_screen().plan) == "Search floor 22 for food for 3 hours, then come back to base.")
	await picture("2_search")
	await _click("what:guard")
	_screen().clicked(Vector2(320, 113 + 134))
	await _click("hours:5")
	await _click("who:1")
	await picture("3_guard")
	var x := game.survivor.world_x
	_screen().part = "what"
	await key(KEY_RIGHT, true)
	await wait(0.3)
	await key(KEY_RIGHT, false)
	check("arrows change the part and don't walk", _screen() != null and _screen().part != "what" and absf(game.survivor.world_x - x) < 1.0)
	await press(KEY_ENTER)
	await wait(1.0)
	check("Enter says it", _screen() == null)
	check("he goes: %s" % boyd.says, game.alife.orders.sent.size() == 1)
	game.alife.orders.give_plan({what = "food", floor = 22, place = "", x = NAN, hours = 3.0, after = "base"}, [delgado])
	await wait(0.5)
	game.clock.advance(0.7)
	game.alife.orders.open()
	_screen().set_floor(22)
	check("two are out", game.alife.orders.sent.size() == 2)
	await picture("4_sent")
	print("WRONG in total: ", bad)
	Careers.begin({})
	SaveGame.forget(SaveGame.file)
	get_tree().quit()
