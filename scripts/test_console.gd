class_name TestConsole
extends Control
## For testing, while debug mode is on in the settings: a button at the top left, and behind it everything that a tester
## can do, by topic. The game stands still meanwhile or goes on, as the switch at the top says.
## A new command is one line in `_fill`. One with a key also works by that key: see `run_key`.

const BUTTON := Rect2(6, 4, 50, 14)
const AT := Vector2(6, 22)
const WIDE := 552.0
const ROW := 14.0
const SHOWS := 17
const TAB := 15.0
const GAP := 4.0
## Where the rows begin, below the time, the tabs and what they need.
const TOP := 38.0
const TOPICS := ["Time", "Body", NPCS, "Monster", "Converts", "Soldiers", "People", FACTIONS, LOG, "Events", "Building", "Careers", "Items", "Places"]
## This is no page: it closes the console and opens the screen for watching people, with the list of everybody. See Spectator.
const NPCS := "NPCs"
## Nor is this one: what happened so far, and who died of what. See LogPage.
const LOG := "Log"
## Nor this: what each faction has, with curves. See FactionPage.
const FACTIONS := "Factions"
const COLUMNS := {"Items": 3, "Places": 3, "Careers": 2, "Converts": 1, "People": 1}
const DAYS := [1, 2, 3, 5, 6, 7, 13, 14, 27, 28]
## How many letters fit into the search box.
const LONGEST := 24
const EVENTS := {
	"night_raid": "It goes for the pilot at night", "sealed_door": "Soldiers call by intercom", "flare": "Soldiers come for a flare", "pamphlets": "The Navy drops leaflets", "recording": "Intercoms play the recording", "flare_watch": "It looks where a flare burned",
	"false_knock": "It knocks as a soldier",
	"plea": "It asks for help at my door",
}
## The clock with "Fast clock" on, or T held: hours in a second.
const FAST := 1.5

## Kept until the program ends.
static var stops := true
## Somebody is watched, so the minimap leaves the corner to the button.
static var _watches := false

## Whose clothes were put on last.
var _outfit := 0
var topic := "Time"
var fast := false
var _game: Game
## By topic, each {words, run, key, state}: `run` may return what to tell, `state` returns what stands at the right.
var _all := {}
var _pointer := Vector2(-1, -1)
var _scroll := 0
var _told := ""
## What was typed to search the items, and whether the letters go there now.
var _search := ""
var _types := false
## The items that fit `_search`, best first.
var _found := []
var _log: LogPage
var _factions: FactionPage
var _open := false
var _holds := false


func setup(game: Game) -> void:
	_game = game
	_log = LogPage.new(game)
	_factions = FactionPage.new(game)
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 20 # the cursor is its own while the mouse is on it
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for one: String in TOPICS:
		_all[one] = []
	_fill()


func is_open() -> bool:
	return _open


## Beside the minimap when that has the corner.
static func button() -> Rect2:
	return Rect2(BUTTON.position + Vector2(Minimap.AT.x + Minimap.WIDE if Minimap.is_on() and not _watches else 0.0, 0), BUTTON.size)


## Right of it: how fast the game goes. A click changes that. Whoever watches somebody has it in the line at the top.
static func speed_button() -> Rect2:
	return Rect2(button().position + Vector2(button().size.x + 3.0, 0), Vector2(28, button().size.y))


func _has_speed_button() -> bool:
	return not _game.spectator.is_on()


## The button is there.
func is_offered() -> bool:
	return Settings.developer_keys and not _game.menu.visible and not _game.is_at_start() and not _game.bag_screen.visible and not _game.body_screen.visible and not _game.computer.visible


func open() -> void:
	_open = true
	_told = ""
	_look_for("")
	_types = topic == "Items"
	_game._goal = null
	get_tree().paused = stops


func close() -> void:
	if _open:
		_open = false
		_types = false
		get_tree().paused = false


## The keys belong to the search box, so the game must not take them.
func is_typing() -> bool:
	return _open and _types and is_offered()


# --- the search ---

## What the page shows: all of the topic, or of the items those that were searched for.
func _shown() -> Array:
	return _found if topic == "Items" and _search else _all[topic]


## Every word that was typed has to be in the name, the id or where it is worn. Names that begin with it come first,
## then names that have it, then the rest.
func _look_for(what: String) -> void:
	_search = what
	_scroll = 0
	_found = []
	var words := what.to_lower().split(" ", false)
	var ranks := [[], [], []]
	for command: Dictionary in _all.Items:
		var named: String = command.words.to_lower()
		var all: String = named + " " + command.get("finds", "")
		if Array(words).all(func(word: String) -> bool: return all.contains(word)):
			var typed := " ".join(words)
			ranks[0 if named.begins_with(typed) else 1 if named.contains(typed) else 2].append(command)
	for rank: Array in ranks:
		_found.append_array(rank)


func _type(event: InputEventKey) -> void:
	match event.physical_keycode:
		KEY_ESCAPE:
			if _search:
				_look_for("")
			else:
				close()
		KEY_BACKSPACE:
			_look_for("" if event.ctrl_pressed else _search.left(-1))
		KEY_ENTER, KEY_KP_ENTER:
			if _search and _found and not event.is_echo():
				run(_found[0])
		_:
			var letter := event.unicode
			if letter < 32 or letter > 126 or event.ctrl_pressed or event.alt_pressed or event.meta_pressed or _search.length() >= LONGEST: # what the font has
				return
			if letter != KEY_SPACE or _search:
				_told = ""
				_look_for(_search + char(letter))


# --- the commands ---

func _add(to: String, words: String, run: Callable, key := KEY_NONE, state := Callable()) -> void:
	_all[to].append({words = words, run = run, key = key, state = state})


## Everybody else lives and works through those hours, as when the survivor sleeps. "Go to day" only sets the clock.
func _live_on(hours: float) -> void:
	_game.clock.advance(hours)
	if _game.level == null or _game.is_at_start():
		return
	_game.medics.pass_hours()
	_game.converts.pass_hours(hours)
	_game.alife.pass_hours(hours)
	_game.mimic.pass_hours(hours)
	_game.mimic.sabotage.pass_hours(hours)


