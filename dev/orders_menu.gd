extends "res://dev/arrests.gd"
## Development only: ORDERS on the middle mouse button, over people, doors, cabinets, bodies and the floor, and the orders for a whole floor.
## See OrdersMenu, OrderTargets and Orders. After `--`: one part, or a folder for pictures with the real mouse (needs a window and
## --fixed-fps 60).

const MINE := ["nobody", "breach", "looks", "follow", "box", "home", "heap", "door", "knock", "guard", "body", "bodies", "scout", "blocked", "kept", "friend", "front", "clear", "both", "all", "all_loot", "hostile", "hostile_two"]


func _ready() -> void:
	parts = MINE
	super()


func _on(x: float, y := 250.0) -> void:
	game.aim = Vector2(x, y)


func _lines() -> Array:
	return game.orders_menu.rows.map(func(row: Array) -> String: return row[0])


## Until he is back and has said how it went.
func _until_back(most := 900.0) -> float:
	var took := goes(most, func() -> bool: return not alife.orders.is_at_work(second))
	goes(6.0, func() -> bool: return not alife.partners.with.get(second.id_of(), {}).has("tells"))
	return took


func _drawer() -> Stash:
	var all := game.level.get_children().filter(func(node: Node) -> bool: return node is Stash and not node is Corpse and not node.on_floor)
	var drawer: Stash = all[0]
	drawer._fill()
	drawer.items.fill(null)
	return drawer


func _looks() -> void:
	game.looks_closely = false
	_on(780.0, 120.0)
	_holds()
	print("   ", game.orders_menu.title, " ", game.orders_menu.rows)
	check("nothing there: the spot and the floor, without aiming", ["follow", "guard", "food", "supplies", "bodies", "scout:21", "home", "screen"].all(func(what: String) -> bool: return what in _lines()))
	_lets_go()
	second.enter(Building.place(WHERE), 650.0)
	game.aim = Vector2(second.x, game.bullets.body_of(second).get_center().y)
	_holds()
	check("over him the same for him alone: %s" % game.orders_menu.title, game.orders_menu.target.kind == "mate" and game.orders_menu.target.get("whom", []) == [second])
	game.orders_menu.step(1)
	game.orders_menu.points_at(Vector2(2, 2))
	check("the wheel marks a line, and the mouse does not take it back", game.orders_menu.chosen == 0)
	game.orders_menu.close()
	game.orders_menu.button(true)
	game.orders_menu.button(false)
	check("a short press leaves it open", game.orders_menu.is_open())
	game.orders_menu.button(true)
	game.orders_menu.button(false)
	check("and the next one shuts it", not game.orders_menu.is_open())
	second.goes_back()
	second.enter(post, 500.0)
	_on(780.0, 120.0)
	_holds()
	check("nobody here, no list", not game.orders_menu.is_open())
	_lets_go()


func _follow() -> void:
	second.goes_back()
	second.enter(Building.place(WHERE), 640.0)
	check("he does not follow me", not alife.partners.has(second))
	_on(780.0, 120.0)
	_picks("follow")
	check("Follow me: \"%s\" \"%s\"" % [game.speech.last, second.says], alife.partners.keeps(second) and alife.orders.order_of(second).is_empty())
	alife.orders.give("stay", [second])
	game.aim = Vector2(second.x, game.bullets.body_of(second).get_center().y)
	_picks("follow")
	check("and out of an order: %s" % second.says, alife.orders.order_of(second).is_empty())


func _box(what := "loot") -> void:
	await _i_am("ready_20", 300.0)
	second.enter(Building.place("ready_20"), 240.0)
	var drawer := _drawer()
	drawer.items[0] = Item.new("beans")
	drawer.items[1] = Item.new("p12_magazine:6")
	_i_stand(drawer.position.x)
	_on(drawer.global_position.x + drawer.mark_at.x, drawer.global_position.y + drawer.mark_at.y)
	_holds()
	print("   ", game.orders_menu.title, " ", game.orders_menu.rows)
	check("a cabinet", game.orders_menu.target.kind == "box")
	_lets_go()
	var had := game.inventory.count("beans")
	_picks(what)
	print("   \"", game.speech.last, "\" ", second.says)
	var took := _until_back()
	check("%s: %.0f s, empty: %s" % [what, took, second.says], drawer.is_bare())
	if what == "loot":
		check("I have it", game.inventory.count("beans") == had + 1 or not game.level.get_children().filter(func(node: Node) -> bool: return node is Stash and node.on_floor and not node.is_bare()).is_empty())


