class_name Spectator
extends Control
## For testing: follows the mimic or anybody else who lives wherever they go. Alt and 0 or the right arrow goes to the next
## one, the left arrow back, Tab shows and hides the panels, 1 to 9 go to a page of them, N switches night vision, Escape ends it.
## The left panel is about whoever is watched, the right one about what happens around them: see WatchPages for what stands on
## them and WatchDock for how it is drawn. What is said shows above the heads of whoever says it, whatever else is open.
## The column at the very left lists everybody: a click or the up and down arrows go to them, L puts it away, S the left panel and R the right one, or the arrow in the corner of each. Space stops time, so
## that everybody can be read at one moment, and U makes everything twice as fast. The page NPCs of the test console opens this screen.
## The survivor stays where they are and nothing happens to their needs, but the mimic can still find them. Then this ends.

const FONT := preload("res://art/pixel_font.fnt")
const COLOR := Color("b9d69a")
const EVERYTHING := Vector4(-99999.0, -99998.0, 99998.0, 99999.0)

## IN_THE_DARK is only where there is no light.
enum Goggles {IN_THE_DARK, ON, OFF}

const LEFT := [["Now", 1], ["Memory", 2], ["Diary", 3], ["Group", 9]]
const RIGHT := [["Dialog", 4], ["Events", 5], ["Ties", 6], ["Graphs", 7], ["House", 8]]
## How wide the panels are, with so much more on wide windows, and how much always stays free around whoever is watched.
const LIST_WIDE := 126.0
const LEFT_WIDE := Vector2(170.0, 260.0)
const RIGHT_WIDE := Vector2(236.0, 330.0)
const FREE := 110.0
const GAP := 3.0
## What is left of a panel that is put away.
const HANDLE := Vector2(20.0, 14.0)
const HANDLES := {"list": "L >", "left": "S >", "right": "< R"}
const TOP := 34.0
## Words above a head: how wide, for how many seconds at least, and how high above the floor they begin.
const SAYS_WIDE := 150.0
const SAYS_FOR := 3.5
const SAYS_LETTER := 0.06
const HEAD := 82.0
## So many frames the game goes on when time stands still and somebody else is watched, to show their place.
const CATCHES_UP := 5

## 0 for nobody, 1 for the mimic, then the soldiers, then the people of the map, then the refugees, then the converts, then the parasites.
var whom := 0
## Kept for the next time somebody is watched.
var goggles := Goggles.IN_THE_DARK
## Time stands still while somebody is watched.
var holds := false
## The panels are shown. Kept for the next time.
var shows := true
## Whoever is watched, except for the mimic: the others move up when one dies.
var _one: Node2D
## Both panels and the list, and whichever the keys switched off.
var left: WatchDock
var right: WatchDock
var list: WatchList
var pages: WatchPages
var _hides := {}
## Where to click for a panel that is put away, by its name.
var _handles := {}
## What belongs to the survivor and comes back afterwards.
var _put_away: Array[CanvasItem] = []
## Whoever was watched last, for the next time.
var _last: Object
var _catches_up := 0
var _card := BehaviorCard.new()
var _pointer := Vector2(-1, -1)
var _game: Game
var _shown := ""


func setup(game: Game) -> void:
	_game = game
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	visible = false
	process_mode = PROCESS_MODE_ALWAYS # people can be read while time stands still
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pages = WatchPages.new(game)
	left = WatchDock.new(LEFT, "Now", pages.fill)
	right = WatchDock.new(RIGHT, "Dialog", pages.fill)
	list = WatchList.new(game)
	left.puts_away = turn_away.bind("left")
	right.puts_away = turn_away.bind("right")
	right.is_right = true
	list.puts_away = turn_away.bind("list")
	for one: Control in [left, right, list]:
		one.visible = false
		add_child(one)


## The soldiers first, then everybody else, always in the same order.
func _people() -> Array[Person]:
	var all: Array[Person] = []
	all.append_array(_game.squad.everybody())
	all.append_array(_game.alife.people)
	all.append_array(_game.squad.guests.all)
	return all


func is_on() -> bool:
	return whom > 0


## The place that is shown now.
func place() -> String:
	return _shown if is_on() else _game.level.scene_file_path


## The next one, or with -1 the one before. After the last one it ends.
func next(by := 1) -> void:
	var many := of_parasite(_game.parasites.alive().size())
	for i in many:
		whom = posmod(whom + by, many)
		_pick()
		if whom == 0 or _where() != "":
			break
	if whom == 0:
		stop()
		return
	_begin()


