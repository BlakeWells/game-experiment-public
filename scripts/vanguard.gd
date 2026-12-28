class_name Vanguard
extends RefCounted
## The two who go straight down to the police (`game.squad.vanguard`). When a team of four lands because the police called over
## the radio, Hayes and Cole do not wait until floor 26 is secured: they run down to the checkpoint on floor 20 and report from
## every floor. Rynn and Wells do what a team of two always does. Everybody else in this team is in `Squad.men`, and whoever is
## in here is not, so nothing that is planned up there moves these two. The police said themselves where they are.
##
## Down there they stand guard until all of the police are ready, and lead them up, see Withdrawal. They come back without them
## before the helicopter leaves, when they have nothing left to eat, drink or shoot, or when nobody is left up there. Then they
## are part of `Squad.men` again. When one of them dies, the
## other one goes on if the police are nearer than the camp. With fewer than four who land all of them stay together.

enum Stage {DOWN, AT_DOOR, HOLDS, BACK, LEADS}

## Seconds on the roof before they set out, and between two shots at a way that they did not find.
const SETS_OUT := 3.0
const SLOWLY_FOR := 20.0
## So far behind the first one the second one runs, in the same place.
const GAP := 58.0
## Seconds that they wait at the door of the police until they call again, and until they give up on them.
const CALLS_AGAIN := 45.0
const GIVES_UP := 240.0
## Where they stand guard down there, counted from where the police live, and hours in which each of them sleeps.
const POSTS := [-90.0, 90.0]
const SLEEPS := [[2.0, 7.0], [21.0, 2.0]]
## Hours before the helicopter packs up that they start on their way back.
const COMES_BEFORE := 1.0
## Hours that they need for the way while nobody watches.
const TAKES := 0.75
## Hours that the helicopter waits for them once everybody else is on board.
const WAITED_FOR := 2.0
## Seconds without a shot after which a fight is over, and between two words to the survivor.
const CALMS_AFTER := 4.0
const SPEAKS_AGAIN := 90.0
## Seconds until somebody up there answers.
const ANSWERS_IN := 3.0
## From this floor down the police are nearer than the camp.
const NEARER_FROM := 22

const GOES := "\"Cole, on me. We go straight down to NYPD. Rynn, Wells, the floors are yours.\""
const GOES_BACK := "\"Copy. Call in every floor.\""
const TELLS_POLICE := "\"NYPD, Bataan team. Four of us on your roof. Two are coming straight down to you.\""
const POLICE_COPY := ["Copy, Bataan. North hall, floor 20. We hold fire.", "Copy. Checkpoint, floor 20. Hurry."]
const PASSES := ["\"{me}. On {floor}. No contact. Moving.\"", "\"{me}. Floor {floor}. Clear so far. Going down.\"", "\"{me}. Passing {floor}. Still quiet.\""]
const COPIES := ["\"Copy, {me}.\"", "\"Copy. Keep moving.\"", "\"Solid copy.\""]
const NEXT := "\"NYPD, Bataan. We're on 21. Next floor is yours. Hold your fire.\""
const CONTACT := "\"Contact on {floor}! Engaging!\""
const BROKEN_OFF := "\"{me}. Contact broken on {floor}. We keep going.\""
const LINKED := "\"{me}. We're with NYPD. Floor 20 is holding. We stay with them.\""
const NOBODY := "\"{me}. No answer from NYPD on 20. We come back up.\""
const NO_WAY := "\"{me}. No way down past {floor}. We come back up and try again later.\""
const LOST := "\"{other} is dead. {me}, going on alone.\""
const LOST_BACK := "\"{other} is dead. {me}, coming back up.\""
const RUNS_LOW := "\"{me}. We're low on supplies. Coming up.\""
const COMES_UP := "\"{me}. Copy. We're on our way up. Don't leave without us.\""
const JOINS := "\"{me}. Back with you.\""
const TO_SURVIVOR := ["\"Get inside and lock the door. The other team is upstairs, they'll find you.\"", "\"We can't stop. Two of us are upstairs with a medic. Stay inside.\""]

