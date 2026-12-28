class_name Turning
extends RefCounted
## How the Father makes one of its own out of a body. It does so from day 1 on, whenever it is full and still has a body, or has
## more of them than it needs to get full. It goes there, puts the light out if it has to, and bends over it for a good while.
## Whatever draws it away only interrupts it, and what is done stays done. After that the body lies there for some hours and changes,
## and then it gets up. Until then anybody who finds it can put an end to that: the survivor with their hands, police, soldiers and
## armed residents with two shots. One that was lost is replaced as soon as there is a body again. It never goes to fetch one only
## for this. See Converts for the rest.
##
## Mimic calls `sends_father` for its next walk, `is_at_body` on the way and `work` while it is at it.

## Hours that it takes, and hours to get there when nobody looks.
const TAKES := 0.6
const GETS_THERE := 0.5
## How much of the time in which the survivor sleeps it has for this.
const FREE_TIME := 0.5
## Hours in which the body changes by itself after that.
const CHANGES := 3.0
## Less than this is not enough of a body.
const ENOUGH := 0.3
## From how near it begins, and seconds between two sounds.
const BEGINS_AT := 12.0
const SOUNDS := 5.0
## Seconds between two sounds of a body that changes, how loud they are, and seconds between two looks at all of them.
const CRACKS := Vector2(12.0, 26.0)
const CRACKS_LOUD := 0.45
const LOOKS := 0.5
## Whoever has a gun and sees such a body move from this near looks at it for so many seconds, and shoots so often.
const NOTICED_FROM := 340.0
const STARES := 1.4
const SHOTS := 2

## The hour from which it wants any at all. INF switches it off, for the checks.
var wants_from := 0.0
## The body it has picked, by its id in Carrion, and how far it got with each, from 0 to 1.
var picked := ""
var done := {}
## Those that change by themselves now, and the hour in which each gets up. And those that somebody has put an end to.
var changing := {}
var spoiled := []
## The console wants it now.
var pushed := false
## Who looks at which of them with a gun in their hands: {body, since, shots}.
var _finders := {}
var _to_look := 0.0
## Those bodies by id, as of the last look.
var _lies := {}
var _to_crack := {}
var _game: Game
var _brood: Converts
var _to_sound := 0.0
var _said := false


func _init(game: Game, brood: Converts) -> void:
	_game = game
	_brood = brood


func wants() -> bool:
	return not _brood.is_full() and (pushed or _game.traces.now() >= wants_from or soldier() != null)


## A dead soldier that it knows of or smells. It wants him whatever else it has, and does not eat him: his uniform opens
## doors. See TurnedSoldier.
func soldier() -> Carrion.Remains:
	if not GameMap.has_converts() or _brood.is_full():
		return null
	for one in _game.carrion.food():
		if TurnedSoldier.can_become(one) and one.body.left >= ENOUGH and not one.id in spoiled and not Building.is_duct(one.place) and _knows_of(one) and _gets_to(one):
			return one
	return null


func _knows_of(one: Carrion.Remains) -> bool:
	return one.id in _game.mimic.knows_food or _game.mimic.smells_from_here(one.place)


## To where it takes that one to lie.
func _gets_to(one: Carrion.Remains) -> bool:
	if _only_tells:
		return _reaches.get(one.id, false)
	var mimic := _game.mimic
	var at := mimic.lies_at(one)
	return at[0] == mimic.place or not mimic.is_shut_out(at[0]) and not _game.building.route(mimic.place, mimic.x, at[0], at[1]).is_empty()


## What keeps it from it right now, in words, or "".
func holds_back() -> String:
	var mimic := _game.mimic
	if _brood.is_full():
		return "there are %d already" % _brood.counted().size() + (", and %d on the way" % changing.size() if changing else "")
	if not wants():
		return "it does not want to"
	if mimic.state == Mimic.State.AWAY:
		return "it fetches a body, back " + when(mimic.gone_until) if mimic.gone_until > 0.0 else "it is not in the building"
	if mimic.is_hurt():
		return "it is hurt"
	if not pushed and mimic.is_asleep_time():
		return "it sleeps at this hour"
	if mimic.fury > 0.0 or mimic.calm > 0.0 or mimic._after > 0.0:
		return "it has somebody else on its mind"
	if not _has_enough_to_eat():
		return "it is not full"
	return ""


