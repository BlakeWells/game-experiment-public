class_name Yelling
extends RefCounted
## The survivor yells to be found (Q, `game.yelling`). It is the loudest thing a voice can do: soldiers and officers who hear it
## call back, and now and then somebody goes to look. Whoever yells again after that answers them, and then most of them come.
## The Mimic hears it through several floors, see Loudness.YELL.
##
## Everybody goes by their own ears. They come to where the voice was, not to where the survivor is by now, and only as far as
## the door of a flat. Residents hear a noise like any other, see Alife.noise.
##
## While the survivor aims at somebody it is meant for them, just as loud: see Shouts.

## Just below a shot.
const LOUD := 1.9
const EVERY := 2.5
## Seconds until they call back, and between two groups that do.
const ANSWERS_IN := Vector2(0.9, 1.8)
const NEXT_ONE := 1.6
## How likely they come after the first yell and after an answer. Whoever knows that it can sound like anybody trusts no voice.
const COMES := 0.35
const COMES_TO_ANSWER := 0.85
const DOUBTS := 0.2
## So long they wait for an answer, and so long the survivor remembers that somebody called.
const LISTENS := 40.0
## They are not sure of the spot: a share of the way along the same hall, and pixels on another floor.
const OFF := 0.12
const OFF_ELSEWHERE := 140.0
## They have got there, or have the survivor before them. After so many seconds they have given up.
const THERE := 90.0
const MEETS := 420.0
const GIVES_UP := 150.0
## How long a soldier stands there for whoever called him.
const STAYS := 8.0

const CALLS := ["Hello! Is anybody there?!", "Hey! Can anybody hear me?!", "Is anyone out there?! Hello!", "Somebody! I'm over here!"]
const REPLIES := ["Here! I'm over here! Floor %d!", "Yes! I hear you! I'm on %d! Over here!", "I'm a resident! Floor %d! Please come!"]

const POLICE := ["NYPD! Who's yelling?! Where are you?!", "Police! We hear you! Say something!", "NYPD! Call out again! Where are you?!"]
const POLICE_COMES := ["NYPD! Stay where you are! We're coming to you!", "Police! We hear you! Don't move! We're coming!"]
const POLICE_STAYS := ["NYPD! We can't leave! You have to come to us!", "Police! We hear you! We can't get to you! Come to us!"]
const POLICE_SEES := ["I'm right here. Stop yelling.", "I see you. Keep it down, it hears that."]
const POLICE_LOOKS := ["NYPD! Somebody called out here! Where are you?!", "Police! You yelled?! Show yourself!"]
const SOLDIERS := ["\"%s! Who's out there?! Sound off!\"", "\"%s! We hear you! Call out again!\"", "\"%s! Identify yourself! Where are you?!\""]
const SOLDIERS_COME := ["\"%s! Stay where you are! I'm coming to you!\"", "\"%s! Copy! Hold your position! On my way!\""]
const SOLDIERS_STAY := ["\"%s! We hear you! We can't move right now! Come to us!\"", "\"%s! We're tied up here! Come to our position!\""]
const SOLDIERS_SEE := ["\"I see you. Keep your voice down.\"", "\"Right here. Quiet. It hears that.\""]
const SOLDIERS_MEET := ["\"You called. What do you need?\"", "\"The whole building heard that. What's wrong?\"", "\"Here. Are you hurt? And stop yelling.\""]

var _game: Game
var _rests := 0.0
## Who is about to call back: {key, who, in, comes, how}.
var _answers := []
## By group, "army" or the name of a band: {at, place, x, called, comes, who}.
var heard := {}
var _time := 0.0
var _heard_back := -INF


func _init(game: Game) -> void:
	_game = game


func can_yell() -> bool:
	return _rests <= 0.0 and is_free()


## Nothing keeps the survivor from it, whatever was yelled just now.
func is_free() -> bool:
	return Conversation.current(_game) == null and not _game._travelling and not _game._dying and not _game.is_seized() and not _game.watching_someone()


