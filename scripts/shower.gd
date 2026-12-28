class_name Shower
extends Interactable
## A shower or a bath. It calms like little else and washes off sweat and smell for half a day, but it is loud, and
## whoever stands under it hears nothing coming. Clothes come off, and a mosaic covers the survivor.

const TAKES := 9.0
const HOURS := 0.25
const SANITY := 0.4
const LASTS := 12.0
const NOISE := 0.46
const TILE := 8.0
## Where the mosaic lies, measured from the middle of the survivor's picture.
const COVERS := Rect2(-28, -34, 56, 96)
const SKIN := [Color("d9b193"), Color("a87a5f"), Color("c99b7c"), Color("8f6a54"), Color("e3c3a6")]
const WATER := Color(0.72, 0.84, 0.88)
## Where the feet are when one stands on the ground in front of it.
const GROUND := 316.0

## Where the water comes from: its height, and how far down it goes.
@export var head := 150.0
@export var foot := 292.0
## Sideways from this node.
@export var spout := 0.0
@export var is_bath := false
## The tub that hides the legs: its picture, and how far below its upper edge the rim is.
@export var front: NodePath
@export var rim := 0.0
## A stall with a curtain instead of a glass door. Officers use those too, see DeedsOfWashing.
@export var curtained := false

const CURTAIN := preload("res://art/shower_curtain.png")

var _left := 0.0
var _time := 0.0
var _beat := 0.0
var _veil: Node2D
## Somebody else stands in there, behind the curtain.
var is_taken := false


func _process(delta: float) -> void:
	if not curtained:
		return
	var game := get_tree().get_first_node_in_group("game") as Game
	var who := washes_here(game) if game else null
	if who:
		game.sounds.runs_near = 0.2
	if is_taken or who:
		_time += delta
		is_taken = who != null
		queue_redraw()


## Whoever of the others is in this stall.
func washes_here(game: Game) -> Folk:
	var here := (owner as Level).scene_file_path if owner is Level else ""
	for one: Folk in game.alife.people:
		if one.place == here and DeedsOfWashing.stall_of(one) == str(name):
			return one
	return null


func _draw() -> void:
	if is_taken:
		var floor_at := Vector2(spout, foot - global_position.y)
		for side: float in [-9.0, 5.0]: # bare feet below the hem
			draw_rect(Rect2(floor_at + Vector2(side, -14), Vector2(5, 10)), SKIN[1])
			draw_rect(Rect2(floor_at + Vector2(side, -5), Vector2(9, 4)), SKIN[0])
			draw_rect(Rect2(floor_at + Vector2(side, -1), Vector2(9, 1)), SKIN[3])
		_draw_curtain(self, Vector2.ZERO)


## How far back somebody stands in it: on the tray, not in front of it.
func _back() -> float:
	return clampf(GROUND - foot, 9.0, 24.0) if not is_bath else 14.0


func prompt() -> String:
	return "Take a bath" if is_bath else "Take a shower"


func seen_as() -> String:
	return "Bathtub" if is_bath else "Shower"


func use(game: Game) -> void:
	if not game.survivor.is_free() or game.is_between_places():
		return
	if not game.has_water():
		game.say("Not a drop.")
		return
	if is_taken:
		game.say("Somebody is in there.")
		return
	if game.mimic.gap() < 420.0:
		game.say("Not now. Not with that thing here.")
		return
	await _wash(game)


func _wash(game: Game) -> void:
	var survivor := game.survivor
	var x := global_position.x + spout
	game._travelling = true
	var off := absf(survivor.world_x - x)
	survivor.facing = signf(x - survivor.world_x) if off > 2.0 else survivor.facing
	var goes := 0.1 + off / 110.0
	survivor.act([{clip = "walk", time = goes, x = x, rounds = off / 63.0}, {clip = "to_back", time = 0.3, back = 2.0}, {clip = "away", time = 0.7, back = _back()}, {clip = "hide", time = 0.6, back = _back()}, {clip = "hide_idle", time = 2.4, loop = true}])
	await game.get_tree().create_timer(goes + 1.35).timeout
	if game.is_seized():
		return
	game.sounds.play("soft", game, x, 0.4)
	survivor.wear(Inventory.new())
	var had_light := game.flashlight.on
	game.flashlight.on = false
	game.washing = true
	game.alife.bystanders.begins(is_bath)
	_veil = Node2D.new()
	_veil.visibility_layer = PixelRenderer.ART | PixelRenderer.ACTOR
	_veil.draw.connect(_draw_veil.bind(game))
	game.world.add_child(_veil)
	_left = TAKES
	_beat = 0.0
	while _left > 0.0 and not game.is_seized() and not Input.is_physical_key_pressed(KEY_ESCAPE):
		await game.get_tree().process_frame
		var delta := game.get_process_delta_time()
		_left -= delta
		_time += delta
		_beat -= delta
		if _beat <= 0.0:
			_beat = 1.6
			game.be_heard(survivor.position, NOISE)
			game.show_sound(Vector2(x, 230), NOISE)
		_veil.queue_redraw()
	var done := _left <= 0.0
	game.washing = false
	game.alife.bystanders.ends()
	_left = 0.0
	_veil.queue_free()
	survivor.wear(game.inventory)
	game.flashlight.on = had_light and not game.is_seized()
	if game.is_seized():
		game._travelling = false
		return
	survivor.act([{clip = "hide", time = 0.6, back = 0.0, backwards = true}, {clip = "turn", time = 0.2, backwards = true}], _back())
	game._travelling = false
	if not done:
		return
	game.clock.advance(HOURS)
	game.alife.bystanders.drips()
	game.needs.take({"sanity": SANITY})
	if game.traces.has_method("washed"):
		game.traces.call("washed", LASTS)
	game.say("I had forgotten what clean feels like." if game.needs.levels.sanity > 0.6 else "For ten minutes there was only water.")


