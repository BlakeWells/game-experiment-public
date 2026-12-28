class_name Pistol
extends Control
## The survivor's own gun: the P12 pistol, the MP5 of a soldier, or the shotgun of the police, see Guns. It is held ready like something to throw: with
## 1 to 4, or "Hold ready" in the bag. Then the right mouse button aims it, also on the move, the left one shoots, the MP5 as
## long as it is down, and R changes the magazine for a fuller one. Without such a one loose rounds are pressed into a
## magazine by hand, see MagazineWork. Shells go straight into the shotgun until it is needed.
## A shot is heard on every floor. It makes the mimic flinch and never kills it, but a few hits in a row send it off for a
## while. Whoever stands in the way is hit as well.
##
## What it looks like is up to GunHands. With `old_way` the pistol is held as it was before there were such hands: standing still,
## with one arm, in the pictures of a throw.

const ID := "p12"
const LOUD := 3.0
const CLICK_LOUD := 0.22
const LOADS_LOUD := 0.14
## The light of a shot swells and fades, never more than twice in a second. A gun that keeps on glows evenly meanwhile.
const FADES := 2.4
const GLOWS_ON := 0.85
## Shots in a row are one noise to whoever hears them, told again after so many seconds.
const RATTLES := 0.35
## In one frame at most, however long that took.
const AT_ONCE := 3
## How fast the barrel comes down again, and seconds after the last shot.
const SINKS := 5.0
const SINKS_AFTER := 0.14
const GLOW := 0.35
## Seconds to bring it up and until the hand is steady.
const RISES := 0.16
const STEADY := 0.8
## Pixels up and down at the target that nobody can help.
const UNSTEADY := 5.0
## Walking behind it makes the hand so much less steady.
const WALKING := 0.45
const REACH := 400.0
## Nobody aims at a lock for longer than this without a shot at it.
const OPENS_FOR := 9.0
const STEEPEST := 0.95
## Loose rounds, in seconds: until the first one, for each, and to shut it.
const FILL := {out = 0.3, each = 0.55, shuts = 0.35}
## When a sound begins before what it belongs to.
const SOUND_LEADS := 0.02

## art/p12.png: the slide shut, on its way and back, and the magazine.
const PICTURES := preload("res://art/p12.png")
const FRAME := Vector2(32, 22)
const SHUT := 0
const HALFWAY := 1
const BACK := 2
## Where it is held, and where the barrel ends.
const GRIP := Vector2(9, 12)
const MUZZLE := Vector2(29, 7)
## The old way: the arm in the pictures of a throw, raised, straight and lowered, and where its hand is.
const ARM := {5: Vector2(46, -26), 6: Vector2(45, -21), 7: Vector2(35, -10)}
const OLD_RAISED := -0.2
const OLD_LOWERED := 0.26
const OLD_STEEPEST := 0.55

## The pistol in the mimic's room, and what there is for it on floor 26: place, what holds it, and what is put there.
const LIES := [["apt_2406", "Heap1", "p12"], ["apt_2601", "Stash3", "bullets_45:4"], ["apt_2603", "Stash5", "p12_magazine:6"],
	["apt_2606", "Stash3", "bullets_45:4"]]

## LOADS: rounds go into a magazine by hand, see MagazineWork.
enum Does {NOTHING, AIMS, SWAPS, FILLS, LOADS}

## Kept until the program ends. The switch is in the test console, under Items.
static var old_way := false

