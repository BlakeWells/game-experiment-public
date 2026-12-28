extends Node2D
## Development only: how people sit, see Seats and WaitLook: on every seat there is, and every motion on the floor for several
## outfits and bodies, and a film of them settling down and getting up. Give the folder. Needs a window (xvfb-run).

const WHO := [{career = "office"}, {wears = {top = "work_shirt", trousers = "overalls", shoes = "boots", looks = "redbeard"}}, {career = "nurse", woman = true},
	{wears = {top = "tee_white", jacket = "cardigan", trousers = "slacks", shoes = "felt_shoes", looks = "old_dark dark"}, body = "old"},
	{career = "courier", wears = {}}, {woman = true, wears = {top = "tee_red", trousers = "jeans", shoes = "boots", bag = "bag", looks = "ponytail"}}]
const WIDE := 210
const HIGH := 124
const ACROSS := 7
const GROUND := 116.0


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	await _draw_seats(words[0])
	await _draw_floor(words[0])
	if not "still" in words:
		await _film(words[0])
	get_tree().quit()


func _draw_seats(to: String) -> void:
	var all := []
	for called: String in Seats.ON.keys() + InBed.MATTRESS.keys():
		if called in Seats.NO_SEAT:
			continue
		var picture := load("res://art/%s.png" % called) as Texture2D
		var rows: Array = Seats.ON.get(called, [[Seats.BED_ENDS, picture.get_width() - 14, InBed.MATTRESS.get(called, 0), 0]])
		for i in rows.size() if rows.size() < 3 else 1:
			all.append([picture, rows[i]])
	var view := _view(all.size())
	for i in all.size():
		var picture: Texture2D = all[i][0]
		var row: Array = all[i][1]
		var corner := Vector2(i % ACROSS * WIDE + 8, i / ACROSS * HIGH + GROUND)
		var sprite := Sprite2D.new()
		sprite.texture = picture
		sprite.centered = false
		sprite.position = corner - Vector2(0, picture.get_height())
		view.add_child(sprite)
		var x: float = (row[0] + row[1]) / 2.0 + (picture.get_width() if row[0] < 0 else 0)
		_put(view, WHO[i % WHO.size()], corner + Vector2(x, 0), "seat", i, 0.0, 1.0, row[3] if row[3] else 1.0, minf(picture.get_height() - row[2], Seats.HIGHEST))
	await _save(view, to + "/seats.png")


func _draw_floor(to: String) -> void:
	var all := []
	for kind: String in ["floor", "leans", "props", "sad_floor", "sad_leans", "sad_props", "sad_seat", "seat", "tended"]:
		for which in WaitLook.MOTIONS[kind].size():
			var steps: Array = WaitLook.MOTIONS[kind][which]
			for step: Array in steps.slice(0, -1):
				all.append([kind, which, step[0] + 0.001, 1.0])
	for down: float in [0.15, 0.3, 0.45, 0.6, 0.75, 0.9]:
		all.append(["floor", 0, 0.0, down])
	for down: float in [0.15, 0.3, 0.45, 0.6, 0.75, 0.9]:
		all.append(["leans", 0, 0.0, down])
	for number in WHO.size():
		var view := _view(all.size())
		for i in all.size():
			var at := Vector2(i % ACROSS * WIDE + 70, i / ACROSS * HIGH + GROUND)
			_put(view, WHO[number], at, all[i][0], all[i][1], all[i][2], all[i][3], 1.0, 28.0)
		await _save(view, to + "/sits_%d.png" % number)


## [picture of what they sit on, its left edge from them, motion, which, how high the seat is].
const FILM := [["", 0, "floor", 0, 0.0], ["", 0, "floor", 1, 0.0], ["", 0, "floor", 2, 0.0], ["wall", 0, "leans", 0, 0.0], ["wall", 0, "props", 0, 0.0], ["wall", 0, "props", 1, 0.0], ["bed", -80, "seat", 0, 38.0], ["folding_chairs", -58, "seat", 1, 28.0], ["bed", -80, "seat", 2, 38.0]]


func _film(to: String) -> void:
	var view := _view(ACROSS)
	view.size = Vector2i(WIDE * 3, 480)
	(view.get_child(0) as ColorRect).size = view.size
	var all := []
	for i in FILM.size():
		var at := Vector2(i % 3 * WIDE + 90, i / 3 * 160 + 150)
		if FILM[i][0] == "wall":
			var wall := ColorRect.new()
			wall.color = Color("3f474f")
			wall.position = at - Vector2(Seats.BACK + 12, 145)
			wall.size = Vector2(12, 145)
			view.add_child(wall)
		elif FILM[i][0]:
			var sprite := Sprite2D.new()
			sprite.texture = load("res://art/%s.png" % FILM[i][0])
			sprite.centered = false
			sprite.position = at + Vector2(FILM[i][1] if FILM[i][2] == "seat" else -Seats.BACK - sprite.texture.get_width(), -sprite.texture.get_height())
			view.add_child(sprite)
		_put(view, WHO[(i + 1) % WHO.size()], at, FILM[i][2], FILM[i][3], 0.0, 0.0, 1.0, FILM[i][4])
		all.append(view.get_child(-1))
	for i in 360: # 20 a second
		for k in all.size():
			var body: Sprite2D = all[k]
			var waits := body.get_child(-1) as WaitLook
			var about: Dictionary = Folk.DATA.merged(WHO[(k + 1) % WHO.size()], true)
			waits.go(FILM[k][2] if i > 12 and i < 330 else "")
			waits.live(0.05)
			var look := FolkArms.look_of(about, Folk.key_of(about))
			var is_drawn := waits.show_on(look, about, Folk.key_of(about), 1.0, Folk.FEET, [] as Array[Vector3])
			body.texture = look.ahead if is_drawn else Folk.dressed(about)
			body.frame = DollArms.NOTHING if is_drawn else 0
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/film_%03d.png" % [to, i])


func _view(many: int) -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(WIDE * ACROSS, HIGH * ceili(many / float(ACROSS)))
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(view)
	var back := ColorRect.new()
	back.color = Color("5a646e")
	back.size = view.size
	view.add_child(back)
	return view


func _put(view: SubViewport, who: Dictionary, at: Vector2, kind: String, which: int, second: float, down: float, side: float, high: float) -> void:
	var about: Dictionary = Folk.DATA.merged(who, true)
	var key := Folk.key_of(about)
	var look := FolkArms.look_of(about, key)
	var body := Sprite2D.new()
	body.texture = look.ahead
	body.hframes = Wardrobe.COLUMNS
	body.vframes = Wardrobe.ROWS
	body.position = at - Vector2(0, Folk.FEET)
	view.add_child(body)
	var waits := WaitLook.new(body, 0)
	body.add_child(waits)
	waits.go(kind)
	waits.high = high
	waits._which = which
	waits._there = down
	waits._time = second
	waits.show_on(look, about, key, side, Folk.FEET, [] as Array[Vector3])
	body.frame = DollArms.NOTHING


func _save(view: SubViewport, path: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(path)
	view.queue_free()
