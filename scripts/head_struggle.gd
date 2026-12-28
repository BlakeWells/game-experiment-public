class_name HeadStruggle
extends Interactable
## Somebody who has a parasite on their face. They panic and pull at it for FIGHTS seconds, then they fall down and lie there without
## knowing anything, with it on their head, for STAYS hours. After that it wraps them up, see Cocoon. A knife through it kills both.
## Whoever pulls at it from outside only tears their face, see HeadHelp. Whatever else hurts one of the two makes it crush the head.
## It gets no hold on a mask: that breaks, it flies off, and whoever wore the mask falls down as well but gets up again.
## It is also how the survivor gets up after tearing free of a Cocoon.
##
## All of it is a KillFigure in shapes of Ragdoll, so it works for all clothes and nothing is drawn for it. Out of sight only
## the time goes by.

enum Phase {FIGHTS, FALLS, LIES, WRAPPED, GETS_UP, OVER}

const FIGHTS := 15.0
const STAYS := 1.0
## With a mask on: when that breaks, when they fall, and how long they lie there.
const MASK_BREAKS := 5.6
const MASKED_FALLS := 7.4
const MASKED_LIES := 3.5
const GETS_UP := 2.9
## Seconds that the survivor sees of lying there before everything goes dark.
const SEES := 2.2
const BLENDS := 0.3
## Pixels a second that they stagger, how far from where it began, and how long a step is.
const STAGGERS := 78.0
const STRAYS := 46.0
const STRIDE := 74.0
const PALM := Arms.FORE + Arms.PALM
## One pull at it takes so long. Every third one is a blow with the fist.
const PULLS := 1.15
const STAB_TAKES := 0.55
const HEAD_AT := Vector2(1, -3)
## Somebody else at it: from which second on they can, how far from the face they stand or kneel, from how far they come and how brave
## they have to be. And how far it stretches when they pull.
const HELPED_FROM := 2.5
const HELP_NEAR := Vector2(32.0, 40.0)
const HELP_FROM := 360.0
const HELP_NERVE := 0.3
const STRETCHES := 11.0
const GIVES_UP := 9.0

## Poses of Doll for the fight.
const REELS := [-4, -17, -26, -20, 12, 0, 16, 34, 16]
const BENDS := [-4, 46, 44, -36, 28, 0, 4, 34, 12]
const YANKS := [0, -9, -30, -14, 8, 0, 12, 24, 12]
const TWISTS := [2, 22, -8, -40, 22, 0, 16, 42, 16]
const BUCKLES := [0, 30, 24, -78, 10, 0, 8, 92, 78]
const SWAYS := [0, 8, 18, -16, 12, 0, 10, 26, 12]
const HOLDS_FACE := [-2, 28, 34, -24, 22, 0, 8, 28, 10]
## [second, pose, how far they have staggered by then, from -1 to 1].
const TIMES := [[0.0, REELS, 0.0], [0.7, REELS, -0.7], [1.5, BENDS, -0.5], [2.3, YANKS, -0.1], [3.0, BENDS, 0.3], [3.8, TWISTS, 0.8], [4.5, YANKS, 0.5],
	[5.4, BENDS, 0.0], [6.2, REELS, -0.6], [7.0, TWISTS, -1.0], [7.8, YANKS, -0.7], [8.6, BENDS, -0.1], [9.4, TWISTS, 0.4], [10.1, BUCKLES, 0.5], [11.2, BUCKLES, 0.5],
	[11.9, YANKS, 0.4], [12.7, BENDS, 0.1], [13.5, SWAYS, -0.1], [14.3, REELS, -0.3], [15.0, SWAYS, -0.3]]
const MASKED := [[0.0, REELS, 0.0], [0.7, REELS, -0.7], [1.5, BENDS, -0.4], [2.3, YANKS, 0.0], [3.0, BENDS, 0.4], [3.8, TWISTS, 0.8], [4.6, YANKS, 0.4], [5.3, BENDS, 0.1],
	[5.8, REELS, -0.3], [6.4, HOLDS_FACE, -0.5], [7.0, SWAYS, -0.3], [7.4, REELS, -0.5]]
