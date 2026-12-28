class_name Cuffs
extends Interactable
## Handcuffs on the survivor. They walk slowly, and their hands are good for nothing but doors that swing. Without anybody
## watching, a lock like that can be worked open: quickly with a lockpick, and with bare hands at the price of some skin.

## How fast one walks with them, led and alone.
const SLOW := 0.62
const ALONE := 0.86
## What can be used all the same.
const ALLOWS := ["ArmyRope", "Lift", "Helicopter", "Soldier", "Pilot", "Cuffs"]

var is_on := false
## On the back, as the police do it, and not in front. See Surrender.
var behind := false
## How far the lock still is from open, from 1 to 0.
var shut := 1.0
var _game: Game


func setup(game: Game) -> void:
	_game = game
	reach = 60.0
	grab = Vector2(12, 14)
	grab_at = Vector2(14, 8)
	mark_at = Vector2(14, 8)
	label_at = Vector2(0, -90)


func put_on(new := true, on_back := false) -> void:
	if new:
		shut = 1.0
		_game.sounds.play("locked", _game, _game.survivor.world_x, 0.5)
		_game.throwing.ready_up(null)
	is_on = true
	behind = on_back
	_dress(true)


func take_off(loud := true) -> void:
	if is_on and loud:
		_game.sounds.play("pin_sets", _game, _game.survivor.world_x, 0.5)
	is_on = false
	_dress(false)
	behind = false


func _dress(bound: bool) -> void:
	if behind:
		if bound:
			_game.survivor.yields.cuff()
		else:
			_game.survivor.yields.uncuff()
	elif _game.survivor.bound != bound:
		_game.survivor.bound = bound
		_game.survivor.wear(_game.inventory)


## After the needs have had their say.
func slow(survivor: Survivor) -> void:
	if is_on:
		var led := _game.squad.escort.is_going_on()
		survivor.pace *= SLOW if led else ALONE
		survivor.can_run = survivor.can_run and not led
		survivor.crouching = false


func allows(thing: Interactable) -> bool:
	if not is_on:
		return true
	var kind := (thing.get_script() as Script).get_global_name()
	if kind in ALLOWS or thing is RoomDoor:
		return true
	_game.say("Not with my hands like this.")
	return false


## Nobody works on the lock while they look.
func is_known() -> bool:
	return is_on and _game != null and not _game.survivor.yields.is_down() and not _is_guarded() and not _game.squad.escort.is_going_on() and not _game.squad.men.any(func(man: Soldier) -> bool: return man.is_shown())


func _is_guarded() -> bool:
	return behind and _game.alife.everybody().any(func(one: Soldier) -> bool: return (one is Officer or one is Outlaw) and one.is_shown() and one.is_awake())


func distance_from(_x: float) -> float:
	return reach - 1.0 # anything else goes first


func prompt() -> String:
	return "Work on the cuffs" if is_on else ""


func seen_as() -> String:
	return "Handcuffs"


func use(game: Game) -> void:
	var work := CuffWork.new()
	work.cuffs = self
	work.on_done = _come_off
	if not Handwork.start(game, work):
		work.free()


func _come_off() -> void:
	take_off()
	if not _game.inventory.has("lockpick"):
		_game.body.hurt("left_arm", "cut")
	_game.say("Off. My wrists are my own again.")


func _process(_delta: float) -> void:
	if _game:
		position = _game.survivor.position
		var cuffed := _game.survivor.yields.cuffed
		if cuffed and not is_on: # whoever arrested them only told their body
			put_on(true, true)
		elif is_on and behind and not cuffed:
			take_off()
