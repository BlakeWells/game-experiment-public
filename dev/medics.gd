extends "res://dev/alife.gd"
## Development only: the medic, and the blood on whoever is hurt. Give a part, a folder for pictures, or nothing for all of it.
## Pictures need a screen: xvfb-run, with --fixed-fps 60.

const FAR := "hall_24_east"
const CHECKS := ["rest", "blood", "soldiers", "danger", "folk", "residents", "cries", "asks", "survivor", "hours", "keeps"]


func _ready() -> void:
	SaveGame.file = "user://medics_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	game.saves = false
	PixelLight.restless = 0.0 # a lamp that dims for a moment would stay dim, as no frame passes in here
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
	if what and not what in CHECKS:
		await _pictures_of(what)
		get_tree().quit()
		return
	for part: String in CHECKS:
		if what == "" or what == part:
			seed(11)
			game.resume(game.APARTMENT, 1200.0)
			_clear_all()
			game.needs.levels.health = 1.0
			game.body.injuries.clear()
			game.squad.called("james").resupply() # with bandages, see dev/supply_runs for what he does without
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## Both soldiers search a hall, with their lights on.
func both(x := 700.0) -> void:
	squad._go(Squad.Task.SEARCH)
	squad._wary = 0.0
	for i in 2:
		var man := squad.men[i]
		man.enter(Building.place(HALL), x + 150.0 * i)
		man.facing = 1.0 - 2.0 * i
		man.start(Soldier.Does.STANDS)
		man.needs.levels.health = 1.0
		man.mind.senses.forget()


func treat(seconds := 40.0, done := func() -> bool: return false) -> float:
	var gone := 0.0
	while gone < seconds and not done.call():
		game.medics.soldiers_treat(0.05)
		for man in squad.men:
			man.live(0.05)
			man.show_himself(0.05)
		gone += 0.05
	return gone


func _rest() -> void:
	var needs := Needs.new()
	needs.levels = {"health": 0.6, "blood": 1.0, "food": 1.0, "water": 1.0, "rest": 1.0, "sanity": 1.0}
	for i in 12:
		needs.pass_time(1.0)
		needs.levels.merge({"food": 1.0, "water": 1.0}, true)
	check("awake, health comes back to 70 and no further (%.2f)" % needs.levels.health, is_equal_approx(needs.levels.health, 0.7))
	needs.levels.health = 0.85
	needs.pass_time(2.0)
	check("whoever is better than that stays so", is_equal_approx(needs.levels.health, 0.85))
	needs.levels.health = 0.7
	needs.asleep = true
	needs.pass_time(8.0)
	check("sleep brings it further (%.2f)" % needs.levels.health, needs.levels.health > 0.8)
	var one := put("rests", "survivors", HALL, 700.0, {})
	one.needs.levels.merge({"health": 0.6, "food": 1.0, "water": 1.0}, true)
	one.start(Soldier.Does.STANDS)
	one.pass_time(12.0)
	check("the same for people, awake", is_equal_approx(one.needs.levels.health, 0.7))
	one.needs.levels.merge({"food": 1.0, "water": 1.0}, true)
	one.start(Soldier.Does.SLEEPS)
	one.pass_time(6.0)
	check("and asleep", one.needs.levels.health > 0.9)


func _blood() -> void:
	var one := put("bleeds", "survivors", HALL, 700.0, {})
	var stains := func(health: float) -> int:
		one.needs.levels.health = health
		one.show_himself(0.1)
		return one.stains.size()
	check("nobody well has blood on them", stains.call(1.0) == 0)
	check("at 89 they do", stains.call(0.89) > 0)
	check("the worse, the more", stains.call(0.3) > 3)
	check("healed to 70 they still do", stains.call(0.7) > 3)
	check("at 90 it is gone", stains.call(0.9) == 0)
	one.needs.levels.merge({"food": 0.0, "health": 1.0}, true)
	one.needs.pass_time(18.0)
	check("hunger leaves none (%.2f)" % one.needs.levels.health, one.needs.levels.health < 0.8 and stains.call(one.needs.levels.health) == 0)
	game.be_shot(0.3)
	await wait(0.2)
	check("the survivor too", not game.survivor.stains.is_empty())
	game.needs.levels.health = 0.95
	await wait(0.1)
	check("until they are well", game.survivor.stains.is_empty())


