extends "res://dev/social.gd"
## Development only: what a death does to those who knew the dead, for how long, and who does not know of it. See Trauma.
## After `--`: a part to run only that.

const TRAUMA := ["start", "partner", "radio", "far_off", "cops", "neighbors", "body", "told", "effects", "night", "again", "talk", "held", "keeps"]

const AWAY := "hall_26_north"


func _ready() -> void:
	SaveGame.file = "user://trauma_test.save"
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
	_start() # before anybody is cleared away
	for part: String in TRAUMA.slice(1):
		if what == "" or what == part:
			await _fresh()
			await call("_" + part)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func likes(one: Person, other: Person) -> float:
	return one.mind.opinions.of(other.id_of())


func man_of(look: String) -> Soldier:
	return squad.everybody().filter(func(one: Soldier) -> bool: return one.look == look)[0]


## Stands in the hall, awake, with nothing on their mind.
func stands(one: Soldier, x: float) -> Soldier:
	one.enter(Building.place(HALL), x)
	one.does = Soldier.Does.STANDS
	one.mind.trauma.all.clear()
	one.needs.levels.sanity = 0.9
	one.mind.fear.clear()
	return one


func _start() -> void:
	var groups := {}
	for one: Person in alife.people + squad.everybody():
		if Social.is_in_group(one):
			groups.get_or_add(one.faction, []).append(one)
	check("there are soldiers and officers (%s)" % [groups.keys()], groups.has("military") and groups.has("police") and groups.size() == 2)
	var different := {}
	for group: String in groups:
		for one: Person in groups[group]:
			for other: Person in groups[group]:
				if one != other:
					var much := likes(one, other)
					different[roundi(much)] = true
					print("      %s of %s: %d" % [one.called, other.called, much])
					check_quiet(much > Opinions.LIKES and much == likes(other, one), "%s likes %s from the start (%d)" % [one.called, other.called, much])
	check("they all like each other, not all the same", different.size() > 2)
	check("a cop does not know the soldiers", likes(groups.police[0], groups.military[0]) == 0.0)
	check("residents have no comrades", not alife.people.any(func(one: Folk) -> bool: return not Social.is_in_group(one) and not one is NightGuard and one.mind.opinions.all.any(func(it: Dictionary) -> bool: return it.what == "comrade")))
	var before: int = groups.military[0].mind.opinions.all.size()
	alife.social.know_their_own()
	check("and nobody counts it twice", groups.military[0].mind.opinions.all.size() == before)


func _partner() -> void:
	var wells := stands(man_of("conner"), 700.0)
	var rynn := stands(man_of("james"), 780.0)
	alife.social.know_their_own()
	squad.men = [rynn, wells] as Array[Soldier]
	squad._lose(rynn, mimic)
	var it := wells.mind.trauma
	check("Wells saw Rynn die (%d%%)" % (it.pain_of("james") * 100.0), it.of_dead("james").get("what", "") == "saw" and it.pain_of("james") > 0.75)
	check("it is written down like that: %s" % it.words(it.all[0]), "Rynn" in it.words(it.all[0]))
	check("it took sanity at once (%d%%)" % (wells.needs.levels.sanity * 100.0), wells.needs.levels.sanity < 0.75)
	var days := []
	for day in 28:
		game.clock.advance(24.0)
		days.append(roundi(it.pain_of("james") * 100.0))
	print("      by day: ", days)
	check("after a week it is hardly less (%d%%)" % days[6], days[6] > 60)
	check("after three weeks it is still with him (%d%%)" % days[20], days[20] > 25)
	check("and it does end (%d%%)" % days[27], days[27] < days[20])


