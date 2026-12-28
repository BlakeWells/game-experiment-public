class_name Survivor
extends Sprite2D
## Walks, sprints and sneaks, with movements for starting, stopping and turning.
## Step pictures follow distance travelled, so the feet do not slide. Walking and running share one
## stride: the same leg stays in front when one becomes the other, and the body leans in between.
## Every key press is answered on the next frame. The weight comes from how speed builds up and
## fades (the forces below), never from waiting for a movement to finish.

## The moment water from a tap goes down.
signal drank
## The moment something thrown leaves the hand.
signal let_fly

enum State { IDLE, START, WALK, STOP, TURN, PIVOT, RUN, CROUCH, SNEAK, SNEAK_TURN, RISE,
	BREATH, BREATH_OUT, LOW_BREATH, LOW_BREATH_OUT, HIDE_TURN, HIDE_IN, HIDDEN, HIDDEN_BREATH, HIDDEN_BREATH_OUT, HIDE_OUT, HIDE_TURN_BACK, ACT }

## Pixels travelled for each step picture.
const STRIDE := {"sneak": 5.6}
## Pixels covered by two steps, walking and at a full sprint. In between the steps grow with speed.
const TWO_STEPS := Vector2(64.0, 126.0)
## The speeds where walking turns into running and back.
const RUNS_ABOVE := 135.0
const WALKS_BELOW := 118.0
## The run picture in which the same foot lands as in the first walk picture.
const RUN_FIRST := 3
## How far the body leans at a sprint (sideways pixels for every pixel of height), and how far it
## already does in each run picture. Every picture is slanted by the difference.
const LEAN := 0.12
const RUN_LEANS := [0.146, 0.132, 0.114, 0.098, 0.098, 0.108, 0.124]
## Leaning back while braking.
const LEAN_BACK := 0.045
## Which movement carries on best from the leg position in each quarter of the walk, and from which picture.
const STOPS := [["stop_a", 0], ["stop_a", 2], ["stop_b", 0], ["stop_b", 2]]
## Turning round on the move: planting a foot at a walk, sliding low at a sprint.
## Where in two steps the legs are afterwards.
const AFTER_PIVOT := {"cut": 0.5, "skid": 0.0}
## Pictures per second for the movements that run on time instead of distance.
const RATE := {
	"idle": 2.5, "start": 16.0, "stop_a": 10.0, "stop_b": 10.0, "crouch": 18.0, "sneak_turn": 25.0,
	"breath": 11.0, "low_breath": 11.0, "hide": 10.0, "hide_idle": 1.6, "hide_breath": 9.0,
}
## Turns run on their own length in seconds: they set off at once and settle gently at the end.
const TURN_TIME := {"turn": 0.19, "cut": 0.34, "skid": 0.38, "step": 0.32}
## The order of the pictures in a turn. The low one, with the foot planted, is held longest.
const TURN_PICTURES := {"cut": [0, 1, 1, 2, 3, 4], "skid": [0, 1, 1, 2, 3, 4, 5], "step": [0, 1, 2, 3, 4]}
## From this picture on, a turn on the spot is round; the rest is the first step.
const STEP_LEAVES := 3
## Above this speed a turn becomes a planted one.
const PLANTS_ABOVE := 40.0
## Stepping into a closet turns at a calmer pace.
const CALM_TURN := 2.0
## From the feet to the hand that holds the water.
const TAP_REACH := 35.0
## The picture of the turn that faces the player.
const TURN_FRONT := 4
## Where the hand that throws is in each picture of a throw, and in which picture it lets go.
const HANDS := {"throw": {0: Vector2(-10, 0), 1: Vector2(-34, -26), 2: Vector2(-43, -45), 3: Vector2(-43, -50),
	4: Vector2(-37, -45), 5: Vector2(48, -27), 6: Vector2(46, -23), 7: Vector2(35, -10)}}
## How far back from the walking line somebody can step up to furniture.
const CLOSEST := 11.0
const LETS_GO := {"throw": 5}
## The clip that throws. Another one needs its hands above and its pictures in `throw_to`.
const THROW := "throw"
## In these the head turns on its own, whatever the legs do.
const GLANCES := [State.IDLE, State.START, State.WALK, State.STOP, State.RUN, State.CROUCH, State.SNEAK, State.RISE,
	State.BREATH, State.BREATH_OUT, State.LOW_BREATH, State.LOW_BREATH_OUT]
## One spoonful out of a can: how long it takes, and its pictures of the clip "eat_can".
const SPOONFUL := 1.8
const SPOONS := [0, 1, 1, 0, 2, 3, 3, 4, 5, 5]
## In these the arms can hold something and move on their own.
const ARMED := [State.IDLE, State.START, State.WALK, State.STOP, State.RUN, State.CROUCH, State.SNEAK, State.RISE,
	State.BREATH, State.BREATH_OUT, State.LOW_BREATH, State.LOW_BREATH_OUT]
