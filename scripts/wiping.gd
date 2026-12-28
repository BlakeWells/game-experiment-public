class_name Wiping
extends Node2D
## The survivor's traces on the floor of this place, reading them, and getting rid of them: hold the right mouse button on one
## to read it. Only with cleaning switched on (`Attention.cleans`) one within reach is wiped away as well. A cloth is quicker and quieter. Blood needs a cloth or water, or it only smears.

## How far the survivor reaches, and how close to a mark the eyes have to rest.
const ARM := 64.0
## What a mark looks like to somebody who has not learned it: up to so many hours, and the words.
const GUESSES := [[0.12, "fresh"], [0.6, "still quite fresh, maybe minutes"], [1.6, "not old, maybe an hour"], [3.5, "a while old, maybe 2 or 3 hours"],
	[8.0, "older, maybe 5 hours"], [17.0, "old, maybe half a day"], [32.0, "old and dry, maybe a day"]]
const RESTS := 20.0
const NOT_READ := ". Looking closer"
const CLOTH := 0.55
const RUBS := 0.16
const RUBS_WITH_CLOTH := 0.05
const RUB_EVERY := 0.45
## What cleaning things are good for: `reach` to either side of the mark, how long it takes compared to bare hands,
## and how loud it is. A broom has to be in the hands. While it is, walking slowly with cleaning switched on sweeps as well.
const TOOLS := {
	"broom": {kinds = ["scuff", "run", "print", "dirt", "hair"], reach = 130.0, takes = 1.2, loud = 0.12},
	"hand_broom": {kinds = ["scuff", "run", "print", "dirt", "hair"], reach = 50.0, takes = 0.8, loud = 0.08},
	"cleaner": {kinds = ["blood", "bloody", "sweat", "wet", "touch", "dirt"], reach = 30.0, takes = 0.5, loud = 0.06},
}
const SWEEPS_EVERY := 26.0
const SWEEPS_OFF := 0.85
const INKS := {
	"scuff": Color("14161a"), "print": Color("1a1a1c"), "sweat": Color("9fb4bd"), "hair": Color("120e0c"),
	"blood": Color("4a1512"), "bloody": Color("6a1814"), "wet": Color("8fa8b3"), "dirt": Color("3a2f24"),
	"touch": Color("a9b0b0"), "run": Color("a39a88"), "ooze": Color("08080b"),
}

const RUBBER := Color("08080a")
## The lines that one sole leaves: how far down, and from where to where along the mark.
const SKID_LINES := [[-1, 0.12, 0.7], [0, 0.0, 1.0], [2, 0.05, 0.85]]
const FOOT := Color("07060a")
const DRAG := Color("45110f")
## Blood that has dried.
const DRY := Color("2a1812")
## Below this much sanity there are footprints that nobody left. They are gone when one looks closely.
const IMAGINES := 0.4
const IMAGINED := 11

## Those that nobody left fade while the real one is in the same place: it leaves its own, and they show where it goes.
const FADES_IN := 1.5
var _doubts := 1.0
## The mark being looked at or wiped, and how far that has got.
var target := {}
var done := 0.0
## How much of it has been read, from 0 to 1. A clever survivor is quicker, see Stats.
var has_read := 0.0
## "" for one of the survivor's marks, "strange" for one of the Mimic's, "covered" for what is left of a wiped one.
var target_is := ""
var _to_rub := 0.0
var _swept_x := INF
var _game: Game


func setup(game: Game) -> void:
	_game = game
	visibility_layer = PixelRenderer.ART


## Call every frame, after looking closely.
func update(delta: float) -> void:
	queue_redraw()
	var mimic := _game.mimic
	_doubts = move_toward(_doubts, 0.0 if mimic.state != Mimic.State.AWAY and mimic.place == _game.level.scene_file_path else 1.0, delta / FADES_IN)
	_sweep_along()
	var found := _under_the_eyes()
	if not is_same(found, target):
		target = found
		done = 0.0
		has_read = 0.0
	if target:
		var before := has_read
		has_read = minf(1.0, has_read + delta / (Stats.reads_for() * _game.needs.slowness()))
		if has_read >= 1.0 and before < 1.0:
			Stats.practise(_game, "mark", 1.0, "mark %s %d %.2f" % [target.kind, roundi(target.x), target.at])
	if target.is_empty() or not can_wipe():
		done = 0.0
		return
	var survivor := _game.survivor
	survivor.crouching = true
	var cloth := _game.inventory.has("cloth")
	var tool: Dictionary = TOOLS.get(tool_for(target.kind), {})
	done += delta / (Traces.KINDS[target.kind].wipes * (tool.takes if tool else (CLOTH if cloth else 1.0)) * _game.needs.slowness()) * Stats.wipes()
	_to_rub -= delta
	if _to_rub <= 0.0:
		_to_rub = RUB_EVERY
		_game.be_heard(survivor.position, tool.loud if tool else (RUBS_WITH_CLOTH if cloth else RUBS))
		_game.sounds.play("soft", _game, target.x, 0.2)
	if done >= 1.0:
		_finish(cloth)


