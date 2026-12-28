extends "res://dev/convert_kills.gd"
## Development only: where the light goes when somebody with one is grabbed or killed, see FallenLight. Give a folder for pictures,
## and then one part.

const SHINES := ["flashlight", "hand_torch", "p12"]


func _ready() -> void:
	await begin()
	game.converts.turning.wants_from = INF
	game.clock.running = false
	game.level.set_power(false)
	game.clock.hour = 1.0
	for node: Node in [game.squad, game.flight, game.factions]:
		node.set_process(false)
	var args := OS.get_cmdline_user_args()
	for part: String in ["by_mimic", "by_convert", "others"]:
		if args.size() < 2 or args[1] == part:
			_empty()
			await call("_" + part)
	print("WRONG in total: ", bad)
	get_tree().quit()


func _process(_delta: float) -> void:
	pass


func _gives(what: String) -> void:
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new(what) if what == "flashlight" else null
	game.inventory.hands = [Item.new(what) if what == "hand_torch" else null, null]
	game.inventory.pockets = [Item.new("p12:8") if what == "p12" else null, null, null, null]
	game.flashlight.on = false
	await wait(0.2)
	if what == "p12":
		await press(KEY_1)
		await wait(0.7)
	game._switch_flashlight()
	await wait(0.4)
	check("%s: it shines" % what, game.flashlight.on and game.flashlight.from_gun == (what == "p12"))


func _is_low() -> bool:
	return game.flashlight.at.y > game.level.feet_y - 14.0


func _by_mimic() -> void:
	for what: String in SHINES:
		set_up(X, X + 200.0, -1.0)
		game.survivor.facing = 1.0
		await _gives(what)
		game.inventory.pockets[3] = Item.new("bottle")
		game.mimic.x = X + 40.0
		game.mimic._grab()
		await wait(1.0)
		await picture("mimic_%s" % what)
		var beam := game.flashlight
		var throat := Vector2(game.mimic.grab._at.x, game.mimic.grab._ground() - game.mimic.grab._at.y)
		check("%s: it still shines, %s" % [what, "on the body" if what == "flashlight" else "from the floor"], beam.on and (beam.at.distance_to(throat) < 24.0 if what == "flashlight" else _is_low()))
		await press(KEY_E)
		await until(func() -> bool: return game.survivor.is_free() and not game.is_held_fast(), 3.0)
		await wait(1.0)
		check("%s: free again it is where it belongs" % what, not is_instance_valid(FallenLight.mine_now) and beam.on and not _is_low())
		await picture("free_%s" % what)
		game.mimic.settle()


func _by_convert() -> void:
	for what: String in SHINES:
		game.survivor.place(PLACE)
		game.survivor.facing = -1.0
		await _gives(what)
		makes(PLACE - 60.0)
		await wait(0.2)
		goes_for(game.survivor)
		it.mind.senses.notice("player", it.place, PLACE)
		await until(func() -> bool: return it.kill != null and it.kill.who == game.survivor, 3.0)
		await wait(1.0)
		await picture("convert_%s" % what)
		var chest := (it.kill.light_at(game.survivor) + [Vector2.INF])[0] as Vector2 if it.kill else Vector2.INF
		check("%s: it still shines, %s" % [what, "on the body" if what == "flashlight" else "from the floor"], game.flashlight.on and (game.flashlight.at.distance_to(chest) < 12.0 if what == "flashlight" else _is_low()))
		await until(func() -> bool: return game._dying, 8.0)
		await wait(0.2)
		await picture("convert_%s_end" % what)
		check("%s: and until it is dark" % what, game.flashlight.on)
		await until(func() -> bool: return not game._dying and game.survivor.is_free(), 14.0)
		await wait(0.2)
		check("%s: afterwards nothing is left of that" % what, not is_instance_valid(FallenLight.mine_now) and not game.flashlight.on)
		game.travel(Mimic.HALLWAY, "OutsideMyDoor")
		await wait(1.0)
		game.level.set_power(false)
		_empty()


func _lights() -> Array:
	return game.level.get_children().filter(func(node: Node) -> bool: return node is FallenLight and not node.is_queued_for_deletion())


## Alife decides about it by how dark it is.
func _shines(one: Folk) -> bool:
	one.set_light(true)
	return not one._shone_with.is_empty()


func _others() -> void:
	game.flashlight.on = false
	for how: String in ["mimic", "convert"]:
		game.survivor.place(PLACE - 260.0)
		var one := somebody("lit_" + how, PLACE, {light = true, wears = {top = "hoodie", trousers = "jeans", shoes = "sneakers"}})
		one.start(Soldier.Does.STANDS)
		one.facing = -1.0
		alife.are_still = true
		await until(func() -> bool: return _shines(one), 2.0)
		print("  ", [one.data.light, one.gun_light_on, one.is_awake(), one.visible, one.does, one._torch, one.shows_gun()])
		check("%s: somebody shines a flashlight" % how, not one._shone_with.is_empty() and _lights().is_empty())
		if how == "mimic":
			meets(one, 30.0)
			game.survivor.place(PLACE - 260.0)
			await until(func() -> bool: return _shines(one), 2.0)
			alife.are_still = false
			alife.seize(one)
		else:
			makes(PLACE - 90.0)
			await wait(0.2)
			goes_for(one)
			await until(func() -> bool: return it.kill != null or not (_shines(one) or true), 4.0)
			alife.are_still = false
		await wait(1.1)
		await picture("other_%s" % how)
		check("%s: it falls to the floor and shines there" % how, _lights().size() == 1 and _lights()[0]._is_down and _lights()[0]._beam.switched_on)
		await until(func() -> bool: return one.does == Soldier.Does.DEAD, 8.0)
		await wait(4.0)
		await picture("other_%s_end" % how)
		check("%s: beside the body it goes on" % how, _lights().size() == 1)
		var body := game.carrion.called("folk:lit_" + how)
		for i in body.body.items.size():
			body.body.items[i] = null
		await wait(0.8)
		check("%s: taken from the body it is gone" % how, _lights().is_empty())
		_empty()
