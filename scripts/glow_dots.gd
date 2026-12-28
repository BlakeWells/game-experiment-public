class_name GlowDots
extends Node2D
## Single small spots that shine by themselves, such as sparks or a control lamp. Each is [Rect2, Color].

var dots: Array = []


func _init() -> void:
	visibility_layer = PixelRenderer.ART | PixelRenderer.SCREEN


func put(all: Array) -> void:
	dots = all
	queue_redraw()


func _draw() -> void:
	for dot: Array in dots:
		draw_rect(dot[0], dot[1])
