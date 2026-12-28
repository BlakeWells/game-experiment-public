class_name SideDoor
extends Interactable
## A door in the wall between two rooms, seen from its edge. It swings open against the back wall on the side where
## nothing stands, or slides into the wall when there is furniture on both. Closed, it stops both light and the survivor.

## How near the survivor can get to the closed door.
const CLEARANCE := 24.0
const SECONDS := 0.32
## Sprinting towards it from so near throws it open, so much faster.
const SHOVED_FROM := 80.0
const SHOVED_FASTER := 4.0
const PANEL := 58.0

@export var wall_width := 12.0
@export var doorway_top := 148.0
@export var floor_top := 292.0
@export var is_open := false
## Where it swings to: -1 is left, 1 is right, and 0 slides.
@export var side := -1
@export var locked := false
## Pins in the lock. 0 cannot be picked.
@export var pins := 3
## Kicks it takes when locked. 0 cannot be kicked in, and kicks only make noise.
@export var sturdy := 3

## Locked by hand from the inner side, where it needs no key.
var bolted := false
## Kicked in. It never closes again.
var broken := false
## 0 closed, 1 fully open.
var amount := 0.0
## Shoved open just now.
var _flies := false
var lock: Lock
var _kick := Kick.new()
var _kicked := 0.0
var _with: Game
## For the lock, which is only made on entering the place.
var _kept_lock := []


func _init() -> void:
	grab = Vector2(14, 80)


func _enter_tree() -> void:
	super()
	add_to_group("side_doors")
	amount = 1.0 if is_open else 0.0


func _ready() -> void:
	lock = Lock.new(pins, Vector2(middle(), 226), func() -> void:
		locked = false
		queue_redraw(), sturdy > 0)
	lock.from_save(_kept_lock)


func _process(delta: float) -> void:
	var before := _kick.shaken
	if _kick.update(delta):
		_kicked += Kick.strength(_with)
		if sturdy > 0 and _kicked >= sturdy:
			break_open()
			_with.sounds.play("door_breaks", _with, middle(), 0.8)
			_with.say("It's open. Everyone heard that.")
	if before != _kick.shaken:
		queue_redraw()
	if _is_shoved():
		is_open = true
		_flies = true
	var target := 1.0 if is_open else 0.0
	if amount == target:
		_flies = false
	else:
		amount = move_toward(amount, target, delta / SECONDS * (SHOVED_FASTER if _flies else 1.0))
		queue_redraw()


## Somebody who sprints into it does not stop for the handle.
func _is_shoved() -> bool:
	if is_open or locked or bolted or broken or stops_mimics():
		return false
	var game := get_tree().get_first_node_in_group("game") as Game
	if game == null or game.survivor.state != Survivor.State.RUN:
		return false
	var ahead := (middle() - game.survivor.world_x) * game.survivor.facing
	if ahead < 0.0 or ahead > SHOVED_FROM:
		return false
	game.shove(middle())
	return true


func middle() -> float:
	return global_position.x + wall_width / 2.0


func is_blocking() -> bool:
	return amount < 0.6


## Whether nobody can see past it right now.
func hides() -> bool:
	return is_blocking()


## Open it is no longer in the way, and people stand and talk in doorways. What takes hours of work is no door.
func is_way_through() -> bool:
	return is_blocking() and prompt() != "" and not (self is LowGap or self is FloorGap or self is Hoarding or self is Blockade or self is StairHeap)


func prompt() -> String:
	if locked:
		return lock.prompt(try_it())
	if broken:
		return "Repair the door" if _can_be_mended() else ""
	return "Close" if is_open else "Open"


func seen_as() -> String:
	return "%s, locked" % what() if locked else (what() if prompt() != "" else "")


func what() -> String:
	return "Door"


## Only ordinary doors in apartments have a bolt.
func _has_bolt() -> bool:
	return (get_script() as Script).get_global_name() == "SideDoor" and not broken and not locked and _way_out() >= 0.0


## Where one leaves the apartment, or -1.
func _way_out() -> float:
	var level := get_parent() as Level
	var here := Building.short(level.scene_file_path) if level else ""
	if Building.behind(here):
		return Building.behind(here)[2]
	return Building.ROOMS[here][3] if Building.is_apartment(here) else -1.0


## The bolt is on the side away from the front door.
func _is_on_inner_side() -> bool:
	var game := get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
	return game != null and (game.survivor.world_x - middle()) * (_way_out() - middle()) < 0.0


func try_it() -> String:
	return "Try the door"