## Walking behind a raised gun, ahead and backwards.
const AIMING_PACE := Vector2(0.62, 0.5)
## The walk picture to set off from there: feet together.
const AIMING_STRIDE := 0.28
## These stay on their last picture until something else happens.
const HOLDS := [State.BREATH, State.LOW_BREATH, State.HIDDEN_BREATH]
## Seconds a full breath lasts standing still, and seconds to get it back.
const BREATH_LASTS := 14.0
const BREATH_RETURNS := 6.0
## How far back a closet is, seen as height in the picture.
const CLOSET_DEPTH := 25.0
## The feet, measured down from the middle of the picture.
const FEET := 68.0
## Change of speed, in pixels per second, every second.
const ACCELERATION := 450.0
const BRAKING := 300.0
const STAIRS_SLOWER := 0.78
const PIVOT_FORCE := 850.0
const RUN_BRAKING := 460.0
## From a sprint back to a walk.
const EASING_OFF := 330.0
const RUN_PIVOT_FORCE := 1500.0
## How fast a sprint comes out of a turn.
const SPRINT_LEAVES := 145.0
## Hungry, tired or limping, a sprint gets slower, but it always stays one that can be seen: well above RUNS_ABOVE.
const SLOWEST_SPRINT := 158.0
const SNEAK_FORCE := 260.0
## Shot: seconds that the jolt takes, and how far the body is thrown. Seconds until one lies on the ground, and the part
## of that in which the knees give way.
const JOLT_FOR := 0.42
const JOLTS := 0.3
const FALLS_FOR := 0.62
const KNEES := 0.36
## So much faster on hands and knees in a duct, where nobody has to be careful where they step.
const CRAWLS := 1.45

@export var speed := 92.0
@export var sprint_speed := 210.0
@export var sneak_speed := 52.0
## Of an agile person all three are higher. The parts of a step still follow the distance.
var quickness := 1.0:
	set(now):
		speed *= now / quickness
		sprint_speed *= now / quickness
		sneak_speed *= now / quickness
		quickness = now

## -1, 0 or 1. Set by the player's keys, or by a script.
var direction := 0.0
var sprinting := false
var crouching := false
## Set while the hold breath key is down.
var wants_to_hold := false
var holding_breath := false
## How well the body does, from its needs. 1 is rested and fed. Strength is for sprinting, wind for breath.
var strength := 1.0
var wind := 1.0
## Below 1 with a hurt leg.
var pace := 1.0
## Not on a broken leg.
var can_run := true
## 1 is a full breath.
var breath := 1.0
## In handcuffs: see Cuffs.
var bound := false
## Out of breath: the survivor has to breathe for a while first.
var winded := false
## How far there is to walk, set by the place and its closed doors.
var space := Vector2(-INF, INF)
var world_x := 0.0
## What the survivor stands on.
var footing: Level
var facing := 1.0
## The side the eyes go to, -1 or 1, or 0 for wherever the body faces. The mouse sets it, see Game._look_to_mouse.
var looks_to := 0.0
## Over the shoulder.
var looks_back := false
var _look: Texture2D
var _back_look: Texture2D
## Something is held with arms that move on their own, see Arms and GunHands. Whoever sets it keeps it up to date.
var armed := false
## The side that something is aimed at, or 0. The body stays turned to it, so walking the other way is walking backwards.
var aims_to := 0.0
## Leaning ahead behind a gun, and back when it kicks.
var gun_lean := 0.0
var arms := Arms.new()
var _wears: Inventory
## How the survivor gives up, and handcuffs on the back. The same as everybody of Folk has.
var yields := Surrender.new(self)
var desk := DeskWork.new(self)
## The door that they are shooting open, see MyBreach.
var breaching: DoorBreach
var _breach_look: BreachLook
## On the floor while a medic looks after them, see WaitLook.
var sits := WaitLook.new(self, 1)
## Where the end of the bag is that they drag along, from the middle of the body, or INF. See Undertaking.
var tows_to := Vector2.INF
var tows_in := "plastic"
## Hard work with the hands, by code: a body of its own for that, and the arms.
var _worker := Node2D.new()
var _worker_body := Sprite2D.new()
var _worker_arms := WorkArms.new(_worker_body)
var _tow_arms := WorkArms.new(self)
var _worked := 0.0
var _towed_at := 0.0
var _work_look: KnifeLook
## Who that is, as Folk.DATA says it, and its key: only while `yields` needs it.
var _about := {}
var _about_key := ""
## Made when it is needed, and again after a change of clothes.
var _armed_look: ArmedLook
var state := State.IDLE
## Speed towards the side the survivor faces. Negative while already moving off in a turn.
var velocity := 0.0

var _clip := "idle"
var _time := 0.0
var _first := 0
var _travelled := 0.0
## Where in two steps the legs are, from 0 to 1.
var _stride := 0.0
var _lean := 0.0
var _chest := 0.0
var _backwards := false
var _ground := 0.0
var _depth := 0.0
var _closet_x := 0.0
## A played sequence: what is left of it, and what is on now.
var _acts: Array = []
var _act := {}
var _back := 0.0
var _back_from := 0.0
var _x_from := 0.0
## Blood on the clothes until they are washed. See Blood.
var stains: Array[Vector3] = []
var _jolt := 0.0
## Seconds in which the keys do nothing. See cringe.
var _stunned := 0.0
var _jolt_way := 1.0
## Seconds since the last bullet, or -1.
var _falls := -1.0


func _ready() -> void:
	hframes = Wardrobe.COLUMNS
	vframes = Wardrobe.ROWS
	_ground = position.y
	arms.visible = false
	add_child(arms)
	add_child(yields)
	add_child(desk)
	add_child(sits)
	_worker.position.y = FEET
	_worker.visible = false
	add_child(_worker)
	_worker.add_child(_worker_body)
	_worker.add_child(_worker_arms)
	add_child(_tow_arms)
	place(position.x)


## Changes the clothes the survivor is drawn in.
func wear(inventory: Inventory) -> void:
	_look = Wardrobe.dress(inventory, false, bound)
	_back_look = null # in the next frame, or when it is needed
	_wears = inventory
	_armed_look = null
	_work_look = null
	_about = {}
	_put_on()


