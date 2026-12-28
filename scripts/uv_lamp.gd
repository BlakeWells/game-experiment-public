class_name UvLamp
extends PixelLight
## The tubes of a violet light on its stand, see UvStand. They hang on the generator of their floor and on nothing else: the mains
## don't feed them, and no switch and no monster makes them falter. What they do: UvLamps.

const TUBES: Array[Rect2] = [Rect2(-17, -6, 34, 4), Rect2(-17, 1, 34, 4)]
## The wires of the cage stay in front of the tubes.
const WIRES := [-10.0, 0.0, 10.0]
const VIOLET := Color(0.42, 0.16, 1.0)
## Seconds until it is all there or gone. Soft, like every other lamp.
const COMES := 1.6

## By floor: whether its generator runs. See UvLamps.
static var fed := {}

## Whether it stands and its cable lies.
var is_up := false
## How much of it is on.
var _open := -1.0
var _tubes := Node2D.new()


func _init() -> void:
	kind = Kind.LAMP
	color = VIOLET
	energy = 1.0
	reach = 340.0
	spread = 1.25
	needs_power = false
	can_falter = false
	_tubes.visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN
	_tubes.draw.connect(func() -> void:
		for tube in TUBES:
			_tubes.draw_rect(tube, VIOLET.lerp(Color.WHITE, 0.25))
			_tubes.draw_rect(tube.grow_individual(-1, -1, -1, -1), VIOLET.lerp(Color.WHITE, 0.7))
		for x: float in WIRES:
			_tubes.draw_rect(Rect2(x, -8, 1, 16), Color("2a2440")))
	add_child(_tubes)


## Scenes put everything on one layer, and then the tubes would only be as bright as the wall.
func _ready() -> void:
	visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN


func is_fed() -> bool:
	return is_up and get_parent() is Level and fed.get((get_parent() as Level).floor_number, false)


func _process(delta: float) -> void:
	super(delta)
	var wanted := 1.0 if is_fed() else 0.0
	_open = wanted if _open < 0.0 else move_toward(_open, wanted, delta / COMES)
	_tubes.visible = _open > 0.0
	_tubes.modulate.a = _open


func _steady_energy() -> float:
	return energy * (_open if is_inside_tree() and _open >= 0.0 else float(is_fed()))


## It is bright, but to eyes it is a dim light.
func lights_up() -> Vector2:
	return Vector2(170.0, 0.45)
