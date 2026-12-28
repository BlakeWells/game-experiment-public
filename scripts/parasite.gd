class_name Parasite
extends Node2D
## The small quick thing that the Mimic lets loose: it leaps at somebody's head, holds on for an hour, wraps them up in a
## Cocoon and hunts the next one. Doors, bars and welded grilles do not stop it, it presses itself flat and slips through, and breaks
## nothing. It only knows what it sees and hears itself, see Senses. Two shots kill it. How it looks and moves is in
## ParasiteBody, how many there are and what becomes of its victims in Parasites.

enum Does {COMES, ROAMS, WAITS, STALKS, WINDS_UP, LEAPS, LANDS, HOLDS, SLIPS, DODGES, FLINCHES, FLEES, WRAPS, DEAD}

## Shots that kill it. All bullets of one pull of the trigger count as one, unless the survivor fires.
const BEARS := 2
## So many shots of everybody but the survivor go past it.
const DODGES := 0.5
const ROAMS := 92.0
const RUNS := 216.0
const FLEES := 262.0
## Flat on the floor it is slower.
const FLAT_PACE := 0.55
## It runs in bursts: seconds of each, and of standing still in between.
const BURSTS := Vector2(0.45, 1.1)
const STOPS := Vector2(0.1, 0.32)
## From how far it leaps, how long it gets ready for that so that everybody can see it, and how it flies.
const LEAPS_FROM := Vector2(48.0, 158.0)
const WINDS_UP := 0.55
## Before that it stops so far away and watches them for some seconds: time to run or to shoot. Again after each shot at it.
const WATCHES_FROM := 215.0
const WATCHES := Vector2(0.4, 1.1)
const FLIES := 350.0
const FALLS := 900.0
const LANDS := 0.75
const REACHES := 14.0
## Hours that it keeps out of the way after a mask was between it and a face.
const RESTS_AFTER_MASK := 0.5
const FLINCHES := 0.55
## Seconds that it runs from whoever hurt it, and hours that it keeps out of the way after it had somebody.
const RUNS_OFF := 5.0
const RESTS := 5.0
## The same once that many days have gone by.
const RESTS_LATER := 1.0
const EAGER_AFTER := 6.0
## Seconds to get flat, and the same again on the other side. Through a grille it takes longer.
const SLIPS := 0.36
const SLIPS_VENT := 0.62
## A closed door inside a place: from so near on it is flat.
const DOOR_NEAR := 26.0
const SEES := 460.0
const SEES_IN_DARK := 300.0
const EARS := 2.6
## Without a trace for so many seconds it looks somewhere else.
const FORGETS := 9.0
## Nobody hears it further off than that, and how loud its scream is when it gets hurt.
const PATTERS := 0.16
const SQUEALS := 1.0
const THINKS := 0.2
const THREW_OFF := 1.6
## The room it is drawn in, and the rows of that which glitch the most.
const VIEW := 112
const HEAD := Vector2(30.0, 66.0)
## How bad that is: always, right before and while it leaps, and hurt.
const TORN := [0.7, 0.55, 1.3]
## How wide and high it is for bullets.
const BIG := Vector2(24.0, 24.0)
## Where it leaps at: the head of somebody on their feet, on one knee, and lying down.
const HEADS := [116.0, 78.0, 16.0]

var number := 0
var called := "the parasite"
var faction := "mimics"
var place := ""
var x := 0.0
## How high above the floor its feet are.
var high := 0.0
var facing := 1.0
var does := Does.ROAMS
var hits := 0
var senses: Senses
var body := ParasiteBody.new()
## Until when, in hours, it lets people be.
var rests_until := 0.0
var died_at := 0.0
var prey := ""
var holds: Object
## How far somebody who has it on their head is with tearing it off, from 0 to 1.
var grip_lost := 0.0
var _speed := Vector2.ZERO
var _for := 0.0
var _goal := []
var _route := []
var _stuck := 0.0
var _slip := {}
var _burst := 0.0
var _runs := true
var _think := randf() * THINKS
var _to_step := 20.0
var _watches := 0.0
var _to_sound := 0.0
var _last_salvo := -1
## [place, x, hour] of what it heard last.
var _heard := []
var _was_shown := false
var _wraps: Cocoon
var _flat := 0.0
## How far from the feet of whoever has it their face is, and how that is turned.
var _bent := 0.0
var _lean := 0.0
var _under := 0.0
var _view := SubViewport.new()
var _picture := Sprite2D.new()
var _all: Parasites
var _game: Game


