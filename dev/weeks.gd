extends Node2D
## Development only: who is left in the building day by day when the survivor does nothing. Monster, converts, residents, police
## and soldiers all go on by themselves, every tenth of a second of it, nights as well. Run it with --headless.
## After `--`: the number of the game, and how many days (14). It prints a line for each morning and at the end the log.
## `dev/weeks.py` puts several of those together. CALM=1 in the environment: nobody keeps any trauma, to compare.

const STEP := 0.1
const GROUPS := ["resident", "robber", "police", "soldier", "pilot", "convert", "turned soldier"]

var game: Game


const STILL := 120.0
var _got_out := 0
var _still := ["", 0.0, 0.0]


func _ready() -> void:
	var asked := OS.get_cmdline_user_args()
	var number := int(asked[0]) if asked.size() > 0 else 1
	var days := int(asked[1]) if asked.size() > 1 else 14
	SaveGame.file = "user://weeks_%d.save" % number
	Careers.next = {chosen = "office", woman = false, look = {}, seed = number}
	game = load("res://scenes/main.tscn").instantiate()
	game.saves = false
	PixelLight.restless = 0.0 # a lamp that dims for a moment would stay dim
	add_child(game)
	await get_tree().create_timer(0.4).timeout
	seed(number)
	for node: Node in [game, game.clock, game.squad, game.flight, game.factions, game.mimic, game.alife, game.converts, game.blackout, game.dangers, game.room_calls, game.speech, game.plug_wear, game.event_log]:
		node.set_process(false)
	game.clock.running = false
	game._travelling = true # nobody sees the survivor
	game.mimic.settle()
	game.converts.begin()
	var log := game.event_log
	var began := Time.get_ticks_msec()
	var told := 0
	var said := 0
	var steps := 0
	var ends := game.traces.now() + days * 24.0
	print("GAME %d" % number)
	_count(0)
	while game.traces.now() < ends:
		_step()
		_watch_it()
		if OS.has_environment("CALM"):
			for one: Soldier in game.alife.everybody():
				one.mind.trauma.all.clear()
		steps += 1
		if steps % 600 == 0: # what was thrown away has to go
			await get_tree().process_frame
		while said < log.entries.size(): # at once, so that a long run can be watched
			var entry: Dictionary = log.entries[said]
			print("LOG %d %05.2f %s | %s | %s" % [int(entry.at / 24.0), fposmod(entry.at, 24.0), entry.kind, EventLog.words_of(entry), Building.short(entry.place)])
			said += 1
			if said >= EventLog.MOST: # the oldest are dropped from here on
				log.entries.clear()
				said = 0
		if game.clock.day > told and game.clock.hour >= 7.0 and game.traces.now() - 7.0 >= (told + 2) * 24.0:
			told += 1
			_count(told)
	print("FIGHTS ", log.fights)
	print("DEATHS ", log.deaths)
	print("END %d after %.0f s" % [number, (Time.get_ticks_msec() - began) / 1000.0])
	get_tree().quit()


func _step() -> void:
	game.clock.advance(STEP / game.clock.seconds_per_hour)
	for id: String in game.event_log._harm: # one frame holds many steps
		game.event_log._harm[id].frame = -1
	game.blackout._process(STEP)
	game.dangers._process(STEP)
	game.plug_wear._process(STEP)
	game.pamphlets.run(STEP)
	game.board.run()
	game.mimic._live(STEP)
	game.mimic.grab.run(STEP)
	game.converts._process(STEP)
	game.room_calls._process(STEP)
	game.flight._process(STEP)
	game.squad._process(STEP) # the bullets, too
	game.factions._process(STEP)
	game.speech._go_on(STEP)
	game.alife._process(STEP)
	game.event_log._process(STEP)
	if game.mimic.state == Mimic.State.GRAB and (game.mimic.grab.who is Survivor or not game.mimic.grab.is_on()): # not a word about the survivor
		game.mimic.grab.stop()
		game.survivor.let_go()
		game.mimic.settle()
		game.mimic.state = Mimic.State.ROAM


## When the Mimic had to get itself out of something, and when it stands in one spot for STILL seconds without sleeping or eating.
func _watch_it() -> void:
	var it := game.mimic
	var when := "%d %05.2f" % [game.clock.day, game.clock.hour]
	if it.progress.times > _got_out:
		_got_out = it.progress.times
		print("STUCK %s %s" % [when, it.progress.last])
	if it.place != _still[0] or absf(it.x - _still[1]) > ItsProgress.SPOT or it.state in [Mimic.State.SLEEP, Mimic.State.FEED, Mimic.State.AWAY]:
		_still = [it.place, it.x, 0.0]
		return
	_still[2] += STEP
	if _still[2] >= STILL and _still[2] - STEP < STILL:
		print("STILL %s %s in %s, hurt %s" % [when, Mimic.State.keys()[it.state], Building.short(it.place), it.is_hurt()])


## How many of each group are alive after so many days, and what the monster and the soldiers are up to.
func _count(day: int) -> void:
	var sums := {}
	for group: String in GROUPS:
		sums[group] = 0
	for one: Person in game.squad._all + [game.squad.pilot] + game.alife.people + game.converts.alive():
		if one is Convert or one.does != Soldier.Does.DEAD:
			var group := game.event_log.group_of(one)
			sums[group] = sums.get(group, 0) + 1
	var squad := game.squad
	print("DAY %d %s flown %d here %s soldiers %s mimic %s wounds %.1f fed %.2f bodies %d hive %d known to %d" % [day, str(sums).replace(" ", ""), squad.rescue.flown.size(), Squad.Task.keys()[squad.task] != "AWAY",
		Squad.Task.keys()[squad.task], Building.short(game.mimic.place), game.mimic.wounds, game.mimic.hunger.level, game.mimic.hunt.bodies(),
		game.mimic.lives_on, (squad.men + game.alife.alive()).filter(func(one: Person) -> bool: return one.mind != null and one.mind.hive.knows()).size()])
	for one: Soldier in game.alife.everybody():
		if day > 0 and one.is_out():
			var worst := one.mind.trauma.worst_first()
			print("MIND %d %s sanity %d nerve %.2f trauma %.2f %s %s" % [day, one.called, one.needs.levels.sanity * 100.0, one.mind.nerve(), one.mind.trauma.weight(), one.mind.trauma.way(), one.mind.trauma.words(worst[0]) if worst else "-"])