## On the way up again: from the back or from the belly.
const SITS := [0, -16, 4, -120, 14, 0, -104, 24, 6]
const ON_FOURS := [0, 72, 34, -12, 92, 80, 2, 94, 80]
const KNEELS := [0, 24, 26, -80, 8, 0, 6, 92, 80]
const STOOPS := [0, 30, 30, -36, 26, 0, 6, 36, 12]
const LIMP_WAYS := [1.35, 1.2, 1.5, 1.3]
const PROPPED := [2.0, 1.75, 1.8, 1.6]
const ON_KNEE := [1.1, 0.7, 1.2, 0.9]

const SHARD := [Color("1a1d1f"), Color("33383a"), Color("5d686c"), Color("93a7ab")]
const GORE := [Color("2a0a0d"), Color("7a1d20"), Color("9c2f31"), Color("d8d0b4")]
const BITS_LAST := 4.0

var who: Object
var by: Parasite
var place := ""
var phase := Phase.FIGHTS
var is_masked := false
var is_broken := false
var is_crushed := false
## The hour in which it began to lie there.
var since := 0.0
## They lay there already when it came.
var was_low := false
var cocoon: Cocoon
## Who has pulled at it already, by id. And how hard somebody else pulls right now, from 0 to 1, and to which side.
var tried := []
## Seconds that each of those is on the way.
var waits := {}
var tug := 0.0
var tugs_to := 1.0
var _jerk := 0.0
var _gore: KillGore
var _bled := 0
var figure: KillFigure
var _shape := PackedFloat32Array()
var _from := PackedFloat32Array()
var _doll: Ragdoll
var _for := 0.0
var _time := 0.0
var _began_at := 0.0
var _side := 1.0
var _way := 0.0
var _stray := 0.0
var _way_of_fall := 1.0
var _pull := 0.0
var _hit := -1
var _to_sound := 0.0
var _to_twitch := 1.5
var _twitch := 0.0
var _twitches := 0
var _landed := false
var _is_dark := false
var _lamp_was_on := false
var _bits := []
var _game: Game
var _all: Parasites


func setup(game: Game, all: Parasites, one: Object, it: Parasite, where: String) -> void:
	_game = game
	_all = all
	who = one
	by = it
	place = where
	reach = 42.0
	z_index = 1 if it == null else 0
	visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	_began_at = Alife.x_of(one)
	_side = one.facing if one.facing else 1.0
	_way_of_fall = 1.0 if randf() < 0.5 else -1.0
	was_low = not one is Survivor and one.does in [Soldier.Does.DOWN, Soldier.Does.SLEEPS]
	is_masked = mask_of(game, one) != ""
	_stand_at()


## It is on their face now.
func begin() -> void:
	_start(Phase.FIGHTS)
	if _is_seen():
		_make_figure()


## They lie there with it already.
func lies_at_once(shape := PackedFloat32Array()) -> void:
	_shape = shape
	since = _game.traces.now()
	_start(Phase.LIES)


## Down there for some other reason, and up again now.
func gets_up_at_once() -> void:
	_start(Phase.GETS_UP)


func _start(what: Phase) -> void:
	phase = what
	_for = 0.0
	_from = _shape.duplicate()


func has_it() -> bool:
	return is_instance_valid(by) and by.holds != null and is_same(by.holds, who)


func lasts() -> float:
	return MASKED_FALLS if is_masked else FIGHTS


func is_low() -> bool:
	return was_low or phase in [Phase.FALLS, Phase.LIES, Phase.WRAPPED]


func has_shape() -> bool:
	return figure != null and not _shape.is_empty()


func hides_them() -> bool:
	return figure != null and phase != Phase.OVER


# --- masks ---------------------------------------------------------------------------------------------------------------------

## What it would have to get through, as an id of Item.ALL, or "".
static func mask_of(game: Game, one: Object) -> String:
	if not one is Survivor:
		return one.mask()
	var worn := game.inventory.wearing("face")
	return "" if worn == null or worn.about.get("mask_gone", false) else worn.id


## Nothing is left of it. A uniform is still one, but it covers no face any more.
static func break_mask(game: Game, one: Object) -> void:
	if not one is Survivor:
		one.lose_mask()
		return
	var worn := game.inventory.wearing("face")
	if worn and worn.is_outfit():
		worn.about.mask_gone = true
		worn.air = 0.0
	elif worn:
		game.inventory.worn[Item.SLOTS.find("face")] = null
		game.inventory.clothes_changed.emit()


# --- every frame ---------------------------------------------------------------------------------------------------------------

