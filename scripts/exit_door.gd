class_name ExitDoor
extends RoomDoor
## The way down from floor 24. Its lock is electric: it only opens while this part of the hallway has power. Once it has,
## it stays open, for whatever comes up from there as well.

const LINES := "An electric lock. It needs power."

## Its other side, on the stairs. From there it always opens, and then it stays open too.
@export var inside := false


func _init() -> void:
	super()
	where = "Go down"
	leads_to = Building.place("stairs_low")
	arrive_at = "WayIn"


func _is_open() -> bool:
	var game := _played()
	return game != null and not game.building.exit_shut


func prompt() -> String:
	return where if inside or _is_open() or _has_power() else "Try door"


func use(game: Game) -> void:
	if not _is_open() and (inside or _has_power()):
		game.building.exit_shut = false
		game.sounds.play("locked", game, global_position.x, 0.7)
	if _is_open():
		super(game)
	else:
		game.say(LINES)


func _has_power() -> bool:
	var level := get_parent() as Level
	return level != null and level.power
