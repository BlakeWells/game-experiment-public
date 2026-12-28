extends "res://dev/pistol.gd"
## Development only: the shotgun of the police in the survivor's hands, with real keys and mouse buttons. After `--`: a
## folder for pictures.

var gun := Item.new("shotgun:3")
var kind: Dictionary = Guns.ALL.shotgun


func _ready() -> void:
	SaveGame.file = "user://shotgun_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	mimic = game.mimic
	pistol = gun
	mimic.process_mode = Node.PROCESS_MODE_DISABLED # it stands where it is put
	await wait(0.5)
	game.clock.running = false
	game.clock.hour = 12.0
	await go("apt_2504", 560.0)
	game.inventory.pockets = [gun, Item.new("shells_12:4"), null, null]
	check("three shells in it, eight at most", gun.rounds == 3 and "Loaded: 3 of 8." in gun.details() and Item.new("shotgun:20").rounds == 8 and Item.new("shells_12:4").count == 4)
	await _comes_up()
	await _shoots()
	await _loads()
	await _points_there()
	await _steady_light()
	await _hits()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _comes_up() -> void:
	await tap(KEY_1)
	check("1 takes it and works the pump", game.pistol.is_ready() and game.pistol.kind == kind and game.pistol._cycle < 0.2)
	await wait(0.7)
	check("which ends by itself", game.pistol._cycle == INF and game.pistol.picture() == kind.shut)
	await picture("shotgun_ready")
	await at(Vector2(860, 250))
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(1.0)
	check("the right button aims", game.pistol.is_aiming())
	await picture("shotgun_aims")
	var worst := 0.0
	var arms := game.survivor.arms
	for i in 40: # both hands, wherever it points
		await at(Vector2(game.survivor.world_x + 160.0, 90.0 + 6.0 * i))
		await wait(0.03)
		for side: Array in [[arms._near, arms.near, arms.near_turn], [arms._far, arms.far, arms.far_turn]]:
			worst = maxf(worst, (side[0][2].position + Vector2.from_angle(side[2]) * Arms.PALM).distance_to(side[1]))
	print("      at most %.1f pixels between a hand and its place on the gun" % worst)
	check("neither hand leaves it", worst < 4.5)


func _shoots() -> void:
	await at(Vector2(860, 250))
	await wait(0.8)
	var fired := game.bullets.fired
	await pull()
	check("one shot, eight pellets", gun.rounds == 2 and game.bullets.fired - fired == 8)
	var ways := {}
	for one: Dictionary in game.bullets.flying:
		ways[snappedf(one.way.y, 0.001)] = true
	check("  which spread", ways.size() > 3 or game.bullets.flying.is_empty())
	await pull()
	check("not again before it is pumped", gun.rounds == 2)
	var pictures := {}
	var cases := 0
	for i in 30:
		await wait(0.03)
		pictures[game.pistol.picture()] = true
		cases = maxi(cases, game.pistol._cases.size())
		if i == 14:
			await picture("shotgun_pumps")
	check("the pump goes back and forth, and the shell flies off", pictures.has(kind.back) and pictures.has(kind.halfway) and game.pistol.picture() == kind.shut and cases == 1)
	await pull()
	await wait(1.0)
	await pull()
	await wait(1.0)
	check("until it is empty", gun.rounds == 0)
	await pull()
	check("then it clicks", game.thought.text == "Empty.")
	await held(MOUSE_BUTTON_RIGHT, false)
	await wait(0.4)


func _loads() -> void:
	await tap(KEY_R)
	await wait(Pistol.FILL.out + Pistol.FILL.each * 0.75)
	await picture("shotgun_loads")
	await wait(Pistol.FILL.each * 0.4)
	check("shells go in one at a time", gun.rounds == 1 and game.pistol.does == Pistol.Does.FILLS)
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(0.25)
	check("one can stop for a shot", game.pistol.is_aiming() or game.pistol.does == Pistol.Does.FILLS)
	await wait(1.2)
	var left := gun.rounds
	check("  it is made ready first", not game.pistol._unready and left >= 1)
	await pull()
	check("  and shoots", gun.rounds == left - 1)
	await tap(KEY_R) # while it is still pumped
	await wait(1.0)
	check("R during the pumping counts", game.pistol.does == Pistol.Does.FILLS)
	await wait(Pistol.FILL.out + Pistol.FILL.each * 4.0 + 0.8)
	check("all four are in", gun.rounds == 3 and not game.inventory.has("shells_12") and game.pistol.is_aiming())
	await held(MOUSE_BUTTON_RIGHT, false)


func _hits() -> void:
	await go("hallway", 700.0)
	mimic.settle()
	mimic.place = Building.place("hallway")
	mimic.state = Mimic.State.ROAM
	await held(MOUSE_BUTTON_RIGHT, true)
	var home := []
	for far: float in [90.0, 480.0]:
		gun.rounds = 8
		mimic.x = 700.0 + far
		mimic.wounds = 0.0
		mimic.state = Mimic.State.ROAM
		await at(Vector2(mimic.x, 250))
		await wait(1.3)
		var before := game.bullets.went_home
		for i in 4:
			await pull()
			await wait(0.2)
			mimic.settle()
			mimic.place = Building.place("hallway")
			mimic.state = Mimic.State.ROAM
			mimic.x = 700.0 + far
			await wait(0.9)
		home.append((game.bullets.went_home - before) / 4.0)
	print("      pellets that hit: %.1f close, %.1f at 480" % home)
	check("up close nearly all hit, further off fewer", home[0] > 6.0 and home[1] < home[0] and home[1] > 1.0)
	for about: Array in [[1, 8], [8, 10], [14, 10], [20, 10]]: # full hits until it runs, in any light, of the player and of the police
		for by_men: bool in [false, true]:
			game.clock.day = about[0]
			mimic.settle()
			mimic.place = Building.place("hallway")
			mimic.wounds = 0.0
			mimic._beaten = false
			mimic.hurt_until = 0.0
			mimic.wounds_bears = mimic._toughness()
			var shells := 0
			while not mimic._beaten and shells < 60:
				shells += 1
				for pellet in 8:
					mimic.state = Mimic.State.ROAM
					mimic.be_shot(700.0, by_men, 1, mimic.part_of(Bullets.GUNS.shotgun.beats_it) / 8.0)
			print("      day %d, %s: %d shells" % [about[0], "police" if by_men else "player", shells])
			check("on day %d it takes about %d shells" % about, absi(shells - about[1]) <= 1)
	mimic._beaten = false
	await held(MOUSE_BUTTON_RIGHT, false)
	mimic.settle()
