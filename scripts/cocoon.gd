class_name Cocoon
extends Interactable
## What a parasite makes of somebody it had on its hook for an hour. They lie there already, see HeadStruggle. It runs round and
## round them until nothing of them is to be seen any more, pulls the big closed cocoon up to the ceiling with the feet first, and
## there it hangs, sways and twitches. Where no ceiling is high enough it stays on the floor. In there grows a convert, a strong
## one: after 6 to 12 hours it hatches, or as soon after that as there is room for one more.
##
## Whoever hurts it from outside kills what is in there. It is a weight on a thread: each shot swings it to and fro, dents it and
## makes it bleed, and with BEARS of them or one shell it blows up, see CocoonBurst. The Mimic and its converts feel that,
## and one of those watches over it, see Parasites.is_hurt and Converts.guards.

enum Does {WRAPS, RISES, HANGS, HATCHES, GONE}

const PICTURE := preload("res://art/cocoon.png")
const WRAPS := 4.2
const RISES := 3.4
const HATCHES := 2.8
## Thread between the ceiling and it.
const HANGS_LOW := 1.0
## Hours until it hatches, at least and at most.
const RIPE := Vector2(6.0, 12.0)
## Pistol shots that blow it up, and how many of the pellets of one shell do.
const BEARS := 5
const PELLETS := 3
## The survivor in there: how much of that is torn shut again in a second, and how many seconds they have.
const CLOSES := 0.1
const LASTS := 25.0
## Seconds to cut it open from outside, with a blade.
const CUTS := 3.0
const TWITCHES := Vector2(3.0, 9.0)
const THREAD := Color("0b0b0f")
const THREAD_EDGE := Color("59626a")
## How it swings: what pulls it back, what slows it, how far it goes at the most, and what one bullet and one pellet add.
const PULLS_BACK := 9.0
const SLOWS := 0.55
const FARTHEST := 0.95
const PUSH := {bullet = 1.15, pellet = 0.55}
## The dent that a shot makes springs back like jelly.
const SPRINGS := 190.0
const DAMPS := 6.5
## From so many hits on some of its threads are torn, and it drops by so much.
const SAGS_AT := 0.55
const SAGS := 15.0
## Seconds that it goes on spurting out of each hole, and then only drips.
const SPURTS := 1.6
const RED := KillFigure.RED

var who: Object
var place := ""
var _lamp_was_on := false
var x := 0.0
var since := 0.0
## The hour from which it can hatch.
var ripe_at := 0.0
var does := Does.WRAPS
## It has no ceiling to hang from.
var lies := false
## From 0 to 1: how near it is to blowing up. And how far the survivor has torn it open from inside.
var hurt := 0.0
var torn_open := 0.0
## The convert that watches over it, or null.
var guard: Convert
var _for := 0.0
var _time := 0.0
var _inside := 0.0
var _game: Game
var _all: Parasites
var _pod := Sprite2D.new()
var _wounds := Node2D.new()
## [spot in the picture from its middle, how big, seconds since].
var _holes := []
var _swing := 0.0
var _swings := 0.0
var _dent := 0.0
var _dents := 0.0
var _turn := 0.0
var _turns := 0.0
var _sag := 0.0
var _to_twitch := 4.0
var _twitch := 0.0
var _tall := 224.0
var _drips := []
var _gore: KillGore


func setup(game: Game, all: Parasites, one: Object, where: String, at_x: float) -> void:
	_game = game
	_all = all
	who = one
	place = where
	lies = not fits(game, where, at_x)
	x = at_x if lies else spot_for(game, where, at_x)
	_from_x = at_x
	since = game.traces.now()
	ripe_at = since + randf_range(Cast.of("father", "cocoon_ripe"), maxf(Cast.of("father", "cocoon_ripe"), Cast.of("father", "cocoon_ripe_most")))
	reach = 44.0
	grab = Vector2(38, 76)
	z_index = 1
	visibility_layer = PixelRenderer.ART
	_pod.texture = PICTURE
	_pod.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/mimic.gdshader")
	look.set_shader_parameter("grid", Vector2.ONE)
	look.set_shader_parameter("head", Vector2.ZERO)
	look.set_shader_parameter("sinks", 0.2)
	look.set_shader_parameter("amount", 0.2)
	_pod.material = look
	_pod.region_enabled = true
	add_child(_pod)
	_wounds.visibility_layer = PixelRenderer.ART
	_wounds.draw.connect(_draw_wounds)
	_pod.add_child(_wounds)
	for node: Node2D in [_pod, _wounds, self]:
		node.add_to_group("alive")
	_tall = Stash.FLOOR - game.place_called(where).ceiling - 4.0 + game.place_called(where).height_at(x) * -1.0

