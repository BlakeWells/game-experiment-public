class_name Scars
extends RefCounted
## What a fight leaves behind in a place, for good: holes in the wall, cracked windows, lamps that will never burn again,
## smashed cameras, brass on the floor, and blood on both. Whoever comes by later can see that there was a fight, and how long ago:
## see `fight_in`. Lamps that are shot out make a hall darker for everybody.

const OOZE := Color("16181c")
const DUST := Color("b9b3a6")
const SPLINTERS := Color("9a7b58")
const GLASS := Color("c6d6da")
const BRASS := Color("b48a45")
const SPARK := Color("ffd98a")
const INSIDE := Color("141315")
## What flies off things that are hit, by what they are made of, see Soaked.
const CHIPS := {Soaked.Made.CLOTH: Color("a9a297"), Soaked.Made.WOOD: SPLINTERS, Soaked.Made.GLASS: Color("8f979c")}
## No place keeps more than so many of each. The oldest goes first, and of blood the hits before the deaths.
const MOST := {"hole": 70, "crack": 12, "brass": 60, "blood": 24}
## So near a lamp a bullet in the ceiling breaks it, and so near a camera one in the wall.
const LAMP_NEAR := 16.0
const CAMERA_NEAR := 14.0
## Hours in which people can tell that brass is fresh.
const FRESH := 12.0

## Pictures in art/. New ones go to the end of each list: what is saved is the number in it.
const BLOOD := {
	"hit": ["blood_hit_1", "blood_hit_2", "blood_hit_3"],
	"shot": ["blood_burst", "blood_slump", "blood_spray"],
	"torn": ["blood_spray", "blood_claws", "blood_cast_off", "blood_slump", "hand_slide"],
	"blown": ["blood_blown_1", "blood_blown_2", "blood_blown_3"],
	"fan": ["blood_fan_1", "blood_fan_2"],
	"pool": ["blood_pool_small", "blood_pools_joined", "blood_pool"],
}
## How high above the floor the top of each kind is, and how often a hit leaves anything.
const UP := {"blown": Vector2(150, 160), "hit": Vector2(112, 142), "shot": Vector2(134, 146), "torn": Vector2(118, 146)}
## The kinds that lie on the floor.
const FLAT := ["pool", "fan"]
## From whoever was hit to the middle of these two, which are drawn out to one side.
const BLOWN := 74.0
const FAN := 96.0
const BLEEDS := 0.45
## This close together there are no more than so many hits. A death always leaves something.
const CROWDED := 34.0
const IN_A_CROWD := 2
## What dry blood and that of the mimic look like, over the pictures. It is dry after so many hours.
const DRY := Color(0.62, 0.5, 0.46)
const ITS := Color(0.2, 0.5, 0.62)
const DRIES := 4.0
const PALES_IN := 8.0
## What a body leaves that was dragged away, see Traces.STRANGE.
const DRAGGED := ["drag", "smear"]
## So many kills by converts leave all their gore in one place, see GoreMarks. Of older ones there is only the blood above.
const MOST_GORE := 5

## For each place: {hole = [[x, y, hour, "" for the wall, or "floor", "ceiling", or the way to the wall at the end]], crack = [...], brass = [...], lamps = [names], blood = [[x, y, hour, kind,
## number, mirrored, of the mimic, how much of it is left once somebody mops there]]}.
var all := {}
## For each place: what GoreMarks shows, one entry for each kill.
var gore := {}
## The same blood on whatever stands in its way.
var soaked: Soaked
## And what of it comes through the ceiling below.
var seeping: Seeping
var _pictures := {}
## For each place, by entry: the two GoreMarks that show it.
var _gore_shown := {}
var _bits: Array = []
var _dust := Bits.new()
var _game: Game
var _dried_at := 0.0
## Its own, so that blood changes nothing about how a fight goes on.
var _dice := RandomNumberGenerator.new()


func _init(game: Game) -> void:
	_game = game
	soaked = Soaked.new(game)
	seeping = Seeping.new(game)


func in_place(place: String) -> Dictionary:
	return all.get_or_add(place, {hole = [], crack = [], brass = [], lamps = [], blood = []})


