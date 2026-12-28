extends Node
## Development only: every step of a fight with a knife (KnifeArms.MOTIONS), one motion per row, to be looked at by eye.
## Needs a screen (xvfb-run). After `--`: a folder. One picture for each body in PEOPLE.

const PEOPLE := {
	"man": {career = "unemployed", woman = false, wears = {trousers = "jeans", shoes = "sneakers", top = "old_hoodie"}},
	"woman": {career = "unemployed", woman = true, wears = {trousers = "scrub_trousers", shoes = "sneakers", top = "scrubs", bag = "bag"}},
	"old": {career = "unemployed", woman = false, body = "old", wears = {trousers = "slacks", shoes = "felt_shoes", top = "shirt_plain", jacket = "cardigan"}},
	"heavy": {career = "unemployed", woman = false, wears = {trousers = "jeans", shoes = "boots", top = "work_shirt"}},
	"detective": {career = "police", woman = false, wears = {top = "detective_shirt", jacket = "police_vest", trousers = "police_trousers", shoes = "police_boots", belt = "tool_belt", bag = "police_pack", looks = "inspector"}},
	"lieutenant": {career = "", woman = true, wears = {top = "police_shirt", jacket = "police_vest", trousers = "police_trousers", shoes = "police_boots", hands = "police_gloves", looks = "lieutenant"}},
	"swat": {career = "", woman = false, wears = {top = "swat"}},
}
const WIDE := 128
const TALL := 134


func _ready() -> void:
	for who: String in PEOPLE:
		var began := Time.get_ticks_msec()
		var look := KnifeLook.of(PEOPLE[who], who)
		print("%s: %d ms" % [who, Time.get_ticks_msec() - began])
		var view := SubViewport.new()
		view.size = Vector2i(WIDE * 10, TALL * KnifeArms.MOTIONS.size())
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		add_child(view)
		var ground := ColorRect.new()
		ground.color = Color("7f8a94")
		ground.size = view.size
		view.add_child(ground)
		var row := 0
		for motion: String in KnifeArms.MOTIONS:
			var steps: Array = KnifeArms.MOTIONS[motion]
			for i in steps.size():
				var folk := Node2D.new()
				folk.position = Vector2(WIDE * i + WIDE * 0.55, TALL * row + 128)
				var body := Sprite2D.new()
				folk.add_child(body)
				var arms := KnifeArms.new(body)
				folk.add_child(arms)
				view.add_child(folk)
				arms.play(body, look, 1.0, motion, steps[i][0], "kitchen_knife" if motion in ["draws", "guards", "stabs", "is_shoved"] else "", false, 0.0)
			row += 1
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var picture := view.get_texture().get_image()
		picture.resize(picture.get_width() * 2, picture.get_height() * 2, Image.INTERPOLATE_NEAREST)
		picture.save_png("%s/knife_%s.png" % [OS.get_cmdline_user_args()[0], who])
		view.queue_free()
	get_tree().quit()
