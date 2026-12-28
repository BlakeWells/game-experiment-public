class_name WoundWork
extends Handwork
## Treating a limb by hand, one step of Body.STEPS at a time: hold a wound shut, dab it clean, sew it, wind a bandage
## or a splint round it.

const LIMB := Vector2(10, 32)
const SORE := Vector2(80, 54)
const BLOOD := Color("7d1f1c")
const DARK_BLOOD := Color("56130f")
const DABS := 14
const WINDS := {"bandage": 3.0, "splint": 2.0}
const TOO_FAST := 2.6
const STITCHES := [Vector2(62, 49), Vector2(66, 60), Vector2(72, 48), Vector2(77, 60), Vector2(83, 48), Vector2(88, 60), Vector2(94, 49), Vector2(98, 58)]
const SLATS := [Vector2(48, 32), Vector2(48, 67)]

var step := ""
var injury: Body.Injury
## From 0 to 1.
var share := 0.0
var _dirt: Array[Vector2] = []
var _way := 0.0
var _slats: Array = [Vector2(6, 6), Vector2(70, 6)]
var _placed := 0
var _held := -1
var _winces := 0.0
var _rubbed := 0.0


static func treat(game: Game, what: Body.Injury, how: String, from: Control = null) -> WoundWork:
	var work := WoundWork.new()
	work.injury = what
	work.step = how
	work.screen = from
	work.on_done = game.body.treat.bind(what, how, game.inventory)
	if not Handwork.start(game, work):
		work.free()
		return null
	return work


func _begin() -> void:
	seed(injury.get_instance_id())
	for i in DABS:
		_dirt.append(SORE + Vector2(randf_range(-22, 22), randf_range(-13, 13)))
	randomize()
	hint = {"press": "Hold it down", "stitch": "Hold, from point to point", "bandage": "Hold it, wind it round", "splint": "Lay both on"}.get(step, "Hold, rub it clean")


func _work(delta: float) -> void:
	_winces = maxf(_winces - delta, 0.0)
	match step:
		"press":
			var on := grips and hand.distance_to(SORE) < 15.0
			_add(delta / (Body.STEPS.press.seconds * Careers.much("care")) if on else -delta * 0.2)
		"stitch": _sew()
		"bandage": _wind(delta)
		"splint":
			if _placed < 2:
				_lay_slats()
			else:
				_wind(delta)
		_: _dab()


func _slowly(delta: float) -> void:
	_add(delta / (Body.STEPS[step].seconds * 1.4 * game.needs.slowness() * Careers.much("care")))
	match step:
		"stitch": pass
		"splint": _placed = 2
		"bandage": pass
		_:
			while _dirt.size() > roundi((1.0 - share) * DABS):
				_dirt.pop_back()
	_way = share * WINDS.get(step, 1.0)


func _add(much: float) -> void:
	share = clampf(share + much, 0.0, 1.0)
	if share >= 1.0:
		finish()


func _dab() -> void:
	if not grips:
		return
	for spot in _dirt.duplicate():
		if hand.distance_to(spot) < 7.0 and moved.length() > 0.4:
			_dirt.erase(spot)
			_rubbed += 1.0
			if fmod(_rubbed, 4.0) == 0.0:
				sound("cloth", 0.25, 0.03)
	share = 0.0
	_add(1.0 - float(_dirt.size()) / DABS)


func _sew() -> void:
	var next := int(roundf(share * STITCHES.size()))
	if just_gripped and next < STITCHES.size() and hand.distance_to(STITCHES[next]) > 11.0 and hand.distance_to(SORE) < 26.0:
		_wince()
	if grips and next < STITCHES.size() and hand.distance_to(STITCHES[next]) < 4.5:
		sound("cloth", 0.2, 0.03)
		_add(1.0 / STITCHES.size())


## The needle went in at the wrong place.
func _wince() -> void:
	_winces = 0.3
	sound("breath_out", 0.6, 0.16)
	hint = "Not there"


func _wind(delta: float) -> void:
	if not grips:
		_speed = 0.0
		return
	var turn := went_round(SORE, delta)
	if speed() > TOO_FAST: # too loose, it slides off again
		_way = maxf(_way - 0.6, 0.0)
		_speed = 0.0
		grips = false
		hint = "Slower, or it won't hold"
	else:
		var before := int(_way * 2.0)
		_way = maxf(_way + absf(turn), 0.0)
		if int(_way * 2.0) > before:
			sound("cloth", 0.25, 0.03)
	share = 0.0
	_add(_way / WINDS[step])


func _lay_slats() -> void:
	if just_gripped:
		_held = -1
		for i in 2:
			if Rect2(_slats[i], Vector2(66, 9)).grow(3.0).has_point(hand) and not _slats[i] in SLATS:
				_held = i
	if grips and _held >= 0:
		_slats[_held] += moved
	elif _held >= 0:
		for place: Vector2 in SLATS:
			if not place in _slats and (_slats[_held] as Vector2).distance_to(place) < 14.0:
				_slats[_held] = place
				_placed += 1
				sound("soft", 0.3, 0.05)
				if _placed == 2:
					hint = "Hold it, wind it round"
				break
		_held = -1


