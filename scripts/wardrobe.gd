class_name Wardrobe
extends RefCounted
## Dresses the survivor. Every piece of clothing is one sheet with the same poses in the same
## places, so an outfit is just those sheets laid on top of each other, once, when clothes change.

const FOLDER := "res://art/clothes/%s.png"
const FRAME := Vector2i(100, 140)
const COLUMNS := 12
## In what is put together from them there is one row more than on the sheets: see EatingLook.
const ROWS := 17
## On the sheets themselves, such as the open faces and claws of converts.
const SHEET_ROWS := 16
## First picture and number of pictures of each movement on the sheets.
const CLIPS := {
	"idle": [0, 8], "start": [8, 5], "walk": [13, 16], "stop_a": [29, 4], "stop_b": [33, 4],
	"turn": [37, 9], "pivot_a": [46, 7], "pivot_b": [53, 10], "run": [63, 7], "run_stop": [70, 7],
	"crouch": [77, 3], "sneak": [80, 8], "sneak_turn": [88, 6], "hide": [94, 4], "hide_breath": [98, 3],
	"breath": [101, 3], "low_breath": [104, 3], "toward": [107, 4], "to_back": [111, 4],
	"away": [115, 4], "lean": [119, 3], "hide_idle": [122, 4],
	"rail": [126, 2], "rest": [128, 2], "raise": [129, 3], "mouth": [131, 1],
	"cut": [132, 5], "skid": [137, 6], "step": [143, 5], "drink": [148, 7],
	"throw": [155, 8], "kick": [163, 6], "chop": [169, 5],
	"climb": [174, 4], "cringe": [180, 5],
	"knock": [185, 2], "sit": [187, 3],
	"eat_can": [192, 6],
}
## The picture that stands for somebody wherever they only stand: from the side.
const SIDE := 0
## Where the face is in it.
const PHOTO := Rect2i(35, 1, 32, 40)

## Clips in which the head can be turned round on its own. Not with a hand over the mouth.
const GLANCES := ["idle", "start", "walk", "stop_a", "stop_b", "run", "crouch", "sneak"]
## The face ends where a row falls so far short of its front. The skull is widest within so many rows from the top, and the
## nape lies so far in from it. Fewer pixels than this in a row, or beyond such a gap, are no part of the head.
const CHIN := 5
const SKULL := 14
const NAPE := 5
const SPECK := 2
const STRAY := 3
## Clips that show the hands in front, and the steel around the wrists in the picture they come from.
const BOUND := ["idle", "start", "walk", "stop_a", "stop_b", "pivot_a", "pivot_b", "run", "run_stop", "breath", "drink"]
const CUFFS := [[Rect2i(66, 75, 3, 5), Color("8f99a1")], [Rect2i(66, 75, 1, 5), Color("c9d1d7")], [Rect2i(69, 79, 4, 1), Color("6b747c")]]

## Other bodies than those of the man and the woman. They are dressed like the man, get a head of their own and are then
## reshaped as a whole, so whatever is worn fits. See source_art/builds.py, which makes both pictures.
const BUILDS := {"old": "Old man"}
const BUILD := "res://art/builds/%s.png"
## A body that wears women's clothes and keeps the head it has: "teen", a girl a bit shorter than the grown-ups. Nobody in the game
## has it yet, so it is not among BUILDS. See source_art/school/school.py.
const HER_BUILDS := ["teen"]
## A pixel in there that does not move: 128, 128, 128, 255, as one number.
const STAYS := -8355712

## Other faces, each with a head and hair of its own in every picture: source_art/looks.py makes them. `build` is the body of
## BUILDS that it is for. Somebody has one under "looks" in what they wear, alone or with a skin: "crop dark".
const LOOKS := {
	"buzz": {name = "Shaved head, beard"}, "glasses": {name = "Brown hair, glasses"}, "blond": {name = "Long blond hair, beard"},
	"moustache": {name = "Dark curls, moustache"}, "grey": {name = "Grey hair and beard"},
	"crop": {name = "Short black curls"}, "bob": {name = "Red bob"}, "bun": {name = "Grey bun, glasses"},
	"ponytail": {name = "Blond ponytail"}, "pixie": {name = "Short brown hair"},
	"watchman": {name = "Bald, grey walrus moustache"}, "freckles": {name = "Two red braids, freckles"},
	"redbeard": {name = "Red hair, full beard"}, "blackbeard": {name = "Black hair, full beard"},
	"red_bob": {name = "Short red hair, freckles"}, "black_bob": {name = "Short black hair, girl"}, "silver": {name = "Silver hair, clean shaven"}, "shades": {name = "Dark hair, sunglasses"}, "fade": {name = "Short cropped hair, goatee, sunglasses"},
	"inspector": {name = "Black hair combed back, scar on the cheek"}, "lieutenant": {name = "Dark brown hair in a low bun"}, "veteran": {name = "Dark brown ponytail, a grey strand"},
	"old_dark": {name = "White moustache", build = "old"},
}
const HEAD_OF := "look_%s"
## What red, green and blue of every tone of skin are multiplied with. source_art/looks.py has the same.
const SKINS := {"brown": Vector3(0.78, 0.69, 0.62), "dark": Vector3(0.56, 0.46, 0.41)}
## Every tone of bare skin on the sheets of heads and tops.
const SKIN_INKS := ["d6b296", "caa888", "c7a68c", "bc9c7e", "b89981", "ae9075", "ab8e78", "a98466", "a2866d", "9d7b5f", "917258", "876a52", "755b4c", "674e3f", "544034", "44342a"]

