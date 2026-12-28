class_name ConvertKill
extends Node2D
## One of the converts kills somebody, and everybody sees it: it pulls their guts out, bites their head off, tears them in two,
## or sits on them and digs. This is the stage for both of them. Who is taken is up to Convert, and what a death means to
## everybody else to Alife. How they move is in KillMoves, how they look in KillFigure, the blood in KillGore and GoreMarks.
##
## Until it is too late, see KillMoves.FATAL, whoever hits the convert saves them. From that moment on they are dead, and their
## body is in Carrion with all that belongs to it. It stays hidden until they lie exactly there, see ShotFall. Where nobody
## looks all of it is over at once, and only what it leaves is there: see `leave_unseen`.
##
## Turned soldiers have pictures of their own. They only bite, and only the other one is drawn here.

## How often each kind is, out of all. One that needs more room than there is counts for nothing.
const ODDS := {"guts": 0.32, "mauls": 0.32, "bites": 0.18, "halves": 0.18}
## The body that is left of these can never get up again.
const FOR_GOOD := ["bites", "halves"]
## Seconds in which both get from where they are to where they belong, and in which somebody who gets free comes down.
const GETS_THERE := 0.34
const DRAGS_THERE := 0.55
const COMES_DOWN := 0.22
## What it costs somebody to have been in its hands and get free.
const HURTS := 0.3
## The survivor: so many seconds after the fatal moment the picture gets dark.
const DARK_AFTER := 1.7
## How bad the convert's picture is: all the time, when it begins, and when it kills them. The last two fade in so many seconds.
const TORN := 0.4
const TORN_FIRST := 1.0
const TORN_MOST := 1.35
const TORN_FOR := 0.9
## All around them the floor has to be as even as this.
const EVEN := 1.0

## Its own, so that it changes nothing about how everything else goes on.
static var _dice := RandomNumberGenerator.new()
static var _last := ""

var kind := ""
var who: Object
var by: Convert
var place := ""
var now := 0.0
## The moves of one figure each: {KillFigure: keys}.
var _acts := {}
var _due := []
var _drips := []
var _it := KillFigure.new()
var _they := KillFigure.new()
var _legs: KillFigure
var _gore: KillGore
var _marks: Array
var _way := 1.0
var _about := {}
## How far each of them still is from where they belong, and in how many seconds they get there.
var _off := {}
var _drags_for := GETS_THERE
var _is_dead := false
var _is_over := false
var _knows_left := false
## Seconds since they got free, or -1.
var _free := -1.0
var _body: Carrion.Remains
var _worst := -10.0
var _game: Game


# --- whether, and which ---------------------------------------------------------------------------------------------------

## Whether there is anything to see, and room for it.
static func can(game: Game, it: Convert, one: Object) -> bool:
	if it is TurnedDaughter or one is Runaway or not it.is_shown() or it.low() > 0.0 or Building.is_duct(it.place):
		return false
	if one is Survivor:
		if one.is_hiding() or one.is_hidden():
			return false
	elif not one is Folk or not one.is_shown() or one.low() > 0.0 and not one.does in [Soldier.Does.SLEEPS, Soldier.Does.DOWN] or one.passing != null or game.mimic.grab.has(one):
		return false
	return it.passing == null and not _fitting(game, it.place, x_of(one), signf(x_of(one) - it.x), it is TurnedSoldier).is_empty()


static func x_of(one: Object) -> float:
	return one.world_x if one is Survivor else one.x


## The kinds for which there is room, by name: how far they have to be dragged for it.
static func _fitting(game: Game, where: String, x: float, way: float, only_bites := false) -> Dictionary:
	var level := game.place_called(where)
	var fits := {}
	if level.low:
		return fits
	way = way if way else 1.0
	var space := level.space_around(x) if level.is_inside_tree() else Vector2(level.walk_from, level.walk_to)
	space = Vector2(maxf(space.x, level.walk_from), minf(space.y, level.walk_to))
	for one: String in ["bites"] if only_bites else KillMoves.KINDS:
		var room := Vector2(KillMoves.ROOM_BEHIND, KillMoves.ROOM[one]) if way > 0.0 else Vector2(KillMoves.ROOM[one], KillMoves.ROOM_BEHIND)
		if space.y - space.x < room.x + room.y:
			continue
		var middle := clampf(x - way * 20.0, space.x + room.x, space.y - room.y)
		if absf(level.height_at(middle - room.x) - level.height_at(middle + room.y)) > EVEN or level.is_on_stairs(middle):
			continue
		fits[one] = middle
	return fits


