class_name CuffWork
extends Handwork
## Out of a pair of handcuffs: hold on and turn the wrist to and fro. With a pick in the lock it takes a few turns.

const STEEL := Color("9aa3ab")
const LIGHT := Color("c6ced4")
const SHADE := Color("5a626a")
const SKIN := Color("b98d72")
const MIDDLE := Vector2(84, 52)
## Turns that it takes, with a pick and without, and seconds with the key held.
const TURNS := Vector2(2.5, 9.0)
const SECONDS := Vector2(5.0, 18.0)

var cuffs: Cuffs
var _angle := 0.0
var _clicks := 0.0


func _has_pick() -> bool:
	return game.inventory.has("lockpick")


func _begin() -> void:
	hint = "Hold it, turn the pick" if _has_pick() else "Hold it, twist it round"


func _work(delta: float) -> void:
	if grips:
		var turn := went_round(MIDDLE, delta)
		_angle += turn * TAU
		_give(absf(turn) / (TURNS.x if _has_pick() else TURNS.y))


func _slowly(delta: float) -> void:
	_angle += delta * 2.0
	_give(delta / (SECONDS.x if _has_pick() else SECONDS.y))


func _give(much: float) -> void:
	cuffs.shut = maxf(0.0, cuffs.shut - much)
	_clicks += much
	if _clicks > 0.12:
		_clicks = 0.0
		sound("pin_slips", 0.25, 0.05)
	if cuffs.shut <= 0.0:
		finish()


func _paint() -> void:
	block(Rect2(2, 40, 62, 26), SKIN) # the forearm, and the hand behind the ring
	block(Rect2(2, 62, 62, 4), SKIN.darkened(0.2))
	block(Rect2(98, 38, 34, 28), SKIN)
	block(Rect2(98, 60, 34, 6), SKIN.darkened(0.2))
	block(Rect2(64, 42, 36, 22), SKIN.darkened(0.06))
	var open := roundf((1.0 - cuffs.shut) * 12.0)
	for ring: Array in [[STEEL, 0.0], [LIGHT, -2.0]]:
		for i in 40:
			var turn := i / 40.0 * TAU
			var at := MIDDLE + Vector2(cos(turn) * (13.0 + ring[1]), sin(turn) * (22.0 + ring[1]))
			if turn > PI * 1.5: # the half that swings
				at += Vector2(open, -open * 0.6)
			block(Rect2(at - Vector2(2, 2), Vector2(3, 3)), ring[0])
	block(Rect2(MIDDLE + Vector2(-9, 19), Vector2(18, 11)), STEEL)
	block(Rect2(MIDDLE + Vector2(-9, 19), Vector2(18, 2)), LIGHT)
	block(Rect2(MIDDLE + Vector2(-2, 23), Vector2(3, 5)), Color("22272c"))
	for i in 3: # the chain to the other one
		block(Rect2(MIDDLE + Vector2(-14 - i * 7, 26 + i), Vector2(5, 3)), SHADE)
	if _has_pick():
		var way := Vector2(cos(_angle), sin(_angle) * 0.5) * 7.0
		stroke(MIDDLE + Vector2(0, 26), MIDDLE + Vector2(10, 42) + way, LIGHT)