func _fill() -> void:
	var clock := _game.clock
	for one: Array in [["Morning, 08:18", 8.3, KEY_1], ["Noon, 12:30", 12.5, KEY_2], ["Evening, 17:54", 17.9, KEY_3], ["Night, 22:30", 22.5, KEY_4]]:
		_add("Time", one[0], func() -> void: clock.hour = one[1], one[2])
	_add("Time", "Next day", _live_on.bind(24.0), KEY_5)
	_add("Time", "One hour on", _live_on.bind(1.0))
	_add("Time", "Clock stands still", func() -> void: clock.running = not clock.running, KEY_SPACE, func() -> String: return _on(not clock.running))
	_add("Time", "Fast clock", func() -> void: fast = not fast, KEY_T, func() -> String: return _on(fast))
	_add("Time", "Everything twice as fast", _game.speed.switch, KEY_U, _game.speed.words)
	for day: int in DAYS:
		_add("Time", "Go to day %d" % day, func() -> void: clock.day = day)

	var needs := _game.needs
	_add("Body", "Fill all needs", func() -> void:
		for id: String in needs.levels:
			needs.levels[id] = 1.0)
	_add("Body", "Heal every injury", func() -> void: _game.body.injuries.clear())
	_add("Body", "A blood bag", func() -> void: _game.inventory.take([Item.new("blood_bag")], 0))
	_add("Body", "Glowsticks and flashlights", func() -> void:
		for id: String in ["glow_green", "glow_pink", "glow_uv", "hand_torch", "penlight", "heavy_torch"]:
			_game.inventory.take([Item.new(id)], 0))
	_add("Body", "Battery lights to set up", func() -> void:
		for id: String in SetLights.ALL.keys() + ["batteries", "can_wire"]:
			_game.inventory.take([Item.new(id)], 0))
	_add("Body", "Get hurt somewhere", func() -> void: _game.body.hurt(Body.PARTS.keys().pick_random(), Body.KINDS.keys().pick_random()), KEY_6)
	_add("Body", "Lose your mind", func() -> void:
		needs.levels.sanity = 0.06
		_game.vision.wait = 3.0, KEY_7)
	for one: Array in [["Hungry", "food"], ["Thirsty", "water"], ["Tired", "rest"], ["Almost dead", "health"], ["Bled dry", "blood"]]:
		_add("Body", one[0], func() -> void: needs.levels[one[1]] = 0.12)
	_add("Body", "Filthy", func() -> void: _game.traces.grime = 1.0)
	_add("Body", "Washed", func() -> void: _game.traces.grime = 0.0)

	var mimic := _game.mimic
	_add("Monster", "Call it, or send off", func() -> String:
		if mimic.state == Mimic.State.AWAY:
			mimic.arrive()
			return "It comes up the stairs."
		mimic.leave()
		return "It is gone for now.", KEY_8, func() -> String: return Mimic.State.keys()[mimic.state].to_lower())
	_add("Monster", "Bring it near", func() -> String:
		if mimic.state == Mimic.State.AWAY:
			mimic.arrive()
		mimic.come_near(_game.level.scene_file_path, _game.survivor.world_x)
		return "It walks in %s." % _game.menu._place(mimic.place))
	_add("Monster", "Walks up as a person", func() -> String:
		if mimic.state == Mimic.State.AWAY:
			mimic.arrive()
		if mimic.is_shown():
			return "Not while I look at it."
		if not mimic.begin_ruse("stroll"):
			return "It is hurt, furious or in a duct."
		mimic.met = maxi(mimic.met, 1)
		mimic.be_told(_game.level.scene_file_path, _game.survivor.world_x)
		return "It comes, from %s." % _game.menu._place(mimic.place), KEY_NONE, func() -> String: return mimic.ruse if mimic.ruse else "itself")
	_add("Monster", "Show what it hears", func() -> void: _game._mimic_view.visible = not _game._mimic_view.visible, KEY_9, func() -> String: return _on(_game._mimic_view.visible))
	_add("Monster", "Watch it", _watch.bind(1), KEY_NONE, func() -> String: return _on(_game.spectator.whom == 1))
	_add_goggles("Monster")
	_add("Monster", "Make it furious", func() -> String:
		if mimic.state == Mimic.State.AWAY:
			return "It is not in the building."
		mimic._get_furious(_game.level.scene_file_path, _game.survivor.world_x)
		return "It knows where to look.")
	_add("Monster", "Calm it down", func() -> void:
		mimic.fury = 0.0
		mimic.anger = 0.0
		mimic.roused = 0.0)
	_add("Monster", "Fed", func() -> void: mimic.hunger.level = 0.0, KEY_NONE, func() -> String: return mimic.hunger.words())
	_add("Monster", "Starving", func() -> void: mimic.hunger.level = 1.0)
	_add("Monster", "Attack the soldiers", func() -> String:
		if _game.squad.men.is_empty():
			return "There are no soldiers. Let them land first."
		return "It goes for them." if mimic.attack_men(true) else "It is hurt, and stays where it is." if mimic.is_hurt() else "They are outside, and it does not go out by day.", KEY_NONE, func() -> String: return Mimic.State.keys()[mimic.state].to_lower())
	_add("Monster", "Learn the next thing", func() -> String:
		var what := mimic.grow()
		return "From now on %s." % Mimic.ABILITIES[what] if what else "It knows everything there is.", KEY_NONE, func() -> String: return "%d of %d" % [mimic.abilities.size(), Mimic.ABILITIES.size()])
	_add("Monster", "Call rooms now", func() -> String:
		mimic.calls.learn()
		return "It goes to its intercom." if mimic.calls.begin() else "It has no line where it lives.", KEY_NONE, func() -> String: return "knows how" if mimic.calls.knows_how() else "heard %d of %d" % [mimic.calls.heard, ItsCalls.HEARS])
	_add("Monster", "Call this room", func() -> String:
		if mimic.state == Mimic.State.AWAY:
			mimic.arrive()
		var room := RoomCalls.room_of(_game.level.scene_file_path)
		if not RoomCalls.rooms().has(room) or not _game.room_calls.can_ring(Building.place(room)):
			return "There is no intercom here that works."
		if not mimic.calls.begin():
			return "It has no line where it lives."
		mimic.calls.only = [room]
		return "It walks to its intercom and calls.", KEY_NONE, func() -> String: return "answered %d times" % mimic.calls.answered)
	_add("Monster", "Forget all of that", func() -> void: mimic.abilities.clear())
	for kind: Array in [["slime", "ooze"], ["a wire", "wire"], ["spikes", "spikes"]]:
		_add("Monster", "Put %s in front of me" % kind[0], func() -> void:
			mimic.traps.append([kind[1], _game.level.scene_file_path, _game.survivor.world_x + _game.survivor.facing * 110.0, _game.traces.now(), "Its%d" % (randi() % 100000)])
			ItsTrap.put_up(_game.level, mimic.traps[-1]))
	_add("Monster", "Shoot it to pieces", func() -> void: mimic._be_wounded(100.0), KEY_NONE, func() -> String: return "hurt" if mimic.is_hurt() else "health %d of %d" % [ceilf(mimic.wounds_bears - mimic.wounds), roundf(mimic.wounds_bears)])
	_add("Monster", "Let it tell me to leave", func() -> String:
		if not mimic.is_here():
			return "It has to be in here."
		mimic._told_about = ""
		mimic._busy = mimic.state
		mimic._said = 0.0
		mimic._spoke = false
		mimic.state = Mimic.State.WARN
		return "")
	_add("Monster", "Loud bang right here", func() -> void: _game.noise.emit(_game.survivor.position, 1.0))
	_add("Monster", "Someone at the hallway door", func() -> void:
		for light: PixelLight in get_tree().get_nodes_in_group("pixel_lights"):
			if light.kind == PixelLight.Kind.DOOR_GAP:
				light.someone_outside = not light.someone_outside, KEY_K)

	_fill_converts()
	var squad := _game.squad
	_add("Soldiers", "Helicopter lands", func() -> String:
		var flight := _game.flight
		if flight.state in [Flight.State.COMES, Flight.State.LANDED]:
			return "It is here already."
		flight.stay(Flight.STAYS)
		flight._go(Flight.State.COMES)
		return "It comes down, and stays for three days.", KEY_NONE, func() -> String: return Flight.State.keys()[_game.flight.state].to_lower())
	_add("Soldiers", "Helicopter leaves", func() -> void: _game.flight.leave_now())
	_add("Soldiers", "They come down now", func() -> String:
		if not squad.is_out():
			return "They are not on the roof. Let the helicopter land."
		if clock.hour < Squad.SETS_OUT.x or clock.hour > Squad.SETS_OUT.y:
			clock.hour = Squad.SETS_OUT.x + 0.05
		squad.go_down_today()
		return "They set out as soon as both are awake.", KEY_NONE, func() -> String: return ArmyTests.task_words(squad))
	_add("Soldiers", "They believe me", func() -> void:
		squad.distrusts_until = 0.0
		squad.cleared = {} if squad.is_cleared() else {name = Manifest.ME, room = Manifest.HOME, day = clock.day}
		if squad.is_cleared():
			squad.screening.begin(), KEY_NONE, func() -> String: return _on(squad.is_cleared()))
	_add("Soldiers", "They call on the intercom", func() -> String:
		var calls := _game.factions.event("sealed_door") as SealedDoorEvent
		if not calls.is_listening():
			return "Nobody is up there to call."
		if VoiceCall.near(_game) == null:
			return "There is no intercom here that works."
		calls._next_call = _game.traces.now()
		return "")
	_add("Soldiers", "Intercom here is broken", func() -> void:
		for node in _game.level.get_children():
			if node is Intercom:
				node.broken = not node.broken
				node.queue_redraw(), KEY_NONE, func() -> String: return _on(_game.level.get_children().any(func(node: Node) -> bool: return node is Intercom and node.broken)))
	for i in squad.everybody().size():
		_add("Soldiers", "Watch " + squad.everybody()[i].surname(), _watch.bind(i + 2), KEY_NONE, func() -> String: return _on(_game.spectator.whom == i + 2))
	_add("Soldiers", "Watch the next one", func() -> void: _game.spectator.next(), KEY_0)
	_add_goggles("Soldiers")
	_add("Soldiers", "Light a flare here", func() -> void: _game.light_flare())
	ArmyTests.fill(self, _game)

	for id: String in EVENTS:
		var event := _game.factions.event(id)
		_add("Events", EVENTS[id], func() -> void: event.on = not event.on, KEY_NONE, func() -> String: return _on(event.on))
		_add("Events", "Start it now", _start.bind(event), KEY_NONE, func() -> String: return "runs" if event.is_running else "")
	_add("Events", "Explosion, water fails", func() -> String:
		if _game.blackout.happened:
			return "That has happened already."
		_game.blackout.begin()
		return "", KEY_NONE, func() -> String: return "happened" if _game.blackout.happened else "")
	_add("Events", "It goes for the main electrical room", func() -> String:
		if not MainPower.exists():
			return "This building has none."
		if _game.mains.whole().is_empty():
			return "Everything in there is broken already."
		if _game.mimic.state == Mimic.State.AWAY:
			_game.mimic.settle()
		_game.mimic.sabotage.begin()
		return "It is on its way.", KEY_NONE, func() -> String: return _game.mimic.sabotage.words())
	_add("Events", "It goes for a generator", func() -> String:
		var all := Building.GENERATORS.keys().filter(func(number: int) -> bool: return _game.building.is_engine_on(number))
		if all.is_empty():
			return "None of them runs."
		if _game.mimic.state == Mimic.State.AWAY:
			_game.mimic.settle()
		var here := _game.building.floor_of(_game.level.scene_file_path)
		_game.mimic.generators.begin(here if here in all else all.pick_random())
		return "It is on its way.", KEY_NONE, func() -> String: return _game.mimic.generators.words())
	for number: int in Building.GENERATORS:
		_add("Events", "Generator on floor %d" % number, func() -> void:
			var engine := _game.building.generator_of(number)
			if engine.running:
				engine.stop()
				return
			engine.wrecked = false
			if not engine.has_plug:
				engine.fit(Item.new("spark_plug"))
			engine.start_for(_game, Building.place(Sweep.engine_at(number)[0])), KEY_NONE, func() -> String: return _generator(number))
	for which in MainPower.CABINETS.size():
		_add("Events", "Main cabinet, floors " + MainPower.floors_of(which), func() -> void:
			if _game.mains.is_broken(which):
				_game.mains.mend(which)
			else:
				_game.mains.break_at_once(which), KEY_NONE, func() -> String: return "broken" if _game.mains.is_broken(which) else "whole")
	_add("Events", "Power and water back", func() -> void:
		var blackout := _game.blackout
		blackout.happened = false
		blackout.drawn.clear()
		blackout._since = -1.0
		blackout.at = _game.traces.now() + 72.0
		_game.water_works = true
		_game.mains.from_save({})
		for number: int in _game.building.live:
			_game.building.live[number] = _game.building.live[number] or blackout.has_mains(number)
		_game._mind_power())

	_add("Building", "Power in this place", func() -> void: _game.level.set_power(not _game.level.power), KEY_J, func() -> String: return _on(_game.level.power))
	for number: int in _game.building.live:
		_add("Building", "Current on floor %d" % number, func() -> void:
			_game.building.live[number] = not _game.building.live[number]
			_game._mind_power(), KEY_NONE, func() -> String: return _on(_game.building.live[number]))
	_add("Building", "Map maker", func() -> void:
		if GameMap.trying:
			MapEditor.come_back(get_tree())
		else:
			_game.save()
			MapEditor.enter(get_tree()))
	_add("Building", "Unlock all doors here", func() -> String:
		var many := 0
		for node in _game.level.get_children():
			if (node is LockedDoor or node is SideDoor) and node.locked:
				node.locked = false
				many += 1
		return "%d unlocked." % many)
	_add("Building", "Keycard of this flat", _give_keycard)
	_add("Building", "Way up to the roof open", func() -> void:
		var walls := _game.building
		var open_now := not _is_way_open()
		walls.chained = not open_now
		walls.escape_shut = not open_now
		walls.hook_up = open_now
		walls.roof_open = open_now
		for path: String in _game._places:
			for node: Node in _game._places[path].get_children():
				if node is StairGate:
					node.locked = not open_now
					node.is_open = open_now
					node.amount = 1.0 if open_now else 0.0, KEY_NONE, func() -> String: return _on(_is_way_open()))
	_add("Building", "Camera distance", func() -> void:
		if not _game._travelling and not _game._looking:
			_game.screen.set_view(_game.screen.view_index + 1)
			_game._fit_screen(), KEY_Z)
	_add("Building", "Help at the lower edge", func() -> void: _game._next_help(), KEY_H)

	_fill_people()
	_fill_careers()
	for id: String in Item.ALL:
		if not id.begins_with("keycard") and id != "book":
			_add("Items", Item.ALL[id].name, _give.bind(id))
			_all.Items[-1].finds = "%s %s" % [id.replace("_", " "), Item.ALL[id].get("slot", "")]
	_add("Items", "Keycard of this flat", _give_keycard)
	_add("Items", "Old way of aiming the pistol", func() -> String:
		_game.pistol._stop()
		Pistol.old_way = not Pistol.old_way
		return "Standing still, one arm." if Pistol.old_way else "The arms move on their own.", KEY_NONE, func() -> String: return _on(Pistol.old_way))
	_all.Items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.words < b.words)

	_game.menu._list_places()
	for path: String in _game.menu._places:
		_add("Places", _game.menu._place(path), func() -> String:
			return "" if _game.teleport(path) else "Not now.", KEY_NONE, func() -> String: return "here" if _game.level and _game.level.scene_file_path == path else "")