var men: Array[Soldier] = []
var stage := Stage.DOWN
## The lowest floor they have reported from.
var reported := 27
var _for := 0.0
var _slow := 0.0
var _calls_in := 0.0
var _on_way := 0.0
var _fought := INF
var _says_in := 0.0
var _waited_since := -1.0
var _held: Soldier
var _dies := false
## What is still to be answered: [[look, line, seconds], ...].
var _answers := []
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


func is_on() -> bool:
	return not men.is_empty()


func has(man: Soldier) -> bool:
	return man in men


## Whoever leads them.
func first() -> Soldier:
	for man in men:
		if man.is_awake():
			return man
	return men[0] if men else null


## Only this one: nobody up there is in it.
func is_fighting() -> bool:
	return _fought < CALMS_AFTER


# --- setting out and coming back ------------------------------------------------------------------------------------------------

## Four of them are here because of the police, and the police still wait for somebody.
func can_go() -> bool:
	var radio := _game.alife.police_radio
	return men.is_empty() and _squad.men.size() >= Flight.FOR_CALL and radio.stage == PoliceRadio.Stage.WORKS and not _game.alife.ascent.has_joined and _squad.outlaw == "" and not _game.building.is_cut_off(radio.link_floor())


## Everybody but the medic and the one who walks in front of him.
func sets_out() -> void:
	men.assign(_squad.men.filter(func(man: Soldier) -> bool: return not man.look in ["james", "conner"]))
	for man in men:
		_squad.men.erase(man)
	_for = 0.0
	_slow = 0.0
	_on_way = 0.0
	_fought = INF
	_waited_since = -1.0
	_held = null
	reported = 27
	stage = Stage.DOWN
	_answers = []
	if _game.alife.police_radio.has_contact: # once more, after there was no way
		_game.alife.police_radio.sets_out()
	else:
		_game.alife.police_radio.meets_team(TELLS_POLICE, POLICE_COPY.pick_random())
	_game.event_log.note("radio", "%s go straight down to the police" % " and ".join(men.map(func(man: Soldier) -> String: return man.surname())), men[0].place)
	_calls(GOES, "james", GOES_BACK)


## The helicopter will not wait for long, or there is nothing left for them to do down there.
func recall(line := COMES_UP) -> void:
	if men.is_empty() or stage in [Stage.BACK, Stage.LEADS]:
		return
	stage = Stage.BACK
	_for = 0.0
	_slow = 0.0
	_calls(line)


## All of the police are together. From now on the first one walks ahead of them and the other one behind them, see Withdrawal.
func leads() -> void:
	if men.is_empty():
		return
	stage = Stage.LEADS
	_for = 0.0
	for man in men:
		if man.does == Soldier.Does.SLEEPS:
			man.wake(1.0)


func is_leading() -> bool:
	return stage == Stage.LEADS and is_on()


## Hours went by at once, and they are back in the camp.
func is_back() -> void:
	if is_on():
		var home := _squad._base()
		_arrive(home.place, home.x)
		joins_up()


## They belong to the others again, in the order in which these have always been.
func joins_up() -> void:
	_squad.men.assign(_squad._all.filter(func(man: Soldier) -> bool: return man in _squad.men or man in men))
	men.clear()
	_answers = []
	_waited_since = -1.0


func start_over() -> void:
	men.clear()
	_answers = []
	_held = null
	_fought = INF
	_waited_since = -1.0


## One of the two is dead.
func loses(man: Soldier) -> void:
	men.erase(man)
	if _held == man:
		_held = null
	if men.is_empty() or stage in [Stage.BACK, Stage.LEADS]:
		return
	var goes_on := stage != Stage.DOWN or _game.building.floor_of(men[0].place) <= NEARER_FROM
	_calls((LOST if goes_on else LOST_BACK).replace("{other}", man.surname()))
	if not goes_on:
		stage = Stage.BACK


## Everybody else is on board. True while it is still worth waiting for them.
func is_waited_for() -> bool:
	if men.is_empty():
		return false
	var now := _game.traces.now()
	if _waited_since < 0.0:
		_waited_since = now
	recall()
	if now < _waited_since + WAITED_FOR:
		return true
	for man in men: # they made it while nobody was looking, or the helicopter would stand there for ever
		if man.is_shown():
			return true
	_arrive(Squad.ROOF, _squad.door_x() - 60.0)
	joins_up()
	return true


