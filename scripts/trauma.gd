class_name Trauma
extends RefCounted
## What one person went through and cannot shake off (`mind.trauma`): who died, whether they saw it, found the body or were
## only told, and that they had been in its hands or killed somebody themselves. How much a death hurts comes from what they
## thought of the dead at that moment (Opinions): a stranger is with them for days, a close friend for nearly the whole game.
##
## It takes sanity, sleep and courage, keeps them away from where it happened, and comes back when they stand there again or
## see the monster. What it makes of them is up to `way`: some fear, some rage, some withdraw, some carry on. Nobody grieves
## for anybody whose death they do not know of. What they say about it is written elsewhere, by `pain_of`, `weight` and `way`.

## How bad each is for whoever loved them. `rank`: seeing it is worse than having heard of it before, never the other way round.
const KINDS := {
	"told": {worth = 0.6, rank = 1, words = "Was told that {who} is dead"},
	"found": {worth = 0.8, rank = 2, words = "Found {who} dead"},
	"saw": {worth = 1.0, rank = 3, words = "Saw {who} die"},
	"held": {worth = 0.4, rank = 0, words = "Was in its hands"},
	"killed": {worth = 0.5, rank = 0, words = "Killed {who}"},
}
## How near a dead person was to them: whom they hated, a stranger, and from `CLOSE` points of opinion on the closest friend.
const HATED := 0.03
const STRANGER := 0.15
const CLOSE := 70.0
## The bravest and the most timid take it so much lighter or harder.
const BEARS := Vector2(1.15, 0.9)
## Hours until it is over, for next to nothing and for the worst. A game has 672. It hardly eases at first.
const LASTS := Vector2(24.0, 820.0)
const EASES := 0.6
## Less than this leaves no mark at all, and so many at most stay with somebody.
const NOTHING := 0.05
const MOST := 12
## Each further one adds so much of the one before.
const NEXT := 0.4

const WAYS := {"fears": "Afraid ever since", "rages": "Angry and reckless", "withdraws": "Keeps to themselves", "carries_on": "Carries on"}
## The soldiers have no temper of their own on paper. Whoever is not in here goes by courage and temper.
const THEIRS := {"james": "withdraws", "conner": "rages", "pilot": "carries_on"}
## What is left of their courage at the worst.
const COURAGE := {"fears": 0.6, "rages": 1.25, "withdraws": 0.8, "carries_on": 0.92}
## How bad the place is where it happened, for good. Below Mind.AFRAID, or they would never leave home again.
const HAUNTS := {"fears": 0.27, "rages": 0.0, "withdraws": 0.24, "carries_on": 0.12}
## How much longer it takes until they talk to somebody again.
const SILENT := {"fears": 0.3, "rages": 0.3, "withdraws": 2.0, "carries_on": 0.0}

## Sanity that the moment itself takes, how far the weight drags it down over time, and how much of that in an hour.
const SHOCK := 0.25
const DRAGS_TO := 0.3
const DRAGS := 0.01
## How much of their sleep it takes, and how often in an hour they start up from it. After that they lie awake for a while.
const RESTLESS := 0.35
const NIGHTMARES := 0.12
const AWAKE_FOR := Vector2(0.2, 0.6)
const NIGHTMARE_TAKES := 0.02
## It comes back to them: from how much pain on, hours until the same one does again, sanity that it takes, and seconds for
## which they stop dead. Not while they have to fight or run.
const COMES_BACK := 0.25
const NOT_AGAIN := 8.0
const TAKES := 0.06
const STOPS := Vector2(1.5, 3.5)
## Talking helps a little. More than a quarter of it no talk ever takes away.
const HELPS := 0.03
const HELPS_MOST := 0.25

## [{what, who, called, place, at, pain, eased, back}]: `pain` from 0 to 1 as it was then, `back` when it last came back.
var all: Array = []
var _was_in := ""
var _saw_it := false
var _who: Person
var _game: Game


func _init(game: Game, who: Person) -> void:
	_game = game
	_who = who


