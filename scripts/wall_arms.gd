class_name WallArms
extends KnifeArms
## Somebody who has lost their mind, up against a wall: the forehead or both fists beat on it, then they lean there and mumble, or
## hold their head. Like WorkArms it is one body that leans over feet that stay, and arms moved by code, so it fits all clothes and
## builds and nothing flickers. For another motion add a line in MOTIONS_AT; nothing is drawn. Bangs in DeedsOfMadness says when.

## So far in front of whoever stands there the wall is, also for those with a belly: the picture is moved until they touch it.
const WALL := 36.0
## Rooms end so far behind where one can walk.
const BEHIND_WALK := 26.0
const ROOMS_FROM := 66.0
## How high above the floor a forehead and two fists hit it.
const HIGH := {"bangs_head": 119.0, "bangs_fists": 110.0}
## The picture that the legs come from, where the belt sits on them (see KnifeLook.POSES), and how much further away from the wall
## the forehead stays.
const STANCES := {"close": [0, Vector2(52, 64), 0.0], "braced": [132, Vector2(57, 67), 10.0]}
## The back leans from here to there. From which lean on the head is turned how far: thrown back first, and then down, so that the
## forehead gets there before the nose.
const LEANS := Vector2(-0.2, 0.36)
const LEAN := 0.04
const NODS := [[-1.0, -0.2], [-0.1, 0.0], [0.06, 0.3]]
## Seconds, how far the back leans, the near palm and how that hand points, the far palm and how that points. Palms are counted
## from where the wall and the floor of the picture's top meet, so 0 is the wall itself, or with `on_head` from the middle of the
## head, or with `hangs` the near one from its shoulder. `hits`: when it is heard; whatever moves towards such a second gets faster until then.
const MOTIONS_AT := {
	"bangs_head": {stance = "close", hits = [1.02], steps = [
		[0.0, 0.12, Vector2(-3, 46), -1.35, Vector2(-3, 38), -1.35],
		[0.55, -0.12, Vector2(-3, 46), -1.35, Vector2(-3, 38), -1.35],
		[0.84, -0.2, Vector2(-3, 46), -1.3, Vector2(-3, 38), -1.3],
		[1.02, 0.36, Vector2(-3, 46), -1.45, Vector2(-3, 38), -1.45],
		[1.2, 0.36, Vector2(-3, 46), -1.45, Vector2(-3, 38), -1.45],
		[1.42, 0.24, Vector2(-3, 46), -1.4, Vector2(-3, 38), -1.4],
		[1.75, 0.24, Vector2(-3, 46), -1.4, Vector2(-3, 38), -1.4],
		[2.3, 0.12, Vector2(-3, 46), -1.35, Vector2(-3, 38), -1.35],
	]},
	"bangs_fists": {stance = "braced", hits = [0.4, 0.85, 1.75], steps = [
		[0.0, 0.08, Vector2(-34, 14), -1.7, Vector2(-14, 32), -0.9],
		[0.22, 0.04, Vector2(-40, 9), -2.0, Vector2(-13, 32), -0.9],
		[0.4, 0.24, Vector2(-1, 29), -0.3, Vector2(-16, 28), -1.0],
		[0.5, 0.24, Vector2(-1, 29), -0.3, Vector2(-24, 18), -1.4],
		[0.67, 0.08, Vector2(-12, 32), -0.9, Vector2(-36, 9), -1.9],
		[0.85, 0.24, Vector2(-16, 31), -1.0, Vector2(-1, 26), -0.3],
		[0.95, 0.24, Vector2(-18, 29), -1.1, Vector2(-1, 26), -0.3],
		[1.3, -0.08, Vector2(-44, 8), -2.0, Vector2(-38, 6), -1.9],
		[1.55, -0.16, Vector2(-48, 7), -2.1, Vector2(-42, 5), -2.0],
		[1.75, 0.32, Vector2(-1, 32), -0.2, Vector2(-1, 25), -0.2],
		[2.05, 0.32, Vector2(-1, 33), -0.2, Vector2(-1, 26), -0.2],
		[2.7, 0.08, Vector2(-34, 14), -1.7, Vector2(-14, 32), -0.9],
	]},
	"leans": {stance = "close", hangs = true, hits = [], steps = [
		[0.0, 0.36, Vector2(3, 32), 1.6, Vector2(-3, 40), -1.5],
		[1.6, 0.32, Vector2(4, 32), 1.5, Vector2(-3, 40), -1.5],
		[2.4, 0.36, Vector2(3, 32), 1.6, Vector2(-3, 45), -1.4],
		[3.6, 0.32, Vector2(2, 32), 1.7, Vector2(-3, 48), -1.3],
		[4.8, 0.36, Vector2(3, 32), 1.6, Vector2(-3, 40), -1.5],
	]},
	"clutches": {stance = "close", on_head = true, hits = [], steps = [
		[0.0, 0.08, Vector2(-2, 2), -2.0, Vector2(4, -2), -2.0],
		[0.5, -0.04, Vector2(-2, 1), -2.1, Vector2(4, -3), -2.1],
		[1.0, 0.12, Vector2(-1, 2), -2.0, Vector2(4, -2), -2.0],
		[1.4, 0.0, Vector2(-2, 1), -2.1, Vector2(4, -3), -2.1],
		[2.0, 0.12, Vector2(-1, 2), -2.0, Vector2(4, -2), -2.0],
		[2.6, 0.08, Vector2(-2, 2), -2.0, Vector2(4, -2), -2.0],
	]},
}
## Where the middle of the head and the forehead are in the picture from the side.
const HEAD := Vector2(57, 16)
const NECK := Vector2(52, 29)
const BROW := Vector2(62, 15)
## From one motion into the next.
const GLIDES := 0.35