var does := Does.NOTHING
## The gun in the hands, or the last one: a line of Guns.ALL.
var kind: Dictionary = Guns.ALL.p12
## Down is positive.
var angle := 0.0
## The side it is aimed at.
var aims_to := 1.0
var hands: GunHands
## The gate whose lock is shot off without the mouse, until it is open, see shoot_open. Or null.
var opens: Gate
var _opens_for := 0.0
var _game: Game
## Only for the old way.
var _gun := Sprite2D.new()
var _light := PixelLight.new()
var _for := 0.0
var _since_shot := INF
var _blaze := 0.0
var _arm := 6
var _told := false
## The magazine that is on its way in, and whether the slide has to be pulled.
var _next: Item
var _racks := false
var _filled := 0
## The button stays down behind a gun that keeps on.
var _pulls := false
## How far the shots in a row have lifted the barrel.
var _climbed := 0.0
var _since_heard := INF
## Seconds since the pump was grabbed, or before that happens by itself after a shot.
var _cycle := INF
## It was loaded from empty: no shell is in the barrel until it is pumped.
var _unready := false
## R came while the pump was still moving: it loads right after that.
var _then_loads := false
## R came while aiming: the right button, still down, does not stop the loading. The left one does, or the right one anew.
var _loads_on := false
var _in_hand: Item
## What rounds are pressed into, and whether that is this gun and nothing was in it.
var _loaded_by_hand: Item
var _was_empty := false
## Smoke still comes out of the barrel for so many seconds after a shot, one wisp after the other.
const SMOKES := Vector2(0.1, 0.75)
const WISPS := 0.07
var _wisp := 0.0
## A case bounces so often, and keeps so much of its speed each time.
const BOUNCES := 2
const BOUNCES_WITH := Vector2(0.55, 0.38)
## In the air: puffs of smoke, each [where, way, age, how wide], and the cases, each [where, way, age, bounces, place, where the floor is].
var _puffs := []
var _cases := []


func setup(game: Game) -> void:
	_game = game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gun.texture = PICTURES
	_gun.hframes = 4
	_gun.centered = false
	_gun.visible = false
	_gun.visibility_layer = game.survivor.visibility_layer # light on its edges, as on the body
	game.world.add_child(_gun)
	game.world.move_child(_gun, game.survivor.get_index()) # the hand is around it
	hands = GunHands.new(game, self)
	var air := Node2D.new()
	air.visibility_layer = PixelRenderer.ART
	air.z_index = 3
	air.draw.connect(_draw_air.bind(air))
	air.name = "GunAir"
	game.world.add_child(air)
	_air = air
	_light.kind = PixelLight.Kind.GLOW
	_light.reach = 62.0
	_light.energy = 0.0
	_light.color = Color(1.0, 0.86, 0.62)
	_light.needs_power = false
	_light.can_falter = false
	_light.switched_on = false
	game.world.add_child(_light)


## Puts what LIES here into its place. Call it for a place that was just made, before a saved game fills it in.
static func lay(level: Level, path: String) -> void:
	for one: Array in LIES if GameMap.has_extras() else []:
		var stash := level.get_node_or_null(one[1]) as Stash if one[0] == Building.short(path) else null
		if stash and stash.holds.size() < Stash.SPOTS:
			stash.holds = stash.holds + PackedStringArray([one[2]])


## For a game that was saved before there was a pistol: into the places that were entered already. Call it once.
static func lay_late(game: Game) -> void:
	for one: Array in LIES:
		var path := Building.place(one[0])
		if not game.kept_places.has(path):
			continue
		var level := game.place_called(path)
		var stash := level.get_node_or_null(one[1]) as Stash
		if stash == null: # the heap was taken away
			Stash.drop(level, Item.new(one[2]), 420.0)
		elif null in stash.items:
			stash.items[stash.items.find(null)] = Item.new(one[2])
			stash.redraw()


## The gun, while it is the thing held ready.
func gun() -> Item:
	var item := _game.throwing.item
	return item if Guns.is_gun(item) else null


func is_silenced() -> bool:
	return gun() != null and gun().silenced


## The pistol alone can still be held as it was.
func is_old() -> bool:
	return old_way and kind == Guns.ALL.p12


func is_ready() -> bool:
	return gun() != null and _game.can_throw() and not _game.watching_someone()


## The right button is down.
func wants_to_aim() -> bool:
	return is_ready() and not Handwork.is_going_on() and (opens != null or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not Input.is_physical_key_pressed(KEY_ALT))


func is_aiming() -> bool:
	return does == Does.AIMS


func is_busy() -> bool:
	return does != Does.NOTHING


func is_quick() -> bool:
	return absf(_game.survivor.velocity) > Survivor.WALKS_BELOW


## Whether the body is where the gun can be used.
func _can_go_on() -> bool:
	return is_ready() and (_game.survivor.is_holding_out() if is_old() else hands.has_it())


