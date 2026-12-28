class_name Lash
extends RefCounted
## The long arm of the Mimic, one of its ABILITIES: it draws an arm back, and a tentacle shoots out of it, straight ahead and as high
## as a throat. Whoever crouches, kneels or lies there has it go over them. Whoever stands, walks or runs is caught, taken off
## their feet, and thrown back as a Ragdoll. It screams at them, charges, and takes hold of them if they are still there. Plates are no help, so it works on soldiers and police.
##
## It never makes the Mimic attack anybody. It is only another way to do it, once it goes for somebody whom it sees. The pictures of
## the Mimic and the tentacle come from source_art/mimic_lash, those of the other one from KillFigure.

enum Part { NONE, WINDS, FLIES, MISSES, LIFTS, FLINGS, LETS_GO, SCREAMS }
enum Fall { NONE, HELD, FLIES, LIES, RISES }

const ART := preload("res://art/mimic_lash.png")
const ROPE := preload("res://art/lash.png")
const GRID := Vector2i(4, 2)
enum { DRAWS, BACK, SWINGS, THROWN, LIFT, HIGH, HIGHEST, RESTS }
## Where the arm ends in each of these, ahead of its body and up is less, and which way it points.
const ROOTS := {DRAWS: Vector2(-46, -46), BACK: Vector2(-80, -99), SWINGS: Vector2(-86, -161), THROWN: Vector2(78, -121), LIFT: Vector2(36, -122), HIGH: Vector2(58, -148), HIGHEST: Vector2(65, -171), RESTS: Vector2(-30, -48)}
const WAYS := {THROWN: Vector2(1, 0), LIFT: Vector2(0.78, -0.62), HIGH: Vector2(0.75, -0.66), HIGHEST: Vector2(0.82, -0.57)}

## From how near and how far it does that, how far the tentacle gets, and seconds until the next time.
const FROM := Vector2(130.0, 420.0)
const REACH := 480.0
const AGAIN := Vector2(14.0, 22.0)
## After a miss, and after it has thought better of it because they are down low already.
const AGAIN_MISSED := 9.0
const AGAIN_LOW := 2.5
## So often it tries all the same with somebody who is down low.
const TRIES_LOW := 0.4
## The time to crouch.
const WINDS := 0.62
const SWINGS_AT := 0.52
const SPEED := 1250.0
const HANGS := 0.14
const COMES_BACK := 0.34
const STANDS_AFTER := 0.3
const LIFTS := 0.5
const FLINGS := 0.24
const LETS_GO := 0.18
## How high above the floor it goes. Everybody who crouches is lower than this, and so are children.
const HIGH_UP := 96.0
## All that it goes over has to be as even as this.
const EVEN := 10.0
## How somebody is lifted, and with what speed they are thrown, ahead and up.
const PULLS := Vector2(-30.0, -54.0)
const BACKSWING := Vector2(-20.0, -10.0)
const THROWS := Vector2(105.0, 14.0)
const THROWN_AT := Vector2(340.0, -130.0)
## What it costs.
const HURTS := 0.12
const SCARES := 0.05
const LIES_FOR := 0.3
const LIES_LONGEST := 1.6
const FLIES_LONGEST := 1.6
const RISES := 0.8
const KNOCKS_OUT := 0.35
const OUT_FOR := Vector2(5.0, 10.0)
## So long it screams at them before it charges, which is the time to get up and run. The charge goes a little further than where they
## were when it began, and whoever is as near as this then is attacked. See `gets_them`.
const SCREAMS := 1.2
const CHARGE_WINDS := 0.12
const GETS := 46.0
## The view shows that much to each side of the survivor anyway, and moves this far at most.
const SEEN_WITHIN := 170.0
const LOOKS_MOST := 250.0
## Those whom it can not lift are down for so long, and it is over them.
const FLOORS := Vector2(7.0, 14.0)
const OVER_THEM := 1.0
const RUNS_PAST := 60.0

