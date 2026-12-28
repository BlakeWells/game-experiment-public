class_name Cover
extends Node
## Crouching behind a sofa or under a table. Better than standing there, and much worse than a closet: whoever comes past
## looks down now and then. Light and breath make it worse. Walking off ends it.

const BEHIND := ["sofa", "sofa_lux", "sofa_corner", "armchair", "lounge_chair", "bathtub", "bar", "pool_table", "bed", "double_bed", "bed_metal", "bed_red"]
const UNDER := ["dining", "dining_small", "dining_lux", "table_lux", "work_table", "desk", "desk_student", "desk_lux", "desk_standing", "gaming_desk", "hacker_desk", "sewing_desk", "radio_desk", "workbench", "grand_piano"]
## How often somebody who passes this near looks, in the dark and without a breath to hear, and what makes it worse.
const LOOKS_FROM := 95.0
const LOOKS := 0.4
const LIT := 0.3
const BREATH := 0.2
const SEARCHING := 0.2
## What is left of the light on whoever sits there.
const SHADE := 0.4
## How high somebody is who crouches, how much of the head shows over a sofa, and how far below a table top it stays.
const HIGH := 88.0
const PEEKS := 13.0
const UNDER_TOP := 2.0
## How dim it is under a table.
const GLOOM := Color(0.42, 0.42, 0.5)

const CUT := preload("res://shaders/cut_off.gdshader")

var sprite: Sprite2D
var _game: Game
var _was := [0, 0]
var _settled := false
var _passed := false


static func words_for(id: String) -> String:
	if id in BEHIND:
		return "Hide behind it"
	return "Crawl under it" if id in UNDER else ""


static func begin(game: Game, at: Sprite2D) -> void:
	if not game.survivor.is_free() or game.cover != null or game.is_seized():
		return
	var one := Cover.new()
	one._game = game
	one.sprite = at
	game.cover = one
	game.add_child(one)
	one._go_down()


func _go_down() -> void:
	var survivor := _game.survivor
	var middle := Hauling.box_of(sprite).get_center().x
	var space := _game.level.space_around(survivor.world_x)
	var x := clampf(middle, space.x + 8.0, space.y - 8.0)
	_was = [sprite.visibility_layer, sprite.z_index]
	var box := Hauling.box_of(sprite)
	var under := Hauling.picture_of(sprite) in UNDER
	var ground := survivor.ground() + Survivor.FEET
	var top := box.position.y + UNDER_TOP if under else box.position.y - PEEKS
	var low := minf(0.0, ground - HIGH - top)
	survivor.material = ShaderMaterial.new()
	(survivor.material as ShaderMaterial).shader = CUT
	(survivor.material as ShaderMaterial).set_shader_parameter("line", box.end.y - (3.0 if under else 10.0))
	survivor.act([
		{clip = "walk", time = 0.15 + absf(x - survivor.world_x) / 100.0, x = x, rounds = 0.5 + absf(x - survivor.world_x) / 63.0, back = 8.0},
		{clip = "crouch", time = 0.3, pictures = [0, 1, 2], back = low},
		{clip = "sneak", time = 1.0, pictures = [0], hold = true, back = low},
	])
	_game.be_heard(survivor.position, 0.12)
	await get_tree().create_timer(0.3).timeout
	if is_instance_valid(sprite) and _game.cover == self: # from now on it stands in front of them
		sprite.visibility_layer |= PixelRenderer.ACTOR
		sprite.z_index = 2
	if under and _game.cover == self:
		survivor.create_tween().tween_property(survivor, "modulate", GLOOM, 0.3)


func _process(_delta: float) -> void:
	var survivor := _game.survivor
	_settled = _settled or survivor._clip == "sneak"
	if not is_instance_valid(sprite) or not survivor.is_acting() or _game.is_seized() or _game.level != sprite.get_parent():
		end(false)
	elif _settled and survivor.direction != 0.0:
		end(true)


func end(gets_up: bool) -> void:
	if _game.cover == self:
		_game.cover = null
	if is_instance_valid(sprite):
		sprite.visibility_layer = _was[0]
		sprite.z_index = _was[1]
	_game.survivor.material = null
	_game.survivor.modulate = Color.WHITE
	if gets_up:
		_game.survivor.act([{clip = "crouch", time = 0.25, pictures = [2, 1, 0], back = 0.0}])
	queue_free()


## Down there and out of plain view.
func hides() -> bool:
	return _settled


## Something comes past, `far` away. True when it finds them.
func is_found(far: float, searching: bool) -> bool:
	if far > LOOKS_FROM * 1.8:
		_passed = false
	if far > LOOKS_FROM or _passed:
		return false
	_passed = true
	var chance := LOOKS + (LIT if _game.exposure() > 0.3 else 0.0) + (0.0 if _game.survivor.holding_breath else BREATH) + (SEARCHING if searching else 0.0)
	if randf() < chance:
		return true
	_game.say("It went past.")
	return false
