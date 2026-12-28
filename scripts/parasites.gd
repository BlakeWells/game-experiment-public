class_name Parasites
extends Node
## How many of the small ones there are (`game.parasites`), where they come from, and what becomes of those they had: an hour later they
## are in a Cocoon, and what hatches out of that is a convert. One is there from the first minute, in the home of the Mimic. Whenever
## one is killed two come back, hours later and out of sight, until there are MOST. The longer it goes on, the shorter they rest
## between two victims. See Parasite, HeadStruggle, HeadHelp, CocoonWatch and Webs.

const MOST := 4
## Hours after a death until two come back.
const COMES_BACK := 12.0
const TWO_FOR_ONE := 2
## Holding still in the dark helps less against these than against others.
const SEES_STILL := 0.75
## Seconds that a body lies there before it gets up as one, and hours that a dead one of these is seen.
const LIES_FOR := 7.0
const REMAINS := 48.0
## Until then they leave floor 20 and the police alone.
const POLICE_FROM := 72.0
## How likely one finds somebody in an hour that nobody plays through.
const FINDS := 0.1
## The survivor with one on their head: E and Q in turns, and how much each of those does, with bare hands and with a blade. It gets so
## much back in each second, at first and once they are tired. That is where they begin.
const PULL := 0.042
const PULL_BLADE := 0.06
const GRIPS := Vector2(0.1, 0.24)
const BEGINS_AT := 0.3
## The same from inside a cocoon.
const TEARS := 0.03
const TEARS_BLADE := 0.05
## Each level of strength above the usual makes that so much better.
const STRONGER := 0.12
const BLADES := ["kitchen_knife"]
## How much the lamps near one of these falter.
const HAUNTS := 0.3
const DIMS := 0.4
## So much of its static is left in the picture while a tester watches it.
const WATCHED := 0.3
const SEEN := ["What the hell is that thing?", "There's something on the floor! It's fast!", "Don't let it jump on you!"]

var all: Array[Parasite] = []
## When the next ones come, in hours.
var due: Array = []
var cocoons: Array[Cocoon] = []
## Those who have one on their head right now, or get up after that.
var struggles: Array[HeadStruggle] = []
## Whoever pulls at one on somebody else's head, or stabs it.
var helps: Array[HeadHelp] = []
## What is left of cocoons that tore open before somebody's eyes.
var remains: Array[CocoonBurst] = []
var watch: CocoonWatch
var dice := RandomNumberGenerator.new()
var webs := Webs.new()
var made := 0
var killed := 0
## How much static is in the picture because of those that are near.
var unrest := 0.0
var _to_static := 1.0
var _routes := {}
var _knew := {}
var _game: Game


func setup(game: Game) -> void:
	_game = game
	dice.randomize()
	watch = CocoonWatch.new(game, self)
	webs.setup(game, self)
	add_child(webs)


## A new game begins, and so do they: they start where the Mimic does.
func begin() -> void:
	for i in int(Cast.of("father", "parasites_first")):
		make()


func _now() -> float:
	return _game.traces.now()


func alive() -> Array:
	return all.filter(func(one: Parasite) -> bool: return one.is_out())


func most() -> int:
	return int(Cast.of("father", "parasites"))


func who_is(id: String) -> Parasite:
	for one in all:
		if one.is_out() and one.id_of() == id:
			return one
	return null


## What hatches right now has its place among the converts already.
func pending() -> int:
	return cocoons.filter(func(one: Cocoon) -> bool: return one.does == Cocoon.Does.HATCHES).size()


## Hours that one keeps out of the way after it had somebody. Fewer with every day: so there are more and more cocoons.
func rests_for() -> float:
	return lerpf(Cast.of("father", "parasite_rests"), Parasite.RESTS_LATER, clampf((_game.clock.day - 1.0) / Parasite.EAGER_AFTER, 0.0, 1.0))


func has_blade() -> bool:
	return BLADES.any(func(id: String) -> bool: return _game.inventory.has(id))


