class_name ItsEnvoys
extends RefCounted
## The Mimic comes upon somebody and leaves them to a convert: it stays with them, watches from behind a grille, and lets the
## convert know where they are, without a sound. Only while it has converts and lets people live itself, see ItsHunt.is_passive.
##
## It passes on what it senses and nothing else. Lose it, and the convert goes to where it last knew of you. How the convert gets
## there, and that it stays with the survivor who talks to it, is up to Converts.send.

## Hours between two of them, for others and for the survivor, and when nobody could go.
const EVERY := 5.0
const EVERY_FOR_YOU := 12.0
const NOBODY_FREE := 0.5
## Seconds between two looks, and how old news may be, in hours.
const LOOKS := 2.0
const FRESH := 0.12
const KNOWS_BY := ["saw", "went", "track", "smelled", "felt"]

## Whom one of them is after, by id, and up to which hour it told where that is.
var whom := ""
var told_at := -INF
var next_at := -INF
var next_for_you := -INF
var _wait := 0.0
var _it: Mimic
var _game: Game


func _init(it: Mimic, game: Game) -> void:
	_it = it
	_game = game


func mind(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOKS
	var now := _game.traces.now()
	if whom != "":
		if not _game.converts.is_sent_after(whom):
			whom = ""
		elif _it.senses.knows.has(whom):
			var known: Dictionary = _it.senses.knows[whom]
			if known.place != "" and known.at > told_at and known.how in KNOWS_BY:
				told_at = known.at
				_game.converts.send(whom, known.place, known.x)
		return
	if not _it.hunt.is_passive() or _it.is_hurt() or _it.state in [Mimic.State.AWAY, Mimic.State.SLEEP, Mimic.State.GRAB, Mimic.State.PURSUE, Mimic.State.HUNT]:
		return
	var id := _pick(now)
	if id != "":
		_send(id, now)


## Whoever it sensed last. No soldiers and nobody with a gun, for they are no prey of a single convert.
func _pick(now: float) -> String:
	var best := ""
	var last := now - FRESH
	for id: String in _it.senses.knows:
		var known: Dictionary = _it.senses.knows[id]
		if known.place != "" and known.at > last and known.how in KNOWS_BY and _may(id, now):
			best = id
			last = known.at
	return best


func _may(id: String, now: float) -> bool:
	if id == "player":
		return now >= next_for_you
	if now < next_at or _it.hunt.is_sated(ItsHunt.EVERY_OF_THEIRS):
		return false
	var one := _game.alife.who_is(id) as Folk
	return one != null and one.is_out() and not one.can_shoot()


func _send(id: String, now: float) -> void:
	var known: Dictionary = _it.senses.knows[id]
	if _game.converts.send(id, known.place, known.x) == null:
		if id == "player":
			next_for_you = now + NOBODY_FREE
		else:
			next_at = now + NOBODY_FREE
		return
	whom = id
	told_at = known.at
	if id == "player":
		next_for_you = now + EVERY_FOR_YOU
	else:
		next_at = now + EVERY
		_it.investigate_men(known.place, known.x) # and it watches


## For the console.
func words() -> String:
	if whom == "":
		return "no one"
	var one := _game.alife.who_is(whom)
	return "you" if whom == "player" else (one.called if one is Person else "somebody")


func to_save() -> Dictionary:
	return {whom = whom, told_at = told_at, next_at = next_at, next_for_you = next_for_you}


func from_save(kept: Dictionary) -> void:
	whom = kept.get("whom", "")
	told_at = kept.get("told_at", -INF)
	next_at = kept.get("next_at", -INF)
	next_for_you = kept.get("next_for_you", -INF)
