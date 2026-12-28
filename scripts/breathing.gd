class_name Breathing
extends RefCounted
## What bad air does to people who live in the building, and what they do about it. They only know of it where they have
## breathed it, or were told (KeepOut.gas). Whoever smells it ties a cloth over their mouth, which is enough for level 1. What is worse than
## their mask can take they leave, with their things if it is their home, and stay away from it. If there is no other way they hurry through.
## Soldiers and officers wear gas masks, and give one to those they look after. The Mimic and its converts do not breathe.

## Seconds between two breaths that count.
const EVERY := 0.5
## Hours without any gas until the cloth comes off again, and seconds until they think of leaving again.
const KEEPS_ON := 1.0
const THINKS_AGAIN := 20.0
const CLOTH := "rag_mask"
const SMELLS := ["God, that smell.", "Something died in here.", "Don't breathe through your nose."]
const CHOKES := ["I can't breathe in here.", "The air. We have to get out.", "This is poison. Out, now."]

## By id: what they wore before (only once they covered their mouth), when they last smelled it, seconds until they cough and until they think again.
var _state := {}
var _wait := 0.0
var _air: ToxicAir
var _game: Game


func setup(game: Game, air: ToxicAir) -> void:
	_game = game
	_air = air


func run(delta: float) -> void:
	_wait += delta
	if _wait < EVERY:
		return
	var seconds := _wait
	_wait = 0.0
	for one: Folk in _game.alife.alive():
		_breathe(one, seconds / _game.clock.seconds_per_hour, seconds)


## Hours at once, while nobody could see it.
func pass_hours(hours: float) -> void:
	for one: Folk in _game.alife.alive():
		_breathe(one, hours, 0.0)


## `seconds` is 0 for hours that go by at once.
func _breathe(one: Folk, hours: float, seconds: float) -> void:
	var level := _air.gas.level_in(one.place) # the air that is bad from the start they know and live with
	var knows := one.mind.keep_out
	var is_new := knows.smells(one.place, level)
	if level == 0:
		if _state.has(one.id_of()):
			_airs(one)
		return
	var state: Dictionary = _state.get_or_add(one.id_of(), {coughs = 2.0, thinks = 0.0, at = 0.0})
	state.at = _game.traces.now() - _game.board.behind
	_cover(one, state)
	var chokes := level > knows.takes()
	if is_new and seconds > 0.0 and one.is_awake():
		one.say((CHOKES if chokes else SMELLS).pick_random(), "gas", 0.2)
	var gets_in: float = ToxicAir.SEVERITY[level] * (1.0 - ToxicAir.keeps_out(one.mask(), level))
	if gets_in > 0.0:
		_harm(one, gets_in * hours * _game.clock.seconds_per_hour, ToxicAir.SPARES if level == 1 else 0.0)
		if one.does == Soldier.Does.DEAD:
			return
		state.coughs -= seconds * gets_in
		if state.coughs <= 0.0 and one.is_awake():
			state.coughs = randf_range(ToxicAir.COUGHS.x, ToxicAir.COUGHS.y)
			_cough(one)
	state.thinks -= seconds
	if chokes:
		_leave(one, state, is_new, seconds == 0.0, level < CorpseGas.MOST)


func _harm(one: Folk, much: float, spares: float) -> void:
	var levels := one.needs.levels
	var left := maxf(minf(levels.health, spares), levels.health - ToxicAir.HEALTH * much)
	one.needs.bloodless += levels.health - left
	levels.health = left
	levels.sanity = maxf(0.0, levels.sanity - ToxicAir.SANITY * much)
	if left <= 0.0:
		_game.event_log.hurt(one, "gas")
		_game.alife.lose(one, null)


func _cough(one: Folk) -> void:
	_game.sounds.play_from(one.place, "cough", _game, one.x, 0.5)
	_game.hint_from(one.place, one.x, ToxicAir.COUGH_LOUD)
	_game.alife.noise(one.place, one.x, ToxicAir.COUGH_LOUD, one)
	_game.mimic.hear_people(one.place, one.x, ToxicAir.COUGH_LOUD, one.id_of())


# --- over their mouth ----------------------------------------------------------------------------------------------------

func _cover(one: Folk, state: Dictionary) -> void:
	var gets := "gas_mask" if _is_looked_after(one) else CLOTH
	if one.mask() == gets or gets == CLOTH and ToxicAir.keeps_out(one.mask(), 1) > 0.0:
		return
	if not state.has("before"):
		state.before = one.data.get("wears", {})
	one.put_on_mask(gets)


## Some time in clean air, and it comes off.
func _airs(one: Folk) -> void:
	var state: Dictionary = _state[one.id_of()]
	if _game.traces.now() - _game.board.behind - state.at < KEEPS_ON:
		return
	if state.has("before"):
		one.data.wears = state.before
	_state.erase(one.id_of())


func _is_looked_after(one: Folk) -> bool:
	return one is Civilian and (_game.squad.rescue.keeps(one) or _game.alife.custody.keeps(one))


# --- out of it ------------------------------------------------------------------------------------------------------------

## At once when they did not know of it, and later only if they mean to stay there. Out of the worst of it they take nothing along.
func _leave(one: Folk, state: Dictionary, is_new: bool, at_once: bool, may_pack: bool) -> void:
	var band := _game.alife.band_of(one)
	if band == null or one != band.leader() or not one.is_fit() or _is_looked_after(one) or _game.alife.partners.has(one) or band.wants in [Band.Wants.FIGHT, Band.Wants.FLEE]:
		return
	var life := band.living
	var is_home: bool = band.home != "" and one.mind.keep_out.bars(Building.place(band.home))
	if life == null:
		if is_home:
			band.home = ""
		return
	if at_once: # the next hours begin with it
		if is_home and may_pack:
			life.packs = true
		elif is_home:
			life.lose_home()
		return
	if life.job.get("deed", "") in Living.LEAVING or state.thinks > 0.0:
		return
	if is_new or band.wants != Band.Wants.DO or life.job.get("place", "") == one.place:
		state.thinks = THINKS_AGAIN
		life.is_sent_away(may_pack)


## What they had on before, by id, so that nobody keeps the cloth for good.
func to_save() -> Dictionary:
	return _state.duplicate(true)


func from_save(kept: Dictionary) -> void:
	_state = kept.duplicate(true)
