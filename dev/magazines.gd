extends "res://dev/pistol.gd"
## Development only: magazines with their own rounds, and loading them by hand with the mouse. After `--`: a folder for
## pictures.

var gun := Item.new("p12:12")


func _ready() -> void:
	SaveGame.file = "user://magazines_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	mimic = game.mimic
	mimic.process_mode = Node.PROCESS_MODE_DISABLED
	pistol = gun
	await wait(0.5)
	game.clock.running = false
	game.clock.hour = 12.0
	_counts()
	await go("apt_2504", 560.0)
	await _changes()
	await _by_mouse()
	await _by_itself()
	await _in_the_bag()
	await _long_one()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _put(all: Array) -> void:
	game.inventory.pockets = [gun] + all.map(func(id: String) -> Item: return Item.new(id))
	while game.inventory.pockets.size() < 4:
		game.inventory.pockets.append(null)


func _counts() -> void:
	var one := Item.new("p12:9")
	var out := Guns.take_out(one)
	check("eight come out with the magazine, one stays in the barrel", out.id == "p12_magazine" and out.rounds == 8 and one.rounds == 1 and one.bare and Guns.take_out(one) == null)
	check("  the item says so", "No magazine in it. One round in the barrel." in one.details())
	var again: Item = SaveGame.items_from(SaveGame.items_of([one]), 1)[0]
	check("  also once it was saved", again.bare and again.rounds == 1 and Item.new(one.code()).bare and Item.new(one.code()).rounds == 1)
	check("a full one on top makes thirteen", Guns.change(one, Item.new("p12_magazine:12")) == null and one.rounds == 13 and not one.bare and Item.new("p12:40").rounds == 13)
	var old := Guns.change(one, Item.new("p12_magazine:3"))
	check("  and gives the full one back", old.rounds == 12 and one.rounds == 4)
	check("a shotgun has none", Guns.take_out(Item.new("shotgun:4")) == null and Item.new("shotgun:20").rounds == 8)


func _changes() -> void:
	gun.rounds = 3
	_put(["p12_magazine:7", "p12_magazine:12"])
	await tap(KEY_1)
	await wait(0.6)
	await tap(KEY_R)
	await wait(Guns.ALL.p12.swap.done + 0.2)
	var pockets := game.inventory.pockets
	check("R takes the fullest and keeps what is in the barrel", gun.rounds == 13 and pockets[1].rounds == 7 and pockets[2].rounds == 2)
	gun.rounds = 1
	gun.bare = true
	await tap(KEY_R)
	await wait(Guns.ALL.p12.swap.done + 0.2)
	check("without one in it, it takes the place of nothing", gun.rounds == 8 and not gun.bare and pockets[1] == null)


func _panel(spot: Vector2) -> Vector2:
	var work := Handwork.current
	return work.position + spot * work.scale


func _hand_to(spot: Vector2, steps := 6) -> void:
	var from := Handwork.current.hand
	for i in steps:
		var e := InputEventMouseMotion.new()
		e.position = _panel(from.lerp(spot, (i + 1.0) / steps))
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func _by_mouse() -> void:
	gun.rounds = 0
	gun.bare = false
	_put(["bullets_45:5", "p12_magazine:0"])
	await tap(KEY_R)
	await wait(0.4)
	var work := Handwork.current as MagazineWork
	check("without a loaded one, R begins to load one by hand", work != null and work.item == game.inventory.pockets[2] and game.pistol.does == Pistol.Does.LOADS and work.rounds.size() == 5)
	if work == null:
		return
	await picture("magazine_empty")
	for one in work.rounds:
		one.flipped = false
	work.rounds[0].flipped = true
	var size := work._size()
	await _hand_to(work.rounds[0].at + size / 2.0)
	await held(MOUSE_BUTTON_LEFT, true)
	await _hand_to(work._seat() + size / 2.0)
	check("the wrong way round it does not go in", work._stage == MagazineWork.Stage.LOOSE and "Wrong" in work.hint)
	await held(MOUSE_BUTTON_RIGHT, true)
	await held(MOUSE_BUTTON_RIGHT, false)
	check("  turning it over does not raise the gun", not game.pistol.is_aiming() and not work.rounds[0].flipped)
	await _hand_to(work._seat() + size / 2.0 + Vector2(1, 1))
	await _hand_to(work.hand + Vector2(0, 5), 3)
	await picture("magazine_down")
	await held(MOUSE_BUTTON_LEFT, false)
	await wait(0.1)
	check("let go too early and it jumps out", work._stage == MagazineWork.Stage.LOOSE and work.item.rounds == 0 and work.rounds.size() == 5)
	var tries := 0
	while is_instance_valid(work) and work._finished < 0.0 and tries < 8:
		tries += 1
		for one in work.rounds:
			one.flipped = false
		var before := work.item.rounds
		await _hand_to(work.rounds[0].at + size / 2.0)
		await held(MOUSE_BUTTON_LEFT, true)
		await _hand_to(work._seat() + size / 2.0)
		await _hand_to(work.hand + Vector2(0, 22), 8)
		if before == 2:
			await picture("magazine_back")
		await _hand_to(work.hand + Vector2(18, 0), 5)
		await held(MOUSE_BUTTON_LEFT, false)
	check("five by mouse in five goes", tries == 5 and not game.inventory.has("bullets_45"))
	await wait(0.6)
	check("then it goes into the gun", game.pistol.does == Pistol.Does.SWAPS)
	await wait(2.0)
	check("  and that is loaded", gun.rounds == 5 and game.inventory.find("p12_magazine").rounds == 0)