func live(delta: float) -> void:
	_for += delta
	_time += delta
	_live_bits(delta)
	if _gore:
		_gore.live(delta)
	_jerk = move_toward(_jerk, 0.0, delta * 5.0)
	if phase == Phase.OVER:
		visible = _is_seen()
		if _for > BITS_LAST or _bits.is_empty() and _gore == null:
			if _gore:
				_gore.stays()
			_all.struggles.erase(self)
			queue_free()
		return
	if not is_instance_valid(who) or (_game._dying if who is Survivor else not who.is_out() or who.does == Soldier.Does.DEAD or who.place != place):
		_ends(false)
		return
	if who is Folk or who is Soldier:
		if not who.does in [Soldier.Does.HELD, Soldier.Does.DOWN]:
			who.start(Soldier.Does.HELD)
	visible = _is_seen()
	if visible and figure == null:
		_make_figure()
	match phase:
		Phase.FIGHTS: _fights(delta)
		Phase.FALLS: _falls()
		Phase.LIES: _lies(delta)
		Phase.WRAPPED:
			if not is_instance_valid(cocoon) or cocoon.hides_them():
				_ends(false)
				return
		Phase.GETS_UP:
			if _for >= GETS_UP:
				_ends(true)
				return
	_stand_at()
	if who is Survivor:
		who.self_modulate.a = 0.0
		if is_low() and _game.flashlight.on: # it lies on it
			_game.flashlight.on = false
			_lamp_was_on = true
	if visible:
		_show(delta)


func _is_seen() -> bool:
	return _game.level != null and place == _game.shown_place()


func _stand_at() -> void:
	var level := _game.level if _is_seen() else null
	if level == null:
		return
	var x := Alife.x_of(who)
	position = Vector2(roundf(x), level.feet_y - roundf(level.height_at(x)))


func _put_at(x: float) -> void:
	if who is Survivor:
		who.world_x = x
		who._x_from = x
	else:
		who.x = x


## As far as they can stagger to that side without going through anything.
func _room(at: float) -> float:
	var x := Alife.x_of(who)
	if not _is_seen():
		return x
	return x if not Senses.doors_between(_game, place, x, at).is_empty() else clampf(at, _game.level.walk_from + 16.0, _game.level.walk_to - 16.0)


func _fights(delta: float) -> void:
	_to_sound -= delta
	if _to_sound <= 0.0:
		_to_sound = randf_range(1.7, 2.8)
		_game.sounds.play_from(place, "parasite_holds" if has_it() else "breath_in", _game, Alife.x_of(who), lerpf(0.9, 0.5, _for / lasts()))
		_game.alife.noise(place, Alife.x_of(who), 0.6, who if who is Person else null, false, "scream")
	if not was_low:
		var x := Alife.x_of(who)
		var to := _room(_began_at + _key()[3] * STRAYS * _way_of_fall)
		var goes := move_toward(x, to, STAGGERS * delta)
		_stray = lerpf(_stray, absf(goes - x) / maxf(delta, 0.001) / STAGGERS, minf(1.0, delta * 7.0))
		_way += (goes - x) * _side
		_put_at(goes)
	if is_masked and has_it() and _for > MASK_BREAKS:
		_mask_gives()
	if _for < lasts():
		return
	if figure == null or was_low:
		_comes_to_lie()
		return
	_start(Phase.FALLS)
	_landed = false
	_doll = Ragdoll.new()
	_doll.curls = false
	var level := _game.level
	var x := position.x
	var y := position.y
	_doll.floor_at = func(ahead: float) -> float: return level.feet_y - level.height_at(x + ahead * _side) - y
	var room := level.space_around(x)
	room = Vector2(maxf(room.x, level.walk_from) - x, minf(room.y, level.walk_to) - x)
	_doll.space = room if _side > 0.0 else Vector2(-room.y, -room.x)
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	_doll.begin(figure.doll._cut, _shape, Vector2(-26.0, 0.0), [[-95.0, 0.0]], dice) # on their back, so that one sees what sits there
	_doll.go_on(Tumble.FIRST)


## [the pose before, the next one, how far in between, how far they have staggered].
func _key() -> Array:
	var keys: Array = MASKED if is_masked else TIMES
	var i := 0
	while i < keys.size() - 2 and _for >= keys[i + 1][0]:
		i += 1
	var part := smoothstep(0.0, 1.0, clampf(inverse_lerp(keys[i][0], keys[i + 1][0], _for), 0.0, 1.0))
	return [keys[i][1], keys[i + 1][1], part, lerpf(keys[i][2], keys[i + 1][2], part)]


