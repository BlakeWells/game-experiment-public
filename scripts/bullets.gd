class_name Bullets
extends Node2D
## Every shot in the building is a bullet that flies, whoever fired it and wherever, seen or not. It goes where the barrel
## pointed, a little off, and stops at the first thing in its way: whoever stands there, a shut door, a wall. What it hits
## besides people stays that way, see Scars.
##
## The rooms are flat, but bullets are not: each one also drifts towards the back wall or towards the viewer. Those that
## miss end up in the wall behind, so most misses can be seen.

## By kind of gun: pixels a second, what one bullet takes from the survivor and from anybody else, and how far off it goes:
## so many pixels in any case, and so many more for each pixel of the way. With a `cone` they are pellets of one shot, which is
## off as a whole, and each of them goes up to so much to any side of that. `beats_it`: so many shots that hit with all their
## pellets make the monster run for its nest, on the first day and once it is grown up. Without it Mimic.SHOT_OF_MEN counts.
## `scares`: how much each bullet of the survivor counts until the Mimic runs from them for a while, see Mimic.SHOTS_ENOUGH.
const GUNS := {
	"mp5": {speed = 3400.0, takes = 0.13, hurts = 0.1, off = Vector2(24.0, 0.055), between = 0.07, scares = 0.6, sounds = 0.75},
	"p12_hers": {speed = 3000.0, takes = 0.2, hurts = 0.16, off = Vector2(22.0, 0.065), between = 0.11},
	"handgun": {speed = 3000.0, takes = 0.2, hurts = 0.3, off = Vector2(24.0, 0.075), between = 0.0},
	"shotgun": {speed = 2800.0, takes = 0.07, hurts = 0.09, off = Vector2(18.0, 0.05), between = 0.0, cone = 0.08, beats_it = Vector2(8.0, 10.0), pellets = 8, scares = 0.25, sounds = 1.0},
	"p12": {speed = 3000.0, takes = 0.24, hurts = 0.3, off = Vector2.ZERO, between = 0.0},
}
## One of the monsters that is so near to whoever fires has the barrel in its body: nobody misses that. Up to CLOSE one aims better
## than from afar.
const CONTACT := 40.0
const CLOSE := 80.0
## How deep a body is and how wide, to each side, and how tall: on their feet, on one knee, on the ground.
const DEEP := {"person": 13.0, "mimic": 16.0}
const WIDE := 10.0
const TALL := {"stands": 124.0, "kneels": 88.0, "lies": 30.0, "survivor_low": 72.0, "mimic": 150.0, "mimic_low": 60.0}
## Where one aims at, as a part of that.
const AIMS_AT := 0.62
## The back wall is so far behind the people, and the picture ends so far in front of them.
const WALL := 46.0
const FRONT := 70.0
const FARTHEST := 1500.0
## A bullet for a lock may go so far beside it.
const NEAR_LOCK := 4.0
## How far to the side of the mouse the survivor hits the wall, for each pixel of the way there.
const SIDEWAYS := 0.02
## One that comes in flatter than this can glance off the floor or the ceiling, and off anything of steel. It has so much of its
## force left, and is in the wall behind after so many pixels. Pellets are too light for that.
const FLAT_ENOUGH := 0.42
const GLANCES := 0.55
const GLANCES_LEAVE := 0.45
const GLANCES_FOR := Vector2(50.0, 190.0)
## What a door of wood leaves of one that goes through it.
const WOOD_LEAVES := 0.6
## A wooden door takes so many bullets for every kick that it would take.
const DOOR_TAKES := 6
## How loud it is when one goes into somebody, unless its gun has `sounds`.
const HIT_LOUD := 0.9
## Seconds that a streak stays in the air.
const FADES := 0.05
const STREAK := 26.0

signal landed(what: Object, place: String, at: Vector2, by: Object)