# --- where they come from ----------------------------------------------------------------------------------------------

## One more, in that place, or out of the Mimic's home.
func make(where := "", at_x := 0.0) -> Parasite:
	if alive().size() >= most() or not GameMap.has_converts():
		return null
	var one := _add()
	if where == "":
		where = _hole()
		at_x = _game.building.width(where) * randf_range(0.3, 0.7)
	one.enter(where, at_x)
	one.start(Parasite.Does.COMES)
	return one


func _add() -> Parasite:
	made += 1
	var one := Parasite.new()
	one.setup(_game, self, made)
	all.append(one)
	_game.world.add_child(one)
	return one


## Out of sight: the home of the Mimic, or the vents of its floor when somebody is there.
func _hole() -> String:
	var home := _game.mimic.nest
	if home and home != _game.shown_place() and _game.building.knows(home):
		return home
	var ducts: Array = Building.HALLS[_game.mimic.lives_on].map(func(hall: String) -> String: return Building.place(Building.duct_by(hall))).filter(func(path: String) -> bool: return path != _game.shown_place())
	return ducts.pick_random()


# --- every frame -------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _game == null or _game.level == null:
		return
	delta = minf(delta, 0.1)
	while due and _now() >= due[0]:
		due.pop_front()
		make()
	_look(delta)
	for one in struggles.duplicate():
		one.live(delta)
	for one in helps.duplicate():
		one.live(delta)
	for one in all.duplicate():
		if one.does == Parasite.Does.DEAD and _now() - one.died_at > REMAINS and not one.is_shown():
			all.erase(one)
			one.queue_free()
			continue
		one.live(delta)
		one.show_itself(delta)
	for cocoon in cocoons.duplicate():
		cocoon.live(delta)
	for one in remains.duplicate():
		if one.is_over() and not one.visible:
			remains.erase(one)
			one.queue_free()
		else:
			one.live(delta)
	watch.run(delta)
	webs.run(delta)
	_disturb(delta)


## Their eyes, as far as those of everybody else go: a shut door is in the way, darkness hides, and what is behind them they hardly see.
func _look(delta: float) -> void:
	for one: Parasite in alive():
		if one.does in [Parasite.Does.SLIPS, Parasite.Does.HOLDS, Parasite.Does.WRAPS]:
			continue
		var there := {}
		for other: Object in _people_in(one.place):
			var id := Alife.id_of(other)
			var at := Alife.x_of(other)
			there[id] = true
			var clear := 0.0
			if absf(at - one.x) < one.senses.far and one.senses.is_open(at):
				var shows := Senses.shows_in_dark(other) if other is Survivor else (1.0 if other.does == Soldier.Does.WALKS else Senses.STILL_IN_DARK)
				var lit := maxf(_game.exposure(), 0.0) if other is Survivor else _game.alife.light_at(one.place, at)
				if other is Survivor and _game.cover and _game.cover.hides():
					lit *= 0.5
					shows *= 0.5
				clear = one.senses.sees_at(at, lit, one.senses.far, Senses.BEHIND, false, maxf(shows, SEES_STILL))
			var keeps := 1.0 if clear > 0.0 or one.senses.has(id) and absf(at - one.x) < one.senses.far and one.senses.is_open(at) else 0.0
			one.senses.look(id, one.place, at, clear, keeps, 1.5, delta)
		for id: String in one.senses.knows:
			if not there.has(id):
				one.senses.look(id, one.place, 0.0, 0.0, 0.0, 1.0, delta)


func _people_in(place: String) -> Array:
	var here := _game.alife.everybody().filter(func(one: Soldier) -> bool: return one.is_out() and one.place == place) as Array
	var found := []
	found.append_array(here)
	if _game.level.scene_file_path == place and not _game.survivor.is_hidden() and not _game.is_between_places():
		found.append(_game.survivor)
	return found


