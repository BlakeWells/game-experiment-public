class_name SoldierView
extends Control
## For testing: what each soldier sees and hears. The strip on the floor is how far he makes out somebody in front of him,
## brighter where there is light for him. The thin line is how far he hears somebody walk. The bars over his head fill while
## he makes something out: orange is the mimic, blue the survivor. And what they follow, with every trace they don't know yet.

const FONT := preload("res://art/pixel_font.fnt")
const COLOR := Color("8fc7e8")
const ITS := Color("d9925f")
const FLOOR := 330.0
const HEAD := 236.0
const WALKING := 0.3
const EVERY := 20.0

var _game: Game


func show_view(game: Game) -> void:
	_game = game
	scale = Vector2.ONE * BagScreen.zoom_for(get_viewport_rect().size)
	queue_redraw()


func _at(spot: Vector2) -> Vector2:
	return (_game.screen.to_screen(spot) / scale).floor()


func _write(at: Vector2, words: String, color := COLOR) -> void:
	draw_string(FONT, at + Vector2.ONE, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.BLACK)
	draw_string(FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)


func _draw() -> void:
	if _game == null:
		return
	var squad := _game.squad
	var here := _game.shown_place()
	for man in squad.everybody():
		if man.is_out() and man.place == here:
			_draw_man(man, squad.senses)
	for clue: Dictionary in squad.leads.signs_in(here):
		draw_rect(Rect2(_at(Vector2(clue.x, FLOOR - 6.0)), Vector2(3, 3)), ITS if clue.who == "it" else COLOR)
	var now := squad.leads.now
	if now and now.place == here:
		var at := _at(Vector2(now.x, FLOOR - 10.0))
		draw_line(at, at - Vector2(0, 60), COLOR)
		_write(at - Vector2(14, 64), "goes to: " + now.kind)


func _draw_man(man: Soldier, senses: SoldierSenses) -> void:
	var eyes := senses.of(man)
	if man.is_awake():
		var x := EVERY
		while x < eyes.far:
			var clear := eyes.sees_at(man.x + man.facing * x, senses.light_at(man.place, man.x + man.facing * x), eyes.far, 0.0, man.sees == Soldier.Sees.NIGHT_VISION)
			if clear > 0.0 and eyes.is_open(man.x + man.facing * x):
				var from := _at(Vector2(man.x + man.facing * x, FLOOR))
				var to := _at(Vector2(man.x + man.facing * (x + EVERY - 4.0), FLOOR))
				draw_line(from, to, Color(COLOR, clear), 3.0)
			x += EVERY
	var ears := eyes.hears_from(WALKING)
	draw_line(_at(Vector2(man.x - ears, FLOOR + 7.0)), _at(Vector2(man.x + ears, FLOOR + 7.0)), Color(COLOR, 0.5))
	var top := _at(Vector2(man.x, HEAD - 60.0))
	for i in 2:
		var sure := eyes.sure(SoldierSenses.IT) if i == 0 else eyes.sure(SoldierSenses.PERSON)
		if sure > 0.0:
			var bar := Rect2(top + Vector2(-16, i * 5), Vector2(32, 3))
			draw_rect(bar, Color(0, 0, 0, 0.7))
			draw_rect(Rect2(bar.position, Vector2(32.0 * sure, 3)), ITS if i == 0 else COLOR)
