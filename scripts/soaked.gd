class_name Soaked
extends RefCounted
## Blood on furniture, doors and whatever else stands or hangs in a place. Whatever hits the wall or the floor there also hits what is
## in the way: every such thing keeps its own stains, counted from its upper left corner, so that they go along when it is carried
## away. They are cut to its shape by a Coat above its picture, see shaders/soaked.gdshader. Blood that somebody laid over a
## thing in the map maker soaks into it too.

enum Made {CLOTH, WOOD, GLASS}
## What a thing is made of, by the words in the name of its picture. The first that fits counts, and all else is like wood.
const MADE := {
	Made.CLOTH: ["sofa", "bed", "rug", "armchair", "lounge", "chair_round", "pouf", "bean_bag", "mattress", "curtain", "sleeping_bag", "doormat", "jacket", "clothes", "laundry", "scrubs", "bags", "painting", "art_", "prints", "poster", "crib", "boxes", "parcel", "flag"],
	Made.GLASS: ["mirror", "aquarium", "shower", "fridge", "freezer", "washer", "display_case", "tv_", "sink", "toilet", "bathtub", "tub_free", "vanity", "microwave", "locker", "server", "rack", "cabinet", "steel", "lift_door", "door_metal", "vending", "boiler", "bulkhead", "vent"],
}
## These lie on the floor, so blood runs over them as it does over the floor, and nothing that flies against a wall hits them.
const FLAT := ["rug", "doormat", "mattress", "sleeping_bag"]
## These are part of the building, a hole in it, a mark on it, or only light.
const NEVER := ["wall_", "hallway_wall", "apartment_wall", "front_", "blood_", "hand_", "stain_", "shaft", "stairs", "steel_stairs", "balcony", "escape_rail", "closet_inside", "mould", "tallies", "corpse",
	"rubble", "ceiling", "peeled", "glass_shards", "razor_wire", "loose_cables", "vending_shine", "nest", "tripwire", "photo_line", "plastic", "site_plastic"]
const ON_WALLS := ["wall_arch"] # looks like the ones above by its name, but it is none
## Blood of the map maker that lies on the floor.
const ON_FLOOR := ["blood_pool", "blood_pools", "blood_drops", "blood_heels", "blood_soles", "blood_fan"]
## No thing keeps more than so many of each kind. The oldest goes first.
const MOST := {"hole": 20, "art": 4, "speck": 140, "run": 12, "pool": 2}
## How far to the sides a hit and a death still splash, and how many drops of it each thing gets.
const SPLASHES := {"hit": [34.0, 5], "shot": [64.0, 16], "blown": [120.0, 40], "torn": [80.0, 26]}
## Of what stands on the floor and is so low that only this much of the picture on the wall reaches it, these hit it instead.
const TOO_LOW := 24.0
const ON_LOW := {"hit": ["blood_hit_1", "blood_hit_2", "blood_hit_3"], "shot": ["blood_burst", "blood_hit_2", "blood_spray"], "blown": ["blood_burst", "blood_spray"], "torn": ["blood_spray", "blood_burst", "blood_cast_off"]}
const RUNS_AT := 9.0
## What is left in cloth that was wiped.
const FADED := 0.3
## For blood that was there from the start: it does not dry any further.
const LONG_AGO := 1e9

## For each place, by the name of the thing (see `_key`): its stains. Each is one of
## ["art", x, y, hour, picture, mirrored, of the mimic, where it is from], ["speck", x, y, wide, high, color, hour],
## ["run", x, y, how long, how long in the end, wide, hour], ["hole", x, y, 0, 0, 0, hour] of a bullet, ["pool", x, y, radius, how fast it grows, radius in the end, hour, and for what drips from the
## ceiling since when].
var all := {}
## Those that were wiped once, for each place in the same way. They stay in cloth, faded.
var wiped := {}
## Blood from the map maker that has soaked in already. What is pushed below it later stays clean.
var known := {}
## [stains, faded ones] of what is being carried.
var in_hands := []
var _game: Game
var _dice := RandomNumberGenerator.new()
## What Wiping looks at, by place and thing.
var _marks := {}


