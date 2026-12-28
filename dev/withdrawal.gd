extends "res://dev/vanguard.gd"
## Development only: the police leave their base with the soldiers, see Withdrawal. After `--`: a part to run only that.

const OF_POLICE := ["patrols", "goes_up", "one_down", "others", "with_me", "two_men", "ends", "sleeps", "attack", "me", "routes"]

var leaving: Withdrawal


func _all_parts() -> Array:
	return OF_POLICE


func _team_lands(many := Flight.FOR_CALL) -> void:
	super(many)
	leaving = alife.withdrawal
	leaving.stage = Withdrawal.Stage.NONE
	squad.rescue.with.clear()
	squad.rescue.proven.clear()


## The team is there and has set up its checkpoint, and the two are with the police.
func _found() -> void:
	_lands_with_camp()
	_at_police()


func _lands_with_camp() -> void:
	_team_lands()
	game.building.camp = true
	for man in squad.men:
		man.enter(squad.camp().place, squad.camp().x + 40.0 * squad.men.find(man))
	squad.hangs_rope(true)
	squad._go(Squad.Task.CAMP)
	squad.sweep._next_at = INF


func _cops() -> Array:
	return radio.officers()


func _where() -> String:
	return ", ".join(_cops().map(func(one: Officer) -> String: return "%s %s x%d" % [one.surname(), Building.short(one.place), one.x]))


## The call is out, and nobody sits there and waits.
func _patrols() -> void:
	_works_again()
	game.building.post_shut = false
	alife.ascent.has_joined = false
	radio.has_contact = false
	radio.called_at = radio.now()
	game.flight._go(Flight.State.GONE)
	game.flight.call_by_radio(2.5)
	check("a team is on its way", radio.is_on_its_way() and (first.living() as Duty).holds_floor())
	var deeds := {}
	var places := {}
	goes(200.0, func() -> bool:
		for one: Officer in _cops():
			places[Building.short(one.place)] = true
			deeds[one.living().job.get("deed", "")] = true
		return false)
	print("      ", deeds.keys(), places.keys())
	check("they walk their floor", deeds.has("check_doors") or deeds.has("walk_floor") or deeds.has("guard_stairs") or deeds.has("secure"))
	check("and nobody leaves it", places.keys().all(func(room: String) -> bool: return game.building.floor_of(Building.place(room)) == 20))


func _goes_up() -> void:
	_lands_with_camp()
	game.building.barricade_shut = OS.has_environment("BLOCKED")
	_at_police()
	var many := _cops().size()
	var took := goes(200.0, func() -> bool: return leaving.is_moving())
	check("all of them come to the base (%.0f s, %d)" % [took, many], leaving.is_moving() and leaving.escorted().size() >= many)
	var at := [0.0]
	took = goes(500.0, func() -> bool:
		at[0] += STEP
		if fmod(at[0], float(OS.get_environment("TRACE")) if OS.has_environment("TRACE") else 8.0) < STEP and OS.has_environment("TRACE"):
			print("      ", roundi(at[0]), " ", _where(), " | ", pair.men.map(func(man: Soldier) -> String: return "%s %s x%d %s" % [man.surname(), Building.short(man.place), man.x, Soldier.Does.keys()[man.does]]), " %.0f" % leaving._behind, " ", leaving._ways)
		return leaving.stage == Withdrawal.Stage.OUT)
	print("      ", _where())
	check("they are at the checkpoint (%.0f s)" % took, _cops().size() == many and _cops().all(func(one: Officer) -> bool: return one.place == squad.camp().place))
	goes(20.0, func() -> bool: return not pair.is_on())
	check("and the four are together again", squad.men.size() == 4)
	var next := goes(500.0, func() -> bool: return squad.rescue.with.values().any(func(about: Dictionary) -> bool: return about.sampled))
	check("the first one gives blood (%.0f s)" % next, squad.rescue.with.values().any(func(about: Dictionary) -> bool: return about.sampled))