## By chance, but not the same one twice in a row. Whoever lies there already is dug up where they are, and nobody is dragged far
## if there is another way.
static func pick(fits: Dictionary, x: float, lies: bool) -> String:
	if lies and fits.has("mauls"):
		return "mauls"
	var odds := {}
	for one: String in fits:
		var far := maxf(0.0, absf(fits[one] - x) - 24.0)
		odds[one] = ODDS[one] * (0.25 if one == _last else 1.0) * (1.0 if far < 20.0 else 0.3)
	var roll: float = _dice.randf() * odds.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	for one: String in odds:
		roll -= odds[one]
		if roll <= 0.0:
			_last = one
			return one
	return "guts"


static func can_rise(one: Carrion.Remains) -> bool:
	return not one.look.begins_with(Folk.LOOK) or not Tumble.kind_of(ShotLook.read(one.look).pose) in FOR_GOOD


static func about_of(game: Game, one: Object) -> Dictionary:
	if one is Convert:
		return one.looks()
	if one is Folk:
		return one.data
	return Folk.DATA.merged({wears = Wardrobe.worn_in(game.inventory), woman = Careers.is_woman, beard = Careers.beard}, true)


## So that nothing stops when it begins: one step of what is needed for one that is seen and for the survivor near it, long before
## its face opens, and for all others near it once it is open. Call it now and then.
static func prepare(game: Game) -> void:
	for it: Convert in game.converts.alive():
		if not it.is_shown():
			continue
		if not it is TurnedSoldier and KillFigure.prepare(it.looks()):
			return
		if absf(game.survivor.world_x - it.x) < 600.0 and KillFigure.prepare(about_of(game, game.survivor)):
			return
		if not it.is_open():
			continue
		for one: Folk in game.alife.alive():
			if one.place == it.place and absf(one.x - it.x) < 600.0 and KillFigure.prepare(one.data):
				return


# --- the stage ------------------------------------------------------------------------------------------------------------

func _init(game: Game, it: Convert, one: Object, wanted := "") -> void:
	_game = game
	by = it
	who = one
	place = it.place
	var x := x_of(one)
	_way = signf(x - it.x) if x != it.x else it.facing
	var fits := _fitting(game, place, x, _way, it is TurnedSoldier)
	var lies: bool = one is Folk and one.does in [Soldier.Does.SLEEPS, Soldier.Does.DOWN]
	kind = wanted if fits.has(wanted) else pick(fits, x, lies)
	_about = about_of(game, one)
	var level := game.place_called(place)
	visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER # else nothing in it is solid on the floor
	scale.x = _way
	position = Vector2(roundf(fits.get(kind, x)), level.feet_y - roundf(level.height_at(x)))
	level.add_child(self)
	_marks = game.bullets.scars.new_gore(place)
	_gore = KillGore.new(level, _marks[0], _dice)
	_gore.soaked = game.bullets.scars.soaked
	add_child(_they)
	add_child(_it)
	add_child(_gore)
	_gore.settle()
	_it.dress(by.looks() if not it is TurnedSoldier else _about, not it is TurnedSoldier)
	_it.bloody = mini(4, by.stains.size())
	_it.visible = not it is TurnedSoldier
	_they.dress(_about, false)
	_they.side = -1.0
	var bed := 0.0
	if lies:
		var in_bed := InBed.of(game, place, x) if one.does == Soldier.Does.SLEEPS else {}
		bed = maxf(0.0, position.y - in_bed.at.y - 12.0) if in_bed else 0.0
	var moves := KillMoves.of(kind, lies, bed)
	for each: String in moves:
		moves[each] = KillMoves.full(moves[each])
	_acts = {_it: moves.it, _they: moves.they}
	if moves.has("legs"):
		_acts.legs = moves.legs
	if not lies: # until it has them they look where they looked
		var facing: float = one.facing if one.facing else -_way
		_they.side = facing * _way
	now = KillMoves.LYING_FROM if lies else 0.0
	_off = {_it: _to_stage(it.x) - _x_in(_it), _they: _to_stage(x) - _x_in(_they)}
	_drags_for = GETS_THERE if absf(_off[_they]) < 40.0 else DRAGS_THERE
	call("_" + kind)
	_at(KillMoves.FATAL[kind], _dies)
	_due.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_worst = -10.0
	_show(0.0)