var _from_x := 0.0
## On which side of the middle their feet are while they lie there, 1 or -1.
var feet := 1.0
## The middle of it while it lies there: around them at first, and higher the thicker it gets.
const LIES_UP := Vector2(-9.0, 17.0)
## So thin does it begin.
const THIN := 0.45
## From there to there it is spun, seen from the middle.
const ALONG := 62.0


## There has to be a ceiling high enough, and an even floor.
static func fits(game: Game, where: String, at_x: float) -> bool:
	var level := game.place_called(where)
	return not level.low and not level.outdoors and Stash.FLOOR - level.ceiling > 190.0 and not level.is_on_stairs(at_x)


## Beside doors and grilles, not in front of them.
static func spot_for(game: Game, where: String, at_x: float) -> float:
	var level := game.place_called(where)
	var taken := game.building.ways(where).map(func(way: Array) -> float: return way[1])
	for node in level.get_children():
		if node is SideDoor or node is Vent:
			taken.append(node.position.x + (node.wall_width / 2.0 if node is SideDoor else 0.0))
	for cocoon in game.parasites.cocoons:
		if cocoon.place == where:
			taken.append(cocoon.x)
	var best := at_x
	var least := INF
	for off in range(-240, 241, 20):
		var at := at_x + off
		if at < level.walk_from + 40.0 or at > level.walk_to - 40.0 or level.is_on_stairs(at) or not Senses.doors_between(game, where, at_x, at).is_empty():
			continue
		var worth := absf(off) + 500.0 * taken.filter(func(other: float) -> bool: return absf(other - at) < 62.0).size()
		if worth < least:
			least = worth
			best = at
	return best


func _start(what: Does) -> void:
	does = what
	_for = 0.0


func hangs_at_once() -> void:
	does = Does.HANGS
	_from_x = x


# --- for whoever spins it ------------------------------------------------------------------------------------------------

func is_done_wrapping() -> bool:
	return not does in [Does.WRAPS, Does.RISES] or lies and does != Does.WRAPS or does == Does.RISES and _for > RISES * 0.9


## Round and round, from the feet to the head, and then up under the ceiling to pull.
func its_height() -> float:
	if does == Does.WRAPS:
		return maxf(0.0, 14.0 + cos(_for * 8.5) * (18.0 + 26.0 * _for / WRAPS))
	return lerpf(40.0, _tall - 14.0, smoothstep(0.0, 0.16, _for / RISES))


func its_side() -> float:
	return feet * lerpf(ALONG, -ALONG, smoothstep(0.0, 1.0, _for / WRAPS)) + sin(_for * 15.0) * 3.0 if does == Does.WRAPS else sin(_for * 9.0) * 3.0


func its_turn() -> float:
	return sin(_for * 8.5) * 0.9 if does == Does.WRAPS else -1.4


func is_in_front() -> bool:
	return does != Does.WRAPS or sin(_for * 8.5) > -0.1


func hides_them() -> bool:
	return does != Does.WRAPS or _for > WRAPS * 0.93


# --- every frame -------------------------------------------------------------------------------------------------------------

