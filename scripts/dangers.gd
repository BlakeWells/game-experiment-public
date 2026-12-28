class_name Dangers
extends Node
## Dangerous ground (see DangerousGround) and everybody but the survivor, seen or not. It hurts whoever steps on it. Nobody
## knows of it before they have seen it, felt it or been told. Soldiers and police then lay a plank across it. Everybody else
## goes round, however far that is, and where there is no way round they stay on their side. Only whoever starves or wants to
## get home takes the power away, or runs through.
## The Mimic breaks a plank that it walks on. Soldiers also see to it that the lights burn where they are.
## What somebody is busy with here is a chore. It comes before everything but a fight.

## How long the list of what lies in a place is kept, by _moment(): a second while the game goes on.
const KEEPS := 2.0
## How far ahead whoever looks that way sees it: live it glows, dead only in some light.
const SEES := 170.0
const SEES_IN_LIGHT := 0.2
## Seconds until it can hurt the same one again, how far they are thrown beside it, and how much less it does to whoever
## knows and runs through.
const RESTS := 1.6
const THROWS := 18.0
const BRACED := 0.6
## So close to the edge they stop, and below this health people do not run through.
const STOPS := 24.0
const TOO_WEAK := 0.45
## What a way through it counts as, in pixels: more than any way round.
const COSTS := 30000.0
## Seconds at the switch of a hall, at the cable, and at a light switch.
const AT_BOX := 1.8
const LAYS_FOR := 2.4
const PLANK_BREAKS := 0.8
const AT_SWITCH := 0.4
## Seconds after which a chore is let be, and hours until the same is tried again.
const LASTS := 110.0
const ROUND_LASTS := 240.0
const AGAIN := 0.4
## And seconds until somebody who had to stop, for a fight for example, does not come back to it.
const WAITS := 40.0
## Whoever stands in front of it this long and has found nothing to do about it goes through after all.
const STANDS_FOR := 15.0
## How far away in the same room a switch is still theirs to turn.
const SWITCH_NEAR := 900.0

## In the soldiers' files a line in quotes is said aloud.
const LINES := {
	"sees": ["\"Live wire. Hold.\"", "\"Hot cable in the water. Stop.\""],
	"hit": ["\"Contact, live wire! I'm good.\"", "\"Damn. Floor's hot. Watch the water.\""],
	"plank": ["\"Plank's down. Cross on the wood.\"", "\"Covered. Stay on the board.\""],
}
const FOLK_LINES := {
	"sees": ["That water's live. Don't touch it.", "Wait. There's a cable in there."],
	"hit": ["Ah! The water! It's live!", "God, that burns!"],
	"off": ["Off. It's off. Now it's just water.", "There. No power, no shock."],
}
const POLICE_LINES := {
	"sees": ["Hold up. Live wire in the water.", "Watch it. That cable's hot."],
	"hit": FOLK_LINES.hit,
	"plank": ["Board's down. Walk on the board.", "Okay. That'll hold. One at a time."],
}

## By id: {key: the hour in which they learned of it}.
var known := {}
## By id: {key: true} for those that lay under a plank when they last saw them.
var covered := {}
## By id: {kind ("plank", "round", "wire", "switch", "lamps"), stage, ground, place, ...}.
var chores := {}
## By id: the ground that they mean to do something about.
var _means := {}
## By id: {what: hour until which they leave it alone}.
var _leaves := {}
var _was := {}
var _rests := {}
## Who runs through although they know.
var _runs := {}
## By id: how long they have stood in front of it.
var _stands := {}
var _grounds := {}
var _game: Game


func setup(game: Game) -> void:
	_game = game


# --- what there is ----------------------------------------------------------------------------------------------------

## In a place that somebody has built already.
func in_place(place: String) -> Array:
	if not _game.is_loaded(place):
		return []
	var level := _game.place_called(place)
	var now := _moment()
	var kept: Array = _grounds.get(place, [])
	if kept.is_empty() or kept[0] != level.get_instance_id() or absf(now - kept[2]) > KEEPS:
		kept = [level.get_instance_id(), level.get_children().filter(func(node: Node) -> bool: return node is DangerousGround and not node.is_queued_for_deletion()), now]
		_grounds[place] = kept
	return kept[1].filter(func(one: Object) -> bool: return is_instance_valid(one))


