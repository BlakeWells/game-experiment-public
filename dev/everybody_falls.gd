extends "res://dev/convert_kills.gd"
## Development only: how everybody falls who is no convert, see Tumble and Stance. After `--`: "look" with a folder and which part
## of the people (0, 1, ...): each of them in pieces in one row, standing, falling and lying there. "film" with one of SCENES.
## Without anything, or with the name of one part: the checks.

const SCENES := ["resident", "blast", "runs", "robber", "swat", "soldier", "soldier_runs", "pilot", "turned", "turned_blast", "grip", "claws", "cuffs", "starves", "bed", "stairs", "three", "floor"]
const CHECKS := ["lies", "soldiers", "turned", "guns", "grip", "in_bed", "on_stairs", "cuffed", "hauled", "bags", "costs"]
const LOOKS_OF := {
	"resident": {career = "nurse", woman = true},
	"blast": {career = "office", wears = {top = "shirt", jacket = "cardigan", trousers = "slacks", shoes = "dress"}, beard = 1},
	"runs": {career = "courier", woman = true},
	"robber": {career = "unemployed", wears = {top = "black_hoodie", jacket = "coat", trousers = "jeans", shoes = "sneakers", face = "balaclava"}, gun = "p12", faction = "robbers"},
	"swat": {career = "police", wears = {top = "swat"}, gun = "mp5", vest = true},
	"grip": {career = "unemployed"},
	"claws": {body = "old", career = "office", wears = {top = "shirt_plain", jacket = "cardigan", trousers = "slacks", shoes = "slippers"}},
	"cuffs": {career = "hacker"},
	"starves": {career = "retired", woman = true},
	"bed": {career = "chef"},
	"stairs": {career = "guard"},
	"three": {career = "firefighter", woman = true},
	"floor": {career = "electrician"},
}
const WIDE := 9
const CELL := Vector2i(176, 150)


func _ready() -> void:
	process_priority = 100
	get_tree().create_timer(100.0).timeout.connect(get_tree().quit)
	_find_out()
	await begin()
	game.converts.turning.wants_from = INF
	game.clock.running = false
	for node: Node in [game.squad, game.flight, game.factions]:
		node.set_process(false)
	var args := OS.get_cmdline_user_args()
	if args and args[0] == "film":
		films = true
		if "old" in args:
			GameMap.now.get_or_add("cast", {}).get_or_add("convert", {}).ragdoll = 0.0
		await _shows(args[1], -1.0 if "left" in args else 1.0)
	elif args and args[0] == "look":
		_look_at_all(args[1], int(args[2]), int(args[3]))
	else:
		for part: String in CHECKS:
			if args.is_empty() or args[0] == part:
				_empty()
				print("--- ", part)
				await call("_" + part)
		print("WRONG in total: ", bad)
	get_tree().quit()


## Everybody there is, by what they wear: [name, about, gun].
func _all_looks() -> Array:
	var all := []
	var seen := {}
	for look: String in ["james", "conner", "pilot"]:
		all.append([look, Fallen.about_of(look), Fallen.GUN.get(look, "")])
	for look: String in TurnedSoldier.LOOKS:
		all.append(["turned " + look, TurnedPieces.about_of(look), ""])
	for career: String in Careers.ALL:
		for woman in [false, true]:
			all.append(["%s %s" % [career, "w" if woman else "m"], {career = career, woman = woman}, ""])
	for one: Dictionary in _data():
		all.append([one.id, one, one.get("gun", "")])
	return all.filter(func(one: Array) -> bool:
		var key := Folk.key_of(Folk.DATA.merged(one[1], true))
		var is_new := not seen.has(key)
		seen[key] = true
		return is_new)


## Who lives here, the police and everybody else, before the building is emptied for this.
var _here := []

func _data() -> Array:
	return _here


func _find_out() -> void:
	Flats.seed_now = 7
	var dice := RandomNumberGenerator.new()
	for one: Dictionary in Residents.all():
		_here.append(Civilians._entry(one.merged({home = "", room = "", work = ""}), dice))
	_here.append_array(Police.for_this_game() + Outlaw.for_this_game(_here) + Factions.read().people)
	Flats.seed_now = 0


