class_name SightingMap
extends Interactable
## The big plan of the building in the office of the police. Whoever runs the base pins on it where the Mimic, one of its
## converts or something that a sensor felt was, see DeedsOfGear.PinTheMap. Anybody can read it. It only shows what was pinned.

const COLORS := {"it": Color("d2463a"), "convert": Color("d98a3a"), "moved": Color("d8c65a")}
const WORDS := {"it": "The Mimic", "convert": "One of its people", "moved": "Something moved"}
const SIZE := Vector2(112, 78)


func _init() -> void:
	visibility_layer = PixelRenderer.ART
	grab = SIZE / 2.0
	reach = 44.0
	label_at = Vector2(0, -44)
	add_to_group("sighting_maps")


func prompt() -> String:
	return "Read the map"


func seen_as() -> String:
	return "Map with pins in it"


static func pins(game: Game) -> Array:
	return game.alife.watch_gear.pins


func use(game: Game) -> void:
	if CloseUp.can_open(game):
		game.sounds.play("paper", game, global_position.x)
		Close.new(game).show_for(game, global_position)


## The floors with halls, the uppermost first.
static func floors() -> Array:
	var all := Building.HALLS.keys().filter(func(number: int) -> bool: return Building.HALLS[number].size() > 1)
	all.sort()
	all.reverse()
	return all


## Where a pin goes on the small plan of its floor, or INF when that place is on no floor.
static func spot_of(game: Game, pin: Dictionary, ring: Rect2) -> Vector2:
	var number := game.building.floor_of(pin.place)
	var short := Building.home_of(Building.short(pin.place))
	var x: float = pin.get("x", -1.0)
	if not Building.HALLS.has(number):
		return Vector2.INF
	for hall: String in Building.HALLS[number]:
		if hall == short or Building.duct_by(hall) == short:
			return MapPage.spot(number, hall, x if x >= 0.0 and hall == short else Building.WIDTHS[hall] / 2.0, ring)
	if Building.ROOMS.has(short):
		var door: Array = Building.ROOMS[short]
		return MapPage.spot(number, door[1], door[2], ring) + MapPage.OUT[MapPage.side_of(number, door[1])] * 5.0
	return ring.get_center() + Vector2(0, 3) # the stairs


func _draw() -> void:
	var at := -(SIZE / 2.0).floor()
	draw_rect(Rect2(at + Vector2(2, 2), SIZE), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(at, SIZE), Color("6b5540"))
	draw_rect(Rect2(at + Vector2(2, 2), SIZE - Vector2(4, 4)), Color("b9b3a0"))
	draw_rect(Rect2(at + Vector2(2, 2), Vector2(SIZE.x - 4.0, 1)), Color("d2ccb8"))
	var all := floors()
	var step := Vector2(26, 35)
	for i in mini(all.size(), 8):
		var ring := Rect2(at + Vector2(9, 9) + Vector2(i % 4, i / 4) * step, Vector2(16, 20))
		draw_rect(ring, Color("6f7a78"), false, 1.0)
	var game := get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
	if game == null:
		return
	for pin: Dictionary in pins(game):
		var i := all.find(game.building.floor_of(pin.place))
		if i < 0 or i > 7:
			continue
		var spot := spot_of(game, pin, Rect2(at + Vector2(9, 9) + Vector2(i % 4, i / 4) * step, Vector2(16, 20)))
		draw_rect(Rect2(spot.floor() - Vector2(1, 1), Vector2(2, 2)), COLORS[pin.what])


## The map up close: every floor as a small plan, the pins, and what was written beside the newest of them.
class Close extends CloseUp:
	const CELL := Vector2(66, 74)
	const RING := Vector2(38, 40)
	const INK := Color("2f2c26")
	const FAINT := Color("7d7666")
	const NEWEST := 5
	var _of: Game
	var _on := {}

	func _init(for_game: Game) -> void:
		_of = for_game
		extent = Vector2(CELL.x * 4.0 + 16.0, 24.0 + CELL.y * ceilf(minf(SightingMap.floors().size(), 8.0) / 4.0) + 12.0 * NEWEST + 26.0)

	func _draw() -> void:
		draw_rect(Rect2(Vector2(2, 2), extent), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(Vector2.ZERO, extent), Color("bdb7a4"))
		draw_rect(Rect2(0, 0, extent.x, 1), Color("d6d0bc"))
		_write(Vector2(10, 14), "WHERE WE SAW IT", INK)
		var all := SightingMap.floors().slice(0, 8)
		var pins := SightingMap.pins(_of)
		for i in all.size():
			var corner := Vector2(8, 22) + Vector2(i % 4, i / 4) * CELL
			var ring := Rect2(corner + Vector2(14, 12), RING)
			for hall: String in Building.HALLS[all[i]]:
				var a := MapPage.spot(all[i], hall, 0.0, ring)
				var b := MapPage.spot(all[i], hall, INF, ring)
				draw_rect(Rect2(a.min(b) - Vector2(2, 2), (a - b).abs() + Vector2(4, 4)), Color("a39c88"))
			var called := str(all[i])
			_write(ring.get_center() + Vector2(-Words.width(called) / 2.0, 4), called, FAINT)
			for pin: Dictionary in pins:
				if _of.building.floor_of(pin.place) != all[i]:
					continue
				var spot := SightingMap.spot_of(_of, pin, ring).floor()
				draw_rect(Rect2(spot - Vector2(1, 1), Vector2(4, 4)), Color(0, 0, 0, 0.3))
				draw_rect(Rect2(spot - Vector2(2, 2), Vector2(4, 4)), SightingMap.COLORS[pin.what])
				draw_rect(Rect2(spot - Vector2(2, 2), Vector2(1, 1)), Color(1, 1, 1, 0.6))
		var y := 34.0 + CELL.y * ceilf(all.size() / 4.0)
		if pins.is_empty():
			_write(Vector2(10, y), "No pins yet.", FAINT)
		for i in mini(NEWEST, pins.size()):
			var pin: Dictionary = pins[-1 - i]
			draw_rect(Rect2(10, y - 6.0, 4, 4), SightingMap.COLORS[pin.what])
			_write(Vector2(18, y), "Day %d, %s. %s, %s" % [int(pin.at / 24.0), "%02d:%02d" % [int(fposmod(pin.at, 24.0)), int(fposmod(pin.at, 1.0) * 60.0)], SightingMap.WORDS[pin.what], _called(pin.place)], INK)
			y += 12.0

	func _called(place: String) -> String:
		var room := Building.home_of(Building.short(place))
		var number := _of.building.floor_of(place)
		var called := WatchGear.where(_of, place).trim_prefix("in the ").trim_prefix("at the ")
		return ("Apartment " + Building.ROOMS[room][0]) if Building.ROOMS.has(room) and Building.is_apartment(room) else "%s, floor %d" % [called, number]