## Everybody has passed: up to the fire, and off.
func _ends() -> void:
	_found()
	goes(30.0, func() -> bool: return leaving.is_moving())
	leaving._lets_go()
	pair.is_back()
	for one: Officer in _cops():
		one.enter(squad.camp().place, squad.camp().x + 60.0)
		squad.rescue.with[one.id_of()].merge({sampled = true, clean = true}, true)
	var many := _cops().size()
	var took := goes(500.0, func() -> bool: return _cops().any(func(one: Officer) -> bool: return squad.rescue.is_up(one)))
	check("the first one is led up to the helicopter (%.0f s)" % took, _cops().any(func(one: Officer) -> bool: return squad.rescue.is_up(one)))
	for one: Officer in _cops():
		one.enter(Squad.ROOF, RoofCamp.FIRE_AT + 40.0)
		squad.rescue.with[one.id_of()].up = true
	goes(20.0)
	check("they wait there", _cops().all(func(one: Officer) -> bool: return one.place == Squad.ROOF))
	print("      ", _cops().map(func(one: Officer) -> String: return "%s %s %s" % [one.surname(), one.waits_how, Behavior.of(game, one).doing]))
	check("with a seat free the helicopter waits", game.flight.is_landed() and _cops().size() == many)
	squad._go(Squad.Task.BOARD)
	took = goes(200.0, func() -> bool: return _cops().is_empty())
	check("and all of them are on board when it leaves (%.0f s, %d left)" % [took, _cops().size()], _cops().is_empty())


func _one_down() -> void:
	_team_lands()
	game.building.camp = true
	third.enter(post, 500.0)
	third.start(Soldier.Does.DOWN)
	third.comes_to = 100.0
	_at_police()
	goes(20.0, func() -> bool: 
		third.comes_to = 100.0
		return false)
	print("      stage ", leaving.stage, " third ", Soldier.Does.keys()[third.does], " camp ", game.building.camp, " task ", squad.task)
	check("nobody leaves while one is down", leaving.stage == Withdrawal.Stage.HOLDS)
	leaving._since = radio.now() - Withdrawal.HURT_FOR - 0.1
	third.comes_to = 100.0
	goes(4.0)
	check("after two hours they go, and one stays with them", leaving.stage in [Withdrawal.Stage.GATHERS, Withdrawal.Stage.MOVES] and not squad.rescue.has(third) and _cops().filter(func(one: Officer) -> bool: return squad.rescue.has(one)).size() == _cops().size() - 2)
	leaving._lets_go()
	third.start(Soldier.Does.STANDS)
	goes(6.0)
	check("both follow later", squad.rescue.has(third) and _cops().all(func(one: Officer) -> bool: return squad.rescue.has(one)))


## Residents at the base and in a cell, and the night guard.
func _others() -> void:
	_lands_with_camp()
	var some := []
	for i in 3:
		var one := alife.add({id = "resident_%d" % i, name = "June Alder", faction = "residents" if i < 2 else "survivors", does = "hoards" if i < 2 else "stands_guard", home = "apt_2006", day = 1}.merged(NightGuard.ENTRY if i == 2 else {})) as Civilian
		alife._comes(one)
		some.append(one)
	var guest: Civilian = some[0]
	var held: Civilian = some[1]
	var guard: Civilian = some[2]
	guard.enter(Building.place("hall_20_south"), 500.0)
	guard.start(Soldier.Does.STANDS)
	guest.start(Soldier.Does.STANDS)
	held.start(Soldier.Does.STANDS)
	guest.enter(post, 600.0)
	alife.custody.settle(guest, false)
	alife.holding.put_in(held, 0)
	_at_police()
	goes(8.0)
	check("whoever was taken in comes along", squad.rescue.has(guest))
	check("and whoever sat in a cell", not alife.holding.has(held) and squad.rescue.has(held))
	check("the night guard too", squad.rescue.has(guard))
	goes(500.0, func() -> bool: return leaving.stage == Withdrawal.Stage.OUT)
	check("all of them get up there", [guest, held, guard].all(func(one: Civilian) -> bool: return one.place == squad.camp().place))
	for one: Civilian in some:
		one.queue_free()


func _with_me() -> void:
	alife.partners.add(second)
	_found()
	goes(5.0)
	print("      stage ", leaving.stage, " ", alife.partners.with, squad.rescue.with.keys(), alife.partners.has(second))
	check("whoever is with me stays with me", not squad.rescue.has(second) and alife.partners.has(second) and squad.rescue.has(first))
	leaving._lets_go()
	alife.partners.drop(second)
	goes(4.0)
	check("and follows once I say so", squad.rescue.has(second))


