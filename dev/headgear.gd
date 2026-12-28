extends Node
## Development only: whether skin or an ear shows beside what covers the whole head, in every picture, looking ahead and back.
## The skin of the head is made pink, so whatever is pink in the end was not covered, and the eyes in the balaclava must be
## no wider than eyes. After `--`: a folder for pictures. Whatever covers a head needs a line in WEARS.

const PINK := Color(1, 0, 1)
const WEARS := {
	"balaclava": {top = "black_hoodie", jacket = "body_armor", trousers = "cargo", shoes = "boots", face = "balaclava"},
	"bare_neck": {top = "tee_black", jacket = "body_armor", trousers = "cargo", shoes = "boots", face = "balaclava"},
	"olive": {top = "navy_olive"},
	"grey": {top = "navy_grey"},
	"swat": {top = "swat"},
}

## The hand that throws is drawn on the sheet of the head, and so are finger tips.
const HANDS := {"throw": 60, "low_breath": 6, "raise": 14, "cringe": 1}
## The widest that the slit for the eyes may be, from the front and in between.
const SLIT := 13


func _ready() -> void:
	for id: String in ["head", "neck", "w_neck", "head_covered", "neck_covered"]:
		Wardrobe._images[id] = _pink(Wardrobe._whole(id))
	var bad := 0
	for called: String in WEARS:
		for woman: bool in [false, true]:
			for back: bool in [false, true]:
				var look := Wardrobe.compose(WEARS[called], woman, back).get_image()
				var wrong := []
				for clip: String in Wardrobe.CLIPS:
					if clip == "eat_can": # the mask is off
						continue
					for i: int in Wardrobe.CLIPS[clip][1]:
						var number: int = Wardrobe.CLIPS[clip][0] + i
						var seen := _count(look, Wardrobe._cell(number))
						if seen > HANDS.get(clip, 0):
							wrong.append("%s %d: %d" % [clip, number, seen])
				print("%s %s, %s, looking %s%s" % ["WRONG" if wrong else "ok   ", called, "woman" if woman else "man", "back" if back else "ahead", ": " + ", ".join(wrong) if wrong else ""])
				bad += 1 if wrong else 0
				if OS.get_cmdline_user_args():
					look.save_png("%s/headgear_%s%s%s.png" % [OS.get_cmdline_user_args()[0], called, "_w" if woman else "", "_back" if back else ""])
	var wool := Wardrobe._whole("balaclava")
	for number in 190:
		var wide := _slit(wool, Wardrobe._cell(number))
		if wide > SLIT:
			print("WRONG picture %d: the slit is %d wide, there is an ear in it" % [number, wide])
			bad += 1
	print("WRONG in total: %d" % bad)
	get_tree().quit()


func _pink(from: Image) -> Image:
	var image := from.duplicate() as Image
	for y in image.get_height():
		for x in image.get_width():
			var is_now := image.get_pixel(x, y)
			if is_now.a > 0.5 and is_now.v > 0.45 and is_now.s > 0.2:
				image.set_pixel(x, y, PINK)
	return image


func _count(look: Image, cell: Rect2i) -> int:
	var many := 0
	for y in range(cell.position.y, cell.end.y):
		for x in range(cell.position.x, cell.end.x):
			many += 1 if look.get_pixel(x, y).is_equal_approx(PINK) else 0
	return many


func _slit(wool: Image, cell: Rect2i) -> int:
	var from := cell.end.x
	var to := cell.position.x
	for y in range(cell.position.y, cell.end.y):
		for x in range(cell.position.x, cell.end.x):
			var is_now := wool.get_pixel(x, y)
			if is_now.a > 0.5 and is_now.v > 0.45 and is_now.s > 0.2:
				from = mini(from, x)
				to = maxi(to, x)
	return to - from + 1
