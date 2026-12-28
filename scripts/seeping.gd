class_name Seeping
extends RefCounted
## Blood that comes through the ceiling below somebody who bled to death: a stain that grows, drops, and what they leave on the
## floor or on the furniture they hit. It goes on until the body is moved, put in a bag or gets up, or has been dead for a day.
## Then the stain dries, and stays.
##
## Everything here follows from the hours in `all`, so rooms that nobody is in cost nothing. Only the place that is shown moves,
## see Below.

## Hours until it is through the floor, and until the stain is as large as it gets.
const SOAKS := 0.5
const GROWS := 3.0
## So long after the first of the stain the first drop falls.
const FIRST_DROP := 0.1
## Nobody bleeds any longer than this after their death.
const DAY := 24.0
## Seconds from drop to drop, at first and at the end.
const EVERY := Vector2(1.7, 4.8)
## Hours until the puddle is as large as it gets.
const FILLS := 8.0
const WIDEST := 25.0
## Whoever bleeds there can still take this long to die.
const WAITS := 9.0
## So far from the blood lies the body it is from, and so far it can be shoved before nothing comes through any more.
const NEAR := 90.0
const MOVED := 20.0
## Hours between two looks at the bodies.
const LOOKS := 0.05
const MOST := 4
## What a drop does not stop at.
const NOT_ON := ["door", "elevator", "lift_door", "curtain"]

## One for each body: {above, bled_at, bled, id, lies, died, from, until, place, x, floor}. `id` is "" until somebody lies dead
## there, `lies` is where, `died` when, `from` and `until` are the hours in which it drips (until is -1 while it does), `place` and `x` are
## where it comes through, and `floor` is the hour of the first drop on the floor there, or -1.
var all: Array = []
var _looked := -INF
var _here := ""
var _shown := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- where to ------------------------------------------------------------------------------------------------------

## What lies right below a spot: [place, x], or [] where nothing would come through to anybody.
func below(place: String, x: float) -> Array:
	var building := _game.building
	var above := Building.short(place)
	var to := _room_below(above)
	if to == "" or not Flats.exists(Building.place(to)):
		return []
	var there := Building.place(to)
	return [there, clampf(roundf(x * building.width(there) / building.width(place)), 40.0, building.width(there) - 40.0)]


func _room_below(above: String) -> String:
	if Building.UPSTAIRS.has(above):
		return Building.UPSTAIRS[above][0]
	for number: int in Building.HALLS:
		var side: int = Building.HALLS[number].find(above)
		if side >= 0:
			return _hall_below(number, above)
	if not Building.ROOMS.has(above):
		return ""
	var number: String = Building.ROOMS[above][0]
	if number.is_valid_int():
		for short: String in Building.ROOMS:
			if Building.ROOMS[short][0] == str(number.to_int() - 100):
				return _top_of(short)
		return ""
	var from := _game.building.floor_of(Building.place(above)) # a laundry above a laundry
	var same := above.replace("_%d" % from, "_%d" % (from - 1))
	return same if same != above and Building.ROOMS.has(same) and Building.ROOMS[same][1] == _hall_below(from, Building.ROOMS[above][1]) else ""


## Halls are called by their side, but for the first ones.
func _hall_below(number: int, above: String) -> String:
	var side := side_of(above)
	for short: String in Building.HALLS.get(number - 1, []):
		if side_of(short) == side:
			return short
	return ""


static func side_of(hall: String) -> String:
	return "north" if hall == "hallway" else hall.get_slice("_", 2)


## The upper storey, if it has one.
static func _top_of(short: String) -> String:
	for up: String in Building.UPSTAIRS:
		if Building.UPSTAIRS[up][0] == short and up == short + "_up":
			return up
	return short


# --- what happens ---------------------------------------------------------------------------------------------------

## Somebody bled a pool there.
func bled(place: String, x: float) -> void:
	for one: Dictionary in all:
		if one.above == place and one.until < 0.0 and absf(one.bled_at - x) < NEAR:
			return
	if below(place, x):
		all.append({above = place, bled_at = x, bled = _game.traces.now(), id = "", lies = x, died = 0.0, from = 0.0, until = -1.0, place = "", x = 0.0, floor = -1.0})
		_looked = -INF