## How far the Father is with making others, and each of those it has made.
func _fill_converts() -> void:
	var mimic := _game.mimic
	var turning := _game.converts.turning
	_add("Converts", "The Father", func() -> String: return "It is in %s." % _where(mimic.place) if mimic.state != Mimic.State.AWAY else "It is not in the building.", KEY_NONE, turning.words)
	_add("Converts", "Bodies that change", func() -> String:
		if turning.changing.is_empty():
			return "None. It turns one whenever it is full and has a body to spare."
		var one := _game.carrion.called(turning.changing.keys()[0])
		return _go_to(one.place, one.x) if one else "That one is gone.", KEY_NONE, func() -> String:
			return ", ".join(turning.changing.keys().map(func(id: String) -> String: return "%s in %.1f h" % [_where(_game.carrion.called(id).place), turning.left(id)] if _game.carrion.called(id) else "gone")) if turning.changing else "none")
	_add("Converts", "The body it takes, go there", func() -> String:
		var one := turning.body()
		return _go_to(one.place, one.x) if one else "There is none that it can get to.", KEY_NONE, func() -> String:
			var one := turning.body()
			return "%s, %d%% done" % [_where(one.place), turning.done.get(one.id, 0.0) * 100.0] if one else "none in reach")
	_add("Converts", "Send it there now", func() -> String:
		if _game.converts.is_full():
			return "There are %d already." % _game.converts.counted().size()
		if mimic.is_hurt():
			return "It is hurt, and stays where it is."
		if turning.is_working():
			return "It is at work on it already."
		if mimic.state == Mimic.State.AWAY:
			mimic.settle()
		turning.pushed = true
		mimic._forget()
		mimic._next_walk()
		return "It wants one now.")
	_add("Converts", "Its home, go there", func() -> String: return _go_to(mimic.nest, mimic._sleeps_at() + 120.0), KEY_NONE, func() -> String: return "%s, may move from %s" % [_where(mimic.nest), Turning.when(mimic.migrates_from)])
	_add("Converts", "It moves to another floor now", func() -> String:
		if mimic.state == Mimic.State.AWAY:
			mimic.settle()
		return "It moves to %s." % _where(mimic.nest) if mimic._migrates(true) else "It finds no way to another home right now.")
	_add("Converts", "Watch the Father", _watch.bind(1), KEY_NONE, func() -> String: return _on(_game.spectator.whom == 1))
	_add("Converts", "That body gets up now", func() -> String:
		var from := turning.body()
		if from == null:
			return "There is no body that it can get to."
		var where := _where(from.place)
		var one := _game.converts.rise(from)
		return "%s gets up in %s." % [one.called, where] if one else "There are enough already.")
	_add("Converts", "Make one on this floor", func() -> String:
		var floor_now := _game.building.floor_of(_game.shown_place())
		if not floor_now in _game.converts.floors():
			return "Not on the floor where the Father lives."
		var one: Convert = _game.converts.make(floor_now)
		if one == null:
			return "There are enough already."
		one.asks_from = 0.0
		return "%s is in %s." % [one.called, _where(one.place)], KEY_NONE, func() -> String: return "%d of %d" % [_game.converts.counted().size(), Cast.of("convert", "most")])
	for look: String in TurnedSoldier.LOOKS:
		_add("Converts", "Make a turned %s here" % Cast.called(look), func() -> String:
			var one := _game.converts.make_soldier(look, _game.shown_place(), _game.survivor.world_x + 260.0)
			return "%s is in %s." % [one.called, _where(one.place)] if one else "It is about already.")
	_add("Converts", "Parasite here", func() -> String:
		var one := _game.parasites.make(_game.level.scene_file_path, _game.level.within(_game.survivor.world_x + 260.0 * _game.survivor.facing))
		return "It is right there." if one else "There are %d already." % _game.parasites.alive().size(), KEY_NONE, func() -> String:
			var all := _game.parasites
			return ", ".join(all.alive().map(func(one: Parasite) -> String: return "%s, %s" % [_where(one.place), Parasite.Does.keys()[one.does].to_lower()])) + (", %d more to come" % all.due.size() if all.due else "") if all.alive() or all.due else "none")
	_add("Converts", "Parasite, go there", func() -> String:
		var some := _game.parasites.alive()
		return _go_to(some[0].place, some[0].x + 200.0) if some else "There is none.")
	_add("Converts", "Parasite, watch it", func() -> String:
		var some := _game.parasites.alive()
		return _watch(_game.spectator.of_parasite(0)) if some else "There is none.", KEY_NONE, func() -> String: return _on(_game.spectator.watched() is Parasite))
	_add("Converts", "Cocoons hatch now", func() -> String:
		for one in _game.parasites.cocoons:
			one.ripe_at = -INF
		return "%d." % _game.parasites.cocoons.size(), KEY_NONE, func() -> String: return ", ".join(_game.parasites.cocoons.map(func(one: Cocoon) -> String: return _where(one.place))) if _game.parasites.cocoons else "none")
	_add("Converts", "Parasite onto my head", func() -> String:
		var one := _game.parasites.make(_game.level.scene_file_path, _game.survivor.world_x)
		if one == null or not _game.parasites.is_prey(_game.survivor):
			return "Not now."
		one._latch(_game.survivor)
		return "E and Q, in turns!")
	_add("Converts", "It wraps up somebody here", func() -> String:
		for one: Folk in _game.alife.alive():
			if one.is_shown() and _game.parasites.is_prey(one):
				var by := _game.parasites.make(one.place, one.x)
				if by:
					_game.parasites.wrap_up(one, by)
					return "It wraps up %s." % one.called
				_game.parasites.wrap_up(one, null)
				return "%s hangs there." % one.called
		return "Nobody is here for that.")
	_add("Converts", "A dark web here", func() -> String: return "It grows." if _game.parasites.webs.spin(_game.level.scene_file_path, _game.survivor.world_x + 90.0 * _game.survivor.facing) else "No room for one more on this floor.")
	_add("Converts", "How they kill", func() -> String:
		var kinds: Array = [""] + KillMoves.KINDS
		_game.converts.wanted_kill = kinds[(kinds.find(_game.converts.wanted_kill) + 1) % kinds.size()]
		return "The next ones, wherever there is room for it.", KEY_NONE, func() -> String: return {"": "by chance", "guts": "guts out", "mauls": "sits on them", "bites": "head off", "halves": "in two"}[_game.converts.wanted_kill])
	_add("Converts", "It kills somebody here now", func() -> String:
		var it := _game.converts.kill_here()
		return "Nobody else is here, or there is no room." if it == null else "Look.")
	for i in Converts.MOST:
		var which := ["First", "Second", "Third", "Fourth", "Fifth", "Sixth"][i] as String
		_add("Converts", which + " convert, go there", _with_convert.bind(i, func(one: Convert) -> String: return _go_to(one.place, one.x)), KEY_NONE, func() -> String:
			var one := _convert(i)
			return "%s, %s, %s" % [one.called, _where(one.place), DOES[one.does]] if one else "nobody")
		_add("Converts", "    watch it", func() -> String: return _watch(_game.spectator.of_convert(i)), KEY_NONE, func() -> String: return _on(_game.spectator.whom == _game.spectator.of_convert(i)))
		_add("Converts", "    its true face", _with_convert.bind(i, func(one: Convert) -> String:
			one.unmasked = not one.unmasked
			return "One sees it, but it does not know that." if one.unmasked else "Like anybody else again."), KEY_NONE, func() -> String:
				var one := _convert(i)
				return "" if one == null else ("open" if one.is_open() else ("shown" if one.unmasked else "hidden")))
		_add("Converts", "    exposed", _with_convert.bind(i, func(one: Convert) -> String:
			one.open_up()
			return "It shows what it is, and hunts."), KEY_NONE, func() -> String:
				var one := _convert(i)
				return "" if one == null else ("yes, I know what it is" if one.is_exposed() else ("no, but we have met" if one.memory.met else "no, never met")))
		_add("Converts", "    it dies", _with_convert.bind(i, func(one: Convert) -> String:
			one.die()
			return "The Father knows."), KEY_NONE, func() -> String:
				var one := _convert(i)
				return "" if one == null else "%d of %d bullets" % [one.hits, one.bears()])