func _to_stage(x: float) -> float:
	return (x - position.x) * _way


func _from_stage(x: float) -> float:
	return position.x + x * _way


func _x_in(one: KillFigure) -> float:
	var between := KillMoves.at(_acts[one], now)
	return lerpf(between[0].x, between[1].x, between[2])


## What will be left of them is made meanwhile, bit by bit. They come to lie exactly as it does.
func _makes_left() -> void:
	if not _knows_left and KillFigure.make_left(_about, kind):
		_knows_left = true
		var left := KillFigure.left_of(_about, kind)
		_they.nearer = _low_for(left.picture.get_height()) - left.below
	elif _knows_left and _acts.has("legs"):
		KillFigure.make_left(_about, "legs")


## The line on which a body of that height lies, below that of the feet: see Corpse.lie_down.
func _low_for(tall: float) -> float:
	var level := get_parent() as Level
	return minf(clampf(tall - Corpse.COVERS, Corpse.NEARER.x, Corpse.NEARER.y), level.floor_bottom - 3.0 - level.feet_y)


# --- what others ask --------------------------------------------------------------------------------------------------------

func is_drawing(one: Object) -> bool:
	return not _is_over and (one == who and not _is_dead or one == by and _it.visible)


## Where a light on the shoulder of whoever it kills is now, and which way it shines: [spot, way], or [] if that is not them.
func light_at(one: Object) -> Array:
	if _is_over or one != who:
		return []
	var from := transform * _they.at("chest")
	return [from, from.direction_to(transform * _they.at("chest", Vector2(10, 0)))]


## Too late for them.
func is_deadly() -> bool:
	return _is_dead


func is_over() -> bool:
	return _is_over


## The middle of its face, in the room.
func face_at() -> Vector2:
	return _it.face_now()


## How bad its picture is right now. The glitch itself never jumps faster than 3 times a second, see mimic.gdshader.
func torn() -> float:
	var first := TORN_FIRST * (1.0 - smoothstep(0.1, 0.1 + TORN_FOR, now))
	var worst := TORN_MOST * (1.0 - smoothstep(0.1, 0.1 + TORN_FOR, now - _worst)) if now >= _worst and _worst >= 0.0 else 0.0
	return maxf(TORN + 0.15 * sin(now * 2.1), maxf(first, worst))


# --- every frame -----------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	if _is_over:
		return
	if not is_instance_valid(by) or not _is_dead and not is_instance_valid(who) or place != _game.shown_place() or get_parent() == null:
		_ends_at_once()
		return
	if _free >= 0.0:
		_free += delta
		if _free >= COMES_DOWN:
			_lets_go()
			return
	elif not _is_dead and not _still_holds():
		_free = 0.0
		_it.visible = false
		_due.clear()
		_drips.clear()
	now += delta
	_makes_left()
	while _due and _due[0][0] <= now:
		_due.pop_front()[1].call()
	for drip: Array in _drips:
		if now < drip[1] and _dice.randf() < drip[2] * delta * 30.0:
			_gore.spray(drip[0].call(), drip[3], 1, 0.6)
	if _is_dead and _it.visible and not by.does == Convert.Does.KILLS: # shot, or it has something else to do
		_it.visible = false
		for one: Dictionary in _gore.ropes:
			one.to = Callable()
	_show(delta)
	_gore.live(delta)
	if now >= KillMoves.LASTS[kind]:
		_ends()


