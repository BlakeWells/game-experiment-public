class_name Television
extends Interactable
## A small television. There are no programmes any more, only drifting colours and now and then a notice
## that stands still. It calms whoever watches, and anyone else can hear it.

@export var light: NodePath
## Where its picture is, measured from this node.
@export var screen := Rect2(-17, -8, 34, 14)
## Whether it draws its own small set. Otherwise a picture of one stands there already.
@export var has_case := true

const CASE := Color("23262b")
const EDGE := Color("363b42")
## Dim colours that slowly run into each other. Never quick: flashing can cause seizures.
const COLORS := [Color("2f5a78"), Color("4a4668"), Color("6b4a4a"), Color("3f6358"), Color("56626e")]
const EACH := 5.0
const NOTICE := Color("6a5a34")
## Every so many seconds a notice comes up, and stays for a while.
const NOTICE_EVERY := 40.0
const NOTICE_LASTS := 9.0
const HEARD_EVERY := 4.0
const LOUDNESS := 0.3
## Watching gives this much sanity in an hour, from no further away than this.
const SOOTHES := 0.1
const NEAR := 130.0

var _time := 0.0
var _to_sound := 0.0
var _color: Color = COLORS[0]
var _case := Node2D.new()
var _shine := Node2D.new()

@onready var _light: PixelLight = get_node(light)


func _ready() -> void:
	# This node has to be seen by both cameras, or what hangs below it is hidden from them.
	visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN
	add_to_group("televisions")
	_case.visibility_layer = PixelRenderer.ART
	if has_case:
		_case.draw.connect(_draw_case)
	add_child(_case)
	_shine.visibility_layer = PixelRenderer.SCREEN
	_shine.draw.connect(_draw_shine)
	add_child(_shine)


func prompt() -> String:
	return "Turn off TV" if _light.switched_on else "Turn on TV"


func seen_as() -> String:
	return "TV"


## It stands on the shelf, and is what the hand goes to first.
func distance_from(x: float) -> float:
	return maxf(0.0, super(x) - 8.0)


func use(game: Game) -> void:
	_light.switched_on = not _light.switched_on
	_to_sound = 0.0
	if _light.switched_on and not _light.powered:
		game.say("No power.")


func is_running() -> bool:
	return _light.current_energy() > 0.0


func is_showing_notice() -> bool:
	return fposmod(_time, NOTICE_EVERY) > NOTICE_EVERY - NOTICE_LASTS


## Whether the survivor stands near and faces it.
func is_watched(survivor: Survivor) -> bool:
	var gap := global_position.x - survivor.world_x
	return is_running() and absf(gap) < NEAR and (absf(gap) < 16.0 or gap * survivor.look_side() > 0.0) and not survivor.is_hiding() and not survivor.is_acting()


func _process(delta: float) -> void:
	_shine.queue_redraw()
	if not is_running():
		return
	_time += delta
	var part := fposmod(_time / EACH, COLORS.size())
	var wanted: Color = NOTICE if is_showing_notice() else (COLORS[int(part)] as Color).lerp(COLORS[(int(part) + 1) % COLORS.size()], smoothstep(0.0, 1.0, fposmod(part, 1.0)))
	_color = _color.lerp(wanted, 1.0 - exp(-delta * 1.6))
	_light.color = _color.lightened(0.25)
	var game := get_tree().get_first_node_in_group("game") as Game
	if game == null or game.level != get_parent():
		return
	if is_watched(game.survivor):
		game.needs.soothing = maxf(game.needs.soothing, SOOTHES)
	_to_sound -= delta
	if _to_sound <= 0.0:
		_to_sound = HEARD_EVERY
		game.noise.emit(global_position, LOUDNESS)


func _draw_case() -> void:
	_case.draw_rect(Rect2(-20, -10, 40, 20), CASE)
	_case.draw_rect(Rect2(-20, -10, 40, 1), EDGE)
	_case.draw_rect(screen.grow(1), Color("15171a"))
	_case.draw_rect(screen, Color("1d2226"))
	for x: float in [10, 13, 16]: # buttons below the screen
		_case.draw_rect(Rect2(x, 8, 2, 1), Color("7d858d"))
	for y in 4: # the antenna
		_case.draw_rect(Rect2(-2 - y, -11 - y, 1, 1), Color("7d858d"))
		_case.draw_rect(Rect2(1 + y, -11 - y, 1, 1), Color("7d858d"))


func _draw_shine() -> void:
	if not is_running():
		return
	_shine.draw_rect(screen, _color)
	if is_showing_notice(): # a triangle and lines of text, too small to read
		var ink := _color.lightened(0.55)
		for y in 4:
			_shine.draw_rect(Rect2(-14 - y, -4 + y, 1 + y * 2, 1), ink)
		for line: Array in [[-7, -5, 20], [-7, -2, 15], [-14, 3, 28]]:
			_shine.draw_rect(Rect2(line[0], line[1], line[2], 1), ink)
		return
	# Soft shapes that drift past.
	for i in 3:
		var x := fposmod(_time * (1.3 + i * 0.7) + i * 11.0, screen.size.x)
		var wide := minf(5.0 + i * 2.0, screen.size.x - floorf(x))
		_shine.draw_rect(Rect2(screen.position + Vector2(floorf(x), 2 + i * 4), Vector2(wide, 4)), _color.lightened(0.08 + 0.05 * i))
