class_name PixelRenderer
extends TextureRect
## Draws the room at low resolution in steps: flat art, light, glow, reflections.
## Anything placed in the room scene is lit without extra work. Which picture a
## node appears in depends on its visibility layer:
##   layer 1  the flat art
##   layer 2  things that block light and get a bright edge (people, plants)
##   layer 3  things that shine by themselves (screens, signs)
##   layer 4  the survivor, who is placed on screen separately from the room

## Camera distances to choose from: how many pixels of the room fit on screen, and the top row shown.
const VIEWS := [
	{size = Vector2i(640, 360), top = 18.0},
	{size = Vector2i(480, 270), top = 82.0},
]
## Measurements that each place passes on to the shaders.
const MEASURES := ["floor_top", "floor_bottom", "window_top", "ceiling", "feet_y", "city_y", "gloom", "reflection", "haze", "daylight"]
const ART := 1
const OCCLUDER := 2
const SCREEN := 4
const ACTOR := 8
## How opaque the lamps of card readers and the like are drawn, which are both art and screen. By that `lit` knows them, and
## hides them behind whatever stands in front. What only shines, without a picture in the art, keeps shining through.
const SOLID := 0.98
## Extra columns drawn beside the visible area. The room is drawn in steps of 4 pixels and slid
## the rest of the way at the end, so its lighting stays locked to the walls.
const MARGIN := 8
const STEP := 4.0
## Seconds the camera is behind.
const CAMERA_LAG := 0.16
## How far sunlight and fires from a window can still be seen.
const WINDOW_REACH := 460.0
## Things this far outside the picture still throw their shadow into it.
const SHADOWS_FROM := 240
## How much light of the ceiling lamps comes back from floor and walls in halls. It is only for the eye: nobody sees more or is seen
## more by it (see Brightness). The designer picked "A little", 1.2, on 27 Dec; 3.0 was the brighter one.
const HALLS_BOUNCE := 1.2
const CITY_DETAIL := Vector2i(2, 1) # finer sideways only, which is the way it glides

var camera := Vector2.ZERO
var view_index := 0
var story: CityStory
var _views := {}
var _materials := {}
var _time := 0.0
var _shown_from := Vector2.ZERO
## The camera follows the survivor softly, so a change of speed never jolts the whole picture.
var _follow := INF
var _followed := 0.0
## How far the view is moved ahead of the survivor.
var reached := 0.0


## Call once, before anything else. Takes ownership of everything that has to be drawn.
func setup(world: Node2D) -> void:
	var big := _drawn_size()
	var small := big / 4
	# Each picture is a child of the one that uses it, so Godot draws them in the right order.
	var chain: Node = self
	for step: Array in [
		["final", big, false], ["glow_v", small, true], ["glow_h", small, true],
		["bounce_v", small, true], ["bounce_h", small, true], ["lit", big, true], ["light", big, true],
		["shadow", Vector2i(512, 13), true],
	]:
		chain = _add_view(chain, step[0], step[1], step[2])
	for view_name: String in ["art", "occluders", "screens", "actor", "city"]:
		_add_view(chain, view_name, view_size() * CITY_DETAIL if view_name == "city" else big, false)
	_add_view(chain, "casters", big + Vector2i(SHADOWS_FROM * 2, 0), false)

	_views.art.add_child(world)
	_views.art.canvas_cull_mask = ART
	for other: String in ["occluders", "casters", "screens", "actor"]:
		_views[other].world_2d = _views.art.world_2d
	_views.occluders.canvas_cull_mask = OCCLUDER
	_views.casters.canvas_cull_mask = OCCLUDER
	_views.screens.canvas_cull_mask = SCREEN
	_views.actor.canvas_cull_mask = ACTOR

	_pass("city", "city", {
		far_row = load("res://art/city_far.png"), mid_row = load("res://art/city_mid.png"),
		low_row = load("res://art/city_low.png"), near_row = load("res://art/city_near.png"),
	})
	_pass("shadow", "shadow", {occluders = _tex("casters")})
	_pass("light", "light", {occluders = _tex("occluders"), shadows = _tex("shadow")})
	_pass("lit", "lit", {
		art = _tex("art"), light = _tex("light"), actor = _tex("actor"),
		screens = _tex("screens"), city = _tex("city"),
	})
	var px := Vector2.ONE / Vector2(small)
	_pass("bounce_h", "blur", {art = _tex("art"), light = _tex("light"), mode = 2, radius = 9.5, direction = Vector2(px.x, 0)})
	_pass("bounce_v", "blur", {source = _tex("bounce_h"), radius = 9.5, direction = Vector2(0, px.y)})
	_pass("glow_h", "blur", {source = _tex("lit"), mode = 1, radius = 2.5, direction = Vector2(px.x, 0)})
	_pass("glow_v", "blur", {source = _tex("glow_h"), radius = 2.5, direction = Vector2(0, px.y)})
	_pass("final", "final", {
		lit = _tex("lit"), art = _tex("art"), actor = _tex("actor"), city = _tex("city"), occluders = _tex("occluders"),
		bounce = _tex("bounce_v"), glow = _tex("glow_v"),
	})
	texture = _tex("final")
	var upscale := ShaderMaterial.new()
	upscale.shader = load("res://shaders/upscale.gdshader")
	upscale.set_shader_parameter("city", _tex("city"))
	material = upscale


