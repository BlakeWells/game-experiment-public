class_name Lift
extends Interactable
## The elevator. It only runs between floors whose generators run (Building.GENERATORS), whatever the lamps there do. Up on
## floor 26 the button only takes a key card besides. Once the soldiers have repaired it, it goes on up to the room
## below the roof, and floor 26 needs no card any more: they had to get past the reader for that. E rides to the floor whose
## button is lit, R presses the next one.
## Once called it takes a while, it can be heard, and its doors stay open for some time. A ride that has
## started always arrives.

const TOP := 26
## The room below the roof counts as one floor more.
const ROOF := 27
const CARD := "key_card"
const COMES := 7.0
const DOORS := 1.1
const STAYS_OPEN := 9.0
const WALL := Color("5b5f63")
const PANEL := Color("767b7f")
const FLOOR := Color("2f343c")

## The hall with its doors, by floor.
static var FLOORS: Dictionary:
	get:
		var all := {ROOF: "roof_access"}
		for number: int in Building.SHAFT_AT:
			all[number] = Building.SHAFT_AT[number][0]
		return all

@export var left: NodePath
@export var right: NodePath
@export var display: NodePath

## 0 shut, 1 open.
var amount := 0.0
var _coming := -1.0
var _open_for := 0.0
var _was_pried := false
var _was_forced := false
## The button that is lit, or -1 for the usual one.
var _pressed := -1
var _said_no_20 := false
var _glow := PixelLight.new()
var _body: ShaftBody


func _init() -> void:
	grab = Vector2(54, 74)


func _ready() -> void:
	_glow.kind = PixelLight.Kind.GLOW
	_glow.color = Color(0.9, 0.95, 1.0)
	_glow.energy = 0.8
	_glow.reach = 46.0
	_glow.needs_power = false
	_glow.switched_on = false
	_glow.position = Vector2(0, 10)
	add_child(_glow)
	get_parent().move_child.call_deferred(self, get_node(left).get_index()) # the cabin is behind the doors
	if is_broken():
		_break()


## Shut down for good, see Building.has_no_shaft.
func is_broken() -> bool:
	return Building.has_no_shaft(_here())


func _break() -> void:
	add_child(BrokenLift.new())
	for path: NodePath in [left, right, display]:
		get_node(path).remove_from_group("needs_power")
		(get_node(path) as CanvasItem).hide()
	var glow := get_parent().get_node_or_null("DisplayGlow") as PixelLight
	if glow:
		glow.energy = 0.0


func _game() -> Game:
	return get_tree().get_first_node_in_group("game") as Game


## Whether this floor and that one can run it.
func runs(to: int) -> bool:
	var game := _game()
	return game != null and _stands_still(to) < 0


## The floor whose generator is missing for that ride, or -1. The room below the roof hangs on that of floor 26.
func _stands_still(to: int) -> int:
	for number: int in [_here(), to]:
		if not _game().building.moves_lift(TOP if number == ROOF and not GameMap.is_own() else number):
			return number
	return -1


static func _dead_words(number: int) -> String:
	number = TOP if number == ROOF and not GameMap.is_own() else number
	return "The generator on floor %d is not running." % number if Building.GENERATORS.has(number) else "Floor %d has no power." % number


## Every other floor it stops at, from the top down.
func _stops() -> Array:
	var stops: Array = Building.SHAFT_AT.keys()
	if not GameMap.is_own() and _is_repaired():
		stops.append(ROOF)
	stops.erase(_here())
	stops = stops.filter(func(number: int) -> bool: return not Building.has_no_shaft(number) and not is_broken())
	stops.sort()
	stops.reverse()
	return stops


## The floors that have a button in here but no way in any more.
static func _lost_floors() -> Array:
	return Building.SHAFT_AT.keys().filter(Building.has_no_shaft)


## Where E goes: to the button that was pressed, otherwise one floor on. On floor 25 that is down, everywhere below it is up.
func _goes_to() -> int:
	var stops := _stops()
	if _pressed in stops:
		return _pressed
	var up := stops.filter(func(number: int) -> bool: return number > _here())
	var down := stops.filter(func(number: int) -> bool: return number < _here())
	if GameMap.is_own(): # up, and round again at the top
		return up[-1] if up else (down[-1] if down else _here())
	if not up and not down:
		return _here()
	return up[-1] if up and (_here() < TOP - 1 or not down) else down[0]