func second_prompt() -> String:
	if locked or bolted and not _is_on_inner_side():
		return "Kick"
	if not is_open and _has_bolt() and _is_on_inner_side():
		return "Unlock it" if bolted else "Lock it"
	return super()


func second_use(game: Game) -> void:
	if locked or bolted and not _is_on_inner_side():
		_with = game
		_kick.start(game, lock.spot)
	elif not is_open and _has_bolt() and _is_on_inner_side():
		bolted = not bolted
		game.sounds.play("locked", game, middle(), 0.35)
		game.be_heard(game.survivor.position, 0.08)
		queue_redraw()
	else:
		super(game)


func is_known() -> bool:
	return not broken or _can_be_mended()


func _can_be_mended() -> bool:
	return (get_script() as Script).get_global_name() == "SideDoor"


func mend() -> void:
	broken = false
	is_open = true
	queue_redraw()


## Where the view through it ends when it is shut: how far past its middle, on the other side.
func hides_from() -> float:
	return 0.0


## Whether not even a mimic gets through.
func stops_mimics() -> bool:
	return false


## Whether it keeps a mimic out right now.
func bars_mimics() -> bool:
	return stops_mimics() and is_blocking()


## Nothing moves in places that nobody sees.
func _exit_tree() -> void:
	amount = 1.0 if is_open else 0.0


func break_open() -> void:
	broken = true
	locked = false
	bolted = false
	is_open = true
	if not is_inside_tree():
		amount = 1.0


## Gates, shutters and all else that is no door between two rooms keep the old sound.
func opening_sound() -> String:
	return "door_opens" if get_script() == SideDoor else "door"


func use(game: Game) -> void:
	if broken:
		game.actions.mend(self)
		return
	if locked:
		lock.attempt(game, "Locked.")
		return
	if bolted and not _is_on_inner_side():
		game.sounds.play("locked", game, middle(), 0.5)
		game.be_heard(game.survivor.position, 0.1)
		game.say("I locked it from the other side.")
		return
	bolted = false
	if is_open and absf(game.survivor.world_x - middle()) < CLEARANCE:
		return # standing in the doorway
	is_open = not is_open
	game.be_heard(game.survivor.position, 0.2)
	game.sounds.play(opening_sound() if is_open else "door", game, middle(), 0.5)


## Left edge, right edge, top of the doorway, and how much light gets through.
func light_wall() -> Vector4:
	return Vector4(global_position.x, global_position.x + wall_width, doorway_top, maxf(amount, 0.03))


func _draw() -> void:
	var height := floor_top - doorway_top
	if side == 0 and amount > 0.6: # only its rail is left
		draw_rect(Rect2(3, doorway_top, 6, 2), Color("4e555f"))
		return
	if amount < 0.12 or side == 0:
		var shift := _kick.shaken
		draw_rect(Rect2(3 + shift, doorway_top, 6, height + 26), Color("8d949b"))
		draw_rect(Rect2(3 + shift, doorway_top, 1, height + 26), Color("b1b6b8"))
		draw_rect(Rect2(8 + shift, doorway_top, 1, height + 26), Color("4e555f"))
		draw_rect(Rect2(1 + shift, 226, 10, 2), Color("23272e"))
		if locked:
			draw_rect(Rect2(2 + shift, 231, 8, 6), Color("8d7a4c"))
			draw_rect(Rect2(5 + shift, 233, 2, 3), Color("0b0c0f"))
		elif bolted:
			draw_rect(Rect2(1 + shift, 218, 10, 3), Color("b9a56a"))
			draw_rect(Rect2(1 + shift, 220, 10, 1), Color("6d5f38"))
		return
	var w := roundf(PANEL * sin(amount * PI / 2.0))
	var drop := roundf(26.0 * (1.0 - amount)) # the free edge starts nearer to the viewer
	if side > 0:
		draw_set_transform(Vector2(wall_width, 0), 0.0, Vector2(-1, 1))
	draw_rect(Rect2(-w, doorway_top, w, height + drop), Color("8d949b"))
	draw_rect(Rect2(-w, doorway_top, 1, height + drop), Color("b1b6b8"))
	for top: float in [doorway_top + 10, doorway_top + 80]:
		draw_rect(Rect2(-w * 0.86, top, w * 0.72, 54), Color("79818a"))
		draw_rect(Rect2(-w * 0.86, top, w * 0.72, 1), Color("626a74"))
	draw_rect(Rect2(-w * 0.94, 226, maxf(2.0, w * 0.14), 2), Color("23272e"))


func to_save() -> Dictionary:
	return {_kept_lock = lock.to_save() if lock else _kept_lock.duplicate(true)}