## When somebody last shot in there, in hours since the first day, or -INF.
func fight_in(place: String) -> float:
	var last := -INF
	for kind: String in ["hole", "crack", "brass"]:
		for one: Array in all.get(place, {}).get(kind, []):
			last = maxf(last, one[2])
	return last


func _note(place: String, kind: String, at: Vector2, where := "") -> void:
	_keep(place, kind, [roundf(at.x), roundf(at.y), _game.traces.now()] + ([where] if where else []))


func _keep(place: String, kind: String, one: Array) -> void:
	var list: Array = in_place(place)[kind]
	list.append(one)
	if list.size() > MOST[kind]:
		var hit := list.find_custom(func(old: Array) -> bool: return old.size() > 3 and old[3] == "hit") if kind == "blood" else 0
		list.remove_at(maxi(hit, 0)) # where somebody died stays longest
	_redraw(place)


func hit_wall(place: String, at: Vector2) -> void:
	var level := _game.place_called(place)
	if level.outdoors:
		return
	for camera: Node in level.get_children():
		if camera is WallCamera and not camera.broken and camera.place_in_level().distance_to(at) < CAMERA_NEAR:
			camera.break_it(_game)
			puff(place, at, 0.0, GLASS)
			return
	var thing := soaked.hole(level, at)
	if thing >= 0:
		puff(place, at, 0.0, CHIPS[thing], 7)
	elif _is_glass(level, at):
		_note(place, "crack", at)
		puff(place, at, 0.0, GLASS)
		_game.sounds.play_from(place, "glass", _game, at.x, 0.45)
	elif at.y < level.floor_top:
		_note(place, "hole", at)
		puff(place, at, 0.0, DUST, 9)
	else:
		hit_floor(place, at)


static func _is_glass(level: Level, at: Vector2) -> bool:
	for node: Node in level.get_children():
		if node is WindowLight and node.open > 0.5 and at.y > level.window_top and at.y < 226.0:
			for pane: Vector2 in node.panes:
				if at.x > node.position.x + pane.x and at.x < node.position.x + pane.y:
					return true
	return false


func hit_ceiling(place: String, at: Vector2) -> void:
	for lamp: Node in _game.place_called(place).get_children():
		if lamp is PixelLight and lamp.kind == PixelLight.Kind.LAMP and lamp.can_falter and not lamp.broken and absf(lamp.position.x - at.x) < LAMP_NEAR:
			shoot_out(place, lamp)
			return
	if not _game.place_called(place).outdoors:
		_note(place, "hole", at, "ceiling")
	puff(place, at, 0.0, DUST, 7)


func hit_floor(place: String, at: Vector2) -> void:
	if not _game.place_called(place).outdoors:
		_note(place, "hole", at, "floor")
	puff(place, at, 0.0, DUST, 7)


## The wall at the end of a room, seen from its edge. `way` is where the bullet flew.
func hit_end(place: String, at: Vector2, way: float) -> void:
	if not _game.place_called(place).outdoors:
		_note(place, "hole", at, "right" if way > 0.0 else "left")
	puff(place, at, -way, DUST, 8)


## Off steel or stone.
func sparks(place: String, at: Vector2, way: float) -> void:
	puff(place, at, way * 2.0, SPARK, 6)


func shoot_out(place: String, lamp: PixelLight) -> void:
	in_place(place).lamps.append(str(lamp.name))
	_darken(_game.place_called(place), str(lamp.name))
	puff(place, lamp.position + Vector2(0, 8), 0.0, GLASS, 10)
	_game.sounds.play_from(place, "glass", _game, lamp.position.x, 0.8)
	_game.hint_from(place, lamp.position.x, 0.6)


static func _darken(level: Level, called: String) -> void:
	var lamp := level.get_node_or_null(called) as PixelLight
	if lamp == null:
		return
	lamp.broken = true
	var tube := level.get_node_or_null(called.trim_suffix("Light") + "Tube") as CanvasItem
	if tube:
		tube.remove_from_group("needs_power")
		tube.visible = false


## Brass falls behind whoever fires.
func casing(place: String, x: float, side: float, many := 1) -> void:
	for i in many:
		_note(place, "brass", Vector2(x - side * randf_range(22.0, 64.0), Stash.FLOOR + randf_range(-5.0, 7.0)))


