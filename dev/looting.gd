extends "res://dev/points.gd"
## Development only: everybody who can lie dead in the building, and whether their pockets can be searched with the keys and
## the mouse from anywhere along the body. After `--`: a folder for pictures. KINDS=convert,turned runs only those.

const X := 640.0
const HALL := "hall_25_south"
const KINDS := ["resident", "robber", "officer", "james", "conner", "pilot", "convert", "turned"]
## More than the pockets hold.
const PACK := ["beans", "water", "bandage", "cloth", "spark_plug", "batteries", "can", "noodles", "mre", "lighter"]
const WEARS := {wears = {top = "hoodie", trousers = "jeans", shoes = "sneakers"}}
var alife: Alife


func _ready() -> void:
	seed(4)
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	alife = game.alife
	get_window().unfocusable = true
	game.help.visible = false
	await wait(0.6)
	game.clock.running = false
	game.flashlight.on = true
	for one: Node in [game.squad, game.flight, game.factions, game.mimic, game.converts, alife]:
		one.set_process(false)
	for one: Folk in alife.people.duplicate():
		alife.remove(one)
	await go(HALL, X)
	for node in game.level.get_children(): # only the glass stays, which bodies lie on
		if node is Interactable and not node is BrokenGlass and not node is Litter:
			node.reach = 0.0
	print("      inside %s" % game.level.space_around(X))
	var asked := OS.get_environment("KINDS")
	for kind: String in Array(asked.split(",")) if asked else KINDS:
		await _dies(kind)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func stand(x: float) -> void:
	await until(game.survivor.is_free, 4.0)
	game.survivor.place(x)
	game.survivor.space = game.level.space_around(x)
	await wait(0.15)


func press(k: Key) -> void:
	key(k, true)
	await wait(0.05)
	key(k, false)
	await wait(0.05)


func until(what: Callable, seconds: float) -> bool:
	while seconds > 0.0 and not what.call():
		await get_tree().process_frame
		seconds -= get_process_delta_time()
	return seconds > 0.0


func picture(file: String) -> void:
	if DisplayServer.get_name() != "headless":
		await super(file)


func _somebody(id: String, more: Dictionary) -> Folk:
	var one := alife.add({id = id, name = "Sam Doe", faction = "survivors"}.merged(more, true))
	alife._comes(one)
	one.enter(game.level.scene_file_path, X)
	return one


func _body_of(kind: String) -> Carrion.Remains:
	match kind:
		"resident":
			var one := _somebody("loot_resident", WEARS.merged({does = "settles", pack = PACK, room = "2402"}))
			alife.lose(one, null)
			return game.carrion.called("folk:loot_resident")
		"robber":
			alife.lose(_somebody("loot_robber", WEARS.merged({gun = "p12"})), null)
			return game.carrion.called("folk:loot_robber")
		"officer":
			var one := _somebody("loot_officer", {does = "guards", faction = "police", career = "police"})
			print("      carries %s" % [one.belongings()])
			alife.lose(one, null)
			return game.carrion.called("folk:loot_officer")
		"james", "conner", "pilot":
			var man: Soldier = game.squad.pilot if kind == "pilot" else game.squad.called(kind)
			man.place = game.level.scene_file_path
			man.x = X
			Fallen.leave(game, man)
			return game.carrion.called("fallen:" + kind)
		"convert":
			var one := game.converts._add("office")
			one.enter(game.level.scene_file_path, X)
			game.converts.has_died(one)
			return game.carrion.called(one.id_of())
		"turned":
			var one := game.converts.make_soldier("james", game.level.scene_file_path, X)
			game.converts.has_died(one)
			return game.carrion.called(one.id_of())
	return null


func _dies(kind: String) -> void:
	game.inventory.hands.fill(null)
	game.inventory.pockets.fill(null)
	var one := _body_of(kind)
	check("%s: there is a body" % kind, one != null)
	if one == null:
		return
	await wait(0.4)
	var body := one.body
	body._fill()
	var box := (one.picture as Sprite2D).get_transform() * (one.picture as Sprite2D).get_rect()
	print("      %s: lies at %d, picture %s, holds %s, floor %s" % [kind, body.position.x, box, _in(body.items), game.level.get_children().filter(func(n: Node) -> bool: return n is Stash and n.on_floor).map(func(n: Stash) -> Array: return _in(n.items))])
	if kind == "convert": # what was in them stayed where it got up
		body.items[0] = Item.new("can")
	check("%s: has something in the pockets" % kind, body.items.any(func(item: Item) -> bool: return item != null))
	if kind == "resident":
		var beside := []
		for node in game.level.get_children():
			if node is Stash and node.on_floor:
				beside.append_array(_in(node.items))
		check("nothing they had is lost (beside them: %s)" % [beside], PACK.all(func(id: String) -> bool: return id in beside or id in _in(body.items)))
	for off: float in [0.0, -55.0, 55.0]:
		await _by_key(kind, body, off)
	for off: float in [0.0, -50.0, 50.0]:
		await _by_mouse(kind, body, off)
	for node: Node in [one.picture, one.body]:
		node.get_parent().remove_child(node)
		node.queue_free()
	for node in game.level.get_children():
		if node is Stash and node.on_floor:
			node.remove_from_group("heaps")
			node.queue_free()
	await wait(0.1)


func _in(items: Array) -> Array:
	return items.filter(func(item: Item) -> bool: return item != null).map(func(item: Item) -> String: return item.id)


func _anew(body: Corpse) -> void:
	if game.bag_screen.visible:
		game.bag_screen.close()
	body.remove_meta("seen")
	body._next = 0
	game.finished = null
	game._mouse_rests = INF
	game.passed = null
	game._chosen = null
	game._goal = null
	game.hovered = null


func _by_key(kind: String, body: Corpse, off: float) -> void:
	_anew(body)
	game._mouse_rests = INF
	await stand(body.position.x + off)
	game.pointing.forget()
	await wait(0.1)
	await press(KEY_E)
	await wait(0.2)
	check("%s: E from %+d opens the pockets (%s)" % [kind, off, game.thought.text], game.bag_screen.searched() == body)
	if off == 0.0:
		_anew(body)
		await wait(0.1)
		await press(KEY_R)
		check("%s: R looks at the body (%s)" % [kind, game.thought.text], not game.bag_screen.visible and body._next == 1)


func _by_mouse(kind: String, body: Corpse, off: float) -> void:
	_anew(body)
	await stand(body.position.x - 80.0)
	await point_at(Vector2(body.position.x + off, body.position.y + 2.0), 0.3)
	print("      mouse %+d: %s %s" % [off, game.pointing.title, words()])
	if off == 0.0:
		await picture("loot_%s_point" % kind)
	await click_there()
	await until(func() -> bool: return game.bag_screen.visible, 3.0)
	check("%s: a click at %+d opens the pockets (%s)" % [kind, off, game.thought.text], game.bag_screen.searched() == body)
	if off == 0.0 and game.bag_screen.visible:
		await wait(2.5)
		await picture("loot_%s" % kind)
		var had := body.items.duplicate()
		var many: int = had.count(null)
		var i: int = had.find_custom(func(item: Item) -> bool: return item != null)
		if i >= 0:
			await click_on(i, body.items)
			check("%s: a click takes %s (%s)" % [kind, had[i].id, game.bag_screen._message], body.items.count(null) == many + 1)
		body.items.fill(null)
		game.bag_screen.close()
		await wait(0.1)
		check("%s: emptied, it lets go of E" % kind, body.is_exhausted())
		body.items = had
