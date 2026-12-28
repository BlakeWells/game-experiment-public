class_name Shouts
extends RefCounted
## What the survivor yells at one person (Q while aiming, `game.alife.shouts`): to stop with nothing in the hands, to get down
## with a gun, and whoever is down already to run home. It is as loud as any yell, see Yelling, and the Mimic hears it.
##
## Residents make up their own mind, by nerve, temper, what they think of the survivor and what they have themselves. Officers
## and soldiers take no orders from a stranger. A convert plays the person that it looks like: the same odds, the same words, and
## it lies there and runs off like anybody else. The Mimic as a neighbour turns round and says its one sentence, as for a "Hey".
## The words are in ShoutTalk.

enum Order {STOP, DOWN, HOME}
## What somebody is at because of it. TAKES_IN: they have heard it and have not answered yet. HANDS_UP: a gun did that, and now I talk to them.
enum Step {TAKES_IN, STANDS, LIES, GETS_UP, RUNS, HANDS_UP}

## Seconds between two of these. They are shorter than a yell for help.
const EVERY := 1.2
## The mouse may be so far beside somebody, and beside somebody on the ground.
const BESIDE := 34.0
const BESIDE_DOWN := 74.0
const ABOVE := 26.0
## Seconds until they do something about it.
const TAKES := Vector2(0.25, 0.6)
## Seconds that they stand there, and that they lie there once nobody with a gun is near them any more.
const STANDS_FOR := 8.0
const LIES_FOR := 20.0
## And when I have told them to stay down until I am gone.
const STAYS_FOR := 60.0
const NEAR := 460.0
## Seconds on the way home in which a gun behind them does not stop them again.
const RUNS_FOR := 14.0

## How likely a stranger stops for a voice alone, at least and at most, and somebody who likes the survivor. Whoever is just
## robbing them has other plans.
const STOPS := 0.62
const LEAST := 0.05
const MOST := 0.95
const FRIEND_STOPS := 0.96
const ROBBER_STOPS := 0.2
const PER_POINT := 0.004
## How likely they lie down for a gun, by what they would do about it anyway. Each further time counts so much more.
const LIES_DOWN := {
	Gunpoint.Way.HANDS_UP: 1.0, Gunpoint.Way.BEGS: 1.0, Gunpoint.Way.BACKS: 0.95, Gunpoint.Way.RUNS: 0.65, Gunpoint.Way.YELLS: 0.5,
	Gunpoint.Way.CALLS: 0.45, Gunpoint.Way.STANDS: 0.12, Gunpoint.Way.DRAWS: 0.0,
}
const ONCE_MORE := 0.2
## The same without a gun in my hands: so much less, and hardly less with an officer beside me.
const NO_GUN := 0.4
const NO_GUN_POLICE := 0.75
const OFFICER_NEAR := 600.0

## By id: {step, since, order, asked, takes, to}. Seconds, but for `order`, how often they were `asked`, and where a convert runs `to`.
var _of := {}
var _strays := 0.0
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- for others ----------------------------------------------------------------------------------------------------------

## They stand or lie there because of it, or are getting up. Whatever they were at waits.
func holds(one: Person) -> bool:
	return _step(one) in [Step.STANDS, Step.LIES, Step.GETS_UP, Step.HANDS_UP]


## On the ground, because I said so.
func has_down(one: Person) -> bool:
	return _step(one) == Step.LIES


## A gun that points at them changes nothing any more: they are down, or do what they were told.
func is_done_with_gun(one: Person) -> bool:
	return _step(one) in [Step.LIES, Step.GETS_UP, Step.RUNS, Step.HANDS_UP]


func _step(one: Person) -> int:
	return _of[one.id_of()].step if _of.has(one.id_of()) else -1


## For the console, or "".
func words_of(one: Person) -> String:
	match _step(one):
		Step.STANDS: return "Standing still"
		Step.LIES: return "Lying on the ground"
		Step.GETS_UP: return "Getting up"
		Step.RUNS: return "Going on their way" if _of[one.id_of()].get("is_free", false) else "Running home"
		Step.HANDS_UP: return "Holding their hands up"
	return ""