## In words, in the order of Convert.Does.
const DOES := ["walks about", "comes to my door", "knocks", "waits at a door", "talks to me", "leads me to a closet", "looks after me", "opens its face", "hunts", "is stunned", "kills", "dead", "gets up", "goes to its floor", "calls for help", "goes from door to door", "beats at a door", "goes back for its rifle", "is a soldier again", "falls", "waits for a blood test", "goes along with police", "follows somebody", "looks into a room", "drags a body home", "hides in the lair"]


func _convert(i: int) -> Convert:
	var living := _game.converts.alive()
	return living[i] if i < living.size() else null


func _with_convert(i: int, what: Callable) -> String:
	var one := _convert(i)
	return what.call(one) if one else "There is no such one now."


func _where(path: String) -> String:
	return _game.menu._place(path)


## Next to something, on the side where there is room.
func _go_to(path: String, x: float) -> String:
	if not _game.teleport(path):
		return "Not now."
	var level := _game.level
	_game.survivor.place(clampf(x + (120.0 if x - 120.0 < level.walk_from else -120.0), level.walk_from, level.walk_to))
	return "In " + _where(path) + "."


## People of the map and what they know. The game has none, so there are some to try out: two against two, who hate each other.
## They are never saved.
const TRIAL := ["red", "blue"]


