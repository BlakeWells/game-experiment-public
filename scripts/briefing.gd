class_name Briefing
extends RefCounted
## What the police do next is up to the detective (`game.alife.briefing`). On the first morning the officers form up in front of
## the detective, the Lieutenant comes over and asks. Later the same can be gone through with her at any time. Every answer is
## something that they then do, with the same orders as everywhere (Orders, Quartermaster, DoorRounds). Words are in BriefingTalk.
##
## They gather where the game begins, as agreed, and not where the detective happens to be. She comes over through Greetings
## and Openers, like everybody who has something to say.

## Pixels from the detective to the Lieutenant, from her to the first trooper, and from one to the next.
const BEFORE_ME := 74.0
const BEHIND_HER := 46.0
const APART := 44.0
## Seconds until she begins without those who are not there yet, and until they break up when the detective does not listen.
const WAITS := 14.0
const BREAKS_UP := 75.0
## Hours that somebody guards or patrols, and after which she lets the question be.
const HOURS := 3.0
## Hours until she tries again after the detective walked off.
const AGAIN := 0.5
const ASKS_FOR := 12.0

## Off for checks that need the officers for something else.
static var happens := true

## They stand in line, or are on the way there.
var is_on := false
## The question has not been put yet.
var is_open := false
## Where they gather, [place, x].
var _where := []
var _side := 0.0
var _for := 0.0
var _until := 0.0
var _next := 0.0
var _said_ready := false
var _begun := false
var _game: Game


func _init(game: Game) -> void:
	_game = game


## A new game has begun in their base. They are not there yet at this moment.
func begin() -> void:
	is_open = happens and CopTalk.is_on() and not Careers.begins_at().is_empty()
	_where = Careers.begins_at()
	is_on = is_open
	_until = _game.traces.now() + ASKS_FOR
	_for = 0.0


func _head() -> Officer:
	var one := _game.alife.quartermaster.head()
	return one if one != null and CopTalk.is_boss(one) else null


func _troopers() -> Array:
	return _game.alife.alive().filter(func(one: Folk) -> bool: return one is Officer and not CopTalk.is_boss(one))


## Whether they are part of it now. Whatever is urgent comes first.
func holds(one: Person) -> bool:
	return is_on and one is Officer and one.is_fit() and one.is_awake() and not one.is_in_fight() and one.mind.sure_of(Mind.IT) < 0.5 and _game.building.floor_of(one.place) == _game.building.floor_of(_where[0])


## One step of getting there, or of standing in line. False when they are at something else.
func works(one: Folk, band: Band, delta: float) -> bool:
	if not holds(one):
		return false
	var stand := spot_of(one)
	if one.place != _where[0] or absf(one.x - stand) > 5.0:
		return band.travel(one, _where[0], stand, Person.HURRIES, delta) or one.place == _where[0]
	one.facing = -_way()
	if one.does != Soldier.Does.STANDS:
		one.start(Soldier.Does.STANDS)
	return true


## To the side with more room.
func _way() -> float:
	if _side == 0.0:
		_side = 1.0 if _where[1] < _game.building.width(_where[0]) / 2.0 else -1.0
	return _side


func spot_of(one: Folk) -> float:
	var behind := 0.0 if one == _head() else BEHIND_HER + APART * _troopers().find(one)
	return clampf(_where[1] + _way() * (BEFORE_ME + behind), 40.0, _game.building.width(_where[0]) - 40.0)


func _is_there(one: Folk) -> bool:
	return one.place == _where[0] and absf(one.x - spot_of(one)) < 12.0


## Everybody is there, or she has waited long enough for them.
func is_ready() -> bool:
	return is_open and _game.traces.now() >= _next and (not is_on or _for > WAITS or _head() != null and _is_there(_head()) and _troopers().all(func(one: Folk) -> bool: return not holds(one) or _is_there(one)))


## She was on the way to the detective, and the detective went off.
func was_missed() -> void:
	_next = _game.traces.now() + AGAIN


func run(delta: float) -> void:
	if not is_open and not is_on:
		return
	_for += delta
	if is_open and (_head() == null and _for > 1.0 or _game.traces.now() > _until):
		is_open = false
		is_on = false
	if not is_on:
		return
	if not _said_ready and is_ready():
		_said_ready = true
		for one: Folk in _troopers():
			if holds(one) and _is_there(one):
				one.say(BriefingTalk.READY.pick_random(), "", 0.0)
				break
	var talk := Conversation.current(_game)
	if _begun and talk == null or _for > BREAKS_UP and talk == null:
		is_on = false


# --- the talk -------------------------------------------------------------------------------------------------------------------

## How it is, and what can be done about it, as a node for Dialogue.
func begins(one: Officer) -> Dictionary:
	_begun = true
	is_open = false
	return {says = BriefingTalk.ASKS if _troopers().size() > 1 else BriefingTalk.ASKS_TWO, answers = _answers(one)}


## The same because the detective wants to, for the answers in Quartermaster.talk_of.
func goes_through(one: Officer) -> Dictionary:
	return {says = BriefingTalk.GOES_THROUGH if _free() else BriefingTalk.NOBODY_FREE, answers = _answers(one)}


