extends "res://dev/social.gd"
## Development only: telling people to get off a floor or out of a place, and whether they go and stay away. See Threat,
## KeepOut and DeedsOfLeaving. After `--`: a part to run only that, or a folder for pictures.

const THREATS := ["chances", "dealt", "words", "leaves", "packs", "area", "armed", "again", "stays_away", "robber", "trees", "walks_by", "convert", "hears", "home", "hours", "keeps"]


func _ready() -> void:
	SaveGame.file = "user://threats_test.save"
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
	for part: String in THREATS:
		if what == "" or what == part:
			await _fresh()
			_drop_weapons()
			await call("_" + part)
			_end_talk()
	if what and not what in THREATS:
		await _fresh()
		await _shots(what)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _drop_weapons() -> void:
	game.throwing.ready_up(null)
	for place: Array in [game.inventory.hands, game.inventory.pockets, game.inventory.in_bag()]:
		for i in place.size():
			if place[i] and (Threat.GUNS.has(place[i].id) or Threat.BLADES.has(place[i].id)):
				place[i] = null


func _have(id: String) -> void:
	game.inventory.pockets[0] = Item.new(id)


func _end_talk() -> void:
	var talk := Conversation.current(game)
	if talk:
		talk.close()


func floor_of(one: Folk) -> int:
	return game.building.floor_of(one.place)


## Says it until they do it, as somebody who has made up their mind would only do once.
func demand(one: Civilian, whole_floor := true) -> String:
	var got := "stays"
	for i in 200:
		one.memory.erase("said_no")
		got = one._is_told(whole_floor)
		if not got.begins_with("stays"):
			break
	return got


## How likely they do as they are told.
func share(one: Civilian, shown: Threat.Weapon) -> float:
	return Threat.chance(one, shown)


func _chances() -> void:
	var stranger := one_who("settles", HALL, 700.0, {}, "")
	var resident := one_who("settles", HALL, 760.0)
	var with_knife := one_who("settles", HALL, 820.0, {pack = ["kitchen_knife"]}, "")
	var with_gun := one_who("settles", HALL, 880.0, {gun = "p12"}, "")
	for one: Civilian in [stranger, resident, with_knife, with_gun]:
		print("      %s: words %d%%, knife %d%%, gun %d%%" % [["stranger", "lives here", "has a knife", "has a gun"][[stranger, resident, with_knife, with_gun].find(one)], share(one, Threat.Weapon.NONE) * 100.0, share(one, Threat.Weapon.BLADE) * 100.0, share(one, Threat.Weapon.GUN) * 100.0])
	check("words alone work on about half of all strangers, and hardly on anybody at home", absf(share(stranger, Threat.Weapon.NONE) - 0.55) < 0.12 and share(resident, Threat.Weapon.NONE) < 0.12)
	check("a weapon makes nearly everybody go, also from home", share(stranger, Threat.Weapon.BLADE) > 0.95 and share(resident, Threat.Weapon.GUN) >= 0.9)
	check("unless they have one too", share(with_knife, Threat.Weapon.BLADE) < 0.4 and share(with_gun, Threat.Weapon.GUN) <= 0.2)


## The residents that games really deal, each asked at home and on another floor.
func _dealt() -> void:
	var before := Flats.seed_now
	var sums := {}
	var many := 0
	for i in 8:
		Flats.seed_now = 1000 + i
		for about: Dictionary in Civilians.roll():
			var one := alife.add(about) as Civilian
			if one == null:
				continue
			many += 1
			one.place = Building.place(about.home)
			for shown: Threat.Weapon in [Threat.Weapon.NONE, Threat.Weapon.BLADE, Threat.Weapon.GUN]:
				one.living().band.home = about.home
				sums["home %d" % shown] = sums.get("home %d" % shown, 0.0) + Threat.chance(one, shown)
				one.living().band.home = ""
				sums["away %d" % shown] = sums.get("away %d" % shown, 0.0) + Threat.chance(one, shown)
			one.place = ""
		_clear_all()
	Flats.seed_now = before
	for key: String in sums:
		sums[key] = roundi(sums[key] / many * 100.0)
	print("      of %d residents in 8 games, in percent: %s" % [many, sums])
	check("with a weapon almost all of them go, with words few leave the floor they live on", sums["home 1"] > 75 and sums["away 2"] > 85 and sums["home 0"] < 15)


