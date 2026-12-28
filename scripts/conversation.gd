class_name Conversation
extends CloseUp
## Talking to somebody, while the game goes on: who it is, what they say, and what one can answer, with the mouse or the
## number keys. Walking off ends it, and Escape says goodbye. It only shows; what is said comes from `next`, which gets the number of the answer, or
## -1 at first, and returns {says, answers}, or {} to end it. Optional: {tablet = [room, right]} shows the building's
## list, scrolled to that room, with a tick or a cross. Without `right` the names are still covered. {card = true} holds the
## survivor's own ID up from then on. {topics = [one for each answer], opens = "Tell"} sorts many answers: the topics are down
## the left, and beside them is what belongs to the chosen one. {holds_up = "name"}: they hold up the ID of that resident from
## then on. L hides the box and the boxes of Speech, and shows them again. The detective has a tablet with T, see Register. See Dialogue for whole conversations out of data.

## As wide as the longest answer needs, within these.
const WIDE := 250.0
const WIDEST := 380.0
## The column with the topics, and how many answers of one are beside it. With more than that the last one leads on.
const TOPICS := 58.0
const ROWS := 8
const MORE := "More..."
## What Escape does, below everything else. When they demand an answer there is no polite way out, only silence.
const WAY_OUT := "Esc  Goodbye"
const SILENT := "Esc  Say nothing"
const HIDES := "L  Hide"
const SHOWS := "L  Show"
const REGISTER := "T  Tablet"
const LINE := 12.0
## So many lines are left of what they said before, and so many seconds after a call it still belongs to the talk.
const KEEPS := 2
const JUST_NOW := 25.0
const FAINT := 0.75
const HIGH := 13.0
## Real seconds, whatever the speed of the game, that somebody who began the talk waits for an answer.
const PATIENCE := 60.0
const FACE := 40.0
## The big picture of whoever has one, left of the box, and seconds in which it comes in out of the static.
const BUST := 112.0
const TUNES_IN := 1.6
const TABLET := Vector2(102, 96)
## How loud each answer is, and how many letters a second they speak.
const LOUD := 0.3
const SPEAKS := 48.0

var with: Person
## Through an intercom, and not through a door.
var by_radio := true
var _says: PackedStringArray = []
## Above that, faint: what they said before, as [words, whether they are mine] for each line, and what I have just answered. Whoever
## called me over has said something before this began.
var _before: Array = []
var _said := ""
var _asked := ""
var _answers: Array = []
## The topic of each answer, or empty when they are all in one list.
var _topics: Array = []
var _topic := ""
var _page := 0
var _chose := false
var _wide := WIDE
var _next: Callable
## Whose method that is. A Callable alone does not keep it alive.
var _keeps: RefCounted
var _who := ""
## The colour of whoever speaks, the same as in Speech.
var _color := BagScreen.INK
var _spoken := 0.0
## How loud they say it, see Voice.
var _kind := 0
var _tablet := []
var _scroll := 0.0
var _held_up := 0.0
var _bust: TextureRect
var _bust_for := 0.0
## Seconds that the ID is held up.
var _card := -1.0
var _is_military := false
## The resident whose ID they hold up, or {}, and for how long already.
var _theirs := {}
var _theirs_for := 0.0
## Only a small tab is left of the box.
var is_away := false
var register := Register.new()
## They began it, not the survivor. They let it be when nobody answers, see `_mind_silence`.
var is_theirs := false
var _silence := 0.0
var _has_answered := false
var _mouse_was := Vector2.INF


## `person` is who stands there, or null for a voice.
static func open(for_game: Game, at: Vector2, who: String, next: Callable, person: Person = null, radio := true) -> Conversation:
	if not CloseUp.can_open(for_game) and not (person is Officer and for_game.alife.stops.questions_me(person) and CloseUp._is_alone(for_game)): # those who kneel can still talk
		return null
	var it := Conversation.new()
	it._who = Names.shown(person) if person else who
	it._next = next
	it._keeps = next.get_object() as RefCounted
	it.with = person
	it.is_theirs = person != null and person.began_talk()
	if person:
		person.memory.erase("only_heard")
	it.by_radio = radio and person == null
	it._color = Speech.color_of(person) if person else (Speech.RADIO if it.by_radio else Speech.DOOR)
	it.game = for_game
	it._said = for_game.speech.last_of(person, JUST_NOW) if person else ""
	it._take(next.call(-1))
	if it._leaving:
		it.free()
		return null
	it.show_for(for_game, at)
	for_game.thought.text = "" # it would lie behind this
	return it


