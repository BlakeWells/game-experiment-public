class_name MapWalls
extends VBoxContainer
## The rooms of a place: their walls and floors, how wide they are, and the walls between them.

var editor: MapEditor
var canvas: MapCanvas
var _floors := false


func _init(whose: MapEditor, on: MapCanvas) -> void:
	editor = whose
	canvas = on


func fill() -> void:
	MapLook.empty(self)
	var data := editor.here()
	if not data.has("wall"):
		add_child(MapLook.label("The walls of this place cannot be changed.", MapLook.DIM, true))
		return
	var i := canvas.room
	if i < 0 or i >= data.wall.rooms.size():
		add_child(MapLook.head("Rooms"))
		add_child(MapLook.label("Click a room to change its walls and floor. Pull the handle between two rooms to move the wall.", MapLook.DIM, true))
		return
	var room: Dictionary = data.wall.rooms[i]
	var kind: String = data.wall.kind
	add_child(MapLook.head("Room %d, %d wide" % [i + 1, room.to - room.from]))
	if kind in ["flat", "hall", "closet"]:
		add_child(MapLook.flow([
			MapLook.button("Wider", editor.widen_room.bind(i, 40), "What is to the right of it moves along."),
			MapLook.button("Narrower", editor.widen_room.bind(i, -40)),
		]))
		var ways := [MapLook.button("New wall", editor.split_room.bind(i, true), "A wall with a door in the middle of this room."), MapLook.button("Divide", editor.split_room.bind(i, false), "Two parts with their own walls and floors, and nothing between them.")]
		if i < data.wall.rooms.size() - 1:
			ways.append(MapLook.button("Remove the wall on its right", editor.merge_rooms.bind(i)))
		add_child(MapLook.flow(ways))
	add_child(MapLook.gap())
	var floors := WallPainter.floors(kind)
	if floors:
		add_child(MapLook.row([
			MapLook.switch("Walls", not _floors, func(_on: bool) -> void: _show(false)),
			MapLook.switch("Floor", _floors, func(_on: bool) -> void: _show(true)),
		]))
	else:
		_floors = false
	add_child(MapLook.label("Now: " + WallPainter.label_of(room, _floors), MapLook.DIM, true))
	var all := VBoxContainer.new()
	var grid := HFlowContainer.new()
	all.add_child(MapLook.flow([
		MapLook.button("As it was", editor.paint_room.bind(i, "", _floors)),
		MapLook.button("Own color", _own_color.bind(i)),
	] + ([MapLook.button("Own picture", _own_picture.bind(i))] if editor.map.pictures else [])))
	var part := ""
	for look: Dictionary in floors if _floors else WallPainter.looks(kind):
		if look.group != part:
			part = look.group
			all.add_child(MapLook.label(part, MapLook.DIM))
			grid = HFlowContainer.new()
			all.add_child(grid)
		var one := Button.new()
		one.icon = WallPainter.swatch(look.id, _floors)
		one.tooltip_text = look.label
		one.focus_mode = Control.FOCUS_NONE
		one.pressed.connect(editor.paint_room.bind(i, look.id, _floors))
		grid.add_child(one)
	add_child(MapLook.scroll(all))


func _show(floors: bool) -> void:
	_floors = floors
	fill()


func _own_color(i: int) -> void:
	var room: Dictionary = editor.here().wall.rooms[i]
	var now: Variant = room.floor if _floors else room.look
	var id: String = now.id if now is Dictionary else (now if now is String and now and not now.begins_with("own:") else ("wood" if _floors else ("tint_cold" if editor.here().wall.kind in ["stairs", "roof"] else "plaster_cream")))
	editor.pick_color("Color", Color(now.color) if now is Dictionary else Color("b0a593"), func(color: Color) -> void: editor.paint_room(i, {id = id, color = color.to_html(false)}, _floors))


func _own_picture(i: int) -> void:
	editor.asks.pick("Which picture?", editor.map.pictures.keys().map(func(called: String) -> Dictionary: return {label = called, value = called, picture = GameMap.own_picture(called)}), func(called: String) -> void: editor.paint_room(i, "own:" + called, _floors))