func setup(game: Game, all: Parasites, its_number: int) -> void:
	_game = game
	_all = all
	number = its_number
	senses = Senses.new(game, self)
	senses.far = SEES
	senses.far_in_dark = SEES_IN_DARK
	senses.takes = 0.35
	senses.ears = EARS
	z_index = 1 # over whoever it sits on
	# Drawn apart first, so that the glitch of the Mimic gets all of it at once, limbs too.
	_view.size = Vector2i.ONE * VIEW
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_view)
	_view.add_child(body)
	_picture.texture = _view.get_texture()
	_picture.visibility_layer = PixelRenderer.ART
	_picture.add_to_group("alive") # only seen where the survivor can see
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/mimic.gdshader")
	look.set_shader_parameter("grid", Vector2.ONE)
	look.set_shader_parameter("head", HEAD)
	look.set_shader_parameter("sinks", 0.15)
	_picture.material = look
	add_child(_picture)


func id_of() -> String:
	return "parasite:%d" % number


## For testers, who may have to tell four of them apart. Everybody else says `called`.
func title() -> String:
	return "Parasite %d" % number


func health_left() -> float:
	return clampf(1.0 - hits / float(Cast.of("father", "parasite_bears")), 0.0, 1.0)


func is_out() -> bool:
	return does != Does.DEAD and place != ""


func is_shown() -> bool:
	return place != "" and _game.level != null and place == _game.shown_place()


## Nobody hits it while it is halfway through a door or a grille.
func can_be_hit() -> bool:
	return is_out() and does != Does.SLIPS and does != Does.WRAPS and not (does == Does.COMES and _for < 0.4)


func start(what: Does) -> void:
	does = what
	_for = 0.0


func enter(to: String, at_x: float) -> void:
	if place and place != to:
		Senses.saw_leave(_game, id_of(), place, x, to, at_x)
	place = to
	x = clampf(at_x, 20.0, _game.building.width(to) - 20.0) if to else at_x
	_was_shown = false


# --- every frame -------------------------------------------------------------------------------------------------------

func live(delta: float) -> void:
	_for += delta
	_to_sound -= delta
	if does == Does.DEAD:
		return
	_think -= delta
	if _think <= 0.0:
		_think = THINKS
		_decide()
	var before := x
	match does:
		Does.COMES:
			if _for > 1.0:
				start(Does.ROAMS)
		Does.ROAMS: _roam(delta)
		Does.WAITS:
			if _for > _stuck:
				start(Does.ROAMS)
		Does.STALKS: _stalk(delta)
		Does.WINDS_UP: _wind_up()
		Does.LEAPS, Does.DODGES: _fly(delta)
		Does.LANDS:
			if _for > LANDS:
				start(Does.STALKS)
		Does.FLINCHES:
			_slide(delta)
			if _for > FLINCHES:
				_forget_route()
				start(Does.FLEES)
		Does.FLEES: _flee(delta)
		Does.HOLDS: _hold(delta)
		Does.SLIPS: _slips_on(delta)
		Does.WRAPS: _wrap()
	if not does in [Does.LEAPS, Does.DODGES, Does.FLINCHES, Does.SLIPS]:
		_speed.x = (x - before) / maxf(delta, 0.001)
	_patter(absf(x - before))


