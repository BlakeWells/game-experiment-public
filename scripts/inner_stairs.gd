class_name InnerStairs
extends RoomDoor
## The stairs inside an apartment. The survivor walks up them for all to see, and the view follows to the other storey.

## The first step and the last one, sideways from this node.
@export var foot := -70.0
@export var head := 70.0
## How high they go. Negative for the opening in the floor above, where they lead down.
@export var rise := 150.0
const SPEED := 95.0
## How far behind the walking line the lowest tread lies, and how high each one is.
const AWAY := 28.0
const TREAD := 13.0
## The part of the way that is seen before the picture changes.
const SEEN := 0.62


func _init() -> void:
	super()
	reach = 60.0


func prompt() -> String:
	return where


func second_prompt() -> String:
	return ""


func use(game: Game) -> void:
	if not game.survivor.is_free() or game.is_between_places():
		return
	var survivor := game.survivor
	var up := rise > 0.0
	var from := global_position.x + foot - (12.0 * signf(head - foot) if up else 0.0)
	var to := global_position.x + lerpf(foot, head, SEEN)
	var off := absf(from - survivor.world_x)
	var acts := []
	if off > 6.0:
		acts.append({clip = "walk", time = off / 110.0, x = from, rounds = off / 63.0})
	survivor.facing = signf(from - survivor.world_x) if off > 6.0 else signf(head - foot)
	var climbs := Vector2((head - foot) * SEEN, rise * SEEN).length() / SPEED
	var side := signf(head - foot)
	if up: # round the end of the railing, onto the lowest tread
		acts.append({clip = "walk", time = 0.3, x = global_position.x + foot, back = AWAY, rounds = 0.4, turns = side})
		climbs += 0.3
	acts.append({clip = "walk", time = climbs - (0.3 if up else 0.0), x = to, back = rise * SEEN + (AWAY if up else 0.0), rounds = climbs * 1.6, hold = true, turns = side,
			treads = roundi(rise * SEEN / TREAD) if up else 0})
	survivor.act(acts)
	for i in 4:
		game.get_tree().create_timer(maxf(off, 6.0) / 110.0 + climbs * i / 4.0).timeout.connect(func() -> void: game.sounds.play("step", game, survivor.world_x, 0.45))
	game.be_heard(survivor.position, 0.22)
	game.climb_stairs(leads_to, arrive_at, maxf(0.05, (off / 110.0 if off > 6.0 else 0.0) + climbs - Game.FADE))
