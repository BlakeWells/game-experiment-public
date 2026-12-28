extends "res://dev/shouts.gd"
## Development only: who a shot goes past and who it hits. See LineOfFire.
## After `--`: a part to run only that, or a folder for pictures.

const FIRE_PARTS := ["cop", "stranger", "past", "mouse", "dark", "false_one", "attacked", "convert", "turned", "crowd", "enemies", "team", "waits", "guns"]


func _ready() -> void:
	SaveGame.file = "user://friendly_fire_test.save"
	Briefing.happens = false
	Careers.next = {chosen = "police", woman = false, look = {}, seed = 4711}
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
	for one: Node in [squad, game.flight, game.factions, mimic, alife, game.converts]:
		one.set_process(false)
	game.set_process(false)
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in FIRE_PARTS:
		if what == "" or what == part:
			await _start_anew()
			_monster_away()
			squad.outlaw = ""
			for one: Folk in alife.alive():
				if one.place == Building.place(HALL):
					one.place = ""
			_in_hand()
			_point()
			game.aim = Vector2(1400.0, 100.0)
			await call("_fire_" + part)
	if what and not what in FIRE_PARTS:
		await _fire_shots(what)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _monster_away() -> void:
	mimic.ruse = ""
	mimic.turned = 1.0
	mimic.state = Mimic.State.AWAY


func _it_at(x: float) -> void:
	mimic.settle()
	mimic.place = Building.place(HALL)
	mimic.x = x
	mimic.turned = 1.0
	mimic.ruse = ""
	mimic.state = Mimic.State.ROAM
	mimic.wounds = 0.0


func _fly() -> void:
	for i in 40:
		game.bullets.update(0.02)


## Ten bullets of mine from where the barrel points.
func _i_fire(many := 10) -> void:
	for i in many:
		game.pistol.gun().rounds = 7
		game.pistol._since_shot = 9.0
		game.pistol._for = 9.0
		game.pistol._cycle = INF
		game.pistol.shoot()
		_fly()


func _health(one: Soldier) -> float:
	return one.needs.levels.health


func _marked() -> Object:
	return game.bullets.line.would_hit()


func _fire_cop() -> void:
	for x: float in [660.0, 900.0]:
		var cop := _cop()
		cop.enter(Building.place(HALL), x)
		var before := _health(cop)
		_i_fire()
		check("ten bullets of mine go past the other cop at %d" % x, _health(cop) == before and cop.is_fit())
		check("and nothing says he would be hit", _marked() != cop)
		game.bullets.fire_at(cop, cop.place, cop.muzzle(), game.survivor, "mp5", 0)
		check("his go past me as well", game.bullets.line.is_on_side(cop, game.survivor))
		alife.was_hurt(cop, game.survivor)
		check("once I am his enemy they do not", not game.bullets.line.is_on_side(cop, game.survivor) and not game.bullets.line.is_on_side(game.survivor, cop))
		cop.place = ""
	Careers.chosen = "office"
	var other := _cop()
	check("whoever is no cop can still shoot at one", not game.bullets.line.is_on_side(game.survivor, other))
	Careers.chosen = "police"
	other.place = ""


func _fire_stranger() -> void:
	var one := _before_me(740.0)
	check("a stranger is marked", _marked() == one)
	var before := _health(one)
	_i_fire(3)
	check("and can be shot on purpose", _health(one) < before or not one.is_fit())
	one.place = ""


func _fire_past() -> void:
	var one := _before_me(720.0)
	var cop := _cop()
	var man := soldier(800.0)
	_it_at(900.0)
	var before := [_health(one), _health(cop), _health(man)]
	check("behind three people the Mimic is what I aim at", _marked() == mimic)
	check("nobody in front of it takes that for themselves", alife.gunpoint._aimed_at() == null)
	_i_fire()
	print("      wounds: %.1f" % mimic.wounds)
	check("ten bullets go into it", mimic.wounds > 7.0)
	check("and none into the people", [_health(one), _health(cop), _health(man)] == before)
	mimic.wounds = 0.0
	mimic.x = 900.0
	mimic.state = Mimic.State.ROAM
	game.pistol.kind = Guns.ALL.shotgun if Guns.ALL.has("shotgun") else game.pistol.kind
	var from: Vector2 = game.pistol.muzzle()
	game.bullets.fire(game.survivor, one.place, from, from + Vector2(300, 0), "shotgun", 8, 1.0, true, game.bullets.line.aimed_at())
	_fly()
	check("no pellet of a shotgun either", [_health(one), _health(cop), _health(man)] == before)
	_it_at(560.0)
	game.survivor.world_x = 640.0
	check("with it behind my back the stranger is in the way again", _marked() == one)
	for who: Person in [one, cop]:
		who.place = ""
	away(man)


