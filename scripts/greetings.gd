class_name Greetings
extends RefCounted
## People who see somebody stop and ask them to talk (`game.alife.greetings`): the survivor, each other, and whatever only
## looks like a person. Whoever is asked may answer or walk on. What the survivor calls out to them is Hail, this is the
## other side of it.
##
## They ask only whom they see, and walk to where they see them. Nobody asks who runs, hides or fights, and nobody asks the same
## person again right away. As long as the soldiers do not know the survivor the talking is left to them.
##
## The survivor never has to go after anybody: they put down what they are at, come over, and begin a conversation of their
## own (Openers) as soon as that one stands still. Who walks on is let go. Soldiers do the same. Each of them does that about
## once a day, only with something to say (Openers), and if they are in the mood for it (Regard); on the way past they say hi
## (Welcomes) or nothing. A warning comes at any time, from further away, and also from somebody who does not stop for it. Whoever was called from further off comes as well (`comes_to_me`). Others
## who see the two stop for a second or two, look, and go on, see `around`.

enum Step {CALLS, WAITS, COMES}

const LOOKS_EVERY := 0.25
## Pixels: from here on they call out, and how close they come to each other.
const SEES := 340.0
const CLOSE := 75.0
## From so far somebody calls out a warning, and seconds between two of them.
const WARNS_FROM := 550.0
const WARNS_EVERY := 6.0
## Game hours until they ask the same one again, and until they think again about somebody whom they let pass.
const AGAIN := 1.0
const THINKS_AGAIN := 0.2
## Game hours in which nobody stops the survivor after somebody else did, or after any talk. An hour is three minutes.
const BETWEEN := 0.25
## Seconds until the other one answers, and until they let it be.
const ANSWERS_IN := 1.3
const GIVES_UP := 12.0

## Coming over to the survivor: so near they stand, seconds until they set off, how long a survivor stands still before they
## begin, how long they keep it up without getting nearer, and the longest of all, also for whoever was called.
const BESIDE_ME := 50.0
const SETS_OFF := 0.7
const STANDS_STILL := 0.4
const KEEPS_UP := 5.0
const COMES_FOR := 8.0
const COMES_WHEN_CALLED := 14.0
## After so many seconds of walking away from them they have understood. Nobody goes after the survivor.
const WALKED_OFF := 1.2
## From further away than this they hurry. A survivor who is that fast runs from them.
const HURRIES_FROM := 150.0
const RUNS := 135.0
## Seconds that they go on to where they saw the survivor last.
const LOSES := 1.0
## Game hours until the same one stops the survivor again: about a day, or half of one after a talk that the
## survivor began. When something came between they try it after the last one.
const DAILY := Vector2(20.0, 28.0)
const TALKED_AGAIN := 12.0
const TRIES_AGAIN := 1.0
## An officer with something for the detective does not forget it because the detective walked on: hours until each new try. After
## the last one it is once a day again.
const FOR_DETECTIVE := [1.0, 3.0, 6.0]
## The same when it was not the detective who left, but a noise or a danger came between.
const FOR_DETECTIVE_SOON := 0.3
## How near the survivor has to stand to a soldier for that, for how many seconds, and from where one calls them over.
const BEFORE_SOLDIER := 95.0
const BEFORE_SOLDIER_FOR := 0.8
const SOLDIER_CALLS := 260.0

## Whoever sees somebody talk to the survivor stops and looks for so many seconds, and so does the one who has just talked.
const JOINS_FROM := 420.0
const LOOKS_FOR := Vector2(1.0, 2.0)