## A gun that is carried and loaded, the one in the hands first, then what needs the fewest shots for a lock. Or null.
static func for_locks(game: Game) -> Item:
	var all := game.inventory.carried().filter(func(item: Item) -> bool: return Guns.is_gun(item) and item.rounds > 0)
	if game.throwing.item in all:
		return game.throwing.item
	all.sort_custom(func(one: Item, other: Item) -> bool: return shots_for_lock(one) < shots_for_lock(other))
	return all[0] if all else null


static func shots_for_lock(item: Item) -> int:
	var data: Dictionary = Guns.ALL[item.id]
	return ceili(1.0 / (Gate.LOCK_LOSES[data.bullet] * data.get("pellets", 1)))


## Raises the gun at the lock and shoots until it is open, the gun is empty or the survivor does something else.
func shoot_open(gate: Gate) -> void:
	var item := for_locks(_game)
	if item == null or not gate.can_be_shot():
		return
	if gun() != item:
		_game.throwing.ready_up(item)
	opens = gate
	_opens_for = 0.0


func _open_lock(delta: float) -> void:
	if opens == null:
		return
	_opens_for += delta
	if not is_instance_valid(opens) or not opens.is_inside_tree() or not opens.can_be_shot() or not is_ready() or _game.survivor.direction != 0.0 or _opens_for > OPENS_FOR or gun().rounds <= 0:
		if is_instance_valid(opens) and is_ready() and gun().rounds <= 0 and opens.can_be_shot():
			_game.say("Empty. And the lock still holds.")
		opens = null
	elif is_aiming() and _for > STEADY * 0.7 and _game.bullets.line.aimed_at() == opens:
		shoot()
		_pulls = false


func update(delta: float) -> void:
	_open_lock(delta)
	_for += delta
	_since_shot += delta
	_since_heard += delta
	if gun() and kind != Guns.ALL[gun().id]: # another one, out of the bag
		_stop()
		kind = Guns.ALL[gun().id]
		hands.hold(kind)
		_since_shot = INF
		_climbed = 0.0
		_then_loads = false
		_cycle = INF
		_unready = false
	if _in_hand != gun():
		_in_hand = gun()
		if _in_hand and _in_hand.rounds > 0:
			_pump()
	_work_pump(delta)
	if not _is_at_it():
		_blaze = move_toward(_blaze, 0.0, delta * FADES)
	if _since_shot > SINKS_AFTER:
		_climbed *= exp(-delta * SINKS)
	var survivor := _game.survivor
	survivor.armed = is_ready() and not is_old()
	if is_busy() and not _can_go_on():
		_stop()
	_loads_on = _loads_on and does == Does.FILLS and wants_to_aim()
	if does == Does.LOADS:
		_wait_for_hands()
	elif does == Does.SWAPS:
		_swap(delta)
	elif wants_to_aim() and not (does == Does.FILLS and (_loads_on or not _between_rounds())):
		if is_aiming() or (hands.has_it() if not is_old() else is_busy() or survivor.is_free() and absf(survivor.velocity) < 5.0):
			if not is_aiming():
				_start(Does.AIMS)
			_take_aim(delta)
			_keep_on()
	elif is_aiming():
		if not is_old() or _since_shot > 0.3:
			_stop()
	elif does == Does.FILLS:
		_fill(delta)
	hands.update(delta)
	_show(delta)
	scale = Vector2.ONE * BagScreen.zoom_for(_game.size)
	visible = is_ready()
	queue_redraw()


func _start(what: Does) -> void:
	does = what
	_for = 0.0
	if what == Does.AIMS:
		if _unready:
			_pump()
		aims_to = _game.survivor.look_side()
		angle = 0.0
	if is_old():
		_arm = 7
		_game.survivor.hold_out(_game.survivor.look_side(), _arm)


func _stop() -> void:
	if is_old() and _game.survivor.is_holding_out():
		_game.survivor.let_go()
	does = Does.NOTHING
	_next = null
	_pulls = false


## `_for` went past this moment just now.
func _passed(moment: float, delta: float) -> bool:
	return _for >= moment and _for - delta < moment


