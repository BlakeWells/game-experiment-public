class_name SmallLife
extends Node2D
## What lives in a building that nobody cleans: webs with their spiders, dust, flies on the dead, and rats. All of it is
## only to be looked at, drawn as flat art, so the lights of the room fall on it. Nothing here blinks.
## Rats keep away from people, from the flashlight and most of all from the mimic: a room they all leave is a warning.

## By the beginning of a place's name, the longest that fits: webs, rats, and how dusty the air is.
const PLACES := {
	"storage": [6, 3, 1.0], "machine_": [6, 3, 1.0], "machine_26": [1, 0, 0.4], "machine_22": [2, 1, 0.5], "duct": [5, 2, 0.9], "stairs": [4, 0, 0.6],
	"hall_23": [3, 2, 0.55], "apt_23": [3, 1, 0.5], "laundry_23": [4, 2, 0.7], "maintenance": [4, 2, 0.8],
	"hall_22": [1, 1, 0.3], "apt_22": [1, 0, 0.25], "laundry_22": [2, 1, 0.5], "storage_22": [3, 2, 0.6], "maintenance_22": [3, 2, 0.7], "vending_22": [3, 1, 0.5], "hall_21": [4, 3, 0.8], "apt_21": [3, 1, 0.6], "hall_20": [3, 2, 0.6], "apt_20": [3, 1, 0.55],
	"mailroom_20": [4, 2, 0.8], "checkpoint_20": [2, 1, 0.55], "checkpoint_20_up": [2, 1, 0.5], "ready_20": [1, 0, 0.4], "morgue_20": [1, 0, 0.3], "barracks_20": [1, 1, 0.4], "guests_20": [1, 1, 0.4], "wash_20": [2, 1, 0.5], "cells_20": [3, 2, 0.7], "cctv_20": [1, 0, 0.45], "security_26": [2, 0, 0.5],
	"hall_24": [4, 2, 0.7], "hall_25": [2, 1, 0.45], "hallway": [2, 1, 0.45], "hall_26": [1, 0, 0.25],
	"apt_24": [4, 1, 0.7], "apt_2408": [6, 3, 1.0], "apt_25": [2, 1, 0.45], "apt_2504": [2, 0, 0.45], "apt_26": [1, 0, 0.2],
	"office_apartment": [0, 0, 0.25],
}
const THREAD := Color(0.86, 0.88, 0.92, 0.72)
const THREAD_FAINT := Color(0.84, 0.86, 0.9, 0.46)
const THREAD_SHADE := Color(0.02, 0.02, 0.03, 0.3)
const SPIDER := Color("15120f")
const FLY := Color("0d0e10")
const FUR := Color("6b5c50")
const FUR_DARK := Color("453a32")
const FUR_LIGHT := Color("8a7867")
const PINK := Color("9a6a66")
const MOTE := Color("cfc6b4")
const HOLE := Color("08080a")

const WING := Color("8f969c")
## At a body that has been lying for a while, and at rubbish that was once food.
const FLIES := 7
const FLIES_AT_RUBBISH := 2
const ROTS := ["peel", "takeout"]
const MOTES := 26
## A spider sinks when all is quiet, and goes back up when somebody comes this near.
const SPIDER_SHY := 46.0
## Rats run from somebody walking this near; sneaking, one gets closer, running, not nearly as close.
const RAT_SHY := 105.0
const RAT_SHY_SNEAK := 48.0
const RAT_SHY_RUN := 220.0
const RAT_RUNS := 165.0
const RAT_WALKS := 38.0
## Caught in the light it sits still this long, then it runs.
const FROZEN := 0.45

enum Rat {HIDDEN, OUT, SITS, FROZEN, FLEES}


class Web:
	var at := Vector2.ZERO
	var side := 0 # 1 in a corner on the left, -1 on the right, 0 hung along the ceiling
	var size := 30.0
	var spider := false
	var hangs := 0.0
	var wants := 0.0
	var wait := 0.0
	var torn := 0.0 # seconds since somebody tore it down, or 0


class Rodent:
	var x := 0.0
	var y := 0.0
	var hole := 0.0
	var to := 0.0
	var state := Rat.HIDDEN
	var wait := 0.0
	var facing := 1.0
	var steps := 0.0


class Fly:
	var home := Vector2.ZERO
	var at := Vector2.ZERO
	var speed := Vector2.ZERO
	var sits := 0.0