## The strips of the tentacle: how wide, and in which row of the picture. Below each are its hooks.
const STRIPS := [[18, 0], [15, 24], [12, 45], [9, 63], [7, 78], [5, 91]]
const LONG := 96.0
const HOOKS := 5
const CLAW_OPEN := Rect2(97, 0, 28, 28)
const CLAW_SHUT := Rect2(97, 29, 28, 28)
const PIECE := 4.0

var part := Part.NONE
var fall := Fall.NONE
var who: Object
## Seconds until it may do it again.
var rests := 0.0
var missed := 0
## Whom it charges at after that.
var prey: Object
## Whom it threw down at the end of that. It does not stand over them for long.
var finishes: Object
var _for := 0.0
var _fall_for := 0.0
var _time := 0.0
var _tip := Vector2.ZERO
var _was_tip := 0.0
var _limit := 0.0
var _from := Vector2.ZERO
var _neck := Vector2.ZERO
var _said := false
var _ropes: Node2D
var _stage: Node2D
var _figure: KillFigure
var _doll: Ragdoll
var _shape := PackedFloat32Array()
var _rises_from := PackedFloat32Array()
var _side := 1.0
var _landed := false
var _lies_for := 0.0
var _place := ""
## What the Mimic shows just now. The tentacle has to begin where the arm of that one ends.
var _shown := DRAWS
var _mimic: Mimic
var _game: Game


func _init(mimic: Mimic, game: Game) -> void:
	_mimic = mimic
	_game = game


# --- what others ask -------------------------------------------------------------------------------------------------------

## It stands there and does that.
func is_on() -> bool:
	return part != Part.NONE


## The arm is out, so the Mimic is shown with the pictures from ART.
func has_arm_out() -> bool:
	return is_on() and part != Part.SCREAMS


func is_screaming() -> bool:
	return part == Part.SCREAMS


## It has this one, or they still lie where it threw them.
func has(one: Object) -> bool:
	return fall != Fall.NONE and is_same(who, one)


func is_drawing(one: Object) -> bool:
	return has(one) and is_instance_valid(_figure)


## How far the view moves towards it, so that whoever it has thrown sees it scream and come.
func looks_at_it() -> float:
	if not is_screaming() and _mimic.state != Mimic.State.CHARGE or not prey is Survivor or not _is_there(prey):
		return 0.0
	var off := _mimic.x - _game.survivor.world_x
	return signf(off) * clampf(absf(off) - SEEN_WITHIN, 0.0, LOOKS_MOST)


## Where a light on their shoulder is now, and which way it shines: [spot, way], or [].
func light_at(one: Object) -> Array:
	if not is_drawing(one):
		return []
	var chest := _figure.at("chest") * Vector2(_side, 1.0) + _stage.position
	return [chest, Vector2.RIGHT.rotated(_figure.doll.trunk_turn) * Vector2(_side, 1.0)]


## Whether the tentacle goes over somebody.
static func is_low(one: Object) -> bool:
	if one is Survivor:
		return one.crouching or one.yields.is_down() or one.is_hiding() or one.footing and one.footing.low
	if one.low() > 0.0 or one.kneels or one.is_on_knee() or one.does in [Soldier.Does.DOWN, Soldier.Does.SLEEPS, Soldier.Does.FALLS]:
		return true
	return one is Folk and (one._kind in ["sneak", "crouch"] or one.is_child() or one.yields.is_down())


## It sees them there, `at_x`, and nothing is in between.
func may(one: Object, at_x: float) -> bool:
	if not _mimic.has_ability("lash") or rests > 0.0 or is_on() or fall != Fall.NONE or _mimic.grab.is_on() or one == null:
		return false
	var far := absf(at_x - _mimic.x)
	if far < FROM.x or far > FROM.y or not _mimic.is_shown() or _mimic.looks_human() or _mimic.low() > 0.0 or not _can_catch(one) or not _is_free(at_x):
		return false
	if is_low(one) and randf() > TRIES_LOW:
		rests = AGAIN_LOW
		return false
	return true


func _can_catch(one: Object) -> bool:
	if one is Survivor:
		return not one.is_hiding() and not _game.is_between_places() and not _game.is_held_fast()
	return one.is_shown() and one.is_awake() and not one is Runaway and one.passing == null and not one.does in [Soldier.Does.HELD, Soldier.Does.CLIMBS, Soldier.Does.LANDS, Soldier.Does.CARRIES, Soldier.Does.BOARDS] \
		and not one.is_carried and not _mimic.grab.has(one) and not _game.converts.is_drawing(one) and not _game.parasites.is_drawing(one)