## Falling water, a little steam, and the mosaic, which changes about once a second.
func _draw_veil(game: Game) -> void:
	if curtained:
		_draw_curtain(_veil, global_position)
		return
	var at := game.survivor.position.round()
	var step := int(_time)
	for i in int(COVERS.size.x / TILE):
		for k in int(COVERS.size.y / TILE):
			_veil.draw_rect(Rect2(at + COVERS.position + Vector2(i, k) * TILE, Vector2(TILE, TILE)), SKIN[posmod(i * 7 + k * 3 + step * (1 + (i + k) % 3), SKIN.size())])
	var x := at.x
	for i in 0 if is_bath else 11:
		var lane := x - 20.0 + i * 4.0
		var y := fposmod(_time * 150.0 + i * 47.0, 34.0)
		while head + y < foot:
			_veil.draw_rect(Rect2(lane, head + y, 1, 7), Color(WATER, 0.5))
			y += 34.0
	if front:
		var tub := get_node(front) as Sprite2D
		var size := tub.texture.get_size() - Vector2(0, rim)
		_veil.draw_texture_rect_region(tub.texture, Rect2(tub.position + Vector2(0, rim), size), Rect2(Vector2(0, rim), size))
	else: # the glass door, shut behind somebody who really stands in there
		var side := grab.x + 2.0
		var from := Vector2(global_position.x - side, head - 8.0)
		var size := Vector2(side * 2.0, foot + 4.0 - from.y)
		_veil.draw_rect(Rect2(from, size), Color(0.7, 0.8, 0.84, 0.13))
		for shine: Array in [[0.16, 5.0], [0.24, 2.0], [0.7, 3.0]]:
			_veil.draw_rect(Rect2(from + Vector2(roundf(size.x * shine[0]), 4), Vector2(shine[1], size.y - 8.0)), Color(0.85, 0.92, 0.95, 0.09))
		for edge: float in [0.0, size.x - 2.0]:
			_veil.draw_rect(Rect2(from + Vector2(edge, 0), Vector2(2, size.y)), Color("8d9ba1"))
		_veil.draw_rect(Rect2(from.x + size.x - 9.0, 220, 2, 16), Color("5c666b"))
	for i in 5:
		var part := fposmod(_time * 0.16 + i * 0.2, 1.0)
		var wide := 12.0 + 16.0 * part
		_veil.draw_rect(Rect2(roundf(x - wide / 2.0 + sin(_time * 0.7 + i * 2.0) * 12.0), roundf(foot - 20.0 - part * 120.0), wide, 7), Color(WATER, 0.13 * sin(part * PI)))


## The curtain is drawn: it stirs a little, water runs out below it, and steam rises over the rail. `at` is where this node is
## on what it is drawn on.
func _draw_curtain(on: CanvasItem, at: Vector2) -> void:
	var size := Vector2(CURTAIN.get_size())
	var top := Vector2(-size.x / 2.0, foot + 6.0 - size.y - global_position.y) + at
	for i in int(size.x / 6.0): # strip by strip, so that it stirs
		var part := Rect2(i * 6.0, 0, 6, size.y)
		on.draw_texture_rect_region(CURTAIN, Rect2(top + part.position + Vector2(0, roundf(sin(_time * 1.7 + i * 0.8) * 0.8)), part.size), part)
	for i in 9:
		var falls := fposmod(_time * 60.0 + i * 5.0, 9.0)
		on.draw_rect(Rect2(top + Vector2(6.0 + i * 8.0, 149.0 + falls), Vector2(1, 3)), Color(WATER, 0.6))
	for i in 5:
		var part := fposmod(_time * 0.16 + i * 0.2, 1.0)
		var wide := 14.0 + 18.0 * part
		on.draw_rect(Rect2((top + Vector2(size.x / 2.0 - wide / 2.0 + sin(_time * 0.7 + i * 2.0) * 16.0, 10.0 - part * 34.0)).round(), Vector2(wide, 6)), Color(WATER, 0.16 * sin(part * PI)))