func update() -> void:
	var now := _game.traces.now()
	var here := _game.shown_place()
	if absf(now - _looked) < LOOKS and here == _here:
		return
	_looked = now
	_here = here
	for one: Dictionary in all.duplicate():
		if one.until >= 0.0:
			continue
		if one.id == "":
			_finds_body(one, now)
		else:
			_ends(one, now)
	if in_place(here):
		_show(here)


func _finds_body(one: Dictionary, now: float) -> void:
	var body: Carrion.Remains = null
	for other: Carrion.Remains in _game.carrion.all():
		if other.place == one.above and absf(other.x - one.bled_at) < NEAR and other.is_fresh() and not all.any(func(old: Dictionary) -> bool: return old.id == other.id) and (body == null or absf(other.x - one.bled_at) < absf(body.x - one.bled_at)):
			body = other
	if body == null:
		one.died = now # not yet
		if now - one.bled > WAITS:
			all.erase(one)
		return
	one.id = body.id
	one.lies = body.x
	one.died = maxf(one.bled, one.died)
	one.from = one.died + SOAKS
	var to := below(one.above, body.x)
	one.place = to[0]
	one.x = to[1]
	var old := all.filter(func(other: Dictionary) -> bool: return other.place == one.place)
	if old.size() > MOST:
		_forget(old[0])


func _ends(one: Dictionary, now: float) -> void:
	var body := _game.carrion.called(one.id)
	if body == null or body.place != one.above or absf(body.x - one.lies) > MOVED or body.body.bagged != "":
		one.until = now
	elif now >= one.died + DAY:
		one.until = one.died + DAY
	if one.until >= 0.0 and one.until <= one.from: # it never got through
		_forget(one)


func _forget(one: Dictionary) -> void:
	all.erase(one)
	for shown: Below in _shown.get(one.place, []):
		if is_instance_valid(shown) and is_same(shown.one, one):
			shown.queue_free()


## Those that can be seen there, dry ones as well.
func in_place(place: String) -> Array:
	return all.filter(func(one: Dictionary) -> bool: return one.place == place and one.id != "" and _game.traces.now() >= one.from)


func is_dripping(one: Dictionary) -> bool:
	return one.until < 0.0 and _game.traces.now() >= one.from + FIRST_DROP


## Hours for which it has come through.
func _ran(one: Dictionary, since: float) -> float:
	return (one.until if one.until >= 0.0 else _game.traces.now()) - since


func every(one: Dictionary) -> float:
	return lerpf(EVERY.x, EVERY.y, clampf(_ran(one, one.from) / DAY, 0.0, 1.0)) if is_dripping(one) else 0.0


## How large the stain is, and the puddle: 0 to 1.
func stain(one: Dictionary) -> float:
	return clampf(sqrt(_ran(one, one.from) / GROWS), 0.18, 1.0)


func puddle(one: Dictionary) -> float:
	return 0.0 if one.floor < 0.0 else clampf(sqrt(_ran(one, one.floor) / FILLS), 0.12, 1.0)


func dry(one: Dictionary) -> float:
	return 0.0 if one.until < 0.0 else clampf((_game.traces.now() - one.until) / Scars.DRIES, 0.0, 1.0)


## What people call the room it comes from.
func above(one: Dictionary) -> String:
	var short := Building.short(one.above)
	var home := Building.home_of(short)
	var number: String = Building.ROOMS.get(home, [""])[0]
	return "in %s" % number if number.is_valid_int() and Building.home_of(Building.short(one.place)) != home else "upstairs" if number else "on floor %d" % _game.building.floor_of(one.above)


# --- what is seen --------------------------------------------------------------------------------------------------

func fit_out(place: String) -> void:
	_shown.erase(place)
	if in_place(place):
		_show(place)


func _show(place: String) -> void:
	var nodes: Array = _shown.get_or_add(place, []).filter(func(shown: Variant) -> bool: return is_instance_valid(shown))
	_shown[place] = nodes
	for one: Dictionary in in_place(place):
		var found := nodes.filter(func(shown: Below) -> bool: return is_same(shown.one, one))
		if found:
			found[0].refresh()
		else:
			nodes.append(Below.new(_game, self, one))


