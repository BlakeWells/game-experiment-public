class_name SetLights
extends RefCounted
## Battery lights that anybody can set up, switch, and take again: `game.set_lights`. One that stands is kept in Hauling.stands, as
## [KIND, x, y, side, {id, on, until or charge, by}]: `until` is the hour since the first day at which it is dark if nobody
## switches it off before, `charge` what is in it while it is off, `by` the id of whoever set it up, or "" for the survivor.
## They take the same batteries as everything else. What one looks like is a SetLight, what it lights a SetLamp.
##
## The warning lamp only glows while it waits. Whatever passes makes it swell and wail, and everybody hears that. It lets those pass
## who wear one of its tags: whoever set it up, and whom they live with or walk with.

const KIND := "set_light"
const WARNER := "warning_lamp"
## `lasts`: hours on one set of batteries. `sees`: how far to each side one sees by it, and how well (from 0 to 1). `on_it`: how much it
## is worth against the Mimic, where the beam of a flashlight is 1, and how far that goes. `where`: "wall" for what only sticks to
## a wall, "floor" for what only stands on the floor, "" for both, and tables too.
const ALL := {
	"puck_light": {name = "puck light", lasts = 40.0, sees = Vector2(230.0, 0.38), reads = 70.0, on_it = Vector2(90.0, 0.15), where = "",
		at = Vector2(0, 0), kind = PixelLight.Kind.GLOW, color = Color(1.0, 0.8, 0.5), reach = 60.0, energy = 0.5},
	"led_strip_blue": {name = "LED strip", lasts = 30.0, sees = Vector2(260.0, 0.34), reads = 60.0, on_it = Vector2(100.0, 0.15), where = "wall",
		at = Vector2(5, -1), kind = PixelLight.Kind.GLOW, color = Color(0.3, 0.68, 1.0), reach = 50.0, energy = 0.42, long = 56.0},
	"led_strip_pink": {name = "LED strip", lasts = 30.0, sees = Vector2(260.0, 0.34), reads = 60.0, on_it = Vector2(100.0, 0.15), where = "wall",
		at = Vector2(5, -1), kind = PixelLight.Kind.GLOW, color = Color(1.0, 0.34, 0.62), reach = 50.0, energy = 0.42, long = 56.0},
	"led_strip_green": {name = "LED strip", lasts = 30.0, sees = Vector2(260.0, 0.34), reads = 60.0, on_it = Vector2(100.0, 0.15), where = "wall",
		at = Vector2(5, -1), kind = PixelLight.Kind.GLOW, color = Color(0.32, 0.95, 0.5), reach = 50.0, energy = 0.42, long = 56.0},
	"lantern": {name = "lantern", lasts = 48.0, sees = Vector2(320.0, 0.5), reads = 95.0, on_it = Vector2(120.0, 0.25), where = "",
		at = Vector2(0, 2), kind = PixelLight.Kind.GLOW, color = Color(1.0, 0.76, 0.44), reach = 84.0, energy = 0.5},
	"work_light": {name = "work light", lasts = 12.0, sees = Vector2(420.0, 0.8), reads = 150.0, on_it = Vector2(240.0, 0.6), where = "floor",
		at = Vector2(0, -46), kind = PixelLight.Kind.SIDES, color = Color(0.84, 0.93, 1.0), reach = 330.0, energy = 1.25},
	WARNER: {name = "warning lamp", lasts = 72.0, sees = Vector2(170.0, 0.24), reads = 40.0, on_it = Vector2(60.0, 0.1), where = "",
		at = Vector2(0, -4), kind = PixelLight.Kind.GLOW, color = Color(1.0, 0.56, 0.14), reach = 58.0, energy = 0.6},
}
## Seconds that it takes to set one up, and to put in batteries.
const TAKES := 1.4
const TAKES_WORK_LIGHT := 3.0
const TAKES_BATTERIES := 1.6
## From this share of its batteries on it gets weaker, down to WEAKEST.
const FADES_FROM := 0.12
const WEAKEST := 0.4
## The warning lamp: seconds that it wails, seconds from one wail to the next, how loud those are, seconds until it is ready again,
## and what it gives off while it waits.
const WAILS := 14.0
const EVERY := 1.4
const LOUD := 1.5
const RESTS := 45.0
const WAITS_AT := 0.45
const SWELLS := 1.4
const WAITING_SWELLS := 5.0
## Seconds between two times that somebody asks what a noise like that is about, see Alife.noise.
const TOLD_EVERY := 5.0