func _words() -> void:
	var one := one_who("settles", HALL, 640.0, {}, "")
	one.show_himself(0.1)
	check("R threatens", one.prompt() == "Talk" and one.second_prompt() == "Threaten")
	one.second_use(game)
	var talk := Conversation.current(game)
	check("they stop and ask what this is", talk != null and one.is_talking() and one.is_threatened_now() and not one.is_held_up())
	check("without a weapon there is none to show: %s" % [talk._answers], talk._answers.size() == 3 and "this hall" in talk._answers[1])
	check("and nobody minds before it is said", opinion(one) == 0.0)
	one._is_told(true)
	one._is_told(true)
	check("words leave a mark, but a small one (%d)" % opinion(one), opinion(one) < 0.0 and opinion(one) > -20.0)
	_end_talk()
	_have("kitchen_knife")
	one.second_use(game)
	talk = Conversation.current(game)
	check("with a knife in the pocket I can show it", talk._answers[0] == "Show the knife.")
	talk.pick(0)
	check("then the hands go up", one.is_held_up() and talk._answers.size() == 3)
	one.live(0.1)
	one.show_himself(0.1)
	check("one can see that", one._hands != null and one._hands.visible)


func _leaves() -> void:
	_have("kitchen_knife")
	var one := one_who("settles", HALL, 640.0, {}, "")
	var from := floor_of(one)
	one.threaten(game)
	one.is_shown_weapon()
	check("a stranger just goes", demand(one) == "goes")
	check("the job is to leave", one.living().job.get("deed", "") == "leave")
	live(2.0)
	check("not before I have finished talking", floor_of(one) == from and one.is_talking())
	_end_talk()
	var took := live(240.0, func() -> bool: return floor_of(one) != from)
	check("then they walk off the floor (%d s, now in %s)" % [took, Building.short(one.place)], floor_of(one) != from)


func _packs() -> void:
	_have("kitchen_knife")
	for may: bool in [true, false]:
		_clear_all()
		var one := one_who("settles", HALL, 640.0, {pack = ["beans"]})
		var life := one.living()
		life._ate = true
		var drawer: Stash = (Deeds.of("store") as DeedsOfHome.Store)._drawer(life)
		drawer.items.fill(null)
		drawer.items[0] = Item.new("noodles")
		drawer.items[1] = Item.new("water")
		life.stores[life.home_path()] = str(drawer.name)
		var home := life.home_path()
		one.threaten(game)
		one.is_shown_weapon()
		var got := ""
		for i in 60: # not everybody asks
			one.mind.keep_out.all.clear()
			life.band.home = HOME
			life.stores[home] = str(drawer.name)
			got = demand(one)
			if got == "asks_to_pack":
				break
		check("whoever lives there may ask to pack first (%s)" % got, got == "asks_to_pack")
		if may:
			one.may_pack()
		else:
			one.may_not_pack()
		_end_talk()
		if may:
			live(240.0, func() -> bool: return life.band.home == "")
			check("they take what they have out of the drawer", one.place == home and "noodles" in one.pack and drawer.items[0] == null)
		else:
			check("they lose what they had there, and it stays in the drawer", life.band.home == "" and drawer.items[0] != null)
		var took := live(300.0, func() -> bool: return floor_of(one) != 24)
		check("and leave the floor (%d s), without being an enemy (%d)" % [took, opinion(one)], floor_of(one) != 24 and not alife.is_hostile(one, game.survivor))
		check("their note does not tell me where they went", life.old_home == "")


