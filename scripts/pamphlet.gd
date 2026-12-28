class_name Pamphlet
extends Note
## One of the leaflets that a Navy helicopter drops over the city, see Pamphlets. It says how people are taken out and that
## it takes a signal flare on the roof. It says the same as the Navy's article in texts/news.txt.

const TITLE := "Leaflet from the Navy"
const TEXT := """EVACUATION IS BY HELICOPTER ONLY.

1. Get to your roof. Buildings over twenty floors keep signal flares there, in a red locker.
2. Light one on the roof. A team lands one day later. Do not wait on the roof.
3. Have a photo ID in your hand.
4. Stand still. Hands where we can see them. Everyone is tested for infection.

Until then stay inside. Lock your door. Keep quiet.

At your door our team gives name, branch and hour. If one is wrong, do not open.

USS Bataan, New York Harbor"""
## What whoever reads it knows from then on, see Note.tells.
const TELLS := ["evacuation", "flare", "flares_on_roof"]
const PAPER_COLOR := Color("cfcabb")
const NAVY := Color("26364f")


func _init() -> void:
	super()
	kind = Note.Kind.LETTER
	title = TITLE
	text = TEXT
	tells = PackedStringArray(TELLS)
	pinned = false
	reach = 26.0
	label_at = Vector2(0, -26)


func _open(game: Game) -> void:
	var paper := PamphletPaper.new(self)
	paper.is_outside = game.is_looking_out()
	paper.show_for(game, global_position)


## Flat on the floor, or on a wall, with the blue head up.
func _draw() -> void:
	if pinned:
		draw_rect(Rect2(-5, -6, 11, 14), Color(0, 0, 0, 0.35))
		draw_rect(Rect2(-6, -7, 11, 14), PAPER_COLOR)
		draw_rect(Rect2(-6, -7, 11, 4), NAVY.lightened(0.12))
		for y in range(-1, 6, 2):
			draw_rect(Rect2(-4, y, 7 - (y * 3 + 9) % 4, 1), PAPER_COLOR.darkened(0.4))
		return
	draw_rect(Rect2(-8, 1, 17, 1), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(-7, -2, 14, 1), PAPER_COLOR.lightened(0.12))
	draw_rect(Rect2(-8, -1, 16, 2), PAPER_COLOR)
	draw_rect(Rect2(-8, -1, 5, 2), NAVY.lightened(0.12))
	draw_rect(Rect2(-7, -2, 4, 1), NAVY.lightened(0.25))
	draw_rect(Rect2(0, 0, 6, 1), PAPER_COLOR.darkened(0.3))


## Up close: the same paper with a printed head.
class PamphletPaper extends Note.NotePaper:
	const HEAD := 38.0
	const BROAD := 176.0

	func _init(note: Note) -> void:
		super(note)
		_lines = Words.wrap(note.text, BROAD - 20.0)
		extent = Vector2(BROAD, _lines.size() * 10.0 + HEAD + 14.0)

	func _parts() -> int:
		return 1

	func _draw() -> void:
		draw_rect(Rect2(Vector2(2, 2), extent), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(Vector2.ZERO, extent), PAPER_COLOR)
		draw_rect(Rect2(0, 0, extent.x, HEAD - 6.0), NAVY)
		draw_rect(Rect2(0, HEAD - 5.0, extent.x, 1), NAVY)
		_write(Vector2(10, 14), "U.S. NAVY", PAPER_COLOR)
		_write(Vector2(10, 26), "TASK FORCE BATAAN", PAPER_COLOR)
		_draw_craft(Vector2(extent.x - 40.0, 9))
		var fold := floorf(extent.y / 2.0) + 4.0
		draw_rect(Rect2(0, fold, extent.x, 1), PAPER_COLOR.darkened(0.12))
		draw_rect(Rect2(0, fold + 1.0, extent.x, 1), PAPER_COLOR.lightened(0.1))
		for i in _lines.size():
			_write(Vector2(10, HEAD + 10.0 + i * 10.0), _lines[i], INK[_note.kind])

	## A helicopter from the side, as on a sign.
	func _draw_craft(at: Vector2) -> void:
		for part: Rect2 in [Rect2(0, 0, 27, 1), Rect2(13, 1, 2, 3), Rect2(7, 4, 14, 2), Rect2(5, 6, 17, 5), Rect2(8, 11, 12, 1), Rect2(20, 6, 11, 2), Rect2(29, 2, 2, 6), Rect2(9, 12, 1, 2), Rect2(17, 12, 1, 2), Rect2(7, 14, 13, 1)]:
			draw_rect(Rect2(at + part.position, part.size), PAPER_COLOR)
		draw_rect(Rect2(at + Vector2(6, 7), Vector2(4, 2)), NAVY)