## Its own magazine, with E.
func _by_itself() -> void:
	gun.rounds = 0
	_put(["bullets_45:12"])
	await tap(KEY_R)
	var work := Handwork.current as MagazineWork
	check("the only magazine is the one in the gun", work != null and work.item == gun)
	key(KEY_E, true)
	await wait(4.2)
	await picture("magazine_e")
	key(KEY_E, false)
	check("E does three in about four seconds, all of them in the magazine", gun.rounds == 3 and work._inside() == 3)
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(0.2)
	check("no shooting meanwhile", not game.pistol.is_aiming())
	await held(MOUSE_BUTTON_RIGHT, false)
	key(KEY_D, true)
	await wait(0.4)
	key(KEY_D, false)
	check("walking off stops it, what is in stays in", not Handwork.is_going_on() and gun.rounds == 3 and game.inventory.count("bullets_45") == 9 and not game.pistol.is_busy())
	await wait(0.5)
	key(KEY_D, true)
	await wait(0.3)
	await tap(KEY_R)
	check("not on the move", not Handwork.is_going_on())
	key(KEY_D, false)
	await wait(0.5)


func _in_the_bag() -> void:
	gun.rounds = 5
	_put(["bullets_45:12", "p12_magazine:12"])
	game.bag_screen.open()
	await wait(0.7)
	await picture("magazine_bag")
	var pockets := game.inventory.pockets
	var choices := func(i: int) -> Array: return game.bag_screen._choices([pockets, i, "pockets"]).map(func(one: Array) -> String: return one[0])
	check("what one can do", "Magazine out" in choices.call(0) and "Load it by hand" in choices.call(0) and "Into the gun" in choices.call(2) and not "Load it by hand" in choices.call(2))
	game.bag_screen._magazine_out(gun)
	await wait(1.0)
	var out := pockets.find_custom(func(item: Item) -> bool: return item != null and item.id == "p12_magazine" and item.rounds == 4)
	check("the magazine comes out", gun.bare and gun.rounds == 1 and out >= 0)
	game.bag_screen._drop(pockets, 1, [pockets, out, "pockets"])
	await wait(0.3)
	check("rounds pulled onto it are loaded by hand", Handwork.current is MagazineWork and (Handwork.current as MagazineWork).item == pockets[out])
	await picture("magazine_bag_loads")
	await tap(KEY_ESCAPE)
	await wait(0.2)
	game.bag_screen._drop(pockets, 2, [pockets, 0, "pockets"])
	await wait(1.5)
	check("a magazine pulled onto the gun goes in", gun.rounds == 13 and not gun.bare and pockets[2] == null)
	game.bag_screen.close()
	await wait(0.3)


func _long_one() -> void:
	game.inventory.pockets = [Item.new("mp5:0"), Item.new("mp5_magazine:17"), Item.new("bullets_9mm:15"), null]
	await tap(KEY_1)
	await wait(0.3)
	await tap(KEY_1)
	await wait(0.6)
	game.pistol.load_by_hand(game.inventory.pockets[1])
	await wait(0.4)
	check("one for the MP5", Handwork.current is MagazineWork and (Handwork.current as MagazineWork).gun == "mp5")
	await picture("magazine_mp5")
	await tap(KEY_ESCAPE)
	await wait(0.3)