func _fill_people() -> void:
	var alife := _game.alife
	_add("People", "Who lives here", func() -> String:
		var floors := alife.floors()
		return ", ".join(floors.keys().map(func(number: int) -> String: return "floor %d: %s" % [number, ", ".join(floors[number])])) if floors else "Nobody has a home yet.", KEY_NONE, func() -> String: return "%d alive" % alife.alive().size())
	_add("People", "The last fight", func() -> String:
		if alife.outcomes.is_empty():
			return "There was none."
		var last: Dictionary = alife.outcomes[-1]
		return "%s won against %s in %s, %d dead." % [last.won, last.lost, _where(last.place), last.dead])
	_add("People", "Trial: two against two in this hall", func() -> String: return _try_people(2))
	_add("People", "Trial: one stranger with a gun", func() -> String: return _try_people(1))
	_add("People", "Trial: take them away again", func() -> void:
		for one: Folk in alife.people.filter(func(who: Folk) -> bool: return who.faction in TRIAL):
			alife.remove(one))
	for what: Array in [["the soldiers", "military"], ["me", "survivors"]]:
		_add("People", "Trial: they hate %s" % what[0], func() -> void:
			_make_trial()
			var hates := _game.factions.of("red").is_hostile_to(what[1])
			for id: String in TRIAL:
				_game.factions.of(id).feels[what[1]] = 0.0 if hates else -1.0
				_game.factions.of(what[1]).feels[id] = 0.0 if hates else -1.0, KEY_NONE, func() -> String: return _on(_game.factions.of("red") != null and _game.factions.of("red").is_hostile_to(what[1])))
	for by: int in [25, -25]:
		_add("People", "My name with the soldiers %+d" % by, func() -> void: _game.factions.all.military.feel(by / 100.0), KEY_NONE, func() -> String: return "%+d" % roundi(_game.alife.social.name_with("military")))
		_add("People", "Everybody here thinks %s of me" % ("more" if by > 0 else "less"), func() -> String:
			var all := _game.alife.alive().filter(func(one: Folk) -> bool: return one.is_shown())
			for one: Folk in all:
				one.mind.opinions.remember("fed" if by > 0 else "slight", "player", "me", "", "", by)
			return "" if all else "There is nobody here.")
	_add("People", "Two people here talk now", func() -> String:
		var all := _game.alife.everybody().filter(func(one: Soldier) -> bool: return one.is_shown() and _game.alife.social.has_time(one))
		for one: Soldier in all:
			for other: Soldier in all:
				if one is Folk and one != other and not _game.speech.is_in_exchange(one):
					_game.alife.social._next[Social.pair_key(one, other)] = 0.0
					if _game.alife.social.meet(one, other):
						return ""
		return "It takes two people here who have time.")
	_add("People", "Watch the next one", func() -> String:
		var first := _game.squad.everybody().size() + 2
		for i in alife.people.size():
			var next := first + posmod(maxi(_game.spectator.whom, first - 1) - first + 1 + i, alife.people.size())
			if _game.spectator.watch(next):
				return "Watching %s." % alife.people[next - first].called
		return "Nobody is there.")
	for i in 6:
		_add("People", "Person %d, go there" % (i + 1), func() -> String:
			var living := alife.alive()
			return _go_to(living[i].place, living[i].x) if i < living.size() else "There is no such one now.", KEY_NONE, func() -> String:
				var living := alife.alive()
				return "%s, %s, floor %d" % [living[i].called, Band.Wants.keys()[alife.band_of(living[i]).wants].to_lower(), _game.building.floor_of(living[i].place)] if i < living.size() else "")