func _look_at_all(folder: String, part: int, of: int) -> void:
	var looks := _all_looks()
	print("%d looks" % looks.size())
	var mine := []
	for i in looks.size():
		if of < 0 and looks[i][0].begins_with("turned") or of > 0 and i % of == part:
			mine.append(looks[i])
	var all := Image.create_empty(CELL.x * WIDE, CELL.y * mine.size(), false, Image.FORMAT_RGBA8)
	all.fill(Color("6a6c70"))
	var dice := RandomNumberGenerator.new()
	for r in mine.size():
		var about: Dictionary = Folk.DATA.merged(mine[r][1], true)
		print("row %d: %s %s" % [r, mine[r][0], about.get("wears", {})])
		dice.seed = r + 5 + part * 100
		var figure := KillFigure.new()
		add_child(figure)
		var turned := TurnedPieces.is_one(about)
		figure.dress(about, turned)
		var one := somebody("falls_%d_%d" % [part, r], PLACE, about)
		one.facing = 1.0
		one.does = [Soldier.Does.STANDS, Soldier.Does.AIMS, Soldier.Does.WALKS][r % 3]
		one._way = 20.0
		var stance := {}
		if turned:
			figure.doll.bend(Stance.STAGGERS)
			stance = {shape = figure.shape_now(Stance.STAGGERS, [1.0, 0.3, 0.7, -0.2]), speed = 0.0}
		else:
			stance = Stance.of(one, figure)
		one.does = Soldier.Does.STANDS
		var doll := Ragdoll.new()
		doll.curls = turned
		var blows := [[[-130.0, 25.0]], [[130.0, 25.0]], [], [[-430.0, 170.0]]][r % 4] as Array
		doll.fall(figure.doll._cut, stance.shape, Vector2(stance.speed, 0.0), blows, dice)
		figure.curls = Tumble.RESTS
		for i in WIDE - 1:
			var shape := doll.at([0.0, 0.12, 0.25, 0.4, 0.55, 0.75, 1.0, 3.0][i])
			figure.lay(shape)
			_paints(all, figure, Vector2i(CELL.x * i + 88 - roundi(shape[0]), CELL.y * r + 135))
		var lies := Tumble.picture_of(about, Ragdoll.name_with(doll.shapes[-1], 0.0, 9, r % 5 == 0), turned).get_image()
		lies.convert(Image.FORMAT_RGBA8)
		all.blend_rect(lies, Rect2i(Vector2i.ZERO, lies.get_size()), Vector2i(CELL.x * (WIDE - 1) + 5, CELL.y * r + 140 - lies.get_height()))
		alife.remove(one)
		figure.free()
	all.save_png("%s/falls_%d.png" % [folder, part])


func _paints(on: Image, figure: KillFigure, at: Vector2i) -> void:
	for part: String in KillFigure.FROM_BEHIND:
		figure._add_to(on, part, Rect2i(-at, Vector2i.ONE))
	for x in 25:
		on.set_pixel(clampi(at.x - posmod(at.x, CELL.x) + x * 7, 0, on.get_width() - 1), clampi(at.y, 0, on.get_height() - 1), Color.BLACK)


# --- in the game -------------------------------------------------------------------------------------------------------------

## A bullet of that gun from there that kills.
func hits(one: Person, gun: String, from: float) -> void:
	var data: Dictionary = Bullets.GUNS[gun]
	if one is Folk:
		one.needs.levels.health = 0.01
	for i in int(data.get("pellets", 1)):
		if one.does == Soldier.Does.DEAD and not one is Convert or one is Convert and one.does == Convert.Does.DEAD:
			return
		if one is Soldier and not one is Folk:
			one.blows.add(game, one.x, from, data)
			game.squad.bury(one, game.survivor)
			return
		if one is Convert:
			one.hits = 90.0
		game.bullets._land({at = Vector2(one.x, game.level.feet_y - 90.0), place = one.place, gun = gun, from = Vector2(from, game.level.feet_y - 90.0), way = Vector2(signf(one.x - from), 0.0), by = game.survivor}, one)


## One of the soldiers stands there.
func soldier(look: String, x: float) -> Soldier:
	var man: Soldier = game.squad.pilot if look == "pilot" else game.squad.called(look)
	man.does = Soldier.Does.STANDS
	man.enter(Mimic.HALLWAY, x)
	return man


func _shows(scene: String, way: float) -> void:
	for called: String in ["BurstCase", "Suitcase", "HandMarks", "BinPic", "Pushchair"]:
		if game.level.has_node(called):
			game.level.get_node(called).visible = false
	game.level.set_power(true)
	if scene != "grip" and scene != "claws":
		game.mimic.process_mode = Node.PROCESS_MODE_DISABLED
	game.survivor.place(PLACE - 120.0 * way)
	game.survivor.facing = way
	var one := await sets_up(scene, way)
	print("begins at frame %d" % Engine.get_process_frames())
	await wait(0.6)
	await kills(scene, one, way)
	await wait(3.4)