## In the air: {place, at, from, way, deep, drifts, gun, by, waits, far, meant, force, through}. `meant` is whoever it is for, or null,
## see LineOfFire. `force` is what is left of it, from 0 to 1, and `through` the doors that it has gone through.
var flying: Array[Dictionary] = []
var scars: Scars
var line: LineOfFire
## For tests and for the console.
var fired := 0
var went_home := 0
var _streaks: Array = []
var _game: Game


func setup(game: Game) -> void:
	_game = game
	scars = Scars.new(game)
	line = LineOfFire.new(game)
	visibility_layer = PixelRenderer.ART
	z_index = 3


## Somebody fires `many` bullets at somebody or something. `steady` below 1 is somebody who aims badly.
func fire_at(by: Object, place: String, from: Vector2, target: Object, gun: String, many := 1, steady := 1.0) -> void:
	var body := body_of(target)
	if body.has_area():
		_game.event_log.clash(by, target)
		var to := Vector2(body.get_center().x, body.end.y - body.size.y * AIMS_AT)
		if target is Parasite: # how well they aim makes no difference: either it is out of the way in time, or it is not
			fire(by, place, from, to, gun, many, steady, true, target, target.is_shot_at())
			return
		fire(by, place, from, to, gun, many, steady, false, target)


## The same towards any spot. With `exact` it goes precisely there, for whoever has worked out for himself how far off he is.
## With `lands` it is in the wall behind after so many pixels, else such a one flies on until something is in its way.
func fire(by: Object, place: String, from: Vector2, to: Vector2, gun: String, many := 1, steady := 1.0, exact := false, meant: Object = null, sure := false, lands := 0.0) -> void:
	var salvo := fired
	var data: Dictionary = GUNS[gun]
	var gap := maxf(1.0, absf(to.x - _x_of(by, from.x)))
	var way := to.x - _x_of(by, from.x) # not from the end of the barrel: who stands beside that would be shot at backwards
	var side := signf(way) if way != 0.0 else (signf(from.x - _x_of(by, from.x)) if from.x != _x_of(by, from.x) else 1.0)
	var cone: float = data.get("cone", 0.0)
	var off: float = 0.0 if exact else (data.off.x * minf(1.0, gap / CLOSE) + data.off.y * gap) / maxf(0.05, steady)
	var shot := Vector2(randfn(0.0, off), randfn(0.0, off * 0.6)) # one for all pellets
	for i in many:
		var goes := Vector2(randfn(0.0, off), randfn(0.0, off * 0.6)) if cone == 0.0 else shot + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * cone * gap
		var ends := to + Vector2(0.0, goes.y)
		var slope := (ends.y - from.y) / (maxf(1.0, absf(to.x - from.x)) if exact else gap)
		# It counts from the one who fires, or nothing that is nearer than the end of the barrel could be hit.
		flying.append({place = place, at = _starts(by, from, slope) if exact else Vector2(_x_of(by, from.x), from.y), from = from, way = Vector2(side, slope), deep = 0.0, drifts = goes.x / gap + (WALL / lands if lands > 0.0 else 0.0), gun = gun, by = by, waits = i * data.between, far = 0.0, meant = meant, sure = sure, salvo = salvo, force = 1.0, through = []})
		fired += 1
	if not by is Survivor: # those are seen to fall, see Pistol
		scars.casing(place, from.x, side, many if cone == 0.0 else 1)
	if is_silenced(by):
		_game.alife.noise(place, from.x, Guns.SILENCED_LOUD, by)
	else:
		_game.alife.noise(place, from.x, Alife.SHOT_LOUD, by, true)


func is_silenced(by: Object) -> bool:
	return by.is_silenced() if by is Folk else by is Survivor and _game.pistol.is_silenced()