## Goes on with the game and with its clock, as a check may move only one of them. Both together are two for each second.
func _moment() -> float:
	return GameSpeed.seconds() + (_game.clock.day * 24.0 + _game.clock.hour) * _game.clock.seconds_per_hour


func is_live_in(place: String) -> bool:
	return in_place(place).any(func(one: DangerousGround) -> bool: return one.is_dangerous(_game))


func _place_of(ground: DangerousGround) -> String:
	return (ground.get_parent() as Level).scene_file_path


## The hall switch that feeds a place, or null.
func box_for(place: String) -> JunctionBox:
	var hall := _game.building.section_of(place)
	return _game.place_called(hall).get_node_or_null("JunctionBox") as JunctionBox if Flats.exists(hall) else null


func everyone() -> Array:
	var all := []
	all.append_array(_game.alife.everybody())
	all.append_array(_game.converts.alive())
	if _game.squad.sweep.brings:
		all.append(_game.squad.sweep.brings)
	if _game.mimic.state != Mimic.State.AWAY:
		all.append(_game.mimic)
	return all


# --- who knows ----------------------------------------------------------------------------------------------------------

func knows(who: Object, ground: DangerousGround) -> bool:
	return known.get(Alife.id_of(who), {}).has(ground.key())


## What one soldier knows the others hear over the radio. Whoever has just learned of it thinks about their way again.
func learn(who: Object, ground: DangerousGround) -> void:
	for one: Object in _game.squad.men + _game.squad.vanguard.men if _is_army(who) else [who]:
		var id := Alife.id_of(one)
		known.get_or_add(id, {})[ground.key()] = _game.traces.now()
		if ground.planked:
			covered.get_or_add(id, {})[ground.key()] = true
		elif covered.has(id):
			covered[id].erase(ground.key())
	if who is Folk:
		var band := _game.alife.band_of(who)
		if band:
			band._ways.erase(who)


## One tells the other. Returns how much of it was new.
func tell(from: Object, to: Object) -> int:
	var theirs: Dictionary = known.get_or_add(Alife.id_of(to), {})
	var news := 0
	for key: String in known.get(Alife.id_of(from), {}):
		if theirs.has(key):
			continue
		news += 1
		theirs[key] = known[Alife.id_of(from)][key]
		if covered.get(Alife.id_of(from), {}).has(key):
			covered.get_or_add(Alife.id_of(to), {})[key] = true
	return news


## For whoever looks for a way: how much dearer this stretch is, as far as they know. Not for those who bring a plank.
func costs(who: Object, place: String, from: float, to: float) -> float:
	return COSTS if not _lays_planks(who) and _in_the_way(who, place, from, to) != null else 0.0


## A plank counts as long as they have not seen that it is gone.
func _in_the_way(who: Object, place: String, from: float, to: float) -> DangerousGround:
	var safe: Dictionary = covered.get(Alife.id_of(who), {})
	for ground: DangerousGround in in_place(place):
		if ground.is_between(from, to) and knows(who, ground) and not ground.is_gone() and not safe.has(ground.key()) and (ground.planked or ground.is_dangerous(_game)):
			return ground
	return null


## Whether a way (see Walking.find) and then the walk to `to_x` leads across something that they know of.
func crosses(who: Object, way: Array, to_x: float) -> bool:
	var place: String = who.place
	var x: float = who.x
	for one: Array in way:
		if costs(who, place, x, one[1]) > 0.0:
			return true
		place = one[0]
		x = one[2]
	return costs(who, place, x, to_x) > 0.0


## Whether somebody would rather not go there at all than go that way.
func refuses(who: Folk, to: String, way: Array, to_x: float) -> bool:
	if not crosses(who, way, to_x) or _is_led(who):
		return false
	var band := _game.alife.band_of(who)
	if band == null or band.home and to == Building.place(band.home):
		return false
	return not (band.living and band.living._is_starving(who))


## Whether there is another way to the far side of it.
func _is_way_round(who: Person, ground: DangerousGround) -> bool:
	var beyond := _beyond(who, ground)
	var way := Walking.find(_game, who.place, who.x, who.place, beyond, _keys_of(who), {}, who)
	return not way.is_empty() and not crosses(who, way, beyond)


