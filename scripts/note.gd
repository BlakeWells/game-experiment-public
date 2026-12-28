class_name Note
extends Interactable
## A piece of paper to read. The survivor takes a photo of it, so it stays in the phone.

enum Kind { STICKY, LETTER, RECEIPT }

const PAPER := {Kind.STICKY: Color("c2ab5f"), Kind.LETTER: Color("bdb7a6"), Kind.RECEIPT: Color("c4c3bd")}

@export var kind := Kind.STICKY
@export var title := "Note"
@export_multiline var text := ""
## On a wall or a table. Otherwise it lies flat on the floor.
@export var pinned := true
## What somebody knows once they have read it, see Escape.FACTS: "police", "evacuation", "flare", "flares_on_roof", "flare_left", or "learned:" and one of
## Mind.LESSONS. Residents
## who stand near it read it too.
@export var tells := PackedStringArray()
## Short name of the room it sends people to, or "".
@export var leads_to := ""
## Since the game was opened.
var _was_read := false


func _init() -> void:
	grab = Vector2(12, 12)
	visibility_layer = PixelRenderer.ART
	add_to_group("notes")


func prompt() -> String:
	return "Read"


func seen_as() -> String:
	return title


func is_done() -> bool:
	return _was_read


func use(game: Game) -> void:
	if CloseUp.can_open(game):
		read(game)


func read(game: Game) -> void:
	var phone := game.inventory.find("phone")
	if phone:
		var kept := [title, text, game.level.place_name, game.clock.day]
		phone.notes = phone.notes.filter(func(note: Array) -> bool: return note[0] != title or note[1] != text)
		phone.notes.push_front(kept)
	_was_read = true
	game.findings.reads(Array(tells), get_meta("left").text.get_slice("\n\n", 2) if has_meta("left") else "Somebody")
	game.sounds.play("paper", game, global_position.x)
	_open(game)


func _open(game: Game) -> void:
	NotePaper.new(self).show_for(game, global_position)


func _draw() -> void:
	var color: Color = PAPER[kind]
	if not pinned:
		draw_rect(Rect2(-6, -1, 11, 1), color)
		draw_rect(Rect2(-7, 0, 13, 2), color)
		draw_rect(Rect2(-3, 0, 7, 1), color.darkened(0.4))
		return
	var paper: Vector2 = {Kind.STICKY: Vector2(8, 8), Kind.LETTER: Vector2(10, 13), Kind.RECEIPT: Vector2(6, 15)}[kind]
	var corner := -(paper / 2.0).floor()
	draw_rect(Rect2(corner + Vector2(1, 1), paper), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(corner, paper), color)
	for y in range(3, int(paper.y) - 1, 2):
		draw_rect(Rect2(corner + Vector2(1, y), Vector2(paper.x - 2.0 - (y * 3) % 4, 1)), color.darkened(0.45))
	draw_rect(Rect2(corner + Vector2(floorf(paper.x / 2.0), 0), Vector2(2, 2)), Color("8c3f36") if kind != Kind.STICKY else color.lightened(0.15))


## The paper up close.
class NotePaper extends CloseUp:
	const WIDE := {Kind.STICKY: 104.0, Kind.LETTER: 156.0, Kind.RECEIPT: 92.0}
	const INK := {Kind.STICKY: Color("2b3a5a"), Kind.LETTER: Color("2a2723"), Kind.RECEIPT: Color("45434a")}
	const MOST := 21

	var _note: Note
	var _lines: PackedStringArray
	var _part := 0

	func _init(note: Note) -> void:
		_note = note
		_lines = Words.wrap(note.text, WIDE[note.kind] - 20.0)
		extent = Vector2(WIDE[note.kind], maxf(mini(_lines.size(), MOST) * 10.0 + 28.0, 60.0 if note.kind != Kind.STICKY else 96.0))

	func _parts() -> int:
		return ceili(float(_lines.size()) / MOST)

	func clicked(_at: Vector2) -> void:
		if _parts() > 1:
			_part = (_part + 1) % _parts()
		else:
			close()

	func _draw() -> void:
		var paper: Color = PAPER[_note.kind]
		draw_rect(Rect2(Vector2(2, 2), extent), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(Vector2.ZERO, extent), paper)
		match _note.kind:
			Kind.STICKY:
				draw_rect(Rect2(0, 0, extent.x, 9), paper.darkened(0.1))
				draw_rect(Rect2(extent.x - 9.0, extent.y - 2.0, 9, 2), paper.darkened(0.35))
				draw_rect(Rect2(extent.x - 4.0, extent.y - 6.0, 4, 4), paper.darkened(0.2))
			Kind.LETTER:
				for y: float in [floorf(extent.y / 3.0), floorf(extent.y * 2.0 / 3.0)]: # it was folded
					draw_rect(Rect2(0, y, extent.x, 1), paper.darkened(0.14))
					draw_rect(Rect2(0, y + 1.0, extent.x, 1), paper.lightened(0.12))
			Kind.RECEIPT:
				for x in range(0, int(extent.x), 4): # torn off
					draw_rect(Rect2(x, extent.y, 2, 2), paper)
					draw_rect(Rect2(x, -1, 2, 1), paper)
				draw_rect(Rect2(8, 14, extent.x - 16.0, 1), paper.darkened(0.4))
		for i in mini(MOST, _lines.size() - _part * MOST):
			_write(Vector2(10, 24 + i * 10), _lines[_part * MOST + i], INK[_note.kind])
		if _parts() > 1:
			_write(Vector2(extent.x - 26.0, extent.y - 3.0), "%d/%d" % [_part + 1, _parts()], INK[_note.kind].lightened(0.25))
