extends Node
## Development only: plays a scripted tour for Godot's movie writer (60 frames a second).
var game: Game
var t := 0.0
var step := 0
## Game hours that go by in a second, for showing the days pass.
var pass_hours := 0.0
var look := Vector2(250, 20)


func _ready() -> void:
	process_priority = 5 # before the picture is drawn
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	game.keys_work = false
	game.help.visible = false


func go(direction: float, sprint := false, crouch := false) -> void:
	game.survivor.direction = direction
	game.survivor.sprinting = sprint
	game.survivor.crouching = crouch


func _process(delta: float) -> void:
	t += delta
	var plan := [
		[0.5, func() -> void: go(-1)], [3.0, func() -> void: go(0)], [3.5, func() -> void: game.use_nearest()],
		[4.2, func() -> void: go(1)], [5.2, func() -> void: go(0)], [5.7, func() -> void: game.use_nearest()],
		[10.0, func() -> void: game._light_up()], [20.0, func() -> void: pass_hours = 2.6], [29.0, func() -> void: pass_hours = 0.0],
		[31.0, func() -> void: game.stop_looking()], [34.0, func() -> void: get_tree().quit()],
	]
	game.clock.advance(pass_hours * delta)
	while step < plan.size() and t >= plan[step][0]:
		(plan[step][1] as Callable).call()
		step += 1


func wear(id: String) -> void:
	for spot: Array in game.bag_screen.spots():
		if spot[0][spot[1]] and spot[0][spot[1]].id == id:
			game.bag_screen._send(spot)
			return
