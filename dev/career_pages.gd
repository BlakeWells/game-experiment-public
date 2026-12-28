extends Node
## Development only: every page of the career menu as a picture, one of them a woman, the next a man. After `--`: the folder.


func _ready() -> void:
	var page := CareerPage.new()
	add_child(page)
	page.open("")
	for i in Careers.PLAYED.size():
		page.is_woman = i % 2 == 1
		page.pick(Careers.PLAYED[i])
		page.chosen = i
		for f in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/page_%02d.png" % [OS.get_cmdline_user_args()[0], i])
	get_tree().quit()