func _init(game: Game) -> void:
	_game = game


static func _is_any(called: String, words: Array) -> bool:
	return words.any(func(word: String) -> bool: return word in called)


static func _begins(called: String, words: Array) -> bool:
	return words.any(func(word: String) -> bool: return called.begins_with(word))


## Whether blood shows on it, by picture.
static var _can := {}


static func can_have_it(node: Node) -> bool:
	if not node is Sprite2D or not node.visible or node.is_queued_for_deletion() or node.texture == null or node.material or not node.visibility_layer & PixelRenderer.ART or node.hframes > 1:
		return false
	return _can.get(node.texture, false) if _can.has(node.texture) else _judge(node)


static func _judge(sprite: Sprite2D) -> bool:
	var called := Hauling.picture_of(sprite)
	_can[sprite.texture] = called != "" and not called.ends_with("_lit") and (called in ON_WALLS or not _begins(called, NEVER))
	return _can[sprite.texture]


static func made_of(called: String) -> Made:
	for made: Made in MADE:
		if _is_any(called, MADE[made]):
			return made
	return Made.WOOD


static func is_flat(sprite: Sprite2D) -> bool:
	return _begins(Hauling.picture_of(sprite), FLAT)


static func _box(sprite: Sprite2D) -> Rect2:
	return Rect2(sprite.position + sprite.get_rect().position, sprite.get_rect().size)


static func coat_of(sprite: Sprite2D) -> Coat:
	return sprite.get_node_or_null("Blood") as Coat


## Things that were put there have no name that lasts.
static func key_of(sprite: Sprite2D) -> String:
	if sprite.has_meta("stands") or str(sprite.name).begins_with("@"):
		return "%s|%d|%d" % [Hauling.picture_of(sprite), sprite.position.x, sprite.position.y]
	return str(sprite.name)


## Everything in there that `box` touches, flat or not.
static func _in_the_way(level: Level, box: Rect2, flat: bool) -> Array[Sprite2D]:
	var found: Array[Sprite2D] = []
	for node: Node in level.get_children():
		if node is Sprite2D and node.texture and _box(node).intersects(box) and can_have_it(node) and is_flat(node) == flat:
			found.append(node)
	return found


func _add(level: Level, sprite: Sprite2D, stain: Array) -> void:
	var stains: Array = all.get_or_add(level.scene_file_path, {}).get_or_add(key_of(sprite), [])
	stain[1] -= sprite.position.x
	stain[2] -= sprite.position.y
	stains.append(stain)
	if stains.size() > MOST[stain[0]] and stains.filter(func(one: Array) -> bool: return one[0] == stain[0]).size() > MOST[stain[0]]:
		stains.remove_at(stains.find_custom(func(one: Array) -> bool: return one[0] == stain[0]))
	var coat := coat_of(sprite)
	if coat and is_same(coat.stains, stains):
		coat.set_process(true)
		coat.queue_redraw()
	else:
		_show(level, sprite)


func _show(level: Level, sprite: Sprite2D) -> void:
	var here: String = level.scene_file_path
	var key := key_of(sprite)
	_put_on(sprite, all.get(here, {}).get(key, []), wiped.get(here, {}).get(key, []))


func _put_on(sprite: Sprite2D, stains: Array, faded: Array) -> void:
	var coat := coat_of(sprite)
	if coat == null:
		if stains.is_empty() and faded.is_empty():
			return
		coat = Coat.new()
		coat.name = "Blood"
		sprite.add_child(coat)
	coat.wear(sprite, stains, faded, _game.traces)