func live(delta: float) -> void:
	_for += delta
	_time += delta
	if not is_instance_valid(who) or not who is Survivor and (not who.is_out() or who.does == Soldier.Does.DEAD):
		_goes()
		return
	if who is Survivor:
		who.world_x = lerpf(who.world_x, x, minf(1.0, delta * 3.0))
		who.self_modulate.a = 0.0 # until that is over HeadStruggle draws them
		if _game.flashlight.on: # no light gets out
			_game.flashlight.on = false
			_lamp_was_on = true
	elif who.does != Soldier.Does.HELD:
		who.start(Soldier.Does.HELD)
	match does:
		Does.WRAPS:
			if not who is Survivor:
				who.x = lerpf(_from_x, x, smoothstep(0.0, 1.0, _for / WRAPS))
			if fmod(_for, 0.5) < delta:
				_game.sounds.play_from(place, "cocoon_wraps", _game, x, 0.5)
			if _for > WRAPS:
				_start(Does.HANGS if lies else Does.RISES)
				if not lies:
					_game.sounds.play_from(place, "cocoon_rises", _game, x, 0.5)
		Does.RISES:
			if _for > RISES:
				_start(Does.HANGS)
				_swings = 0.5
				if not who is Survivor:
					_all.webs.spin(place, x, "round", 0.0)
		Does.HANGS: _hang(delta)
		Does.HATCHES:
			_twitch = 1.0
			if fmod(_for, 0.4) < delta:
				_swings += randf_range(-0.9, 0.9)
				_game.sounds.play_from(place, "cocoon_shakes", _game, x, 0.7)
			if _for > HATCHES:
				_hatches()
				return
	if does != Does.GONE:
		_moves(delta)
		_show(delta)


func _hang(delta: float) -> void:
	_to_twitch -= delta
	if _to_twitch <= 0.0:
		_to_twitch = randf_range(TWITCHES.x, TWITCHES.y)
		_twitch = 1.0
		_swings += randf_range(0.35, 0.8) * (1.0 if randf() < 0.5 else -1.0)
		_game.sounds.play_from(place, "cocoon_twitches", _game, x, 0.4)
	_twitch = maxf(0.0, _twitch - delta * 1.3)
	if who is Survivor:
		torn_open = maxf(0.0, torn_open - CLOSES * delta)
		_inside += delta
		if _inside > LASTS:
			_all.ends_survivor()
	elif _game.traces.now() >= ripe_at and not _game.converts.is_full():
		_start(Does.HATCHES)


## A weight on a thread, and soft.
func _moves(delta: float) -> void:
	var steps := maxi(1, ceili(delta * 60.0))
	delta /= steps
	for i in steps:
		_swings += (-sin(_swing) * PULLS_BACK - _swings * SLOWS) * delta
		_swing += _swings * delta
		if absf(_swing) > FARTHEST:
			_swing = clampf(_swing, -FARTHEST, FARTHEST)
			_swings *= -0.3
		_dents += (-_dent * SPRINGS - _dents * DAMPS) * delta
		_dent = clampf(_dent + _dents * delta, -0.3, 0.3)
		_turns += (-_turn * 46.0 - _turns * 2.6) * delta
		_turn = clampf(_turn + _turns * delta, -0.7, 0.7)
	var sags := SAGS if hurt >= SAGS_AT and not lies else 0.0
	if sags > _sag:
		_sag = minf(sags, _sag + 260.0 * delta * steps)
		if _sag == sags:
			_dents += 4.0
	for hole: Array in _holes:
		hole[2] += delta * steps


func _hatches() -> void:
	_bursts()
	var one := who as Soldier
	one.x = x
	var seen := visible
	_all.cocoons.erase(self) # it no longer holds them
	var body := _is_lost(one)
	if body:
		var it := _game.converts.rise(body)
		if it:
			it.is_hatched()
	if seen:
		CocoonBurst.begin(_game, _all, self, 0.0, false)
	_goes()


## What was somebody once is gone for good. Returns their body.
func _is_lost(one: Soldier, by: Object = null) -> Carrion.Remains:
	_game.event_log.hurt(one, "cocoon")
	var id := "folk:" + str((one as Folk).data.id) if one is Folk else "fallen:" + one.look
	if one is Folk:
		_game.alife.lose(one, by)
	else:
		_game.squad._lose(one, by)
	return _game.carrion.called(id)


func _bursts() -> void:
	_game.sounds.play_from(place, "cocoon_bursts", _game, x, 1.0)
	_game.bullets.scars.bleed(place, x, 1.0, true)
	_game.bullets.scars.bleed(place, x, -1.0, true)


func _goes() -> void:
	_all.cocoons.erase(self)
	if is_instance_valid(guard):
		guard.own.guards = null
	if _gore:
		_gore.stays()
	does = Does.GONE
	queue_free()


# --- from inside --------------------------------------------------------------------------------------------------------