static func current(for_game: Game) -> Conversation:
	for node in for_game.get_children():
		if node is Conversation and not node._leaving:
			return node
	return null


func close() -> void:
	if not _leaving and is_inside_tree():
		super()
	_leaving = true


func _take(got: Dictionary) -> void:
	if got.is_empty():
		close()
		return
	game.speech.note(_who, got.says, _color, "" if with else ("by intercom" if by_radio else ""))
	var whom: Person = with if with else (_keeps.whom if _keeps is Dialogue else null)
	game.records.meant_for = ["player"]
	if whom and whom.is_out():
		_kind = game.speech.speak_up(got.says, whom, Voice.FACE_TO_FACE if with else Speech.SHOUT)
		game.alife.overhears.theirs(whom, got.says, _kind)
	else:
		game.records.heard_from(null, got.says, Loudness.Kind.NORMAL, game.level.scene_file_path, spot.x if spot != Vector2.ZERO else game.survivor.world_x, _who)
	game.records.meant_for = []
	_answers = got.get("answers", []).map(func(words: String) -> String: return CopTalk.mine(words, whom))
	_topics = got.get("topics", [])
	_page = 0
	if _topics:
		if not _chose:
			_topic = got.get("opens", topics()[0])
		elif not _topic in _topics: # nothing is left of that one
			_topic = topics()[0]
	for each: String in _answers:
		_wide = clampf(Words.width(each) + _column() + 26.0, _wide, WIDEST)
	_says = wrapped(got.says, _wide - _left() - 8.0)
	_remember(got.says)
	if with and _bust == null and with.face():
		_show_bust(with.face())
	_spoken = 0.0
	if got.has("tablet"):
		if _tablet.is_empty():
			_held_up = 0.0
		_tablet = got.tablet
	if got.get("card") and _card < 0.0:
		_card = 0.0
		_is_military = got.card is String and got.card == "military"
		game.sounds.play("paper", game, game.survivor.world_x, 0.15)
	if got.has("holds_up"):
		_theirs = Residents.called(got.holds_up)
		_theirs_for = 0.0
		game.sounds.play("paper", game, with.x if with else game.survivor.world_x, 0.15)
	extent = Vector2(_wide, maxf(_first() + (_most_rows() + (0 if _answers.is_empty() else 1)) * HIGH + 5.0, TABLET.y if _tablet else (IdCard.SIZE.y if _card >= 0.0 or _theirs else 0.0)))
	if by_radio:
		game.sounds.air(Speech.how_long(got.get("says", "")), game.level.scene_file_path, game, spot.x if spot != Vector2.ZERO else game.survivor.world_x, 0.4)


## What was said before moves up. The first line of a talk has nothing above it, unless they called me over.
func _remember(now: String) -> void:
	_before = []
	var room := _wide - _left() - 8.0
	if _said and _said != now:
		var lines := wrapped(_said, room)
		if lines.size() > KEEPS:
			lines = lines.slice(0, KEEPS)
			lines[-1] = lines[-1].trim_suffix(".") + "..."
		for line in lines:
			_before.append([line, false])
	if _asked:
		for line in wrapped("You: " + _asked, room):
			_before.append([line, true])
	_said = now


static func wrapped(words: String, wide: float) -> PackedStringArray:
	var lines := PackedStringArray([""])
	for word in words.split(" "):
		var longer := (lines[-1] + " " + word).strip_edges()
		if BagScreen.FONT.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x > wide:
			lines.append(word)
		else:
			lines[-1] = longer
	return lines


func _process(delta: float) -> void:
	super(delta)
	if _mind_silence(delta):
		return
	_spoken += delta
	if _bust:
		_bust_for += delta
		_mind_bust()
	_held_up = minf(1.0, _held_up + delta * 2.5)
	if _card >= 0.0:
		_card += delta
	_theirs_for += delta
	register.run(delta)
	if _tablet:
		_scroll = lerpf(_scroll, float(Manifest.line_of(_tablet[0])), 1.0 - exp(-delta * 3.0))


## Nobody waits for ever for a survivor who does not react. Any key, any click and the mouse on the box count as listening.
## Whoever demands an answer goes on waiting, as silence is one there. True when they have gone.
func _mind_silence(delta: float) -> bool:
	if _leaving or not is_theirs or demands_answer():
		return _leaving
	if game._mouse != _mouse_was:
		_mouse_was = game._mouse
		if Rect2(Vector2.ZERO, extent).has_point(pointer):
			_silence = 0.0
	_silence += delta / Engine.time_scale
	if _silence < PATIENCE:
		return false
	game.alife.greetings.gets_no_answer(with, _has_answered)
	close()
	return true


