class_name Helicopter
extends Interactable
## The helicopter as it is seen on the roof, and the way out through its door. When it comes and goes is up to Flight.
## This node stands on the roof below the open door.

const PICTURE := preload("res://art/helicopter_big.png")
const DOOR := Vector2(330, 206)
const HUB := Vector2(333, 58)
## Where the middle of the door is once it stands, measured from this node, and how far off it comes from.
const OVER := Vector2(0, -98)
const FROM := Vector2(1100, -330)
## Half the width of the blades.
const BLADES := 324.0
const STEEL := Color(0.12, 0.14, 0.17)

var _time := 0.0
var _craft := Node2D.new()
## The Nightsun under its nose: a cone on what is below it, and once it stands, light all round.
var _sun := PixelLight.new()
var _shine := PixelLight.new()
const SUN := Color(0.86, 0.93, 1.0)


func _ready() -> void:
	grab = Vector2(46, 50)
	grab_at = Vector2(0, -98)
	mark_at = Vector2(0, -60)
	label_at = Vector2(0, -150)
	reach = 46.0
	_craft.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	add_child(_craft)
	_craft.draw.connect(_draw_craft)
	_craft.visible = false
	for one: PixelLight in [_sun, _shine]:
		one.color = SUN
		one.energy = 0.0
		one.needs_power = false
		one.can_falter = false
		add_child(one)
	_sun.reach = 560.0
	_sun.spread = 1.1
	_shine.kind = PixelLight.Kind.GLOW
	_shine.reach = 110.0


func _flight() -> Flight:
	var game := get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
	return game.flight if game else null


## How well it can be heard, 0 to 1.
func nearness() -> float:
	return _flight().nearness() * _flight().spin


func prompt() -> String:
	if not is_known():
		return ""
	return "Take the helicopter" if _is_unguarded() else "Get in"


## Nobody is left up here who could stop anybody.
func _is_unguarded() -> bool:
	var game := get_tree().get_first_node_in_group("game") as Game
	return not game.squad.pilot.is_awake() and game.squad.pilot.does != Soldier.Does.SLEEPS or game.squad.pilot.is_down()


func seen_as() -> String:
	return "Way out" if is_known() else ""


func is_known() -> bool:
	return _flight() != null and _flight().is_open()


func use(game: Game) -> void:
	if not is_known():
		return
	var squad := game.squad
	if game.flight.broken and (_is_unguarded() or squad.screening.is_clean() or squad.pilot.place != Squad.ROOF):
		_repair(game)
	elif _is_unguarded():
		_take(game)
	elif squad.pilot.place != Squad.ROOF:
		game.say("Locked, and nobody in it. She has the key with her.")
	elif squad.screening.is_clean() and squad.is_cleared():
		_gets_in(game)
	elif squad.outlaw:
		game.say("Not with her standing there.")
	elif squad.is_cleared():
		game.speech.say("Nobody boards without a clean blood test. No exceptions.", game.squad.pilot)
	else:
		squad.craft_guard.wake()
		squad.pilot.use(game) # nobody boards whom they have not checked


## She asks first: in the seat the game is over, whatever still goes on downstairs. Whoever says no can stay and help, and get
## in later.
func _gets_in(game: Game) -> void:
	if Conversation.current(game):
		return
	Conversation.open(game, game.survivor.global_position - Vector2(0, 60), game.squad.pilot.called, _asks_to_leave.bind(game), game.squad.pilot)


func _asks_to_leave(which: int, game: Game) -> Dictionary:
	if which < 0:
		return {says = "\"You're clean. This seat is yours. Once you're in it, we go, and you don't come back here. Ready?\"", answers = ["Take me out of here.", "Not yet."]}
	if which == 0:
		_leaves.call_deferred(game)
	return {}


func _leaves(game: Game) -> void:
	Ending.begin(game, "Clean. They took the cuffs off once the roof was small below us." if game.squad.escort.cuffs.is_on else "Clean. They pulled me in, and did not even ask about the cuffs.")


