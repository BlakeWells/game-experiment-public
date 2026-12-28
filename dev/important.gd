extends "res://dev/withdrawal.gd"
## Development only: soldiers and police look for the family of Garret Vance, see Important. After `--`: a part to run only that.

const OF_FAMILY := ["army_calls", "nobody", "dead_line", "it_picks_up", "brought_up", "police_call", "police_fetch", "stays", "finds_her", "calls_in", "tells", "asked", "stored"]

var important: Important
var home := []
## The family as it is dealt.
var entries := {}


func _all_parts() -> Array:
	return OF_FAMILY


func _starts_over() -> void:
	if entries.is_empty():
		for one: Folk in alife.people.filter(Important.is_family):
			entries[one.id_of()] = one.data.duplicate(true)
	super()


## The calls run by themselves in the game.
func goes(seconds: float, until := Callable(), third_one := false) -> float:
	return super(seconds, func() -> bool:
		game.room_calls._process(STEP)
		return until.is_valid() and until.call(), third_one)


func _family(away := false) -> void:
	important = alife.important
	for side: String in important.sides:
		important.sides[side].merge({state = Important.State.UNKNOWN, calls = 0, next_at = 0.0, goes_at = 0.0, comes = false, urgent = false, met_at = -1.0, waits = 0}, true)
	important.missing.clear()
	important.found.clear()
	important._told_radio.clear()
	important._lines.clear()
	game.clock.hour = 10.0
	home.clear()
	for id: String in entries: # one by one, whatever the part before did with them
		if alife.person(id):
			alife.remove(alife.person(id))
		var one := alife.add(entries[id].duplicate(true)) as Civilian
		alife._comes(one)
		one.needs.levels.merge({"food": 0.95, "water": 0.95, "rest": 0.9}, true)
		one.living()._ate = true
		home.append(one)
	alife.family = VanceFamily.new(game)
	alife.social.know_their_own()
	game.place_called(Important.path())
	RoomCalls.intercom_in(game.place_called(Important.path())).broken = false
	for one: Civilian in home:
		one.start(Soldier.Does.STANDS)
		one.enter(Important.path(), 1500.0 + 60.0 * home.find(one))
		one.mind.senses.forget()
		one.memory.erase("misses")
	for id: String in Important.DAUGHTERS: # they stay where they are in here, see dev/family for what they are up to
		alife.band_of(alife.person(id))._think = 1e9
	if away:
		var her := _her()
		her.enter(Building.place("hall_24_south"), 300.0)
		alife.family.misses(her.id_of())


func _her() -> Civilian:
	return alife.person(Important.DAUGHTERS[0]) as Civilian


func _father() -> Civilian:
	return alife.person(Important.FATHER) as Civilian


func _lands_with_runs_on() -> void:
	_lands_with_camp()
	_runs_on(26)
	squad._lamps_left = 0
	squad.sweep.add_work(99.0)
	squad.sweep._next_at = INF


func _runs_on(number: int) -> void:
	var engine: Generator = game.building.generator_of(number)
	game.building.live[number] = true
	engine.has_plug = true
	engine.start_for(game, Building.place("machine_%d" % number))


## Everything that was said since then.
func _spoke(since: int) -> void:
	for line: Dictionary in game.records.said.slice(since):
		print("        ", line.who, ": ", line.words)


func _picks_up_surely(who: Object) -> void:
	for call: RoomCalls.Call in game.room_calls.going:
		if call.by is Important:
			call.who = who
			call.picks_in = 1.0 if who else INF


func _army_calls() -> void:
	_lands_with_runs_on()
	_family(true)
	var from := game.records.said.size()
	var took := goes(30.0, func() -> bool: return not important._caller.is_empty())
	check("a soldier calls the apartment (%.0f s)" % took, not important._caller.is_empty() and important._caller.side == Important.ARMY)
	_picks_up_surely(_father())
	goes(40.0, func() -> bool: return important.sides.military.comes)
	goes(30.0, func() -> bool: return important._lines.is_empty())
	_spoke(from)
	check("he says that they live, and they will come", important.sides.military.state == Important.State.ALIVE and important.sides.military.comes)
	check("and who is missing", important.missing == [Important.DAUGHTERS[0]])


func _nobody() -> void:
	_lands_with_runs_on()
	_family()
	goes(30.0, func() -> bool: return not important._caller.is_empty())
	_picks_up_surely(null)
	goes(40.0, func() -> bool: return important._caller.is_empty())
	check("nobody picks up, and they try again later", important.sides.military.state == Important.State.SILENT and important.sides.military.next_at > radio.now() and important.sides.military.calls == 1)
	check("that door comes first on that floor", squad.rescue.expects(Important.ROOM))


func _dead_line() -> void:
	_lands_with_runs_on()
	_family()
	RoomCalls.intercom_in(game.place_called(Important.path())).broken = true
	goes(30.0, func() -> bool: return important.sides.military.calls > 0)
	check("a dead line is no answer either", important.sides.military.state == Important.State.SILENT and game.room_calls.going.is_empty())


