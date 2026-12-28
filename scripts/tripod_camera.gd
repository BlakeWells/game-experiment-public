class_name TripodCamera
extends WallCamera
## A camera on three legs that the survivor set up. Unlike the ones on the walls it looks to one side, as far as the next
## wall or closed door. A computer shows it once it is connected, see Gadgets.

## See Gadgets: its row in Hauling.stands.
var kept: Array = []
var _sprite := Sprite2D.new()


func _init() -> void:
	super()
	reach = 34.0
	label_at = Vector2(0, -16)
	_sprite.centered = false
	_sprite.visibility_layer = PixelRenderer.ART


## Its own place is where the camera is, not its feet.
func stand(one: Array) -> void:
	kept = one
	broken = one[4].broken
	_sprite.texture = Gadgets.picture(one[4].id, one[3])
	var wide := _sprite.texture.get_size()
	position = Vector2(one[1] + wide.x / 2.0, one[2] + 6.0)
	_sprite.position = Vector2(one[1], one[2]) - position
	grab = Vector2(wide.x / 2.0, wide.y / 2.0)
	grab_at = Vector2(0, wide.y / 2.0 - 6.0)
	camera_name = Gadgets.name_of(one)


func _ready() -> void:
	add_child(_sprite)
	super()
	_show_state()


## 1 looks to the right, -1 to the left.
func side() -> float:
	return kept[3]


func prompt() -> String:
	return "Take the parts" if broken else "Fold the tripod up"


func second_prompt() -> String:
	return "" if broken else "Turn it around"


func seen_as() -> String:
	return "%s. %s" % [camera_name, "The lens is smashed" if broken else "It looks to the %s" % ("right" if side() > 0.0 else "left")]


## Doors and drawers come first.
func distance_from(x: float) -> float:
	return super(x) + 7.0


func use(game: Game) -> void:
	game.gadgets.take_down(self, kept)


func second_use(game: Game) -> void:
	kept[3] = -side()
	_sprite.texture = Gadgets.picture(kept[4].id, side())
	_show_light()
	game.sounds.play("soft", game, global_position.x, 0.2)


func break_it(game: Game) -> void:
	super(game)
	kept[4].broken = true
	_show_state()


func _show_state() -> void:
	_sprite.modulate = Color(0.5, 0.5, 0.5) if broken else Color.WHITE


func _show_light() -> void:
	_light.put([] if broken else [[Rect2(-5.0 if side() > 0.0 else 4.0, -2, 1, 1), Color("c4694f")]])


## The sprite is all there is to see.
func _draw() -> void:
	pass