func _take_aim(delta: float) -> void:
	var survivor := _game.survivor
	var time := GameSpeed.seconds()
	var target := (opens.lock_box().get_center() if opens else _game.unsteady_aim()) + Vector2(0.0, sin(time * 1.7) + 0.5 * sin(time * 0.9 + 1.0)) * UNSTEADY * Careers.much("sway")
	var side := 1.0 if target.x >= survivor.world_x else -1.0
	if side != aims_to and absf(target.x - survivor.world_x) < 12.0:
		side = aims_to # not to and fro when the mouse is on the body
	if side != aims_to:
		_for = 0.0
	aims_to = side
	if is_old():
		_take_old_aim(target, delta)
		return
	# The barrel lies above the grip, so the arms have to point a little lower than the eye.
	var above: float = kind.grip.y - kind.muzzle.y
	var away := (target - hands.shoulder()) * Vector2(side, 1.0) - Guns.turns_around(kind, angle)
	away.x = maxf(away.x, 24.0)
	var wanted := away.angle() + asin(clampf(above / away.length(), 0.0, 0.9))
	angle = lerpf(angle, clampf(wanted - _climbed, -STEEPEST, STEEPEST), 1.0 - exp(-delta * 16.0))


func _take_old_aim(target: Vector2, delta: float) -> void:
	var away := target - _game.survivor.position - Vector2(aims_to * 12.0, ARM[6].y)
	var wanted := clampf(atan2(away.y, maxf(absf(away.x), 30.0)), -OLD_STEEPEST, OLD_STEEPEST)
	angle = lerpf(angle, wanted, 1.0 - exp(-delta * 16.0))
	if _for < RISES:
		_arm = 7
	elif angle < OLD_RAISED - (0.0 if _arm == 5 else 0.04):
		_arm = 5
	elif angle > OLD_LOWERED + (0.0 if _arm == 7 else 0.04):
		_arm = 7
	elif angle > OLD_RAISED + 0.04 and angle < OLD_LOWERED - 0.04 or _arm == 7 and angle < 0.0:
		_arm = 6
	_game.survivor.hold_out(aims_to, _arm)


## Makes a gun with a pump ready to shoot.
func _pump() -> void:
	if kind.has("cycle"):
		_unready = false
		_cycle = 0.0
		_click(kind.cocks)


func _work_pump(delta: float) -> void:
	if not kind.has("cycle") or _cycle == INF:
		return
	var before := _cycle
	_cycle += delta
	if before < 0.0 and _cycle >= 0.0: # after a shot
		_click(kind.slides, 0.8)
	if before < kind.cycle.back and _cycle >= kind.cycle.back and _since_shot < kind.again:
		_throw_out_case(hands.muzzle())
	if _cycle > kind.cycle.done:
		_cycle = INF
		if _then_loads:
			_then_loads = false
			press_reload()


func _throw_out_case(from: Vector2) -> void:
	from.x -= (Guns.SILENCER_LONG if is_silenced() else 0.0) * _game.survivor.facing
	var place := _game.level.scene_file_path
	_cases.append([from - Vector2(_game.survivor.facing, 1.0) * kind.case_from, Vector2(-_game.survivor.facing * randf_range(40.0, 85.0), randf_range(-150.0, -95.0)), 0.0, 0, place, _game.bullets.feet_at(place, from.x) + randf_range(-5.0, 6.0)])


## Between two shots of one pull.
func _is_at_it() -> bool:
	return kind.keeps_on and _since_shot >= 0.0 and _since_shot < kind.again * 1.7


## The rest of what one long pull fires. The time that is left over counts, so that it is as fast at any number of frames.
func _keep_on() -> void:
	_pulls = _pulls and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	for i in AT_ONCE:
		if not _pulls or _since_shot < kind.again or _for < RISES:
			return
		var over := minf(_since_shot - kind.again, kind.again)
		shoot()
		_since_shot += over if _pulls else 0.0


