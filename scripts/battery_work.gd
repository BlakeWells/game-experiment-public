class_name BatteryWork
extends Handwork
## New batteries for a flashlight: the lid off, the old ones out, the new ones in, each the right way round. The right
## mouse button turns one over.

const TORCH := Vector2(12, 42)
const LID := Vector2(36, 54)
const LID_AWAY := Vector2(30, 90)
const SLOTS := [Vector2(43, 58), Vector2(43, 67)]
const NEW := [Vector2(36, 12), Vector2(36, 26)]
const CELL := Vector2(67, 8)
const NEAR := 13.0

## Each cell is {at, old, flipped, slot}: slot is -1 while it lies outside.
var cells: Array[Dictionary] = []
var _lid := LID
var _lid_off := false
var _held: Dictionary = {}
var _holds_lid := false
var _by_key := 0.0


func _begin() -> void:
	for i in 2:
		cells.append({at = SLOTS[i], old = true, flipped = i == 1, slot = i})
	for i in 2:
		cells.append({at = NEW[i], old = false, flipped = randf() < 0.5, slot = -1})
	hint = "Slide the lid off"


func _cell_at(place: Vector2) -> Dictionary:
	for cell in cells:
		if Rect2(cell.at, CELL).grow(2.0).has_point(place):
			return cell
	return {}


## The plus end belongs right in the upper slot and left in the lower one.
func _is_right(cell: Dictionary) -> bool:
	return cell.flipped == (cell.slot == 1)


func _work(_delta: float) -> void:
	if just_gripped:
		if not _lid_off and Rect2(_lid, Vector2(82, 24)).has_point(hand):
			_holds_lid = true
		elif _lid_off:
			_held = _cell_at(hand)
			if _held:
				if _held.slot >= 0:
					sound("pin_slips", 0.25, 0.03)
				_held.slot = -1
	if grips:
		if _holds_lid:
			_lid.x = clampf(_lid.x + moved.x, LID.x, LID.x + 60.0)
			if _lid.x > LID.x + 26.0:
				_take_lid()
		elif _held:
			_held.at += moved
		return
	_holds_lid = false
	if not _lid_off:
		_lid = _lid.lerp(LID, 0.3)
	if _held:
		_let_go(_held)
		_held = {}


func _take_lid() -> void:
	_lid_off = true
	_holds_lid = false
	_lid = LID_AWAY
	sound("switch", 0.5, 0.05)
	hint = "Old ones out"


func _let_go(cell: Dictionary) -> void:
	if cell.old:
		if not Rect2(TORCH, Vector2(116, 48)).has_point(cell.at + CELL / 2.0):
			cells.erase(cell)
			sound("lands", 0.3, 0.08)
			hint = "Old ones out" if cells.any(func(one: Dictionary) -> bool: return one.old) else "New ones in"
		else:
			_lay(cell)
		return
	_lay(cell)
	_check()


## Into the nearest free slot, if one is close.
func _lay(cell: Dictionary) -> void:
	for i in 2:
		if (cell.at as Vector2).distance_to(SLOTS[i]) < NEAR and not cells.any(func(one: Dictionary) -> bool: return one.slot == i):
			cell.slot = i
			cell.at = SLOTS[i]
			sound("pin_sets", 0.5, 0.04)
			return
	cell.at = (cell.at as Vector2).clamp(Vector2(2, 2), PANEL - CELL - Vector2(2, 12))


func _check() -> void:
	var inside := cells.filter(func(cell: Dictionary) -> bool: return cell.slot >= 0 and not cell.old)
	if inside.size() < 2:
		return
	if inside.all(_is_right):
		sound("switch", 0.5, 0.05)
		finish()
	else:
		hint = "Wrong way round. Right click"


func _turn_over() -> void:
	var cell := _held if _held else _cell_at(hand)
	if _lid_off and cell:
		cell.flipped = not cell.flipped
		if not _held:
			_check()


func _slowly(delta: float) -> void:
	_by_key += delta / game.needs.slowness()
	if _by_key > 0.8 and not _lid_off:
		_take_lid()
	for i in 2:
		if _by_key > 1.4 + i * 0.6 and cells.size() > 2 + (1 - i) and cells[0].old:
			cells.remove_at(0)
			sound("lands", 0.25, 0.05)
	for i in 2:
		if _by_key > 2.8 + i * 0.8 and cells.size() == 2 and cells[i].slot < 0:
			cells[i].merge({at = SLOTS[i], slot = i, flipped = i == 1}, true)
			sound("pin_sets", 0.5, 0.04)
			_check()


func _paint() -> void:
	picture("torch", TORCH)
	if _finished >= 0.0: # it glows
		block(Rect2(TORCH + Vector2(0, 10), Vector2(3, 28)), Color("fff3cf"))
		block(Rect2(TORCH + Vector2(-8, 6), Vector2(8, 36)), Color(1.0, 0.93, 0.75, 0.25))
	if _lid_off:
		for i in 2: # which end goes where
			var left := TORCH + Vector2(20, 18 + i * 10)
			var right := TORCH + Vector2(105, 18 + i * 10)
			stroke(left, left + Vector2(3, 0), Color("9aa0a6"))
			stroke(right, right + Vector2(3, 0), Color("9aa0a6"))
			var plus := right if i == 0 else left
			stroke(plus + Vector2(2, -1), plus + Vector2(2, 1), Color("9aa0a6"))
	for cell in cells:
		if (_lid_off or cell.slot < 0) and cell != _held:
			_paint_cell(cell)
	if not _lid_off:
		picture("torch_lid", _lid)
	if _held:
		_paint_cell(_held)


func _paint_cell(cell: Dictionary) -> void:
	picture("cell_old" if cell.old else "cell", cell.at, cell.flipped)
