class_name GeneratorPanel
extends CloseUp
## The board in the main electrical room up close: a line for each floor, from its generator through its cabinet to its lamps. It
## shows which generators run and for how long, which cabinet is broken, and which floors get power. See MainBoard and MainPower.

const ROW := 17.0
const TOP := 34.0
const NUMBER_AT := 10.0
const ENGINE_AT := 32.0
const METER_AT := 44.0
const CABINET_AT := 122.0
const CABINET_WIDE := 44.0
const LAMP_AT := 194.0
const PLATE := Color("2a2d30")
const GLASS := Color("121715")
const DEAD := Color("4a3330")
const WIRE := Color("3a4043")
const LIT := Color("9fd3a6")
const LIVE := Color("6d9a75")
const FAINT := Color("5d6a62")
const WARM := Color("e0c27a")
const BAD := Color("c0705c")


static func open(for_game: Game, at: MainBoard) -> GeneratorPanel:
	if not CloseUp.can_open(for_game):
		return null
	var it := GeneratorPanel.new()
	it.extent = Vector2(244, TOP + MainBoard.FLOORS.size() * ROW + 24.0)
	it.show_for(for_game, at.global_position)
	for_game.mains.remarks.shows_to_me()
	return it


## What the row of a floor says: whether its generator runs, for how many hours (-1 when the meter does not know), whether its
## cabinet carries it, and whether its lamps get anything.
static func row(for_game: Game, number: int) -> Dictionary:
	var since: float = for_game.mains.since.get(number, INF)
	return {runs = MainBoard.runs(for_game, number), hours = for_game.traces.now() - since if since != INF else -1.0, carries = for_game.mains.carries(number), lit = for_game.building.live.get(number, false)}


static func meter(hours: float) -> String:
	if hours < 0.0:
		return "Running"
	if hours < 1.0:
		return "Just started"
	return "Running %d h" % int(hours) if hours < 48.0 else "Running %d days" % int(hours / 24.0)


func _y(i: int) -> float:
	return TOP + i * ROW


func _draw() -> void:
	draw_rect(Rect2(Vector2(1, 1), extent), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(Vector2.ZERO, extent), BagScreen.LINE)
	draw_rect(Rect2(Vector2.ONE, extent - Vector2(2, 2)), PLATE)
	for at: Vector2 in [Vector2(3, 3), Vector2(extent.x - 5, 3), Vector2(3, extent.y - 5), Vector2(extent.x - 5, extent.y - 5)]:
		draw_rect(Rect2(at, Vector2(2, 2)), Color("565c61"))
	draw_rect(Rect2(5, 21, extent.x - 10, extent.y - 42), GLASS)
	_write(Vector2(ENGINE_AT - 3, 15), "Generators", BagScreen.INK)
	_write(Vector2(CABINET_AT, 15), "Cabinet", BagScreen.INK)
	_write(Vector2(LAMP_AT - 2, 15), "Power", BagScreen.INK)
	var floors := MainBoard.FLOORS
	var all := floors.map(func(number: int) -> Dictionary: return row(game, number))
	for i in floors.size():
		_row(i, floors[i], all[i])
	if MainPower.exists():
		for which in MainPower.CABINETS.size():
			_cabinet(which)
	var many := all.filter(func(one: Dictionary) -> bool: return one.runs).size()
	_write(Vector2(9, extent.y - 8), "%d of %d generators running" % [many, floors.size()], BagScreen.INK if many else BagScreen.DIM)


func _row(i: int, number: int, what: Dictionary) -> void:
	var y := _y(i)
	var middle := y + 5.0
	_write(Vector2(NUMBER_AT, y + 9), str(number), LIT if what.runs else FAINT)
	_wire(ENGINE_AT + 3, CABINET_AT, middle + 6.0, what.runs)
	_wire(CABINET_AT + CABINET_WIDE, LAMP_AT, middle, what.lit)
	draw_rect(Rect2(ENGINE_AT, middle - 2, 5, 5), LIT if what.runs else DEAD)
	if what.runs:
		draw_rect(Rect2(ENGINE_AT - 1, middle - 3, 7, 7), Color(LIT, 0.22))
	_write(Vector2(METER_AT, y + 8), meter(what.hours) if what.runs else "Off", LIT if what.runs else FAINT)
	draw_rect(Rect2(LAMP_AT, middle - 2, 5, 5), WARM if what.lit else DEAD)
	if what.lit:
		draw_rect(Rect2(LAMP_AT - 1, middle - 3, 7, 7), Color(WARM, 0.22))
	_write(Vector2(LAMP_AT + 11, y + 9), "On" if what.lit else "Dark", WARM if what.lit else FAINT)


func _wire(from: float, to: float, y: float, live: bool) -> void:
	draw_rect(Rect2(from, y, to - from, 1), LIVE if live else WIRE)


## One box beside all the floors that hang on it.
func _cabinet(which: int) -> void:
	var floors: Array = MainPower.CABINETS[which]
	var first := MainBoard.FLOORS.find(floors.max())
	var last := MainBoard.FLOORS.find(floors.min())
	var box := Rect2(CABINET_AT, _y(first) - 1.0, CABINET_WIDE, _y(last) - _y(first) + 14.0)
	var broken: bool = game.mains.is_broken(which)
	draw_rect(box, BAD if broken else Color("666c72"))
	draw_rect(box.grow(-1.0), Color("2b1d1a") if broken else Color("33383b"))
	var words := "Broken" if broken else "OK"
	_write(Vector2(box.position.x + roundf((box.size.x - Words.width(words)) / 2.0), roundf(box.get_center().y + 4.0)), words, BAD if broken else BagScreen.DIM)