func _is_free(at_x: float) -> bool:
	var level := _mimic._level()
	return _mimic._is_run_free(at_x) and absf(level.height_at(at_x) - level.height_at(_mimic.x)) < EVEN and not level.is_on_stairs(_mimic.x) and not level.is_on_stairs(at_x)


# --- how it goes -----------------------------------------------------------------------------------------------------------------

func begin(at_x: float) -> void:
	prey = null
	finishes = null
	_mimic._drop_all()
	_mimic.state = Mimic.State.LASH
	_mimic._time = 0.0
	_mimic._face(at_x)
	_place = _mimic.place
	_time = 0.0
	var level := _mimic._level()
	var wall := (level.walk_to if _mimic.facing > 0.0 else level.walk_from) - _mimic.x
	_limit = minf(REACH, absf(wall) + 20.0)
	if _game.building.is_barred(_place, _mimic.x, _mimic.x + _limit * _mimic.facing):
		_limit = minf(_limit, absf(at_x - _mimic.x) + 12.0)
	rests = randf_range(AGAIN.x, AGAIN.y)
	_ropes = Node2D.new()
	_ropes.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ropes.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	_ropes.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	_ropes.z_index = 3
	_ropes.add_to_group("alive")
	_ropes.draw.connect(_draw)
	level.add_child(_ropes)
	_shown = DRAWS
	_begin(Part.WINDS)
	_sound("mimic_hiss", 1.0)
	_sound("bones", 0.7)
	_game.alife.noise(_place, _mimic.x, 0.7, _mimic)


func _begin(what: Part) -> void:
	part = what
	_for = 0.0


func _sound(called: String, loud := 1.0, ahead := 0.0) -> void:
	_game.sounds.play_from(_place, called, _game, _mimic.x + ahead * _mimic.facing, loud)


## Every frame, after the Mimic has done what it does.
func run(delta: float) -> void:
	rests = maxf(0.0, rests - delta)
	_time += delta
	if (is_on() or fall != Fall.NONE) and _place != _game.shown_place():
		drop()
		return
	if prey and not is_on() and _mimic.state != Mimic.State.CHARGE:
		prey = null
	if is_on() and _mimic.state != Mimic.State.LASH: # hurt, blinded or driven off
		_lets_go_at_once()
	if is_on():
		_act(delta)
	if fall != Fall.NONE:
		_live(delta)
	if is_instance_valid(_ropes):
		if is_on():
			_ropes.position = Vector2(floorf(_mimic.x), _ground(_mimic.x))
			_ropes.scale.x = _mimic.facing
			_ropes.queue_redraw()
		else:
			_ropes.queue_free()
			_ropes = null


func _ground(x: float) -> float:
	var level := _mimic._level()
	return level.feet_y - roundf(level.height_at(x))