## One of Scars.BLOOD on the wall there. More of it lands on what is too low for the picture.
func splash(level: Level, one: Array) -> void:
	if not SPLASHES.has(one[3]): # a pool on the floor hits nothing
		return
	var called: String = Scars.BLOOD[one[3]][one[4]]
	var size: Vector2 = Coat.picture(called).get_size()
	var from := Vector2(one[0] - floorf(size.x / 2.0), one[1])
	for sprite in _in_the_way(level, Rect2(from, size), false):
		_add(level, sprite, ["art", from.x, from.y, one[2], called, one[5], one[6], ""])
	var far: float = SPLASHES[one[3]][0]
	for sprite in _in_the_way(level, Rect2(one[0] - far, one[1], far * 2.0, Stash.FLOOR - one[1]), false):
		var box := _box(sprite)
		for i: int in SPLASHES[one[3]][1]:
			var at := Vector2(_dice.randfn(one[0], far * 0.45), box.position.y + absf(_dice.randfn(0.0, minf(box.size.y, 90.0) * 0.4))).round()
			if box.has_point(at) and absf(at.x - one[0]) < far and at.y > one[1]:
				drop(level, sprite, at, Vector2(_dice.randi_range(1, 3), _dice.randi_range(1, 3)), _dice.randi_range(1, 2), 0.22)
		if box.end.y > level.floor_top and box.position.y > from.y + size.y - TOO_LOW and absf(clampf(one[0], box.position.x, box.end.x) - one[0]) < 12.0:
			var pictures: Array = ON_LOW[one[3]]
			called = pictures[_dice.randi() % pictures.size()]
			_add(level, sprite, ["art", roundf(one[0] - Coat.picture(called).get_width() / 2.0), box.position.y - 6.0, one[2], called, one[5], one[6], ""])


## A bullet that comes from the front at `at`: it is in the first thing there that has something at that spot. Returns what that is made of,
## or -1 when nothing stands before the wall.
func hole(level: Level, at: Vector2) -> int:
	var things := _in_the_way(level, Rect2(at.floor(), Vector2.ONE), false)
	things.reverse()
	for sprite in things:
		if _is_there(sprite, at):
			_add(level, sprite, ["hole", roundf(at.x), roundf(at.y), 0, 0, 0, _game.traces.now()])
			return made_of(Hauling.picture_of(sprite))
	return -1


static var _shapes := {}


static func _is_there(sprite: Sprite2D, at: Vector2) -> bool:
	if not _shapes.has(sprite.texture):
		var image := sprite.texture.get_image()
		if image.is_compressed():
			image.decompress()
		_shapes[sprite.texture] = image
	var shape: Image = _shapes[sprite.texture]
	var on := (at - _box(sprite).position).floor()
	if sprite.flip_h:
		on.x = shape.get_width() - 1.0 - on.x
	return Rect2(Vector2.ZERO, shape.get_size()).has_point(on) and shape.get_pixelv(Vector2i(on)).a > 0.5


## A single drop on a thing. Some of them run down, but not on cloth.
func drop(level: Level, sprite: Sprite2D, at: Vector2, size: Vector2, color: int, runs := 0.0) -> void:
	_add(level, sprite, ["speck", at.x, at.y, size.x, size.y, color, _game.traces.now()])
	if _dice.randf() < runs * [0.0, 1.0, 2.0][made_of(Hauling.picture_of(sprite))]:
		run(level, sprite, at, _dice.randf_range(6.0, 40.0), 1 + _dice.randi() % 2)


func run(level: Level, sprite: Sprite2D, at: Vector2, long: float, wide: int) -> void:
	if made_of(Hauling.picture_of(sprite)) != Made.CLOTH:
		_add(level, sprite, ["run", at.x, at.y, 1.0, long, wide, _game.traces.now()])


## A drop from a kill came down at `at`, on the wall or on the floor.
func hit_by(level: Level, at: Vector2, size: Vector2, color: int, on_floor: bool, runs := 0.0) -> void:
	for sprite in _in_the_way(level, Rect2(at, size), on_floor):
		drop(level, sprite, at, size, color)
		if runs > 0.0:
			run(level, sprite, at, runs, 1 + int(size.x) % 2)