## Full, or with more bodies than it needs to get full. A soldier it wants in any case.
func _has_enough_to_eat() -> bool:
	var mimic := _game.mimic
	return pushed or done.get(picked, 0.0) > 0.0 or mimic.hunger.is_fed() or not mimic.hunger.is_hungry() and mimic.hunt.bodies() > 1 or soldier() != null


## The same for the console and whoever watches it, with what it is doing about it. They ask many times a second, so it searches no
## ways through the building for them, see `_look_for_ways`.
func words() -> String:
	_look_for_ways()
	_only_tells = true
	var says := _says()
	_only_tells = false
	return says


func _says() -> String:
	var mimic := _game.mimic
	if is_working():
		return "at work on it"
	var why := holds_back()
	if why:
		return why
	if body() == null:
		return "it has no body to spare"
	if mimic.state == Mimic.State.ROAM and mimic._to_blood and _game.carrion.called(picked):
		return "on its way to the body"
	return "right after this (%s)" % (Mimic.State.keys()[mimic.state] as String).to_lower()


## Seconds between two looks for a way to one of the bodies, only for `words`.
const LOOKS_UP := 2.0
## Whether it gets to a body, by its id, as of the last look. The one looked at longest ago comes first.
var _reaches := {}
var _looks_at := -INF
var _only_tells := false


## A way through the building to every body takes so long, with many of them, that the game stops for a moment. So `words` looks for
## the way to one of them now and then, and knows the others from before.
func _look_for_ways() -> void:
	var all := _game.carrion.food().filter(_may_take).filter(_knows_of)
	var ids := all.map(func(one: Carrion.Remains) -> String: return one.id)
	for id: String in _reaches.keys():
		if not id in ids:
			_reaches.erase(id)
	var now := GameSpeed.seconds()
	if all and (now - _looks_at >= LOOKS_UP or now < _looks_at):
		_looks_at = now
		var known := _reaches.keys()
		var next: Carrion.Remains = all[0]
		for one: Carrion.Remains in all: # -1, never looked at, is before all others
			if known.find(one.id) < known.find(next.id):
				next = one
		_reaches.erase(next.id)
		_reaches[next.id] = _gets_to(next)


static func when(hours: float) -> String:
	return "day %d, %02d:%02d" % [int(hours / 24.0), int(fmod(hours, 24.0)), int(fmod(hours, 1.0) * 60.0)]


func is_working() -> bool:
	return _game.mimic.state == Mimic.State.LAY and _game.mimic._laying == "convert"


## Fit for this at all, wherever the Mimic is.
func _may_take(one: Carrion.Remains) -> bool:
	return not one.id.begins_with("convert:") and one.body.left >= ENOUGH and not one.id in spoiled and ConvertKill.can_rise(one) and not Building.is_duct(_game.mimic.lies_at(one)[0])


## The one it would take: what it has begun with first, then one that is whole, near, and not its food already.
func body(unseen := false) -> Carrion.Remains:
	var mimic := _game.mimic
	var best: Carrion.Remains = null
	var most := -INF
	for one in _game.carrion.food():
		if not _may_take(one) or unseen and mimic.expects_them_in(mimic.lies_at(one)[0]):
			continue
		if not _knows_of(one) or not _gets_to(one):
			continue
		var good: float = one.body.left + 3.0 * done.get(one.id, 0.0) + (1.0 if one.id == picked else 0.0)
		good += 10.0 if TurnedSoldier.can_become(one) else 0.0
		good += (0.5 if _game.building.floor_of(mimic.lies_at(one)[0]) == _game.building.floor_of(mimic.place) else 0.0) + (0.0 if one.id in mimic.knows_food else 0.4)
		if good > most:
			best = one
			most = good
	return best


## Its next walk, if this is what it is for.
func sends_father() -> bool:
	if holds_back():
		return false
	var mimic := _game.mimic
	var one := body()
	if one == null:
		return false
	picked = one.id
	mimic._go_to_body(one)
	mimic._goal = mimic.beside(one)
	return true


## On its way. True once it is there and has begun.
func is_at_body() -> bool:
	var mimic := _game.mimic
	if picked == "" or not mimic._to_blood:
		return false
	var one := _game.carrion.called(picked)
	if one == null or one.place != mimic.place or absf(mimic.x - mimic.beside(one)) > BEGINS_AT or holds_back():
		return false
	mimic._to_blood = false
	mimic._knows_food(one)
	if TurnedSoldier.can_become(one) and one.place != mimic.nest and mimic._start_dragging(one): # home with him first
		return true
	one.body.tear() # it needs the face
	mimic._laying = "convert"
	mimic._time = 0.0
	mimic.state = Mimic.State.LAY
	_to_sound = 0.0
	_said = false
	_learns()
	return true