## How far away the wall is that the survivor hits who aims past everybody at the spot `to`. 0 when something is in the way: then it
## goes straight on. A spot on the floor counts as well.
func lands_behind(by: Object, place: String, from: Vector2, to: Vector2) -> float:
	var level := _game.place_called(place)
	var gap := absf(to.x - from.x)
	if level.outdoors or to.y <= level.ceiling:
		return 0.0
	var way := Vector2(signf(to.x - from.x), (to.y - from.y) / gap)
	var hit := _first_in_way({place = place, at = _starts(by, from, way.y), from = from, way = way, deep = 0.0, drifts = 0.0, by = by, far = 0.0, meant = null}, FARTHEST)
	if hit and (hit[1] is Object and not hit[1] is SideDoor or hit[0] < absf(to.x - _x_of(by, from.x))):
		return 0.0
	return maxf(12.0, absf(to.x - _x_of(by, from.x)) + randfn(0.0, gap * SIDEWAYS))


## Beside whoever fires, on the line that goes through the end of the barrel.
static func _starts(by: Object, from: Vector2, slope: float) -> Vector2:
	var x := _x_of(by, from.x)
	return Vector2(x, from.y - slope * absf(from.x - x))


static func _x_of(who: Object, otherwise: float) -> float:
	return who.world_x if who is Survivor else (who.x if who is Person else otherwise)


## What one bullet from there would go into, or null: somebody, a door, or the name of a part of the room.
func first_in_line(by: Object, place: String, from: Vector2, way: Vector2, meant: Object = null) -> Variant:
	var hit := _first_in_way({place = place, at = _starts(by, from, way.y), from = from, way = way, deep = 0.0, drifts = 0.0, by = by, far = 0.0, meant = meant}, FARTHEST)
	return hit[1] if hit else null


## How tall somebody is right now and where, in the picture of their place. Nothing for whoever cannot be hit.
func body_of(who: Object) -> Rect2:
	var x := 0.0
	var tall := 0.0
	var place := ""
	if who is Survivor:
		if who.is_hidden():
			return Rect2()
		x = who.world_x
		place = _game.level.scene_file_path
		tall = TALL.survivor_low if who.crouching else TALL.stands
	elif who is Mimic:
		if who.state == Mimic.State.AWAY:
			return Rect2()
		x = who.x
		place = who.place
		tall = TALL.mimic_low if who.low() > 0.5 or who.state in [Mimic.State.CRAWL, Mimic.State.SLEEP, Mimic.State.FEED] or Building.is_duct(place) else TALL.mimic
	elif who is Person:
		if not who.is_out():
			return Rect2()
		x = who.x
		place = who.place
		tall = TALL.stands
		if who is Soldier:
			if who.does in [Soldier.Does.DOWN, Soldier.Does.SLEEPS, Soldier.Does.FALLS] or _game.parasites.is_down(who):
				tall = TALL.lies
			elif who.kneels or who.low() > 0.5:
				tall = TALL.kneels
	elif who is Parasite:
		if not who.can_be_hit():
			return Rect2()
		return Rect2(who.x + who._bent - Parasite.BIG.x / 2.0, feet_at(who.place, who.x) - who.high - Parasite.BIG.y, Parasite.BIG.x, Parasite.BIG.y)
	elif who is Cocoon:
		return who.box() if who.can_be_hit() else Rect2()
	else:
		return Rect2()
	var feet := feet_at(place, x)
	return Rect2(x - WIDE, feet - tall, WIDE * 2.0, tall)


func feet_at(place: String, x: float) -> float:
	return Stash.FLOOR - (_game.place_called(place).height_at(x) if _game.is_loaded(place) else 0.0)


## Everybody who can be hit there.
func who_is_in(place: String) -> Array:
	var here := []
	here.append_array(_game.parasites.alive().filter(func(one: Parasite) -> bool: return one.place == place)) # before whoever they sit on
	here.append_array(_game.parasites.cocoons.filter(func(one: Cocoon) -> bool: return one.place == place))
	if _game.level.scene_file_path == place and not _game._dying and not _game.is_between_places():
		here.append(_game.survivor)
	if _game.mimic.place == place and not _game.mimic.is_out_of_reach():
		here.append(_game.mimic)
	for one: Person in _game.squad.everybody() + _game.squad.guests.all + _game.converts.alive() + _game.alife.alive():
		if one.place == place:
			here.append(one)
	return here.filter(func(one: Object) -> bool: return body_of(one).has_area())