var webs: Array[Web] = []
var rats: Array[Rodent] = []
var flies: Array[Fly] = []
var dusty := 0.0
var _motes: Array[Vector3] = [] # where, and how fast it sinks
var _puffs: Array = [] # [where, speed, seconds left]
var _still := Node2D.new()
var _time := 0.0
var _looked := 0.0
var _trickle := 12.0
var _was_running := false
var _to_puff := 0.0
var _level: Level
var _game: Game


static func of(name: String) -> Array:
	if name.ends_with("_closet"):
		return [1, 0, 0.4]
	var best := ""
	for key: String in PLACES:
		if name.begins_with(key) and key.length() > best.length():
			best = key
	return PLACES.get(best, [0, 0, 0.0])


static func add_to(level: Level, path: String) -> void:
	var name := Building.short(path)
	Roaches.add_to(level, name)
	if level.outdoors or of(name) == [0, 0, 0.0]:
		return
	var life := SmallLife.new()
	life.name = "SmallLife"
	life._level = level
	life._settle(name)
	level.add_child(life)
	for i in life.webs.size():
		var spot := Cobweb.new()
		spot.name = "Cobweb%d" % (i + 1)
		spot.life = life
		spot.web = life.webs[i]
		var half := Vector2(life.webs[i].size * (0.4 if life.webs[i].side else 0.7), life.webs[i].size * 0.4).round()
		spot.position = life.webs[i].at + Vector2(half.x * life.webs[i].side, half.y)
		spot.grab = half
		level.add_child(spot)
		spot.owner = level # so that a saved game knows which are gone


func _init() -> void:
	visibility_layer = PixelRenderer.ART
	_still.visibility_layer = PixelRenderer.ART
	_still.z_as_relative = false
	z_index = 2 # rats and flies are in front of the bodies, webs stay on the wall
	_still.draw.connect(_draw_webs)
	add_child(_still)


## The same place looks the same every time.
func _settle(name: String) -> void:
	var share := of(name)
	var chance := RandomNumberGenerator.new()
	chance.seed = hash(name)
	dusty = share[2]
	var spots := _corners()
	while spots.size() < share[0]:
		spots.append(Vector3(chance.randf_range(_level.walk_from + 60.0, _level.walk_to - 60.0), _level.ceiling, 0.0))
	for i in spots.size(): # shuffled with its own dice
		var j := chance.randi_range(i, spots.size() - 1)
		var other: Vector3 = spots[i]
		spots[i] = spots[j]
		spots[j] = other
	for i in share[0]:
		var web := Web.new()
		web.at = Vector2(roundf(spots[i].x), spots[i].y)
		web.side = int(spots[i].z)
		web.size = roundf(chance.randf_range(15.0, 24.0) if _level.low else (chance.randf_range(40.0, 62.0) if web.side else chance.randf_range(30.0, 44.0)))
		web.spider = chance.randf() < 0.6 or i == 0
		web.wait = chance.randf_range(2.0, 14.0)
		webs.append(web)
	for i in share[1]:
		var rat := Rodent.new()
		rat.hole = roundf(chance.randf_range(_level.walk_from + 40.0, _level.walk_to - 40.0))
		rat.x = rat.hole
		rat.wait = chance.randf_range(1.0, 9.0)
		rats.append(rat)


## Where walls meet the ceiling, each with the side the corner is on.
func _corners() -> Array:
	var all := []
	if not _level.left_to:
		all.append(Vector3(_level.walk_from - 12.0, _level.ceiling, 1.0))
	if not _level.right_to:
		all.append(Vector3(_level.walk_to + 12.0, _level.ceiling, -1.0))
	for node in _level.get_children():
		if node is SideDoor and not node is Blockade:
			all.append(Vector3(node.position.x, _level.ceiling, -1.0))
			all.append(Vector3(node.position.x + node.wall_width, _level.ceiling, 1.0))
	return all


func _enter_tree() -> void:
	_looked = 0.0
	for rat in rats: # nobody saw where they went
		rat.state = Rat.HIDDEN
		rat.x = rat.hole
		rat.wait = randf_range(1.0, 8.0)


