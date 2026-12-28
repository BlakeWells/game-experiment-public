extends Node
## Development only: every top, jacket, pair of trousers and bag with the arms on their own, for both bodies, as one picture,
## and checks that nothing of the drawn arms is left. After `--`: a folder. Works with --headless.

const SHOWN := [0, 21, 82]
const AIMS := [Vector2(35, -5), Vector2(19, 21), Vector2(35, -5)]

var bad := 0


func _ready() -> void:
	var outfits := []
	for id: String in Item.ALL:
		var slot: String = Item.ALL[id].get("slot", "")
		if slot in ["top", "jacket", "trousers", "bag", "hands", "face", "shoulder"]:
			outfits.append(id)
	outfits.append("")
	for woman: bool in [false, true]:
		var wide := 12
		var sheet := Image.create_empty(wide * 210, ceili(outfits.size() / float(wide)) * 140, false, Image.FORMAT_RGBA8)
		sheet.fill(Color("6e7882"))
		Careers.is_woman = woman
		for i in outfits.size():
			var inventory := Inventory.new()
			for id: String in ["tee_white", "jeans", "sneakers", outfits[i]]:
				if id and outfits[i]:
					var item := Item.new(id)
					inventory.worn[Item.SLOTS.find(item.slot())] = item
			var began := Time.get_ticks_usec()
			var look := Wardrobe.dress_armed(inventory)
			var took := (Time.get_ticks_usec() - began) / 1000.0
			var whole := look.ahead.get_image()
			for k in SHOWN.size():
				var part := whole.get_region(Wardrobe._cell(SHOWN[k]))
				_paint(part, look.pieces, ArmedLook.spot_in(SHOWN[k], ArmedLook.SHOULDER) + Vector2(50, 70), AIMS[k])
				sheet.blend_rect(part, Rect2i(18, 0, 80, 140), Vector2i(i % wide * 210 + k * 68, i / wide * 140))
			var stand := whole.get_region(Wardrobe._cell(0))
			var stray := 0
			for y in range(24, 62):
				for x in Wardrobe.FRAME.x:
					stray += int(stand.get_pixel(x, y).a > 0.0 and (x < 36 or x > 72))
			if stray > 0 and not outfits[i] in Wardrobe.ON_BACK and not Wardrobe.OUTFITS.get(outfits[i], {}).has("armed"): # wider than anybody, or with a pack
				bad += 1
				print("WRONG  %s: %d pixels of an arm are left" % [outfits[i], stray])
			if i in [0, 9]:
				print("      %.0f ms for one outfit" % took)
			for piece: Array in look.pieces:
				if (piece[0] as Texture2D).get_image().get_used_rect().size.x < 5:
					bad += 1
					print("WRONG  %s: a piece of the arm is missing" % outfits[i])
		if OS.get_cmdline_user_args():
			sheet.save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], "woman" if woman else "man"])
	print("WRONG in total: %d" % bad)
	get_tree().quit()


## The near arm, put on in the same way as Arms does it.
func _paint(on: Image, pieces: Array, shoulder: Vector2, palm: Vector2) -> void:
	var joint := Arms.elbow(Vector2.ZERO, palm - Vector2(Arms.PALM, 0))
	var way := (palm - Vector2(Arms.PALM, 0) - joint).normalized()
	for one: Array in [[1, joint, way.angle()], [0, Vector2.ZERO, joint.angle()], [2, joint + way * Arms.FORE, 0.0]]:
		var picture: Image = pieces[one[0]][0].get_image()
		var into := Transform2D(one[2] - pieces[one[0]][2], (shoulder + one[1]).round()).affine_inverse()
		for y in on.get_height():
			for x in on.get_width():
				var spot := Vector2i((into * Vector2(x + 0.5, y + 0.5) + pieces[one[0]][1]).floor())
				if Rect2i(Vector2i.ZERO, picture.get_size()).has_point(spot) and picture.get_pixelv(spot).a > 0.0:
					on.set_pixel(x, y, picture.get_pixelv(spot))
