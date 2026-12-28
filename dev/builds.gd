extends Node
## Development only: the bodies of Wardrobe.BUILDS in every picture and every piece of clothing. They have to stand on the
## same line as the survivor, keep their size and lose nothing. After `--` a folder for pictures.

const WEARS := {
	"old": {trousers = "slacks", shoes = "felt_shoes", top = "shirt_plain", jacket = "cardigan"},
}
## Lowest and highest share of the survivor's height.
const TALL := {"old": [0.87, 1.02]}

var _wrong := 0


func _ready() -> void:
	var to: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else ""
	for build: String in Wardrobe.BUILDS:
		_measure(build)
		_dress(build, to)
	print("WRONG in total: %d" % _wrong)
	get_tree().quit()


func check(words: String, right: bool) -> void:
	_wrong += 0 if right else 1
	print("%s %s" % ["ok   " if right else "WRONG", words])


func _measure(build: String) -> void:
	var usual := Wardrobe.compose(WEARS[build], false).get_image()
	var since := Time.get_ticks_msec()
	var other := Wardrobe.compose(WEARS[build], false, false, false, 0, build).get_image()
	var first := Time.get_ticks_msec() - since
	since = Time.get_ticks_msec()
	Wardrobe.compose(WEARS[build], false, false, false, 0, build)
	print("%s dressed in %d ms, the next one in %d ms" % [build, first, Time.get_ticks_msec() - since])
	since = Time.get_ticks_msec()
	Wardrobe.compose(WEARS[build], false)
	print("the survivor in %d ms" % (Time.get_ticks_msec() - since))
	var floats := []
	var odd := []
	var cut := []
	for clip: String in Wardrobe.CLIPS:
		for i: int in Wardrobe.CLIPS[clip][1]:
			var cell := Wardrobe._cell(Wardrobe.CLIPS[clip][0] + i)
			var a := usual.get_region(cell).get_used_rect()
			var picture := other.get_region(cell)
			var b := picture.get_used_rect()
			if a.end.y != b.end.y:
				floats.append("%s %d (%d)" % [clip, i, b.end.y - a.end.y])
			var share := float(b.size.y) / a.size.y
			if clip != "climb" and (share < TALL[build][0] or share > TALL[build][1]):
				odd.append("%s %d (%.2f)" % [clip, i, share])
			if a.position.x > 0 and a.end.x < Wardrobe.FRAME.x and maxi(_many(picture, 0), _many(picture, Wardrobe.FRAME.x - 1)) > 3:
				cut.append("%s %d" % [clip, i])
	check("%s: the soles are where the survivor's are %s" % [build, floats], floats.is_empty())
	check("%s: the size fits in every pose %s" % [build, odd], odd.is_empty())
	check("%s: nothing is cut off at the edge %s" % [build, cut], cut.is_empty())


## How many pixels a column has.
func _many(picture: Image, x: int) -> int:
	return range(picture.get_height()).filter(func(y: int) -> bool: return picture.get_pixel(x, y).a > 0.0).size()


## Every piece of clothing and every mask.
func _dress(build: String, to: String) -> void:
	var by_slot := {}
	for id: String in Item.ALL:
		var slot: String = Item.new(id).slot()
		if slot and ResourceLoader.exists(Wardrobe.FOLDER % id):
			by_slot.get_or_add(slot, []).append(id)
	var pieces := []
	for slot: String in by_slot:
		for id: String in by_slot[slot]:
			pieces.append([slot, id])
	var board := Image.create_empty(1200, 140 * ceili(pieces.size() / 12.0), false, Image.FORMAT_RGBA8)
	board.fill(Color("788282"))
	Wardrobe._only = Wardrobe._cell(Wardrobe.SIDE)
	var bare := []
	for i in pieces.size():
		var wears: Dictionary = WEARS[build].duplicate()
		if pieces[i][0] == "top":
			wears.erase("jacket")
		var before := Wardrobe.compose(wears, false, false, false, 0, build).get_image()
		if wears.get(pieces[i][0], "") != pieces[i][1]:
			wears[pieces[i][0]] = pieces[i][1]
			var after := Wardrobe.compose(wears, false, false, false, 0, build).get_image()
			if before.get_data() == after.get_data():
				bare.append(pieces[i][1])
			before = after
		board.blend_rect(before, Rect2i(Vector2i.ZERO, Wardrobe.FRAME), Vector2i(i % 12 * 100, i / 12 * 140))
	Wardrobe._only = Rect2i()
	check("%s: all %d pieces of clothing can be seen on them %s" % [build, pieces.size(), bare], bare.is_empty())
	if to:
		board.save_png("%s/%s_clothes.png" % [to, build])
