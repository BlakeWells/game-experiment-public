class_name RadioPanel
extends CloseUp
## A radio up close: its frequency, what was said on that, and what the survivor can say to everybody who hears it (key O, or
## RadioButton beside the minimap). Each digit turns up and down with a click or the wheel. A frequency that the survivor has
## come across is one click away, and Scan stops at the next voice. The number keys say a line.
##
## It never tells who speaks: a voice on the radio is a voice, also when the Mimic has one, see HandsetTalk.

const WIDE := 288.0
const LEFT := 112.0
const GLASS := Rect2(6, 20, 100, 40)
const DIGIT := Vector2(13, 14)
const DIGITS_AT := Vector2(9, 33)
## How much each digit counts, in MHz. The point is after the third.
const STEPS := [100.0, 10.0, 1.0, 0.1, 0.01, 0.001]
const LOG := Rect2(LEFT + 4.0, 20, WIDE - LEFT - 10.0, 84)
const ROW := 11.0
const STATIONS_AT := 82.0
const MOST_STATIONS := 4
const NOBODY := "(Nobody answers.)"
const LOST := "(Static. Nobody got that.)"
## How often what is said gets lost with the Mimic right here, and less the further away it is.
const GETS_LOST := 0.6
const LIT := CallPanel.LIT
const DARK := CallPanel.DARK

var item: Item
var talk: HandsetTalk
## The lines that can be said now.
var lines := []
var _to: Person
## Those who have said their name on this frequency.
var _names := []
var _time := 0.0
var _silent_in := -1.0
var _silence := NOBODY


static func open(for_game: Game, with: Item) -> RadioPanel:
	if not CloseUp.can_open(for_game):
		return null
	var it := RadioPanel.new()
	it.item = with
	it.extent = Vector2(WIDE, 178)
	it._starts_over()
	it.show_for(for_game, for_game.survivor.global_position + Vector2(30, 0))
	for_game.sounds.play("radio_click", for_game, for_game.survivor.world_x, 0.3)
	it._crackles(1.0)
	return it


static func current(for_game: Game) -> RadioPanel:
	for node in for_game.get_children():
		if node is RadioPanel and not node._leaving:
			return node
	return null


func _crackles(seconds: float) -> void:
	if is_running():
		game.sounds.air(seconds, game.level.scene_file_path, game, game.survivor.world_x)


func channel() -> String:
	return Handsets.channel_on(item)


func is_running() -> bool:
	return item.runs and item.charge > 0.0


func _process(delta: float) -> void:
	super(delta)
	if _leaving:
		return
	_time += delta
	if not item in game.handsets.carried():
		close()
		return
	if _silent_in > 0.0:
		_silent_in -= delta
		if _silent_in <= 0.0:
			_notes(_silence)
	if talk and talk.channel != channel(): # it was scanning
		_starts_over()


## Another frequency, or nobody is on the line any more.
func _starts_over() -> void:
	talk = null
	_to = null
	_names = []
	lines = [HandsetTalk.CALL]


# --- speaking ------------------------------------------------------------------------------------------------------------------

func can_speak() -> bool:
	return is_running() and Handsets.can_send(item) and game.handsets.replies.is_empty() and _silent_in <= 0.0


func say(i: int) -> void:
	if i < 0 or i >= lines.size() or not can_speak():
		return
	var line: String = lines[i]
	game.sounds.play("radio_click", game, game.survivor.world_x, 0.4)
	_crackles(Speech.how_long(line))
	game.records.heard_from(game.survivor, line)
	game.handsets.keep(channel(), line, true, Handsets.mhz(item))
	_silence = NOBODY
	if randf() < Receiver.strength_of(game) * GETS_LOST: # the same line can be said again
		game.be_heard(game.survivor.position, Handsets.TALKS)
		_silence = LOST
		_silent_in = 2.0
		return
	var got := {}
	if line == HandsetTalk.CALL or talk == null:
		talk = HandsetTalk.new(game, channel())
		talk.wanted = _to
		talk.call_out()
		got = talk.step(-1)
	else:
		got = talk.step(talk._answers.find(line))
	_answered(got)


func _answered(got: Dictionary) -> void:
	var says: String = got.get("says", "")
	var all: Array = got.get("all", [])
	for one: Array in all:
		game.handsets.reply(channel(), one[0], one[1])
		if not one[0] in _names:
			_names.append(one[0])
	if says.begins_with(HandsetTalk.STATIC) or says == "" and all.is_empty():
		_silent_in = 2.0
	elif says:
		game.handsets.reply(channel(), talk.speaker(), says)
		if channel():
			game.handsets.meets(channel(), game.handsets.called(channel()))
	lines = got.get("answers", []).filter(func(line: String) -> bool: return line != HandsetTalk.OVER)
	if not HandsetTalk.CALL in lines:
		lines.append(HandsetTalk.CALL)