## The left button. False when this is not the moment for it.
func shoot() -> bool:
	_loads_on = false
	if not is_aiming() or _for < RISES or _since_shot < kind.again or _cycle != INF:
		return false
	var survivor := _game.survivor
	_since_shot = 0.0
	_pulls = kind.keeps_on and gun().rounds > 0
	if gun().rounds <= 0:
		_since_shot = kind.again - 0.25 # a click is no light
		_game.sounds.play("pin_slips", _game, survivor.world_x, 0.7)
		_game.be_heard(survivor.position, CLICK_LOUD)
		if not _told:
			_told = true
			_game.say(_words_for_empty())
		return true
	_told = false
	gun().rounds -= 1
	_blaze = Guns.SILENCED_GLOWS if is_silenced() else GLOWS_ON if kind.keeps_on else 1.0
	var from := muzzle()
	var steady := clampf(_for / STEADY, 0.0, 1.0) * lerpf(1.0, WALKING, clampf(absf(survivor.velocity) / 50.0, 0.0, 1.0))
	var off := lerpf(kind.spread.x, kind.spread.y, steady)
	var way := angle + randf_range(-off, off)
	# It kicks: steady again only after a moment.
	_for = RISES if kind.unsteadies < 0.0 else maxf(RISES, minf(_for, STEADY) - kind.unsteadies)
	_climbed = minf(_climbed + kind.climbs.x * (0.7 if survivor.crouching else 1.0), kind.climbs.y)
	hands.kick()
	if _puffs.size() < 4: # one cloud, however many shots
		_puffs += [[from, Vector2(aims_to * 34.0, -7.0).rotated(angle * aims_to), -0.07, 2.0], [from, Vector2(aims_to * 12.0, -15.0), -0.12, 2.0]]
	if kind.has("cycle"):
		_cycle = -kind.cycle.after
	else:
		_throw_out_case(from)
	_game.sounds.play(kind.silenced if is_silenced() else kind.shot, _game, from.x, Guns.SILENCED_SOUNDS if is_silenced() else 0.95)
	if not kind.keeps_on or _since_heard > RATTLES:
		_since_heard = 0.0
		var loud := Guns.SILENCED_LOUD if is_silenced() else LOUD
		_game.show_sound(from, loud)
		_game.be_heard(survivor.position, loud, true)
	var meant := _game.bullets.line.aimed_at()
	var gap := maxf(14.0, (_game.aim.x - from.x) * aims_to)
	var lands := 0.0 if meant or kind.has("pellets") or opens else _game.bullets.lands_behind(survivor, _game.level.scene_file_path, from, from + Vector2(aims_to, tan(way)) * gap)
	_game.bullets.fire(survivor, _game.level.scene_file_path, from, from + Vector2(aims_to, tan(way)) * REACH, kind.bullet, kind.get("pellets", 1), 1.0, true, meant, false, lands)
	return true


## What a shot from there would go into: somebody, a door, or the name of a part of the room. Or null.
func would_hit(from: Vector2, way: float) -> Variant:
	return _game.bullets.first_in_line(_game.survivor, _game.level.scene_file_path, from, Vector2(_game.survivor.facing, tan(way)))


## Where the barrel ends now.
func muzzle() -> Vector2:
	if not is_old():
		return hands.muzzle()
	var side := _game.survivor.facing
	return _hand() + (Vector2((MUZZLE.x - GRIP.x) * side, MUZZLE.y - GRIP.y)).rotated(_tilt() * side)


## The slide goes back with every shot, and stays there when that was the last round.
func picture() -> int:
	if gun() == null:
		return kind.shut
	if kind.has("cycle"):
		return Guns.pump_picture(kind, _cycle)
	var swap: Dictionary = kind.swap
	if gun().bare and _since_shot >= 0.1 or does == Does.LOADS and _loaded_by_hand == gun():
		return kind.bare if kind.bare != kind.shut or gun().rounds > 0 else kind.back
	if does == Does.SWAPS and _for > swap.out and _for < swap.goes_in:
		return kind.bare if kind.bare != kind.shut or gun().rounds > 0 else kind.back
	if _since_shot < 0.06 or does == Does.SWAPS and _racks and _for > swap.slides - 0.05 and _for < swap.slides + 0.09:
		return kind.back
	if _since_shot < 0.12:
		return kind.halfway
	return kind.back if gun().rounds <= 0 and not (does == Does.SWAPS and _racks and _for >= swap.slides) else kind.shut