## Whether there is anything to get from that one: they are no convert, and none of these has them. It never takes the daughters of Garret Vance.
func is_prey(one: Object) -> bool:
	if one is Runaway or is_wrapped(one) or struggle_of(one):
		return false
	if one is Survivor:
		return not _game._dying and not _game.is_seized() and not one.is_hiding()
	return one is Soldier and one.is_out() and not one.does in [Soldier.Does.DEAD, Soldier.Does.ABOARD, Soldier.Does.HELD, Soldier.Does.CLIMBS, Soldier.Does.LANDS] and one.passing == null and _game.mimic.grab.laid != one


func in_reach(place: String) -> Array:
	return _people_in(place).filter(is_prey)


func has_seen(who: Folk, one: Parasite) -> void:
	if _knew.has(who.id_of()):
		return
	_knew[who.id_of()] = true
	who.say(SEEN.pick_random(), "parasite", 0.2)
	who.mind.be_scared(one.place, 0.3)


## Somebody made a noise there.
func hear(place: String, x: float, loud: float, who: String) -> void:
	if who.begins_with("parasite:") or who.begins_with("convert:") or who == Mind.IT or not _game.building.knows(place):
		return
	for one: Parasite in alive():
		one.hear(place, x, loud)


# --- their ways --------------------------------------------------------------------------------------------------------

func _keeps_out(path: String) -> bool:
	var name := Building.short(path)
	if name == "balcony" or name == "roof" or name.begins_with("escape") or name.begins_with("site_") or name == "roof_access" or name == "stairs_low":
		return true
	return _now() < POLICE_FROM and _game.building.floor_of(path) == 20 or _game.uv_lamps.burn_in(path)


func can_reach(from: String, to: String) -> bool:
	return from == to or not _keeps_out(to) and not route(from, 0.0, to).is_empty()


## The ways to go through one after the other. No lock, bar, chain or weld is in the way of these: they are thin when they want to be.
func route(from: String, _from_x: float, to: String) -> Array:
	var key := "%s>%s" % [from, to]
	if _routes.has(key) and _now() - _routes[key][0] < 0.5:
		return (_routes[key][1] as Array).duplicate()
	var cost := {from: 0.0}
	var came := {}
	var at := {from: _from_x}
	var open := [from]
	var closed := {}
	while open:
		var here: String = open[0]
		for one: String in open:
			if cost[one] < cost[here]:
				here = one
		if here == to:
			break
		open.erase(here)
		closed[here] = true
		for way: Array in _game.building.ways(here):
			if closed.has(way[0]) or _keeps_out(way[0]) and way[0] != to:
				continue
			var now: float = cost[here] + absf(at[here] - way[1]) + (40.0 if way[3] == Building.Way.CORNER else 170.0)
			if now < cost.get(way[0], INF):
				cost[way[0]] = now
				at[way[0]] = way[2]
				came[way[0]] = [here, way]
				if not way[0] in open:
					open.append(way[0])
	var list := []
	var here := to
	while came.has(here):
		list.push_front(came[here][1])
		here = came[here][0]
	if _routes.size() > 200:
		_routes.clear()
	_routes[key] = [_now(), list]
	return list.duplicate()


## Where one goes next when it knows of nobody: any place not far off, and into the vents to rest. Never two on the same floor if there is another.
func somewhere(one: Parasite, rests: bool) -> Array:
	var number := _game.building.floor_of(one.place)
	if not rests and randf() < 0.3 or not Building.HALLS.has(number):
		var taken := alive().map(func(other: Parasite) -> int: return _game.building.floor_of(other.place) if other != one else -1)
		var free := Building.HALLS.keys().filter(func(other: int) -> bool: return not other in taken and absi(other - number) <= 2 and not _keeps_out(Building.place(Building.HALLS[other][0])))
		if free:
			number = free.pick_random()
	var places := []
	for hall: String in Building.HALLS.get(number, []):
		if rests:
			places.append(Building.place(Building.duct_by(hall)))
			continue
		places.append(Building.place(hall))
		for way: Array in _game.building.ways(Building.place(hall)):
			if way[3] == Building.Way.DOOR:
				places.append(way[0])
	places = places.filter(func(path: String) -> bool: return not _keeps_out(path) and can_reach(one.place, path))
	if places.is_empty():
		return [one.place, _game.building.width(one.place) * randf_range(0.15, 0.85)]
	var to: String = places.pick_random()
	return [to, _game.building.width(to) * randf_range(0.12, 0.88)]


