extends Node2D
## Development only: every step of giving up, for a few outfits and bodies. Give the folder. Needs a window (xvfb-run).

const WHO := {
	"silver": {wears = {top = "charcoal_suit", trousers = "charcoal_trousers", shoes = "dress", looks = "silver"}},
	"second": {wears = {top = "black_suit", trousers = "slacks", shoes = "dress", looks = "fade dark"}},
	"man": {wears = {top = "hoodie", trousers = "jeans", shoes = "sneakers"}},
	"woman": {woman = true, wears = {top = "shirt", trousers = "slacks", shoes = "boots"}},
	"old": {career = "office", body = "old"},
	"beard": {wears = {top = "work_shirt", trousers = "overalls", shoes = "boots", looks = "redbeard"}},
	"nurse": {career = "nurse", woman = true},
	"detective": {wears = {top = "detective_shirt", jacket = "police_vest", trousers = "police_trousers", shoes = "police_boots", belt = "tool_belt", bag = "police_pack", looks = "inspector"}},
	"lieutenant": {woman = true, wears = {top = "police_shirt", jacket = "police_vest", trousers = "police_trousers", shoes = "police_boots", hands = "police_gloves", looks = "lieutenant"}},
	"swat": {wears = {top = "swat"}},
	"navy": {wears = {top = "navy_olive"}},
	"suit": {wears = {top = "shirt", jacket = "suit", trousers = "slacks", shoes = "felt_shoes", bag = "bag"}},
}
const STEPS := [[Surrender.Pose.HANDS_UP, 0.0, false], [Surrender.Pose.LIES, 0.32, false], [Surrender.Pose.LIES, 0.62, false], [Surrender.Pose.KNEELS, 1.1, false], [Surrender.Pose.LIES, 1.45, false],
	[Surrender.Pose.LIES, 1.75, false], [Surrender.Pose.LIES, 2.05, false], [Surrender.Pose.LIES, 2.3, false], [Surrender.Pose.LIES, 2.3, true], [Surrender.Pose.KNEELS, 1.1, true], [Surrender.Pose.STANDS, 0.0, true], [Surrender.Pose.HANDLES, 0.7, false]]
const WIDE := 165
const HIGH := 160


func _ready() -> void:
	var to: String = OS.get_cmdline_user_args()[0]
	var only := OS.get_cmdline_user_args().slice(1)
	var view := SubViewport.new()
	view.size = Vector2i(WIDE * 6, HIGH * 2)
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
		var key := Folk.key_of(about)
		var from := Time.get_ticks_usec()
		Doll.cut_of(about, key)
		print("%s: %d ms to cut" % [who, (Time.get_ticks_usec() - from) / 1000])
		var look := FolkArms.look_of(about, key)
		for i in STEPS.size():
			var floor_line := ColorRect.new()
			floor_line.position = Vector2(i % 6 * WIDE, (i / 6 + 1) * HIGH - 8)
			floor_line.size = Vector2(WIDE, 1)
			floor_line.color = Color("3a444e")
			view.add_child(floor_line)
			var body := Sprite2D.new()
			body.texture = look.ahead
			body.hframes = Wardrobe.COLUMNS
			body.vframes = Wardrobe.ROWS
			body.position = floor_line.position + Vector2(WIDE / 2, -Folk.FEET)
			view.add_child(body)
			var yields := Surrender.new(body)
			body.add_child(yields)
			yields.cuffed = STEPS[i][2]
			yields.set_at_once(STEPS[i][0])
			yields._at = STEPS[i][1]
			yields.show_on(look, about, key, 1.0, Folk.FEET, 0.0, true, [] as Array[Vector3])
			if yields.is_drawn_down():
				body.frame = Surrender.NOTHING
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s.png" % [to, who])
	get_tree().quit()