func _i_stand(x: float) -> void:
	game.survivor.world_x = clampf(x, game.level.walk_from + 30.0, game.level.walk_to - 30.0)


func _stored(id: String) -> int:
	return alife.quartermaster._duty().drawers().reduce(func(sum: int, drawer: Stash) -> int: return sum + drawer.items.filter(func(item: Item) -> bool: return item != null and item.id == id).size(), 0)


func _home() -> void:
	_heap_of(["bandage"], 760.0)
	_on(760.0, 318.0)
	_holds()
	print("   ", game.orders_menu.title, " ", game.orders_menu.rows)
	_lets_go()
	var had := _stored("bandage")
	_picks("take_home")
	print("   \"", game.speech.last, "\" ", second.says)
	var took := _until_back()
	check("into the storage (%.0f s): %s" % [took, second.says], _stored("bandage") == had + 1 and "storage" in second.says)
	check("and he is back", second.place == Building.place(WHERE))


func _heap_of(ids: Array, x: float) -> void:
	for id: String in ids:
		Stash.drop(game.level, Item.new(id), x)


func _heap() -> void:
	_heap_of(["beans", "water"], 760.0)
	_on(760.0, 318.0)
	_picks("loot")
	print("   \"", game.speech.last, "\"")
	_until_back(60.0)
	check("picked up and handed over: %s" % second.says, "Found" in second.says or "found" in second.says or "Look" in second.says)


func _at(room: String) -> RoomDoor:
	for node in game.level.get_children():
		if node is RoomDoor and Building.short(node.leads_to) == room:
			return node
	return null


func _door() -> void:
	await _i_am("hall_21_south", 700.0)
	for node in game.level.get_children():
		if not node is RoomDoor:
			continue
		_i_stand(node.global_position.x)
		second.enter(game.level.scene_file_path, game.survivor.world_x - 60.0)
		_on(node.global_position.x + node.mark_at.x, node.global_position.y + node.mark_at.y)
		_holds()
		print("   ", Building.short(node.leads_to), ": ", game.orders_menu.target.kind, " ", game.orders_menu.title, " ", _lines())
		if Building.ROOMS.has(Building.short(node.leads_to)):
			check("a door", game.orders_menu.target.kind == "door" and "guard" in _lines() and "supplies" in _lines())
		_lets_go()
	_aims_at_door("apt_2107")
	_picks("supplies")
	print("   \"", game.speech.last, "\" ", second.says)
	check("in there and nowhere else", alife.orders.order_of(second).area.place == "apt_2107")
	_until_back()
	print("   ", second.says)


func _aims_at_door(room: String) -> void:
	var door := _at(room)
	_i_stand(door.global_position.x + 70.0)
	second.enter(game.level.scene_file_path, game.survivor.world_x + 60.0)
	_on(door.global_position.x + door.mark_at.x, door.global_position.y + door.mark_at.y)


func _knock() -> void:
	await _i_am("hall_21_south", 700.0)
	for lives: bool in [false, true]:
		for one: Folk in alife.people:
			if one.place == Building.place("apt_2107"):
				one.enter(Building.place("hall_25_north"), 300.0)
		if lives:
			var one := put("in_there", "survivors", "apt_2107", 300.0, {does = "settles", home = "apt_2107", sleeps = [23.0, 5.0]})
			one.start(Soldier.Does.STANDS)
		_aims_at_door("apt_2107")
		_picks("knock")
		print("   \"", game.speech.last, "\" ", second.says)
		_until_back(90.0)
		check("somebody in there: %s. He says: %s" % [lives, second.says], second.says in (OrdersTalk.SOMEBODY_IN if lives else OrdersTalk.NOBODY_IN))