## The nearest way out, no matter where it leads.
func away_from(one: Parasite) -> Array:
	var best := [one.place, 60.0 if one.x > _game.building.width(one.place) / 2.0 else _game.building.width(one.place) - 60.0]
	var least := INF
	for way: Array in _game.building.ways(one.place):
		var far := absf(way[1] - one.x) * (0.5 if way[3] == Building.Way.VENT else 1.0)
		if far < least and not _keeps_out(way[0]):
			least = far
			best = [way[0], clampf(way[2] + 200.0, 60.0, _game.building.width(way[0]) - 60.0)]
	return best


# --- somebody has one on their head --------------------------------------------------------------------------------------

## The one that they fight with, or lie there with. Null: nobody has anything on their head.
func struggle_of(who: Object) -> HeadStruggle:
	for one in struggles:
		if one.phase != HeadStruggle.Phase.OVER and is_same(one.who, who):
			return one
	return null


func _struggles(who: Object, by: Parasite, where: String) -> HeadStruggle:
	var it := HeadStruggle.new()
	it.setup(_game, self, who, by, where)
	struggles.append(it)
	_game.world.add_child(it)
	return it


## Whoever lies there, for whoever aims at them.
func is_down(who: Object) -> bool:
	var it := struggle_of(who)
	return it != null and it.is_low()


## Somebody or something has hurt one of the two. True when that was the end of them.
func crushes(who: Object) -> bool:
	var it := struggle_of(who)
	if it == null or who is Survivor or it.is_masked or not it.has_it():
		return false
	var by := it.by
	it.crushes()
	if by.holds != null:
		by.drops_off()
	return true


## Whether the head of somebody who dies right now is gone.
func is_crushing(who: Object) -> bool:
	var it := struggle_of(who)
	return it != null and it.is_crushed


## Weak, from the floor.
func gets_up(who: Object, where: String) -> void:
	_struggles(who, null, where).gets_up_at_once()


func has_latched(one: Parasite, who: Object) -> void:
	var struggle_now := _struggles(who, one, one.place)
	_game.sounds.play_from(one.place, "parasite_holds", _game, one.x, 1.0)
	_game.event_log.note("parasite", "The parasite is on the head of %s" % EventLog.called(who), one.place)
	if who is Survivor:
		_game.seized_by(one.x + one.facing * -20.0)
		_game.needs.take({"sanity": -0.12})
		_game.noise.emit(_game.survivor.position, 0.7)
		struggle_now.begin()
		return
	var person := who as Soldier
	struggle_now.begin() # it looks at how they stand there
	if person.does != Soldier.Does.DOWN:
		person.start(Soldier.Does.HELD)
	_game.alife.noise(one.place, one.x, 1.2, person, false, "scream")
	_game.sounds.play_from(one.place, "scream", _game, one.x, 0.6)
	for other: Folk in _game.alife.alive():
		if other != person and other.is_awake() and other.place == one.place and other.mind.senses.has(person.id_of()):
			other.mind.senses.be_told(one.id_of(), one.place, one.x, 1.0)
			has_seen(other, one)


## Every frame: whether it still has them.
func keeps_hold(one: Parasite, who: Object) -> bool:
	if struggle_of(who) == null:
		return false
	if who is Survivor:
		return not _game._dying and _game.level.scene_file_path == one.place and _game.mimic.state != Mimic.State.GRAB
	if not who.is_out() or who.place != one.place or who.does in [Soldier.Does.DEAD, Soldier.Does.FALLS]:
		return false
	return true


