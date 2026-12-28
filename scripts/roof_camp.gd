class_name RoofCamp
extends Node2D
## What stands on the roof besides the old defenses: the pilot's fire in an oil drum with a box of field rations next to
## it, the lamps that somebody brings her, and the upper end of the elevator. The fire and the box are only there while
## the helicopter is. See Guests for the people around it.

const FIRE_AT := 1664.0
const FLOOR := 312.0
const BARREL := preload("res://art/fire_barrel.png")
const BOX := preload("res://art/mre_box.png")
const BOX_AT := -28.0
const LAMP := preload("res://art/clothes/floor_spotlight.png")
const LAMPS_AT := [1330.0, 2540.0]
## Hours in which it burns.
const BURNS := [17.5, 8.0]
const RATIONS := ["mre", "mre", "mre", "mre", "water", "water"]
const LIFT_AT := 285.0

var amount := 0.0
var _time := 0.0
var _there := false
var _lamps := -1
var _glow := PixelLight.new()
var _wide := PixelLight.new()
var _rations := Stash.new()
var _look := FireBarrel.new()
var _spots: Array[PixelLight] = []


## The drum, for whoever wants to warm their hands.
class FireBarrel extends Interactable:
	var burns := false
	var _warm_at := -1.0

	func _init() -> void:
		grab = Vector2(20, 28)
		label_at = Vector2(0, -56)
		reach = 0.0

	func prompt() -> String:
		return "Warm my hands" if burns else "Look at the drum"

	func seen_as() -> String:
		return "A fire" if burns else "Cold ashes"

	func use(game: Game) -> void:
		if not burns:
			game.say("Cold. She lights it in the evening.")
			return
		if game.traces.now() - _warm_at > 1.0:
			_warm_at = game.traces.now()
			game.needs.take({"sanity": 0.06})
		game.say(["Nobody says anything. It is the best hour of the week.", "Warm. I had forgotten what that is like on my face.", "The smoke goes straight up. Everybody in the city can see that we are here."].pick_random())


static func build(level: Level) -> void:
	var it := RoofCamp.new()
	it.name = "RoofCamp"
	it.visibility_layer = PixelRenderer.ART
	level.add_child(it)
	level.move_child(it, level.get_node("Sandbags2").get_index() + 1) # in front of the sandbags, which hid the fire
	it._rations.name = "Rations"
	it._rations.what = "field rations"
	it._rations.holds = PackedStringArray(RATIONS)
	it._rations.position = Vector2(FIRE_AT + BOX_AT, 286)
	it._rations.reach = 0.0
	it._rations.grab = Vector2(24, 18)
	it._rations.label_at = Vector2(0, -30)
	WaitingThings.add_to(level, Squad.ROOF, it)
	level.add_child(it._rations)
	it._rations.owner = level


func _ready() -> void:
	for light: PixelLight in [_glow, _wide]:
		light.kind = PixelLight.Kind.GLOW
		light.color = Color(1.0, 0.62, 0.3)
		light.needs_power = false
		light.can_falter = false
		light.energy = 0.0
		light.position = Vector2(FIRE_AT, FLOOR - 58.0)
		add_child(light)
	_glow.reach = 70.0
	_wide.reach = 210.0
	_look.position = Vector2(FIRE_AT, FLOOR - 24.0)
	add_child(_look)


func _process(delta: float) -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	if game == null:
		return
	_time += delta
	var there := game.squad.is_out()
	var burns := there and Person.is_in(BURNS, game.clock.hour)
	amount = move_toward(amount, 1.0 if burns else 0.0, delta / 5.0)
	_look.burns = amount > 0.5
	if there != _there:
		_there = there
		_look.reach = 26.0 if there else 0.0
		_rations.reach = 24.0 if there else 0.0
	if game.squad.roof_lamps != _lamps:
		_lamps = game.squad.roof_lamps
		_place_lamps()
	for spot in _spots:
		spot.switched_on = game.clock.night() > 0.3 and there
	var beat := 0.86 + 0.14 * sin(_time * 2.1) * sin(_time * 1.3 + 0.7)
	_glow.energy = 0.95 * amount * lerpf(1.0, beat, PixelLight.restless)
	_wide.energy = 0.42 * amount * lerpf(1.0, beat, PixelLight.restless)
	queue_redraw()


## Those from the hacker's room, one at each end.
func _place_lamps() -> void:
	for spot in _spots:
		spot.queue_free()
	_spots.clear()
	for i in mini(_lamps, LAMPS_AT.size()):
		var light := PixelLight.new()
		light.color = Color(1.0, 0.95, 0.85)
		light.energy = 0.9
		light.reach = 380.0
		light.spread = 1.3
		light.needs_power = false
		light.position = Vector2(LAMPS_AT[i], FLOOR - 40.0 - 120.0)
		add_child(light)
		_spots.append(light)


func _draw() -> void:
	for i in mini(maxi(_lamps, 0), LAMPS_AT.size()):
		draw_texture(LAMP, Vector2(LAMPS_AT[i] - LAMP.get_width() / 2.0, FLOOR - LAMP.get_height()).round())
	if not _there:
		return
	draw_texture(BOX, Vector2(FIRE_AT + BOX_AT - 24.0, FLOOR - 4.0 - BOX.get_height()))
	draw_texture(BARREL, Vector2(FIRE_AT - 32.0, FLOOR - 47.0))
	if amount <= 0.0:
		return
	var top := FLOOR - 45.0
	for k in 5: # tongues of different heights that lean slowly
		var x := FIRE_AT - 11.0 + k * 5.0
		var tall := (9.0 + 8.0 * sin(PI * (k + 0.5) / 5.0) + 4.0 * sin(_time * (1.7 + k * 0.23) + k * 2.1)) * amount
		for y in int(tall):
			var part := y / tall
			var wide := roundf(5.0 * (1.0 - part * part))
			var lean := roundf(sin(_time * 1.6 + k * 1.3 + part * 2.0) * 2.5 * part)
			draw_rect(Rect2(x - floorf(wide / 2.0) + lean, top - y, wide, 1), Color("f0a24a") if part < 0.3 else (Color("e07a30") if part < 0.7 else Color("b8501f")))
	for k in 4: # sparks, very few
		var life := fposmod(_time * 0.35 + k * 0.27, 1.0)
		draw_rect(Rect2(roundf(FIRE_AT - 8.0 + k * 5.0 + sin(_time + k * 2.0) * 6.0), roundf(top - 14.0 - life * 60.0), 1, 1), Color(0.95, 0.6, 0.3, (1.0 - life) * 0.8 * amount))