func _patter(far: float) -> void:
	if does in [Does.LEAPS, Does.DODGES, Does.HOLDS, Does.WRAPS]:
		return
	_to_step -= far
	if _to_step <= 0.0:
		_to_step = 34.0
		_game.sounds.play_from(place, "parasite_legs", _game, x, 0.34 if does != Does.ROAMS else 0.22)
		_game.alife.noise(place, x, PATTERS, self, false, "steps")


## It hears that by itself. What comes from its own kind or from what made it means nothing to it.
func hear(where: String, at_x: float, loud: float) -> void:
	if not is_out() or senses.hears(where, at_x, loud).is_empty():
		return
	_heard = [where, at_x, _game.traces.now()]


## What it makes of all it knows right now.
func _decide() -> void:
	if does in [Does.COMES, Does.WINDS_UP, Does.LEAPS, Does.DODGES, Does.LANDS, Does.HOLDS, Does.SLIPS, Does.FLINCHES, Does.FLEES, Does.WRAPS]:
		return
	if _game.traces.now() < rests_until:
		return
	var best := ""
	var least := INF
	for id: String in senses.knows:
		var known := senses.last_known(id)
		if known.is_empty() or senses.since(id) > FORGETS:
			continue
		var one := _game.alife.who_is(id)
		if one == null or not _all.is_prey(one):
			continue
		var far := absf(known.x - x) + (0.0 if known.place == place else 900.0) + (0.0 if senses.has(id) else 200.0)
		if far < least and (known.place == place or _all.can_reach(place, known.place)):
			least = far
			best = id
	if best:
		if prey != best:
			_forget_route()
		if prey != best:
			_watches = randf_range(WATCHES.x, WATCHES.y)
		prey = best
		if does != Does.STALKS:
			start(Does.STALKS)
			if is_shown():
				_game.sounds.play_from(place, "parasite_click", _game, x, 0.7)
	elif does == Does.STALKS:
		prey = ""
		_forget_route()
		start(Does.ROAMS)


func _forget_route() -> void:
	_goal = []
	_route = []


# --- on its way --------------------------------------------------------------------------------------------------------

func _roam(delta: float) -> void:
	if _goal.is_empty():
		var rests := _game.traces.now() < rests_until
		if _heard and not rests and _all.can_reach(place, _heard[0]):
			_goal = [_heard[0], _heard[1]]
			_heard = []
		else:
			_goal = _all.somewhere(self, rests)
	if _go(_goal[0], _goal[1], ROAMS * (1.5 if _goal[0] != place else 1.0), delta):
		_goal = []
		_stuck = randf_range(0.8, 5.0)
		if randf() < 0.4:
			facing = -facing
		start(Does.WAITS)
		_all.webs.may_spin(self)


## True once it is there. Everything on the way that is shut it slips through.
func _go(to: String, to_x: float, speed: float, delta: float) -> bool:
	if place == to:
		return _run_to(to_x, speed, delta)
	if _route.is_empty():
		_route = _all.route(place, x, to)
		if _route.is_empty():
			return true
	var way: Array = _route[0]
	if _run_to(way[1], speed, delta):
		_route.pop_front()
		_slip_into(way)
	return false


func _run_to(to_x: float, speed: float, delta: float) -> bool:
	var gap := to_x - x
	if absf(gap) < 3.0:
		return true
	facing = signf(gap)
	_burst -= delta
	if _burst <= 0.0:
		_runs = not _runs or _flat > 0.5
		_burst = randf_range(BURSTS.x, BURSTS.y) if _runs else randf_range(STOPS.x, STOPS.y)
	if _runs:
		x += facing * minf(absf(gap), speed * delta * (FLAT_PACE if _flat > 0.5 else 1.0))
	return false


func _slip_into(way: Array) -> void:
	if way[3] == Building.Way.CORNER:
		enter(way[0], way[2])
		return
	var vent: bool = way[3] in [Building.Way.VENT, Building.Way.RISER]
	_slip = {way = way, takes = SLIPS_VENT if vent else SLIPS, through = false, vent = vent, from = high, up = _grille(way[0]) if vent else 0.0, was = does}
	start(Does.SLIPS)
	_game.sounds.play_from(place, "parasite_slips", _game, x, 0.3)


