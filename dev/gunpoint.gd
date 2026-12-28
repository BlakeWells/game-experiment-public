extends "res://dev/threats.gd"
## Development only: what people do about a gun in my hands, and about one that points at them. See Gunpoint.
## After `--`: a part to run only that, or a folder for pictures.

const GUN_PARTS := ["dealt", "notices", "blind", "once", "robber", "aimed", "ways", "goes", "home", "behind", "over", "convert", "neighbour", "fight", "search", "cold"]


func _ready() -> void:
	SaveGame.file = "user://gunpoint_test.save"
	Careers.next = {chosen = "office", woman = false, look = {}, seed = 4711}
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
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	for part: String in GUN_PARTS:
		if what == "" or what == part:
			await _fresh()
			_drop_weapons()
			alife.gunpoint._of.clear()
			alife.gunpoint._quiet = 0.0
			await call("_gun_" + part)
			_lower()
			_end_talk()
	if what and not what in GUN_PARTS:
		await _fresh()
		await _gun_shots(what)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _in_hand(yes := true) -> void:
	var item := Item.new("p12")
	item.rounds = 7
	game.inventory.pockets[0] = item if yes else null
	game.throwing.ready_up(item if yes else null)


## As if the right button were down.
func _point(angle := 0.0) -> void:
	game.survivor.facing = 1.0
	game.pistol.does = Pistol.Does.AIMS
	game.pistol.aims_to = 1.0
	game.pistol.angle = angle


func _lower() -> void:
	game.pistol.does = Pistol.Does.NOTHING


func _way(one: Person) -> String:
	return Gunpoint.Way.keys()[alife.gunpoint.way_of(one)]


## Somebody who sees me and has said nothing yet.
func _before_me(x := 700.0, more := {}, home := "", how := "settles") -> Civilian:
	var one := one_who(how, HALL, x, more, home)
	looks_at_me(one)
	return one


func _gun_dealt() -> void:
	var before := Flats.seed_now
	var ways := {}
	var many := 0
	for i in 8:
		Flats.seed_now = 1000 + i
		for about: Dictionary in Civilians.roll():
			var one := alife.add(about) as Civilian
			if one == null:
				continue
			for x: float in [680.0, 860.0]:
				one.place = Building.place(HALL)
				one.x = x
				one.facing = -1.0
				var way: String = Gunpoint.Way.keys()[alife.gunpoint.choose(one)]
				ways[way] = ways.get(way, 0) + 1
				many += 1
			one.place = ""
		_clear_all()
	Flats.seed_now = before
	for way: String in ways:
		ways[way] = roundi(ways[way] * 100.0 / many)
	print("      of the residents that games deal, near and further away, in percent: ", ways)
	check("they do not all do the same", ways.size() >= 6 and ways.values().max() < 50)
	check("and few draw", ways.get("DRAWS", 0) <= 12)


func _gun_notices() -> void:
	var one := _before_me()
	live(1.5)
	check("without a gun nobody minds", not alife.gunpoint.holds(one) and not alife.gunpoint.knows_gun(one))
	_in_hand()
	live(1.2)
	check("with one in my hands they stop and say so: %s" % one.says, alife.gunpoint.holds(one) and one.says in CivilianTalk.GUN_SEEN)
	check("they think no less of me for that (%d)" % opinion(one), opinion(one) == 0.0)
	live(3.0)
	check("and then they go on", not alife.gunpoint.holds(one))
	var timid := _before_me(740.0, {brave = 0.1})
	live(1.5)
	check("a timid one is scared: %s" % timid.says, timid.says in CivilianTalk.GUN_SCARED)
	var from := timid.x
	live(1.5)
	check("and steps back (%d)" % (timid.x - from), timid.x > from + 10.0)
	alife.gunpoint._quiet = 0.0
	var friend := one_who("settles", HALL, 720.0, {}, "")
	friend.mind.opinions.remember("fed", "player")
	looks_at_me(friend)
	live(1.5, func() -> bool: return friend.says in CivilianTalk.GUN_FRIEND)
	check("a friend is glad: %s" % friend.says, friend.says in CivilianTalk.GUN_FRIEND)


func _gun_blind() -> void:
	var one := one_who("settles", HALL, 700.0, {}, "")
	_in_hand()
	_point()
	one.facing = 1.0
	alife.are_still = true
	one.mind.senses.close_eyes()
	alife.gunpoint.run(0.1)
	for i in 20:
		alife.gunpoint.run(0.1)
	alife.are_still = false
	check("whoever does not see me knows nothing of it", not alife.gunpoint.holds(one) and opinion(one) == 0.0)