## Whether somebody has called back who still waits for a word.
func is_answer() -> bool:
	return _time - _heard_back < LISTENS


func yell() -> void:
	if not can_yell():
		return
	var shouts := _game.alife.shouts
	var at_whom := shouts.target()
	_rests = EVERY if at_whom == null else Shouts.EVERY
	_game.hail.drop()
	if at_whom:
		var order := shouts.order_for(at_whom)
		_game.speech.say_mine(shouts.words_for(order))
		shouts.tells(at_whom, order)
	else:
		_game.speech.say_mine((CopTalk.YELLS_BACK if CopTalk.is_on() else REPLIES).pick_random() % _game.building.called_floor(where()[0]) if is_answer() else (CopTalk.YELLS if CopTalk.is_on() else CALLS).pick_random())
		_heard_back = -INF
	_is_heard(at_whom)


## One of the choices in OrdersMenu, at somebody.
func yell_at(one: Object, what: String) -> void:
	if not can_yell() or not is_instance_valid(one):
		return
	_rests = Shouts.EVERY
	_game.hail.drop()
	var shouts := _game.alife.shouts
	match what:
		"away", "down":
			var order := Shouts.Order.HOME if what == "away" else Shouts.Order.DOWN
			_game.speech.say_mine(shouts.words_for(order, Shouts.is_down(one)))
			shouts.tells(one, order)
		_:
			_game.speech.say_mine(_game.alife.arrests.words_for_yell(what, one))
			_game.alife.arrests.tells(what, one as Person)
	_is_heard(one)


func _is_heard(at_whom: Object) -> void:
	var at := where()
	var loud := maxf(0.0, LOUD - _game.covered)
	_game.show_sound(_game.survivor.position, LOUD)
	_game.noise_meter.add(LOUD)
	_game.mimic.hear(at[0], at[1], loud, true, "player")
	if not (at_whom is Officer or at_whom is Soldier and not at_whom is Folk): # they have their own answer to that
		_soldiers_hear(at[0], at[1], loud)
		_officers_hear(at[0], at[1], loud, at_whom != null and _game.alife.holding.is_colleague())
	_game.alife.noise(at[0], at[1], loud, _game.survivor, false, "yells")


## From a balcony it goes back into the flat behind it.
func where() -> Array:
	var here := _game.level.scene_file_path
	if _game.building.knows(here):
		return [here, _game.survivor.world_x]
	return [Building.place(_game.balcony_of), _game.balcony_door().position.x]


# --- who hears it -------------------------------------------------------------------------------------------------------

func _soldiers_hear(place: String, x: float, loud: float) -> void:
	var squad := _game.squad
	if not squad.is_out():
		return
	var first: Soldier
	for man: Soldier in squad.men:
		if not man.is_awake() or not squad.senses.hears(man, place, x, loud):
			continue
		if squad.task == Squad.Task.HOSTILE:
			squad.hear_somebody(man, place, x, x)
			return
		if first == null or man == squad.leads.follower(): # he is the one who would go
			first = man
	if first == null or not squad.task in [Squad.Task.SEARCH, Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.POST] or squad.is_wary() or squad.men.any(func(man: Soldier) -> bool: return man.is_talking()):
		return
	if first.does == Soldier.Does.SLEEPS:
		first.start(Soldier.Does.STANDS)
	_turns(first, place, x)
	squad._stop_for_noise()
	_hears("army", first, place, x, squad.senses.sees_person(first), func(at: Dictionary) -> bool: return _soldier_goes(at))