func _it_picks_up() -> void:
	_lands_with_runs_on()
	_family()
	var from := game.records.said.size()
	goes(30.0, func() -> bool: return not important._caller.is_empty())
	important.picked_up(mimic)
	goes(20.0, func() -> bool: return important._lines.is_empty())
	_spoke(from)
	check("they hear that it is not him", important.sides.military.state == Important.State.SILENT and not important.sides.military.comes)


## Down to 2202, a knock, and all of them up to the checkpoint.
func _brought_up() -> void:
	_lands_with_runs_on()
	_family()
	important._is_to_come(Important.ARMY, true)
	var from := game.records.said.size()
	var took := goes(20.0, func() -> bool: return important.is_going())
	check("they set out (%.0f s)" % took, important.is_going() and squad._door == Important.ROOM)
	var at := [0.0]
	took = goes(500.0, func() -> bool:
		at[0] += STEP
		if fmod(at[0], 20.0) < STEP and OS.has_environment("TRACE"):
			print("      ", roundi(at[0]), squad.men.map(func(man: Soldier) -> String: return "%s x%d" % [Building.short(man.place), man.x]), home.map(func(one: Folk) -> String: return "%s x%d%s" % [Building.short(one.place), one.x, "+" if squad.rescue.has(one) else ""]), Squad.Task.keys()[squad.task])
		return home.all(func(one: Folk) -> bool: return squad.rescue.has(one)))
	check("all of them come out and go along (%.0f s)" % took, home.all(func(one: Folk) -> bool: return squad.rescue.has(one)))
	at[0] = 0.0
	took = goes(600.0, func() -> bool:
		at[0] += STEP
		if fmod(at[0], 20.0) < STEP and OS.has_environment("TRACE"):
			print("      ", roundi(at[0]), squad.men.map(func(man: Soldier) -> String: return "%s x%d" % [Building.short(man.place), man.x]), home.map(func(one: Folk) -> String: return "%s x%d%s" % [Building.short(one.place), one.x, "+" if squad.rescue.has(one) else ""]), Squad.Task.keys()[squad.task])
		return home.all(func(one: Folk) -> bool: return one.place == squad.camp().place))
	_spoke(from)
	check("and are at the checkpoint (%.0f s)" % took, home.all(func(one: Folk) -> bool: return one.place == squad.camp().place))
	check("nobody goes there again", not important.sides.military.comes and important.sides.military.state == Important.State.SAFE)


func _police_alone() -> void:
	squad._go(Squad.Task.AWAY)
	alife.ascent.has_joined = false
	radio.has_contact = false
	radio.stage = PoliceRadio.Stage.BROKEN
	_runs_on(20)
	for one: Officer in _cops():
		(one.living() as Duty).engine = "runs"
	game.building.post_shut = false
	game.clock.day = 3
	alife.door_rounds.checked.clear()
	for number: int in DoorRounds.FIRST:
		for room: String in DoorRounds.doors(number):
			alife.door_rounds.checked[room] = {at = radio.now(), what = "locked"}
	for one: Officer in _cops():
		one.enter(post, 500.0 + 80.0 * _cops().find(one))
		one.start(Soldier.Does.STANDS)
		one.living().stop()


func _police_call() -> void:
	_police_alone()
	_family()
	var intercom := RoomCalls.intercom_in(game.place_called(post))
	intercom.broken = false
	check("their own intercom works", intercom.can_speak(game))
	var from := game.records.said.size()
	game.building.live[22] = true
	_sees_to_it(first, "ask_family", func() -> bool: return not important._caller.is_empty())
	check("an officer calls the apartment", not important._caller.is_empty() and important._caller.man is Officer)
	_picks_up_surely(_father())
	goes(40.0, func() -> bool: return important.sides.police.comes)
	goes(20.0, func() -> bool: return important._lines.is_empty())
	_spoke(from)
	check("and they promise to come", important.sides.police.comes)


func _police_fetch() -> void:
	_police_alone()
	_family()
	important._is_to_come(Important.POLICE, true)
	var from := game.records.said.size()
	var at := [0.0]
	var trace := func() -> void:
		at[0] += STEP
		if fmod(at[0], 20.0) < STEP and OS.has_environment("TRACE"):
			print("      ", roundi(at[0]), _cops().map(func(one: Officer) -> String: return "%s x%d %s" % [Building.short(one.place), one.x, one.living().job.get("deed", "")]), home.map(func(one: Folk) -> String: return "%s x%d" % [Building.short(one.place), one.x] + ("+" if alife.custody.has(one) else "")))
	var took := goes(500.0, func() -> bool:
		trace.call()
		return home.all(func(one: Folk) -> bool: return alife.custody.has(one)))
	check("two officers go up, and all of them come along (%.0f s)" % took, home.all(func(one: Folk) -> bool: return alife.custody.has(one)))
	took = goes(500.0, func() -> bool:
		trace.call()
		return home.all(func(one: Folk) -> bool: return Custody._is_here(one)))
	_spoke(from)
	check("down to the base (%.0f s)" % took, home.all(func(one: Folk) -> bool: return Custody._is_here(one)))
	check("nobody is in a cell", home.all(func(one: Folk) -> bool: return not alife.holding.has(one)))


