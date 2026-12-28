extends "res://dev/everybody_falls.gd"
## Development only: converts that drag a body to the nest. "film" with one of WAYS for --write-movie <file.avi> --fixed-fps 30,
## and "left" for the other direction. Else the checks, or only the one that is named.

## Who drags whom, how that body lies, and whether its head is on the side where it goes to.
const WAYS := {
	"feet": {by = "", who = "resident", pose = "", head = false},
	"wrists": {by = "", who = "blast", pose = "", head = true},
	"front": {by = "", who = "robber", pose = "front", head = false},
	"guts": {by = "", who = "claws", pose = "guts", head = true},
	"halves": {by = "", who = "runs", pose = "halves", head = false},
	"cuffs": {by = "", who = "cuffs", pose = "cuffed", head = true},
	"james": {by = "james", who = "chef", pose = "", head = false},
	"pilot": {by = "pilot", who = "resident", pose = "", head = true},
	"swat": {by = "", who = "swat", pose = "", head = false},
	"bag": {by = "", who = "resident", pose = "bag", head = false},
	"scared": {by = "", who = "resident", pose = "", head = false},
	"door": {by = "", who = "resident", pose = "", head = false},
	"stairs": {by = "", who = "guard", pose = "", head = false},
}
const PARTS_OF_IT := ["holds", "kinds_of_bodies", "arrives", "lets_go", "through", "saves_it", "unseen_too"]
const RIGHT := "apt_2504"
const LEFT := "office_apartment"


## One that is not disturbed.
class Calm:
	extends ConvertHunt
	func _sees_somebody() -> bool:
		return false


func _ready() -> void:
	process_priority = 100
	get_tree().create_timer(100.0).timeout.connect(get_tree().quit)
	await begin()
	game.converts.turning.wants_from = INF
	game.clock.running = false
	for node: Node in [game.squad, game.flight, game.factions]:
		node.set_process(false)
	game.mimic.process_mode = Node.PROCESS_MODE_DISABLED
	var args := OS.get_cmdline_user_args()
	if args and args[0] == "film":
		films = true
		if "clean" in args: # to see what it does below all that
			PixelLight.restless = 0.0
		await _plays(args[1], -1.0 if "left" in args else 1.0)
	else:
		for part: String in PARTS_OF_IT:
			if args.is_empty() or args[0] == part:
				_empty()
				print("--- ", part)
				await call("_" + part)
		print("WRONG in total: ", bad)
	get_tree().quit()


func _plays(called: String, way: float) -> void:
	for thing: String in ["BurstCase", "Suitcase", "HandMarks", "BinPic", "Pushchair"]:
		if game.level.has_node(thing):
			game.level.get_node(thing).visible = false
	game.level.set_power(true)
	var body := drags(called, way)
	if called == "door": # out of a flat, and that is where it is wanted
		var from := RIGHT if way < 0.0 else LEFT
		var at: float = Building.ROOMS[from][3]
		game.survivor.place(Building.ROOMS[from][2] + 90.0 * way)
		it.enter(Building.place(from), at - 150.0)
		game.carrion.put(body, it.place, at - 190.0)
		game.mimic.nest = Mimic.HALLWAY
		print("to %s" % game.mimic._body_at())
	elif called == "stairs":
		await _goes_to("stairs_25", 330.0)
		game.level.set_power(true)
		game.survivor.facing = -1.0
		it.enter(Building.place("stairs_25"), 150.0 if way > 0.0 else 480.0)
		game.carrion.put(body, it.place, it.x + 30.0 * way)
		game.mimic.nest = Building.place("apt_2403" if way > 0.0 else RIGHT)
	print("begins at frame %d" % Engine.get_process_frames())
	if called == "scared":
		await wait(4.0)
		it.start(Convert.Does.HUNTS)
	for i in 9:
		await wait(1.0)
		print("%s at %d, %s" % [it.place, it.x, Convert.Does.keys()[it.does]])
	print("ends as ", ShotLook.read(body.look).pose if body.look.begins_with(Folk.LOOK) else body.look)


## Somebody lies at PLACE, and a convert stands there and wants to have them home.
func drags(called: String, way: float) -> Carrion.Remains:
	var how: Dictionary = WAYS[called]
	var about: Dictionary = LOOKS_OF.get(how.who, LOOKS_OF.bed)
	about = Folk.DATA.merged(about, true)
	var pose: String = how.pose
	if pose in ["", "bag", "cuffed"]:
		pose = Ragdoll.name_with(Lugged._shape_of("back"), 0.0, 5, pose == "cuffed")
	game.carrion._all = game.carrion.all().filter(func(one: Carrion.Remains) -> bool: return one.id != "folk:dragged" or not _clears(one))
	var body := game.carrion.leave(Mimic.HALLWAY, PLACE, ShotLook.key_of(about, pose), "folk:dragged")
	var head_right: bool = Lugged._shape_of(pose)[Ragdoll.TRUNK] > 0.0
	(body.picture as Sprite2D).flip_h = head_right != ((way > 0.0) == how.head)
	if how.pose == "bag":
		body.body.bagged = "plastic"
		body.body.show_bag()
	game.survivor.place(PLACE + (20.0 if films else -190.0) * way)
	game.survivor.facing = way
	makes(PLACE - 40.0 * way, how.by != "")
	if how.by:
		it.career = how.by
	it.own = Calm.new(it, game)
	it.own.body = body.id
	game.mimic.nest = Building.place(RIGHT if way > 0.0 else LEFT)
	game.mimic._knows_food(body)
	it.stage = 4
	it.start(Convert.Does.DRAGS)
	return body