func _radio() -> void:
	var wells := stands(man_of("conner"), 700.0)
	var rynn := stands(man_of("james"), 780.0)
	var reyes := stands(man_of("pilot"), 780.0)
	reyes.enter(Squad.ROOF, 700.0)
	wells.enter(Building.place(AWAY), 300.0)
	alife.social.know_their_own()
	squad.men = [rynn, wells] as Array[Soldier]
	squad._lose(rynn, mimic)
	check("floors away he only knows that nobody answers (%s)" % wells.mind.trauma.of_dead("james").get("what", "nothing"), wells.mind.trauma.of_dead("james").get("what", "") == "told")
	check("Reyes does not know it yet", reyes.mind.trauma.all.is_empty())
	squad.last_man._report(wells)
	check("until he tells her", reyes.mind.trauma.of_dead("james").get("what", "") == "told")
	var heard := wells.mind.trauma.pain_of("james")
	wells.mind._knows_body("fallen:james")
	check("finding him makes it worse (%d to %d%%)" % [heard * 100.0, wells.mind.trauma.pain_of("james") * 100.0], wells.mind.trauma.pain_of("james") > heard and wells.mind.trauma.all.size() == 1)


## In the same hall, but too far off in the dark to see it. He notices at once that Rynn is gone, and says so.
func _far_off() -> void:
	var wells := stands(man_of("conner"), 100.0)
	var rynn := stands(man_of("james"), 900.0)
	alife.social.know_their_own()
	squad.men = [rynn, wells] as Array[Soldier]
	squad._lose(rynn, mimic)
	check("whoever calls out that he is gone knows it (%s)" % wells.mind.trauma.of_dead("james").get("what", "nothing"), wells.mind.trauma.of_dead("james").get("what", "") == "found")


func _cops() -> void:
	var delgado := cop("nypd_delgado", 700.0)
	var boyd := cop("nypd_boyd", 760.0)
	var nina := cop("nypd_kowalski", 700.0)
	nina.enter(Building.place(AWAY), 300.0)
	alife.social.know_their_own()
	alife.lose(boyd, mimic)
	var it := delgado.mind.trauma
	check("Delgado saw Boyd die (%d%%, %s)" % [it.pain_of(boyd.id_of()) * 100.0, it.way()], it.pain_of(boyd.id_of()) > 0.6)
	check("Kowalski, floors away, knows nothing", nina.mind.trauma.all.is_empty())
	nina.enter(delgado.place, 760.0)
	delgado.mind.talk_with(nina.mind)
	check("until he tells her", nina.mind.trauma.of_dead(boyd.id_of()).get("what", "") == "told")


## One of the officers of this game, or somebody just like them after everybody was cleared away.
func cop(id: String, x: float) -> Officer:
	var one := alife.person(id) as Officer
	if one == null:
		for about: Dictionary in Police.for_this_game():
			if about.id == id:
				one = alife.add(about) as Officer
	one.comes_at = 0.0
	return stands(one, x) as Officer


func _neighbors() -> void:
	var dead := one_who("settles", HALL, 760.0)
	var friend := one_who("settles", HALL, 700.0, {}, "apt_2408")
	var stranger := one_who("settles", HALL, 690.0, {}, "apt_2404")
	var enemy := one_who("settles", HALL, 680.0, {}, "apt_2402")
	friend.mind.opinions.remember("saved", dead.id_of())
	enemy.mind.opinions.remember("robbed", dead.id_of())
	alife.lose(dead, null)
	var all := [friend, stranger, enemy].map(func(one: Civilian) -> float: return one.mind.trauma.pain_of(dead.id_of()))
	check("it hurts by what they thought of them (%s)" % [all], all[0] > 0.8 and all[1] > 0.05 and all[1] < 0.25 and all[2] < all[1])
	game.clock.advance(24.0 * 10.0)
	check("ten days on only the friend still grieves", friend.mind.trauma.weight() > 0.5 and stranger.mind.trauma.weight() == 0.0)


