class_name MagazineWork
extends Handwork
## Loose rounds into a magazine, one after the other: onto the open front of it, down against the spring, and back below the
## lips. The fuller it is, the further one has to push. Let go too early and it jumps out again. Some of them lie the wrong way
## round; the right mouse button turns one over. Every round that is in stays in, so it can be stopped at any time.

const TOP := Vector2(84, 24)
## From the top of the magazine to what lies on the spring, and to the left: where a round is set down.
const LIPS := 3.0
const AHEAD := 13.0
const NEAR := 11.0
## How far down it has to go, and how far the hand moves for that: in an empty magazine and in a full one.
const DEEP := 7.0
const PUSHES := Vector2(8.0, 17.0)
const HEIGHT := 62.0
const PILE := Rect2(5, 14, 58, 82)
const SHOWN := 14
const BESIDE := 24.0
const WRONG_WAY := 0.18
## Seconds for one round with E.
const EACH := 1.25
const SPRING := Color("6d7480")
const INSIDE := Color("15171b")

## What it looks like: rows in it, pixels from one round to the next and between two that are seen, and how it bends.
const LOOKS_OF := {
	"p12": {shell = "magazine_p12", bullet = "round_45", step = 5.0, row = 5.0, bend = 0.0, wide = 36.0},
	"mp5": {shell = "magazine_mp5", bullet = "round_9mm", step = 2.0, row = 4.0, bend = 12.0, wide = 34.0},
}

enum Stage {LOOSE, DOWN, BACK}

## The magazine, or the gun whose own magazine it is.
var item: Item
var gun := ""
## Loose ones on the left: {at, flipped}.
var rounds: Array[Dictionary] = []
var _barrel := 0
var _look: Dictionary
var _held: Dictionary = {}
var _stage := Stage.LOOSE
## Pixels that the round in the hand is down, and that it is back.
var _down := 0.0
var _back := 0.0
var _by_key := 0.0


## Which gun this magazine belongs to, or "".
static func gun_of(what: Item) -> String:
	for id: String in Guns.ALL:
		if Guns.ALL[id].magazine and what.id in [id, Guns.ALL[id].magazine]:
			return id
	return ""


## Whether something could be pressed into it now.
static func can_load(what: Item, inventory: Inventory) -> bool:
	var id := gun_of(what) if what else ""
	return id != "" and not what.bare and Guns.in_magazine(what) < Guns.ALL[id].holds and inventory.has(Guns.ALL[id].bullets)


static func of(what: Item) -> MagazineWork:
	var work := MagazineWork.new()
	work.item = what
	work.gun = gun_of(what)
	work._look = LOOKS_OF[work.gun]
	return work


func _begin() -> void:
	_barrel = item.rounds - Guns.in_magazine(item)
	_lay_out()
	hint = "Press one in"


## Behind the back, so that the hands are seen at work too.
func _place() -> void:
	super()
	if screen == null:
		var middle := game.screen.to_screen(game.survivor.position).x
		var side := -game.survivor.facing
		position.x = roundf(clampf(middle + side * BESIDE * scale.x - (PANEL.x * scale.x if side < 0.0 else 0.0), 8.0 * scale.x, game.size.x - (PANEL.x + 8.0) * scale.x))


func _lay_out() -> void:
	var many := mini(_loose(), SHOWN)
	while rounds.size() > many:
		rounds.pop_back()
	while rounds.size() < many:
		rounds.append({at = _free_spot(), flipped = randf() < WRONG_WAY})


func _free_spot() -> Vector2:
	for i in SHOWN:
		var spot := PILE.position + Vector2(i % 2 * 30.0 + (i / 2) % 2 * 2.0, i / 2 * 11.0)
		if not rounds.any(func(one: Dictionary) -> bool: return one != _held and (one.at as Vector2).distance_to(spot) < 5.0):
			return spot
	return PILE.position


func _loose() -> int:
	return game.inventory.count(Guns.ALL[gun].bullets)


## How many are in the magazine. Into an empty barrel nothing goes before the slide is pulled at the end.
func _inside() -> int:
	return item.rounds - _barrel


func _full() -> bool:
	return _inside() >= Guns.ALL[gun].holds


## How far down the lowest one lies.
func _depth(many: int) -> float:
	return many * _look.step as float


func _seat() -> Vector2:
	return TOP + Vector2(_look.bend + 4.0 - AHEAD, LIPS - DEEP)


func _size() -> Vector2:
	return Vector2(26, 8) if gun == "p12" else Vector2(24, 6)


func _round_at(place: Vector2) -> Dictionary:
	for i in range(rounds.size() - 1, -1, -1):
		if Rect2(rounds[i].at, _size()).grow(2.0).has_point(place):
			return rounds[i]
	return {}


