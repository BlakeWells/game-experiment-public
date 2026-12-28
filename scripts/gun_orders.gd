class_name GunOrders
extends RefCounted
## What officers do about a gun in the survivor's hands (`game.alife.gun_orders`). Only those who see the survivor know about
## it. A gun in the hands gets an order to put it away, twice, and a question: I can talk my way out of it, or end up on the ground.
## Anybody else they shoot for it, see Stops. A gun
## that points at one of them makes all who see it aim back, and whoever does not lower it after two orders is an enemy.
## Residents have Gunpoint, soldiers GunLaw.

## Seconds until they have understood what is in the hands, and what it points at.
const NOTICES := 0.6
const UNDERSTANDS := 0.3
## Seconds from the first order to the second, for a gun in the hands, and for one that points at them. Then until they fire.
const ASKS_AGAIN := 6.0
const WARNS_AGAIN := 2.4
const FIRES_AFTER := 4.8
## Seconds without it until they stand down, and hours until they mention a gun in the hands again.
const JOKES_AGAIN := 9.0
const CALMS := 1.6
const AGAIN := 1.0
## Seconds they stop and look after they said something about it.
const LOOKS := 1.5
## Seconds with a gun in my hands until they want to hear why, once they are near enough.
const TALKS_AFTER := 1.8
## Whoever is as sure as this that the monster is near has other worries.
const WORRIED := 0.35
## Seconds out of sight after which they let it be.
const FORGETS := 2.0

## By id: {saw, aimed, since, asked, looks}. Seconds, but for `asked`, which counts orders.
var _of := {}
## Seconds that it points at one of them, how often they said so, and since when it does not any more.
var _aimed := 0.0
var _warned := 0
var _since := INF
## The id of whoever wants to hear about it now.
var _asks_by := ""
var _joked := -JOKES_AGAIN
var _game: Game


func _init(game: Game) -> void:
	_game = game


func is_aimed_at(one: Folk) -> bool:
	return _warned > 0 and _of.has(one.id_of())


## They stop for it, and whatever they were at waits.
func holds(one: Folk) -> bool:
	return _of.has(one.id_of()) and (_warned > 0 or _is_tense(one) or _of[one.id_of()].looks > 0.0)


## A step of whoever it holds. False when it does not.
func works(one: Folk) -> bool:
	if not holds(one):
		return false
	one.kneels = false
	one.look_at_survivor()
	var does := Soldier.Does.AIMS if (_warned > 0 or _is_tense(one)) and one.can_shoot() else Soldier.Does.STANDS
	if one.does != does:
		one.start(does)
	return true


## An order was given and I have not explained it yet.
func _is_tense(one: Folk) -> bool:
	return _of[one.id_of()].asked == 1


## One of them waits for a word about the gun in my hands.
func asks(one: Officer) -> bool:
	return _asks_by == one.id_of()


## I have talked my way out of it, for a while.
func lets_it_be() -> void:
	_asks_by = ""
	_game.alife.stops.lets_it_be()
	for id: String in _of:
		_of[id].asked = 2


func run(delta: float) -> void:
	if _asks_by and Conversation.current(_game) == null: # not a word about it
		var by := _game.alife.person(_asks_by) as Officer
		_asks_by = ""
		if by and by.is_fit() and by.mind.senses.has("player") and not by.is_in_fight() and not _knows_me(by) and Threat.in_view(_game) == Threat.Weapon.GUN and not _game.alife.is_hostile(by, _game.survivor):
			for id: String in _of:
				_of[id].asked = 2
			_game.alife.stops.tells_me(by)
	var has_gun := Threat.in_view(_game) == Threat.Weapon.GUN and not _game.survivor.is_hidden() and not _game._dying
	if not has_gun and _of.is_empty():
		return
	var see: Array = _game.alife.alive().filter(func(one: Folk) -> bool: return one is Officer and _can_react(one) and _sees_me(one))
	for id: String in _of.keys():
		if not see.any(func(one: Officer) -> bool: return one.id_of() == id):
			_of.erase(id)
	if see.is_empty():
		_warned = 0
		_aimed = 0.0
		return
	var at := _game.alife.gunpoint._aimed_at() if has_gun else null
	if at in see:
		_mind_aim(see, at as Officer, delta)
	elif _warned > 0 or _aimed > 0.0:
		_since += delta
		if _since > CALMS:
			if _warned > 0:
				see[0].say(PoliceTalk.LOWERED.pick_random(), "", 0.0)
			_warned = 0
			_aimed = 0.0
			_joked = -JOKES_AGAIN
	for one: Officer in see:
		var about: Dictionary = _of.get_or_add(one.id_of(), {saw = 0.0, asked = 2 if _warned > 0 else 0, looks = 0.0})
		about.looks = maxf(0.0, about.looks - delta)
		about.saw = about.saw + delta if has_gun else 0.0
	if has_gun and _warned == 0:
		_mind_hands(see)