func lets_go(who: Object) -> void:
	var it := struggle_of(who)
	if it:
		if not it.is_broken: # those go on alone until they fall
			it.comes_to()
		return
	if who is Survivor:
		if not _game._dying:
			who.let_go()
			_game._fit_screen()
	elif who.is_out() and who.does == Soldier.Does.HELD:
		who.start(Soldier.Does.STANDS)
		who.start(Soldier.Does.FLINCHES)


## It had them for an hour: now it wraps them up.
func is_done_with(one: Parasite, who: Object) -> void:
	one.rests_until = _now() + rests_for()
	wrap_up(who, one)


func has_survivor() -> bool:
	return struggle_of(_game.survivor) != null or cocoons.any(func(one: Cocoon) -> bool: return one.who is Survivor)


## The cocoon that the survivor is in, or null.
func around_survivor() -> Cocoon:
	for one in cocoons:
		if one.who is Survivor:
			return one
	return null


## Whether E and Q do anything right now: [how far they are, how much of their time is left], or [] when nothing helps any more.
func wriggles() -> Array:
	var cocoon := around_survivor()
	if cocoon:
		return [cocoon.torn_open, 1.0 - cocoon._inside / Cocoon.LASTS] if cocoon.does == Cocoon.Does.HANGS else []
	var it := struggle_of(_game.survivor)
	if it == null or it.phase != HeadStruggle.Phase.FIGHTS or not it.has_it():
		return []
	return [it.by.grip_lost, 1.0 - it._for / it.lasts()]


var _last_key := 0

## E or Q. The same one twice does nothing.
func wriggle(key: int) -> void:
	if key == _last_key or wriggles().is_empty():
		return
	_last_key = key
	var blade := BLADES.any(func(id: String) -> bool: return _game.inventory.at_hand(id))
	var strong := maxf(0.5, 1.0 + STRONGER * (Stats.mine("strength") - Stats.USUAL))
	var cocoon := around_survivor()
	if cocoon:
		cocoon.is_pulled_at((TEARS_BLADE if blade else TEARS) * strong)
		return
	var struggle_now := struggle_of(_game.survivor)
	var one := struggle_now.by
	one.grip_lost += (PULL_BLADE if blade else PULL) * strong
	one.body.be_hit(Vector2(randf_range(20, 70) * (1.0 if key == KEY_E else -1.0), randf_range(-40, 20)))
	struggle_now.jerks(1.0 if key == KEY_E else -1.0)
	if one.grip_lost >= 1.0:
		one.is_torn_off(_game.survivor, blade)
		_game.say("Get off me!")


## So much it gets back in a second. The longer they fight, the more.
static func grips(part: float) -> float:
	return lerpf(GRIPS.x, GRIPS.y, part)


## Too late: they are one of its own now.
func ends_survivor() -> void:
	_game.event_log.hurt(_game.survivor, "cocoon")
	_game._die()


# --- whoever is with them ----------------------------------------------------------------------------------------------------

## Somebody who sees that and is not too afraid goes there and pulls at it, once. Whoever has a knife may see then that nothing else
## will help. True while they are busy with it. Asked for everybody who has nothing worse to do, see Band.
func works(one: Folk, delta: float) -> bool:
	if struggles.is_empty() or one is Runaway:
		return false
	var it: HeadStruggle = null
	for each in struggles:
		if each.is_open_to(one):
			it = each
			break
	if it == null:
		return false
	var spot := it.spot_for(one.x)
	it.waits[one] = it.waits.get(one, 0.0) + delta
	if absf(one.x - spot) > 5.0 and not one.go(spot, Person.HURRIES, delta):
		if it.waits[one] > HeadStruggle.GIVES_UP: # there is no way
			it.tried.append(one.id_of())
		return true
	it.tried.append(one.id_of())
	HeadHelp.begin(_game, self, it, one, false)
	return true


func is_helping(who: Object) -> bool:
	return helps.any(func(one: HeadHelp) -> bool: return is_same(one.who, who))


# --- cocoons -----------------------------------------------------------------------------------------------------------------