func _beyond(who: Person, ground: DangerousGround) -> float:
	return ground.position.x + signf(ground.position.x - who.x) * (ground.half + STOPS + 10.0)


func _keys_of(who: Person) -> Array:
	var keys: Array = _game.alife.following.opens(who) if who is Folk or who is Convert else []
	var band := _game.alife.band_of(who) if who is Folk else null
	return band.keys() + keys if band else keys


func _lays_planks(who: Object) -> bool:
	return who is Officer or _is_army(who)


func _is_army(who: Object) -> bool:
	return who is Soldier and not who is Folk and (_game.squad.men.has(who) or _game.squad.vanguard.has(who))


## Somebody comes near with open eyes. The Mimic goes by its ears: it has to feel it first.
func _look_at(who: Object, id: String, ground: DangerousGround) -> void:
	if not who is Person or ground.is_gone():
		return
	var gap: float = ground.position.x - who.x
	if absf(gap) > ground.half + SEES or gap * who.facing < 0.0 or who is Soldier and (not who.is_awake() or who.is_in_fight()) or who is Convert and who.is_open():
		return
	if knows(who, ground) and covered.get(id, {}).has(ground.key()) == ground.planked:
		return
	var live: bool = ground.is_dangerous(_game) # then it glows
	if not live and _game.alife.light_at(who.place, ground.position.x) < SEES_IN_LIGHT and not (who is Soldier and who.sees != Soldier.Sees.EYES):
		return
	if not Senses.doors_between(_game, who.place, who.x, ground.position.x).is_empty():
		return
	learn(who, ground)
	if live:
		_say(who, "sees")


func _say(who: Object, what: String) -> void:
	if who is Folk:
		var lines := POLICE_LINES if who is Officer else FOLK_LINES
		if lines.has(what):
			who.say(lines[what].pick_random(), "wire_" + what, 0.1)
	elif _is_army(who):
		_game.squad._shout(LINES[what].pick_random(), who, "all" if what == "plank" else "")


# --- getting hurt ---------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _game == null or _game.level == null:
		return
	for id: String in _rests.keys():
		_rests[id] -= delta
		if _rests[id] <= 0.0:
			_rests.erase(id)
	var spots := {}
	for who: Object in everyone():
		var id := Alife.id_of(who)
		var before: Array = _was.get(id, [who.place, who.x])
		var from: float = before[1] if before[0] == who.place and absf(before[1] - who.x) < 80.0 else who.x
		for ground: DangerousGround in in_place(who.place):
			_look_at(who, id, ground)
			if ground.planked and who is Mimic and ground.is_between(from, who.x) and not who.state in [Mimic.State.AWAY, Mimic.State.GRAB]:
				_break_plank(who, id, ground, from)
			elif not _rests.has(id) and ground.is_between(from, who.x) and ground.is_dangerous(_game) and _can_be_hurt(who):
				_hurt(who, id, ground, from)
		if _runs.has(id) and _in_the_way(who, who.place, who.x - STOPS * 2.0, who.x + STOPS * 2.0) == null:
			_runs.erase(id)
		if _stands.has(id):
			_stands[id] += delta
			if before[0] != who.place or before[1] != who.x:
				_stands.erase(id)
		spots[id] = [who.place, who.x]
		if chores.has(id) and (not who is Convert and not who.is_awake()):
			_drop_chore(id)
	_was = spots
	for id: String in chores.keys():
		chores[id].idle += delta
		if not spots.has(id) or chores[id].idle > WAITS:
			_drop_chore(id)


func _can_be_hurt(who: Object) -> bool:
	if who is Mimic:
		return not who.state in [Mimic.State.AWAY, Mimic.State.GRAB] and not _steps_over(who)
	if who is Convert:
		return not who.does in [Convert.Does.RISES, Convert.Does.KILLS]
	return not who.does in [Soldier.Does.ABOARD, Soldier.Does.DEAD, Soldier.Does.DOWN, Soldier.Does.FALLS, Soldier.Does.HELD, Soldier.Does.CLIMBS, Soldier.Does.LANDS, Soldier.Does.BOARDS] and not (who is Soldier and who.is_carried)


