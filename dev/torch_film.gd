extends Node
## Development only: people with a flashlight in the hand who stand, walk and run, as pictures for a film. Needs a screen
## (xvfb-run). After `--`: a folder. Each row: the usual picture of a body, then the same with the light.

const SIZE := Vector2i(560, 560)
const FRAMES := 64
const RATE := 30.0
const PEOPLE := [["", true, "tee_red jeans boots"], ["", false, "tee_white jacket slacks sneakers"], ["old", false, "shirt slacks boots"], ["", false, "tee_black slacks boots"]]
## Movement, how far a second and one round of it are.
const MOVES := [["idle", 0.0, 1.0], ["walk", 62.0, 64.0], ["run", 150.0, 88.0]]

var _shown := []


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	Careers.begin({})
	var view := SubViewport.new()
	view.size = SIZE
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.canvas_cull_mask = 0xffffffff
	add_child(view)
	var back := ColorRect.new()
	back.color = Color("7d8288")
	back.size = SIZE
	view.add_child(back)
	for row in PEOPLE.size():
		var one: Array = PEOPLE[row]
		var about := {career = "", body = one[0], woman = one[1], beard = 0, look = {}, wears = {}}
		for id: String in one[2].split(" "):
			about.wears[Item.new(id).slot()] = id
		for i in 6:
			_put(view, about, Vector2(45 + i * 94, 64 + row * 140), MOVES[i / 2], i % 2 == 1)
	for number in FRAMES + 30:
		for one: Dictionary in _shown:
			_show(one, number / RATE)
		await RenderingServer.frame_post_draw
		if number >= 30:
			view.get_texture().get_image().save_png("%s/%03d.png" % [words[0], number - 30])
	get_tree().quit()


func _put(view: Node, about: Dictionary, at: Vector2, move: Array, lit: bool) -> void:
	var build := FolkArms.build_of(about)
	var one := Node2D.new()
	one.position = at
	view.add_child(one)
	var body := Sprite2D.new()
	body.hframes = Wardrobe.COLUMNS
	body.vframes = Wardrobe.ROWS
	var look := FolkArms.look_of(about, str(about))
	body.texture = look.ahead if lit else Wardrobe.compose(FolkArms.wears_of(about), about.woman, false, false, 0, build)
	one.add_child(body)
	var torch: FolkTorch = null
	if lit:
		torch = FolkTorch.new("hand_torch")
		one.add_child(torch)
	_shown.append({body = body, torch = torch, look = look, build = build, move = move})


func _show(one: Dictionary, time: float) -> void:
	var clip: Array = Wardrobe.CLIPS[one.move[0]]
	var way: float = time * one.move[1]
	one.body.frame = clip[0] + (int(way / one.move[2] * clip[1]) % clip[1] if way else int(time * 6.0) % 8)
	if one.torch:
		one.torch.hold(one.body, one.look, one.build, 1.0, 1.0 / RATE)