func _gun_once() -> void:
	var one := _before_me()
	_in_hand()
	live(4.0)
	one.says = ""
	_in_hand(false)
	live(4.0)
	_in_hand()
	live(4.0)
	check("nobody says it again and again", one.says == "")
	game.clock.advance(1.0)
	_in_hand(false)
	live(4.0)
	one.enter(Building.place(HALL), 700.0)
	one.start(Soldier.Does.STANDS)
	one.says = ""
	looks_at_me(one)
	_in_hand()
	live(2.0, func() -> bool: return one.says != "")
	check("later they do (%s)" % one.says, one.says != "")


func _gun_robber() -> void:
	var one := _before_me(690.0, {temper = 0.9, brave = 0.9}, "", "robs")
	one.living().job = {deed = "rob", place = one.place, x = one.x, who = "player", worth = 1.0, asked = true, since = 0.0}
	one.living().band.want(Band.Wants.DO, [one.place, one.x])
	_in_hand()
	live(1.4)
	check("a robber without a gun gives up at the sight of mine: %s" % one.says, not one.is_robbing_me() and one.says in CivilianTalk.GUN_ROBBER)
	one.living().done_at.clear()
	var again: Dictionary = Deeds.of("rob").plan(one.living(), one)
	check("and does not try again", again.get("who", "") != "player")


func _gun_aimed() -> void:
	var one := _before_me()
	_in_hand()
	_point()
	live(0.8)
	check("aiming alone puts the hands up (%s): %s" % [_way(one), one.says], alife.gunpoint.has_hands_up(one) and one.says in CivilianTalk.AIMED.HANDS_UP)
	one.show_himself(0.1)
	check("one can see that", one._hands != null and one._hands.visible)
	check("it is held against me, once (%d)" % opinion(one), opinion(one) < -20.0 and opinion(one) > -30.0)
	check("the console says why: %s" % Behavior.of(game, one).doing, Behavior.of(game, one).doing == "Standing with their hands up")
	_point(-0.6)
	alife.gunpoint._of.clear()
	var other := _before_me(760.0)
	live(1.0)
	check("a gun that points over their heads is only a gun in the hands", _way(other) == "NONE")


func _gun_ways() -> void:
	for about: Array in [["begs", 680.0, {brave = 0.1}, "BEGS"], ["runs", 860.0, {brave = 0.1}, "RUNS"], ["backs off", 860.0, {}, "BACKS"], ["yells", 700.0, {temper = 0.7, brave = 0.8}, "YELLS"], ["runs for help", 700.0, {brave = 0.8}, "CALLS"],
			["stands", 700.0, {gun = "p12", brave = 0.3}, "STANDS"], ["draws", 700.0, {gun = "p12", temper = 0.8, brave = 0.8}, "DRAWS"], ["with a knife is no fool", 700.0, {pack = ["kitchen_knife"], brave = 0.45}, "HANDS_UP"], ["with a knife is brave", 700.0, {pack = ["kitchen_knife"], brave = 0.8}, "DRAWS"],
			["with a knife robs", 700.0, {pack = ["kitchen_knife"], brave = 0.2}, "DRAWS", "robs"]]:
		_clear_all()
		_lower()
		_in_hand(false)
		alife.gunpoint._of.clear()
		var one := _before_me(about[1], about[2], "", about[4] if about.size() > 4 else "settles")
		_in_hand()
		_point()
		var from := one.x
		live(0.7)
		check("one %s: %s" % [about[0], one.says], one.says in CivilianTalk.AIMED[about[3]] + (CivilianTalk.DRAWS_KNIFE + CivilianTalk.DRAWS_ROBBER if about[3] == "DRAWS" else []))
		if about[3] == "BACKS":
			live(1.5)
			check("  with the face to me (%d further)" % (one.x - from), one.x > from + 30.0 and one.facing < 0.0)
		elif about[3] in ["RUNS", "CALLS"]:
			live(1.5)
			check("  as fast as they can (%d further)" % absf(one.x - from), one._kind == "run")
			live(60.0, func() -> bool: return one.place != Building.place(HALL))
			check("  and is gone", one.place != Building.place(HALL))
		elif about[3] == "DRAWS":
			live(2.0)
			check("  and comes at me (%s)" % Band.Wants.keys()[one.living().band.wants], alife.is_hostile(one, game.survivor) and one.living().band.wants == Band.Wants.FIGHT)
		elif about[3] == "STANDS":
			from = one.x
			live(5.0)
			check("  and stays where they are, no enemy (%d, %d)" % [one.x - from, opinion(one)], absf(one.x - from) < 5.0 and not alife.is_hostile(one, game.survivor))