## The sheet for what the body does now.
func _put_on() -> void:
	arms.visible = is_armed() and _wears != null and visible
	if yields.is_on() and _wears and visible:
		_give_up()
	else:
		yields.put_away()
	if desk.is_on() and _wears and visible and state == State.ACT and not yields.visible:
		_know_look()
		desk.show_on(_armed_look, _about, _about_key, facing, FEET, stains)
	else:
		desk.put_away()
	if sits.is_on() and _wears and visible and state in [State.ACT, State.IDLE] and not yields.visible and not desk.visible:
		_know_look()
		sits.show_on(_armed_look, _about, _about_key, sits.keeps_to(facing), FEET, stains)
	else:
		sits.put_away()
	_show_work()
	_show_breach()
	if desk.visible or sits.visible or _worker.visible or breaching:
		arms.visible = false
		texture = _armed_look.ahead
		frame = DollArms.NOTHING
	elif _tow_arms.visible:
		arms.visible = false
		if looks_back:
			texture = _armed_look.back
	elif yields.visible:
		arms.visible = false
		texture = _armed_look.back if looks_back else _armed_look.ahead
		if yields.is_drawn_down():
			frame = Surrender.NOTHING
	elif arms.visible:
		if _armed_look == null:
			_armed_look = Wardrobe.dress_armed(_wears)
			arms.wear(_armed_look.pieces)
		texture = _armed_look.back if looks_back else _armed_look.ahead
	elif _look:
		if looks_back and _back_look == null:
			_back_look = Wardrobe.dress(_wears, true, bound)
		texture = _back_look if looks_back else _look


## At the door already, or on the way to their spot there too.
func is_breaching() -> bool:
	return state == State.ACT and _act.get("breaches", false)


func will_breach() -> bool:
	return state == State.ACT and (_act.get("breaches", false) or _acts.any(func(act: Dictionary) -> bool: return act.get("breaches", false)))


func _show_breach() -> void:
	if breaching == null or not visible or _wears == null:
		if _breach_look:
			_breach_look.queue_free()
			_breach_look = null
		return
	_know_look()
	if _breach_look == null:
		_breach_look = BreachLook.new(self)
		add_child(_breach_look)
		_breach_look.lamp.is_on = _game().pistol.hands.has_lamp()
	_breach_look.show_on(_armed_look, _about, _about_key, facing, FEET, breaching.time, breaching.shots, stains, get_process_delta_time())


## What the hands are at, one of WorkArms.WORKS, or "".
func works_on() -> String:
	return _act.get("works", "") if state == State.ACT else ""


func _show_work() -> void:
	var motion := works_on() if _wears and visible and not yields.visible else ""
	_worker.visible = motion != ""
	if motion:
		_know_look()
		if _work_look == null:
			_work_look = WorkArms.look_of(_about, _about_key)
		_worker_body.visibility_layer = visibility_layer
		_worker_arms.work(_worker_body, _work_look, facing, motion, _worked)
	else:
		_worker_arms.put_away()
	if tows_to != Vector2.INF and _wears and visible and motion == "" and not yields.visible and not desk.visible and not sits.visible and ArmedLook.has(frame):
		_know_look()
		_tow_arms.tow(self, _armed_look, "", facing, _stride if state == State.WALK else 0.0, tows_in, tows_to, GameSpeed.seconds() - _towed_at)
		_tow_arms.position -= position
		_towed_at = GameSpeed.seconds()
	else:
		_tow_arms.put_away()


## Down on the floor, or in handcuffs.
func _give_up() -> void:
	_know_look()
	yields.show_on(_armed_look, _about, _about_key, facing, FEET + roundf(Corpse.NEARER.x * yields.how_low()), GameSpeed.seconds(), state in ARMED, stains)


## Who that is, for everything that Doll draws.
func _know_look() -> void:
	if _armed_look == null:
		_armed_look = Wardrobe.dress_armed(_wears)
		arms.wear(_armed_look.pieces)
	if _about.is_empty():
		_about = Folk.DATA.merged({wears = Wardrobe.worn_in(_wears), woman = Careers.is_woman, beard = Careers.beard}, true)
		_about_key = Folk.key_of(_about)


## Whether the hands are good for nothing: in handcuffs, raised, or on the floor.
func is_bound() -> bool:
	return bound or yields.is_on()


## The arms hold something now. Not while they are needed for anything else.
func is_armed() -> bool:
	return armed and not is_bound() and state in ARMED


## Aiming, and on the way backwards.
func _backs_off() -> bool:
	return aims_to != 0.0 and is_armed() and direction == -facing


## The keys ask for the other side.
func _wants_round() -> bool:
	return direction == -facing and not _backs_off()


## Steps into a closet at `x`. False when busy with something else.
func hide_at(x: float) -> bool:
	if not state in [State.IDLE, State.STOP, State.START, State.WALK, State.BREATH, State.BREATH_OUT]:
		return false
	_closet_x = x
	velocity = 0.0
	_play(State.HIDE_TURN, "turn")
	return true


## Leaves the closet again. False when not settled in it yet.
func come_out() -> bool:
	if not is_hidden():
		return false
	_play_back(State.HIDE_OUT, "hide")
	return true


## Plays movements one after another, for doors and railings. Each is a dictionary:
## clip and time (seconds), and if wanted: rounds, backwards, back (pixels away from the viewer),
## x (where to be at the end), hold (stay on the last picture) and loop (both until the next call),
## pictures (which ones, in order), sip (walking off skips it) and swallow (water goes down at the end).
## `from_back` is where it starts, for arriving somewhere.
func act(acts: Array, from_back := 0.0) -> void:
	_back = from_back
	_acts = acts.duplicate()
	velocity = 0.0
	_next_act()


