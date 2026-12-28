class_name CellBunk
extends Bed
## The bench in a cell, for whoever has to wait there until the police let them out. Somebody who is not tired can wait the
## hours out as well. See Holding.

## Hours of waiting at a time.
const WAITS := 3.0


func _init() -> void:
	super()
	sheets = 0
	quality = 0.3
	reach = 26.0


func prompt() -> String:
	return "Lie down"


func seen_as() -> String:
	return "Bench"


func second_prompt() -> String:
	return "Wait"


func second_use(game: Game) -> void:
	var holding := game.alife.holding
	game.work_for(clampf(holding.hours_left(game.survivor), 0.25, WAITS) if holding.has(game.survivor) else 1.0)


func use(game: Game) -> void:
	if game.needs.levels.rest > AWAKE and game.needs.drowsy == 0.0:
		second_use(game)
		return
	super(game)