func _soldiers() -> void:
	both()
	var rynn := squad.called("james")
	var wells := squad.called("conner")
	check("Rynn is a medic and Wells is not", Medics.is_medic(rynn) and not Medics.is_medic(wells) and not Medics.is_medic(squad.pilot))
	wells.needs.levels.health = 0.35
	treat(12.0, func() -> bool: return rynn.does == Soldier.Does.WORKS)
	check("he goes to him and kneels", rynn.does == Soldier.Does.WORKS and absf(rynn.x - wells.x) < 60.0)
	check("the other one keeps watch from one knee", wells.does == Soldier.Does.AIMS and wells.kneels)
	treat(4.0)
	check("it takes a while (%.2f)" % wells.needs.levels.health, wells.needs.levels.health > 0.36 and wells.needs.levels.health < 0.6)
	var took := 4.0 + treat(40.0, func() -> bool: return game.medics.cases.is_empty())
	check("70 after %.0f seconds and no more (%.2f)" % [took, wells.needs.levels.health], is_equal_approx(wells.needs.levels.health, 0.7) and took > 10.0)
	treat(10.0)
	check("then both go on", game.medics.cases.is_empty() and rynn.does != Soldier.Does.WORKS and not wells.kneels)
	wells.needs.levels.health = 0.8
	treat(5.0)
	check("he leaves 80 to sleep", game.medics.cases.is_empty())
	wells.needs.levels.health = 1.0
	rynn.needs.levels.health = 0.5
	treat(30.0)
	check("he can see to himself", is_equal_approx(rynn.needs.levels.health, 0.7))
	rynn.needs.levels.health = 1.0
	GameMap.now["cast"] = {"james": {"medic": false}}
	wells.needs.levels.health = 0.4
	treat(10.0)
	check("without the trait nobody does it", is_equal_approx(wells.needs.levels.health, 0.4))
	GameMap.now.erase("cast")


func _danger() -> void:
	both()
	var rynn := squad.called("james")
	var wells := squad.called("conner")
	wells.needs.levels.health = 0.35
	rynn.mind.senses.notice(Mind.IT, rynn.place, 1200.0)
	treat(8.0)
	check("not right after he heard it", game.medics.cases.is_empty())
	rynn.mind.senses.forget()
	treat(12.0, func() -> bool: return rynn.does == Soldier.Does.WORKS)
	check("but once it is quiet", rynn.does == Soldier.Does.WORKS)
	treat(3.0)
	var so_far: float = wells.needs.levels.health
	squad._go(Squad.Task.CONTACT)
	treat(2.0)
	check("he drops it when the fight begins", game.medics.cases.is_empty() and rynn.does != Soldier.Does.WORKS and wells.needs.levels.health < so_far + 0.02)
	squad._go(Squad.Task.SEARCH)


func _folk() -> void:
	var medic := put("helps", "survivors", HALL, 600.0, {medic = true, band = "x"})
	var other := put("hurt", "survivors", HALL, 760.0, {band = "y"})
	medic.facing = 1.0
	other.facing = -1.0
	other.needs.levels.health = 0.4
	live(60.0, func() -> bool: return other.needs.levels.health >= 0.699 and game.medics.cases.is_empty())
	check("a medic of a map heals somebody they see (%.2f)" % other.needs.levels.health, is_equal_approx(other.needs.levels.health, 0.7))
	other.needs.levels.health = 0.2
	other.bring_down(20.0)
	live(60.0, func() -> bool: return other.needs.levels.health >= 0.699 and game.medics.cases.is_empty())
	live(1.0)
	check("somebody who lies there bleeding gets up again", other.is_out() and other.is_awake() and other.needs.levels.health > 0.69)
	var enemy := put("enemy", "bandits", HALL, 900.0, {band = "z"})
	enemy.needs.levels.health = 0.4
	alife.are_still = true
	live(8.0)
	alife.are_still = false
	check("nobody treats an enemy", not game.medics.uses(enemy) and enemy.needs.levels.health < 0.5)


