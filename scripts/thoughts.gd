class_name Thoughts
extends RefCounted
## What goes through people's heads (`game.alife.thoughts`). Every now and then one thought comes up in each of them, out of what
## they saw, know and feel. It is kept in `mind.thought`, so that the screen for watching people shows it, and sometimes they
## say it: to whoever stands beside them, to the survivor, or to nobody. Speaking makes noise like all speaking does.
##
## The dead weigh most. `mind.losses` has everybody whom they saw die, or were told about by somebody who did. It comes back for
## days, more often the closer they were. Words are in ThoughtsTalk.
##
## Soldiers do not talk about their own dead here, that is up to the squad.

## Hours between two thoughts, and how much later the first one comes when time was skipped.
const EVERY := Vector2(0.4, 1.0)
## How likely they say it, to somebody and to themselves. The second goes up for people who are noisy, lonely or shaken.
const SAYS_TO := 0.5
const SAYS_ALONE := 0.1
const NOISY := 0.15
const LONELY := 0.2
const SHAKEN := 0.2
## So much more likely when it is about somebody who died.
const DEAR := 1.5
## Hours between two spoken thoughts in the same place, and until the same death is spoken of again by the same person.
const PLACE_RESTS := 0.12
const SAME_LOSS := 2.0
## What a death weighs against everything else, and hours after which it is only half of that.
const WEIGHS := {"close": 7.0, "known": 3.5, "foe": 1.5, "stranger": 2.0}
const FADES := {"close": 150.0, "known": 48.0, "foe": 30.0, "stranger": 36.0}
## What it weighs at the worst for those who grieve, by how much it hurts them, see Trauma. How much of that decides how they take
## it, and what each way of grieving sounds like. The numbers above are for the others.
const PAIN := 9.0
const HURTS := 0.15
const WAYS := {"fears": "scared", "rages": "angry", "withdraws": "sad", "carries_on": "calm"}
## So many hours a death is fresh. After FORGETS nobody brings it up any more.
const FRESH := 10.0
const FORGETS := {"close": 700.0, "known": 240.0, "foe": 120.0, "stranger": 160.0}
const MOST := 8
## How near somebody has to stand to be talked to, and a soldier's death is noticed in the dark.
const NEAR := 170.0
const TO_ME := 260.0
## They keep quiet as long as they are this sure of where it is.
const HUSH := 0.2
## Of these a thought holds for so long as an answer to "How are you holding up?".
const LASTS := 6.0
const LOOKS := 1.0
const BODY := "body folk:"
const NOT_AGAIN := 40
## Below or above these a feeling is worth a thought.
const LOW := 0.45
const VERY_LOW := 0.2
const FEARS := 0.3

## By id: the hour of the next thought.
var _next := {}
var _quiet_until := {}
var _said: Array[String] = []
var _wait := 0.0
var _game: Game


func _init(game: Game) -> void:
	_game = game


func _now() -> float:
	return _game.traces.now()


# --- the dead ------------------------------------------------------------------------------------------------------------------

## `one` saw `dead` die. `by` is null when they did not see who did it.
func saw_die(one: Soldier, dead: Soldier, by: Object) -> void:
	if one.mind == null or one.mind.is_its_own():
		return
	_keep(one.mind, {id = dead.id_of(), name = name_for(one, dead), close = closeness(one, dead), how = "saw", by = Alife.id_of(by) if by else "", kind = kind_of(dead), at = _now(), said = -INF})


## A soldier died. Everybody else who lives here and was near remembers it as well.
func soldier_died(man: Soldier, by: Object) -> void:
	for one: Folk in _game.alife.alive():
		if one.is_awake() and one.place == man.place and _game.alife._notices_death(one, man, by):
			saw_die(one, man, by if by and _game.alife.has_noticed(one, by) else null)


