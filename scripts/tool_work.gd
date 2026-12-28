class_name ToolWork
extends Node
## The survivor forces something open with a toolbox. It goes on until they move, and then the tools are as good as before.

var _game: Game
var _work := Work.new()
var _left := Toolbox.FORCES_FOR
var _opens: Callable


static func start(game: Game, at: Vector2, opens: Callable) -> void:
	if not game.survivor.is_free():
		return
	var it := ToolWork.new()
	it._game = game
	it._opens = opens
	game.level.add_child(it)
	it._work.start(game, at, Work.HAMMER.merged({noise = Toolbox.FORCES_LOUD, every = 1.1, sound = "locked"}, true), false)


func _process(delta: float) -> void:
	_left -= _work.update(delta)
	if _left <= 0.0:
		_work.stop()
		if Toolbox.use_mine(_game):
			_game.sounds.play("door_breaks", _game, _game.survivor.position.x, 0.5)
			_opens.call()
	if not _work.is_going():
		queue_free()