## Much too heavy for it. Whatever the plank covered, it stands in that now.
func _break_plank(mimic: Mimic, id: String, ground: DangerousGround, from: float) -> void:
	ground.break_plank()
	_game.sounds.play_from(mimic.place, "door_breaks", _game, ground.position.x, 0.8)
	_game.hint_from(mimic.place, ground.position.x, PLANK_BREAKS)
	_game.alife.noise(mimic.place, ground.position.x, PLANK_BREAKS, mimic)
	if ground.is_dangerous(_game):
		_hurt(mimic, id, ground, from)


func _hurt(who: Object, id: String, ground: DangerousGround, from: float) -> void:
	var ran := _runs.has(id) or who is Mimic and not _is_strolling(who)
	_rests[id] = RESTS * (2.0 if ran else 1.0) # time to get out of it
	_runs.erase(id)
	var level := ground.get_parent() as Level
	# Back to where they came from. Whoever runs gets to the other side by themselves.
	var side := signf(from - ground.position.x) if from != ground.position.x else 1.0
	var to := clampf(ground.position.x + side * (ground.half + THROWS), level.walk_from, level.walk_to)
	if not ran and not _game.building.is_barred(who.place, who.x, to) and Walking.shut_between(_game, who.place, who.x, to) == null:
		who.x = to
	learn(who, ground)
	if not ran:
		_means[id] = ground
	_game.sounds.play_from(who.place, ground.sound, _game, ground.position.x, 0.8)
	_game.hint_from(who.place, ground.position.x, ground.loud)
	_game.alife.noise(who.place, ground.position.x, ground.loud, who)
	if not who is Mimic:
		_game.mimic.hear_people(who.place, ground.position.x, ground.loud)
	var share := BRACED if ran else 1.0
	_game.event_log.hurt(who, "shock")
	if who is Soldier:
		who.needs.bloodless += ground.bites * share # a burn, and no wound
	if who is Mimic:
		who.be_shocked(ground.bullets)
	elif who is Convert:
		who.be_shocked()
	elif who is Folk:
		who.needs.levels.health -= ground.bites * share
		_say(who, "hit")
		if who.needs.levels.health <= 0.0:
			_drop_chore(id)
			_game.alife.lose(who, null)
		elif who.needs.levels.health < Folk.FALLS_AT:
			who.bring_down(randf_range(12.0, 30.0))
		else:
			who.start(Soldier.Does.FLINCHES)
	else:
		_game.squad.casualty.put_down(who)
		who.be_hurt(ground.bites * share, false)
		_say(who, "hit")
		if who.needs.levels.health <= 0.3 and _is_army(who):
			_game.squad.casualty.knock_out(who, ground.position.x)
		else:
			who.start(Soldier.Does.FLINCHES)


# --- on their way -----------------------------------------------------------------------------------------------------------

## Whether somebody has the time to care.
func _is_calm(who: Object) -> bool:
	if who is Folk:
		var band := _game.alife.band_of(who)
		return band != null and who.is_fit() and not band.wants in [Band.Wants.FIGHT, Band.Wants.FLEE]
	if who is Convert:
		return who.does in [Convert.Does.ROAMS, Convert.Does.GOES, Convert.Does.COMES]
	return _is_army(who) and who.is_awake() and who.carries == null and _soldiers_have_time()


func _soldiers_have_time() -> bool:
	var squad := _game.squad
	return squad.task in [Squad.Task.SEARCH, Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.POST] and not squad.is_wary() and not squad.test_line.holds_camp() and squad._visits == ""


## A plank is down in seconds, so they do that on every way that is no flight and no fight.
func _can_lay(who: Object) -> bool:
	if not _is_army(who):
		return who is Officer and _is_calm(who)
	return who.is_awake() and who.carries == null and not who.is_in_fight() and _game.squad.task in [Squad.Task.SEARCH, Squad.Task.CAMP, Squad.Task.CHECKPOINT, Squad.Task.POST, Squad.Task.CHECK, Squad.Task.ESCORT, Squad.Task.DETAIN, Squad.Task.ALONE]