## A bullet or a bottle was faster, or somebody else has killed one of them.
func _still_holds() -> bool:
	if by.does != Convert.Does.KILLS:
		return false
	return who is Survivor or who.does == Soldier.Does.HELD


func _show(delta: float) -> void:
	if now > 0.18 and _free < 0.0:
		_they.side = -1.0
	for turn in 2: # each holds on to the other
		for one: KillFigure in [_they, _it, _legs]:
			if one and (one != _they or not _body_is_shown()):
				_act(one)
	if _free < 0.0 and _it.visible:
		_it.disturb(torn(), delta)
	if not _is_dead or is_instance_valid(who) and who is Survivor:
		_tells_where()


## Both stay where they are seen, for the ears and eyes of all the others.
func _tells_where() -> void:
	var x := _from_stage(_they.position.x)
	if who is Survivor:
		who.world_x = x
		who._x_from = x
		who.self_modulate.a = 0.0
	else:
		who.x = x
	if by.does == Convert.Does.KILLS:
		by.x = _from_stage(_it.position.x)
		by.facing = _way


func _act(one: KillFigure) -> void:
	var between := KillMoves.at(_acts[one], now)
	var a: Dictionary = between[0]
	var b: Dictionary = between[1]
	var part: float = between[2]
	var pose := []
	for i in 9:
		pose.append(lerpf(a.p[i], b.p[i], part))
	var shakes := lerpf(a.shakes, b.shakes, part)
	pose[Doll.TRUNK] += shakes * sin(now * 19.0)
	pose[Doll.HEAD] += shakes * sin(now * 19.0 - 0.8) * 1.3
	var up := lerpf(a.up, b.up, part)
	var x := lerpf(a.x, b.x, part)
	var hands := [a.n.lerp(b.n, part), a.f.lerp(b.f, part)]
	if _free >= 0.0 and one == _they: # down on their own feet
		var down := clampf(_free / COMES_DOWN, 0.0, 1.0)
		up *= 1.0 - down * down
		for i in 9:
			pose[i] *= 1.0 - down
		hands = [hands[0].lerp(Vector2(3, 31), down), hands[1].lerp(Vector2(7, 30), down)]
	var pins := []
	var turns := []
	for hand: String in ["n", "f"]:
		var from: Array = a["p" + hand]
		var to: Array = b["p" + hand]
		var on: Array = to if to else from
		pins.append([_spot(on), lerpf(float(not from.is_empty()), float(not to.is_empty()), part)] if on and _free < 0.0 else [])
		turns.append(lerpf(a[hand + "t"], b[hand + "t"], part) if not is_nan(a[hand + "t"]) and not is_nan(b[hand + "t"]) else NAN)
	one.maw = lerpf(a.maw, b.maw, part)
	one.bulge = lerpf(a.bulge, b.bulge, part)
	one.gutted = maxf(one.gutted, lerpf(a.gutted, b.gutted, part))
	var docks := lerpf(a.dock, b.dock, part)
	if docks > 0.0: # the mouth over the head of the other
		x = lerpf(x, _they.at("face").x - 9.0 - (one.at("mouth").x - one.position.x), docks)
	x += _off.get(one, 0.0) * (1.0 - smoothstep(0.0, _drags_for, now))
	one.pose_as(pose, x, up + absf(shakes) * 0.25 * absf(sin(now * 13.0)), hands, pins, turns)


func _spot(on: Array) -> Vector2:
	return (_it if on[0] == "it" else _they).at(on[1], on[2])


# --- how it ends ------------------------------------------------------------------------------------------------------------

## Nothing can save them any more.
func _dies() -> void:
	if _is_dead or _free >= 0.0:
		return
	_worst = now
	_is_dead = true
	by.finishes_off(who)


## Called by ShotFall for whoever it kills: their body, where and how they come to lie in the end.
func leave_body() -> Carrion.Remains:
	var left := KillFigure.left_of(_about, kind)
	var last: Dictionary = _acts[_they][-1]
	_body = _leaves(_game, who, place, _from_stage(last.x - left.middle), kind, -_way)
	_body.picture.visible = false
	return _body