## The survivor tears at it. Everybody hears that, the Mimic too.
func is_pulled_at(by: float) -> void:
	if does != Does.HANGS:
		return
	torn_open += by
	_twitch = 1.0
	_swings += randf_range(-0.3, 0.3)
	_game.noise.emit(_game.survivor.position, 0.35)
	if torn_open >= 1.0:
		_lets_me_out()


func _lets_me_out() -> void:
	_bursts()
	_game.alife.noise(place, x, 0.8, null, false, "bang")
	CocoonBurst.begin(_game, _all, self, 0.0, false)
	_goes()
	_game.survivor.move_to(x)
	_game.survivor.seize(x + _game.survivor.facing * 20.0)
	_game.flashlight.on = _lamp_was_on
	_all.gets_up(_game.survivor, place)
	_game.survivor.winded = true
	_game._fit_screen()
	_game.say("I can breathe. I have to get away from here.")


# --- from outside --------------------------------------------------------------------------------------------------------

func can_be_hit() -> bool:
	return does in [Does.RISES, Does.HANGS, Does.HATCHES] and not who is Survivor


## Where it is for bullets, in the picture of its place.
func box() -> Rect2:
	var size := PICTURE.get_size() * Vector2(0.72, 0.9)
	var feet := _game.bullets.feet_at(place, x)
	if lies:
		return Rect2(x - size.y / 2.0, feet - size.x, size.y, size.x)
	var long := HANGS_LOW + _sag + PICTURE.get_size().y / 2.0
	var middle := Vector2(x + sin(_swing) * long, feet - _tall + cos(_swing) * long)
	return Rect2(middle - size / 2.0, size)


## How much one of these does to it: BEARS bullets, or PELLETS of the pellets of a shell.
static func worth_of(gun: Dictionary) -> float:
	return 1.0 / PELLETS if gun.has("cone") else 1.0 / Cast.of("father", "cocoon_bears")


func be_shot(at: Vector2, way: float, gun: Dictionary, by: Object) -> void:
	if not can_be_hit():
		return
	var pellet := gun.has("cone")
	var spot := (at - box().get_center()).rotated(_swing)
	_takes(worth_of(gun), spot, way, PUSH.pellet if pellet else PUSH.bullet, 7 if pellet else 15, by)


## `spot` is from its middle, `way` where that came from goes.
func _takes(much: float, spot: Vector2, way: float, push: float, blood: int, by: Object) -> void:
	hurt += much
	# The lower it is hit, the further it swings. High up it turns instead.
	var low := clampf(0.5 + spot.y / PICTURE.get_size().y, 0.15, 1.0)
	_swings += way * push * (0.45 + low)
	_turns += way * push * (0.5 - low) * -7.0
	_dents -= push * 3.4
	_twitch = 1.0
	_holes.append([Vector2(clampf(spot.x, -20, 20), clampf(spot.y, -58, 58)), randf_range(3.0, 5.0), 0.0])
	_wounds.queue_redraw()
	_game.sounds.play_from(place, "cocoon_is_hit", _game, x, 1.0)
	_all.is_hurt(self, by)
	if visible:
		_bleeds(spot, Vector2(way * 170.0, -60.0), blood)
		_bleeds(spot, Vector2(-way * 90.0, -40.0), blood / 2)
	if hurt >= 0.999:
		blows_up(way, by, push < PUSH.bullet)
	elif _holes.size() == 2:
		_game.bullets.scars.pool(place, x, way)


func _bleeds(spot: Vector2, way: Vector2, much: int) -> void:
	if _gore == null:
		var level := _game.level
		_gore = KillGore.new(level, _game.bullets.scars.new_gore(place)[0], _all.dice)
		_gore.soaked = _game.bullets.scars.soaked
		add_child(_gore)
		_gore.settle()
	_gore.spray(_pod.position + spot.rotated(_pod.rotation), way, much, 0.7)