func _next_button() -> int:
	var stops := _stops()
	return stops[(stops.find(_goes_to()) + 1) % stops.size()] if stops else _here()


static func _button_words(number: int) -> String:
	return "the top button" if number == ROOF else "button %d" % number


## The doors wait for whoever is still choosing.
func _press_next(game: Game) -> void:
	var before := _goes_to()
	_pressed = _next_button()
	if _pressed > before and not _said_no_20 and _lost_floors(): # past the lowest one and back to the top
		_said_no_20 = true
		game.say("The button for %d is taped over." % _lost_floors()[0])
	_open_for = STAYS_OPEN
	game.sounds.play("switch", game, global_position.x, 0.4)
	queue_redraw()


## Whether that button does nothing without a card.
func _wants_card(to: int) -> bool:
	var game := _game()
	return to == TOP and not GameMap.is_own() and not _is_repaired() and game != null and not game.inventory.has(CARD)


func _here() -> int:
	return ROOF if Building.short((get_parent() as Level).scene_file_path) == "roof_access" and not GameMap.is_own() else (get_parent() as Level).floor_number


static func floor_words(number: int) -> String:
	return "the roof door" if number == ROOF else "floor %d" % number


func is_open() -> bool:
	return amount > 0.9 and not _is_forced()


## The Mimic climbs in or out here, see ItsShaft: the doors stand open onto the dark for that long.
func _is_forced() -> bool:
	var game := _game()
	return game != null and game.mimic.hunt.shaft.opens(_here())


## The soldiers have forced the doors, and their rope hangs down the shaft. The cabin stands at the bottom meanwhile.
func is_pried() -> bool:
	var game := _game()
	return game != null and game.building.shaft_rope and _here() >= game.building.shaft_low and _here() != ROOF


## Down from the top, otherwise up first.
func _climb(game: Game, to: int) -> void:
	if game.squad.stops_climber() or not game.survivor.is_free():
		return
	if game.inventory.hands_full:
		game.say("Not with this in my hands.")
		return
	var down := to < _here()
	if not (game.squad.escort.is_going_on() and not down) and not RopeStrength.tries(game, down):
		return
	var from := game.level
	game.sounds.play("cloth", game, global_position.x, 0.5)
	game.noise.emit(global_position, ArmyRope.NOISE)
	await game.stand_facing(position.x, ArmyRope.CLIMBS * (0.6 if down else 1.0) * game.needs.slowness() * game.squad.escort.climbs())
	if game.is_seized() or game.level != from or not is_pried():
		return
	game.travel(Building.place(FLOORS[to]), "FromLift", false)
	if down:
		RopeStrength.land(game)


func is_way_through() -> bool:
	return prompt() != "" and not is_broken() and not (_here() == ROOF and not _is_repaired())


func prompt() -> String:
	if is_pried():
		if _here() == TOP:
			return "Climb down to floor 25" + RopeStrength.note(true)
		return "Let them pull me up" if _game().squad.escort.is_going_on() else "Climb up to floor %d" % (_here() + 1) + RopeStrength.note(false)
	if is_broken() or _here() == ROOF and not _is_repaired():
		return "Look at the elevator"
	if _is_forced():
		return ""
	if is_open():
		return "Ride to %s%s" % [floor_words(_goes_to()), (" (break the reader)" if CardBreaker.can(_game()) else " (key card)") if _wants_card(_goes_to()) else ""]
	return "" if _coming >= 0.0 or amount > 0.0 else "Call elevator"


func _is_repaired() -> bool:
	return _game() != null and _game().building.is_lift_done()


## Whether their rope goes on from here. It never goes down to floor 20.
func _has_rope_below() -> bool:
	return _here() < TOP and _here() > _game().building.shaft_low and not Building.has_no_shaft(_here() - 1)


