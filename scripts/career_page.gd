class_name CareerPage
extends Control
## The page of the menu where one picks who to be: a list, a picture of the flat with the person in it, and what they are.
## Mouse, or up, down, left, right, Enter and Esc. Lies over Menu and gets its keys from there.

signal started
signal left

const RANDOM := "random"
const PICTURE := "res://art/menu/flat_%s.png"
const LIST := Vector2(14, 34)
const LIST_ROW := Vector2(124, 17)
## The picture of the flat, and how much of its top is left out.
const FLAT := Rect2(150, 10, 474, 158)
const CUT := 12.0
## Where they stand in it, in pixels from the left, if not in the middle.
const STANDS := {"office": 215, "nurse": 330, "police": 160, "gamer": 60, "hacker": 200, "pilot": 330, "soldier": 262, "criminal": 330}
const FEET := 146.0
const TEXT := Vector2(150, 184)
const TEXT_WIDE := 316.0
## The pictures of what they have lie closer together before they run into the four levels.
const THINGS_WIDE := 332.0
const OPTIONS := Vector2(486, 176)
## Below those, where their four levels stand.
const STATS := Vector2(494, 298)
const OPTION := Vector2(144, 16)
const GOOD := Color("9dbb8e")
const BAD := Color("c98f79")
## Seen on them already.
const CLOTHES := ["face", "top", "jacket", "trousers", "shoes", "hands"]
const LABELS := {"body": "Body", "top": "Top", "start": "Start", "back": "Back"}

var career: String = Careers.PLAYED[0]
var is_woman := false
var look := {}
var chosen := 0
## Said beside Start.
var note := ""
var _pointer := Vector2(-1, -1)
var _flat: Texture2D
var _person: Texture2D
var _light := Color.WHITE
var _icons: Array[Item] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func open(about: String) -> void:
	note = about
	visible = true
	pick(career)
	chosen = rows().find(career)


func rows() -> Array:
	return Careers.PLAYED + [RANDOM] + options()


## What can be changed about them. By chance everything is.
func options() -> Array:
	if career == RANDOM:
		return ["start", "back"]
	return ["body", "top"] + ["start", "back"]


func box(i: int) -> Rect2:
	var listed := Careers.PLAYED.size() + 1
	if i < listed:
		return Rect2(LIST + Vector2(0, i * LIST_ROW.y), LIST_ROW - Vector2(0, 2))
	var row := i - listed
	var gap := 8.0 if rows()[i] in ["start", "back"] else 0.0
	return Rect2(OPTIONS + Vector2(0, row * OPTION.y + gap), OPTION - Vector2(0, 2))


func pick(id: String) -> void:
	if id != career:
		look = {}
	career = id
	_flat = load(PICTURE % id) if id != RANDOM else null
	_light = _lit(_flat) if _flat else Color.WHITE
	_icons.clear()
	if id != RANDOM:
		for item: String in Careers.starts_with(id):
			var one := Item.new(item)
			if not one.slot() in CLOTHES:
				_icons.append(one)
	_dress()


func _dress() -> void:
	_person = Wardrobe.still(career if career != RANDOM else Careers.DEFAULT, is_woman, look)
	queue_redraw()


## The colour of the light in a picture, so that somebody drawn into it belongs there.
func _lit(picture: Texture2D) -> Color:
	var small := picture.get_image()
	small.convert(Image.FORMAT_RGBA8)
	small.resize(8, 4, Image.INTERPOLATE_BILINEAR)
	var sum := Vector3.ZERO
	for x in 8:
		for y in 4:
			var c := small.get_pixel(x, y)
			sum += Vector3(c.r, c.g, c.b) / 32.0
	var tint := sum / maxf(sum[sum.max_axis_index()], 0.01)
	var strength := clampf(0.5 + sum.length(), 0.62, 0.95)
	return Color(lerpf(1.0, tint.x, 0.45) * strength, lerpf(1.0, tint.y, 0.45) * strength, lerpf(1.0, tint.z, 0.45) * strength)


