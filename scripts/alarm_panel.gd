class_name AlarmPanel
extends Interactable
## The panel of an alarm, beside the front door inside. It stops the siren, or starts it on purpose.

const PICTURE := "res://art/alarm_panel.png"

@export var room := ""
var _picture: Texture2D
## Swells red over the room for as long as it rings.
var _light: PixelLight


func _init() -> void:
	grab = Vector2(12, 14)
	visibility_layer = PixelRenderer.ART


func _ready() -> void:
	if ResourceLoader.exists(PICTURE):
		_picture = load(PICTURE)
	_light = PixelLight.new()
	_light.kind = PixelLight.Kind.GLOW
	_light.color = Color(1.0, 0.2, 0.14)
	_light.energy = 0.6
	_light.reach = 80.0
	_light.pulse = 1.6
	_light.needs_power = false
	_light.switched_on = false
	_light.position = Vector2(0, -20)
	_light.visibility_layer = PixelRenderer.ART
	add_child(_light)


func _played() -> Game:
	return get_tree().get_first_node_in_group("game") as Game


func prompt() -> String:
	return "Stop the alarm" if _played().alarms.ringing.has(room) else "Set off the alarm"


func seen_as() -> String:
	return "An alarm. It would call everything on this floor."


func use(game: Game) -> void:
	game.sounds.play("switch", game, global_position.x, 0.5)
	if game.alarms.ringing.has(room):
		game.alarms.silence(room)
	elif game.alarms.can_ring(room):
		game.alarms.set_off(room)
		game.say("Now everything knows. I should not be here.")
	else:
		game.say("The battery is still empty.")


func _process(_delta: float) -> void:
	var rings: bool = _played().alarms.ringing.has(room)
	if _light.switched_on != rings:
		_light.switched_on = rings
	queue_redraw()


## A small lamp: green while it waits, slowly red while it rings.
func _draw() -> void:
	if _picture:
		draw_texture(_picture, -(_picture.get_size() / 2.0).floor())
	else:
		draw_rect(Rect2(-8, -11, 16, 22), Color("8d949b"))
		draw_rect(Rect2(-8, -11, 16, 1), Color("b1b6b8"))
		draw_rect(Rect2(-6, -8, 12, 6), Color("23272e"))
		for i in 6:
			draw_rect(Rect2(-5 + i % 3 * 4, 1 + i / 3 * 4, 2, 2), Color("4e555f"))
	var alarms := _played().alarms
	var color := Color("5d8a68") if alarms.can_ring(room) else Color("4e555f")
	if alarms.ringing.has(room):
		color = Color("b0463a").lerp(Color("5a2622"), 0.5 + 0.5 * sin(alarms.ringing[room] * PI))
	draw_rect(Rect2(3, -6, 2, 2), color)
