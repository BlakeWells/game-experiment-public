class_name DeskScan
extends DeskApp
## NETSCAN on a computer: the same sweep as on the hacker's phone, see NetScan. It takes little out of a laptop's battery.

const COSTS := 0.02
## Where the ring of halls goes, from the corner of the window.
const RING_AT := Vector2(-2, -44)
const WORDS_AT := 142.0

var scan := NetScan.new()


func _init() -> void:
	title = "NETSCAN"
	icon = 14
	extent = Vector2(296, 156)


func buttons() -> Dictionary:
	return {"scan": Rect2(area().position + Vector2(WORDS_AT, 134), Vector2(60, 14))}


func press(_id: Variant) -> void:
	if scan.is_running():
		return
	var laptop: Laptop = screen.laptop if screen is LaptopScreen else null
	if laptop and not laptop.needs_power:
		laptop.battery = maxf(0.01, laptop.battery - COSTS)
	scan.begin(screen.game)


func process(_delta: float, _in_front: bool) -> void:
	if screen.game.computer.visible and screen.game.computer._shown == screen:
		scan.go_on(screen.game)


func draw() -> void:
	var corner := area().position
	screen.draw_rect(area(), Color("0d1512"))
	if scan.is_running():
		screen._middle("Asking..." if scan.share < 0.6 else "Listening...", area().get_center().x, corner.y + 60.0, NetScan.GREEN)
		screen.draw_rect(Rect2(corner + Vector2(98, 76), Vector2(100, 3)), DesktopScreen.PANEL)
		screen.draw_rect(Rect2(corner + Vector2(98, 76), Vector2(roundf(100.0 * scan.share), 3)), NetScan.GREEN)
	elif scan.found:
		_draw_found(corner)
	else:
		screen._text("Asks everything on this floor who it is.", corner + Vector2(12, 40), NetScan.GREEN)
		screen._text("Everything hears it.", corner + Vector2(12, 54), NetScan.STRANGE)
	screen._button(buttons().scan, "..." if scan.is_running() else "Scan", DesktopScreen.TEAL)


func _draw_found(corner: Vector2) -> void:
	var at := corner + RING_AT
	var number: int = scan.found.floor
	for hall: String in Building.HALLS[number]:
		screen.draw_line(at + MapPage.spot(number, hall, 0.0), at + MapPage.spot(number, hall, INF), DesktopScreen.LINE, 3.0)
	for room: String in scan.found.locks:
		var cell := MapPage.room_at(number, room)
		cell.position += at
		var color := NetScan.GREEN if not scan.found.locks[room] else DesktopScreen.DIM
		screen.draw_rect(cell, Color("0d1512"))
		screen.draw_rect(cell, color, false, 1.0)
		screen._middle(MapPage.short_name(Building.ROOMS[room][0]), cell.get_center().x, cell.position.y + 3.0, color)
	for dot: Array in scan.found.dots:
		screen.draw_rect(Rect2((at + dot[0]).floor() - Vector2(2, 2), Vector2(5, 5)), dot[1])
	screen._text("Floor %d, %s" % [number, WatchPage.clock_words(scan.found.hour)], corner + Vector2(WORDS_AT, 12), DesktopScreen.PALE)
	for i in scan.found.lines.size():
		screen._text(scan.found.lines[i][0], corner + Vector2(WORDS_AT, 30 + i * 13), scan.found.lines[i][1])