func _act(delta: float) -> void:
	_for += delta
	match part:
		Part.WINDS:
			if _for >= WINDS:
				_begin(Part.FLIES)
				_tip = ROOTS[THROWN]
				_was_tip = 0.0
				_sound("tears", 1.0)
				_sound("lash_flies", 1.0)
				_game.hint_from(_place, _mimic.x, 0.9)
		Part.FLIES:
			_tip.x += SPEED * delta
			_tip.y = lerpf(ROOTS[THROWN].y, -HIGH_UP, smoothstep(0.0, 1.0, (_tip.x - ROOTS[THROWN].x) / 130.0))
			var one := _first_in_the_way()
			if one:
				_catches(one)
			elif _tip.x >= _limit:
				_tip.x = _limit
				_misses()
			_was_tip = _tip.x
		Part.MISSES:
			var back := smoothstep(0.0, 1.0, (_for - HANGS) / COMES_BACK)
			_tip = _from.lerp(ROOTS[THROWN], back)
			if _for >= HANGS + COMES_BACK + STANDS_AFTER:
				_goes_on()
		Part.LIFTS:
			_neck = _from + PULLS * Vector2(smoothstep(0.0, 0.8, _for / LIFTS), smoothstep(0.12, 0.9, _for / LIFTS))
			_neck += Vector2(sin(_for * 31.0), cos(_for * 23.0)) * 2.0 * smoothstep(0.2, 0.6, _for / LIFTS)
			_tip = _neck
			if _for >= LIFTS:
				_from = _neck
				_begin(Part.FLINGS)
				_sound("lash_flies", 0.9)
		Part.FLINGS:
			var goes := _for / FLINGS
			_neck = _from + BACKSWING * sin(minf(goes / 0.4, 1.0) * PI / 2.0) * (1.0 - smoothstep(0.4, 1.0, goes)) + THROWS * pow(clampf((goes - 0.3) / 0.7, 0.0, 1.0), 1.8)
			_tip = _neck
			if _for >= FLINGS:
				_throws(THROWN_AT)
				_from = _tip
				_begin(Part.LETS_GO)
		Part.LETS_GO:
			_tip = _from.lerp(ROOTS[THROWN], smoothstep(0.0, 1.0, _for / LETS_GO))
			if _for >= LETS_GO:
				if fall == Fall.NONE or not is_instance_valid(who):
					_goes_on()
					return
				prey = who
				_begin(Part.SCREAMS)
				_mimic.screech.cry() # the full one, with all that it does to the picture and to others who are near
		Part.SCREAMS:
			if _is_there(prey):
				_mimic._face(_x_of(prey))
			if _for >= SCREAMS:
				_charges()


## Whoever stands nearest to it, of all that the tip has come past since the last picture.
func _first_in_the_way() -> Object:
	var first: Object
	var least := INF
	for one: Object in [_game.survivor] + _game.alife.everybody():
		if one is Soldier and one.place != _place or not _can_catch(one) or is_low(one):
			continue
		var ahead := (_x_of(one) - _mimic.x) * _mimic.facing
		if ahead > maxf(_was_tip - 6.0, 24.0) and ahead <= _tip.x + 8.0 and ahead < least and ahead < _limit + 8.0:
			least = ahead
			first = one
	return first


func _misses() -> void:
	missed += 1
	rests = minf(rests, AGAIN_MISSED)
	_from = _tip
	_begin(Part.MISSES)
	var ahead := (_game.survivor.world_x - _mimic.x) * _mimic.facing
	if not _said and ahead > 30.0 and ahead < _tip.x and _game.survivor.crouching:
		_said = true
		_game.say("It went right over my head. Stay low.")


func _catches(one: Object) -> void:
	who = one
	_make_figure()
	_begin(Part.LIFTS)
	fall = Fall.HELD
	_fall_for = 0.0
	_landed = false
	_neck = _to_mimic(_neck_now())
	_from = _neck
	_tip = _neck
	_sound("squelch", 1.0, _tip.x)
	_sound("flesh_hit", 0.8, _tip.x)
	if one is Survivor:
		_game.seized_by(_mimic.x)
		_game.needs.take({"health": -HURTS, "sanity": -SCARES})
		_game.event_log.hurt(one, "mimic", _mimic)
		one.self_modulate.a = 0.0
	else:
		one.start(Soldier.Does.HELD)
		one.mind.senses.be_told(Mind.IT, _place, _mimic.x, 1.0)
		_game.event_log.hurt(one, "mimic", _mimic)
		_game.alife.noise(_place, one.x, 1.2, one, false, "scream")
		one.needs.levels.health = maxf(Needs.LEAST_HEALTH, one.needs.levels.health - HURTS)


## They fly. `speed` is ahead of the Mimic, and up is less.
func _throws(speed: Vector2) -> void:
	if fall != Fall.HELD:
		return
	_doll.toss(speed * Vector2(_mimic.facing * _side, 1.0))
	fall = Fall.FLIES
	_fall_for = 0.0


