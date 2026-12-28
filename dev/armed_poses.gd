extends Node
## Development only: one row per outfit in every pose of holding a gun, drawn with the real arms, to be looked at by
## eye. Each row starts with the picture that the arm is cut from. Needs a screen (xvfb-run). After `--`: a folder and, to
## see less, names of careers, of clothes, or "careers", "tops", "over". The gun is the pistol, or the one that is named.

const WIDE := 84
const TALL := 96
const ROWS := 12
const COUNT := 12
## Clothes that are no items, so nobody can put them on: people of the game who only look like this.
const SUITS := [{top = "charcoal_suit", trousers = "charcoal_trousers", shoes = "dress", looks = "silver"}, {top = "black_suit", trousers = "slacks", shoes = "dress", looks = "shades"},
	{top = "black_suit", trousers = "slacks", shoes = "dress", looks = "fade dark"},
	{top = "detective_shirt", jacket = "police_vest", trousers = "police_trousers", shoes = "police_boots", belt = "tool_belt", bag = "police_pack", looks = "inspector"},
	{top = "police_shirt", jacket = "police_vest", trousers = "police_trousers", shoes = "police_boots", hands = "police_gloves", looks = "lieutenant"}]

## The gun, and in which poses: name, picture of the body, grip, barrel, other hand on the gun, whether the head looks back.
var _kind: Dictionary = Guns.ALL.p12
var _poses := []


## The same spots that GunHands uses.
func _choose(gun: String) -> void:
	_kind = Guns.ALL[gun]
	var up := func(angle: float) -> Vector2: return Vector2(_kind.reaches, 0).rotated(angle) + Guns.turns_around(_kind, angle)
	var hand: Vector2 = _kind.supports
	_poses = [["low", 0, _kind.ready[0], _kind.ready[1], hand], ["walks", 17, _kind.ready[0], _kind.ready[1], hand],
		["runs", 65, _kind.running[0], _kind.running[1], hand], ["level", 0, up.call(0.0), 0.0, hand],
		["up", 0, up.call(-0.75), -0.75, hand], ["down", 21, up.call(0.6), 0.6, hand],
		["magazine", 0, _kind.works[0], _kind.works[1], _kind.well + _kind.comes_out], ["turns", 0, _kind.turns[0], _kind.turns[1], hand],
		["crouches", 82, _kind.low[0], _kind.low[1], hand], ["goes down", 77, _kind.low[0], _kind.low[1], hand],
		["looks back", 0, up.call(0.0), 0.0, hand, true], ["crouches, looks back", 82, _kind.low[0], _kind.low[1], hand, true]]


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	_choose("p12")
	for word in words.duplicate():
		if Guns.ALL.has(word):
			_choose(word)
			words.remove_at(words.find(word))
	var rows := []
	for career: String in Careers.ORDER:
		for top: String in Careers.ALL[career].tops:
			rows.append(["careers", career, [top] + Careers.ALL[career].worn])
	for id: String in Item.ALL:
		var slot: String = Item.ALL[id].get("slot", "")
		if slot == "top":
			rows.append(["tops", id, [id, "jeans", "sneakers"]])
		elif slot in ["jacket", "bag", "shoulder", "hands", "face"]:
			rows.append(["over", id, ["shirt_plain", "jeans", "sneakers", id]])
	for wears: Dictionary in SUITS:
		rows.append(["suits", wears.looks, [], wears])
	var wanted := words.slice(1)
	if wanted:
		rows = rows.filter(func(row: Array) -> bool: return row[0] in wanted or row[1] in wanted)
	for woman: bool in [false] if wanted == PackedStringArray(["suits"]) else [false, true]:
		Careers.is_woman = woman
		for from in range(0, rows.size(), ROWS):
			await _sheet(rows.slice(from, from + ROWS), "%s/%s_%s_%02d.png" % [words[0], "woman" if woman else "man", rows[0][0], from / ROWS])
	get_tree().quit()


func _sheet(rows: Array, to: String) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(WIDE * (COUNT * 2 + 4), TALL * rows.size())
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(view)
	var ground := ColorRect.new()
	ground.color = Color("7f8a94")
	ground.size = view.size
	view.add_child(ground)
	for i in rows.size():
		var inventory := Inventory.new()
		for id: String in rows[i][2]:
			var item := Item.new(id)
			if item.slot() in Item.SLOTS:
				inventory.worn[Item.SLOTS.find(item.slot())] = item
		print("%s, row %d: %s %s" % [to.get_file(), i, rows[i][1], rows[i][2]])
		var strip := Node2D.new() # nothing of one row hangs into the next
		view.add_child(strip)
		strip.position.y = i * TALL
		_put(strip, Wardrobe.compose(rows[i][3], false) if rows[i].size() > 3 else Wardrobe.dress(inventory), ArmedLook.FROM, Vector2(WIDE / 2 - 12, 70), 1.0)
		var plain := Wardrobe.compose(rows[i][3], false, true) if rows[i].size() > 3 else Wardrobe.dress(inventory, true) # looks back without a gun: standing, crouched, and crouched looking ahead
		for k in 3:
			_put(strip, plain if k < 2 else Wardrobe.compose(rows[i][3], false) if rows[i].size() > 3 else Wardrobe.dress(inventory), [0, 82, 82][k], Vector2(WIDE * (COUNT * 2 + 1.5 + k) - 12, [70, 27, 27][k]), 1.0)
		var look := Wardrobe.armed(rows[i][3], false) if rows[i].size() > 3 else Wardrobe.dress_armed(inventory)
		for k in COUNT * 2:
			var pose: Array = _poses[k % COUNT]
			var side := 1.0 if k < COUNT else -1.0
			var at := Vector2(WIDE * (k + 1.5) - 12 * side, 70 if pose[1] < 77 else 27)
			var body := _put(strip, look.back if pose.size() > 5 else look.ahead, pose[1], at, side)
			var arms := Arms.new()
			body.add_child(arms)
			arms.wear(look.pieces)
			arms.position = ArmedLook.spot_in(pose[1], ArmedLook.SHOULDER) * Vector2(side, 1)
			arms.scale.x = side
			var gun := Sprite2D.new()
			gun.texture = _kind.picture
			gun.hframes = _kind.pictures
			gun.centered = false
			gun.offset = -_kind.grip
			gun.position = pose[2]
			gun.rotation = snappedf(pose[3], Arms.STEP)
			arms.holds.add_child(gun)
			arms.near = pose[2]
			arms.near_turn = pose[3]
			arms.far = pose[2] + (pose[4] as Vector2).rotated(pose[3])
			arms.far_turn = pose[3]
			arms.update()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var picture := view.get_texture().get_image()
	picture.resize(picture.get_width() * 2, picture.get_height() * 2, Image.INTERPOLATE_NEAREST)
	picture.save_png(to)
	view.queue_free()


func _put(on: Node, sheet: Texture2D, number: int, at: Vector2, side: float) -> Sprite2D:
	var body := Sprite2D.new()
	body.texture = sheet
	body.region_enabled = true # no legs in the row below
	body.region_rect = Rect2(Wardrobe._cell(number)).grow_individual(0, 0, 0, -48 if number < 77 else 0)
	body.offset.y = -24 if number < 77 else 0
	body.flip_h = side < 0.0
	body.position = at
	on.add_child(body)
	return body