## Below somebody who lies on the floor, or `raised` above it on a bed or a sofa. True when it all went into that.
func pool(level: Level, x: float, y: float, raised := 0.0, much := 34.0) -> bool:
	_game.bullets.scars.seeping.bled(level.scene_file_path, x)
	if raised <= 0.0:
		for sprite in _in_the_way(level, Rect2(x - much, y - 4.0, much * 2.0, 8.0), true):
			_add(level, sprite, ["pool", x, y, 3.0, 2.5, much, _game.traces.now()])
		return false
	var below := _in_the_way(level, Rect2(x - 2.0, y - raised, 4.0, 8.0), false) + _in_the_way(level, Rect2(x - 2.0, y - raised, 4.0, 8.0), true)
	for sprite: Sprite2D in below:
		_add(level, sprite, ["pool", x, y - raised + 2.0, 3.0, 2.0, much * 0.7, _game.traces.now()])
		for i in 5:
			_add(level, sprite, ["run", roundf(x + _dice.randf_range(-0.5, 0.5) * much), y - raised + 4.0, 1.0, _dice.randf_range(8.0, 26.0), 1 + i % 3, _game.traces.now()])
	return not below.is_empty()


## What keeps dripping on a thing makes one pool on it that only gets wider. `since` is the hour in which that began.
func fills(level: Level, sprite: Sprite2D, at: Vector2, since: float, much: float) -> void:
	for one: Array in all.get(level.scene_file_path, {}).get(key_of(sprite), []):
		if one[0] == "pool" and one.size() > 7 and one[7] == since:
			one[5] = maxf(one[5], much)
			one[6] = _game.traces.now()
			coat_of(sprite).set_process(true)
			return
	_add(level, sprite, ["pool", at.x, at.y, 1.0, 2.0, much, _game.traces.now(), since])


## Call it once everything stands in a place that was just made.
func fit_out(level: Level) -> void:
	_soak_in(level)
	var here: String = level.scene_file_path
	if not all.has(here) and not wiped.has(here):
		return
	for node: Node in level.get_children():
		if can_have_it(node):
			_show(level, node)


## Blood that lies over things from the start goes into them, and behind them.
func _soak_in(level: Level) -> void:
	var here: String = level.scene_file_path
	var sources := {}
	var wall := level.get_node_or_null("Wall")
	for node: Node in level.get_children():
		if not node is Sprite2D or not node.visible or node.centered or not _begins(Hauling.picture_of(node), ["blood_", "hand_"]):
			continue
		var called := Hauling.picture_of(node)
		var lies := _begins(called, ON_FLOOR)
		var source := "%s|%d|%d" % [called, node.position.x, node.position.y]
		sources[source] = true
		var things := _in_the_way(level, _box(node), lies)
		for sprite in things:
			if not source in known.get(here, []):
				_add(level, sprite, ["art", node.position.x, node.position.y, LONG_AGO, called, node.flip_h, false, source])
		if things and not level.get_children().any(func(other: Node) -> bool: return other is Sprite2D and other != wall and other != node and other.visible and other.get_index() < node.get_index() and not other in things and not _begins(Hauling.picture_of(other), ["blood_", "hand_"]) and _box(other).intersects(_box(node))):
			level.move_child(node, wall.get_index() + 1 if wall else 0)
	known[here] = sources.keys()
	for key: String in all.get(here, {}): # moved in the map maker
		var stains: Array = all[here][key]
		all[here][key] = stains.filter(func(one: Array) -> bool: return one[0] != "art" or one[7] == "" or sources.has(one[7]))


## It was pushed along with what it stands on, and has another key now.
func pushed(level: Level, sprite: Sprite2D, was: String) -> void:
	for kept: Dictionary in [all, wiped]:
		var there: Dictionary = kept.get(level.scene_file_path, {})
		if there.has(was) and key_of(sprite) != was:
			there[key_of(sprite)] = there[was]
			there.erase(was)


## It is carried off, or taken apart. Returns [stains, faded ones].
func leaves(level: Level, sprite: Sprite2D) -> Array:
	var here: String = level.scene_file_path
	var key := key_of(sprite)
	var had := [all.get(here, {}).get(key, []), wiped.get(here, {}).get(key, [])]
	for one: Array in had[0]:
		if one[0] == "art":
			one[7] = ""
	for kept: Dictionary in [all, wiped]:
		if kept.has(here):
			kept[here].erase(key)
	_marks.erase(here + key)
	return had


## It is in both hands now, drawn by `sprite`.
func carry(sprite: Sprite2D) -> void:
	_put_on(sprite, in_hands[0] if in_hands else [], in_hands[1] if in_hands else [])