## Those who can be given something to do now.
func _free() -> Array:
	return _troopers().filter(func(one: Officer) -> bool: return one.is_fit() and one.is_awake() and not one.is_in_fight() and not one.needs.is_bleeding() and _game.building.floor_of(one.place) == _game.building.floor_of(_head().place) and not _game.alife.orders.is_at_work(one))


func _answers(one: Officer) -> Array:
	var free := _free()
	var all := []
	var names := free.map(func(who: Officer) -> String: return who.surname())
	if free.size() > 1:
		all.append(_order("%s looks for food, %s for water." % names, func() -> String: return _all([_sends(free[0], "food"), _sends(free[1], "water")])))
		all.append(_order("%s guards the base, %s patrols this floor." % names, func() -> String: return _all([_posts(free[0], "guard"), _posts(free[1], "patrol")])))
		all.append(_order("%s and %s come with me." % names, func() -> String: return _all([_follows(free[0]), _follows(free[1])])))
		all.append(_order("%s comes with me. %s guards the base." % names, func() -> String: return _all([_follows(free[0]), _posts(free[1], "guard")])))
	elif free:
		all.append(_order("%s looks for food." % names, func() -> String: return _all([_sends(free[0], "food")])))
		all.append(_order("%s guards the base." % names, func() -> String: return _all([_posts(free[0], "guard")])))
		all.append(_order("%s comes with me." % names, func() -> String: return _all([_follows(free[0])])))
	if free:
		all.append(_order("Check every door on this floor. Find out who's alive.", _doors))
	all.append({say = "What do we know so far?", once = Dialogue.NOW, do = func() -> Dictionary: return {says = _knows(one), answers = _answers(one).filter(func(each: Dictionary) -> bool: return each.say != "What do we know so far?")}})
	all.append({say = "How much food and water do we have?", once = Dialogue.NOW, do = func() -> Dictionary: return {says = _stock(), answers = _answers(one).filter(func(each: Dictionary) -> bool: return each.say != "How much food and water do we have?")}})
	all.append({say = "Carry on as before. I'll look around first.", do = func() -> Dictionary: return _ends(BriefingTalk.CARRIES_ON.pick_random())})
	return Topic.to_that(all)


## `gives` returns what the Lieutenant says to it.
func _order(words: String, gives: Callable) -> Dictionary:
	return {say = words, do = func() -> Dictionary:
		is_on = false # they have something to do now
		return _ends(gives.call())}


func _ends(words: String) -> Dictionary:
	is_on = false
	return {says = words, ends = true, answers = []}


## She passes it on. Whoever cannot do it says so.
func _all(went: Array) -> String:
	return (BriefingTalk.PASSES_ON if not false in went else BriefingTalk.NOT_ALL).pick_random()


func _sends(who: Officer, errand: String) -> bool:
	var goes := _game.alife.orders.send_for(who, errand, Quartermaster.SENT_FOR[errand], Quartermaster.REACH)
	who.say(PoliceTalk.ORDERED["goes"].pick_random() if goes else OrdersTalk.TOO_FAR.pick_random(), "", 0.0)
	return goes


func _posts(who: Officer, what: String) -> bool:
	var at: String = Building.short(_head().place) if what == "guard" else ""
	var plan := {what = what, floor = _game.building.floor_of(_head().place), place = at, x = NAN, hours = HOURS, after = "base"}
	var says := _game.alife.orders.take_plan(who, plan)
	who.say(BriefingTalk.PATROLS.pick_random() if what == "patrol" and _game.alife.orders.order_of(who) else says, "", 0.0)
	return not _game.alife.orders.order_of(who).is_empty()


func _follows(who: Officer) -> bool:
	who.say(_game.alife.orders.take(who, "follow"), "", 0.0)
	return who.comes_with_me()


func _doors() -> String:
	_game.alife.door_rounds.again(_game.building.floor_of(_head().place))
	return BriefingTalk.DOORS.pick_random()


## Only what they really know.
func _knows(one: Officer) -> String:
	var known := []
	var tells_it := func(each: Officer) -> bool: return not each.mind.senses.last_known(Mind.IT).is_empty() or each.mind.lessons.keys().any(each.mind.knows_that)
	known.append(BriefingTalk.KNOWS_IT if ([one] + _troopers()).any(tells_it) else BriefingTalk.KNOWS_NOT)
	if _game.alife.police_radio.wants_part():
		known.append(BriefingTalk.RADIO)
	if _game.building.post_shut:
		known.append(BriefingTalk.STAIRS)
	return " ".join(known)


func _stock() -> String:
	var keeper := _game.alife.quartermaster
	return BriefingTalk.STOCK % [keeper.count("food"), keeper.count("water"), QuartermasterTalk.lasts(minf(keeper.days("food"), keeper.days("water")))]


# --- keeping it -----------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {is_open = is_open, until = _until}


func from_save(kept: Dictionary) -> void:
	is_open = kept.get("is_open", false)
	_until = kept.get("until", 0.0)
	is_on = false