## Goes to `x` and sits down there on a chair that stands DeskWork.BACK behind that, for one of DeskWork.MOTIONS. Until `get_up`.
## Returns the seconds until they work.
func sit_down(x: float, motion: String) -> float:
	var far := absf(x - world_x)
	var walks := 0.05 + far / 110.0
	facing = signf(x - world_x) if far > 3.0 else facing
	act([{clip = "walk", time = walks, x = x, rounds = 0.1 + far / 90.0}, {clip = "idle", time = 1.0, hold = true, turns = 1.0, seated = motion}])
	return walks + DeskWork.SITS_DOWN


func get_up() -> void:
	if state == State.ACT and _act.has("seated"):
		act([{clip = "idle", time = DeskWork.GETS_UP}])


## Turns to a tap at `tap_x`, leans down over the counter and drinks from a hand. Whoever stands at it already
## stays there, otherwise half a step is enough. `counter_y` is the top of the counter. Emits `drank` at every
## swallow. False when busy.
func drink_at(tap_x: float, counter_y: float) -> bool:
	if not is_free():
		return false
	var side := 1.0 if tap_x > world_x or tap_x == world_x and facing > 0.0 else -1.0
	if tap_x - side * TAP_REACH < space.x or tap_x - side * TAP_REACH > space.y:
		side = -side
	var spot := tap_x - side * TAP_REACH
	var off := absf(spot - world_x)
	facing = side
	var away := clampf(257.0 - counter_y, 0.0, CLOSEST) # up to the foot of the furniture: any further back and the shoes leave the floor
	var acts := [{clip = "walk", time = 0.12 + off / 130.0, x = spot, back = away * 0.5, rounds = 0.5}] if off > 8.0 else []
	act(acts + [{clip = "drink", time = 0.45, x = spot, back = away, pictures = [0, 1, 2, 3]}] + _sip() + [{clip = "drink", time = 0.4, back = 0.0, pictures = [3, 2, 1, 0]}])
	return true


func _sip() -> Array:
	return [{clip = "drink", time = 0.8, pictures = [3, 4, 5, 6, 6, 6], sip = true, swallow = true}, {clip = "drink", time = 0.35, pictures = [5, 4], sip = true}]


## Stays down for another swallow. Only in the last moment before straightening up.
func sip_again() -> void:
	if state == State.ACT and _act.get("sip", false) and _acts.size() == 1:
		_acts = _sip() + _acts


## Stands and eats out of a can for so many seconds. False when busy, or down on the knees.
func eat_can(seconds: float) -> bool:
	if not is_free():
		return false
	var pictures := []
	for i in maxi(1, roundi(seconds / SPOONFUL)):
		pictures.append_array(SPOONS)
	act([{clip = "eat_can", time = seconds, pictures = pictures}])
	return true


func stop_eating() -> void:
	if state == State.ACT and _clip == "eat_can":
		let_go()


## Winds up and throws overarm towards `side`.
func throw_to(side: float) -> void:
	facing = side
	act([
		{clip = "throw", time = 0.18, pictures = [0, 1, 2, 3]},
		{clip = "throw", time = 0.05, pictures = [4]},
		{clip = "throw", time = 0.05, pictures = [5], throws = true},
		{clip = "throw", time = 0.24, pictures = [5, 6, 7]},
	])


## Stands with the arm stretched out towards `side`, in one picture of a throw. Call it every frame; `act` or `let_go`
## ends it.
func hold_out(side: float, picture: int) -> void:
	if not is_holding_out():
		act([{clip = "throw", time = 1.0, hold = true, holds_out = true}])
	facing = side
	_act.pictures = [picture]


func is_holding_out() -> bool:
	return state == State.ACT and _act.get("holds_out", false)


## Where the throwing hand is in the picture that shows now.
func throwing_hand() -> Vector2:
	return hand_in(_clip, frame - Wardrobe.CLIPS[_clip][0])


## The same for any picture of a clip: ahead of the middle of the body, and down.
func hand_in(clip: String, picture: int) -> Vector2:
	var spot: Vector2 = HANDS.get(clip, {}).get(picture, Vector2(9, 0))
	return position + Vector2(body_side() * spot.x, spot.y)


func is_winding_up() -> bool:
	return state == State.ACT and (_act.get("throws", false) or _acts.any(func(act: Dictionary) -> bool: return act.get("throws", false)))


## Hangs on a rope, `lower` pixels below where they would stand. Call it every frame; `act` or `let_go` ends it.
func hang(picture: int, lower: float, x: float) -> void:
	if state != State.ACT or _clip != "climb":
		_acts.clear()
		_act = {clip = "climb", time = 1.0, hold = true}
		velocity = 0.0
		_play(State.ACT, "climb")
	_act.pictures = [picture]
	_back_from = -lower
	_x_from = x


## A bullet from the side of `from_x`: a jolt through the whole body, and blood.
func be_struck(from_x: float, much := 1) -> void:
	_jolt = 1.0
	_jolt_way = signf(world_x - from_x) if from_x != world_x else -facing
	velocity = 0.0
	Blood.stain(stains, much)
	Blood.splash(_game(), Vector2(world_x, _ground + FEET), _jolt_way, much)
	_game().bullets.scars.bleed(_game().level.scene_file_path, world_x, _jolt_way)


## The last one. The knees give way, and then the whole body goes over, away from where it came from. Until `let_go`.
func collapse(from_x: float) -> void:
	yields.set_at_once(Surrender.Pose.STANDS)
	be_struck(from_x, 2)
	_depth = 0.0
	_acts.clear()
	_act = {clip = "crouch", time = 1.0, hold = true, pictures = [0]}
	_play(State.ACT, "crouch")
	_x_from = world_x
	_back_from = _back
	facing = -_jolt_way # onto the back
	_falls = 0.0


func _game() -> Game:
	return get_tree().get_first_node_in_group("game") as Game


