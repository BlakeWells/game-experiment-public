extends "res://dev/police_radio.gd"
## Development only: two of a team of four who go straight down to the police, see Vanguard. After `--`: a part to run only that.

const OF_TEAM := ["lands", "goes_down", "back_up", "one_dies", "both_above_die", "shoots", "skips", "stored", "three", "blocked", "again"]

var pair: Vanguard
var said := []


func _all_parts() -> Array:
	return OF_TEAM


## The team that the police called for has just landed. All stairs are free unless a part says otherwise.
func _team_lands(many := Flight.FOR_CALL) -> void:
	for side: String in ["chained", "exit_shut", "barricade_shut", "post_shut", "floor_22_shut"]:
		game.building.set(side, false)
	alife.ascent.has_joined = false
	_works_again()
	radio.called_at = radio.now()
	game.flight.stay(Flight.STAYS)
	game.flight.team = many
	game.flight.begins = true
	game.flight._back_at = 0.0
	game.flight._last = -1.0
	game.flight._go(Flight.State.LANDED)
	game.flight.lasts = 60.0
	for man in squad._all:
		man.needs.levels.health = 1.0
	squad.fallen.clear()
	squad._last = game.traces.now()
	squad._go(Squad.Task.AWAY)
	pair = squad.vanguard
	said.clear()
	squad_waits = false
	for one: Officer in [first, second, third]:
		alife.band_of(one).living.stop()
	goes(0.2)


func _names(of: Array) -> String:
	return ", ".join(of.map(func(man: Soldier) -> String: return man.surname()))


func _lands() -> void:
	_team_lands()
	check("Hayes and Cole go, Rynn and Wells stay (%s / %s)" % [_names(pair.men), _names(squad.men)], _names(pair.men) == "Hayes, Cole" and _names(squad.men) == "Rynn, Wells")
	check("the police hear of it at once", radio.has_contact and not radio.wants_link() and radio._man() == pair.first())
	check("two seats less for others", squad.seats.spare() == 4)
	goes(4.0)
	check("nobody waits for them up there", squad.task != Squad.Task.AWAY and squad.leader() == squad.called("conner"))


func _goes_down() -> void:
	_team_lands()
	var seen := {}
	var worst := [0.0]
	var was := {}
	var took := goes(500.0, func() -> bool:
		for man in pair.men:
			if was.has(man) and was[man][0] == man.place:
				worst[0] = maxf(worst[0], absf(man.x - was[man][1]))
			was[man] = [man.place, man.x]
		seen[pair.reported] = true
		return pair.stage != Vanguard.Stage.DOWN)
	print("      %.0f s, %s, reported %s, others: %s in %s" % [took, pair.men.map(func(man: Soldier) -> String: return "%s x%d" % [Building.short(man.place), man.x]), seen.keys(), Squad.Task.keys()[squad.task], squad.men.map(func(man: Soldier) -> String: return Building.short(man.place))])
	for line: Dictionary in game.records.said:
		if line.who in ["private_1", "private_2", "james"]:
			print("      ", line.who, " ", line.words)
	check("both are at the door on floor 20", pair.men.all(func(man: Soldier) -> bool: return game.building.floor_of(man.place) == 20))
	check("they reported from every floor", [26, 25, 24, 23, 22, 21, 20].all(func(number: int) -> bool: return seen.has(number)))
	check("nobody is faster than running (%.1f)" % worst[0], worst[0] <= Soldier.RUNS * STEP * 1.05)
	check("meanwhile the others are on 26 or above", squad.men.all(func(man: Soldier) -> bool: return man.place == Squad.ROOF or game.building.floor_of(man.place) >= 26))
	goes(150.0, func() -> bool: return pair.stage == Vanguard.Stage.HOLDS)
	check("the police and they have found each other", alife.ascent.has_joined and pair.stage == Vanguard.Stage.HOLDS)
	goes(20.0)
	check("they stand guard there (%s)" % [pair.men.map(func(man: Soldier) -> String: return Soldier.Does.keys()[man.does])], pair.men.all(func(man: Soldier) -> bool: return man.does == Soldier.Does.GUARDS))


## All of the way back, because the helicopter leaves.
func _back_up() -> void:
	_team_lands()
	_at_police()
	squad.men[0].enter(Squad.ROOF, squad.door_x() - 100.0)
	squad.men[1].enter(Squad.ROOF, squad.door_x() - 150.0)
	squad._go(Squad.Task.BOARD)
	goes(1.0)
	check("they are called back", pair.stage == Vanguard.Stage.BACK)
	goes(20.0)
	check("the helicopter waits for them", squad.task == Squad.Task.BOARD and game.flight.is_landed())
	var took := goes(500.0, func() -> bool: return not pair.is_on())
	check("they get up in time (%.0f s)" % took, not pair.is_on() and squad.men.size() == 4)
	goes(60.0, func() -> bool: return squad.task == Squad.Task.AWAY)
	check("and fly with the others", squad.task == Squad.Task.AWAY)


