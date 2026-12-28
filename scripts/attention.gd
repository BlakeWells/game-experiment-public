class_name Attention
extends Control
## Looking closely, while the right mouse button is held. The room falls away except where the eyes go.
## Everything the survivor makes out gets a small mark. Only what the mouse is on gets a card: what it is, a closer look,
## and all that can be done with it, which the wheel goes through. The card hangs beside it, on a thin line.
## Nothing is found at once: it takes a moment, and in the dark much longer.

const REACH := 320.0
## The round spot that is searched, for somebody without any perception. See radius_now().
const RADIUS := 125.0
## Seconds to make something out in good light, and how much slower it goes in the dark.
const TAKES := 0.2
const DARK := 0.2
const FONT := preload("res://art/pixel_font.fnt")
const WARNING := Color("d9925f")
const HINT := Color("c9a86a")
## The card: how wide at least, how tall a line is, and how many lines are seen at once.
const CARD := 112.0
const ROW := 13.0
const SHOWN := 5
const WAITS := 0.45
## Room at the right edge that words about a mark leave free, for the bars there.
const WIPES_RIGHT := 60.0
## The button in the lower left corner that switches between only looking and cleaning, and how far it is from the edges. The room
## below it is for the frame counter.
const CLEAN_WIDE := 92.0
const CLEAN_TALL := 16.0
const CLEAN_AT := Vector2(6, 20)

## 0 is not looking, 1 is fully concentrated.
var amount := 0.0
var gaze := Vector2.ZERO
## What the eyes rest on, if anything. Its note is clear, and it is what E uses.
var focused: Interactable
## For each thing: how far it has been made out, and seconds since that was finished.
var _made_out := {}
var _game: Game
var _tremble := 0.0
## How far the mouse is from the card, and how long the card still waits for it.
var _off := INF
var _waits := 0.0
## The view stands still meanwhile, or the card would run away from the mouse.
var holds := false
## Where the card is on the screen, for as long as it waits.
var _stays := Rect2()
## Whether marks under the eyes are wiped away. Looking alone never does that, and every new look begins without it.
var cleans := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func look(game: Game, wanted: bool, delta: float) -> void:
	_game = game
	var eyes := eyes_of(game.survivor)
	if amount == 0.0:
		gaze = eyes + Vector2(game.survivor.look_side() * 40.0, 10.0)
		_made_out.clear()
		cleans = false
	var pace := game.needs.alertness() * Stats.finds()
	var radius := radius_now()
	amount = move_toward(amount, 1.0 if wanted else 0.0, delta / (0.14 / pace if wanted else 0.12))
	visible = amount > 0.0
	if not visible:
		holds = false
		focused = null
		return
	# Eyes do not jump: they travel, and only to where the head is turned.
	var to := game.unsteady_aim() - eyes
	to.x = maxf(to.x * game.survivor.look_side(), 14.0) * game.survivor.look_side()
	gaze = gaze.lerp(eyes + to.limit_length(REACH * Stats.sees_far() + absf(game.screen.reached)), 1.0 - exp(-delta * 15.0 * pace))
	_tremble += delta
	scale = Vector2.ONE * BagScreen.zoom_for(get_viewport_rect().size)
	for thing: Interactable in get_tree().get_nodes_in_group("interactables"):
		if thing.seen_as() == "":
			_made_out.erase(thing)
			continue
		var far := _spot(thing).distance_to(gaze)
		var state: Array = _made_out.get(thing, [0.0, 0.0])
		if state[0] >= 1.0:
			state[1] = state[1] + delta if far < radius * 1.4 else 0.0
			if far >= radius * 1.4:
				state[0] = 0.0
		elif far < radius and amount > 0.6:
			state[0] = minf(state[0] + delta / TAKES * _clarity(thing) * pace, 1.0)
			if state[0] >= 1.0:
				state[1] = 0.0
				thing.on_noticed()
				Stats.practise(game, "danger" if thing is Hazard else "notice", 1.0, "%s|%s" % [game.level.scene_file_path, thing.get_path().get_concatenated_names().get_slice(str(game.level.name) + "/", 1)])
		else:
			state[0] = maxf(state[0] - delta, 0.0)
		_made_out[thing] = state
	for key: Variant in _made_out.keys():
		if not is_instance_valid(key) or not (key as Node).is_inside_tree(): # picked up, or left behind
			_made_out.erase(key)
	# What the mouse is on counts at once, not only once the eyes got there.
	focused = game.pointing.thing if is_instance_valid(game.pointing.thing) and has_made_out(game.pointing.thing) else null
	queue_redraw()


