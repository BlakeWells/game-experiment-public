class_name CallPanel
extends CloseUp
## The intercom up close: the number of a room on its keys, or a click on the list of a floor. It calls, and the survivor
## hears whether somebody picks up. Walking off hangs up.

const KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "NAVY"]
const KEY := Vector2(24, 15)
const KEYS_AT := Vector2(8, 46)
const LIST_AT := Vector2(96, 22)
const ROW := 11.0
const ROWS := 10
const WIDE := 122.0
const GLASS := Color("10211c")
const LIT := Color("9fd3b4")
const DARK := Color("4f7a68")

var typed := ""
var told := "Which room?"
var floor_number := 25
var _at: Intercom
var _call: RoomCalls.Call
var _calls := ""


static func open(for_game: Game, at: Intercom) -> CallPanel:
	if not CloseUp.can_open(for_game):
		return null
	var it := CallPanel.new()
	it._at = at
	it.extent = Vector2(LIST_AT.x + WIDE + 6.0, 140)
	it.floor_number = for_game.building.floor_of(for_game.level.scene_file_path)
	it.show_for(for_game, at.global_position)
	return it


static func current(for_game: Game) -> CallPanel:
	for node in for_game.get_children():
		if node is CallPanel and not node._leaving:
			return node
	return null


## Somebody is on the line.
static func picked_up(for_game: Game, who: Object, room: String) -> void:
	var it := current(for_game)
	if it == null:
		return
	var at := it._at
	it._call = null
	it.close()
	CallTalk.new(for_game, who, room, false).open(at)


func close() -> void:
	if _call:
		game.room_calls.stop(_call)
		_call = null
	super()


func _process(delta: float) -> void:
	super(delta)
	if _leaving:
		return
	if not _at.can_speak(game):
		close()
		return
	if _call and _call.is_over:
		_call = null
		told = "Nobody picks up."
	elif _call and int(_call.left * 1.5) != int((_call.left + delta) * 1.5):
		told = "%s %s" % [_calls, ".".repeat(1 + int(_call.left * 1.5) % 3)]


func call_room(room: String) -> void:
	if _call:
		game.room_calls.stop(_call)
		_call = null
	typed = RoomCalls.number_of(room)
	if room == RoomCalls.room_of(game.level.scene_file_path):
		told = "That is this room."
		return
	_call = game.room_calls.start(game.survivor, game.level.scene_file_path, Building.place(room))
	_calls = "Calling " + typed
	told = _calls if _call else "No line to there."
	game.sounds.play("radio_click", game, _at.global_position.x, 0.4)


func press(what: String) -> void:
	game.sounds.play("switch", game, _at.global_position.x, 0.3)
	if what == "NAVY":
		if not _at.reaches_army(game):
			told = "Nobody on that line."
			return
		close()
		_at.call_army(game)
	elif what == "C":
		if _call:
			game.room_calls.stop(_call)
			_call = null
		typed = ""
		told = "Which room?"
	else:
		typed = what if typed.length() >= 4 or not typed.is_valid_int() else typed + what
		if typed.length() == 2 and typed.to_int() in floors():
			floor_number = typed.to_int()
		if typed.length() == 4:
			for room: String in RoomCalls.rooms():
				if RoomCalls.number_of(room) == typed:
					floor_number = game.building.floor_of(Building.place(room))
					call_room(room)
					return
			told = "No such room."


func floors() -> Array:
	var all := Building.HALLS.keys().filter(func(one: int) -> bool: return not RoomCalls.rooms(one).is_empty())
	all.sort()
	return all


func turn_floor(by: int) -> void:
	var all := floors()
	floor_number = all[posmod(all.find(floor_number) + by, all.size())]


func _listed() -> Array:
	var all := RoomCalls.rooms(floor_number)
	all.sort_custom(func(a: String, b: String) -> bool: return RoomCalls.number_of(a) < RoomCalls.number_of(b))
	return all.slice(0, ROWS)


static func _key_at(i: int) -> Rect2:
	return Rect2(KEYS_AT + Vector2(i % 3, i / 3) * (KEY + Vector2(3, 3)), KEY)


func _row_rect(i: int) -> Rect2:
	return Rect2(LIST_AT + Vector2(0, i * ROW), Vector2(WIDE, ROW))


func clicked(at: Vector2) -> void:
	for i in KEYS.size():
		if _key_at(i).has_point(at):
			press(KEYS[i])
			return
	if Rect2(LIST_AT - Vector2(0, 16), Vector2(16, 15)).has_point(at):
		turn_floor(-1)
	elif Rect2(LIST_AT + Vector2(WIDE - 16.0, -16), Vector2(16, 15)).has_point(at):
		turn_floor(1)
	var rooms := _listed()
	for i in rooms.size():
		if _row_rect(i).has_point(at):
			call_room(rooms[i])


func key(code: Key) -> bool:
	if code >= KEY_0 and code <= KEY_9:
		press(str(code - KEY_0))
	elif code >= KEY_KP_0 and code <= KEY_KP_9:
		press(str(code - KEY_KP_0))
	elif code == KEY_BACKSPACE:
		press("C")
	else:
		return false
	return true


func _draw() -> void:
	draw_rect(Rect2(Vector2(1, 1), extent), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(Vector2.ZERO, extent), BagScreen.LINE)
	draw_rect(Rect2(Vector2.ONE, extent - Vector2(2, 2)), Color("2a2d30"))
	draw_rect(Rect2(6, 6, 82, 34), GLASS)
	_write(Vector2(10, 19), typed.rpad(4, "-") if typed.is_valid_int() or typed == "" else typed, LIT)
	_write(Vector2(10, 33), told, LIT if _call else DARK)
	for i in KEYS.size():
		var box := _key_at(i)
		var on := box.has_point(pointer)
		var can: bool = KEYS[i] != "NAVY" or _at.reaches_army(game)
		draw_rect(box, Color("50555a") if on else Color("3d4246"))
		draw_rect(Rect2(box.position, Vector2(box.size.x, 1)), Color("666c72"))
		var wide := Words.width(KEYS[i])
		_write(box.position + Vector2(roundf((box.size.x - wide) / 2.0), 11), KEYS[i], BagScreen.INK if can else BagScreen.DIM)
	draw_rect(Rect2(LIST_AT - Vector2(2, 17), Vector2(WIDE + 4.0, extent.y - LIST_AT.y + 11.0)), GLASS)
	for side: int in [0, 1]:
		_write(LIST_AT + Vector2(4.0 + side * (WIDE - 13.0), -5), "<" if side == 0 else ">", LIT)
	var head := "Floor %d" % floor_number
	_write(LIST_AT + Vector2(roundf((WIDE - Words.width(head)) / 2.0), -5), head, LIT)
	var rooms := _listed()
	for i in rooms.size():
		var box := _row_rect(i)
		if box.has_point(pointer):
			draw_rect(box, Color("24483c"))
		_write(box.position + Vector2(3, 9), RoomCalls.number_of(rooms[i]), LIT)
		_write(box.position + Vector2(36, 9), name_of(rooms[i]), DARK if not box.has_point(pointer) else LIT)


## Who lives there by the list of the building, not who really is there.
static func name_of(room: String) -> String:
	var number := RoomCalls.number_of(room)
	return {"NYPD": "Checkpoint", "Mail": "Mail room", "Club": "Residents' room", "Wash": "Laundry"}.get(number, Manifest.on_list(number))
