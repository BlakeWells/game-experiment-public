class_name Pamphlets
extends RefCounted
## The Navy's leaflets (`game.pamphlets`): a helicopter flies low over the building and drops them, see PamphletEvent. They come
## down on the roof, on the fire escape and on balconies. Whoever lives behind such a balcony and is at home brings theirs in some
## time later. Several stick to one balcony, so some of them hang one up in the hall beside their front door, for everybody else.
##
## All balconies are one place in the game, so what lies on each is only kept here until somebody steps out there.

## How many of the balconies and of the landings of the fire escape get one, each time.
const BALCONIES := 0.45
const LANDINGS := 0.6
const ON_ROOF := 2
## Game hours until somebody who is at home has seen it and brought it in, about.
const BROUGHT_IN := Vector2(0.3, 3.0)
## How many of those hang one up in the hall.
const HANG_UP := 0.5
## Seconds between two looks at who is at home.
const EVERY := 2.0
## Seconds that the paper comes down, and that the helicopter can be heard.
const FALLS := 75.0
const PASSES := 24.0
## How loud it is outside, behind a window, and anywhere else.
const LOUD := [1.0, 0.55, 0.22]
## Things that somebody wants to use there have to lie this far from it.
const FREE := 34.0
const ON_BALCONY := 340.0

## [{place, spot, on, at}]: `place` is a flat, the roof or a landing, `spot` 0 to 1 says where in it. `on` is "balcony", "inside",
## "ground" or "wall", and there `x` is the exact spot. On a balcony `at` is the hour from which somebody at home has seen it.
var all: Array = []
## Since the last drop, in seconds.
var since := INF
var _wait := 0.0
var _game: Game


func _init(game: Game) -> void:
	_game = game


func drop() -> void:
	since = 0.0
	for i in ON_ROOF:
		_lay("roof", "ground")
	for window: Array in Building.WINDOWS:
		if randf() < LANDINGS:
			_lay(window[2], "ground")
	for room: String in Building.ROOMS:
		if Building.BELOW.has(room) or Building.BELOW.values().has(room):
			if not _has_one(room) and (room == Flats.HOME or randf() < BALCONIES):
				_lay(room, "balcony")


func _has_one(room: String) -> bool:
	return all.any(func(one: Dictionary) -> bool: return one.place == room)


func _lay(room: String, on: String) -> void:
	if not Flats.exists(Building.place(room)):
		return
	var one := {place = room, spot = randf(), on = on, at = _game.traces.now() + randf_range(BROUGHT_IN.x, BROUGHT_IN.y)}
	all.append(one)
	if on != "balcony" and _game.is_loaded(Building.place(room)):
		_show(_game.place_called(Building.place(room)), one)


func on_balcony(room: String) -> Dictionary:
	for one: Dictionary in all:
		if one.place == room and one.on == "balcony":
			return one
	return {}


## The survivor picks it up from the floor of the balcony, reads it and puts it back.
func read_on_balcony() -> void:
	for node in _game.level.get_children():
		if node is Pamphlet and node.visible:
			node.read(_game)


## The helicopter flies on while somebody else is watched. Otherwise it would only pass once the view is back.
func pass_by(delta: float) -> void:
	if since < FALLS:
		since += delta


## Several times a second, from Game.
func run(delta: float) -> void:
	pass_by(delta)
	if since < FALLS:
		if _game.level.outdoors and not _game.level.has_node("FallingPaper"):
			var paper := FallingPaper.new()
			paper.name = "FallingPaper"
			paper.left = FALLS - since
			_game.level.add_child(paper)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	bring_in()


## Whoever is at home and awake finds what lies on their balcony. Not before the eyes of the survivor.
func bring_in() -> void:
	var hung := []
	for one: Dictionary in all:
		if one.on != "balcony" or _game.traces.now() < one.at or _game.level.scene_file_path == Building.place(one.place):
			continue
		if _game.level.scene_file_path == Game.BALCONY and _game.balcony_of == one.place:
			continue
		if _is_somebody_in(one.place):
			one.on = "inside"
			if _game.is_loaded(Building.place(one.place)):
				_show(_game.place_called(Building.place(one.place)), one)
			if randf() < HANG_UP:
				_hang_up(one.place, hung)
	all.append_array(hung)


func _hang_up(room: String, hung: Array) -> void:
	var at := LeftNotes.beside_door(room)
	var x: float = at[1]
	while (all + hung + _game.left_notes.all).any(func(one: Dictionary) -> bool: return Building.short(one.place) == Building.short(at[0]) and one.has("x") and absf(one.x - x) < 14.0):
		x -= 14.0
	var one := {place = Building.short(at[0]), spot = 0.0, on = "wall", at = _game.traces.now(), x = x}
	hung.append(one)
	if _game.is_loaded(at[0]):
		_show(_game.place_called(at[0]), one)