## Those that are going on: {one, whom (an id), step, left, waited, gap, reason, talks}, and with the survivor {walks, lost,
## still, walked, called} as well. Soldiers have their own, see `walks_over`.
var going: Array = []
## Who has stopped to look at the survivor: {one, left}.
var around: Array = []
## The soldier who has something to say: {one, waited, still, walked, reason, talks}, or {}.
var _army := {}
## Who has looked at the talk that goes on.
var _looked := {}
## Whom the survivor talks to, what that one was at, and what they thought of the survivor before.
var _talks := {}
var _before_soldier := 0.0
## By "who whom": the hour from which on they may ask again.
var _next := {}
var _me_next := 0.0
## By id: from what hour on they come again although it is not a day yet, and how often I have walked on so far.
var _soon := {}
var _walked_on := {}
## By id: what an officer did not get to say to the detective. It comes first when I talk to them now.
var _unsaid := {}
## What the survivor has been told, by the key of the reason: until what hour nobody has to say it again. See Openers.
var told := {}
var _warned := 0.0
## Somebody got no answer. Until the player touches a key or the mouse nobody else comes to talk or says hi.
var _no_answer := false
var _wait := 0.0
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- for others ----------------------------------------------------------------------------------------------------------------

## Whether they stand there because they asked somebody, or were asked.
func holds(one: Person) -> bool:
	return not _of(one).is_empty() or stands_around(one)


## Whether they are on the last steps to somebody who said yes, or on the way to the survivor.
func walks(one: Person) -> bool:
	var each := _of(one)
	if each.is_empty():
		return false
	return each.one == one and (each.walks if each.whom == "player" else each.step == Step.COMES)


## Whether they have stopped for a moment to look at the survivor, and do not want anything themselves.
func stands_around(one: Person) -> bool:
	return not _place_of(one).is_empty()


func _place_of(one: Person) -> Dictionary:
	for each: Dictionary in around:
		if each.one == one:
			return each
	return {}


func waits_for_me(one: Person) -> bool:
	var each := _of(one)
	return not each.is_empty() and each.whom == "player" or _army and _army.one == one


## Whether a talk with them would be their idea. Whoever only came because the survivor called did not begin it.
func began(one: Person) -> bool:
	return waits_for_me(one) and not _of(one).get("called", false)


## They stood there for a minute and nobody said anything. What they came for is still to be said, unless some of it was
## answered, so they try it once more later.
func gets_no_answer(one: Person, was_answered: bool) -> void:
	_no_answer = true
	if not was_answered:
		never_said(one, why_of(one))
		if reason_of(one) == "meet":
			one.memory.met = false
		_next[one.id_of() + " player"] = _game.traces.now() + TRIES_AGAIN
	going.erase(_of(one))
	one.gives_up_talk()


func is_left_alone() -> bool:
	return _no_answer


## The player did something.
func is_back() -> void:
	_no_answer = false


## The same, or they talk to the survivor already. They have no ear for others then.
func wants_me(one: Person) -> bool:
	return waits_for_me(one) or one.is_talking()


## Why they stopped the survivor, one of Openers.all, or {} if they did not.
func why_of(one: Person) -> Dictionary:
	if _army and _army.one == one:
		return _army.reason
	return _of(one).reason if waits_for_me(one) else {}


## The same in one word, or "".
func reason_of(one: Person) -> String:
	return why_of(one).get("what", "")


## Who the other one is, or null.
func partner(one: Person) -> Object:
	var each := _of(one)
	return null if each.is_empty() else (_game.alife.who_is(each.whom) if each.one == one else each.one)


func _of(one: Person) -> Dictionary:
	for each: Dictionary in going:
		if each.one == one or each.whom != "player" and each.step != Step.CALLS and each.whom == one.id_of():
			return each
	return {}


# --- every frame ---------------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	for each: Dictionary in going.duplicate():
		if not is_instance_valid(each.one) or not (_with_me(each, delta) if each.whom == "player" else _with_them(each, delta)):
			going.erase(each)
	_warned -= delta
	_mind_talk()
	_mind_army(delta)
	for each: Dictionary in around.duplicate():
		if not is_instance_valid(each.one) or not _stands_there(each, delta):
			around.erase(each)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOKS_EVERY
	for one: Folk in _game.alife.alive():
		if one is not Civilian or not _of(one).is_empty():
			continue
		_looks_at_me(one) # that comes first
		if one is not Officer and not holds(one) and is_free(one):
			_looks(one)
	_mind_soldiers()