static func _leaves(game: Game, one: Folk, where: String, x: float, how: String, facing: float) -> Carrion.Remains:
	var body := game.carrion.leave(where, x, ShotLook.key_of(one.data, how), "folk:" + one.data.id)
	(body.picture as Sprite2D).flip_h = facing < 0.0
	return body


func _body_is_shown() -> bool:
	return _body != null and is_instance_valid(_body.picture) and _body.picture.visible


## They lie there. The convert goes on with whatever it does next.
func _ends() -> void:
	if _is_over:
		return
	_is_over = true
	_gore.stays()
	if _acts.has("legs"):
		_lay_legs(_game, _marks, _about, _from_stage(_acts.legs[-1].x), _way)
	_shows_body()
	if is_instance_valid(by) and by.does == Convert.Does.KILLS and by.kill == self:
		by.is_done_killing()
	_goes()


func _shows_body() -> void:
	if _body and is_instance_valid(_body.picture):
		_body.picture.visible = true
	elif is_instance_valid(who) and who is Survivor:
		who.self_modulate.a = 1.0


static func _lay_legs(game: Game, marks: Array, about: Dictionary, stands_at: float, way: float) -> void:
	var left := KillFigure.left_of(about, "legs")
	var level := (marks[1] as Node).get_parent() as Level
	var low := minf(level.feet_y + clampf(left.picture.get_height() - Corpse.COVERS, Corpse.NEARER.x, Corpse.NEARER.y), level.floor_bottom - 3.0) - roundf(level.height_at(stands_at))
	marks[1].of[GoreMarks.LEGS] = [ShotLook.key_of(about, "legs"), roundf(stands_at - way * left.middle), way > 0.0, low]
	marks[1].show_legs()


## Nobody looks any more. What had to come has come.
func _ends_at_once() -> void:
	if _is_over:
		return
	if is_instance_valid(by) and is_instance_valid(who) and not _is_dead and _free < 0.0 and _still_holds():
		_is_dead = true
		by.finishes_off(who)
	elif not _is_dead:
		_lets_go()
		return
	_ends()


## Somebody made it let go in time. They bleed, and will not forget it.
func _lets_go() -> void:
	_is_over = true
	_gore.stays()
	if not is_instance_valid(who):
		pass
	elif who is Survivor:
		who.self_modulate.a = 1.0
		who.let_go()
		_game.body.hurt("torso", "cut")
	elif who.does == Soldier.Does.HELD:
		var one := who as Folk
		one.memory.was_held = true
		one.mind.trauma.was_held(place)
		_game.event_log.hurt(one, "convert", by)
		one.needs.levels.health -= HURTS
		one.needs.wound(HURTS)
		one.start(Soldier.Does.STANDS)
		one.be_struck(_from_stage(_to_stage(one.x) - 30.0), 2)
		if one.needs.levels.health < Folk.FALLS_AT:
			one.bring_down()
	_goes()


func _goes() -> void:
	_game.converts.kills.erase(self)
	if is_instance_valid(by) and by.kill == self:
		by.kill = null
	queue_free()


## Another game is loaded: nothing comes of it.
func drop() -> void:
	_is_over = true
	if is_instance_valid(who) and who is Survivor:
		who.self_modulate.a = 1.0
	_goes()


## The place is left behind in the middle of it.
func _exit_tree() -> void:
	if not _is_over and not is_queued_for_deletion():
		_ends_at_once.call_deferred()