func sets_up(scene: String, way: float) -> Person:
	var one: Person
	match scene:
		"soldier", "soldier_runs", "pilot":
			one = soldier({"soldier": "james", "soldier_runs": "conner", "pilot": "pilot"}[scene], PLACE)
		"turned", "turned_blast":
			one = makes(PLACE, true)
			one.does = Convert.Does.STUNNED
		_:
			one = somebody("falls", PLACE, LOOKS_OF[scene])
			one.start(Soldier.Does.STANDS)
	one.facing = -way
	if scene == "stairs":
		await _goes_to("stairs_25", 330.0)
		game.level.set_power(true)
		game.survivor.facing = -1.0
		one.enter(Building.place("stairs_25"), 170.0)
		one.facing = 1.0
	elif scene == "bed":
		await _in_bed_there(one as Folk)
	return one


func kills(scene: String, one: Person, way: float) -> void:
	var here := game.survivor.world_x
	match scene:
		"bed":
			one.does = Soldier.Does.SLEEPS
			hits(one, "p12", here)
		"resident", "stairs": hits(one, "p12", here)
		"blast", "turned_blast": hits(one, "shotgun", here)
		"swat", "robber", "soldier", "pilot", "turned":
			if one is Soldier and one.does == Soldier.Does.STANDS:
				one.does = Soldier.Does.AIMS
				await wait(0.5)
			hits(one, "mp5", here)
		"runs", "soldier_runs":
			one.facing = way
			for i in 24:
				one.does = Soldier.Does.WALKS
				if one is Folk:
					one._kind = "run"
				else:
					one._clip = "run"
				one.x += 5.5 * way
				one._way += 5.5
				await get_tree().process_frame
			hits(one, "p12", here)
		"starves":
			alife.lose(one, null)
		"three":
			for i in 2:
				var other := somebody("more_%d" % i, PLACE + 90.0 * (i + 1) * way, LOOKS_OF[["blast", "robber"][i]])
				other.start(Soldier.Does.STANDS)
				other.facing = -way
			await wait(0.4)
			for each: Folk in alife.people.duplicate():
				hits(each, "shotgun", here)
				await wait(0.25)
		"cuffs":
			one.yields.set_at_once(Surrender.Pose.KNEELS)
			one.yields.cuff()
			one.facing = way
			await wait(1.0)
			hits(one, "p12", here)
		"floor":
			one.needs.levels.health = 0.3
			one.be_struck(here)
			one.bring_down()
			await wait(1.8)
			hits(one, "p12", here)
		"claws":
			game.mimic.enter(PLACE + 90.0 * way) if game.mimic.has_method("enter") else null
			alife.lose(one, game.mimic)
		"grip":
			meets(one, 30.0)
			game.flashlight.on = false
			await wait(0.4)
			alife._surely = true
			alife.seize(one)
			await until(func() -> bool: return one.does == Soldier.Does.DEAD, 9.0)


func _goes_to(short: String, x: float) -> void:
	game._enter_trial(Building.place(short), x)
	await wait(0.3)
	game.survivor.place(x)


## Asleep in the first bed there is.
func _in_bed_there(one: Folk) -> void:
	for room: String in Building.ROOMS:
		if InBed.beds(game, Building.place(room)):
			await _goes_to(room, 300.0)
			break
	game.level.set_power(true)
	var bed: Bed = InBed.beds(game, game.level.scene_file_path)[0]
	one.enter(game.level.scene_file_path, bed.position.x)
	one.start(Soldier.Does.SLEEPS)
	print("      bed %s" % InBed.of(game, one.place, one.x, one))
	game.survivor.place(clampf(bed.position.x - 150.0, game.level.walk_from, game.level.walk_to))


# --- checks -------------------------------------------------------------------------------------------------------------------

func falling() -> Tumble:
	for node in game.level.get_children():
		if node is Tumble and not node.is_queued_for_deletion():
			return node
	return null