## Where the head is in other pictures, seen from where it is in SIDE, and where its top is there and its chin ends below that.
const HEAD_MOVES := {77: Vector2i(12, 16), 78: Vector2i(17, 40), 79: Vector2i(17, 42), 80: Vector2i(17, 43), 81: Vector2i(17, 43), 82: Vector2i(18, 43),
	83: Vector2i(19, 43), 84: Vector2i(19, 44), 85: Vector2i(18, 44), 86: Vector2i(18, 43), 87: Vector2i(17, 43), 160: Vector2i(9, 2)}
const HEAD_TOP := 8
const CHIN_ENDS := 20
const HEAD_LEFT := 42
const NECK_WIDE := 11

## Behind the neck in the picture ArmedLook.FROM, for _cover_nape().
const NAPE_AT := Rect2i(40, 24, 19, 24)
const NAPE_COLLAR := 2

static var _images := {}
## An image with this remembers a box around what is drawn in each of its pictures, so the empty rest of them need not be laid
## on anything. Sheets with KEPT never change, so they get one when they are first needed.
const BOXES := &"boxes"
const KEPT := &"kept"
## By build: where pixels go, and where they come from.
static var _moves := {}
static var _photos := {}
## By skin: what each tone becomes, both as one number. And every tone that comes out of that.
static var _tans := {}
static var _tanned := {}
## By picture in art/builds: the pixels that it names.
static var _numbers := {}
## Where `tear` rips, from and to, as shares of the width and height. And the light and the shaded padding, and the edge of a rip.
const RIPS := [Vector4(0.72, 0.3, 0.42, 0.66), Vector4(0.8, 0.58, 0.6, 0.92)]
const PADDING := [Color("a08f70"), Color("695c46"), Color("0b0c10")]
## If set, only this part of every sheet is used.
static var _only := Rect2i()


## After the name of a sheet: the same with its plates broken, made by `tear`.
const TORN := "_torn"
## These leave the arms free, so what is worn below shows as a whole.
const OPEN_SIDED := ["police_vest", "guard_vest", "body_armor", "hi_vis", "navy_vest", "police_vest" + TORN, "body_armor" + TORN, "navy_vest" + TORN]
## Outfits that are one thing to wear: the pieces that they are drawn with. The soldiers' are of source_art/navy_uniform:
## whole figures, with their pack and gloves, a `collar` in front of the neck, and `armed` without arms. The officers' is the same in navy, by police_kit.py. The pilot's is of navy_kit.py.
const OUTFITS := {
	"navy_olive": {top = "navy_olive", collar = "navy_olive_collar", trousers = "navy_olive_legs", shoes = "navy_olive_boots", face = "navy_olive_mask", helmet = "navy_olive_helmet", armed = "navy_olive_armed"},
	"navy_grey": {top = "navy_grey", collar = "navy_grey_collar", trousers = "navy_grey_legs", shoes = "navy_grey_boots", face = "navy_grey_mask", helmet = "navy_grey_helmet", armed = "navy_grey_armed"},
	"navy_flight": {top = "navy_flight", jacket = "navy_vest", trousers = "navy_flight_legs", shoes = "navy_boots_tan", hands = "navy_gloves", face = "face_mask", shoulder = "flashlight", helmet = "navy_cap"},
	"navy_olive" + TORN: {top = "navy_olive" + TORN, collar = "navy_olive_collar", trousers = "navy_olive_legs", shoes = "navy_olive_boots", face = "navy_olive_mask", helmet = "navy_olive_helmet", armed = "navy_olive_armed" + TORN},
	"navy_grey" + TORN: {top = "navy_grey" + TORN, collar = "navy_grey_collar", trousers = "navy_grey_legs", shoes = "navy_grey_boots", face = "navy_grey_mask", helmet = "navy_grey_helmet", armed = "navy_grey_armed" + TORN},
	"navy_flight" + TORN: {top = "navy_flight", jacket = "navy_vest" + TORN, trousers = "navy_flight_legs", shoes = "navy_boots_tan", hands = "navy_gloves", face = "face_mask", shoulder = "flashlight", helmet = "navy_cap"},
	"swat": {top = "swat", collar = "swat_collar", trousers = "swat_legs", shoes = "swat_boots", face = "swat_mask", helmet = "swat_helmet", armed = "swat_armed"},
}
## All hair is under these.
const HIDES_HAIR := ["navy_olive_helmet", "navy_grey_helmet", "swat_helmet", "balaclava"]
## Tops with a hood of their own, and what comes over the top from below.
const HOODS := {"hoodie": "hood", "old_hoodie": "hood_old_hoodie", "red_hoodie": "hood_red_hoodie", "black_hoodie": "hood_black_hoodie"}
## Bags on the back. What sticks out behind it is on a sheet of its own, id + "_behind", below the body. See source_art/police_pack.py.
const ON_BACK := ["duffel", "police_pack"]
const BIBS := {"overalls": "over_overalls"}
## Jackets with a collar that stands up in front of the neck. A hood lies over it.
const COLLARS := {"flight_jacket": "flight_collar"}
## Where a jacket lets what is worn below show through. All others are cut like the first one.
const UNDER := {"flight_jacket": "under_flight_jacket"}