func _process(delta: float) -> void:
	if _game == null:
		_game = get_tree().get_first_node_in_group("game") as Game
		if _game == null:
			return
	_time += delta
	_looked -= delta
	if _looked <= 0.0:
		_looked = 1.5
		_find_bodies()
	for web in webs:
		_mind_web(web, delta)
	for rat in rats:
		_mind_rat(rat, delta)
	for fly in flies:
		_mind_fly(fly, delta)
	_mind_dust(delta)
	queue_redraw()


# --- Webs -------------------------------------------------------------------------------------------------------------

## Its threads hang down in shreds and are gone. The spider lets itself down and runs.
func tear(web: Web) -> void:
	web.torn = 0.01


func _mind_web(web: Web, delta: float) -> void:
	if web.torn > 0.0:
		if web.torn < Cobweb.FALLS:
			web.torn += delta
			_still.queue_redraw()
		if web.spider:
			web.hangs += delta * 190.0
			web.spider = web.at.y + web.hangs < _level.floor_top + 10.0
		return
	if not web.spider:
		return
	var away := absf(_game.survivor.world_x - web.at.x)
	if away < SPIDER_SHY and web.wants > 0.0:
		web.wants = 0.0
		web.wait = randf_range(9.0, 20.0)
	web.wait -= delta
	if web.wait <= 0.0:
		web.wait = randf_range(7.0, 22.0)
		web.wants = 0.0 if web.wants > 0.0 or away < SPIDER_SHY * 1.6 else randf_range(14.0, 14.0 if _level.low else 62.0)
	web.hangs = move_toward(web.hangs, web.wants, delta * (34.0 if web.wants == 0.0 else 9.0))


func _spokes(web: Web) -> Array[Vector2]:
	var spokes: Array[Vector2] = []
	var angles := [0.04, 0.42, 0.8, 1.18, 1.53] if web.side != 0 else [0.05, 0.62, 1.2, 1.94, 2.52, 3.09]
	for i in angles.size():
		var far: float = web.size * ([1.0, 0.86, 0.78, 0.84, 1.0][i] if web.side != 0 else [1.0, 0.72, 0.6, 0.6, 0.72, 1.0][i] * 0.8)
		var way := Vector2(cos(angles[i]), sin(angles[i]))
		if web.side < 0:
			way.x = -way.x
		spokes.append((way * far).round())
	return spokes


## The threads never change, so they are drawn once and kept.
func _draw_webs() -> void:
	for web in webs:
		_draw_web(web)


func _draw_web(web: Web) -> void:
	if web.torn >= Cobweb.FALLS:
		return
	if web.torn > 0.0: # torn off the wall, it falls together
		var gone := web.torn / Cobweb.FALLS
		for spoke in _spokes(web):
			var end := web.at + Vector2(spoke.x * (1.0 - gone), lerpf(spoke.y, web.size * 1.1, gone) + gone * gone * 26.0)
			_thread(_still, web.at + Vector2(0, gone * gone * 20.0), end, Color(THREAD, THREAD.a * (1.0 - gone)))
		return
	var from := web.at
	var spokes := _spokes(web)
	for spoke in spokes:
		_thread(_still, from, from + spoke, THREAD)
	for ring: float in [0.24, 0.44, 0.64, 0.86]:
		for i in spokes.size() - 1: # the rings sag between the spokes
			var a := from + spokes[i] * ring
			var b := from + spokes[i + 1] * ring
			var low := (a + b) / 2.0 * 0.9 + from * 0.1
			_thread(_still, a, low, THREAD_FAINT)
			_thread(_still, low, b, THREAD_FAINT)


func _draw_spider_of(web: Web) -> void:
	if web.torn > 0.0:
		_draw_spider((web.at + Vector2(web.side * 12.0, 8.0 + web.hangs)).round(), true)
		return
	var spokes := _spokes(web)
	var body := web.at + spokes[spokes.size() / 2] * 0.55
	if web.hangs > 0.5:
		var end := body + Vector2(roundf(sin(_time * 0.9 + web.at.x) * minf(web.hangs / 26.0, 1.6)), web.hangs)
		_thread(self, body, end, THREAD)
		body = end
	_draw_spider(body.round(), web.hangs > 0.5 and absf(web.hangs - web.wants) > 0.5)