func _draw() -> void:
	if stains and texture:
		var size := Vector2i(texture.get_width() / hframes, texture.get_height() / vframes)
		Blood.paint(self, texture, Rect2i(Vector2i(frame % hframes, frame / hframes) * size, size), stains, flip_h)


## Something screeches at them: the arms go up over the head, and for so many seconds nothing else can be done. Whoever is
## in the middle of a climb, on the stairs or behind something only stands still.
func cringe(from_x: float, seconds: float) -> void:
	if is_hiding() or _falls >= 0.0 or yields.is_down():
		return
	_stunned = seconds
	velocity = 0.0
	if state == State.ACT and (_clip == "climb" or absf(_back) > 0.5 or not _act.get("hold", false)):
		return
	var low := state in [State.CROUCH, State.SNEAK, State.SNEAK_TURN, State.LOW_BREATH, State.LOW_BREATH_OUT] or footing and footing.low
	_act = {}
	_jolt = 0.45
	_jolt_way = signf(world_x - from_x) if from_x != world_x else -facing
	if low:
		_jolt = 0.0
		act([{clip = "low_breath", time = seconds, pictures = [0, 1, 2, 2, 2, 2, 1, 0], low = true}])
	else:
		act([{clip = "cringe", time = seconds, pictures = [0, 1, 2, 3, 3, 2, 3, 3, 2, 4]}])


func is_stunned() -> bool:
	return _stunned > 0.0


## Between `seize` and `let_go`.
var is_held := false


## Something has hold of the survivor from the side of `at_x`. Lasts until `let_go`.
func seize(at_x: float) -> void:
	yields.set_at_once(Surrender.Pose.STANDS)
	_depth = 0.0
	_act = {}
	facing = signf(at_x - world_x) if at_x != world_x else facing
	is_held = true
	act([{clip = "cut", time = 0.6, pictures = [1, 2, 2, 1, 2, 2], loop = true}])


func let_go() -> void:
	is_held = false
	_falls = -1.0
	_acts.clear()
	_act = {}
	_next_act()


## How high the survivor stands in the picture, without anything they do.
func ground() -> float:
	return _ground


## Loses their footing: all speed is gone at once.
func stumble() -> void:
	velocity = 0.0


func is_acting() -> bool:
	return state == State.ACT


func is_turning() -> bool:
	return state in [State.TURN, State.PIVOT, State.SNEAK_TURN]


func is_free() -> bool:
	return state in [State.IDLE, State.STOP, State.START, State.WALK, State.RUN, State.BREATH, State.BREATH_OUT] and not yields.is_down()


## Walking off while drinking: straighten up at once instead of finishing.
func _drop_sips() -> void:
	while not _acts.is_empty() and _acts[0].get("sip", false):
		_acts.pop_front()
	_act = {}
	_next_act()


func _next_act() -> void:
	if _act.get("swallow", false):
		drank.emit()
	if _act.get("throws", false):
		let_fly.emit()
	var low: bool = _act.get("low", false)
	_act = _act if _acts else {}
	if _acts.is_empty() and low and crouching:
		_step(State.SNEAK, "sneak", 0) # without standing up in between
		return
	if _acts.is_empty():
		_back = 0.0
		_play(State.IDLE, "idle")
		return
	_act = _acts.pop_front()
	facing = _act.get("turns", facing)
	_back_from = _back
	_x_from = world_x
	_play(State.ACT, _act.clip)


## Inside, with the doors shut.
func is_hidden() -> bool:
	return state in [State.HIDDEN, State.HIDDEN_BREATH, State.HIDDEN_BREATH_OUT]


## Inside, or on the way in or out.
func is_hiding() -> bool:
	return is_hidden() or state in [State.HIDE_TURN, State.HIDE_IN, State.HIDE_OUT, State.HIDE_TURN_BACK]


## How much higher the floor lies here than elsewhere.
func lift() -> float:
	return footing.height_at(world_x) if footing else 0.0


## Somewhere else at once, without breaking step.
func move_to(x: float) -> void:
	world_x = x
	position = Vector2(floorf(x), _ground - roundf(lift()))
	space = Vector2(-INF, INF)


## Puts the survivor somewhere else at once, standing still.
func place(x: float) -> void:
	world_x = x
	position = Vector2(floorf(x), _ground - roundf(lift()))
	velocity = 0.0
	_back = 0.0
	space = Vector2(-INF, INF)
	if state != State.SNEAK:
		_play(State.IDLE, "idle")


## Where nobody can stand.
func crouch_at_once() -> void:
	crouching = true
	_step(State.SNEAK, "sneak", 0)


## The middle of the chest. It swings round with the body in a turn.
func chest() -> Vector2:
	var side := facing * (cos(_turned() * PI) if is_turning() else 1.0)
	return Vector2(floorf(world_x) + side * 9.0 + facing * _lean * 92.0, position.y - 24.0 + _chest)


## Where the shoulder flashlight is in the picture that shows now.
func shoulder() -> Vector2:
	if yields.is_drawn_down():
		return position + yields.chest()
	if desk.visible:
		return position + desk.chest()
	if sits.visible:
		return position + sits.chest()
	var spots := HelmetSpots.AT if _wears and _wears.outfit() and _wears.outfit().bullet_share("head") < 1.0 else LampSpots.AT # on a helmet
	var spot := Vector2(spots[mini(frame, spots.size() - 1)] - Wardrobe.FRAME / 2)
	if _clip == "eat_can": # the same body, standing still
		spot = ArmedLook.spot_in(Wardrobe.SIDE, spots[ArmedLook.FROM])
	elif arms.visible:
		spot = ArmedLook.spot_in(frame, spots[ArmedLook.FROM])
	return transform * (spot * Vector2(-1.0 if flip_h else 1.0, 1.0))