## Until they lie there, and whether everything about the body is as it should be.
func ends_well(called: String, id: String) -> Carrion.Remains:
	var body := game.carrion.called(id)
	var fall := falling()
	check(called + ": they fall, and the body is there at once", fall != null and body != null and not body.picture.visible)
	if fall == null or body == null:
		return body
	var last := Rect2()
	while is_instance_valid(fall) and not fall.is_queued_for_deletion():
		var box := fall.figure.box()
		last = Rect2(fall.position.x + (box.position.x if fall._side > 0.0 else -box.end.x), fall.position.y + box.position.y, box.size.x, box.size.y)
		await get_tree().process_frame
	var pose: String = ShotLook.read(body.look).pose
	var picture := body.picture as Sprite2D
	var there := picture.get_transform() * picture.get_rect()
	check("%s: then they lie there, %d high" % [called, there.size.y], picture.visible and Ragdoll.is_name(pose) and there.size.y < (82.0 if not game.level.is_on_stairs(body.x) else 130.0))
	check("%s: where they fell (%s, %s)" % [called, last.get_center().round(), there.get_center().round()], absf(last.end.y - there.end.y) < (12.0 if not game.level.is_on_stairs(body.x) else 24.0) and absf(last.get_center().x - there.get_center().x) < 20.0)
	check(called + ": one can search the body", body.body.prompt() != "")
	return body


func _lies() -> void:
	for scene: String in ["resident", "blast", "robber", "swat", "claws", "starves"]:
		for way: float in [1.0, -1.0]:
			_empty()
			game.mimic.process_mode = Node.PROCESS_MODE_DISABLED
			game.survivor.place(PLACE - 120.0 * way)
			var one := await sets_up(scene, way)
			await wait(0.1)
			await kills(scene, one, way)
			await ends_well(scene, "folk:falls")
			for each in game.carrion.all().duplicate():
				if each.id == "folk:falls":
					game.carrion.all().erase(each)
					each.picture.queue_free()
					each.body.queue_free()


func _soldiers() -> void:
	for look: String in ["james", "conner", "pilot"]:
		var man := soldier(look, PLACE)
		man.facing = -1.0
		game.survivor.place(PLACE - 120.0)
		await wait(0.1)
		hits(man, "mp5", PLACE - 120.0)
		var body := await ends_well(look, "fallen:" + look)
		var had := body.body.items.filter(func(item: Item) -> bool: return item != null).map(func(item: Item) -> String: return item.id)
		check("%s has the things of a soldier: %s" % [look, had], "p12" in had and (look == "pilot" or "mp5" in had))
		check("and the uniform can be taken", body.body.has_outfit())
		var before := body.look
		var uniform := body.body.take_outfit(game)
		check("then they lie there without it", uniform != null and body.look != before and body.look.contains("tee_white") and ShotLook.read(body.look).pose == ShotLook.read(before).pose and (body.picture as Sprite2D).texture != null)
		_reloads(body)


## A save, and the same body after it.
func _reloads(body: Carrion.Remains) -> void:
	var kept: Dictionary = JSON.parse_string(JSON.stringify(game.carrion.to_save()))
	var picture := (body.picture as Sprite2D).texture.get_image()
	var id := body.id
	var x := body.x
	body.picture.free()
	body.body.free()
	Folk._dressed.erase(kept[id].look + " lies")
	game.carrion.from_save(kept)
	var again := game.carrion.called(id)
	check("the same after a load", again != null and absf(again.x - x) < 1.0 and (again.picture as Sprite2D).texture.get_image().get_data() == picture.get_data())


func _turned() -> void:
	for scene: String in ["turned_blast", "turned"]:
		_empty()
		for each in game.carrion.all().duplicate():
			if each.id == "convert:james":
				game.carrion.all().erase(each)
				each.picture.queue_free()
				each.body.queue_free()
		game.mimic.process_mode = Node.PROCESS_MODE_DISABLED
		var one := await sets_up(scene, 1.0)
		game.survivor.place(PLACE - 120.0)
		await wait(0.1)
		await kills(scene, one, 1.0)
		var body := await ends_well(scene, "convert:james")
		if scene == "turned":
			_reloads(body)
			body = game.carrion.called("convert:james")
			await wait(0.3)
			check("it stays torn", ((body.picture as Sprite2D).material as ShaderMaterial).get_shader_parameter("amount") > 0.3)


func _guns() -> void:
	var one := await sets_up("robber", 1.0)
	one.does = Soldier.Does.AIMS
	hits(one, "mp5", PLACE - 120.0)
	var guns := func() -> Array: return game.level.get_children().filter(func(node: Node) -> bool: return node is DroppedGun and not node.is_queued_for_deletion())
	check("the gun flies out of their hands", guns.call().size() == 1)
	await wait(2.5)
	check("and lies on the floor", guns.call().size() == 1 and guns.call()[0]._lies)
	var body := game.carrion.called("folk:falls").body
	for i in body.items.size():
		if body.items[i] != null and body.items[i].id == "p12":
			body.items[i] = null
	await wait(0.6)
	check("until somebody takes it", guns.call().is_empty())