## Whether they have time and a mind for it. In a group it is the one in front who talks.
func is_free(one: Civilian) -> bool:
	return one.is_fit() and one.living() != null and not one.living().is_shared() and _game.alife.band_of(one).leader() == one and not _game.alife.company.is_with_soldiers(one) and _game.alife.social.has_time(one) and not _game.speech.is_in_exchange(one)


## Whoever is asked puts down what they are at. Only what cannot wait goes on.
func could_stop(one: Civilian) -> bool:
	var band := _game.alife.band_of(one)
	return one.is_fit() and one.living() != null and not one.living().is_shared() and not _game.alife.partners.has(one) and not one.living().job.has("who") and not band.wants in [Band.Wants.FIGHT, Band.Wants.FLEE, Band.Wants.HIDE] and one.mind.sure_of(Mind.IT) < 0.5 and not one.is_talking() and not _game.alife.social.holds(one) and not _game.alife.company.is_with_soldiers(one) and not _game.medics.uses(one) and not _game.speech.is_in_exchange(one)


func _looks(one: Civilian) -> void:
	var now := _game.traces.now()
	_game.alife.quarrels.looks(one) # that comes first
	if one.is_chatting():
		return
	var senses := one.mind.senses
	for id: String in senses.knows:
		if id == Mind.IT or id == "player" or not senses.has(id) or now < _next.get(one.id_of() + " " + id, -INF):
			continue
		var seen := senses.last_known(id)
		if seen.is_empty() or seen.place != one.place or absf(seen.x - one.x) > SEES or one.mind.opinions.of(id) <= Opinions.DISLIKES or not _may_ask(one, id, absf(seen.x - one.x)):
			continue
		if randf() > eagerness(one):
			_next[one.id_of() + " " + id] = now + THINKS_AGAIN
			continue
		ask(one, id)
		return


## From 0 to 1. Nearly everybody asks, the lonely always, the careful think twice.
static func eagerness(one: Civilian) -> float:
	return clampf(0.95 + 0.4 * (one.anxiety - Company.AT_FIRST) - 0.25 * one.data.careful, 0.4, 1.0)


func _may_ask(one: Civilian, id: String, gap: float) -> bool:
	var other := _game.alife.who_is(id)
	if other == null or _game.alife.is_hostile(one, other):
		return false
	if other is Convert:
		return not other.is_open()
	if other is not Civilian or other is Officer or _game.alife.band_of(one) == _game.alife.band_of(other) or holds(other) or not other.is_awake():
		return false
	return gap > Alife.TALKS and _game.traces.now() >= _game.alife.social.next_talk(one, other) # nearer than that they talk anyway


## The survivor is at something that nobody interrupts, or soldiers or officers have their own questions first.
func is_player_busy() -> bool:
	return Conversation.current(_game) != null or _game.hail.step != Hail.Step.NOTHING or _game._dying or _game.is_seized() or _game.is_busy_elsewhere() or _game.survivor.is_hidden() or _is_soldiers_turn()


func _is_soldiers_turn() -> bool:
	return _game.alife.everybody().any(func(man: Soldier) -> bool: return man.is_shown() and man.is_awake() and (_game.alife.holding.asks(man) if man is Folk else not _game.squad.is_cleared()))


func ask(one: Civilian, id: String, why := {}) -> void:
	var now := _game.traces.now()
	_next[one.id_of() + " " + id] = now + AGAIN
	if id != "player":
		_next[id + " " + one.id_of()] = now + AGAIN
	var each := {one = one, whom = id, step = Step.CALLS, left = ANSWERS_IN, waited = 0.0, gap = INF, reason = why, talks = false}
	if id == "player":
		_has_begun(one, why)
		each = _comes(each)
	going.append(each)
	_put_down(one)
	_face(one, one.mind.senses.last_known(id).x)
	one.say(CivilianTalk.asks_to_talk(one, id, each.reason), "", 0.0)