func _clears(one: Carrion.Remains) -> bool:
	one.picture.queue_free()
	one.body.queue_free()
	return true


func has() -> Lugged:
	return it.own.lug if is_instance_valid(it.own.lug) else null


# --- checks --------------------------------------------------------------------------------------------------------------------

## How far the claws are from what they hold, at the worst, and how far the whole thing got.
func watch(seconds: float) -> Dictionary:
	var seen := {gap = 0.0, long = 0.0, parts = {}, low = 0.0, from = it.x, went = 0.0, looks = false, off = 0.0}
	var was := NAN
	while seconds > 0.0:
		await get_tree().process_frame
		seconds -= get_process_delta_time()
		var lug := has()
		if lug == null or it.place != Mimic.HALLWAY:
			continue
		seen.parts[lug.part] = true
		seen.went = absf(it.x - seen.from)
		seen.looks = it.facing == -lug.goes
		seen.off = (it.x - it.own._game.carrion.called(it.own.body).x) * lug.goes
		if lug.part == Lugged.Part.PULLS and lug.doll and lug._holds_for > 0.4:
			for i in 2:
				seen.gap = maxf(seen.gap, lug._palms[i].distance_to(lug.to_global(lug.doll.spot(lug._grip[i]))) if i == 0 or lug._grip != Lugged.COLLAR else 0.0)
			var box := lug.figure.box()
			seen.long = maxf(seen.long, box.size.x)
			seen.low = maxf(seen.low, box.end.y)
	return seen


func _holds() -> void:
	for way: float in [1.0, -1.0]:
		for called: String in ["feet", "wrists"]:
			drags(called, way)
			var seen := await watch(5.0)
			print("      %s" % [seen])
			check("%s %d: it bends down, straightens up and pulls" % [called, way], [Lugged.Part.BENDS, Lugged.Part.LIFTS, Lugged.Part.PULLS].all(func(one: int) -> bool: return seen.parts.has(one)))
			check("the claws stay on it (%.1f)" % seen.gap, seen.gap < 14.0)
			check("it looks at what it drags", seen.looks)
			check("it gets on (%d)" % seen.went, seen.went > 60.0)
			check("the body comes along", seen.off > 20.0 and seen.off < 150.0)
			_empty()


func _kinds_of_bodies() -> void:
	for called: String in ["front", "guts", "halves", "cuffs", "swat", "bag", "james", "pilot"]:
		drags(called, 1.0)
		var seen := await watch(3.6)
		check("%s: it pulls (%d, gap %.1f)" % [called, seen.went, seen.gap], seen.parts.has(Lugged.Part.PULLS) and seen.went > 20.0 and seen.gap < 14.0)
		check("in pieces", it.loose.visible and not it._body.visible)
		_empty()


## Put down in the end, and it lies there the way it was.
func _arrives() -> void:
	var body := drags("feet", 1.0)
	await until(func() -> bool: return has() != null and has().part == Lugged.Part.PULLS and has().way > 40.0, 6.0)
	var lug := has()
	it.own._puts_down(lug)
	var was := Rect2()
	while is_instance_valid(lug) and not lug.is_queued_for_deletion():
		if lug.doll:
			was = lug.figure.get_global_transform() * lug.figure.box()
		await get_tree().process_frame
	check("it lets go and closes its face", it.does != Convert.Does.DRAGS)
	var picture := body.picture as Sprite2D
	var box := picture.get_global_transform() * picture.get_rect()
	check("the body lies there", picture.visible and Ragdoll.is_name(ShotLook.read(body.look).pose))
	check("precisely where it was (%s, %s)" % [was, box], absf(was.get_center().x - box.get_center().x) < 5.0 and absf(was.end.y - box.end.y) < 5.0)
	check("one finds it there", absf(box.get_center().x - body.x) < 40.0)


func _lets_go() -> void:
	var body := drags("wrists", 1.0)
	await until(func() -> bool: return has() != null and has().part == Lugged.Part.PULLS and has().way > 30.0, 6.0)
	it.start(Convert.Does.HUNTS)
	await wait(0.1)
	check("it charges with nothing in its claws", it.loose.visible and not it.loose.is_lugging())
	await wait(2.4)
	check("the body falls back and lies there", body.picture.visible and not is_instance_valid(it.own.lug))


func _through() -> void:
	var body := drags("feet", 1.0)
	var got := await until(func() -> bool: return it.place != Mimic.HALLWAY, 12.0)
	check("through the door", got)
	await wait(0.3)
	check("the body too, and one sees it there", body.place == it.place and body.picture.visible)


func _saves_it() -> void:
	var body := drags("guts", 1.0)
	await until(func() -> bool: return has() != null and has().part == Lugged.Part.PULLS and has().way > 30.0, 6.0)
	it.own._puts_down(has())
	await wait(2.6)
	check("one still sees what was done to them", body.body.killed_so == "guts" and Tumble.kind_of(ShotLook.read(body.look).pose) == "guts")
	var picture := (body.picture as Sprite2D).texture.get_image()
	Folk._dressed.erase(body.look + " lies")
	check("made anew it is the same picture", Folk.lying(body.look).get_image().get_data() == picture.get_data())


func _unseen_too() -> void:
	var body := drags("feet", -1.0)
	game.show_place(Building.place("hall_25_east"), 600.0) if game.has_method("show_place") else await _goes_to("hall_25_east", 600.0)
	var x := it.x
	await wait(3.0)
	check("where nobody looks it goes on (%d)" % absf(it.x - x), absf(it.x - x) > 60.0 and has() == null and absf(body.x - it.x) < 100.0)