func _fire_mouse() -> void:
	var one := _before_me(720.0)
	_it_at(900.0)
	mimic.state = Mimic.State.CRAWL
	_point(-0.3)
	check("too high for it while it crawls", _marked() != mimic)
	game.aim = Vector2(905.0, game.bullets.body_of(mimic).get_center().y)
	check("but not with the mouse on it", _marked() == mimic)
	one.place = ""


func _fire_dark() -> void:
	var one := _before_me(720.0)
	_it_at(1300.0)
	for node in game.level.get_children():
		if node is PixelLight:
			node.switched_on = false
	game.flashlight.on = false
	if game.findings._makes_out(mimic.x):
		print("      it can still be seen there")
	else:
		check("one that I cannot see gives nothing away", game.bullets.line.aimed_at() == null and _marked() != mimic)
	one.place = ""


func _fire_false_one() -> void:
	var one := _before_me(720.0)
	_it_at(900.0)
	mimic.ruse = "stroll"
	mimic.turned = 0.0
	mimic.neighbour.follow()
	check("as a neighbour it is a person: whoever stands in front is hit", _marked() == one)
	one.place = ""
	check("and alone it is marked like anybody", _marked() == mimic)


func _fire_attacked() -> void:
	var one := _before_me(720.0)
	_it_at(900.0)
	_look_at(one)
	check("the mouse on a stranger changes nothing, it is for the Mimic", _marked() == mimic)
	alife.was_hurt(one, game.survivor)
	if alife.is_hostile(one, game.survivor):
		check("on somebody who is after me it is for them", _marked() == one)
	one.place = ""


func _fire_convert() -> void:
	var one := _before_me(720.0)
	var it := _fake(900.0)
	it.memory.erase("known")
	check("a convert with a shut face behind somebody gives nothing away", _marked() == one)
	one.place = ""
	check("alone it is marked like anybody", _marked() == it)
	one.enter(Building.place(HALL), 720.0)
	it.start(Convert.Does.HUNTS)
	check("with an open face it is what I aim at", _marked() == it)
	var before := _health(one)
	_i_fire(3)
	check("and what I hit", _health(one) == before)
	one.place = ""
	it.place = ""


func _fire_turned() -> void:
	var it: TurnedSoldier = game.converts.make_soldier("james", Building.place(HALL), 760.0)
	it.start(Convert.Does.WAITS)
	it.memory.erase("known")
	it.unmasked = false
	var line := game.bullets.line
	var man := soldier(1200.0)
	var cop := _cop()
	for who: Object in [game.survivor, cop]:
		check("a dead soldier who walks is spared like a soldier until his face opens", line.is_on_side(who, it) == line.is_on_side(who, man))
	cop.mind.remember_face(it.id_of())
	check("not by whoever saw his face", not line.is_on_side(cop, it) and line.is_on_side(cop, man))
	it.memory.known = true
	check("and not by me once I know", not line.is_on_side(game.survivor, it))
	it.place = ""
	cop.place = ""
	away(man)


func _fire_crowd() -> void:
	var line := game.bullets.line
	var cop := _cop()
	var cop2 := _cop()
	var man := soldier(900.0)
	var man2 := squad.men[1]
	man2.enter(Building.place(HALL), 1000.0)
	var one := _before_me(700.0)
	for pair: Array in [[cop, cop2], [man, man2], [cop, man], [man, cop], [cop, one], [man, one], [one, cop], [one, man], [man, game.survivor]]:
		check("%s and %s stand together" % [Alife.id_of(pair[0]), Alife.id_of(pair[1])], line.is_on_side(pair[0], pair[1]))
	cop.enter(Building.place(HALL), 600.0)
	var shooter := cop
	var before := [_health(cop2), _health(man), _health(man2), _health(one)]
	cop2.enter(Building.place(HALL), 1100.0)
	_it_at(1200.0)
	for i in 20:
		mimic.state = Mimic.State.ROAM
		mimic.x = 1200.0
		game.bullets.fire_at(shooter, shooter.place, shooter.muzzle(), mimic, "mp5", 3)
		_fly()
	check("sixty bullets of a cop at the Mimic past four people hit none of them", [_health(cop2), _health(man), _health(man2), _health(one)] == before)
	print("      wounds: %.1f" % mimic.wounds)
	check("and some hit it", mimic.wounds > 5.0)
	for who: Person in [cop, cop2, one]:
		who.place = ""
	away(man)
	away(man2)