## `is_order`: one of their own tells somebody what to do. Whoever stands there does not take it for a cry for help.
func _officers_hear(place: String, x: float, loud: float, is_order := false) -> void:
	for band: Band in _game.alife.bands:
		if band.fit().is_empty() or not band.leader() is Officer or band.wants in [Band.Wants.FIGHT, Band.Wants.FLEE, Band.Wants.HIDE]:
			continue
		for one: Folk in band.fit():
			var asleep := one.does == Soldier.Does.SLEEPS
			if not one.is_out() or is_order and one.place == place and not asleep or not one.mind.senses.hears(place, x, loud, asleep):
				continue
			if one.is_talking() or one.is_in_fight():
				break
			band._looked[Alife.SOMEBODY] = _game.traces.now() # what they do about it is decided here, and not by Band._decide
			if asleep:
				one.start(Soldier.Does.STANDS)
			if not one.is_busy():
				_turns(one, place, x)
			_hears(band.id, one, place, x, one.mind.senses.has("player"), func(at: Dictionary) -> bool: return _officers_go(band, at))
			break


func _turns(one: Soldier, place: String, x: float) -> void:
	if one.does in [Soldier.Does.STANDS, Soldier.Does.GUARDS, Soldier.Does.LISTENS]:
		var from: float = _game.building.carry(place, x, LOUD, one.place, one.x)[1]
		one.facing = 1.0 if from > one.x else -1.0


## What they make of it. `goes` sets them off and says whether they can.
func _hears(key: String, who: Soldier, place: String, x: float, sees: bool, goes: Callable) -> void:
	var before: Dictionary = heard.get(key, {})
	var again: bool = before.get("called", false) and _time - before.at < LISTENS
	var about := x + (randf_range(-OFF, OFF) * absf(x - who.x) if place == who.place else randf_range(-OFF_ELSEWHERE, OFF_ELSEWHERE))
	var at := {place = place, x = clampf(about, 40.0, _game.building.width(place) - 40.0), at = _time, called = false, comes = false, who = who}
	heard[key] = at
	_answers = _answers.filter(func(one: Dictionary) -> bool: return one.key != key)
	var how := "sees"
	if not sees:
		var likely := (COMES_TO_ANSWER if again else COMES) - (DOUBTS if who.mind.knows_that("faces") else 0.0)
		how = "comes" if before.get("comes", false) or randf() < likely else ("asks" if not again else "stays")
	_answers.append({key = key, who = who, how = how, goes = goes, "in" = randf_range(ANSWERS_IN.x, ANSWERS_IN.y) + NEXT_ONE * _answers.size()})


# --- what they do about it ----------------------------------------------------------------------------------------------

func update(delta: float) -> void:
	_rests -= delta
	_time += delta
	for one: Dictionary in _answers.duplicate():
		one["in"] -= delta
		if one["in"] <= 0.0:
			_answers.erase(one)
			_answer(one)
	for key: String in heard.keys():
		var at: Dictionary = heard[key]
		if not is_instance_valid(at.who) or _time - at.at > (GIVES_UP if at.comes else LISTENS):
			heard.erase(key)
		elif at.comes:
			_arrives(key, at)


func _answer(one: Dictionary) -> void:
	var who: Soldier = one.who if is_instance_valid(one.who) else null
	if who == null or not who.is_awake() or not who.is_out() or who.is_talking() or who.is_in_fight():
		heard.erase(one.key)
		return
	var at: Dictionary = heard[one.key]
	at.at = _time
	at.called = true
	if one.how == "comes":
		at.comes = one.goes.call(at)
		if not at.comes:
			one.how = "stays"
	if who is Officer:
		_calls(who, {asks = POLICE, comes = POLICE_COMES, stays = POLICE_STAYS, sees = POLICE_SEES}[one.how].pick_random(), one.how != "sees")
		if one.how == "sees":
			_game.alife.greetings.comes_to_me(who)
			heard.erase(one.key)
		return
	var line: String = {asks = SOLDIERS, comes = SOLDIERS_COME, stays = SOLDIERS_STAY, sees = SOLDIERS_SEE}[one.how].pick_random()
	_calls(who, line % SoldierTalk.SERVICE[who.surname()] if "%s" in line else line, one.how != "sees")