func _guard() -> void:
	_on(1000.0, 120.0)
	_picks("guard")
	print("   \"", game.speech.last, "\" ", second.says)
	goes(20.0)
	check("on that spot (%.0f)" % second.x, absf(second.x - 1000.0) < 12.0 and alife.orders.order_of(second).what == "stay")
	_i_stand(300.0)
	goes(60.0)
	check("he stays there", absf(second.x - 1000.0) < 12.0)


func _body_at(hall: String, x: float) -> Carrion.Remains:
	return game.carrion.leave(Building.place(hall), x, "res://art/corpse.png")


func _no_bodies() -> void:
	for lies in game.carrion.all().duplicate():
		if lies.picture:
			lies.picture.queue_free()
			lies.body.get_parent().remove_child(lies.picture)
		lies.body.get_parent().remove_child(lies.body)
		lies.body.queue_free()


func _body() -> void:
	_no_bodies()
	var lies := _body_at(WHERE, 800.0)
	_on(800.0, 318.0)
	_holds()
	print("   ", game.orders_menu.title, " ", game.orders_menu.rows)
	check("a body", game.orders_menu.target.kind == "body")
	_lets_go()
	_picks("bodies")
	print("   \"", game.speech.last, "\" ", second.says)
	var took := _until_back(1500.0)
	check("it lies on the landing (%.0f s, %s): %s" % [took, Building.short(lies.place), second.says], Undertaking.is_away(lies.place) and second.says in OrdersTalk.BODY_DONE)


func _bodies() -> void:
	_no_bodies()
	await _i_am("hall_21_south", 700.0)
	second.enter(game.level.scene_file_path, 610.0)
	var both := [_body_at("hall_21_west", 500.0), _body_at("hall_21_north", 900.0)]
	_on(780.0, 120.0)
	_picks("bodies")
	print("   \"", game.speech.last, "\" ", second.says)
	var took := _until_back(3000.0)
	check("found and taken away (%.0f s, %s): %s" % [took, both.map(func(lies: Carrion.Remains) -> String: return Building.short(lies.place)), second.says], both.all(func(lies: Carrion.Remains) -> bool: return Undertaking.is_away(lies.place)) and "2 bodies" in second.says)


func _scout() -> void:
	_no_bodies()
	_body_at("hall_21_north", 900.0)
	for hall: String in Building.HALLS[21]:
		game.visited.erase(hall)
	for room: String in Building.ROOMS:
		if Building.ROOMS[room][1] in Building.HALLS[21]:
			game.visited.erase(room)
	check("I have never been there", not OrderPlan.knows_hall(game, "hall_21_north"))
	var met := put("somebody_21", "survivors", "hall_21_west", 700.0, {does = "settles", home = "apt_2107", sleeps = [23.0, 5.0], name = "Nora Weiss"})
	met.start(Soldier.Does.STANDS)
	_on(780.0, 120.0)
	_picks("scout:21")
	print("   \"", game.speech.last, "\" ", second.says)
	var took := goes(1500.0, func() -> bool:
		if met.place != Building.place("hall_21_west"):
			met.enter(Building.place("hall_21_west"), 700.0) # she would go about her own things
		return not alife.orders.is_at_work(second))
	goes(6.0)
	check("what he saw (%.0f s): %s" % [took, second.says], "loor 21" in second.says and "body" in second.says and "I saw a" in second.says)
	check("I can pick its halls now", OrderPlan.knows_hall(game, "hall_21_north") and OrderPlan.knows_hall(game, "hall_21_east"))


func _blocked() -> void:
	game.building.barricade_shut = true
	alife.orders.give_plan({what = "scout", floor = 25, place = "", x = NAN, hours = 0.0, after = "me"}, [second])
	print("   \"", game.speech.last, "\" ", second.says)
	var took := _until_back(900.0)
	check("nobody gets there (%.0f s): %s" % [took, second.says], "floor 25" in second.says and second.place == Building.place(WHERE))