## The same for one that was seen to fall.
func brass_lies(place: String, at: Vector2) -> void:
	_note(place, "brass", at)


## Somebody was hit at `x`, from the other side of `way`. Not every time: a fight has many hits.
func bleed(place: String, x: float, way: float, its := false) -> void:
	if _dice.randf() > BLEEDS:
		return
	var at := x + way * _dice.randf_range(6.0, 34.0)
	if in_place(place).blood.filter(func(one: Array) -> bool: return one[3] == "hit" and absf(one[0] - at) < CROWDED).size() < IN_A_CROWD:
		_stain(place, "hit", at, way, its)


## Somebody died there: much more of it on the wall, and a pool where the body lies.
func died(place: String, x: float, way: float, torn := false, lies := true) -> void:
	_stain(place, "torn" if torn else "shot", x + way * _dice.randf_range(10.0, 30.0), way)
	if lies:
		pool(place, x, way)


## The same for a convert. When a shell finished it off, see Blows.blast, that is all over the wall and the floor behind it.
func died_of(blast: float, place: String, x: float, way: float, lies := true) -> void:
	if blast == 0.0:
		died(place, x, way, false, lies)
		return
	way = signf(blast)
	if not _stain(place, "blown", x + way * BLOWN, way):
		_stain(place, "shot", x + way * _dice.randf_range(10.0, 30.0), way)
	_stain(place, "fan", x + way * FAN, way)
	if lies:
		pool(place, x, way)


## Somebody beats their head or their fists on the wall at the end of a room, which begins at `x`: `much` is 1 to 3 and only grows.
func beaten(place: String, x: float, way: float, up: float, much: int) -> void:
	var list: Array = in_place(place).get_or_add("beaten", [])
	var number := list.find_custom(func(one: Array) -> bool: return one[0] == x and absf(one[2] - (Stash.FLOOR - up)) < 4.0)
	if number < 0:
		list.append([x, way, Stash.FLOOR - up, much, _game.traces.now()])
	elif list[number][3] >= much and _game.traces.now() - list[number][4] < 0.25:
		return
	else:
		list[number][3] = maxi(list[number][3], much)
		list[number][4] = _game.traces.now()
	_redraw(place)


## Below somebody who has just come to lie there, or more of it later. `raised` is how high above the floor, on a bed for example.
func pool(place: String, x: float, way := 1.0, raised := 0.0) -> void:
	var level := _game.place_called(place)
	if soaked.pool(level, roundf(x), (level.feet_y if raised > 0.0 else Stash.FLOOR + 5.0) - level.height_at(x), raised):
		return
	_stain(place, "pool", x, way)


func _stain(place: String, kind: String, x: float, way: float, its := false) -> bool:
	var level := _game.place_called(place)
	var on_floor := kind in FLAT
	if level.low or level.outdoors and not on_floor or on_floor and level.is_on_stairs(x):
		return false
	var floor_there := Stash.FLOOR - level.height_at(x)
	var number: int = _dice.randi() % BLOOD[kind].size()
	var y := floor_there + _dice.randf_range(2.0, 8.0) if on_floor else floor_there - _dice.randf_range(UP[kind].x, UP[kind].y)
	var reaches: Array = [-60.0, 0.0, 60.0] if kind == "blown" else [0.0]
	if not on_floor and reaches.any(func(by: float) -> bool: return _is_glass(level, Vector2(x + by, y + 20.0))): # it would hang in the air outside
		return false
	_keep(place, "blood", [roundf(clampf(x, level.walk_from, level.walk_to)), roundf(y), _game.traces.now(), kind, number, way < 0.0, its])
	if not on_floor:
		soaked.splash(level, in_place(place).blood[-1])
	return true


## One of the converts begins to tear somebody apart there. Returns both GoreMarks for that: what is flat, and what lies on top.
func new_gore(place: String) -> Array:
	var list: Array = gore.get_or_add(place, [])
	if list.size() >= MOST_GORE:
		list.pop_front()
		var shown: Array = _gore_shown.get(place, [])
		if shown:
			for one: Node in shown.pop_front():
				if is_instance_valid(one):
					one.queue_free()
	list.append(GoreMarks.nothing(_game.traces.now()))
	return _lay_out(_game.place_called(place), place, list[-1])