func _make_trial() -> void:
	for i in 2:
		if not _game.factions.all.has(TRIAL[i]):
			_game.factions.all[TRIAL[i]] = Faction.new(TRIAL[i], {name = TRIAL[i].capitalize(), wants = "To be looked at.", feels = {"mimics": -1.0, TRIAL[1 - i]: -1.0}})


func _try_people(sides: int) -> String:
	var place := _game.level.scene_file_path
	if not _game.building.is_hall(place):
		return "Stand in a hall for that."
	_make_trial()
	var level := _game.level
	for side in sides:
		for i in 2 if sides > 1 else 1:
			var number := _game.alife.people.size()
			var one := _game.alife.add({id = "trial_%d" % number, name = "%s %d" % [TRIAL[side].capitalize(), number], faction = TRIAL[side], band = "%s %d" % [TRIAL[side], _game.clock.day] if sides > 1 else "", gun = "p12", brave = 0.7, does = "roams", career = ["maintenance", "nurse", "courier", "chef"][(side * 2 + i) % 4], woman = side == 0 and i == 1})
			if one:
				_game.alife._comes(one)
				one.enter(place, lerpf(level.walk_from, level.walk_to, 0.12 + 0.05 * i) if side == 0 else lerpf(level.walk_from, level.walk_to, 0.88 - 0.05 * i))
				one.facing = 1.0 if side == 0 else -1.0
	return "They are at both ends of this hall." if sides > 1 else "At the left end of this hall."


## Who one is, who lives where, and what floor 23 asks for. Starting anew keeps the game before under Load game.
func _fill_careers() -> void:
	for id: String in Careers.PLAYED:
		_add("Careers", "New: " + Careers.ALL[id].name.to_lower(), func() -> void: _game.menu.begin_as.call_deferred({chosen = id, woman = Careers.is_woman, look = {}, seed = randi_range(1, 999999)}),
			KEY_NONE, func() -> String: return "you" if Careers.chosen == id else "")
	_add("Careers", "New: anybody", func() -> void: _game.menu.begin_as.call_deferred(CareerPage.anybody()))
	_add("Careers", "Man or woman", func() -> void:
		Careers.is_woman = not Careers.is_woman
		_game.survivor.wear(_game.inventory), KEY_NONE, func() -> String: return "woman" if Careers.is_woman else "man")
	for what: String in Stats.ALL:
		_add("Careers", Stats.ALL[what][0], func() -> void: Stats.levels[what] = Stats.mine(what) % Stats.MOST + 1, KEY_NONE, func() -> String: return "%d of %d" % [Stats.mine(what), Stats.MOST])
	_add("Careers", "A longer beard", func() -> void:
		Careers.shaved = _game.clock.day - (Careers.BEARDS + [0])[Careers.beard], KEY_NONE, func() -> String: return ["shaved", "stubble", "short", "full"][Careers.beard])
	_add("Careers", "Clothes of the next career", func() -> void:
		_outfit = (_outfit + 1) % Careers.ORDER.size()
		var one: Dictionary = Careers.ALL[Careers.ORDER[_outfit]]
		_game.inventory.worn.fill(null)
		for id: String in [one.tops[0]] + one.worn:
			var piece := Item.new(id)
			_game.inventory.worn[Item.SLOTS.find(piece.slot())] = piece
		_game.inventory.fasten()
		_game.inventory.clothes_changed.emit(), KEY_NONE, func() -> String: return Careers.ORDER[_outfit])
	_add("Careers", "To floor 23, the gates", func() -> String: return "" if _game.teleport(Building.place("hall_23_east")) else "Not now.")
	_add("Careers", "Master key", _give.bind("master_key"))
	_add("Careers", "Staff card", _give.bind("staff_card"))
	_add("Careers", "Who lives here", func() -> String:
		var room := Building.home_of(Building.short(_game.level.scene_file_path))
		var here := Residents.of(Building.ROOMS[room][0]) if Building.ROOMS.has(room) else []
		return ", ".join(here.map(func(one: Dictionary) -> String: return "%s (%s)" % [one.name, one.work])) if here else "Nobody on the list.")


## What one sees of whoever is watched. N switches it as well while watching.
func _add_goggles(to: String) -> void:
	_add(to, "Night vision when watching", func() -> void: _game.spectator.goggles = (_game.spectator.goggles + 1) % Spectator.Goggles.size() as Spectator.Goggles, KEY_NONE,
		func() -> String: return ["if dark", "on", "off"][_game.spectator.goggles])


