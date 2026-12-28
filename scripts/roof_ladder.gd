class_name RoofLadder
extends Interactable
## The last piece of the fire escape: from the platform of floor 26 up to the open side of the construction site. Its lower half is folded up,
## so that nobody gets up there from below without some noise. Once it is down it stays down, for everybody.

const HIGH := 226.0
const FOLDED := 118.0
const STEEL := Color("565f66")
const LIGHT := Color("7c868d")
const SHADE := Color("363d44")
const FALLS := 0.7
const LOUD := 0.8
const CLIMBS := 4.5
const NOISE := 0.25

@export_file("*.tscn") var leads_to := ""
@export var arrive_at := ""
## The upper end: two rails over the edge.
@export var above := false

var _down := -1.0
var _busy := false


func _init() -> void:
	visibility_layer = PixelRenderer.ART
	reach = 40.0
	grab = Vector2(18, 80)


## 0 is folded up, 1 is down.
func amount() -> float:
	return clampf(_down, 0.0, 1.0)


func is_down() -> bool:
	var game := _played()
	return game != null and game.building.ladder_down


func prompt() -> String:
	if above:
		return "Climb down to the fire escape"
	return "Climb up to the site" if is_down() else "Pull the ladder down"


func seen_as() -> String:
	return "A ladder over the edge" if above else ("The ladder to the construction site" if is_down() else "A ladder, folded up")


func use(game: Game) -> void:
	if _busy or not game.survivor.is_free():
		return
	if game.inventory.hands_full:
		game.say("Not with this in my hands.")
		return
	_busy = true
	if not is_down():
		await _let_down(game)
		if not above:
			_busy = false
			return
	game.noise.emit(global_position, NOISE)
	game.sounds.play("step", game, global_position.x, 0.5)
	await game.stand_facing(position.x, CLIMBS * (0.6 if above else 1.0) * game.needs.slowness())
	_busy = false
	if not game.is_seized() and game.level == get_parent():
		game.travel(leads_to, arrive_at, false)


func _let_down(game: Game) -> void:
	await game.stand_facing(position.x, 0.8)
	game.building.ladder_down = true
	game.sounds.play("grate", game, global_position.x, 0.7)
	await game.get_tree().create_timer(FALLS).timeout
	game.sounds.play("vent_breaks", game, global_position.x, 0.6)
	game.noise.emit(global_position, LOUD)
	game.say("It's down. The whole side of the building heard that.")


func _process(delta: float) -> void:
	var wanted := 1.0 if is_down() else 0.0
	if _down < 0.0 or _down != wanted:
		_down = wanted if _down < 0.0 else move_toward(_down, wanted, delta / FALLS)
		queue_redraw()


func _draw() -> void:
	if above: # the rails bend over the parapet
		for x: float in [-13.0, 9.0]:
			draw_rect(Rect2(x, -34, 4, 52), STEEL)
			draw_rect(Rect2(x, -34, 1, 52), LIGHT)
			draw_rect(Rect2(x, -36, 4, 3), LIGHT)
		for y: float in [-14.0, 2.0]:
			draw_rect(Rect2(-9, y, 18, 3), SHADE)
		return
	_flight(-FOLDED - 108.0, FOLDED + 4.0, STEEL)
	var low := lerpf(-FOLDED - 100.0, -FOLDED, amount())
	_flight(low, FOLDED - 2.0 if amount() > 0.0 else 100.0, STEEL.lightened(0.06))


## Two rails and the rungs between them, from there so far down.
func _flight(from: float, long: float, color: Color) -> void:
	for y in range(6, int(long) - 3, 13):
		draw_rect(Rect2(-10, from + y, 20, 3), SHADE)
		draw_rect(Rect2(-10, from + y, 20, 1), LIGHT)
	for x: float in [-13.0, 10.0]:
		draw_rect(Rect2(x, from, 3, long), color)
		draw_rect(Rect2(x, from, 1, long), LIGHT)


func _played() -> Game:
	return get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
