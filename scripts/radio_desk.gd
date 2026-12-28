class_name RadioDesk
extends Interactable
## The two-way radio of the police, for the survivor: put the part in, work on it some hours at a time, and call. The police do
## the same by themselves, see DeedsOfRadio. How far it is stands in PoliceRadio, one for everybody.

## Hours at a time, and what one of them costs.
const SHIFT := 2.0
const COSTS := {"rest": -0.012, "food": -0.012, "water": -0.012}
const TOO_TIRED := 0.12
const ABOVE := -96.0


static func add_to(level: Level) -> void:
	var marker := level.find_child(PoliceRadio.MARKER, true, false) as Node2D
	var desk := RadioDesk.new()
	desk.name = "RadioDesk"
	desk.position = Vector2(marker.position.x if marker else PoliceRadio.DESK_AT, Stash.FLOOR + ABOVE)
	level.add_child(desk)


func _init() -> void:
	reach = 40.0
	grab = Vector2(30, 26)


func _played() -> Game:
	return (Engine.get_main_loop() as SceneTree).get_first_node_in_group("game") as Game


func _radio() -> PoliceRadio:
	return _played().alife.police_radio


func prompt() -> String:
	var radio := _radio()
	match radio.stage:
		PoliceRadio.Stage.BROKEN: return "Put the part into the radio" if _played().inventory.has(PoliceRadio.PART) else "Look at the radio"
		PoliceRadio.Stage.FITTED: return "Work on the radio (%d hours left)" % radio.hours_left()
	return "Call for help" if radio.may_call() else "Listen to the radio"


func seen_as() -> String:
	return "Two-way radio of the police"


func _seat() -> float:
	return global_position.x + PoliceRadio.SEAT


## Whoever of the police sat at it has left it to the survivor, see Officer.lends_radio. As soon as nobody talks any more.
func _process(_delta: float) -> void:
	var radio := _radio() if _played() else null
	if radio == null or not radio.is_lent or radio.is_mine or Conversation.current(_played()):
		return
	radio.is_mine = true
	radio.is_lent = false
	await get_tree().create_timer(1.0).timeout # they get up first
	if _played().level == get_parent() and _played().survivor.is_free() and not _played().is_seized() and radio.stage == PoliceRadio.Stage.FITTED:
		await _works(_played(), radio)
	radio.is_mine = false


func use(game: Game) -> void:
	var radio := _radio()
	var other := radio.who_works()
	if other:
		game.say("%s is working on it. I could ask how it goes." % Names.shown(other))
		return
	match radio.stage:
		PoliceRadio.Stage.BROKEN:
			if game.inventory.has(PoliceRadio.PART):
				await game.sit_down(_seat(), "fits", 2.6)
			_fits(game, radio)
		PoliceRadio.Stage.FITTED:
			radio.is_mine = true
			await _works(game, radio)
			radio.is_mine = false
		_:
			if radio.may_call():
				await game.sit_down(_seat(), "calls", 0.4)
				_calls(game, radio)
				await get_tree().create_timer(2.6).timeout
			else:
				_calls(game, radio)
	game.survivor.get_up()


func _fits(game: Game, radio: PoliceRadio) -> void:
	if not game.inventory.has(PoliceRadio.PART):
		game.say("Voices, far away. It receives. But nothing goes out: the RF power module is burnt." if not radio.is_gone else "It receives and cannot send. The part for it has to be somewhere.")
		return
	var here := radio.officers().filter(func(one: Officer) -> bool: return one.place == game.level.scene_file_path and one.is_awake())
	if here: # they see who brought it
		radio.take_part(here[0])
		here[0].loses(PoliceRadio.PART)
	else:
		game.inventory.use_up(PoliceRadio.PART)
	game.sounds.play("pin_sets", game, global_position.x)
	radio.fit("You")
	game.alife.quartermaster.was_brought(PoliceRadio.PART)
	game.say("It fits. Now solder, tune, test. Five hours of that.")


func _works(game: Game, radio: PoliceRadio) -> void:
	if game.needs.levels.rest < TOO_TIRED:
		game.say("My hands shake. Not like this.")
		return
	await game.sit_down(_seat(), "solders", 3.4)
	if game.is_seized() or game.level != get_parent():
		return
	var hours: float = await game.work_for(SHIFT)
	game.survivor.get_up()
	for id: String in COSTS:
		game.needs.take({id: COSTS[id] * hours})
	if radio.work(hours):
		game.say("It sends. It really sends.")
	elif hours >= SHIFT:
		game.say("%s. %d hours left." % [WatchPage.clock_words(game.clock.hour), radio.hours_left()])


func _calls(game: Game, radio: PoliceRadio) -> void:
	if not radio.may_call():
		game.say(["Static, and somebody counting.", "Nobody talks right now."].pick_random() if not radio.has_contact else "The soldiers. They are on this channel.")
		return
	game.sounds.play("radio_click", game, global_position.x)
	game.speech.say_mine("Can anybody hear me? This is the police checkpoint on floor 20.")
	var asks := game.squad.could_fetch_men()
	radio.call_them(null)
	if asks and radio.has_contact:
		_says_how_bad(game, radio)
		return
	if not radio.has_contact and not game.flight.is_called():
		game.say("Nobody answers.")


## Only two of them are here, and they ask. What the survivor says decides whether they come down as they are, or fly out and
## come back with two more.
func _says_how_bad(game: Game, radio: PoliceRadio) -> void:
	Conversation.open(game, global_position - Vector2(0, 60), "Soldiers", _answers_them.bind(radio))


func _answers_them(which: int, radio: PoliceRadio) -> Dictionary:
	match which:
		0:
			radio.tells(true)
			return {says = RadioTalk.FETCHES[0], answers = []}
		1: return {says = "\"Copy. Then we come to you as we are. Stay where you are.\"", answers = []}
	return {says = RadioTalk.ASKS[0], answers = ["It's bad. People are dying down here.", "We're holding. Come down when you can."]}