## What Careers.next has to be for this choice.
func result() -> Dictionary:
	if career == RANDOM:
		return anybody()
	return {chosen = career, woman = is_woman, look = look.duplicate(), seed = randi_range(1, 999999)}


static func anybody() -> Dictionary:
	var id: String = Careers.PLAYED.pick_random()
	var one: Dictionary = Careers.ALL[id]
	return {chosen = id, woman = randf() < 0.5, look = {top = one.tops.pick_random()}, seed = randi_range(1, 999999)}


func point(at: Vector2) -> void:
	_pointer = at
	for i in rows().size():
		if box(i).has_point(at) and chosen != i:
			chosen = i
			queue_redraw()


func click(at: Vector2) -> void:
	point(at)
	if box(chosen).has_point(at):
		var row: String = rows()[chosen]
		if row in ["body", "top"]:
			_change(row, -1 if at.x < box(chosen).position.x + 46.0 else 1)
		else:
			_press(row)


func key(code: Key, echo: bool) -> void:
	var row: String = rows()[chosen]
	var listed := chosen <= Careers.PLAYED.size()
	match code:
		KEY_UP, KEY_W: _step(-1)
		KEY_DOWN, KEY_S: _step(1)
		KEY_LEFT, KEY_A:
			if row in ["body", "top"]:
				_change(row, -1)
			elif not listed:
				chosen = rows().find(career)
		KEY_RIGHT, KEY_D:
			if row in ["body", "top"]:
				_change(row, 1)
			elif listed:
				chosen = Careers.PLAYED.size() + 1
		KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE:
			if echo:
				return
			if listed:
				chosen = rows().find("start")
			else:
				_press(row)
		KEY_ESCAPE:
			if echo:
				return
			if listed:
				left.emit()
			else:
				chosen = rows().find(career)
	queue_redraw()


## Up and down stay within the column. In the list the picture goes along.
func _step(by: int) -> void:
	var listed := Careers.PLAYED.size() + 1
	if chosen < listed:
		chosen = posmod(chosen + by, listed)
		pick(rows()[chosen])
	else:
		chosen = listed + posmod(chosen - listed + by, options().size())


func _press(row: String) -> void:
	match row:
		"start": started.emit()
		"back": left.emit()
		_: pick(row)


func _change(row: String, by: int) -> void:
	var one: Dictionary = Careers.ALL[career]
	match row:
		"body": is_woman = not is_woman
		"top": look.top = _next(one.tops, look.get("top", one.tops[0]), by)
	_dress()


func _next(all: Array, now: String, by: int) -> String:
	return all[posmod(all.find(now) + by, all.size())]


func _says(row: String) -> String:
	var one: Dictionary = Careers.ALL[career]
	match row:
		"body": return "Woman" if is_woman else "Man"
		"top": return Item.new(look.get("top", one.tops[0])).title()
	return ""


func _draw() -> void:
	_write(LIST + Vector2(0, -12), "Who were you?", BagScreen.INK)
	for i in rows().size():
		var row: String = rows()[i]
		var at := box(i)
		if row == career:
			draw_rect(at, Color(BagScreen.LINE, 0.25))
		if i == chosen:
			draw_rect(at, Color(BagScreen.LINE, 0.45))
			draw_rect(Rect2(at.position, Vector2(2, at.size.y)), BagScreen.INK)
		var colour := BagScreen.INK if i == chosen or row == career else BagScreen.DIM
		if LABELS.has(row):
			_write(at.position + Vector2(8, 10), LABELS[row], colour)
			var says := _says(row) if career != RANDOM else ""
			if says:
				_write(at.position + Vector2(36, 10), "<", BagScreen.DIM)
				_write(at.position + Vector2(46, 10), says, BagScreen.INK)
				_write(at.position + Vector2(at.size.x - 9, 10), ">", BagScreen.DIM)
		else:
			_write(at.position + Vector2(8, 11), Careers.ALL[row].name if row != RANDOM else "Random", colour)
	_draw_flat()
	if note:
		_wrap(Vector2(OPTIONS.x + 8, box(rows().size() - 1).end.y + 14), note, BagScreen.DIM, OPTION.x - 8)
	if career == RANDOM:
		_write(TEXT, "Anybody", BagScreen.INK)
		_wrap(TEXT + Vector2(0, 14), "Somebody who lives here. You see who it is when you wake up.", BagScreen.DIM, TEXT_WIDE)
		return
	var one: Dictionary = Careers.ALL[career]
	_write(TEXT, "%s %s,  %s" % [Careers.first_name(career, is_woman), one.surname, one.name.to_lower()], BagScreen.INK)
	var y := TEXT.y + 13.0
	y = _wrap(Vector2(TEXT.x, y), one.story.replace("\n", " "), BagScreen.DIM, TEXT_WIDE) + 4.0
	y = _wrap(Vector2(TEXT.x, y), one.special, BagScreen.INK, TEXT_WIDE) + 4.0
	for i in one.good.size():
		_write(Vector2(TEXT.x, y + i * 11.0), "+ " + one.good[i], GOOD)
	for i in one.bad.size():
		_write(Vector2(TEXT.x + 178.0, y + i * 11.0), "- " + one.bad[i], BAD)
	Stats.draw(self, STATS, one.stats, BagScreen.INK, BagScreen.DIM)
	_draw_things()