# --- every frame ------------------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_answer(delta)
	if men.is_empty():
		return
	_for += delta
	_slow = maxf(0.0, _slow - delta)
	_says_in = maxf(0.0, _says_in - delta)
	if _fights(delta):
		return
	if _squad._packs or _squad.task == Squad.Task.BOARD or _squad._is_time_to_go(Squad.PACKS_UP + COMES_BEFORE):
		recall()
	for man in men:
		if man.is_talking():
			man.start(Soldier.Does.STANDS)
			man.look_at_survivor()
			return
	if men.any(func(man: Soldier) -> bool: return man.is_out() and man.does in [Soldier.Does.DOWN, Soldier.Does.FALLS]): # not without him
		for man in men:
			if man.is_awake() and not man.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS]:
				man.start(Soldier.Does.GUARDS)
		return
	_meets_survivor()
	match stage:
		Stage.DOWN: _goes_down(delta)
		Stage.AT_DOOR: _waits_at_door()
		Stage.HOLDS: _holds(delta)
		Stage.BACK: _goes_back(delta)
		Stage.LEADS: _leads_up(delta)


func _goes_down(delta: float) -> void:
	if _for < SETS_OUT:
		return
	_reports()
	if _game.alife.ascent.has_joined: # one of them came out to them
		_links()
		return
	var at := _door_of_police()
	var lead := first()
	if not _all_go(at[0], at[1], delta):
		return
	if lead.place != at[0]:
		_calls(NO_WAY)
		stage = Stage.BACK
		return
	stage = Stage.AT_DOOR
	_for = 0.0
	_calls_in = CALLS_AGAIN
	lead.start(Soldier.Does.LISTENS)
	_squad._say(RadioTalk.ARRIVED, lead)


func _door_of_police() -> Array:
	var home := Building.place(_game.alife.ascent.home())
	return [home, _game.building.width(home) / 2.0]


func _waits_at_door() -> void:
	if _game.alife.ascent.has_joined:
		_links()
		return
	for man in men:
		if not man.does in [Soldier.Does.LISTENS, Soldier.Does.GUARDS]:
			man.start(Soldier.Does.LISTENS if man == first() else Soldier.Does.GUARDS)
	if _for > GIVES_UP and not _game.alife.police_radio.comes_out():
		recall(NOBODY)
	elif _for > _calls_in:
		_calls_in = _for + CALLS_AGAIN
		_squad._say(RadioTalk.ARRIVED, first())


func _links() -> void:
	stage = Stage.HOLDS
	_for = 0.0
	_calls(LINKED, "james", COPIES.pick_random())


## One to each side. They eat and drink what they brought along, and sleep one after the other.
func _holds(delta: float) -> void:
	var at := _door_of_police()
	for i in men.size():
		var man := men[i]
		if man.does in [Soldier.Does.EATS, Soldier.Does.DRINKS, Soldier.Does.LANDS, Soldier.Does.FLINCHES, Soldier.Does.RELOADS]:
			continue
		if _is_out_of(man, "water", "water") or _is_out_of(man, "food", "rations") or man.out_of_ammo():
			recall(RUNS_LOW)
			return
		if man.place != at[0]:
			_squad._travel(man, at[0], at[1] + POSTS[i], Soldier.WALKS, delta)
			continue
		if man.does != Soldier.Does.SLEEPS and man.needs.levels.water < Person.EATS_BELOW:
			man.start(Soldier.Does.DRINKS)
			continue
		if man.does != Soldier.Does.SLEEPS and man.needs.levels.food < Person.EATS_BELOW:
			man.start(Soldier.Does.EATS)
			continue
		if not man.walk_to(_squad.free_spot(man, at[1] + POSTS[i]), Soldier.WALKS, delta):
			continue
		if men.size() > 1 and Person.is_in(SLEEPS[i], _game.clock.hour):
			man.start(Soldier.Does.SLEEPS)
		elif man.does != Soldier.Does.GUARDS:
			man.start(Soldier.Does.GUARDS)
			man.facing = signf(POSTS[i])