## The survivor called them from further off. They come, and it is up to the survivor to say why.
func comes_to_me(one: Civilian) -> bool:
	if not _has_time_for_me(one) or not one.mind.senses.has("player") or not _of(one).is_empty():
		return false
	going.append(_comes({one = one, whom = "player", left = 0.0, waited = SETS_OFF, gap = INF, reason = {}, talks = false, called = true}))
	_put_down(one)
	return true


func _comes(each: Dictionary) -> Dictionary:
	around.erase(_place_of(each.one))
	return each.merged({step = Step.COMES, left = KEEPS_UP, walks = false, lost = 0.0, still = 0.0, walked = 0.0}, true)


static func _put_down(one: Civilian) -> void:
	one.stand_still()
	if one.does != Soldier.Does.STANDS:
		one.pose = ""
		one.start(Soldier.Does.STANDS)


## That was their talk for today, and nobody else has to come with the same.
func _has_begun(one: Person, why: Dictionary) -> void:
	var now := _game.traces.now()
	Openers.use_up(_game, why)
	_me_next = now + BETWEEN
	_next[one.id_of() + " player"] = now + randf_range(DAILY.x, DAILY.y)
	_soon.erase(one.id_of())


## They called me and never got to say it, so it does not count as said.
func never_said(one: Person, why: Dictionary, came_between := false) -> void:
	told.erase(why.get("key", ""))
	if why.get("what", "") == "briefing":
		_game.alife.briefing.was_missed()
	var id := one.id_of()
	if not why or not one is Officer or not one.is_player_police():
		return
	if why.what in ["job", "back", "briefing"]:
		_unsaid[id] = why
	if came_between:
		_soon[id] = _game.traces.now() + FOR_DETECTIVE_SOON
	elif _walked_on.get(id, 0) < FOR_DETECTIVE.size():
		_soon[id] = _game.traces.now() + FOR_DETECTIVE[_walked_on.get(id, 0)]
		_walked_on[id] = _walked_on.get(id, 0) + 1


func unsaid(one: Person) -> Dictionary:
	return _unsaid.get(one.id_of(), {})


## The survivor heard it and wants to hear it again in so many hours.
func comes_back(one: Person, key: String, hours: float) -> void:
	told.erase(key)
	_soon[one.id_of()] = _game.traces.now() + hours


## What they come to the survivor with now, or {}: a warning at any time, everything else about once a day, if they feel like
## it, and not right after they have said hi.
func _would_say(one: Person) -> Dictionary:
	var now := _game.traces.now()
	if is_player_busy() or _me_next == INF or _no_answer:
		return {}
	var why := Openers.choose(_game, one, true)
	if why:
		return why
	if is_at_work(one) or now < _me_next or now < _soon.get(one.id_of(), _next.get(one.id_of() + " player", -INF)) or _game.welcomes.has_greeted(one):
		return {}
	why = Openers.choose(_game, one)
	return why if why and Regard.comes_for(_game, one, why.kind) else {}


## In the middle of a job. They keep at it unless it is urgent, and say hi without stopping.
static func is_at_work(one: Person) -> bool:
	return one is Civilian and (one.does == Soldier.Does.WORKS or one.living() != null and one.living().job.get("there", false))


## Somebody who has no time to stop, or is too far off, calls a warning out to the survivor. True when they did.
func _warns(one: Person) -> bool:
	if _warned > 0.0 or _me_next == INF or _game._dying or _game.is_seized() or not one.is_shown() or not one.is_awake() or one.is_in_fight() or one.is_talking() or one.mind.senses.has(Mind.IT) or not one.mind.senses.has("player") or _is_soldiers_turn():
		return false
	if one is Civilian and (one.living() == null or _game.alife.band_of(one).wants in [Band.Wants.FIGHT, Band.Wants.HIDE] or _game.alife.holding.has(one)) or _game.alife.is_hostile(one, _game.survivor):
		return false
	var why := Openers.choose(_game, one, true)
	if not why.get("what", "") in ["it", "face", "gas"] or absf(one.mind.senses.last_known("player").x - one.x) > WARNS_FROM:
		return false
	_warned = WARNS_EVERY
	Openers.use_up(_game, why)
	_face(one, one.mind.senses.last_known("player").x)
	_game.speech.say(CopTalk.theirs(Openers.calls(one, why, true).pick_random(), one, _game), one)
	return true