## Call when the player arrives in another place.
func use_level(level: Level) -> void:
	_follow = INF
	var is_hall := Building.HALLS.values().any(func(halls: Array) -> bool: return Building.short(level.scene_file_path) in halls)
	_materials.light.set_shader_parameter("lamp_bounce", HALLS_BOUNCE if is_hall else 0.0)
	for node: Node in level.get_children():
		if node is ColorRect and node.visibility_layer == ART | SCREEN:
			node.self_modulate.a = SOLID
	for view_name: String in _materials:
		for key: String in MEASURES:
			_materials[view_name].set_shader_parameter(key, level.get(key))


## Smoke in the light of the place that is shown, while it changes.
func set_haze(haze: float) -> void:
	for view_name: String in _materials:
		_materials[view_name].set_shader_parameter("haze", haze)


## Lets the picture fall away except where the eyes go. `amount` is 0 to 1.
func concentrate(amount: float, eyes: Vector2, gaze: Vector2, radius: float) -> void:
	var show_on := material as ShaderMaterial
	show_on.set_shader_parameter("look", amount)
	show_on.set_shader_parameter("eyes", eyes - _shown_from)
	show_on.set_shader_parameter("gaze", gaze - _shown_from)
	show_on.set_shader_parameter("gaze_radius", radius)


## Night goggles: a flat green light that nothing else notices. 0 to 1.
func see_in_the_dark(amount: float) -> void:
	(_materials.light as ShaderMaterial).set_shader_parameter("goggles", amount)
	(material as ShaderMaterial).set_shader_parameter("night", amount)


## Hides something in the room: a murk hangs around it, and the whole picture gets a little darker.
func obscure(at: Vector2, murk: float, darker: float) -> void:
	var show_on := material as ShaderMaterial
	show_on.set_shader_parameter("murk_at", at - _shown_from)
	show_on.set_shader_parameter("murk", murk)
	show_on.set_shader_parameter("darker", darker)


## The picture is torn around these spots, and there the eye finds no hold: [x, y, how badly from 0 to 1, how far that reaches].
## A small one is a face. See Distortion.
func tear(spots: Array[Vector4]) -> void:
	var show_on := material as ShaderMaterial
	var data := PackedVector4Array()
	for spot in spots:
		if spot.z > 0.01:
			data.append(spot - Vector4(_shown_from.x, _shown_from.y, 0.0, 0.0))
	show_on.set_shader_parameter("warp_count", data.size())
	data.resize(Distortion.MOST)
	show_on.set_shader_parameter("warps", data)


## A screech from a point of the room: rings that bend the picture run away from there. `since` is how many seconds ago,
## `strong` and `dazed` go from 0 to 1.
func cry_out(at: Vector2, since: float, strong: float, dazed: float) -> void:
	var show_on := material as ShaderMaterial
	show_on.set_shader_parameter("cry_at", at - _shown_from)
	show_on.set_shader_parameter("cry_time", since)
	show_on.set_shader_parameter("cry", strong)
	show_on.set_shader_parameter("dazed", dazed)


## Static over the whole picture, 0 to 1.
func disturb(amount: float) -> void:
	(material as ShaderMaterial).set_shader_parameter("noise", amount)


## Where the survivor's view ends, see Sight.edges. Call after `update`.
func limit_view(edges: Vector4) -> void:
	var from := _shown_from.x
	(material as ShaderMaterial).set_shader_parameter("view", edges - Vector4(from, from, from, from))


## Where a point of the room is in the picture, from 0 to 1.
func in_picture(at: Vector2) -> Vector2:
	return (at - _shown_from) / Vector2(view_size())


## Where a point of the room is on screen.
func to_screen(at: Vector2) -> Vector2:
	return position + (at - _shown_from) * size.x / view_size().x


## Which point of the room is under a point of the screen.
func to_room(at: Vector2) -> Vector2:
	return (at - position) * view_size().x / size.x + _shown_from