static var _bodies := {}
static var _cells := []
static var _firsts := {}

## Where the forehead is in the picture that is shown.
var brow := Vector2i.ZERO
var _motion := ""
var _leans := 0.0
var _ahead := 0.0
var _changed := INF


## The walls at the ends of a room, each [where to stand, which way it is, where it begins]. Halls go on round the corner, and stairs,
## closets and the open air have none that one could stand at.
static func walls(game: Game, place: String) -> Array:
	var level := game.place_called(place)
	var found := []
	if level == null or level.outdoors or level.low or game.building.is_hall(place):
		return found
	if level.left_to == "" and level.walk_from == ROOMS_FROM:
		found.append([level.walk_from - BEHIND_WALK + WALL, -1.0, level.walk_from - BEHIND_WALK])
	if level.right_to == "" and game.building.width(place) - level.walk_to == ROOMS_FROM:
		found.append([level.walk_to + BEHIND_WALK - WALL, 1.0, level.walk_to + BEHIND_WALK])
	return found


## All seconds of a motion that are heard.
static func hits(motion: String) -> Array:
	return MOTIONS_AT[motion].hits


static func lasts_for(motion: String) -> float:
	return MOTIONS_AT[motion].steps[-1][0]


## How many times it was heard until then.
static func heard(motion: String, time: float) -> int:
	var takes := lasts_for(motion)
	var many := int(time / takes) * hits(motion).size()
	for at: float in hits(motion):
		many += int(fposmod(time, takes) >= at)
	return many


## Made when somebody dressed like that first needs it: the look, and by stance how far the forehead gets in it.
static func look_of(about: Dictionary, key: String) -> Array:
	if not _bodies.has(key):
		_list_cells()
		var look := KnifeLook.make(about, _cells, _cells.map(func(_cell: Array) -> bool: return false))
		var sheet := look.sheet.get_image()
		var fronts := {}
		for stance: String in STANCES:
			var last: int = _firsts[stance] + _count() - 1
			var wide := Wardrobe.FRAME.x + 2 * KnifeLook.ROOM
			fronts[stance] = sheet.get_region(Rect2i(last * wide, 0, wide, 30)).get_used_rect().end.x - KnifeLook.ROOM
		_bodies[key] = [look, fronts]
	return _bodies[key]


