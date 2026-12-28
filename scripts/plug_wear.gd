class_name PlugWear
extends Node
## Spark plugs wear out while the generator runs that they are in, wherever the survivor is and also while they sleep. How long they
## last is in Item.PLUG_LASTS. Taken out, or while it stands still, they keep.

const LOOKS_EVERY := 0.5

var _game: Game
var _wait := 0.0
## When it last looked, in hours since the first day. Below 0 before the first time.
var _then := -1.0


func setup(game: Game) -> void:
	_game = game


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOKS_EVERY
	var now := _game.traces.now()
	if _then >= 0.0 and now > _then:
		pass_time(now - _then)
	_then = now


func pass_time(hours: float) -> void:
	for place: Level in _game._places.values():
		var engine := place.get_node_or_null("Generator") as Generator
		if engine and engine.running:
			engine.wear(hours, _game)
