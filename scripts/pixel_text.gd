@tool
class_name PixelText
extends Node2D
## Draws signs and screens pixel by pixel, so any room or floor number can be typed in.

const GLYPHS := {
	"0": "111101101101111", "1": "010110010010111", "2": "111001111100111",
	"3": "111001111001111", "4": "101101111001001", "5": "111100111001111",
	"6": "111100111101111", "7": "111001010010010", "8": "111101111101111",
	"9": "111101111001111", "B": "110101110101110", "G": "111100101101111",
	"P": "111101111100100", "-": "000000111000000", " ": "000000000000000",
	"A": "010101111101101", "C": "111100100100111", "E": "111100110100111", "H": "101101111101101",
	"I": "111010010010111", "M": "101111111101101", "N": "110101101101101", "S": "111100111001111", "T": "111010010010010", "W": "101101111111101",
	"D": "110101101101110", "L": "100100100100111", "O": "111101101101111", "R": "110101110101101", "U": "101101101101111", "Y": "101101010010010",
	"v": "000111111010000", "^": "000010111111000",
}

@export var text := "25":
	set(value):
		text = value
		queue_redraw()
@export var color := Color.BLACK:
	set(value):
		color = value
		queue_redraw()
@export_range(1, 12) var pixel_size := 1:
	set(value):
		pixel_size = value
		queue_redraw()


func _draw() -> void:
	for i in text.length():
		var glyph: String = GLYPHS.get(text[i], GLYPHS[" "])
		for bit in glyph.length():
			if glyph[bit] == "1":
				var cell := Vector2(i * 4 + bit % 3, bit / 3) * pixel_size
				draw_rect(Rect2(cell, Vector2.ONE * pixel_size), color)