## In the middle of the lower edge, so that both of them stay in view.
func _place() -> void:
	var zoom := BagScreen.zoom_for(game.size)
	scale = Vector2.ONE * zoom
	var wide := extent.x + (TABLET.x + 4.0 if _tablet else Register.SIZE.x + 4.0 if register.is_open else 0.0)
	var left := (IdCard.SIZE.x + 5.0 if _card >= 0.0 or _theirs else 0.0) + (BUST + 5.0 if _bust else 0.0)
	position = Vector2((game.size.x - (wide - left) * zoom) / 2.0, game.size.y - (game._help_height() if game.help.visible else 0.0) - (extent.y + 8.0) * zoom).round()
	pointer = (game._mouse - position) / zoom


func _left() -> float:
	return FACE + 13.0 if with and not _bust else 7.0


func _first() -> float:
	return maxf(24.0 + (_before.size() + _says.size()) * LINE, FACE + 12.0 if with and not _bust else 0.0)


func _column() -> float:
	return TOPICS if _topics else 0.0


## Those that there is something to say to, in their order. Goodbye is below them, see `leave`.
func topics() -> Array:
	return Topic.ALL.filter(func(one: String) -> bool: return one in _topics and one != Topic.GOODBYE)


func choose(topic: String) -> void:
	_chose = true
	_page = 0
	_topic = topic


## One up or down the list, and round.
func _turn(by: int) -> void:
	var all := topics()
	if all:
		choose(all[posmod(all.find(_topic) + by, all.size())])


## The places in `_answers` of what can be said right now, from the first key on. -1 is what leads to the rest.
func rows() -> Array:
	var all := _of(_topic)
	return all if all.size() <= ROWS else all.slice(_page * (ROWS - 1), (_page + 1) * (ROWS - 1)) + [-1]


func _of(topic: String) -> Array:
	return range(_answers.size()).filter(func(i: int) -> bool: return _topics.is_empty() or _topics[i] == topic)


func _pages(topic: String) -> int:
	var many := _of(topic).size()
	return 1 if many <= ROWS else ceili(many / (ROWS - 1.0))


## The box stays as high as its longest topic, so that nothing jumps.
func _most_rows() -> int:
	return clampi(_answers.size(), 1, ROWS) if _topics.is_empty() else maxi(topics().size(), topics().map(func(one: String) -> int: return mini(ROWS, _topics.count(one))).max())


func _row_at(at: Vector2) -> int:
	var row := floori((at.y - _first()) / HIGH)
	return row if at.x > _column() and at.x < _wide and row >= 0 and row < rows().size() else -1


func _topic_at(at: Vector2) -> String:
	var row := floori((at.y - _first()) / HIGH)
	return topics()[row] if _topics and at.x > 0.0 and at.x <= TOPICS and row >= 0 and row < topics().size() else ""


## Below everything else.
func _way_out() -> Rect2:
	return Rect2(4, _first() + _most_rows() * HIGH, 90.0, HIGH) if _answers else Rect2()


## Those on the right of the same line: [words, box] for each.
func _switches() -> Array:
	var all := []
	var x := _wide - 6.0
	for words: String in [HIDES] + ([REGISTER] if has_register() else []):
		x -= Words.width(words)
		all.append([words, Rect2(x - 3.0, _first() + _most_rows() * HIGH, Words.width(words) + 6.0, HIGH)])
		x -= 12.0
	return all


## All that is left of the box while it is away, above the pockets.
func _tab() -> Rect2:
	var wide := Words.width(_who) + Words.width(SHOWS) + 22.0
	return Rect2(roundf((_wide - wide) / 2.0), extent.y - 60.0, wide, 14)


func hide_away(away := true) -> void:
	is_away = away
	if _bust:
		_bust.visible = not away


## Nobody but the detective has the list, and not while a soldier holds up another one.
func has_register() -> bool:
	return CopTalk.is_on() and _tablet.is_empty() and _answers.size() > 0


func _register_at() -> Vector2:
	return Vector2(_wide + 4.0, extent.y - Register.SIZE.y)


func _is_on_register(at: Vector2) -> bool:
	return register.is_open and not is_away and Rect2(_register_at(), Register.SIZE).has_point(at)


