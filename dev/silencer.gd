extends "res://dev/pistol.gd"
## Development only: what bullets leave in a room, how they glance off and go through wood, and the silencer, on the pistol of the survivor and
## on that of somebody else. After `--`: a folder for pictures, which needs a screen.

const ROOM := "apt_2504"
var here := Building.place(ROOM)
var _flies := true


func _ready() -> void:
	SaveGame.file = "user://silencer_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	add_child(game)
	get_window().unfocusable = true
	mimic = game.mimic
	mimic.process_mode = Node.PROCESS_MODE_DISABLED
	await wait(0.5)
	game.clock.running = false
	game.clock.hour = 12.0
	for one: Node in [game.squad, game.flight, game.factions, game.alife]:
		one.set_process(false)
	await go(ROOM, 1010.0)
	pistol = Item.new("p12:12")
	game.inventory.pockets = [pistol, null, null, null]
	await tap(KEY_1)
	await _leaves_holes()
	_flies = false
	_glances()
	_goes_through()
	_codes()
	_flies = true
	await _is_quiet()
	await _fits_in_the_bag()
	await _of_others()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## Those who do that in the game stand still here.
func _process(delta: float) -> void:
	if game and game.bullets and _flies:
		game.bullets.update(delta)


func _all_holes(where := here) -> int:
	var many: int = game.bullets.scars.in_place(where).hole.size() + game.bullets.scars.in_place(where).crack.size()
	for stains: Array in game.bullets.scars.soaked.all.get(where, {}).values():
		many += stains.filter(func(one: Array) -> bool: return one[0] == "hole").size()
	return many


func _nearest(to: Vector2) -> float:
	var least := INF
	for one: Array in game.bullets.scars.in_place(here).hole + game.bullets.scars.in_place(here).crack:
		least = minf(least, Vector2(one[0], one[1]).distance_to(to))
	for key: String in game.bullets.scars.soaked.all.get(here, {}):
		for node: Node in game.level.get_children():
			if node is Sprite2D and Soaked.key_of(node) == key:
				for one: Array in game.bullets.scars.soaked.all[here][key]:
					if one[0] == "hole":
						least = minf(least, (node.position + Vector2(one[1], one[2])).distance_to(to))
	return least


## Wherever the mouse is on the wall or on what stands there, there is the hole.
func _leaves_holes() -> void:
	await held(MOUSE_BUTTON_RIGHT, true)
	for off: Vector2 in [Vector2(150, 215), Vector2(230, 250), Vector2(190, 170), Vector2(-150, 230), Vector2(-180, 280), Vector2(200, 300)]:
		pistol.rounds = 5
		await at(Vector2(game.survivor.world_x + off.x, off.y))
		await wait(1.4) # until the view has moved, too
		var aim := game.aim
		var before := _all_holes()
		await pull()
		await wait(0.06)
		if off.x == 150.0:
			await picture("shot")
		await wait(0.5)
		var from := _nearest(aim)
		check("a hole where the mouse was, %.0f pixels off" % from, _all_holes() > before and from < 20.0)
	var brass: int = game.bullets.scars.in_place(here).brass.size()
	await wait(1.0)
	check("every case lies there: %d" % game.bullets.scars.in_place(here).brass.size(), game.bullets.scars.in_place(here).brass.size() == 6 and brass > 3 and game.pistol._cases.is_empty())
	await picture("holes")
	_flies = false
	for way: Vector2 in [Vector2(0.3, 0.6), Vector2(0.3, -0.9), Vector2(1, 0)]: # floor, ceiling, the end of the room
		var kinds: int = game.bullets.scars.in_place(here).hole.filter(func(one: Array) -> bool: return one.size() > 3).size()
		var from := Vector2(game.survivor.world_x, 240.0)
		game.bullets.fire(game.survivor, here, from, from + way * 100.0, "p12", 1, 1.0, true)
		for i in 60:
			game.bullets.update(1.0 / 60.0)
		check("one in the %s" % ["floor", "ceiling", "end of the room or a door"][[Vector2(0.3, 0.6), Vector2(0.3, -0.9), Vector2(1, 0)].find(way)], way == Vector2(1, 0) or game.bullets.scars.in_place(here).hole.filter(func(one: Array) -> bool: return one.size() > 3).size() > kinds)
	await picture("floor")
	await held(MOUSE_BUTTON_RIGHT, false)


func _glances() -> void:
	var glanced := 0
	for i in 40:
		var from := Vector2(1000.0, 282.0)
		game.bullets.fire(game.survivor, here, from, from + Vector2(100.0, 30.0), "p12", 1, 1.0, true)
		for k in 30:
			game.bullets.update(1.0 / 60.0)
			if game.bullets.flying.any(func(one: Dictionary) -> bool: return one.force < 1.0 and one.way.y < 0.0):
				glanced += 1
				break
		game.bullets.clear()
	print("      %d of 40" % glanced)
	check("some glance off the floor", glanced > 8 and glanced < 35)