## The highest thing that stands under that x and is no door: [sprite or null, height].
static func lands_on(level: Level, x: float) -> Array:
	var on: Sprite2D = null
	var top := Stash.FLOOR + 5.0 - level.height_at(x)
	for sprite in Soaked._in_the_way(level, Rect2(x - 1.0, level.ceiling + 8.0, 2.0, level.floor_bottom - level.ceiling), false):
		var box := Soaked._box(sprite)
		if box.end.y < level.floor_top - 4.0 or Soaked._begins(Hauling.picture_of(sprite), NOT_ON): # it hangs on the wall behind
			continue
		var there := _top_at(sprite, int(x - box.position.x))
		if there >= 0 and box.position.y + there < top:
			on = sprite
			top = box.position.y + there
	return [on, top]


## The first row in which something is seen there, or -1.
static func _top_at(sprite: Sprite2D, column: int) -> int:
	var image := _image(sprite.texture)
	if column < 0 or column >= image.get_width():
		return -1
	if sprite.flip_h:
		column = image.get_width() - 1 - column
	for y in image.get_height():
		if image.get_pixel(column, y).a > 0.5:
			return y
	return -1


static var _images := {}


static func _image(texture: Texture2D) -> Image:
	if not _images.has(texture):
		var image := texture.get_image()
		if image.is_compressed():
			image.decompress()
		_images[texture] = image
	return _images[texture]


func to_save() -> Array:
	return all.duplicate(true)


func from_save(kept: Array) -> void:
	for nodes: Array in _shown.values():
		for shown: Variant in nodes:
			if is_instance_valid(shown):
				shown.queue_free()
	_shown.clear()
	all = kept.duplicate(true)
	_looked = -INF
	for one: Dictionary in all:
		if one.place and _game.is_loaded(one.place) and not _shown.has(one.place):
			fit_out(one.place)