## The names of the pictures of all that is worn there, by slot.
static func worn_in(inventory: Inventory) -> Dictionary:
	var wears := {}
	for i in Item.SLOTS.size():
		var item: Item = inventory.worn[i]
		if item and i != Inventory.CLIP:
			wears[Item.SLOTS[i]] = item.id + (TORN if item.is_broken else "")
	if Careers.face():
		wears.looks = Careers.face()
	return wears


## With `looks_back` the head is turned round in the pictures of GLANCES.
## With `bound` the hands are held together in front, with steel around the wrists.
static func dress(inventory: Inventory, looks_back := false, bound := false) -> ImageTexture:
	return compose(worn_in(inventory), Careers.is_woman, looks_back, bound, Careers.beard)


## Somebody with a career, dressed for it. `mask` is an id, or "" for a bare face.
static func person(career: String, woman: bool, mask := "", look := {}, build := "") -> ImageTexture:
	return compose(worn_by(career, mask, look, woman), woman, false, false, 0, build)


## What somebody of that career wears, by slot.
static func worn_by(career: String, mask := "", look := {}, woman := Careers.is_woman) -> Dictionary:
	var one: Dictionary = Careers.ALL[career]
	var wears := {}
	for id: String in [look.get("top", one.tops[0])] + one.worn:
		wears[Item.new(id).slot()] = id
	if mask == "*": # as they are played
		if Careers.face(career, woman):
			wears.looks = Careers.face(career, woman)
	else:
		wears.erase("face")
		if mask:
			wears.face = mask
		_give_face(wears, career, woman)
	return wears


## Whoever has this career in the building looks like themselves, and the survivor like Careers.face.
static func _give_face(wears: Dictionary, career: String, woman: bool) -> void:
	var looks := Residents.looks_of(career) if career != Careers.chosen else Careers.face(career, woman)
	if looks:
		wears.looks = looks


## The head out of LOOKS and the skin out of SKINS of somebody dressed like that, each "" for the usual one.
static func looks_of(wears: Dictionary, build := "") -> Dictionary:
	var found := {head = "", skin = ""}
	for word: String in str(wears.get("looks", "")).split(" ", false):
		if SKINS.has(word):
			found.skin = word
		elif LOOKS.has(word) and LOOKS[word].get("build", "") == build:
			found.head = word
	return found


## The sheet of an open face, for that skin.
static func open_face(woman: bool, open: int, wears: Dictionary) -> String:
	var skin: String = looks_of(wears).skin
	return "open_%s_%d" % [skin, open] if skin and open > 1 else "%sopen_%d" % ["w_" if woman else "", open]


## The picture on somebody's ID card: their face, bare, over their collar.
static func photo(career: String, woman: bool, look: Dictionary) -> Texture2D:
	var key := "%s %s %s" % [career, woman, look]
	if not _photos.has(key):
		var one: Dictionary = Careers.ALL[career]
		_only = Rect2i(Vector2i(SIDE % COLUMNS, SIDE / COLUMNS) * FRAME, FRAME)
		var wears := {"top": look.get("top", one.tops[0])}
		if career == Careers.DEFAULT: # Marsh has had this taken for work
			wears = {"top": "shirt", "jacket": "suit"}
		_give_face(wears, career, woman)
		var whole := compose(wears, woman).get_image()
		_only = Rect2i()
		_photos[key] = _on_card(whole)
	return _photos[key]


## The same of anybody, by what Folk draws them from.
static func photo_of(about: Dictionary) -> Texture2D:
	var wears: Dictionary = about.get("wears", {}).duplicate()
	if wears.is_empty():
		return photo(about.career if Careers.ALL.has(about.get("career", "")) else "unemployed", about.woman, {})
	wears.erase("face")
	var body: String = about.get("body", "") if BUILDS.has(about.get("body", "")) or about.get("body", "") in HER_BUILDS else ""
	var key := str([wears, about.woman, body])
	if not _photos.has(key):
		_only = Rect2i(Vector2i(SIDE % COLUMNS, SIDE / COLUMNS) * FRAME, FRAME)
		var whole := compose(wears, about.woman, false, false, int(about.get("beard", 0)), body).get_image()
		_only = Rect2i()
		_photos[key] = _on_card(whole)
	return _photos[key]