## Without his daughter he does not go down to the police.
func _stays() -> void:
	_police_alone()
	_family(true)
	var from := game.records.said.size()
	first.enter(Important.hall(), Important.door_x() - 40.0)
	check("he stays", not important.answers_police(first) and home.all(func(one: Folk) -> bool: return not alife.custody.has(one)))
	goes(20.0, func() -> bool: return important._lines.is_empty())
	# an officer has found her
	alife.custody.ask(_her(), first)
	check("she comes along, and no cell", alife.custody.has(_her()) and not alife.custody.is_held(_her()))
	_her().enter(post, 700.0)
	alife.custody.settle(_her(), false)
	RoomCalls.intercom_in(game.place_called(post)).broken = false
	second.enter(post, 600.0)
	check("without power on 22 there is no line", not game.room_calls.can_ring(Important.path()))
	goes(3.0)
	important._here_since[_her().id_of()] = radio.now() - 1.0
	goes(3.0)
	check("then somebody goes and tells him", important.sides.police.comes and important.found.is_empty())
	important.sides.police.comes = false
	game.building.live[22] = true
	goes(30.0, func() -> bool: return important.sides.police.comes and important._lines.is_empty())
	_spoke(from)
	check("they call him, and now he wants to come down", important.found.has(_her().id_of()) and important.sides.police.comes)


## A soldier meets the daughter who ran off.
func _finds_her() -> void:
	_lands_with_runs_on()
	_family(true)
	important.missing.assign([Important.DAUGHTERS[0]])
	important.sides.military.state = Important.State.CHECKED
	var from := game.records.said.size()
	var man: Soldier = squad.men[0]
	squad._go(Squad.Task.SEARCH)
	man.enter(_her().place, 420.0)
	man.mind.senses.notice(_her().id_of(), _her().place, _her().x)
	check("he may take her", squad.rescue.begin(_her(), man))
	goes(20.0, func() -> bool: return squad.rescue.has(_her()))
	goes(20.0, func() -> bool: return important.found.size() > 0 and important._lines.is_empty())
	_spoke(from)
	check("she goes with him", squad.rescue.has(_her()))
	check("and her father hears of it", important.found.has(_her().id_of()))


func _calls_in() -> void:
	_lands_with_runs_on()
	_family(true)
	var from := game.records.said.size()
	check("the soldiers answer his call", important.family_calls(_father()) == "military" and important.sides.military.comes and important.sides.military.urgent)
	goes(40.0, func() -> bool: return important._lines.is_empty())
	_police_alone()
	RoomCalls.intercom_in(game.place_called(post)).broken = false
	check("without soldiers the police answer", important.family_calls(_father()) == "police" and important.sides.police.comes)
	goes(40.0, func() -> bool: return important._lines.is_empty())
	for one: Officer in _cops():
		one.enter(Building.place("hall_20_south"), 400.0)
	check("and with nobody at the base nobody does", important.family_calls(_father()) == "")
	_spoke(from)


func _tells() -> void:
	_lands_with_runs_on()
	_family()
	radio.stage = PoliceRadio.Stage.WORKS
	radio.has_contact = true
	radio._talks_at = INF
	radio._air.clear()
	important.sides.police.state = Important.State.ALIVE
	important.sides.military.next_at = INF
	var from := game.records.said.size()
	goes(20.0, func() -> bool: return important.sides.military.comes)
	goes(15.0)
	_spoke(from)
	check("the soldiers hear from the police that they live", important.sides.military.comes and not important.sides.police.comes)


func _stored() -> void:
	_family(true)
	important._is_to_come(Important.ARMY, true)
	important.missing.assign([Important.DAUGHTERS[0]])
	var kept: Dictionary = str_to_var(var_to_str(important.to_save()))
	var other := Important.new(game)
	other.from_save(kept)
	check("it is kept", other.sides.military.comes and other.missing == [Important.DAUGHTERS[0]])


## The survivor asks a cop and a soldier.
func _asked() -> void:
	_family()
	for one: Soldier in [first, squad.called("james"), squad.called("conner")]:
		var talk := Dialogue.new(PoliceTalk.FACE if one is Officer else SoldierTalk.JAMES if one.look == "james" else SoldierTalk.CONNER, one)
		var nodes: Dictionary = talk.data.nodes if "data" in talk else {}
		print("      ", one.surname(), " ", one.words().get("vance", "-"), " ", nodes.size())
		check("%s can say whom they look for" % one.surname(), one.looks_for_vance() and one.words().get("vance", "") != "")
	for about: Array in ServiceTalk.MILITARY + ServiceTalk.POLICE:
		if "looks_for_vance" in about[1]:
			check("somebody else may talk with them about him", ServiceTalk.holds(game, _nobody_special(), first, "looks_for_vance"))
			break


func _nobody_special() -> Folk:
	for one: Folk in alife.alive():
		if one is Civilian and not one is Officer and not Important.is_family(one):
			return one
	return third