## How high the middle of a grille is over the floor, where it is in a wall.
func _grille(leads_to: String) -> float:
	if not _game.is_loaded(place) or Building.is_duct(place):
		return 0.0
	for node in _game.place_called(place).get_children():
		if node is Vent and node.leads_to == leads_to:
			return maxf(0.0, Stash.FLOOR - (node as Vent).middle_of_grille().y)
	return 0.0


func _slips_on(_delta: float) -> void:
	var part := clampf(_for / _slip.takes, 0.0, 1.0)
	if not _slip.through:
		high = lerpf(0.0, _slip.up, smoothstep(0.0, 0.6, part))
		if part >= 1.0:
			var from := place
			enter(_slip.way[0], _slip.way[2])
			_slip.through = true
			_slip.up = _grille(from) if _slip.vent else 0.0
			high = _slip.up
			_for = 0.0
		return
	high = lerpf(_slip.up, 0.0, part * part)
	if part >= 1.0:
		high = 0.0
		var was: Does = _slip.was
		_slip = {}
		start(was if was in [Does.STALKS, Does.FLEES] else Does.ROAMS)


## Flat before a shut door in the wall in between, and until it is behind it.
func _is_at_door() -> bool:
	if not _game.is_loaded(place):
		return false
	for door in _game.place_called(place).side_doors():
		if not door is LowGap and not door is FloorGap and door.is_blocking() and door.hides() and absf(door.middle() - x) < DOOR_NEAR:
			return true
	return false


# --- the hunt -----------------------------------------------------------------------------------------------------------

func _stalk(delta: float) -> void:
	var known := senses.last_known(prey)
	if known.is_empty():
		prey = ""
		_forget_route()
		start(Does.ROAMS)
		return
	if known.place != place:
		if _go(known.place, known.x, RUNS, delta):
			senses.lose(prey)
		return
	_route = []
	var gap := absf(known.x - x)
	if not senses.has(prey):
		if _run_to(known.x, RUNS, delta):
			senses.lose(prey)
		return
	if _watches > 0.0 and gap < WATCHES_FROM and gap > LEAPS_FROM.x and _flat < 0.2:
		_watches -= delta
		facing = signf(known.x - x)
		if fmod(_watches, 0.7) < delta:
			_game.sounds.play_from(place, "parasite_click", _game, x, 0.5)
		return
	if gap < LEAPS_FROM.x: # too near to leap at a head
		_run_to(x - signf(known.x - x) * 60.0, RUNS, delta)
	elif gap > LEAPS_FROM.y or _game.building.is_barred(place, x, known.x) or _flat > 0.2:
		_run_to(known.x, RUNS, delta)
	else:
		facing = signf(known.x - x)
		start(Does.WINDS_UP)
		_game.sounds.play_from(place, "parasite_winds", _game, x, 0.8)
		_game.alife.noise(place, x, 0.5, self, false, "noise")


func _wind_up() -> void:
	var one := _game.alife.who_is(prey)
	if one == null or not senses.knows.has(prey) or senses.knows[prey].place != place:
		start(Does.STALKS)
		return
	var to: float = senses.knows[prey].x
	facing = signf(to - x) if absf(to - x) > 2.0 else facing
	if _for < WINDS_UP:
		return
	var gap := clampf(absf(to - x), 30.0, LEAPS_FROM.y + 30.0)
	var takes := clampf(gap / FLIES, 0.26, 0.5)
	var head := head_of(_game, one)
	_speed = Vector2(facing * gap / takes, (head + 0.5 * FALLS * takes * takes) / takes)
	start(Does.LEAPS)
	_game.sounds.play_from(place, "parasite_leaps", _game, x, 0.9)