func _generator(number: int) -> String:
	var engine := _game.building.generator_of(number)
	if engine.wrecked:
		return "wrecked"
	return "runs" if engine.running else ("stands still" if engine.has_plug else "no plug")


func _on(yes: bool) -> String:
	return "on" if yes else "off"


func _is_way_open() -> bool:
	var walls := _game.building
	return not walls.chained and not walls.escape_shut and walls.hook_up and walls.roof_open


func _watch(whom: int) -> String:
	if _game.spectator.whom == whom:
		_game.spectator.stop()
		return ""
	return "" if _game.spectator.watch(whom) else "Not in the building right now."


## The knock needs it outside, in the dark. For the others everything has to be there already.
func _start(event: WorldEvent) -> String:
	if event.is_running:
		return "It runs already."
	var room := Building.short(_game.level.scene_file_path)
	if event.id == "plea" and room != "office_apartment":
		return "Stand at home for that."
	if event.id in ["false_knock", "plea"]:
		if not Building.is_apartment(room) or not Building.ROOMS.has(room):
			return "Stand in a flat for that."
		if _game.mimic.state == Mimic.State.AWAY:
			_game.mimic.arrive()
		_game.mimic.come_near(_game.level.scene_file_path, _game.survivor.world_x)
		_game.mimic.home_known = 1.0
		if _game.building.is_bright(_game.mimic.place):
			_game.clock.hour = 22.5
			_game.building.live[_game.building.floor_of(_game.mimic.place)] = false
			_game._mind_power()
	if not event._can_begin():
		return {
			"night_raid": "It has to be night, with the pilot on the roof.", "sealed_door": "The soldiers have to be here.", "flare": "Light a flare first, with the soldiers here.",
		}.get(event.id, "Not possible right now.")
	event.start()
	return "It begins."


func _give_keycard() -> String:
	var room := Building.home_of(Building.short(_game.level.scene_file_path))
	return _give("keycard:" + room) if Building.ROOMS.has(room) else "Stand in a flat for that."


func _give(id: String) -> String:
	var item := Item.new(id)
	var one: Array[Item] = [item]
	if _game.inventory.take(one, 0):
		_game.inventory.clothes_changed.emit()
		return item.title() + ": I have it."
	Stash.drop(_game.level, item, _game.survivor.world_x)
	return item.title() + ": on the floor, my hands and pockets are full."


## Runs what has this key. False if nothing has it.
func run_key(key: Key) -> bool:
	for one: String in TOPICS:
		for command: Dictionary in _all[one]:
			if command.key == key and key != KEY_T: # that one is held
				_call(command)
				return true
	return false


## The log says that it was the console, if somebody dies of it.
func _call(command: Dictionary) -> Variant:
	_game.event_log.is_command = true
	var told: Variant = command.run.call()
	_game.event_log.is_command = false
	return told


func run(command: Dictionary) -> void:
	var told: Variant = _call(command)
	_told = told if told is String and told != "" else command.words + "."
	_show_result(0.0)


## What was changed has to be drawn, so the game runs for a moment.
func _show_result(seconds: float) -> void:
	if not is_inside_tree() or not get_tree().paused: # the map maker took its place
		return
	get_tree().paused = false
	if seconds > 0.0:
		await get_tree().create_timer(seconds).timeout
	else:
		for i in 3:
			await get_tree().process_frame
	if _open and stops:
		get_tree().paused = true


# --- the mouse and the keys ---

## A LogPage, a FactionPage, or null when the page is a list of commands.
func _drawn_page() -> RefCounted:
	return {LOG: _log, FACTIONS: _factions}.get(topic)


func box() -> Rect2:
	if _drawn_page():
		return Rect2(AT, Vector2(WIDE, TOP + _drawn_page().high()))
	return Rect2(AT, Vector2(WIDE, TOP + mini(ceili(_all[topic].size() / float(_columns())), SHOWS) * ROW + 18.0))


func _columns() -> int:
	return COLUMNS.get(topic, 2)


func row(i: int) -> Rect2:
	var wide := (WIDE - 10.0) / _columns()
	return Rect2(AT + Vector2(5.0 + (i % _columns()) * wide, TOP + (i / _columns() - _scroll) * ROW), Vector2(wide - 3.0, ROW - 2.0))


func _is_in_view(i: int) -> bool:
	return i / _columns() >= _scroll and i / _columns() < _scroll + SHOWS


func tab(which: int) -> Rect2:
	var x := AT.x + 5.0
	for i in which:
		x += _width(TOPICS[i]) + GAP
	return Rect2(x, AT.y + 19.0, _width(TOPICS[which]) + GAP, TAB)


func time_switch() -> Rect2:
	return Rect2(AT + Vector2(WIDE - 184.0, 3.0), Vector2(116, 13))


func search_box() -> Rect2:
	return Rect2(AT + Vector2(100.0, 3.0), Vector2(190, 13))


func one_second() -> Rect2:
	return Rect2(AT + Vector2(WIDE - 64.0, 3.0), Vector2(59, 13))


static func _width(words: String) -> float:
	return BagScreen.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x


## The command under the mouse, or -1.
func _command_at(at: Vector2) -> int:
	for i in _shown().size():
		if _is_in_view(i) and row(i).has_point(at):
			return i
	return -1


func _is_on_it() -> bool:
	return is_offered() and (button().has_point(_pointer) or _has_speed_button() and speed_button().has_point(_pointer) or _open and box().has_point(_pointer))


