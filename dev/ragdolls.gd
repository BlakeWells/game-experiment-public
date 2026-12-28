extends "res://dev/convert_kills.gd"
## Development only: how converts charge and fall, see LooseBody, Ragdoll and Tumble. After `--`: "film" with one of SCENES, and
## "left" for the other way round or "old" for the fixed pictures. Record it with --write-movie <file.avi> --fixed-fps 30.
## Without anything, or with the name of one part: the checks.

const SCENES := ["charge", "blast", "stands", "behind", "far", "sofa", "stairs", "three", "runs", "shells"]
const CHECKS := ["lies", "same", "walls", "saves", "hauled", "leaves_place", "costs", "thrown", "staggers"]


func _ready() -> void:
	process_priority = 100
	get_tree().create_timer(100.0).timeout.connect(get_tree().quit)
	await begin()
	game.converts.turning.wants_from = INF
	game.clock.running = false
	for node: Node in [game.squad, game.flight, game.factions]:
		node.set_process(false)
	var args := OS.get_cmdline_user_args()
	if args and args[0] == "film":
		films = true
		if "old" in args:
			GameMap.now.get_or_add("cast", {}).get_or_add("convert", {}).merge({loose = 0.0, ragdoll = 0.0}, true)
		await _shows(args[1], "left" in args)
	elif args and args[0] == "look":
		_look_at_falls(args[1])
	else:
		for part: String in CHECKS:
			if args.is_empty() or args[0] == part:
				_empty()
				print("--- ", part)
				await call("_" + part)
		print("WRONG in total: ", bad)
	get_tree().quit()


## A bullet of that gun from the survivor, or from anywhere.
func hits(one: Convert, gun: String, from := NAN, last := false) -> void:
	var data: Dictionary = Bullets.GUNS[gun]
	var at: float = game.survivor.world_x if is_nan(from) else from
	for i in int(data.get("pellets", 1)):
		if one.does != Convert.Does.DEAD:
			one.be_pushed(at, data)
			game.bullets.scars.bleed(one.place, one.x, signf(one.x - at))
			one.be_shot(at, 99.0 if last else 0.01)


func _shows(scene: String, left: bool) -> void:
	var way := -1.0 if left else 1.0
	for called: String in ["BurstCase", "Suitcase", "HandMarks", "BinPic", "Pushchair"]:
		if game.level.has_node(called):
			game.level.get_node(called).visible = false
	if scene == "stairs":
		await _on_stairs(way)
		return
	game.level.set_power(true)
	game.survivor.place(PLACE - (200.0 if scene != "runs" else 0.0) * way)
	game.survivor.facing = way
	game.mimic.process_mode = Node.PROCESS_MODE_DISABLED
	var count := 3 if scene == "three" else 1
	var all: Array[Convert] = []
	for i in count:
		makes(PLACE + (100.0 + 80.0 * i) * way)
		all.append(it)
		it.facing = -way
	if scene == "sofa":
		var sofa := Sprite2D.new()
		sofa.texture = load("res://art/sofa.png")
		sofa.centered = false
		sofa.position = Vector2(PLACE - 95.0, game.level.feet_y + 2.0 - sofa.texture.get_height())
		sofa.visibility_layer = PixelRenderer.ART
		game.level.add_child(sofa)
	print("begins at frame %d" % Engine.get_process_frames())
	await wait(0.4)
	if scene in ["stands", "far", "sofa"]:
		if scene == "sofa":
			it.x = PLACE - 110.0
		it.facing = -way
		it.start(Convert.Does.STUNNED)
		await wait(0.5)
		hits(it, "shotgun" if scene == "sofa" else "p12", NAN, true)
	elif scene == "runs":
		it.x = PLACE + 380.0 * way
		runs_to(it, PLACE - 600.0 * way)
		await wait(2.6)
	elif scene == "shells": # one shell stops it, the next one finishes it off
		it.x += 60.0 * way
		runs_to(it, game.survivor.world_x)
		await until(func() -> bool: return absf(it.x - game.survivor.world_x) < 150.0, 3.0)
		while it.does != Convert.Does.STUNNED:
			hits(it, "shotgun")
		await wait(1.1)
		hits(it, "shotgun", NAN, true)
	else:
		for one in all:
			one.x += 60.0 * way
			runs_to(one, game.survivor.world_x)
		for one in all:
			await until(func() -> bool: return absf(one.x - game.survivor.world_x) < (130.0 if scene == "blast" else 210.0), 3.0)
			hits(one, "shotgun" if scene == "blast" else "mp5", NAN if scene != "behind" else one.x + 200.0 * way, true)
	await wait(3.2)