## How high the head of somebody is right now.
static func head_of(game: Game, one: Object) -> float:
	var tall := game.bullets.body_of(one).size.y
	return HEADS[0] if tall > 100.0 else (HEADS[1] if tall > 50.0 else HEADS[2])


func _fly(delta: float) -> void:
	var before := x
	x += _speed.x * delta
	high += _speed.y * delta
	_speed.y -= FALLS * delta
	if _game.is_loaded(place):
		var level := _game.place_called(place)
		var space := Vector2(level.walk_from, level.walk_to)
		for door in Senses.doors_between(_game, place, before, x):
			if door.hides():
				x = before
				_speed.x *= -0.35
		if x < space.x or x > space.y:
			x = clampf(x, space.x, space.y)
			_speed.x *= -0.35
	if does == Does.LEAPS:
		for one: Object in _all.in_reach(place):
			var at := Alife.x_of(one)
			var tall := _game.bullets.body_of(one).size.y
			if (at - before) * (at - x) <= 0.0 and high < tall + 12.0 or absf(at - x) < REACHES and high < tall + 12.0 and high > tall * 0.55:
				_latch(one)
				return
	if high <= 0.0:
		high = 0.0
		_speed = Vector2.ZERO
		_game.sounds.play_from(place, "parasite_lands", _game, x, 0.35)
		start(Does.LANDS) # also after a dodge: whoever fires at it gets time for the next shot


func _slide(delta: float) -> void:
	x += _speed.x * delta
	_speed.x = move_toward(_speed.x, 0.0, 620.0 * delta)
	high = maxf(0.0, high + _speed.y * delta)
	_speed.y -= FALLS * delta
	if _game.is_loaded(place):
		x = _game.place_called(place).within(x)


func _flee(delta: float) -> void:
	if _goal.is_empty():
		_goal = _all.away_from(self)
	if _go(_goal[0], _goal[1], FLEES, delta) or _for > RUNS_OFF and _slip.is_empty():
		_forget_route()
		start(Does.ROAMS)


# --- on somebody's head ------------------------------------------------------------------------------------------------

func _latch(one: Object) -> void:
	holds = one
	grip_lost = Parasites.BEGINS_AT
	x = Alife.x_of(one)
	_speed = Vector2.ZERO
	start(Does.HOLDS)
	_all.has_latched(self, one)


func _hold(delta: float) -> void:
	if not is_instance_valid(holds) or not _all.keeps_hold(self, holds):
		drops_off()
		return
	x = Alife.x_of(holds)
	var seat := _all.struggle_of(holds).seat()
	high = maxf(0.0, -seat[0].y)
	_bent = seat[0].x
	_lean = seat[1]
	facing = holds.facing if holds.facing else facing
	var fight := _all.struggle_of(holds)
	grip_lost = maxf(0.0, grip_lost - Parasites.grips(clampf(fight._for / HeadStruggle.FIGHTS, 0.0, 1.0)) * delta)


## Off that head and down to the floor, whoever or whatever made it let go.
func drops_off(push := 0.0) -> void:
	var one := holds
	holds = null
	if is_instance_valid(one):
		_all.lets_go(one)
	x = _game.place_called(place).within(x + _bent) if _game.is_loaded(place) else x + _bent
	_bent = 0.0
	start(Does.FLINCHES)
	_speed = Vector2(push if push else -facing * 70.0, 40.0)


## Torn off with both hands. With a blade it gets hurt by that.
func is_torn_off(by: Object, with_blade: bool) -> void:
	drops_off(-facing * 260.0)
	if with_blade:
		_takes_hit(by, -facing)
	_for = -THREW_OFF


## A mask was in the way and has broken: nothing to hold on to. `side` is where that face looks.
func is_thrown_off(side: float) -> void:
	drops_off(side * 240.0)
	_speed.y = 170.0
	rests_until = _game.traces.now() + RESTS_AFTER_MASK
	body.be_hit(Vector2(side * 200.0, -160.0))