## The best cleaning thing at hand for a mark, or "".
func tool_for(kind: String) -> String:
	for id: String in TOOLS:
		if kind in TOOLS[id].kinds and (_has_broom() if id == "broom" else _game.inventory.has(id)):
			return id
	return ""


func _has_broom() -> bool:
	return _game.inventory.hands.any(func(item: Item) -> bool: return item != null and item.id == "broom")


## With a broom in the hands, slowly, eyes on the floor: the stretch behind is swept.
func _sweep_along() -> void:
	var survivor := _game.survivor
	if not _game.attention.cleans or _game.attention.amount < 0.8 or not _has_broom() or absf(survivor.velocity) < 4.0 or survivor.state == Survivor.State.RUN:
		_swept_x = INF
		return
	if _swept_x == INF:
		_swept_x = survivor.world_x
	if absf(survivor.world_x - _swept_x) < SWEEPS_EVERY:
		return
	_game.traces.scrub(_game.level.scene_file_path, _swept_x, survivor.world_x, SWEEPS_OFF, TOOLS.broom.kinds)
	_swept_x = survivor.world_x
	_game.be_heard(survivor.position, TOOLS.broom.loud)
	_game.sounds.play("soft", _game, survivor.world_x, 0.25)


## Cleaning is switched on, and it is within reach, standing still.
func can_wipe() -> bool:
	return _game.attention.cleans and not _game.attention.is_on_button(_game._mouse) and not target.is_empty() and target_is in ["", "soaked"] and absf(target.x - _game.survivor.world_x) < ARM and absf(_game.survivor.velocity) < 4.0 and _game.survivor.direction == 0.0


func _under_the_eyes() -> Dictionary:
	var best := {}
	if _game.attention.amount < 0.8:
		return best
	var gaze := _game.attention.gaze
	if gaze.distance_to(_game.unsteady_aim()) > RESTS: # still turning round to it
		return best
	var thing := _game.attention.focused
	var rests := RESTS if thing == null else minf(RESTS, (thing.global_position + thing.mark_at).distance_to(gaze)) # whatever is closer to the eyes
	for mark: Dictionary in _game.traces.in_place(_game.level.scene_file_path):
		var far := _spot(mark).distance_to(gaze)
		if far < (_spot(best).distance_to(gaze) if best else rests) and shows(mark) > 0.0:
			best = mark
	target_is = ""
	if best:
		return best
	if thing == null or _game.attention.cleans:
		best = _game.bullets.scars.soaked.mark_at(_game.level, gaze)
		if best:
			target_is = "soaked"
			return best
	for mark: Dictionary in _game.traces.strange_in(_game.level.scene_file_path):
		if Vector2(mark.x, mark.y).distance_to(gaze) < (Vector2(best.x, best.y).distance_to(gaze) if best else rests) and Stats.notices(Stats.mine("intelligence"), mark.kind, _game.traces.now() - mark.at):
			best = mark
			target_is = "strange"
	if best:
		return best
	for mark: Dictionary in _covered():
		if _spot(mark).distance_to(gaze) < (_spot(best).distance_to(gaze) if best else rests):
			best = mark
			target_is = "covered"
	return best


## What was wiped away here and still tells this survivor something.
func _covered() -> Array:
	return _game.traces.covered.get(_game.level.scene_file_path, []).filter(func(mark: Dictionary) -> bool:
		return mark.kind != "litter" and _game.traces.left(mark) > 0.0 and Stats.finds_covered(Stats.mine("intelligence"), mark))


func _spot(mark: Dictionary) -> Vector2:
	return Vector2(mark.x, mark.y - (107.0 if mark.kind == "touch" else 0.0))


