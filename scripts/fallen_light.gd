class_name FallenLight
extends Node2D
## A light that slips out of the hand of somebody who is grabbed, or goes down: a flashlight, or a gun with a light on it. It drops,
## rolls a little and goes on shining along the floor. Whoever gets free picks it up again. Beside a dead person it lies until
## somebody takes it out of their things, or until the survivor leaves. For everybody else see `slips`, for the survivor `mine`:
## then it is the one Flashlight of the game that lies there.
##
## A light on the shoulder stays there, wherever the body goes, see Grab.light_at and ConvertKill.light_at.

const WEIGHT := 900.0
const SLIPS := Vector2(46.0, -50.0)
const BOUNCES := 0.28
const ROLLS := 90.0
const SPINS := 5.0
## How far below the line of the feet it comes to lie, and how steeply it shines there.
const NEARER := 5.0
const LIES := -0.03
## It dies after so many seconds, that slowly, and is looked for in the pockets of the dead that often.
const BURNS := 75.0
const DIES := 4.0
const LOOKS := 0.5

## The one that belongs to the survivor now, or null while everything is where it should be.
static var mine_now: FallenLight

var item := ""
## "" for the survivor.
var whose := ""
var _one: Folk
var _is_mine := false
## The light on the shoulder: nothing falls.
var _is_worn := false
var _last := []
var _game: Game
var _level: Level
var _speed := Vector2.ZERO
var _turn := 0.0
var _side := 1.0
var _is_down := false
var _for := 0.0
var _looks_in := 0.0
## The body has it among its things by now.
var _is_theirs := false
var _light := Sprite2D.new()
var _beam: PixelLight
var _lamp: GunLamp
var _kind := {}


## Somebody else loses theirs. `what` is one of Flashlight.KINDS or Guns.ALL, `from` where the hand is in the room.
static func slips(game: Game, one: Folk, what: String, from: Vector2, turn: float, side: float) -> FallenLight:
	var fallen := FallenLight.new()
	fallen._one = one
	fallen.whose = "folk:" + str(one.data.id)
	fallen.item = FolkTorch.of(one) if Flashlight.KINDS.has(what) else str(Folk.GUNS[what].item)
	fallen._begin(game, game.place_called(one.place), what, from, turn, side)
	return fallen


## Something takes hold of the survivor. Call it before their pose changes.
static func mine(game: Game) -> void:
	var light: Item = game.light_source() if game.flashlight.on else null
	if light == null or is_instance_valid(mine_now):
		return
	var fallen := FallenLight.new()
	fallen._is_mine = true
	fallen.item = light.id
	fallen._is_worn = light == game.inventory.wearing("shoulder")
	var beam := game.flashlight
	mine_now = fallen
	fallen._begin(game, game.level, light.id, beam.at, beam.angle, beam.facing)


## What shines for the survivor meanwhile, or null.
static func burning(game: Game) -> Item:
	if not is_instance_valid(mine_now):
		return null
	for one: Item in [game.pistol.gun(), game.light_at_hand(), game.inventory.wearing("shoulder")]:
		if one and one.id == mine_now.item and one.charge > 0.0:
			return one
	return null


func _begin(game: Game, level: Level, what: String, from: Vector2, turn: float, side: float) -> void:
	_game = game
	_level = level
	_side = side if side else 1.0
	_turn = turn
	_speed = Vector2(SLIPS.x * _side, SLIPS.y)
	position = from
	z_index = 1
	level.add_child(self)
	if _is_worn:
		_follow_body()
		return
	if Flashlight.KINDS.has(what):
		_kind = Flashlight.KINDS[what]
		_light.texture = HeldLight.PICTURE
		_light.hframes = 3
		_light.frame = _kind.at
		_light.offset = -HeldLight.GRIP
		if not _is_mine: # as bright as the light on a gun
			_beam = PixelLight.new()
			_beam.kind = PixelLight.Kind.BEAM
			_beam.color = Color(1.0, 0.95, 0.85)
			_beam.reach = _kind.reach
			_beam.energy = GunLamp.ENERGY * _kind.power
			_beam.halo = GunLamp.THEIRS
			_beam.needs_power = false
			_beam.can_falter = false
			add_child(_beam)
	else:
		_kind = Guns.ALL[what]
		_light.texture = _kind.picture
		_light.hframes = _kind.pictures
		_light.frame = _kind.shut
		_light.offset = -_kind.grip
		_lamp = GunLamp.new(_kind, self, _game.survivor.arms._near[0].material, GunLamp.BOUNCES if _is_mine else GunLamp.THEIRS)
		_lamp.is_on = true
		_lamp._beam.energy = GunLamp.ENERGY # it burned all the time
	_light.centered = false
	_light.material = _game.survivor.arms._near[0].material
	_light.visibility_layer = PixelRenderer.ART
	add_child(_light)
	if not _is_mine:
		_light.add_to_group("alive") # only seen where the survivor can see
		if _lamp:
			_lamp._case.add_to_group("alive")
	_show(0.0)


