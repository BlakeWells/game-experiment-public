class_name NetScan
extends RefCounted
## NETSCAN, the hacker's own app on the phone. One sweep shows what answers on this floor: which locks are shut, the
## radios of the soldiers, and one thing without an owner. A sweep takes some seconds and part of the battery, it can be
## heard, and what has no owner may notice who is asking.

const TAKES := 3.0
const COSTS := 0.06
const LOUD := 0.32
## How likely the thing learns where the sweep came from, if it is on the same floor.
const NOTICED := 0.3
## So many metres does a hall pixel make.
const METRES := 0.028
const GREEN := Color("6fbf8f")
const RADIO := Color("8fb4d6")
const STRANGE := Color("e0835f")
const BUTTON := Rect2(41, 206, 60, 14)

var share := -1.0
## What the last sweep found, and when: {floor, hour, locks: {room: shut}, dots: [[spot, colour]], lines: [[words, colour]]}.
var found := {}
var _last := 0.0
## Doors still to be asked, one in each picture, because the flat behind one may have to be made first.
var _to_ask := []
var _locks := {}


func is_running() -> bool:
	return share >= 0.0


func start(phone: Item, game: Game) -> void:
	if is_running() or phone.charge <= 0.0:
		return
	phone.charge = maxf(0.0, phone.charge - COSTS)
	begin(game)


## The sweep itself, from whatever it runs on.
func begin(game: Game) -> void:
	share = 0.0
	_locks = {}
	_to_ask = rooms_on(MapPage.you_are(game)[0])
	_last = GameSpeed.seconds()
	game.sounds.play("beep", game, game.survivor.world_x, 0.4)
	game.be_heard(game.survivor.position, LOUD)


## Called while its page is drawn.
func go_on(game: Game) -> void:
	if not is_running():
		return
	var now := GameSpeed.seconds()
	share += (now - _last) / TAKES
	_last = now
	if _to_ask:
		var room: String = _to_ask.pop_back()
		_locks[room] = game.is_locked(room)
		share = minf(share, 0.99)
	if share >= 1.0:
		share = -1.0
		found = sweep(game, _locks)
		var mimic := game.mimic
		if found.near and randf() < NOTICED:
			mimic.be_told(game.level.scene_file_path, game.survivor.world_x)
			found.lines.append(["It asked back.", STRANGE])


static func rooms_on(number: int) -> Array:
	return Building.ROOMS.keys().filter(func(room: String) -> bool: return Building.ROOMS[room][1] in Building.HALLS.get(number, []))


static func sweep(game: Game, locks: Dictionary) -> Dictionary:
	var you := MapPage.you_are(game)
	var number: int = you[0]
	var got := {floor = number, hour = game.clock.hour, locks = locks, dots = [], lines = [], near = false}
	var shut: int = got.locks.values().count(true)
	got.lines.append(["%d locks, %d shut" % [got.locks.size(), shut], GREEN])
	var radios := 0
	for man in game.squad.everybody():
		if man.is_out() and man.place != "":
			var at := _spot(game, man.place, man.x)
			if at and at[0] == number:
				radios += 1
				got.dots.append([at[1], RADIO])
	if radios:
		got.lines.append(["%d radio%s, Navy" % [radios, "" if radios == 1 else "s"], RADIO])
	var mimic := game.mimic
	if mimic.state != Mimic.State.AWAY and mimic.place != "":
		var at := _spot(game, mimic.place, mimic.x)
		if at and at[0] == number:
			got.near = true
			got.dots.append([at[1], STRANGE])
			got.lines.append(["No owner, %d m" % maxi(1, roundi(_way(you[1], at[1]) * METRES)), STRANGE])
	if not got.near:
		got.lines.append(["Nothing without an owner", PhonePage.FAINT])
	return got


## A place outside of the four floors has no spot.
static func _spot(game: Game, place: String, x: float) -> Array:
	var at: Variant = MapPage.where(game, place, x)
	return at if at is Array and at.size() > 1 and at[0] in PhonePage.FLOORS else []


## Along the picture of the ring, in hall pixels.
static func _way(a: Vector2, b: Vector2) -> float:
	return ((a - b).abs().x + (a - b).abs().y) * 20.0


func draw(page: PhonePage, on: BagScreen, game: Game) -> void:
	go_on(game)
	var glass := page._glass().position
	var charge := page.phone.charge
	page._middle(on, 22.0, "NETSCAN", GREEN)
	on.draw_rect(Rect2(glass + Vector2(10, 29), Vector2(122, 5)), PhonePage.CARD)
	on.draw_rect(Rect2(glass + Vector2(10, 29), Vector2(roundf(122.0 * charge), 5)), GREEN if charge > 0.2 else STRANGE)
	if found and not is_running():
		_draw_found(page, on)
	elif is_running():
		page._middle(on, 110.0, "Asking..." if share < 0.6 else "Listening...", PhonePage.INK)
		on.draw_rect(Rect2(glass + Vector2(21, 118), Vector2(100, 3)), PhonePage.CARD)
		on.draw_rect(Rect2(glass + Vector2(21, 118), Vector2(roundf(100.0 * share), 3)), GREEN)
	else:
		page._middle(on, 100.0, "Asks everything on this", PhonePage.FAINT)
		page._middle(on, 112.0, "floor who it is.", PhonePage.FAINT)
		page._middle(on, 130.0, "Everything hears it.", PhonePage.FAINT)
	var button := Rect2(glass + BUTTON.position, BUTTON.size)
	on.draw_rect(button, PhonePage.CARD.lightened(0.14) if button.has_point(on.pointer) else PhonePage.CARD)
	page._middle(on, BUTTON.position.y + 10.0, "Empty" if charge <= 0.0 else ("..." if is_running() else "Scan"), PhonePage.INK if charge > 0.0 else PhonePage.FAINT)


func _draw_found(page: PhonePage, on: BagScreen) -> void:
	var glass := page._glass().position + Vector2(0, -17) # the ring, a little higher than on the map
	var number: int = found.floor
	for hall: String in Building.HALLS[number]:
		on.draw_line(glass + MapPage.spot(number, hall, 0.0), glass + MapPage.spot(number, hall, INF), MapPage.HALL, 3.0)
	for room: String in found.locks:
		var cell := MapPage.room_at(number, room)
		cell.position += glass
		on.draw_rect(cell, GREEN if not found.locks[room] else PhonePage.CARD.lightened(0.2), false, 1.0)
		var words := MapPage.short_name(Building.ROOMS[room][0])
		on._write(cell.position + Vector2(ceilf((cell.size.x - PhonePage._wide(words)) / 2.0), 10), words, GREEN if not found.locks[room] else PhonePage.FAINT)
	for dot: Array in found.dots:
		on.draw_rect(Rect2((glass + dot[0]).floor() - Vector2(2, 2), Vector2(5, 5)), dot[1])
	page._middle(on, 104.0, "Floor %d" % number, PhonePage.INK)
	page._middle(on, 116.0, WatchPage.clock_words(found.hour), PhonePage.FAINT)
	for i in found.lines.size():
		on._write(page._glass().position + Vector2(10, 177 + i * 10), found.lines[i][0], found.lines[i][1])