func _is_out_of(man: Soldier, what: String, kept: String) -> bool:
	return man.needs.levels[what] < Person.EATS_BELOW and man.kit.get(kept, 0) <= 0


func _goes_back(delta: float) -> void:
	var goes_up := _squad._packs or _squad.task in [Squad.Task.BOARD, Squad.Task.POST, Squad.Task.ALONE] or not _game.building.camp
	var to := {place = Squad.ROOF, x = _squad.door_x() - 60.0} if goes_up else _squad.camp()
	if not _all_go(to.place, to.x, delta):
		return
	if first().place == to.place:
		_calls(JOINS)
		joins_up()
	else: # shut in: they wait for the others to open it, or for a rope
		for man in men:
			man.start(Soldier.Does.GUARDS)


## No faster than those behind him, and he waits at every corner until he has them all. The other one is the last.
func _leads_up(delta: float) -> void:
	var withdrawal := _game.alife.withdrawal
	var lead := first()
	if not withdrawal.is_moving(): # they are there, or on their own
		stage = Stage.BACK
		return
	if lead == null:
		return
	var camp := _squad.camp()
	for man in men:
		if man.is_awake() and not man.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS] and _game.dangers.works(man, delta):
			return
	if lead.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS] or not withdrawal.waits_for_them(lead, delta):
		_squad._travel(lead, camp.place, camp.x, Soldier.HURRIES, delta)
	elif lead.does != Soldier.Does.GUARDS:
		lead.start(Soldier.Does.GUARDS)
		lead.facing = -lead.facing
	for man in men:
		if man == lead or not man.is_awake() or man.does in [Soldier.Does.RELOADS, Soldier.Does.HELD]:
			continue
		var near := withdrawal.escorted().filter(func(one: Folk) -> bool: return one.is_fit() and one.place == man.place)
		if man.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS] or near.is_empty() and man.place != lead.place:
			_squad._travel(man, lead.place, lead.x, Soldier.HURRIES, delta)
			continue
		var side := -1.0 if lead.place != man.place or lead.x >= man.x else 1.0
		var last := lead.x
		for one: Folk in near:
			last = minf(last, one.x) if side < 0.0 else maxf(last, one.x)
		if lead.place != man.place or absf(man.x - last) <= GAP + 24.0: # they still go through there
			if man.does != Soldier.Does.GUARDS:
				man.start(Soldier.Does.GUARDS)
		else:
			_squad._travel(man, man.place, last + side * GAP, Soldier.HURRIES, delta)


## The first one runs, and the other one is right behind him. True once both are there, or when there is no way.
func _all_go(place: String, x: float, delta: float) -> bool:
	var lead := first()
	if lead == null:
		return false
	for man in men:
		if man.is_awake() and not man.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS] and _game.dangers.works(man, delta): # a plank over live water
			return false
	var there := lead.place == place and absf(lead.x - x) < 4.0
	if not there and _moves(lead, place, x, delta):
		if lead.place == place:
			there = true
		elif _slow <= 0.0: # whoever runs does not look at what could be opened
			_slow = SLOWLY_FOR
		else:
			return true
	for man in men:
		if man == lead or not man.is_awake():
			continue
		if man.place != lead.place:
			there = false
			if lead.does == Soldier.Does.CLIMBS: # one after the other
				man.start(Soldier.Does.GUARDS)
			else:
				_moves(man, lead.place, lead.x, delta)
		elif lead.does == Soldier.Does.CLIMBS:
			man.start(Soldier.Does.GUARDS)
		elif absf(man.x - lead.x) > GAP + (6.0 if man.does == Soldier.Does.WALKS else 24.0):
			_moves(man, lead.place, lead.x + signf(man.x - lead.x) * GAP, delta)
		elif man.does in [Soldier.Does.WALKS, Soldier.Does.STANDS] and lead.does != Soldier.Does.WALKS:
			man.start(Soldier.Does.GUARDS)
	return there


