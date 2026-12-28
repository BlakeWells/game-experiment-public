extends "res://dev/pistol.gd"
## Development only: with a gun aimed the view moves towards the mouse, and shots still go through it. Needs --fixed-fps 60.
## After `--`: a folder for pictures.


func _ready() -> void:
	SaveGame.file = "user://gun_look_test.save"
	game = load("res://scenes/main.tscn").instantiate()
	game.mimic.comes = false
	add_child(game)
	get_window().unfocusable = true
	mimic = game.mimic
	mimic.process_mode = Node.PROCESS_MODE_DISABLED
	await wait(0.5)
	game.clock.running = false
	await go("hallway", 700.0)
	pistol.rounds = 12
	game.inventory.pockets = [pistol, null, null, null]
	await tap(KEY_1)
	await _mouse_at(0.97)
	await wait(1.0)
	check("ready, but not aimed: the view stays (%.0f)" % game.screen.reached, game.screen.reached == 0.0)
	await picture("1_ready")
	await held(MOUSE_BUTTON_RIGHT, true)
	await wait(0.4)
	_goes_through_mouse("while the view moves (%.0f)" % game.screen.reached)
	await wait(1.6)
	var right := game.screen.reached
	check("aimed to the right it moves there (%.0f)" % right, right > 100.0)
	var me := game.screen.to_screen(game.survivor.position).x
	check("I stay in the picture (%.0f)" % me, me > game.size.x * 0.2)
	_goes_through_mouse("and when it is there")
	await picture("2_right")
	var before := game.bullets.flying.size()
	await held(MOUSE_BUTTON_LEFT, true)
	check("it fires", pistol.rounds == 11 and game.bullets.flying.size() >= before)
	await held(MOUSE_BUTTON_LEFT, false)
	await _mouse_at(0.03)
	await wait(2.0)
	check("to the left as well (%.0f)" % game.screen.reached, game.screen.reached < -100.0 and game.survivor.facing < 0.0)
	_goes_through_mouse("there too")
	await _mouse_at(0.4)
	await wait(2.0)
	check("not for what is near by (%.0f)" % game.screen.reached, absf(game.screen.reached) < 1.0)
	await _mouse_at(0.03)
	await wait(1.0)
	await held(MOUSE_BUTTON_RIGHT, false)
	await wait(2.0)
	check("let go: back to the middle (%.0f)" % game.screen.reached, game.screen.reached == 0.0)
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## Kept a little above the floor, at this share of the window's width.
func _mouse_at(share: float) -> void:
	var e := InputEventMouseMotion.new()
	e.position = Vector2(game.size.x * share, game.screen.to_screen(Vector2(0.0, game.survivor.chest().y - 12.0)).y)
	Input.parse_input_event(e)
	await get_tree().process_frame


func _goes_through_mouse(when: String) -> void:
	var from := game.pistol.muzzle()
	var to := game.screen.to_room(game._mouse)
	var hits := from.y + tan(game.pistol.angle) * absf(to.x - from.x)
	check("the shot goes to the cursor, %s: %.1f beside it" % [when, hits - to.y], absf(hits - to.y) < 9.0 and game.aim.distance_to(to) < 5.0) # hands are never quite still
