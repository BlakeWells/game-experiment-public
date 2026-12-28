extends Node
## Development only: every picture of being shot, for a few outfits and bodies, and how each of them lies there.
## Give the folder.

const WHO := {
	"silver": [{career = "unemployed", woman = false, wears = {top = "charcoal_suit", trousers = "charcoal_trousers", shoes = "dress", looks = "silver"}}, false],
	"second": [{career = "unemployed", woman = false, wears = {top = "black_suit", trousers = "slacks", shoes = "dress", looks = "fade dark"}}, false],
	"man": [{career = "unemployed", woman = false, wears = {top = "hoodie", trousers = "jeans", shoes = "sneakers"}}, false],
	"woman": [{career = "unemployed", woman = true, wears = {top = "shirt", trousers = "slacks", shoes = "boots"}}, false],
	"detective": [{career = "police", woman = false, wears = {top = "detective_shirt", jacket = "police_vest", trousers = "police_trousers", shoes = "police_boots", belt = "tool_belt", bag = "police_pack", looks = "inspector"}}, false],
	"lieutenant": [{career = "", woman = true, wears = {top = "police_shirt", jacket = "police_vest", trousers = "police_trousers", shoes = "police_boots", hands = "police_gloves", looks = "lieutenant"}}, false],
	"old": [{career = "office", woman = false, body = "old"}, false],
	"heavy": [{career = "maintenance", woman = false}, false],
	"convert_man": [{career = "office", woman = false}, true],
	"convert_woman": [{career = "nurse", woman = true}, true],
}


func _ready() -> void:
	var to: String = OS.get_cmdline_user_args()[0]
	for who: String in WHO:
		var about: Dictionary = {wears = {}, beard = 0, body = ""}.merged(WHO[who][0], true)
		var from := Time.get_ticks_usec()
		var look := ShotLook.of(about, WHO[who][1])
		var cut := Time.get_ticks_usec()
		look.finish()
		print("%s: %d ms to cut, %d ms for %d pictures" % [who, (cut - from) / 1000, (Time.get_ticks_usec() - cut) / 1000, look.poses.size()])
		var wide := ShotLook.FRAME.x * ShotLook.COLUMNS
		var sheet := look.sheet.get_image()
		var all := Image.create_empty(wide, sheet.get_height() + 100, false, Image.FORMAT_RGBA8)
		all.fill(Color("5a646e"))
		all.blend_rect(sheet, Rect2i(Vector2i.ZERO, sheet.get_size()), Vector2i.ZERO)
		var x := 10
		for pose: String in ShotLook.LIES:
			if look.poses.has(pose):
				var lies := ShotLook.lying(about, pose, WHO[who][1]).get_image()
				all.blend_rect(lies, Rect2i(Vector2i.ZERO, lies.get_size()), Vector2i(x, all.get_height() - 5 - lies.get_height()))
				x += lies.get_width() + 20
		all.save_png("%s/%s.png" % [to, who])
	get_tree().quit()
