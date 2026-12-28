class_name Gunpoint
extends RefCounted
## What people make of a gun in the survivor's hands, and of one that points at them (`game.alife.gunpoint`). Only whoever
## sees the survivor knows about it, see Senses.
##
## A gun in the hands is noticed once in a while: a remark, a few steps back, or a robber who thinks better of it. A gun that
## points at somebody works like a threat without a word (see Threat): they stop, and do ONE thing about it for as long as it
## goes on, by who they are. After a moment they say that they are leaving, and go, but nobody loses their home by that alone.
##
## Soldiers have GunLaw and the police have rules of their own. A convert does what a person would, in the same words, or
## that would give it away.

## The one thing they do. BACKS is both: a few steps away from a gun that is only in the hands, too. With HANDS_UP and BEGS they
## give up, and let the survivor go through their pockets, see Frisk. With CALLS they run and yell for help.
enum Way {NONE, HANDS_UP, BEGS, BACKS, RUNS, YELLS, STANDS, DRAWS, CALLS}

## Seconds until they have understood that there is a gun, the shortest and the longest, and hours until that is worth a
## remark again.
const NOTICES := Vector2(0.4, 0.9)
const REMARKS_EVERY := 0.5
## Seconds they stop and look at it, and go backwards when it scares them.
const LOOKS := 1.3
const STEPS_BACK := 1.6
## They keep out of its way only so far.
const SCARES_FROM := 240.0
## Seconds between two remarks, whoever makes them.
const ONE_BY_ONE := 1.4
## Seconds until somebody has understood that it points at them, and until it is over once it does not any more.
const UNDERSTANDS := 0.3
const OVER_AFTER := 2.5
## Pixels beside the body that still look like it.
const MISSES := 9.0
## Seconds after which they go away by themselves, and hours that they keep away from the place.
const GOES_AFTER := 3.2
const KEEPS_AWAY := 12.0
## With less nerve than this they beg, and with less than BRAVE they put their hands up, or run when they are further away than
## RUNS_FROM. The brave run and yell for help, with more temper than HOT they stay and yell at the gun. With a knife the brave
## come at whoever is nearer than CHARGES_FROM.
const TIMID := 0.36
const BRAVE := 0.55
const RUNS_FROM := 180.0
const HOT := 0.62
const CHARGES_FROM := 230.0
## Whoever has given up stays like that for so many seconds after the gun has gone down, as long as it is in the hands near them.
const GIVES_UP_FOR := 9.0
## They have been held up for so many seconds: then they get away as soon as they can.
const HAD_ENOUGH := 1.5
const HELP_LOUD := 1.3
## Hours for which a robber without a gun remembers who has one.
const REMEMBERS := 8.0
## How near the Mimic as a neighbour has to be to notice what points at it.
const FALSE_ONE_SEES := 420.0

## By id: {saw, aimed, since, way, looks, back, went, told}. Seconds, but for `way` and the last two.
var _of := {}
var _quiet := 0.0
var _false_one := 0.0
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- for others ----------------------------------------------------------------------------------------------------------

## They stand there because of it, and whatever they were at waits.
func holds(one: Person) -> bool:
	var about: Dictionary = _of.get(one.id_of(), {})
	return not about.is_empty() and (about.way != Way.NONE and not about.went or about.looks > 0.0)


## What they do about a gun that points at them.
func way_of(one: Person) -> Way:
	var about: Dictionary = _of.get(one.id_of(), {})
	return about.way if about and not about.went else Way.NONE


func has_hands_up(one: Person) -> bool:
	return way_of(one) in [Way.HANDS_UP, Way.BEGS]


## The survivor has gone through their pockets. That is worse than the gun, and they get away from there.
func is_searched(one: Civilian, took: bool) -> void:
	_game.alife.social.did(_game.survivor, "frisked", one)
	if took:
		_game.alife.social.did(_game.survivor, "robbed", one)
	_say(one, CivilianTalk.WAS_ROBBED if took else CivilianTalk.WAS_FRISKED)
	_of.erase(one.id_of())
	_game.alife.shouts.lets_up(one)
	_leaves(one, true)


## Somebody else says what they do from here on.
func is_over_for(one: Person) -> void:
	_of.erase(one.id_of())


## Whether they know that the survivor has a gun, as far as they have seen.
func knows_gun(one: Person) -> bool:
	return _game.traces.now() - one.memory.get("saw_gun", -INF) < REMEMBERS


