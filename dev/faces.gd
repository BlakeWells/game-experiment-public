extends Node
## Development only: the other faces and skins of Wardrobe.LOOKS. Checks that everybody in texts/residents.txt has one that
## fits, and that no pose keeps a bit of the usual skin. After `--` a folder: then it also draws them into it, all residents
## side by side, and one picture for each look with every pose there is, or only for the looks named after it.

const GROUND := Color("6f7a80")
const SHIRTS := ["tee_white", "tee_red", "scrubs", "shirt", "work_shirt", "game_tee"]

var _wrong := 0


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	Careers.begin({})
	_residents()
	_skins()
	_costs()
	print("WRONG in total: %d" % _wrong)
	if words:
		_line_up(words[0])
		for look: String in Wardrobe.LOOKS:
			if words.size() < 2 or look in words:
				_poses(words[0], look)
	get_tree().quit()


func check(words: String, right: bool) -> void:
	_wrong += 0 if right else 1
	print("%s %s" % ["ok   " if right else "WRONG", words])


## Somebody like Folk.data, as they live in the building.
static func about(one: Dictionary) -> Dictionary:
	var build: String = one.get("body", "") if Wardrobe.BUILDS.has(one.get("body", "")) else ""
	return Folk.DATA.merged({career = one.career if one.career else "unemployed", body = build, wears = Residents.wears_of(one) if one.get("wears", "") else {},
		woman = Residents.is_woman(one.career) if one.career else one.get("body", "") == "woman"}, true)


func _residents() -> void:
	var odd := []
	var bare := []
	var alike := {}
	for one: Dictionary in Residents.all():
		var build: String = one.get("body", "") if Wardrobe.BUILDS.has(one.get("body", "")) else ""
		for word: String in str(one.get("looks", "")).split(" ", false):
			if not Wardrobe.SKINS.has(word) and (not Wardrobe.LOOKS.has(word) or Wardrobe.LOOKS[word].get("build", "") != build and one.get("body", "")):
				odd.append("%s: %s" % [one.name, word])
		var looks := Wardrobe.looks_of(Residents.wears_of(one), build)
		if build and looks.skin and not looks.head: # their usual heads have colours of their own, which no skin changes
			odd.append("%s: %s without a head for it" % [one.name, looks.skin])
		if one.get("wears", "") and not Residents.wears_of(one).has("trousers"):
			bare.append(one.name)
		if one.get("wears", ""):
			alike.get_or_add("%s %s" % [one.get("body", ""), one.get("looks", "")], []).append(one.name)
	check("everybody's face is there and fits their body %s" % [odd], odd.is_empty())
	check("and everybody has trousers on %s" % [bare], bare.is_empty())
	print("the same head: %s" % [alike.values().filter(func(all: Array) -> bool: return all.size() > 1)])


## In all poses, with bare arms: not one pixel of the usual skin above the belt.
func _skins() -> void:
	var usual := {}
	for code: String in Wardrobe.SKIN_INKS:
		usual[Wardrobe._as_number(Color(code))] = true
	for skin: String in Wardrobe.SKINS:
		for woman: bool in [false, true]:
			for shirt: String in SHIRTS:
				var wears := {top = shirt, trousers = "jeans", shoes = "boots", looks = "%s %s" % ["crop" if woman else "glasses", skin]}
				var since := Time.get_ticks_msec()
				var left := Array(Wardrobe._layers(wears, woman).get_data().to_int32_array()).filter(func(ink: int) -> bool: return usual.has(ink)).size()
				check("%s skin in %s, %s: %d pixels left (%d ms)" % [skin, shirt, "woman" if woman else "man", left, Time.get_ticks_msec() - since], left == 0)


## What a face and a skin cost when somebody is dressed.
func _costs() -> void:
	var wears := {top = "tee_white", trousers = "jeans", shoes = "boots"}
	for looks: String in ["", "crop", "crop dark"]:
		wears.looks = looks
		Wardrobe.compose(wears, true)
		var since := Time.get_ticks_usec()
		for i in 3:
			Wardrobe.compose(wears, true)
		print("dressed with \"%s\" in %d ms" % [looks, (Time.get_ticks_usec() - since) / 3000])


func _line_up(to: String) -> void:
	var all := Residents.all().filter(func(one: Dictionary) -> bool: return one.career or one.get("wears", ""))
	var board := Image.create_empty(12 * 90, ceili(all.size() / 12.0) * 142, false, Image.FORMAT_RGBA8)
	board.fill(GROUND)
	for i in all.size():
		_put(board, Folk.dressed(about(all[i])).get_image(), Rect2i(5, 0, 90, 140), Vector2i(i % 12 * 90, i / 12 * 142))
	board.save_png(to + "/residents.png")
	print(all.map(func(one: Dictionary) -> String: return one.name))


func _poses(to: String, look: String) -> void:
	var one := {}
	for resident: Dictionary in Residents.all():
		if look in str(resident.get("looks", "")).split(" ") and (resident.career and resident.career != Careers.chosen or resident.get("wears", "")): # who can be alive
			one = resident
	if one.is_empty():
		return
	var who := about(one)
	var key := Folk.key_of(who)
	var shot := ShotLook.of(who)
	shot.finish()
	var turned := ShotLook.of(who, true)
	turned.finish()
	var grabbed := GrabbedLook.make(FolkArms.wears_of(who), who.woman, 0, FolkArms.build_of(who))
	grabbed.finish()
	var armed := FolkArms.look_of(who, key)
	var open := Folk.dressed(who).get_image().duplicate() as Image
	var face := (load(Convert.ART % Wardrobe.open_face(who.woman, 3, FolkArms.wears_of(who))) as Texture2D).get_image()
	face.convert(Image.FORMAT_RGBA8)
	open.blend_rect(face, Rect2i(Vector2i.ZERO, face.get_size()), Vector2i.ZERO)
	_save("%s/%s_1.png" % [to, look], [Folk.dressed(who).get_image()])
	_save("%s/%s_2.png" % [to, look], [armed.ahead.get_image().get_region(Rect2i(0, 0, 1200, 1120)), armed.back.get_image().get_region(Rect2i(0, 0, 1200, 1120)), KnifeLook.of(who, key).sheet.get_image()])
	_save("%s/%s_3.png" % [to, look], [shot.sheet.get_image(), turned.sheet.get_image(), grabbed.sheet.get_image(), open.get_region(Rect2i(0, 0, 1200, 280)),
		Wardrobe.compose(FolkArms.wears_of(who), who.woman, true, false, 0, FolkArms.build_of(who)).get_image().get_region(Rect2i(0, 0, 1200, 280)),
		Wardrobe.compose(FolkArms.wears_of(who), who.woman, false, true, 0, FolkArms.build_of(who)).get_image().get_region(Rect2i(0, 0, 1200, 280))])


func _save(path: String, parts: Array) -> void:
	var rows := []
	for part: Image in parts: # what is wider goes on below
		for x in range(0, part.get_width(), 1200):
			rows.append(part.get_region(Rect2i(x, 0, mini(1200, part.get_width() - x), part.get_height())))
	var board := Image.create_empty(1200, rows.reduce(func(sum: int, part: Image) -> int: return sum + part.get_height(), 0), false, Image.FORMAT_RGBA8)
	board.fill(GROUND)
	var y := 0
	for part: Image in rows:
		_put(board, part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(0, y))
		y += part.get_height()
	board.save_png(path)


func _put(board: Image, what: Image, part: Rect2i, at: Vector2i) -> void:
	what.convert(Image.FORMAT_RGBA8)
	board.blend_rect(what, part, at)
