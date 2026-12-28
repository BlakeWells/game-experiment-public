class_name Thrown
extends Sprite2D
## Something in the air. It comes down with a noise and stays there, unless it breaks.

const FAST := 980.0

var item: Item
var _game: Game
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _high := 0.0
var _part := 0.0
var _takes := 1.0


## `to` is where its middle ends up. The way there is the arc that was shown while aiming.
func setup(game: Game, what: Item, from: Vector2, to: Vector2) -> void:
	_game = game
	item = what
	_from = from
	_to = to
	_high = Throwing.rise(from, to, game.level.ceiling)
	_takes = 0.12 + from.distance_to(to) / FAST
	texture = item.flying_picture()
	visibility_layer = PixelRenderer.ART | (PixelRenderer.SCREEN if item.glows_until >= 0.0 else 0)
	position = from
	if item.glows_until >= 0.0:
		add_child(Glowstick.new(item.id, item.glows_until))


func _process(delta: float) -> void:
	_part = minf(1.0, _part + delta / _takes)
	var was := position.x
	position = Throwing.along(_from, _to, _high, _part).floor()
	# Quarter turns keep the pixels whole.
	rotation = floorf(_part * _takes / 0.12) * PI / 2.0 * signf(_to.x - _from.x)
	var mimic := _game.mimic
	for one: Convert in _game.converts.alive():
		if item.id in ["bottle", "whisky"] and one.is_shown() and one.x > minf(was, position.x) - 18.0 and one.x < maxf(was, position.x) + 18.0 and position.y > _game.level.floor_top - 150.0:
			_to = Vector2(position.x, _to.y)
			_land()
			one.be_struck()
			return
	for one: Parasite in _game.parasites.alive():
		if item.id in ["bottle", "whisky"] and one.is_shown() and one.can_be_hit() and one.x > minf(was, position.x) - 16.0 and one.x < maxf(was, position.x) + 16.0:
			_to = Vector2(position.x, _to.y)
			_land()
			one.be_struck(_from.x, _game.survivor)
			return
	if item.id in ["bottle", "whisky"] and mimic.is_here() and mimic.x > minf(was, position.x) - 22.0 and mimic.x < maxf(was, position.x) + 22.0 and position.y > _game.level.floor_top - 150.0:
		_to = Vector2(position.x, _to.y)
		_land()
		mimic.be_struck()
	elif _part == 1.0:
		_land()


func _land() -> void:
	if item.id == "grappling_hook" and _to.y < _ground() - 20.0:
		for node in get_parent().get_children():
			if node is HighVent and node.can_catch(_to):
				node.catch(_game)
				queue_free()
				return
		_from = _to # it slides off and comes down
		_to = Vector2(_to.x, _ground() - texture.get_height() / 2.0)
		_high = 0.0
		_part = 0.0
		_takes = 0.1 + sqrt(_to.y - _from.y) / 34.0
		return
	set_process(false)
	if item.id == "flashbang":
		_game.squad.burst(_game.level.scene_file_path, _to.x)
		queue_free()
		return
	if item.breaks():
		var shards := Shards.new()
		shards.position = _to
		get_parent().add_child(shards)
	else:
		if Flashlight.KINDS.has(item.id):
			item.charge = maxf(0.0, item.charge - 0.1)
		Stash.drop(_game.level, item, _to.x)
	if item.glows_until >= 0.0:
		_game.glowsticks.comes_on(_game.level.scene_file_path, _to.x)
	_game.sounds.play("glass" if item.breaks() else ("soft" if item.loud() < 0.3 else "lands"), _game, _to.x, 0.4 + 0.5 * item.loud())
	_game.noise_meter.add(item.loud())
	_game.noise.emit(Vector2(_to.x, Stash.FLOOR), carries())
	_game.mimic.was_thrown(signf(_to.x - _from.x))
	queue_free()


func _ground() -> float:
	return Stash.FLOOR - _game.level.height_at(_to.x)


## How loud it lands. Anything hard is thrown with force, and everyone turns their head.
func carries() -> float:
	return item.loud() if item.loud() < 0.3 else lerpf(item.loud(), 1.0, 0.5)
