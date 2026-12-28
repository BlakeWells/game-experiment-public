class_name Glowstick
extends PixelLight
## The glow of a cracked glowstick, and the stick itself where it is not drawn anyway. It burns for LASTS hours, then gets
## weaker for FADES more, and nothing switches it off. It is no electric light: no switch, no power and no monster makes it falter.
## See Glowsticks for who has one.

signal went_dark

## By id.
const COLORS := {"glow_green": Color(0.42, 1.0, 0.45), "glow_orange": Color(1.0, 0.6, 0.24), "glow_blue": Color(0.32, 0.66, 1.0), "glow_pink": Color(1.0, 0.42, 0.74), "glow_uv": Color(0.4, 0.13, 1.0)}
## Rare, and more than a light to the Mimic, see Glowsticks. Nobody tells the survivor. It burns for UV_LASTS hours only,
## the last UV_FADES of them ever weaker.
const UV := "glow_uv"
const UV_LASTS := 5.0
const UV_FADES := 2.0
const SPENT := "glow_spent"
const LASTS := 12.0
const FADES := 4.0
const BRIGHT := 0.62
## How well whoever wears one can be seen, from 0 to 1, and how far away its light still helps to see somebody.
## Just below Mimic.PLAIN_FROM: it still overlooks who stands still, but keeps whom it has seen in sight for longer.
const SHOWS := 0.5
const SHOWS_TO := 170.0
## So near to it hands and eyes can work.
const READS_TO := 90.0

## The hour now, see Glowsticks.
static var now := 0.0

var id := ""
var until := INF
## Drawn hanging from somebody.
var hangs := false
## Goes out softly when it is tucked away, and comes back the same way.
var _open := 0.0
var tucked := false
var _stick := Node2D.new()


func _init(what := "glow_green", burns_until := INF) -> void:
	kind = Kind.GLOW
	reach = 34.0
	energy = BRIGHT
	halo = 0.7
	needs_power = false
	can_falter = false
	_stick.visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN
	_stick.draw.connect(_draw_stick)
	add_child(_stick)
	add_to_group("glowsticks")
	become(what, burns_until)


func become(what: String, burns_until: float) -> void:
	id = what
	color = COLORS.get(id, Color.WHITE)
	until = burns_until
	_stick.queue_redraw()


## Hours until it is dark.
static func lasts(id: String) -> float:
	return UV_LASTS if id == UV else LASTS + FADES


static func fades(id: String) -> float:
	return UV_FADES if id == UV else FADES


## How much of it is left, from 0 to 1.
static func strength_of(burns_until: float, id: String) -> float:
	return clampf((burns_until - now) / fades(id), 0.0, 1.0)


## For a closer look.
static func time_words(burns_until: float) -> String:
	var left := burns_until - now
	return "It glows for about %d more hours." % roundi(left) if left >= 1.5 else ("It is getting weak." if left > 0.0 else "It is dark.")


func strength() -> float:
	return strength_of(until, id) * _open


func _ready() -> void:
	_open = 0.0 if hangs else 1.0
	_stick.visible = hangs


func _process(delta: float) -> void:
	super(delta)
	if until <= now:
		until = INF # says so once
		energy = 0.001
		went_dark.emit()
	if hangs:
		_open = move_toward(_open, 0.0 if tucked else 1.0, delta * 1.5)
		_stick.visible = _open > 0.0
		_stick.modulate.a = 0.3 + 0.7 * strength() if _open > 0.0 else 0.0


func _steady_energy() -> float:
	return energy * strength_of(until, id) * (_open if is_inside_tree() else 1.0)


func lights_up() -> Vector2:
	return Vector2(SHOWS_TO, SHOWS / energy)


func reads_to() -> float:
	return READS_TO * strength_of(until, id)


func _draw_stick() -> void:
	_stick.draw_rect(Rect2(-1, -2, 2, 1), Color("a9adad"))
	_stick.draw_rect(Rect2(-1, -1, 2, 8), color)
	_stick.draw_rect(Rect2(-1, 0, 1, 6), color.lerp(Color.WHITE, 0.65))
