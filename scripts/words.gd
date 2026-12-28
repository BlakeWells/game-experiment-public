class_name Words
extends RefCounted
## Breaks text into lines of the pixel font, so that it can be shown page by page.


static func width(words: String) -> float:
	return ceilf(BagScreen.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x)


static func wrap(text: String, wide: float) -> PackedStringArray:
	var lines := PackedStringArray()
	for paragraph in text.split("\n"):
		var line := ""
		for word in paragraph.split(" ", false):
			var longer := word if line == "" else line + " " + word
			if line != "" and width(longer) > wide:
				lines.append(line)
				longer = word
			line = longer
		lines.append(line)
	return lines
