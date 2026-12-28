class_name PhoneLight
extends PixelLight
## The phone in the hand of whoever looks at it, and its faint light. Comes up softly and stays steady.
## Standing still, the survivor holds it up in front of the chest; the thumb moves now and then.

const BRIGHT := 0.35
## The hand in the first picture of holding one's breath, measured from the middle of the survivor's picture.
const HAND := Vector2(20, -25)
const CLIP := "breath"

var _raised := false
var _phone := Node2D.new()
var _seconds := 0.0


func _init() -> void:
	kind = Kind.GLOW
	color = Color(0.55, 0.74, 0.88)
	energy = 0.0
	reach = 24.0
	needs_power = false
	_phone.visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN | PixelRenderer.ACTOR
	_phone.visible = false
	_phone.draw.connect(_draw_phone)
	add_child(_phone)
	visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN | PixelRenderer.ACTOR


func _process(delta: float) -> void:
	super(delta)
	var game := get_tree().get_first_node_in_group("game") as Game
	if game == null:
		return
	var out := game.bag_screen.visible and game.bag_screen.page is PhonePage
	energy = move_toward(energy, BRIGHT if out else 0.0, delta * 2.0)
	position = game.survivor.chest() + Vector2(game.survivor.body_side() * 14.0, -14.0)
	_hold(game, out)
	_seconds += delta


func _hold(game: Game, out: bool) -> void:
	var survivor := game.survivor
	if out and not _raised and survivor.state == Survivor.State.IDLE and survivor.direction == 0.0:
		survivor.act([{clip = CLIP, time = 0.22, pictures = [0], hold = true}])
		_raised = true
	elif _raised and (not out or survivor.direction != 0.0 or not survivor.is_acting()):
		_raised = false
		if survivor.is_acting() and not game.is_seized():
			survivor.let_go()
	_phone.visible = _raised and out
	if _phone.visible:
		_phone.global_position = (survivor.position + Vector2(HAND.x * survivor.facing, HAND.y)).round()
		_phone.scale.x = survivor.facing
		_phone.queue_redraw()


func _draw_phone() -> void:
	var tap := 1.0 if fposmod(_seconds, 2.6) > 2.3 else 0.0
	_phone.draw_rect(Rect2(0, -9, 4, 10), Color("15171c"))
	_phone.draw_rect(Rect2(-1, -8, 1, 8), Color("9cc4d2"))
	_phone.draw_rect(Rect2(3, -9, 1, 10), Color("3a4049"))
	_phone.draw_rect(Rect2(-2 - tap, -3, 3, 2), Color("d4a888"))