func _draw_spider(at: Vector2, climbs: bool) -> void:
	draw_rect(Rect2(at + Vector2(-1, -1), Vector2(3, 3)), SPIDER)
	draw_rect(Rect2(at + Vector2(0, 2), Vector2(1, 1)), SPIDER)
	var moves := 1.0 if climbs and fmod(_time, 0.5) < 0.25 else 0.0
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var knee := at + Vector2(side * 3.0, -2.0 + i * 2.0 + (moves if i % 2 == 0 else 0.0))
			draw_rect(Rect2(knee, Vector2.ONE), SPIDER)
			draw_rect(Rect2(knee + Vector2(side, 1.0 if i > 0 else -1.0), Vector2.ONE), SPIDER)
			draw_rect(Rect2(knee - Vector2(side, 0), Vector2.ONE), SPIDER)


## A line made of whole pixels.
func _thread(on: Node2D, from: Vector2, to: Vector2, color: Color) -> void:
	var way := to - from
	var many := int(maxf(absf(way.x), absf(way.y)))
	for i in many + 1:
		var at := (from + way * float(i) / maxf(many, 1.0)).round()
		on.draw_rect(Rect2(at + Vector2.DOWN, Vector2.ONE), THREAD_SHADE)
		on.draw_rect(Rect2(at, Vector2.ONE), color)


# --- Flies ------------------------------------------------------------------------------------------------------------

## They are wherever a body lies open that is no longer fresh, also one that was dragged here a moment ago.
func _find_bodies() -> void:
	var homes: Array[Vector2] = []
	var bodies := 0
	for one: Carrion.Remains in _game.carrion.all():
		if bodies < 5 and one.body.get_parent() == _level and not one.body.covered and one.body.bagged == "" and not one.is_fresh():
			bodies += 1
			for i in FLIES:
				homes.append(Vector2(one.x + one.beside * 0.5, one.body.position.y))
	for node in _level.get_children():
		if node is Litter and node.kind in ROTS and not node.is_queued_for_deletion():
			for i in FLIES_AT_RUBBISH:
				homes.append(node.position + Vector2(0, -4))
	if homes.size() == flies.size():
		for i in flies.size():
			flies[i].home = homes[i]
		return
	flies.clear()
	for i in homes.size():
		var fly := Fly.new()
		fly.home = homes[i]
		fly.at = fly.home + Vector2(randf_range(-26, 26), randf_range(-34, 0))
		fly.sits = randf_range(0.0, 4.0) if i % 2 else 0.0
		flies.append(fly)


func _mind_fly(fly: Fly, delta: float) -> void:
	var near := absf(_game.survivor.world_x - fly.at.x) < 30.0 and absf(_game.survivor.velocity) > 6.0
	if fly.sits > 0.0:
		fly.sits = 0.0 if near else fly.sits - delta
		if fly.sits > 0.0:
			return
		fly.speed = Vector2(randf_range(-50, 50), randf_range(-70, -30))
	var pulls := (fly.home + Vector2(0, -20) - fly.at) * (1.6 if near else 4.0)
	fly.speed += (pulls + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 900.0) * delta
	fly.speed = fly.speed.limit_length(85.0)
	fly.at += fly.speed * delta
	fly.at.y = clampf(fly.at.y, _level.ceiling + 6.0, fly.home.y + 6.0)
	if not near and fly.at.y > fly.home.y - 2.0 and absf(fly.at.x - fly.home.x) < 24.0 and randf() < delta * 5.0:
		fly.sits = randf_range(1.5, 6.0)


# --- Rats -------------------------------------------------------------------------------------------------------------

func _ground(x: float) -> float:
	return _level.floor_top + (9.0 if _level.low else 17.0) - _level.height_at(x)


## How near the survivor may come right now.
func _shy() -> float:
	var survivor := _game.survivor
	if survivor.sprinting and absf(survivor.velocity) > 6.0:
		return RAT_SHY_RUN
	return RAT_SHY_SNEAK if survivor.crouching or absf(survivor.velocity) < 6.0 else RAT_SHY


func _is_in_beam(x: float) -> bool:
	if not _game.flashlight.on:
		return false
	var away := Vector2(x, _ground(x) - 4.0) - _game.flashlight.at
	return away.length() < 300.0 * _game.flashlight.far() and away.normalized().dot(_game.flashlight.direction()) > 0.9


func _mimic_is_near() -> bool:
	var m := _game.mimic
	return m.state != Mimic.State.AWAY and m.place == _level.scene_file_path


