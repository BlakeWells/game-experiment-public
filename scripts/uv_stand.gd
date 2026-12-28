class_name UvStand
extends Interactable
## One of the violet lights of the police where it stands or lies, see UvLamps. Who may touch it: UvLamps.may_touch.

const FOLDED := preload("res://art/clothes/floor_uv_stand.png")
const STANDS := preload("res://art/gadgets/uv_stand.png")
## Where the tubes are in the picture of it on its legs.
const TUBES_AT := Vector2(26, 11)
## So much of the work, and it stands. The rest is the cable.
const STANDS_FROM := 0.35

var one: UvLamps.Light
var lamp := UvLamp.new()
var _sprite := Sprite2D.new()
var _looks := -1


func _init() -> void:
	reach = 34.0
	_sprite.centered = false
	_sprite.visibility_layer = PixelRenderer.ART
	add_child(_sprite)


## In a place that is there, on the screen or not.
func stand(light: UvLamps.Light, level: Level) -> void:
	one = light
	position = Vector2(light.x, Gadgets.FOOT - level.height_at(light.x))
	level.add_child(self, true)
	level.add_child(lamp, true)
	show_state()


func show_state() -> void:
	lamp.is_up = one.is_up()
	var looks := int(one.done >= STANDS_FROM)
	if looks == _looks:
		return
	_looks = looks
	_sprite.texture = STANDS if looks else FOLDED
	var wide := _sprite.texture.get_size()
	_sprite.position = Vector2(-floorf(wide.x / 2.0), -wide.y)
	lamp.position = position + _sprite.position + TUBES_AT
	mark_at = Vector2(0, -wide.y * 0.6)
	label_at = Vector2(0, -wide.y - 14.0)
	grab = wide / 2.0


func be_gone() -> void:
	remove_from_group("interactables")
	lamp.queue_free()
	queue_free()


func _uv() -> UvLamps:
	return one.of


func prompt() -> String:
	if not _uv().may_touch(one):
		return "Look at the light"
	if one.is_up():
		return "Fold it up"
	return "Set it up (1 hour)" if one.done <= 0.0 else "Go on with it (%d min)" % ceili((1.0 - one.done) * UvLamps.TAKES * 60.0)


func second_prompt() -> String:
	return "Pick it up" if _uv().may_touch(one) and not one.is_up() else ""


func seen_as() -> String:
	return "UV light" + ("" if one.is_up() else ", half set up" if one.done > 0.0 else ", folded up")


## Doors and drawers come first.
func distance_from(x: float) -> float:
	return super(x) + 7.0


func use(game: Game) -> void:
	if not _uv().may_touch(one):
		game.say("Violet tubes on a stand. EVIDENCE LAB is stencilled on the tin. The officers won't let me touch it.")
	elif one.is_up():
		_uv().take(one)
	else:
		_uv().work_on(one)


func second_use(_game: Game) -> void:
	_uv().take(one)