static func _face(one: Person, x: float) -> void:
	if absf(x - one.x) > 2.0:
		one.facing = signf(x - one.x)


# --- with the survivor ---------------------------------------------------------------------------------------------------------

## Whether they would leave what they are at for a word with the survivor. In a group everybody may.
func _has_time_for_me(one: Civilian) -> bool:
	if not could_stop_for_me(one) or one.is_busy() or not one.does in [Soldier.Does.STANDS, Soldier.Does.WALKS, Soldier.Does.LISTENS, Soldier.Does.GUARDS, Soldier.Does.WORKS]:
		return false
	return Threat.in_view(_game) != Threat.Weapon.GUN and not _game.alife.is_hostile(one, _game.survivor) and one.mind.opinions.of("player") > Opinions.DISLIKES


func could_stop_for_me(one: Civilian) -> bool:
	var alife := _game.alife
	if alife.partners.has(one) or alife.holding.has(one) or alife.gunpoint.holds(one) or alife.shouts.holds(one) or alife.gun_orders.holds(one) or alife.quarrels.is_in(one):
		return false
	if one is not Officer:
		return could_stop(one) and not _does_as_i_asked(one)
	var band := alife.band_of(one)
	return one.is_fit() and one.is_awake() and band.wants in [Band.Wants.REST, Band.Wants.ROAM, Band.Wants.DO] and one.does != Soldier.Does.WORKS and not one.is_talking() and one.mind.sure_of(Mind.IT) < GunOrders.WORRIED \
		and not alife.holding.asks(one) and not alife.holding.sends(one) and not alife.grille_watch.holds(one) and not one.is_with_somebody() and not alife.social.holds(one) and not _game.medics.uses(one) and not _game.speech.is_in_exchange(one)


## They said yes to something, so they do not stand about: they watch, look for something, or are on the way home.
func _does_as_i_asked(one: Civilian) -> bool:
	return _job_of(one) in ["watch", "look_for"] or (_game.favors.is_hosting(one) or _game.requests.is_told_inside(one)) and one.place != one.living().home_path()


## They see the survivor: either they want to talk, or they come to where somebody does already.
func _looks_at_me(one: Civilian) -> void:
	if not one.is_shown() or not one.mind.senses.has("player"):
		return
	if not _has_time_for_me(one) or absf(one.mind.senses.last_known("player").x - one.x) > SEES or _no_answer:
		_warns(one)
	if not _has_time_for_me(one):
		return
	var gap := absf(one.mind.senses.last_known("player").x - one.x)
	if gap <= SEES and not going.any(func(each: Dictionary) -> bool: return each.whom == "player"):
		var why := _would_say(one)
		if why:
			ask(one, "player", why)
			return
	if gap <= JOINS_FROM and not _looked.has(one.id_of()) and _is_somebody_with_me(one):
		_looked[one.id_of()] = true
		if not _game.welcomes.has_greeted(one) and Regard.does(_game, one) != Regard.Does.IGNORES:
			_game.welcomes.has_met(one)
			stops_a_moment(one)


## Somebody stands before the survivor and talks.
func _is_somebody_with_me(but: Person) -> bool:
	var talk := Conversation.current(_game)
	return talk != null and talk.with != null and talk.with != but and talk.with is Soldier


## They stop where they are and look at the survivor for so many seconds.
func stops_a_moment(one: Civilian, seconds := LOOKS_FOR) -> void:
	if is_at_work(one) or stands_around(one) or not _of(one).is_empty() or not _has_time_for_me(one):
		return
	around.append({one = one, left = randf_range(seconds.x, seconds.y)})
	_put_down(one)


