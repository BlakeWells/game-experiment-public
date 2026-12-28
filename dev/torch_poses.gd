extends Node
## Development only: everybody's body and clothes with a flashlight in the hand, to be looked at by eye. In each row the usual picture
## first, then holding the light while standing, setting off, walking, stopping and running. Needs a screen (xvfb-run). After `--`: a folder, and a body or
## "woman" or "man" to see only those.

const WIDE := 84
const TALL := 116
const COUNT := 14


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	Careers.begin({})
	var rows := []
	for body: String in ["man", "woman"] + Wardrobe.BUILDS.keys():
		if words.size() > 1 and words[1] != body:
			continue
		for career: String in Careers.ALL:
			rows.append({career = career, body = body, woman = body == "woman", beard = 0, look = {}})
		for one: Dictionary in Residents.all(): # what those without a career wear
			if one.get("wears", "") and (one.get("body", "") == body if Wardrobe.BUILDS.has(body) else one.get("body", "") == "" and one.get("woman", false) == (body == "woman")):
				var about := {career = "", body = body, woman = body == "woman", beard = 0, look = {}, wears = Residents.wears_of(one)}
				rows.append(about)
	var i := 0
	while i < rows.size():
		var shown := rows.slice(i, i + 12)
		var view := SubViewport.new()
		view.size = Vector2i(WIDE * COUNT, TALL * 6)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view.canvas_cull_mask = 0xffffffff
		add_child(view)
		var back := ColorRect.new()
		back.color = Color("7d8288")
		back.size = view.size
		view.add_child(back)
		for n in shown.size():
			_row(view, shown[n], Vector2(n % 2 * WIDE * COUNT / 2.0, n / 2 * TALL))
		for wait in 3:
			await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.resize(image.get_width() * 2, image.get_height() * 2, Image.INTERPOLATE_NEAREST)
		image.save_png("%s/torch_%s_%d.png" % [words[0], shown[0].body, i / 12])
		view.queue_free()
		i += 12
	get_tree().quit()


func _row(view: Node, about: Dictionary, at: Vector2) -> void:
	var build := FolkArms.build_of(about)
	var look := FolkArms.look_of(about, str(about))
	for n in COUNT / 2:
		var one := Node2D.new()
		one.position = at + Vector2(WIDE * (n + 0.5) - 6, TALL / 2.0)
		view.add_child(one)
		var body := Sprite2D.new()
		body.hframes = Wardrobe.COLUMNS
		body.vframes = Wardrobe.ROWS
		body.texture = Wardrobe.compose(FolkArms.wears_of(about), about.woman, false, false, 0, build) if n == 0 else look.ahead
		body.frame = [0, 0, 10, 20, 31, 35, 66][n]
		one.add_child(body)
		if n:
			var torch := FolkTorch.new(FolkTorch.KINDS[n % 4])
			one.add_child(torch)
			for i in 30:
				torch.hold(body, look, build, 1.0, 0.1)