static func _on_card(whole: Image) -> Texture2D:
	var card := Image.create_empty(PHOTO.size.x, PHOTO.size.y, false, Image.FORMAT_RGBA8)
	card.fill(Color("8fa5ab"))
	card.blend_rect(whole, PHOTO, Vector2i.ZERO)
	return ImageTexture.create_from_image(card)


## The survivor without arms and the arms on their own, for when they hold something. See ArmedLook.
static func dress_armed(inventory: Inventory) -> ArmedLook:
	return armed(worn_in(inventory), Careers.is_woman, Careers.beard)


## The same for anybody, by what they wear.
static func armed(wears: Dictionary, woman: bool, beard := 0, build := "") -> ArmedLook:
	wears = OUTFITS.get(wears.get("top", ""), wears)
	woman = woman and not build
	var of := "w_" if woman else ""
	var legs := _copy(_sheet(of + wears.get("trousers", "legs")))
	_lay(legs, _sheet(of + wears.get("shoes", "feet")))
	_only = _cell(ArmedLook.FROM)
	var chest := _layers(wears, woman, false, 0, ["chest"])
	var over := _layers(wears, woman, false, 0, ["over"])
	var behind := _layers(wears, woman, false, 0, ["behind"])
	var head := _layers(wears, woman, false, beard, ["head"], build)
	var turned := _layers(wears, woman, true, beard, ["head"], build)
	var bare := _sheet(of + "torso")
	var vest := _sheet(of + wears.jacket) if wears.get("jacket", "") in OPEN_SIDED else null
	_only = Rect2i()
	return ArmedLook.make(legs, chest, over, head, turned, bare, woman, vest, _sheet(wears.armed) if wears.has("armed") else null, build, behind)


## Only one frame of it, which is much sooner done.
static func still(career: String, woman: bool, look: Dictionary, number := SIDE) -> ImageTexture:
	_only = Rect2i(Vector2i(number % COLUMNS, number / COLUMNS) * FRAME, FRAME)
	var done := person(career, woman, "*", look)
	_only = Rect2i()
	return done


## Puts somebody together from what they wear, by slot, and what they are. `build` is one of BUILDS, or "" for an ordinary
## body.
static func compose(wears: Dictionary, woman: bool, looks_back := false, bound := false, beard := 0, build := "") -> ImageTexture:
	if build in HER_BUILDS:
		return ImageTexture.create_from_image(_reshaped(compose(wears, true, looks_back, bound).get_image(), build))
	wears = OUTFITS.get(wears.get("top", ""), wears)
	var of := "w_" if woman and not build else ""
	var look := _copy(_sheet(of + wears.get("trousers", "legs")))
	_lay(look, _sheet(of + wears.get("shoes", "feet")))
	var legs := look
	var eating := [] if bound or _only.has_area() else EatingLook.make(legs, wears, woman and not build, beard, build)
	if bound: # the arms go on afterwards, all from one picture
		look = _empty(legs.get_size())
	_lay(look, _layers(wears, woman and not build, looks_back, beard, ["behind", "chest", "head", "over"], build))
	if bound:
		look = _bind(legs, look)
	else:
		_lay(look, _sheet("axe_swing")) # only in the pictures of chopping
	if build:
		look = _reshaped(look, build)
	if not _only.has_area():
		look.crop(COLUMNS * FRAME.x, ROWS * FRAME.y)
		for i in eating.size():
			look.blit_rect(eating[i], Rect2i(Vector2i.ZERO, FRAME), _cell(CLIPS.eat_can[0] + i).position)
	return ImageTexture.create_from_image(look)


## Gets one of the sheets ready that such a person is put together from. False when there is none left to do, so that whoever
## has time before somebody is seen can spread the work over a few frames.
static func prepare(wears: Dictionary, woman: bool) -> bool:
	wears = OUTFITS.get(wears.get("top", ""), wears)
	var of := "w_" if woman else ""
	var needs := [of + wears.get("trousers", "legs"), of + wears.get("shoes", "feet"), of + wears.get("top", "torso"), of + "torso", "axe_swing"]
	var head: String = looks_of(wears).head
	needs.append_array([HEAD_OF % head] if head else [of + "head", of + "hair_black"])
	if HOODS.has(wears.get("top", "")):
		needs.append(of + HOODS[wears.top])
	elif not head:
		needs.append(of + "neck")
	if wears.has("jacket") and not wears.jacket in OPEN_SIDED:
		needs.append(of + "under_jacket")
	for slot: String in ["jacket", "hands", "belt", "bag", "shoulder"]:
		if wears.has(slot):
			needs.append(of + wears[slot])
	if wears.get("bag", "") in ON_BACK:
		needs.append(of + wears.bag + "_behind")
	for id: String in needs:
		if not _images.has(id) or not _images[id].has_meta(BOXES):
			_boxes(_whole(id))
			return true
	return false