## A line at the tail is torn. Whoever has the tools can do it.
func _repair(game: Game) -> void:
	if not game.inventory.has("repair_kit"):
		game.say("The tail is torn open, and fuel runs out of it. It needs a repair kit.")
		return
	game.inventory.use_up("repair_kit")
	game.survivor.act([{clip = "drink", time = 2.4, pictures = [1, 2, 3, 2, 1, 2, 3, 2]}])
	game.be_heard(game.survivor.position, 0.45)
	game.flight.broken = false
	game.flight.stay(maxf(game.flight.hours_left(), CraftGuard.FLIES_AFTER))
	game.say("Tape, wire and two clamps. It holds. It has to hold.")


## It takes some switches. Whoever has learned it flies away with it.
func _take(game: Game) -> void:
	var work := StartWork.new()
	work.knows = Careers.can_fly()
	work.on_done = func() -> void:
		var flight := StolenFlight.begin(game, Careers.can_fly())
		if game.squad.needs_pilot() and game.squad.screening.is_clean():
			flight.home = "Clean, and at the controls. %s strapped in behind me. Nobody said a word until we saw the ship." % " and ".join(game.squad.men.map(func(man: Soldier) -> String: return man.surname()))
	if not Handwork.start(game, work):
		work.free()


func _process(delta: float) -> void:
	var flight := _flight()
	if flight == null:
		return
	_time += delta
	_craft.visible = flight.state != Flight.State.GONE
	for lamp: String in ["Flood1", "Flood2"]:
		var flood := get_parent().get_node_or_null(lamp) as PixelLight
		if flood:
			flood.switched_on = _craft.visible
	# It swells and fades, it never flashes.
	var burns := 1.0 if _craft.visible and flight.has_sun_on() else 0.0
	_sun.energy = move_toward(_sun.energy, burns * 1.5 * smoothstep(0.0, 0.15, flight.away()), delta * 0.9)
	_shine.energy = move_toward(_shine.energy, burns * 0.9, delta * 0.6)
	_sun.switched_on = _sun.energy > 0.0
	_shine.switched_on = _shine.energy > 0.0
	if not _craft.visible:
		return
	var away := flight.away()
	var sway := Vector2(sin(_time * 0.7) * 4.0, sin(_time * 1.1) * 3.0) * minf(away * 6.0, 1.0)
	_craft.position = (OVER + FROM * away + sway).round()
	_sun.position = _craft.position + Flight.SUN_AT
	_shine.position = _sun.position
	_craft.queue_redraw()


func _draw_craft() -> void:
	_craft.draw_texture(PICTURE, -DOOR)
	if _flight().broken: # a torn panel at the tail, a cable that hangs out, and what runs out below
		var tail := Vector2(258, -52)
		draw_torn(tail)
	var spin := _flight().spin
	var hub := HUB - DOOR
	# Standing still they hang down a little at their ends.
	if spin < 1.0:
		for side: float in [-1.0, 1.0]:
			for i in 4:
				var long := BLADES / 4.0
				_craft.draw_rect(Rect2(hub.x + (i * long if side > 0.0 else -(i + 1) * long), hub.y + floorf(i * i * 0.7), long, 4.0), Color(STEEL, 1.0 - spin))
	# Turning they are a still blur with one slow shimmer in it. Nothing up there flickers.
	if spin > 0.0:
		_craft.draw_rect(Rect2(hub.x - BLADES, hub.y, BLADES * 2.0, 4.0), Color(STEEL, 0.55 * spin))
		_craft.draw_rect(Rect2(hub.x - BLADES * 0.8, hub.y - 1.0, BLADES * 1.6, 1.0), Color(STEEL, 0.22 * spin))
		var along := sin(_time * 1.3) * BLADES * 0.7
		_craft.draw_rect(Rect2(roundf(hub.x + along) - 42.0, hub.y, 84.0, 2.0), Color(0.6, 0.65, 0.7, 0.18 * spin))


func draw_torn(at: Vector2) -> void:
	for i in 4:
		_craft.draw_rect(Rect2(at + Vector2(i * 7, (i * 5) % 7), Vector2(8, 4)), Color("14171b"))
	for i in 22:
		_craft.draw_rect(Rect2(at + Vector2(12.0 + roundf(sin(i * 0.4 + _time * 0.8) * 1.5), 6 + i), Vector2(1, 1)), Color("8a4a32") if i % 5 else Color("c9a24a"))
	_craft.draw_rect(Rect2(at.x - 8.0, 112, 44, 3), Color("1a1c1f"))