# --- something happens ----------------------------------------------------------------------------------------------------------

## Somebody is dead, and they know it: "saw", "found" or "told". True when that was new, or worse than what they knew.
func loses(id: String, how: String, place: String) -> bool:
	if id == "" or id == _who.id_of() or id == Mind.IT or _who.mind.is_its_own():
		return false
	var had := of_dead(id)
	if had and KINDS[had.what].rank >= KINDS[how].rank:
		return false
	if had.is_empty():
		return _add(how, id, place, KINDS[how].worth * nearness(id))
	var more: float = KINDS[how].worth / KINDS[had.what].worth if KINDS[had.what].worth else 1.0 # what they thought of them back then still counts
	_shock(minf(1.0, had.pain * more) - had.pain)
	had.pain = minf(1.0, had.pain * more)
	had.what = how
	had.place = place
	return true


## They got away from it.
func was_held(place: String) -> void:
	for one: Dictionary in all:
		if one.what == "held": # once more is no new story
			one.at = _game.traces.now()
			one.place = place
			return
	_add("held", "", place, KINDS.held.worth * _bears())


## Whoever has it in them minds it less.
func did_kill(id: String, place: String) -> void:
	_add("killed", id, place, KINDS.killed.worth * (1.0 - 0.8 * _temper()) * maxf(nearness(id), 0.5))


func _add(what: String, id: String, place: String, pain: float) -> bool:
	if pain < NOTHING or _who.mind.is_its_own():
		return false
	all.append({what = what, who = id, called = _game.alife.social.name_of(id) if id else "", place = place, at = _game.traces.now(), pain = minf(1.0, pain), eased = 0.0, back = _game.traces.now()})
	_shock(minf(1.0, pain))
	_tidy()
	return true


func _shock(by: float) -> void:
	_who._add("sanity", -SHOCK * by)


## From 0 to 1, by what they think of them now.
func nearness(id: String) -> float:
	var likes := _who.mind.opinions.of(id)
	return (lerpf(STRANGER, 1.0, minf(1.0, likes / CLOSE)) if likes >= 0.0 else lerpf(STRANGER, HATED, minf(1.0, likes / Opinions.HATES))) * _bears()


func _bears() -> float:
	return lerpf(BEARS.x, BEARS.y, clampf(_who.mind.brave, 0.0, 1.0))


# --- how much it is ----------------------------------------------------------------------------------------------------------------

## From 0 to 1, how much this one hurts now.
func pain(one: Dictionary) -> float:
	var lasts := lerpf(LASTS.x, LASTS.y, one.pain)
	return one.pain * (1.0 - one.eased) * pow(clampf(1.0 - (_game.traces.now() - one.at) / lasts, 0.0, 1.0), EASES)


## What they know of the death of this one, or {}.
func of_dead(id: String) -> Dictionary:
	for one: Dictionary in all:
		if one.who == id and KINDS[one.what].rank > 0:
			return one
	return {}


## From 0 to 1, how much they miss this one.
func pain_of(id: String) -> float:
	var one := of_dead(id)
	return pain(one) if one else 0.0


## From 0 to 1, all of it together.
func weight() -> float:
	if all.is_empty():
		return 0.0
	var sum := 0.0
	var part := 1.0
	for one: Dictionary in worst_first():
		sum += pain(one) * part
		part *= NEXT
	return minf(1.0, sum)


func worst_first() -> Array:
	var list := all.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return pain(a) > pain(b))
	return list


## Always the same for the same person, one of WAYS.
func way() -> String:
	if THEIRS.has(_who.look) and not _who is Folk:
		return THEIRS[_who.look]
	var brave := clampf(_who.mind.brave, 0.0, 1.0)
	var quiet: float = _who.data.careful if _who is Folk else 0.5
	var worth := {"fears": 0.95 - brave, "rages": 0.75 * _temper() + 0.35 * brave, "withdraws": 0.3 + 0.6 * quiet, "carries_on": 0.75 * brave + 0.25 * (1.0 - _temper())}
	var best := "carries_on"
	for one: String in worth:
		worth[one] += (absi(hash([_who.id_of(), one])) % 100) / 400.0 # no two are quite the same
		if worth[one] > worth[best]:
			best = one
	return best