func _finish(cloth: bool) -> void:
	done = 0.0
	var id := tool_for(target.kind)
	if target_is == "soaked":
		_wipe_thing(cloth or id != "" or _game.inventory.has("water"))
		if id == "cleaner":
			_use_up_cleaner()
	elif id:
		_game.traces.scrub(_game.level.scene_file_path, target.x - TOOLS[id].reach, target.x + TOOLS[id].reach, 1.0, TOOLS[id].kinds.filter(func(kind: String) -> bool: return not kind in Traces.BLOODY))
		_game.traces.remove(_game.level.scene_file_path, target)
		if id == "cleaner":
			_use_up_cleaner()
	elif target.kind in Traces.BLOODY and not cloth and not _game.inventory.has("water") and not target.get("smeared", false):
		target.strong *= 0.5
		target.smeared = true
		_game.say("It only smears. I need a cloth, or water.")
	elif target.kind in Traces.BLOODY and target.get("smeared", false) and not cloth and not _game.inventory.has("water"):
		pass
	else:
		_game.traces.remove(_game.level.scene_file_path, target)
	target = {}


func _use_up_cleaner() -> void:
	_game.inventory.wear_down("cleaner")
	if not _game.inventory.has("cleaner"):
		_game.say("That was the last of the cleaner.")


## All the blood on the thing that is being looked at.
func _wipe_thing(well: bool) -> void:
	var is_cloth := Soaked.made_of(Hauling.picture_of(target.sprite)) == Soaked.Made.CLOTH
	if not _game.bullets.scars.soaked.wipe(_game.level, target, well):
		_game.say("It only smears. I need a cloth, or water.")
	elif is_cloth:
		_game.say("The rest has soaked in. It won't come out.")


## What a mark is called, and what can be done about it.
func words() -> String:
	var name_of: String = (Traces.STRANGE if target_is == "strange" else Traces.KINDS)[target.kind].name
	if target.get("blood", 0.0) > 0.0:
		name_of = "A bare foot, in blood. Too long."
	if target_is == "covered":
		name_of = "Wiped away. " + name_of
	if has_read < 1.0 and not can_wipe():
		return name_of.trim_suffix(".") + NOT_READ
	if has_read >= 1.0:
		var told := tells(target.at, target.x, target.side)
		name_of = name_of.trim_suffix(".") + (". " + told.left(1).to_upper() + told.substr(1) if target_is == "strange" else ", " + told)
		if target_is != "soaked" and Stats.knows_who(Stats.mine("perception"), _game.traces.now() - target.at):
			var by := _game.traces.left_by(target, target_is == "strange")
			name_of += ". " + by if by else ""
	if not target_is in ["", "soaked"]:
		return name_of
	if can_wipe():
		return name_of + {"broom": ". Sweeping.", "hand_broom": ". Brushing it away.", "cleaner": ". Spraying and wiping."}.get(tool_for(target.kind), ". Wiping it away.")
	return name_of + (". Too far away." if _game.attention.cleans and absf(target.x - _game.survivor.world_x) >= ARM else "")


## How old something is and which way they went, as well as this survivor can tell.
func tells(at: float, x: float, side: float) -> String:
	var level := Stats.mine("intelligence")
	var told := Stats.read(level, maxf(0.0, _game.traces.now() - at), side, Stats.seed_of({at = at, x = x}))
	var old := "no idea how old"
	if told.age >= 0.0:
		old = _exactly(told.age) if level >= Stats.KNOWS_AGE or told.age <= Stats.RECENT else _roughly(told.age)
	return old + ("" if told.side == 0.0 else ((", going " if told.sure else ", maybe going ") + ("right" if told.side > 0.0 else "left")))


## Only a clever survivor can tell it that well.
static func _exactly(age: float) -> String:
	if age < 1.0:
		return "fresh, not a minute old" if age < 1.0 / 60.0 else "%d min old" % roundi(age * 60.0)
	return "%d h %02d min old" % [int(age), int(fmod(age, 1.0) * 60.0)] if age < 24.0 else "%d days and %d h old" % [int(age / 24.0), int(fmod(age, 24.0))]


## Everybody else has a feeling and a round number, like with the temperature.
static func _roughly(felt: float) -> String:
	for one: Array in GUESSES:
		if felt < one[0]:
			return one[1]
	return "very old, maybe days"


## How plainly it can be seen, from 0 to 1. A flattened can is not a mark on the floor: it shows itself.
func shows(mark: Dictionary) -> float:
	return 0.0 if mark.kind == "litter" else mark.strong * sqrt(_game.traces.left(mark))