## Nothing is left of whoever was in there but pieces.
func blows_up(way: float, by: Object, hard: bool) -> void:
	if does == Does.GONE:
		return
	var one := who as Soldier
	one.x = x
	_game.sounds.play_from(place, "cocoon_bursts", _game, x, 1.0)
	_game.alife.noise(place, x, 1.1, null, false, "tears")
	_game.event_log.note("parasite", "%s has blown up a cocoon" % (EventLog.called(by).capitalize() if by else "Somebody"), place)
	_all.cocoons.erase(self)
	var body := _is_lost(one)
	if body:
		_all.takes_apart(body)
	_game.bullets.scars.died_of(way * (1.0 if hard else 0.7), place, x, way)
	if visible:
		CocoonBurst.begin(_game, _all, self, way * (1.0 if hard else 0.6), true)
		if absf(_game.survivor.world_x - x) < 170.0:
			_game.needs.take({"sanity": -0.05})
	_goes()


func is_known() -> bool:
	return visible and does == Does.HANGS and not who is Survivor


func prompt() -> String:
	return "Cut it open" if is_known() and _all.has_blade() else ""


func seen_as() -> String:
	return "Somebody is in there, and something else grows out of them. It can be shot, or cut open." if is_known() else ""


func use(game: Game) -> void:
	if not game.survivor.is_free() or not is_known() or not _all.has_blade():
		return
	_twitch = 1.0
	await game.stand_facing(x + (24.0 if game.survivor.world_x > x else -24.0), CUTS * game.needs.slowness())
	if is_instance_valid(self) and not game.is_seized() and does == Does.HANGS and game.level.scene_file_path == place:
		var way := signf(x - game.survivor.world_x)
		_all.is_hurt(self, game.survivor)
		blows_up(way if way else 1.0, game.survivor, false)


# --- the picture -------------------------------------------------------------------------------------------------------------

func _show(delta: float) -> void:
	visible = place == _game.shown_place()
	if not visible:
		return
	var ground := _game.survivor.ground() + Person.FEET - _game.place_called(place).height_at(x)
	var at_x := lerpf(_from_x, x, smoothstep(0.0, 1.0, _for / WRAPS)) if does == Does.WRAPS else x
	position = Vector2(floorf(at_x), ground)
	var size := PICTURE.get_size()
	var high := -_tall + HANGS_LOW + size.y / 2.0
	match does:
		Does.WRAPS: # it lies there, and grows from the feet on
			var part := clampf(_for / WRAPS, 0.0, 1.0)
			var rows := roundf(size.y * smoothstep(0.02, 0.95, part))
			_pod.rotation = feet * PI / 2.0
			_pod.region_rect = Rect2(0, 0, size.x, rows)
			_pod.scale = Vector2(lerpf(THIN, 1.0, smoothstep(0.1, 1.0, part)), 1.0)
			_pod.position = Vector2(feet * (size.y - rows) / 2.0, -lerpf(LIES_UP.x, LIES_UP.y, smoothstep(0.1, 1.0, part)) + roundf(sin(_for * 11.0) * 1.2))
		Does.RISES:
			var part := _for / RISES
			_pod.region_rect = Rect2(Vector2.ZERO, size)
			_pod.scale = Vector2.ONE
			var tips := smoothstep(0.14, 0.6, part)
			# In pulls, one after the other.
			var up := clampf((part - 0.12) / 0.88, 0.0, 1.0)
			up = (floorf(up * 6.0) + smoothstep(0.0, 0.55, fposmod(up * 6.0, 1.0))) / 6.0
			_pod.rotation = feet * PI / 2.0 * (1.0 - tips) + sin(_for * 6.0) * 0.1 * tips
			_pod.position = Vector2(sin(tips * PI) * -feet * 22.0, lerpf(-LIES_UP.y, high, up))
		Does.HANGS, Does.HATCHES:
			_pod.region_rect = Rect2(Vector2.ZERO, size)
			_pod.scale = Vector2(1.0 + 0.09 * _twitch * sin(_time * 21.0) + _dent, 1.0 - 0.05 * _twitch * sin(_time * 21.0) - 0.6 * _dent)
			if lies:
				_pod.rotation = snappedf(feet * PI / 2.0 + _swing * 0.12, 0.02)
				_pod.position = Vector2(roundf(_swing * 7.0), -LIES_UP.y)
			else:
				var long := HANGS_LOW + _sag + size.y / 2.0
				_pod.rotation = snappedf(-_swing + _turn, 0.02)
				_pod.position = Vector2(0, -_tall) + Vector2(sin(_swing), cos(_swing)) * long
	(_pod.material as ShaderMaterial).set_shader_parameter("amount", (0.14 + 0.3 * _twitch + (0.4 * _for / HATCHES if does == Does.HATCHES else 0.0)) * PixelLight.restless)
	mark_at = _pod.position
	label_at = _pod.position + Vector2(0, -50)
	grab_at = Vector2.ZERO
	if does == Does.HANGS and not lies and randf() < delta * (0.5 + 5.0 * hurt):
		_drips.append(Vector3(_pod.position.x + randf_range(-6, 6), _pod.position.y + size.y / 2.0, 0.0))
	for hole: Array in _holes:
		if hole[2] < SPURTS and randf() < delta * 26.0 * (1.0 - hole[2] / SPURTS):
			_bleeds(hole[0], Vector2(signf(hole[0].x + 0.1) * randf_range(20.0, 90.0), -30.0), 1)
	if _gore:
		_gore.live(delta)
	if _holes:
		_wounds.queue_redraw()
	for i in _drips.size():
		_drips[i].z += 700.0 * delta
		_drips[i].y += _drips[i].z * delta
	_drips = _drips.filter(func(drop: Vector3) -> bool: return drop.y < 2.0)
	queue_redraw()