## What wails: [path, row], and seconds left. The same for those that rest.
var _wails := []
var _rests := []
var _game: Game


func _init(game: Game) -> void:
	_game = game


static func is_one(item: Item) -> bool:
	return item != null and ALL.has(item.id)


## The first of these in a list of codes, or "".
static func in_pack(pack: Array, wanted: Callable = func(_id: String) -> bool: return true) -> String:
	for code: String in pack:
		var id := code.get_slice(":", 0)
		if ALL.has(id) and wanted.call(id):
			return code
	return ""


## From 0 to 1, what is left in the batteries of one that stands.
static func charge_of(about: Dictionary) -> float:
	return clampf((about.until - Glowstick.now) / ALL[about.id].lasts, 0.0, 1.0) if about.on else about.charge


static func is_lit(about: Dictionary) -> bool:
	return about.on and about.until > Glowstick.now


## How bright it is now, from 0 to 1.
static func shines(about: Dictionary) -> float:
	if not is_lit(about):
		return 0.0
	return lerpf(WEAKEST, 1.0, clampf(charge_of(about) / FADES_FROM, 0.0, 1.0)) * (WAITS_AT if about.id == WARNER and not about.get("wails", false) else 1.0)


static func turn(about: Dictionary, on: bool) -> void:
	var left := charge_of(about)
	about.on = on and left > 0.0
	about.charge = left
	about.until = Glowstick.now + left * ALL[about.id].lasts
	about.wails = false
	Brightness.stir()


static func fill(about: Dictionary) -> void:
	var was: bool = about.on
	about.on = false
	about.charge = 1.0
	turn(about, was)


## A new one that stands there. `at` is the upper left corner of its picture.
static func row_of(item: Item, at: Vector2, side: float, by: String) -> Array:
	var about := {id = item.id, on = false, until = 0.0, charge = maxf(item.charge, 0.0), by = by, wails = false}
	turn(about, true)
	return [KIND, at.x, at.y, side, about]


static func middle_of(row: Array) -> float:
	return row[1] + Gadgets.picture(row[4].id).get_width() / 2.0


static func put_up(level: Level, row: Array) -> void:
	if ALL.has(row[4].id):
		var made := SetLight.new()
		made.stand(row)
		level.add_child(made, true)


## All that stand in a place, or anywhere: [path, row].
func all(path := "") -> Array:
	var found := []
	for each: String in ([path] if path else _game.hauling.stands.keys()):
		for row: Array in _game.hauling.stands.get(each, []):
			if row[0] == KIND and ALL.has(row[4].id):
				found.append([each, row])
	return found


func add(path: String, row: Array) -> void:
	(_game.hauling.stands.get_or_add(path, []) as Array).append(row)
	if _game.is_loaded(path):
		put_up(_game.place_called(path), row)
	Brightness.stir(true)


## Takes it away from where it stands and returns the thing.
func remove(path: String, row: Array) -> Item:
	var item := Item.new(row[4].id)
	item.charge = charge_of(row[4])
	(_game.hauling.stands[path] as Array).erase(row)
	if _game.is_loaded(path):
		for node in _game.place_called(path).get_children():
			if node is SetLight and node.kept == row:
				node.remove_from_group("interactables")
				node.queue_free()
				node.lamp.kept = {} # it is dark at once, not only from the next frame on
	row[4].on = false
	Brightness.stir(true)
	return item


# --- by the survivor ------------------------------------------------------------------------------------------------------

func set_up(item: Item, at: Vector2, side: float) -> void:
	var level := _game.level
	var middle := at.x + Gadgets.picture(item.id).get_width() / 2.0
	_game.sounds.play("screw" if item.id == "work_light" else "soft", _game, middle, 0.25)
	_game.be_heard(_game.survivor.position, 0.08)
	await _game.stand_facing(_game.survivor.world_x, (TAKES_WORK_LIGHT if item.id == "work_light" else TAKES) * _game.needs.slowness())
	if _game.is_seized() or _game.level != level or not _game.gadgets._let_go_of(item):
		return
	add(level.scene_file_path, row_of(item, at, side, ""))
	_game.sounds.play("switch", _game, middle, 0.2)
	if item.charge <= 0.0:
		_game.say("It stays dark. The batteries are dead.")
	elif item.id == WARNER:
		_game.say("It's armed. Whatever comes past here, the whole floor will know.")