## Something cracks, and the thing has nothing left to hold on to.
func _mask_gives() -> void:
	var x := Alife.x_of(who)
	break_mask(_game, who)
	is_broken = true
	_game.sounds.play_from(place, "glass", _game, x, 0.8)
	_game.sounds.play_from(place, "cloth", _game, x, 0.8)
	_game.event_log.note("parasite", "The parasite has broken the mask of %s" % EventLog.called(who), place)
	if figure:
		var face := _face()
		for i in 22:
			_bits.append([face + Vector2(randf_range(-6, 6), randf_range(-7, 7)), Vector2(randf_range(-60, 150) * _side, randf_range(-150, 20)), SHARD.pick_random(), Vector2(randi_range(1, 4), randi_range(1, 3)), false])
		figure.dress(ConvertKill.about_of(_game, who) if not who is Soldier or who is Folk else Fallen.about_of(who.look), false)
	by.is_thrown_off(_side)


func _comes_to_lie() -> void:
	since = _game.traces.now()
	_start(Phase.LIES)


func _falls() -> void:
	if not _doll.is_over:
		_doll.go_on(Tumble.STEPS)
	if not _landed and _doll.lands_at >= 0.0 and _for >= _doll.lands_at:
		_landed = true
		_game.sounds.play_from(place, "lands", _game, position.x, 0.9)
		_game.alife.noise(place, position.x, 0.7, null, false, "bang")
	if _for < _doll.lasts() or not _doll.is_over:
		return
	_shape = _doll.shapes[-1].duplicate()
	# From now on they are where they lie.
	_put_at(position.x + _shape[Ragdoll.X] * _side)
	_shape[Ragdoll.X] = 0.0
	_doll = null
	_comes_to_lie()


func _lies(delta: float) -> void:
	if not has_it() and by != null and not is_masked: # it has let go by itself
		comes_to()
		return
	if is_masked:
		if _for > MASKED_LIES:
			comes_to()
		return
	_to_twitch -= delta
	_twitch = maxf(0.0, _twitch - delta * 2.2)
	if _to_twitch <= 0.0:
		_to_twitch = randf_range(1.6, 5.0)
		_twitch = 1.0
		_twitches += 1
		if who.is_inside_tree() and _is_seen():
			_game.sounds.play_from(place, "parasite_twitch", _game, Alife.x_of(who), 0.35)
	if who is Survivor and not _is_dark and _for > SEES:
		_is_dark = true
		_goes_dark()
	if _game.traces.now() - since >= STAYS:
		_is_over_with()


## The survivor knows nothing of that hour. Everybody else lives through it.
func _goes_dark() -> void:
	await _game.work_for(STAYS)
	if is_instance_valid(self) and phase == Phase.LIES and not _game._dying:
		_is_over_with()


func _is_over_with() -> void:
	var it := by
	var one := who
	it.drops_off(60.0 * _side)
	_all.is_done_with(it, one)


## The survivor has pressed a key: they throw themselves to that side.
func jerks(side: float) -> void:
	_jerk = side


# --- somebody else at it ----------------------------------------------------------------------------------------------------------

func can_be_helped() -> bool:
	return has_it() and not is_masked and (phase == Phase.LIES or phase == Phase.FIGHTS and _for > HELPED_FROM) and not _all.helps.any(func(one: HeadHelp) -> bool: return one.of == self)


## Whether that one would go there now.
func is_open_to(one: Folk) -> bool:
	return one.place == place and not one.id_of() in tried and absf(one.x - Alife.x_of(who)) < HELP_FROM and can_be_helped() and not is_same(one, who) and one.is_fit() and one.mind.senses.has(Alife.id_of(who)) \
		and one.mind.nerve() > HELP_NERVE and _game.alife.feels(one, who) > -0.3 and Senses.doors_between(_game, place, one.x, Alife.x_of(who)).is_empty()


## Beyond the head of whoever lies there, so that nobody kneels on them.
func spot_for(from_x: float) -> float:
	var face := Alife.x_of(who) + _face_off().x
	var side := signf(from_x - face) if from_x != face else 1.0
	if is_low() and absf(_face_off().x) > 8.0:
		side = signf(_face_off().x)
	var near := HELP_NEAR.y if is_low() else HELP_NEAR.x
	var spot := _room(face + side * near)
	return spot if absf(spot - face) > near * 0.6 else _room(face - side * near)


