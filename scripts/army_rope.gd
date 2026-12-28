class_name ArmyRope
extends Interactable
## The rope that the soldiers let down from the roof to the window of floor 26, seen from either end, and the lamps they
## set up beside it. It is only there while they are in the building: see Building.army_rope.

const CLIMBS := 6.0
const NOISE := 0.2
const ROPE := [Color("4a5240"), Color("353b2e"), Color("6a7359")]
const GLASS := Rect2(-29, -95, 58, 121)

@export_file("*.tscn") var leads_to := ""
@export var arrive_at := ""
## The end on the roof.
@export var above := false
## Pictures and lights of the camp beside it. See Building.camp.
@export var lamps: Array[NodePath] = []

var _busy := false
var _was_there := false
var _camps := false


func _init() -> void:
	visibility_layer = PixelRenderer.ART
	reach = 46.0


func _ready() -> void:
	_show(false)


func is_there() -> bool:
	var game := _played()
	return game != null and game.building.army_rope


func is_known() -> bool:
	return is_there()


func prompt() -> String:
	if not is_there():
		return ""
	if not above and _played().squad.escort.is_going_on():
		return "Let them pull me up"
	return ("Climb down to floor 26" if above else "Climb up to the roof") + RopeStrength.note(above)


## It comes before the window that it hangs in.
func distance_from(x: float) -> float:
	var far := super(x)
	return far if far > reach else far * 0.3 - 20.0


func seen_as() -> String:
	return "An army rope" if is_there() else ""


func use(game: Game) -> void:
	if not is_there() or _busy or not game.survivor.is_free() or game.squad.stops_at_rope(not above):
		return
	if game.inventory.hands_full:
		game.say("Not with this in my hands.")
		return
	if not (game.squad.escort.is_going_on() and not above) and not RopeStrength.tries(game, above):
		return
	_busy = true
	game.noise.emit(global_position, NOISE)
	game.sounds.play("cloth", game, global_position.x, 0.5)
	await game.stand_facing(position.x, CLIMBS * (0.6 if above else 1.0) * game.needs.slowness() * game.squad.escort.climbs())
	_busy = false
	if game.is_seized() or game.level != get_parent() or not is_there():
		return
	game.travel(leads_to, arrive_at, false)
	if above:
		RopeStrength.land(game)


func _process(_delta: float) -> void:
	if is_there() != _was_there:
		_was_there = is_there()
		queue_redraw()
	var camps := _was_there and not above and _played().building.camp
	if camps != _camps:
		_camps = camps
		_show(camps)


func _show(there: bool) -> void:
	for path in lamps:
		var node := get_node(path)
		if node is PixelLight:
			node.switched_on = there
		else:
			(node as CanvasItem).visible = there


func _draw() -> void:
	if not is_there():
		return
	if above: # a stake behind the parapet, and the rope over the edge
		draw_rect(Rect2(-9, 26, 18, 4), Color("3b444d"))
		draw_rect(Rect2(-3, 6, 6, 21), Color("59605f"))
		draw_rect(Rect2(-3, 6, 2, 21), Color("7e8886"))
		draw_rect(Rect2(-5, 12, 10, 4), ROPE[2])
		draw_rect(Rect2(-2, -20, 4, 32), ROPE[0])
		draw_rect(Rect2(-5, -21, 10, 3), Color("23272e"))
		return
	# The pane is pushed up: its lower edge hangs in the frame.
	draw_rect(Rect2(GLASS.position.x, GLASS.position.y + 22, GLASS.size.x, 4), Color("4e555f"))
	draw_rect(Rect2(GLASS.position.x, GLASS.position.y + 22, GLASS.size.x, 1), Color("79818a"))
	var long := int(GLASS.size.y) + 46
	for i in long:
		draw_rect(Rect2(roundf(sin(i * 0.03) * 1.4) - 2.0, GLASS.position.y + i, 4, 1), ROPE[0] if i % 6 < 4 else ROPE[1])
	draw_rect(Rect2(-6, GLASS.position.y + long, 12, 4), ROPE[2]) # what is left lies on the floor
	draw_rect(Rect2(-9, GLASS.position.y + long + 3, 19, 4), ROPE[0])
	draw_rect(Rect2(-7, GLASS.end.y - 1, 14, 4), Color("23272e")) # rubber over the sill


func _played() -> Game:
	return get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