## All of them a little further. Also in places that nobody sees.
func update(delta: float) -> void:
	for one: Dictionary in flying.duplicate():
		one.waits -= delta
		if one.waits <= 0.0:
			_fly(one, minf(delta, -one.waits))
	for streak: Array in _streaks:
		streak[2] -= delta
	_streaks = _streaks.filter(func(streak: Array) -> bool: return streak[2] > 0.0)
	queue_redraw()


## Seconds that this has been going on.
var now := 0.0

func _process(delta: float) -> void:
	now += delta
	scars.update(delta)


func _fly(bullet: Dictionary, delta: float) -> void:
	var step: float = GUNS[bullet.gun].speed * delta
	var from: Vector2 = bullet.at
	var hit := _first_in_way(bullet, step)
	var goes: float = hit[0] if hit else step
	bullet.at = from + bullet.way * goes
	bullet.deep += bullet.drifts * goes
	bullet.far += goes
	if bullet.place == _game.shown_place():
		if (bullet.at.x - bullet.from.x) * bullet.way.x > 0.0: # not before it is out of the barrel
			_streaks.append([from if (from.x - bullet.from.x) * bullet.way.x > 0.0 else bullet.from, bullet.at, FADES])
	if hit:
		flying.erase(bullet)
		_land(bullet, hit[1])
	elif bullet.far > FARTHEST:
		flying.erase(bullet)


## Whether a bullet that lands at that height goes into the head.
func is_head(who: Convert, y: float) -> bool:
	var body := body_of(who)
	return y < body.position.y + body.size.y * Convert.HEAD_PART


## The nearest thing within `step` as [how far, what], or [].
func _first_in_way(bullet: Dictionary, step: float) -> Array:
	var at: Vector2 = bullet.at
	var way: Vector2 = bullet.way
	var best := [step, null]
	var level := _game.place_called(bullet.place)
	for who: Object in who_is_in(bullet.place):
		if who == bullet.by or who is Parasite and not bullet.by is Survivor and not (who == bullet.get("meant") and bullet.get("sure", false)):
			continue
		if who is Cocoon and not bullet.by is Survivor and who != bullet.get("meant"):
			continue
		var body := body_of(who)
		var far := (body.get_center().x - at.x) * way.x
		var is_sure: bool = who is Parasite and bullet.get("sure", false)
		var touches: bool = is_sure or bullet.far == 0.0 and absf(far) < CONTACT and (who is Mimic or who is Convert) # also on the other side, when it got past him during a burst
		if touches:
			far = maxf(far, 0.0)
		if far < 0.0 or far >= best[0] or not touches and not body.grow_individual(0, 0, 0, 6).has_point(Vector2(body.get_center().x, at.y + way.y * far)):
			continue
		if not touches and absf(bullet.deep + bullet.drifts * far) > (DEEP.mimic if who is Mimic else DEEP.person):
			continue
		if line.goes_past(bullet, who):
			continue
		best = [far, who]
	for door: Node in level.get_children():
		if door is Gate and door == bullet.get("meant") and door.can_be_shot(): # only for whoever aims at its lock
			var gap: float = (door.position.x + door.wall_width / 2.0 - at.x) * way.x
			if gap >= 0.0 and gap < best[0] and _hits_lock(bullet, door):
				best = [gap, door]
		elif door is SideDoor and not door in bullet.get("through", []) and door.is_blocking() and not door is Gate and not door is LowGap: # through bars, and through a gap
			var far: float = (door.position.x + door.wall_width / 2.0 - at.x) * way.x
			if far >= 0.0 and far < best[0]:
				best = [far, door]
	# The floor, the ceiling, the wall behind, and out of the picture.
	var slope := level.height_at(at.x)
	var down := (Stash.FLOOR - slope + 8.0 - at.y) / way.y if way.y > 0.0 else INF
	var up := (at.y - level.ceiling + slope) / -way.y if way.y < 0.0 else INF
	for one: Array in [[down, &"floor"], [up, &"ceiling"]]:
		if one[0] >= 0.0 and one[0] < best[0]:
			best = one
	if bullet.drifts != 0.0:
		var side := WALL if bullet.drifts > 0.0 else -FRONT
		var far: float = (side - bullet.deep) / bullet.drifts
		if far >= 0.0 and far < best[0]:
			best = [far, &"wall" if side > 0.0 else &"front"]
	for end: Array in [[level.walk_from - 20.0, level.left_to], [level.walk_to + 20.0, level.right_to]]:
		var far: float = (end[0] - at.x) * way.x
		if far >= 0.0 and far < best[0]:
			best = [far, &"end" if end[1] else &"front"]
	return best if best[1] != null else []


