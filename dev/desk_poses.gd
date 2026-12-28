extends Node2D
## Development only: every step of the work at a desk (DeskWork), for a few outfits and bodies. Give the folder, then a motion or
## none, then names of WHO. Needs a window (xvfb-run).

const WHO := {
	"cop": {},
	"lieutenant": {},
	"nurse": {career = "nurse", woman = true},
	"old": {career = "office", body = "old"},
	"beard": {wears = {top = "work_shirt", trousers = "overalls", shoes = "boots", looks = "redbeard"}},
	"suit": {wears = {top = "shirt", jacket = "suit", trousers = "slacks", shoes = "felt_shoes", bag = "bag"}},
	"swat": {wears = {top = "swat"}},
}
const WIDE := 150
const HIGH := 150
const ACROSS := 8


func _ready() -> void:
	var to: String = OS.get_cmdline_user_args()[0]
	var motion: String = (OS.get_cmdline_user_args() + PackedStringArray(["solders"]))[1]
	var only := OS.get_cmdline_user_args().slice(2)
	var steps: Array = DeskWork.MOTIONS[motion]
	var shown := [0.2, 0.4, 0.7]
	var view := SubViewport.new()
	view.size = Vector2i(WIDE * ACROSS, HIGH * ceili((steps.size() + shown.size()) / float(ACROSS)))
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(view)
	for who: String in WHO:
		if only and not who in only:
			continue
		for old in view.get_children():
			old.free()
		var back := ColorRect.new()
		back.color = Color("5a646e")
		back.size = view.size
		view.add_child(back)
		var about: Dictionary = Folk.DATA.merged(WHO[who], true)
		if who == "cop":
			about = Folk.DATA.merged(Police.roster()[0], true)
		elif who == "lieutenant":
			about = Folk.DATA.merged(Police.roster().filter(func(one: Dictionary) -> bool: return "Kowalski" in str(one.name))[0], true)
		var key := Folk.key_of(about)
		var look := FolkArms.look_of(about, key)
		for i in steps.size() + shown.size():
			var at := Vector2(i % ACROSS * WIDE + 60, (i / ACROSS + 1) * HIGH - 8)
			for thing: Array in [["radio_desk", Vector2(-8, -77)], ["office_chair", Vector2(-20 - DeskWork.BACK, -83)]]:
				var sprite := Sprite2D.new()
				sprite.texture = load("res://art/%s.png" % thing[0])
				sprite.centered = false
				sprite.position = at + thing[1]
				view.add_child(sprite)
			var body := Sprite2D.new()
			body.texture = look.ahead
			body.hframes = Wardrobe.COLUMNS
			body.vframes = Wardrobe.ROWS
			body.position = at - Vector2(0, Folk.FEET)
			view.add_child(body)
			var works := DeskWork.new(body)
			body.add_child(works)
			works.go(motion)
			works._seated = shown[i] if i < shown.size() else 1.0
			works._time = steps[i - shown.size()][0] + 0.01 if i >= shown.size() else 0.0
			works.show_on(look, about, key, 1.0, Folk.FEET, [] as Array[Vector3])
			body.frame = DollArms.NOTHING
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s_%s.png" % [to, motion, who])
	get_tree().quit()