## Watches whoever was watched last, or the first of all, with the list beside them. False when nobody is there.
func open_list() -> bool:
	shows = true
	_hides.erase("list")
	if is_on():
		return true
	var all := Behavior.everybody(_game)
	if all.is_empty():
		return false
	return follow(_last if is_instance_valid(_last) and _last in all else all[0])


## The one below in the list, or with -1 above. After the last comes the first.
func step(by: int) -> void:
	var all := list.in_order()
	if all:
		follow(all[posmod(all.find(watched()) + by, all.size())])


## Watches the first of them, if it is not one of them already, with the page about their group open.
func show_group(view: Dictionary) -> void:
	if not watched() in view.people:
		follow(view.people[0])
	shows = true
	_hides.erase("left")
	left.turn_to("Group")


## Time stands still or goes on.
func hold(yes: bool) -> void:
	holds = yes
	_catches_up = 0
	if not yes and not _game.console.is_open() and not _game.menu.visible:
		get_tree().paused = false


## While time stands still the game does not call `run`.
func _process(_delta: float) -> void:
	if not is_on():
		return
	if holds and not _game.console.is_open() and not _game.menu.visible:
		get_tree().paused = _catches_up == 0
		_catches_up = maxi(0, _catches_up - 1)
	if get_tree().paused:
		_show_docks()
		queue_redraw()


## False when that one is not in the building.
func watch(who: int) -> bool:
	var before := whom
	whom = who
	_pick()
	if _where() == "":
		whom = before
		_pick()
		return false
	_begin()
	return true


## The same for somebody one has at hand: the mimic, a Person or a Parasite.
func follow(who: Object) -> bool:
	if who is Mimic:
		return watch(1)
	if who is Parasite:
		return who.is_out() and watch(of_parasite(_game.parasites.alive().find(who)))
	var i := _people().find(who)
	if i >= 0:
		return watch(i + 2)
	i = _game.converts.alive().find(who)
	return i >= 0 and watch(of_convert(i))


## Whoever is watched, the mimic, a Person or a Parasite, or null.
func watched() -> Object:
	return _game.mimic if whom == 1 else _one


## The number of the first convert, the second, and so on.
func of_convert(i: int) -> int:
	return _people().size() + 2 + i


func of_parasite(i: int) -> int:
	return of_convert(_game.converts.alive().size()) + i


func _pick() -> void:
	var all: Array = _people() + _game.converts.alive() + _game.parasites.alive()
	_one = all[whom - 2] if whom >= 2 and whom - 2 < all.size() else null


## Their number may have changed since the last frame.
func _find_again() -> void:
	if _one == null:
		return
	if _one is Parasite:
		whom = of_parasite(_game.parasites.alive().find(_one))
		return
	var i := _people().find(_one)
	whom = i + 2 if i >= 0 else of_convert(_game.converts.alive().find(_one))


func has_goggles_on() -> bool:
	return goggles == Goggles.ON or goggles == Goggles.IN_THE_DARK and _game.squad.is_dark(place())


## On or off from now on, in light and dark.
func switch_goggles() -> void:
	goggles = Goggles.OFF if has_goggles_on() else Goggles.ON


func _begin() -> void:
	visible = true
	_last = watched()
	_catches_up = CATCHES_UP
	_game.survivor.visible = false
	_game.survivor.direction = 0.0
	_game.flashlight.on = false
	for one: CanvasItem in [_game.status, _game.watch_face, _game.noise_meter, _game.place_label, _game.power_bar]: # all about the survivor
		if one.visible:
			one.visible = false
			_put_away.append(one)


func stop() -> void:
	if holds:
		hold(false)
	for one in _put_away:
		one.visible = true
	_put_away.clear()
	whom = 0
	_one = null
	visible = false
	_game.survivor.visible = true
	if _shown != "" and _shown != _game.level.scene_file_path:
		_swap(_game.level.scene_file_path)
	_shown = ""
	_game.screen.see_in_the_dark(0.0)
	_game.screen.watched = NAN
	_game.screen.beside = 0.0
	_game.screen.beyond = Vector2.ZERO


func _where() -> String:
	if whom == 1:
		return _game.mimic.place if _game.mimic.state != Mimic.State.AWAY else ""
	return _one.place if _one and _one.is_out() else ""


func _x() -> float:
	return _game.mimic.x if whom == 1 else _one.x


func _swap(to: String) -> void:
	var before := _game.place_called(_shown if _shown != "" else _game.level.scene_file_path)
	if before.get_parent():
		before.get_parent().remove_child(before)
	var level := _game.place_called(to)
	_game.world.add_child(level)
	_game.world.move_child(level, 0)
	_game._mind_power()
	_game.screen.use_level(level)
	_shown = to


