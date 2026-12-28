extends "res://dev/points.gd"
## Development only: the tracking device, her laptop and the workbench can be carried home and still work there.


func _ready() -> void:
	SaveGame.file = "user://hauls_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	await wait(0.4)
	game.inventory.hands = [null, null]
	await _device()
	await _laptop()
	await _bench()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _here(kind: Callable) -> Array:
	return game.level.get_children().filter(func(n: Node) -> bool: return kind.call(n) and not n.is_queued_for_deletion())


func _set_down(where: String, x: float) -> void:
	await go(where, x)
	game.hauling._process(0.0)
	game.hauling.put_down()
	await wait(0.2)


func _device() -> void:
	await go("apt_2502", 200.0)
	var found := _here(func(n: Node) -> bool: return n is Tracker)
	check("the device stands in the hacker's room", found.size() == 1)
	if found.is_empty():
		return
	game.hauling.pick_up((found[0] as Tracker).sprite.get_node_or_null("Fitting") if (found[0] as Tracker).sprite.has_node("Fitting") else _here(func(n: Node) -> bool: return n is Fitting and n.sprite == (found[0] as Tracker).sprite)[0])
	check("it can be carried", game.hauling.carried == "spy_desk")
	await wait(0.2)
	check("and is gone from there", _here(func(n: Node) -> bool: return n is Tracker).is_empty())
	await _set_down("office_apartment", 260.0)
	found = _here(func(n: Node) -> bool: return n is Tracker)
	check("it stands at home, carrying %s" % game.hauling.carried, found.size() == 1 and not game.hauling.is_hauling())
	if found.is_empty():
		return
	var device := found[0] as Tracker
	check("on the work table (its foot at %.0f)" % (device.sprite.position.y + 32.0), device.sprite.position.y + 32.0 < 280.0)
	game.building.live[25] = true
	game.mimic.place = Building.place("hall_24_west")
	game.mimic.x = 700.0
	game.mimic.state = Mimic.State.ROAM
	device.use(game)
	check("it runs", device.on)
	game.survivor.place(device.position.x)
	device.use(game)
	await wait(0.3)
	var views := game.get_children().filter(func(n: Node) -> bool: return n is Tracker.TrackerView)
	check("its screen shows", views.size() == 1)
	if views:
		check("the monster on 24: %s" % [views[0].heard], views[0].heard.size() > 0 and views[0].heard[0][0] == 24)
		await picture("tracker")
		views[0].close()
	await wait(0.1)


func _laptop() -> void:
	await go("apt_2502", 540.0)
	var laptop := _here(func(n: Node) -> bool: return n is Laptop and not n is DesktopPc)[0] as Laptop
	game.hauling.pick_up_laptop(laptop)
	await wait(0.1)
	check("her laptop is lifted", _here(func(n: Node) -> bool: return n is Laptop and not n is DesktopPc).is_empty() and game.inventory.has(Item.LAPTOP))
	game._show(Building.place("office_apartment"))
	await wait(0.1)
	game.hauling.stand(game.inventory.find(Item.LAPTOP), 310.0)
	await wait(0.1)
	var home := _here(func(n: Node) -> bool: return n is Laptop and n.owner_name == "moth")
	check("it is hers at home too, with the cameras", home.size() == 1 and "cctv_26" in home[0].installed and not game.inventory.has(Item.LAPTOP))
	var kept := game.hauling.to_save()
	check("and it is saved with everything", str(kept).contains("moth") and str(kept).contains("cctv_26"))


func _bench() -> void:
	await go("apt_2504", 360.0)
	var bench := _here(func(n: Node) -> bool: return n is Sprite2D and Hauling.picture_of(n) == "workbench")
	check("the workbench is next door", bench.size() == 1)
	if bench.is_empty():
		return
	var fitting := _here(func(n: Node) -> bool: return n is Fitting and n.sprite == bench[0])
	check("it can be lifted", fitting.size() == 1)
	if fitting:
		game.survivor.place(bench[0].position.x + 40.0)
		game.hauling.pick_up(fitting[0])
		check("not with the laptop on it", not game.hauling.is_hauling())
		game.hauling.pick_up_laptop(_here(func(n: Node) -> bool: return n is Laptop and not n is DesktopPc)[0])
		game.inventory.hands.fill(null)
		await wait(0.1)
		game.hauling.pick_up(fitting[0])
		await wait(0.1)
		check("it is lifted", game.hauling.carried == "workbench")
		await _set_down("office_apartment", 380.0)
		check("and stands at home", _here(func(n: Node) -> bool: return n is Sprite2D and Hauling.picture_of(n) == "workbench").size() == 1)
		check("things are made faster there", Hauling.bench_at(game.level, game.survivor.world_x) == 0.5)
		var drawers := _here(func(n: Node) -> bool: return n is Stash and n.has_meta("stands"))
		check("its drawers came along", drawers.size() == 1)
		if drawers:
			drawers[0].items[0] = Item.new("cloth")
			check("and are saved", str(game.hauling.to_save().stands).contains("cloth"))
