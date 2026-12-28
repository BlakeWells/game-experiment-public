class_name WedgedDoor
extends RoomDoor
## The way out of a room that somebody barred from inside. The things against it have to go first.

const SECONDS := 2.4

## The sprite of what stands against it, which is pushed aside.
@export var pile: NodePath
@export var pushed_by := 74.0

var cleared := false
var _pushing := -1.0


func prompt() -> String:
	return super() if cleared else "Push it aside"


func second_prompt() -> String:
	return super() if cleared else ""


func use(game: Game) -> void:
	if cleared:
		super(game)
	elif _pushing < 0.0 and game.survivor.is_free():
		_pushing = 0.0
		game.survivor.act([{clip = "throw", time = SECONDS, pictures = [2, 3, 3, 4, 4, 5]}])
		game.sounds.play("wall_falls", game, global_position.x, 0.3)
		game.noise_meter.add(0.45)
		game.noise.emit(global_position, 0.45)


func _process(delta: float) -> void:
	if _pushing < 0.0:
		return
	_pushing += delta / SECONDS
	var thing := get_node(pile) as Sprite2D
	thing.offset.x = roundf(pushed_by * smoothstep(0.0, 1.0, _pushing))
	if _pushing >= 1.0:
		_pushing = -1.0
		cleared = true


func to_save() -> Dictionary:
	return {cleared = cleared}


## `cleared` itself has been put back already.
func from_save(_kept: Dictionary) -> void:
	if cleared:
		(get_node(pile) as Sprite2D).offset.x = pushed_by
