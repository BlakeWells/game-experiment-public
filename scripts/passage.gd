class_name Passage
extends TextureRect
## Lets one place dissolve into the next: keeps a picture of the screen, then fades it away.

const SECONDS := 0.35


## Takes the picture of the screen as it is now and covers the screen with it.
func keep() -> void:
	await RenderingServer.frame_post_draw
	texture = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	size = get_viewport_rect().size
	modulate.a = 1.0
	visible = true


func fade_away() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, SECONDS)
	await tween.finished
	visible = false