func _kept() -> void:
	alife.orders.scouted["hall_23_west"] = 3.0
	alife.orders.give_plan({what = "scout", floor = 21, place = "", x = NAN, hours = 0.0, after = "me"}, [second])
	goes(20.0)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(alife.partners.to_save()))
	alife.partners.from_save(kept)
	check("a save keeps it", alife.orders.scouted.has("hall_23_west") and alife.orders.order_of(second).what == "scout")
	_until_back(1500.0)
	check("and he goes on: %s" % second.says, "loor 21" in second.says)


## As anybody else, inside the two gates by my apartment: a friend comes along because I say so, and what I send home lies in my apartment.
func _friend() -> void:
	Careers.chosen = "office"
	game.building.bolted.erase("office_apartment") # I have come out of there
	second.goes_back()
	second.enter(post, 500.0)
	await _i_am("hallway", 700.0)
	var one := put("friend", "survivors", "hallway", 780.0, {does = "settles", home = "apt_2403", pack = [], sleeps = [23.0, 5.0], brave = 0.9, intelligence = 5}) as Civilian
	game.aim = Vector2(one.x, game.bullets.body_of(one).get_center().y)
	_picks("come")
	check("a stranger does not: \"%s\" %s" % [game.speech.last, one.says], not alife.partners.has(one))
	for i in 6:
		one.mind.opinions.remember("deep" if i % 2 else "fed", "player")
	for i in 8:
		if not alife.partners.has(one):
			_picks("come")
			goes(8.0)
			game.aim = Vector2(one.x, game.bullets.body_of(one).get_center().y)
	check("a friend does: %s" % one.says, alife.partners.has(one))
	_i_stand(980.0)
	_heap_of(["bandage"], 1000.0)
	_on(1000.0, 318.0)
	_holds()
	print("   ", game.orders_menu.title, " ", game.orders_menu.rows)
	_lets_go()
	_picks("take_home")
	goes(1500.0, func() -> bool: return not alife.orders.is_at_work(one))
	goes(6.0)
	check("it lies in my apartment: %s" % one.says, "in your apartment" in one.says.to_lower())
	Careers.chosen = "police"


## The breaching itself is a deed of its own. Without it the line is not there.
func _breach() -> void:
	await _i_am("hall_21_south", 700.0)
	_aims_at_door("apt_2107")
	_holds()
	check("the line is there as soon as somebody can do it: %s" % [_row("breach")], (_row("breach") != []) == (Deeds.of("breach") != null))
	_lets_go()
	if Deeds.of("breach") == null:
		return
	_picks("breach")
	print("   \"", game.speech.last, "\" ", second.says)
	_until_back(90.0)
	check("and the door is open: %s" % second.says, not game.is_locked("apt_2107") and second.says in OrdersTalk.BREACHED)


## The door counts, whoever of mine stands before it, and in the dark as well.
func _front() -> void:
	await _i_am("hall_21_south", 700.0)
	game.building.live[21] = false
	var door := _at("apt_2107")
	_i_stand(door.global_position.x + 150.0)
	_on(door.global_position.x + 20.0, 200.0)
	second.enter(game.level.scene_file_path, game.survivor.world_x + 60.0)
	_holds()
	check("in the dark, from some steps away: %s" % [_lines()], game.orders_menu.target.kind == "door" and "clear" in _lines() and "breach" in _lines())
	_lets_go()
	second.enter(game.level.scene_file_path, door.global_position.x)
	_i_stand(door.global_position.x + 60.0)
	_on(door.global_position.x, game.bullets.body_of(second).get_center().y)
	_holds()
	check("with him in front of it: %s" % game.orders_menu.title, game.orders_menu.target.kind == "door")
	_lets_go()


func _nobody_in(room: String) -> void:
	for one: Folk in alife.people:
		if Building.home_of(Building.short(one.place)) == room:
			one.enter(Building.place("hall_25_north"), 300.0)