## In the dark of some hall that nobody sees: only what one finds there later.
static func leave_unseen(game: Game, one: Folk, it: Convert) -> Carrion.Remains:
	var way := signf(one.x - it.x) if one.x != it.x else 1.0
	var fits := _fitting(game, one.place, one.x, way)
	if fits.is_empty() or one.low() > 0.0 and not one.does in [Soldier.Does.SLEEPS, Soldier.Does.DOWN]:
		return null
	var how := pick(fits, one.x, one.does in [Soldier.Does.SLEEPS, Soldier.Does.DOWN])
	var left := KillFigure.left_of(one.data, how)
	var moves := KillMoves.of(how)
	var middle: float = fits[how]
	var lies: float = middle + way * (moves.they[-1].x - left.middle)
	var body := _leaves(game, one, one.place, lies, how, -way)
	var level := game.place_called(one.place)
	var marks := game.bullets.scars.new_gore(one.place)
	var of: Array = marks[0].of
	var ground := level.feet_y - level.height_at(middle)
	for i in 240:
		var on_wall := i % 4 == 0 and not level.outdoors
		var at := Vector2(lies + _dice.randfn(0.0, 62.0), ground - _dice.randf_range(30.0, 150.0) if on_wall else clampf(ground + _dice.randfn(6.0, 8.0), level.floor_top + 3.0, level.floor_bottom - 3.0)).round()
		if at.x < level.walk_from or at.x > level.walk_to or on_wall and (at.y > level.floor_top or at.y < level.ceiling + 4.0 or Scars._is_glass(level, at)):
			continue
		of[GoreMarks.SPECKS].append([at.x, at.y, _dice.randi_range(1, 4), 1, _dice.randi_range(1, 2)])
		game.bullets.scars.soaked.hit_by(level, at, Vector2(of[GoreMarks.SPECKS][-1][2], 1), of[GoreMarks.SPECKS][-1][4], not on_wall)
		if on_wall and _dice.randf() < 0.25:
			var long := minf(_dice.randf_range(6.0, 46.0), level.floor_top - at.y)
			of[GoreMarks.RUNS].append([at.x, at.y, long, long, 1 + _dice.randi() % 2])
	of[GoreMarks.POOLS].append([roundf(lies), roundf(ground + 8.0), 36.0, 0.0, 36.0])
	game.bullets.scars.soaked.pool(level, roundf(lies), roundf(ground + 8.0), 0.0, 36.0)
	if how == "halves":
		_lay_legs(game, marks, one.data, middle + way * moves.legs[-1].x, way)
	if how == "bites":
		of[GoreMarks.SKULL].append(Vector2(clampf(middle - way * 14.0, level.walk_from, level.walk_to), ground + 2.0))
	if how in ["guts", "halves"]:
		for piece: Vector2 in [Vector2(6.0, 30), Vector2(24.0, 24), Vector2(14.0, 20)]: # where, and how long
			of[GoreMarks.GUTS].append(Transform2D(0.0, Vector2(middle + way * piece.x, ground)) * KillGore.coil(int(piece.y), 4.0, _dice))
	for shown: GoreMarks in marks:
		shown.changed()
	game.bullets.scars.died(one.place, lies, way, true, false)
	return body


# --- what happens when -------------------------------------------------------------------------------------------------------

func _at(t: float, what: Callable) -> void:
	if t >= now:
		_due.append([t, what])


func _sound(called: String, loud := 1.0) -> void:
	_game.sounds.play_from(place, called, _game, position.x, loud)


func _wall(what: String, x: float, way: float) -> void:
	_game.bullets.scars._stain(place, what, _from_stage(x), way * _way)


## In beats, like a heart, twice a second at most.
func _fountain(from: Callable, start: float, beats: int, way: Vector2, much := 16) -> void:
	for i in beats:
		for k in 4:
			_at(start + i * 0.5 + k * 0.035, func() -> void: _gore.spray(from.call(), way * (1.0 - 0.13 * i), maxi(2, int(much * (1.0 - 0.14 * i)) / 2), 0.22))


## Somebody falls into all of that.
func _lands(at_x: float, loud := 1.0) -> void:
	_sound("lands", loud)
	_gore.ring(at_x, int(46 * loud))