## They hold the survivor up, or want to see papers. Walking off without a word is an answer as well then.
func demands_answer() -> bool:
	if _keeps is IdentityCheck:
		return not _keeps.is_done
	if with == null:
		return false
	if with is Officer and (with.questions_me() or with.asks_about_gun() or game.alife.holding.asks(with)):
		return true
	return _keeps is Dialogue and _keeps.tree in [CivilianTalk.THREAT, ConvertTalk.THREAT]


## With a goodbye, wherever the talk is. It is only said: whatever they offered is neither taken nor turned down.
func leave() -> void:
	if _answers and not demands_answer():
		var words := goodbye()
		game.be_heard(game.survivor.position, LOUD)
		game.speech.say_mine(words)
		game.alife.overhears.mine(with if with else (_keeps.whom if _keeps is Dialogue else null), words)
	close()


func goodbye() -> String:
	if CopTalk.is_on():
		return CopTalk.bye(with)
	if with is Officer:
		return "Carry on." if with.is_player_police() else "Stay safe, officer."
	return "Take care."


func _say_row(row: int) -> void:
	var all := rows()
	if row < all.size():
		if all[row] < 0:
			_page = (_page + 1) % _pages(_topic)
		else:
			pick(all[row])


func pick(which: int) -> void:
	if which < 0 or which >= _answers.size():
		return
	game.be_heard(game.survivor.position, LOUD)
	game.speech.note("You", _answers[which])
	var whom: Person = with if with else (_keeps.whom if _keeps is Dialogue else null)
	game.records.meant_for = [whom.id_of()] if whom else []
	game.records.heard_from(game.survivor, _answers[which])
	game.records.meant_for = []
	game.alife.overhears.mine(whom, _answers[which])
	_asked = _answers[which]
	_has_answered = true
	var knew := with != null and Names.knows(with)
	var got: Dictionary = _next.call(which)
	if with and got: # whoever says it in answer to me has told it
		Names.hears(with, got.says)
		_who = Names.shown(with)
		if not knew and Names.knows(with):
			register.turn_to(with)
	_take(got)


## The first click while they still speak only lets them finish.
func clicked(at: Vector2) -> void:
	if is_away:
		if _tab().has_point(at):
			hide_away(false)
		return
	if _is_on_register(at):
		register.press(at - _register_at())
		return
	for one: Array in _switches():
		if one[1].has_point(at):
			key(KEY_L if one[0] == HIDES else KEY_T)
			return
	var row := _row_at(at)
	var topic := _topic_at(at)
	if _way_out().has_point(at):
		leave()
	elif topic:
		choose(topic)
	elif row >= 0:
		_say_row(row)
	elif _spoken * SPEAKS < _letters():
		_spoken = 1000.0
	elif _answers.is_empty():
		close()


func key(code: Key) -> bool:
	if code == KEY_L:
		hide_away(not is_away)
		return true
	if is_away and not code in [KEY_ESCAPE, KEY_E]: # nobody answers with what cannot be seen
		return false
	if code == KEY_T and has_register():
		register.toggle(with)
		return true
	if register.is_open and code in [KEY_PAGEUP, KEY_PAGEDOWN]:
		register.turn(-1 if code == KEY_PAGEUP else 1)
		return true
	if code >= KEY_1 and code < KEY_1 + ROWS:
		_say_row(code - KEY_1)
		return true
	if _topics and code in [KEY_TAB, KEY_DOWN, KEY_UP]:
		_turn(-1 if code == KEY_UP else 1)
		return true
	if code in [KEY_ESCAPE, KEY_E]:
		leave()
		return true
	return false


## The wheel goes through the topics.
func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		_silence = 0.0
	var click := event as InputEventMouseButton
	if click and click.pressed and not is_away and not _leaving and click.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		var by := 1 if click.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		if _is_on_register(pointer):
			register.turn(by)
		elif _topics:
			_turn(by)
	super(event)


func _letters() -> int:
	var all := 0
	for line in _says:
		all += line.length()
	return all