## Alone with him: he opens it, goes in and tells who is there.
func _clear() -> void:
	await _i_am("hall_21_south", 700.0)
	_nobody_in("apt_2107")
	var lives := put("in_there", "survivors", "apt_2107", 300.0, {does = "settles", home = "apt_2107", sleeps = [23.0, 5.0]})
	lives.start(Soldier.Does.STANDS)
	_aims_at_door("apt_2107")
	_picks("clear")
	check("he goes without a question who: \"%s\" %s" % [game.speech.last, second.says], not game.orders_menu.is_open() and alife.orders.order_of(second).what == "clear")
	var took := _until_back(400.0)
	check("open, and he saw them (%.0f s): %s" % [took, second.says], not game.is_locked("apt_2107") and " in there" not in second.says and "There's" in second.says)
	check("and is back in the hall", second.place == Building.place("hall_21_south"))


## Two with me: the list asks who goes, and both of them do.
func _both() -> void:
	await _i_am("hall_21_south", 700.0)
	_nobody_in("apt_2107")
	first.enter(game.level.scene_file_path, 640.0)
	first.comes_along()
	_aims_at_door("apt_2107")
	first.enter(game.level.scene_file_path, game.survivor.world_x + 100.0)
	_picks("clear")
	print("   ", game.orders_menu.title, " ", game.orders_menu.rows)
	check("who goes in?", game.orders_menu.is_open() and game.orders_menu.rows.size() == 3 and game.orders_menu.chosen == 0)
	game.orders_menu.press_key(KEY_ESCAPE)
	check("Escape: nobody", not game.orders_menu.is_open() and not alife.orders.is_at_work(first) and not alife.orders.is_at_work(second))
	_picks("clear")
	game.orders_menu.step(1)
	game.orders_menu.button(true)
	game.orders_menu.button(false)
	check("one of them: \"%s\"" % game.speech.last, int(alife.orders.is_at_work(first)) + int(alife.orders.is_at_work(second)) == 1)
	alife.orders.give("follow", [first, second])
	goes(5.0)
	_picks("clear")
	game.orders_menu.button(true)
	game.orders_menu.button(false)
	print("   \"", game.speech.last, "\" ", first.says, " / ", second.says)
	check("both of them", alife.orders.is_at_work(first) and alife.orders.is_at_work(second))
	var inside := {}
	var took := goes(400.0, func() -> bool:
		for one: Officer in [first, second]:
			if one.place == Building.place("apt_2107"):
				inside[one.id_of()] = true
		return not alife.orders.is_at_work(first) and not alife.orders.is_at_work(second))
	goes(8.0)
	check("both were in there (%.0f s): %s / %s" % [took, first.says, second.says], inside.size() == 2)
	first.goes_back()


## X, and the order is for everybody: one shoots the lock out, and the others stand beside the door until that is done.
func _all() -> void:
	await _i_am("hall_21_south", 700.0)
	_aims_at_door("apt_2107")
	_holds()
	game.orders_menu.press_key(KEY_X)
	check("alone there is no tab", not game.orders_menu.has_tab() and not game.orders_menu.is_for_all)
	_lets_go()
	third.enter(game.level.scene_file_path, game.survivor.world_x + 140.0)
	third.comes_along()
	first.enter(game.level.scene_file_path, game.survivor.world_x + 100.0)
	first.comes_along()
	var all := [first, second, third]
	_holds()
	check("the tab is there, and dark", game.orders_menu.has_tab() and not game.orders_menu.is_for_all)
	game.orders_menu.step(1)
	game.orders_menu.press_key(KEY_X)
	check("X lights it up, and the line stays marked: %s" % game.orders_menu.title, game.orders_menu.is_for_all and game.orders_menu.target.whom.size() == 3 and game.orders_menu.chosen == 0)
	game.orders_menu.press_key(KEY_X)
	check("and off again: %s" % game.orders_menu.title, not game.orders_menu.is_for_all)
	game.orders_menu.close()
	_everybody("knock")
	check("knock: \"%s\" one does it, two stand by: %s" % [game.speech.last, _jobs(all)], _jobs(all).count("knock") == 1 and _jobs(all).count("stay") == 2)
	var took := goes(120.0, func() -> bool: return all.all(func(one: Officer) -> bool: return alife.orders.order_of(one).is_empty()))
	check("and all are with me again (%.0f s): %s" % [took, _jobs(all)], _jobs(all).count("follow") == 3 and alife.orders.sent.is_empty())
	_everybody("clear")
	check("search for hostiles: nobody asks who: \"%s\" %s" % [game.speech.last, _jobs(all)], not game.orders_menu.is_open() and _jobs(all).count("clear") == 3)
	for one: Officer in all:
		alife.orders._end(one)
	_everybody("supplies")
	check("supplies: \"%s\" %s" % [game.speech.last, _jobs(all)], _jobs(all).count("supplies") == 1 and _jobs(all).count("stay") == 2)
	for one: Officer in all:
		alife.orders._end(one)
	_on(game.survivor.world_x + 200.0, 200.0)
	_everybody("scout:22")
	var halls := {}
	for one: Officer in all:
		for stop: Array in alife.orders.order_of(one).get("stops", []):
			halls.get_or_add(stop[0], {})[one] = true
	check("scout: \"%s\" each has other halls: %s" % [game.speech.last, halls.keys()], _jobs(all).count("scout") == 3 and halls.size() == Building.HALLS[22].size() and halls.values().all(func(who: Dictionary) -> bool: return who.size() == 1))
	_everybody("follow")
	check("follow me: %s" % [_jobs(all)], _jobs(all).count("follow") == 3)
	first.goes_back()
	third.goes_back()