func _body() -> void:
	var dead := one_who("settles", HALL, 700.0)
	var friend := one_who("settles", AWAY, 300.0, {}, "apt_2408")
	var stranger := one_who("settles", HALL, 640.0, {}, "apt_2404")
	stranger.mind.senses.close_eyes()
	stranger.enter(friend.place, 340.0)
	friend.mind.opinions.remember("saved", dead.id_of())
	alife.lose(dead, null)
	check("nobody who was not there knows it", friend.mind.trauma.all.is_empty() and stranger.mind.trauma.all.is_empty())
	for one: Civilian in [friend, stranger]:
		one.enter(Building.place(HALL), 660.0)
		one.facing = 1.0
	alife.are_still = true
	live(4.0, func() -> bool: return not friend.mind.trauma.all.is_empty())
	check("the friend finds the body and knows whose it is (%s)" % friend.mind.trauma.of_dead(dead.id_of()).get("what", "nothing"), friend.mind.trauma.of_dead(dead.id_of()).get("what", "") == "found")
	check("to a stranger it is only a body", stranger.mind.trauma.all.is_empty())
	alife.are_still = false


func _told() -> void:
	var dead := one_who("settles", HALL, 700.0)
	var saw := one_who("settles", HALL, 660.0, {}, "apt_2408")
	var friend := one_who("settles", AWAY, 300.0, {}, "apt_2404")
	friend.mind.opinions.remember("saved", dead.id_of())
	alife.lose(dead, null)
	saw.mind.talk_with(friend.mind)
	var it := friend.mind.trauma
	check("whoever is told grieves, but less than if they had seen it (%d%%)" % (it.pain_of(dead.id_of()) * 100.0), it.of_dead(dead.id_of()).get("what", "") == "told" and it.pain_of(dead.id_of()) < 0.7)


## Somebody who saw a close friend die here. How they are is up to `more`.
func griever(more: Dictionary, x := 640.0) -> Civilian:
	var one := one_who("settles", HALL, x, more, "apt_2408")
	one.mind.opinions.remember("saved", "a friend")
	one.mind.trauma.loses("a friend", "saw", one.place)
	one.mind.fear.clear()
	one.needs.levels.sanity = 0.9
	return one


func _effects() -> void:
	var kinds := {"fears": {brave = 0.15, temper = 0.1, careful = 0.2}, "rages": {brave = 0.6, temper = 0.95, careful = 0.1}, "withdraws": {brave = 0.45, temper = 0.1, careful = 0.95}, "carries_on": {brave = 0.9, temper = 0.05, careful = 0.1}}
	for way: String in kinds:
		var one := griever(kinds[way])
		check("%s: %s, courage %d%% of before" % [way, one.mind.trauma.way(), one.mind.trauma.courage() * 100.0], one.mind.trauma.way() == way and (one.mind.trauma.courage() > 1.0) == (way == "rages"))
		check("and is %safraid of the place (%.2f)" % ["not " if way == "rages" else "", one.mind.fears(one.place)], (one.mind.fears(one.place) > 0.05) == (way != "rages") and not one.mind.is_afraid())
	check("Wells rages, Rynn withdraws, Reyes carries on", man_of("conner").mind.trauma.way() == "rages" and man_of("james").mind.trauma.way() == "withdraws" and man_of("pilot").mind.trauma.way() == "carries_on")


func _night() -> void:
	var one := griever({brave = 0.4})
	var calm := one_who("settles", HALL, 600.0, {brave = 0.4}, "apt_2404")
	calm.needs.levels.sanity = 0.9
	var woke := 0
	for hour in 72: # three days with eight hours of sleep each
		game.clock.advance(1.0)
		for who: Civilian in [one, calm]:
			who._up_until = -INF
			for need: String in ["food", "water", "rest"]:
				who.needs.levels[need] = 0.8
			who.start(Soldier.Does.SLEEPS if hour % 24 >= 16 else Soldier.Does.STANDS)
			who.pass_time(1.0)
		if hour % 8 == 7:
			print("      hour %d: %d and %d%% sanity" % [hour + 1, one.needs.levels.sanity * 100.0, calm.needs.levels.sanity * 100.0])
		if hour % 24 >= 16:
			woke += int(one.does != Soldier.Does.SLEEPS)
			check_quiet(calm.does == Soldier.Does.SLEEPS, "whoever lost nobody sleeps through")
	check("nightmares wake them (%d in three nights)" % woke, woke > 0 and woke < 10)
	check("sleep does not make up for it (sanity %d and %d%%)" % [one.needs.levels.sanity * 100.0, calm.needs.levels.sanity * 100.0], one.needs.levels.sanity < calm.needs.levels.sanity - 0.15)
	one.start(Soldier.Does.STANDS)
	one.needs.levels.sanity = 0.25
	one.mind.trauma.pass_time(10.0)
	check("but grief alone never takes the last of it", one.needs.levels.sanity == 0.25)


