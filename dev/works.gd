extends "res://dev/police.gd"
## Development only: how officers and residents work with their hands (WorkArms). Without a folder: checks that every hand reaches
## what it holds and that the vest keeps its pixels. With a folder ending in "/" after `--`: pictures of each motion, and with
## FILM=<seconds> in the environment a film of the stairs of floor 20 (then with --fixed-fps 15, in a window).


func _ready() -> void:
	var what := OS.get_cmdline_user_args()[-1] if OS.get_cmdline_user_args() else ""
	if "/" in what:
		folder = what
		if OS.get_environment("FILM"):
			await super()
			return
		await _sheets()
	else:
		_check()
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _check() -> void:
	for motion: String in WorkArms.WORKS:
		var takes := WorkArms.lasts_for(motion)
		var most := 0.0
		var jump := 0.0
		var before := {}
		for i in int(takes * 60.0) + 1:
			var now := WorkArms.moment(motion, i / 60.0)
			for hand in 2:
				var wrist: Vector2 = now.hands[hand * 2] - Vector2.from_angle(now.hands[hand * 2 + 1]) * Arms.PALM - now.shoulder
				most = maxf(most, (wrist - Arms.FAR_SHOULDER * hand).length())
			if before:
				jump = maxf(jump, (now.shoulder - before.shoulder).length())
			before = now
		check("%s: both hands reach (%.1f), and the shoulder moves smoothly (%.1f at most)" % [motion, most, jump], most <= Arms.UPPER + Arms.FORE and jump <= 7.0)
		check("   and it is heard while it goes on", WorkArms.hits(motion) < takes)
	var about: Dictionary = Folk.DATA.merged(Police.roster()[0], true)
	var began := Time.get_ticks_usec()
	var look := WorkArms.look_of(about, Folk.key_of(about))
	print("   made in %.1f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	# The pouches: one and the same row of pixels, moved.
	var sheet := look.sheet.get_image()
	var rows := {}
	for i in WorkArms._cells.size():
		var pose: Array = WorkArms._cells[i][0]
		if WorkArms._cells[i][1]:
			continue
		var y := int(pose[1].y) - 14
		var x := roundi(pose[1].x + 14 * pose[2]) + KnifeLook.ROOM - 2
		rows[sheet.get_region(Rect2i(i * (Wardrobe.FRAME.x + 2 * KnifeLook.ROOM) + x, y, 12, 1)).get_data().hex_encode()] = true
	check("the vest is the same in every picture (%d kinds)" % rows.size(), rows.size() == 1)


## Every tenth of a second of each motion, laid together as the game does it.
func _sheets() -> void:
	var stage := SubViewport.new()
	stage.size = Vector2i(180 * 10, 160 * (WorkArms.WORKS.size() + 2))
	stage.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	var ground := ColorRect.new()
	ground.size = stage.size
	ground.color = Color(0.45, 0.48, 0.5)
	stage.add_child(ground)
	var about: Dictionary = Folk.DATA.merged(Police.roster()[0], true)
	if OS.get_environment("WHO"):
		about = Folk.DATA.merged({career = "unemployed", woman = OS.get_environment("WHO") == "her", body = OS.get_environment("WHO")}, true)
	var row := 0
	for motion: String in WorkArms.WORKS:
		for i in 10:
			var who := Node2D.new()
			who.position = Vector2(180 * i + 60, 160 * row + 150)
			stage.add_child(who)
			var body := Sprite2D.new()
			who.add_child(body)
			var arms := WorkArms.new(body)
			who.add_child(arms)
			arms.work(body, WorkArms.look_of(about, Folk.key_of(about)), 1.0, motion, WorkArms.lasts_for(motion) * i / 10.0)
		row += 1
	for kind: String in ["walk", "run"]:
		var clip: Array = Folk.PICTURES[kind]
		for i in 10:
			var who := Node2D.new()
			who.position = Vector2(180 * i + 60, 160 * row + 150)
			stage.add_child(who)
			var body := Sprite2D.new()
			body.hframes = Wardrobe.COLUMNS
			body.vframes = Wardrobe.ROWS
			body.position.y = -Folk.FEET
			who.add_child(body)
			var arms := WorkArms.new(body)
			who.add_child(arms)
			body.frame = clip[0] + int(i / 10.0 * clip[1])
			arms.swing(body, FolkArms.look_of(about, Folk.key_of(about)), FolkArms.build_of(about), 1.0, i / 10.0, kind == "run", 1.0)
		row += 1
	for i in 3:
		await RenderingServer.frame_post_draw
	stage.get_texture().get_image().save_png(folder + "works.png")


func _pictures() -> void:
	_set_up(2, true)
	alife.are_still = true
	game.survivor.modulate.a = 0.0
	for node: Node in game.get_children():
		if node is Control and not node is PixelRenderer:
			node.modulate.a = 0.0
	alife.set_process(true)
	game.resume(Building.place("stairs_20"), 420.0)
	game.inventory.take([Item.new("flashlight")], 0)
	game.flashlight.on = true
	game.survivor.facing = -1.0
	game.level.gloom = 1.0
	var points := InputEventMouseMotion.new()
	points.position = Vector2(150, 400)
	points.global_position = points.position
	Input.parse_input_event(points)
	await wait(0.6)
	for one: Officer in [first, second]:
		one.set_light(true)
	var works := DeedsOfPolice.ClearPost.new()
	var people := [first, second, third]
	for i in people.size():
		people[i].enter(Building.place("stairs_20"), 236.0 + DeedsOfPolice.ClearPost.ROOM + DeedsOfPolice.ClearPost.APART * i)
	(first.living() as Duty).at_furniture = {first.id_of(): {move = 0, since = 0.0}}
	(third.living() as Duty).at_furniture = {third.id_of(): {move = 1, since = 3.0}}
	(second.living() as Duty).at_furniture[second.id_of()] = {move = 0, since = 0.0}
	for i in int(15.0 * float(OS.get_environment("FILM"))):
		for one: Officer in people:
			game.survivor.facing = -1.0
			works.takes_part(one.living(), one, 1.0 / 15.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%swork_%03d.jpg" % [folder, i], 0.93)
