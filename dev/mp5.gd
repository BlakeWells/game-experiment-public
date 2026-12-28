extends "res://dev/pistol.gd"
## Development only: the MP5 of the soldiers in the survivor's hands, with real keys and mouse buttons. The pistol has a
## check of its own. After `--`: a folder for pictures.

var gun := Item.new("mp5:30")


func _ready() -> void:
	SaveGame.file = "user://mp5_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	mimic = game.mimic
	mimic.process_mode = Node.PROCESS_MODE_DISABLED # it stands where it is put
	await wait(0.5)
	game.clock.running = false
	game.clock.hour = 12.0
	_on_bodies()
	_is_an_item()
	await go("apt_2504", 560.0)
	game.inventory.pockets = [gun, Item.new("mp5_magazine:30"), Item.new("bullets_9mm:3"), pistol]
	await _aims()
	await _keeps_on()
	await _climbs()
	await _loads()
	await _changes_guns()
	await _steady_light()
	await _hits()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _on_bodies() -> void:
	for man: Soldier in game.squad.men:
		var x := game.survivor.world_x
		man.place = Building.place("hallway")
		man.x = 600.0
		man.kit.rounds = 11
		man.kit.magazines = 2
		var body := Fallen.leave(game, man)
		var has := body.items.filter(func(item: Item) -> bool: return item != null)
		print("      %s: %s" % [man.look, has.map(func(item: Item) -> String: return "%s %d" % [item.id, item.rounds])])
		var guns := has.filter(func(item: Item) -> bool: return item.id == "mp5")
		if man.look == "pilot":
			check("the pilot has a pistol, no MP5", guns.is_empty() and has.any(func(item: Item) -> bool: return item.id == "p12"))
		else:
			check("%s leaves his MP5 with what was in it, and a full magazine" % man.look, guns.size() == 1 and guns[0].rounds == 11 and has.any(func(item: Item) -> bool: return item.id == "mp5_magazine" and item.rounds == 30))
		check("  nothing on him is counted wrong", game.survivor.world_x == x and has.all(func(item: Item) -> bool: return item.rounds <= Guns.holds(item.id)))


func _is_an_item() -> void:
	check("thirty in it", gun.rounds == 30 and "Loaded: 30 of 30." in gun.details() and gun.title() == "MP5")
	check("one without a number is empty", Item.new("mp5").rounds == 0)
	var plain: Array = SaveGame.items_from(bytes_to_var(var_to_bytes(SaveGame.items_of([gun, Item.new("mp5_magazine:7"), Item.new("bullets_9mm:5")]))), 3)
	check("saved and loaded", plain[0].rounds == 30 and plain[1].rounds == 7 and plain[2].count == 5)
	check("it hangs from the sling, not from a pocket", game.inventory.fits(gun, game.inventory.pockets, Inventory.SLING) and not game.inventory.fits(gun, game.inventory.pockets, 0) and not game.inventory.fits(Item.new("crowbar"), game.inventory.pockets, 0))
	for id: String in ["mp5", "mp5_magazine", "bullets_9mm"]:
		check("  %s has its pictures" % id, Item.new(id).icon() != null and Item.new(id).floor_picture() != null)


func _aims() -> void:
	await tap(KEY_1 + game.inventory.quick().find(gun))
	check("1 holds it ready", game.pistol.is_ready() and game.pistol.kind == Guns.ALL.mp5)
	await wait(0.4)
	check("the help line is about it", game.help.text.begins_with("MP5:"))
	await picture("mp5_ready")
	game.bag_screen.open()
	await wait(0.4)
	await picture("mp5_bag")
	game.bag_screen.close()
	await wait(0.2)
	await at(Vector2(860, 250))
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(1.2)
	check("the right button aims", game.pistol.is_aiming())
	await picture("mp5_aims")
	await _points_there()
	var worst := 0.0
	var arms := game.survivor.arms
	await held(MOUSE_BUTTON_RIGHT, true)
	for i in 40: # both hands, wherever it points
		await at(Vector2(game.survivor.world_x + 160.0, 90.0 + 6.0 * i))
		await wait(0.03)
		for side: Array in [[arms._near, arms.near, arms.near_turn], [arms._far, arms.far, arms.far_turn]]:
			worst = maxf(worst, (side[0][2].position + Vector2.from_angle(side[2]) * Arms.PALM).distance_to(side[1]))
	print("      at most %.1f pixels between a hand and its place on the gun" % worst)
	check("neither hand leaves it", worst < 4.5)


func _keeps_on() -> void:
	await at(Vector2(860, 250))
	await wait(0.9)
	gun.rounds = 30
	await pull()
	await wait(0.4)
	check("a short pull is one shot or two", gun.rounds in [28, 29])
	gun.rounds = 30
	var heard := [0]
	var count := func(_what: Object, _place: String, _at: Vector2, _by: Object) -> void: heard[0] += 1
	game.bullets.landed.connect(count)
	var fired := game.bullets.fired
	await held(MOUSE_BUTTON_LEFT, true)
	var time := 0.0
	while time < 1.0:
		await get_tree().process_frame
		time += get_process_delta_time()
	await held(MOUSE_BUTTON_LEFT, false)
	var shots := 30 - gun.rounds
	print("      %d shots in %.2f s" % [shots, time])
	check("it keeps on while the button is down", absf(shots - time / Guns.ALL.mp5.again) < 3.0 and game.bullets.fired - fired == shots)
	await picture("mp5_fires")
	await wait(0.4)
	check("and stops with it", 30 - gun.rounds - shots <= 1)
	gun.rounds = 2
	await held(MOUSE_BUTTON_LEFT, true)
	await wait(1.0)
	check("empty is empty", gun.rounds == 0 and game.pistol._blaze == 0.0 and not game.pistol._pulls)
	await held(MOUSE_BUTTON_LEFT, false)
	game.bullets.landed.disconnect(count)