func _work(_delta: float) -> void:
	if just_gripped:
		_held = _round_at(hand)
		_stage = Stage.LOOSE
	if not grips:
		_let_go()
		return
	if _held.is_empty():
		return
	match _stage:
		Stage.LOOSE:
			_held.at += moved
			if (_held.at as Vector2).distance_to(_seat()) < NEAR:
				if _held.flipped:
					hint = "Wrong way. Right click"
					return
				_stage = Stage.DOWN
				_down = 0.0
				_back = 0.0
				hint = "Push down"
		Stage.DOWN:
			var share: float = float(_inside()) / Guns.ALL[gun].holds
			_down = clampf(_down + moved.y * DEEP / lerpf(PUSHES.x, PUSHES.y, share), 0.0, DEEP)
			if _down <= 0.0 and moved.y < -2.0 or moved.x < -9.0: # taken off again
				_stage = Stage.LOOSE
				_held.at = hand - _size() / 2.0
			elif _down >= DEEP:
				_stage = Stage.BACK
				hint = "And back"
		Stage.BACK:
			_back = clampf(_back + moved.x, 0.0, AHEAD)
			if moved.y < -6.0 and _back < AHEAD * 0.5:
				_jumps_out()
			elif _back >= AHEAD:
				_is_in()


func _let_go() -> void:
	if _held.is_empty():
		return
	if _stage != Stage.LOOSE:
		_jumps_out()
		return
	_held.at = (_held.at as Vector2).clamp(Vector2(2, 2), Vector2(TOP.x - 34.0, PANEL.y - 24.0))
	_held = {}


## The spring is quicker than the thumb.
func _jumps_out() -> void:
	sound("pin_slips", 0.35, 0.06)
	hint = "Hold it down"
	_held.at = _free_spot()
	_held.flipped = randf() < 0.5
	_held = {}
	_stage = Stage.LOOSE
	_down = 0.0
	_back = 0.0
	grips = false


func _is_in() -> void:
	rounds.erase(_held)
	_held = {}
	_stage = Stage.LOOSE
	_down = 0.0
	_back = 0.0
	grips = false
	item.rounds += 1
	game.inventory.use_up(Guns.ALL[gun].bullets)
	sound("pin_sets", 0.5, 0.05)
	hint = ""
	_lay_out()
	if _full() or _loose() <= 0:
		finish()


func _turn_over() -> void:
	var one := _held if _held else _round_at(hand)
	if one and _stage == Stage.LOOSE:
		one.flipped = not one.flipped
		hint = ""


func _slowly(delta: float) -> void:
	if rounds.is_empty():
		return
	if _held.is_empty() or _held != rounds[0]:
		_held = rounds[0]
		_by_key = 0.0
	_by_key += delta / game.needs.slowness() / EACH
	_held.flipped = _held.flipped and _by_key < 0.25
	if _by_key < 0.5:
		_stage = Stage.LOOSE
		_held.at = (_held.at as Vector2).lerp(_seat(), smoothstep(0.1, 0.5, _by_key))
	else:
		_stage = Stage.DOWN if _by_key < 0.75 else Stage.BACK
		_down = DEEP * smoothstep(0.5, 0.75, _by_key)
		_back = AHEAD * smoothstep(0.75, 1.0, _by_key)
	if _by_key >= 1.0:
		_by_key = 0.0
		_is_in()


## How far the thumb is down, from 0 to 1.
func pressed() -> float:
	return _down / DEEP if _stage != Stage.LOOSE else 0.0


## How far it leans forward so far down.
func _bends(down: float) -> float:
	return roundf(_look.bend * pow(clampf(down / 72.0, 0.0, 1.0), 2.0))


func _paint() -> void:
	var inside := TOP + Vector2(_look.bend + 4.0, LIPS)
	for y in int(HEIGHT) + 2:
		block(Rect2(inside + Vector2(-_bends(y + LIPS), y), Vector2(_look.wide - 8.0, 1)), INSIDE)
	var many := _inside()
	var top := _down if _stage != Stage.LOOSE else 0.0
	var low := minf(top + _depth(many), HEIGHT - 2.0)
	for i in 7: # the spring
		var y := lerpf(low + 3.0, HEIGHT, i / 7.0)
		var next := lerpf(low + 3.0, HEIGHT, (i + 1) / 7.0)
		var left := inside.x - _bends(y) + 5.0
		stroke(Vector2(left if i % 2 == 0 else left + 16.0, inside.y + y), Vector2(left + 16.0 if i % 2 == 0 else left, inside.y + next), SPRING)
	block(Rect2(inside + Vector2(-_bends(low), low), Vector2(_look.wide - 8.0, 3)), SPRING)
	var rows := ceili(many * _look.step / _look.row)
	for i in range(rows - 1, -1, -1):
		var y: float = minf(top + i * _look.row, low - 3.0)
		picture(_look.bullet, inside + Vector2(-_bends(y) + i % 2, y))
	if _held and _stage != Stage.LOOSE:
		picture(_look.bullet, _seat() + Vector2(_back, _down))
	picture(_look.shell, TOP)
	for one in rounds:
		if one != _held:
			picture(_look.bullet, one.at, one.flipped)
	if _held and _stage == Stage.LOOSE:
		picture(_look.bullet, _held.at, _held.flipped)
	var words := "%d / %d" % [many, Guns.ALL[gun].holds]
	draw_string(BagScreen.FONT, Vector2(PANEL.x - BagScreen.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x - 5.0, 12.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, BagScreen.INK)
	var over := _loose()
	if over > 0:
		draw_string(BagScreen.FONT, Vector2(5, 12), "%d left" % over, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, BagScreen.DIM)
