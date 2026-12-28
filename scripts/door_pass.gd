class_name DoorPass
extends Control
## A door in the back wall while people go through it: the leaf swings into the room behind it, they step into the doorway or
## out of it, and it falls shut again behind the last of them. Only for whoever looks on. It stands in place of the door's own
## picture and shows copies of the people: whoever goes in is in the other place already, and whoever comes out is hidden for as
## long as their `passing` is set, and does not walk on yet. `Person.enter` starts all of this, and `Mimic._go_through`. Both
## have what is asked for here: `show_now`, `pieces`, `walk_pictures`, `harm` and `rushes`.

## Seconds until it is open, in which somebody walks through, and until it is shut again.
const OPENS := 0.32
const WALKS := 0.4
const SHUTS := 0.38
## Whoever comes after somebody throws it open, so much faster.
const THROWN := 3.0
## How far a door swings, in radians, and how much shorter its free edge looks then.
const SWING := 1.42
const SHORTER := 9.0
## So near to a door they have to come in or go out.
const NEAR := 70.0
## How far up the picture the floor behind the door is, seen from where people walk, and from where on the frame hides them.
const BACK := 30.0
const FRAME_AT := 15.0
## The steps of one passage, as a part of the pictures of walking.
const STEPS := 5.0
## How dark they get in there, without and with the lights on. 1 is black.
const DARK := [0.72, 0.38]
## Wall and floor behind the door, the same way.
const INSIDE := [Color("0a0c10"), Color("4b4335")]
const INSIDE_FLOOR := [Color("1b1a1a"), Color("5c4a36")]
const EDGE := Color("464a53")
## Where the leaf is in pictures of doors that have their frame drawn with them.
const LEAVES := {"stair_door": Rect2(6, 6, 64, 152)}
const DOORS := ["door", "stair_door"]

var _door: Sprite2D
var _part := Rect2()
var _lit := false
## The lamp of the card reader is on the leaf: it does not hang in the air while the door is open.
var _on_leaf := []
var _open := 0.0
var _pace := 1.0
## Seconds that it still stands open with nobody in it.
var _stands := 0.0
## Each is who, a copy of what is seen of them, whether they come out, how far they are, and what they stood when it began.
var _people: Array[Dictionary] = []
var _glow := PixelLight.new()
## The stains on the door, and the same ones while it swings.
var _blood: Soaked.Coat
var _blood_on_leaf: Soaked.Coat
var _leaf := Node2D.new()
var _frame := Node2D.new()


## Somebody has just gone from one place to another. Shows it if one of the two is on screen and there is a door between them.
static func show_way(game: Game, who: Node2D, from: String, from_x: float, to: String, to_x: float) -> void:
	var here := game.shown_place()
	if here != from and here != to or from == to or not game.is_loaded(here):
		return
	var level := game.place_called(here)
	if not level.is_inside_tree() or who.low() > 0.0:
		return
	var comes_out := here == to
	var other := from if comes_out else to
	var picture := door_to(level, other, to_x if comes_out else from_x)
	if picture == null:
		return
	var passes := _at(picture)
	if passes == null:
		passes = DoorPass.new()
		passes._begin(game, level, picture, other)
	passes._add(who, comes_out)


## A boot has thrown it open: it stands like that for so long, and then falls to.
static func throw_open(game: Game, level: Level, picture: Sprite2D, other: String, seconds: float) -> void:
	var passes := _at(picture)
	if passes == null:
		passes = DoorPass.new()
		passes._begin(game, level, picture, other)
	passes._pace = THROWN
	passes._stands = seconds


## The picture of the door there that leads to another place, or null.
static func door_to(level: Level, other: String, x: float) -> Sprite2D:
	for node: Node in level.get_children():
		if node is RoomDoor and node.leads_to == other and node.is_a_door() and absf(node.position.x - x) < NEAR:
			for sprite: Node in level.get_children():
				if sprite is Sprite2D and _is_door(sprite) and absf(sprite.position.x + sprite.texture.get_width() / 2.0 - node.position.x) < sprite.texture.get_width() / 2.0:
					return sprite
	return null


static func _is_door(sprite: Sprite2D) -> bool:
	return sprite.texture != null and not sprite.centered and (_name_of(sprite) in DOORS or _name_of(sprite) in ["door_cracked", "door_broken", "door_metal", "door_metal_dented", "door_metal_broken", "door_hit", "door_shot", "door_metal_hit", "door_metal_shot"])


static func _name_of(sprite: Sprite2D) -> String:
	return sprite.texture.resource_path.get_file().get_basename()


static func _at(picture: Sprite2D) -> DoorPass:
	for node: Node in picture.get_parent().get_children():
		if node is DoorPass and node._door == picture and not node.is_queued_for_deletion():
			return node
	return null