## The same person with another body: a belly, or a bent back.
static func _reshaped(look: Image, build: String) -> Image:
	var key := "%s %s" % [build, _only]
	if not _moves.has(key):
		_moves[key] = _read_moves(build)
	var from := look.get_data().to_int32_array()
	var to := from.duplicate()
	var targets: PackedInt32Array = _moves[key][0]
	var sources: PackedInt32Array = _moves[key][1]
	for i in targets.size():
		to[targets[i]] = from[sources[i]]
	return Image.create_from_data(look.get_width(), look.get_height(), false, Image.FORMAT_RGBA8, to.to_byte_array())


## Red and green of each pixel are 128 and how many columns and rows away it is taken from.
static func _read_moves(build: String) -> Array:
	var map := (load(BUILD % build) as Texture2D).get_image()
	map.convert(Image.FORMAT_RGBA8)
	if _only.has_area():
		map = map.get_region(_only)
	var wide := map.get_width()
	var pixels := map.get_data().to_int32_array()
	var targets := PackedInt32Array()
	var sources := PackedInt32Array()
	for i in pixels.size():
		var pixel := pixels[i]
		if pixel != STAYS:
			targets.append(i)
			sources.append(i + (pixel & 0xff) - 128 + ((pixel >> 8 & 0xff) - 128) * wide)
	return [targets, sources]


## Everything above the belt, or some of it: a bag "behind" the back, "chest" with its arms, "head", and what is "over" all that.
static func _layers(wears: Dictionary, woman: bool, looks_back := false, beard := 0, parts := ["behind", "chest", "head", "over"], build := "") -> Image:
	var of := "w_" if woman else ""
	var top: String = wears.get("top", "")
	var who := looks_of(wears, build)
	var size := _sheet(of + "torso").get_size()
	var look := _empty(size)
	if "behind" in parts and wears.get("bag", "") in ON_BACK:
		_lay(look, _sheet(of + wears.bag + "_behind"))
	if "chest" in parts:
		var chest := _sheet(of + (top if top else "torso"))
		if BIBS.has(wears.get("trousers", "")):
			chest = _copy(chest)
			_lay(chest, _sheet(of + BIBS[wears.trousers]))
		if wears.has("jacket") and not wears.jacket in OPEN_SIDED:
			# Only what shows between the open sides of the jacket.
			var shown := _empty(size)
			var boxes := _boxes(chest)
			for box: Rect2i in boxes if boxes else [_all(look)]:
				if box.has_area():
					shown.blit_rect_mask(chest, _sheet(of + UNDER.get(wears.jacket, "under_jacket")), box, box.position)
			_add_boxes(shown, boxes)
			_lay(look, shown)
		else:
			_lay(look, chest)
		if wears.has("jacket"):
			_lay(look, _sheet(of + wears.jacket))
			if _only == _cell(ArmedLook.FROM) and not wears.jacket in OPEN_SIDED:
				_cover_nape(look, _sheet(of + wears.jacket))
	if "head" in parts:
		var covered: bool = ["helmet", "face", "hood"].any(func(slot: String) -> bool: return wears.get(slot, "") in HIDES_HAIR)
		if covered and not build:
			of = ""
		var in_cloth: bool = covered and not build and (wears.has("face") or wears.has("hood")) # all of it, so no ear and no nape shows; who eats has the mask off
		var own: bool = build != "" or who.head != "" and not covered # a head that has its hair and neck
		var head: String = HEAD_OF % who.head if own and who.head else build + "_head" if build else of + "head"
		if in_cloth:
			head = "head_covered"
		if own and who.head and not build and "chest" in parts:
			_clear_crumbs(look, of != "")
		if not HOODS.has(top) and not own:
			_lay(look, _sheet("neck_covered" if in_cloth else of + "neck")) # only seen from behind
		var mask: String = wears.get("face", "")
		var hooded: bool = wears.get("face", "") in HIDES_HAIR or wears.has("hood")
		var on_head := [head] if own or hooded else [head, of + "hair_black"]
		if beard and not woman and not own and not covered:
			on_head.append("beard_%d" % beard)
		if wears.has("hood"): # wool over all of the head, below any mask
			on_head.append(wears.hood)
		if mask and ResourceLoader.exists(FOLDER % mask):
			on_head.append(mask)
		if wears.has("helmet"):
			on_head.append(wears.helmet)
		var collar: String = wears.collar if wears.has("collar") else HOODS[top] if HOODS.has(top) else COLLARS.get(wears.get("jacket", ""), "")
		var hood := _sheet(of + collar) if collar else null
		if looks_back: # the neck and the hood stay with the body, and the face comes in front of them
			_lay(look, _neck(head))
			if hood:
				_lay(look, hood)
		if looks_back and not build and not _only.has_area():
			_clear_chin(look, head)
		for piece: String in on_head:
			_lay(look, _turned(piece, head) if looks_back else _sheet(piece))
		if hood and not looks_back:
			_lay(look, hood)
	of = "w_" if woman else ""
	if "chest" in parts and wears.has("hands"):
		_lay(look, _sheet(of + wears.hands))
	if who.skin:
		_tan(look, who.skin)
	if "over" in parts:
		if wears.has("belt"):
			_lay(look, _sheet(of + wears.belt))
		if wears.has("bag"):
			_lay(look, _sheet(of + wears.bag))
		if wears.has("shoulder"):
			_lay(look, _sheet(of + wears.shoulder)) # over whatever else is worn
	return look