func _draw() -> void:
	var size := PICTURE.get_size()
	if does == Does.WRAPS: # threads that it pulls along, round and round
		var it := Vector2(its_side(), -its_height())
		for i in 3:
			_thread(Vector2(it.x + feet * (6.0 + i * 5.0), 8.0 - 26.0 * (1.0 + signf(cos(_for * 8.5))) * 0.4), it)
		return
	var top := _pod.position + Vector2(0, -size.y / 2.0).rotated(_pod.rotation)
	if does == Does.RISES:
		var out := smoothstep(0.0, 0.14, _for / RISES)
		var from := top
		for off: float in [-3.0, 0.0, 3.0]:
			_thread(from + Vector2(off * 0.5, 4), (from + Vector2(off, 0)).lerp(Vector2(off * 2.5, -_tall), out))
	elif does in [Does.HANGS, Does.HATCHES] and not lies:
		for off: float in [-16.0, -7.0, 0.0, 8.0, 17.0]:
			if _sag > 0.0 and off < 0.0: # torn: the end dangles from the ceiling
				var sways := sin(_time * 2.3 + off) * 3.0 - _swing * 9.0
				_thread(Vector2(off + sways, -_tall + 13.0), Vector2(off, -_tall))
				continue
			_thread(top + Vector2(off * 0.25, 5), Vector2(off, -_tall))
	for drop: Vector3 in _drips:
		draw_rect(Rect2(Vector2(drop.x, drop.y).round(), Vector2(1, 3)), RED[2] if _holes else THREAD_EDGE)


## Holes, wet and dark, with a run of blood below each that gets longer.
func _draw_wounds() -> void:
	for hole: Array in _holes:
		var at: Vector2 = hole[0].round()
		var big: float = hole[1]
		for y in range(-int(big), int(big) + 1):
			var wide := int(sqrt(maxf(0.0, big * big - y * y)) + 1.2 * sin(y * 2.1 + at.x))
			if wide > 0:
				_wounds.draw_rect(Rect2(at + Vector2(-wide, y), Vector2(wide * 2, 1)), RED[2] if absi(y) > big - 2.0 or wide < 3 else RED[0])
		_wounds.draw_rect(Rect2(at + Vector2(-big * 0.5, -big * 0.4), Vector2(2, 1)), RED[3])
		var runs := minf(34.0, 5.0 + 16.0 * sqrt(hole[2]))
		_wounds.draw_rect(Rect2(at + Vector2(-1, big - 1.0), Vector2(2, roundf(minf(runs, 66.0 - at.y)))), RED[1])
		_wounds.draw_rect(Rect2(at + Vector2(2, big - 2.0), Vector2(1, roundf(minf(runs * 0.55, 66.0 - at.y)))), RED[2])


func _thread(from: Vector2, to: Vector2) -> void:
	draw_line(from.round(), to.round(), THREAD, 2.0)
	draw_line(from.round() + Vector2(1, 0), to.round() + Vector2(1, 0), THREAD_EDGE, 1.0)


func to_save() -> Dictionary:
	return {who = Alife.id_of(who), place = place, x = x, since = since, ripe_at = ripe_at, hurt = hurt}