func _everybody(what: String) -> void:
	_holds()
	game.orders_menu.press_key(KEY_X)
	game.orders_menu.chosen = _lines().find(what)
	game.orders_menu.press_key(KEY_ENTER)


func _jobs(all: Array) -> Array:
	return all.map(func(one: Officer) -> String: return alife.orders.order_of(one).get("what", "follow"))


## Everybody at a locked door, and at a cabinet.
func _all_loot() -> void:
	await _i_am("hall_21_south", 700.0)
	_aims_at_door("apt_2107")
	first.enter(game.level.scene_file_path, game.survivor.world_x + 100.0)
	first.comes_along()
	var all := [first, second]
	if game.is_locked("apt_2107"):
		_everybody("breach")
		check("breach: \"%s\" %s" % [game.speech.last, _jobs(all)], _jobs(all).count("breach") == 1 and _jobs(all).count("stay") == 1)
		goes(12.0)
		print("   they stand at ", first.x, " ", second.x, ", the door is at ", Building.ROOMS["apt_2107"][2])
		var took := goes(120.0, func() -> bool: return _jobs(all).count("follow") == 2)
		check("it is open, and both are with me again (%.0f s) %s" % [took, _jobs(all)], not game.is_locked("apt_2107") and _jobs(all).count("follow") == 2)
	await _i_am("ready_20", 300.0)
	first.enter(game.level.scene_file_path, 200.0)
	second.enter(game.level.scene_file_path, 240.0)
	var drawer := _drawer()
	drawer.items[0] = Item.new("bandage")
	_i_stand(drawer.position.x + 60.0)
	_on(drawer.global_position.x + drawer.mark_at.x, drawer.global_position.y + drawer.mark_at.y)
	_everybody("loot")
	check("a cabinet: \"%s\" %s" % [game.speech.last, _jobs(all)], _jobs(all).count("loot") == 1 and _jobs(all).count("stay") == 1)
	var took := goes(120.0, func() -> bool: return _jobs(all).count("follow") == 2)
	check("both are with me again (%.0f s) %s" % [took, _jobs(all)], _jobs(all).count("follow") == 2)
	first.goes_back()


## One of them with its face open is in there, in the room behind the front door: he shoots. (Behind a closed door inside it has him first.)
func _hostile(two := false) -> void:
	await _i_am("hall_21_south", 700.0)
	_nobody_in("apt_2107")
	var it := _one_of_them("apt_2107", 1000.0)
	it.start(Convert.Does.HUNTS)
	it.stage = 4
	_aims_at_door("apt_2107")
	if two:
		first.enter(game.level.scene_file_path, game.survivor.world_x + 100.0)
		first.comes_along()
	_picks("clear")
	if two:
		game.orders_menu.button(true)
		game.orders_menu.button(false)
	var had: int = second.kit.rounds
	var saw := {fired = false}
	var took := 0.0
	while took < 300.0 and alife.orders.is_at_work(second) and second.is_awake():
		took += goes(1.0, func() -> bool:
			if is_instance_valid(it) and it.does != Convert.Does.DEAD and it.place == Building.place("apt_2107") and not saw.fired:
				it.does = Convert.Does.HUNTS # it does not calm down until they fight
			return false)
		saw.fired = saw.fired or two and first.is_in_fight() or second.kit.rounds < had - DoorBreach.shells("apt_2107") or second.is_in_fight()
	goes(6.0)
	print("   ", took, " he lives ", second.is_awake(), first.is_awake(), " hits ", it.hits if is_instance_valid(it) else -1.0, " ", second.says)
	check("he fights it", saw.fired)
	first.goes_back()


