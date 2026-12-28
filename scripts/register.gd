class_name Register
extends RefCounted
## The police tablet with the list of residents, beside the talk box of the detective: a picture, the name, the apartment and what
## the building manager has written down of everybody. It opens at the name of whoever stands there once that is known, and else
## where it was. It never says by itself who that is: comparing is up to the player.

const SIZE := Vector2(128, 150)
const GLASS := Rect2(5, 6, 118, 134)
const ROWS := 5
const ROW := 11.0
const CASE := Color("22262e")
const EDGE := Color("414a59")
const BACK := Color("101a26")
const LIT := Color("22405c")
const INK := Color("a9c8e6")
const DIM := Color("5f7f9e")

## Seconds for coming up. The place in the list is kept from talk to talk.
static var chosen := 0
var is_open := false
var _up := 0.0


static func all() -> Array:
	return Residents.all().filter(func(one: Dictionary) -> bool: return one.room != Residents.GONE and one.career != Careers.chosen)


func toggle(whom: Person) -> void:
	is_open = not is_open
	_up = 0.0
	if is_open:
		turn_to(whom)


## To their name, if the detective knows it.
func turn_to(whom: Person) -> void:
	if whom and Names.knows(whom):
		var at := all().find_custom(func(one: Dictionary) -> bool: return one.name == whom.called)
		chosen = at if at >= 0 else chosen


func turn(by: int) -> void:
	chosen = clampi(chosen + by, 0, all().size() - 1)


func run(delta: float) -> void:
	_up = minf(1.0, _up + delta * 4.0)


## The first name in the list that is shown.
func _first() -> int:
	return clampi(chosen - ROWS / 2, 0, maxi(0, all().size() - ROWS))


## A click, from the corner of the tablet. False when it is beside the list.
func press(at: Vector2) -> bool:
	var row := floori((at.y - _list_top()) / ROW)
	if row < 0 or row >= ROWS or at.x < GLASS.position.x or at.x > GLASS.end.x:
		return false
	chosen = clampi(_first() + row, 0, all().size() - 1)
	return true


func _list_top() -> float:
	return GLASS.end.y - ROWS * ROW - 2.0


func draw(on: CanvasItem, corner: Vector2) -> void:
	var at := corner + Vector2(0, roundf((1.0 - _up) * 30.0))
	var here := func(box: Rect2, color: Color) -> void: on.draw_rect(Rect2(at + box.position, box.size), Color(color, color.a * _up))
	here.call(Rect2(Vector2(1, 1), SIZE), Color(0, 0, 0, 0.5))
	here.call(Rect2(Vector2.ZERO, SIZE), EDGE)
	here.call(Rect2(Vector2.ONE, SIZE - Vector2(2, 2)), CASE)
	here.call(GLASS, BACK)
	here.call(Rect2(SIZE.x / 2.0 - 5.0, SIZE.y - 6.0, 10, 2), EDGE)
	var everybody := all()
	if everybody.is_empty():
		return
	chosen = clampi(chosen, 0, everybody.size() - 1)
	var one: Dictionary = everybody[chosen]
	var ink := Color(INK, _up)
	var dim := Color(DIM, _up)
	var left := at + GLASS.position
	_write(on, left + Vector2(4, 10), "NYPD  Residents", dim)
	on.draw_rect(Rect2(left + Vector2(3, 14), Vector2(34, 42)), dim)
	on.draw_texture(Wardrobe.photo_of(Residents.looks_like(one)), left + Vector2(4, 15), Color(1, 1, 1, _up))
	var names := (one.name as String).split(" ")
	_write(on, left + Vector2(41, 23), " ".join(names.slice(0, -1)) if names.size() > 1 else one.name, ink)
	_write(on, left + Vector2(41, 34), names[-1] if names.size() > 1 else "", ink)
	_write(on, left + Vector2(41, 45), "Apt. " + str(one.room), ink)
	_write(on, left + Vector2(41, 55), "Age " + str(one.age) if one.age else "", dim)
	var work := Words.wrap(str(one.work), GLASS.size.x - 8.0)
	_write(on, left + Vector2(4, 68), work[0] + ("..." if work.size() > 1 else ""), dim)
	var first := _first()
	for i in mini(ROWS, everybody.size()):
		var each: Dictionary = everybody[first + i]
		var y := _list_top() + i * ROW
		if first + i == chosen:
			here.call(Rect2(GLASS.position.x + 1.0, y, GLASS.size.x - 2.0, ROW), LIT)
		var mine := ink if first + i == chosen else dim
		_write(on, at + Vector2(GLASS.position.x + 4.0, y + 9.0), str(each.room), mine)
		_write(on, at + Vector2(GLASS.position.x + 32.0, y + 9.0), _fit(each.name, GLASS.size.x - 38.0), mine)
	var tall := ROWS * ROW
	var bar := maxf(6.0, tall * ROWS / everybody.size())
	here.call(Rect2(GLASS.end.x - 3.0, _list_top() + (tall - bar) * first / maxf(1.0, everybody.size() - ROWS), 2, bar), DIM)


static func _fit(words: String, wide: float) -> String:
	return words if Words.width(words) <= wide else words.left(1) + ". " + words.get_slice(" ", words.get_slice_count(" ") - 1)


static func _write(on: CanvasItem, at: Vector2, words: String, color: Color) -> void:
	on.draw_string(BagScreen.FONT, at.round(), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
