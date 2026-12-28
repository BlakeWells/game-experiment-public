class_name Intercom
extends Appliance
## The intercom beside a front door, for talking: with other rooms, see RoomCalls, and with the soldiers. It hangs on the
## power of the building, and many are broken: electrical scrap repairs them. Whoever answers one is heard, by whatever
## called. Turned off, it does not ring. It warns of nothing, that is what a Radio does.

const VOLUMES := ["off", "low", "loud"]
## How far a voice carries that calls through it.
const SPEAKS := [0.6, 0.9, 1.5]
## By volume: how loud a ring is for everybody else, and how loud it is played. Loud, it wakes whoever sleeps in the same rooms.
const RINGS := [0.0, 0.5, 0.78]
const PLAYS := [0.0, 0.65, 1.0]
const RINGS_AT := 200.0
const REPAIR := 5.0
const GOOD := preload("res://art/intercom.png")
const BROKEN := preload("res://art/intercom_broken.png")

@export var broken := false
var volume := 2
## Somebody who calls through it right now, or null, and for how many seconds more.
var call_now: VoiceCall
var _rings_for := 0.0
var _blink := 0.0


func ring(call: VoiceCall, seconds: float) -> void:
	call_now = call
	_rings_for = seconds
	queue_redraw()


## One ring, by whoever calls. It is a real noise: sleepers wake up, and the Mimic hears it unless it is the one that calls.
## The place need not be loaded.
static func ring_out(game: Game, where: String, at_x: float, how_loud: int, by_it := false) -> void:
	game.sounds.play_from(where, "intercom_ring", game, at_x, PLAYS[how_loud])
	if where == game.level.scene_file_path:
		game.show_sound(Vector2(at_x, RINGS_AT), RINGS[how_loud])
	game.room_calls.wake_people(where, at_x, RINGS[how_loud])
	if not by_it:
		game.mimic.hear(where, at_x, RINGS[how_loud], true, Mimic.A_THING)


func stop_ringing() -> void:
	call_now = null
	queue_redraw()


## Words that come out of it, by whoever is at the other end.
func speak(game: Game, line: String) -> void:
	game.speech.say_from(line, game.level.scene_file_path, global_position.x, SPEAKS[volume], Speech.How.RADIO)
	if call_now and not call_now.is_false:
		game.mimic.calls.hears_line(game.level.scene_file_path, global_position.x, true)


## Beside the sealed door to the roof hangs one that only goes to the other side.
func _is_at_roof_door() -> bool:
	return name == "DoorIntercom"


func prompt() -> String:
	if _is_at_roof_door() and not broken:
		return "Press the button"
	if call_now and not broken:
		return "Answer"
	if broken:
		return "Repair it" if _has_parts() else "Look at the intercom"
	return "Call a room"


func seen_as() -> String:
	return "Broken intercom" if broken else ("It rings" if call_now else "Intercom")


func second_prompt() -> String:
	return "" if broken else "Volume: " + VOLUMES[volume]


func second_use(game: Game) -> void:
	if broken:
		return
	volume = posmod(volume - 1, VOLUMES.size())
	game.sounds.play("switch", game, global_position.x)
	queue_redraw()


func use(game: Game) -> void:
	if broken:
		if _has_parts():
			await _repair(game)
		else:
			game.say("The wires are burnt through. With some electrical scrap it could work again.")
	elif call_now:
		call_now.answer.call(self)
	elif not has_line(game):
		game.say("Dead. It hangs on the power of the building.")
	elif volume == 0:
		game.say("It is turned off.")
	elif _is_at_roof_door():
		game.factions.use_door_intercom(self)
	else:
		CallPanel.open(game, self)


func _army(game: Game) -> SealedDoorEvent:
	return game.factions.event("sealed_door") as SealedDoorEvent


## The soldiers are in the building and listen.
func reaches_army(game: Game) -> bool:
	return _army(game).is_listening()


func call_army(game: Game) -> void:
	_army(game).press(self)


func _has_parts() -> bool:
	var game := get_tree().get_first_node_in_group("game") as Game if is_inside_tree() else null
	return game != null and game.inventory.has("electric_scrap")


func _repair(game: Game) -> void:
	var quick := game.inventory.driver() != ""
	game.sounds.play("screw", game, global_position.x, 0.4)
	await game.stand_facing(global_position.x, REPAIR * (0.5 if quick else 1.0))
	if game.is_seized() or not game.inventory.has("electric_scrap"):
		return
	game.inventory.use_up("electric_scrap")
	broken = false
	game.clock.advance(0.15)
	game.sounds.play("switch", game, global_position.x)
	game.say("It crackles. It works.")
	_army(game).call_soon()
	queue_redraw()


func has_line(game: Game) -> bool:
	return game.building.has_line((get_parent() as Level).scene_file_path) or is_fed(game)


func can_speak(game: Game) -> bool:
	return not broken and volume > 0 and has_line(game)


## The soldiers' generator on floor 26 feeds the line of all of them. That is why they start it first.
static func is_fed(game: Game) -> bool:
	return game.building.camp and game.squad.is_out() and game.squad._generator() != null and game.squad._generator().running


func work(game: Game, _place: String, seconds: float) -> void:
	_rings_for -= seconds
	_blink += seconds
	if call_now and (_rings_for <= 0.0 or not can_speak(game)):
		call_now = null
	queue_redraw()


func _draw() -> void:
	var picture: Texture2D = BROKEN if broken else GOOD
	draw_texture(picture, -(picture.get_size() / 2.0).floor())
	if not broken and volume > 0:
		draw_rect(Rect2(3, -14, 3, 1), Color("4f7a5c") if call_now == null else (Color("c0503c") if call_now.is_false else Color("8fd0a0")))
		if call_now: # bars on its small screen, slowly
			for i in 4:
				var tall := 2 + posmod(int(_blink * 2.0) + i * 3, 4)
				draw_rect(Rect2(-4 + i * 2, -4 - tall, 1, tall), Color("c0503c") if call_now.is_false else Color("8fd0a0"))
