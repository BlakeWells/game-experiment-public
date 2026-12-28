extends "res://dev/alife.gd"
## Development only: other people with a gun in both hands: how they hold, shoot, pump and load it. After `--`: a folder for
## pictures, which needs a screen.

const LOOKS := [{career = "police", gun = "shotgun"}, {career = "nurse", woman = true, gun = "shotgun"}, {career = "office", body = "old", gun = "shotgun"}, {career = "office", gun = "p12"}]


func _ready() -> void:
	SaveGame.file = "user://armed_folk_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	squad = game.squad
	mimic = game.mimic
	alife = game.alife
	await wait(0.4)
	game.clock.running = false
	for one: Node in [squad, game.flight, game.factions, mimic, alife]:
		one.set_process(false)
	_clear_all()
	await _holds()
	_loads()
	await _dies()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## Every pose, a second of it, and at the end of it where the hands are.
func _holds() -> void:
	await go(FLAT, 640.0)
	var all := []
	for i in LOOKS.size():
		var one := put("look%d" % i, "test_a", FLAT, 400.0 + 160.0 * i, LOOKS[i])
		one.facing = 1.0
		all.append(one)
	for how: Array in [["carries", Soldier.Does.STANDS], ["walks", Soldier.Does.WALKS], ["aims", Soldier.Does.AIMS], ["shoots", Soldier.Does.SHOOTS], ["pumps", Soldier.Does.SHOOTS], ["loads", Soldier.Does.RELOADS]]:
		var worst := 0.0
		for one: Folk in all:
			one.start(how[1])
			one._kind = "walk"
			one._since_shot = 5.0
			for i in 30:
				one._for = i / 30.0
				one._way = i * 2.0
				if how[0] in ["shoots", "pumps"]:
					one._since_shot = i / 30.0 * (0.06 if how[0] == "shoots" else 0.45)
				one.show_himself(1.0 / 30.0)
			var in_hand: bool = one._arms != null and one._arms.visible
			check("%s %s: %s" % [one.data.gun, how[0], "in both hands" if in_hand else "in the holster"], in_hand == (one.data.gun == "shotgun" or not how[0] in ["carries", "walks"]))
			if in_hand:
				for side: Array in [[one._arms._near, one._arms.near, one._arms.near_turn], [one._arms._far, one._arms.far, one._arms.far_turn]]:
					worst = maxf(worst, (side[0][2].position + Vector2.from_angle(side[2]) * Arms.PALM).distance_to(side[1]))
				if how[0] == "aims":
					var kind: Dictionary = Guns.ALL[one.data.gun]
					var end: Vector2 = one._arms.position + (one._arms.near + kind.muzzle - kind.grip) * Vector2(one.facing, 1.0)
					var says := one.muzzle() - Vector2(one.x, game.bullets.feet_at(one.place, one.x) - Person.FEET)
					check("  the bullets come out of the barrel", (end + Vector2(0, Person.FEET)).distance_to(says) < 3.0)
		print("      %s: at most %.1f pixels between a hand and its place" % [how[0], worst])
		check("%s: the hands are where they belong" % how[0], worst < 5.0)
		if OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/folk_%s.png" % [OS.get_cmdline_user_args()[0], how[0]])


## Shell by shell, and what is not in yet is not lost when somebody interrupts it.
func _loads() -> void:
	_clear_all()
	var one := put("one", "test_a", HALL, 500.0, {gun = "shotgun", rounds = 6})
	one.kit.rounds = 0
	check("empty with shells left: he can still shoot", one.can_shoot())
	one._since_shot = 9.0
	check("no shot without a shell", not one.fire() and one.does == Soldier.Does.RELOADS)
	var time := 0.0
	while time < 1.6:
		one.live(0.02)
		time += 0.02
	print("      %d in after %.1f s" % [one.kit.rounds, time])
	check("two are in", one.kit.rounds == 2)
	one.start(Soldier.Does.FLINCHES)
	one.start(Soldier.Does.RELOADS)
	while one.does == Soldier.Does.RELOADS and time < 9.0:
		one.live(0.02)
		time += 0.02
	check("full, and ready", one.kit.rounds == 8 and one.does == Soldier.Does.AIMS and one.kit.loose == 0 and one.kit.magazines == 1)
	one._since_shot = 9.0
	var fired := game.bullets.fired
	check("he shoots", one.fire() and one.kit.rounds == 7)
	alife.bands[0]._shoot(one, game.survivor) if alife.bands else null
	check("eight pellets", alife.bands.is_empty() or game.bullets.fired - fired == 8)


func _dies() -> void:
	_clear_all()
	await go(HALL, 200.0)
	var one := put("one", "test_a", HALL, 500.0, {gun = "shotgun"})
	one.kit.rounds = 5
	var body := Corpse.new()
	alife._fill_pockets(one, body)
	var has := body.items.filter(func(item: Item) -> bool: return item != null)
	print("      on him: %s" % [has.map(func(item: Item) -> String: return "%s %d %d" % [item.id, item.rounds, item.count])])
	check("he leaves the shotgun with five shells, and some more", has[0].id == "shotgun" and has[0].rounds == 5 and has[1].id == "shells_12" and has[1].count in [2, 3, 4, 5])
	one.data.gun = "p12"
	alife._fill_pockets(one, body)
	check("a pistol as before", body.items[0].id == "p12" and body.items[1].id == "bullets_45" and body.items[1].count == 5)
	body.free()
