class_name Vanishing
extends Node2D
## All that anybody sees when the Mimic or one of its own gets one of the daughters of Garret Vance, see VanceFamily: her picture breaks up
## in static, like a bad signal, and is gone. A small dark puddle dries up where she stood. One of them that is shot goes in the same way.

const TAKES := 1.5
const DRIES := 14.0
const SHAKES := 5.0

var _picture := Sprite2D.new()
var _puddle := Sprite2D.new()
var _at := 0.0


## In the place where the survivor is. `one` is a person with a `_body`.
static func show_at(game: Game, one: Person) -> Vanishing:
	return of_picture(game, one._body, one)


static func of_picture(game: Game, body: Sprite2D, one: Person) -> Vanishing:
	var show := Vanishing.new()
	show.position = one.position
	show.z_index = one.z_index
	show._picture.texture = body.texture
	show._picture.hframes = body.hframes
	show._picture.vframes = body.vframes
	show._picture.frame = body.frame
	show._picture.flip_h = body.flip_h
	show._picture.position = body.position
	show._puddle.texture = Melting.puddle()
	show._puddle.position = Vector2(0.0, -4.0)
	show._puddle.scale = Vector2(0.45, 0.6)
	for sprite: Sprite2D in [show._puddle, show._picture]:
		sprite.visibility_layer = PixelRenderer.ART
		sprite.add_to_group("alive")
		show.add_child(sprite)
	show.visibility_layer = PixelRenderer.ART
	game.level.add_child(show)
	show._process(0.0)
	return show


func _process(delta: float) -> void:
	_at += delta
	var gone := clampf(_at / TAKES, 0.0, 1.0)
	_picture.visible = gone < 1.0
	if _picture.visible:
		Guise.disturb([_picture], 0.7 + 0.9 * sin(gone * PI), 1.0 - smoothstep(0.15, 1.0, gone))
		_picture.position.x = roundf(sin(_at * 41.0) * SHAKES * gone)
	_puddle.modulate.a = smoothstep(0.3, 1.0, gone) * (1.0 - clampf((_at - TAKES) / DRIES, 0.0, 1.0))
	if _at > TAKES + DRIES:
		queue_free()
