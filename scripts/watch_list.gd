class_name WatchList
extends Control
## The column at the left while somebody is watched: everybody who lives and is in the building, and where. A click watches
## them. The stripe has the colour of their side, as in WatchPages. They stand below their groups, factions too, see GroupViews:
## a click on the name of a group folds it up or opens it, and one on its goal opens the page about it.

const HEAD := 15.0
const ROW := 13.0
const NAME := 6.0
## Room for the place, at most.
const PLACE := 56.0

var scroll := 0
var pointer := Vector2(-1, -1)
## The arrow in the corner calls it.
var puts_away := Callable()
var views: GroupViews
## What is folded up, by id of the group.
var folded := {}
## All lines from top to bottom, folded ones left out: {sort = "name", view}, {sort = "goal", view} or {sort = "who", who}.
var _rows := []
var _all := []
var _who: Object
var _seen_who: Object
var _game: Game


func _init(game: Game) -> void:
	_game = game
	views = GroupViews.new(game)
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Somebody else than before is always brought into view.
func show_people(box: Rect2, mouse: Vector2, who: Object) -> void:
	position = box.position
	size = box.size
	pointer = mouse - box.position
	_all = in_order()
	if who != _who:
		_who = who
		folded.erase(views.of(who).get("id", ""))
	_sort()
	if who != _seen_who:
		_seen_who = who
		for i in _rows.size():
			if _rows[i].get("who") == who:
				scroll = clampi(scroll, i - _fit() + 1, i)
	scroll = clampi(scroll, 0, maxi(0, _rows.size() - _fit()))
	queue_redraw()


## Everybody, group after group.
func in_order() -> Array:
	var people := []
	for view: Dictionary in views.all():
		people.append_array(view.people)
	return people


func _sort() -> void:
	_rows.clear()
	for view: Dictionary in views.all():
		_rows.append({sort = "name", view = view})
		if folded.has(view.id):
			continue
		if view.id != GroupViews.ALONE:
			_rows.append({sort = "goal", view = view})
		for one: Object in view.people:
			_rows.append({sort = "who", who = one, view = view})


func fold(id: String) -> void:
	if folded.has(id):
		folded.erase(id)
	else:
		folded[id] = true


## So many fit below each other.
func _fit() -> int:
	return maxi(1, floori((size.y - HEAD - 2.0) / ROW))


func roll(by: float) -> void:
	scroll = clampi(scroll + int(by) * 3, 0, maxi(0, _rows.size() - _fit()))


func row(i: int) -> Rect2:
	return Rect2(3.0, HEAD + (i - scroll) * ROW, size.x - 7.0, ROW - 1.0)


func corner() -> Rect2:
	return Rect2(1.0, 1.0, WatchDock.AWAY - 1.0, WatchDock.TAB)


func press(at: Vector2) -> void:
	if corner().has_point(at):
		puts_away.call()
		return
	for i in range(scroll, mini(_rows.size(), scroll + _fit())):
		if not row(i).has_point(at):
			continue
		match _rows[i].sort:
			"name": fold(_rows[i].view.id)
			"goal": _game.spectator.show_group(_rows[i].view)
			"who":
				if is_instance_valid(_rows[i].who):
					_game.spectator.follow(_rows[i].who)
		return


## The floor first, "F22", then the place as short as it goes: a hall by its side, a flat by its number, anything else by its
## first word.
func _where(path: String) -> String:
	return "F%d %s" % [_game.building.called_floor(path), _place_in(path)]


func _place_in(path: String) -> String:
	var parts: PackedStringArray = _game.menu._place(path).split(" ")
	return "Hall %s" % parts[2].left(1) if parts.size() == 3 and parts[0] == "Hall" else parts[0]


## Without the rank, and with only the first letter of the first name when it is too long.
func _name_of(one: Object, room: float) -> String:
	if one is Parasite: # else its number would be cut off
		return "Para. %d" % one.number
	var all := Behavior.name_of(one)
	var first := all.get_slice(" ", 0)
	if one is Soldier and first.length() > 1 and first == first.to_upper():
		all = all.trim_prefix(first + " ")
	if Words.width(all) > room and one is Person and " " in all:
		all = all.left(1) + ". " + all.get_slice(" ", all.get_slice_count(" ") - 1)
	return WatchDock.short(all, room)


func _write(at: Vector2, words: String, color: Color) -> void:
	draw_string(BagScreen.FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)


## Its name, how many there are and a small arrow, and below that its goal with a bar for how far they are.
func _draw_group(one: Dictionary, box: Rect2) -> void:
	var view: Dictionary = one.view
	var over := box.has_point(pointer)
	var color: Color = WatchPages.GROUPS.get(view.side, BagScreen.DIM)
	if one.sort == "goal":
		_write(box.position + Vector2(NAME, 9), WatchDock.short(view.brief, box.size.x - NAME - 3.0), BagScreen.INK if over else BagScreen.DIM)
		if view.progress >= 0.0:
			draw_rect(Rect2(box.position + Vector2(NAME, 11), Vector2(box.size.x - NAME - 4.0, 1)), Color(BagScreen.LINE, 0.5))
			draw_rect(Rect2(box.position + Vector2(NAME, 11), Vector2((box.size.x - NAME - 4.0) * clampf(view.progress, 0.0, 1.0), 1)), color)
		return
	draw_rect(box, Color(color, 0.42 if over else 0.26))
	var at := box.position + Vector2(5, 6)
	var is_open := not folded.has(view.id)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-3, -2), at + Vector2(3, -2), at + Vector2(0, 2)] if is_open else [at + Vector2(-2, -3), at + Vector2(2, 0), at + Vector2(-2, 3)]), BagScreen.INK)
	var many := str(view.people.size())
	_write(Vector2(box.end.x - 3.0 - Words.width(many), box.position.y + 9.0), many, BagScreen.INK)
	_write(box.position + Vector2(11, 9), WatchDock.short(view.name, box.size.x - 18.0 - Words.width(many)), BagScreen.INK)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.06, 0.075, 0.95))
	draw_rect(corner(), Color(BagScreen.LINE, 0.5 if corner().has_point(pointer) else 0.22))
	_write(Vector2(5, 11), "<", BagScreen.INK)
	_write(Vector2(18, 11), "%d alive" % _all.size(), BagScreen.DIM)
	for i in range(scroll, mini(_rows.size(), scroll + _fit())):
		var box := row(i)
		if _rows[i].sort != "who":
			_draw_group(_rows[i], box)
			continue
		if not is_instance_valid(_rows[i].who):
			continue
		var one: Object = _rows[i].who
		draw_rect(box, Color(BagScreen.LINE, 0.75 if one == _who else (0.5 if box.has_point(pointer) else 0.18)))
		draw_rect(Rect2(box.position, Vector2(2, box.size.y)), WatchPages.GROUPS.get("mimics" if one is Mimic or one is Convert else one.faction, BagScreen.DIM))
		var where := WatchDock.short(_where(one.place), PLACE)
		_write(Vector2(box.end.x - 3.0 - Words.width(where), box.position.y + 9.0), where, BagScreen.DIM)
		_write(box.position + Vector2(NAME, 9), _name_of(one, box.size.x - NAME - 6.0 - Words.width(where)), BagScreen.INK)
	if _rows.size() > _fit():
		var high := _fit() * ROW
		draw_rect(Rect2(size.x - 3.0, HEAD + high * scroll / _rows.size(), 2, high * _fit() / _rows.size()), BagScreen.DIM)
	draw_rect(Rect2(Vector2.ZERO, size), BagScreen.LINE, false, 1.0)