func _moves(man: Soldier, place: String, x: float, delta: float) -> bool:
	if man.does in [Soldier.Does.RELOADS, Soldier.Does.HELD]:
		return false
	return _squad._travel(man, place, x, Soldier.HURRIES if _slow > 0.0 else Soldier.RUNS, delta)


# --- what gets in their way ------------------------------------------------------------------------------------------------------

## They stand and shoot at it as long as they see it. True while that goes on.
func _fights(delta: float) -> bool:
	var was := is_fighting()
	_fought += delta
	_grip()
	var shoots := false
	for man in men:
		if not man.is_awake() or man.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS]:
			continue
		if man.does == Soldier.Does.SLEEPS:
			continue
		if _squad._sees_it(man):
			_squad._fire_at_it(man)
			shoots = true
		elif _squad.outlaw != "" and _squad._sees_survivor(man):
			shoots = true
			man.look_at_survivor()
			if not man.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS]:
				man.start(Soldier.Does.AIMS)
			elif man.is_ready() and man._for > 0.5 and man.fire():
				_squad._shoot_at_survivor(man)
	if shoots or _held:
		_fought = 0.0
		if not was:
			_calls(CONTACT)
			for man in men: # the other one turns round
				if man.does == Soldier.Does.SLEEPS:
					man.wake(1.0)
				if man.is_awake() and man.place == _game.mimic.place and man.mind.senses.last_known(Mind.IT).is_empty() and _squad._sees_it(first()):
					_squad.senses.of(man).be_told(SoldierSenses.IT, _game.mimic.place, _game.mimic.x)
		return true
	if is_fighting(): # guns up for a moment longer
		for man in men:
			if man.is_awake() and man.does in [Soldier.Does.WALKS, Soldier.Does.STANDS, Soldier.Does.GUARDS]:
				man.start(Soldier.Does.AIMS)
		return true
	if was:
		for man in men:
			if man.does == Soldier.Does.AIMS:
				man.start(Soldier.Does.STANDS)
		_calls(BROKEN_OFF)
	return false


## Alife.soldiers_fight has somebody else in front of him.
func shoots_at_others() -> void:
	if not is_fighting():
		_calls(CONTACT)
	_fought = 0.0


## It has hold of one of them, see Squad._mind_grip.
func _grip() -> void:
	var mimic := _game.mimic
	if _held:
		if _held._for < Squad.HELD_FOR:
			return
		var man := _held
		var other := _mate(man)
		_held = null
		_squad._shoot(other if other else man)
		if _dies:
			_squad._lose(man, mimic)
			return
		mimic.be_flashed(Squad.SHOT_OFF)
		man.mind.trauma.was_held(man.place)
		man.start(Soldier.Does.STANDS)
		man.be_struck(mimic.x)
		return
	if mimic.state != Mimic.State.PURSUE:
		return
	for man in men:
		if man.is_awake() and man.does != Soldier.Does.FLINCHES and man.place == mimic.place and absf(man.x - mimic.x) < Squad.GRABS:
			_held = man
			_squad.senses.of(man).be_told(SoldierSenses.IT, mimic.place, mimic.x, 1.0)
			_dies = randf() < minf(1.0, Cast.of(man.look, "killed_later" if _squad._has_learned() else "killed") * (1.0 if _mate(man) else Squad.ALONE_IS_WORSE))
			man.start(Soldier.Does.HELD)
			man.be_hurt(0.3)
			mimic.hold_somebody(Squad.HELD_FOR + 0.2)
			_game.sounds.play_from(man.place, "mimic_hunts", _game, man.x, 0.8)
			return


## The other one, if he is up and beside him.
func _mate(man: Soldier) -> Soldier:
	for other in men:
		if other != man and other.is_awake() and other.place == man.place:
			return other
	return null


func _meets_survivor() -> void:
	if _says_in > 0.0 or stage == Stage.HOLDS or _game.survivor.is_hiding() or Conversation.current(_game):
		return
	for man in men:
		if man.is_awake() and _squad._sees_survivor(man):
			_says_in = SPEAKS_AGAIN
			_squad._say(TO_SURVIVOR.pick_random(), man)
			return