func _learns() -> void:
	if not _game.mimic.has_ability("convert"):
		_game.mimic.abilities.convert = _game.clock.day
		_game.mimic.grew_on = _game.clock.day


func work(delta: float) -> void:
	var mimic := _game.mimic
	var one := _game.carrion.called(picked)
	if one == null or one.place != mimic.place or absf(one.x - mimic.x) > 60.0 or not TurnedSoldier.can_become(one) and not wants():
		mimic._next_walk()
		return
	if mimic.roused >= 1.0 and mimic.sure > 0.0: # it goes to see what that was, and comes back later
		mimic.state = Mimic.State.GO
		return
	mimic._play("ooze")
	mimic._face(one.x)
	mimic._visit = maxf(mimic._visit, 30.0)
	_to_sound -= delta
	if _to_sound <= 0.0:
		_to_sound = SOUNDS * randf_range(0.8, 1.3)
		_game.sounds.play_from(mimic.place, ["squelch_0", "squelch_1", "bones"].pick_random(), _game, mimic.x, 0.7)
		_game.traces.add_strange(mimic.place, one.x + randf_range(-30.0, 30.0), "ooze", 0.9, 0.0, 0.0, Mind.IT)
		if not _said and _game.building.carry(mimic.place, mimic.x, 0.7, _game.level.scene_file_path, _game.survivor.world_x)[0] > 0.08:
			_said = true
			_game.say("Something wet, over and over. Like somebody kneading dough.")
	done[one.id] = done.get(one.id, 0.0) + delta / (TAKES * _game.clock.seconds_per_hour)
	if done[one.id] >= 1.0:
		begins_to_change(one)
		mimic._next_walk()


# --- the body changes ---------------------------------------------------------------------------------------------------

## The Father is done with it. From here on nobody eats it or drags it about.
func begins_to_change(one: Carrion.Remains, since := -1.0) -> void:
	changing[one.id] = (since if since >= 0.0 else _game.traces.now()) + float(Cast.of("convert", "changes"))
	done.erase(one.id)
	picked = ""
	pushed = false
	one.body.tear()
	one.body.changes = true
	_lies[one.id] = one
	_to_crack[one.id] = randf_range(CRACKS.x, CRACKS.y)


## Everywhere in the building, wherever they lie.
func run(delta: float) -> void:
	if changing.is_empty():
		_lies.clear()
		return
	_to_look -= delta
	if _to_look > 0.0:
		return
	_to_look = LOOKS
	for id: String in changing.keys():
		var one := _game.carrion.called(id)
		if one == null:
			changing.erase(id)
			_lies.erase(id)
			continue
		one.body.changes = true
		_lies[id] = one
		_to_crack[id] = _to_crack.get(id, CRACKS.x) - LOOKS
		if _to_crack[id] <= 0.0:
			_to_crack[id] = randf_range(CRACKS.x, CRACKS.y)
			_game.sounds.play_from(one.place, ["bones", "squelch_0", "squelch_1"].pick_random(), _game, one.x, CRACKS_LOUD)
			_game.traces.add_strange(one.place, one.x + randf_range(-40.0, 40.0), "ooze", 0.8, 0.0, 0.0, Mind.IT)
		if _game.traces.now() >= changing[id]:
			changing.erase(id)
			_lies.erase(id)
			one.body.changes = false
			_brood.rise(one)


## Somebody made sure that this one stays down. The Father feels that, as when one of its own dies.
func stop(id: String) -> void:
	changing.erase(id)
	_lies.erase(id)
	done.erase(id)
	if not id in spoiled:
		spoiled.append(id)
	var one := _game.carrion.called(id)
	if one:
		one.body.changes = false
		_game.sounds.play_from(one.place, "bones", _game, one.x, 0.8)


## Hours until that one gets up.
func left(id: String) -> float:
	return maxf(0.0, changing.get(id, 0.0) - _game.traces.now())