func _gun_goes() -> void:
	var one := _before_me()
	_in_hand()
	_point()
	live(4.5)
	check("they stay with their hands up as long as the gun is on them", alife.gunpoint.has_hands_up(one))
	_in_hand(false)
	_lower()
	live(3.2)
	check("after a moment they say that they go: %s" % one.says, one.says in CivilianTalk.GOES_IN_FEAR and one.living().job.get("deed", "") == "leave")
	var took := live(90.0, func() -> bool: return one.place != Building.place(HALL))
	check("and do (%d s)" % took, one.place != Building.place(HALL))
	check("not for ever", one.mind.keep_out.all[0].until - game.traces.now() <= Gunpoint.KEEPS_AWAY)


func _gun_home() -> void:
	var one := one_who("settles", HOME, 700.0)
	game.resume(Building.place(HOME), 600.0)
	await wait(0.8)
	game.survivor.world_x = 600.0
	game.survivor.position.x = 600.0
	one.mind.opinions.all.clear()
	looks_at_me(one)
	_in_hand()
	_point()
	one.x = 690.0
	one.living().band.want(Band.Wants.REST)
	live(5.0)
	check("in their own home they stay and beg (%s): %s" % [_way(one), one.says], one.place == Building.place(HOME) and one.says in CivilianTalk.AIMED_AT_HOME)
	check("and keep it", one.living().band.home == HOME)


func _gun_behind() -> void:
	var near := _before_me(680.0)
	var far := _before_me(780.0, {}, "apt_2408")
	_in_hand()
	_point()
	live(0.9)
	check("only the one in front is meant (%s, %s)" % [_way(near), _way(far)], _way(near) != "NONE" and _way(far) == "NONE")
	far.mind.senses._of(near.id_of()).has_it = true
	check("whoever sees it thinks less of me (%d)" % opinion(far), opinion(far) <= 0.0)
	game.survivor.facing = -1.0
	live(3.5)
	check("turned away it is over", _way(near) == "NONE")


func _gun_over() -> void:
	var one := _before_me()
	_in_hand()
	_point()
	live(1.0)
	_lower()
	live(4.0)
	check("they do not trust it at once", alife.gunpoint.has_hands_up(one))
	_in_hand(false)
	live(3.0)
	check("then the hands come down: %s" % one.says, not alife.gunpoint.has_hands_up(one) and one.says in CivilianTalk.AIMED_NO_MORE)
	live(2.0)
	check("and they get on with it", not alife.gunpoint.holds(one))


func _gun_convert() -> void:
	var it: Convert = game.converts.make(24)
	check("there is a convert to try it on", it != null)
	if it == null:
		return
	it.enter(Building.place(HALL), 690.0)
	it.start(Convert.Does.BEGS)
	it.asks_from = 0.0
	it.mind.senses._of("player").has_it = true
	_in_hand()
	_point()
	var words := []
	for i in 40:
		it.mind.senses._of("player").has_it = true
		it._for = 0.0
		alife.gunpoint.run(0.1)
		if alife.gunpoint.works(it, 0.1) and i == 12:
			check("it does something a person would do (%s)" % _way(it), _way(it) != "NONE")
			words = CivilianTalk.AIMED[_way(it)]
			check("in the same words: %s" % game.speech.last, game.speech.last in words)
	_in_hand(false)
	_lower()
	for i in 40:
		it.mind.senses._of("player").has_it = true
		it._for = 0.0
		alife.gunpoint.run(0.1)
	check("then it goes, too: %s" % game.speech.last, game.speech.last in CivilianTalk.GOES_IN_FEAR and it.does == Convert.Does.ROAMS and not it.is_open())
	it.place = ""


## The Mimic as a neighbour must not be the only one whom a gun leaves cold.
func _gun_neighbour() -> void:
	mimic.place = Building.place(HALL)
	mimic.x = 760.0
	mimic.state = Mimic.State.ROAM
	mimic.ruse = "stroll"
	mimic.turned = 0.0
	mimic.neighbour.follow()
	check("a neighbour stands there", mimic.neighbour.is_shown())
	mimic._greeted = 0
	_in_hand()
	_point()
	for i in 10:
		alife.gunpoint.run(0.1)
	check("the false one turns to me, once", mimic._greeted == 1)
	mimic.ruse = ""
	mimic.turned = 1.0
	mimic.state = Mimic.State.AWAY