## They came upon the body of somebody whom they knew. `body` is what Mind.found calls it.
func found_dead(one: Person, body: String) -> void:
	var dead := _game.alife.person(body.trim_prefix(BODY)) as Folk if body.begins_with(BODY) else null
	if one is not Soldier or dead == null or one.mind.is_its_own() or _loss(one, dead.id_of()).get("how", "told") != "told":
		return
	var close := closeness(one, dead)
	if close != "stranger":
		_keep(one.mind, {id = dead.id_of(), name = name_for(one, dead), close = close, how = "found", by = "", kind = kind_of(dead), at = _now(), said = -INF})


func _keep(mind: Mind, loss: Dictionary) -> void:
	mind.losses = mind.losses.filter(func(old: Dictionary) -> bool: return old.id != loss.id)
	mind.losses.append(loss)
	if mind.losses.size() > MOST:
		var least: Dictionary = mind.losses.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if _weight(a, mind) <= _weight(b, mind) else b)
		mind.losses.erase(least)


static func kind_of(dead: Soldier) -> String:
	return "police" if dead is Officer else ("civilian" if dead is Folk else "soldier")


static func name_for(_one: Soldier, dead: Soldier) -> String:
	return dead.spoken_name() if dead is Folk else dead.surname()


## How they stood to each other: "close", "known", "foe", or "stranger" for somebody they never had to do with.
func closeness(one: Soldier, dead: Soldier) -> String:
	if one is Folk and _game.alife.is_one_of_theirs(one, dead.id_of()) or one is Officer and dead is Officer:
		return "close"
	var opinions := one.mind.opinions
	var likes := opinions.of(dead.id_of())
	if likes >= Opinions.LIKES:
		return "close"
	if likes <= Opinions.DISLIKES:
		return "foe"
	return "known" if opinions.has_any(dead.id_of()) or one is not Folk and _game.squad.rescue.with.has(dead.id_of()) else "stranger"


func _age(loss: Dictionary) -> float:
	return _now() - loss.at


func _phase(loss: Dictionary) -> String:
	return "fresh" if _age(loss) < FRESH else "later"


func _weight(loss: Dictionary, mind: Mind = null) -> float:
	if mind and loss.close != "foe": # nobody grieves for those, but they have something to say about it
		return PAIN * mind.trauma.pain_of(loss.id)
	return WEIGHS[loss.close] * (0.5 if loss.how == "told" else 1.0) * pow(0.5, _age(loss) / FADES[loss.close]) if _age(loss) < FORGETS[loss.close] else 0.0


## How they take things: "angry", "scared", "calm" or "sad".
static func tone_of(one: Soldier) -> String:
	if one.mind.trauma.weight() > HURTS:
		return WAYS[one.mind.trauma.way()]
	if one is Folk and one.data.temper > 0.6:
		return "angry"
	var nerve := one.mind.nerve()
	return "scared" if nerve < 0.35 else ("calm" if nerve > 0.7 else "sad")


# --- thinking --------------------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOKS
	for one: Soldier in _game.alife.everybody():
		if one.mind and one.is_out() and one.is_awake() and _is_due(one):
			thinks(one)
	for one: Convert in _game.converts.alive():
		if one.does == Convert.Does.ROAMS and not one.is_open() and not one.is_talking() and _is_due(one) and randf() < SAYS_ALONE + NOISY and _is_quiet_in(one.place):
			_quiet_until[one.place] = _now() + PLACE_RESTS
			_game.speech.say(ThoughtsTalk.CONVERTS.pick_random(), one, Speech.LOW)


func _is_due(one: Person) -> bool:
	var id := one.id_of()
	var at: float = _next.get(id, -INF)
	if _now() < at:
		return false
	_next[id] = _now() + randf_range(EVERY.x, EVERY.y) * (1.0 if _now() - at < EVERY.x else randf()) # after a night they do not all think at once
	return _now() - at < EVERY.x


## A thought comes up, and maybe they say it. Returns the thought.
func thinks(one: Soldier) -> Dictionary:
	var next := _picks(one)
	if next.is_empty():
		return {}
	one.mind.thought = next
	if not _can_speak(one):
		return next
	var near := listener(one)
	var chance: float = SAYS_TO if near else SAYS_ALONE + _mutters(one)
	if randf() < chance * (DEAR if next.has("loss") else 1.0):
		says(one, next, near)
	return next