func _lay_out(level: Level, place: String, entry: Array) -> Array:
	var shown := [GoreMarks.new(entry, true, _game.traces), GoreMarks.new(entry, false, _game.traces)]
	level.add_child(shown[0])
	var wall := level.get_node_or_null("Wall")
	level.move_child(shown[0], wall.get_index() + 1 if wall else 0)
	level.add_child(shown[1])
	shown[0].with = shown[1]
	shown[0].lies_on_top()
	_gore_shown.get_or_add(place, []).append(shown)
	return shown


## Where blood is in there, from left to right: on the floor and the walls, on what stands there, and what is left of a kill.
func blood_at(place: String) -> Array:
	var found: Array = all.get(place, {}).get("blood", []).map(func(one: Array) -> float: return one[0])
	found.append_array(all.get(place, {}).get("beaten", []).map(_x_of))
	for entry: Array in gore.get(place, []):
		for kind: int in [GoreMarks.SPECKS, GoreMarks.RUNS, GoreMarks.POOLS, GoreMarks.GUTS, GoreMarks.SKULL]:
			found.append_array(entry[kind].map(_x_of))
		if entry[GoreMarks.LEGS]:
			found.append(entry[GoreMarks.LEGS][1])
	for mark: Dictionary in _game.traces.in_place(place):
		if mark.kind in Traces.BLOODY:
			found.append(mark.x)
	for mark: Dictionary in _game.traces.strange_in(place):
		if mark.kind in DRAGGED:
			found.append(mark.x)
	if _game.is_loaded(place):
		found.append_array(soaked.stained(_game.place_called(place)).map(func(sprite: Sprite2D) -> float: return sprite.position.x + sprite.get_rect().get_center().x))
	found.sort()
	return found


static func _x_of(part: Variant) -> float:
	return part.x if part is Vector2 else (part[0].x if part is PackedVector2Array else part[0])


## How far somebody has got with that, from 1 to 0: it gets paler below the mop. In a few steps, for each is a new picture.
func pales(place: String, from: float, to: float, left: float) -> void:
	left = ceilf(left * PALES_IN) / PALES_IN
	for one: Array in all.get(place, {}).get("blood", []):
		if one[0] >= from and one[0] <= to and (one.size() < 8 or one[7] > left):
			one.resize(8)
			one[7] = left
			_redraw(place)


## Somebody cleans up between those two: no blood is left there, whatever it is on. Footprints and holes stay.
func mop(place: String, from: float, to: float) -> void:
	var stays := func(part: Variant) -> bool: return _x_of(part) < from or _x_of(part) > to
	if all.has(place):
		for kind: String in ["blood", "beaten"]:
			if all[place].has(kind):
				all[place][kind].assign(all[place][kind].filter(stays))
		_redraw(place)
	for entry: Array in gore.get(place, []):
		for kind: int in [GoreMarks.SPECKS, GoreMarks.RUNS, GoreMarks.POOLS, GoreMarks.GUTS, GoreMarks.SKULL]:
			entry[kind].assign(entry[kind].filter(stays))
		if entry[GoreMarks.LEGS] and entry[GoreMarks.LEGS][1] >= from and entry[GoreMarks.LEGS][1] <= to:
			entry[GoreMarks.LEGS].clear()
	for shown: Array in _gore_shown.get(place, []):
		for one: GoreMarks in shown:
			one.changed()
	_game.traces.mop(place, from, to)
	if _game.is_loaded(place):
		var level := _game.place_called(place)
		for sprite: Sprite2D in soaked.stained(level):
			var x := sprite.position.x + sprite.get_rect().get_center().x
			if x >= from and x <= to:
				soaked.wipe(level, {sprite = sprite}, true)


## A few bits of something fly off. Only where somebody sees it.
func puff(place: String, at: Vector2, way: float, color: Color, many := 5) -> void:
	if place != _game.shown_place():
		return
	for i in many:
		_bits.append([at, Vector2(way * randf_range(10, 60) + randf_range(-30, 30), randf_range(-60, 15)), randf_range(0.25, 0.6), color])