## Those who are led somewhere wait for whoever leads them.
func _is_led(who: Object) -> bool:
	return who is Folk and (_game.squad.rescue.keeps(who) or _game.alife.custody.keeps(who))


## Asked before every step towards a spot: true when they stop here, because of what they know is in front of them.
func stops(who: Person, to: float) -> bool:
	var id := Alife.id_of(who)
	if chores.has(id) or _runs.has(id) or in_place(who.place).is_empty() or not _is_calm(who) and not _can_lay(who) and not (who is Convert and not who.is_open()):
		return false
	var ahead := who.x + signf(to - who.x) * minf(absf(to - who.x), STOPS)
	var ground := _in_the_way(who, who.place, who.x, ahead)
	if ground == null or ground.is_on_it(who.x):
		return false
	_stands.get_or_add(id, 0.0)
	_means[id] = ground
	if _stands[id] < STANDS_FOR and (_is_led(who) or _is_taken(id, ground) or not _is_left(id, ground.key())):
		return true
	if who is Folk and who.needs.levels.health < TOO_WEAK:
		return true
	if who is Convert and who.hits + Convert.SHOCK >= who.bears(): # once more would be the end of it
		who.stays_here()
		return true
	_stands.erase(id)
	_runs[id] = who.place
	return false


## The Mimic was on its way somewhere. True when it goes for the hall switch instead.
func turns_off(mimic: Mimic, to: float) -> bool:
	if in_place(mimic.place).is_empty() or not _is_strolling(mimic):
		return false
	var ground := _in_the_way(mimic, mimic.place, mimic.x, to)
	return ground != null and not ground.is_on_it(mimic.x) and _box_on_its_side(mimic, ground)


func _box_on_its_side(mimic: Mimic, ground: DangerousGround) -> bool:
	var box := box_for(mimic.place)
	return ground.needs_power and box != null and box.plug and box.get_parent() == ground.get_parent() and not ground.is_between(mimic.x, box.position.x) and not _game.building.is_barred(mimic.place, mimic.x, box.position.x)


## After nobody that it sees.
static func _is_strolling(mimic: Mimic) -> bool:
	return mimic.state in [Mimic.State.ROAM, Mimic.State.GO, Mimic.State.SEARCH, Mimic.State.LEAVE]


## With arms that long. Only when it knows, has no box on its side, and is after nobody.
func _steps_over(mimic: Mimic) -> bool:
	return _is_strolling(mimic) and in_place(mimic.place).all(func(ground: DangerousGround) -> bool: return not ground.is_on_it(mimic.x) or knows(mimic, ground))


# --- chores ------------------------------------------------------------------------------------------------------------------

## In place of what the soldiers were doing. True while one of them is at it. The others keep an eye on the hall.
func soldiers_work(delta: float) -> bool:
	var squad := _game.squad
	var busy := []
	for man: Soldier in squad.men:
		if man.is_awake() and not man.is_talking() and not squad.rescue.uses(man) and not squad.screening.uses(man) and not man.does in [Soldier.Does.CLIMBS, Soldier.Does.LANDS, Soldier.Does.HELD, Soldier.Does.FLINCHES, Soldier.Does.CARRIES] and works(man, delta):
			busy.append(man)
	if busy.is_empty() or squad._meets_on_the_way():
		return false
	for man: Soldier in squad.men:
		if man in busy or not man.is_awake():
			continue
		if squad.sweep.solo and man != squad.leader() and squad.task == Squad.Task.SEARCH:
			if not squad.screening.uses(man):
				squad._have_day(squad.men.find(man), delta)
		elif man.does in [Soldier.Does.WALKS, Soldier.Does.STANDS]:
			man.start(Soldier.Does.GUARDS)
			if man.place == busy[0].place:
				man.facing = -busy[0].facing
	return true