func second_prompt() -> String:
	if is_pried():
		return "Climb down to floor %d" % (_here() - 1) + RopeStrength.note(true) if _has_rope_below() else ""
	return "Press %s" % _button_words(_next_button()) if is_open() and _stops().size() > 1 else super()


func second_use(game: Game) -> void:
	if is_pried():
		if _has_rope_below():
			_climb(game, _here() - 1)
	elif is_open():
		_press_next(game)
	else:
		super(game)


func _ride_to(game: Game, to: int) -> void:
	if _wants_card(to) and runs(to) and CardBreaker.can(game):
		_open_for = maxf(_open_for, 60.0) # they stand in the doors
		CardBreaker.start(game, global_position + Vector2(32, 10), func() -> void: game.ride(self, Building.place(FLOORS[to])))
	elif _wants_card(to):
		game.sounds.play("locked", game, global_position.x, 0.4)
		game.say("The button for 26 stays dark. It wants a key card.")
	elif not runs(to):
		game.say("It does not move. " + _dead_words(_stands_still(to)))
	else:
		game.ride(self, Building.place(FLOORS[to]))


func use(game: Game) -> void:
	if is_broken():
		game.say("Broken for good, the cable is torn. Only the stairs go here.")
	elif is_pried():
		_climb(game, 25 if _here() == TOP else _here() + 1)
	elif _here() == ROOF and not _is_repaired():
		game.say("The doors up here have never opened. Ropes hang down the shaft now, tied by somebody who knows how." if game.building.shaft_rope else "The last stop. It has not come up here for years.")
	elif game.building.shaft_rope:
		game.say("The button does nothing. Somebody has forced the doors on another floor.")
	elif _is_forced():
		return
	elif is_open():
		_ride_to(game, _goes_to())
	elif not _stops().any(func(to: int) -> bool: return runs(to) and (not _wants_card(to) or CardBreaker.can(game))):
		if _stands_still(_here()) >= 0:
			game.say("Dead. " + _dead_words(_here()))
		else:
			game.say("The button lights up and goes out again. %s%s" % [_dead_words(_goes_to()), " And 26 wants a key card." if _stops().any(_wants_card) else ""])
	elif _coming < 0.0 and amount == 0.0:
		_coming = 0.4 if game.building.lift_at == _here() else COMES
		game.sounds.play("switch", game, global_position.x, 0.5)


func shut() -> void:
	_open_for = 0.0


## Standing open because somebody just arrived in it.
func arrive() -> void:
	_pressed = -1
	amount = 1.0
	_coming = -1.0
	_open_for = STAYS_OPEN
	_show_doors()


func _process(delta: float) -> void:
	var game := _game()
	if game == null or is_broken():
		return
	if _coming >= 0.0:
		var before := _coming
		_coming -= delta
		if before > COMES - 0.5 and _coming <= COMES - 0.5:
			game.sounds.play("lift_runs", game, global_position.x, 0.7)
			game.noise.emit(global_position, 0.35)
		if _coming < 0.0:
			game.building.lift_at = _here()
			game.sounds.play("lift_bell", game, global_position.x, 0.9)
			game.noise.emit(global_position, 0.7)
			_open_for = STAYS_OPEN
	_open_for -= delta
	var forced := _is_forced()
	_show_body(game.mimic.hunt.shaft if forced else null)
	var pried := forced or is_pried() or _was_forced and amount > 0.0 # the cabin is not there until the doors have shut
	_was_forced = pried and (forced or _was_forced)
	if pried != _was_pried:
		_was_pried = pried
		_coming = -1.0
		_open_for = 0.0
		queue_redraw()
	var target := 1.0 if forced or is_pried() or _coming < 0.0 and _open_for > 0.0 else 0.0
	if amount != target:
		amount = move_toward(amount, target, delta / DOORS)
		_show_doors()
	_glow.switched_on = amount > 0.05 and not pried
	(get_node(display) as PixelText).text = "%s %s" % ["v" if game.building.lift_at < _here() else "^", "R" if game.building.lift_at == ROOF else str(game.building.lift_at)]