## However a talk with the survivor began: nobody stops them for a while after it, and whoever it was looks after them for a moment.
func _mind_talk() -> void:
	var talk := Conversation.current(_game)
	var with := talk.with if talk else null
	if _talks and _talks.one != with:
		var one: Variant = _talks.one
		var was := _talks
		_talks = {}
		if is_instance_valid(one) and one is Civilian and one.is_shown() and not stands_around(one) and not one.mind.keep_out.bars(one.place) and one.mind.opinions.of("player") >= was.liked - 0.5 and _job_of(one) == was.job:
			stops_a_moment(one)
	if with == null:
		return
	var now := _game.traces.now()
	var id := with.id_of() + " player"
	_next[id] = maxf(_next.get(id, 0.0), now + TALKED_AGAIN)
	_me_next = maxf(_me_next, now + BETWEEN)
	_game.welcomes.has_met(with)
	if unsaid(with): # that is what this talk began with
		Openers.use_up(_game, unsaid(with))
		_soon.erase(with.id_of())
		_walked_on.erase(with.id_of())
		_unsaid.erase(with.id_of())
	if _talks.is_empty() and with.mind:
		_looked.clear()
		_talks = {one = with, liked = with.mind.opinions.of("player"), job = _job_of(with)}


func _job_of(one: Person) -> String:
	return one.living().job.get("deed", "") if one is Civilian and one.living() else ""


## One frame of coming over and beginning to talk. False when it is over.
func _with_me(each: Dictionary, delta: float) -> bool:
	var one: Civilian = each.one
	var talk := Conversation.current(_game)
	each.walks = false
	if talk and talk.with == one:
		each.talks = true
		_walked_on.erase(one.id_of())
		return true
	if each.talks:
		return false
	if is_player_busy() or not _has_time_for_me(one): # something came between, so they try again soon
		_next[one.id_of() + " player"] = _game.traces.now() + TRIES_AGAIN
		never_said(one, each.reason, true)
		_me_next = minf(_me_next, _game.traces.now()) if _me_next != INF else INF
		return false
	var seen := one.mind.senses.last_known("player")
	each.lost = 0.0 if one.mind.senses.has("player") else each.lost + delta
	if seen.is_empty() or seen.place != one.place or each.lost > LOSES: # I walked on
		never_said(one, each.reason)
		return false
	var me := _game.survivor
	var gap := absf(seen.x - one.x)
	each.waited += delta
	if each.waited < SETS_OFF:
		_face(one, seen.x)
		return true
	if gap < each.gap - 4.0 or gap <= Person.REACH:
		each.gap = gap
		each.left = maxf(each.left, KEEPS_UP * 0.5)
	each.left -= delta * (2.0 if absf(me.velocity) > RUNS else 1.0)
	each.walked = each.walked + delta if _walks_off(one.x) else 0.0
	if each.left <= 0.0 or each.waited > (COMES_WHEN_CALLED if each.get("called", false) else COMES_FOR) or each.walked > WALKED_OFF:
		one.say((PoliceTalk.by_rank(one, PoliceTalk.IT_CAN_WAIT, PoliceTalk.BOSS_IT_CAN_WAIT) if one is Officer and one.is_player_police() and each.reason else CivilianTalk.NEVER_MIND).pick_random(), "", 0.0)
		never_said(one, each.reason)
		return false
	if gap > Person.REACH - 4.0:
		each.still = 0.0
		each.walks = true
		one.go(seen.x + signf(one.x - seen.x) * BESIDE_ME, Person.HURRIES if gap > HURRIES_FROM else Person.WALKS, delta)
		return true
	_face(one, seen.x)
	each.still = each.still + delta if absf(me.velocity) < 20.0 and me.direction == 0.0 else 0.0
	if each.still > STANDS_STILL and CloseUp.can_open(_game) and _game.can_reach(one):
		one.use(_game)
	return true


## The survivor walks, and not towards whoever stands at `x`.
func _walks_off(x: float) -> bool:
	var me := _game.survivor
	return absf(me.velocity) > 20.0 and me.velocity * (me.world_x - x) > 0.0