func _notes(line: String) -> void:
	game.handsets.keep("", line, false, Handsets.mhz(item))


## To everybody, or to one of those who gave their name.
func turn_to() -> void:
	var all: Array = [null] + _names.filter(func(one: Variant) -> bool: return is_instance_valid(one))
	_to = all[(all.find(_to) + 1) % all.size()]
	talk = null
	lines = [HandsetTalk.CALL]


func to_whom() -> String:
	return "To everybody who hears it" if _to == null or not is_instance_valid(_to) else "To %s" % game.handsets.name_on_air(_to)


# --- the knobs -----------------------------------------------------------------------------------------------------------------

func turn_digit(i: int, by: int) -> void:
	tune(Handsets.mhz(item).to_float() + STEPS[i] * by)


func tune(to: float) -> void:
	game.sounds.play("switch", game, game.survivor.world_x, 0.15)
	game.handsets.tune(item, to)
	_crackles(1.0)
	_starts_over()


func switch() -> void:
	game.handsets.turn(item) if Handsets.can_send(item) else game.receiver.turn(game, item)
	_starts_over()


## Another one that they carry.
func next_radio() -> void:
	var all := game.handsets.carried()
	item = all[(all.find(item) + 1) % all.size()]
	_starts_over()


func _stations() -> Array:
	return game.handsets.stations.keys().slice(0, MOST_STATIONS)


static func _digit(i: int) -> Rect2:
	return Rect2(DIGITS_AT + Vector2(i * DIGIT.x + (5.0 if i > 2 else 0.0), 0), DIGIT)


func _keys() -> Dictionary:
	var all := {"power": Rect2(6, 63, 48, 14), "scan": Rect2(58, 63, 48, 14)}
	for i in _stations().size():
		all["station:%d" % i] = Rect2(6, STATIONS_AT + i * 14.0, 100, 12)
	if game.handsets.carried().size() > 1:
		all["next"] = Rect2(6, extent.y - 20.0, 100, 14)
	if _names:
		all["to"] = Rect2(LEFT + 4.0, LOG.end.y + 3.0, LOG.size.x, 12)
	return all


func _line_rect(i: int) -> Rect2:
	return Rect2(LEFT + 4.0, LOG.end.y + 17.0 + i * ROW, LOG.size.x, ROW)


func clicked(at: Vector2) -> void:
	for i in STEPS.size():
		var box := _digit(i)
		if Rect2(box.position - Vector2(0, 9), box.size + Vector2(0, 18)).has_point(at):
			turn_digit(i, 1 if at.y < box.get_center().y else -1)
			return
	for what: String in _keys():
		if (_keys()[what] as Rect2).has_point(at):
			_press(what)
			return
	for i in lines.size():
		if _line_rect(i).has_point(at):
			say(i)
			return


func _press(what: String) -> void:
	match what.get_slice(":", 0):
		"power": switch()
		"scan":
			if is_running():
				game.handsets.scan(item)
		"station": tune((_stations()[what.get_slice(":", 1).to_int()] as String).to_float())
		"next": next_radio()
		"to": turn_to()