## All the pictures it is made of, for measuring them.
func views() -> Array:
	return _views.values()


func view_size() -> Vector2i:
	return VIEWS[view_index].size


func _drawn_size() -> Vector2i:
	return view_size() + Vector2i(MARGIN, 0)


## Switches to another camera distance without rebuilding the room.
func set_view(index: int) -> void:
	view_index = index % VIEWS.size()
	var small := _drawn_size() / 4
	for view_name: String in _views:
		if view_name == "shadow":
			continue
		var blurred := view_name.begins_with("bounce") or view_name.begins_with("glow")
		_views[view_name].size = small if blurred else _drawn_size()
		if view_name == "casters":
			_views.casters.size = _drawn_size() + Vector2i(SHADOWS_FROM * 2, 0)
		if view_name == "city":
			_views.city.size = view_size() * CITY_DETAIL
		if _materials.has(view_name):
			(_views[view_name].get_child(-1) as ColorRect).size = _views[view_name].size
	for view_name: String in ["bounce_h", "glow_h"]:
		_materials[view_name].set_shader_parameter("direction", Vector2(1.0 / small.x, 0))
	for view_name: String in ["bounce_v", "glow_v"]:
		_materials[view_name].set_shader_parameter("direction", Vector2(0, 1.0 / small.y))


## Moves the view softly towards where the survivor is looking.
func reach_out(to: float, delta: float) -> void:
	reached = lerpf(reached, to, 1.0 - exp(-delta * 4.5))
	if absf(reached - to) < 0.3:
		reached = to


## Call every frame after everything has moved.
## For testing: what the camera follows in place of the survivor.
var watched := NAN
## And so far beside them, with so much more on the left and right of a room, for what lies over the picture then.
var beside := 0.0
var beyond := Vector2.ZERO


func update(clock: DayClock, level: Level, survivor: Survivor, flashlight: Flashlight, delta: float) -> void:
	var survivor_x := survivor.world_x if is_nan(watched) else watched
	_time += delta
	if absf(survivor_x - _follow) > 200.0:
		_follow = survivor_x
		_followed = survivor_x
	# Worked out exactly for the time passed, so uneven frames do not make the picture tremble.
	var behind := (survivor_x - _followed) / maxf(delta, 0.0001) * CAMERA_LAG
	_follow = survivor_x - behind + (_follow - _followed + behind) * exp(-delta / CAMERA_LAG)
	_followed = survivor_x
	if absf(survivor_x - _follow) < 0.02:
		_follow = survivor_x
	var exact := clampf(_follow + reached + beside - view_size().x / 2.0, level.start - beyond.x, level.width - view_size().x + beyond.y)
	camera.x = floorf(exact / STEP) * STEP
	var slid := exact - camera.x
	camera.y = roundf(VIEWS[view_index].top) + roundf(story.shake * sin(_time * 14.0))
	_shown_from = Vector2(exact, camera.y)
	for view_name: String in ["art", "occluders", "screens", "actor"]:
		_views[view_name].canvas_transform = Transform2D(0.0, -camera)
	_views.casters.canvas_transform = Transform2D(0.0, Vector2(SHADOWS_FROM, 0) - camera)

	var night := clock.night()
	var lamp_gain := 1.0 if level.lamps_work_by_day else night
	for view_name: String in _materials:
		var m: ShaderMaterial = _materials[view_name]
		m.set_shader_parameter("view_size", Vector2(_drawn_size()))
		m.set_shader_parameter("city_shift", roundf(slid))
		m.set_shader_parameter("city_width", float(view_size().x))
		m.set_shader_parameter("camera", camera)
		m.set_shader_parameter("night", night)
		m.set_shader_parameter("lamp_gain", lamp_gain)
		m.set_shader_parameter("sun", clock.sun())
		m.set_shader_parameter("ambient", clock.ambient())
	_materials.shadow.set_shader_parameter("view_size", Vector2(_views.casters.size))
	_materials.shadow.set_shader_parameter("camera", camera - Vector2(SHADOWS_FROM, 0))
	_materials.city.set_shader_parameter("sky", clock.sky())
	_materials.city.set_shader_parameter("shown", Vector2(view_size()))
	_materials.city.set_shader_parameter("camera", Vector2(exact + level.city_x, VIEWS[view_index].top + roundf(story.shake * sin(_time * 14.0))))
	_materials.lit.set_shader_parameter("dust", 0.0 if level.outdoors else 1.0)
	_materials.city.set_shader_parameter("glass", 0.0 if level.outdoors or not level.glazed else 1.0)
	story.send_to(_materials.city)
	var upscale: ShaderMaterial = material
	upscale.set_shader_parameter("shown", Vector2(view_size()))
	upscale.set_shader_parameter("room_shift", slid)
	upscale.set_shader_parameter("survivor_shift", slid - (survivor_x - floorf(survivor_x)))
	_materials.final.set_shader_parameter("bounce_gain", lerpf(4.0, 1.2, lamp_gain))

	var light: ShaderMaterial = _materials.light
	light.set_shader_parameter("sun_slant", clock.sun_slant())
	light.set_shader_parameter("survivor_x", survivor_x)
	light.set_shader_parameter("survivor_at", survivor.chest())
	light.set_shader_parameter("haunted_x", PixelLight.haunted_x if PixelLight.haunted_x < INF else -99999.0)
	light.set_shader_parameter("haunted_how", PixelLight.haunted_how)
	var torn := PackedVector2Array(PixelLight.torn.slice(0, 6))
	light.set_shader_parameter("torn_count", torn.size())
	torn.resize(6)
	light.set_shader_parameter("torn", torn)
	var energy: float = flashlight.kind.energy * lerpf(0.4, 1.0, lamp_gain) * flashlight.strength if flashlight.on and not flashlight.from_gun else 0.0
	for m: ShaderMaterial in [light, _materials.shadow]:
		m.set_shader_parameter("torch", Vector4(flashlight.at.x, flashlight.at.y, energy, flashlight.kind.reach))
		m.set_shader_parameter("torch_direction", flashlight.direction())
	_send_lights(light)
	_send_windows(light, level, lerpf(level.daylight, lerpf(level.daylight, 1.0, 0.5), clock.night())) # the moon is dim enough by itself
	_send_walls(light)


