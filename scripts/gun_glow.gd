class_name GunGlow
extends PixelLight
## Gunfire in the hall outside, seen from a room: warm light under the front door that swells and dies down again. It
## takes a burst as one, so it never flickers.

const RISES := 2.2
const FALLS := 0.9
const BRIGHT := 0.75

var _to := 0.0


func _init() -> void:
	kind = PixelLight.Kind.GLOW
	reach = 74.0
	energy = 0.0
	color = Color(1.0, 0.8, 0.5)
	needs_power = false
	can_falter = false
	switched_on = false


## Shots there. Only the rooms along that hall show it.
func fired(game: Game, where: String, at: float) -> void:
	var here := Building.short(game.shown_place())
	if not Building.ROOMS.has(here) or Building.place(Building.ROOMS[here][1]) != where:
		return
	_to = BRIGHT * clampf(1.3 - absf(at - Building.ROOMS[here][2]) / 1200.0, 0.25, 1.0) * PixelLight.restless
	position = Vector2(Building.ROOMS[here][3], game.survivor.ground() + 56.0)


func _process(delta: float) -> void:
	super(delta)
	energy = move_toward(energy, _to, delta * (RISES if _to > energy else FALLS))
	if energy >= _to:
		_to = 0.0
	switched_on = energy > 0.01