## It charges at a spot where it thinks somebody is.
func runs_to(one: Convert, x: float) -> void:
	one._prey = null
	one._prey_id = "player"
	one.mind.senses.be_told("player", one.place, x, 1.0)
	one._free = INF # the flashlight would stop it
	one.start(Convert.Does.HUNTS)


## Without a screen: every tenth of a second of some falls, painted into one picture. The first row is the charge.
func _look_at_falls(file: String) -> void:
	makes(PLACE)
	var wide := 15
	var cell := Vector2i(150, 150)
	var rows := [["runs"], ["mp5", 300.0, [[-130.0, 25.0]]], ["again", 300.0, [[-130.0, 25.0]]], ["blast", 280.0, [[-470.0, 190.0]]], ["thrown", 300.0, []], ["thrown stands", 0.0, []], ["thrown behind", 300.0, []], ["stands", 0.0, [[-130.0, 25.0]]], ["blast stands", 0.0, [[-400.0, 160.0]]], ["behind", 300.0, [[130.0, 25.0]]], ["bench", 0.0, [[-130.0, 25.0]]], ["stairs", 200.0, [[130.0, 25.0]]]]
	var all := Image.create_empty(cell.x * wide, cell.y * rows.size(), false, Image.FORMAT_RGBA8)
	all.fill(Color("6a6c70"))
	it.start(Convert.Does.HUNTS)
	it.facing = 1.0
	var loose := it.loose
	for i in 60:
		it.x += 5.0
		loose.move(1.0 / 60.0)
	for i in wide:
		for j in 3:
			it.x += 5.0
			loose.move(1.0 / 60.0)
		_paints(all, loose.figure, Vector2i(cell.x * i + 75, 130))
	var runs := loose.shape()
	for i in 90:
		loose.move(1.0 / 60.0)
	var stands := loose.shape()
	var dice := RandomNumberGenerator.new()
	for r in range(1, rows.size()):
		var row: Array = rows[r]
		dice.seed = r
		var doll := Ragdoll.new()
		if row[0] == "bench":
			doll.tops = [[-70.0, 10.0, -26.0]]
		if row[0] == "stairs":
			doll.floor_at = func(x: float) -> float: return maxf(0.0, x) * 0.6
		var began := Time.get_ticks_usec()
		if (row[0] as String).begins_with("thrown"): # as in Tumble.begin
			var to := 1.0 if row[0] == "thrown behind" else -1.0
			doll.fall(loose.figure.doll._cut, runs if row[1] > 0.0 else stands, Vector2(row[1] * Tumble.KEEPS + to * Tumble.THROWN.x, -Tumble.THROWN.y), [[to * Tumble.CHEST[0], Tumble.CHEST[1]]], dice)
		else:
			doll.fall(loose.figure.doll._cut, runs if row[1] > 0.0 else stands, Vector2(row[1], 0.0), row[2], dice)
		print("%s: %.1f ms, lasts %.2f s, lands at %.2f with %d, ends at %d" % [row[0], (Time.get_ticks_usec() - began) / 1000.0, doll.lasts(), doll.lands_at, doll.lands_with, doll.shapes[-1][0]])
		for i in wide:
			var shape := doll.at(i * 0.1 if i < 11 else 1.0 + (i - 10) * 0.35)
			loose.figure.lay(shape)
			_paints(all, loose.figure, Vector2i(cell.x * i + 75 - roundi(shape[0]), cell.y * r + 130 - (40 if row[0] == "stairs" else 0) - (roundi(doll.floor_at.call(shape[0])) if row[0] == "stairs" else 0)))
	all.save_png(file)