## Gives all skin on it another colour. That of the legs stays: only shorts and bare feet would show it.
static func _tan(look: Image, skin: String) -> void:
	if not _tans.has(skin):
		var by: Vector3 = SKINS[skin]
		_tans[skin] = {}
		for code: String in SKIN_INKS:
			var ink := Color(code)
			var new := Color8(roundi(ink.r8 * by.x), roundi(ink.g8 * by.y), roundi(ink.b8 * by.z))
			_tans[skin][_as_number(ink)] = _as_number(new)
			_tanned[new.to_rgba32()] = true
	var tones: Dictionary = _tans[skin]
	var pixels := look.get_data().to_int32_array()
	if _only.has_area():
		for i in pixels.size():
			if tones.has(pixels[i]):
				pixels[i] = tones[pixels[i]]
	else:
		for i in _pixels_of("skin"):
			if tones.has(pixels[i]):
				pixels[i] = tones[pixels[i]]
	look.set_data(look.get_width(), look.get_height(), false, Image.FORMAT_RGBA8, pixels.to_byte_array())


## The colours of such a picture are numbers of pixels on a sheet.
static func _pixels_of(name: String) -> PackedInt32Array:
	if not _numbers.has(name):
		var where := (load(BUILD % name) as Texture2D).get_image()
		where.convert(Image.FORMAT_RGBA8)
		var all := where.get_data().to_int32_array()
		for i in all.size():
			all[i] &= 0xffffff
		_numbers[name] = all
	return _numbers[name]


## Some tops have bits of a line around the head, which only do not show beside the survivor's dark hair.
static func _clear_crumbs(look: Image, woman: bool) -> void:
	var wide := COLUMNS * FRAME.x
	for i in _pixels_of("w_crumbs" if woman else "crumbs"):
		var spot := Vector2i(i % wide, i / wide)
		if not _only.has_area():
			look.set_pixelv(spot, Color.TRANSPARENT)
		elif _only.has_point(spot):
			look.set_pixelv(spot - _only.position, Color.TRANSPARENT)


## As it stands in the pixels of an image.
static func _as_number(ink: Color) -> int:
	return PackedByteArray([ink.r8, ink.g8, ink.b8, 255]).decode_s32(0)


## Whether that is a tone of one of SKINS.
static func is_tanned(ink: Color) -> bool:
	return _tanned.has(ink.to_rgba32())


## In the picture that bodies without arms come from, every jacket is cut so low behind the neck that half the back is shirt.
## There it gets the colour of the jacket below, up to a collar of two rows.
static func _cover_nape(look: Image, jacket: Image) -> void:
	for x in range(NAPE_AT.position.x, NAPE_AT.end.x):
		var top := NAPE_AT.position.y
		while top < NAPE_AT.end.y and look.get_pixel(x, top).a == 0.0:
			top += 1
		var edge := top
		while edge < NAPE_AT.end.y and jacket.get_pixel(x, edge).a == 0.0:
			edge += 1
		if edge == NAPE_AT.end.y or edge <= top:
			continue
		var cloth := edge
		while cloth < NAPE_AT.end.y and (jacket.get_pixel(x, cloth).a == 0.0 or jacket.get_pixel(x, cloth).is_equal_approx(ArmedLook.INK)):
			cloth += 1
		var ink := jacket.get_pixel(x, cloth)
		if ink.a > 0.0:
			look.fill_rect(Rect2i(x, top + NAPE_COLLAR, 1, maxi(0, cloth - top - NAPE_COLLAR)), ink)


## The first picture of drinking has both hands in front. In all others that show the survivor from the side, everything
## above the belt is taken from there, and the legs walk on below it.
static func _bind(legs: Image, rest: Image) -> Image:
	var both := _copy(legs)
	_lay(both, rest)
	var hands := rest.get_region(_cell(CLIPS.drink[0]))
	for one: Array in CUFFS:
		hands.fill_rect(one[0], one[1])
	for clip: String in BOUND:
		for i: int in CLIPS[clip][1]:
			var cell := _cell(CLIPS[clip][0] + i)
			both.blit_rect(legs, cell, cell.position)
			both.blend_rect(hands, Rect2i(Vector2i.ZERO, FRAME), cell.position)
	return both


static func _cell(number: int) -> Rect2i:
	return Rect2i(Vector2i(number % COLUMNS, number / COLUMNS) * FRAME, FRAME)


