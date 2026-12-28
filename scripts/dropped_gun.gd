class_name DroppedGun
extends Sprite2D
## The gun that somebody had in their hands when they died. It flies out of them and stays where it lands, as long as it is not
## taken: it is among what the body has on it, see Corpse, and this is only what one sees of it.

const FALLS := 900.0
const BOUNCES := 0.28
const THICK := 5.0
## So far nearer to the viewer than anybody stands.
const NEARER := 9.0
const LOOKS_EVERY := 0.4

var _game: Game
var _level: Level
var _body: Carrion.Remains
var _gun := ""
var _x := 0.0
var _speed := Vector2.ZERO
var _spins := 0.0
var _lies := false
var _next := 0.0


static func leave(game: Game, level: Level, body: Carrion.Remains, gun: String, at: Vector2, side: float, speed: Vector2) -> void:
	var one := DroppedGun.new()
	var kind: Dictionary = Guns.ALL[gun]
	one._game = game
	one._level = level
	one._body = body
	one._gun = gun
	one._x = body.x
	one.texture = kind.picture
	one.hframes = kind.pictures
	one.frame = kind.shut
	one.position = at
	one.flip_h = side < 0.0
	one._speed = speed
	one._spins = randf_range(2.0, 5.0) * (1.0 if randf() < 0.5 else -1.0)
	one.visibility_layer = PixelRenderer.ART
	one.z_index = 1
	one.add_to_group("alive")
	level.add_child(one)


func _process(delta: float) -> void:
	if not _lies:
		_fly(minf(delta, 0.05))
	_next -= delta
	if _next <= 0.0:
		_next = LOOKS_EVERY
		if not _is_there():
			queue_free()


func _fly(delta: float) -> void:
	_speed.y += FALLS * delta
	position += _speed * delta
	rotation += _spins * delta
	var room := _level.space_around(clampf(_x, _level.walk_from, _level.walk_to))
	position.x = clampf(position.x, room.x + 14.0, room.y - 14.0)
	var ground := _level.feet_y - _level.height_at(position.x) + NEARER - THICK
	if position.y < ground:
		return
	position.y = ground
	if _speed.y > 90.0:
		_game.sounds.play_from(_body.place, "lands", _game, position.x, 0.25)
		_speed = Vector2(_speed.x * 0.4, -_speed.y * BOUNCES)
		_spins *= 0.4
		return
	_lies = true
	remove_from_group("alive") # like the bodies: it is remembered
	modulate.a = 1.0
	position = position.round()
	rotation = Corpse.slope_at(_level, position.x) if _level.is_on_stairs(position.x) else 0.0


## Nobody has it yet, and the body is still where it fell.
func _is_there() -> bool:
	var corpse := _body.body
	return is_instance_valid(corpse) and corpse.get_parent() == _level and corpse.bagged == "" and absf(_body.x - _x) < 200.0 \
		and corpse.items.any(func(item: Item) -> bool: return item != null and item.id == _gun)