## Whoever is my enemy already has other worries.
func _gun_fight() -> void:
	var one := _before_me(720.0, {gun = "p12", brave = 0.9})
	one.mind.opinions.remember("shot", "player")
	one.mind.opinions.remember("shot", "player")
	_in_hand()
	_point()
	live(1.5)
	check("an enemy fights or runs (%s)" % Band.Wants.keys()[one.living().band.wants], one.living().band.wants in [Band.Wants.FIGHT, Band.Wants.FLEE] and _way(one) == "NONE")


## Hands up, gun down, and I go through their pockets.
func _gun_search() -> void:
	var one := _before_me(660.0, {pack = ["beans", "water", "bandage"]})
	check("nobody can be searched just like that", not one.can_be_searched() and one.second_prompt() == "Threaten")
	_in_hand()
	_point()
	live(1.0)
	_lower()
	live(0.2)
	check("with their hands up they can (%s, %s: %s)" % [one.second_prompt(), _way(one), one.says], one.second_prompt() == "Search them" and one.prompt() == "Talk")
	game.frisk.begin(one)
	check("what they carry lies there", game.bag_screen.visible and game.frisk.wares.items.filter(func(it: Item) -> bool: return it != null).size() == 3)
	live(6.0)
	check("they hold still for it", alife.gunpoint.has_hands_up(one) and game.frisk.with == one)
	var food: Item = game.frisk.wares.items[0]
	game.frisk.wares.items[0] = null
	game.inventory.pockets[1] = food
	game.bag_screen.close()
	check("what I took is gone from them (%s)" % str(one.pack), one.pack == ["water", "bandage"] and one.kit.rations == 0)
	check("they hate me: %s, %d" % [one.says, opinion(one)], one.says in CivilianTalk.WAS_ROBBED and opinion(one) <= Opinions.HATES)
	var gone := live(60.0, func() -> bool: return one.place != Building.place(HALL))
	check("and get away from me (%d s)" % gone, one.place != Building.place(HALL))
	game.inventory.pockets[1] = null


## Something with a borrowed face gives nothing away before it is touched.
func _gun_cold() -> void:
	var it: Convert = game.converts.make(24)
	it.enter(Building.place(HALL), 660.0)
	it.start(Convert.Does.BEGS)
	it.asks_from = 0.0
	it.mind.senses._of("player").has_it = true
	_in_hand()
	alife.gunpoint._of[it.id_of()] = {saw = 1.0, aimed = 1.0, since = 0.0, way = Gunpoint.Way.HANDS_UP, looks = 0.0, back = 0.0, went = false, told = 1.0}
	check("it can be searched like anybody", it.second_prompt() == "Search them")
	game.frisk.begin(it)
	check("and opens its face for that", it.is_open() and not game.bag_screen.visible)


func _gun_shots(where: String) -> void:
	DirAccess.make_dir_recursive_absolute(where)
	var cast := [["hands_up", 690.0, {}], ["begs", 680.0, {brave = 0.1}], ["old", 690.0, {body = "old"}], ["woman", 690.0, {woman = true}], ["seen", 700.0, {}], ["convert", 690.0, {}]]
	game.building.live[24] = true
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	for about: Array in cast:
		RenderingServer.render_loop_enabled = true
		for it: Convert in game.converts.alive():
			it.place = ""
		await _fresh()
		RenderingServer.render_loop_enabled = false
		_in_hand(false)
		alife.gunpoint._of.clear()
		alife.gunpoint._quiet = 0.0
		var one: Person
		if about[0] == "convert":
			one = game.converts.make(24)
			one.enter(Building.place(HALL), about[1])
			one.start(Convert.Does.BEGS)
		else:
			one = _before_me(about[1], about[2])
		one.facing = -1.0
		_in_hand()
		for i in 70:
			if about[0] != "seen":
				_point()
			if about[0] != "seen":
				one.mind.senses._of("player").has_it = true
			alife._process(1.0 / 60.0)
			RenderingServer.render_loop_enabled = i > 64
			await get_tree().process_frame
			if about[0] != "seen":
				_point()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(where.path_join("gun_%s.png" % about[0]))
		print("      ", about[0], ": ", _way(one), " ", game.speech.last)
		RenderingServer.render_loop_enabled = false