## The hand goes in below the ribs, lifts them, and comes out with everything.
func _guts() -> void:
	var belly := func() -> Vector2: return _they.at("belly", Vector2(-2, 0))
	var claw := func() -> Vector2: return _it.at("hand", Vector2.ZERO) + Vector2(8, -4)
	_at(0.05, _sound.bind("tears_1"))
	_at(0.38, func() -> void:
		_sound("flesh_hit")
		_sound("squelch_0")
		_they.stain(3)
		_it.stain(2)
		_gore.spray(belly.call(), Vector2(-60, -30), 30, 1.0)
		_gore.spray(_they.at("back"), Vector2(170, -70), 44, 0.45) # out at the back
		_wall("hit", 60.0, 1.0))
	_drips.append([belly, 1.6, 1.0, Vector2(-14, 50)])
	_at(0.8, func() -> void: _gore.pool(26.0, 7.0, 20.0))
	_at(1.0, _sound.bind("bones", 0.8))
	_at(1.52, func() -> void:
		_sound("tears_2")
		_sound("squelch_1")
		_sound("flesh_breaks")
		_gore.rope(belly, claw, 92.0, 24)
		_gore.rope(belly, claw, 124.0, 30)
		_gore.rope(belly, Callable(), 84.0, 22)
		_they.stain(5)
		_it.stain(5)
		_gore.spray(belly.call(), Vector2(-160, -120), 90, 0.9)
		_gore.spray(belly.call(), Vector2(60, -200), 34, 0.8)
		_wall("torn", -24.0, -1.0))
	_drips.append([belly, 3.9, 0.9, Vector2(-20, 40)])
	_at(1.7, func() -> void: _gore.rope(belly, Callable(), 66.0, 18))
	_at(1.8, func() -> void: _gore.pool(8.0, 13.0, 44.0))
	_at(2.95, func() -> void: _gore.ring(29.0, 26, 90.0)) # on their knees in it
	for i in 3:
		_at(3.1 + i * 0.3, func() -> void:
			_sound("squelch_%d" % (i % 2), 0.7)
			_it.stain(1)
			_gore.spray(_it.at("mouth"), Vector2(30, 40), 10, 1.4))
	_at(3.95, func() -> void:
		_they.stain(9)
		_lands(20.0)
		_gore.pool(44.0, 9.0, 34.0))
	_at(4.05, func() -> void:
		_gore.ropes[0].to = Callable()
		_gore.ropes[1].to = Callable())


## The face closes over their whole head, and does not give it back.
func _bites() -> void:
	var neck := func() -> Vector2: return _they.at("neck")
	_at(0.05, _sound.bind("tears_1"))
	_at(0.86, func() -> void:
		_sound("crunch")
		_sound("flesh_hit")
		_they.stain(3)
		_it.stain(2)
		_gore.spray(neck.call(), Vector2(70, 60), 30, 1.3))
	_drips.append([neck, 1.8, 1.0, Vector2(20, 40)])
	_at(1.0, func() -> void: _gore.pool(20.0, 8.0, 18.0))
	_at(1.2, _they.stain.bind(4))
	_at(1.35, func() -> void:
		_sound("squelch_0")
		_gore.spray(neck.call(), Vector2(120, -50), 24, 0.9))
	_at(1.84, func() -> void:
		_they.has_head = false
		_sound("bones")
		_sound("tears_2")
		_sound("flesh_breaks")
		_it.stain(6)
		_they.stain(7)
		_wall("torn", 34.0, 1.0)
		_gore.spray(neck.call(), Vector2(-60, -190), 80, 1.1))
	_fountain(neck, 1.95, 4, Vector2(30, -270), 34)
	_at(2.75, func() -> void: _gore.ring(24.0, 26, 90.0))
	_at(3.55, func() -> void:
		_lands(60.0)
		_gore.pool(82.0, 24.0, 44.0))
	_at(3.12, func() -> void:
		_sound("squelch_1")
		if _it.visible or by is TurnedSoldier:
			_gore.skull = [_it.at("mouth"), Vector2(46, -40)]
			_gore.spray(_it.at("mouth"), Vector2(90, 0), 24, 0.6))


