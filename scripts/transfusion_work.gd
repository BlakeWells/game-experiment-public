class_name TransfusionWork
extends Handwork
## A blood bag, given to oneself: the needle has to find the vein, and then the bag has to be held up until it is empty.
## Held low nothing runs. Whoever stops halfway pulls the needle out again and starts over; the bag is only gone at the end.

const ARM := Vector2(8, 50)
const VEIN := Vector2(74, 66)
const BLOOD := Color("7d1f1c")
const DARK := Color("4a1114")
const STEEL := Color("aeb6bd")
const GLASS := Color("8fa0a8")
const LABEL := Color("d9d5c8")
## How near to the vein the needle has to go in, seconds that it takes, and until the bag is empty.
const FINDS := 6.0
const GOES_IN := 0.9
const RUNS := 9.0
## The hand has to be above this line.
const HIGH := 38.0
const HURTS := 0.006
## With more blood than this nobody needs any.
const ENOUGH := 0.95

## From 0 to 1: the needle, and what has run in.
var share := 0.0
var _in := 0.0
var _winces := 0.0


static func is_needed(with: Game) -> bool:
	return with.needs.levels.blood < ENOUGH


static func begin(with: Game, from: Control = null) -> TransfusionWork:
	if not with.inventory.has("blood_bag") or not is_needed(with):
		return null
	var work := TransfusionWork.new()
	work.screen = from
	work.on_done = func() -> void:
		if with.inventory.has("blood_bag"):
			with.inventory.use_up("blood_bag")
			with.needs.take({"blood": Needs.BAG})
	if not Handwork.start(with, work):
		work.free()
		return null
	return work


func _begin() -> void:
	hint = "Find the vein, hold"


func _work(delta: float) -> void:
	_winces = maxf(0.0, _winces - delta)
	if _in < 1.0:
		if just_gripped and hand.distance_to(VEIN) > FINDS and hand.distance_to(VEIN) < 40.0:
			_wince()
			hint = "Not there"
		if grips and hand.distance_to(VEIN) <= FINDS:
			_go_in(delta / GOES_IN)
		else:
			_in = 0.0
		return
	hint = "Hold the bag up"
	if hand.y < HIGH:
		_run(delta)


func _slowly(delta: float) -> void:
	_winces = maxf(0.0, _winces - delta)
	if _in < 1.0:
		_go_in(delta / GOES_IN * 0.7)
	else:
		_run(delta * 0.8)


func _go_in(by: float) -> void:
	_in = minf(1.0, _in + by)
	if _in >= 1.0:
		sound("breath_out", 0.35, 0.05)


func _run(delta: float) -> void:
	share = minf(1.0, share + delta / RUNS)
	if share >= 1.0:
		finish()


func _wince() -> void:
	_winces = 0.35
	game.needs.take({"health": -HURTS})
	sound("breath_out", 0.35, 0.05)


func _paint() -> void:
	picture("limb", ARM + Vector2(0, roundf(sin(_winces * 36.0) * 1.4) if _winces > 0.0 else 0.0))
	for i in 9: # the vein, just to be seen below the skin
		block(Rect2(VEIN + Vector2(-26 + i * 6, [1, 0, 0, -1, 0, 0, 1, 1, 2][i]), Vector2(6, 2)), Color("7d8794", 0.45))
	block(Rect2(34, 54, 7, 32), Color("7a5a36")) # the band round it
	block(Rect2(34, 54, 2, 32), Color("9a764a"))
	var held := Vector2(100, 26) if by_key or _in < 1.0 else hand.clamp(Vector2(16, 24), PANEL - Vector2(16, 24))
	var tip := VEIN
	if _in < 1.0:
		tip = VEIN + Vector2(20, -16) * (1.0 - _in) if by_key else (VEIN if grips and _in > 0.0 else hand)
	stroke(tip, tip + Vector2(9, -7), STEEL)
	block(Rect2(tip + Vector2(8, -10), Vector2(5, 4)), GLASS)
	var foot := held + Vector2(0, 19)
	var bend := Vector2((tip.x + 12.0 + foot.x) / 2.0, maxf(foot.y, tip.y - 6.0) + 6.0) # the hose hangs through
	var color := BLOOD if _in >= 1.0 and (by_key or hand.y < HIGH) else GLASS
	stroke(foot, bend, color)
	stroke(bend, tip + Vector2(12, -8), color)
	_paint_bag(held)


func _paint_bag(middle: Vector2) -> void:
	var bag := Rect2(middle - Vector2(11, 15), Vector2(22, 30))
	block(Rect2(middle - Vector2(4, 19), Vector2(8, 4)), GLASS.darkened(0.3))
	block(bag.grow(1.0), GLASS.darkened(0.45))
	block(bag, Color("2a2023"))
	var high := roundf(bag.size.y * (1.0 - share))
	block(Rect2(bag.position.x, bag.end.y - high, bag.size.x, high), BLOOD)
	block(Rect2(bag.end.x - 4.0, bag.end.y - high, 4, high), DARK)
	block(Rect2(middle - Vector2(6, 6), Vector2(12, 11)), LABEL)
	block(Rect2(middle - Vector2(4, 4), Vector2(5, 5)), BLOOD)
	block(Rect2(middle + Vector2(-4, 3), Vector2(8, 1)), GLASS)
	block(Rect2(bag.position + Vector2(1, 1), Vector2(1, bag.size.y - 2.0)), Color(1, 1, 1, 0.22))
	block(Rect2(middle + Vector2(-2, 15), Vector2(4, 4)), GLASS)