func _process(delta: float) -> void:
	if not _is_mine:
		_live(delta)


## The survivor's own, after Flashlight has aimed it at where it would be else.
func goes_on() -> void:
	_live(get_process_delta_time())


func _live(delta: float) -> void:
	_for += delta
	if _is_over():
		queue_free()
		return
	if _is_worn:
		_follow_body()
		return
	_fall(delta)
	_show(delta)


## In somebody's hand again, or taken from the dead.
func _is_over() -> bool:
	if _is_mine:
		return not _game._dying and not _game.is_held_fast()
	if is_instance_valid(_one) and _one.does != Soldier.Does.DEAD:
		return not _one.has_lost_grip()
	_looks_in -= get_process_delta_time()
	if _looks_in > 0.0:
		return false
	_looks_in = LOOKS
	var body := _game.carrion.called(whose)
	if body == null:
		return true
	var is_there: bool = body.body.items.any(func(one: Item) -> bool: return one != null and one.id == item)
	if not is_there and not _is_theirs and null in body.body.items: # not everybody has it in their pockets, but here it lies
		body.body.items[body.body.items.find(null)] = Item.new(item)
		body.body.changed()
		is_there = true
	_is_theirs = true
	return not is_there


func _fall(delta: float) -> void:
	var ground := _level.feet_y + NEARER - roundf(_level.height_at(position.x))
	position.x += _speed.x * delta
	if position.x < _level.walk_from or position.x > _level.walk_to:
		position.x = clampf(position.x, _level.walk_from, _level.walk_to)
		_speed.x = 0.0
	if _is_down:
		position.y = ground
		_speed.x = move_toward(_speed.x, 0.0, ROLLS * delta)
		_turn = lerp_angle(_turn, LIES, 1.0 - exp(-delta * 12.0))
		return
	_speed.y += WEIGHT * delta
	position.y += _speed.y * delta
	_turn += SPINS * delta * (1.0 if _turn < 0.9 else 0.0) # nose down, never all the way round
	if position.y >= ground:
		position.y = ground
		if _speed.y > 120.0:
			_game.sounds.play_from(_level.scene_file_path, "knock_metal", _game, position.x, 0.35)
			_speed.y *= -BOUNCES
		else:
			_is_down = true


func _show(delta: float) -> void:
	scale.x = _side
	var turn := snappedf(_turn, Arms.STEP)
	_light.rotation = turn
	var glass := Vector2(_kind.long, 0.0).rotated(turn) if _lamp == null else _lamp.glass().rotated(turn)
	var left := 1.0 if _is_mine else clampf((BURNS + DIES - _for) / DIES, 0.0, 1.0)
	if _lamp:
		_lamp.is_on = left > 0.0 and (not _is_mine or _game.flashlight.on)
		_lamp.strength = left * (_game.flashlight.strength if _is_mine else 1.0)
		_lamp.show_at(Vector2.ZERO, turn, _side, delta)
	elif _beam:
		_beam.position = glass.round()
		_beam.points = Vector2.from_angle(turn) * Vector2(_side, 1.0)
		_beam.energy = GunLamp.ENERGY * _kind.power * left
		_beam.switched_on = left > 0.0
	if _is_mine:
		_game.flashlight.lies(position + glass * Vector2(_side, 1.0), turn, _side, _lamp != null)


## With the body, wherever that is drawn now. Once nothing draws it any more it stays where it was.
func _follow_body() -> void:
	var spot := _game.mimic.grab.light_at(_game.survivor)
	if spot.is_empty():
		spot = _game.mimic.lash.light_at(_game.survivor)
	for kill in _game.converts.kills:
		if spot.is_empty():
			spot = kill.light_at(_game.survivor)
	if spot:
		_last = spot
	if _last:
		_game.flashlight.lies(_last[0], _last[1].angle(), 1.0, false)