## They may get up and go, whoever says so.
func lets_up(one: Person) -> void:
	if has_down(one):
		one.yields.go(Surrender.Pose.STANDS)
		_of.erase(one.id_of())


# --- talking to whoever has given up, see SurrenderTalk ---------------------------------------------------------------------

## They lie there or have their hands up because of me, and nobody else has a say in it.
func has_given_up(one: Person) -> bool:
	return (one is Civilian or one is Convert) and (has_down(one) or keeps_hands_up(one) or _game.alife.gunpoint.has_hands_up(one)) and not _is_taken(one)


func keeps_hands_up(one: Person) -> bool:
	return _step(one) == Step.HANDS_UP


## Whoever has their hands up keeps them there, wherever the gun points while we talk.
func waits_for_word(one: Person) -> void:
	if has_down(one) or keeps_hands_up(one):
		return
	_of[one.id_of()] = {step = Step.HANDS_UP, since = 0.0, asked = 1, to = [], order = Order.DOWN, was = _what_for(one)}
	_game.alife.gunpoint.is_over_for(one)
	_halts(one)
	one.yields.go(Surrender.Pose.HANDS_UP)


## On their feet, hands down. They stay to hear what else I want.
func stands_up(one: Person) -> void:
	_told(one, Step.STANDS, Surrender.Pose.STANDS)


func goes_down(one: Person) -> void:
	_told(one, Step.LIES, Surrender.Pose.LIES)


func stays_down(one: Person) -> void:
	_told(one, Step.LIES, Surrender.Pose.LIES)
	_of[one.id_of()].stays = STAYS_FOR


## They get up and leave: home, or back to what they want themselves.
func lets_go(one: Person, home: bool) -> void:
	_told(one, Step.GETS_UP, Surrender.Pose.STANDS)
	_of[one.id_of()].order = Order.HOME
	_of[one.id_of()].is_free = not home


func _told(one: Person, step: Step, pose: Surrender.Pose) -> void:
	var about: Dictionary = _of.get_or_add(one.id_of(), {asked = 1, to = [], order = Order.DOWN})
	about.step = step
	about.since = 0.0
	about.erase("stays")
	about.erase("takes")
	one.yields.go(pose)


## What they were doing when I stopped them, in their words, or "".
func was_at(one: Person) -> String:
	return _of.get(one.id_of(), {}).get("was", "")


func _what_for(one: Person) -> String:
	return _game.doings.when_stopped(one) if one is Civilian or one is Convert else ""


## A step of whoever it holds. False when it does not.
func works(one: Person, delta: float) -> bool:
	if _of.is_empty() or not _of.has(one.id_of()):
		return false
	if _step(one) == Step.RUNS:
		return one is Convert and _runs_off(one, delta)
	if not holds(one):
		return false
	one.stand_still()
	if one is Folk:
		one.kneels = false
		if one.does != Soldier.Does.STANDS:
			one.start(Soldier.Does.STANDS)
	if _step(one) in [Step.STANDS, Step.HANDS_UP]:
		one.look_at_survivor()
	return true


# --- yelling it ----------------------------------------------------------------------------------------------------------------

## Whoever I aim at: with the gun, or with the eyes. The Mimic too, for all the good that does. Null when that is nobody.
func target(without_aiming := false) -> Object:
	var has_gun := _game.pistol.is_aiming()
	if not has_gun and not _game.looks_closely and not without_aiming:
		return null
	var best: Object
	var least := INF
	var hit: Object
	var nearest := INF
	for one: Object in _all():
		var body := _game.bullets.body_of(one)
		var x := Alife.x_of(one)
		var gap := (x - _game.survivor.world_x) * _game.survivor.facing
		if not body.has_area() or has_gun and gap <= 0.0 or not _is_seen(one, x):
			continue
		var beside := absf(x - _game.aim.x)
		var rank := beside + (BESIDE_DOWN if one is Officer and _game.alife.holding.is_colleague() else 0.0) # it is rather meant for whoever he stands over
		if beside < (BESIDE_DOWN if is_down(one) else BESIDE) and _game.aim.y > body.position.y - ABOVE and _game.aim.y < body.end.y + ABOVE and rank < least:
			least = rank
			best = one
		if has_gun and gap < nearest and _game.alife.gunpoint._is_on(gap, body):
			nearest = gap
			hit = one
	return best if best else hit


