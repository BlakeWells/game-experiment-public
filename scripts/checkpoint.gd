class_name Checkpoint
extends Node2D
## Where the soldiers live on a floor: sandbags on both sides of the elevator, a lamp on a stand, and a table with the
## medical case. See Building.posts, and Building.checkpoint for the one on 25 where the survivor gives blood. The sandbags
## and the lamp stay on every floor that is theirs, the table goes where they rest. On floor 26 the camp at the window has
## sandbags and lamps of its own, see ArmyRope, and only the table stands here. When the box that looks at blood is on the
## table, see TestKit, its small lamp says how far that is.

const FLOOR := 303.0
const TABLE := preload("res://art/check_table.png")
const BOX := preload("res://art/test_box.png")
const TABLE_AT := 34.0
## Where the box stands on the table, and its dark window, both in the picture of the table.
const BOX_AT := Vector2(52, 12)
const WINDOW := Rect2(56, 16, 10, 3)
const LAMP := preload("res://art/work_lamp.png")
## The open kit in the picture of the table: its middle, and where it stands.
const MEDICAL_AT := Vector2(25, 24)
const LAMP_AT := -84.0
const BAGS := [["res://art/sandbags_low.png", -190.0], ["res://art/sandbags_short.png", 226.0]]
## How far from the elevator the box with food and the one with ammunition stand. On floor 26 from the window.
const RATIONS_AT := 164.0
const AMMO_AT := 58.0
const CAMP_TABLE_AT := 9.0
const CAMP_RATIONS_AT := -58.0
const CAMP_AMMO_AT := 33.0
## Old sodium light, between yellow and orange.
const WARM := Color(1.0, 0.6, 0.22)
const RUNS := Color("d49a45")
const DONE := Color("6fae72")
const BAD := Color("b5493c")
## What stands in the way is pushed aside meanwhile.
const IN_THE_WAY := ["Pushchair", "LookPushchair", "WetFloor", "Barrier1"]
const IN_THE_WAY_OF_CAMP := ["PoolBench2"]

var number := 25
var _has_post := false
var _has_table := false
var _post := Node2D.new()
var _table := Node2D.new()
var _box := Node2D.new()
var _lamp: PixelLight
var _glow: PixelLight
var _looks := CheckTable.new()


# --- for whoever wants to go there ---------------------------------------------------------------------------------

## [place, x] of the one on that floor, or [].
static func of(which: int) -> Array:
	if which == 26:
		return [Building.place(Squad.WINDOW[0]), Squad.WINDOW[1]]
	return [Building.place(Building.SHAFT_AT[which][0]), Building.SHAFT_AT[which][1]] if Building.SHAFT_AT.has(which) else []


## The floor whose checkpoint is in that hall, or 0.
static func floor_at(place: String) -> int:
	for which: int in Building.SHAFT_AT:
		if Building.place(Building.SHAFT_AT[which][0]) == place:
			return which
	return 0


## The middle of the table.
static func table_x(which: int) -> float:
	return of(which)[1] + (CAMP_TABLE_AT if which == 26 else TABLE_AT) + TABLE.get_width() / 2.0


## They live there, or left the box there, so the table stands.
static func is_there(game: Game, which: int) -> bool:
	return which == 25 and game.building.checkpoint or game.squad.test_kit.is_on_table(which) or game.squad.is_out() and _is_theirs(game, which) and game.squad.rests_on() == which


static func _is_theirs(game: Game, which: int) -> bool:
	return game.building.camp if which == 26 else game.building.posts.has(which)


## Everything of it in that hall. The two boxes are things of the hall itself, so that they are kept with it.
static func add_to(level: Level, which: int) -> void:
	var at: float = of(which)[1]
	SupplyBox.build(level, "SupplyAmmo", "ammunition box", preload("res://art/ammo_box.png"), Vector2(at + (CAMP_AMMO_AT if which == 26 else AMMO_AT), FLOOR + 4.0))
	var post := Checkpoint.new()
	post.name = "Checkpoint"
	post.number = which
	post.position = Vector2(at, 0)
	WaitingThings.add_to(level, of(which)[0])
	level.add_child(post)
	SupplyBox.build(level, "SupplyMedical", "medical supplies", preload("res://art/medical_box.png"), Vector2(at + (CAMP_TABLE_AT if which == 26 else TABLE_AT) + MEDICAL_AT.x, FLOOR + 5.0 - TABLE.get_height() + MEDICAL_AT.y), true)
	SupplyBox.build(level, "SupplyRations", "field rations", preload("res://art/mre_box.png"), Vector2(at + (CAMP_RATIONS_AT if which == 26 else RATIONS_AT), FLOOR + 5.0))