func _show_body(shaft: ItsShaft) -> void:
	if shaft == null:
		if _body:
			_body.gone()
		return
	if _body == null:
		_body = ShaftBody.new()
		add_child(_body)
	if shaft.is_behind():
		_body.crouch(-130.0 * shaft.down(), 1.1, 0.5)
	else:
		_body.gone()


func _show_doors() -> void:
	var off := roundf(41.0 * smoothstep(0.0, 1.0, amount))
	for path: NodePath in [left, right]:
		var door := get_node(path) as Sprite2D
		if not door.has_meta("x"):
			door.set_meta("x", door.position.x)
		door.region_enabled = true
		var size := door.texture.get_size()
		door.region_rect = Rect2(off if path == left else 0.0, 0, size.x - off, size.y)
		door.position.x = door.get_meta("x") + (0.0 if path == left else off)
	queue_redraw()


func _draw() -> void:
	if amount == 0.0:
		return
	if _was_pried:
		_draw_shaft()
		return
	draw_rect(Rect2(-45, -40, 90, 130), WALL)
	for x in 4: # panels, a mirror strip and a rail
		draw_rect(Rect2(-43 + x * 22, -34, 20, 118), PANEL)
		draw_rect(Rect2(-43 + x * 22, -34, 20, 1), PANEL.lightened(0.2))
		draw_rect(Rect2(-24 + x * 22, -34, 1, 118), WALL.darkened(0.25))
	draw_rect(Rect2(-43, 30, 86, 3), Color("aeb2a8"))
	draw_rect(Rect2(-43, 33, 86, 1), WALL.darkened(0.4))
	draw_rect(Rect2(-45, -40, 90, 4), Color("e9e3cd"))
	draw_rect(Rect2(-45, 84, 90, 6), FLOOR)
	var stops := _stops() + [_here()] + _lost_floors()
	stops.sort()
	draw_rect(Rect2(28, 20 - stops.size() * 4, 9, 2 + stops.size() * 4), Color("2b323b"))
	for i in stops.size(): # the highest floor on top, the one it goes to is lit
		var at := Vector2(31, 19 - i * 4)
		if Building.has_no_shaft(stops[i]): # taped over
			draw_rect(Rect2(at - Vector2(2, 1), Vector2(7, 3)), Color("b8342c"))
			draw_rect(Rect2(at - Vector2(2, 1), Vector2(7, 1)), Color("d65a4c"))
		else:
			draw_rect(Rect2(at, Vector2(3, 2)), Color("ffb347") if stops[i] == _goes_to() else Color("6b6353"))


## Bare concrete, two rails and the cable, and the soldiers' rope over the edge.
func _draw_shaft() -> void:
	draw_rect(Rect2(-45, -40, 90, 130), Color("16181b"))
	for y in 6:
		draw_rect(Rect2(-45, -34 + y * 23, 90, 1), Color("1f2226"))
	for x: float in [-34.0, 31.0]:
		draw_rect(Rect2(x, -40, 3, 130), Color("33383d"))
		draw_rect(Rect2(x, -40, 1, 130), Color("474d53"))
	draw_rect(Rect2(-14, -40, 1, 130), Color("2c3034"))
	draw_rect(Rect2(-10, -40, 1, 130), Color("2c3034"))
	if not is_pried(): # no rope
		draw_rect(Rect2(-45, 86, 90, 4), Color("2b3036"))
		return
	var top := _here() == TOP
	for i in 130:
		draw_rect(Rect2(8.0 + roundf(sin(i * 0.04) * 1.2), -40.0 + i, 4, 1), ArmyRope.ROPE[0] if i % 6 < 4 else ArmyRope.ROPE[1])
	if top: # a bar across the opening holds it
		draw_rect(Rect2(-45, 62, 90, 4), Color("59605f"))
		draw_rect(Rect2(-45, 62, 90, 1), Color("7e8886"))
		draw_rect(Rect2(6, 59, 9, 9), ArmyRope.ROPE[2])
	else:
		draw_rect(Rect2(2, 82, 18, 5), ArmyRope.ROPE[0])
		draw_rect(Rect2(4, 80, 12, 3), ArmyRope.ROPE[2])
	draw_rect(Rect2(-45, 86, 90, 4), Color("2b3036"))