func _all() -> Array:
	var here := _game.level.scene_file_path
	var all: Array = (_game.alife.everybody() + _game.converts.alive()).filter(func(one: Person) -> bool: return one.place == here and one.is_shown() and (one is Convert or one.is_awake()))
	if _game.mimic.neighbour.is_shown():
		all.append(_game.mimic.neighbour)
	elif _game.mimic.is_here():
		all.append(_game.mimic)
	return all


func _is_seen(one: Object, x: float) -> bool:
	if _game.sight.visible_at(x) <= 0.5:
		return false
	if _game.pistol.is_aiming() or absf(x - _game.survivor.world_x) < Pointing.FELT: # Gunpoint works in the dark as well
		return true
	return _game.is_lit_at(_game.bullets.body_of(one).get_center())


static func is_down(one: Object) -> bool:
	return (one is Folk or one is Convert) and one.yields.is_down()


func order_for(one: Object) -> Order:
	if is_down(one):
		return Order.HOME
	return Order.DOWN if _game.pistol.is_aiming() else Order.STOP


## What I yell. Whoever is a police officer says so.
func words_for(order: Order, is_low := true) -> String:
	var key: String = Order.keys()[order] if order != Order.HOME or is_low else "AWAY"
	return (ShoutTalk.POLICE if _game.squad.gun_law._is_officer() else ShoutTalk.MINE)[key].pick_random()


## They have heard it, and it is up to them.
func tells(one: Object, order: Order) -> void:
	if one is Neighbour:
		one.reacts_alone()
		return
	if not one is Person or not _can_listen(one):
		return
	var about: Dictionary = _of.get_or_add(one.id_of(), {step = Step.TAKES_IN, since = 0.0, asked = 0, to = []})
	about.order = order
	about.takes = randf_range(TAKES.x, TAKES.y)
	if one.mind:
		one.mind.senses.notice("player", _game.level.scene_file_path, _game.survivor.world_x)


## Nobody in a fight, on the run from something worse, or bleeding on the floor.
func _can_listen(one: Person) -> bool:
	if one is TurnedSoldier:
		return not one.is_open()
	if one is Convert:
		return one.prompt() == "Talk"
	var man := one as Soldier
	if man == null or not man.is_awake() or man.is_in_fight():
		return false
	return not man is Folk or man.is_fit() and not _game.alife.band_of(man).wants in [Band.Wants.FIGHT, Band.Wants.FLEE] and not _game.alife.is_hostile(man, _game.survivor)


## Somebody else says what they do: soldiers, officers, or whoever dresses a wound.
func _is_taken(one: Person) -> bool:
	if one is Convert:
		return _game.alife.stops.holds(one) or one.cell.holds()
	return _game.alife.stops.holds(one) or _game.alife.custody.keeps(one) or _game.alife.holding.has(one) or _game.squad.rescue.keeps(one) or _game.medics.holds(one) or one.yields.cuffed


# --- every frame ---------------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_mind_strays(delta)
	for id: String in _of.keys():
		var one := _game.alife.who_is(id) as Person
		var about: Dictionary = _of[id]
		if one == null or not _goes_on(one, about, delta):
			_of.erase(id)