## A step of whoever it holds. False when it does not.
func works(one: Person, delta: float) -> bool:
	if not holds(one):
		return false
	var about: Dictionary = _of[one.id_of()]
	if one is Folk:
		one.kneels = false
		if one.does in [Soldier.Does.WORKS, Soldier.Does.LISTENS]:
			one.start(Soldier.Does.STANDS)
	if about.back > 0.0 and one.room_behind() > 6.0:
		about.back -= delta
		var side := one.facing
		one.walk_to(one.x - side * 20.0, Person.WALKS, delta)
		one.facing = side
	else:
		one.stand_still()
	return true


# --- every frame ---------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_quiet = maxf(0.0, _quiet - delta)
	var has_gun := Threat.in_view(_game) == Threat.Weapon.GUN and not _game.survivor.is_hidden() and not _game._dying
	if not has_gun and _of.is_empty():
		return
	_mind_neighbour(delta)
	var at := _aimed_at() if has_gun else null
	for one: Person in _all():
		var id := one.id_of()
		if not _of.has(id):
			if not has_gun or not one.mind.senses.has("player"):
				continue
			_of[id] = {saw = 0.0, aimed = 0.0, since = INF, way = Way.NONE, looks = 0.0, back = 0.0, went = false, told = 0.0}
		if not _mind_one(one, _of[id], has_gun and one.mind.senses.has("player"), one == at, delta):
			_of.erase(id)
	for id: String in _of.keys():
		if _game.alife.who_is(id) == null:
			_of.erase(id)


func _all() -> Array:
	return (_game.alife.alive() + _game.converts.alive()).filter(func(one: Person) -> bool: return one.mind != null and one.place != "")


## False when there is nothing left to keep in mind.
func _mind_one(one: Person, about: Dictionary, sees: bool, is_at: bool, delta: float) -> bool:
	if not _can_react(one):
		return false
	about.looks = maxf(0.0, about.looks - delta)
	about.saw = minf(about.saw + delta, 2.0) if sees else maxf(0.0, about.saw - delta)
	if sees and is_at:
		about.aimed += delta
		about.since = 0.0
	else:
		about.since = about.since + delta if _game.frisk.with != one else 0.0
		if about.since > (GIVES_UP_FOR if sees and has_hands_up(one) and _watches(one) else OVER_AFTER):
			if about.way != Way.NONE and not about.went:
				_is_over(one, about)
			about.aimed = 0.0
			about.way = Way.NONE
			about.went = false
	if about.way == Way.NONE:
		if about.aimed > UNDERSTANDS:
			_is_aimed_at(one, about)
		elif about.saw > lerpf(NOTICES.x, NOTICES.y, _slowness(one)) and not is_at:
			_notices(one, about)
	elif not about.went:
		one.look_at_survivor()
		if about.aimed > GOES_AFTER and has_hands_up(one):
			_pleads(one, about)
		elif about.aimed > GOES_AFTER and about.way != Way.STANDS:
			_goes(one, about)
	return sees or about.saw > 0.0 or about.since < OVER_AFTER


## The survivor stands near them, turned to them, so they do not dare to move.
func _watches(one: Person) -> bool:
	return absf(one.x - _game.survivor.world_x) < SCARES_FROM and (one.x - _game.survivor.world_x) * _game.survivor.facing >= 0.0


## Not in their sleep, not in a fight or while they run, and not in the middle of a talk.
func _can_react(one: Person) -> bool:
	if _game.alife.shouts.is_done_with_gun(one):
		return false
	if one is Convert:
		return one is not TurnedSoldier and one.prompt() == "Talk" and not one.is_talking()
	return one is Folk and one.faction != "police" and one.is_fit() and one.does != Soldier.Does.SLEEPS and not one.is_in_fight() and not one.is_talking() and not one.is_busy() \
		and not _game.alife.is_hostile(one, _game.survivor)


## The nearest one that the barrel points at, or null. Nobody takes it for theirs while it is for a monster behind them.
func _aimed_at() -> Person:
	if not _game.pistol.is_aiming() or _game.bullets.line.aimed_at():
		return null
	var best: Person
	var least := Pistol.REACH * 2.0
	for one: Person in _all():
		var gap := (one.x - _game.survivor.world_x) * _game.survivor.facing
		if one.place == _game.level.scene_file_path and gap < least and _is_on(gap, _game.bullets.body_of(one)):
			least = gap
			best = one
	return best


func _is_on(gap: float, body: Rect2) -> bool:
	var from := _game.pistol.muzzle()
	var y := from.y + tan(_game.pistol.angle) * maxf(0.0, gap - absf(from.x - _game.survivor.world_x))
	return gap > 0.0 and body.has_area() and y > body.position.y - MISSES and y < body.end.y + MISSES