## Somebody goes on with a chore, or finds one. True while they are busy with it.
func works(who: Person, delta: float) -> bool:
	if not _is_calm(who) and not _can_lay(who):
		return false
	var id := who.id_of()
	if not chores.has(id):
		var found := _find_chore(who, id)
		if found.is_empty():
			return false
		found.merge({way = [], for_ = 0.0, since = 0.0, idle = 0.0})
		chores[id] = found
	var chore: Dictionary = chores[id]
	chore.since += delta
	chore.idle = 0.0
	if chore.since > (ROUND_LASTS if chore.kind == "round" else LASTS) or chore.kind in ["plank", "round", "wire"] and not is_instance_valid(chore.ground):
		_give_up(who, id)
		return false
	var before: int = chore.stage
	var goes_on: bool = call("_do_" + chore.kind, who, id, chore, delta)
	if chore.stage != before:
		chore.for_ = 0.0
		chore.way = []
	return goes_on


func _find_chore(who: Person, id: String) -> Dictionary:
	var ground: DangerousGround = _means.get(id) if is_instance_valid(_means.get(id)) else null
	_means.erase(id)
	if _lays_planks(who):
		if ground and _needs_plank(who, id, ground):
			return _at_ground("plank", ground)
		if not _is_army(who):
			for one: DangerousGround in in_place(who.place):
				if _needs_plank(who, id, one):
					return _at_ground("plank", one)
			return {}
		if not _game.building.is_hall(who.place): # he finishes in there first
			return _dark_lamps(who, id) if Building.is_apartment(Building.short(who.place)) and _is_calm(who) else {}
		for short: String in Building.HALLS.get(_game.building.floor_of(who.place), []):
			for one: DangerousGround in in_place(Building.place(short)):
				if _needs_plank(who, id, one):
					return _at_ground("plank", one)
		if not _is_calm(who):
			return {}
		var off := _hall_off(who, id)
		return off if off else _dark_lamps(who, id)
	if ground == null or not ground.is_open() or _is_left(id, ground.key()):
		return {}
	if _is_way_round(who, ground):
		var chore := _at_ground("round", ground)
		chore.x = _beyond(who, ground)
		chore.place = who.place
		return chore
	if _is_taken(id, ground):
		return {}
	var box := box_for(_place_of(ground)) if ground.needs_power else null
	if who is Folk and box and box.plug and box.get_parent() == ground.get_parent() and not ground.is_between(who.x, box.position.x) and not _game.building.is_barred(who.place, who.x, box.position.x):
		return _at_ground("wire", ground)
	_leaves.get_or_add(id, {})[ground.key()] = _game.traces.now() + AGAIN
	return {}


func _needs_plank(who: Person, id: String, ground: DangerousGround) -> bool:
	return ground.is_open() and knows(who, ground) and not _is_taken(id, ground) and not _is_left(id, ground.key())


static func _at_ground(kind: String, ground: DangerousGround) -> Dictionary:
	return {kind = kind, stage = 0, ground = ground, key = ground.key()}


## Whether somebody else is at it already.
func _is_taken(id: String, what: Object) -> bool:
	return chores.keys().any(func(other: String) -> bool: return other != id and chores[other].kind != "round" and is_same(chores[other].get("ground"), what))


func _is_left(id: String, what: String) -> bool:
	return _leaves.get(id, {}).get(what, -INF) > _game.traces.now()


## Not for now. Also when nothing could be done.
func _give_up(who: Person, id: String) -> void:
	_leaves.get_or_add(id, {})[chores[id].key] = _game.traces.now() + AGAIN
	_drop_chore(id)
	who.rest_hands()


func _drop_chore(id: String) -> void:
	chores.erase(id)
	_means.erase(id)


func _done(who: Person, id: String) -> bool:
	_drop_chore(id)
	who.rest_hands()
	return false


## They have one with them: they throw it across from the edge.
func _do_plank(who: Person, id: String, chore: Dictionary, delta: float) -> bool:
	var ground: DangerousGround = chore.ground
	if not ground.is_open():
		learn(who, ground)
		return _done(who, id)
	var place := _place_of(ground)
	var side := signf(who.x - ground.position.x) if who.place == place and who.x != ground.position.x else 1.0
	if not _is_at(who, chore, place, ground.position.x + side * (ground.half + 10.0), ground.position.x + side * ground.half, delta):
		return chores.has(id)
	if not _hands(who, chore, ground.position.x, LAYS_FOR, delta):
		return true
	ground.cover()
	learn(who, ground)
	_game.sounds.play_from(place, "knock_wood", _game, ground.position.x, 0.8)
	_game.hint_from(place, ground.position.x, 0.4)
	_game.alife.noise(place, ground.position.x, 0.4, who)
	_say(who, "plank")
	return _done(who, id)