func _paints(on: Image, figure: KillFigure, at: Vector2i) -> void:
	for part: String in KillFigure.FROM_BEHIND:
		figure._add_to(on, part, Rect2i(-at, Vector2i.ONE))
	for x in 20:
		on.set_pixel(clampi(at.x - at.x % 150 + x * 7, 0, on.get_width() - 1), clampi(at.y, 0, on.get_height() - 1), Color.BLACK)


func _goes_to(short: String, x: float) -> void:
	game._enter_trial(Building.place(short), x)
	await wait(0.3)
	game.survivor.place(x)


## Up the stairs at the survivor, and back down.
func _on_stairs(_way: float) -> void:
	await _goes_to("stairs_25", 330.0)
	game.level.set_power(true)
	game.survivor.facing = -1.0
	it = game.converts.make(25)
	it.enter(Building.place("stairs_25"), 80.0)
	it.asks_from = INF
	it.stage = 4
	game.mimic.process_mode = Node.PROCESS_MODE_DISABLED
	print("begins at frame %d" % Engine.get_process_frames())
	await wait(0.3)
	runs_to(it, 700.0)
	while it.x < 130.0:
		it.x += 5.0
		await get_tree().process_frame
	print("shot at %d" % it.x)
	hits(it, "mp5", 300.0, true)
	await wait(3.4)


# --- checks -------------------------------------------------------------------------------------------------------------------

func falling() -> Tumble:
	for node in game.level.get_children():
		if node is Tumble and not node.is_queued_for_deletion():
			return node
	return null


func dies(x: float, gun: String, from: float, runs := true) -> Carrion.Remains:
	makes(x)
	it.facing = signf(from - x)
	runs_to(it, from + signf(from - x) * 500.0)
	await wait(0.5 if runs else 0.05)
	hits(it, gun, from, true)
	return game.carrion.called(it.id_of())


func _lies() -> void:
	for gun: String in ["mp5", "shotgun"]:
		for side: float in [1.0, -1.0]:
			_empty()
			var body := await dies(PLACE - 200.0 * side, gun, PLACE + 150.0 * side)
			var fall := falling()
			check("%s: it falls, and the body is there at once" % gun, fall != null and body != null and not body.picture.visible)
			if fall == null:
				continue
			var done := await until(func() -> bool: return falling() == null, 4.0)
			var pose: String = ShotLook.read(body.look).pose
			check("then it lies there", done and body.picture.visible and Ragdoll.is_name(pose))
			var shape := Ragdoll.shape_of(pose)
			if absf(absf(shape[Ragdoll.TRUNK]) - PI / 2.0) >= 0.45:
				print("      %s, tops %s" % [pose, fall.doll.tops if is_instance_valid(fall) else []])
			check("flat (%d degrees)" % rad_to_deg(shape[Ragdoll.TRUNK]), absf(absf(shape[Ragdoll.TRUNK]) - PI / 2.0) < 0.45)
			var picture := body.picture as Sprite2D
			var box := picture.get_transform() * picture.get_rect()
			check("on the floor, no higher than somebody who lies (%d)" % box.size.y, box.size.y < 62.0 and box.end.y > game.level.feet_y + 8.0 and box.end.y < game.level.floor_bottom)
			check("its middle is where one searches it", absf(box.get_center().x - body.x) < 3.0)


## Seen from one picture to the next nothing jumps, not even when the real body takes over.
func _same() -> void:
	for i in 4:
		_empty()
		var body := await dies(PLACE - 200.0, ["mp5", "shotgun"][i % 2], PLACE + 150.0)
		var fall := falling()
		var last := Rect2()
		while is_instance_valid(fall) and not fall.is_queued_for_deletion():
			var box := fall.figure.box()
			last = Rect2(fall.position.x + (box.position.x if fall._side > 0.0 else -box.end.x), fall.position.y + box.position.y, box.size.x, box.size.y)
			await get_tree().process_frame
		var picture := body.picture as Sprite2D
		var there := picture.get_transform() * picture.get_rect()
		check("it stays where it fell: %s, then %s" % [last.get_center().round(), there.get_center().round()], absf(last.end.y - there.end.y) < 9.0 and absf(last.get_center().x - there.get_center().x) < 16.0)


