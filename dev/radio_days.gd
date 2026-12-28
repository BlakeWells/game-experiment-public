extends "res://dev/weeks.gd"
## Development only: how often the police repair their two-way radio when the survivor does nothing (see PoliceRadio). The whole
## building goes on by itself as in dev/weeks, until that is decided: the radio works, no two of them are left (one alone
## does not go), or they have given up. Run it with --headless. After `--`: the number of the first game, and how many games.
## PRIES=6 in the environment gives the steel door so many hours of work.
## DAYS=5 stops after five days. With PRIES=999 it shows how many hours of work they live to do at that door.
## It prints one line for each: how far they came, on which day, and what stopped them.

const LAST_DAY := 13


func _ready() -> void:
	var asked := OS.get_cmdline_user_args()
	var first := int(asked[0]) if asked.size() > 0 else 1
	for i in (int(asked[1]) if asked.size() > 1 else 1):
		await _one_game(first + i)
	get_tree().quit()


func _one_game(number: int) -> void:
	SaveGame.file = "user://radio_days_%d.save" % number
	Careers.next = {chosen = "office", woman = false, look = {}, seed = number}
	seed(number)
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = false
	PixelLight.restless = 0.0
	add_child(game)
	await get_tree().create_timer(0.4).timeout
	seed(number)
	for node: Node in [game, game.clock, game.squad, game.flight, game.factions, game.mimic, game.alife, game.converts, game.blackout, game.dangers, game.room_calls, game.speech, game.plug_wear, game.event_log]:
		node.set_process(false)
	game.clock.running = false
	game._travelling = true # nobody sees the survivor
	game.mimic.settle()
	var began := Time.get_ticks_msec()
	var radio := game.alife.police_radio
	if OS.has_environment("PRIES"):
		radio.pries_for = float(OS.get_environment("PRIES"))
	game.flight._back_at = 0.0
	game.flight._until = 0.0
	var steps := 0
	var said := 0
	var came := {}
	var hour := -1
	while not _is_decided(radio):
		_step()
		steps += 1
		if steps % 600 == 0:
			await get_tree().process_frame
		for step: String in _how_far(radio):
			if not came.has(step):
				came[step] = "%d,%02d" % [game.clock.day, int(game.clock.hour)]
		var log := game.event_log
		said = mini(said, log.entries.size())
		while said < log.entries.size():
			var entry: Dictionary = log.entries[said]
			var words := EventLog.words_of(entry)
			if entry.kind == "radio" or OS.has_environment("ALL"):
				print("LOG %d day %d %05.2f %s | %s | %s" % [number, int(entry.at / 24.0), fposmod(entry.at, 24.0), entry.kind, words, Building.short(entry.place)])
			said += 1
		if OS.has_environment("ALL") and int(game.clock.hour) != hour:
			hour = int(game.clock.hour)
			for band: Band in game.alife.bands:
				if band.living is Duty and band.is_alive():
					print("   day %d %02dh %s" % [game.clock.day, hour, band.words()])
	var fallen := game.alife.people.filter(func(one: Folk) -> bool: return one is Officer and not one.is_out()).map(func(one: Folk) -> String: return "%s by %s" % [one.surname(), one.memory.get("killed_by", "?")])
	print("RADIO %d %s day %d came %s fallen %s stairs %s heap %.1f door %.1f of %.0f (%.0f s)" % [number, PoliceRadio.Stage.keys()[radio.stage], game.clock.day, came, fallen, "shut" if game.building.post_shut else "free", game.building.barricade_work, radio.pried, radio.pries_for, (Time.get_ticks_msec() - began) / 1000.0])
	game.queue_free()
	await get_tree().process_frame


## With CALM=1 in the environment neither the monster nor its converts are about: what is left then is only the work.
func _step() -> void:
	super()
	if OS.has_environment("CALM"):
		game.mimic.place = Building.place("roof_access")
		game.mimic.settle()
		game.mimic.state = Mimic.State.AWAY
		game.mimic.hurt_until = INF


func _how_far(radio: PoliceRadio) -> Array:
	var building := game.building
	var all := DoorRounds.FIRST.filter(func(number: int) -> bool: return game.alife.door_rounds.is_secure(number)).map(func(number: int) -> String: return "doors %d" % number)
	if not building.post_shut:
		all.append("stairs")
	if building.barricade_work > 0.0 or not building.barricade_shut:
		all.append("begun")
	if not building.barricade_shut:
		all.append("heap")
	if not game.is_locked(PoliceRadio.LIES_IN):
		all.append("door")
	if radio.has_part():
		all.append("part")
	if radio.stage != PoliceRadio.Stage.BROKEN:
		all.append("fitted")
	for hours: int in [2, 4, 6, 8, 12, 16, 24, 32, 48]:
		if radio.pried >= hours:
			all.append("pried %d" % hours)
	return all


## Nobody goes up there alone, so with one of them left it is over, unless they have the part.
func _is_decided(radio: PoliceRadio) -> bool:
	if radio.stage == PoliceRadio.Stage.WORKS or game.clock.day > (int(OS.get_environment("DAYS")) if OS.has_environment("DAYS") else LAST_DAY) or radio.officers().is_empty():
		return true
	if radio.stage != PoliceRadio.Stage.BROKEN or radio.has_part():
		return false
	return radio.officers().size() < 2 or radio.is_gone or not radio.keeps_them()