static func _lay(look: Image, piece: Image) -> void:
	var boxes := _boxes(piece)
	if boxes.is_empty():
		look.blend_rect(piece, _all(look), Vector2i.ZERO)
		look.remove_meta(BOXES)
		return
	for box: Rect2i in boxes:
		if box.has_area():
			look.blend_rect(piece, box, box.position)
	_add_boxes(look, boxes)


## Where something is drawn on it, by picture, or [] when that is not known.
static func _boxes(image: Image) -> Array:
	if not image.has_meta(BOXES):
		if not image.has_meta(KEPT):
			return []
		var found := []
		for number in image.get_width() / FRAME.x * (image.get_height() / FRAME.y):
			var cell := _cell(number)
			var used := image.get_region(cell).get_used_rect()
			found.append(Rect2i(cell.position + used.position, used.size))
		image.set_meta(BOXES, found)
	return image.get_meta(BOXES)


## Something was drawn on it in these boxes.
static func _add_boxes(look: Image, boxes: Array) -> void:
	if not look.has_meta(BOXES):
		return
	var before: Array = look.get_meta(BOXES)
	if before.is_empty():
		look.set_meta(BOXES, boxes.duplicate())
		return
	for i in boxes.size():
		if boxes[i].has_area():
			before[i] = before[i].merge(boxes[i]) if before[i].has_area() else boxes[i]


## Something empty to draw on.
static func _empty(size: Vector2i) -> Image:
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.set_meta(BOXES, [])
	return image


## One like it to draw on.
static func _copy(image: Image) -> Image:
	var copy := image.duplicate() as Image
	copy.remove_meta(KEPT)
	copy.remove_meta(BOXES)
	var boxes := _boxes(image)
	if boxes:
		copy.set_meta(BOXES, boxes.duplicate())
	return copy


static func _all(image: Image) -> Rect2i:
	return Rect2i(Vector2i.ZERO, image.get_size())


## The pictures in which the head can be turned. In handcuffs everything above the belt comes from the first one.
static func _glances() -> Array:
	var numbers := [CLIPS.drink[0], ArmedLook.FROM]
	for clip: String in GLANCES:
		numbers.append_array(range(CLIPS[clip][0], CLIPS[clip][0] + CLIPS[clip][1]))
	return numbers


## How the head sits in each picture: {number: {jaw, left, right, nape}}. The neck begins in the row `jaw`. The head lies between
## `left` and `right`, and is mirrored between them. Turned round, its back is at `nape` in the row of the jaw.
static func _jaws(head: String) -> Dictionary:
	var called := head + " jaws"
	if not _images.has(called):
		var found := {}
		for number: int in _glances():
			var picture := _whole(head).get_region(_cell(number))
			var used := picture.get_used_rect()
			var right := 0
			var left := FRAME.x
			var skull := FRAME.x
			var ends := [] # of each row: where the face ends
			for y in range(used.position.y, used.end.y):
				var row := []
				for x in range(used.position.x, used.end.x):
					if picture.get_pixel(x, y).a > 0.0:
						row.append(x)
				var piece := []
				var longest := []
				for x: int in row: # what lies apart is a speck beside it
					if piece and x - piece[-1] > STRAY:
						piece = []
					piece.append(x)
					if piece.size() > longest.size():
						longest = piece
				row = longest
				ends.append(row[-1] if row.size() > SPECK else -1)
				if row.size() > SPECK:
					left = mini(left, row[0])
					right = maxi(right, row[-1])
					if ends.size() <= SKULL:
						skull = mini(skull, row[0])
			var last := ends.size() - 1
			while last > SKULL and ends[last] < right - CHIN:
				last -= 1
			found[number] = {jaw = used.position.y + last + 1, left = left, right = right, nape = left + right - skull - NAPE}
		_images[called] = found
	return _images[called]


## Only what is below the jaw, as far as the turned head reaches: the chin that looked the other way is gone.
static func _neck(head: String) -> Image:
	var called := head + " neck"
	if not _images.has(called):
		var image := _copy(_whole(head))
		var jaws := _jaws(head)
		for number: int in jaws:
			var at := _cell(number).position
			var one: Dictionary = jaws[number]
			image.fill_rect(Rect2i(at, Vector2i(FRAME.x, one.jaw)), Color.TRANSPARENT)
			image.fill_rect(Rect2i(at + Vector2i(one.nape + 1, one.jaw), Vector2i(FRAME.x - one.nape - 1, FRAME.y - one.jaw)), Color.TRANSPARENT)
		image.remove_meta(BOXES) # they are elsewhere now
		image.set_meta(KEPT, true)
		_images[called] = image
	return _part(_images[called])


## In the first picture of crouching the tops have a bit of the old chin on them, which would stick out behind.
static func _clear_chin(look: Image, head: String) -> void:
	var one: Dictionary = _jaws(head)[CLIPS.crouch[0]]
	look.fill_rect(Rect2i(_cell(CLIPS.crouch[0]).position + Vector2i(one.nape + 1, one.jaw - 1), Vector2i(8, 2)), Color.TRANSPARENT)