# --- loading -----------------------------------------------------------------------------------------------------------

## The fullest magazine that is carried, if it holds more than the one in the gun.
func _fuller() -> Item:
	var best: Item = null
	for item: Item in _game.inventory.carried():
		if kind.magazine and item.id == kind.magazine and item.rounds > (best.rounds if best else (Guns.in_magazine(gun()) if gun() and not gun().bare else 0)):
			best = item
	return best


## What loose rounds go into: the fullest magazine that has room, so that the gun can still shoot meanwhile, or its own.
func _to_load() -> Item:
	if kind.magazine == "" or not _game.inventory.has(kind.bullets):
		return null
	var best: Item = null
	for item: Item in _game.inventory.carried():
		if item.id == kind.magazine and item.rounds < kind.holds and (best == null or item.rounds > best.rounds):
			best = item
	return best if best else gun() if not gun().bare and gun().rounds < kind.holds else null


func _words_for_empty() -> String:
	if _fuller() or kind.magazine == "" and _game.inventory.has(kind.bullets):
		return "Empty."
	if _to_load():
		return "Empty. I have to load the magazine by hand."
	return "Empty. And no magazine." if gun().bare else "Empty. And nothing to put in it."


## Loose rounds, one by one, into a magazine or into the one of the gun in the hands.
func load_by_hand(item: Item, over: Control = null) -> bool:
	if not MagazineWork.can_load(item, _game.inventory):
		return false
	var work := MagazineWork.of(item)
	work.screen = over
	if not Handwork.start(_game, work):
		work.free()
		return false
	_loaded_by_hand = item
	_was_empty = gun() == item and item.rounds <= 0
	if over == null and is_ready() and not is_old() and hands.has_it():
		_start(Does.LOADS)
		if item == gun():
			_click(kind.out)
	return true


## How far the thumb is down, from 0 to 1.
func presses() -> float:
	var work := Handwork.current as MagazineWork if Handwork.is_going_on() else null
	return work.pressed() if work else 0.0


## Once the magazine is put down: back into the gun with it, if it is the better one.
func _wait_for_hands() -> void:
	if Handwork.is_going_on():
		return
	var own := _loaded_by_hand == gun()
	_loaded_by_hand = null
	_stop()
	if not own:
		if _fuller():
			press_reload()
		return
	_click(kind.goes_in)
	if _was_empty and gun().rounds > 0:
		_since_shot = 0.05 # the slide comes forward
		_click(kind.slides)


## R. True when it did something with the gun.
func press_reload() -> bool:
	if not is_ready():
		return false
	if is_busy() and does != Does.AIMS or _cycle != INF:
		_then_loads = _then_loads or _cycle != INF
		return true
	if kind.magazine == "" and gun().rounds >= kind.holds or is_old() and (is_aiming() or not _game.survivor.is_free()) or not is_old() and not hands.has_it():
		return is_aiming()
	_next = _fuller()
	if _next == null and kind.magazine:
		var item := _to_load()
		if item == null:
			return is_aiming()
		if _game.survivor.direction != 0.0:
			_game.say("I have to stand still to load a magazine.")
			return true
		return load_by_hand(item) or is_aiming()
	if _next == null and not _game.inventory.has(kind.bullets):
		return is_aiming()
	_racks = gun().rounds <= 0
	_unready = _unready or _racks and kind.has("cycle")
	_filled = 0
	_loads_on = wants_to_aim()
	_start(Does.SWAPS if _next else Does.FILLS)
	return true


func _click(what: String, loud := 0.6) -> void:
	if what == "":
		return
	_game.sounds.play(what, _game, _game.survivor.world_x, loud)
	_game.be_heard(_game.survivor.position, LOADS_LOUD)


