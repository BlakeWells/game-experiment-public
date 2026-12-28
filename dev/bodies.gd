extends Node
## Development only: paints what is left of each convert, lying, into art/dead_convert_<career>.png. Give the folder.


func _ready() -> void:
	var to: String = OS.get_cmdline_user_args()[0]
	for career: String in Careers.ORDER:
		var woman := Careers.ORDER.find(career) % 2 == 1
		var of := "w_" if woman else ""
		var cell := Rect2i(Vector2i.ZERO, Wardrobe.FRAME)
		var look := Wardrobe.still(career, woman, {}, 0).get_image()
		look.convert(Image.FORMAT_RGBA8)
		if look.get_width() > cell.size.x:
			look = look.get_region(cell)
		for layer: String in ["claws_2", "open_4"]:
			var piece := (load("res://art/clothes/%s%s.png" % [of, layer]) as Texture2D).get_image()
			piece.convert(Image.FORMAT_RGBA8)
			look.blend_rect(piece, cell, Vector2i.ZERO)
		look.rotate_90(COUNTERCLOCKWISE)
		look.save_png("%s/lie_%s.png" % [to, career])
	get_tree().quit()
