class_name Breach
extends RefCounted
## What the soldiers do about whatever stands in their way (`game.squad.breach`). They do not know about it before one of
## them stands in front of it, and from then on all of them do: they go round it as long as there is another way. When
## there is none, they open it. Piled up furniture is torn apart, whatever noise that makes. For a shutter, a gate or a chain they
## have tools (Toolbox), and each of those takes one job of them. When none are left they can still force a shutter up and break a
## security gate with their hands, slowly and loudly, but no plain gate and no chain: then they tell Reyes over the radio, who has
## spare ones in the helicopter, and go on with something else until she has brought them. What they opened stays open.
## They also break into flats where nobody answers, as long as enough tools are left for the switches of the halls.

enum Kind {NONE, SHUTTER, FURNITURE, SECURITY, GATE}

## Seconds that one of them needs, with furniture for each game minute that an axe takes. Two of them need half of that.
const TAKES := {Kind.SHUTTER: Shutter.BY_HAND, Kind.FURNITURE: 3.6, Kind.SECURITY: 26.0, Kind.GATE: Toolbox.FORCES_FOR}
## Furniture that takes more minutes than that is not for the two of them.
const TOO_MUCH := 120.0
const LOUD := {Kind.SHUTTER: Shutter.LOUD, Kind.FURNITURE: 1.0, Kind.SECURITY: 1.2, Kind.GATE: 0.5}
const SOUNDS := {Kind.SHUTTER: "cord", Kind.FURNITURE: "bang", Kind.SECURITY: "kick", Kind.GATE: "locked"}
const BLOWS_EVERY := {Kind.SHUTTER: 2.8, Kind.FURNITURE: 1.2, Kind.SECURITY: 1.5, Kind.GATE: 2.4}
## From so near they see that it is shut. And how near the other one is to lend a hand, and where he stands.
const REACH := 40.0
const HELPS_WITHIN := 220.0
const BESIDE := 34.0
## Hours that they put off moving on for new tools.
const WAITS := 5.0
## Flats that they break into on each floor, and jobs that they keep back for the halls and what stands in their way.
const FLATS_EACH := 2
const KEEPS_BACK := 4
const FOUND := {
	Kind.SHUTTER: "\"Shutter's down on %d. Looking for another way.\"", Kind.FURNITURE: "\"Hall's blocked on %d. Furniture. Looking for another way.\"",
	Kind.SECURITY: "\"Security gate on %d, locked. Looking for another way.\"", Kind.GATE: "\"Locked gate on %d. Looking for another way.\"",
}
const OPENS := {
	Kind.SHUTTER: "\"No other way. Forcing the shutter.\"", Kind.FURNITURE: "\"No other way. Tearing it down. This will be loud.\"",
	Kind.SECURITY: "\"No other way. Opening the gate.\"", Kind.GATE: "\"No other way. Cutting the gate.\"",
}

## What they have stood in front of: {"hallway:Gate": Kind}.
var known := {}
## They have asked Reyes for tools, because without any there is no way on.
var needs_tools := false
var asked_at := -INF
## While a way is looked for through what they could open, and for the question whether tools would help.
var forces := false
var _pretends := false
## Seconds of work so far, by the same key.
var _done := {}
## By floor: how many flats they have broken into.
var flats := {}
var _blow := 0.0
var _worked_at := -INF
var _part := 0.0
var _seconds := 0.0
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


static func key_of(bar: Node) -> String:
	return "%s:%s" % [Building.short((bar.get_parent() as Level).scene_file_path), bar.name]


static func kind_of(bar: Node) -> Kind:
	if bar is Shutter:
		return Kind.SHUTTER
	if bar is Blockade:
		return Kind.FURNITURE if (bar as Blockade).minutes <= TOO_MUCH else Kind.NONE
	if bar is SecurityGate:
		return Kind.SECURITY
	return Kind.GATE if bar is Gate else Kind.NONE


func takes(bar: Node) -> float:
	var kind := kind_of(bar)
	if kind == Kind.FURNITURE:
		return TAKES[kind] * (bar as Blockade).minutes
	return minf(TAKES[kind], Toolbox.FORCES_FOR) if has_tools() else TAKES[kind]


func has_tools() -> bool:
	return _pretends or _squad.men.any(func(man: Soldier) -> bool: return man.is_awake() and Toolbox.uses(man) > 0)


## One of whoever is at work there, or else of the other: they are never far apart.
func _spends(man: Soldier) -> void:
	for one: Soldier in [man] + _squad.men:
		if Toolbox.spend(one):
			return


# --- the way ----------------------------------------------------------------------------------------------------------

## Something they know of shuts that stretch, and they do not mean to open it.
func bars(place: String, from: float, to: float) -> bool:
	for bar: Node in _game.building._bars(place, from, to):
		var kind := kind_of(bar)
		if kind == Kind.NONE:
			return true
		if not known.has(key_of(bar)) or kind == Kind.SHUTTER and _squad.forces_shutters:
			continue
		if not forces or kind == Kind.GATE and not has_tools():
			return true
	return false