func _draw_flat() -> void:
	if _flat:
		draw_texture_rect_region(_flat, FLAT, Rect2(Vector2(0, CUT), FLAT.size))
	else:
		draw_rect(FLAT, Color(0.03, 0.035, 0.045))
	var frame := Vector2(Wardrobe.FRAME)
	var stands := FLAT.position + Vector2(STANDS.get(career, 237), FEET)
	for i in 3: # the shadow they throw on the floor
		draw_rect(Rect2(stands + Vector2(-17 + i * 4, -2 + i), Vector2(34 - i * 8, 5 - i * 2)), Color(0, 0, 0, 0.16))
	draw_texture(_person, (stands - Vector2(frame.x / 2.0, frame.y - 5.0)).round(), _light if _flat else Color(0.17, 0.19, 0.23))
	if not _flat:
		_write(stands + Vector2(-9, -48), "?", BagScreen.DIM, 30)
	draw_rect(FLAT, BagScreen.LINE, false, 1.0)


## What they have with them besides clothes, on the lowest line, with its names above, in as many lines as they need.
func _draw_things() -> void:
	var x := TEXT.x
	var names := PackedStringArray()
	var wide := 0.0
	for item in _icons:
		wide += item.icon().get_width()
	var gap := clampf(floorf((THINGS_WIDE - wide) / maxf(1.0, _icons.size() - 1)), 0.0, 12.0)
	for item in _icons:
		var icon := item.icon()
		var called := item.title() if names.is_empty() else item.title().to_lower()
		if not names.has(called) and names.find(called.capitalize()) < 0:
			names.append(called)
		draw_texture(icon, Vector2(x, roundf(329.0 - icon.get_height() / 2.0)))
		x += icon.get_width() + gap
	var lines := [""]
	for i in names.size():
		var word := names[i] + ("," if i < names.size() - 1 else "")
		var longer: String = (lines[-1] + " " + word).strip_edges()
		if BagScreen.FONT.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x > TEXT_WIDE:
			lines.append(word)
		else:
			lines[-1] = longer
	for i in lines.size(): # they grow upwards, away from the pictures
		_write(Vector2(TEXT.x, 293 - 11 * (lines.size() - 1 - i)), lines[i], BagScreen.DIM)


## Returns where the next line goes.
func _wrap(at: Vector2, what: String, colour: Color, wide: float) -> float:
	var line := ""
	for word in what.split(" ", false):
		if BagScreen.FONT.get_string_size(line + word, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x > wide:
			_write(at, line, colour)
			at.y += 11.0
			line = ""
		line += word + " "
	_write(at, line, colour)
	return at.y + 11.0


func _write(at: Vector2, what: String, colour: Color, tall := 10) -> void:
	draw_string(BagScreen.FONT, at + Vector2.ONE * tall / 10.0, what, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, Color(0, 0, 0, 0.6))
	draw_string(BagScreen.FONT, at, what, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, colour)