func _walls() -> void:
	for side: float in [1.0, -1.0]:
		_empty()
		var wall: float = game.level.walk_to if side > 0.0 else game.level.walk_from
		var body := await dies(wall - side * 60.0, "shotgun", wall - side * 200.0, false)
		await until(func() -> bool: return falling() == null, 4.0)
		var box := (body.picture as Sprite2D).get_transform() * (body.picture as Sprite2D).get_rect()
		check("not into the wall at %d: from %d to %d" % [wall, box.position.x, box.end.x], box.position.x > game.level.walk_from - 24.0 and box.end.x < game.level.walk_to + 24.0)


func _saves() -> void:
	var body := await dies(PLACE - 200.0, "mp5", PLACE + 150.0)
	var early: Dictionary = JSON.parse_string(JSON.stringify(game.carrion.to_save()))
	check("in the middle of it a save knows a body", early.has(body.id) and early[body.id].look != "")
	await until(func() -> bool: return falling() == null, 4.0)
	body.body.raised = 20.0
	var kept: Dictionary = JSON.parse_string(JSON.stringify(game.carrion.to_save()))
	var picture := (body.picture as Sprite2D).texture.get_image()
	var id := body.id
	var x := body.x
	body.picture.free()
	body.body.free()
	Folk._dressed.erase(kept[id].look + " lies")
	game.carrion.from_save(kept)
	var again := game.carrion.called(id)
	check("the same body after a load", again != null and absf(again.x - x) < 1.0 and again.body.raised == 20.0)
	check("the same picture", again and (again.picture as Sprite2D).texture.get_image().get_data() == picture.get_data())


func _hauled() -> void:
	var body := await dies(PLACE - 200.0, "mp5", PLACE + 150.0)
	await wait(0.2)
	game.carrion.put(body, body.place, PLACE + 300.0)
	await until(func() -> bool: return falling() == null, 4.0)
	check("whoever drags it off in the middle of the fall has a body", body.picture.visible and absf(body.x - PLACE - 300.0) < 2.0 and absf(body.picture.position.x - body.x) < 40.0)
	check("one can search it, and it is food", body.body.prompt() != "" and body.is_food())
	game.carrion.put(body, Building.place("hall_25_west"), 400.0)
	check("also elsewhere", body.place == Building.place("hall_25_west"))


func _leaves_place() -> void:
	var body := await dies(PLACE - 200.0, "shotgun", PLACE + 150.0)
	await wait(0.1)
	await _goes_to("hall_25_west", 400.0)
	check("whoever leaves in the middle of it finds it later", is_instance_valid(body.body) and body.picture.visible and Ragdoll.is_name(ShotLook.read(body.look).pose))
	game.travel(Mimic.HALLWAY, "OutsideMyDoor")
	await wait(2.0)


func _costs() -> void:
	var fights: Array[Convert] = []
	for i in 4:
		makes(PLACE - 100.0 + i * 60.0)
		fights.append(it)
		runs_to(it, PLACE - 700.0)
	await wait(0.4)
	var charge := 0
	for i in 30:
		var began := Time.get_ticks_usec()
		for one in fights:
			one.loose.move(0.016)
		charge += Time.get_ticks_usec() - began
	print("      %.2f ms for a charge" % (charge / 30.0 / fights.size() / 1000.0))
	var cast: Dictionary = GameMap.now.get_or_add("cast", {}).get_or_add("convert", {})
	var takes := [0.0, 0.0] # as before, and as a ragdoll
	for i in 4:
		cast.ragdoll = float(i % 2)
		var began_at := Time.get_ticks_usec()
		hits(fights[i], "shotgun", PLACE - 400.0, true)
		takes[i % 2] += (Time.get_ticks_usec() - began_at) / 2000.0
	cast.erase("ragdoll")
	var falls := game.level.get_children().filter(func(node: Node) -> bool: return node is Tumble)
	var worst := 0.0
	var all := 0.0
	for i in 60:
		var began := Time.get_ticks_usec()
		for one: Tumble in falls:
			if one._body:
				one._process(0.016)
		var took := (Time.get_ticks_usec() - began) / 1000.0
		worst = maxf(worst, took)
		all += took
	print("      a death begins in %.1f ms, the fixed ones in %.1f; %d falls at once: %.1f ms a picture, at most %.1f" % [takes[1], takes[0], falls.size(), all / 60.0, worst])
	check("cheap enough", takes[1] < takes[0] + 5.0 and all / 60.0 < 4.0 and falls.size() == 2)