## Where the near shoulder is while the arms are on their own, from the middle of the picture.
func near_shoulder() -> Vector2:
	return ArmedLook.spot_in(frame, ArmedLook.SHOULDER) * Vector2(facing, 1.0)


## The side the survivor looks at. The eyes stay on it while the body turns round below them.
func look_side() -> float:
	return looks_to if looks_to != 0.0 and (state in GLANCES or is_turning()) else body_side()


## The side the body faces, which changes halfway through a turn.
func body_side() -> float:
	return -facing if is_turning() and _turned() > 0.5 else facing


## How far a movement has got, from 0 to 1.
func _turned() -> float:
	return clampf(_picture() / _count(_clip), 0.0, 1.0)


func _process(delta: float) -> void:
	_time += delta
	_worked = _worked + delta if works_on() else 0.0
	if _back_look == null and _wears:
		_back_look = Wardrobe.dress(_wears, true, bound)
	_stunned = maxf(0.0, _stunned - delta)
	if _stunned > 0.0:
		direction = 0.0
		sprinting = false
	facing = yields.keeps_to(facing)
	yields.live(delta)
	desk.go(_act.get("seated", "") if state == State.ACT else "")
	desk.live(delta, state == State.ACT)
	sits.go(_act.get("waits", "") if state == State.ACT else "")
	sits.live(delta, true, direction != 0.0)
	if yields.is_down():
		direction = 0.0
		sprinting = false
		crouching = false
		if state != State.IDLE and not (state == State.ACT and _act.get("hold", false)):
			_acts.clear()
			_act = {}
			_back = 0.0
			_play(State.IDLE, "idle")
	_breathe(delta)
	if aims_to != 0.0 and is_armed() and facing != aims_to:
		_face_about()
	match state:
		State.IDLE:
			velocity = 0.0
			if holding_breath:
				_play(State.BREATH, "breath")
			_react(0)
		State.START:
			if crouching:
				_play(State.CROUCH, "crouch")
			elif _wants_round():
				_turn_round()
			elif direction == 0.0 or _blocked():
				_play(State.STOP, "stop_a", 2)
			elif _finished():
				_stride = 0.0
				_play(State.WALK, "walk")
		State.WALK, State.RUN:
			_stride = fposmod(_stride + velocity * delta / _two_steps(), 1.0)
			var quarter := int(roundf(_stride * 4.0)) % 4
			if crouching:
				_play(State.CROUCH, "crouch")
			elif _wants_round():
				_turn_round()
			elif _stopping() and velocity <= speed:
				_play(State.STOP, STOPS[quarter][0], STOPS[quarter][1])
			elif state == State.WALK and velocity > RUNS_ABOVE:
				_play(State.RUN, "run")
			elif state == State.RUN and velocity < WALKS_BELOW:
				_play(State.WALK, "walk")
		State.STOP, State.RISE:
			_react(2)
			if (state == State.STOP or state == State.RISE) and _finished():
				_play(State.IDLE, "idle")
		State.TURN:
			if direction != -facing and _picture() >= STEP_LEAVES:
				_face_about()
				_play(State.IDLE, "idle")
				_react(2)
			elif _finished():
				_face_about()
				_stride = 0.5
				_play(State.WALK, "walk")
		State.PIVOT:
			if _finished():
				_face_about()
				_stride = AFTER_PIVOT[_clip]
				if sprinting and velocity > WALKS_BELOW:
					_lean = LEAN * 0.7
					_play(State.RUN, "run")
				else:
					_play(State.WALK, "walk")
		State.CROUCH:
			if _finished():
				_step(State.SNEAK, "sneak", 0)
		State.SNEAK:
			_travelled += velocity * delta
			if not crouching:
				_play_back(State.RISE, "crouch")
			elif _wants_round():
				_play(State.SNEAK_TURN, "sneak_turn")
			elif holding_breath and velocity == 0.0:
				_play(State.LOW_BREATH, "low_breath")
		State.SNEAK_TURN:
			if _finished():
				_face_about()
				_step(State.SNEAK, "sneak", 0)
		State.BREATH:
			if not holding_breath:
				_play_back(State.BREATH_OUT, "breath")
			_react(0)
		State.BREATH_OUT:
			if _finished():
				_play(State.IDLE, "idle")
			_react(0)
		State.LOW_BREATH:
			if not crouching:
				_play_back(State.RISE, "crouch")
			elif direction != 0.0:
				_step(State.SNEAK, "sneak", 0)
			elif not holding_breath:
				_play_back(State.LOW_BREATH_OUT, "low_breath")
		State.LOW_BREATH_OUT:
			if _finished() or direction != 0.0 or not crouching:
				_step(State.SNEAK, "sneak", 0)
		State.HIDE_TURN:
			world_x = move_toward(world_x, _closet_x, 190.0 * delta)
			if _picture() >= TURN_FRONT and world_x == _closet_x:
				_play(State.HIDE_IN, "hide")
		State.HIDE_IN:
			_depth = minf(1.0, _picture() / 3.0)
			if _finished():
				_depth = 1.0
				_play(State.HIDDEN, "hide_idle")
		State.HIDDEN:
			if holding_breath:
				_play(State.HIDDEN_BREATH, "hide_breath")
		State.HIDDEN_BREATH:
			if not holding_breath:
				_play_back(State.HIDDEN_BREATH_OUT, "hide_breath")
		State.HIDDEN_BREATH_OUT:
			if _finished():
				_play(State.HIDDEN, "hide_idle")
		State.HIDE_OUT:
			_depth = 1.0 - minf(1.0, _picture() / 3.0)
			if _finished():
				_depth = 0.0
				_play_back(State.HIDE_TURN_BACK, "turn", TURN_FRONT)
		State.ACT:
			var part := clampf(_time / _act.time, 0.0, 1.0)
			_back = lerpf(_back_from, _act.get("back", _back_from), part)
			world_x = lerpf(_x_from, _act.get("x", _x_from), smoothstep(0.0, 1.0, part))
			if _act.get("treads", 0) > 0: # up from step to step, in line with how far along the body is
				var way: float = inverse_lerp(_x_from, _act.x, world_x) * _act.treads
				_back = lerpf(_back_from, _act.back, minf((floorf(way) + smoothstep(0.35, 0.9, fposmod(way, 1.0))) / _act.treads, 1.0))
			if direction != 0.0 and _act.get("sip", false):
				_drop_sips()
			elif part == 1.0 and _act.get("loop", false):
				_time = 0.0
			elif part == 1.0 and not _act.get("hold", false):
				_next_act()
		State.HIDE_TURN_BACK:
			if _finished():
				_play(State.IDLE, "idle")
	_change_speed(delta)
	world_x += velocity * facing * delta * (STAIRS_SLOWER if footing and footing.is_on_stairs(world_x) else 1.0)
	if (world_x < space.x or world_x > space.y) and not (state == State.ACT and _clip == "climb"): # the rope hangs outside
		world_x = clampf(world_x, space.x, space.y)
		velocity = 0.0
	_bend(delta)
	# In the closet it is dark, and nothing outside gets a shadow from the survivor.
	self_modulate = Color.WHITE.lerp(Color(0.72, 0.72, 0.78), _depth)
	visibility_layer = PixelRenderer.ART | PixelRenderer.ACTOR | (PixelRenderer.OCCLUDER if _depth < 1.0 else 0)
	var low := state in [State.CROUCH, State.SNEAK, State.SNEAK_TURN, State.LOW_BREATH, State.LOW_BREATH_OUT]
	_chest = lerpf(_chest, 40.0 if low else 0.0, 1.0 - exp(-delta * 16.0))
	_show()