func _draw() -> void:
	if is_away:
		_draw_tab()
		return
	draw_rect(Rect2(Vector2(1, 1), extent), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(Vector2.ZERO, extent), BagScreen.LINE)
	draw_rect(Rect2(Vector2.ONE, extent - Vector2(2, 2)), Color("1b1e24"))
	if _bust:
		_draw_bust()
	elif with:
		draw_rect(Rect2(6, 6, FACE + 2.0, FACE + 2.0), Color("0f1115"))
		var face := with.portrait()
		if face:
			draw_texture_rect_region(face[0], Rect2(7, 7, FACE, FACE), face[1])
	draw_rect(Rect2(1, 1, 2, extent.y - 2.0), _color)
	_write(Vector2(_left(), 13), _who, _color)
	if with: # behind a door one voice is like the other
		Voice.draw_sign(self, Vector2(_left() + Words.width(_who) + 6.0, 13), _kind as Loudness.Kind, 1.0)
	_write_feeling()
	_draw_way()
	for i in _before.size():
		_write(Vector2(_left(), 26 + i * LINE), _before[i][0], Color(BagScreen.DIM if _before[i][1] else _color.lerp(BagScreen.DIM, 0.6), FAINT))
	var left := int(_spoken * SPEAKS)
	for i in _says.size():
		if left <= 0:
			break
		_write(Vector2(_left(), 26 + (_before.size() + i) * LINE), _says[i].left(left), _color.lerp(BagScreen.INK, 0.35))
		left -= _says[i].length()
	if _answers.is_empty():
		_write(Vector2(7, _first() + 10.0), "E  let go of the button" if by_radio else "E  leave it there", BagScreen.DIM)
	_draw_topics()
	_draw_way_out()
	var on := _row_at(pointer)
	var shown := rows()
	for i in shown.size():
		var top := _first() + i * HIGH
		if i == on:
			draw_rect(Rect2(_column() + 4.0, top, _wide - _column() - 8.0, HIGH), Color(1, 1, 1, 0.08))
		_write(Vector2(_column() + 7.0, top + 10.0), "%d  %s" % [i + 1, MORE if shown[i] < 0 else _answers[shown[i]]], BagScreen.INK if i == on else BagScreen.DIM)
	if _card >= 0.0:
		var up := minf(1.0, _card * 2.5)
		IdCard.draw_on(self, Vector2(-IdCard.SIZE.x - 5.0 - (BUST + 5.0 if _bust else 0.0), extent.y - IdCard.SIZE.y + roundf((1.0 - up) * 30.0)), 1.0, up, {}, _is_military)
	if _theirs:
		var up := minf(1.0, _theirs_for * 2.5)
		IdCard.draw_on(self, Vector2(-IdCard.SIZE.x - 5.0 - (BUST + 5.0 if _bust else 0.0), extent.y - IdCard.SIZE.y + roundf((1.0 - up) * 30.0)), 1.0, up, _theirs)
	if register.is_open and has_register():
		register.draw(self, _register_at())
	if _tablet:
		_draw_tablet(Vector2(_wide + 4.0, extent.y - TABLET.y + roundf((1.0 - _held_up) * 30.0)), _held_up)


func _draw_topics() -> void:
	if _topics.is_empty():
		return
	var all := topics()
	var over := _topic_at(pointer)
	draw_rect(Rect2(TOPICS + 1.0, _first(), 1, _most_rows() * HIGH), BagScreen.LINE)
	for i in all.size():
		var top := _first() + i * HIGH
		var mine: bool = all[i] == _topic
		if mine or all[i] == over:
			draw_rect(Rect2(4, top, TOPICS - 4.0, HIGH), Color(1, 1, 1, 0.1 if mine else 0.05))
		_write(Vector2(8, top + 10.0), all[i], BagScreen.INK if mine or all[i] == over else BagScreen.DIM)


func _draw_way_out() -> void:
	var box := _way_out()
	if box.size == Vector2.ZERO:
		return
	var over := box.has_point(pointer)
	for one: Array in _switches():
		_write(one[1].position + Vector2(3, 10), one[0], BagScreen.INK if one[1].has_point(pointer) else Color(BagScreen.DIM, FAINT))
	_write(Vector2(8, box.position.y + 10.0), SILENT if demands_answer() else WAY_OUT, BagScreen.INK if over else Color(BagScreen.DIM, FAINT))


func _draw_tab() -> void:
	var box := _tab()
	draw_rect(box, BagScreen.LINE)
	draw_rect(box.grow(-1.0), Color("1b1e24"))
	draw_rect(Rect2(box.position + Vector2(1, 1), Vector2(2, box.size.y - 2.0)), _color)
	_write(box.position + Vector2(7, 10), _who, _color)
	_write(Vector2(box.end.x - 6.0 - Words.width(SHOWS), box.position.y + 10.0), SHOWS, BagScreen.INK if box.has_point(pointer) else BagScreen.DIM)


