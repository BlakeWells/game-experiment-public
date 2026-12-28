class_name Grab
extends RefCounted
## The Mimic takes somebody by the throat, lifts them off their feet and breaks their neck. This is only what one sees of it:
## who is taken is up to Mimic (the survivor) and Alife (everybody else), and so is how it ends. Nobody in body armor is
## lifted, and nobody where there is no room to stand up.
## Its pictures come from source_art/mimic_grab, those of the other one from GrabbedLook.

enum Part { NONE, REACHES, RISES, LIFTS, HOLDS, SNAPS, HANGS, FALLS, LANDS, TOPPLES, LIES }

## Whether the survivor can still get free with something at hand while they hang there. If not, it is over once it has them.
## The designer has not decided this yet.
const CAN_BREAK_FREE := true

const ART := preload("res://art/mimic_grab.png")
const GRID := Vector2i(6, 2)
const CELL := 208
const FEET := 201
## The middle of its body, from the middle of the picture.
const BESIDE := 10
const REACHING := [0, 1, 2, 3, 4]
const LETS_GO := [8, 3, 2, 0, 10, 11]
## By picture: where the closed fist is, ahead of its body and above the ground.
const GRIPS := {5: Vector2(50, 107), 6: Vector2(50, 115), 7: Vector2(49, 132), 8: Vector2(66, 159), 9: Vector2(75, 180)}
## The pictures of lifting, and when each has come, in seconds.
const LIFTING := [[5, 0.0], [6, 0.13], [7, 0.24], [8, 0.38]]
const REACHES := 0.22
const LIFTS := 0.42
## Whoever lies there is pulled up first: where the hand is when it bends down, the pictures of that, and how long it takes.
const LOW_GRIP := Vector2(55, 55)
const RISING := [0, 1, 2, 3, 5]
const RISES := 0.38
## The shoulder strap of whoever hangs there, from the throat.
const CHEST := Vector2(7, 13)
## From the middle of somebody to the throat.
const THROAT_UP := 41.0
const SNAPS := 0.16
const HANGS := 0.8
const LANDS := 0.16
const TOPPLES := 0.26
const LIES := 0.3
const WEIGHT := 900.0
## All that comes after the neck is broken, with the fall.
const ENDS := SNAPS + HANGS + LANDS + TOPPLES + LIES + 0.5
## Seconds until somebody who gets free stands on their own feet.
const DROPS := 0.5
const KICKS_A_SECOND := 9.0
## The feet, in a picture of GrabbedLook.
const HEELS := Vector2(60, 149)
## Whoever lies there lies so much nearer to the viewer, see Corpse, and with the middle so far behind the heels.
const NEARER := 20.0
const LIES_BEHIND := 62.0
## Its fingers close from this part of reaching on, and until then the other one stands there as before.
const CLOSES := 0.6
const MOVES_UP := 320.0
const KEEPS := 12

## The last one it let fall. They lie there already, see ShotFall.
var laid: Object
## How far off the ground they were then.
var held_up := 0.0
var part := Part.NONE
var who: Object
var _for := 0.0
var _dead := false
var _then := Callable()
var _look: GrabbedLook
var _body := Sprite2D.new()
var _looks := {}
var _speed := 0.0
## Where the throat is, and above the ground.
var _at := Vector2.ZERO
var _faces := 1.0
var _swing := 0.0
## How they lay when it took them, see how_lies, and where the throat was.
var _lies := {}
var _from := Vector2.ZERO
var _mimic: Mimic
var _game: Game


func _init(mimic: Mimic, game: Game) -> void:
	_mimic = mimic
	_game = game
	_body.centered = false
	_body.visible = false
	_body.hframes = GrabbedLook.COLUMNS
	_body.vframes = GrabbedLook.ROWS
	var clean := ShaderMaterial.new()
	clean.shader = preload("res://shaders/turned_pixels.gdshader")
	_body.material = clean
	_body.draw.connect(_draw_blood)
	_body.add_to_group("alive")
	game.world.add_child(_body)


func is_on() -> bool:
	return part != Part.NONE


## It has this one, and draws them instead of themselves.
func has(one: Object) -> bool:
	return is_on() and who == one


## The same, once its fingers have closed.
func is_drawing(one: Object) -> bool:
	return has(one) and _body.visible


## Where a light on their shoulder is now, and which way it shines: [spot, way], or [] while they are not drawn here.
func light_at(one: Object) -> Array:
	if not is_drawing(one):
		return []
	var chest := _body.offset + GrabbedLook.THROAT + CHEST
	return [_body.transform * chest, _body.transform.basis_xform(Vector2.RIGHT).normalized()]


