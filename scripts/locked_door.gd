class_name LockedDoor
extends RoomDoor
## A door that is locked. A lockpick opens it quietly, once: it stays in the lock. Kicks open it for everyone to hear. Front
## doors of apartments also take their own card, as often as one likes, and a few take nothing else. Afterwards it is an
## ordinary RoomDoor. Everything it remembers is in here, and places stay loaded, so it lasts.

## How likely a kick hurts the leg, on doors that take at least HARD of them.
const HURTS := 0.08
const HARD := 4

@export var locked := true
## Pins in the lock. 0 cannot be picked.
@export var pins := 3
## Kicks it takes. 0 cannot be kicked in.
@export var sturdy := 4
@export var locked_line := "Locked."
## The item that opens it, or "".
@export var key := ""
## Pins in the lock of a front door.
const FRONT_PINS := 4
## Where the lock is, measured from this node.
@export var lock_at := Vector2(18, 0)
## The sprite of the door, which shakes and breaks.
@export var leaf: NodePath

## Kicked in.
var broken := false
var lock: Lock
var _kick := Kick.new()
var _kicked := 0.0
var _with: Game
## For the lock, which is only made on entering the place.
var _kept_lock := []


func _init() -> void:
	super()
	reach = 60.0 # from where somebody stands who picks or kicks it


func _ready() -> void:
	if is_metal():
		sturdy = 0
	lock = Lock.new(0 if is_bolted() else (FRONT_PINS if is_front() and pins > 0 else pins), global_position + lock_at, func() -> void: locked = false, sturdy > 0)
	lock.from_save(_kept_lock)
	if broken: # in games from before it counted as broken for everyone
		_break_for_good(_played())


## The front door of an apartment, seen from the hall.
func is_front() -> bool:
	return Building.is_apartment(Building.short(leads_to))


## Metal, and a card reader where the keyhole was. Only the card opens it, or a keycard breaker.
func is_bolted() -> bool:
	return is_front() and is_metal()


func _break_for_good(game: Game) -> void:
	if game and game.building.doors.get(leads_to, 0) > 0:
		give_in(game, Building.short(leads_to))


func prompt() -> String:
	if not locked:
		return super()
	if _has_key():
		return "Unlock it"
	return CardBreaker.PROMPT if _takes_card() and CardBreaker.can(_played()) else lock.prompt("Try the door")


func use(game: Game) -> void:
	if locked:
		game.tried[Building.short(leads_to)] = true
	if not locked:
		super(game)
	elif _has_key():
		if key != "" and game.inventory.has(key):
			game.inventory.use_up(key)
		locked = false
		game.sounds.play("pin_sets", game, global_position.x)
		game.be_heard(game.survivor.position, 0.1)
		game.say("A green light." if is_front() else "It turns.")
	elif _takes_card() and CardBreaker.can(game):
		CardBreaker.start(game, lock.spot, func() -> void:
			locked = false
			game.say("A green light."))
	else:
		lock.attempt(game, locked_line + (" Metal. No keyhole, only a card reader. Its card, or another way in." if is_bolted() else ""))


func _has_key() -> bool:
	var game := _played()
	if game == null:
		return false
	if key != "" and game.inventory.has(key):
		return true
	return _takes_card() and game.inventory.has_card(Building.short(leads_to))


## Front doors have a reader. One that is only barred from inside does not listen to it.
func _takes_card() -> bool:
	return is_front() and (key != "" or pins > 0 or sturdy > 0 or is_bolted())


func second_prompt() -> String:
	if locked and _played() and _played().breach.is_ready_for(self):
		return MyBreach.WORDS
	return "Kick" if locked and sturdy > 0 else super()


func second_use(game: Game) -> void:
	if locked and game.breach.is_ready_for(self):
		game.breach.start(self)
		return
	if locked and sturdy > 0:
		game.tried[Building.short(leads_to)] = true
		_with = game
		_kick.start(game, lock.spot)
	else:
		super(game)


func _process(delta: float) -> void:
	super(delta)
	if _kick.update(delta):
		_land(_with)
	var door := get_node_or_null(leaf) as Sprite2D if leaf else null
	if door and locked:
		door.offset.x = _kick.shaken


func _land(game: Game) -> void:
	var strength := Kick.strength(game)
	_kicked += strength
	if _kicked >= sturdy:
		game.sounds.play("door_breaks", game, global_position.x, 0.8)
		locked = false
		broken = true
		_break_for_good(game)
		_show_broken()
		game.say("It's open. Everyone heard that.")
	elif sturdy >= HARD and randf() < HURTS:
		game.body.hurt("right_leg" if randf() < 0.5 else "left_leg", "sprain")
		game.say("My leg.")
	elif strength < 1.0:
		game.say("I can't put any weight behind it.")


func to_save() -> Dictionary:
	return {_kept_lock = lock.to_save() if lock else _kept_lock.duplicate(true)}


func from_save(_kept: Dictionary) -> void:
	if broken:
		_show_broken()


## The leaf is whole again; whether it is locked is up to the building now.
func mend() -> void:
	broken = false
	locked = false
	_kicked = 0.0


func _show_broken() -> void:
	if leaf:
		(get_node(leaf) as Sprite2D).texture = load("res://art/door_metal_broken.png" if is_metal() else "res://art/door_broken.png")