## At the top of their voice, or as one talks to somebody right there.
func _calls(who: Soldier, line: String, is_loud := true) -> void:
	var loud := Speech.SHOUT + 0.1 if is_loud else Speech.TALK
	if who is Officer:
		_game.speech.say(line, who, loud)
	else:
		_game.squad._shout(line, who, "", loud)
	if is_loud and _game.speech.reaches(who.place, who.x, maxf(loud, Voice.REACH[Loudness.Kind.LOUDEST]))[0] > Speech.MURMUR:
		_heard_back = _time


## Only as far as the door: whoever yells in there can open it. [place, x], or [] when nobody could say where that is.
func _goal(at: Dictionary, from: String) -> Array:
	if at.place == from:
		return [at.place, at.x]
	if Building.is_duct(at.place) or Building.is_outside(at.place):
		return []
	var home := Building.home_of(Building.short(at.place))
	if Building.ROOMS.has(home) and Building.home_of(Building.short(from)) != home:
		return [Building.place(Building.ROOMS[home][1]), Building.ROOMS[home][2]]
	return [at.place, at.x]


func _soldier_goes(at: Dictionary) -> bool:
	var squad := _game.squad
	var man := squad.leads.follower()
	var to := _goal(at, man.place) if man else []
	if to.is_empty():
		return false
	at.goal = to
	if man == at.who and squad.leads.go_to(to[0], to[1], "noise", "person"):
		return true
	if squad.sweep.goes_to_voice(to[0], to[1]):
		at.who = squad.sweep.scout()
		return true
	return false


func _officers_go(band: Band, at: Dictionary) -> bool:
	var to := _goal(at, band.leader().place)
	if not sends_officers(band, to):
		return false
	at.goal = to
	at.who = band.leader()
	return true


## They go there and look, if nothing else holds them. For one of their own (`far`) as far as there is a way.
func sends_officers(band: Band, to: Array, far := false) -> bool:
	var first := band.leader()
	var life := band.living
	if to.is_empty() or band.wants in [Band.Wants.FIGHT, Band.Wants.FLEE, Band.Wants.HIDE] or first.mind.sure_of(Mind.IT) > 0.35:
		return false
	if life is Duty and ((life as Duty).keeps_in() or not far and not (life as Duty).is_in_reach(to[0])) or life and life.is_shut_in():
		return false
	if _game.alife.partners.has(first) or _game.alife.custody.led(band) or life and life.job.get("deed", "") in ["escort", "signal", "guard_flight"] or not band._can_reach(to[0], to[1]):
		return false
	if life:
		life.stop()
	band.want(Band.Wants.LOOK, to)
	return true


## They are where the voice was, or see somebody on the way there.
func _arrives(key: String, at: Dictionary) -> void:
	var who: Soldier = at.who
	if not who.is_awake() or who.is_talking():
		return
	var sees: bool = who.mind.senses.has("player") if who is Officer else _game.squad.senses.sees_person(who)
	if sees and who.place == _game.level.scene_file_path and absf(who.x - _game.survivor.world_x) < MEETS:
		if who is Officer:
			_game.alife.greetings.comes_to_me(who)
		elif _game.squad.is_cleared(): # else they want to know who that is, and ask themselves
			_game.squad.leads.drop()
			_game.squad._target = []
			_game.squad._still_for = maxf(_game.squad._still_for, STAYS)
			who.start(Soldier.Does.STANDS)
			who.facing = signf(_game.survivor.world_x - who.x)
			_calls(who, SOLDIERS_MEET.pick_random(), false)
		heard.erase(key)
		return
	if who.place != at.goal[0] or absf(who.x - at.goal[1]) > THERE or at.has("looked"):
		return
	at.looked = true
	if who is Officer: # the soldiers say something like it by themselves
		_calls(who, POLICE_LOOKS.pick_random())