func _fire_enemies() -> void:
	var line := game.bullets.line
	var cop := _cop()
	var one := _before_me(760.0)
	var man := soldier(900.0)
	alife.was_hurt(cop, one)
	check("whoever attacked a cop is not spared", not line.is_on_side(cop, one))
	var before := _health(one)
	cop.enter(Building.place(HALL), 600.0)
	for i in 6:
		game.bullets.fire_at(cop, cop.place, cop.muzzle(), one, "mp5", 3)
		_fly()
	check("and gets hit", _health(one) < before or not one.is_fit())
	var other := _before_me(1000.0)
	before = _health(other)
	for i in 6:
		game.bullets.fire_at(cop, cop.place, cop.muzzle(), other, "mp5", 3)
		_fly()
	check("whoever is meant is always hit, friend or not", _health(other) < before or not other.is_fit())
	squad.outlaw = "pilot"
	check("the team does not spare me as an outlaw, nor I the team", not line.is_on_side(man, game.survivor) and not line.is_on_side(game.survivor, man))
	squad.outlaw = ""
	for who: Person in [cop, one, other]:
		who.place = ""
	away(man)


func _fire_team() -> void:
	var line := game.bullets.line
	var man := soldier(900.0)
	check("a cop and the soldiers", line.is_on_side(game.survivor, man))
	var chosen := Careers.chosen
	Careers.chosen = "soldier"
	check("a soldier on leave and the soldiers", line.is_on_side(game.survivor, man))
	Careers.chosen = "office"
	check("an office worker can shoot at them", not line.is_on_side(game.survivor, man))
	var one := _before_me(740.0)
	check("a stranger is no friend", not line.is_on_side(game.survivor, one))
	alife.partners.add(one)
	check("whoever goes with me is", line.is_on_side(game.survivor, one))
	Careers.chosen = chosen
	one.place = ""
	away(man)


## With me and with others in front of them.
func _fire_waits() -> void:
	var man := soldier(500.0)
	game.survivor.world_x = 640.0
	_it_at(800.0)
	man.facing = 1.0
	squad.senses.of(man)._of(SoldierSenses.IT).has_it = true
	var shots := game.bullets.fired
	for i in 80:
		squad._fire_at_it(man)
		man.live(0.05)
	print("      a soldier behind me: %d bullets, he sees it: %s" % [game.bullets.fired - shots, squad._sees_it(man)])
	check("a soldier fires past me", game.bullets.fired > shots)
	away(man)
	var cop := _cop()
	cop.enter(Building.place(HALL), 480.0)
	cop.facing = 1.0
	var cop2 := _cop()
	cop2.enter(Building.place(HALL), 700.0)
	alife.band_of(cop2).members.erase(cop2)
	alife.band_of(cop).members.append(cop2)
	alife.band_of(cop).want(Band.Wants.FIGHT)
	alife.band_of(cop)._foe = Mind.IT
	shots = game.bullets.fired
	for i in 80:
		cop.mind.senses._of(Mind.IT).has_it = true
		alife.band_of(cop)._fight(cop, 0.05)
		cop.live(0.05)
	print("      a cop behind a cop: %d bullets" % (game.bullets.fired - shots))
	check("a cop fires past another cop", game.bullets.fired > shots)
	cop.place = ""
	cop2.place = ""


func _fire_guns() -> void:
	var cop := _cop()
	_it_at(1000.0)
	var gap := game.bullets.line.aimed_at()
	check("I am not told off for aiming past him", gap == mimic and alife.gunpoint._aimed_at() == null)
	_monster_away()
	check("but for aiming at him", alife.gunpoint._aimed_at() == cop)
	cop.place = ""


func _fire_shots(where: String) -> void:
	DirAccess.make_dir_recursive_absolute(where)
	await _start_anew()
	_monster_away()
	game.set_process(true)
	_in_hand()
	for step: String in ["1_stranger", "2_colleague", "3_past_at_mimic"]:
		var one: Folk = _before_me(730.0, {brave = 0.9}, HOME) if step == "1_stranger" else _cop()
		one.enter(Building.place(HALL), 730.0)
		if step == "3_past_at_mimic":
			_it_at(860.0)
		_hold(true, mimic if step == "3_past_at_mimic" else one)
		await wait(0.9)
		if step == "3_past_at_mimic":
			mimic.set_process(true) # or it is not drawn
			alife.set_process(true)
			await wait(0.1)
			mimic.set_process(false)
			alife.set_process(false)
		print("      ", step, ": ", _marked())
		check(step, _marked() == {"1_stranger": one, "2_colleague": null, "3_past_at_mimic": mimic}[step])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(where.path_join(step + ".png"))
		_hold(false)
		await wait(0.4)
		one.place = ""
		one.visible = false