func update(delta: float) -> void:
	seeping.update()
	if absf(_game.traces.now() - _dried_at) > 0.25: # blood is a little drier
		_dried_at = _game.traces.now()
		if _pictures.has(_game.shown_place()):
			_redraw(_game.shown_place())
		for shown: Array in _gore_shown.get(_game.shown_place(), []):
			for one: GoreMarks in shown:
				one.queue_redraw()
		soaked.dries(_game.level)
	if _bits.is_empty() and not _dust.visible:
		return
	if _dust.get_parent() == null:
		_game.bullets.add_child(_dust)
	for bit: Array in _bits:
		bit[1].y += 300.0 * delta
		bit[0] += bit[1] * delta
		bit[2] -= delta
	_bits = _bits.filter(func(bit: Array) -> bool: return bit[2] > 0.0)
	_dust.bits = _bits
	_dust.visible = not _bits.is_empty()
	_dust.queue_redraw()


## Called for every place once it is built.
func fit_out(level: Level, place: String) -> void:
	_gore_shown.erase(place)
	soaked.fit_out(level)
	seeping.fit_out(place)
	for entry: Array in gore.get(place, []):
		_lay_out(level, place, entry)
	if not all.has(place):
		return
	for lamp: String in all[place].lamps:
		_darken(level, lamp)
	_hang(level, place)


func _redraw(place: String) -> void:
	if _pictures.has(place) and is_instance_valid(_pictures[place][0]):
		for one: Marks in _pictures[place]:
			one.queue_redraw()
	elif _game.is_loaded(place):
		_hang(_game.place_called(place), place)


## Right on the wall, behind everything that stands or hangs in front of it, and brass on the floor.
func _hang(level: Level, place: String) -> void:
	var on_wall := Marks.new(in_place(place), true, _game.traces)
	var on_floor := Marks.new(in_place(place), false, _game.traces)
	level.add_child(on_wall)
	level.add_child(on_floor)
	var wall := level.get_node_or_null("Wall")
	level.move_child(on_wall, wall.get_index() + 1 if wall else 0)
	_pictures[place] = [on_wall, on_floor]


func to_save() -> Dictionary:
	return all.merged({gore = gore, soaked = soaked.to_save(), seeping = seeping.to_save()}).duplicate(true)


func from_save(kept: Dictionary) -> void:
	all = kept.duplicate(true)
	gore = all.get("gore", {})
	all.erase("gore")
	soaked.from_save(all.get("soaked", {}))
	all.erase("soaked")
	seeping.from_save(all.get("seeping", []))
	all.erase("seeping")
	_pictures.clear()
	_gore_shown.clear()
	for place: String in gore:
		if _game.is_loaded(place) and not all.has(place):
			fit_out(_game.place_called(place), place)
	for place: String in all:
		all[place].get_or_add("blood", []) # older saves have none
		if _game.is_loaded(place):
			fit_out(_game.place_called(place), place)


