class_name DeskPatience
extends DeskApp
## A quiet card game. Whatever lies open in a column goes onto the pile when it is one higher or one lower than the card
## there, whatever its suit. Each card takes the mind off things a little, and an empty table does so a good deal more.

const COLUMNS := 7
const ROWS := 5
const CARD := Vector2(30, 34)
const STEP := Vector2(35, 13)
const RANKS := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
## Sanity for one card and for a won game, and how much all of it can give in a day.
const EACH := 0.002
const WON := 0.05
const A_DAY := 0.15

## Of each column from the bottom up, what can still be drawn, and what lies on the pile. A card is 0 to 51, four of a rank.
var columns: Array = []
var stock: Array = []
var pile: Array = []
var _given := 0.0
var _day := -1


func _init() -> void:
	title = "Patience"
	icon = 10
	extent = Vector2(COLUMNS * STEP.x + 16.0, 176)
	deal()


func deal() -> void:
	var all := range(52)
	all.shuffle()
	columns = []
	for i in COLUMNS:
		columns.append(all.slice(i * ROWS, (i + 1) * ROWS))
	stock = all.slice(COLUMNS * ROWS)
	pile = [stock.pop_back()]


static func fits(card: int, onto: int) -> bool:
	return absi(card / 4 - onto / 4) == 1


func is_won() -> bool:
	return columns.all(func(column: Array) -> bool: return column.is_empty())


func is_stuck() -> bool:
	return stock.is_empty() and not is_won() and not columns.any(func(column: Array) -> bool: return not column.is_empty() and fits(column[-1], pile[-1]))


func buttons() -> Dictionary:
	var from := area().position + Vector2(10, 8)
	var all := {}
	for i in COLUMNS:
		if columns[i]:
			all[i] = Rect2(from + Vector2(i * STEP.x, (columns[i].size() - 1) * STEP.y), CARD)
	var low := area().end.y - CARD.y - 8.0
	all["stock"] = Rect2(from.x, low, CARD.x, CARD.y)
	all["new"] = Rect2(area().end.x - 66.0, area().end.y - 24.0, 56, 14)
	return all


func press(id: Variant) -> void:
	if id is String and id == "new":
		deal()
	elif id is String:
		if stock:
			pile.append(stock.pop_back())
	elif columns[id] and fits(columns[id][-1], pile[-1]):
		pile.append(columns[id].pop_back())
		_calm(EACH + (WON if is_won() else 0.0))


func _calm(by: float) -> void:
	var game := screen.get_tree().get_first_node_in_group("game") as Game if screen and screen.is_inside_tree() else null
	if game == null:
		return
	if game.clock.day != _day:
		_day = game.clock.day
		_given = 0.0
	by = minf(by, A_DAY - _given)
	_given += by
	game.needs.relax(by)


func draw() -> void:
	var from := area().position + Vector2(10, 8)
	for i in COLUMNS:
		for k: int in columns[i].size():
			_card(columns[i][k], from + Vector2(i * STEP.x, k * STEP.y), k == columns[i].size() - 1 and desktop.is_over(self, buttons()[i]))
	var all := buttons()
	var left: Rect2 = all.stock
	if stock:
		screen.draw_rect(left, DesktopScreen.LINE)
		screen.draw_rect(left.grow(-3), DesktopScreen.TEAL)
		screen._middle(str(stock.size()), left.get_center().x, left.get_center().y - 4.0, DesktopScreen.PALE)
	else:
		screen.draw_rect(left, DesktopScreen.LINE, false, 1.0)
	_card(pile[-1], left.position + Vector2(STEP.x, 0), false)
	screen._button(all.new, "New game", DesktopScreen.LINE)
	var words := "Done. All of them." if is_won() else ("Nothing fits any more." if is_stuck() else "One up or one down")
	screen._text(words, Vector2(left.position.x + 2.0 * STEP.x + 2.0, left.position.y + 2.0), DesktopScreen.PALE if is_won() else DesktopScreen.DIM)


func _card(card: int, at: Vector2, lit: bool) -> void:
	var red := card % 4 in [1, 2]
	var ink := Color("a34a3e") if red else Color("2b2f36")
	screen.draw_rect(Rect2(at, CARD), Color("8b8d85"))
	screen.draw_rect(Rect2(at, CARD - Vector2.ONE), Color("e6e1d2") if lit else Color("cfcabb"))
	screen._text(RANKS[card / 4], at + Vector2(3, 3), ink)
	_suit(card % 4, at + Vector2(CARD.x - 10.0, 3), ink)


## Spade, heart, diamond and club in seven rows.
const SUITS := [
	["...#...", "..###..", ".#####.", "#######", "##.#.##", "...#...", "..###.."],
	[".##.##.", "#######", "#######", "#######", ".#####.", "..###..", "...#..."],
	["...#...", "..###..", ".#####.", "#######", ".#####.", "..###..", "...#..."],
	["..###..", "..###..", "##.#.##", "#######", "##.#.##", "...#...", "..###.."],
]


func _suit(which: int, at: Vector2, ink: Color) -> void:
	for y in 7:
		for x in 7:
			if SUITS[which][y][x] == "#":
				screen.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), ink)


func to_save() -> Variant:
	return {columns = columns, stock = stock, pile = pile, given = _given, day = _day}


func from_save(kept: Variant) -> void:
	columns = kept.columns.duplicate(true)
	stock = kept.stock.duplicate()
	pile = kept.pile.duplicate()
	_given = kept.given
	_day = kept.day