## What was carried stands there now, as `one` of Hauling.stands.
func set_down(level: Level, one: Array) -> void:
	if in_hands.is_empty():
		return
	for node: Node in level.get_children():
		if node is Sprite2D and node.has_meta("stands") and is_same(node.get_meta("stands"), one):
			for i in 2:
				if in_hands[i]:
					[all, wiped][i].get_or_add(level.scene_file_path, {})[key_of(node)] = in_hands[i]
			_show(level, node)
	in_hands = []


## What can be wiped at this spot, as one of Traces, or {}. It is the same one as long as it is about the same thing.
func mark_at(level: Level, at: Vector2) -> Dictionary:
	var here: String = level.scene_file_path
	for i in range(level.get_child_count() - 1, -1, -1):
		var sprite := level.get_child(i) as Sprite2D
		if sprite == null or not sprite.visible or coat_of(sprite) == null or not _box(sprite).has_point(at):
			continue
		var stains: Array = all.get(here, {}).get(key_of(sprite), [])
		if stains.is_empty() or not stains.any(func(one: Array) -> bool: return one[0] != "hole" and Coat.box_of(one).grow(5.0).has_point(at - sprite.position)):
			continue
		var mark: Dictionary = _marks.get_or_add(here + key_of(sprite), {kind = "blood", side = 0.0, strong = 1.0, shape = 0, x = at.x, y = at.y, at = 0.0})
		mark.sprite = sprite
		mark.at = minf(_game.traces.now(), stains.reduce(func(last: float, one: Array) -> float: return maxf(last, Coat.hour_of(one)), -LONG_AGO))
		mark.x = at.x
		mark.y = at.y
		return mark
	return {}


## Bare hands only smear it. Cloth never gets quite clean. True when it is gone.
func wipe(level: Level, mark: Dictionary, well: bool) -> bool:
	if not is_instance_valid(mark.sprite) or not well:
		return false
	var here: String = level.scene_file_path
	var key := key_of(mark.sprite)
	var is_hole := func(one: Array) -> bool: return one[0] == "hole" # those stay
	var holes: Array = all.get(here, {}).get(key, []).filter(is_hole)
	var stains: Array = all.get(here, {}).get(key, []).filter(func(one: Array) -> bool: return not is_hole.call(one))
	if made_of(Hauling.picture_of(mark.sprite)) == Made.CLOTH:
		var faded: Array = wiped.get_or_add(here, {}).get_or_add(key, [])
		faded.append_array(stains)
		while faded.size() > MOST.speck:
			faded.pop_front()
	all.get(here, {}).erase(key)
	if holes:
		all[here][key] = holes
	_marks.erase(here + key)
	_show(level, mark.sprite)
	return true


## Everything in there that has blood on it which can still be washed off.
func stained(level: Level) -> Array:
	var here: Dictionary = all.get(level.scene_file_path, {})
	return [] if here.is_empty() else level.get_children().filter(func(node: Node) -> bool: return node is Sprite2D and node.texture and here.get(key_of(node), []))


## Blood is a little drier.
func dries(level: Level) -> void:
	for node: Node in level.get_children():
		if node is Sprite2D and coat_of(node):
			coat_of(node).queue_redraw()


func to_save() -> Dictionary:
	return {all = all, wiped = wiped, known = known, in_hands = in_hands}.duplicate(true)


func from_save(kept: Dictionary) -> void:
	all = kept.get("all", {})
	wiped = kept.get("wiped", {})
	known = kept.get("known", {})
	in_hands = kept.get("in_hands", [])
	_marks.clear()