func _send_lights(light: ShaderMaterial) -> void:
	var spots := {PixelLight.Kind.LAMP: [], PixelLight.Kind.GLOW: [], PixelLight.Kind.DOOR_GAP: [], PixelLight.Kind.BEAM: []}
	var limit := {PixelLight.Kind.LAMP: 8, PixelLight.Kind.GLOW: 12, PixelLight.Kind.DOOR_GAP: 4, PixelLight.Kind.BEAM: 4}
	for node: PixelLight in get_tree().get_nodes_in_group("pixel_lights"):
		if _past_edge(node) < node.seen_from() and node.current_energy() > 0.0 and (node.kind != PixelLight.Kind.BEAM or node.is_visible_in_tree()): # guns are put away
			spots[PixelLight.Kind.LAMP if node.kind == PixelLight.Kind.SIDES else node.kind].append(node)
	for kind: int in spots:
		if spots[kind].size() > limit[kind]: # keep the nearest ones
			spots[kind].sort_custom(func(a: PixelLight, b: PixelLight) -> bool: return _past_edge(a) < _past_edge(b))
			spots[kind].resize(limit[kind])
		var data := PackedVector4Array()
		var colors := PackedVector3Array()
		var feet := PackedFloat32Array()
		var spreads := PackedFloat32Array()
		var halos := PackedFloat32Array()
		var longs := PackedFloat32Array()
		var tilts := PackedFloat32Array()
		var sides := PackedVector2Array()
		var ways := PackedVector2Array()
		for node: PixelLight in spots[kind]:
			var at := node.global_position
			var last := node.width if kind == PixelLight.Kind.DOOR_GAP else node.reach
			data.append(Vector4(at.x, at.y, node.shown_energy(), last))
			colors.append(Vector3(node.color.r, node.color.g, node.color.b))
			spreads.append(node.spread)
			sides.append(node.sides)
			ways.append(node.points)
			tilts.append(node.tilt if node.kind == PixelLight.Kind.SIDES else 0.0)
			halos.append(node.halo)
			longs.append(node.long)
			feet.append(1.0 if node.someone_outside else 0.0)
		var count := data.size()
		data.resize(limit[kind])
		colors.resize(limit[kind])
		feet.resize(limit[kind])
		spreads.resize(limit[kind])
		var key: String = {PixelLight.Kind.LAMP: "lamp", PixelLight.Kind.GLOW: "glow", PixelLight.Kind.DOOR_GAP: "gap", PixelLight.Kind.BEAM: "beam"}[kind]
		light.set_shader_parameter(key + "s", data)
		light.set_shader_parameter(key + "_colors", colors)
		light.set_shader_parameter(key + "_count", count)
		if kind == PixelLight.Kind.LAMP:
			_materials.shadow.set_shader_parameter("lamps", data)
			_materials.shadow.set_shader_parameter("lamp_count", count)
			light.set_shader_parameter("lamp_spreads", spreads)
			tilts.resize(limit[kind])
			sides.resize(limit[kind])
			light.set_shader_parameter("lamp_sides", sides)
			light.set_shader_parameter("lamp_tilts", tilts)
		if kind == PixelLight.Kind.BEAM:
			ways.resize(limit[kind])
			light.set_shader_parameter("beam_ways", ways)
			halos.resize(limit[kind])
			light.set_shader_parameter("beam_halos", halos)
			_materials.shadow.set_shader_parameter("beams", data)
			_materials.shadow.set_shader_parameter("beam_ways", ways)
			_materials.shadow.set_shader_parameter("beam_count", count)
		if kind == PixelLight.Kind.GLOW:
			halos.resize(limit[kind])
			light.set_shader_parameter("glow_halos", halos)
			longs.resize(limit[kind])
			light.set_shader_parameter("glow_longs", longs)
		if kind == PixelLight.Kind.DOOR_GAP:
			light.set_shader_parameter("gap_feet", feet)