## The place in the picture.
func shown_place() -> String:
	return _shown


## In place of everything that the game does for the survivor in a frame.
func run(delta: float) -> void:
	if _game.is_seized() or _where() == "":
		stop()
		return
	_find_again()
	var to := _where()
	if _shown != to:
		if _shown == "" and to == _game.level.scene_file_path:
			_shown = to
		else:
			_swap(to)
	_game.screen.watched = _x()
	_make_space(delta)
	_game.screen.update(_game.clock, _game.place_called(to), _game.survivor, _game.flashlight, delta)
	_game.screen.limit_view(EVERYTHING)
	_game.screen.obscure(Vector2.ZERO, 0.0, 0.0) # this is for looking closely at it
	_game.screen.see_in_the_dark(1.0 if has_goggles_on() else 0.0)
	_game.foreground.show_near(_game.screen, _game.place_called(to), true, 0.0, delta)
	_game.label.visible = false
	for one: Node in get_tree().get_nodes_in_group("alive"): # out of the survivor's sight they are faded
		one.self_modulate.a = 1.0
	_game.sounds.update(_game, delta)
	scale = Vector2.ONE * BagScreen.zoom_for(get_viewport_rect().size)
	if _game._mimic_view.visible:
		_game._mimic_view.show_view(_game)
	if _game.soldier_view.visible:
		_game.soldier_view.show_view(_game)
	_show_docks()
	queue_redraw()


## What lies free between the panels is the middle of the picture, also at the ends of a room.
func _make_space(delta: float) -> void:
	var screen := _game.screen
	var wide := room().x
	var from := _left_end()
	var to := right.position.x if right.visible else wide
	var each := screen.view_size().x / wide
	var by := 1.0 if holds else 1.0 - exp(-delta * 8.0)
	screen.reach_out(0.0, delta)
	screen.beside = lerpf(screen.beside, (wide - from - to) / 2.0 * each, by)
	screen.beyond = screen.beyond.lerp(Vector2(from, wide - to) * each, by)


## Where the picture begins, right of the panels at the left.
func _left_end() -> float:
	var last: Control = left if left.visible else list
	return last.position.x + last.size.x if last.visible else 0.0


## In the measure of the font.
func room() -> Vector2:
	return (get_viewport_rect().size / scale.x).floor()


func _show_docks() -> void:
	if pages.who != watched():
		pages.who = watched()
		pages.picked = ""
		for dock: WatchDock in [left, right]:
			dock.scroll = 0.0
			dock.refresh()
	_pointer = get_local_mouse_position()
	_game.cursor.show_as(Cursor.Look.HAND, int(maxf(1.0, scale.x)))
	var all := room()
	var console := _game.console
	var can := shows and not console.is_open()
	list.visible = can and not _hides.has("list")
	left.visible = can and not _hides.has("left")
	right.visible = can and not _hides.has("right")
	var high := all.y - TOP - 4.0
	var from := 4.0
	_handles.clear()
	if can and not list.visible:
		_handles.list = Rect2(Vector2(from, TOP), HANDLE)
		from += HANDLE.x + GAP
	if list.visible:
		list.show_people(Rect2(from, TOP, LIST_WIDE, high), _pointer, watched())
		from += LIST_WIDE + GAP
	if can and not left.visible:
		_handles.left = Rect2(Vector2(from, TOP), HANDLE)
	if can and not right.visible:
		_handles.right = Rect2(Vector2(all.x - HANDLE.x - 4.0, TOP), HANDLE)
	var more := maxf(0.0, all.x - from - LEFT_WIDE.x - FREE - RIGHT_WIDE.x - 4.0)
	if left.visible:
		left.show_page(Rect2(from, TOP, minf(LEFT_WIDE.y, LEFT_WIDE.x + more * 0.4), high), _pointer)
	if right.visible:
		var wide := minf(RIGHT_WIDE.y, RIGHT_WIDE.x + more * 0.6)
		right.show_page(Rect2(all.x - wide - 4.0, TOP, wide, high), _pointer)


## Puts one panel away or brings it back: list, left or right. The others stay.
func turn_away(which: String) -> void:
	if shows and not _hides.has(which):
		_hides[which] = true
	else:
		shows = true
		_hides.erase(which)