func _again() -> void:
	var one := griever({brave = 0.3, temper = 0.0})
	alife.are_still = true
	one.enter(Building.place(AWAY), 300.0)
	live(0.6)
	game.clock.advance(12.0)
	one.needs.levels.sanity = 0.9
	one.enter(Building.place(HALL), 300.0)
	one.does = Soldier.Does.STANDS
	live(0.6)
	check("back where it happened it comes back to them (sanity %.3f, stops %.1f s)" % [one.needs.levels.sanity, one.stays], one.needs.levels.sanity < 0.88 and one.stays > 1.0)
	var x := one.x
	one.go(500.0, Person.WALKS, 0.1)
	check("they stop dead", one.x == x)
	for i in 60:
		one.go(500.0, Person.WALKS, 0.1)
	check("and walk on after a moment", one.x > x)
	alife.are_still = false


func _talk() -> void:
	var one := griever({brave = 0.45, temper = 0.1, careful = 0.95})
	var other := griever({brave = 0.3, temper = 0.1}, 680.0)
	var before := one.mind.trauma.weight()
	check("withdrawn people talk less (%.1f)" % one.mind.trauma.silence(), one.mind.trauma.silence() > 2.0)
	var liked := likes(one, other)
	alife.social.felt(one, other, "deep")
	check("a deep talk helps a little (%.3f to %.3f)" % [before, one.mind.trauma.weight()], one.mind.trauma.weight() < before and one.mind.trauma.weight() > before * 0.9)
	check("and two who miss the same person get closer (%d to %d)" % [liked, likes(one, other)], likes(one, other) >= liked + 27.0)
	for i in 40:
		alife.social.felt(one, other, "deep")
	check("but no talk takes it away (%.2f)" % one.mind.trauma.weight(), one.mind.trauma.weight() > before * 0.7)


func _held() -> void:
	var one := one_who("settles", HALL, 700.0)
	one.mind.trauma.was_held(one.place)
	one.mind.trauma.was_held(one.place)
	check("whoever was in its hands remembers that, once (%s)" % one.mind.trauma.words(one.mind.trauma.all[0]), one.mind.trauma.all.size() == 1 and one.mind.trauma.weight() > 0.3)
	var other := one_who("settles", HALL, 740.0, {temper = 0.1}, "apt_2408")
	var robber := one_who("robs", HALL, 780.0, {temper = 0.95}, "apt_2404")
	alife.lose(one, other)
	other.mind.trauma.did_kill("x", other.place)
	robber.mind.trauma.did_kill("x", robber.place)
	check("killing somebody stays with a gentle person longer than with a robber", other.mind.trauma.weight() > robber.mind.trauma.weight() + 0.1)


func _keeps() -> void:
	var one := griever({})
	var kept: Dictionary = bytes_to_var(var_to_bytes(alife.to_save()))
	var weight := one.mind.trauma.weight()
	one.mind.trauma.all.clear()
	var wells := man_of("conner")
	wells.mind.opinions.all.clear()
	kept.minds.map(func(mind: Dictionary) -> void:
		mind.erase("trauma")
		mind.opinions.clear())
	alife.from_save(kept)
	check("it is kept", absf(one.mind.trauma.weight() - weight) < 0.001 and weight > 0.5)
	check("and in a game from before, partners know each other again (%d)" % likes(wells, man_of("james")), likes(wells, man_of("james")) > 40.0)
	var pages := WatchPages.new(game)
	pages.who = one
	check("the page Memory shows it", pages.memory().any(func(block: Dictionary) -> bool: return "Saw" in str(block.get("words", block))))
	check("and so does the list of NPCs", str(Behavior.of(game, one)).contains("Trauma"))