## Where the button for cleaning is, in the pixels of the window.
func clean_button() -> Rect2:
	var bottom := _game.help.position.y if _game.help.visible else get_viewport_rect().size.y
	return Rect2(Vector2(CLEAN_AT.x * scale.x, bottom - (CLEAN_AT.y + CLEAN_TALL) * scale.y), Vector2(CLEAN_WIDE, CLEAN_TALL) * scale)


## The mouse is on that button and not on anything in the room.
func is_on_button(at: Vector2) -> bool:
	return _game != null and visible and amount > 0.0 and clean_button().has_point(at)


## A click. True when it was meant for the button.
func press(at: Vector2) -> bool:
	if not is_on_button(at):
		return false
	cleans = not cleans
	queue_redraw()
	return true


func _draw_clean_button() -> void:
	var place := clean_button()
	var frame := Rect2((place.position / scale).floor(), Vector2(CLEAN_WIDE, CLEAN_TALL))
	var ink := Color(HINT if cleans else BagScreen.INK, amount * (1.0 if cleans or is_on_button(_game._mouse) else 0.7))
	draw_rect(frame, Color(0.03, 0.035, 0.045, 0.82 * amount))
	draw_rect(frame, Color(ink, ink.a * 0.6), false, 1.0)
	var box := Rect2(frame.position + Vector2(5, 4), Vector2(8, 8))
	draw_rect(box, ink, false, 1.0)
	if cleans:
		draw_rect(box.grow(-2.0), ink)
	draw_string(FONT, frame.position + Vector2(18, 12), "Cleaning: on" if cleans else "Cleaning: off", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ink)


## What is drawn as the bright spot and what is searched are always the same size.
static func radius_now() -> float:
	return RADIUS * Stats.sees_wide()


## How plainly a mark on the floor is seen at `at`: fully in the middle of the spot, not at all a little outside it.
func rests_on(at: Vector2) -> float:
	return amount * smoothstep(1.2, 0.48, at.distance_to(gaze) / radius_now())


static func eyes_of(survivor: Survivor) -> Vector2:
	return survivor.position + Vector2(survivor.look_side() * 5.0, -52.0)


## How well a thing can be seen: close by it can always be felt out, further away it needs light.
func _clarity(thing: Interactable) -> float:
	if absf(thing.global_position.x - _game.survivor.world_x) < 44.0 or _game.is_lit_at(_spot(thing)):
		return 1.0
	return DARK


func _spot(thing: Interactable) -> Vector2:
	return thing.global_position + thing.mark_at


func has_made_out(thing: Interactable) -> bool:
	return _made_out.get(thing, [0.0])[0] >= 1.0


func _draw() -> void:
	if _game == null:
		return
	_draw_wiping()
	_draw_clean_button()
	for thing: Variant in _made_out:
		if is_instance_valid(thing) and _made_out[thing][0] > 0.0 and thing != focused:
			_draw_mark((_game.screen.to_screen(_spot(thing)) / scale).floor(), Color(WARNING if thing is Hazard else BagScreen.INK, amount * _made_out[thing][0] * (0.75 if thing is Hazard else 0.4)))
	if _game.pointing.is_on_something() and amount > 0.5:
		_draw_card()


## Four dots around a spot: there is something here.
func _draw_mark(at: Vector2, color: Color) -> void:
	for side: Vector2 in [Vector2(0, -4), Vector2(4, 0), Vector2(0, 4), Vector2(-4, 0)]:
		draw_rect(Rect2(at + side, Vector2.ONE), color)


## Where the card goes: beside the thing, on the side away from the survivor, and never over them.
func card() -> Rect2:
	if holds and _stays.has_area():
		return _stays
	_stays = _place_card()
	return _stays