## The stains on one thing, above its picture.
class Coat:
	extends Node2D
	static var _art := {}
	## One for each picture, so that ten doors are still drawn in one go.
	static var _looks := {}
	var stains := []
	var faded := []
	var _traces: Traces
	var _sprite: Sprite2D

	static func picture(called: String) -> Texture2D:
		if not _art.has(called):
			_art[called] = load("res://art/%s.png" % called)
		return _art[called]

	static func hour_of(one: Array) -> float:
		var hour: float = one[3] if one[0] == "art" else one[6]
		return hour if hour < LONG_AGO else -48.0

	static func box_of(one: Array) -> Rect2:
		match one[0]:
			"art": return Rect2(Vector2(one[1], one[2]), picture(one[4]).get_size())
			"hole": return Rect2(one[1] - 5.0, one[2] - 5.0, 11.0, 11.0)
			"speck": return Rect2(one[1], one[2], one[3], one[4])
			"run": return Rect2(one[1], one[2], one[5], one[3])
		return Rect2(one[1] - one[3], one[2] - 5.0, one[3] * 2.0, 10.0)

	func wear(sprite: Sprite2D, now_on: Array, old: Array, traces: Traces) -> void:
		stains = now_on
		faded = old
		_traces = traces
		visibility_layer = sprite.visibility_layer & (PixelRenderer.ART | PixelRenderer.ACTOR)
		if _sprite != sprite:
			_sprite = sprite
			if get_parent() == sprite:
				sprite.texture_changed.connect(_fit)
		_fit()
		set_process(true)
		queue_redraw()

	func _fit() -> void:
		if _sprite.texture == null:
			return
		var id := [_sprite.texture.get_rid(), _sprite.flip_h, _sprite.centered, _sprite.offset]
		if not _looks.has(id):
			var look := ShaderMaterial.new()
			look.shader = preload("res://shaders/soaked.gdshader")
			look.set_shader_parameter("thing", _sprite.texture)
			look.set_shader_parameter("from", _sprite.get_rect().position)
			look.set_shader_parameter("size", _sprite.get_rect().size)
			look.set_shader_parameter("turned", _sprite.flip_h)
			look.set_shader_parameter("is_made_of", Soaked.made_of(Hauling.picture_of(_sprite)))
			_looks[id] = look
		material = _looks[id]

	## Runs get longer and pools wider, for a while.
	func _process(delta: float) -> void:
		var moves := false
		for one: Array in stains:
			if one[0] == "run" and one[3] < one[4]:
				one[3] = minf(one[3] + RUNS_AT * delta * (0.4 + 0.6 * fposmod(one[1] * 0.37, 1.0)), one[4])
				moves = true
			elif one[0] == "pool" and one[3] < one[5]:
				one[3] = minf(one[3] + one[4] * delta, one[5])
				moves = true
		if moves:
			queue_redraw()
		else:
			set_process(false)

	func _draw() -> void:
		for one: Array in faded:
			_draw_one(one, Color(Scars.DRY, FADED))
		for one: Array in stains:
			_draw_one(one, Color.WHITE if one[0] == "art" and one[3] >= LONG_AGO else Color.WHITE.lerp(Scars.DRY, clampf((_traces.now() - hour_of(one)) / Scars.DRIES, 0.0, 1.0)))

	func _draw_one(one: Array, tint: Color) -> void:
		match one[0]:
			"art":
				var box := box_of(one)
				if one[5]:
					box.size.x = -box.size.x
				draw_texture_rect(picture(one[4]), box, false, tint * (Scars.ITS if one[6] else Color.WHITE))
			"hole":
				Scars.Marks.bullet_hole(self, Vector2(one[1], one[2]), Scars.CHIPS[Soaked.made_of(Hauling.picture_of(_sprite))])
			"speck":
				draw_rect(box_of(one), KillFigure.RED[one[5]] * tint)
			"run":
				draw_rect(Rect2(one[1], one[2], one[5], roundf(one[3])), KillFigure.RED[1] * tint)
				draw_rect(Rect2(one[1], one[2] + roundf(one[3]) - 1.0, one[5], 2), KillFigure.RED[2] * tint)
			"pool":
				for y in range(-5, 6):
					var wide := int(one[3] * sqrt(maxf(0.0, 1.0 - y * y / 26.0)) + 2.0 * sin(y * 2.3 + one[1]))
					if wide > 0:
						draw_rect(Rect2(one[1] - wide, one[2] + y, wide * 2, 1), KillFigure.RED[1] * tint)
						if wide > 9 and absi(y) < 3:
							draw_rect(Rect2(one[1] - wide + 5, one[2] + y, wide * 2 - 10, 1), KillFigure.RED[2] * tint)