## Over its head, and apart.
func _halves() -> void:
	var waist := func() -> Vector2: return _they.at("hips", Vector2(0, -2))
	_at(0.05, _sound.bind("tears_1"))
	_at(0.95, _sound.bind("bones", 0.8))
	_at(1.0, func() -> void:
		_they.stain(5)
		_gore.spray(waist.call(), Vector2(0, 80), 20, 1.6))
	_drips.append([waist, 1.5, 1.0, Vector2(0, 40)])
	_at(1.48, func() -> void:
		_legs = KillFigure.new()
		_legs.side = -1.0
		add_child(_legs)
		move_child(_legs, 0)
		_legs.dress(_about, false)
		_legs.half = "lower"
		_legs.stain(KillFigure.STAINS.size())
		var left := KillFigure.left_of(_about, "legs")
		_legs.nearer = _low_for(left.picture.get_height()) - left.below
		_they.half = "upper"
		_they.stain(9)
		_acts[_legs] = _acts.legs
		_sound("tears_2")
		_sound("bones")
		_sound("flesh_breaks")
		_it.stain(9)
		_wall("torn", 30.0, 1.0)
		_wall("hit", -20.0, -1.0)
		_gore.spray(waist.call(), Vector2(0, 90), 80, 3.0)
		_gore.spray(waist.call(), Vector2(0, -140), 60, 1.5)
		var below := func() -> Vector2: return _legs.at("hips", Vector2(-7, -2))
		_gore.rope(func() -> Vector2: return _they.at("hips", Vector2(5, -2)), below, 128.0, 34)
		_gore.rope(waist, Callable(), 26.0, 8)
		_gore.rope(func() -> Vector2: return _they.at("hips", Vector2(-6, -2)), Callable(), 40.0, 11)
		_drips.append([waist, 2.7, 1.0, Vector2(0, 50)])
		_drips.append([waist, 2.7, 1.0, Vector2(20, 30)])
		_fountain(below, 1.7, 3, Vector2(10, -150), 22))
	_at(2.0, func() -> void:
		_sound("squelch_1")
		_gore.pool(12.0, 16.0, 40.0))
	_at(2.5, func() -> void: _gore.ropes[0].to = Callable())
	_at(2.9, func() -> void:
		_lands(74.0)
		_gore.spray(waist.call(), Vector2(-70, -70), 40, 1.1)
		_gore.pool(66.0, 18.0, 38.0))
	_at(3.35, _lands.bind(6.0, 0.7))


## On top of them, with both claws, long after they stopped moving.
func _mauls() -> void:
	var hole := func() -> Vector2: return _they.at("ribs", Vector2(2, 0))
	_at(0.05, _sound.bind("tears_1"))
	_at(0.62, _sound.bind("lands"))
	for i in 6:
		var t := 0.95 + 0.3 * i
		_at(t, func() -> void:
			_sound(["squelch_0", "squelch_1", "tears_0"][i % 3], 0.8)
			_sound("flesh_hit" if i < 5 else "flesh_breaks", 0.8)
			_they.stain(2 if i < 5 else 4)
			_they.gutted = (i + 1) / 6.0
			_it.stain(1)
			if i % 2 == 1:
				_wall("torn" if i == 3 else "hit", 20.0 - 10.0 * i, -1.0)
			_gore.spray(hole.call(), Vector2(-70, -200), 24 + 4 * i, 0.6)
			_gore.ring(40.0, 8 + 2 * i, 110.0))
		_at(t + 0.15, func() -> void: _gore.spray(_it.at("hand"), Vector2(-90, -170), 14, 0.5)) # off the claw as it comes up
	_at(1.3, func() -> void: _gore.pool(66.0, 13.0, 50.0))
	_at(2.4, func() -> void: _gore.pool(24.0, 10.0, 30.0))
	_at(3.2, _sound.bind("crunch"))
	_drips.append([hole, 3.8, 1.0, Vector2(0, -110)])
	_at(3.84, func() -> void:
		_sound("tears_2")
		_it.stain(5)
		var mouth := func() -> Vector2: return _it.at("mouth", Vector2(12, 4))
		_gore.rope(hole, mouth, 52.0, 16)
		_gore.rope(mouth, Callable(), 22.0, 8)
		_gore.rope(hole, Callable(), 100.0, 26)
		_gore.rope(hole, Callable(), 76.0, 20)
		_gore.spray(hole.call(), Vector2(-40, -230), 70, 0.8))
	_at(4.5, func() -> void: _gore.ropes[0].from = Callable())
	_at(4.7, _sound.bind("squelch_1", 0.7))
	_at(5.3, func() -> void:
		for one: Dictionary in _gore.ropes:
			one.to = Callable()
			one.from = Callable())