## Down on its hands, and after them.
func _charges() -> void:
	if not _is_there(prey) or not _mimic._is_run_free(_x_of(prey)):
		_goes_on()
		return
	_begin(Part.NONE)
	var x := _x_of(prey)
	_mimic._begin_charge(x)
	_mimic._winds = CHARGE_WINDS
	_mimic._charges_to = clampf(x + _mimic.facing * RUNS_PAST, _mimic._level().walk_from, _mimic._level().walk_to)
	_mimic._charge_rests = maxf(_mimic._charge_rests, 8.0)


func _is_there(one: Object) -> bool:
	if not is_instance_valid(one):
		return false
	if one is Survivor:
		return _mimic.is_here() and not one.is_hidden() and not _game.is_between_places() and not _game._dying
	return one.is_out() and one.place == _place


## At the end of its charge it does not only run over whom it threw there. True once it has them.
func gets_them() -> bool:
	if prey == null:
		return false
	if not _is_there(prey):
		prey = null
		return false
	if absf(_x_of(prey) - _mimic.x) > GETS:
		return false
	var one := prey
	prey = null
	if one is Survivor:
		_mimic._grab()
		return true
	if has(one):
		_ends()
		one.start(Soldier.Does.STANDS)
	_mimic._ran_men.append(one)
	if one is Folk and _mimic.grab.can_lift(one) and _game.alife.seize(one, true):
		return true
	# Too heavy with all that on, so it throws them down. It is over them then, see Mimic._pursue.
	_sound("flesh_hit", 1.0)
	_game.event_log.hurt(one, "mimic", _mimic)
	one.needs.levels.health = maxf(Needs.LEAST_HEALTH, one.needs.levels.health - HURTS)
	if one is Folk:
		one.be_struck(_mimic.x)
		one.bring_down(randf_range(FLOORS.x, FLOORS.y))
	else:
		_game.squad.casualty.knock_out(one, _mimic.x)
	finishes = one
	_mimic._wait_over = OVER_THEM
	_mimic._angry_at_men = maxf(_mimic._angry_at_men, 6.0)
	_mimic.state = Mimic.State.PURSUE
	return true


## After whoever it was after.
func _goes_on() -> void:
	_begin(Part.NONE)
	if _mimic._angry_at_men > 0.0:
		_mimic.state = Mimic.State.PURSUE
	elif _mimic.sure > 0.0 or _mimic._chase > 0.0 or _mimic._has_them():
		_mimic.sure = maxf(_mimic.sure, 0.5)
		_mimic._hunt()
	else:
		_mimic._next_walk()


func _lets_go_at_once() -> void:
	_begin(Part.NONE)
	_throws(Vector2(40.0, -20.0))


## The Mimic takes hold of them itself: back to how they are drawn as ever.
func hands_over() -> void:
	_ends()


## All of it is over at once.
func drop() -> void:
	prey = null
	part = Part.NONE
	if is_instance_valid(_ropes):
		_ropes.queue_free()
	_ropes = null
	if fall != Fall.NONE:
		_stands()
	if _mimic.state == Mimic.State.LASH:
		_mimic._next_walk()


# --- whoever it has -------------------------------------------------------------------------------------------------------------

static func _x_of(one: Object) -> float:
	return one.world_x if one is Survivor else one.x


func _make_figure() -> void:
	var level := _mimic._level()
	_side = who.facing if who.facing else -_mimic.facing
	_stage = Node2D.new()
	_stage.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	_stage.z_index = 1
	_stage.position = Vector2(roundf(_x_of(who)), _ground(_x_of(who)))
	_stage.scale.x = _side
	level.add_child(_stage)
	_figure = KillFigure.new()
	_stage.add_child(_figure)
	_figure.dress(Fallen.about_of(who.look) if who is Soldier and not who is Folk else ConvertKill.about_of(_game, who), false)
	_figure.curls = Tumble.RESTS
	if who is Survivor:
		_shape = _posed(Stance.STANDS, HeadStruggle.LIMP_WAYS)
	else:
		_figure.bloody = mini(3 * who.stains.size(), KillFigure.STAINS.size())
		_shape = Stance.of(who, _figure).shape
	_doll = Ragdoll.new()
	_doll.curls = false
	var x := _stage.position.x
	var y := _stage.position.y
	_doll.floor_at = func(ahead: float) -> float: return _ground(x + ahead * _side) - y
	var room := level.space_around(x) if level.is_inside_tree() else Vector2(level.walk_from, level.walk_to)
	room = Vector2(maxf(room.x, level.walk_from) - Tumble.WALL, minf(room.y, level.walk_to) + Tumble.WALL)
	_doll.space = Vector2(room.x - x, room.y - x) if _side > 0.0 else Vector2(x - room.y, x - room.x)
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	_doll.begin(_figure.doll._cut, _shape, Vector2.ZERO, [], dice)
	_doll.toss(Vector2.ZERO)
	_figure.lay(_shape)