## Breath runs out while it is held, twice as fast on the move, and not at all possible at a sprint.
func _breathe(delta: float) -> void:
	if not wants_to_hold and breath > 0.35:
		winded = false
	holding_breath = wants_to_hold and not winded and state != State.RUN
	if holding_breath:
		breath = maxf(0.0, breath - delta / (BREATH_LASTS * wind) * (2.0 if velocity != 0.0 else 1.0))
		if breath == 0.0:
			winded = true
			holding_breath = false
	else:
		breath = minf(1.0, breath + delta / BREATH_RETURNS * wind)


## Starts moving again from standing or stopping. `from` skips the slow first pictures.
func _react(from: int) -> void:
	if crouching:
		_play(State.CROUCH, "crouch")
	elif _wants_round():
		_turn_round()
	elif (direction == facing or _backs_off()) and not _blocked():
		if aims_to != 0.0 and is_armed():
			_stride = AIMING_STRIDE
			_play(State.WALK, "walk")
		else:
			_play(State.START, "start", from)


func _change_speed(delta: float) -> void:
	match state:
		State.START, State.WALK, State.RUN:
			if state != State.START and _stopping():
				velocity = move_toward(velocity, 0.0, RUN_BRAKING * delta)
			else:
				var wanted := maxf(sprint_speed * strength * pace, SLOWEST_SPRINT) if sprinting and can_run else speed * pace
				if aims_to != 0.0 and is_armed():
					wanted = speed * pace * (-AIMING_PACE.y if _backs_off() else AIMING_PACE.x)
				var force := ACCELERATION if velocity < wanted else EASING_OFF
				velocity = move_toward(velocity, wanted, (PIVOT_FORCE if velocity * wanted < 0.0 else force) * delta)
		State.PIVOT:
			# Brake onto the planted foot, then push off from it.
			var away := -(SPRINT_LEAVES if sprinting else speed) if _turned() > 0.4 else 0.0
			velocity = move_toward(velocity, away, (RUN_PIVOT_FORCE if _clip == "skid" else PIVOT_FORCE) * delta)
		State.SNEAK:
			var wanted := sneak_speed * pace * (CRAWLS if footing and footing.low else 1.0) if (direction == facing or _backs_off()) and not _blocked() else 0.0
			if _backs_off():
				wanted = -wanted * AIMING_PACE.y / AIMING_PACE.x
			velocity = move_toward(velocity, wanted, SNEAK_FORCE * delta)
		State.TURN when direction == -facing and _turned() > 0.38:
			velocity = move_toward(velocity, -speed, ACCELERATION * delta)
		State.CROUCH:
			velocity = move_toward(velocity, 0.0, RUN_BRAKING * delta)
		_:
			velocity = move_toward(velocity, 0.0, BRAKING * delta)


func _stopping() -> bool:
	return direction == 0.0 or _blocked()


func _two_steps() -> float:
	return lerpf(TWO_STEPS.x, TWO_STEPS.y, clampf((velocity - speed) / (sprint_speed - speed), 0.0, 1.0))


func _run_picture() -> int:
	return (RUN_FIRST + int(_stride * RUN_LEANS.size())) % RUN_LEANS.size()