func _area() -> void:
	var one := one_who("settles", HALL, 640.0, {}, "")
	one.threaten(game)
	check("out of this hall only", demand(one, false) == "goes" and one.mind.keep_out.bars(Building.place(HALL)) and not one.mind.keep_out.bars(Building.place("hall_24_east")))
	_end_talk()
	live(120.0, func() -> bool: return one.place != Building.place(HALL))
	check("they go somewhere else on the floor or off it (%s)" % Building.short(one.place), one.place != Building.place(HALL))
	var in_flat := one_who("settles", HOME, 700.0)
	in_flat.mind.keep_out.stay_out_of(Building.place(HOME), "player", 20.0)
	in_flat.living().is_sent_away()
	check("out of a flat means it is not theirs any more", in_flat.living().band.home == "" and not DeedsOfHome.Scout.is_free(in_flat.living(), in_flat, HOME))
	live(120.0, func() -> bool: return in_flat.place != Building.place(HOME))
	check("and they walk out of it (%s)" % Building.short(in_flat.place), in_flat.place != Building.place(HOME))


func _armed() -> void:
	_have("kitchen_knife")
	var calm := one_who("settles", HALL, 640.0, {pack = ["shiv"], temper = 0.2, brave = 0.5}, "")
	calm.threaten(game)
	calm.is_shown_weapon()
	check("whoever has a blade keeps the hands down", not calm.is_held_up())
	check("a calm one only says no", calm._refuses() == "stays_armed" and not alife.is_hostile(calm, game.survivor))
	_end_talk()
	var wild := one_who("settles", HALL, 660.0, {pack = ["kitchen_knife"], temper = 0.8, brave = 0.8}, "")
	wild.threaten(game)
	wild.is_shown_weapon()
	check("a hot-headed one comes at me", wild._refuses() == "fights" and alife.is_hostile(wild, game.survivor))
	_end_talk()
	looks_at_me(wild)
	live(3.0, func() -> bool: return wild.living().band.wants == Band.Wants.FIGHT)
	check("with the knife out (%s)" % Band.Wants.keys()[wild.living().band.wants], wild.living().band.wants == Band.Wants.FIGHT)


func _again() -> void:
	var one := one_who("settles", HALL, 640.0)
	one.threaten(game)
	var no := 0
	for i in 40:
		no += int(one._is_told(true) == "stays")
	check("asking forty times does not help (%d times no)" % no, no == 40 or no == 0)
	one.memory.said_no = {at = game.traces.now(), shown = Threat.Weapon.NONE}
	one._shown = Threat.Weapon.GUN
	var got := one._is_told(true)
	check("a gun changes that (%s)" % got, got in ["goes", "asks_to_pack", "stays"] and (got != "stays" or not one.memory.said_no_twice))


func _stays_away() -> void:
	var one := one_who("wanders", "hall_23_north", 700.0, {pack = ["beans", "water"]}, "")
	one.mind.keep_out.stay_off_floor(24, "player", 30.0)
	var life := one.living()
	var been := false
	for i in 60:
		life.stop()
		life.choose()
		been = been or life.job and life.game.building.floor_of(life.job.place) == 24 or life.band.goal and life.game.building.floor_of(life.band.goal[0]) == 24
	check("nothing they choose lies on the floor that is barred", not been)
	check("they know the other floors are free", not one.mind.keep_out.bars(Building.place("hall_25_east")))
	one.needs.levels.food = 0.05
	one.pack.clear()
	one.counts()
	check("hunger does not change it at first", one.mind.keep_out.bars(Building.place(HALL)))
	game.clock.advance(13.0)
	check("but after half a day it does", not one.mind.keep_out.bars(Building.place(HALL)))
	one.needs.levels.food = 0.9
	one.needs.levels.water = 0.9
	check("and not for whoever has eaten", one.mind.keep_out.bars(Building.place(HALL)))
	game.clock.advance(20.0)
	check("in the end it is over", not one.mind.keep_out.bars(Building.place(HALL)))


