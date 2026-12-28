class_name BleedingOut
extends RefCounted
## Somebody whom a knife brought down (`Folk.dying`). They lie there, press a hand on it and yell in pain, which everybody
## and the Mimic hears, and get weaker with their blood. After LASTS hours they are dead. A bandage from the survivor saves
## them until the last minute, and so do a medic and anybody of their own group who has one and is right there.

const LASTS := 6.0
## The blood that is left at the end. It sinks evenly until then, whatever they had when they fell.
const LEFT := 0.3
## From this share of the time on they whimper more than they yell, and from FADES on they lie still.
const WEAKENS := 0.55
const FADES := 0.93
## Seconds between two yells, at the beginning and at the end, and how loud they are then: first the whole floor hears it.
const EVERY := [Vector2(9.0, 22.0), Vector2(40.0, 80.0)]
const LOUD := Vector2(1.7, 0.35)
## Whoever sees the survivor there asks them, at most this often.
const BEGS_EVERY := 14.0
const BEGS_WITHIN := 330.0
const YELLS := ["AAAH!", "Aaagh! It hurts!", "Help! Help me!", "Somebody! Please!", "Oh God! Oh God!", "I'm bleeding! Help!"]
const WHIMPERS := ["It hurts...", "Please... anybody...", "I'm cold...", "Don't let me die here...", "Help..."]
const BEGS := ["You! Help me! Please!", "A bandage! Please!", "Don't leave me here!", "Please. I'm bleeding."]
const THANKS := ["You came back for me. Thank you.", "I'd be dead. I owe you my life.", "Thank you. God. Thank you."]
## How well they are once somebody has seen to it.
const SAVED_HEALTH := 0.4
const SAVED_BLOOD := 0.45
## Seconds that it takes the survivor.
const TAKES := 2.6
const KNEELS_FROM := 34.0
## Somebody of their own has to be this near.
const MATES_WITHIN := 260.0
const MATES_AFTER := 1.0
## Hours after which there is more blood on the floor.
const SPREADS := [0.3, 1.5, 3.5]

var hours := 0.0
var _who: Folk
var _game: Game
var _yells_in := 1.2
var _yelled := INF
var _begs_in := 0.0
var _mates_in := MATES_AFTER


func _init(who: Folk, game: Game, after := 0.0) -> void:
	_who = who
	_game = game
	hours = after


## From 0, just now, to 1, dead.
func share() -> float:
	return clampf(hours / LASTS, 0.0, 1.0)


## Instead of what the hours do to everybody else.
func pass_time(by: float) -> void:
	var needs := _who.needs
	needs.asleep = false
	needs.dread = 1.0
	_bleed()
	needs.pass_time(minf(by, LASTS))
	needs.levels.health = clampf(needs.levels.health, Needs.LEAST_HEALTH, Folk.FALLS_AT)
	for at: float in SPREADS:
		if hours < at and hours + by >= at:
			_game.bullets.scars.pool(_who.place, _who.x + randf_range(-12.0, 12.0))
	hours += by
	_bleed()
	if hours >= LASTS:
		_game.alife.lose(_who, null)


## As fast as it takes to get down to LEFT in the time they have.
func _bleed() -> void:
	_who.needs.bleeds = clampf((_who.needs.levels.blood - LEFT) / maxf(0.01, LASTS - hours), 0.02, 1.0)


## Every frame while they lie there.
func live(delta: float) -> void:
	_yells_in -= delta
	_begs_in -= delta
	_yelled += delta
	if _yells_in <= 0.0:
		_yell()
	elif _begs_in <= 0.0 and _yelled > 3.0 and _who.mind.senses.has("player") and absf(_game.survivor.world_x - _who.x) < BEGS_WITHIN:
		_begs_in = BEGS_EVERY
		_yell(BEGS if share() < WEAKENS else WHIMPERS)
	_mates_in -= delta
	if _mates_in <= 0.0:
		_mates_in = 1.0
		_ask_mates()


func _yell(says := []) -> void:
	var share_now := share()
	var weak := share_now >= WEAKENS
	_yells_in = randf_range(lerpf(EVERY[0].x, EVERY[1].x, share_now), lerpf(EVERY[0].y, EVERY[1].y, share_now))
	_yelled = 0.0
	var loud := lerpf(LOUD.x, LOUD.y, share_now)
	_who.say((says if says else (WHIMPERS if weak else YELLS)).pick_random(), "", 0.0)
	_game.sounds.play_from(_who.place, "groan" if weak else "yell", _game, _who.x, minf(1.0, loud))
	_game.hint_from(_who.place, _who.x, loud)
	_game.alife.noise(_who.place, _who.x, loud, _who)
	_game.medics.hear_a_cry(_who, loud)
	_game.mimic.hear_people(_who.place, _who.x, loud, _who.id_of())


func _ask_mates() -> void:
	for one: Folk in _game.alife.band_of(_who).fit():
		if one is Civilian and one.place == _who.place and absf(one.x - _who.x) < MATES_WITHIN and not one.is_in_fight() and (one.loses("bandage") or one.loses("medkit")):
			one.say(["Hold still. I've got you.", "Press here. Harder."].pick_random(), "", 0.0)
			be_saved(one)
			return


## What their body and arms do, see KnifeArms.MOTIONS, or [] once they lie still.
func motion() -> Array:
	if share() >= FADES:
		return []
	if _yelled < KnifeArms.lasts("yells") and share() < WEAKENS:
		return ["yells", _yelled]
	return ["lies", _who._time]


# --- help --------------------------------------------------------------------------------------------------------------

func prompt() -> String:
	return "Bandage them" if _game.inventory.has("bandage") else "They need a bandage"


## The survivor kneels down and sees to it.
func be_helped() -> void:
	if not _game.inventory.has("bandage"):
		_game.say(["I have nothing to stop that with.", "I need a bandage. Fast."].pick_random())
		return
	if not _game.survivor.is_free():
		return
	_who.say(["Hurry. Please.", "It hurts. Hurry."].pick_random(), "", 0.0)
	await _game.kneel_beside(_who.x, KNEELS_FROM, TAKES * _game.needs.slowness())
	if not is_instance_valid(_who) or _who.dying != self or _game.is_seized() or not _game.inventory.has("bandage"):
		return
	_game.inventory.use_up("bandage")
	be_saved(_game.survivor)
	_who.memory.saved = true
	_who.memory.met = true
	_who.say(THANKS.pick_random(), "", 0.0)


## The bleeding has stopped. After a moment they get up.
func be_saved(by: Object) -> void:
	_who.needs.stop_bleeding()
	_who.needs.levels.health = maxf(_who.needs.levels.health, SAVED_HEALTH)
	_who.needs.levels.blood = maxf(_who.needs.levels.blood, SAVED_BLOOD)
	_who.dying = null
	_game.alife.social.did(by, "saved", _who)
	_who.get_up()
