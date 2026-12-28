class_name EscapeWindow
extends RoomDoor
## A window with the fire escape behind it. One climbs through it, in either direction.


func use(game: Game) -> void:
	if game.survivor.state == Survivor.State.RUN: # nobody gets through a window at a run
		return
	game.sounds.play("grate_0" if game.sounds.has_sound("grate_0") else "soft", game, global_position.x, 0.35)
	super(game)