## The old magazine goes back into the pocket with whatever is left in it.
func _swap(delta: float) -> void:
	var swap: Dictionary = kind.swap
	if is_old() and _game.survivor.direction != 0.0 and _for < swap.goes_in: # off, with what is in it
		_stop()
		return
	if _passed(swap.out - SOUND_LEADS, delta):
		_click(kind.out)
	if _passed(swap.goes_in - SOUND_LEADS, delta):
		_click(kind.goes_in)
		if _next and _next in _game.inventory.carried():
			_game.inventory.replace(_next, Guns.change(gun(), _next))
			_told = false
	if _racks and _passed(swap.slides - 0.06, delta):
		_click(kind.slides)
	if _for >= (swap.done if _racks else swap.done_early):
		_stop()


func _between_rounds() -> bool:
	return _for < FILL.out or fposmod(_for - FILL.out, FILL.each) < 0.12


func _fill(delta: float) -> void:
	if is_old() and _game.survivor.direction != 0.0:
		_stop()
		return
	if _passed(FILL.out - SOUND_LEADS, delta):
		_click(kind.out)
	if _filled >= 0:
		if _for >= FILL.out + FILL.each * (_filled + 1):
			_filled += 1
			gun().rounds += 1
			_told = false
			_game.inventory.use_up(kind.bullets)
			_click(kind.get("loads", "pin_sets"), 0.45)
			if gun().rounds >= kind.holds or not _game.inventory.has(kind.bullets):
				if _unready:
					_pump()
				elif not kind.has("cycle"):
					_click(kind.slides if _racks else kind.goes_in)
				_filled = -1
				_next = null
				_for = 0.0
				does = Does.NOTHING
				if is_old():
					_game.survivor.let_go()


# --- how it looks ------------------------------------------------------------------------------------------------------

func _hand() -> Vector2:
	var at: Vector2 = ARM[_arm]
	return (_game.survivor.position + Vector2(at.x * _game.survivor.facing, at.y)).floor()


func _tilt() -> float:
	return angle - 0.22 * _blaze * _blaze if does == Does.AIMS else -0.35


func _show(delta: float) -> void:
	var side := _game.survivor.facing
	_gun.visible = is_old() and is_busy() and _game.survivor.visible
	if _gun.visible:
		place(_gun, _hand(), side, _tilt() * side)
		_gun.frame = picture()
	for puff: Array in _puffs:
		puff[2] += delta
		if puff[2] > 0.0:
			puff[0] += puff[1] * delta
			puff[1] *= exp(-delta * 3.0)
	_puffs = _puffs.filter(func(puff: Array) -> bool: return puff[2] < 0.6)
	for case: Array in _cases:
		case[2] += delta
		case[1].y += 520.0 * delta
		case[0] += case[1] * delta
	_cases = _cases.filter(_is_flying)
	_wisp -= delta
	if is_aiming() and _since_shot > SMOKES.x and _since_shot < SMOKES.y and _wisp <= 0.0 and not kind.keeps_on:
		_wisp = WISPS
		_puffs.append([muzzle(), Vector2(randf_range(-3.0, 3.0), -20.0), 0.0, 1.0])
	_air.queue_redraw()
	# It swells and fades like the light of the soldiers' guns, so that a shot is never a flash.
	_light.energy = move_toward(_light.energy, _blaze * GLOW * PixelLight.restless, delta * 1.8)
	_light.switched_on = _light.energy > 0.01
	if is_aiming():
		_light.position = muzzle().floor()


## Bounces a case off the floor. It stays where it comes to rest, or where it was when somebody left that place.
func _is_flying(case: Array) -> bool:
	if case[4] == _game.level.scene_file_path and case[0].y < case[5]:
		return true
	case[0].y = case[5]
	if case[3] < BOUNCES and case[4] == _game.level.scene_file_path:
		case[3] += 1
		case[1] *= Vector2(BOUNCES_WITH.x, -BOUNCES_WITH.y)
		return true
	_game.bullets.scars.brass_lies(case[4], case[0])
	return false


## Whoever holds it in one hand at `at`.
static func place(what: Sprite2D, at: Vector2, side: float, turn: float) -> void:
	what.position = at
	what.rotation = turn
	what.flip_h = side < 0.0
	what.offset = Vector2(-GRIP.x if side > 0.0 else GRIP.x - FRAME.x, -GRIP.y)


