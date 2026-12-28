class_name GunLaw
extends RefCounted
## Whoever holds a gun in their hands is shot at by the soldiers, as soon as one of them has made it out. Only the police may
## carry one, and the night guard of the building in his uniform. A gun in a pocket, a bag or a belt is none of their business, because they do not see it.
##
## It does not matter whether somebody has an ID. The survivor can end it by putting the gun away before they are hit too
## often: then the soldiers hold their fire and ask who that is. Whoever shot back gets no such chance, see Squad.was_shot().

## Seconds until they have understood what that is, and how long after a fight nobody minds.
const NOTICES := 0.6
const AFTER_FIGHT := 8.0
## Seconds without a gun until they hold their fire.
const HOLDS_FIRE := 1.2
const FIGHTS := [Squad.Task.CONTACT, Squad.Task.FALL_BACK, Squad.Task.HOLD]
const CALM := [Squad.Task.POST, Squad.Task.SEARCH, Squad.Task.CHECK, Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.ALONE, Squad.Task.DETAIN]

var _seen := 0.0
var _empty := 0.0
var _since_fight := INF
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


func mind(delta: float) -> void:
	_since_fight = 0.0 if _squad.task in FIGHTS else _since_fight + delta
	if not _squad.is_out() or _since_fight < AFTER_FIGHT or _game._dying:
		_seen = 0.0
		return
	_mind_survivor(delta)
	if _squad.task in CALM:
		_mind_others()


## What anybody can see. In a uniform of theirs one of them may well have a gun, until they know better.
func is_survivor_armed() -> bool:
	return _game.pistol.gun() != null and not _is_officer() and not (_game.looks_like_soldier() and not _squad.knows_uniform) and _squad.volunteer.open != "watch"


## A police officer in what police officers wear.
func _is_officer() -> bool:
	return Careers.chosen == "police" and _game.inventory.worn.any(func(item: Item) -> bool: return item != null and item.id in ["police_vest", "police_shirt", "detective_shirt"])


func _mind_survivor(delta: float) -> void:
	var is_armed := is_survivor_armed()
	if _squad.outlaw == "armed":
		_empty = 0.0 if is_armed else _empty + delta
		if _squad.task != Squad.Task.HOSTILE: # lost out of sight: what they look for is the gun, not the face
			_squad.outlaw = ""
		elif _empty > HOLDS_FIRE and _who_sees():
			var man := _who_sees()
			_squad.outlaw = ""
			_squad._shout("\"Gun's down! Hold your fire!\"", man)
			_squad._meet()
		return
	_empty = 0.0
	var sees := is_armed and _squad.outlaw == "" and _squad.task in CALM and _who_sees() != null
	_seen = _seen + delta if sees else 0.0
	if _seen > NOTICES:
		_seen = 0.0
		var man := _who_sees()
		_squad.turn_against("armed")
		_squad._shout("\"Gun! Open fire!\"", man)


func _who_sees() -> Soldier:
	for man in _squad.everybody():
		if man.is_awake() and _squad._sees_survivor(man):
			return man
	return null


## Residents and whoever else is in the building. Whoever they have already searched and taken along may help them.
func _mind_others() -> void:
	var rescue := _squad.rescue
	for one: Folk in _game.alife.alive():
		if not one.shows_gun() or one.faction == "police" or one is Folk and one.is_licensed() or rescue.has(one) or rescue.is_enemy(one):
			continue
		for man in _squad.everybody():
			if man.is_awake() and man.mind.senses.has(one.id_of()) and (one.faction == "survivors" or not _game.alife.is_friend(man, one)): # allies may
				rescue.wanted[one.id_of()] = true
				_game.alife.shoots_for(one, "gun", man)
				_squad._shout("\"Gun! Open fire!\"", man)
				break