## Whoever has stopped to look: only for a moment, where they are.
func _stands_there(each: Dictionary, delta: float) -> bool:
	var one: Civilian = each.one
	each.left -= delta
	if each.left <= 0.0 or one.is_talking() or _game.alife.social.holds(one) or not _has_time_for_me(one):
		return false
	var seen := one.mind.senses.last_known("player")
	if seen.is_empty() or seen.place != one.place:
		return false
	_face(one, seen.x)
	return true


# --- soldiers ------------------------------------------------------------------------------------------------------------------

## A soldier who knows the survivor calls them over when they come by, and takes the last steps himself, see `walks_over`.
## Whoever stops right before him does not have to begin either.
func _mind_soldiers() -> void:
	if _army:
		return
	var me := _game.survivor
	var man := _soldier_before_me() if absf(me.velocity) < 20.0 and me.direction == 0.0 else null
	_before_soldier = _before_soldier + LOOKS_EVERY if man else 0.0
	if man and _before_soldier >= BEFORE_SOLDIER_FOR and CloseUp.can_open(_game):
		_before_soldier = 0.0
		var why := _would_say(man)
		if why:
			_starts(man, why)
			_army.waited = SETS_OFF
			man.use(_game)
		return
	if man == null:
		man = _soldier_near(SOLDIER_CALLS)
		if man and man in _game.squad.men and _game.squad.task in [Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.POST] and not _game.squad.screening.uses(man) and not _game.squad.is_wary():
			var why := _would_say(man)
			if why.is_empty():
				return
			_starts(man, why)
			_game.squad._say(CopTalk.theirs(Openers.calls(man, _army.reason).pick_random(), man, _game), man)


func _starts(man: Soldier, why: Dictionary) -> void:
	_has_begun(man, why)
	_army = {one = man, waited = 0.0, still = 0.0, walked = 0.0, reason = why, talks = false, lived = 0.0}


func _soldier_before_me() -> Soldier:
	return _soldier_near(BEFORE_SOLDIER)


func _soldier_near(far: float) -> Soldier:
	if not _game.squad.is_cleared() or _me_next == INF or is_player_busy() or Threat.in_view(_game) == Threat.Weapon.GUN:
		return null
	for man: Soldier in _game.squad.everybody():
		if man.is_shown() and man.does in [Soldier.Does.STANDS, Soldier.Does.GUARDS] and man.is_open_to_talk() and not man.is_past_calling() and man.turns_away() == "" and _game.alife.social.has_time(man) \
			and _game.alife.social.sees(man, _game.survivor) and absf(man.x - _game.survivor.world_x) < far and _game.can_reach(man) == (far <= BEFORE_SOLDIER) and (_game.traces.now() >= _next.get(man.id_of() + " player", -INF) or not Openers.choose(_game, man, true).is_empty()):
			return man
	return null


## In place of what he would do in his free time, see Squad._have_day. True while he is on his way to the survivor.
func walks_over(man: Soldier, delta: float) -> bool:
	if _army.is_empty() or _army.one != man or _army.talks:
		return false
	var talk := Conversation.current(_game)
	if talk and talk.with == man:
		_army.talks = true
		return false
	var known := _game.squad.senses.last_known(SoldierSenses.PERSON)
	_army.lived = 0.0
	_army.waited += delta
	_army.walked = _army.walked + delta if _walks_off(man.x) else 0.0
	if talk or known.is_empty() or known.place != man.place or _army.waited > COMES_FOR or _army.walked > WALKED_OFF or _game.squad.is_wary() or is_player_busy():
		never_said(man, _army.reason, true)
		_army = {}
		return false
	if _army.waited < SETS_OFF:
		man.start(Soldier.Does.STANDS)
		_face(man, known.x)
		return true
	if absf(known.x - man.x) > Person.REACH - 4.0:
		_army.still = 0.0
		man.walk_to(known.x + signf(man.x - known.x) * BESIDE_ME, Soldier.WALKS, delta)
		return true
	man.start(Soldier.Does.STANDS)
	_face(man, known.x)
	var me := _game.survivor
	_army.still = _army.still + delta if absf(me.velocity) < 20.0 and me.direction == 0.0 else 0.0
	if _army.still > STANDS_STILL and CloseUp.can_open(_game) and _game.can_reach(man):
		_army.talks = true
		man.use(_game)
	return true