func _input(event: InputEvent) -> void:
	if not is_offered():
		return
	if event is InputEventMouse:
		_pointer = (event as InputEventMouse).position / BagScreen.zoom_for(get_viewport_rect().size)
		var click := event as InputEventMouseButton
		if click and not click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _holds: # the game acts on letting go too
			_holds = false
			get_viewport().set_input_as_handled()
			return
		if not _is_on_it():
			if click and click.pressed: # into the game, which gets its keys back
				_types = false
			return
		_game._mouse_rests = INF
		get_viewport().set_input_as_handled()
		if click and click.pressed:
			if click.button_index == MOUSE_BUTTON_LEFT:
				_holds = true
				_press(_pointer)
			elif _open and click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				if _drawn_page():
					_drawn_page().roll(3 if click.button_index == MOUSE_BUTTON_WHEEL_DOWN else -3)
					return
				var most := ceili(_shown().size() / float(_columns())) - SHOWS
				_scroll = clampi(_scroll + (1 if click.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, maxi(0, most))
	elif event is InputEventKey and is_typing() and not event.physical_keycode in [KEY_QUOTELEFT, KEY_F11]:
		get_viewport().set_input_as_handled()
		if event.pressed:
			_type(event)
	elif event is InputEventKey and event.pressed and not event.is_echo():
		if event.physical_keycode == KEY_QUOTELEFT:
			if _open:
				close()
			else:
				open()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_ESCAPE and _open:
			close()
			get_viewport().set_input_as_handled()


func _press(at: Vector2) -> void:
	if button().has_point(at):
		if _open:
			close()
		else:
			open()
		return
	if _has_speed_button() and speed_button().has_point(at):
		_game.speed.switch()
		return
	if time_switch().has_point(at):
		stops = not stops
		get_tree().paused = stops
		_told = "The game stands still while this is open." if stops else "The game goes on while this is open."
		return
	if one_second().has_point(at) and stops:
		_told = "One second."
		_show_result(1.0)
		return
	if search_box().has_point(at):
		topic = "Items"
		_types = true
		_scroll = 0
		return
	for i in TOPICS.size():
		if tab(i).has_point(at):
			if TOPICS[i] == NPCS:
				close()
				if not _game.spectator.open_list():
					open()
					_told = "Nobody is in the building."
				return
			topic = TOPICS[i]
			_look_for("")
			_types = topic == "Items"
			return
	if _drawn_page():
		_drawn_page().press(at, AT + Vector2(0, TOP))
		return
	var which := _command_at(at)
	if which >= 0:
		run(_shown()[which])


func _process(_delta: float) -> void:
	_watches = _game.spectator.is_on()
	visible = is_offered()
	if not visible:
		if _open:
			_open = false
			get_tree().paused = _game.menu.visible
		return
	size = get_viewport_rect().size
	scale = Vector2.ONE * BagScreen.zoom_for(size)
	if _is_on_it() or _open and get_tree().paused:
		_game.cursor.show_as(Cursor.Look.HAND, int(maxf(1.0, scale.x)))
	queue_redraw()


# --- the picture ---

## Where other lines for testing may begin.
func lines_from() -> float:
	return box().end.y + 14.0 if _open else 32.0


func _draw() -> void:
	_button(button(), "Console", _open)
	if _has_speed_button():
		_button(speed_button(), _game.speed.words(), _game.speed.is_fast)
	if not _open:
		return
	draw_rect(box(), Color(BagScreen.FILL, 1.0))
	draw_rect(box(), BagScreen.LINE, false, 1.0)
	var clock := _game.clock
	_write(AT + Vector2(7, 13), "Day %d, %02d:%02d" % [clock.day, int(clock.hour), int(fposmod(clock.hour, 1.0) * 60.0)], BagScreen.INK)
	_draw_search()
	_button(time_switch(), "Game stands still" if stops else "Game goes on", not stops)
	if stops:
		_button(one_second(), "1 second", false)
	for i in TOPICS.size():
		var at := tab(i)
		_write(at.position + Vector2(GAP / 2.0, 11), TOPICS[i], BagScreen.INK if TOPICS[i] == topic or at.has_point(_pointer) else BagScreen.DIM)
		if TOPICS[i] == topic:
			draw_rect(Rect2(at.position + Vector2(GAP / 2.0, TAB - 2.0), Vector2(at.size.x - GAP, 1)), BagScreen.INK)
	if _drawn_page():
		_drawn_page().draw(self, AT + Vector2(0, TOP), WIDE)
		return
	for i in _shown().size():
		if not _is_in_view(i):
			continue
		var command: Dictionary = _shown()[i]
		var at := row(i)
		var state: String = command.state.call() if command.state.is_valid() else ""
		var is_next := i == 0 and _search != "" and is_typing()
		draw_rect(at, Color(BagScreen.LINE, 0.6 if at.has_point(_pointer) or is_next else 0.22))
		_write(at.position + Vector2(4, 9), command.words, BagScreen.INK)
		var right := at.end.x - 4.0
		if state:
			right -= _width(state)
			_write(Vector2(right, at.position.y + 9.0), state, BagScreen.INK if state != "off" else BagScreen.DIM)
			right -= 6.0
		if command.key != KEY_NONE:
			var hint: String = ("Alt " if command.key >= KEY_0 and command.key <= KEY_9 else "") + OS.get_keycode_string(command.key)
			_write(Vector2(right - _width(hint), at.position.y + 9.0), hint, BagScreen.DIM)
	var rounds := ceili(_shown().size() / float(_columns()))
	var foot := Vector2(AT.x + 7.0, box().end.y - 5.0)
	_write(foot, _told if _told else (_hint() if _search else "Wheel for more." if rounds > SHOWS else "Esc or Console closes this."), BagScreen.DIM)
	if rounds > SHOWS:
		var high := SHOWS * ROW
		draw_rect(Rect2(box().end.x - 4.0, AT.y + TOP + high * _scroll / rounds, 2, high * SHOWS / rounds), BagScreen.DIM)


func _hint() -> String:
	return "Enter takes the first, a click any of them. Esc clears the search." if _found else "No item is called that. Esc clears the search."


func _draw_search() -> void:
	var at := search_box()
	var lit := is_typing()
	draw_rect(at, Color(0, 0, 0, 0.35))
	draw_rect(at, BagScreen.INK if lit or at.has_point(_pointer) else BagScreen.LINE, false, 1.0)
	_write(at.position + Vector2(4, 9), _search if _search or lit else "Search items", BagScreen.INK if _search else BagScreen.DIM)
	if lit:
		draw_rect(Rect2(at.position + Vector2(5.0 + _width(_search), 2), Vector2(1, 9)), BagScreen.INK)
	if _search:
		var many := "%d found" % _found.size()
		_write(Vector2(at.end.x - 4.0 - _width(many), at.position.y + 9.0), many, BagScreen.DIM)


func _button(at: Rect2, words: String, lit: bool) -> void:
	draw_rect(at, Color(BagScreen.FILL, 1.0))
	draw_rect(at, BagScreen.INK if lit or at.has_point(_pointer) else BagScreen.LINE, false, 1.0)
	_write(at.position + Vector2(roundf((at.size.x - _width(words)) / 2.0), at.size.y - 4.0), words, BagScreen.INK if lit or at.has_point(_pointer) else BagScreen.DIM)


func _write(at: Vector2, what: String, color: Color) -> void:
	draw_string(BagScreen.FONT, at + Vector2.ONE, what, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, 0.6))
	draw_string(BagScreen.FONT, at, what, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