func _paint() -> void:
	var limb := LIMB + Vector2(0, roundf(sin(_winces * 40.0) * 2.0) if _winces > 0.0 else 0.0)
	picture("limb", limb)
	_paint_wound(limb - LIMB)
	if step == "splint":
		for i in 2:
			picture("slat", SLATS[i] if _placed == 2 else _slats[i])
	if step in WINDS and (step == "bandage" or _placed == 2):
		_paint_winding()
	if step == "stitch":
		var done := int(roundf(share * STITCHES.size()))
		for i in STITCHES.size():
			block(Rect2(STITCHES[i] - Vector2(1, 1), Vector2(2, 2)), Color("2a1410") if i != done else Color("d8a45c"))
			if i > 0 and i < done:
				stroke(STITCHES[i - 1], STITCHES[i], Color("20242a"))
		if done > 0 and done < STITCHES.size() and not by_key:
			stroke(STITCHES[done - 1], hand, Color("20242a"))
		if not by_key:
			picture("needle", hand - Vector2(0, 11))
	elif not step in WINDS and step != "press" and not by_key:
		picture("wad", hand - Vector2(12, 9))
	if step == "press":
		block(Rect2(LIMB + Vector2(28, 54), Vector2(88, 3)), Color(1, 1, 1, 0.1))
		block(Rect2(LIMB + Vector2(28, 54), Vector2(roundf(88 * share), 3)), BLOOD.lightened(0.2))


func _paint_wound(off: Vector2) -> void:
	var at_it := SORE + off
	match injury.kind:
		"burn":
			block(Rect2(at_it - Vector2(20, 11), Vector2(40, 22)), Color("b5604a"))
			block(Rect2(at_it - Vector2(14, 14), Vector2(26, 27)), Color("b5604a"))
			block(Rect2(at_it - Vector2(12, 7), Vector2(22, 13)), Color("8e3b30"))
		"sprain", "fracture":
			block(Rect2(at_it - Vector2(17, 10), Vector2(34, 20)), Color("a9746b"))
			block(Rect2(at_it - Vector2(10, 7), Vector2(22, 14)), Color("7d5068"))
		_:
			var deep := injury.kind in ["deep", "shot"]
			var gap := (4.0 if deep else 2.0) * (1.0 - (share if step == "stitch" else 0.0))
			for x in range(-20, 21):
				var tall := gap * (1.0 - absf(x) / 21.0)
				block(Rect2(at_it + Vector2(x, x * 0.12 - tall), Vector2(1, tall * 2.0 + 1.0)), DARK_BLOOD if absf(x) < 12 else BLOOD)
			if injury.bleeding() > 0.0: # it runs down, less while somebody holds it
				var runs := 10.0 * (1.0 - share if step == "press" else 1.0)
				for i in 3:
					block(Rect2(at_it + Vector2(-9 + i * 8, 3), Vector2(2, minf(runs + i * 2.0, 13.0))), BLOOD)
	if not step in ["clean", "disinfect", "cool"]:
		return
	for spot in _dirt:
		block(Rect2(spot + off - Vector2(3, 2), Vector2(6, 4)), Color("4a3a2e") if step != "cool" else Color("9c4a3a"))
		block(Rect2(spot + off - Vector2(2, 3), Vector2(4, 6)), Color("4a3a2e") if step != "cool" else Color("9c4a3a"))


## Strip beside strip over the limb, and the roll itself, which goes out of sight behind it.
func _paint_winding() -> void:
	var white := Color("e2dccb") if Body.supply(step, game.inventory) != "cloth" else Color("8f8a7c")
	var wide: float = 56.0 / WINDS[step]
	for i in int(ceilf(WINDS[step])):
		var part := clampf(_way - i, 0.0, 1.0)
		if part <= 0.0:
			continue
		var tall := 38.0 * minf(part * 2.0, 1.0)
		var spot := Rect2(SORE.x - 28.0 + i * wide, LIMB.y + 3.0, wide + 1.0, tall)
		block(spot, white)
		block(Rect2(spot.position, Vector2(1, tall)), white.darkened(0.2))
		block(Rect2(spot.position + Vector2(0, tall - 4.0), Vector2(spot.size.x, 4)), white.darkened(0.14))
	var turn := fposmod(_way, 1.0)
	if _finished < 0.0 and (turn < 0.5 or not grips):
		picture("roll", Vector2(SORE.x - 28.0 + minf(_way, WINDS[step] - 0.1) * wide, LIMB.y - 6.0 + 40.0 * minf(turn * 2.0, 1.0)))