func take_down(row: Array) -> void:
	var item := Item.new(row[4].id)
	item.charge = charge_of(row[4])
	var hand: Array[Item] = [item]
	if not _game.inventory.take(hand, 0):
		_game.say("No room for it.")
		return
	remove(_game.level.scene_file_path, row)
	_game.sounds.play("soft", _game, middle_of(row), 0.25)
	_game.be_heard(_game.survivor.position, 0.05)


func switch(row: Array) -> void:
	turn(row[4], not row[4].on)
	_game.sounds.play("switch", _game, middle_of(row), 0.2)
	_game.be_heard(_game.survivor.position, 0.05)


func change_batteries(row: Array) -> void:
	_game.sounds.play("switch", _game, middle_of(row), 0.2)
	await _game.stand_facing(_game.survivor.world_x, TAKES_BATTERIES * _game.needs.slowness())
	if _game.is_seized() or not _game.inventory.has("batteries"):
		return
	_game.inventory.use_up("batteries")
	fill(row[4])
	turn(row[4], true)
	_game.say("New batteries. That lasts %s." % Item.time_left(ALL[row[4].id].lasts).to_lower())


# --- what they do ---------------------------------------------------------------------------------------------------------

func update(delta: float) -> void:
	for found: Array in all():
		var about: Dictionary = found[1][4]
		if about.on and about.until <= Glowstick.now:
			turn(about, false)
	for one: Dictionary in _wails.duplicate():
		var about: Dictionary = one.row[4]
		var before := ceilf(one.left / EVERY)
		one.left -= delta
		if one.left <= 0.0 or not is_lit(about):
			about.wails = false
			_wails.erase(one)
			_rests.append({row = one.row, left = RESTS})
		elif ceilf(one.left / EVERY) < before:
			_wail(one)
	for one: Dictionary in _rests.duplicate():
		one.left -= delta
		if one.left <= 0.0:
			_rests.erase(one)


## How much light of these is on the Mimic, where the beam of a flashlight is 1.
func on_it(place: String, x: float) -> float:
	var most := 0.0
	for found: Array in all(place):
		var how: Vector2 = ALL[found[1][4].id].on_it
		var away := absf(middle_of(found[1]) - x)
		if away < how.x:
			most = maxf(most, how.y * shines(found[1][4]) * smoothstep(how.x, how.x * 0.5, away))
	return most


func is_armed(row: Array) -> bool:
	return row[4].id == WARNER and is_lit(row[4]) and not row[4].wails and not _rests.any(func(one: Dictionary) -> bool: return is_same(one.row, row))


func armed() -> Array:
	return all().filter(func(found: Array) -> bool: return is_armed(found[1]))


## Whoever moved past one that is armed: anybody in the game, or the survivor.
func passes(found: Array, who: Object) -> void:
	if is_armed(found[1]) and not wears_tag(found[1][4].by, who):
		found[1][4].wails = true
		var one := {path = found[0], row = found[1], left = WAILS, told = 0.0}
		_wails.append(one)
		Brightness.stir()
		_wail(one)


## The household of whoever set it up, and those who walk with them.
func wears_tag(by: String, who: Object) -> bool:
	if by == "":
		return who == _game.survivor or who is Civilian and (_game.alife.partners.has(who) or who.living() and who.living().lives_with_player())
	var whose := _game.alife.person(by) as Civilian
	if whose == null:
		return false
	if who == _game.survivor:
		return _game.alife.partners.has(whose) or whose.living() and whose.living().lives_with_player()
	return who is Civilian and (who == whose or who.living() != null and who.living() == whose.living())


func _wail(one: Dictionary) -> void:
	var x := middle_of(one.row)
	_game.sounds.play_from(one.path, "siren", _game, x, 0.75)
	_game.mimic.hear(one.path, x, LOUD, true, Mimic.A_THING)
	one.told -= EVERY
	if one.told <= 0.0:
		one.told = TOLD_EVERY
		_game.alife.noise(one.path, x, LOUD, null, false, "bang")


## An alarm that wailed when the game was saved is quiet afterwards.
func from_save() -> void:
	_wails.clear()
	_rests.clear()
	for found: Array in all():
		found[1][4].wails = false