## It sits as tight as before, but the skin under it tears. A little more each time.
func tears(side: float) -> void:
	_bled += 1
	Blood.stain(who.stains, 1)
	if figure:
		figure.stain(2)
	if is_instance_valid(by):
		by.body.be_hit(Vector2(side * 120.0, -70.0))
	_spurts(Vector2(side * 95.0, -120.0), 24 + 8 * _bled)
	if _gore and is_low():
		if _bled % 3 == 1:
			_gore.pool(_face_off().x * _side, 12.0, 16.0 + 6.0 * minf(_bled, 4.0))
	else:
		_game.bullets.scars.bleed(place, Alife.x_of(who) + _face_off().x, side)
	_game.alife.noise(place, Alife.x_of(who), 0.5, null, false, "tears")


## Out of the face, `way` as in the room.
func _spurts(way: Vector2, much: int) -> void:
	if figure == null:
		return
	if _gore == null:
		_gore = KillGore.new(_game.level, _game.bullets.scars.new_gore(place)[0], _all.dice)
		_gore.soaked = _game.bullets.scars.soaked
		add_child(_gore)
		_gore.settle()
	_gore.spray(_face(), way * Vector2(_side, 1.0), much, 0.8)


## It is gone, and they get up. Whoever lay there before stays where they are.
func comes_to() -> void:
	if phase in [Phase.GETS_UP, Phase.OVER, Phase.WRAPPED]:
		return
	if was_low and not who is Survivor and who.does == Soldier.Does.DOWN or not is_low():
		_ends(true)
		return
	if figure == null:
		_ends(true)
		return
	_start(Phase.GETS_UP)
	z_index = 1


func is_wrapped_by(one: Cocoon) -> void:
	cocoon = one
	if _is_seen() and figure == null:
		_make_figure()
	_start(Phase.WRAPPED)
	cocoon.feet = _side
	if _shape and _shape[Ragdoll.TRUNK] > 0.0: # face down
		cocoon.feet = -_side


# --- how it ends ----------------------------------------------------------------------------------------------------------------

## `stands` when they are on their feet again, and themselves.
func _ends(stands: bool) -> void:
	if phase == Phase.OVER:
		return
	var it := by
	var had := has_it()
	_start(Phase.OVER)
	if figure:
		figure.queue_free()
		figure = null
	if had:
		it.drops_off()
	if is_instance_valid(who) and who is Survivor:
		_game.flashlight.on = _game.flashlight.on or _lamp_was_on
		if not _all.is_wrapped(who):
			who.self_modulate.a = 1.0
			if stands:
				who.let_go()
				_game._fit_screen()
				if is_broken:
					_game.say("It broke my mask. Without that mask it would have had my face.")
	elif stands and is_instance_valid(who) and who.is_out() and who.does == Soldier.Does.HELD:
		who.start(Soldier.Does.STANDS)
		if who is Folk and is_broken:
			who.say(["It broke my mask. That thing wanted my face.", "My mask is gone. If I hadn't worn it, I'd be dead."].pick_random(), "parasite", 0.2)


## Whatever hurts one of the two, except for a knife right through it.
func crushes() -> void:
	if phase == Phase.OVER or who is Survivor or not has_it():
		return
	is_crushed = true
	var x := Alife.x_of(who)
	for sound: String in ["bones", "tears", "squelch"]:
		_game.sounds.play_from(place, sound, _game, x, 1.0)
	_game.alife.noise(place, x, 0.9, null, false, "bang")
	if figure:
		var face := _face()
		for i in 46:
			_bits.append([face + Vector2(randf_range(-7, 7), randf_range(-7, 7)), Vector2(randf_range(-170, 170), randf_range(-210, 30)), GORE[mini(randi() % 5, 3)], Vector2(randi_range(1, 4), randi_range(1, 3)), false])
	_spurts(Vector2(0, -150.0), 110)
	for way: float in [1.0, -1.0, 1.0, -1.0]:
		_game.bullets.scars.bleed(place, x + _face_off().x, way)
	_dies("crushed")