func _place_card() -> Rect2:
	var pointing := _game.pointing
	var wide := maxf(CARD, FONT.get_string_size(pointing.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 12.0)
	for one in pointing.rows:
		wide = maxf(wide, FONT.get_string_size(one.words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 30.0)
	var words := wrapped(pointing.detail, wide - 12.0)
	var tall := 17.0 + words.size() * 10.0 + (mini(pointing.rows.size(), SHOWN) * ROW + 4.0 if pointing.rows else 0.0)
	var room := get_viewport_rect().size / scale
	var thing := _on_screen(pointing.box)
	var body := _on_screen(Rect2(_game.survivor.position + Vector2(-20, -60), Vector2(40, 128)))
	var side := 1.0 if thing.get_center().x >= body.get_center().x else -1.0
	for turn: float in [side, -side]:
		var x := maxf(thing.end.x, body.end.x) + 14.0 if turn > 0.0 else minf(thing.position.x, body.position.x) - 14.0 - wide
		if absf(thing.get_center().x - body.get_center().x) > 60.0 and thing.size.x < 90.0:
			x = thing.end.x + 14.0 if turn > 0.0 else thing.position.x - 14.0 - wide
		if x > 5.0 and x + wide < room.x - 5.0:
			return Rect2(Vector2(x, clampf(thing.get_center().y - 30.0 - tall / 2.0, 34.0, room.y - tall - 30.0)).floor(), Vector2(wide, tall))
	return Rect2(Vector2(clampf(thing.get_center().x - wide / 2.0, 5.0, room.x - wide - 5.0), 34.0).floor(), Vector2(wide, tall))


func _on_screen(place: Rect2) -> Rect2:
	var from := _game.screen.to_screen(place.position) / scale
	return Rect2(from.floor(), (_game.screen.to_screen(place.end) / scale - from).floor())


func wrapped(words: String, wide: float) -> PackedStringArray:
	var lines := PackedStringArray()
	for word in words.split(" ", false):
		if lines and FONT.get_string_size(lines[-1] + " " + word, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x <= wide:
			lines[-1] += " " + word
		else:
			lines.append(word)
	return lines


## Which line of the card the mouse is on, or -1.
func row_at() -> int:
	var pointing := _game.pointing
	var frame := card()
	var at := _game._mouse / scale
	if pointing.rows.is_empty() or at.x < frame.position.x or at.x > frame.end.x:
		return -1
	var many := pointing.rows.size()
	var shown := mini(SHOWN, many)
	var line := floori((at.y - (frame.end.y - 4.0 - shown * ROW)) / ROW)
	return clampi(pointing.picked - SHOWN / 2, 0, maxi(many - SHOWN, 0)) + line if line >= 0 and line < shown else -1


## The mouse is on the card, or has just left the thing towards it: the card waits for it.
func has_mouse(delta: float) -> bool:
	holds = _is_waited_for(delta)
	return holds


func _is_waited_for(delta: float) -> bool:
	if _game == null or amount < 0.5:
		return false
	var at := _game._mouse / scale
	if card().grow(3.0).has_point(at):
		_waits = WAITS
		return true
	if _on_screen(_game.pointing.box.grow(2.0)).has_point(at):
		_waits = WAITS
		_off = INF
		return false
	var off := absf(at.x - card().get_center().x)
	_waits = 0.0 if off > _off + 1.0 else (WAITS if off < _off - 1.0 and _waits > 0.0 else _waits - delta)
	_off = minf(off, _off)
	return _waits > 0.0


func _draw_card() -> void:
	var pointing := _game.pointing
	var ink := Color(WARNING if is_instance_valid(pointing.thing) and pointing.thing is Hazard else BagScreen.INK, amount)
	var place := _on_screen(pointing.box.grow(2.0))
	_draw_corners(place, Color(ink, amount * 0.8))
	var frame := card()
	# Down from the thing to the card with one bend.
	var right := frame.position.x > place.get_center().x
	var from := Vector2(place.end.x if right else place.position.x, clampf(place.get_center().y, place.position.y, place.end.y)).floor()
	var to := Vector2(frame.position.x if right else frame.end.x, frame.position.y + 14.0)
	var bend := Vector2(lerpf(from.x, to.x, 0.5), to.y).floor()
	_draw_stroke(from, bend, Color(ink, amount * 0.55))
	_draw_stroke(bend, to, Color(ink, amount * 0.55))
	draw_rect(frame, Color(0.03, 0.035, 0.045, 0.82 * amount))
	draw_rect(Rect2(frame.position, Vector2(frame.size.x, 1)), Color(ink, amount * 0.35))
	draw_string(FONT, frame.position + Vector2(6, 12), pointing.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ink)
	var y := frame.position.y + 22.0
	for line in wrapped(pointing.detail, frame.size.x - 12.0):
		draw_string(FONT, Vector2(frame.position.x + 6, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(BagScreen.DIM, amount))
		y += 10.0
	if pointing.rows.is_empty():
		return
	y -= 5.0
	var many := pointing.rows.size()
	var first := clampi(pointing.picked - SHOWN / 2, 0, maxi(many - SHOWN, 0))
	for i in range(first, mini(first + SHOWN, many)):
		var one := pointing.rows[i]
		var on := i == pointing.picked
		if on:
			draw_rect(Rect2(frame.position.x + 2, y, frame.size.x - 4, ROW), Color(1, 1, 1, 0.1 * amount))
			draw_string(FONT, Vector2(frame.position.x + 6, y + 10), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(BagScreen.DIM, amount))
		elif one.second and one.thing == pointing.row().thing:
			draw_string(FONT, Vector2(frame.position.x + 6, y + 10), "R", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(BagScreen.LINE, amount))
		draw_string(FONT, Vector2(frame.position.x + 17, y + 10), one.words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(BagScreen.INK if on else BagScreen.DIM, amount * (1.0 if on else 0.75)))
		y += ROW
	if many > SHOWN: # how far down the list this is
		var track := SHOWN * ROW
		draw_rect(Rect2(frame.end.x - 3, y - track, 1, track), Color(BagScreen.LINE, amount * 0.6))
		draw_rect(Rect2(frame.end.x - 3, y - track + roundf(track * first / many), 1, roundf(track * SHOWN / many)), Color(BagScreen.INK, amount * 0.8))
	# What the picked line costs or needs, and whose it is when several things are in one place.
	var one := pointing.row()
	var more: String = one.more
	if one.of != "" and one.of != pointing.title:
		more = one.of + (", " + more if more else "")
	if more:
		var at := Vector2(frame.position.x + 6, frame.end.y + 11.0)
		for off: Vector2 in [Vector2.ONE, Vector2.ZERO]:
			draw_string(FONT, at + off, more, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(HINT, amount) if off == Vector2.ZERO else Color(0, 0, 0, amount * 0.8))


func _draw_corners(place: Rect2, color: Color) -> void:
	var long := minf(6.0, minf(place.size.x, place.size.y) / 3.0)
	for x: float in [0.0, 1.0]:
		for y: float in [0.0, 1.0]:
			var corner := place.position + place.size * Vector2(x, y)
			draw_rect(Rect2(corner - Vector2(long * x, y), Vector2(long, 1)), color)
			draw_rect(Rect2(corner - Vector2(x, long * y), Vector2(1, long)), color)


## A mark on the floor that can be wiped away, with how far that has got.
func _draw_wiping() -> void:
	if _game == null:
		return
	var wiping := _game.wiping
	if wiping.target.is_empty():
		return
	var at := (_game.screen.to_screen(Vector2(wiping.target.x, wiping.target.y)) / scale).floor()
	var color := Color(BagScreen.INK, amount * 0.8)
	_draw_ring(at, minf(wiping.has_read, 1.0 - wiping.done), Color(color, color.a * (0.8 if wiping.can_wipe() else 0.4)), 3)
	var words := wiping.words()
	var from := at + Vector2(12, -8)
	var most := get_viewport_rect().size.x / scale.x - WIPES_RIGHT - FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	if from.x > most: # further left, and then above the ring
		from = Vector2(floorf(maxf(most, 6.0)), at.y - 18.0)
	for off: Vector2 in [Vector2.ONE, Vector2.ZERO]:
		draw_string(FONT, from + off, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color if off == Vector2.ZERO else Color(0, 0, 0, 0.7 * amount))


## Not quite round and not quite closed, like something circled in a hurry. It is drawn again now and then.
func _draw_ring(at: Vector2, share: float, color: Color, shape: int) -> void:
	var wobble := float(shape % 7) + floorf(_tremble * 2.5) * 1.7
	var steps := int(46.0 * share)
	var seen := {}
	for i in steps:
		var turn := -2.2 + TAU * 1.08 * i / 46.0
		var out := 7.0 + sin(turn * 2.0 + wobble) * 0.8 + i * 0.035
		seen[(at + Vector2(cos(turn) * out * 1.12, sin(turn) * out)).round()] = true
	for spot: Vector2 in seen:
		draw_rect(Rect2(spot, Vector2.ONE), color)


func _draw_stroke(from: Vector2, to: Vector2, color: Color) -> void:
	var steps := int(maxf(absf(to.x - from.x), absf(to.y - from.y)))
	for i in steps:
		draw_rect(Rect2(from.lerp(to, float(i) / steps).round(), Vector2.ONE), color)