func _at_police() -> void:
	var at := pair._door_of_police()
	pair._arrive(at[0], at[1])
	pair.stage = Vanguard.Stage.HOLDS
	alife.ascent.joins()
	goes(2.0)


func _one_dies() -> void:
	_team_lands()
	var hayes := pair.men[0]
	for man in pair.men:
		man.enter(Building.place("hall_24_north"), 700.0)
	squad._lose(hayes, mimic)
	check("up on 24 the other one turns back", pair.stage == Vanguard.Stage.BACK and pair.men.size() == 1)
	check("nobody up there runs away for it", squad.men.size() == 2 and not squad.last_man.is_on() and not squad.leaves_for_good)
	goes(400.0, func() -> bool: return not pair.is_on())
	check("and joins the others (%s)" % _names(squad.men), squad.men.size() == 3)


func _both_above_die() -> void:
	_team_lands()
	_at_police()
	squad._lose(squad.men[0], mimic)
	check("one of four dead is no reason to leave", not squad.last_man.is_on())
	squad._lose(squad.men[0], mimic)
	check("with two dead they call it off", squad.last_man.is_on() and squad.men.size() == 2 and not pair.is_on() and not squad.leaves_for_good)
	goes(30.0)
	check("and the two from below carry on (%s)" % Squad.Task.keys()[squad.task], squad.task != Squad.Task.ALONE and squad.is_out())


func _shoots() -> void:
	_team_lands()
	for i in pair.men.size():
		pair.men[i].enter(Building.place("hall_24_north"), 700.0 + 50.0 * i)
		pair.men[i].facing = 1.0
	mimic.settle()
	mimic.place = Building.place("hall_24_north")
	mimic.x = 960.0
	mimic.state = Mimic.State.ROAM
	var rounds: int = pair.men[0].kit.rounds + pair.men[1].kit.rounds
	var before := squad.task
	for man in pair.men:
		squad.senses.of(man).be_told(SoldierSenses.IT, mimic.place, mimic.x, 1.0)
		man.mind.senses._of(Mind.IT).has_it = true
	goes(3.0)
	check("they shoot at it (%d rounds before)" % rounds, pair.men[0].kit.rounds + pair.men[1].kit.rounds < rounds and pair.is_fighting())
	check("and the others go on with their work", squad.task == before)
	mimic.state = Mimic.State.AWAY
	mimic.place = ""
	goes(9.0)
	check("then they go on", not pair.is_fighting())


func _skips() -> void:
	_team_lands()
	game.clock.advance(1.2)
	goes(0.1)
	check("after an hour of sleep they are there", pair.stage == Vanguard.Stage.HOLDS and alife.ascent.has_joined and pair.men.all(func(man: Soldier) -> bool: return game.building.floor_of(man.place) == 20))


func _stored() -> void:
	_team_lands()
	_at_police()
	var kept: Dictionary = str_to_var(var_to_str(squad.to_save()))
	squad.from_save(kept)
	check("a saved game keeps them apart (%s / %s)" % [_names(pair.men), _names(squad.men)], pair.men.size() == 2 and squad.men.size() == 2 and pair.stage == Vanguard.Stage.HOLDS and game.building.floor_of(pair.men[0].place) == 20)


## The furniture between 22 and 23 is in their way.
func _blocked() -> void:
	_team_lands()
	game.building.barricade_shut = true
	var took := goes(450.0, func() -> bool: return pair.stage != Vanguard.Stage.DOWN)
	check("they get past the furniture on the stairs, by the elevator shaft (%.0f s, %s)" % [took, pair.men.map(func(man: Soldier) -> String: return Building.short(man.place))], pair.stage in [Vanguard.Stage.AT_DOOR, Vanguard.Stage.HOLDS])


## No way down: they come back, and are sent again only so many times.
func _again() -> void:
	_team_lands()
	pair.joins_up()
	game.building.post_shut = true
	check("with the stairs to floor 20 blocked nobody is sent", not pair.can_go())
	game.building.post_shut = false
	_team_lands()
	for i in PoliceRadio.TRIES:
		pair.joins_up()
		check("all four are together again", squad.men.size() == 4 and squad.men[0].look == "james" and squad.men[-1].look == "conner")
		radio._goes_at = 0.0
		if radio.wants_link():
			pair.sets_out()
	pair.joins_up()
	radio._goes_at = 0.0
	check("they do not try that for ever", not radio.wants_link())


func _three() -> void:
	_team_lands(3)
	check("three stay together", squad.men.size() == 3 and not pair.is_on() and radio.has_contact == false)