## Somebody who has just turned their head does not forget it.
func _sees_me(one: Officer) -> bool:
	return one.place == _game.level.scene_file_path and (one.mind.senses.has("player") or _of.has(one.id_of()) and one.mind.senses.since("player") < FORGETS)


## Not in their sleep, not in a fight, not in the middle of a talk, and not with somebody who is an enemy anyway.
func _can_react(one: Officer) -> bool:
	return one.place != "" and one.is_awake() and one.is_fit() and not one.is_in_fight() and not one.is_busy() and not _game.alife.is_hostile(one, _game.survivor) and one.mind.sure_of(Mind.IT) < WORRIED


func _mind_aim(see: Array, at: Officer, delta: float) -> void:
	_since = 0.0
	_aimed += delta
	if at.trusts_colleague() and at.is_player_police(): # one of their own, so it is a joke, and a bad one
		if _aimed > UNDERSTANDS and _aimed - _joked > JOKES_AGAIN:
			_joked = _aimed
			for one: Officer in see:
				one.memory.saw_gun = _game.traces.now()
			at.look_at_survivor()
			at.say(PoliceTalk.by_rank(at, PoliceTalk.JOKES, PoliceTalk.BOSS_JOKES).pick_random(), "", 0.0)
		return
	if _warned == 0 and _aimed > UNDERSTANDS:
		_warned = 1
		at.say(PoliceTalk.DROP_IT.pick_random(), "", 0.0)
		_game.alife.social.did(_game.survivor, "held_up", at)
		for one: Officer in see: # that says it for a gun in the hands as well
			if _of.has(one.id_of()):
				_of[one.id_of()].asked = 2
	elif _warned == 1 and _aimed > WARNS_AGAIN:
		_warned = 2
		(see.filter(func(one: Officer) -> bool: return one != at) + [at])[0].say(PoliceTalk.DROP_IT_NOW.pick_random(), "", 0.0)
	elif _aimed > FIRES_AFTER:
		for one: Officer in see:
			one.mind.opinions.remember("cornered", "player")
		_warned = 0
		_aimed = 0.0


## One of them says it, for all.
func _mind_hands(see: Array) -> void:
	var one: Officer = see[0]
	var about: Dictionary = _of[one.id_of()]
	var knows := _knows_me(one)
	if about.asked == 0 and about.saw > NOTICES:
		about.asked = 2 if knows else 1
		if _game.traces.now() - one.memory.get("saw_gun", -INF) < AGAIN:
			about.asked = 2
			return
		for other: Officer in see:
			other.memory.saw_gun = _game.traces.now()
		about.looks = LOOKS
		one.say((PoliceTalk.GUN_OF_COP.get(_game.pistol.gun().id, PoliceTalk.GUN_KNOWN) if one.is_player_police() else (PoliceTalk.GUN_KNOWN if knows else PoliceTalk.GUN_AWAY)).pick_random(), "", 0.0)
	elif about.asked == 1 and about.saw > TALKS_AFTER and absf(one.x - _game.survivor.world_x) < Holding.TALKS_FROM * 1.6 and _game.survivor.is_free() and Conversation.current(_game) == null and not _game.is_between_places():
		_asks_by = one.id_of()
		one.use(_game)
	elif about.asked == 1 and about.saw > ASKS_AGAIN:
		about.asked = 2
		about.looks = LOOKS
		one.mind.opinions.remember("slight", "player")
		one.say(PoliceTalk.GUN_STILL.pick_random(), "", 0.0)


## Somebody who wears a badge or a uniform, whom they like, or whom they gave a gun themselves.
func _knows_me(one: Officer) -> bool:
	return one.is_player_police() or _game.looks_like_soldier() or one.mind.opinions.of("player") >= Opinions.LIKES or _game.alife.custody.gave_gun or _game.alife.stops.is_let_be()