func _mind_rat(rat: Rodent, delta: float) -> void:
	rat.wait -= delta
	var away := rat.x - _game.survivor.world_x
	var scared := absf(away) < _shy() or _mimic_is_near()
	var was := rat.state
	_decide(rat, away, scared, delta)
	if rat.state == Rat.FLEES and was != Rat.FLEES and absf(away) < 320.0: # only for the ears of whoever plays
		_game.sounds.play("sneak", _game, rat.x, 0.12)


func _decide(rat: Rodent, away: float, scared: bool, delta: float) -> void:
	match rat.state:
		Rat.HIDDEN:
			if rat.wait <= 0.0:
				rat.wait = randf_range(3.0, 9.0)
				if not scared and not _is_in_beam(rat.hole):
					rat.state = Rat.OUT
					rat.to = _somewhere(rat)
		Rat.OUT, Rat.SITS:
			if scared:
				rat.state = Rat.FLEES
			elif _is_in_beam(rat.x):
				rat.state = Rat.FROZEN
				rat.wait = FROZEN
			elif rat.state == Rat.SITS:
				if rat.wait <= 0.0:
					rat.state = Rat.OUT
					rat.to = rat.hole if randf() < 0.35 else _somewhere(rat)
			elif _runs(rat, rat.to, RAT_WALKS, delta):
				rat.wait = randf_range(1.2, 5.0)
				rat.state = Rat.HIDDEN if rat.to == rat.hole else Rat.SITS
		Rat.FROZEN:
			if scared or rat.wait <= 0.0:
				rat.state = Rat.FLEES
		Rat.FLEES:
			# Not past somebody's feet: with them between it and its hole, it slips behind the nearest furniture instead.
			var blocked := (rat.hole - rat.x) * away < 0.0 and absf(away) < absf(rat.hole - rat.x)
			var to := rat.hole
			if blocked and not _mimic_is_near():
				to = clampf(rat.x + signf(away) * 400.0, _level.walk_from, _level.walk_to)
			if _runs(rat, to, RAT_RUNS, delta):
				rat.hole = to
				rat.state = Rat.HIDDEN
				rat.wait = randf_range(8.0, 25.0)


## A body if there is one near, else anywhere along the wall. No rat goes through a shut door.
func _somewhere(rat: Rodent) -> float:
	var room := _level.space_around(rat.x)
	var to := rat.x + randf_range(-190.0, 190.0)
	for fly in flies:
		if absf(fly.home.x - rat.x) < 420.0 and randf() < 0.3:
			to = fly.home.x + randf_range(-20.0, 20.0)
	return roundf(clampf(to, maxf(room.x, _level.walk_from), minf(room.y, _level.walk_to)))


## True once it is there.
func _runs(rat: Rodent, to: float, speed: float, delta: float) -> bool:
	if absf(to - rat.x) > 0.5:
		rat.facing = signf(to - rat.x)
	rat.x = move_toward(rat.x, to, speed * delta)
	rat.steps += speed * delta
	return absf(rat.x - to) < 0.5


func _draw_rat(rat: Rodent) -> void:
	var at := Vector2(roundf(rat.x), _ground(rat.x))
	var f := rat.facing
	var runs := rat.state in [Rat.OUT, Rat.FLEES]
	var up := rat.state == Rat.SITS and fmod(_time + rat.hole, 5.0) < 2.2 # it sits up and looks round
	var part := func(x: float, y: float, w: float, h: float, color: Color) -> void:
		draw_rect(Rect2(at + Vector2(x if f > 0.0 else -x - w, y), Vector2(w, h)), color)
	for i in 7: # the tail, dragged behind in a slow wave
		part.call(-7.0 - i, -2.0 + roundf(sin(rat.steps * 0.25 + i * 0.9) * 0.8) if runs else -1.0, 1.0, 1.0, PINK.darkened(0.25))
	if up:
		part.call(-5.0, -6.0, 6.0, 6.0, FUR)
		part.call(-3.0, -10.0, 5.0, 5.0, FUR)
		part.call(-2.0, -10.0, 1.0, 9.0, FUR_LIGHT)
		part.call(0.0, -13.0, 5.0, 3.0, FUR)
		part.call(0.0, -14.0, 2.0, 2.0, PINK)
		part.call(3.0, -12.0, 1.0, 1.0, HOLE)
		part.call(5.0, -11.0, 1.0, 1.0, PINK)
		part.call(2.0, -8.0, 2.0, 1.0, PINK)
		return
	var bob := 1.0 if runs and int(rat.steps / 5.0) % 2 else 0.0
	part.call(-6.0, -5.0 - bob, 9.0, 4.0, FUR)
	part.call(-5.0, -6.0 - bob, 6.0, 1.0, FUR_LIGHT)
	part.call(-6.0, -2.0 - bob, 9.0, 1.0, FUR_DARK)
	part.call(3.0, -5.0, 4.0, 3.0, FUR)
	part.call(7.0, -3.0, 1.0, 1.0, PINK)
	part.call(3.0, -6.0, 2.0, 2.0, PINK)
	part.call(5.0, -4.0, 1.0, 1.0, HOLE)
	var step := int(rat.steps / 4.0) % 2 if runs else 0
	part.call(-5.0 + step * 2.0, -1.0, 2.0, 1.0, FUR_DARK)
	part.call(2.0 - step * 2.0, -1.0, 2.0, 1.0, FUR_DARK)


