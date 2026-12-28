class_name CameraPicture
extends Node
## The picture of one wall camera, only while somebody looks at it: a few small, flat, dark and grainy pictures
## a second. The place itself is not running, so its sprites are drawn one by one into a small view, and a
## shader adds the light of its lamps.

const SIZE := Vector2i(250, 134)
## How much smaller things are than in the room.
const SMALLER := 0.62
const EVERY := 0.25
const MOST_LAMPS := 12
## Where the building has cameras. A laptop that names no places gets them all.
const HALLS := ["hallway", "hall_25_west", "hall_24_north", "hall_24_south", "hall_24_west", "hall_26_north", "hall_26_west", "hall_23_north", "hall_23_east", "hall_23_south", "hall_23_west",
	"hall_22_north", "hall_22_east", "hall_22_west", "hall_21_north", "hall_21_south", "hall_21_west", "hall_20_north", "hall_20_east", "hall_20_south", "hall_20_west"]

## Whether the survivor looks at it. Otherwise nobody notices that somebody does, and nothing is learned from it.
var is_seen := true
var cameras: Array[WallCamera] = []
var index := 0
var camera: WallCamera
var _game: Game
var _laptop: Laptop
## The numbers of the tripods it may show.
var _tags: Array = []
var _of_building: Array = []
var _to_load: Array = []
var _next := 0.0
var _view := SubViewport.new()
var _flat := Flat.new()


## Draws a place out of its sprites and plain areas.
class Flat extends Node2D:
	var level: Level
	var game: Game
	var corner := Vector2.ZERO
	## Whoever is there and is not on the screen anyway.
	var people := []
	## The camera itself is not in its own picture, and what is outside of these two is behind a wall.
	var by: WallCamera
	var sees := Vector2(-INF, INF)

	func _draw() -> void:
		if level == null:
			return
		_draw_all(level, Transform2D(0.0, Vector2.ONE * SMALLER, 0.0, -corner * SMALLER), Color.WHITE)
		var mimic := game.mimic
		if mimic.state != Mimic.State.AWAY and mimic.place == level.scene_file_path:
			_draw_mimic(mimic)
		for who: Person in people:
			if is_instance_valid(who):
				_draw_all(who, Transform2D(0.0, Vector2.ONE * SMALLER, 0.0, -corner * SMALLER) * who.transform, Color.WHITE, true)
		_draw_walls()

	## One sees no further than the next wall or closed door.
	func _draw_walls() -> void:
		draw_set_transform_matrix(Transform2D.IDENTITY)
		var from := clampf((sees.x - corner.x) * SMALLER, 0.0, SIZE.x)
		var to := clampf((sees.y - corner.x) * SMALLER, 0.0, SIZE.x)
		draw_rect(Rect2(0, 0, from, SIZE.y), Color("050607"))
		draw_rect(Rect2(to, 0, SIZE.x - to, SIZE.y), Color("050607"))

	## `hidden`: also sprites that only show through what a shader makes of them, as people do.
	func _draw_all(node: Node, at: Transform2D, tint: Color, hidden := false) -> void:
		for child in node.get_children():
			var item := child as CanvasItem
			if item == null or not item.visible or item is PixelLight or item == by:
				continue
			var color := tint * item.modulate
			var here := at
			if item is Node2D:
				here = at * (item as Node2D).transform
			elif item is Control:
				here = at * Transform2D(0.0, (item as Control).position)
			draw_set_transform_matrix(here)
			if item is Sprite2D and (item as Sprite2D).texture:
				var sprite := item as Sprite2D
				var area := sprite.get_rect()
				if sprite.flip_h:
					draw_set_transform_matrix(here * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(area.position.x * 2.0 + area.size.x, 0)))
				var piece := sprite.texture.get_size() / Vector2(sprite.hframes, sprite.vframes)
				var from := sprite.region_rect if sprite.region_enabled else Rect2(piece * Vector2(sprite.frame_coords), piece)
				draw_texture_rect_region(sprite.texture, area, from, color if hidden else color * sprite.self_modulate)
			elif item is ColorRect:
				draw_rect(Rect2(Vector2.ZERO, (item as ColorRect).size), (item as ColorRect).color * color)
			_draw_all(item, here, color, hidden)

	## Nothing is wrong with who walks there.
	func _draw_person(mimic: Mimic) -> void:
		var seen: Array = mimic._guise.picture()
		if seen[0] == null:
			return
		var size: Vector2 = seen[1].size
		draw_set_transform_matrix(Transform2D(0.0, Vector2(signf(mimic.facing) * SMALLER, SMALLER), 0.0, (Vector2(mimic.x - size.x / 2.0 * signf(mimic.facing), level.floor_top + 30.0 - size.y) - corner) * SMALLER))
		draw_texture_rect_region(seen[0], Rect2(Vector2.ZERO, size), seen[1])

	## Never clear: a dark shape in strips that do not fit together.
	func _draw_mimic(mimic: Mimic) -> void:
		if mimic.looks_human():
			_draw_person(mimic)
			return
		var piece := mimic.texture.get_size() / Vector2(mimic.hframes, mimic.vframes)
		var from := piece * Vector2(mimic.frame_coords)
		var strip := 9.0
		for y in range(0, int(piece.y), int(strip)):
			var off := randf_range(-9.0, 9.0) if randf() < 0.35 else randf_range(-1.5, 1.5)
			draw_set_transform_matrix(Transform2D(0.0, Vector2.ONE * SMALLER, 0.0, (Vector2(mimic.x - piece.x / 2.0 + off, level.floor_top + 30.0 - Mimic.FEET + y) - corner) * SMALLER))
			if randf() > 0.12:
				draw_texture_rect_region(mimic.texture, Rect2(Vector2.ZERO, Vector2(piece.x, strip)), Rect2(from + Vector2(0, y), Vector2(piece.x, strip)), Color(0.05, 0.05, 0.05))


