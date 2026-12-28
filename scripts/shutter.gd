class_name Shutter
extends SideDoor
## A steel fire shutter across a hallway, seen from its edge. Its motor needs the power of this section.
## Without power it stays the way it is, but from the left, where its chain hangs, it can be forced up by hand.
## Nothing gets through while it is down.

const TAKES := 2.6
const LOUD := 0.8
## Seconds of pulling on the chain.
const BY_HAND := 14.0
const STEEL := Color("7a838c")
const DARK := Color("3a4149")

var _rattle := 0.0
var _work := Work.new()


func _init() -> void:
	grab = Vector2(16, 90)
	doorway_top = 92.0
	mark_at = Vector2(6, 214)
	label_at = Vector2(6, 150)
	reach = 52.0
	visibility_layer = PixelRenderer.ART


func stops_mimics() -> bool:
	return true


func prompt() -> String:
	if not _has_power():
		if _at_chain() and amount < 1.0:
			return "Hold to pull it up"
		return Toolbox.PROMPT if amount < 1.0 and Toolbox.mine(get_tree().get_first_node_in_group("game") as Game) else "Try the shutter"
	return "Let the shutter down" if is_open else "Raise the shutter"


func second_prompt() -> String:
	return ""


func use(game: Game) -> void:
	if not _has_power() and _at_chain() and amount < 1.0:
		_work.start(game, Vector2(middle(), 214), Work.HAMMER, true)
	elif not _has_power() and amount < 1.0 and Toolbox.mine(game):
		ToolWork.start(game, Vector2(middle(), 214), force_up)
	elif not _has_power():
		game.sounds.play("locked", game, middle(), 0.6)
		game.be_heard(game.survivor.position, 0.1)
		game.say("A motor, and no power. The hall switch on this side has to work first, and the generator.")
	elif amount == 0.0 or amount == 1.0:
		is_open = not is_open
		_rattle = 0.0


func force_up() -> void:
	is_open = true
	amount = 1.0
	queue_redraw()


## The survivor is on the side with the chain.
func _at_chain() -> bool:
	var game := get_tree().get_first_node_in_group("game") as Game
	return game != null and game.survivor.world_x < middle()


func _has_power() -> bool:
	return (get_parent() as Level).power


func _process(delta: float) -> void:
	var pulled := _work.update(delta)
	if pulled > 0.0:
		amount = minf(1.0, amount + pulled / BY_HAND)
		is_open = amount >= 0.6
		if amount == 1.0:
			_work.stop()
		queue_redraw()
		return
	var target := 1.0 if is_open else 0.0
	if amount == target:
		return
	var game := get_tree().get_first_node_in_group("game") as Game
	if not _has_power(): # stuck halfway; it goes on once the power is back
		return
	if not is_open and game and game.level == get_parent() and absf(game.survivor.world_x - middle()) < CLEARANCE:
		is_open = true # it feels somebody below it
		return
	amount = move_toward(amount, target, delta / TAKES)
	_rattle -= delta
	if _rattle <= 0.0 and game:
		_rattle = 0.6
		game.sounds.play("cord", game, middle(), 0.7)
		game.noise.emit(Vector2(middle(), 200), LOUD)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-10, doorway_top - 8, 32, 20), DARK)
	draw_rect(Rect2(-10, doorway_top - 8, 32, 1), STEEL)
	draw_rect(Rect2(-7, doorway_top - 4, 26, 2), Color("23272e"))
	for x in [-2, 13]: # the rails, one behind the other
		draw_rect(Rect2(x, doorway_top + 12, 1, floor_top - doorway_top - 12 + (x + 2) * 0.6), DARK)
	for y in range(int(doorway_top) + 12, 236, 4): # the chain
		draw_rect(Rect2(-6, y, 1, 3), STEEL)
	var top := doorway_top + 12.0
	var bottom := lerpf(floor_top + 6.0, top + 6.0, amount)
	var y := bottom
	while y > top:
		var tall := minf(6.0, y - top)
		draw_rect(Rect2(1, y - tall, 9, tall), STEEL)
		draw_rect(Rect2(1, y - tall, 9, 1), Color("a2abb1"))
		draw_rect(Rect2(8, y - tall, 2, tall), Color("4e555f"))
		y -= 6.0
	draw_rect(Rect2(0, bottom, 11, 3), Color("c9a24a"))
	for i in 3:
		draw_rect(Rect2(1 + i * 4, bottom, 2, 3), Color("23272e"))


func what() -> String:
	return "Shutter"