func _climbs() -> void:
	gun.rounds = 30
	await wait(0.8)
	var before := game.pistol.angle
	await held(MOUSE_BUTTON_LEFT, true)
	await wait(1.0)
	var after := game.pistol.angle
	await held(MOUSE_BUTTON_LEFT, false)
	print("      the barrel went from %.2f to %.2f" % [before, after])
	check("a long pull lifts the barrel", after < before - 0.08 and after > before - 0.35)
	await wait(1.0)
	check("and it comes down again", absf(game.pistol.angle - before) < 0.05)
	await held(MOUSE_BUTTON_RIGHT, false)
	await wait(0.3)


func _loads() -> void:
	var swap: Dictionary = Guns.ALL.mp5.swap
	gun.rounds = 0
	await tap(KEY_R)
	await wait(swap.out + 0.15)
	check("R takes the magazine out", game.pistol.does == Pistol.Does.SWAPS and game.pistol.picture() == Guns.ALL.mp5.bare)
	await picture("mp5_loads_1")
	await wait(swap.goes_in - swap.out - 0.3)
	await picture("mp5_loads_2")
	await wait(swap.slides - swap.goes_in + 0.15)
	await picture("mp5_loads_3")
	await wait(0.7)
	check("the full one is in, the empty one in the pocket", gun.rounds == 30 and game.inventory.pockets[1].rounds == 0 and not game.pistol.is_busy())
	game.inventory.pockets[2] = null
	gun.rounds = 3
	game.inventory.pockets[1] = Item.new("p12_magazine:12")
	await tap(KEY_R)
	await wait(0.3)
	check("a magazine of the pistol does not fit", not game.pistol.is_busy() and gun.rounds == 3)


func _changes_guns() -> void:
	pistol.rounds = 5
	await tap(KEY_1 + game.inventory.quick().find(pistol))
	await wait(0.6)
	check("the pistol instead", game.pistol.kind == Guns.ALL.p12 and game.help.text.begins_with("Pistol:"))
	await at(Vector2(860, 250))
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(0.6)
	await held(MOUSE_BUTTON_LEFT, true)
	await wait(1.2)
	await held(MOUSE_BUTTON_LEFT, false)
	check("which shoots once for each pull", pistol.rounds == 4)
	await held(MOUSE_BUTTON_RIGHT, false)
	await wait(0.2)
	await tap(KEY_1 + game.inventory.quick().find(gun))
	await wait(0.4)
	Pistol.old_way = true
	await wait(0.2)
	check("the old way is for the pistol only", game.survivor.arms.visible)
	Pistol.old_way = false


## A long pull, and then quick short ones: the light swells once and stays.
func _steady_light() -> void:
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(0.4)
	for short: bool in [false, true]:
		gun.rounds = 30
		var changes := 0
		var rises := true
		var last := 0.0
		var most := 0.0
		var time := 0.0
		var edge := 0.0 # where it last turned round: less than a tenth of the light is nothing one sees
		await held(MOUSE_BUTTON_LEFT, true)
		while time < 2.0:
			if short:
				await held(MOUSE_BUTTON_LEFT, false)
				await held(MOUSE_BUTTON_LEFT, true)
				time += get_process_delta_time()
			await get_tree().process_frame
			time += get_process_delta_time()
			var now := game.pistol._light.energy
			most = maxf(most, now)
			if (now > last) != rises and absf(now - edge) > Pistol.GLOW * 0.1:
				rises = not rises
				changes += 1
				edge = last
			last = now
		await held(MOUSE_BUTTON_LEFT, false)
		print("      %d changes in %.1f s, at most %.2f bright" % [changes, time, most])
		check("no flicker, %s" % ("short pulls" if short else "one long pull"), changes / 2.0 / time <= 3.0 and most < 0.5 and most > 0.1)
		await wait(0.6)
	await held(MOUSE_BUTTON_RIGHT, false)
	await wait(0.2)


func _hits() -> void:
	await go("hallway", 700.0)
	mimic.settle()
	mimic.place = Building.place("hallway")
	mimic.x = 1000.0
	mimic.state = Mimic.State.ROAM
	gun.rounds = 30
	await at(Vector2(1000, 250))
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(1.2)
	var home := game.bullets.went_home
	await held(MOUSE_BUTTON_LEFT, true)
	await wait(0.5)
	await held(MOUSE_BUTTON_LEFT, false)
	await wait(0.2)
	print("      %d of %d hit it: %s" % [game.bullets.went_home - home, 30 - gun.rounds, Mimic.State.keys()[mimic.state]])
	check("a burst hits it", game.bullets.went_home - home >= 3 and mimic.wounds > 0.0)
	mimic.settle()
	mimic.place = Building.place("hall_24_east")
	mimic.x = 400.0
	mimic.state = Mimic.State.ROAM
	mimic._angry_at_men = 0.0
	mimic.heard_in = ""
	await at(Vector2(900, 100))
	await wait(0.5)
	await held(MOUSE_BUTTON_LEFT, true)
	await wait(0.3)
	await held(MOUSE_BUTTON_LEFT, false)
	check("it is heard a floor below", mimic.heard_in == Building.place("hallway"))
	await held(MOUSE_BUTTON_RIGHT, false)
	mimic.settle()