func _input(event: InputEvent) -> void:
	var wheel := event as InputEventMouseButton
	if wheel and wheel.pressed and not _leaving and wheel.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var at := (wheel.position - position) / scale
		for i in STEPS.size():
			if _digit(i).grow(8).has_point(at) and absf(at.x - _digit(i).get_center().x) <= DIGIT.x / 2.0:
				turn_digit(i, 1 if wheel.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
				break
		get_viewport().set_input_as_handled()
		return
	super(event)


func key(code: Key) -> bool:
	if code >= KEY_1 and code <= KEY_9:
		say(code - KEY_1)
	elif code >= KEY_KP_1 and code <= KEY_KP_9:
		say(code - KEY_KP_1)
	elif code == KEY_O:
		close()
	else:
		return false
	return true


# --- the picture ---------------------------------------------------------------------------------------------------------------

func _draw() -> void:
	var on := is_running()
	extent.y = maxf(178.0, _line_rect(lines.size()).position.y + 6.0)
	draw_rect(Rect2(Vector2(1, 1), extent), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(Vector2.ZERO, extent), BagScreen.LINE)
	draw_rect(Rect2(Vector2.ONE, extent - Vector2(2, 2)), Color("2a2d30"))
	_write(Vector2(7, 13), Handsets.name_of(item), BagScreen.INK)
	var full := "%d%%" % roundi(maxf(item.charge, 0.0) * 100.0)
	_write(Vector2(LEFT - 6.0 - Words.width(full), 13), full, BagScreen.DIM if item.charge > 0.15 else Color("c9543f"))
	draw_rect(GLASS, CallPanel.GLASS if on else Color("0b1210"))
	_draw_digits(on)
	for what: String in _keys():
		_draw_key(what, _keys()[what], on)
	_draw_log(on)
	if not _names:
		_write(Vector2(LEFT + 5.0, LOG.end.y + 12.0), "Say to everybody who hears it:" if Handsets.can_send(item) else "", BagScreen.DIM)
	if not Handsets.can_send(item):
		_write(_line_rect(0).position + Vector2(2, 9), "It only receives.", BagScreen.DIM)
		return
	for i in lines.size():
		var box := _line_rect(i)
		var can := can_speak()
		if can and box.has_point(pointer):
			draw_rect(box, Color("3d4246"))
		_write(box.position + Vector2(2, 9), str(i + 1), BagScreen.DIM)
		_write(box.position + Vector2(13, 9), lines[i], BagScreen.INK if can else BagScreen.DIM)


func _draw_digits(on: bool) -> void:
	var is_scanning: bool = game.handsets.scans == item
	var shows := Handsets.mhz(item).replace(".", "").pad_zeros(6)
	for i in STEPS.size():
		var box := _digit(i)
		var near := on and absf(pointer.x - box.get_center().x) <= DIGIT.x / 2.0 and pointer.y > box.position.y - 9.0 and pointer.y < box.end.y + 9.0
		var what := shows[i] if not is_scanning else str((int(_time * 14.0) * (i + 3) + i) % 10)
		draw_string(BagScreen.FONT, box.position + Vector2(2, 13), what if on else "-", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, LIT if on else DARK)
		for side: int in [-1, 1]:
			var tip := Vector2(box.get_center().x, box.position.y - 6.0 if side < 0 else box.end.y + 8.0)
			var lit := near and signf(pointer.y - box.get_center().y) == side
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-3, -4 * side), tip + Vector2(3, -4 * side)]), LIT if lit else DARK)
	draw_rect(Rect2(_digit(3).position + Vector2(-4, 11), Vector2(2, 2)), LIT if on else DARK)


func _draw_key(what: String, box: Rect2, on: bool) -> void:
	var words := what
	var lit := false
	match what.get_slice(":", 0):
		"power":
			words = "Off" if on else "On"
			lit = on
		"scan":
			words = "Stop" if game.handsets.scans == item else "Scan"
			lit = game.handsets.scans == item
		"station":
			var at: String = _stations()[what.get_slice(":", 1).to_int()]
			words = "%s  %s" % [at, game.handsets.stations[at]]
			lit = at == Handsets.mhz(item)
		"next": words = "Other radio"
		"to": words = to_whom()
	draw_rect(box, Color("50555a") if box.has_point(pointer) else Color("3d4246"))
	draw_rect(Rect2(box.position, Vector2(box.size.x, 1)), Color("666c72"))
	_write(box.position + Vector2(roundf((box.size.x - Words.width(words)) / 2.0), box.size.y - 3.0), words, LIT if lit else BagScreen.INK)


## The newest at the bottom, what the survivor said darker.
func _draw_log(on: bool) -> void:
	draw_rect(LOG, CallPanel.GLASS if on else Color("0b1210"))
	if not on:
		return
	var said: Array = game.handsets.log.get(Handsets.mhz(item), [])
	var y := LOG.end.y - 4.0
	if said.is_empty():
		_write(Vector2(LOG.position.x + 4.0, y), "Scanning ..." if game.handsets.scans == item else "Static. Nobody has said anything yet.", DARK)
	for i in range(said.size() - 1, -1, -1):
		var one: Dictionary = said[i]
		var rows := Words.wrap("%02d:%02d  %s%s" % [int(fposmod(one.at, 24.0)), int(fposmod(one.at, 1.0) * 60.0), "You: " if one.mine else "", one.line], LOG.size.x - 8.0)
		for k in range(rows.size() - 1, -1, -1):
			if y < LOG.position.y + 9.0:
				return
			_write(Vector2(LOG.position.x + 4.0, y), rows[k], DARK if one.mine or one.line in [NOBODY, LOST] else LIT)
			y -= 11.0