## Right through it, and into the head under it.
func is_stabbed(killer: Object) -> void:
	if phase == Phase.OVER or not has_it():
		return
	var it := by
	var x := Alife.x_of(who)
	_game.sounds.play_from(place, "tears", _game, x, 0.9)
	_game.bullets.scars.bleed(place, x + _face_off().x, _side)
	_spurts(Vector2(60.0 * _side, -190.0), 90)
	_dies("stabbed_through")
	it.is_stabbed(killer)


func _dies(how: String) -> void:
	Blood.stain(who.stains, 3)
	_game.event_log.hurt(who, how)
	if who is Folk:
		_game.alife.lose(who, null)
	else:
		_game.squad._lose(who)
	_start(Phase.OVER)
	if figure:
		figure.queue_free()
		figure = null


# --- what it looks like ------------------------------------------------------------------------------------------------------------

func _make_figure() -> void:
	figure = KillFigure.new()
	add_child(figure)
	figure.dress(Fallen.about_of(who.look) if who is Soldier and not who is Folk else ConvertKill.about_of(_game, who), false)
	figure.curls = Tumble.RESTS
	if not who is Survivor:
		figure.bloody = mini(3 * who.stains.size(), KillFigure.STAINS.size())
	if _shape.is_empty():
		if phase == Phase.FIGHTS and not who is Survivor:
			var now := Stance.of(who, figure)
			_shape = now.shape
			if now.bed:
				_put_at(now.bed.at.x)
				_shape[Ragdoll.Y] = now.bed.at.y - position.y
				_side = now.bed.facing
		else:
			_shape = _posed(Stance.STANDS if phase == Phase.FIGHTS else Stance.LIES, LIMP_WAYS)
			if phase != Phase.FIGHTS:
				var flat := [0.35, 0.6, 1.2, 0.9]
				for i in 4:
					_shape[Ragdoll.UPPER + i] = flat[i]
		_from = _shape.duplicate()
	scale.x = _side


## Ready for Stance: how they are right now, for whoever dies in the middle of it.
func now_as() -> Dictionary:
	return {shape = _shape.duplicate(), speed = 0.0, bed = {}, side = _side}


func _posed(pose: Array, ways: Array) -> PackedFloat32Array:
	figure.doll.bend(pose)
	return figure.shape_now(pose, ways)


func _show(delta: float) -> void:
	if figure == null:
		return
	match phase:
		Phase.FIGHTS:
			var wanted := _fights_low() if was_low else _fights_standing()
			_shape = Ragdoll.between(_from, wanted, smoothstep(0.0, BLENDS, _for))
			_pulls(delta)
		Phase.FALLS: _shape = _doll.at(_for)
		Phase.GETS_UP: _shape = _way_up()
	var shape := _shape.duplicate()
	if phase == Phase.LIES and _twitch > 0.0:
		var piece: int = [Ragdoll.FORE, Ragdoll.FOOT, Ragdoll.FAR_FORE, Ragdoll.SHIN][_twitches % 4]
		shape[piece] -= 0.3 * sin(_twitch * PI)
	if phase == Phase.LIES and tug > 0.0: # the head comes up with it
		var up := -signf(shape[Ragdoll.TRUNK]) * tug
		shape[Ragdoll.HEAD] += up * 0.5
		shape[Ragdoll.TRUNK] += up * 0.16
		shape[Ragdoll.X] += 2.0 * tug * tugs_to * _side
	# Nearer to the viewer than anybody stands, see Tumble.
	shape[Ragdoll.Y] += Corpse.NEARER.x * _drop(shape)
	figure.lay(shape)
	mark_at = _face_off()
	label_at = mark_at + Vector2(0, -22)
	grab_at = Vector2.ZERO
	queue_redraw()


func _drop(shape: PackedFloat32Array) -> float:
	if was_low and phase == Phase.FIGHTS and shape[Ragdoll.Y] < -20.0: # in a bed
		return 0.0
	return smoothstep(0.6, 1.45, absf(shape[Ragdoll.TRUNK])) * (1.0 - smoothstep(16.0, 28.0, -shape[Ragdoll.Y]))


## How much is left in them, from 1 to 0.
func _strength() -> float:
	return 1.0 - 0.75 * smoothstep(9.0, FIGHTS - 0.5, _for)