## The Mimic as a neighbour stands still and turns, as for a "Hey", and says the only thing it can say. Once for each time.
func _mind_neighbour(delta: float) -> void:
	var one := _game.mimic.neighbour
	var gap := (_game.mimic.x - _game.survivor.world_x) * _game.survivor.facing
	if not _game.pistol.is_aiming() or not one.is_shown() or gap > FALSE_ONE_SEES or not _is_on(gap, _game.bullets.body_of(_game.mimic)):
		_false_one = 0.0
		return
	var before := _false_one
	_false_one += delta
	if before <= UNDERSTANDS and _false_one > UNDERSTANDS:
		one.reacts_alone()


# --- a gun in the hands ----------------------------------------------------------------------------------------------------

func _notices(one: Person, about: Dictionary) -> void:
	var now := _game.traces.now()
	var last: float = one.memory.get("saw_gun", -INF)
	if about.told > 0.0 or _quiet > 0.0:
		return
	about.told = 1.0
	one.memory.saw_gun = now
	if _gives_up_robbing(one) or now - last < REMARKS_EVERY or one.is_chatting() or one.keeps_voice_down():
		return
	_quiet = ONE_BY_ONE
	about.looks = LOOKS
	one.look_at_survivor()
	var gap := absf(one.x - _game.survivor.world_x)
	if _nerve(one) < TIMID and gap < SCARES_FROM and _weapon(one) == Threat.Weapon.NONE and one.mind.opinions.of("player") < Opinions.LIKES:
		about.back = STEPS_BACK
		about.looks = STEPS_BACK
	_say(one, _remark(one))


func _remark(one: Person) -> Array:
	var likes := one.mind.opinions.of("player")
	if likes >= Opinions.LIKES:
		return CivilianTalk.GUN_FRIEND
	if likes <= Opinions.DISLIKES:
		return CivilianTalk.GUN_FOE
	if _game.looks_like_soldier() or _game.squad.gun_law._is_officer():
		return CivilianTalk.GUN_UNIFORM
	if _weapon(one) != Threat.Weapon.NONE:
		return CivilianTalk.GUN_ARMED
	return CivilianTalk.GUN_SCARED if _nerve(one) < TIMID else CivilianTalk.GUN_SEEN


## Nobody without a gun robs somebody who has one.
func _gives_up_robbing(one: Person) -> bool:
	if not one is Civilian or not one.is_robbing_me() or one.can_shoot():
		return false
	one.living().did("rob player")
	one.living().stop()
	_say(one, CivilianTalk.GUN_ROBBER)
	_quiet = ONE_BY_ONE
	return true


# --- a gun that points at them -----------------------------------------------------------------------------------------------

func _is_aimed_at(one: Person, about: Dictionary) -> void:
	about.way = choose(one)
	about.looks = 0.0
	about.back = 0.0
	about.told = 1.0
	one.memory.saw_gun = _game.traces.now()
	one.look_at_survivor()
	if one is Civilian:
		one._takes_offence("held_up")
	elif one is Folk:
		_game.alife.social.did(_game.survivor, "held_up", one)
	match about.way:
		Way.BACKS:
			about.back = GOES_AFTER
		Way.DRAWS:
			one.mind.opinions.remember("cornered", "player")
			about.went = true
			_game.alife.band_of(one).turns_on(_game.survivor)
		Way.RUNS:
			if not _leaves(one, true):
				about.way = Way.BEGS
			else:
				about.went = true
		Way.CALLS:
			about.went = _leaves(one, true)
			_calls_for_help(one)
	_say(one, _words(one, about.way))


func _words(one: Person, way: Way) -> Array:
	if way == Way.DRAWS and one is Civilian and one.is_robber():
		return CivilianTalk.DRAWS_ROBBER
	if way == Way.DRAWS and not one.can_shoot():
		return CivilianTalk.DRAWS_KNIFE
	return CivilianTalk.AIMED[Way.keys()[way]]


## Whoever hears it makes up their own mind about coming, and it hears it too.
func _calls_for_help(one: Person) -> void:
	if one is Convert:
		_game.converts.call_for_help(one, HELP_LOUD)
		return
	if one.living():
		one.living().be_loud(one, HELP_LOUD)
	for band: Band in _game.alife.bands:
		if not one in band.members and band.members.any(func(who: Folk) -> bool: return who.is_awake() and who.is_out() and who.mind.senses.hears(one.place, one.x, HELP_LOUD, false) and not who.mind.senses.has("player")):
			band.hears_plea(one.place, one.x, one)