func _draw() -> void:
	if _game == null or _game.level == null:
		return
	_draw_strange()
	for mark: Dictionary in _covered():
		_draw_mark(mark, Color(INKS[mark.kind], 0.3 * _looked_at(mark)))
	for mark: Dictionary in _game.traces.in_place(_game.level.scene_file_path):
		var plain := shows(mark)
		if plain <= 0.0:
			continue
		var looked := _looked_at(mark)
		var clear := plain * lerpf(0.5, 1.0, looked)
		if mark.kind in ["run", "bloody"]: # nobody has to look for those
			clear = plain
		if mark == target:
			clear *= 1.0 - 0.8 * done
		var ink: Color = INKS[mark.kind]
		if mark.kind in Traces.BLOODY:
			ink = DRY.lerp(ink, _game.traces.wet(mark))
		_draw_mark(mark, Color(ink, clear))


func _draw_strange() -> void:
	var here := _game.level.scene_file_path
	for mark: Dictionary in _game.traces.strange_in(here):
		var clear: float = mark.strong * sqrt(_game.traces.strange_left(mark))
		if mark.kind == "foot":
			_draw_foot(mark, clear)
		else:
			_draw_drag(mark, clear)
	for mark: Dictionary in imagined(here):
		_draw_foot(mark, 0.75 * (1.0 - _looked_at(mark)) * _doubts)


func _looked_at(mark: Dictionary) -> float:
	return _game.attention.rests_on(Vector2(mark.x, mark.y))


## The same ones for a whole hour, in one line, as if it had just walked there.
func imagined(place: String) -> Array:
	var sanity: float = _game.needs.levels.sanity
	if sanity >= IMAGINES or not _game.building.knows(place): # on a balcony there is no way it could have gone
		return []
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([place, int(_game.traces.now())])
	if dice.randf() > 0.35 + 0.65 * (1.0 - sanity / IMAGINES):
		return []
	var side := 1.0 if dice.randf() < 0.5 else -1.0
	var x := dice.randf_range(150.0, maxf(_game.level.width - 150.0, 151.0))
	var all := []
	for i in roundi(IMAGINED * (1.0 - 0.6 * sanity / IMAGINES)):
		all.append({x = x + side * i * 38.0, y = 313.0 + (i % 2) * 6.0 - _game.level.height_at(x + side * i * 38.0), side = side, shape = i})
	return all.filter(func(mark: Dictionary) -> bool: return mark.x > _game.level.walk_from + 10.0 and mark.x < _game.level.walk_to - 10.0)


func _draw_foot(mark: Dictionary, clear: float) -> void:
	var at := Vector2(mark.x, mark.y).floor()
	var side: float = mark.side if mark.side != 0.0 else 1.0
	var ink := FOOT.lerp(DRY.lerp(INKS.bloody, _game.traces.wet(mark)), minf(1.0, mark.blood * 1.5)) if mark.get("blood", 0.0) > 0.0 else FOOT
	ink = Color(ink, clear)
	draw_rect(Rect2(at - Vector2(6, 0), Vector2(12, 2)), ink)
	draw_rect(Rect2(at + Vector2(-4, 2), Vector2(8, 1)), Color(ink, clear * 0.6))
	for i in 3: # toes, much too long
		var out := 5 + (int(mark.shape) + i) % 3
		draw_rect(Rect2(at + Vector2(6 if side > 0.0 else -6 - out, i * 2 - 2), Vector2(out, 1)), ink)


func _draw_drag(mark: Dictionary, clear: float) -> void:
	var at := Vector2(mark.x, 315.0 - _game.level.height_at(mark.x)).floor()
	var shape: int = mark.shape
	var ink := DRAG
	if mark.kind == "smear": # red at first, brown as it dries
		ink = DRAG.lerp(Color(0.42, 0.05, 0.05), _game.traces.wet(mark))
	elif mark.kind == "ooze":
		ink = INKS.ooze
	for i in 4:
		var from := (shape * (i + 2)) % 9
		draw_rect(Rect2(at + Vector2(from - 16, i * 2 - 3), Vector2(24 - (shape + i * 5) % 8, 2 if i in [1, 2] else 1)), Color(ink, clear * (0.9 if i in [1, 2] else 0.55)))


