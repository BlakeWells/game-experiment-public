class_name BunkerDoor
extends SideDoor
## The steel door of the criminal's bunker, seen from its edge. Shut and with its wheel turned, nothing gets in, not even
## the Father at its worst: it cannot be picked, kicked in or broken. From inside the wheel turns by hand. From outside it takes the
## numbers, which only who built it knows, or a keycard breaker. Only shut, anybody can open it.

const STEEL := Color("6b737b")
const BRIGHT := Color("959da3")
const DARK := Color("3a4149")
const TURNS_LOUD := 0.2
const STEEL_LOUD := 0.35
const THICK := 10.0


func _init() -> void:
	super()
	locked = true
	pins = 0
	sturdy = 0


func what() -> String:
	return "Bunker door"


func stops_mimics() -> bool:
	return locked


func _knows_numbers() -> bool:
	return Careers.chosen == "criminal"


func prompt() -> String:
	if not locked:
		return "Close" if is_open else "Open"
	if _is_on_inner_side():
		return "Turn the wheel back"
	if _knows_numbers():
		return "Enter the numbers"
	return CardBreaker.PROMPT if CardBreaker.can(_game()) else "Try the door"


func second_prompt() -> String:
	if is_open or locked:
		return ""
	return "Turn the wheel" if _is_on_inner_side() else "Lock it"


func use(game: Game) -> void:
	if not locked:
		super(game)
	elif _is_on_inner_side():
		_turn(game, false)
	elif _knows_numbers():
		game.sounds.play("beep", game, middle(), 0.3)
		_turn(game, false)
	elif CardBreaker.can(game):
		CardBreaker.start(game, Vector2(middle(), 220.0), _turn.bind(game, false))
	else:
		game.sounds.play("locked", game, middle(), 0.5)
		game.be_heard(game.survivor.position, 0.1)
		game.say("Steel, as thick as my hand. It wants four numbers.")


func second_use(game: Game) -> void:
	if second_prompt() != "":
		_turn(game, true)


## Only shut, it is thrown open. The steel takes no harm.
func break_open() -> void:
	if locked:
		return
	is_open = true
	if not is_inside_tree():
		amount = 1.0


func _turn(game: Game, shut: bool) -> void:
	locked = shut
	game.sounds.play("locked", game, middle(), STEEL_LOUD)
	game.be_heard(game.survivor.position, TURNS_LOUD)
	queue_redraw()


func _game() -> Game:
	return get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null


func _draw() -> void:
	var height := floor_top - doorway_top
	if amount < 0.12:
		draw_rect(Rect2(1, doorway_top, THICK, height + 26), STEEL)
		draw_rect(Rect2(1, doorway_top, 1, height + 26), BRIGHT)
		draw_rect(Rect2(THICK, doorway_top, 1, height + 26), DARK)
		for y: float in [doorway_top + 14.0, floor_top - 18.0]: # hinges
			draw_rect(Rect2(-1, y, THICK + 4.0, 8), DARK)
			draw_rect(Rect2(-1, y, THICK + 4.0, 1), BRIGHT)
		draw_rect(Rect2(THICK + 1.0, 211, 3, 18), BRIGHT if locked else DARK) # the wheel, from its edge
		draw_rect(Rect2(THICK + 1.0, 219, 5, 2), DARK)
		draw_rect(Rect2(-2, 212, 3, 12), DARK) # the pad with the numbers
		draw_rect(Rect2(-2, 214, 2, 2), Color("d8543c") if locked else Color("7fc98a"))
		return
	var w := roundf(PANEL * sin(amount * PI / 2.0))
	var drop := roundf(26.0 * (1.0 - amount))
	if side > 0:
		draw_set_transform(Vector2(wall_width, 0), 0.0, Vector2(-1, 1))
	draw_rect(Rect2(-w, doorway_top, w, height + drop), STEEL)
	draw_rect(Rect2(-w, doorway_top, 2, height + drop), BRIGHT)
	draw_rect(Rect2(-w * 0.92, doorway_top + 6, w * 0.84, 1), DARK)
	draw_rect(Rect2(-w * 0.92, floor_top - 8, w * 0.84, 1), DARK)
	for i in 5: # rivets
		draw_rect(Rect2(-w * 0.92, doorway_top + 12 + i * 28, 2, 2), DARK)
		draw_rect(Rect2(-w * 0.1, doorway_top + 12 + i * 28, 2, 2), DARK)
	var hub := Vector2(roundf(-w * 0.5), 220)
	var wide := roundf(w * 0.22)
	for y in range(-12, 13):
		var out := roundf(wide * sqrt(1.0 - (y / 12.5) ** 2))
		draw_rect(Rect2(hub.x - out, hub.y + y, 2, 1), BRIGHT)
		draw_rect(Rect2(hub.x + out - 2.0, hub.y + y, 2, 1), BRIGHT)
	draw_rect(Rect2(hub.x - wide, hub.y - 1, wide * 2.0, 2), BRIGHT)
	draw_rect(Rect2(hub.x - 1, hub.y - 12, 2, 24), BRIGHT)
	draw_rect(Rect2(hub.x - 2, hub.y - 2, 4, 4), DARK)