func _hostile_two() -> void:
	await _hostile(true)


## Locked, and nobody who could open it.
func _nobody() -> void:
	await _i_am("hall_21_south", 700.0)
	_aims_at_door("apt_2107")
	var had: int = second.kit.rounds
	second.kit.rounds = 0
	second.kit.magazines = 0
	second.kit.loose = 0
	_holds()
	check("grey, with the reason: %s" % [_row("clear")], _row("clear")[2].begins_with("locked"))
	_lets_go()
	second.kit.rounds = had


# --- pictures ---

func _on_screen(at: Vector2) -> Vector2:
	var zero: Vector2 = game.screen.to_room(Vector2.ZERO)
	return (at - zero) / ((game.screen.to_room(Vector2(100.0, 100.0)) - zero) / 100.0)


func _films() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	RenderingServer.render_loop_enabled = false
	await _begin()
	game.set_process(true)
	alife.set_process(true)
	var show := func(at: Vector2, row: int, called: String) -> void:
		_mouse_to(at)
		await wait(0.4)
		_middle(true)
		await wait(0.1)
		game.orders_menu.step(1)
		for i in row:
			game.orders_menu.step(1)
		await wait(0.2)
		await _shot(called)
		check("%s: %s %s" % [called, game.orders_menu.title, _lines()], game.orders_menu.is_open())
		game.orders_menu.close()
		_middle(false)
	await wait(2.0)
	await show.call(_on_screen(Vector2(game.survivor.world_x + 90.0, 180.0)), 5, "1_floor")
	await _i_am("hall_21_south", 1130.0)
	second.enter(game.level.scene_file_path, 1080.0)
	await wait(1.5)
	var door := _at("apt_2107")
	await show.call(_on_screen(door.global_position + door.mark_at), 1, "2_door")
	first.comes_along()
	first.enter(game.level.scene_file_path, 1040.0)
	await wait(1.0)
	await show.call(_on_screen(door.global_position + door.mark_at), 0, "2_all_off")
	_middle(true)
	await wait(0.1)
	game.orders_menu.step(1)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_X
	key.pressed = true
	Input.parse_input_event(key)
	await wait(0.3)
	await _shot("2_all_on")
	check("X with the real key", game.orders_menu.is_for_all)
	game.orders_menu.close()
	_middle(false)
	_mouse_to(_on_screen(door.global_position + door.mark_at))
	await wait(0.3)
	_middle(true)
	await wait(0.4)
	game.orders_menu.step(1)
	game.orders_menu.step(1)
	_middle(false)
	await wait(0.2)
	check("who goes in, with the real mouse: %s" % [game.orders_menu.rows], game.orders_menu.asks == "clear")
	await _shot("2_who")
	_middle(true)
	_middle(false)
	for i in 14:
		await wait(1.2)
		await _shot("5_goes_in_%02d" % i)
	first.goes_back()
	alife.orders._end(second)
	await _i_am("ready_20", 300.0)
	second.enter(game.level.scene_file_path, 240.0)
	await wait(1.5)
	var drawer := _drawer()
	_i_stand(drawer.position.x + 60.0)
	await wait(1.0)
	await show.call(_on_screen(drawer.global_position + drawer.mark_at), 0, "3_cabinet")
	alife.orders.open()
	await wait(0.5)
	OrderScreen.current(game).set_what("scout")
	OrderScreen.current(game).set_floor(23)
	await wait(0.2)
	await _shot("4_screen")