func _robber() -> void:
	_have("kitchen_knife")
	var one := one_who("robs", HALL, 660.0, {}, "")
	looks_at_me(one)
	one.living().job = {deed = "rob", place = one.place, x = one.x, who = "player", worth = 1.0, asked = true, since = 0.0}
	check("somebody robbing me can be threatened back", one.is_robbing_me() and one.second_prompt() == "Threaten")
	one.threaten(game)
	one.is_shown_weapon()
	check("and gives up on it", demand(one) == "goes" and not one.is_robbing_me())


func _trees() -> void:
	_have("kitchen_knife")
	var one := one_who("settles", HALL, 640.0)
	var fake := Convert.new()
	for pair: Array in [[CivilianTalk.THREAT, one], [ConvertTalk.THREAT, fake]]:
		var tree: Dictionary = pair[0]
		var fine := true
		for id: String in tree.nodes:
			for answer: Dictionary in tree.nodes[id].get("answers", []):
				fine = fine and (answer.get("to", "") == "" or tree.nodes.has(answer.to)) and (not answer.has("do") or pair[1].has_method(answer.do)) and (not answer.has("if") or pair[1].has_method(answer.if))
		check("every answer leads somewhere", fine)
	fake.free()
	for id: String in ["goes", "asks_to_pack", "stays", "stays_armed", "no_way", "fights"]:
		check("there are words for " + id, CivilianTalk.THREAT.nodes.has(id))
	var words := one.words()
	for says: String in ["{sees}", "{no}", "{goes}"]:
		check("and they are filled in: " + says.format(words), not "{" in says.format(words))


## Somebody else sees it and thinks less of me.
func _walks_by() -> void:
	_have("kitchen_knife")
	var one := one_who("settles", HALL, 640.0, {}, "")
	var witness := one_who("settles", HALL, 760.0, {}, "apt_2408")
	looks_at_me(witness)
	witness.mind.senses._of(one.id_of()).has_it = true
	one.threaten(game)
	one.is_shown_weapon()
	check("the one before me minds it most (%d), whoever sees it too (%d)" % [opinion(one), opinion(witness)], opinion(one) < -20.0 and opinion(witness) < -5.0)
	check("nobody becomes an enemy for that alone", not alife.is_hostile(one, game.survivor) and not alife.is_hostile(witness, game.survivor))
	var before := opinion(one)
	_end_talk()
	one.live(0.1)
	one.threaten(game)
	check("a blade that is put away has to be shown again", not one.sees_weapon() and opinion(one) >= before - 0.1)


func _convert() -> void:
	_have("kitchen_knife")
	var it: Convert = game.converts.make(24)
	check("there is a convert to try it on", it != null)
	if it == null:
		return
	it.enter(Building.place(HALL), 640.0)
	it.does = Convert.Does.ROAMS
	check("it can be threatened like a person", it.second_prompt() == "Threaten")
	it.threaten(game)
	var talk := Conversation.current(game)
	check("the same demands as for people: %s" % [talk._answers if talk else []], talk != null and talk._answers.size() == 4)
	if talk:
		talk.pick(1)
		check("it does not go (%s)" % " ".join(talk._says), it.does == Convert.Does.STAYS or it.does == Convert.Does.OPENS_UP)


func _hears() -> void:
	var one := one_who("settles", HALL, 800.0, {}, "")
	one.show_himself(0.1)
	game.hail._rests = 0.0
	one.second_use(game)
	check("from further away they are told to stand still", game.hail.is_for(one) and game.speech.last in Hail.THREATS)
	for i in 40:
		game.hail.update(0.1)
	check("and do (%s)" % game.hail.step, game.hail.holds(one))
	one.mind.opinions.remember("insult", "player")
	one.mind.opinions.remember("robbed", "player", "me", "", "", -20.0)
	game.hail.drop()
	game.hail._rests = 0.0
	one.second_use(game)
	check("also those who do not talk to me any more", one.turns_away() != "" and game.hail.is_for(one))