func _posed(pose: Array, ways: Array) -> PackedFloat32Array:
	_figure.doll.bend(pose)
	return _figure.shape_now(pose, ways)


func _neck_now() -> Vector2:
	return _stage.position + _doll.spot(Ragdoll.NECK) * Vector2(_side, 1.0)


func _to_mimic(spot: Vector2) -> Vector2:
	return (spot - Vector2(_mimic.x, _ground(_mimic.x))) * Vector2(_mimic.facing, 1.0)


func _live(delta: float) -> void:
	_fall_for += delta
	if not is_instance_valid(who) or not is_instance_valid(_figure) or (_game._dying if who is Survivor else who.does == Soldier.Does.DEAD or not who.is_out() or who.place != _place):
		_ends(false)
		return
	if who is Soldier and who.does != Soldier.Does.HELD: # something else has begun with them
		_ends()
		return
	match fall:
		Fall.HELD:
			var at := Vector2(_mimic.x, _ground(_mimic.x)) + _neck * Vector2(_mimic.facing, 1.0)
			at.x = clampf(at.x, _mimic._level().walk_from, _mimic._level().walk_to)
			_shape = _doll.live(delta, {Ragdoll.NECK: (at - _stage.position) * Vector2(_side, 1.0)})
		Fall.FLIES, Fall.LIES:
			_shape = _doll.live(delta, {})
			if not _landed and (_doll.lands_at >= 0.0 or _fall_for > FLIES_LONGEST or _fall_for > 0.5 and _doll.is_still()): # on their knees, that is no landing
				_landed = true
				fall = Fall.LIES
				_fall_for = 0.0
				_game.sounds.play_from(_place, "lands", _game, _x_of(who), 1.0)
				_game.sounds.play_from(_place, "thud", _game, _x_of(who), 0.9)
				_game.alife.noise(_place, _x_of(who), 0.7, null, false, "bang")
			if _landed and _fall_for > LIES_FOR and (_doll.is_still() or _fall_for > LIES_LONGEST or who is Survivor and _fall_for > LIES_FOR * 1.5):
				_is_down_there()
				if fall == Fall.NONE:
					return
		Fall.RISES:
			if _fall_for >= RISES:
				_stands()
				return
			_shape = _way_up()
	_show()
	var x := _stage.position.x + _shape[Ragdoll.X] * _side
	x = clampf(x, _mimic._level().walk_from, _mimic._level().walk_to)
	if who is Survivor:
		who.world_x = x
		who._x_from = x
		who.self_modulate.a = 0.0
	else:
		who.x = x


func _show() -> void:
	var shape := _shape.duplicate()
	if fall != Fall.HELD: # nearer to the viewer than anybody stands, see Tumble
		shape[Ragdoll.Y] += Corpse.NEARER.x * smoothstep(0.6, 1.45, absf(shape[Ragdoll.TRUNK])) * (1.0 - smoothstep(16.0, 28.0, -shape[Ragdoll.Y]))
	_figure.lay(shape)


