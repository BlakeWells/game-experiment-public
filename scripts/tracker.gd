class_name Tracker
extends Electric
## The device from 2502: with power it draws the halls of one floor and where something heavy moves. It only knows
## what it hears through the walls, so its picture is a few seconds old.


func prompt() -> String:
	return "Look at the screen" if on else "Turn it on"


func second_prompt() -> String:
	return "Turn it off" if on else super()


func use(game: Game) -> void:
	if not on:
		super(game)
	elif not _has_power(game):
		game.say("Nothing. No power.")
	elif CloseUp.can_open(game):
		TrackerView.new().show_for(game, global_position)


func second_use(game: Game) -> void:
	if on:
		_state(1)
		game.sounds.play("switch", game, global_position.x)
	else:
		super(game)


func work(_game: Game, _place: String, _seconds: float) -> void:
	queue_redraw()


## The screen of the device glows green and shows one slow dot.
func _draw() -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	if on and game and _has_power(game):
		draw_rect(Rect2(-16, -6, 19, 14), Color("2c5a45"))
		draw_rect(Rect2(-13, -3, 13, 8), Color("4f8f6c"), false, 1.0)
		draw_rect(Rect2(-7, -4, 2, 2), Color("a9e0b8"))


## The screen up close. The wheel or W and S change the floor.
class TrackerView extends CloseUp:
	const TELLS_EVERY := 5.0
	const STAYS := 4
	const GLASS := Color("16261f")
	const LINES := Color("3f7258")
	const DOT := Color("b6ecc4")
	const FAINT := Color("5f9478")

	var number := 25
	## The last places it was heard at, newest first: each its floor and the spot on the map.
	var heard: Array = []
	var _wait := 0.0


	func _init() -> void:
		extent = Vector2(148, 196)


	func show_for(new_game: Game, at: Vector2) -> void:
		super(new_game, at)
		_listen()
		number = heard[0][0] if heard else 25


	func _listen() -> void:
		_wait = TELLS_EVERY
		var mimic := game.mimic
		if mimic.state == Mimic.State.AWAY or mimic.place == "":
			return
		heard.push_front(MapPage.where(game, mimic.place, mimic.x))
		heard.resize(mini(heard.size(), STAYS))


	func _process(delta: float) -> void:
		super(delta)
		_wait -= delta
		if _wait <= 0.0 and not _leaving:
			_listen()


	func key(code: Key) -> bool:
		if code in [KEY_W, KEY_UP, KEY_S, KEY_DOWN]:
			_turn(1 if code in [KEY_W, KEY_UP] else -1)
			return true
		return false


	func _input(event: InputEvent) -> void:
		var button := event as InputEventMouseButton
		if button and button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_turn(1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
		super(event)


	func _turn(by: int) -> void:
		number = clampi(number + by, PhonePage.FLOORS[-1], PhonePage.FLOORS[0])
		game.sounds.play("switch", game, spot.x, 0.25)


	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, extent), Color("33393f"))
		draw_rect(Rect2(0, 0, extent.x, 1), Color("535b62"))
		var glass := Rect2(6, 6, extent.x - 12, extent.y - 26)
		draw_rect(glass, GLASS)
		var off := Vector2(3, -34)
		for hall: String in Building.HALLS[number]:
			draw_line(off + MapPage.spot(number, hall, 0.0), off + MapPage.spot(number, hall, INF), LINES, 3.0)
		for room: String in Building.ROOMS:
			if Building.ROOMS[room][1] in Building.HALLS[number]:
				var cell := MapPage.room_at(number, room)
				cell.position += off
				draw_rect(cell, LINES, false, 1.0)
		for i in range(heard.size() - 1, -1, -1): # old ones are small and dark
			if heard[i][0] == number:
				var wide := 5.0 if i == 0 else 3.0
				draw_rect(Rect2((off + heard[i][1]).floor() - Vector2.ONE * floorf(wide / 2.0), Vector2.ONE * wide), DOT if i == 0 else FAINT.darkened(0.15 * i))
		var you := MapPage.you_are(game)
		if you[0] == number:
			draw_rect(Rect2((off + you[1]).floor() - Vector2(2, 2), Vector2(5, 5)), DOT, false, 1.0)
		_write(Vector2(12, 158), "Floor %d" % number, FAINT)
		_write(Vector2(12, 172), "Nothing moves" if heard.is_empty() else ("It is here" if heard[0][0] == number else "It is on %d" % heard[0][0]), DOT)
		_write(Vector2(8, 189), "Wheel: other floor", Color("9aa0a4"))