## False when it is over.
func _goes_on(one: Person, about: Dictionary, delta: float) -> bool:
	if about.has("takes"):
		about.takes -= delta
		if about.takes <= 0.0:
			about.erase("takes")
			_answers(one, about)
		return true
	if about.step == Step.TAKES_IN: # they did not listen. A while later that is forgotten
		about.since += delta
		return about.since < LIES_FOR
	if _is_taken(one): # they get up or stay down for somebody else now
		return false
	if not _can_listen(one):
		one.yields.go(Surrender.Pose.STANDS)
		return false
	about.since = 0.0 if one.is_talking() else about.since + delta
	match about.step:
		Step.HANDS_UP:
			if about.since > (LIES_FOR if _is_watched(one) else Gunpoint.OVER_AFTER):
				_goes_home(one, about)
		Step.STANDS:
			return one.is_talking() or about.since < STANDS_FOR and _game.alife.gunpoint.way_of(one) == Gunpoint.Way.NONE
		Step.LIES:
			if _is_watched(one) and not about.has("stays"):
				about.since = 0.0
			elif about.since > about.get("stays", LIES_FOR):
				_goes_home(one, about)
		Step.GETS_UP:
			if not one.yields.is_down():
				return _sets_off(one, about)
		Step.RUNS:
			return about.since < RUNS_FOR
	return true


## I stand near them with a gun in my hands, or with an officer, or look through their pockets.
func _is_watched(one: Person) -> bool:
	return _game.frisk.with == one or one.place == _game.level.scene_file_path and absf(one.x - _game.survivor.world_x) < NEAR and (Threat.in_view(_game) == Threat.Weapon.GUN or _has_officer(one))


## One of the police who does what I say is there, and would mind if they got up.
func _has_officer(one: Person) -> bool:
	return _game.alife.holding.is_colleague() and _game.alife.alive().any(func(by: Folk) -> bool: return by is Officer and by.place == one.place and absf(by.x - one.x) < OFFICER_NEAR and by.is_fit() and by.is_awake() and by.can_shoot() and not by.is_in_fight())


## Whoever lies there and nobody knows why, such as after loading, gets up again.
func _mind_strays(delta: float) -> void:
	_strays -= delta
	if _strays > 0.0:
		return
	_strays = 1.0
	for one: Person in _game.alife.alive() + _game.converts.alive():
		if (one is Folk and not one is Officer or one is Convert) and one.yields.pose in [Surrender.Pose.KNEELS, Surrender.Pose.LIES] and not _of.has(one.id_of()) and not _is_taken(one):
			_of[one.id_of()] = {step = Step.LIES, since = 0.0, asked = 0, to = [], order = Order.DOWN}


# --- what they do about it --------------------------------------------------------------------------------------------------------

func _answers(one: Person, about: Dictionary) -> void:
	about.since = 0.0
	if not _can_listen(one):
		return
	if one is TurnedSoldier or one is Soldier and not one is Folk:
		_soldier_answers(one, about.order)
		return
	if one is Officer:
		_officer_answers(one, about)
		return
	if _is_taken(one):
		if not one is Convert and not one.yields.is_down():
			_say(one, ShoutTalk.TAKEN)
		return
	about.asked += 1
	match about.order:
		Order.STOP: _stops(one, about)
		Order.DOWN: _lies_down(one, about)
		Order.HOME:
			if has_given_up(one):
				_goes_home(one, about)
			else:
				_goes_away(one, about)


## They stand there and have done nothing. It is as likely as that they would stop.
func _goes_away(one: Person, about: Dictionary) -> void:
	if one.mind.opinions.of("player") < Opinions.LIKES:
		_game.alife.social.did(_game.survivor, "yelled_at", one)
	if randf() >= maxf(chance_to_stop(one), 0.9 if _game.alife.gunpoint.holds(one) else 0.0):
		about.step = Step.TAKES_IN
		_say(one, ShoutTalk.STAYS_HERE)
		return
	_halts(one)
	about.step = Step.GETS_UP
	_say(one, ShoutTalk.IS_HOME if one is Civilian and one.living() and one.place == one.living().home_path() else ShoutTalk.GOES_ON_FOOT)