func wrap_up(who: Object, by: Parasite) -> Cocoon:
	var cocoon := Cocoon.new()
	cocoon.setup(_game, self, who, by.place if by else _game.alife.place_of(who), Alife.x_of(who))
	cocoons.append(cocoon)
	_game.world.add_child(cocoon)
	if by:
		var it := struggle_of(who)
		if it == null:
			it = _struggles(who, null, by.place)
			it.lies_at_once()
		it.is_wrapped_by(cocoon)
		by.wraps(cocoon)
	else:
		cocoon.hangs_at_once()
	if who is Survivor:
		_game.seized_by(cocoon.x + 20.0)
	else:
		who.start(Soldier.Does.HELD)
		who.memory.was_held = true # should somebody cut them out: it shows in their blood, see Rescue
	_game.event_log.note("parasite", "The parasite wraps up %s" % EventLog.called(who), cocoon.place)
	return cocoon


func is_hurt(cocoon: Cocoon, by: Object) -> void:
	watch.is_hurt(cocoon, by)


## There is no body any more: what they had with them lies there.
func takes_apart(body: Carrion.Remains) -> void:
	var level := _game.place_called(body.place)
	body.body._fill()
	for item: Item in body.body.items:
		if item:
			Stash.drop(level, item, body.x + randf_range(-40.0, 40.0))
	_game.mimic.forgets_body(body.id)
	for node: Node2D in [body.picture, body.body]:
		if node:
			node.get_parent().remove_child(node)
			node.queue_free()


## The Mimic and the converts leave those alone: one of their own has them already.
func has(who: Object) -> bool:
	if struggles.is_empty() and cocoons.is_empty():
		return false
	var it := struggle_of(who)
	return it != null and it.has_it() or is_wrapped(who)


func is_wrapped(who: Object) -> bool:
	return cocoons.any(func(one: Cocoon) -> bool: return is_same(one.who, who))


## The cocoon draws them.
func is_drawing(who: Object) -> bool:
	var it := struggle_of(who)
	return it != null and it.hides_them() or is_helping(who) or cocoons.any(func(one: Cocoon) -> bool: return is_same(one.who, who) and one.hides_them())


# --- the end of one of these ------------------------------------------------------------------------------------------------

func has_died(one: Parasite, by: Object) -> void:
	killed += 1
	_game.event_log.note("parasite", "%s has killed a parasite, two come back in %d hours" % [EventLog.called(by).capitalize() if by else "Somebody", int(COMES_BACK)], one.place)
	if by is Survivor or by is Person:
		_game.alife.social.did(by, "killed_one")
	for i in TWO_FOR_ONE:
		if alive().size() + due.size() < most():
			due.append(_now() + COMES_BACK)
	due.sort()


## Hours at once, in which nobody looked.
func pass_hours(hours: float) -> void:
	for one: Parasite in alive():
		if one.is_shown() or one.does in [Parasite.Does.HOLDS, Parasite.Does.WRAPS] or _now() < one.rests_until:
			continue
		if randf() >= 1.0 - pow(1.0 - FINDS, hours):
			continue
		var free := _game.alife.alive().filter(func(who: Folk) -> bool:
			return is_prey(who) and not who.is_shown() and not who.can_shoot() and absi(_game.building.floor_of(who.place) - _game.building.floor_of(one.place)) <= 1 and can_reach(one.place, who.place))
		if free.is_empty():
			continue
		var who: Folk = free.pick_random()
		one.enter(who.place, who.x + 80.0)
		wrap_up(who, null)
		one.rests_until = _now() + rests_for()


# --- glitch and static ------------------------------------------------------------------------------------------------------

## Where the middle of the picture is: at the survivor, or at whoever is watched.
func _eyes() -> float:
	return _game.spectator._x() if _game.spectator.is_on() else _game.survivor.world_x


## The nearest one in the picture, or null.
func near() -> Parasite:
	var best: Parasite = null
	for one: Parasite in alive():
		if one.is_shown() and (best == null or absf(one.x - _eyes()) < absf(best.x - _eyes())):
			best = one
	return best