## They lie there. Whoever is badly hurt or unlucky stays down for a while, all the others get up.
func _is_down_there() -> void:
	if who is Soldier and (who.needs.levels.health < Folk.FALLS_AT or randf() < KNOCKS_OUT):
		var one := who as Soldier
		one.facing = _side if _shape[Ragdoll.TRUNK] < 0.0 else -_side
		var lies := _posed(Stance.LIES, HeadStruggle.LIMP_WAYS) # its picture is counted from the feet
		var x := one.x - lies[Ragdoll.X] * one.facing
		_ends()
		one.x = clampf(x, _mimic._level().walk_from, _mimic._level().walk_to)
		one.comes_to = randf_range(OUT_FOR.x, OUT_FOR.y)
		one.start(Soldier.Does.DOWN)
		return
	# From here on it is counted from where the hips are.
	_stage.position.x = roundf(_stage.position.x + _shape[Ragdoll.X] * _side)
	_shape[Ragdoll.X] = 0.0
	_rises_from = _shape.duplicate()
	fall = Fall.RISES
	_fall_for = 0.0


func _way_up() -> PackedFloat32Array:
	var on_belly := _rises_from[Ragdoll.TRUNK] > 0.0
	var steps := [[0.0, _rises_from], [0.36, _posed(HeadStruggle.ON_FOURS if on_belly else HeadStruggle.SITS, HeadStruggle.PROPPED)], [0.64, _posed(HeadStruggle.KNEELS, HeadStruggle.ON_KNEE)],
		[0.84, _posed(HeadStruggle.STOOPS, HeadStruggle.ON_KNEE)], [1.0, _posed(Stance.STANDS, HeadStruggle.LIMP_WAYS)]]
	var part_of := _fall_for / RISES
	var i := 0
	while i < steps.size() - 2 and part_of >= steps[i + 1][0]:
		i += 1
	return Ragdoll.between(steps[i][1], steps[i + 1][1], smoothstep(0.0, 1.0, inverse_lerp(steps[i][0], steps[i + 1][0], part_of)))


func _stands() -> void:
	var one := who
	_ends()
	if one is Soldier and is_instance_valid(one) and one.does == Soldier.Does.HELD:
		one.start(Soldier.Does.STANDS)


## `lives` is false for whoever is no longer there to be shown.
func _ends(lives := true) -> void:
	fall = Fall.NONE
	if is_instance_valid(_stage):
		_stage.queue_free()
	_stage = null
	_figure = null
	if is_instance_valid(who) and who is Survivor:
		who.self_modulate.a = 1.0
		if lives:
			who.let_go()
			_game._fit_screen()
	who = null


# --- what it looks like ---------------------------------------------------------------------------------------------------------------

## Which picture of ART the Mimic shows.
func picture() -> int:
	_shown = _picture_now()
	return _shown


func _picture_now() -> int:
	match part:
		Part.WINDS: return DRAWS if _for < 0.1 else (BACK if _for < SWINGS_AT else SWINGS)
		Part.LIFTS:
			var goes := _for / LIFTS
			return THROWN if goes < 0.2 else (LIFT if goes < 0.4 else (HIGH if goes < 0.62 else HIGHEST))
		Part.FLINGS: return HIGHEST if _for < FLINGS * 0.45 else THROWN
		Part.MISSES: return THROWN if _for < HANGS + COMES_BACK else RESTS
	return THROWN


func _draw() -> void:
	var frame := _shown
	var root: Vector2 = ROOTS[frame]
	if part == Part.WINDS: # it comes out of the hand already
		if _for < 0.1:
			return
		var grown := smoothstep(0.1, WINDS, _for)
		var long := lerpf(4.0, 46.0, grown)
		var hangs := Vector2(-0.35, 1.0).normalized() if frame == BACK else Vector2(-0.95, 0.45).normalized()
		var end := root + hangs * long + Vector2(sin(_time * 17.0) * 5.0 * grown, 0.0)
		_rope(root, hangs, end, hangs, 9.0, 5.0, 3.0 * grown, 14.0)
		return
	if part == Part.SCREAMS or part == Part.MISSES and frame == RESTS:
		return
	if not WAYS.has(frame): # its next picture is not there yet
		return
	var way: Vector2 = WAYS[frame]
	var far := root.distance_to(_tip)
	if far < 6.0:
		return
	var wave := 0.0
	match part:
		Part.FLIES: wave = 7.0
		Part.MISSES: wave = 5.0 + 5.0 * smoothstep(0.0, 0.3, _for)
		Part.LIFTS: wave = 9.0 * exp(-_for * 9.0) + 1.0
		Part.LETS_GO: wave = 8.0
	var arrives := Vector2(1, 0) if part in [Part.FLIES, Part.MISSES, Part.LETS_GO] else (_tip - root).normalized()
	_rope(root - way * 44.0, way, _tip, arrives, 15.0, 8.0, wave, 26.0)
	var holds := part in [Part.LIFTS, Part.FLINGS]
	if holds:
		_coils()
	else:
		_ropes.draw_set_transform(_tip.round(), arrives.angle())
		_ropes.draw_texture_rect_region(ROPE, Rect2(-7, -14, 28, 28), CLAW_OPEN if part == Part.FLIES else CLAW_SHUT)
		_ropes.draw_set_transform(Vector2.ZERO)