## Too late for them.
func is_deadly() -> bool:
	return is_on() and _dead


## Whether it can lift that one there. Everybody else it only holds.
func can_lift(one: Object) -> bool:
	return not is_on() and not is_armoured(one) and _mimic.is_shown() and _mimic.low() <= 0.0 and not _mimic._level().low and not Building.is_duct(_mimic.place) \
		and (one is not Survivor or not (one as Survivor).is_hiding()) and (one is Survivor or one.is_shown() and one.low() <= 0.0)


## Plates over the chest, whoever wears them.
static func is_armoured(one: Object) -> bool:
	if one is Survivor:
		return one._game().inventory.plates() != null
	if one is Folk:
		return one.data.vest or Item.ALL.get(one.data.get("wears", {}).get("jacket", ""), {}).get("stops", {}).has("torso")
	return true


## Where somebody lies, in a bed or on the floor: {at: the middle of the body, facing}, or {} when they are on their feet.
func how_lies(one: Folk) -> Dictionary:
	var bed := InBed.of(_game, one.place, one.x) if one.does == Soldier.Does.SLEEPS else {}
	if bed:
		return bed
	if one.does in [Soldier.Does.SLEEPS, Soldier.Does.DOWN]:
		return {at = one.position + Vector2(0, -14), facing = one.facing if one.facing else 1.0}
	return {}


func seize(one: Object, lies := {}) -> void:
	who = one
	_dead = false
	_then = Callable()
	_swing = 0.0
	_mimic._face(_x_of(one))
	_faces = -_mimic.facing
	_at = Vector2(_x_of(one), GRIPS[5].y)
	_lies = lies
	if lies: # the head is at one end
		_at = Vector2(lies.at.x - lies.facing * THROAT_UP, _ground() - lies.at.y)
		_mimic._face(_at.x)
		_faces = -_mimic.facing
	_from = _at
	_look = _look_of(one)
	_look.finish()
	_body.texture = _look.sheet
	_begin(Part.REACHES)


## The neck. `then` is called once they lie on the ground.
func kill(then := Callable()) -> void:
	_then = then
	_dead = true
	_begin(Part.SNAPS)
	Blood.stain(who.stains, 2)
	Blood.splash(_game, Vector2(_at.x, _ground()), _faces, 1)
	_game.sounds.play_from(_mimic.place, "crunch", _game, _at.x, 0.9)


## They come down on their feet.
func let_go() -> void:
	if is_on() and not _dead and part < Part.SNAPS:
		if part == Part.REACHES:
			stop()
		else:
			_begin(Part.FALLS)
			if who is Survivor: # no running before there is ground below
				who._stunned = DROPS


## All of it is over at once, and everybody is drawn as usual again.
func stop() -> void:
	part = Part.NONE
	_body.visible = false
	if who is Survivor:
		who.self_modulate.a = 1.0
	who = null
	_dead = false
	_then = Callable()


## Where to look while it lifts the survivor.
func middle() -> Vector2:
	return Vector2((_mimic.x + _at.x) / 2.0, _ground() - 105.0)


func _begin(what: Part) -> void:
	part = what
	_for = 0.0
	if what == Part.HOLDS:
		_game.sounds.play_from(_mimic.place, "cough", _game, _at.x, 0.7)
	elif what == Part.FALLS:
		_speed = 0.0
	elif what == Part.LANDS:
		_game.sounds.play_from(_mimic.place, "lands", _game, _at.x, 0.8 if _dead else 0.6)


func _ground() -> float:
	return _game.survivor.ground() + Survivor.FEET - roundf(_mimic._level().height_at(_at.x))