func _begin(game: Game, level: Level, picture: Sprite2D, other: String) -> void:
	_door = picture
	_part = LEAVES.get(_name_of(picture), Rect2(Vector2.ZERO, picture.texture.get_size()))
	position = picture.position + _part.position
	size = _part.size
	mouse_filter = MOUSE_FILTER_IGNORE
	visibility_layer = PixelRenderer.ART
	var leaf := Rect2(position, size)
	var gap := false
	for node: Node in level.get_children():
		if node is PixelLight and node.kind == PixelLight.Kind.DOOR_GAP and node.position.x > leaf.position.x - 10.0 and node.position.x < leaf.end.x + 10.0:
			gap = gap or node.current_energy() > 0.05
		elif node is ColorRect and leaf.encloses(node.get_rect()):
			_on_leaf.append([node, node.visible])
		elif node is PixelLight and node.kind == PixelLight.Kind.GLOW and leaf.has_point(node.position):
			_on_leaf.append([node, node.energy])
	_lit = gap or game.building.is_hall(other) and game.building.has_power(other)
	_leaf.draw.connect(_draw_leaf)
	add_child(_leaf)
	_blood = Soaked.coat_of(picture)
	if _blood: # swings along with it
		_blood.visible = false
		_blood_on_leaf = Soaked.Coat.new()
		_blood_on_leaf.wear(picture, _blood.stains, _blood.faded, game.traces)
		_leaf.add_child(_blood_on_leaf)
	_frame.draw.connect(_draw_frame)
	_frame.show_behind_parent = true
	add_child(_frame)
	_glow.kind = PixelLight.Kind.GLOW
	_glow.color = Color(1.0, 0.82, 0.58)
	_glow.reach = 58.0
	_glow.halo = 0.35
	_glow.needs_power = false
	_glow.can_falter = false
	_glow.energy = 0.0
	_glow.position = size / 2.0
	add_child(_glow)
	picture.add_sibling(self)
	picture.self_modulate.a = 0.0


func _add(who: Node2D, comes_out: bool) -> void:
	if comes_out:
		who.show_now()
	var copy := _copy_of(who)
	add_child(copy.node)
	copy.merge({who = who, out = comes_out, way = 0.0, from = who.position.x - position.x, feet = who.position.y - position.y, harm = who.harm()})
	_pace = maxf(_pace, THROWN if who.rushes() else 1.0)
	if comes_out:
		who.passing = self
		who.visible = false
		who.stays = ((1.0 - _open) * OPENS + WALKS) / _pace
	_people.append(copy)
	_move(copy)


## Everything that is drawn of somebody right now, and the first picture and number of pictures of their walk, if they walk
## with nothing in their hands.
static func _copy_of(who: Node2D) -> Dictionary:
	var clip := Control.new() # what sticks out of the doorway is hidden by its frame
	clip.mouse_filter = MOUSE_FILTER_IGNORE
	var all := Node2D.new()
	clip.add_child(all)
	var bodies: Array[Sprite2D] = []
	var others := 0
	for sprite: Sprite2D in who.pieces():
		if sprite.texture == null or not _is_seen(sprite, who):
			continue
		var one := Sprite2D.new()
		for of: String in ["texture", "hframes", "vframes", "frame", "flip_h", "flip_v", "centered", "offset", "region_enabled", "region_rect", "material", "modulate", "self_modulate"]:
			one.set(of, sprite.get(of))
		one.transform = who.global_transform.affine_inverse() * sprite.global_transform
		all.add_child(one)
		if sprite.is_in_group("alive"): # they come from where nobody saw them, so how faded they were there says nothing, see Sight
			one.add_to_group("alive")
		if sprite.hframes > 6:
			bodies.append(one)
			if bodies.size() == 1 and who.get("stains"):
				var stains: Variant = who.stains # they may be gone before the door has shut
				one.draw.connect(func() -> void: Blood.paint(one, one.texture, Blood.cell_of(one), stains, one.flip_h))
		else:
			others += 1
	return {node = clip, all = all, bodies = bodies if others == 0 else [] as Array[Sprite2D], walk = who.walk_pictures()}


static func _is_seen(sprite: CanvasItem, who: Node2D) -> bool:
	var node: Node = sprite
	while node != who:
		if node is CanvasItem and not node.visible:
			return false
		node = node.get_parent()
	return true


