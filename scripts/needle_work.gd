class_name NeedleWork
extends Handwork
## Somebody else has the needle. All there is to do is to hold the arm still: grip the edge of the table and keep the hand
## where it is until the tube is full. Pulling away means that he has to start again, and that hurts.

const ARM := Vector2(8, 34)
const VEIN := Vector2(74, 50)
const TUBE := Rect2(92, 74, 9, 26)
const BLOOD := Color("7d1f1c")
const DARK := Color("4a1114")
const STEEL := Color("aeb6bd")
const GLASS := Color("8fa0a8")
const GLOVE := Color("5b6f86")
## Seconds until the needle is in, and until the tube is full.
const GOES_IN := 1.4
const FILLS := 3.6
## How far the hand may move while it is held.
const SLIPS := 13.0
const HURTS := 0.012

## Put in by somebody who has only seen it done.
var careless := false
## What runs out is darker than it should be.
var dark := false
var share := 0.0
var _in := 0.0
var _held_at := Vector2.INF
var _winces := 0.0
var _missed := false


func _begin() -> void:
	hint = "Hold the table"


## The arm comes down again, however it ended.
func _exit_tree() -> void:
	if is_instance_valid(game) and game.survivor and game.survivor.is_acting() and not game.is_seized():
		game.survivor.let_go()


func _work(delta: float) -> void:
	_winces = maxf(0.0, _winces - delta)
	if just_gripped:
		_held_at = hand
	if not grips or _held_at == Vector2.INF:
		if _in > 0.3 and share < 1.0:
			_pull_away("Hold the table")
		return
	if hand.distance_to(_held_at) > SLIPS + unsteady() * 2.0:
		grips = false
		_pull_away("Hold still")
		return
	_go_on(delta)


func _slowly(delta: float) -> void:
	_winces = maxf(0.0, _winces - delta)
	_go_on(delta * 0.8)


func _go_on(delta: float) -> void:
	hint = "Hold still"
	if _winces > 0.0:
		return
	if _in < 1.0:
		_in = minf(1.0, _in + delta / GOES_IN)
		if _in >= 1.0:
			_wince()
			if careless and not _missed: # beside the vein
				_missed = true
				_in = 0.0
				hint = "\"Sorry. Again.\""
		return
	share += delta / FILLS
	if share >= 1.0:
		share = 1.0
		sound("pin_sets", 0.2, 0.0)
		finish()


func _pull_away(words: String) -> void:
	hint = words
	_held_at = Vector2.INF
	_in = 0.0
	_wince()


func _wince() -> void:
	_winces = 0.35
	game.needs.take({"health": -HURTS})
	sound("breath_out", 0.35, 0.05)


func _paint() -> void:
	block(Rect2(3, 84, PANEL.x - 6, 3), Color("3a4149")) # the edge of the table
	block(Rect2(3, 87, PANEL.x - 6, 12), Color("2b3036"))
	picture("limb", ARM + Vector2(0, roundf(sin(_winces * 36.0) * 1.4) if _winces > 0.0 else 0.0))
	block(Rect2(34, 38, 7, 32), Color("7a5a36")) # the band round it
	block(Rect2(34, 38, 2, 32), Color("9a764a"))
	block(Rect2(36, 66, 11, 4), Color("7a5a36"))
	var tip := VEIN + Vector2(34.0, -26.0) * (1.0 - _in)
	stroke(tip, tip + Vector2(13, -9), STEEL)
	block(Rect2(tip + Vector2(12, -14), Vector2(8, 7)), GLASS)
	block(Rect2(tip + Vector2(19, -23), Vector2(18, 13)), GLOVE) # two fingers and a sleeve
	block(Rect2(tip + Vector2(15, -16), Vector2(8, 5)), GLOVE.lightened(0.12))
	block(Rect2(tip + Vector2(17, -10), Vector2(8, 5)), GLOVE.darkened(0.12))
	block(Rect2(tip + Vector2(33, -26), Vector2(20, 19)), Color("4b5442"))
	var full := DARK if dark else BLOOD
	if _in >= 1.0: # through a thin hose into the tube
		stroke(VEIN + Vector2(12, -9), Vector2(TUBE.position.x + 4, TUBE.position.y - 2), full if share > 0.05 else GLASS)
	block(TUBE.grow(1.0), GLASS.darkened(0.35))
	block(TUBE, Color("1b1f24"))
	var high := roundf(TUBE.size.y * share)
	block(Rect2(TUBE.position.x, TUBE.end.y - high, TUBE.size.x, high), full)
	block(Rect2(TUBE.position.x + 1, TUBE.position.y, 1, TUBE.size.y), Color(1, 1, 1, 0.22))
	block(Rect2(TUBE.position.x - 1, TUBE.position.y - 4, TUBE.size.x + 2, 4), Color("8a3a34"))
	if not by_key and grips: # the own hand on the edge
		block(Rect2(_held_at.x - 9, 82, 17, 6), Color("b98d72"))
		for i in 4:
			block(Rect2(_held_at.x - 9 + i * 4.0 + i * 0.4, 87, 3, 5), Color("a87c63"))