## To the other side of it by another way. Then they go on with what they were doing.
func _do_round(who: Person, id: String, chore: Dictionary, delta: float) -> bool:
	if not chore.ground.is_open():
		return _done(who, id)
	if not _is_at(who, chore, chore.place, chore.x, chore.x, delta):
		return chores.has(id)
	return _done(who, id)


## There is no way round: off with the power.
func _do_wire(who: Person, id: String, chore: Dictionary, delta: float) -> bool:
	var ground: DangerousGround = chore.ground
	var box := box_for(_place_of(ground))
	if not ground.is_dangerous(_game) or box == null or not box.plug:
		return _done(who, id)
	if not _is_at(who, chore, box._level().scene_file_path, box.position.x - 20.0 * signf(box.position.x - who.x), box.position.x, delta):
		return chores.has(id)
	if not _hands(who, chore, box.position.x, AT_BOX, delta):
		return true
	box.turn_off(_game)
	_say(who, "off")
	return _done(who, id)


## Somebody has switched this hall off, and nothing is wrong with it. Broken switches take more than that, see DeedsOfLight.Power
## and Sweep.
func _hall_off(who: Person, id: String) -> Dictionary:
	var box := box_for(who.place) if _game.building.is_hall(who.place) else null
	if box == null or box.plug or box.broken and not _repairs(who, box) or not _game.building.live.get(_game.building.floor_of(who.place), false) or _is_left(id, "switch " + who.place) or _is_taken(id, box):
		return {}
	for ground: DangerousGround in in_place(who.place): # the plank first
		if ground.is_open() and (knows(who, ground) or _is_taken(id, ground)):
			return {}
	return {kind = "switch", stage = 0, ground = box, key = "switch " + who.place, place = who.place}


## Soldiers have tools for a broken one, but do that only once for each hall.
func _repairs(who: Person, box: JunctionBox) -> bool:
	return _is_army(who) and Toolbox.beside(who) != null and not _game.squad.sweep.mended.has(Building.short((box.get_parent() as Level).scene_file_path))


func _do_switch(who: Person, id: String, chore: Dictionary, delta: float) -> bool:
	var box: JunctionBox = chore.ground
	if box.plug or box.broken and not _repairs(who, box):
		return _done(who, id)
	if not _is_at(who, chore, chore.place, box.position.x - 20.0 * signf(box.position.x - who.x), box.position.x, delta):
		return chores.has(id)
	if not _hands(who, chore, box.position.x, Sweep.MENDS_FOR if box.broken else AT_BOX, delta):
		return true
	if box.broken:
		_game.squad.sweep.mended[Building.short(chore.place)] = true
		JunctionBox.pay(who, "tools")
		box.repair(_game)
		return _done(who, id)
	box.turn_on(_game)
	return _done(who, id)


## A switch on the wall that leaves lamps dark although there is power, or by day blinds that keep the light out. Not behind a shut
## door.
func _dark_lamps(who: Person, id: String) -> Dictionary:
	if _is_left(id, "lamps " + who.place):
		return {}
	var has_power := _game.building.has_power(who.place)
	var is_day := _game.clock.night() < DeedsOfLight.SeeToLight.DARK
	var best: Interactable
	for node: Node in _game.place_called(who.place).get_children():
		if (has_power and node is LightSwitch and node.on_wall and node.leaves_dark() or is_day and node is WindowBlinds and not node.raised) \
			and absf(node.position.x - who.x) < SWITCH_NEAR and (best == null or absf(node.position.x - who.x) < absf(best.position.x - who.x)) \
			and Senses.doors_between(_game, who.place, who.x, node.position.x).is_empty() and not _game.building.is_barred(who.place, who.x, node.position.x) and not _is_taken(id, node) and _in_the_way(who, who.place, who.x, node.position.x) == null:
			best = node
	return {kind = "lamps", stage = 0, ground = best, key = "lamps " + who.place, place = who.place} if best else {}