## The same within one place, where doors that nobody of them minds do not count.
func shuts(place: String, from: float, to: float) -> bool:
	return _game.building._bars(place, from, to).any(func(bar: Node) -> bool: return known.has(key_of(bar)) and not (bar is Shutter and _squad.forces_shutters))


## What it costs to open whatever is in between, as so much of a walk.
func costs(place: String, from: float, to: float) -> float:
	if not forces and not _squad.forces_shutters:
		return 0.0
	var all := 0.0
	for bar: Node in _game.building._bars(place, from, to):
		if known.has(key_of(bar)):
			all += takes(bar) * Soldier.WALKS * (0.5 + LOUD[kind_of(bar)])
	return all


## The chain on the stairs up to floor 26.
func cuts_chain() -> bool:
	return forces and has_tools()


## Nobody stops to break something open while he runs, and only the two of them do it.
func may_force(man: Soldier, speed: float) -> bool:
	return (man in _squad.men or _squad.vanguard.has(man)) and speed < Soldier.RUNS


## The way through what they can open, or [], see Squad._way_to.
func forced_way(man: Soldier, to: String, to_x: float) -> Array:
	forces = true
	var found := _squad._way_to(_squad._walks(man.place, man.x), to, to_x)
	forces = false
	return found


## Nothing leads there. When tools would change that, Reyes hears about it.
func no_way(man: Soldier, to: String, to_x: float) -> void:
	if needs_tools or has_tools() or not may_force(man, Soldier.WALKS):
		return
	_pretends = true
	var found := forced_way(man, to, to_x)
	_pretends = false
	if found:
		asks(man)


func asks(man: Soldier) -> void:
	if needs_tools or not _squad.pilot.can_fly() or _squad.supplies.stock.toolboxes <= 0:
		return
	if _game.traces.now() < asked_at + Supplies.CALLS_AGAIN:
		return
	asked_at = _game.traces.now()
	if _squad.radio.hears(_squad.pilot, man): # too far down she gets nothing of it
		needs_tools = true
		_squad.supplies.rush = true
		_squad.supplies.order.toolboxes = 1
	_squad.radio.talk([[man.look, "Valkyrie-Two, %s. Locked gate on %d, no way around it, and we're out of tools. Bring a toolbox." % [man.surname(), _game.building.floor_of(man.place)]], ["pilot", "Copy. One toolbox. Coming down to your checkpoint."]])


## They are on their way, and it is worth putting off the move for them.
func is_waiting() -> bool:
	return needs_tools and _game.traces.now() < asked_at + WAITS


# --- flats that nobody opens --------------------------------------------------------------------------------------------

func may_break_in(room: String) -> bool:
	return room != Flats.HOME and not _game.building.is_shut_in(Building.place(room)) and Toolbox.uses_of(_squad.men) > KEEPS_BACK and flats.get(_floor_of(room), 0) < FLATS_EACH


func breaks_in(room: String) -> void:
	flats[_floor_of(room)] = flats.get(_floor_of(room), 0) + 1
	_spends(_squad.leader())
	Toolbox.open_door(_game, room)
	_is_loud(_squad.leader(), "door_breaks", Toolbox.FORCES_LOUD)


func _floor_of(room: String) -> int:
	return _game.building.floor_of(Building.place(room))


# --- in front of it ----------------------------------------------------------------------------------------------------

## He walks towards `to_x`. True while something shut keeps him: he sees it for the first time, or he is opening it.
func meets(man: Soldier, to_x: float, delta: float) -> bool:
	if man is Refugee: # they go where he went
		return false
	if _game.work_lights.goes_on(man, delta):
		_worked_at = _seconds
		return true
	for bar: Node in _game.building._bars(man.place, man.x, man.x + clampf(to_x - man.x, -REACH, REACH)):
		var kind := kind_of(bar)
		if kind == Kind.NONE:
			continue
		var key := key_of(bar)
		if not known.has(key):
			known[key] = kind
			man.start(Soldier.Does.STANDS)
			if not (kind == Kind.SHUTTER and _squad.forces_shutters):
				_squad._shout(FOUND[kind] % _game.building.floor_of(man.place), man, "all")
			return true
		if kind == Kind.GATE and not has_tools():
			asks(man)
			man.start(Soldier.Does.STANDS)
			return true
		_works_on(man, bar, kind, delta)
		return true
	# he takes his light along once nothing is in their way any more
	return not _game.building.is_barred(man.place, man.x, to_x) and _game.work_lights.packs_up(man, delta)


## Somebody is at it right now, so the other one does not cover him but helps, or watches his back.
func is_at_it() -> bool:
	return _seconds - _worked_at < 0.3


## How much of what they work on now is done, from 0 to 1.
func done() -> float:
	return _part