## A blade right through it.
func is_stabbed(by: Object) -> void:
	holds = null
	x += _bent
	_bent = 0.0
	_game.sounds.play_from(place, "parasite_hurt", _game, x, 1.0)
	_game.bullets.scars.bleed(place, x, facing, true)
	_die(by, facing * 0.2)


# --- shots --------------------------------------------------------------------------------------------------------------

## Somebody fires at it. False when it is out of the way before the bullet gets there.
func is_shot_at() -> bool:
	if randf() >= Cast.of("father", "parasite_dodges"):
		return true
	if does in [Does.ROAMS, Does.WAITS, Does.STALKS, Does.WINDS_UP, Does.LANDS, Does.FLEES]: # a hop, mostly back
		_speed = Vector2(randf_range(120.0, 230.0) * -facing * (1.0 if randf() < 0.75 else -1.0), randf_range(170.0, 270.0))
		_watches = maxf(_watches, randf_range(WATCHES.x, WATCHES.y) * 0.5)
		start(Does.DODGES)
	return false


## `salvo` is the same for all bullets of one shot.
func be_shot(from_x: float, by: Object, salvo: int) -> void:
	if salvo == _last_salvo or not is_out():
		return
	_last_salvo = salvo
	_takes_hit(by, signf(x - from_x) if x != from_x else 1.0)


## A bottle, or anything else that hurts.
func be_struck(from_x: float, by: Object = null) -> void:
	_takes_hit(by, signf(x - from_x) if x != from_x else 1.0)


func _takes_hit(by: Object, side: float) -> void:
	if holds:
		_all.crushes(holds)
	hits += 1
	_game.bullets.scars.bleed(place, x, side, true)
	body.stains.append(Vector2(randi_range(-9, 6), randi_range(-6, 3)))
	_game.sounds.play_from(place, "parasite_hurt", _game, x, 1.0)
	_game.alife.noise(place, x, SQUEALS, self, false, "noise")
	if hits >= int(Cast.of("father", "parasite_bears")):
		_die(by, side)
		return
	if holds:
		drops_off(side * 190.0)
	start(Does.FLINCHES)
	_speed = Vector2(side * 210.0, 90.0)
	body.be_hit(Vector2(side * 260.0, -120.0))


func _die(by: Object, side: float) -> void:
	var one := holds
	holds = null
	start(Does.DEAD)
	died_at = _game.traces.now()
	if is_instance_valid(one):
		_all.lets_go(one)
	_show_place()
	if body._at.is_empty():
		body.place_at(Vector2(x, _floor(x) - high))
	body.space = _walls()
	body.die(Vector2(side * 230.0, -130.0))
	_all.has_died(self, by)


# --- wrapping somebody up ----------------------------------------------------------------------------------------------

func wraps(cocoon: Cocoon) -> void:
	_wraps = cocoon
	high = 0.0
	start(Does.WRAPS)


func _wrap() -> void:
	if not is_instance_valid(_wraps) or _wraps.is_done_wrapping():
		_wraps = null
		high = 0.0
		start(Does.FLEES)
		_forget_route()
		return
	x = _wraps.x
	high = maxf(0.0, _wraps.its_height())


# --- the picture -------------------------------------------------------------------------------------------------------------

func _floor(at_x: float) -> float:
	return -_game.place_called(place).height_at(at_x) if _game.is_loaded(place) else 0.0


func _walls() -> Vector2:
	return _game.place_called(place).space_around(x) if _game.is_loaded(place) and _game.place_called(place).is_inside_tree() else Vector2(-INF, INF)


func _show_place() -> void:
	position = Vector2(floorf(x), _game.survivor.ground() + Person.FEET + 3.0)
	body.floor_at = _floor


