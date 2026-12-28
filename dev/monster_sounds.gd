extends "res://dev/screams.gd"
## Development only: every sound of the monsters, one after the other, numbered and named on screen, as loud as the game plays it
## right beside the survivor. The game stands still meanwhile, or the monsters would sound on their own. "film" and one of the
## scenes in `says`. Record it with --write-movie <file.avi> --fixed-fps 30.

const PICKED := "recording"
const MADE := "made by a script"
const OURS := "from the designer, or silent"
## What it is, the files or the one name, how loud, where it comes from.
const ALL := {
	"father": [
		["Footsteps", ["mimic_step_0", "mimic_step_1", "mimic_step_2"], 1.0, MADE], ["Hum while it is in the same room", ["mimic_near"], 0.42, MADE],
		["Breathing", ["mimic_breath_0", "mimic_breath_1"], 0.6, MADE], ["Clicking", ["mimic_click_0", "mimic_click_1"], 0.6, MADE],
		["Hissing in the light", ["mimic_hiss_0", "mimic_hiss_1"], 0.6, MADE], ["Telling you to leave", ["leave"], 1.0, MADE],
		["Woken up", ["groan_0"], 0.6, MADE], ["Changing out of its human form", ["tears_0", "squelch_0", "bones", "squelch_1"], 0.9, MADE],
		["Eating", ["tears_1", "tears_2"], 0.5, MADE], ["Crawling in a vent", ["vent_crawl"], 0.7, MADE], ["Breaking out of a vent", ["vent_breaks"], 0.9, MADE],
		["Beating on a door", ["door_bang_0", "door_bang_1", "door_bang_2"], 1.0, PICKED],
		["It has seen you", ["screech"], 1.0, PICKED], ["Attacking", ["mimic_hunts"], 0.9, PICKED], ["Hurt", ["mimic_hurt"], 1.0, PICKED],
	],
	"converts": [
		["Breathing (same as the Father)", ["mimic_breath_2"], 0.6, MADE], ["Opening up", ["squelch_0", "bones", "squelch_1"], 0.8, MADE],
		["Scream", ["convert_screams"], 0.9, PICKED], ["Hurt or dying", ["convert_hurt"], 0.8, PICKED],
		["Any scream, from 2 floors away", ["far_scream"], 0.28, PICKED],
	],
	"small": [
		# silent until the designer has sounds for them
		["Its legs", ["parasite_legs"], 0.34, OURS], ["Clicking", ["parasite_click"], 0.7, OURS],
		["Getting ready to leap", ["parasite_winds"], 0.8, OURS], ["Leaping", ["parasite_leaps"], 0.9, OURS],
		["On somebody's face", ["parasite_holds"], 1.0, OURS], ["Hurt", ["parasite_hurt"], 1.0, OURS],
		["Static when it is near", ["parasite_static"], 0.7, OURS], ["Cocoon twitching", ["cocoon_twitches"], 0.4, OURS],
	],
	"radio": [
		["Static", ["warn_static"], 0.8, PICKED], ["Searching the dial", ["warn_search_0"], 0.8, PICKED], ["The letters", ["warn_words_0", "warn_words_3"], 0.8, PICKED],
	],
}
const WHO := {"father": "THE FATHER", "converts": "CONVERTS", "small": "THE SMALL PARASITE", "radio": "ON A RADIO, WHEN THE FATHER IS NEAR"}
const PLAYS_FOR := 5.0


func _init() -> void:
	says = {"father": "", "converts": "", "small": "", "radio": ""}


func _film_father() -> void:
	_stands()
	await _plays("father")


func _film_converts() -> void:
	_target(Mimic.HALLWAY, PLACE + 170.0)
	await _plays("converts")


func _film_small() -> void:
	var one := game.parasites.make(Mimic.HALLWAY, PLACE + 90.0)
	one.start(Parasite.Does.ROAMS)
	await _plays("small")


func _film_radio() -> void:
	await _plays("radio")


func _plays(who: String) -> void:
	await wait(0.5)
	process_mode = PROCESS_MODE_ALWAYS
	game.process_mode = PROCESS_MODE_PAUSABLE # it is a child of this
	get_tree().paused = true
	var words := _label(610, 32)
	var above := _label(576, 20)
	var origin := _label(654, 18)
	above.text = WHO[who]
	var number := 1
	for before: String in ALL:
		if before == who:
			break
		number += ALL[before].size()
	var player := AudioStreamPlayer.new()
	add_child(player)
	for one: Array in ALL[who]:
		words.text = "%d. %s" % [number, one[0]]
		origin.text = one[3]
		number += 1
		await _holds_on(0.5)
		for file: String in one[1]:
			player.stream = game.sounds._pick(file)
			if player.stream == null:
				await _holds_on(0.5)
				continue
			player.volume_linear = one[2]
			player.play()
			await _holds_on(minf(player.stream.get_length(), PLAYS_FOR))
			player.stop()
		await _holds_on(0.35)
	get_tree().paused = false


func _holds_on(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _label(y: float, size: int) -> Label:
	var one := Label.new()
	one.position = Vector2(0, y)
	one.size = Vector2(1280, 40)
	one.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	one.add_theme_font_size_override("font_size", size)
	one.add_theme_color_override("font_outline_color", Color.BLACK)
	one.add_theme_constant_override("outline_size", 10)
	var over := CanvasLayer.new()
	over.layer = 101
	add_child(over)
	over.add_child(one)
	return one