## How far outside the picture a light is, or 0 inside it.
func _past_edge(node: PixelLight) -> float:
	var x := node.global_position.x
	return maxf(0.0, maxf(camera.x - x, x - camera.x - _drawn_size().x))


func _send_windows(light: ShaderMaterial, level: Level, daylight: float) -> void:
	var burning := story.fires()
	var windows := PackedVector2Array()
	var panes := PackedVector2Array()
	var fire := PackedFloat32Array()
	var open := PackedFloat32Array()
	var pane_open := PackedFloat32Array()
	for node: WindowLight in get_tree().get_nodes_in_group("window_lights"):
		var span := node.span()
		if span.y < camera.x - WINDOW_REACH or span.x > camera.x + view_size().x + WINDOW_REACH or windows.size() == 6:
			continue
		var strength := story.near_light
		for f: Vector4 in burning: # a fire only lights the room while it can be seen through the glass
			var at := fposmod(f.x - floorf((camera.x + level.city_x) * 0.14) + 512.0, 1024.0) - 512.0 + camera.x
			var outside := maxf(0.0, maxf(span.x - at, at - span.y))
			strength += f.z * exp(-pow(outside / 40.0, 2.0))
		var beat := 0.9 + 0.08 * sin(_time * 2.3) * sin(_time * 1.4) + 0.03 * sin(_time * 4.1)
		windows.append(span)
		open.append(maxf(node.open * daylight, 0.001) * (-1.0 if node.slats else 1.0))
		for pane in node.panes:
			pane_open.append(open[-1])
		panes.append_array(node.world_panes())
		fire.append(minf(strength, 1.2) * beat)
	var wall := null if level.outdoors else level.get_node_or_null("Wall") as Sprite2D
	light.set_shader_parameter("wall", wall.texture if wall else null)
	light.set_shader_parameter("wall_at", wall.global_position if wall else Vector2.ZERO)
	light.set_shader_parameter("wall_size", wall.texture.get_size() if wall and wall.texture else Vector2.ZERO)
	light.set_shader_parameter("window_count", windows.size())
	light.set_shader_parameter("pane_count", mini(panes.size(), 12))
	windows.resize(6)
	panes.resize(12)
	fire.resize(6)
	open.resize(6)
	pane_open.resize(12)
	light.set_shader_parameter("window_open", open)
	light.set_shader_parameter("pane_open", pane_open)
	light.set_shader_parameter("windows", windows)
	light.set_shader_parameter("panes", panes)
	light.set_shader_parameter("window_fire", fire)


func _send_walls(light: ShaderMaterial) -> void:
	var walls := PackedVector4Array()
	for door: SideDoor in get_tree().get_nodes_in_group("side_doors"):
		if walls.size() < 4:
			walls.append(door.light_wall())
	light.set_shader_parameter("wall_count", walls.size())
	walls.resize(4)
	light.set_shader_parameter("walls", walls)


func _add_view(parent: Node, view_name: String, size_px: Vector2i, hdr: bool) -> SubViewport:
	var view := SubViewport.new()
	view.name = view_name
	view.size = size_px
	view.use_hdr_2d = hdr
	view.transparent_bg = true
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	parent.add_child(view)
	_views[view_name] = view
	return view


func _pass(view_name: String, shader_name: String, parameters: Dictionary) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader_name)
	for key: String in parameters:
		m.set_shader_parameter(key, parameters[key])
	var rect := ColorRect.new()
	rect.size = _views[view_name].size
	rect.material = m
	_views[view_name].add_child(rect)
	_materials[view_name] = m


func _tex(view_name: String) -> ViewportTexture:
	return _views[view_name].get_texture()