## The page that has this number, or away with its panel when that page is open.
func _turn_page(number: int) -> void:
	for side: Array in [["left", left, LEFT], ["right", right, RIGHT]]:
		for one: Array in side[2]:
			if one[1] != number:
				continue
			if shows and not _hides.has(side[0]) and side[1].page == one[0]:
				_hides[side[0]] = true
			else:
				shows = true
				_hides.erase(side[0])
				side[1].turn_to(one[0])


## The mouse works the panels, and a click on somebody in the picture watches them. The room itself takes no clicks now.
func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if event is InputEventKey and is_on() and get_tree().paused and not _game.console.is_open() and not _game.menu.visible: # the game hears no keys now
		if event.pressed and not event.is_echo() and event.physical_keycode != KEY_QUOTELEFT and press(event.physical_keycode):
			get_viewport().set_input_as_handled()
		return
	if click == null or not is_on() or _game.console._is_on_it() or _game.menu.visible:
		return
	get_viewport().set_input_as_handled()
	if not click.pressed:
		return
	var at := click.position / scale.x
	for dock: Control in [list, left, right]:
		if dock.visible and Rect2(dock.position, dock.size).has_point(at):
			match click.button_index:
				MOUSE_BUTTON_LEFT: dock.press(at - dock.position)
				MOUSE_BUTTON_WHEEL_DOWN: dock.roll(1.0)
				MOUSE_BUTTON_WHEEL_UP: dock.roll(-1.0)
			return
	if click.button_index != MOUSE_BUTTON_LEFT:
		return
	for i in 2:
		if _arrow(i).has_point(at):
			next(-1 if i == 0 else 1)
			return
	for which: String in _handles:
		if _handles[which].has_point(at):
			turn_away(which)
			return
	if _hold_button().has_point(at):
		hold(not holds)
		return
	if _speed_button().has_point(at):
		_game.speed.switch()
		return
	var best: Object
	var least := 20.0
	for who: Object in Behavior.everybody(_game):
		if who.place == _shown and who != watched() and absf(_at(who.x).x - at.x) < least and absf(at.y - _at(who.x).y + HEAD / 2.0) < HEAD:
			least = absf(_at(who.x).x - at.x)
			best = who
	if best:
		follow(best)


## Where the floor below that spot is, in the measure of the font.
func _at(x: float) -> Vector2:
	return _game.screen.to_screen(Vector2(x, _game.bullets.feet_at(_shown, x))) / scale.x


## True when that key means something while somebody is watched.
func press(key: Key) -> bool:
	match key:
		KEY_ESCAPE: stop()
		KEY_N: switch_goggles()
		KEY_TAB: shows = not shows
		KEY_RIGHT: next()
		KEY_LEFT: next(-1)
		KEY_DOWN: step(1)
		KEY_UP: step(-1)
		KEY_SPACE: hold(not holds)
		KEY_U: _game.speed.switch()
		KEY_L: turn_away("list")
		KEY_S: turn_away("left")
		KEY_R: turn_away("right")
		_:
			if key < KEY_1 or key > KEY_9:
				return false
			_turn_page(key - KEY_1 + 1)
	return true


## The buttons for the one before and the next.
func _arrow(which: int) -> Rect2:
	return Rect2(62.0 + which * 16.0, 4, 14, 14)


func _clock() -> String:
	return "Day %d, %02d:%02d" % [_game.clock.day, int(_game.clock.hour), int(fmod(_game.clock.hour, 1.0) * 60.0)]


## Stops time, left of the clock.
func _hold_button() -> Rect2:
	var wide := Words.width("Stop time") + 8.0
	return Rect2(room().x - 16.0 - Words.width(_clock()) - wide, 4, wide, 13)


## How fast the game goes, left of that one.
func _speed_button() -> Rect2:
	return Rect2(_hold_button().position.x - 32.0, 4, 28, 13)