## Whoever has a gun and sees one of them move. True while they are busy with it. They shoot it like anything else that comes at them.
func works(one: Soldier, delta: float) -> bool:
	if _lies.is_empty() or not one.is_awake() or one.place == "" or not one.has_method("fire") or one is Folk and not (one as Folk).can_shoot() or one.out_of_ammo():
		_finders.erase(one)
		return false
	var lies: Carrion.Remains = null
	for id: String in _lies:
		var other: Carrion.Remains = _lies[id]
		if other.place == one.place and absf(other.x - one.x) < NOTICED_FROM and (_finders.get(one, {}).get("body", "") == id or _sees(one, other.x)):
			lies = other
	if lies == null:
		_finders.erase(one)
		return false
	var looks: Dictionary = _finders.get_or_add(one, {body = lies.id, since = 0.0, shots = 0})
	if looks.body != lies.id:
		looks.merge({body = lies.id, since = 0.0, shots = 0}, true)
	if looks.since == 0.0:
		_game.speech.say(["It's moving. It's dead, and it's moving!", "That body. It moved. Get back!", "No. No, stay down. Stay down!"].pick_random(), one, Speech.SHOUT)
	looks.since += delta
	one.facing = signf(lies.x - one.x) if lies.x != one.x else one.facing
	if one.does in [Soldier.Does.RELOADS, Soldier.Does.FLINCHES, Soldier.Does.FALLS]:
		return true
	if not one.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS]:
		one.start(Soldier.Does.AIMS)
	elif looks.since > STARES and one.is_ready() and one.fire():
		_shoots(one, lies)
		looks.shots += 1
		if looks.shots >= SHOTS:
			_finders.erase(one)
			stop(lies.id)
	return true


func _sees(one: Soldier, at: float) -> bool:
	var senses := one.mind.senses
	return senses.is_open(at) and senses.sees_at(at, _game.alife.light_at(one.place, at)) > 0.0


func _shoots(one: Soldier, lies: Carrion.Remains) -> void:
	var to := Vector2(lies.x, _game.bullets.feet_at(lies.place, lies.x) - 8.0)
	if one is Folk:
		var gun: Dictionary = Folk.GUNS[one.data.gun]
		one.sound_shot()
		_game.bullets.fire(one, one.place, one.muzzle(), to, gun.name, gun.many, 1.0)
	else:
		_game.mimic.hear_people(one.place, one.x, Squad.SHOT_LOUD, one.id_of())
		_game.squad._sound_shots(one)
		_game.bullets.fire(one, one.place, _game.squad.muzzle_of(one), to, "p12_hers" if one.look == "pilot" else "mp5", one.burst, 1.0)
	_game.bullets.scars.bleed(lies.place, lies.x, one.facing)


## The team stops for that, too.
func soldiers_work(delta: float) -> bool:
	var busy := false
	for man: Soldier in _game.squad.everybody():
		if man.is_out() and not man.does in [Soldier.Does.HELD, Soldier.Does.CLIMBS, Soldier.Does.LANDS, Soldier.Does.CARRIES]:
			busy = works(man, delta) or busy
	return busy


# --- hours at once, and what is saved -------------------------------------------------------------------------------------

## Somebody got up, or was put there by the console.
func has_made_one() -> void:
	picked = ""
	pushed = false


## Hours in which nobody looked. Not at a body in the room where the survivor sleeps. Those that change get up by the clock.
func pass_hours(hours: float) -> void:
	var mimic := _game.mimic
	if not wants() or mimic.state == Mimic.State.AWAY or mimic.is_hurt() or not _has_enough_to_eat():
		return
	var one := body(true)
	if one == null:
		return
	if mimic.lies_at(one)[0] != one.place: # it went there for nothing
		mimic.forgets_body(one.id)
		return
	picked = one.id
	_learns()
	var worked := maxf(0.0, hours * FREE_TIME - GETS_THERE) / TAKES
	var was: float = done.get(one.id, 0.0)
	done[one.id] = was + worked
	if done[one.id] >= 1.0:
		if TurnedSoldier.can_become(one) and mimic.nest and not _game.building.route(one.place, one.x, mimic.nest, mimic._body_at()).is_empty(): # it had him at home for that
			_game.carrion.put(one, mimic.nest, mimic._body_at())
		begins_to_change(one, _game.traces.now() - hours + (GETS_THERE + (1.0 - was) * TAKES) / FREE_TIME)


func to_save() -> Dictionary:
	return {picked = picked, done = done.duplicate(), changing = changing.duplicate(), spoiled = spoiled.duplicate()}


func from_save(kept: Dictionary) -> void:
	picked = kept.get("picked", "")
	done = kept.get("done", {}).duplicate()
	changing = kept.get("changing", {}).duplicate()
	spoiled = kept.get("spoiled", []).duplicate()
	pushed = false
	_finders.clear()
	_lies.clear()
	for one in _game.carrion.all():
		one.body.changes = changing.has(one.id)