func _fights_standing() -> PackedFloat32Array:
	var key := _key()
	var pose := []
	for i in key[0].size():
		pose.append(lerpf(key[0][i], key[1][i], key[2]))
	var goes := clampf(_stray * 1.3, 0.0, 1.0)
	if goes > 0.05: # one foot before or behind the other
		var step := Stance._step(_way / STRIDE * TAU, false)
		for i in range(Doll.THIGH, Doll.FAR_FOOT + 1):
			pose[i] = lerpf(pose[i], step[i], goes * 0.8)
	var strong := _strength()
	pose[Doll.TRUNK] += sin(_time * 7.3) * 3.0 * strong + sin(_time * 2.1) * 3.0 + _jerk * 9.0 + tug * 9.0 * tugs_to * _side
	pose[Doll.HEAD] += sin(_time * 11.0) * 7.0 * strong - 9.0 * _pull + _jerk * 16.0 + tug * 14.0 * tugs_to * _side
	figure.doll.bend(pose)
	return figure.shape_now(pose, _arms(deg_to_rad(pose[Doll.HEAD])))


## On the back, with the heels on the floor.
func _fights_low() -> PackedFloat32Array:
	var strong := _strength()
	var shape := _from.duplicate()
	for leg: Array in [[Ragdoll.THIGH, 0.0], [Ragdoll.FAR_THIGH, 2.2]]:
		var kicks := sin(_time * 6.2 + leg[1]) * strong
		shape[leg[0]] += -0.45 * (0.5 + 0.5 * kicks)
		shape[leg[0] + 1] += 0.55 * (0.5 - 0.5 * kicks)
	shape[Ragdoll.HEAD] += sin(_time * 10.0) * 0.16 * strong - 0.12 * _pull
	figure.lay(shape)
	var ways := _arms(shape[Ragdoll.HEAD])
	for i in 4:
		shape[Ragdoll.UPPER + i] = ways[i]
	return shape


## Both hands are at it. The figure has to be in its pose already.
func _arms(head: float) -> Array:
	var face: Vector2 = (figure.doll._sprites.head as Sprite2D).position + KillFigure.FACE.rotated(head) - figure.doll.shoulder
	var strong := _strength()
	var out := Vector2(3.0 + 5.0 * _pull, 0.0) + Vector2(sin(_time * 31.0), cos(_time * 27.0)) * _pull * 1.2
	var near := face + (Vector2(8, 4) + out).rotated(head)
	var far := face + (Vector2(5, -8) + out).rotated(head)
	if not has_it(): # they feel for what is left of their face
		near = face + Vector2(6, 5).rotated(head)
		far = face + Vector2(4, -5).rotated(head)
	elif _is_blow():
		var part := fposmod(_for, PULLS) / PULLS
		var back := smoothstep(0.0, 0.4, part) * (1.0 - smoothstep(0.42, 0.54, part))
		near += Vector2(17.0, 13.0) * back * strong
	if not is_masked: # first one arm sinks, then the other
		far = far.lerp(Vector2(6, 34).rotated(figure.doll.trunk_turn), smoothstep(12.6, 13.8, _for))
		near = near.lerp(Vector2(4, 35).rotated(figure.doll.trunk_turn), smoothstep(14.0, 15.0, _for))
	return figure.reach(near, Vector2.ZERO) + figure.reach(far, Arms.FAR_SHOULDER)


func _is_blow() -> bool:
	return int(_for / PULLS) % 3 == 2


## They set to it, pull until they shake, and slip off.
func _pulls(_delta: float) -> void:
	var part := fposmod(_for, PULLS) / PULLS
	var number := int(_for / PULLS)
	_pull = 0.0 if _is_blow() or not has_it() else smoothstep(0.1, 0.4, part) * (1.0 - smoothstep(0.8, 0.95, part)) * _strength()
	if number != _hit and part > (0.5 if _is_blow() else 0.35) and has_it():
		_hit = number
		by.body.be_hit(Vector2(randf_range(-90, -40) * _side if _is_blow() else 70.0 * _side, randf_range(-40, 20)))
		_game.sounds.play_from(place, "soft" if _is_blow() else "cloth", _game, position.x, 0.55 * _strength())