# --- Dust -------------------------------------------------------------------------------------------------------------

func _mind_dust(delta: float) -> void:
	var survivor := _game.survivor
	var many := int(MOTES * dusty)
	while _motes.size() < many:
		_motes.append(Vector3(survivor.world_x + randf_range(-330, 330), randf_range(_level.ceiling + 4.0, _level.floor_top + 20.0), randf_range(1.5, 5.0)))
	for i in _motes.size():
		var mote := _motes[i]
		mote.x += (sin(_time * 0.35 + mote.z * 7.0) * 4.0 + clampf(1.0 - absf(mote.x - survivor.world_x) / 40.0, 0.0, 1.0) * survivor.velocity * 0.25) * delta
		mote.y += mote.z * delta
		if mote.y > _level.floor_top + 22.0 or absf(mote.x - survivor.world_x) > 340.0:
			mote = Vector3(survivor.world_x + randf_range(-330, 330), _level.ceiling + 4.0 if absf(mote.x - survivor.world_x) <= 340.0 else randf_range(_level.ceiling, _level.floor_top), mote.z)
		_motes[i] = mote
	var runs := survivor.sprinting and absf(survivor.velocity) > 40.0
	_to_puff -= delta
	if dusty >= 0.4 and _to_puff <= 0.0 and (runs or _was_running): # heels stir it up, and stopping short does so once more
		_to_puff = 0.3
		for i in int(3 + 4 * dusty):
			_puffs.append([Vector2(survivor.world_x + randf_range(-5, 5), survivor.position.y - randf_range(0, 3)), Vector2(-survivor.facing * randf_range(4, 22), randf_range(-16, -4)), randf_range(0.5, 1.1)])
	_was_running = runs
	_trickle -= delta * dusty
	if _trickle <= 0.0: # something shifts overhead
		_trickle = randf_range(14.0, 34.0)
		var x := clampf(survivor.world_x + randf_range(-240, 240), _level.walk_from, _level.walk_to)
		for i in 14:
			_puffs.append([Vector2(x + randf_range(-3, 3), _level.ceiling + randf_range(0, 5)), Vector2(randf_range(-3, 3), randf_range(12, 60)), randf_range(1.0, 2.6)])
	for i in range(_puffs.size() - 1, -1, -1):
		var one: Array = _puffs[i]
		one[2] -= delta
		one[0] += one[1] * delta
		one[1] *= 1.0 - 1.2 * delta
		if one[2] <= 0.0:
			_puffs.remove_at(i)


func _draw() -> void:
	for web in webs:
		if web.spider:
			_draw_spider_of(web)
	for rat in rats:
		if rat.state != Rat.HIDDEN:
			_draw_rat(rat)
	for fly in flies:
		draw_rect(Rect2(fly.at.round(), Vector2(2, 1)), FLY)
		draw_rect(Rect2(fly.at.round() + Vector2(0, -1), Vector2.ONE), WING)
	for mote in _motes:
		draw_rect(Rect2(Vector2(mote.x, mote.y).round(), Vector2.ONE), Color(MOTE, 0.34))
	for one: Array in _puffs:
		draw_rect(Rect2((one[0] as Vector2).round(), Vector2.ONE), Color(MOTE, minf(one[2], 0.6)))
