class_name FloorDoor
extends RoomDoor
## The door between the stairs and the hall of floor 22. From the hall it always opens. On the side of the stairs it has no
## handle, only a card reader, and that lets people in as long as the floor has power. The keyhole below it is for the fire
## department: a pick does it as well, in the hands of anybody (see DeedsOfLocks). Whoever opened it once has taped
## the latch back: from then on it stays open for everybody.

const LINES := ["No handle on this side. The card reader is dark: floor 22 has no power. Below it is a keyhole.", "The balconies of 22 are right below those of 23. One good rope would do."]

@export var inside := false

const PINS := 4

var _tried := 0
var lock: Lock


func _ready() -> void:
	lock = Lock.new(PINS, global_position + Vector2(18, 0), func() -> void: _played().building.open_floor_22())


func _is_open(game: Game) -> bool:
	return inside or not game.building.floor_22_shut or game.building.live.get(22, false)


func prompt() -> String:
	var game := _played()
	return where if game == null or _is_open(game) else lock.prompt("Try door")


func use(game: Game) -> void:
	if not _is_open(game) and (lock.can_pick(game) or Toolbox.mine(game)):
		lock.attempt(game, "")
		return
	if not _is_open(game):
		game.sounds.play("locked", game, global_position.x, 0.5)
		if lock.is_too_fine(game):
			lock.attempt(game, "A keyhole.")
			return
		game.say(LINES[mini(_tried, LINES.size() - 1)])
		_tried += 1
		return
	game.building.open_floor_22()
	super(game)
