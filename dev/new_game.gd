extends "res://dev/flats.gd"
## Development only, and the least that a rough version has to pass: does a new game run for some minutes without an error?
## It starts in the real menu, lets the building live, enters every place once, passes a night, then saves and loads. Run it
## with `--headless --fixed-fps 30`, which goes as fast as the computer can. After `--`: how many minutes, and a career.
const FILE := "user://test_new_game.save"
const FRAMES := 30


## Counts what goes wrong in the scripts, with where it did.
class Ears extends Logger:
	var errors := {}


	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor: bool, kind: int, _traces: Array[ScriptBacktrace]) -> void:
		if kind == ERROR_TYPE_SCRIPT:
			var what := "%s:%d %s" % [file, line, rationale if rationale else code]
			errors[what] = errors.get(what, 0) + 1


var ears := Ears.new()


func _ready() -> void:
	OS.add_logger(ears)
	var asked := OS.get_cmdline_user_args()
	var minutes := float(asked[0]) if asked else 4.0
	SaveGame.file = FILE
	Settings.file = FILE + ".cfg"
	SaveGame.forget(FILE)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Menu.shown = false
	SaveGame.pending = {}
	await _open()
	check("the game opens in the main menu", game.menu.visible and game.menu.page == Menu.Page.MAIN)
	SaveGame.start_new()
	Menu.shown = true
	Careers.next = {chosen = asked[1] if asked.size() > 1 else "office", woman = false, look = {}, seed = randi() % 100000}
	await _open()
	check("a new game starts", not game.menu.visible and game.clock.day == 1)
	check("and the first parasite is there with it", game.parasites.alive().size() == 1)
	await _pass("the first minutes", minutes * 0.5)
	await _look_around()
	game.clock.advance(fposmod(8.0 - game.clock.hour, 24.0))
	await _pass("the next morning, day %d" % game.clock.day, minutes * 0.5)
	var day := game.clock.day
	check("it can be saved", SaveGame.write(game))
	SaveGame.pending = SaveGame.read()
	await _open()
	check("and loaded", game.clock.day == day)
	await _pass("after loading", 0.5)
	for what: String in ears.errors:
		check("%s (%d times)" % [what, ears.errors[what]], false)
	SaveGame.forget(FILE)
	print("WRONG in total: ", bad)
	get_tree().quit(mini(bad, 1))


func _open() -> void:
	get_tree().paused = false
	get_tree().current_scene = null # else this node is thrown away with it
	if game:
		game.queue_free()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await _frames(30)
	game = get_tree().current_scene as Game


func _frames(many: int) -> void:
	for i in many:
		await get_tree().process_frame


func _pass(what: String, minutes: float) -> void:
	var before := ears.errors.size()
	await _frames(int(minutes * 60.0 * FRAMES))
	check("%s, %d people in the building" % [what, game.alife.people.size()], ears.errors.size() == before)


## Into every place there is, long enough for whatever stands there to do something.
func _look_around() -> void:
	var before := ears.errors.size()
	var home := game.level.scene_file_path
	var places := Building.WIDTHS.keys()
	for short: String in Building.ROOMS.keys() + Building.CLOSETS.keys():
		if not short in places:
			places.append(short)
	var seen := 0
	for short: String in places:
		if Flats.exists(Building.place(short)) and game.teleport(Building.place(short)):
			seen += 1
		await _frames(6)
	game.teleport(home)
	check("%d of %d places entered" % [seen, places.size()], ears.errors.size() == before and seen > places.size() * 0.8)