# --- over the radio ---------------------------------------------------------------------------------------------------------------

## Once from each floor on the way down.
func _reports() -> void:
	var lead := first()
	var floor_now := _game.building.floor_of(lead.place)
	if lead.place == Squad.ROOF or floor_now >= reported or lead.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS]:
		return
	reported = floor_now
	if floor_now > _game.alife.police_radio.link_floor():
		_calls(PASSES.pick_random(), "james", COPIES.pick_random())
	if floor_now == _game.alife.police_radio.link_floor() + 1:
		_game.alife.police_radio.adds(NEXT.replace("21", str(floor_now)), "Copy. We see you, we hold fire.")


## `who` answers some seconds later, or the other one up there when that one cannot.
func _calls(line: String, who := "james", answer := "") -> void:
	var lead := first()
	if lead == null:
		return
	_squad._say(_fill(line), lead, "all")
	if answer:
		_answers.append([who, _fill(answer), Speech.how_long(line) + ANSWERS_IN])


func _fill(line: String) -> String:
	return line.replace("{me}", first().surname()).replace("{floor}", str(_game.building.floor_of(first().place)))


func _answer(delta: float) -> void:
	if _answers.is_empty():
		return
	_answers[0][2] -= delta
	if _answers[0][2] > 0.0:
		return
	var next: Array = _answers.pop_front()
	var man := _squad.called(next[0])
	if man == null or not man.has_hand_free():
		man = _squad.leader() if _squad.men else null
	var lead := first()
	if man and lead and man.has_hand_free() and _squad.radio.hears(man, lead):
		_squad._say(next[1], man, lead.look)


## For the console and the pages about people: [what, why].
func words(man: Soldier) -> Array:
	if is_fighting():
		return ["Fighting", "Something got in their way"]
	match stage:
		Stage.DOWN: return ["Climbing the rope" if man.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS] else "Going straight down to the police", "They called for help over the radio"]
		Stage.AT_DOOR: return ["Waiting at the door of the police", "They called for help over the radio"]
		Stage.HOLDS: return ["Standing guard with the police", "Until the helicopter leaves, or supplies run out"]
	if stage == Stage.LEADS:
		return ["Leading the police up", "They fly out with the helicopter"]
	return ["Going back to the others", "The helicopter leaves, or there is nothing left to do down there"]


# --- hours at once, and keeping it -------------------------------------------------------------------------------------------------

func skip(hours: float) -> void:
	_answers = []
	if men.is_empty():
		return
	_fought = INF
	_held = null
	for man in men:
		if man.does == Soldier.Does.DOWN:
			man.comes_to = 0.0
		man.start(Soldier.Does.STANDS)
		man.pass_time(hours)
		man.have_meals()
	if stage != Stage.BACK and (_squad._packs or _squad._is_time_to_go(Squad.PACKS_UP + COMES_BEFORE)):
		stage = Stage.BACK
	_on_way += hours
	if _on_way < TAKES:
		return
	match stage:
		Stage.DOWN, Stage.AT_DOOR:
			var at := _door_of_police()
			if _game.building.is_cut_off(_game.building.floor_of(at[0])):
				return
			_arrive(at[0], at[1])
			_game.alife.ascent.joins()
			stage = Stage.HOLDS
			reported = _game.building.floor_of(at[0])
		Stage.BACK:
			var home := _squad._base()
			_arrive(home.place, home.x)
			joins_up()


func _arrive(place: String, x: float) -> void:
	for i in men.size():
		men[i].enter(place, x + POSTS[i] * 0.5)
		men[i].start(Soldier.Does.STANDS)


func to_save() -> Dictionary:
	return {men = men.map(func(man: Soldier) -> String: return man.look), stage = stage, reported = reported}


func from_save(kept: Dictionary) -> void:
	start_over()
	men.assign(_squad._all.filter(func(man: Soldier) -> bool: return man.look in kept.get("men", []) and man.is_out()))
	stage = kept.get("stage", Stage.DOWN)
	reported = kept.get("reported", 27)
	_for = SETS_OUT
	_on_way = 0.0