static func _count() -> int:
	return roundi((LEANS.y - LEANS.x) / LEAN) + 1


static func _list_cells() -> void:
	if _cells:
		return
	for stance: String in STANCES:
		_firsts[stance] = _cells.size()
		for i in _count():
			var leans := LEANS.x + i * LEAN
			_cells.append([STANCES[stance][0], STANCES[stance][1], leans, Vector2i(1, 0), NODS.filter(func(from: Array) -> bool: return leans >= from[0])[-1][1]])


## One moment of a motion: [how far the back leans, near palm, its way, far palm, its way].
static func moment(motion: String, time: float) -> Array:
	var steps: Array = MOTIONS_AT[motion].steps
	time = fposmod(time, steps[-1][0])
	var i := 0
	while i < steps.size() - 2 and time >= steps[i + 1][0]:
		i += 1
	var one: Array = steps[i]
	var next: Array = steps[i + 1]
	var part: float = (time - one[0]) / (next[0] - one[0])
	part = part * part if next[0] in hits(motion) else smoothstep(0.0, 1.0, part)
	return [lerpf(one[1], next[1], part), one[2].lerp(next[2], part), lerp_angle(one[3], next[3], part), one[4].lerp(next[4], part), lerp_angle(one[5], next[5], part)]


func put_away() -> void:
	super()
	_motion = ""


## `time` since the motion began. Whoever is shown must stand WALL in front of the wall.
func beat(body: Sprite2D, made: Array, side: float, motion: String, time: float, delta: float) -> void:
	var look: KnifeLook = made[0]
	var how: Dictionary = MOTIONS_AT[motion]
	var now := moment(motion, time)
	if motion != _motion:
		_changed = GLIDES if _motion else 0.0
		_motion = motion
	_changed = maxf(0.0, _changed - delta)
	_leans = lerpf(_leans, now[0], 1.0 - exp(-delta * 12.0)) if _changed > 0.0 else now[0]
	var number := clampi(roundi((_leans - LEANS.x) / LEAN), 0, _count() - 1)
	var cell: int = _firsts[how.stance] + number
	var pose: Array = _cells[cell]
	body.texture = look.sheet
	body.vframes = 1
	body.hframes = _cells.size()
	body.frame = cell
	body.rotation = 0.0
	body.flip_h = side < 0.0
	var wall := WALL + Wardrobe.FRAME.x / 2.0
	var ahead: float = wall - made[1][how.stance] - STANCES[how.stance][2]
	_ahead = lerpf(_ahead, ahead, 1.0 - exp(-delta * 12.0)) if _changed > 0.0 else ahead
	ahead = roundf(_ahead)
	body.position = Vector2(ahead * side, -Folk.FEET)
	var shoulder := KnifeLook.spot(pose, KnifeLook.SHOULDER + Vector2(EatingLook.SHOULDERS.get(look.build, Vector2i.ZERO))).round()
	var from := Vector2(wall - ahead, 0.0) - shoulder
	if how.get("on_head", false):
		from = KnifeLook.spot(pose, NECK) + (HEAD - NECK).rotated(pose[4]) + Vector2(1, 0) - shoulder
	brow = Vector2i((KnifeLook.spot(pose, NECK) + (BROW - NECK).rotated(pose[4]) + Vector2(1 + KnifeLook.ROOM, 0)).round())
	bends = 1.0
	tilts = 0.0
	_reach_for(body, look.pieces, side, shoulder - Vector2(Wardrobe.FRAME) / 2.0, [now[1] + (Vector2.ZERO if how.get("hangs", false) else from), now[2], now[3] + from, now[4]], delta if _changed > 0.0 else INF)
	_knife.visible = false