## A sheet with each head, or what sits on it, mirrored where the head is. The head itself comes without its neck, and
## slopes in towards it at the back, also where the body leans and the neck stood out behind.
static func _turned(id: String, head: String) -> Image:
	var called := "%s turned on %s" % [id, head]
	if not _images.has(called):
		var image := _copy(_whole(id))
		var jaws := _jaws(head)
		for number: int in jaws:
			var cell := _cell(number)
			var one: Dictionary = jaws[number]
			var part := image.get_region(cell)
			part.flip_x()
			var shift: int = one.left + one.right + 1 - FRAME.x # the picture was mirrored about its own middle
			image.fill_rect(cell, Color.TRANSPARENT)
			if id == head:
				part.fill_rect(Rect2i(0, one.jaw, FRAME.x, FRAME.y - one.jaw), Color.TRANSPARENT)
				part.fill_rect(Rect2i(0, 0, one.left - shift, FRAME.y), Color.TRANSPARENT)
				for up in NAPE:
					var x: int = one.nape + 1 + up - shift
					part.fill_rect(Rect2i(x, one.jaw - 1 - up, FRAME.x - x, 1), Color.TRANSPARENT)
			var from := Rect2i(maxi(0, -shift), 0, FRAME.x - absi(shift), FRAME.y)
			image.blit_rect(part, from, cell.position + Vector2i(maxi(0, shift), 0))
		image.remove_meta(BOXES) # they are elsewhere now
		image.set_meta(KEPT, true)
		_images[called] = image
	return _part(_images[called])


static func _sheet(id: String) -> Image:
	return _part(_whole(id))


static func _part(sheet: Image) -> Image:
	return sheet.get_region(_only) if _only.has_area() else sheet


static func _whole(id: String) -> Image:
	if id.ends_with(TORN) and not _images.has(id):
		var whole := _whole(id.trim_suffix(TORN))
		var torn := whole.duplicate() as Image
		for box: Rect2i in _boxes(whole):
			tear(torn, box)
		torn.remove_meta(BOXES)
		_images[id] = torn
	if not _images.has(id):
		var image := (load(FOLDER % (id if ResourceLoader.exists(FOLDER % id) else id.trim_prefix("w_"))) as Texture2D).get_image()
		image.convert(Image.FORMAT_RGBA8)
		if id.trim_prefix("w_") == "head":
			_same_head(image, CHIN_ENDS)
		elif id.trim_prefix("w_") == "hair_black" or id.begins_with("beard_") or id == "balaclava" or Item.ALL.get(id.trim_prefix("w_"), {}).get("slot") == "face":
			_same_head(image, FRAME.y)
		image.set_meta(KEPT, true)
		_images[id] = image
	return _images[id]


## Rips something with plates open where it is drawn: two long tears with the pale padding coming out, widest in the
## middle.
static func tear(image: Image, box: Rect2i) -> void:
	if box.size.x < 5 or box.size.y < 5:
		return
	for rip: Vector4 in RIPS:
		var from := Vector2(rip.x, rip.y) * Vector2(box.size)
		var to := Vector2(rip.z, rip.w) * Vector2(box.size)
		var steps := maxi(absi(int(to.y - from.y)), absi(int(to.x - from.x)))
		for i in steps + 1:
			var at := from.lerp(to, float(i) / maxi(1, steps)).round()
			var half := roundi(sin(PI * i / maxi(1, steps)) * 1.6)
			for wide in range(-half - 1, half + 2):
				var spot := box.position + Vector2i(at) + Vector2i(wide, 0)
				if box.has_point(spot) and image.get_pixelv(spot).a > 0.5:
					image.set_pixelv(spot, PADDING[2] if absi(wide) > half else PADDING[1 if wide < 0 or i % 4 == 3 else 0])


## The drawn heads of crouching and of the throw look half to the front, with a broad jaw. They get the one from standing, or
## what sits on it, as far down as `rows` below its top. The neck stays the one that fits the body.
static func _same_head(image: Image, rows: int) -> void:
	var from := _cell(SIDE)
	var part := image.get_region(Rect2i(from.position, Vector2i(FRAME.x, mini(FRAME.y, HEAD_TOP + rows))))
	for number: int in HEAD_MOVES:
		var cell := _cell(number)
		var by: Vector2i = HEAD_MOVES[number]
		image.fill_rect(Rect2i(cell.position, Vector2i(FRAME.x, mini(FRAME.y, HEAD_TOP + rows + by.y))), Color.TRANSPARENT)
		var fits := Rect2i(0, 0, FRAME.x - by.x, mini(part.get_height(), FRAME.y - by.y))
		image.blit_rect(part, fits, cell.position + by)
		if rows == CHIN_ENDS: # what is left of the broader jaw
			var neck_ends := HEAD_LEFT + by.x + NECK_WIDE
			image.fill_rect(Rect2i(cell.position + Vector2i(neck_ends, HEAD_TOP + rows + by.y), Vector2i(FRAME.x - neck_ends, 3)), Color.TRANSPARENT)