func _is_somebody_in(room: String) -> bool:
	return _game.alife.alive().any(func(who: Folk) -> bool:
		return who.place == Building.place(room) and _game.alife.band_of(who) != null and _game.alife.band_of(who).home == room and who.does != Soldier.Does.SLEEPS)


## How well the helicopter can be heard where the survivor is, 0 to 1.
func nearness() -> float:
	if since >= PASSES:
		return 0.0
	var here := _game.level
	return sin(since / PASSES * PI) * LOUD[0 if here.outdoors else (1 if Building.is_apartment(Building.short(here.scene_file_path)) else 2)]


## Call for a place that was just made, after a save has filled it in.
func fit_out(level: Level, place: String) -> void:
	for one: Dictionary in all:
		if one.on != "balcony" and Building.place(one.place) == place:
			_show(level, one)


## Call when the view is on another balcony.
func dress_balcony(level: Level) -> void:
	var paper := level.get_node_or_null("Pamphlet") as Pamphlet
	if paper == null:
		paper = Pamphlet.new()
		paper.name = "Pamphlet"
		paper.position = Vector2(ON_BALCONY, 316)
		paper.reach = 0.0 # it has its own key there
		level.add_child(paper)
	paper.visible = not on_balcony(_game.balcony_of).is_empty()


func _show(level: Level, one: Dictionary) -> void:
	var x := lerpf(level.walk_from + 30.0, level.walk_to - 30.0, one.spot)
	if one.on == "inside":
		var door := level.get_node_or_null("BalconyDoor") as Node2D
		if door == null:
			return
		x = door.position.x + lerpf(-90.0, 90.0, one.spot)
	var paper := Pamphlet.new()
	paper.set_meta("dropped", one)
	if one.on == "wall":
		paper.pinned = true
		paper.position = Vector2(one.x, LeftNotes.HIGH)
		level.add_child(paper)
		return
	x = _free_spot(level, clampf(x, level.walk_from + 12.0, level.walk_to - 12.0))
	paper.position = Vector2(x, Stash.FLOOR - level.height_at(x) - 6.0)
	level.add_child(paper)


## The nearest one where nothing else is in the way.
func _free_spot(level: Level, x: float) -> float:
	for step in 12:
		for side: float in [1.0, -1.0]:
			var there := x + side * step * 14.0
			if there > level.walk_from and there < level.walk_to and not level.get_children().any(func(node: Node) -> bool: return node is Interactable and node.reach > 0.0 and absf(node.position.x - there) < FREE):
				return there
	return x


func to_save() -> Dictionary:
	return {all = all.duplicate(true), since = since if since < FALLS else -1.0}


## The places that were visited are there already by then.
func from_save(kept: Dictionary) -> void:
	for one: Dictionary in all:
		if _game.is_loaded(Building.place(one.place)):
			for node in _game.place_called(Building.place(one.place)).get_children():
				if node is Pamphlet and node.has_meta("dropped"):
					node.free()
	all = kept.get("all", []).duplicate(true)
	since = kept.get("since", -1.0)
	since = since if since >= 0.0 else INF
	for one: Dictionary in all:
		if one.on != "balcony" and _game.is_loaded(Building.place(one.place)):
			_show(_game.place_called(Building.place(one.place)), one)


## Sheets that come down slowly and sway, some nearer than others.
class FallingPaper extends Node2D:
	const MANY := 34
	const HIGH := 330.0

	var left := 10.0
	var _time := 0.0

	func _init() -> void:
		visibility_layer = PixelRenderer.ART

	func _process(delta: float) -> void:
		_time += delta
		left -= delta
		if left <= 0.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var wide: float = (get_parent() as Level).width
		var many := roundi(MANY * maxf(1.0, wide / 900.0))
		for i in many:
			var dice := fmod(sin(i * 12.9898) * 43758.5453, 1.0)
			dice = absf(dice)
			var near := 0.45 + 0.55 * fmod(dice * 7.0, 1.0)
			var fallen := (_time + dice * 11.0) * 34.0 * near
			if fallen < HIGH * dice * 0.4 or left < 6.0 and dice > left / 6.0: # they begin and end one by one
				continue
			var y := fmod(fallen, HIGH)
			var sway := sin(_time * (0.9 + dice) + i)
			var x := fposmod(i * 197.3 + dice * 60.0 + _time * 7.0, wide) + sway * 13.0
			var broad := roundf(lerpf(2.0, 7.0, near) * (0.35 + 0.65 * absf(cos(_time * (0.9 + dice) + i))))
			var tall := maxf(1.0, roundf(near * 3.0))
			var color := Pamphlet.PAPER_COLOR.darkened(0.45 * (1.0 - near))
			draw_rect(Rect2(roundf(x), roundf(y), broad, tall), color)
			if broad > 4.0:
				draw_rect(Rect2(roundf(x), roundf(y), 2, tall), Pamphlet.NAVY.lightened(0.15))
