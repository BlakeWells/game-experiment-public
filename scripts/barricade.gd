class_name Barricade
extends Node2D
## Boards over the inside of a door. Place it below a RoomDoor or LockedDoor, in the middle of the door.
## Without boards at hand it is made of whatever stands around: that takes longer and holds much less.
## Whatever pounds on the other side calls `pound`.

signal gave_way

const TAKES := 2.4
const COMES_DOWN_IN := 4.0
const NEEDS := 2
const WOOD := [Color("8a6540"), Color("7b5836"), Color("946f49")]
## Each board: how high in the middle, how much it slants, how long.
const BOARDS := [[-34.0, 0.14, 74.0], [4.0, -0.17, 78.0], [38.0, 0.09, 72.0]]
const SHAKES := 0.22
## The same with junk: about four minutes of the game to build, and the pounding it takes.
const JUNK_TAKES := 12.0
const JUNK_HOLDS := 6.0
## Out in the hall junk only has to be wedged under the handle. That goes faster and is not as loud.
const WEDGE_TAKES := 7.0
const WEDGE_NOISE := 0.6

## Game minutes of pounding that it takes.
@export var holds := 60.0

## Made of junk.
var makeshift := false
## On the hall side of an apartment door, against whatever is in there.
var outside := false
var left := 0.0
## How far it is built, from 0 to 1.
var built := 0.0
var _work := Work.new()
var _down := false
var _game: Game
var _shake := 0.0


func _init() -> void:
	visibility_layer = PixelRenderer.ART


func is_up() -> bool:
	return built >= 1.0


## 0 whole, 1 and 2 worse and worse.
func stage() -> int:
	return clampi(int(3.0 * (1.0 - left / (JUNK_HOLDS if makeshift else holds))), 0, 2)


func words() -> String:
	if makeshift:
		return ["It is holding, for now.", "It is coming apart.", "One more push and it falls over."][stage()]
	return ["The boards are holding.", "The boards are coming loose.", "That won't hold much longer."][stage()]


func prompt() -> String:
	if _work.is_going():
		return ""
	if is_up():
		return "Clear the door" if makeshift else "Take the boards down"
	var game := get_tree().get_first_node_in_group("game") as Game
	if built > 0.0 or game and count(game, "slat") >= NEEDS:
		return "Board it up from outside" if outside else "Barricade"
	return "Wedge it shut with junk" if outside else "Block it with junk"


static func count(game: Game, id: String) -> int:
	return game.inventory.count(id)


func use(game: Game) -> void:
	if _work.is_going() or not game.survivor.is_free():
		return
	_game = game
	_down = is_up()
	if built == 0.0:
		makeshift = count(game, "slat") < NEEDS
		for i in 0 if makeshift else NEEDS:
			game.inventory.use_up("slat")
	_work.start(game, global_position, Work.HAMMER if _down else Work.HAMMER.merged({every = 0.8, noise = WEDGE_NOISE if outside and makeshift else (0.7 if makeshift else 1.15)}, true), false)


## Something pounds on the door for this many game minutes. True when the boards give way.
func pound(minutes: float) -> bool:
	if not is_up():
		return true
	left -= minutes
	_shake = 1.0
	queue_redraw()
	if left > 0.0:
		return false
	_fall(0)
	gave_way.emit()
	return true


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta / SHAKES)
		queue_redraw()
	var worked := _work.update(delta)
	if worked == 0.0:
		return
	queue_redraw()
	if _down:
		built = maxf(0.0, built - worked / COMES_DOWN_IN)
		if built == 0.0:
			_work.stop()
			_fall(NEEDS if stage() < 2 else 1)
	else:
		built = minf(1.0, built + worked / ((WEDGE_TAKES if outside else JUNK_TAKES) if makeshift else TAKES))
		if is_up():
			left = JUNK_HOLDS if makeshift else holds
			_work.stop()
			if outside:
				_game.say("Nobody gets out here. Not for long." if makeshift else "Nobody gets out here for a while.")
				return
			_game.say("It won't hold long. Better than nothing." if makeshift else "That should hold for a while.")


## The boards are gone. This many slats are still good, and lie on the floor. Junk is only junk again.
func _fall(good: int) -> void:
	built = 0.0
	left = 0.0
	queue_redraw()
	var level := get_parent()
	while not level is Level:
		level = level.get_parent()
	var game := get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else _game
	if game:
		game.event_log.note("barricade", "A barricaded door is open again", level.scene_file_path)
	for i in 0 if makeshift else good:
		Stash.drop(level, Item.new("slat"), global_position.x)


func _draw() -> void:
	var worn := stage() if is_up() else 0
	for i in BOARDS.size():
		var part := clampf(built * BOARDS.size() - i, 0.0, 1.0)
		if part <= 0.0 or worn == 2 and i == 0:
			continue
		var board: Array = BOARDS[i]
		var loose := worn > 0 and i == 1
		var slant: float = board[1] + (0.16 if loose else 0.0)
		var shift := Vector2(0, roundf(_shake * sin(_shake * TAU * 1.5 + i) * 1.6))
		var broken := worn == 2 and i == 2
		for x in int(board[2] * part):
			if broken and absi(x - 40) < 3 + (x * 7) % 4:
				continue
			var at := Vector2(x - board[2] / 2.0, roundf(board[0] + (x - board[2] / 2.0) * slant)) + shift
			draw_rect(Rect2(at, Vector2(1, 10)), WOOD[i])
			draw_rect(Rect2(at, Vector2(1, 1)), WOOD[i].lightened(0.25))
			draw_rect(Rect2(at + Vector2(0, 9), Vector2(1, 2)), WOOD[i].darkened(0.55))
			if (x * 5 + i * 3) % 13 < 6:
				draw_rect(Rect2(at + Vector2(0, 3 + (x / 9 + i) % 4), Vector2(1, 1)), WOOD[i].darkened(0.22))
		for end: float in ([0.09, 0.91] if part == 1.0 else [0.09]): # nails
			var x: float = (end - 0.5) * board[2]
			draw_rect(Rect2(Vector2(roundf(x), roundf(board[0] + x * slant) + 4.0) + shift, Vector2(2, 2)), Color("23272e"))
