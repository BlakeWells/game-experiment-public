class_name Closet
extends Interactable
## The doors of a closet that is a small room of its own, see `leads_to`. What is loud in there is dull out here.
## A bare one is a niche in the wall: nothing to close, but in the dark nobody standing in it stands out.
## This node sits at the middle of the closet's foot.

const LEAF := 47.0
## The doors stay a crack open, to look out.
const CRACK := 0.25
## How dark it is behind the shut doors, and in the strip of light. 1 is black.
const DARK := 0.95
const DARK_IN_STRIP := 0.4
const SPEED := 5.5
## Half the width of a niche, and how dark it gets around somebody pressed into it.
const NICHE := 24.0
const NICHE_DARK := 0.5

## A little light that only counts while somebody hides here: eyes get used to the dark.
@export var peek: NodePath
@export var bare := false
## The room behind the doors.
@export_file("*.tscn") var leads_to := ""

var amount := 0.0
var _wanted := 0.0
var _covering := false
var _darkness := Node2D.new()
var _left := Sprite2D.new()
var _right := Sprite2D.new()


func _init() -> void:
	grab = Vector2(44, 80)


func _ready() -> void:
	_darkness.z_index = 1 # in front of the survivor, behind the doors
	_darkness.visibility_layer = PixelRenderer.ART | PixelRenderer.ACTOR
	_darkness.draw.connect(_draw_darkness)
	add_child(_darkness)
	for leaf: Sprite2D in [_left, _right]:
		leaf.texture = load("res://art/closet_door.png")
		leaf.centered = false
		leaf.visibility_layer = PixelRenderer.ART
		leaf.visible = not bare
		add_child(leaf)
	_right.flip_h = true
	_show()


func prompt() -> String:
	return "Press into the niche" if bare else "Step into the closet"


func use(game: Game) -> void:
	if bare:
		game.hide_in(self)
	elif game.survivor.is_free() and not game.is_between_places():
		_step_in(game)


## Doors open, turn round, one step back into the dark, doors shut.
func _step_in(game: Game) -> void:
	open()
	game.sounds.play("door", game, global_position.x, 0.35)
	game.be_heard(game.survivor.position, 0.15)
	var off := absf(game.survivor.world_x - global_position.x)
	var acts := [{clip = "walk", time = off / 120.0, x = global_position.x, rounds = off / 63.0}] if off > 6.0 else []
	if off > 6.0:
		game.survivor.facing = signf(global_position.x - game.survivor.world_x)
	game.survivor.act(acts + [{clip = "to_back", time = 0.3, back = 6.0}, {clip = "away", time = 0.5, back = 22.0, hold = true}])
	await game.climb_stairs(leads_to, "Inside", (off / 120.0 if off > 6.0 else 0.0) + 0.45)
	shut()


func open() -> void:
	_wanted = 1.0


## `crack` leaves a gap to look through.
func shut(crack := false) -> void:
	_wanted = CRACK if crack else 0.0


## Puts the doors in front of the survivor, or back behind.
func cover(on: bool) -> void:
	if peek:
		(get_node(peek) as PixelLight).switched_on = on
	if _covering != on:
		_covering = on
		_darkness.queue_redraw()
	for leaf: Sprite2D in [_left, _right]:
		leaf.z_index = 1 if on else 0
		leaf.visibility_layer = PixelRenderer.ART | (PixelRenderer.ACTOR if on else 0)


func _process(delta: float) -> void:
	if amount != _wanted:
		amount = move_toward(amount, _wanted, delta * SPEED)
		_show()


func _show() -> void:
	# A leaf seen from the front gets narrower as it swings out.
	var leaf_width := roundf(LEAF * maxf(cos(amount * PI * 0.45), 0.16))
	_left.scale.x = leaf_width / LEAF
	_right.scale.x = _left.scale.x
	_left.position = Vector2(-LEAF, -159)
	_right.position = Vector2(LEAF - leaf_width, -159)
	_darkness.queue_redraw()


## It gets dark as the doors close.
func _draw_darkness() -> void:
	if not _covering:
		return
	var closed := smoothstep(1.0, CRACK, amount)
	if bare:
		_darkness.draw_rect(Rect2(-NICHE, -157, NICHE * 2.0, 143), Color(0, 0, 0, NICHE_DARK * closed))
		return
	var half := LEAF - roundf(LEAF * _left.scale.x)
	for side: Rect2 in [Rect2(-LEAF, -159, LEAF - half, 152), Rect2(half, -159, LEAF - half, 152)]:
		_darkness.draw_rect(side, Color(0, 0, 0, DARK * closed))
	_darkness.draw_rect(Rect2(-half, -159, half * 2.0, 152), Color(0, 0, 0, DARK_IN_STRIP * closed))