func _draw() -> void:
	if not is_on():
		return
	_draw_said()
	if _game.console.is_open():
		_write(Vector2(8, _game.console.lines_from()), "Watching %s" % Behavior.name_of(watched()))
		return
	var all := room()
	draw_rect(Rect2(58, 2, all.x - 62.0, TOP - 4.0), Color(BagScreen.FILL, 0.88))
	draw_rect(Rect2(58, 2, all.x - 62.0, TOP - 4.0), BagScreen.LINE, false, 1.0)
	for i in 2:
		draw_rect(_arrow(i), Color(BagScreen.LINE, 0.75 if _arrow(i).has_point(_pointer) else 0.35))
		_write(_arrow(i).position + Vector2(5, 10), "<" if i == 0 else ">", BagScreen.INK)
	for which: String in _handles:
		var box: Rect2 = _handles[which]
		draw_rect(box, Color(BagScreen.FILL, 0.88))
		draw_rect(box, Color(BagScreen.LINE, 0.75 if box.has_point(_pointer) else 0.35))
		_write(Vector2(roundf(box.get_center().x - Words.width(HANDLES[which]) / 2.0), box.position.y + 10.0), HANDLES[which], BagScreen.INK)
	var told := _card.about(_game, watched())
	var keys := "1-9 pages  Hide: L list  S stats  R right  Tab all  N night vision  Esc back"
	var clock := _clock()
	_write(Vector2(all.x - 10.0 - Words.width(clock), 14), clock, WatchDock.WARN if holds else BagScreen.INK)
	var button := _hold_button()
	draw_rect(button, Color(BagScreen.LINE, 0.75 if holds or button.has_point(_pointer) else 0.35))
	var says := "Go on" if holds else "Stop time"
	_write(Vector2(roundf(button.get_center().x - Words.width(says) / 2.0), 14), says, WatchDock.WARN if holds else BagScreen.INK)
	var quick := _speed_button()
	var speed := _game.speed
	draw_rect(quick, Color(BagScreen.LINE, 0.75 if speed.is_fast or quick.has_point(_pointer) else 0.35))
	_write(Vector2(roundf(quick.get_center().x - Words.width(speed.words()) / 2.0), 14), speed.words(), WatchDock.WARN if speed.is_fast else BagScreen.INK)
	var ends := quick.position.x
	_write(Vector2(all.x - 10.0 - Words.width(keys), 26), keys, BagScreen.DIM)
	var x := 98.0
	_write(Vector2(x, 14), told.name, BagScreen.INK)
	x += Words.width(told.name) + 6.0
	var alive := Behavior.everybody(_game)
	_write(Vector2(x, 14), WatchDock.short("Floor %d, %s, %s, %d of %d" % [_game.building.called_floor(_shown), told.kind, Behavior._place(_game, _shown), alive.find(watched()) + 1, alive.size()], ends - x - 6.0), BagScreen.DIM)
	_write(Vector2(64, 26), WatchDock.short(told.doing, all.x - 84.0 - Words.width(keys)), COLOR)


## Above everybody who said something just now, the newest words of each. They never lie on a panel or on each other.
func _draw_said() -> void:
	var now := _game.records.seconds()
	var from := 4.0 + _left_end()
	var to := (right.position.x if right.visible else room().x) - 4.0
	var boxes: Array[Rect2] = []
	var seen := {}
	var said := _game.records.said
	for i in range(said.size() - 1, maxi(-1, said.size() - 30), -1):
		var one: Dictionary = said[i]
		if now - one.t > SAYS_FOR + one.words.length() * SAYS_LETTER or one.place != _shown or seen.has(one.name):
			continue
		seen[one.name] = true
		var who := _game.alife.who_is(one.who) if one.who else null
		var at := _at(Alife.x_of(who) if who and _game.alife.place_of(who) == _shown else one.x)
		var lines := Words.wrap(one.words, minf(SAYS_WIDE, to - from) - 8.0)
		var wide: float = Array(lines).map(Words.width).max()
		wide = maxf(wide, Words.width(one.name)) + 9.0
		var tall := 14.0 + lines.size() * 11.0
		var box := Rect2(roundf(clampf(at.x - wide / 2.0, from, maxf(from, to - wide))), roundf(maxf(TOP + 4.0, at.y - HEAD - 6.0 - tall)), wide, tall)
		var again := true
		while again: # older words go up
			again = false
			for other in boxes:
				if other.grow(1.0).intersects(box):
					box.position.y = other.position.y - tall - 3.0
					again = true
		if box.position.y < TOP:
			continue
		boxes.append(box)
		draw_rect(box, Color(BagScreen.FILL, 0.86))
		draw_rect(Rect2(box.position, Vector2(2, tall)), one.color)
		draw_string(FONT, box.position + Vector2(6, 10), one.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, one.color)
		for k in lines.size():
			draw_string(FONT, box.position + Vector2(6, 21.0 + k * 11.0), lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, BagScreen.INK)
		if at.x > from and at.x < to and box.end.y < at.y - HEAD + 12.0:
			Speech.mark(self, Vector2(clampf(at.x, box.position.x + 3.0, box.end.x - 3.0), box.end.y + 5.0).floor(), one.color)


func _write(at: Vector2, words: String, color := COLOR) -> void:
	draw_string(FONT, at + Vector2.ONE, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.BLACK)
	draw_string(FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