var _air: Node2D


## Fire at the barrel, smoke and the case that flies off.
func _draw_air(on: Node2D) -> void:
	if (_since_shot < 0.13 or _is_at_it()) and _blaze > 0.0 and is_aiming() and not is_silenced():
		var glows := Color(1.0, 0.82, 0.5, 0.5 if kind.keeps_on else 0.75 * (1.0 - _since_shot / 0.13)) # evenly, no flicker
		var at := muzzle()
		var way := Vector2.from_angle(angle) * Vector2(aims_to, 1.0)
		var shape: Array = [3, 5, 5, 3, 3, 2, 1, 1] if kind.keeps_on else [3, 5, 7, 7, 5, 5, 3, 3, 2, 1, 1, 1]
		for i in shape.size():
			var thick: int = shape[i]
			on.draw_rect(Rect2((at + way * i).floor() - Vector2(0, thick / 2), Vector2(1, thick)), glows)
		if not kind.keeps_on: # white inside
			for i in 6:
				on.draw_rect(Rect2((at + way * i).floor() - Vector2(0, 1), Vector2(1, 3 if i in [1, 2, 3] else 1)), Color(1.0, 0.96, 0.84, glows.a))
	for puff: Array in _puffs:
		if puff[2] > 0.0:
			var wide: float = puff[3] + floorf(puff[2] * 5.0 * puff[3])
			on.draw_rect(Rect2(puff[0].floor() - Vector2.ONE * floorf(wide / 2.0), Vector2(wide, maxf(1.0, wide - 1.0))), Color(0.72, 0.72, 0.75, 0.3 * (1.0 - puff[2] / 0.6)))
	for case: Array in _cases:
		on.draw_rect(Rect2(case[0].floor(), Vector2(2, 1) if int(case[2] * 14.0) % 2 else Vector2(1, 2)), kind.get("case_ink", Color(0.8, 0.62, 0.3)))


## The corners around whoever would be hit, and what is in the magazine, beside the pockets, how many loose rounds there are, and a mark for each magazine.
func _draw() -> void:
	if _game == null or gun() == null:
		return
	_game.bullets.line.draw_mark(self, scale.x)
	var whole := (_game.size / scale).floor()
	var at := Vector2(floorf(whole.x / 2.0 - 2.0 * (Throwing.CELL.x + 3.0)) - 74.0, whole.y - 22.0)
	var step := 4 if kind.holds <= 12 else 2
	at.x -= kind.holds * step - 48
	for i: int in kind.holds:
		var box := Rect2(at + Vector2(i * step, 0), Vector2(step / 2, 7))
		draw_rect(Rect2(box.position + Vector2.ONE, box.size), Color(0, 0, 0, 0.35))
		draw_rect(box, Color(0.85, 0.66, 0.32, 0.8) if i < Guns.in_magazine(gun()) else Color(BagScreen.LINE, 0.15 if gun().bare else 0.6))
	if kind.magazine: # the one in the barrel, on its own
		var box := Rect2(at - Vector2(step + 3, 0), Vector2(step / 2, 7))
		draw_rect(Rect2(box.position + Vector2.ONE, box.size), Color(0, 0, 0, 0.35))
		draw_rect(box, Color(0.85, 0.66, 0.32, 0.8) if gun().rounds > 0 else Color(BagScreen.LINE, 0.6))
	var more := _game.inventory.count(kind.bullets)
	if more:
		draw_string(BagScreen.FONT, at + Vector2(kind.holds * step + 3, 8), str(more), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(BagScreen.INK, 0.6))
	var spares := _game.inventory.carried().filter(func(item: Item) -> bool: return item.id == kind.magazine)
	for i in spares.size():
		var full: float = float(spares[i].rounds) / kind.holds
		draw_rect(Rect2(at + Vector2(i * 6, -9), Vector2(4, 6)), Color(BagScreen.LINE, 0.6))
		draw_rect(Rect2(at + Vector2(i * 6, -3 - ceilf(6.0 * full)), Vector2(4, ceilf(6.0 * full))), Color(0.85, 0.66, 0.32, 0.6))