## Every frame, after the Mimic has done what it does.
func run(delta: float) -> void:
	if not is_on():
		_prepare()
		return
	if not is_instance_valid(who) or not _mimic.is_shown() or who is not Survivor and not who.is_shown(): # seen by nobody: there is nothing to show
		var then := _then
		stop()
		if then.is_valid():
			then.call()
		return
	if who is Folk and who.does == Soldier.Does.DEAD: # a bullet was faster
		stop()
		return
	_for += delta
	if not _mimic.state in [Mimic.State.GRAB, Mimic.State.HURT] and part < Part.FALLS: # it was driven off
		if _dead:
			_begin(Part.FALLS)
		else:
			let_go()
			if not is_on():
				return
	match part:
		Part.REACHES:
			if _for >= REACHES:
				_begin(Part.RISES if _lies else Part.LIFTS)
		Part.RISES:
			if _for >= RISES:
				_begin(Part.LIFTS)
		Part.LIFTS:
			if _for >= LIFTS:
				_begin(Part.HOLDS)
		Part.SNAPS:
			if _for >= SNAPS:
				_begin(Part.HANGS)
				_swing = 0.2
		Part.HANGS:
			if _for >= HANGS:
				_begin(Part.FALLS)
		Part.FALLS:
			if _dead and who is Folk and _then.is_valid() and Tumble.is_on(): # from here on they fall by themselves
				var then := _then
				laid = who
				held_up = maxf(0.0, _at.y - GRIPS[5].y)
				stop()
				then.call()
				return
			_speed += WEIGHT * delta
			_at.y -= _speed * delta
			if _at.y <= GRIPS[5].y:
				_at.y = GRIPS[5].y
				_begin(Part.LANDS)
		Part.LANDS:
			if _for >= LANDS:
				if _dead:
					_begin(Part.TOPPLES)
				else:
					stop()
					return
		Part.TOPPLES:
			if _for >= TOPPLES:
				_begin(Part.LIES)
		Part.LIES:
			if _for >= LIES and _then.is_valid():
				var then := _then
				_then = Callable()
				laid = who
				if who is Folk: # they fell over backwards
					who.x -= _faces * LIES_BEHIND
				stop()
				then.call()
				return
	if part < Part.FALLS:
		_carry(delta)
	_place_them()
	_show_them()


## The hand goes where the other one is, and then takes them along. It gives way where a wall is behind them.
func _carry(delta: float) -> void:
	var grip := _grip()
	if part == Part.REACHES:
		_mimic.x = move_toward(_mimic.x, _at.x - _mimic.facing * grip.x, MOVES_UP * delta)
		return
	var level := _mimic._level()
	var hand := _mimic.x + _mimic.facing * grip.x
	var room := clampf(hand, level.walk_from, level.walk_to)
	_mimic.x += room - hand
	_at = Vector2(room, grip.y)
	if part == Part.RISES:
		_at = _from.lerp(_at, _risen())
	if part == Part.HOLDS: # they struggle, and it shakes them
		_at += Vector2(sin(_for * 21.0) * 1.2, absf(sin(_for * 13.0)) * -2.0)


func _risen() -> float:
	return smoothstep(0.0, 1.0, _for / RISES)


## Between the pictures of lifting the hand moves on evenly.
func _grip() -> Vector2:
	match part:
		Part.REACHES: return LOW_GRIP if _lies else GRIPS[5]
		Part.RISES: return LOW_GRIP.lerp(GRIPS[5], _risen())
		Part.LIFTS:
			for i in range(1, LIFTING.size()):
				if _for < LIFTING[i][1]:
					return (GRIPS[LIFTING[i - 1][0]] as Vector2).lerp(GRIPS[LIFTING[i][0]], inverse_lerp(LIFTING[i - 1][1], LIFTING[i][1], _for))
			return GRIPS[8]
		Part.HOLDS: return GRIPS[8]
		Part.SNAPS: return (GRIPS[8] as Vector2).lerp(GRIPS[9], minf(_for / 0.07, 1.0))
	return GRIPS[9]


## Which of its own pictures it shows.
func picture() -> int:
	match part:
		Part.RISES: return RISING[mini(int(_for / RISES * RISING.size()), RISING.size() - 1)]
		Part.REACHES: return 0 if _lies else REACHING[mini(int(_for / REACHES * REACHING.size()), REACHING.size() - 1)]
		Part.LIFTS:
			var now := 5
			for one: Array in LIFTING:
				if _for >= one[1] - 0.05:
					now = one[0]
			return now
		Part.HOLDS: return 8
		Part.SNAPS, Part.HANGS: return 9
	var since: float = _for + {Part.LANDS: 0.4, Part.TOPPLES: 0.4 + LANDS, Part.LIES: 0.4 + LANDS + TOPPLES}.get(part, 0.0)
	return LETS_GO[mini(int(since * 9.0), LETS_GO.size() - 1)]


## Whoever it is stays where they are seen, for the ears and eyes of all the others.
func _place_them() -> void:
	if who is Survivor:
		who.world_x = _at.x
		who._x_from = _at.x
	else:
		who.x = _at.x