## From how they lie to their feet, over their knees.
func _way_up() -> PackedFloat32Array:
	var steps := [[0.35, _from], [1.05, _posed(ON_FOURS, PROPPED) if _from[Ragdoll.TRUNK] > 0.0 else _posed(SITS, PROPPED)], [1.8, _posed(KNEELS, ON_KNEE)], [2.4, _posed(STOOPS, ON_KNEE)], [GETS_UP, _posed(Stance.STANDS, LIMP_WAYS)]]
	var i := 0
	while i < steps.size() - 2 and _for >= steps[i + 1][0]:
		i += 1
	return Ragdoll.between(steps[i][1], steps[i + 1][1], smoothstep(0.0, 1.0, clampf(inverse_lerp(steps[i][0], steps[i + 1][0], _for), 0.0, 1.0)))


## Where it sits, from the feet of whoever it has: x in the room, y up is less. And how it is turned.
func seat() -> Array:
	if figure == null:
		return [Vector2(0.0, -16.0 if is_low() else -110.0), 1.15 * _side]
	var head := figure.doll._sprites.head as Sprite2D
	var off := head.position + (KillFigure.FACE + HEAD_AT + Vector2(2.0 * _pull + STRETCHES * tug, 0.0)).rotated(head.rotation)
	return [off * Vector2(_side, 1.0), (1.15 + head.rotation) * _side]


func _face_off() -> Vector2:
	return seat()[0]


func _face() -> Vector2:
	return _face_off() * Vector2(_side, 1.0)


# --- what flies about ----------------------------------------------------------------------------------------------------------------

func _live_bits(delta: float) -> void:
	for bit: Array in _bits:
		if bit[4]:
			continue
		bit[1].y += 620.0 * delta
		bit[0] += bit[1] * delta
		if bit[0].y > randf_range(4.0, 16.0):
			bit[1] = Vector2(bit[1].x * 0.35, -bit[1].y * 0.22)
			bit[4] = absf(bit[1].y) < 24.0
			bit[0].y = minf(bit[0].y, 15.0)
	if _bits:
		queue_redraw()


func _draw() -> void:
	var left := 1.0 - smoothstep(BITS_LAST - 1.0, BITS_LAST, _for) if phase == Phase.OVER else 1.0
	for bit: Array in _bits:
		draw_rect(Rect2(bit[0].round(), bit[3]), Color(bit[2], left))


# --- for the survivor ------------------------------------------------------------------------------------------------------------------

func is_known() -> bool:
	return visible and not who is Survivor and can_be_helped()


func prompt() -> String:
	return ("Stab it" if _all.has_blade() else "Pull it off") if is_known() else ""


func second_prompt() -> String:
	return "Pull it off" if is_known() and _all.has_blade() else ""


func seen_as() -> String:
	return "It covers the whole face and doesn't let go. A knife would go through it, and through whoever is under it." if is_known() else ""


func distance_from(x: float) -> float:
	return minf(absf(position.x + _face_off().x - x), absf(position.x - x)) # the whole of whoever lies there


func use(game: Game) -> void:
	_is_helped(game, _all.has_blade())


func second_use(game: Game) -> void:
	_is_helped(game, false)


func _is_helped(game: Game, stabs: bool) -> void:
	if not game.survivor.is_free() or not is_known():
		return
	var spot := spot_for(game.survivor.world_x)
	var far := absf(spot - game.survivor.world_x)
	game._travelling = true
	if far > 3.0:
		game.survivor.facing = signf(spot - game.survivor.world_x)
		game.survivor.act([{clip = "walk", time = 0.05 + far / 110.0, x = spot, rounds = 0.1 + far / 90.0}])
		await game.get_tree().create_timer(0.05 + far / 110.0).timeout
	game._travelling = false
	if is_instance_valid(self) and not game.is_held_fast() and is_known() and game.level.scene_file_path == place:
		HeadHelp.begin(game, _all, self, game.survivor, stabs)


# --- keeping it -----------------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {who = Alife.id_of(who), by = by.number if has_it() else -1, phase = Phase.LIES if phase == Phase.FALLS else phase, since = since if phase == Phase.LIES else _game.traces.now(), for_ = _for if phase == Phase.FIGHTS else 0.0, masked = is_masked, broken = is_broken, low = was_low, side = _side,
		shape = Array(_shape) if phase == Phase.LIES else []}


func from_save(kept: Dictionary) -> void:
	phase = int(kept.phase) as Phase
	since = kept.since
	_for = kept.for_
	is_masked = kept.masked
	is_broken = kept.broken
	was_low = kept.low
	_side = kept.side
	_shape = PackedFloat32Array(kept.shape)
	_from = _shape.duplicate()