func _do_lamps(who: Person, id: String, chore: Dictionary, delta: float) -> bool:
	var light: Interactable = chore.ground
	if light.raised if light is WindowBlinds else not light.leaves_dark():
		return _done(who, id)
	if not _is_at(who, chore, chore.place, light.position.x - 14.0 * signf(light.position.x - who.x), light.position.x, delta):
		return chores.has(id)
	who.facing = signf(light.position.x - who.x) if light.position.x != who.x else who.facing
	who.rest_hands()
	chore.for_ += delta
	if chore.for_ < AT_SWITCH:
		return true
	if light is WindowBlinds:
		light.set_to(_game, true)
	else:
		light.turn(true)
		_game.sounds.play_from(who.place, "switch", _game, light.position.x)
	if _dark_lamps(who, id).is_empty(): # until then there is more to do in here
		_leaves.get_or_add(id, {})[chore.key] = _game.traces.now() + AGAIN
	return _done(who, id)


## At work on something in front of them. True once it is done.
func _hands(who: Person, chore: Dictionary, at_x: float, seconds: float, delta: float) -> bool:
	who.facing = signf(at_x - who.x) if absf(at_x - who.x) > 2.0 else who.facing
	who.use_hands()
	chore.for_ += delta
	return chore.for_ >= seconds


## On the way to a spot, round what they know is dangerous if there is a way round. True once there. The chore is given up
## when there is no way at all.
func _is_at(who: Person, chore: Dictionary, place: String, x: float, near: float, delta: float) -> bool:
	var id := who.id_of()
	if chore.for_ > 0.0 and who.place == place: # they are at work there already
		return true
	var level := _game.place_called(place)
	x = clampf(x, level.walk_from + 4.0, level.walk_to - 4.0)
	if who.place == place and absf(who.x - near) < 24.0:
		return true
	if chore.get("asked", "") != who.place + place or chore.way.is_empty() and (who.place != place or costs(who, place, who.x, x) > 0.0):
		chore.way = Walking.find(_game, who.place, who.x, place, x, _keys_of(who), {}, who)
		chore.asked = who.place + place
		if chore.way.is_empty() and who.place != place:
			_give_up(who, id)
			return false
	var to := x
	if chore.way:
		var here := _game.place_called(who.place)
		to = clampf(chore.way[0][1], here.walk_from, here.walk_to)
	if Walking.shut_between(_game, who.place, who.x, to) != null:
		_give_up(who, id)
		return false
	var speed := Person.WALKS
	if not _lays_planks(who) and _in_the_way(who, who.place, who.x, to):
		if chore.kind == "round": # the way there is shut after all
			_give_up(who, id)
			return false
		if who is Folk and who.needs.levels.health < TOO_WEAK:
			_give_up(who, id)
			return false
		_runs[id] = who.place
		speed = Person.RUNS
	elif _runs.has(id):
		_runs.erase(id)
	Walking.open_ahead(_game, who.place, who.x, signf(to - who.x))
	if who.walk_to(to, speed, delta):
		if chore.way.is_empty():
			return true
		var way: Array = chore.way.pop_front()
		if way[3] == Building.Way.DOOR:
			_game.sounds.play_from(who.place, _game.building.door_sound(who.place, way[0]), _game, who.x, 0.4)
		_game.place_called(way[0])
		who.enter(way[0], way[2])
		chore.asked = way[0] + place
	return false


# --- hours at once, and keeping it -----------------------------------------------------------------------------------------------

## The soldiers have been through a floor while nobody looked.
func mend_floor(number: int) -> void:
	for hall: String in Building.HALLS.get(number, []):
		var level := _game.place_called(Building.place(hall))
		for node: Node in level.get_children():
			if node is DangerousGround and node.is_open():
				node.cover()
			elif node is LightSwitch and node.on_wall and node.leaves_dark():
				node.turn(true)


func to_save() -> Dictionary:
	return {known = known.duplicate(true), covered = covered.duplicate(true)}


func from_save(kept: Dictionary) -> void:
	known = kept.get("known", {}).duplicate(true)
	covered = kept.get("covered", {}).duplicate(true)
	chores.clear()
	_means.clear()
	_leaves.clear()
	_runs.clear()
	_stands.clear()
	_was.clear()