func _show_them() -> void:
	var shown := part > Part.REACHES or not _lies.is_empty() or _for >= REACHES * CLOSES
	_body.visible = shown
	if who is Survivor:
		who.self_modulate.a = 0.0 if shown else 1.0
	var picture := GrabbedLook.HELD
	var turned := 0.0
	var heels := false
	var faces := _faces
	match part:
		Part.REACHES, Part.RISES:
			if _lies: # they turn round to it on the way up
				var up := _risen() if part == Part.RISES else 0.0
				picture = GrabbedLook.LIMP[0] if up < 0.3 else GrabbedLook.HELD
				faces = _lies.facing if up < 0.7 else _faces
				turned = -PI / 2.0 * (1.0 - up) * _lies.facing * faces
		Part.LIFTS: picture = GrabbedLook.HELD if _for < 0.16 else GrabbedLook.KICKS[int(_for * KICKS_A_SECOND) % 4]
		Part.HOLDS:
			picture = GrabbedLook.KICKS[int(_for * KICKS_A_SECOND) % 4]
			turned = 0.05 * sin(_for * 9.0)
		Part.SNAPS: picture = GrabbedLook.SNAPS
		Part.HANGS:
			picture = GrabbedLook.LIMP[int(_for * 2.5) % 2]
			turned = _swing * exp(-_for * 2.2) * cos(_for * 7.5)
		Part.FALLS: picture = GrabbedLook.LIMP[0] if _dead else GrabbedLook.KICKS[1]
		Part.LANDS:
			picture = GrabbedLook.LANDS[0 if _for < LANDS * 0.45 or not _dead and _for > LANDS * 0.8 else 1]
			heels = true
		Part.TOPPLES, Part.LIES:
			var over := clampf(_for / TOPPLES, 0.0, 1.0) if part == Part.TOPPLES else 1.0
			picture = GrabbedLook.LANDS[1] if over < 0.7 else GrabbedLook.LIMP[0]
			turned = -PI / 2.0 * over * over
			heels = true
	_body.frame = picture
	_body.offset = -(HEELS if heels else GrabbedLook.THROAT)
	_body.scale = Vector2(faces, 1.0)
	_body.rotation = snappedf(turned * faces, Arms.STEP)
	_body.position = Vector2(floorf(_at.x), _ground() - (roundf(_at.y) if not heels else 0.0))
	if heels: # on the ground half of the body's depth lies above the line of the feet
		_body.position.y += (NEARER - 9.0) * absf(turned) / (PI / 2.0)
	_body.z_index = 1
	_body.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER | (PixelRenderer.ACTOR if who is Survivor or _mimic.gap() < 90.0 else 0)
	_body.queue_redraw()


func _draw_blood() -> void:
	if who and _body.texture:
		_body.draw_set_transform(_body.offset)
		Blood.paint(_body, _body.texture, Blood.cell_of(_body), who.stains, false, false)


# --- the pictures of the others ------------------------------------------------------------------------------------------

## While it is in sight, those near it get their pictures made one after the other, so that nothing stops when it takes one.
func _prepare() -> void:
	if not _mimic.is_shown() or _mimic.looks_human():
		return
	if _game.survivor.is_free() and _mimic.gap() < 500.0 and not is_armoured(_game.survivor) and not _look_of(_game.survivor).step():
		return
	for one: Folk in _game.alife.alive():
		if one.place == _mimic.place and absf(one.x - _mimic.x) < 500.0 and not is_armoured(one) and not _look_of(one).step():
			return


func _look_of(one: Object) -> GrabbedLook:
	var key: String
	var wears := {}
	if one is Survivor:
		wears = Wardrobe.worn_in(_game.inventory)
		key = JSON.stringify([wears, Careers.is_woman, Careers.beard])
	else:
		key = Folk.key_of(one.data)
	if not _looks.has(key):
		if _looks.size() >= KEEPS:
			_looks.erase(_looks.keys()[0])
		if one is Survivor:
			_looks[key] = GrabbedLook.make(wears, Careers.is_woman, Careers.beard)
		else:
			var about: Dictionary = one.data
			var build: String = about.get("body", "") if Wardrobe.BUILDS.has(about.get("body", "")) else ""
			var on: Dictionary = about.wears if about.get("wears", {}) else Wardrobe.worn_by(about.career if Careers.ALL.has(about.career) else "unemployed")
			_looks[key] = GrabbedLook.make(on, about.woman, int(about.get("beard", 0)), build)
	return _looks[key]


static func _x_of(one: Object) -> float:
	return one.world_x if one is Survivor else one.x