## Somebody who lives here and is a medic, with only what they have.
func _put_medic(pack: Array, more := {}) -> Civilian:
	var medic: Civilian = put("knows_how", "survivors", HALL, 600.0, {does = "settles", medic = true, medic_begins = "I'm a nurse. Hold still.", medic_learned = "I'm a nurse.", brave = 0.8, band = "x"}.merged(more, true))
	medic.pack = pack
	medic.facing = 1.0
	return medic


func _residents() -> void:
	var many := []
	var who := {}
	for from in range(1, 41):
		Careers.begin({chosen = "office", woman = false, look = {}, seed = from})
		var all := Civilians.for_this_game(null).filter(func(one: Dictionary) -> bool: return one.get("medic", false))
		many.append(all.size())
		for one: Dictionary in all:
			who[one.name] = who.get(one.name, 0) + 1
		check_quietly(all.all(func(one: Dictionary) -> bool: return "bandage" in one.pack and one.medic_begins and one.medic_learned and one.does != "robs"), "with what they need")
	Careers.begin({chosen = "office", woman = false, look = {}, seed = 4711})
	print("      %d to %d of them in a game, %s" % [many.min(), many.max(), who])
	check("some are medics, others in every game", many.min() >= 1 and many.max() <= 13 and who.size() > 10 and who.values().max() < 40)

	var medic := _put_medic(["bandage", "disinfectant"])
	var other := put("hurt", "survivors", HALL, 760.0, {does = "settles", band = "y"})
	other.pack = []
	other.facing = -1.0
	other.needs.levels.health = 0.4
	live(60.0, func() -> bool: return other.needs.levels.health >= 0.699 and game.medics.cases.is_empty())
	check("a stranger is at %.2f, and that took the bandage: %s" % [other.needs.levels.health, medic.pack], is_equal_approx(other.needs.levels.health, 0.7) and not "bandage" in medic.pack and not "disinfectant" in medic.pack)
	check("they remember who it was", other.mind.opinions.sum_of(medic.id_of(), "treated") > 0.0 and "does" in CivilianTalk._medic(other))
	other.needs.levels.health = 0.4
	live(10.0)
	check("without a bandage nobody can help", other.needs.levels.health < 0.45)
	medic.gets("bandage")
	other.needs.levels.health = 0.4
	other.needs.bloodless = 0.6
	live(10.0)
	check("and no bandage helps against hunger", other.needs.levels.health < 0.45 and "bandage" in medic.pack)
	other.needs.bloodless = 0.0
	medic.mind.opinions.remember("insult", other.id_of())
	for i in 4:
		medic.mind.opinions.remember("robbed", other.id_of())
	live(8.0)
	check("nobody does that for somebody they dislike (%.0f)" % medic.mind.opinions.of(other.id_of()), other.needs.levels.health < 0.45)