## It is over when the talk is, or when he has been given something else to do.
func _mind_army(delta: float) -> void:
	if _army.is_empty():
		return
	var talk := Conversation.current(_game)
	if is_instance_valid(_army.one) and talk and talk.with == _army.one:
		_army.talks = true
		return
	_army.lived += delta
	if _army.talks or _army.lived > 1.0 or not is_instance_valid(_army.one):
		_army = {}


# --- with each other -----------------------------------------------------------------------------------------------------------

func _with_them(each: Dictionary, delta: float) -> bool:
	var one: Civilian = each.one
	var other := _game.alife.who_is(each.whom) as Person
	each.waited += delta
	each.left -= delta
	if other == null or each.waited > GIVES_UP or not _game.alife.social.has_time(one) or other.place != one.place or not one.mind.senses.has(each.whom):
		return false
	var x: float = one.mind.senses.last_known(each.whom).x
	_face(one, x)
	match each.step:
		Step.CALLS:
			if each.left > 0.0:
				return true
			if other is Convert: # it says the same back, and lets them come
				_game.speech.say(other.answer(), other)
			elif not other.hears_call(one.place, one.x, Speech.TALK):
				return false
			elif _shouts_back(each, other as Civilian):
				return false
			elif not says_yes(other as Civilian, one):
				other.say(CivilianTalk.NO_TIME.pick_random(), "", 0.0)
				return false
			else:
				_face(other, one.x)
				other.pose = ""
				other.start(Soldier.Does.STANDS)
				other.say(CivilianTalk.STOPS.pick_random(), "", 0.0)
			each.step = Step.WAITS
			each.left = ANSWERS_IN
		Step.WAITS:
			if each.left <= 0.0:
				each.step = Step.COMES
		Step.COMES:
			if other is Convert and other.is_open() or other is Civilian and not _game.alife.social.has_time(other):
				return false
			if absf(x - one.x) <= CLOSE or one.go(x - signf(x - one.x) * CLOSE * 0.9, Soldier.WALKS, delta):
				if other is Civilian:
					_game.alife.social.at_once(one, other)
					_game.alife.social.meet(one, other)
				return false
	return true


## A stranger on their floor says hello, and they are not in the mood for it.
func _shouts_back(each: Dictionary, other: Civilian) -> bool:
	if not could_stop(other):
		return false
	going.erase(each)
	_game.alife.quarrels.looks(other)
	if other.is_chatting():
		return true
	going.append(each)
	return false


## Whether they stop for somebody who asks.
func says_yes(one: Civilian, asks: Person) -> bool:
	return could_stop(one) and not _game.alife.is_hostile(one, asks) and one.mind.opinions.of(asks.id_of()) > Opinions.DISLIKES and randf() < clampf(1.0 + 0.4 * (one.anxiety - Company.AT_FIRST) - 0.3 * one.data.temper - 0.2 * one.data.careful, 0.2, 1.0)


# --- keeping it ----------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	var now := _game.traces.now()
	for key: String in _next.keys():
		if _next[key] <= now:
			_next.erase(key)
	for key: String in told.keys():
		if told[key] <= now:
			told.erase(key)
	return {next = _next.duplicate(), me_next = _me_next, told = told.duplicate(), soon = _soon.duplicate(), walked_on = _walked_on.duplicate()}


func from_save(kept: Dictionary) -> void:
	going.clear()
	around.clear()
	_talks = {}
	_next = kept.get("next", {}).duplicate()
	told = kept.get("told", {}).duplicate()
	_soon = kept.get("soon", {}).duplicate()
	_walked_on = kept.get("walked_on", {}).duplicate()
	_army = {}
	_no_answer = false
	_looked.clear()
	_me_next = kept.get("me_next", 0.0)