## From one spot to another, bent the way it leaves the one and comes to the other. `wave` is how far it swings to both sides.
func _rope(from: Vector2, leaves: Vector2, to: Vector2, arrives: Vector2, wide: float, narrow: float, wave: float, quick: float) -> void:
	var far := from.distance_to(to)
	var one := from + leaves * far * 0.35
	var other := to - arrives * far * 0.3
	var count := maxi(2, int(far / PIECE))
	var spots := PackedVector2Array()
	for i in count + 1:
		var goes := i / float(count)
		var spot := from.bezier_interpolate(one, other, to, goes)
		var on := (from.bezier_derivative(one, other, to, goes) if far > 1.0 else leaves).normalized()
		spots.append(spot + on.orthogonal() * wave * sin(goes * far / 27.0 - _time * quick) * pow(sin(goes * PI), 0.7))
	_strip(spots, wide, narrow)


func _strip(spots: PackedVector2Array, wide: float, narrow: float) -> void:
	var size := ROPE.get_size()
	var count := spots.size() - 1
	var ways := PackedVector2Array()
	for i in count + 1:
		ways.append((spots[mini(i + 1, count)] - spots[maxi(i - 1, 0)]).normalized().orthogonal() * -1.0) # to its lower side
	var at := fposmod(-count * PIECE, LONG) # the pattern hangs on its end, so it slides out of the arm
	for i in count:
		var goes := i / float(count)
		var wanted := lerpf(wide, narrow, goes) * smoothstep(-0.7, 1.0, i * PIECE / 40.0)
		var strip: Array = STRIPS[-1]
		for each: Array in STRIPS:
			if each[0] <= wanted + 1.0:
				strip = each
				break
		var up: float = strip[0] / 2.0
		var down: float = strip[0] / 2.0 + HOOKS
		var u := Vector2(at, at + PIECE) / size.x
		var v := Vector2(strip[1], strip[1] + strip[0] + HOOKS) / size.y
		_ropes.draw_polygon(PackedVector2Array([spots[i] - ways[i] * up, spots[i + 1] - ways[i + 1] * up, spots[i + 1] + ways[i + 1] * down, spots[i] + ways[i] * down]), PackedColorArray([Color.WHITE]),
			PackedVector2Array([Vector2(u.x, v.x), Vector2(u.y, v.x), Vector2(u.y, v.y), Vector2(u.x, v.y)]), ROPE)
		at = fposmod(at + PIECE, LONG)


## Twice around their chest, and the claw over the shoulder.
func _coils() -> void:
	if not is_instance_valid(_figure):
		return
	var turn := _figure.doll.trunk_turn * _side * _mimic.facing
	var neck := _neck
	for i in 2:
		var middle := neck + Vector2(0.0, 13.0 + i * 11.0).rotated(turn)
		var spots := PackedVector2Array()
		for step in 8:
			var goes := step / 7.0
			spots.append(middle + Vector2(lerpf(-13.0, 13.0, goes), lerpf(4.0, -4.0, goes) + 3.0 * sin(goes * PI)).rotated(turn))
		_strip(spots, 7.0, 7.0)
	_ropes.draw_set_transform((neck + Vector2(8.0, 6.0).rotated(turn)).round(), turn - 0.5)
	_ropes.draw_texture_rect_region(ROPE, Rect2(-7, -14, 28, 28), CLAW_SHUT)
	_ropes.draw_set_transform(Vector2.ZERO)