## In my own flat: always there, for everybody, loud, and they go.
func _home() -> void:
	game.resume(game.APARTMENT, 1200.0)
	await wait(0.8)
	check("alone I have nobody to yell at", Threat.guests(game).is_empty() and not game.actions.rows_for_me().any(func(row: Array) -> bool: return row[0] == Threat.YELL))
	var went := 0
	var out := 0
	for i in 12:
		var one := one_who("settles", "office_apartment", 1150.0, {}, "")
		if i == 0:
			one.show_himself(0.1)
			check("R yells, and there is a line for it on myself", one.second_prompt() == Threat.YELL and game.actions.rows_for_me().any(func(row: Array) -> bool: return row[0] == Threat.YELL))
			game.actions.choices.clear()
			game.actions._add_uses(one)
			check("a threat is still possible: %s" % [game.actions.choices.map(func(row: Array) -> String: return row[0])], game.actions.choices.any(func(row: Array) -> bool: return row[0] == "Threaten"))
			one.mind.opinions.remember("robbed", "player")
			check("also at somebody who is my enemy", one.prompt() == "" and one.second_prompt() == Threat.YELL)
			one.mind.opinions.all.clear()
		Threat._yelled = -Threat.YELLS_EVERY
		one.second_use(game)
		if one.mind.keep_out.bars(game.APARTMENT):
			went += 1
			live(90.0, func() -> bool: return one.place != game.APARTMENT)
			out += int(one.place != game.APARTMENT)
		_clear_all()
	check("nearly all of them go (%d of 12, %d out of the door)" % [went, out], went >= 9 and out == went)
	check("the yell is as loud as anybody can be", Threat.YELL_LOUD >= Voice.NOISE[-1])
	var man := soldier(1100.0)
	man.enter(game.APARTMENT, 1100.0)
	Threat._yelled = -Threat.YELLS_EVERY
	man.second_use(game)
	check("soldiers can be yelled at too, but stay", man.second_prompt() == Threat.YELL and man.place == game.APARTMENT)
	away(man)
	var it: Convert = game.converts.make(24)
	it.enter(game.APARTMENT, 1100.0)
	it.does = Convert.Does.STAYS
	check("a convert is offered the same", it.second_prompt() == Threat.YELL)
	Threat._yelled = -Threat.YELLS_EVERY
	it.second_use(game)
	check("and turns to go", it.does == Convert.Does.ROAMS)
	it.does = Convert.Does.DEAD


func _hours() -> void:
	var one := one_who("settles", HALL, 700.0)
	one.enter(Building.place(HOME), 700.0)
	one.mind.keep_out.stay_off_floor(24, "player", 60.0)
	one.living().is_sent_away(true)
	for i in 4:
		one.living().skip(0.5, 10.0)
	check("the same happens in hours that I sleep through (%s)" % Building.short(one.place), floor_of(one) != 24 and one.living().band.home != HOME)


func _keeps() -> void:
	var one := one_who("settles", HALL, 700.0)
	one.mind.keep_out.stay_off_floor(24, "player", 60.0)
	one.living().packs = true
	var kept: Dictionary = str_to_var(var_to_str({mind = one.mind.to_save(), living = one.living().to_save()}))
	one.mind.keep_out.all.clear()
	one.living().packs = false
	one.mind.from_save(kept.mind)
	one.living().from_save(kept.living)
	check("a saved game keeps it", one.mind.keep_out.bars(Building.place(HALL)) and not one.mind.keep_out.bars(Building.place("hall_23_north")) and one.living().packs)


## Needs a screen: xvfb-run, and not --headless.
func _shots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_have("kitchen_knife")
	var one := one_who("settles", HALL, 650.0)
	looks_at_me(one)
	alife.set_process(true)
	alife.are_still = true
	game.survivor.facing = 1.0
	await wait(0.6)
	await _shot(folder + "/1_offer.png")
	one.show_himself(0.1)
	one.threaten(game)
	await wait(1.6)
	await _shot(folder + "/2_asks.png")
	Conversation.current(game).pick(0)
	await wait(1.8)
	await _shot(folder + "/3_shown.png")
	one.memory.erase("said_no")
	Conversation.current(game).pick(0)
	await wait(1.8)
	await _shot(folder + "/4_answer.png")


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file)