## Where two soles slid: thin black lines of rubber side by side, dark where the shoe gripped, that bend a little and run out
## the way they went. A grey film of dust lies along them, so they can be seen on a dark floor too.
func _draw_skid(at: Vector2, shape: int, side: float, ink: Color) -> void:
	for foot in 2:
		var from := at + Vector2(-side * foot * (19 + shape % 6), foot * 5 - 4)
		var long := 36 + (shape * 3 + foot * 7) % 15
		var bend := (1.0 if shape % 2 else -1.0) * (2.0 + (shape + foot) % 2)
		for i in long:
			var gone := float(i) / long
			var spot := from + Vector2(side * i, roundf(bend * gone * gone))
			var grips := minf(1.0, (i + 1) / 5.0) * (1.0 - gone)
			draw_rect(Rect2(spot + Vector2(0, -1), Vector2(1, 4)), Color(RUBBER, ink.a * 0.3 * grips))
			for line: Array in SKID_LINES:
				if gone >= line[1] and gone <= line[2]:
					draw_rect(Rect2(spot + Vector2(0, line[0]), Vector2.ONE), Color(RUBBER, ink.a * lerpf(0.9, 0.2, (gone - line[1]) / (line[2] - line[1]))))
			if gone > 0.1 and gone < 0.8:
				draw_rect(Rect2(spot + Vector2(0, 3), Vector2.ONE), Color(ink, ink.a * 0.3 * (1.0 - gone)))


func _draw_mark(mark: Dictionary, ink: Color) -> void:
	var at := Vector2(mark.x, mark.y).floor()
	var shape: int = mark.shape
	var side: float = mark.side if mark.side != 0.0 else 1.0
	match mark.kind:
		"sweat":
			for i in 2 + shape % 3:
				draw_rect(Rect2(at + Vector2((shape * (i + 3)) % 11 - 5, (shape * (i + 1)) % 4), Vector2(1 + (shape + i) % 2, 1)), ink)
		"hair":
			for i in 7:
				draw_rect(Rect2(at + Vector2(i, roundf(sin((i + shape) * 0.7) * 1.4)), Vector2.ONE), ink)
		"blood":
			var wide := 2 + shape % 3
			if mark.get("smeared", false):
				draw_rect(Rect2(at - Vector2(6, 0), Vector2(13, 1)), Color(ink, ink.a * 0.7))
				draw_rect(Rect2(at - Vector2(4, 1), Vector2(8, 1)), Color(ink, ink.a * 0.5))
				return
			draw_rect(Rect2(at, Vector2(wide, 1)), ink)
			draw_rect(Rect2(at + Vector2(1, 1), Vector2(maxi(wide - 2, 1), 1)), ink)
			draw_rect(Rect2(at + Vector2(side * (4 + shape % 3), shape % 2), Vector2.ONE), ink)
		"touch": # at the height of a hand
			for i in 4:
				draw_rect(Rect2(at + Vector2(i * 3 - 6, -108 - (shape + i) % 3), Vector2(2, 3)), Color(ink, ink.a * 0.5))
		"scuff":
			draw_rect(Rect2(at, Vector2(7 + shape % 5, 1)), ink)
			draw_rect(Rect2(at + Vector2(2, 1), Vector2(4 + shape % 3, 1)), Color(ink, ink.a * 0.6))
		"run":
			_draw_skid(at, shape, side, ink)
		"bloody": # a whole sole in blood, with gaps where the tread is, and less of it with each step
			if mark.get("smeared", false):
				draw_rect(Rect2(at - Vector2(9, 0), Vector2(18, 2)), Color(ink, ink.a * 0.6))
				return
			var worn: float = mark.strong
			for part: Array in [[1, 0, 8, 1], [0, 1, 10, 1], [1, 2, 8, 1], [-7, 0, 4, 1], [-7, 1, 5, 1], [-7, 2, 4, 1]]:
				draw_rect(Rect2(at + Vector2(part[0] if side > 0.0 else -part[0] - part[2], part[1]), Vector2(part[2], 1)), Color(ink, ink.a * (1.0 if part[1] == 1 or worn > 0.6 else 0.5)))
			if worn > 0.8: # it still drips
				draw_rect(Rect2(at + Vector2(-side * (10 + shape % 3), 1 + shape % 2), Vector2.ONE), ink)
		_: # a sole, seen flat: the ball of the foot and the heel
			draw_rect(Rect2(at + Vector2(3 * side, 0), Vector2(6, 2)), ink)
			draw_rect(Rect2(at + Vector2(-3 * side, 0), Vector2(3, 2)), Color(ink, ink.a * 0.8))
