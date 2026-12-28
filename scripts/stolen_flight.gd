class_name StolenFlight
extends CanvasLayer
## The helicopter without its pilot. Seen from the side against the sky over the city: whoever has learned it flies away.
## Everybody else gets it off the roof, and that is all.

const PICTURE := preload("res://art/helicopter_big.png")
const HUB := Vector2(333, 58)
const BLADES := 324.0
const STEEL := Color(0.12, 0.14, 0.17)
## Seconds: it comes up, it goes its way or starts to turn, and the dark.
const RISES := 5.0
const FLIES := 5.5
const FALLS := 4.6
const SMALL := 0.5

## Said at the end by somebody who can fly.
var home := "I had not forgotten how. The city got small, and nothing down there could follow."
var _game: Game
var _can_fly := false
var _time := 0.0
var _sank := false
var _glow := 0.0
var _page := Control.new()
var _rows := []
var _shine := GradientTexture2D.new()


static func begin(game: Game, can_fly: bool) -> StolenFlight:
	for node in game.get_children():
		if node is StolenFlight:
			return node
	var it := StolenFlight.new()
	it._game = game
	it._can_fly = can_fly
	game.add_child(it)
	return it


func _ready() -> void:
	layer = 80
	process_mode = PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_page.draw.connect(_draw_page)
	add_child(_page)
	_shine.fill = GradientTexture2D.FILL_RADIAL
	_shine.fill_from = Vector2(0.5, 0.5)
	_shine.fill_to = Vector2(1.0, 0.5)
	_shine.width = 85 # as coarse as the rest
	_shine.height = 85
	_shine.gradient = Gradient.new()
	_shine.gradient.colors = [Color(1.0, 0.62, 0.32, 0.5), Color(1.0, 0.5, 0.24, 0.2), Color(1.0, 0.45, 0.2, 0.0)]
	_shine.gradient.offsets = [0.0, 0.45, 1.0]
	var dice := RandomNumberGenerator.new()
	dice.seed = 26
	for i in 34: # roofs, the nearer ones darker
		_rows.append([i * 24 - 40 + dice.randi_range(-6, 6), dice.randi_range(26, 74), dice.randi_range(18, 44), i % 2])


func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	_page.queue_redraw()
	if _can_fly:
		if _time > RISES + FLIES:
			_end(home)
	else:
		if not _sank and _time > RISES + FALLS:
			_sank = true
			_game.sounds.play("bang", _game, _game.survivor.world_x, 0.9)
		_glow = move_toward(_glow, 1.0 if _sank and _time < RISES + FALLS + 1.6 else 0.0, delta * (1.1 if _sank else 1.0))
		if _time > RISES + FALLS + 3.4:
			_end("It went up. For a moment I really thought I could do it. Then the city turned over.")


func _end(line: String) -> void:
	set_process(false)
	Ending.begin(_game, line)


## Where the hub is, in the page of 640 x 360, and how far it leans.
func _craft_at() -> Array:
	var up := smoothstep(0.0, 1.0, minf(_time / RISES, 1.0))
	var at := Vector2(250, 330).lerp(Vector2(270, 130), up) + Vector2(sin(_time * 1.3) * 5.0, sin(_time * 0.9) * 4.0)
	var on := maxf(0.0, _time - RISES)
	if _can_fly:
		var part := on / FLIES
		return [at + Vector2(620.0, -90.0) * part * part, 0.12 * minf(1.0, part * 2.0), lerpf(SMALL, 0.2, minf(1.0, part))]
	var part := on / FALLS
	return [at + Vector2(sin(on * 2.2) * 34.0 * minf(1.0, part * 2.0) + 210.0 * part * part, 330.0 * part * part * part), sin(on * 2.2) * 0.2 * minf(1.0, part * 2.5) + 0.75 * part * part * part, SMALL]


func _draw_page() -> void:
	var zoom := maxf(1.0, floorf(_page.size.y / 360.0))
	var off := ((_page.size - Vector2(640, 360) * zoom) / 2.0).round()
	_page.draw_rect(Rect2(Vector2.ZERO, _page.size), Color("1b212a"))
	_page.draw_set_transform(off, 0.0, Vector2.ONE * zoom)
	var night := _game.clock.night()
	var high := Color("7f8b98").lerp(Color("141a24"), night)
	var low := Color("b9ada0").lerp(Color("2c2b34"), night)
	for i in 24:
		_page.draw_rect(Rect2(-200, i * 15, 1040, 15), high.lerp(low, i / 23.0))
	var craft := _craft_at()
	for near in 2:
		if near == 1 and not _can_fly and _time > RISES: # it goes down between the two rows
			_draw_craft(craft)
		for row: Array in _rows:
			if row[3] == near:
				var tall: float = row[1] * (1.25 if near else 1.0)
				_page.draw_rect(Rect2(row[0], 360.0 - tall - (0.0 if near else 26.0), row[2] + 8.0, tall + 40.0), low.lerp(Color("20262e"), 0.55 + near * 0.25))
		if near == 0 and _glow > 0.0: # soft and once, behind the houses
			_page.draw_texture_rect(_shine, Rect2(330, 160, 340, 340), false, Color(1, 1, 1, _glow))
	if _can_fly or _time <= RISES:
		_draw_craft(craft)
	_page.draw_rect(Rect2(-200, 0, 1040, 360), Color(0.02, 0.025, 0.03, clampf(1.0 - _time / 1.2, 0.0, 1.0)))
	_page.draw_set_transform(Vector2.ZERO)


func _draw_craft(craft: Array) -> void:
	var zoom := maxf(1.0, floorf(_page.size.y / 360.0))
	var off := ((_page.size - Vector2(640, 360) * zoom) / 2.0).round()
	var small: float = craft[2]
	_page.draw_set_transform(off + (craft[0] as Vector2).round() * zoom, craft[1], Vector2.ONE * zoom * small)
	_page.draw_texture(PICTURE, -HUB, Color(0.72, 0.75, 0.8).lerp(Color(0.4, 0.44, 0.52), _game.clock.night()))
	_page.draw_rect(Rect2(-BLADES, 0, BLADES * 2.0, 4), Color(STEEL, 0.55))
	_page.draw_rect(Rect2(sin(_time * 1.3) * BLADES * 0.7 - 42.0, 0, 84, 2), Color(0.6, 0.65, 0.7, 0.18))
	_page.draw_set_transform(off, 0.0, Vector2.ONE * zoom)