## By nerve, temper, what they have themselves, and how far away it is.
func choose(one: Person) -> Way:
	var nerve := _nerve(one)
	var temper := _temper(one)
	var gap := absf(one.x - _game.survivor.world_x)
	var is_calm: bool = one is Civilian and one.living() != null and one.living().is_guest() # the police are there for that
	var has_gun: bool = one is Folk and one.can_shoot()
	var has_knife: bool = one is Civilian and one.has_blade() and not has_gun
	if not is_calm:
		if one is Civilian and one.is_robber() and (has_gun or has_knife):
			return Way.DRAWS
		if has_knife and nerve >= BRAVE and gap < CHARGES_FROM:
			return Way.DRAWS
		if has_gun:
			return Way.DRAWS if nerve + temper >= Threat.DRAWS and _game.alife.band_of(one)._dares(_game.survivor) else Way.STANDS
		if _weapon(one) == Threat.Weapon.GUN: # somebody with them has one
			return Way.STANDS
	if nerve < BRAVE:
		if gap > RUNS_FROM and may_leave(one):
			return Way.RUNS if nerve < TIMID or one.room_behind() < 60.0 else Way.BACKS
		return Way.BEGS if nerve < TIMID else Way.HANDS_UP
	if is_calm:
		return Way.HANDS_UP
	return Way.CALLS if temper < HOT and may_leave(one) else Way.YELLS


## Nobody is driven out of their own home without a word, and whoever is with the soldiers stays there.
func may_leave(one: Person) -> bool:
	if one is Convert:
		return true
	return one is Civilian and one.living() != null and not _game.squad.rescue.has(one) and Building.home_of(Building.short(one.place)) != one.living().band.home


func _goes(one: Person, about: Dictionary) -> void:
	about.went = _leaves(one, false)
	if about.went:
		_say(one, CivilianTalk.GOES_IN_FEAR)
	else: # they have nowhere to go
		_pleads(one, about)


## Once: what they want to say with a gun before them.
func _pleads(one: Person, about: Dictionary) -> void:
	if not about.has("pleaded"):
		about.pleaded = true
		_say(one, CivilianTalk.AIMED_AT_HOME if one is Civilian and one.living() and not one.living().is_guest() and one.living().band.home == Building.home_of(Building.short(one.place)) else CivilianTalk.AIMED_NO_WAY)


## Away from here, all of them who are together. False when they cannot.
func _leaves(one: Person, runs: bool) -> bool:
	if not may_leave(one):
		return false
	if one is Convert:
		one.asks_from = _game.traces.now() + one.QUIET_AFTER_GUN
		one.memory.talks_from = one.asks_from
		one._goal = [one.place, clampf(one.x + signf(one.x - _game.survivor.world_x) * 500.0, 60.0, _game.building.width(one.place) - 60.0), 20.0]
		one.start(Convert.Does.ROAMS)
		return true
	var life: Living = one.living()
	var kept := one.mind.keep_out.to_save()
	one.mind.keep_out.stay_out_of(one.place, "player", KEEPS_AWAY)
	if DeedsOfLeaving.Leave.way_out(life, one).is_empty():
		one.mind.keep_out.from_save(kept)
		return false
	for other: Folk in life.band.fit():
		if other != one and other.place == one.place:
			other.mind.keep_out.stay_out_of(one.place, "player", KEEPS_AWAY)
	life.is_sent_away()
	if life.job:
		life.job.runs = runs
	return true


## It points somewhere else now.
func _is_over(one: Person, about: Dictionary) -> void:
	if about.way in [Way.HANDS_UP, Way.BEGS] and about.aimed > HAD_ENOUGH and _leaves(one, true):
		_say(one, CivilianTalk.GOES_IN_FEAR)
		return
	about.looks = LOOKS
	about.back = 0.0
	_say(one, CivilianTalk.AIMED_NO_MORE)


# --- who they are ------------------------------------------------------------------------------------------------------------

## A convert plays the same person every time.
func _nerve(one: Person) -> float:
	return _played(one, 0) if one is Convert else one.mind.nerve()


func _temper(one: Person) -> float:
	return _played(one, 1) if one is Convert else float((one as Folk).data.temper)


static func _played(one: Person, which: int) -> float:
	return 0.2 + 0.5 * float(absi(hash("%s %d" % [one.id_of(), which])) % 1000) / 1000.0


func _weapon(one: Person) -> Threat.Weapon:
	if one is Civilian:
		return Threat.their_weapon(one)
	return Threat.Weapon.GUN if one is Folk and one.can_shoot() else Threat.Weapon.NONE


static func _slowness(one: Person) -> float:
	return float(absi(hash(one.id_of())) % 100) / 100.0


func _say(one: Person, lines: Array) -> void:
	var line := CopTalk.theirs(lines.pick_random(), one, _game)
	if one is Folk:
		one.say(line, "", 0.0)
	else:
		_game.speech.say(line, one)