func _process(delta: float) -> void:
	var goes_on := false
	for one in _people.duplicate():
		if one.out and one.way < 1.0 and not _still_comes(one):
			_let_out(one)
			continue
		if _open >= 1.0:
			one.way = minf(1.0, one.way + delta * _pace / WALKS)
		if one.way >= 1.0 and one.out:
			_let_out(one)
			continue
		goes_on = goes_on or one.way < 1.0
		_move(one)
	if _open >= 1.0:
		_stands -= delta
	goes_on = goes_on or _stands > 0.0
	_open = move_toward(_open, 1.0 if goes_on else 0.0, delta * _pace / OPENS if goes_on else delta / SHUTS)
	_show_lamp(_open < 0.03)
	_glow.energy = 0.55 * _swung() if _lit else 0.0
	_glow.switched_on = _glow.energy > 0.01
	_leaf.queue_redraw()
	_frame.queue_redraw()
	if _open <= 0.0 and not goes_on:
		queue_free()


## Whoever is hit, grabbed or taken elsewhere meanwhile is seen at once.
func _still_comes(one: Dictionary) -> bool:
	return is_instance_valid(one.who) and one.who.passing == self and one.who.is_shown() and one.who.harm() <= one.harm + 0.01


func _let_out(one: Dictionary) -> void:
	_people.erase(one)
	one.node.queue_free()
	if is_instance_valid(one.who) and one.who.passing == self:
		one.who.passing = null
		one.who.stays = 0.0
		one.who.show_now()


func _move(one: Dictionary) -> void:
	var deep: float = BACK * (1.0 - one.way if one.out else one.way)
	var at := lerpf(one.from, size.x / 2.0, 0.0 if one.out else smoothstep(0.0, 1.0, _open if one.way <= 0.0 else 1.0))
	if one.out:
		at = lerpf(size.x / 2.0, one.from, one.way)
	var is_in := deep > FRAME_AT
	var clip: Control = one.node
	clip.clip_contents = is_in
	clip.size = size + Vector2(0, 2)
	(one.all as Node2D).position = Vector2(roundf(at), one.feet - roundf(deep))
	var dark: float = DARK[int(_lit)] * smoothstep(FRAME_AT * 0.6, BACK, deep)
	clip.modulate = Color(1.0 - dark, 1.0 - dark, 1.0 - dark * 0.94)
	if one.way > 0.0 and one.walk.y > 0:
		for body: Sprite2D in one.bodies:
			body.frame = one.walk.x + posmod(int(one.way * STEPS), one.walk.y)
	# The leaf is behind whoever walks, and in front of whoever is still, or already, on the other side.
	move_child(clip, 0 if is_in and (one.way <= 0.0 or one.way >= 1.0) else -1)


func _swung() -> float:
	return smoothstep(0.0, 1.0, _open)


## It hangs on the left and swings away from the viewer, so its free edge gets shorter.
func _draw_leaf() -> void:
	var turned := _swung() * SWING
	var wide := maxi(4, roundi(size.x * cos(turned)))
	var shade := Color.WHITE.darkened(0.45 * sin(turned))
	if _blood:
		_blood_on_leaf.scale.x = wide / size.x
		_blood_on_leaf.position = -_part.position * _blood_on_leaf.scale
		_blood_on_leaf.modulate = shade
	for i in wide:
		var part := (i + 0.5) / wide
		var less := roundf(SHORTER * sin(turned) * part)
		_leaf.draw_texture_rect_region(_door.texture, Rect2(i + _door.offset.x, less, 1, size.y - less * 1.6), Rect2(_part.position.x + floorf(part * size.x), _part.position.y, 1, size.y), shade)
	if turned > 0.03:
		var less := roundf(SHORTER * sin(turned))
		_leaf.draw_rect(Rect2(wide, less, 2, size.y - less * 1.6), EDGE)


## What is seen of the other side, and the frame if it belongs to the door's picture.
func _draw_frame() -> void:
	var whole := _door.texture.get_size()
	if _part.size != whole:
		_frame.draw_texture(_door.texture, -_part.position)
	_frame.draw_rect(Rect2(Vector2.ZERO, size), INSIDE[int(_lit)])
	_frame.draw_rect(Rect2(0, size.y - 9, size.x, 9), INSIDE_FLOOR[int(_lit)])
	_frame.draw_rect(Rect2(0, size.y - 10, size.x, 1), INSIDE_FLOOR[int(_lit)].darkened(0.45))


func _show_lamp(on: bool) -> void:
	for one: Array in _on_leaf:
		if one[0] is ColorRect:
			one[0].visible = on and one[1]
		else:
			one[0].energy = one[1] if on else 0.0


## Also when the player leaves in the middle of it.
func _exit_tree() -> void:
	_show_lamp(true)
	if is_instance_valid(_door):
		_door.self_modulate.a = 1.0
	if is_instance_valid(_blood):
		_blood.visible = true
	for one in _people:
		if is_instance_valid(one.who) and one.who.passing == self:
			one.who.passing = null
			one.who.stays = 0.0
	queue_free()