func _goes_through() -> void:
	var level := game.level
	var door: SideDoor
	for node: Node in level.get_children():
		if node is SideDoor and not node is Gate and not node is LowGap and not node is Shutter and not node is Blockade and not node.stops_mimics() and node.is_blocking():
			door = node if door == null else door
	check("there is a door of wood", door != null)
	if door == null:
		return
	var got := []
	var hears := func(what: Object, _where: String, _at: Vector2, _by: Object) -> void: got.append(what)
	game.bullets.landed.connect(hears)
	var x := door.position.x + door.wall_width / 2.0
	var way := -1.0 if x > (level.walk_from + level.walk_to) / 2.0 else 1.0
	game.bullets.fire(game.survivor, here, Vector2(x - way * 5.0, 240.0), Vector2(x + way * 200.0, 240.0), "p12", 1, 1.0, true)
	game.bullets.flying[-1].at.x = x - way * 5.0
	game.bullets.flying[-1].way = Vector2(way, 0.0)
	var left := 1.0
	for i in 10:
		game.bullets.update(1.0 / 240.0)
		for one: Dictionary in game.bullets.flying:
			left = minf(left, one.force)
	game.bullets.landed.disconnect(hears)
	game.bullets.clear()
	check("it goes through the door, weaker", got == [door] and left == Bullets.WOOD_LEAVES)


func _codes() -> void:
	for code: String in ["p12:12/silenced", "p12:1/bare/silenced", "p12:1/bare", "p12:7"]:
		check("the same again: " + code, Item.new(code).code() == code)
	var one: Item = SaveGame.items_from(SaveGame.items_of([Item.new("p12:5/silenced")]), 1)[0]
	check("it is saved", one.silenced and one.rounds == 5)
	check("it can be seen in its picture", one.icon().get_width() > Item.new("p12").icon().get_width())
	check("and in its name", one.title() == "Silenced P12 pistol")
	check("nothing else takes one", not Guns.takes_silencer(Item.new("mp5")) and Guns.takes_silencer(pistol))


## What everybody hears of one shot: [loud for the mimic, whether it was a shot].
func _is_quiet() -> void:
	pistol.silenced = true
	await held(MOUSE_BUTTON_RIGHT, true)
	await at(Vector2(game.survivor.world_x + 160.0, 230.0))
	await wait(1.4)
	check("it is on the barrel", game.pistol.hands._silencer.visible)
	await picture("silenced")
	for quiet: bool in [false, true]:
		pistol.silenced = quiet
		pistol.rounds = 3
		await wait(0.7)
		game.noise_meter._rings.clear() if "_rings" in game.noise_meter else null
		var end := game.pistol.muzzle()
		await pull()
		check("%s: fire %.2f" % ["silenced" if quiet else "open", game.pistol._blaze], game.pistol._blaze < 0.2 if quiet else game.pistol._blaze > 0.6)
		if quiet:
			await wait(0.06)
			await picture("silenced_shot")
		var far := Building.place("hall_22_north")
		var next := Building.place(Building.ROOMS[ROOM][1])
		var loud := Guns.SILENCED_LOUD if quiet else Pistol.LOUD
		check("  %s heard three floors below, and next door it is" % ["not" if quiet else "also"], game.building.is_within(here, far, Loudness.ways(loud, true)) != quiet and game.building.is_within(here, next, Loudness.ways(loud, true)))
		check("  the barrel ends further out" if quiet else "  the barrel ends at %.0f" % (end.x - game.survivor.world_x), (end.x - game.survivor.world_x > 70.0) == quiet)
	await held(MOUSE_BUTTON_RIGHT, false)
	pistol.silenced = false


func _fits_in_the_bag() -> void:
	var silencer := Item.new(Guns.SILENCER)
	game.inventory.pockets = [pistol, silencer, null, null]
	game.bag_screen.open()
	await wait(0.4)
	check("dragged onto the pistol", game.bag_screen._load_onto(silencer, pistol))
	await wait(BagScreen.CHANGES + 0.4)
	check("it is on, and nowhere else", pistol.silenced and not silencer in game.inventory.carried())
	await picture("bag")
	game.bag_screen._silencer_off(pistol)
	await wait(BagScreen.CHANGES + 0.4)
	check("and off again", not pistol.silenced and game.inventory.has(Guns.SILENCER))
	var mp5 := Item.new("mp5:3")
	check("not onto an MP5", game.bag_screen._load_onto(game.inventory.find(Guns.SILENCER), mp5) and not mp5.silenced)
	game.bag_screen.close()
	await wait(0.4)


func _of_others() -> void:
	game.mimic.place = Building.place("hall_22_north")
	var all := []
	for i in 3:
		var one: Folk = game.alife.add({id = "quiet%d" % i, name = "Quiet %d" % i, faction = "test", band = "test %d" % i, home = here, career = "office", gun = "p12", rounds = 12, silenced = i > 0})
		one.place = here
		one.x = game.survivor.world_x + 90.0 + 70.0 * i
		one.facing = 1.0
		one.start(Soldier.Does.AIMS)
		one._since_shot = 5.0
		one._for = 1.0
		all.append(one)
	for i in 20:
		for one: Folk in all:
			one._since_shot = 5.0 if one != all[2] else 0.03
			one.show_himself(1.0 / 30.0)
	check("only those with one show it", not all[0]._arms.silencer.visible and all[1]._arms.silencer.visible)
	check("their barrel ends further out", absf(all[1].muzzle().x - all[1].x) > absf(all[0].muzzle().x - all[0].x) + 10.0)
	await picture("others")
	for one: Folk in all.slice(0, 2):
		var quiet: bool = one.data.silenced
		var ears := all[2] as Folk
		ears.mind.senses.knows.clear()
		ears.facing = 1.0
		game.bullets.fire_at(one, here, one.muzzle(), game.survivor, "handgun", 1, 1.0)
		check("%s, somebody in the room hears %s" % ["silenced" if quiet else "open", ears.mind.senses.knows.keys()], ears.mind.senses.knows.has(Alife.SHOTS) != quiet)
		one.sound_shot()
	check("whoever dies leaves it on the gun", all[1].gun_code(3) == "p12:3/silenced" and all[0].gun_code(3) == "p12:3")
	game.bullets.clear()