func _temper() -> float:
	return _who.data.temper if _who is Folk else 0.3


# --- what it does to them --------------------------------------------------------------------------------------------------------------

## What is left of their courage. Above 1 for whoever no longer cares what happens to them.
func courage() -> float:
	return lerpf(1.0, COURAGE[way()], weight()) if all else 1.0


## How bad a place is because of what happened there.
func haunts(place: String) -> float:
	var most := 0.0
	for one: Dictionary in all:
		if one.place == place:
			most = maxf(most, pain(one))
	return most * HAUNTS[way()] if most > 0.0 else 0.0


## So many times longer until they talk again.
func silence() -> float:
	return 1.0 + SILENT[way()] * weight() if all else 1.0


## Grief makes some of them hard to be around.
func bitterness() -> float:
	return 0.4 * weight() if all and way() == "rages" else 0.0


## How much of their sleep does them any good.
func sleeps_well() -> float:
	return 1.0 - RESTLESS * weight() if all else 1.0


## They had a real talk with somebody.
func was_comforted() -> void:
	for one: Dictionary in all:
		one.eased = minf(HELPS_MOST, one.eased + HELPS)


## Whom both of them miss, or "".
func shares_with(other: Trauma) -> String:
	for one: Dictionary in worst_first():
		if KINDS[one.what].rank > 0 and pain(one) > COMES_BACK and other.pain_of(one.who) > COMES_BACK:
			return one.who
	return ""


## Everybody lives through hours like that, also where nobody watches.
func pass_time(hours: float) -> void:
	if all.is_empty():
		return
	_tidy()
	var much := weight()
	var sanity: float = _who.needs.levels.sanity
	var least := lerpf(1.0, DRAGS_TO, much)
	if sanity > least:
		_who.needs.levels.sanity = maxf(least, sanity - DRAGS * much * hours)
	if _who is Soldier and _who.does == Soldier.Does.SLEEPS and randf() < NIGHTMARES * much * hours:
		_who._add("sanity", -NIGHTMARE_TAKES)
		_who.wake(randf_range(AWAKE_FOR.x, AWAKE_FOR.y))


## It comes back when they get to where it happened, and when they see the monster again. With Mind.watch.
func watch() -> void:
	var sees_it := _who.mind.senses.has(Mind.IT) and not _game.mimic.looks_human()
	var is_new := sees_it and not _saw_it
	var arrives := _who.place != _was_in
	_saw_it = sees_it
	_was_in = _who.place
	if all.is_empty() or not is_new and not arrives:
		return
	for one: Dictionary in worst_first():
		if (is_new or one.place == _who.place) and pain(one) >= COMES_BACK and _game.traces.now() - one.back >= NOT_AGAIN:
			_comes_back(one)
			return


func _comes_back(one: Dictionary) -> void:
	one.back = _game.traces.now()
	_who._add("sanity", -TAKES * pain(one))
	if way() != "rages" and _who is Soldier and not _who.is_in_fight() and _who.mind.sure_of(Mind.IT) < 0.5:
		_who.stays = maxf(_who.stays, lerpf(STOPS.x, STOPS.y, pain(one)))
		_who.stand_still()


# --- words and keeping it -----------------------------------------------------------------------------------------------------------------

func words(one: Dictionary) -> String:
	return KINDS[one.what].words.format({who = one.called})


func _tidy() -> void:
	all = all.filter(func(one: Dictionary) -> bool: return pain(one) >= NOTHING * 0.2 or KINDS[one.what].rank > 0 and pain(one) > 0.0)
	if all.size() > MOST:
		all = worst_first().slice(0, MOST)


func to_save() -> Array:
	return all.duplicate(true)


func from_save(kept: Array) -> void:
	all = kept.filter(func(one: Dictionary) -> bool: return KINDS.has(one.get("what", ""))).duplicate(true)
	_was_in = _who.place