## The wall cameras in these places, and the tripods with these numbers. `laptop` can be null.
func setup(game: Game, laptop: Laptop, tags := [], places := []) -> void:
	_game = game
	_laptop = laptop
	_tags = tags
	_of_building = places.duplicate()
	if laptop and laptop.cameras:
		_of_building = Array(laptop.camera_places) if laptop.camera_places else HALLS.filter(func(hall: String) -> bool: return Building.WIDTHS.has(hall) and Flats.exists(Building.place(hall))).map(Building.place)
	for found: Array in game.gadgets.all():
		if found[1][4].tag in tags and found[1][4].id == "tripod_camera" and not found[0] in _to_load:
			_to_load.append(found[0])
	_to_load.append_array(_of_building.filter(func(path: String) -> bool: return not path in _to_load))
	_view.size = SIZE
	_view.disable_3d = true
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_flat.game = game
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/camera_feed.gdshader")
	# The view draws the flat picture into a group, and the shader goes over the whole of it.
	var group := CanvasGroup.new()
	group.fit_margin = 0.0
	group.clear_margin = 0.0
	var all := ColorRect.new() # so that the group always covers the whole picture
	all.color = Color("050607")
	all.size = SIZE
	group.add_child(all)
	group.add_child(_flat)
	group.material = look
	_view.add_child(group)
	add_child(_view)


func is_looking_for_them() -> bool:
	return not _to_load.is_empty()


func picture() -> Texture2D:
	return _view.get_texture()


func turn_to(step: int) -> void:
	if cameras:
		index = posmod(index + step, cameras.size())
		_choose()


## The tripod with this number. False as long as it was not found.
func turn_to_tag(tag: int) -> bool:
	for i in cameras.size():
		if cameras[i] is TripodCamera and cameras[i].kept[4].tag == tag:
			index = i
			_choose()
			return true
	return not is_looking_for_them()


func name_of_it() -> String:
	return "%s, %s" % [camera.camera_name, camera.level().place_name] if camera is TripodCamera else camera.camera_name


## Whether anything comes from the camera that is shown.
func gets_picture() -> bool:
	return camera != null and Cctv.is_live(_game, camera)


func _choose() -> void:
	camera = cameras[index]
	_next = 0.0