## Counted from the end of the barrel. From near by nobody misses it, and the barrel can already be between the bars.
func _hits_lock(bullet: Dictionary, gate: Gate) -> bool:
	var box := gate.lock_box().grow(NEAR_LOCK)
	var way: Vector2 = bullet.way
	var gap: float = (box.get_center().x - bullet.from.x) * way.x
	var y: float = bullet.from.y + way.y * gap
	return gap <= CONTACT or y > box.position.y and y < box.end.y and absf(bullet.drifts * gap) < NEAR_LOCK + Gate.LOCK_SIZE.x / 2.0


func _land(bullet: Dictionary, what: Variant) -> void:
	var at: Vector2 = bullet.at
	var place: String = bullet.place
	var gun := _what_is_left(bullet)
	var from: float = bullet.from.x
	if what is Object:
		went_home += 0 if what is SideDoor else 1
		landed.emit(what, place, at, bullet.by)
		var sound := Impacts.hits(what, gun)
		if sound:
			var loud: float = gun.get("sounds", HIT_LOUD)
			_game.sounds.play_from(place, sound, _game, at.x, loud)
	if what is Mimic:
		scars.puff(place, at, bullet.way.x, Scars.OOZE)
		scars.bleed(place, at.x, signf(bullet.way.x), true)
		what.be_shot(from, bullet.by != _game.survivor, 1, what.part_of(gun.beats_it) / gun.pellets if gun.has("beats_it") else 0.0, gun.get("scares", 1.0))
	elif what is Survivor:
		_game.squad.hit_survivor(gun.takes, from)
	elif what is Parasite:
		scars.puff(place, at, bullet.way.x, Scars.OOZE)
		what.be_shot(from, bullet.by, bullet.get("salvo", -1))
	elif what is Cocoon:
		what.be_shot(at, signf(bullet.way.x), gun, bullet.by)
	elif what is Convert:
		scars.bleed(place, at.x, signf(bullet.way.x))
		what.be_pushed(from, gun)
		what.be_shot(from, what.worth_of(gun) * (Cast.of("convert", "headshot") if is_head(what, at.y) else 1.0))
		if what.does == Convert.Does.DEAD:
			_game.alife.social.did(bullet.by, "killed_one")
	elif what is Folk:
		what.blows.add(_game, what.x, from, gun)
		what.be_shot(from, gun.hurts, bullet.by)
	elif what is Soldier:
		what.blows.add(_game, what.x, from, gun)
		if bullet.by == _game.survivor:
			_game.squad.was_shot(what)
		else:
			_game.squad.hit_by_others(what, gun.hurts, from)
	elif what is Gate:
		what.be_shot(bullet.gun, place, _game)
	elif what is SideDoor:
		_hit_door(bullet, what)
	elif what == &"wall":
		scars.hit_wall(place, at)
		if at.y >= _game.place_called(place).floor_top: # that was the floor in front of it
			_glance(bullet, Vector2(1, -1))
	elif what == &"ceiling":
		scars.hit_ceiling(place, at)
		_glance(bullet, Vector2(1, -1))
	elif what == &"floor":
		scars.hit_floor(place, at + Vector2(0.0, roundf(randf_range(-7.0, 3.0))))
		_glance(bullet, Vector2(1, -1))
	elif what == &"end":
		scars.hit_end(place, at, bullet.way.x)