## What they think of the survivor, on the right beside the name. Only of people one has talked to before.
func _write_feeling() -> void:
	if with == null or with.mind == null or not with.memory.get("met", false) or _bust:
		return
	var value := with.mind.opinions.of("player")
	var words := Opinions.word(value)
	var ink := BagScreen.DIM if absf(value) < Opinions.LIKES else (ContactsPage.GOOD if value > 0.0 else PhonePage.BAD)
	_write(Vector2(_wide - 6.0 - Words.width(words), 13), words, ink)


## Up from the box to whoever speaks, or to the door or device.
func _draw_way() -> void:
	var at := (game.screen.to_screen(Vector2(with.x if with else spot.x, game.survivor.position.y - (Speech.HEAD if with else 34.0))) - position) / scale
	at = at.floor()
	if spot == Vector2.ZERO and with == null:
		return
	Speech.mark(self, at, Color(_color, 0.8))
	var x := clampf(at.x, 8.0, extent.x - 8.0)
	if absf(x - at.x) < 1.0:
		for y in range(int(at.y) + 4, -2):
			if posmod(y, 6) < 3:
				draw_rect(Rect2(at.x, y, 1, 1), Color(_color, 0.35))


## Head and shoulders on the small screen of a PDA, never quite clear. See pda.gdshader.
func _show_bust(face: Texture2D) -> void:
	_bust = TextureRect.new()
	_bust.texture = face
	_bust.size = Vector2(BUST, BUST)
	_bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/pda.gdshader")
	_bust.material = look
	add_child(_bust)
	_mind_bust()


func _bust_at() -> Vector2:
	return Vector2(-BUST - 4.0, extent.y - BUST - 1.0)


func _mind_bust() -> void:
	_bust.position = _bust_at()
	var look := _bust.material as ShaderMaterial
	look.set_shader_parameter("worse", lerpf(2.0, 1.0, smoothstep(0.0, TUNES_IN, _bust_for)))
	look.set_shader_parameter("restless", PixelLight.restless)


func _draw_bust() -> void:
	var at := _bust_at()
	draw_rect(Rect2(at - Vector2(2, 2), Vector2(BUST, BUST) + Vector2(4, 4)), BagScreen.LINE)
	draw_rect(Rect2(at - Vector2.ONE, Vector2(BUST, BUST) + Vector2(2, 2)), Color("14171c"))


## A Navy tablet with everybody who is registered here.
func _draw_tablet(at: Vector2, there: float) -> void:
	draw_rect(Rect2(at, TABLET), Color(Color("2b3128"), there))
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(TABLET.x - 2.0, 1)), Color(Color("4c5546"), there))
	var glass := Rect2(at + Vector2(5, 6), TABLET - Vector2(10, 15))
	draw_rect(glass, Color(Color("10211c"), there))
	draw_rect(Rect2(at.x + TABLET.x / 2.0 - 4.0, at.y + TABLET.y - 6.0, 8, 3), Color(Color("151912"), there))
	var rooms := Manifest.rooms()
	var wanted := Manifest.line_of(_tablet[0])
	var is_there := absf(_scroll - wanted) < 0.3
	for i in rooms.size():
		var y := glass.position.y + glass.size.y / 2.0 + roundf((i - _scroll) * 11.0)
		if y < glass.position.y + 9.0 or y > glass.end.y - 3.0:
			continue
		var mine := i == wanted and is_there
		if mine:
			draw_rect(Rect2(glass.position.x + 1.0, y - 8.0, glass.size.x - 2.0, 10), Color(Color("24483c"), there))
		_write(Vector2(glass.position.x + 3.0, y), rooms[i], Color(Color("9fd3b4") if mine else Color("4f7a68"), there))
		var words := Manifest.on_list(rooms[i]) if _tablet.size() > 1 else "- - -"
		while BagScreen.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x > 46.0:
			words = words.left(-1)
		_write(Vector2(glass.position.x + 32.0, y), words, Color(Color("9fd3b4") if mine else Color("4f7a68"), there))
		if mine and _tablet.size() > 1:
			var spot_at := Vector2(glass.end.x - 9.0, y - 4.0)
			var ink := Color("a8e0a0") if _tablet[1] else Color("d0755a")
			if _tablet[1]:
				draw_polyline(PackedVector2Array([spot_at, spot_at + Vector2(2, 2), spot_at + Vector2(6, -3)]), ink)
			else:
				draw_line(spot_at + Vector2(0, -3), spot_at + Vector2(5, 2), ink)
				draw_line(spot_at + Vector2(5, -3), spot_at + Vector2(0, 2), ink)