func haunts() -> float:
	var one := near()
	return one.x if one and one.holds == null else INF # what it does to a head should be seen


## How much static one of them puts into a radio at that spot: only from the same room, and less than the Mimic.
func in_radio(place: String, x: float) -> float:
	var most := 0.0
	for one: Parasite in alive():
		if one.place == place:
			most = maxf(most, 0.65 * (1.0 - clampf(absf(one.x - x) / Receiver.NEAR, 0.0, 1.0)))
	return most


## The picture tears around it and hisses, worst when it leaps. It comes and goes slowly.
func _disturb(delta: float) -> void:
	var one := near()
	PixelLight.haunted_light = DIMS if one and PixelLight.haunted_x == one.x else 1.0
	var wanted := 0.0
	if one:
		var gap := absf(one.x - _eyes())
		wanted = smoothstep(520.0, 60.0, gap) * (0.6 if one.does in [Parasite.Does.WINDS_UP, Parasite.Does.LEAPS, Parasite.Does.HOLDS] else 0.32)
		if one.holds is Survivor:
			wanted = 0.6
		if _game.spectator.watched() == one: # else nothing of it could be made out
			wanted *= WATCHED
		_to_static -= delta
		if _to_static <= 0.0:
			_to_static = randf_range(1.6, 4.0)
			_game.sounds.play_from(one.place, "parasite_static", _game, one.x, lerpf(0.35, 0.9, wanted))
	unrest = move_toward(unrest, wanted, delta * 1.2)


# --- keeping it --------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {all = all.map(func(one: Parasite) -> Dictionary: return one.to_save()), due = due.duplicate(), made = made, killed = killed, struggles = struggles.filter(func(one: HeadStruggle) -> bool: return not one.who is Survivor and one.phase in [HeadStruggle.Phase.FIGHTS, HeadStruggle.Phase.FALLS, HeadStruggle.Phase.LIES]).map(func(one: HeadStruggle) -> Dictionary: return one.to_save()), cocoons = cocoons.filter(func(one: Cocoon) -> bool: return not one.who is Survivor).map(func(one: Cocoon) -> Dictionary: return one.to_save()), webs = webs.to_save()}


## After Alife: some of them hang in there.
func from_save(kept: Dictionary) -> void:
	for one in all:
		one.queue_free()
	all.clear()
	for cocoon in cocoons:
		cocoon.queue_free()
	cocoons.clear()
	for one in struggles:
		one.queue_free()
	struggles.clear()
	for one: Node in helps + remains:
		one.queue_free()
	helps.clear()
	remains.clear()
	for each: Dictionary in kept.get("all", []):
		var one := _add()
		one.number = int(each.number)
		one.from_save(each)
	made = int(kept.get("made", 0))
	killed = int(kept.get("killed", 0))
	due = kept.get("due", []).duplicate()
	for each: Dictionary in kept.get("cocoons", []):
		var who := _game.alife.who_is(each.who)
		if who == null:
			continue
		var cocoon := Cocoon.new()
		cocoon.setup(_game, self, who, each.place, each.x)
		cocoon.since = each.since
		cocoon.ripe_at = each.ripe_at
		cocoon.hurt = each.hurt
		cocoon.hangs_at_once()
		cocoons.append(cocoon)
		_game.world.add_child(cocoon)
		who.start(Soldier.Does.HELD)
	for each: Dictionary in kept.get("struggles", []):
		var who := _game.alife.who_is(each.who)
		var by: Array = all.filter(func(one: Parasite) -> bool: return one.number == int(each.by))
		if who == null or by.is_empty() and not each.masked:
			continue
		var it := _struggles(who, by[0] if by else null, _game.alife.place_of(who))
		it.from_save(each)
		if by:
			by[0].holds = who
			by[0].start(Parasite.Does.HOLDS)
	webs.from_save(kept.get("webs", {}))