## Somebody bleeds to death in the next part of the floor.
func _cries() -> void:
	var medic := _put_medic(["bandage"])
	medic.enter(Building.place(FAR), 500.0)
	medic.facing = 1.0
	var other := put("falls", "survivors", HALL, 760.0, {does = "settles", band = "y"})
	other.pack = []
	other.needs.levels.health = 0.1
	other.dying = BleedingOut.new(other, game)
	other.start(Soldier.Does.DOWN)
	check("nothing heard, nothing known", Deeds.of("tend").plan(medic.living(), medic).is_empty())
	other.dying._yell()
	var known: Dictionary = game.medics.knows_of.get(medic.id_of(), {})
	check("they hear the cries: %s" % [known], known.has(other.id_of()))
	medic.mind.senses.notice(Mind.IT, Building.place(HALL), 700.0)
	check("nobody goes to where it just was", Deeds.of("tend").plan(medic.living(), medic).is_empty())
	medic.mind.senses.forget()
	var took := live(150.0, func() -> bool: return other.dying == null and game.medics.cases.is_empty())
	check("they went there and saved them in %.0f s (%.2f)" % [took, other.needs.levels.health], other.dying == null and other.is_out() and not other.needs.is_bleeding() and medic.pack == [])


func _asks() -> void:
	game.teleport(Building.place(HALL))
	await wait(0.5)
	game.survivor.place(700.0)
	game.survivor.direction = 0.0
	var medic := _put_medic([])
	medic.memory.met = true
	medic.start(Soldier.Does.STANDS)
	check("nobody is asked for nothing", not medic.may_look_at_me())
	game.needs.levels.health = 0.4
	while game.inventory.has("bandage"):
		game.inventory.use_up("bandage")
	live(0.5)
	check("with nothing there: %s" % medic.looks_at_me(), medic.may_look_at_me() and medic.looks_at_me() == "treats_nothing")
	var why := {what = "hurt", about = {}}
	check("then nobody offers it", not Openers._can_dress(medic))
	medic.pack = ["bandage"]
	check("they offer it: %s, %s" % [Openers.calls(medic, why)[0], Openers._node(game, medic, why).says[0]], Openers._can_dress(medic) and Openers._node(game, medic, why).answers.size() == 3)
	var talk := Dialogue.new(CivilianTalk.FACE, medic)
	var step := talk.step(-1)
	check("I can ask both", "I'm hurt. Can you look at my wound?" in step.answers and "Do you know how to treat a wound?" in step.answers)
	step = talk.step(step.answers.find("Do you know how to treat a wound?"))
	check("where they learned it: %s" % step.says, step.says == "Yes. I'm a nurse.")
	step = talk.step(step.answers.find("I'm hurt. Can you look at my wound?"))
	check("they do it: %s" % step.says, game.medics.patient_of(medic) == game.survivor)
	for i in 1500:
		live(1.0 / 30.0)
		await get_tree().process_frame
		if game.medics.cases.is_empty():
			break
	check("I am at %.2f, for their bandage" % game.needs.levels.health, is_equal_approx(game.needs.levels.health, 0.7) and medic.pack == [])
	game.needs.levels.health = 0.4
	game.inventory.take([Item.new("bandage")], 0)
	await wait(0.6)
	live(0.5)
	check("or for mine", medic.looks_at_me() == "treats_with_mine")
	for i in 1500:
		live(1.0 / 30.0)
		await get_tree().process_frame
		if game.medics.cases.is_empty():
			break
	check("which is gone then", is_equal_approx(game.needs.levels.health, 0.7) and not game.inventory.has("bandage"))


func check_quietly(is_so: bool, what: String) -> void:
	if not is_so:
		check(what, false)


func _survivor() -> void:
	game.teleport(Building.place(HALL))
	await wait(0.5)
	both()
	var rynn := squad.called("james")
	game.survivor.place(620.0)
	game.needs.levels.health = 0.4
	game.body.hurt("torso", "shot")
	check("one can ask him", rynn.can_treat_me())
	rynn.treat_me()
	for i in 400:
		treat(0.05)
		await get_tree().process_frame
		if rynn.does == Soldier.Does.WORKS and game.medics.cases.james.done > 1.5:
			break
	check("the survivor sits down for it", game.survivor._clip == "sit")
	game.survivor.direction = 1.0
	treat(0.1)
	check("walking off ends it", game.medics.cases.is_empty())
	game.survivor.direction = 0.0
	await wait(0.6)
	rynn.treat_me()
	for i in 900:
		treat(0.05)
		await get_tree().process_frame
		if game.medics.cases.is_empty():
			break
	check("70, and the wound is dressed (%.2f)" % game.needs.levels.health, is_equal_approx(game.needs.levels.health, 0.7) and game.body.injuries.all(func(one: Body.Injury) -> bool: return one.is_treated()))
	check("then there is nothing to ask for", not rynn.can_treat_me())
	await wait(0.6)
	check("and the survivor is up again", game.survivor.is_free())