func _mutters(one: Soldier) -> float:
	return NOISY * one.voice() + LONELY * (one.anxiety if one is Civilian else 0.0) + SHAKEN * (1.0 - one.needs.levels.sanity)


func _picks(one: Soldier) -> Dictionary:
	var all := []
	for loss: Dictionary in one.mind.losses:
		if _now() - loss.said > SAME_LOSS and not (one is not Folk and loss.kind == "soldier"):
			all.append([_weight(loss, one.mind), "loss", loss])
	var words := _others(one)
	for what: String in words:
		var worth := fits(one, what)
		if worth > 0.0:
			all.append([worth, what, null])
	var dice: float = randf() * all.reduce(func(sum: float, each: Array) -> float: return sum + each[0], 0.0)
	for each: Array in all:
		dice -= each[0]
		if dice <= 0.0:
			return _of_loss(one, each[2]) if each[1] == "loss" else _of_other(one, each[1])
	return {}


static func _others(one: Soldier) -> Dictionary:
	return ThoughtsTalk.POLICE_OTHER if one is Officer else (ThoughtsTalk.OTHER if one is Folk else ThoughtsTalk.MILITARY_OTHER)


func _of_loss(one: Soldier, loss: Dictionary) -> Dictionary:
	return {what = "loss", loss = loss.id, words = loss_words(one, loss), at = _now()}


func _of_other(one: Soldier, what: String) -> Dictionary:
	var who := _whom(one, what)
	return {what = what, words = _fresh_one(_others(one)[what]).format({who = who, Who = _first(who)}), at = _now()}


## How much a thought weighs right now, 0 when it is not true for them.
func fits(one: Soldier, what: String) -> float:
	var levels := one.needs.levels
	var mind := one.mind
	match what:
		"": return 1.0
		"saw_it": return 3.0 * pow(0.5, (_now() - mind.met_it) / 8.0) if _now() - mind.met_it < 48.0 else 0.0
		"starving": return 3.0 if levels.food < VERY_LOW else 0.0
		"hungry": return 1.5 if levels.food < LOW and levels.food >= VERY_LOW else 0.0
		"thirsty": return 2.0 if levels.water < LOW else 0.0
		"tired": return 1.5 if levels.rest < LOW * 0.7 else 0.0
		"hurt": return 2.0 if levels.health < 0.6 else 0.0
		"dark": return 1.0 if _game.alife.light_at(one.place, one.x) < 0.1 else 0.0
		"noise": return 1.0 if mind.heard.any(func(it: Dictionary) -> bool: return not it.mine and not it.is_it and it.what in ["noise", "bang", "steps", "knock", "cans"] and _now() - it.at > 0.1 and _now() - it.at < 1.5) else 0.0
		"holes", "light", "alone", "faces": return 0.6 if mind.knows_that(what) else 0.0
		"lonely": return 3.0 * one.anxiety if one is Civilian and one.anxiety > 0.5 and listener(one) == null else 0.0
		"fears_home": return 2.0 if one is Civilian and one.living() and one.living().band.home != "" and mind.fears(one.living().home_path()) > FEARS else 0.0
		"gas": return 1.0 if mind.keep_out.gas.values().any(func(gas: Array) -> bool: return gas[0] > 1 and _now() - gas[1] < 12.0) else 0.0
		"shaken": return 2.0 if levels.sanity < LOW else 0.0
		"grateful", "bitter": return 1.2 if _whom(one, what) else 0.0
	return 0.0


## Of whom they think with gratitude, or the opposite, by the strongest thing that this one did to them. "" for nobody.
func _whom(one: Soldier, what: String) -> String:
	if not what in ["grateful", "bitter"]:
		return ""
	var best := {}
	for each: Dictionary in one.mind.opinions.all:
		var fits_it: bool = each.how == "me" and (each.what in ["fed", "watered", "treated", "rescued", "saved", "took_in"] if what == "grateful" else each.what in ["insult", "robbed", "stole", "shot", "broke_in", "held_up", "threatened"])
		if fits_it and each.who != Mind.IT and (best.is_empty() or absf(each.worth) > absf(best.worth)):
			best = each
	if best.is_empty():
		return ""
	var called := _game.alife.social.name_of(best.who)
	return "" if called == "somebody" else called