func _stops(one: Person, about: Dictionary) -> void:
	var likes: bool = one.mind.opinions.of("player") >= Opinions.LIKES
	if not likes:
		_game.alife.social.did(_game.survivor, "yelled_at", one)
	if randf() < chance_to_stop(one):
		_halts(one)
		about.step = Step.STANDS
		_say(one, ShoutTalk.STOPS_FRIEND if likes else (ShoutTalk.STOPS_SCARED if _game.alife.gunpoint._nerve(one) < Gunpoint.TIMID else ShoutTalk.STOPS))
	else:
		about.step = Step.TAKES_IN
		_say(one, ShoutTalk.WALKS_ON)


## From 0 to 1, for nothing but a voice.
func chance_to_stop(one: Person) -> float:
	var thinks: float = one.mind.opinions.of("player")
	if one is Civilian and one.is_robbing_me():
		return ROBBER_STOPS
	if thinks >= Opinions.LIKES:
		return FRIEND_STOPS
	var gunpoint := _game.alife.gunpoint
	var likely := STOPS + (0.5 - gunpoint._nerve(one)) * 0.6 + (0.3 - gunpoint._temper(one)) * 0.4 + (Stats.mine("strength") - 2) * Threat.PER_STRENGTH + thinks * PER_POINT
	if _game.looks_like_soldier() or _game.squad.gun_law._is_officer():
		likely += Threat.UNIFORM
	return clampf(likely, LEAST, MOST)


func _lies_down(one: Person, about: Dictionary) -> void:
	var gunpoint := _game.alife.gunpoint
	var way := gunpoint.way_of(one)
	if way == Gunpoint.Way.NONE:
		way = gunpoint.choose(one)
	var has_gun := Threat.in_view(_game) == Threat.Weapon.GUN
	if randf() >= chance_to_lie(way, about.asked) * (1.0 if has_gun else (NO_GUN_POLICE if _has_officer(one) else NO_GUN)):
		about.step = Step.TAKES_IN
		if not has_gun: # nobody runs or draws for a voice
			_say(one, ShoutTalk.LAUGHS_AT_IT)
			return
		if not way in [Gunpoint.Way.DRAWS, Gunpoint.Way.RUNS, Gunpoint.Way.CALLS]: # they show what they think of it
			_say(one, ShoutTalk.STAYS_UP_ARMED if way == Gunpoint.Way.STANDS else ShoutTalk.STAYS_UP)
		return
	if gunpoint.way_of(one) == Gunpoint.Way.NONE: # else they hold that against me already
		_game.alife.social.did(_game.survivor, "held_up", one)
	if has_gun:
		one.memory.saw_gun = _game.traces.now()
	about.was = _what_for(one)
	_halts(one)
	one.look_at_survivor()
	one.yields.go(Surrender.Pose.LIES)
	about.step = Step.LIES
	_say(one, ShoutTalk.LIES)


## `asked` counts this time as well.
static func chance_to_lie(way: Gunpoint.Way, asked: int) -> float:
	return 0.0 if way == Gunpoint.Way.DRAWS else minf(1.0, LIES_DOWN[way] + ONCE_MORE * (asked - 1))


## They leave what they were at.
func _halts(one: Person) -> void:
	_game.alife.social.interrupt(one)
	if one is Civilian and one.living():
		_game.alife.band_of(one).leader().living().stop()
	one.stand_still()


func _goes_home(one: Person, about: Dictionary) -> void:
	about.step = Step.GETS_UP
	about.since = 0.0
	one.yields.go(Surrender.Pose.STANDS)
	if about.order == Order.HOME:
		_say(one, ShoutTalk.IS_HOME if one is Civilian and one.living() and one.place == one.living().home_path() else ShoutTalk.GOES)


