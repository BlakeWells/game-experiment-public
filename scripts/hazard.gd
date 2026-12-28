class_name Hazard
extends Interactable
## Something dangerous that is only a few odd pixels until the survivor has looked closely.
## Once noticed it is known: they step around it at a walk, and E can deal with it. Running is never careful,
## and sneaking always is.

## What the survivor thinks on noticing it.
@export var notice := "Careful."
## Half the width of the dangerous spot.
@export var half := 8.0
## Seconds that it goes off ahead of somebody, for things that take time to fall.
@export var ahead := 0.0

var noticed := false
## It went off, or was taken care of.
var spent := false
var _before := INF


func is_known() -> bool:
	return noticed and not spent


func seen_as() -> String:
	return "" if spent else notice


func on_noticed() -> void:
	noticed = true


func _process(_delta: float) -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	if game == null or spent or game.level != get_parent():
		_before = INF
		return
	var x := game.survivor.world_x + game.survivor.velocity * game.survivor.facing * ahead
	var from := _before
	_before = x
	# Crossed since the last frame. Arriving through a door is not crossing.
	if from == INF or absf(x - from) > 80.0 or x == from:
		return
	var inside := absf(x - global_position.x) < half
	var passed := (from - global_position.x) * (x - global_position.x) < 0.0
	if inside and not noticed and game.survivor.crouching: # so close to the floor nobody misses it
		noticed = true
		game.say(notice)
		return
	if (inside or passed) and (not noticed or game.survivor.velocity > game.survivor.speed + 20.0):
		if rattles() and Stats.steps_over():
			noticed = true
			Stats.practise(game, "wire")
			game.say("A wire. My foot felt it just in time.")
			return
		spent = true
		go_off(game)


## Whether it only makes noise. An agile foot may stop in time, see Stats.
func rattles() -> bool:
	return false


## Override this with what happens.
func go_off(_game: Game) -> void:
	pass


## What it looks like now is in its pictures.
func to_save() -> Dictionary:
	var shown := {}
	for node in get_children():
		if node is Sprite2D:
			shown[str(node.name)] = node.visible
	return {shown = shown}


func from_save(kept: Dictionary) -> void:
	for called: String in kept.shown:
		if has_node(called):
			(get_node(called) as CanvasItem).visible = kept.shown[called]