func show_itself(delta: float) -> void:
	visible = is_shown()
	if not visible:
		_was_shown = false
		return
	if does == Does.DEAD:
		_show_place()
		if body._at.is_empty():
			body.place_at(Vector2(x, _floor(x)))
			body.die(Vector2.ZERO)
		if not body.is_at_rest():
			body.live(delta)
			x = body.middle().x
		_show_picture(0.6)
		return
	_show_place()
	body.facing = facing if facing else 1.0
	body.speed = Vector2(_speed.x, -_speed.y if does in [Does.LEAPS, Does.DODGES] else 0.0)
	var wants_flat := 1.0 if _is_at_door() and high < 4.0 else 0.0
	var under := 0.0
	if does == Does.SLIPS:
		var part := clampf(_for / _slip.takes, 0.0, 1.0)
		wants_flat = 1.0
		under = 1.0 - part if _slip.through else part
		if _slip.vent:
			wants_flat = 0.0
			under = clampf((under - 0.55) / 0.45, 0.0, 1.0)
	_flat = move_toward(_flat, wants_flat, delta * 6.0)
	_under = under
	body.flat = _flat
	body.gone = _under
	body.crouch = clampf(_for / 0.2, 0.0, 1.0) if does == Does.WINDS_UP else (0.7 if does == Does.LANDS and _for < 0.4 else move_toward(body.crouch, 0.0, delta * 8.0))
	if does == Does.WINDS_UP: # it trembles before it lets go
		body.be_hit(Vector2(randf_range(-9.0, 9.0), randf_range(-5.0, 5.0)))
	body.turn = 0.0
	match does:
		Does.LEAPS, Does.DODGES:
			body.way = ParasiteBody.Way.IN_AIR
			body.turn = clampf(-_speed.y / 420.0, -0.9, 0.9) * body.facing
		Does.HOLDS:
			body.way = ParasiteBody.Way.HOLDS
			body.turn = _lean + sin(_for * 9.0) * 0.08
			body.girth = Vector2(11, 13)
		Does.WRAPS:
			body.way = ParasiteBody.Way.HOLDS
			body.girth = Vector2(17, 9)
			body.turn = _wraps.its_turn() if is_instance_valid(_wraps) else 0.0
			z_index = 2 if not is_instance_valid(_wraps) or _wraps.is_in_front() else 0
		_:
			body.way = ParasiteBody.Way.STANDS if high < 6.0 else ParasiteBody.Way.IN_AIR
			body.turn = atan((_floor(x + 6.0) - _floor(x - 6.0)) / 12.0) if high < 6.0 else 0.0
	if does != Does.WRAPS:
		z_index = 1
	var off := _wraps.its_side() if does == Does.WRAPS and is_instance_valid(_wraps) else (_bent if does == Does.HOLDS else 0.0)
	body.at = Vector2(x + off, _floor(x) - high - (14.0 * _under if does == Does.SLIPS and not _slip.vent else 0.0))
	if not _was_shown:
		_was_shown = true
		body.place_at(body.at)
	body.live(delta)
	_show_picture(TORN[2] if does == Does.FLINCHES else (TORN[1] if does in [Does.LEAPS, Does.DODGES] else TORN[0]))


## The body is painted into the middle of its own room, and shown where it is.
func _show_picture(torn: float) -> void:
	var middle := body.middle().round()
	body.position = Vector2.ONE * VIEW / 2.0 - middle
	body.queue_redraw()
	_picture.position = middle - Vector2(floorf(x), 0.0)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	(_picture.material as ShaderMaterial).set_shader_parameter("amount", torn * PixelLight.restless)


# --- keeping it --------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {number = number, place = place, x = x, hits = hits, dead = does == Does.DEAD, died_at = died_at, rests_until = rests_until, shape = body.shape() if does == Does.DEAD else [], facing = facing}


func from_save(kept: Dictionary) -> void:
	place = kept.place
	x = kept.x
	hits = int(kept.hits)
	rests_until = kept.rests_until
	died_at = kept.died_at
	facing = kept.facing
	if kept.dead:
		does = Does.DEAD
		if kept.shape:
			body.lie_as(kept.shape)