## One of them in the room below: the stain on ceiling and wall, the puddle, and in front of all that the drops.
class Below:
	extends Node2D
	var one: Dictionary
	var _seeping: Seeping
	var _game: Game
	var _level: Level
	var _drip := CeilingDrip.new()
	var _look := LookAt.new()

	func _init(game: Game, seeping: Seeping, about: Dictionary) -> void:
		_game = game
		_seeping = seeping
		one = about
		visibility_layer = PixelRenderer.ART
		_level = game.place_called(one.place)
		one.x = clampf(one.x, _level.walk_from + 6.0, _level.walk_to - 6.0)
		_level.add_child(self)
		var wall := _level.get_node_or_null("Wall")
		_level.move_child(self, wall.get_index() + 1 if wall else 0)
		_drip.position = Vector2(one.x, _level.ceiling)
		_drip.ends = func(x: float) -> float: return Seeping.lands_on(_level, x)[1]
		_drip.is_seen = func() -> bool: return _game.shown_place() == one.place
		_drip.landed.connect(_lands)
		_level.add_child(_drip)
		_look.verb = "Look up"
		_look.position = Vector2(one.x, _level.ceiling + 6.0)
		_look.grab = Vector2(30, 16)
		_look.reach = 70.0
		_look.by_mouse_only = true
		_level.add_child(_look)
		if one.floor < 0.0 and _seeping.is_dripping(one): # it has dripped while nobody was here
			var on := Seeping.lands_on(_level, one.x)
			if on[0] == null:
				one.floor = one.from + FIRST_DROP
			for i in 9:
				_wets(Vector2(one.x, on[1]))
		refresh()

	func _exit_tree() -> void:
		if is_queued_for_deletion():
			_drip.queue_free()
			_look.queue_free()

	func refresh() -> void:
		_drip.every = _seeping.every(one)
		var where := _seeping.above(one)
		_look.lines = PackedStringArray(["Blood. It comes through the ceiling.", "Somebody is lying up there. Right above me, %s." % where] if one.until < 0.0 else
			["Blood came through the ceiling here. It has stopped.", "Somebody lay up there. Right above me, %s." % where])
		queue_redraw()

	func _lands(at: Vector2) -> void:
		_wets(at)

	func _wets(at: Vector2) -> void:
		var soaked := _game.bullets.scars.soaked
		var on: Sprite2D = Seeping.lands_on(_level, at.x)[0]
		if on == null:
			if one.floor < 0.0:
				one.floor = _game.traces.now()
				queue_redraw()
			var rugs := Soaked._in_the_way(_level, Rect2(at.x - 2.0, at.y - 2.0, 4.0, 4.0), true)
			for rug in rugs:
				soaked.fills(_level, rug, at, one.from, _seeping.puddle(one) * WIDEST)
			return
		soaked.fills(_level, on, at + Vector2(0, 2), one.from, lerpf(3.0, 15.0, _seeping.stain(one)))
		soaked.drop(_level, on, (at + Vector2(randfn(0.0, 6.0), randf_range(0.0, 5.0))).round(), Vector2(randi_range(1, 2), 1), randi_range(1, 2), 0.12)

	## Some number from 0 to 1 that is always the same for that spot.
	func _odd(at: float) -> float:
		return fposmod(sin(at * 12.9898 + one.x * 0.731) * 43758.547, 1.0)

	func _draw() -> void:
		var tint := Color.WHITE.lerp(Scars.DRY, _seeping.dry(one))
		_draw_stain(_seeping.stain(one), tint)
		if one.floor >= 0.0:
			_draw_puddle(_seeping.puddle(one), tint)

	## The ceiling is only seen from its edge. The wall below it soaks up what spreads there, and some of it runs down.
	func _draw_stain(much: float, tint: Color) -> void:
		var top := _level.ceiling
		for ring: Array in [[1.0, 1.0, Color(Blood.DARK, 0.38)], [0.8, 0.72, Color(Blood.DARK, 0.75)], [0.62, 0.55, Blood.DARK], [0.46, 0.36, Blood.WET]]:
			var wide := int(lerpf(8.0, 40.0, much) * ring[0])
			var deep: float = lerpf(5.0, 24.0, much) * ring[1]
			for i in range(-wide, wide + 1):
				var near := 1.0 - pow(float(i) / (wide + 1), 2.0)
				var wave := 0.72 + 0.16 * sin(i * 0.31 + one.x) + 0.12 * sin(i * 0.83 + one.x * 1.7)
				draw_rect(Rect2(one.x + i, top - 3.0, 1, 3.0 + roundf(deep * pow(near, 0.7) * wave)), ring[2] * tint)
		for i in 7:
			var at := roundf((_odd(i) - 0.5) * lerpf(12.0, 58.0, much))
			var long := roundf(lerpf(3.0, 14.0 + 40.0 * _odd(i + 20.0), much) * (0.4 + 0.6 * much))
			if not Scars._is_glass(_level, Vector2(one.x + at, top + long + 4.0)) and not Scars._is_glass(_level, Vector2(one.x + at, top + long + 18.0)):
				draw_rect(Rect2(one.x + at, top, 1 + i % 2, long), Blood.DARK * tint)
				draw_rect(Rect2(one.x + at, top + long - 1.0, 1 + i % 2, 2), Blood.WET * tint)

	func _draw_puddle(much: float, tint: Color) -> void:
		var middle := Vector2(one.x, Stash.FLOOR + 5.0 - _level.height_at(one.x))
		var far := lerpf(3.0, WIDEST, much)
		for y in range(-5, 6):
			var wide := int(far * sqrt(maxf(0.0, 1.0 - y * y / lerpf(5.0, 27.0, much))) + 1.5 * sin(y * 2.3 + one.x))
			if y * y < lerpf(5.0, 27.0, much) and wide > 0:
				draw_rect(Rect2(middle.x - wide, middle.y + y, wide * 2, 1), KillFigure.RED[1] * tint)
				if wide > 7 and absi(y) < 3:
					draw_rect(Rect2(middle.x - wide + 4, middle.y + y, wide * 2 - 8, 1), KillFigure.RED[2] * tint)
		for i in int(26 * much): # what jumped off
			var off := Vector2((_odd(i + 40.0) - 0.5) * (far * 2.0 + 34.0), (_odd(i + 80.0) - 0.5) * 17.0).round()
			draw_rect(Rect2(middle + off, Vector2(1 + i % 2, 1)), KillFigure.RED[1 + i % 2] * tint)