## On their feet again. Whoever has no home, or no way there, gets away from here.
func _sets_off(one: Person, about: Dictionary) -> bool:
	about.step = Step.RUNS
	about.since = 0.0
	if about.get("is_free", false) and not one is Convert: # and nobody stops them again right away
		return true
	if one is Convert:
		one.asks_from = _game.traces.now() + one.QUIET_AFTER_GUN
		one.memory.talks_from = one.asks_from
		about.to = _way_off(one)
		return true
	var life: Living = one.living() if one is Civilian else null
	if life == null:
		_game.alife.band_of(one).want(Band.Wants.REST)
		return true
	if _game.alife.partners.has(one):
		_game.alife.orders.take(one, "home")
		life = one.living()
	if one.place == life.home_path():
		one.memory.told_inside = _game.traces.now() + Requests.INSIDE_FOR
		life.choose()
		return true
	return _runs_home(one, life) or _game.alife.gunpoint._leaves(one, true) or true


## All of them who are together. They stay in there for a while, as after a friendly word, see Requests.
func _runs_home(one: Civilian, life: Living) -> bool:
	var first := life.band.leader() as Civilian
	if first == null or life.band.home == "":
		return false
	first.memory.told_inside = _game.traces.now() + Requests.INSIDE_FOR
	one.memory.told_inside = first.memory.told_inside
	var job := Deeds.of("go_home").plan(life, first)
	if job.is_empty() or not life.can_go(first, job, Deeds.of("go_home")):
		first.memory.erase("told_inside")
		one.memory.erase("told_inside")
		return false
	life.stop()
	job.deed = "go_home"
	job.runs = true
	life._begin(job)
	return true


## A person would run to a door. This has none, so it runs until nobody looks: [place, x].
func _way_off(one: Convert) -> Array:
	var halls: Array = Building.HALLS.get(_game.building.floor_of(one.place), []).map(func(hall: String) -> String: return Building.place(hall))
	halls.erase(one.place)
	for hall: String in halls:
		if not _game.building.route(one.place, one.x, hall, _game.building.width(hall) * 0.5, false, _game.building.floor_of(one.place)).is_empty():
			return [hall, _game.building.width(hall) * 0.5]
	return [one.place, 60.0 if one.x < _game.survivor.world_x else _game.building.width(one.place) - 60.0]


## False when it has got away.
func _runs_off(one: Convert, delta: float) -> bool:
	var to: Array = _of[one.id_of()].to
	if not one.go(to[0], to[1], Person.RUNS, delta):
		return true
	_of.erase(one.id_of())
	one._goal = [one.place, one.x, 20.0]
	one.start(Convert.Does.ROAMS)
	return false


# --- those who take no orders ------------------------------------------------------------------------------------------------------

func _officer_answers(one: Officer, about: Dictionary) -> void:
	one.look_at_survivor()
	var knows := one.is_player_police() and one.trusts_colleague()
	if knows and one.is_my_superior():
		one.say(ArrestTalk.OUTRANKS.pick_random(), "", 0.0)
		return
	if about.order == Order.HOME:
		one.say((ShoutTalk.COLLEAGUE_AWAY if knows else ShoutTalk.POLICE_AWAY).pick_random(), "", 0.0)
		return
	if about.order == Order.DOWN: # and what comes after that is up to GunOrders
		one.say((PoliceTalk.by_rank(one, PoliceTalk.JOKES, PoliceTalk.BOSS_JOKES) if knows else ShoutTalk.POLICE_DOWN).pick_random(), "", 0.0)
		return
	one.say((ShoutTalk.COLLEAGUE if knows else ShoutTalk.POLICE_STOP).pick_random(), "", 0.0)
	if knows and not one.is_busy() and not _is_taken(one):
		about.step = Step.STANDS


func _soldier_answers(one: Person, order: Order) -> void:
	if one is Soldier and _game.squad.task == Squad.Task.HOSTILE:
		return
	one.look_at_survivor()
	var line: String = {Order.STOP: ShoutTalk.SOLDIER_STOP, Order.DOWN: ShoutTalk.SOLDIER_DOWN, Order.HOME: ShoutTalk.SOLDIER_AWAY}[order].pick_random()
	if one is Soldier:
		_game.squad._shout(line, one, "", Speech.TALK)
	else:
		_game.speech.say(line, one)


func _say(one: Person, lines: Array) -> void:
	_game.alife.gunpoint._say(one, lines)