func _works_on(man: Soldier, bar: SideDoor, kind: Kind, delta: float) -> void:
	var key := key_of(bar)
	if man.does != Soldier.Does.WORKS:
		man.facing = signf(bar.position.x - man.x)
		man.start(Soldier.Does.WORKS)
		if not is_at_it():
			_squad._shout(OPENS[kind], man, "all")
	var with_tools := kind != Kind.FURNITURE and has_tools()
	_worked_at = _seconds
	if kind in [Kind.FURNITURE, Kind.SECURITY] and _game.work_lights.lights(man, delta): # the others are quick
		return
	var hands := 1.0
	var other := _squad._partner(man)
	if other and kind in [Kind.FURNITURE, Kind.SECURITY] and not _squad.sweep.solo and other.place == man.place and absf(other.x - man.x) < HELPS_WITHIN and not other.does in [Soldier.Does.RELOADS, Soldier.Does.DOWN, Soldier.Does.FALLS, Soldier.Does.FLINCHES]:
		if other.does == Soldier.Does.WORKS or other.walk_to(man.x - man.facing * BESIDE, Soldier.HURRIES, delta):
			if other.does != Soldier.Does.WORKS:
				other.facing = man.facing
				other.start(Soldier.Does.WORKS)
			hands = 2.0
	_done[key] = _done.get(key, 0.0) + delta * hands
	var part := minf(1.0, _done[key] / takes(bar))
	_part = part
	if kind == Kind.SHUTTER:
		bar.amount = maxf(bar.amount, part)
		bar.queue_redraw()
	elif kind == Kind.FURNITURE:
		(bar as Blockade).done = maxf((bar as Blockade).done, part)
	_blow -= delta * hands
	if _blow <= 0.0:
		_blow = BLOWS_EVERY[kind]
		_is_loud(man, "locked" if with_tools else SOUNDS[kind], Toolbox.FORCES_LOUD if with_tools else LOUD[kind])
		if bar is Blockade:
			(bar as Blockade).be_struck()
	if part >= 1.0:
		if with_tools:
			_spends(man)
		_gives(man, bar, kind)
		for one: Soldier in [man, other]:
			if one and one.does == Soldier.Does.WORKS and one.place == man.place:
				one.start(Soldier.Does.STANDS)


## For whoever stands there, for the Mimic, and for everybody else in the building.
func _is_loud(man: Soldier, sound: String, loud: float) -> void:
	_game.sounds.play_from(man.place, sound, _game, man.x, minf(loud, 1.0))
	_game.hint_from(man.place, man.x, loud)
	_game.mimic.hear_people(man.place, man.x, loud, man.id_of())
	_game.alife.noise(man.place, man.x, loud, man)


func _gives(man: Soldier, bar: SideDoor, kind: Kind) -> void:
	known.erase(key_of(bar))
	_done.erase(key_of(bar))
	match kind:
		Kind.FURNITURE:
			bar.break_open()
			_is_loud(man, "wall_falls", LOUD[kind])
		Kind.SHUTTER:
			bar.amount = 1.0
			bar.is_open = true
		_:
			bar.locked = false
			bar.is_open = true
			bar.amount = 1.0
			_is_loud(man, "door", LOUD[kind])
	bar.queue_redraw()
	_squad._shout("\"We're through.\"", man, "all")
	tries_again()


## Whatever they gave up on because there was no way: doors, generators, and with them floors that they called done.
func tries_again() -> void:
	for room: String in _squad.knocked.keys():
		if _squad.knocked[room] == "no way":
			_squad.knocked.erase(room)
			_squad.sweep.floors.erase(_game.building.floor_of(Building.place(Building.ROOMS[room][1])))
	for number: int in _squad.sweep.engines.keys():
		if _squad.sweep.engines[number] == "no way":
			_squad.sweep.engines.erase(number)


# --- the tools ---------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_seconds += delta


## He has taken a new one out of the box or the helicopter.
func has_new_tools(man: Soldier) -> void:
	if needs_tools:
		needs_tools = false
		_squad._say("\"Got the toolbox. That gate is next.\"", man)
		tries_again()


## Another helicopter, and all of them have tools again.
func start_over() -> void:
	needs_tools = false
	flats.clear()


func words() -> String:
	return "blocked: %s   tools: good for %d jobs%s" % [", ".join(known.keys()) if known else "nothing", Toolbox.uses_of(_squad.men), ", asked for more" if needs_tools else ""]


func to_save() -> Dictionary:
	return {known = known.duplicate(), needs_tools = needs_tools, flats = flats.duplicate(), asked_at = asked_at, done = _done.duplicate()}


func from_save(kept: Dictionary) -> void:
	known = kept.get("known", {}).duplicate()
	needs_tools = kept.get("needs_tools", false)
	flats = kept.get("flats", {}).duplicate()
	asked_at = kept.get("asked_at", -INF)
	_done = kept.get("done", {}).duplicate()