## Places the picture, slanted from the feet up. Whole rows move, so every pixel stays a pixel.
func _bend(delta: float) -> void:
	var wanted := 0.0
	if state in [State.WALK, State.RUN]:
		wanted = LEAN * clampf((velocity - speed) / (sprint_speed - speed), 0.0, 1.0)
		if _stopping():
			wanted -= LEAN_BACK
	elif state == State.STOP and velocity > 0.0:
		wanted = -LEAN_BACK
	_lean = lerpf(_lean, wanted, 1.0 - exp(-delta * 14.0))
	var slant: float = (_lean - (RUN_LEANS[_run_picture()] if state == State.RUN else 0.0)) * facing
	if not state in [State.START, State.WALK, State.RUN, State.STOP, State.IDLE] or absf(slant) < 0.008:
		slant = 0.0
	slant += gun_lean * facing
	if _jolt > 0.0: # quickly there, slowly back
		_jolt = maxf(0.0, _jolt - delta / JOLT_FOR)
		slant += JOLTS * _jolt_way * sin(PI * pow(_jolt, 2.2))
	var at := Vector2(floorf(world_x) + roundf(slant * FEET), _ground - roundf(_depth * CLOSET_DEPTH + _back + lift()))
	transform = Transform2D(Vector2.RIGHT, Vector2(-slant, 1.0), at)
	if _falls >= 0.0:
		_fall(delta)


## Down on the knees, then over backwards round the heels, faster and faster, and once up again a little.
func _fall(delta: float) -> void:
	_falls += delta
	var knees := clampf(_falls / (FALLS_FOR * KNEES), 0.0, 1.0)
	_act.pictures = [0 if knees < 0.4 else 1] # hardly down, there the body already tips
	var over := clampf((_falls - FALLS_FOR * KNEES * 0.7) / (FALLS_FOR * (1.0 - KNEES * 0.7)), 0.0, 1.0)
	var angle := PI / 2.0 * over * over
	if _falls > FALLS_FOR:
		angle -= 0.09 * exp(-(_falls - FALLS_FOR) * 9.0) * absf(sin((_falls - FALLS_FOR) * 13.0))
	if over > 0.72: # the legs go straight
		_act.clip = "idle"
		_clip = "idle"
	var heels := Vector2(world_x - _jolt_way * 4.0, _ground + FEET - roundf(lift()))
	# On the ground half of the body's depth lies above the line of the feet.
	heels.y -= 9.0 * over
	transform = Transform2D(angle * _jolt_way, heels) * Transform2D(0.0, Vector2(_jolt_way * 4.0, -FEET))


func _face_about() -> void:
	facing = -facing
	velocity = -velocity
	_lean = 0.0


## True when there is only just enough room left to stop.
func _blocked() -> bool:
	var needed := velocity * velocity / (2.0 * (BRAKING if velocity <= speed else RUN_BRAKING)) + 2.0
	return world_x >= space.y - needed if (facing > 0.0) != _backs_off() else world_x <= space.x + needed


func _turn_round() -> void:
	if is_armed(): # the turns are drawn with arms, so the feet brake and push off while the gun swings round
		_face_about()
		_stride = fposmod(0.5 - _stride, 1.0)
		if state != State.WALK and state != State.RUN:
			_play(State.START, "start", 2)
	elif state == State.RUN:
		_play(State.PIVOT, "skid")
	elif velocity > PLANTS_ABOVE:
		_play(State.PIVOT, "cut")
	else:
		_play(State.TURN, "step")


func _step(new_state: State, clip: String, picture: int) -> void:
	_travelled = picture * STRIDE[clip]
	_play(new_state, clip)


func _play(new_state: State, clip: String, first := 0) -> void:
	state = new_state
	_clip = clip
	_first = first
	_time = 0.0
	_backwards = false


## Plays a movement in reverse, from picture `first` or from the end.
func _play_back(new_state: State, clip: String, first := -1) -> void:
	_play(new_state, clip, _count(clip) - 1 - first if first >= 0 else 0)
	_backwards = true


func _finished() -> bool:
	return _picture() >= _count(_clip)


## How many pictures into the movement, counted from where it starts, with a fraction.
func _picture() -> float:
	if not TURN_TIME.has(_clip):
		return _first + _time * RATE.get(_clip, 0.0)
	var count := float(_count(_clip))
	var length: float = TURN_TIME[_clip] * (CALM_TURN if is_hiding() else 1.0)
	var part: float = _first / count + _time / length
	return count * (part + 0.08 * sin(PI * minf(part, 1.0)))


func _count(clip: String) -> int:
	return Wardrobe.CLIPS[clip][1]


func _show() -> void:
	var count := _count(_clip)
	var index := floori(_travelled / STRIDE[_clip]) if STRIDE.has(_clip) else int(_picture())
	if state == State.WALK:
		index = int(_stride * count)
	elif state == State.RUN:
		index = _run_picture()
	elif state == State.TURN or state == State.PIVOT:
		var shown: Array = TURN_PICTURES[_clip]
		index = shown[mini(int(_picture() / count * shown.size()), shown.size() - 1)]
	if state == State.ACT:
		index = int(minf(_time / _act.time, 0.999) * count * _act.get("rounds", 1))
		index = count - 1 - index if _act.get("backwards", false) else index % count
		if _act.has("pictures"):
			index = _act.pictures[int(minf(_time / _act.time, 0.999) * _act.pictures.size())]
	index = mini(index, count - 1) if state in HOLDS else posmod(index, count)
	if _backwards:
		index = count - 1 - index
	frame = Wardrobe.CLIPS[_clip][0] + index
	flip_h = facing < 0.0
	looks_back = state in GLANCES and _clip in Wardrobe.GLANCES and looks_to == -facing and not (aims_to != 0.0 and is_armed())
	_put_on()
	if arms.visible:
		if ArmedLook.INSTEAD.has(_clip): # one holds one's breath without a hand
			frame = Wardrobe.CLIPS[ArmedLook.INSTEAD[_clip][0]][0]
		arms.position = near_shoulder()
		arms.scale.x = facing
		arms.set_layers(visibility_layer)
	if stains:
		queue_redraw()