func _grip() -> void:
	var one := somebody("falls", PLACE, LOOKS_OF.grip)
	meets(one, 30.0)
	game.flashlight.on = false
	await wait(0.4)
	alife._surely = true
	check("it has them by the throat", game.mimic.grab.has(one) or alife.seize(one) and game.mimic.grab.has(one))
	var dead := await until(func() -> bool: return one.does == Soldier.Does.DEAD, 9.0)
	var fall := falling()
	check("it lets a dead one fall from up there (%d)" % game.mimic.grab.held_up, dead and fall != null and game.mimic.grab.held_up > 40.0 and not game.mimic.grab.is_on())
	await ends_well("grip", "folk:falls")


func _in_bed() -> void:
	game.mimic.process_mode = Node.PROCESS_MODE_DISABLED
	var one := somebody("falls", PLACE, LOOKS_OF.bed)
	await _in_bed_there(one)
	await wait(0.3)
	one.does = Soldier.Does.SLEEPS
	hits(one, "p12", game.survivor.world_x)
	var body := await ends_well("in bed", "folk:falls")
	check("on the bed, and not in front of it (%d)" % body.body.raised, body.body.raised > 15.0)


func _on_stairs() -> void:
	game.mimic.process_mode = Node.PROCESS_MODE_DISABLED
	var one := await sets_up("stairs", 1.0)
	await wait(0.2)
	hits(one, "p12", 330.0)
	var body := await ends_well("on the stairs", "folk:falls")
	print("      turned by %.2f there" % body.picture.rotation)


func _cuffed() -> void:
	game.mimic.process_mode = Node.PROCESS_MODE_DISABLED
	var one := await sets_up("cuffs", 1.0)
	await kills("cuffs", one, 1.0)
	var fall := falling()
	var apart := 0.0
	while is_instance_valid(fall) and not fall.is_queued_for_deletion():
		var figure := fall.figure
		apart = maxf(apart, (figure._near[2].global_position as Vector2).distance_to(figure._far[2].global_position))
		await get_tree().process_frame
	check("both hands stay together behind them (%d)" % apart, apart < 14.0)
	check("and in steel", Ragdoll.more_in(ShotLook.read(game.carrion.called("folk:falls").look).pose)[1])


func _hauled() -> void:
	var one := await sets_up("resident", 1.0)
	hits(one, "p12", PLACE - 120.0)
	await wait(0.2)
	var body := game.carrion.called("folk:falls")
	game.carrion.put(body, body.place, PLACE + 300.0)
	await until(func() -> bool: return falling() == null, 4.0)
	check("whoever drags it off in the middle of the fall has a body", body.picture.visible and absf(body.x - PLACE - 300.0) < 2.0 and absf(body.picture.position.x - body.x) < 90.0)
	check("it is food", body.is_food())
	game.carrion.put(body, Building.place("hall_25_west"), 400.0)
	check("also elsewhere", body.place == Building.place("hall_25_west"))


func _bags() -> void:
	var one := await sets_up("blast", 1.0)
	hits(one, "shotgun", PLACE - 120.0)
	var body := await ends_well("before the bag", "folk:falls")
	body.body.bagged = "plastic"
	body.body.show_bag()
	await wait(0.2)
	check("in a bag only that is seen", not body.picture.visible and body.body.prompt() == "Drag it along")


func _costs() -> void:
	var all: Array[Folk] = []
	for i in 4:
		all.append(somebody("falls_%d" % i, PLACE - 60.0 + 50.0 * i, LOOKS_OF[["resident", "blast", "robber", "swat"][i]]))
	await wait(1.5) # their pieces are made ahead of time
	var most := 0.0
	for one in all:
		var began := Time.get_ticks_usec()
		hits(one, "mp5", PLACE - 200.0)
		var took := (Time.get_ticks_usec() - began) / 1000.0
		print("      begins in %.1f ms" % took)
		most = maxf(most, took)
	var falls := game.level.get_children().filter(func(node: Node) -> bool: return node is Tumble)
	var sum := 0.0
	for i in 60:
		var began := Time.get_ticks_usec()
		for fall: Tumble in falls:
			if fall._body:
				fall._process(0.016)
		sum += (Time.get_ticks_usec() - began) / 1000.0
	print("      a death begins in %.1f ms at most, four falls at once: %.2f ms a picture" % [most, sum / 60.0])
	check("cheap enough", falls.size() == 4 and most < 25.0 and sum / 60.0 < 6.0)