## Somebody may fold up a tripod or put it elsewhere while it is watched.
func _forget_gone() -> void:
	if cameras.all(is_instance_valid):
		return
	cameras.assign(cameras.filter(is_instance_valid))
	if is_instance_valid(camera):
		index = cameras.find(camera)
		return
	camera = null
	index = clampi(index, 0, maxi(0, cameras.size() - 1))
	if cameras:
		_choose()


## Call in every frame in which somebody looks.
func look(delta: float) -> void:
	_forget_gone()
	if _to_load: # one place in each frame, because loading takes a moment
		_find(_game.place_called(_to_load.pop_front()))
		if camera == null and cameras:
			_choose()
	_next -= delta
	if camera == null or _next > 0.0:
		return
	_next = EVERY
	if not gets_picture():
		return
	if is_seen:
		camera.watched.emit(camera, EVERY)
	if _laptop:
		_laptop.watched.emit(camera, EVERY)
	var level := camera.level()
	var wide := Vector2(SIZE) / SMALLER
	_flat.level = level
	_flat.corner = Vector2(clampf(camera.place_in_level().x - wide.x / 2.0, 0.0, maxf(0.0, level.width - wide.x)), level.floor_bottom - wide.y + 8.0)
	_flat.by = camera
	_flat.sees = Vector2(-INF, INF)
	if camera is TripodCamera:
		_look_sideways(camera, level, wide.x)
	_flat.people = _pose(level.scene_file_path)
	_flat.queue_redraw()
	if is_seen:
		_game.findings.on_camera(level.scene_file_path, maxf(_flat.corner.x, _flat.sees.x), minf(_flat.corner.x + wide.x, _flat.sees.y), EVERY)
	var look_of: ShaderMaterial = (_flat.get_parent() as CanvasItem).material
	var lamps := PackedVector4Array()
	_find_lamps(level, level, lamps)
	look_of.set_shader_parameter("lamp_count", lamps.size())
	lamps.resize(MOST_LAMPS)
	look_of.set_shader_parameter("lamps", lamps)
	look_of.set_shader_parameter("grain", randf() * 100.0)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## A tripod sees what is in front of it, and nothing behind it.
func _look_sideways(by: TripodCamera, level: Level, wide: float) -> void:
	var x := by.place_in_level().x
	var to := Gadgets.wall_from(level, x, by.side())
	_flat.corner.x = x if by.side() > 0.0 else x - wide
	_flat.sees = Vector2(minf(x, to), maxf(x, to))


## People only take on their pose while they are on the screen. So the game is told for a moment that this place is.
func _pose(place: String) -> Array:
	var there := Behavior.everybody(_game).filter(func(who: Object) -> bool: return who is Person and who.place == place)
	for now: String in [place, ""]:
		_game.filmed = now
		for who: Person in there:
			if who is Convert:
				who.show_themselves()
			elif who is Soldier:
				who.show_himself(0.0)
	return there


func _find(level: Level) -> void:
	for node in level.find_children("*", "", true, false):
		if node is TripodCamera and node.kept[4].tag in _tags or node is WallCamera and not node is TripodCamera and level.scene_file_path in _of_building:
			cameras.append(node)


## Where in the picture, how wide the light is there, and how bright. Below 0 for glows without a cone.
func _find_lamps(level: Level, node: Node, found: PackedVector4Array) -> void:
	for child in node.get_children():
		if child is PixelLight and found.size() < MOST_LAMPS:
			var lamp := child as PixelLight
			var at := (WallCamera.place_of(lamp, level) - _flat.corner) * SMALLER
			var is_on := lamp.switched_on and (level.power or not lamp.needs_power)
			if is_on and at.x > -120.0 and at.x < SIZE.x + 120.0:
				var is_cone := lamp.kind == PixelLight.Kind.LAMP
				if lamp.kind == PixelLight.Kind.SIDES: # as a glow about as bright
					found.append(Vector4(at.x, at.y, lamp.reach * 0.33 * SMALLER, -0.6 * lamp.energy))
				else:
					found.append(Vector4(at.x, at.y, lamp.reach * SMALLER, (1.0 if is_cone else -1.0) * lamp.energy))
		_find_lamps(level, child, found)