## A shell that finishes one off throws it back, and paints the wall and the floor behind it. A bullet does neither.
func _thrown() -> void:
	var scars := game.bullets.scars
	var here: String = game.level.scene_file_path
	for way: float in [1.0, -1.0]:
		_empty()
		scars.in_place(here).blood.clear()
		makes(PLACE)
		it.facing = -way
		it.start(Convert.Does.STUNNED)
		await wait(0.2)
		hits(it, "shotgun", PLACE - 90.0 * way, true)
		var body: Carrion.Remains = game.carrion.all().filter(func(one: Carrion.Remains) -> bool: return one.id == it.id_of())[0]
		await wait(3.2)
		var far := (body.x - PLACE) * way
		check("thrown %s, far back: %d" % ["right" if way > 0.0 else "left", far], far > 120.0 and far < 420.0)
		var kinds: Array = scars.in_place(here).blood.map(func(one: Array) -> String: return one[3])
		check("the big blood is there: %s" % [kinds], "blown" in kinds and "fan" in kinds)
		check("behind it", scars.in_place(here).blood.filter(func(one: Array) -> bool: return one[3] in ["blown", "fan"]).all(func(one: Array) -> bool: return (one[0] - PLACE) * way > 0.0 and one[5] == (way < 0.0)))
		check("drops of it as well", scars.gore[here][-1][GoreMarks.SPECKS].size() > 40)
		check("nothing is left in the air", game.level.get_children().all(func(one: Node) -> bool: return not one is BlownAway))
	_empty()
	scars.in_place(here).blood.clear()
	makes(PLACE)
	it.facing = -1.0
	it.start(Convert.Does.STUNNED)
	await wait(0.2)
	hits(it, "p12", PLACE - 90.0, true)
	await wait(0.5)
	check("a bullet leaves only the usual", scars.in_place(here).blood.all(func(one: Array) -> bool: return not one[3] in ["blown", "fan"]))


## How often one shell stops it, next to one bullet.
func _staggers() -> void:
	var many := {8: 0, 2: 0}
	for pellets: int in many:
		for i in 60:
			_empty()
			makes(PLACE)
			it.start(Convert.Does.HUNTS)
			for k in pellets:
				it.be_pushed(PLACE - 90.0, Bullets.GUNS.shotgun)
				it.be_shot(PLACE - 90.0, 0.01)
			many[pellets] += int(it.does == Convert.Does.STUNNED)
	check("a full shell stops it four times out of five: %d of 60" % many[8], many[8] > 36 and many[8] < 58)
	check("two pellets one time out of three: %d of 60" % many[2], many[2] > 8 and many[2] < 34)
	_empty()
	makes(PLACE)
	it.start(Convert.Does.HUNTS)
	it.be_pushed(PLACE - 90.0, Bullets.GUNS.p12)
	it.be_shot(PLACE - 90.0, 1.0)
	check("one bullet does not", it.does != Convert.Does.STUNNED)
	while it.does != Convert.Does.STUNNED:
		it.be_pushed(PLACE - 90.0, Bullets.GUNS.shotgun)
		it.be_shot(PLACE - 90.0, 0.01)
	var from := it.x
	await wait(0.6)
	check("it reels back: %d" % (it.x - from), it.x - from > 20.0 and it.x - from < 60.0)