# --- what it looks like ----------------------------------------------------------------------------------------------

func _ready() -> void:
	for node: Node2D in [self, _post, _table, _box]:
		node.visibility_layer = PixelRenderer.ART
	add_child(_post)
	add_child(_table)
	if number != 26:
		for bags: Array in BAGS:
			var picture: Texture2D = load(bags[0])
			_stand(_post, picture, Vector2(roundf(bags[1] - picture.get_width() / 2.0), FLOOR - picture.get_height()))
		_stand(_post, LAMP, Vector2(LAMP_AT - 22.0, 206))
		_lamp = _light(PixelLight.Kind.SIDES, Vector2(LAMP_AT, 214), 450.0, 1.33)
	var table_at := CAMP_TABLE_AT if number == 26 else TABLE_AT
	_box.position = Vector2(table_at, FLOOR + 5.0 - TABLE.get_height())
	_stand(_table, TABLE, _box.position)
	_box.draw.connect(_draw_box)
	_table.add_child(_box)
	_glow = _light(PixelLight.Kind.GLOW, Vector2(table_at + 40.0, 236), 80.0, 0.35)
	_looks.number = number
	_looks.position = Vector2(table_at + TABLE.get_width() / 2.0, FLOOR - 50.0)
	add_child(_looks)
	_show(false, false)


func _stand(under: Node2D, picture: Texture2D, at: Vector2) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = picture
	sprite.centered = false
	sprite.position = at
	sprite.visibility_layer = PixelRenderer.ART
	under.add_child(sprite)


func _light(kind: PixelLight.Kind, at: Vector2, reach: float, energy: float) -> PixelLight:
	var light := PixelLight.new()
	light.kind = kind
	light.position = at
	light.reach = reach
	light.energy = energy
	light.spread = 0.5
	light.color = WARM
	light.needs_power = false
	light.can_falter = false
	light.switched_on = false
	add_child(light)
	return light


func _process(_delta: float) -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	if game == null:
		return
	var has_post := _is_theirs(game, number) or number == 25 and game.building.checkpoint
	var has_table := is_there(game, number)
	if has_post != _has_post or has_table != _has_table:
		_show(has_post, has_table)
	if _has_table:
		_box.queue_redraw()


func _show(has_post: bool, has_table: bool) -> void:
	_has_post = has_post
	_has_table = has_table
	_post.visible = has_post
	_table.visible = has_table
	_looks.is_there = has_table
	_glow.switched_on = has_table
	if _lamp:
		_lamp.switched_on = has_post
	for one: String in IN_THE_WAY_OF_CAMP if number == 26 else IN_THE_WAY:
		var gone := has_table if number == 26 else has_post or has_table
		var node := get_parent().get_node_or_null(one) as CanvasItem
		if node:
			node.visible = not gone
		var look := node as Interactable
		if look:
			look.reach = 0.0 if gone else 34.0


## Amber while it works, going up and down softly.
func _draw_box() -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	if game == null or not game.squad.test_kit.is_on_table(number):
		return
	_box.draw_texture(BOX, BOX_AT)
	var kit := game.squad.test_kit
	var screening := game.squad.screening
	if screening.is_ready() and not kit.is_running():
		_box.draw_rect(WINDOW, BAD if screening._is_positive() else DONE)
	elif kit.is_busy():
		var part := clampf(1.0 - kit.hours_left() / Screening.TAKES, 0.0, 1.0)
		_box.draw_rect(Rect2(WINDOW.position, Vector2(ceilf(WINDOW.size.x * part), WINDOW.size.y)), Color(RUNS, 0.7 + 0.2 * sin(Time.get_ticks_msec() / 900.0)))
	else:
		_box.draw_rect(Rect2(WINDOW.position, Vector2(2, WINDOW.size.y)), Color(RUNS, 0.5))