class Marks:
	extends Node2D
	var _of: Dictionary
	var _on_wall := true
	var _traces: Traces
	## The pictures that are drawn here. Nobody else holds on to them, and one that is gone shows up as a pale box.
	static var _art := {}

	func _init(of: Dictionary, on_wall: bool, traces: Traces) -> void:
		_of = of
		_traces = traces
		_on_wall = on_wall
		visibility_layer = PixelRenderer.ART

	func _draw() -> void:
		if not _on_wall:
			for one: Array in _of.brass:
				draw_rect(Rect2(one[0], one[1], 3 if int(one[0]) % 2 else 2, 1), BRASS)
			for one: Array in _of.hole:
				if one.size() > 3 and one[3] == "floor": # seen from above, flat
					draw_rect(Rect2(one[0] - 2.0, one[1], 5, 1), Color(DUST, 0.3))
					draw_rect(Rect2(one[0] - 1.0, one[1], 3, 1), Color("1b1a1c"))
			return
		for one: Array in _of.blood: # the one on the floor as well: furniture stands on it
			var picture := _picture(BLOOD[one[3]][one[4]])
			var size := picture.get_size()
			var tint := Color.WHITE.lerp(DRY, clampf((_traces.now() - one[2]) / DRIES, 0.0, 1.0)) * (ITS if one[6] else Color.WHITE)
			tint.a = one[7] if one.size() > 7 else 1.0
			var from := Vector2(one[0] - floorf(size.x / 2.0), one[1] - floorf(size.y / 2.0) if one[3] in FLAT else one[1])
			draw_texture_rect(picture, Rect2(from, Vector2(-size.x if one[5] else size.x, size.y)), false, tint)
		for one: Array in _of.get("beaten", []):
			_smear(one[0], one[1], one[2], one[3], Color.WHITE.lerp(DRY, clampf((_traces.now() - one[4]) / DRIES, 0.0, 1.0)))
		for one: Array in _of.hole:
			var at := Vector2(one[0], one[1])
			if one.size() > 3:
				_edge(at, one[3])
				continue
			bullet_hole(self, at, DUST)
		for one: Array in _of.crack:
			var at := Vector2(one[0], one[1])
			for i in 7:
				var way := Vector2.from_angle(i * TAU / 7.0 + at.x)
				draw_line(at + way * 2.0, (at + way * (5.0 + fposmod(at.x * (i + 3.0) * 1.7, 9.0))).floor(), Color(GLASS, 0.7), 1.0)
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), Color("15171c"))

	## What came off around it is pale, with a crack or two, and never the same twice.
	static func bullet_hole(on: CanvasItem, at: Vector2, pale: Color) -> void:
		var dice := int(at.x * 7.0 + at.y * 13.0)
		on.draw_rect(Rect2(at - Vector2(3, 1), Vector2(6, 3)), Color(pale, 0.45))
		on.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 5)), Color(pale, 0.45))
		for i in 2: # chips further out
			var way := Vector2.from_angle(float(dice % 17) + i * 2.4)
			on.draw_rect(Rect2((at + way * (4.0 + dice % 2)).floor(), Vector2.ONE), Color(pale, 0.4))
		on.draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 2) if dice % 2 else Vector2(2, 3)), INSIDE)
		on.draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), INSIDE)

	## Where nobody sees the front of it: a notch in the edge of the ceiling or of the wall at the end.
	func _edge(at: Vector2, where: String) -> void:
		if where == "ceiling":
			draw_rect(Rect2(at - Vector2(2, 1), Vector2(5, 2)), Color(DUST, 0.35))
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 2)), Color("1b1a1c"))
		elif where != "floor":
			var from := at - Vector2(1 if where == "right" else 0, 2)
			draw_rect(Rect2(from, Vector2(2, 5)), Color(DUST, 0.4))
			draw_rect(Rect2(from + Vector2(0, 1), Vector2(2, 3)), Color("1b1a1c"))

	## On a wall that is seen from its edge: a thick stripe where it was hit, what runs down from there, and a few drops beside it.
	func _smear(x: float, way: float, y: float, much: int, tint: Color) -> void:
		var wet := Blood.WET * tint
		var dark := Blood.DARK * tint
		var tall := 3 + much * 3
		var from := x - 1.0 # on both sides of where the wall begins
		draw_rect(Rect2(from, y - tall / 2, 2, tall), wet)
		draw_rect(Rect2(from - way * 1.0, y - tall / 4, 1, maxi(2, tall / 2)), dark)
		for i in much:
			var long: int = [9, 21, 38][i]
			draw_rect(Rect2(from + (i % 2), y + tall / 2, 1, long), dark)
		for i in much * 4:
			var at := Vector2(3.0 + fposmod(i * 5.3, 4.0 + much * 3.0), fposmod(i * 7.7, 16.0 + much * 4.0) - 10.0)
			draw_rect(Rect2(x - way * at.x, y + at.y, 1, 1 + i % 2), dark)

	static func _picture(called: String) -> Texture2D:
		if not _art.has(called):
			_art[called] = load("res://art/%s.png" % called)
		return _art[called]


class Bits:
	extends Node2D
	var bits: Array = []

	func _init() -> void:
		visibility_layer = PixelRenderer.ART
		visible = false

	func _draw() -> void:
		for bit: Array in bits:
			draw_rect(Rect2((bit[0] as Vector2).floor(), Vector2.ONE * (2 if bit[2] > 0.4 else 1)), bit[3])
