extends Node2D
## Development only: every step of WaitLook with the things that people wait on, for a few outfits and bodies. Give the folder, then
## names of WHO or none. Needs a window (xvfb-run).

const WHO := {
	"office": {career = "office"},
	"nurse": {career = "nurse", woman = true},
	"old": {career = "office", body = "old"},
	"beard": {wears = {top = "work_shirt", trousers = "overalls", shoes = "boots", looks = "redbeard"}},
	"suit": {wears = {top = "shirt", jacket = "suit", trousers = "slacks", shoes = "felt_shoes", bag = "bag"}},
}
const WIDE := 130
const HIGH := 150
const ACROSS := 9


func _ready() -> void:
	var to: String = OS.get_cmdline_user_args()[0]
	var only := OS.get_cmdline_user_args().slice(1)
	var shown := [] # [kind, which, second, how far down]
	for kind: String in WaitLook.MOTIONS:
		for which in WaitLook.MOTIONS[kind].size():
			var steps: Array = WaitLook.MOTIONS[kind][which]
			var last := []
			for step: Array in steps.slice(0, -1):
				if last.is_empty() or step.slice(1, 5) != last.slice(1, 5) and absf(step[3] - last[3]) + (step[4] as Vector2).distance_to(last[4]) > 4.0:
					shown.append([kind, which, step[0] + 0.001, 1.0])
				last = step
			if which == 0:
				shown.append([kind, which, 0.0, 0.35])
				shown.append([kind, which, 0.0, 0.65])
	var view := SubViewport.new()
	view.size = Vector2i(WIDE * ACROSS, HIGH * ceili(shown.size() / float(ACROSS)))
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
		var look := FolkArms.look_of(about, key)
		for i in shown.size():
			var at := Vector2(i % ACROSS * WIDE + 50, (i / ACROSS + 1) * HIGH - 8)
			var kind: String = shown[i][0]
			for thing: Array in WaitingThings.UNDER.get(kind.trim_prefix("dozes_"), []):
				var picture: Texture2D = thing[0]
				var sprite := Sprite2D.new()
				sprite.texture = picture
				sprite.centered = false
				sprite.position = at + Vector2(thing[1], WaitingThings.HIGHER - picture.get_height())
				view.add_child(sprite)
			var body := Sprite2D.new()
			body.texture = look.ahead
			body.hframes = Wardrobe.COLUMNS
			body.vframes = Wardrobe.ROWS
			body.position = at - Vector2(0, Folk.FEET)
			view.add_child(body)
			var waits := WaitLook.new(body, 0)
			body.add_child(waits)
			waits.go(kind)
			waits._which = shown[i][1]
			waits._there = shown[i][3]
			waits._time = shown[i][2]
			waits.show_on(look, about, key, 1.0, Folk.FEET, [] as Array[Vector3])
			body.frame = DollArms.NOTHING
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/waits_%s.png" % [to, who])
	get_tree().quit()