## What a bullet still does that has lost some of its force.
func _what_is_left(bullet: Dictionary) -> Dictionary:
	var gun: Dictionary = GUNS[bullet.gun]
	if bullet.force >= 1.0:
		return gun
	return gun.merged({takes = gun.takes * bullet.force, hurts = gun.hurts * bullet.force, scares = gun.get("scares", 1.0) * bullet.force}, true)


## Off the floor, or back from steel: `turns` is what becomes of its way. Only once, and not every time.
func _glance(bullet: Dictionary, turns: Vector2) -> void:
	if GUNS[bullet.gun].has("cone") or bullet.force < WOOD_LEAVES or absf(bullet.way.y) > FLAT_ENOUGH or randf() > GLANCES:
		return
	scars.sparks(bullet.place, bullet.at, bullet.way.x * turns.x)
	flying.append(bullet.merged({from = bullet.at, at = bullet.at + Vector2(0.0, -1.0 if turns.y < 0.0 and bullet.way.y > 0.0 else 1.0 if turns.y < 0.0 else 0.0),
		way = Vector2(bullet.way.x * turns.x, bullet.way.y * turns.y * randf_range(0.5, 1.1)), deep = clampf(bullet.deep, 0.0, WALL - 1.0), drifts = WALL / randf_range(GLANCES_FOR.x, GLANCES_FOR.y),
		force = GLANCES_LEAVE * bullet.force, far = 1.0, waits = 0.0, meant = null, sure = false}, true))


## Steel throws it back. Wood does not stop it, but takes some of its force, and of pellets everything.
func _hit_door(bullet: Dictionary, door: SideDoor) -> void:
	var steel := door is Shutter or door.stops_mimics() or door.sturdy <= 0
	if steel:
		scars.sparks(bullet.place, bullet.at, -bullet.way.x)
		_glance(bullet, Vector2(-1, 1))
		return
	scars.puff(bullet.place, bullet.at, -bullet.way.x, Scars.SPLINTERS)
	_wear_down(door, bullet.place)
	if door is Blockade or GUNS[bullet.gun].has("cone") or bullet.force < 1.0:
		return
	scars.puff(bullet.place, bullet.at, bullet.way.x, Scars.SPLINTERS, 3)
	flying.append(bullet.merged({force = WOOD_LEAVES, through = [door], waits = 0.0, drifts = bullet.drifts if bullet.drifts != 0.0 else WALL / randf_range(120.0, 400.0)}, true))


## Enough of them bring a door down.
func _wear_down(door: SideDoor, place: String) -> void:
	if door is Blockade or door is Shutter or door.stops_mimics() or door.sturdy <= 0:
		return
	var had: int = door.get_meta("bullets", 0) + 1
	door.set_meta("bullets", had)
	if had >= door.sturdy * DOOR_TAKES:
		door.break_open()
		_game.sounds.play_from(place, "door_breaks", _game, door.position.x, 0.8)


func clear() -> void:
	flying.clear()
	_streaks.clear()


## Short streaks, as warm as the lamps and never brighter than those.
func _draw() -> void:
	for streak: Array in _streaks:
		var from: Vector2 = streak[0]
		var to: Vector2 = streak[1]
		var back := to - (to - from).limit_length(STREAK)
		draw_line(back.floor(), to.floor(), Color(1.0, 0.86, 0.62, 0.5 * streak[2] / FADES), 1.0)