func _hours() -> void:
	both()
	squad.men[1].needs.levels.health = 0.3
	game.medics.pass_hours()
	check("there was time for it while the survivor slept", is_equal_approx(squad.men[1].needs.levels.health, 0.7))


func _keeps() -> void:
	var one := put("kept", "survivors", HALL, 700.0, {})
	one.needs.levels.health = 0.75
	one.needs.bloodless = 0.2
	var kept := one.to_save()
	one.needs.bloodless = 0.0
	one.from_save(kept)
	check("hunger stays hunger in a saved game", is_equal_approx(one.needs.bloodless, 0.2))


# --- pictures -------------------------------------------------------------------------------------------------------------

func _pictures_of(to: String) -> void:
	_clear_all()
	alife.are_still = true
	game.building.live[25] = true
	game._show(Building.place("hall_25_south"))
	game._mind_power()
	game.survivor.world_x = 480.0
	game.survivor.facing = 1.0
	# Four bodies at 35, 70 and 89, and one who is well.
	var bodies := [{career = "nurse", woman = true}, {career = "maintenance"}, {career = "office", body = "old"}, {career = "chef"}]
	game.needs.levels.health = 0.35
	for i in 4:
		put("b%d" % i, "survivors", "hall_25_south", 560.0 + 75.0 * i, bodies[i]).needs.levels.health = [0.35, 0.7, 0.89, 1.0][i]
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	game.inventory.clothes_changed.emit()
	game.flashlight.on = true
	game.keys_work = false
	game.aim = Vector2(game.survivor.world_x + 200.0, 262.0)
	await _shoot(to, "bodies", 90)
	game.flashlight.on = false
	game.keys_work = true
	_clear_all()
	both()
	for i in 2:
		squad.men[i].enter(Building.place("hall_25_south"), 600.0 + 90.0 * i)
	squad.men[1].needs.levels.health = 0.35
	treat(6.0)
	await _shoot(to, "wells")
	treat(40.0, func() -> bool: return game.medics.cases.is_empty())
	squad.men[1].enter(Building.place("hall_25_south"), 880.0)
	treat(1.0)
	var one := put("hurt", "survivors", "hall_25_south", 660.0, bodies[1])
	one.needs.levels.health = 0.3
	squad.men[0].mind.senses.be_told("hurt", one.place, one.x, 1.0)
	squad.men[0].facing = -1.0
	for i in 200:
		alife._process(0.05)
		treat(0.05)
		if squad.men[0].does == Soldier.Does.WORKS and game.medics.cases.james.done > 2.0:
			break
	await _shoot(to, "civilian")
	_clear_all()
	both()
	squad.men[0].enter(Building.place("hall_25_south"), 640.0)
	squad.men[1].enter(Building.place("hall_25_south"), 760.0)
	game.survivor.world_x = 560.0
	game.medics.asked(squad.men[0])
	for i in 200:
		treat(0.05)
		await get_tree().process_frame
		if squad.men[0].does == Soldier.Does.WORKS and game.medics.cases.james.done > 2.0:
			break
	await _shoot(to, "survivor")


func _shoot(to: String, called: String, frames := 6) -> void:
	for i in frames:
		alife._process(0.02)
		for man in squad.men:
			if man.is_out():
				man.show_himself(0.02)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, called])