# --- words ------------------------------------------------------------------------------------------------------------------------

static func _first(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


## One that was not said for the longest time.
func _fresh_one(from: Array) -> String:
	var fits_it := from.filter(func(line: String) -> bool: return not line in _said)
	return (fits_it if fits_it else from).pick_random()


func loss_words(one: Soldier, loss: Dictionary, to_me := false) -> String:
	var phase := _phase(loss)
	var from := []
	if one is Officer:
		var kind: String = {"police": "colleague", "soldier": "soldier"}.get(loss.kind, "stranger" if loss.close == "stranger" else "civilian")
		from = ThoughtsTalk.POLICE_LOSS[kind][phase]
	elif one is not Folk:
		from = ThoughtsTalk.MILITARY_LOSS["stranger" if loss.close == "stranger" else "civilian"][phase]
	elif loss.how == "told":
		from = ThoughtsTalk.TOLD
	elif loss.how == "found":
		from = ThoughtsTalk.FOUND if phase == "fresh" else ThoughtsTalk.LOSS[loss.close].later.any
	elif loss.kind == "soldier" and loss.close != "close":
		from = ThoughtsTalk.SOLDIER_LOSS[phase]
	else:
		var words: Dictionary = ThoughtsTalk.LOSS[loss.close][phase]
		from = words.any + words.get(tone_of(one), []) + words.get(tone_of(one), []) # their own way comes up more often
		if loss.close != "stranger":
			from = from + (ThoughtsTalk.BY_IT if _is_it(loss.by) else (ThoughtsTalk.BY_SOMEBODY if loss.by else []))
	var is_uniform := one is Officer or one is not Folk
	if loss.by == one.id_of():
		from = (ThoughtsTalk.DID_STRANGER if loss.close == "stranger" else ThoughtsTalk.DID_IT)["uniform" if is_uniform else ""]
	elif is_uniform and loss.by and one.mind.deaths.of(loss.id).get("side", "") == ("police" if one is Officer else "army"):
		from = ThoughtsTalk.OURS_DID if loss.close != "stranger" else ThoughtsTalk.OURS_DID.slice(1)
	elif loss.kind == "soldier" and loss.how == "saw" and _is_it(loss.by) and one is Civilian and not is_uniform and phase == "fresh":
		from = from + ThoughtsTalk.SOLDIER_BY_IT
	if to_me and loss.by == "player" and loss.close != "stranger":
		from = ThoughtsTalk.TO_KILLER
	var killer := _game.alife.social.name_of(loss.by) if loss.by else ""
	return _fresh_one(from).format({name = loss.name, killer = killer, Killer = _first(killer)})


func _is_it(id: String) -> bool:
	return id == Mind.IT or _game.alife.who_is(id) is Convert


## What they say when the survivor asks how they are, while something like that is on their mind. "" when it is not.
func answer(one: Soldier) -> String:
	var now := one.mind.thought
	if now.is_empty() or _now() - now.at > LASTS or not now.has("loss"):
		return ""
	var loss := _loss(one, now.loss)
	return loss_words(one, loss, true) if loss and loss.close != "stranger" else ""


static func _loss(one: Soldier, id: String) -> Dictionary:
	for loss: Dictionary in one.mind.losses:
		if loss.id == id:
			return loss
	return {}


# --- saying it ---------------------------------------------------------------------------------------------------------------------

func _is_quiet_in(place: String) -> bool:
	return _now() >= _quiet_until.get(place, 0.0)


func _can_speak(one: Soldier) -> bool:
	return _is_quiet_in(one.place) and ServiceTalk.may_talk(_game, one) and not _game.speech.is_in_exchange(one) and one.mind.sure_of(Mind.IT) < HUSH and not _game.alife.greetings.waits_for_me(one)


## Who stands near enough to be told, or null.
func listener(one: Soldier) -> Soldier:
	for other: Soldier in _game.alife.everybody():
		if other != one and other.mind and other.place == one.place and absf(other.x - one.x) < NEAR and other.is_awake() and one.mind.senses.has(other.id_of()) and ServiceTalk.may_talk(_game, other) \
				and not _game.speech.is_in_exchange(other) and one.mind.opinions.of(other.id_of()) > Opinions.DISLIKES and not _game.alife.is_hostile(one, other) and not _game.alife.is_hostile(other, one):
			return other
	return null


func _sees_me(one: Soldier) -> bool:
	return one.place == _game.shown_place() and one.is_shown() and absf(one.x - _game.survivor.world_x) < TO_ME and _game.alife.social.sees(one, _game.survivor) and not Conversation.current(_game)


func says(one: Soldier, thought: Dictionary, near: Soldier = null) -> void:
	_quiet_until[one.place] = _now() + PLACE_RESTS
	var loss := _loss(one, thought.get("loss", ""))
	if loss:
		loss.said = _now()
	var duty := _game.alife.teams.duty
	if near == null and loss and _phase(loss) == "fresh" and one.is_shown(): # I hear that
		if not duty.may_tell(one, loss.id) or not _sees_me(one) and _game.alife.teams.tags.has(loss.id): # I know it, or they come to me with it
			return
		if absf(one.x - _game.survivor.world_x) < TO_ME:
			duty.told(one, loss.id)
	if near == null and _sees_me(one) and loss and one.memory.get("met", false) and one.mind.opinions.of("player") > Opinions.DISLIKES or loss and loss.by == "player" and _sees_me(one):
		thought.words = loss_words(one, loss, true)
		one.look_at_survivor()
		_told(thought.words)
		_game.speech.say(thought.words, one)
		return
	_told(thought.words)
	if near == null:
		_game.speech.say(thought.words, one, Speech.LOW)
		return
	var lines := [[one, thought.words]]
	if loss:
		lines.append_array(_replies(one, near, loss))
	_game.alife.social.begin(one, near, lines)


func _told(words: String) -> void:
	_said.erase(words)
	_said.append(words)
	if _said.size() > NOT_AGAIN:
		_said.pop_front()


func _replies(one: Soldier, other: Soldier, loss: Dictionary) -> Array:
	var theirs := _loss(other, loss.id)
	var fill := {name = loss.name}
	var say := func(from: Array) -> Array: return [other, (_fresh_one(from)).format(fill)]
	if other is not Folk:
		return [say.call(ThoughtsTalk.MILITARY_LISTENS)]
	if theirs and theirs.how != "told" and loss.how == "saw" and theirs.close != "stranger" and theirs.close != "foe" and loss.close != "foe":
		return [say.call(ThoughtsTalk.SHARES[_phase(loss)] if theirs.how == "saw" else ThoughtsTalk.SHARES_FOUND)]
	if theirs.is_empty() and loss.how == "saw" and loss.close != "stranger" and other.mind.opinions.has_any(loss.id) and not other.mind.found.has(BODY + loss.id): # the first they hear of it
		_keep(other.mind, loss.merged({how = "told", close = _closeness_to(other, loss.id), by = "", said = -INF}, true))
		other.mind.trauma.loses(loss.id, "told", one.place)
		return [say.call(ThoughtsTalk.HEARS_FIRST), [one, _fresh_one(ThoughtsTalk.TELLS_WHEN[_phase(loss)])]]
	if other is Officer:
		return [say.call(ThoughtsTalk.POLICE_LISTENS)]
	var likes := other.mind.opinions.of(one.id_of())
	if likes >= Opinions.LIKES:
		one.mind.trauma.was_comforted()
	return [say.call(ThoughtsTalk.COMFORTS if likes >= Opinions.LIKES else (ThoughtsTalk.COLD if likes < 0.0 else ThoughtsTalk.LISTENS))]


static func _closeness_to(one: Soldier, id: String) -> String:
	var likes := one.mind.opinions.of(id)
	return "close" if likes >= Opinions.LIKES else ("foe" if likes <= Opinions.DISLIKES else "known")