## Only two of them landed: the scout comes down, alone or not, and brings them up.
func _two_men() -> void:
	_team_lands(2)
	check("no pair", not pair.is_on() and squad.men.size() == 2)
	game.building.camp = true
	squad.hangs_rope(true)
	for man in squad.men:
		man.enter(squad.camp().place, squad.camp().x)
	squad.sweep._make_theirs(26)
	squad._go(Squad.Task.CAMP)
	radio.has_contact = true
	radio.tries = 0
	radio._goes_at = 0.0
	squad.sweep._goes_to_police(20)
	for man in squad.men:
		if man == squad.leader() or not squad.sweep.solo:
			man.enter(Building.place("hall_20_north"), 900.0)
	goes(200.0, func() -> bool: return leaving.is_moving())
	check("they have met and gather", leaving.is_moving())
	var at := [0.0]
	var took := goes(500.0, func() -> bool:
		at[0] += STEP
		if fmod(at[0], 15.0) < STEP:
			print("      ", roundi(at[0]), " ", _where(), " | ", squad.men.map(func(man: Soldier) -> String: return "%s %s %s" % [man.surname(), Building.short(man.place), Soldier.Does.keys()[man.does]]), leaving.guide().surname(), leaving.escorted().size(), " ", Squad.Task.keys()[squad.task])
		return leaving.stage == Withdrawal.Stage.OUT)
	print("      ", _where(), " | ", squad.men.map(func(man: Soldier) -> String: return Building.short(man.place)))
	goes(60.0)
	check("and are at the checkpoint (%.0f s)" % took, _cops().all(func(one: Officer) -> bool: return one.place == squad.camp().place))


func _sleeps() -> void:
	_found()
	game.clock.advance(1.5)
	goes(0.3)
	check("after hours of sleep they are up there", leaving.stage == Withdrawal.Stage.OUT and _cops().all(func(one: Officer) -> bool: return one.place == squad.camp().place and squad.rescue.has(one)) and squad.men.size() == 4)
	game.flight._go(Flight.State.GONE)
	game.flight._back_at = INF
	squad._go(Squad.Task.AWAY)
	goes(2.0)
	print("      stage ", leaving.stage, " task ", squad.task, " ", alife.ascent.has_joined)
	check("when the soldiers leave without them they can call again", leaving.stage == Withdrawal.Stage.NONE and not alife.ascent.has_joined)


## On the way up it stands in front of them.
func _attack() -> void:
	_found()
	goes(200.0, func() -> bool: return leaving.is_moving())
	for one: Soldier in pair.men + _cops():
		one.enter(Building.place("hall_24_north"), 700.0)
		one.facing = 1.0
	mimic.settle()
	mimic.place = Building.place("hall_24_north")
	mimic.x = 980.0
	mimic.state = Mimic.State.ROAM
	for one: Officer in _cops():
		one.mind.senses.be_told(Mind.IT, mimic.place, mimic.x, 1.0)
		one.mind.senses._of(Mind.IT).has_it = true
	var seen := [false]
	goes(6.0, func() -> bool:
		seen[0] = seen[0] or _cops().any(func(one: Officer) -> bool: return one.is_in_fight())
		return seen[0])
	check("the police fight as well", seen[0])
	mimic.state = Mimic.State.AWAY
	mimic.place = ""
	var took := goes(500.0, func() -> bool: return leaving.stage == Withdrawal.Stage.OUT)
	goes(40.0)
	print("      ", _where())
	check("then they go on (%.0f s)" % took, _cops().all(func(one: Officer) -> bool: return one.place == squad.camp().place))


## I am their detective, two floors up with my radio on. And I sit in a cell.
func _me() -> void:
	Careers.begin({chosen = "police", woman = false, look = {}, seed = 4711})
	var item := Item.new("police_radio")
	game.inventory.pockets[0] = item
	var heard := []
	_found()
	goes(6.0)
	for lines: Array in game.handsets.log.values():
		for line: Dictionary in lines:
			heard.append(line.line)
	print("      ", heard)
	check("they are my people", alife.holding.is_colleague())
	Careers.begin({chosen = "office", woman = false, look = {}, seed = 4711})
	_lands_with_camp()
	alife.holding.inside[Holding.ME] = {cell = 0, since = radio.now(), until = radio.now() + 12.0, fed = radio.now(), escaped = false}
	check("I sit in a cell", alife.holding.has(game.survivor))
	_at_police()
	goes(8.0)
	check("they let me out before they go", not alife.holding.has(game.survivor))


## What each of them takes as the next step from every place on the way.
func _routes() -> void:
	_found()
	leaving.stage = Withdrawal.Stage.MOVES
	var man := pair.men[0]
	for room: String in ["hall_20_north", "stairs_21", "hall_21_north", "stairs_22", "hall_22_north", "stairs_23", "stairs_24", "hall_24_north", "hall_24_west", "stairs_25", "hallway", "stairs_low", "hall_25_west"]:
		for x: float in [440.0, 640.0]:
			if not Flats.exists(Building.place(room)):
				continue
			man.enter(Building.place(room), x)
			leaving._ways.clear()
			var camp := squad.camp()
			var squads: Array = squad._way_of(man, camp.place, camp.x, Soldier.HURRIES)
			print("      ", room, " x", x, " foot ", leaving.way_on_foot(man, camp.place, camp.x), " squad ", squads[2] if squads else "none")
