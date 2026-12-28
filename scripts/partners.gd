class_name Partners
extends RefCounted
## People who come along with the survivor because the survivor asked (`game.alife.partners`), each of them alone. While they do,
## they are a band of their own, so that one can go and the others stay. They go by what they see and hear of the survivor, like
## everybody who follows somebody, see Following. When something attacks they fight or run as they always would.
## Who may be asked is up to them: officers come with one of their own, see Officer.may_come.

## How far behind the first of them walks, how much farther each of the others, and how much of a gap they let grow.
const BEHIND := 84.0
const EACH := 46.0
const SLACK := 46.0
const HURRIES_FROM := 180.0
const RUNS_FROM := 380.0
## So near they hear and feel that the survivor is beside them, whichever way they look.
const HEARS_STEPS := 200.0
## Seconds in which they wait where they lost the survivor, after they have looked everywhere there.
const WAITS := 60.0

## {id: {band: id of the band they came from, waits: seconds}}
var with := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- what others ask ---------------------------------------------------------------------------------------------------------

func has(one: Person) -> bool:
	return with.has(one.id_of())


func all() -> Array:
	return with.keys().map(func(id: String) -> Folk: return _game.alife.person(id)).filter(func(one: Folk) -> bool: return one != null)


## Whether they walk along right now instead of doing what they would do by themselves.
func keeps(one: Folk) -> bool:
	return has(one) and not _game.alife.orders.is_at_work(one) and not _game.alife.band_of(one).wants in [Band.Wants.FIGHT, Band.Wants.FLEE, Band.Wants.HIDE]


## Whether what they do next is not up to them. Living asks before it chooses.
func holds(one: Folk) -> bool:
	if one == null or not has(one):
		return false
	if _game.alife.orders.is_at_work(one):
		_game.alife.orders.next(one)
	else:
		one.living().stop()
		_game.alife.band_of(one).want(Band.Wants.REST)
	return true


## Guns that stand beside one of them and are not of the same band, for Band.strength: the survivor's, and the others who follow.
func beside(one: Folk) -> float:
	if not has(one):
		return 0.0
	var guns := 0.0
	if _game.pistol.gun() != null and one.mind.senses.has("player"):
		guns += Band.ARMED
	for other: Folk in all():
		if other != one and other.place == one.place and other.is_fit() and other.can_shoot():
			guns += Band.ARMED
	return guns


# --- coming along ---------------------------------------------------------------------------------------------------------------

func add(one: Folk) -> void:
	if has(one):
		return
	var band := _game.alife.band_of(one)
	_game.alife.social.interrupt(one)
	if band.living and band.leader() == one:
		band.living.stop()
	with[one.id_of()] = {band = band.id, waits = 0.0}
	_leave_for(one, band, _own_band(one))
	_game.alife.band_of(one).want(Band.Wants.REST)
	one.mind.senses.be_told("player", _game.level.scene_file_path, _game.survivor.world_x)
	one.start(Soldier.Does.STANDS)


## Back to the others, and to what they did before.
func drop(one: Folk) -> void:
	if not has(one):
		return
	var called: String = with[one.id_of()].band
	with.erase(one.id_of())
	var own := _game.alife.band_of(one)
	if own == null:
		return
	var at := _game.alife.bands.find_custom(func(other: Band) -> bool: return other.id == called)
	var band := _game.alife.bands[at] if at >= 0 else _game.alife._band_for(one)
	_leave_for(one, own, band)
	_game.alife.bands.erase(own)
	if band.leader() == one:
		band.want(Band.Wants.REST)


func _own_band(one: Folk) -> Band:
	var band := Band.new(_game, "with_player_" + one.id_of(), one)
	_game.alife.bands.append(band)
	return band


## What they know about their home and their floor goes along.
func _leave_for(one: Folk, from: Band, to: Band) -> void:
	from.members.erase(one)
	from._ways.erase(one)
	if to.members.is_empty() and from.living and to.living:
		to.living.from_save(from.living.to_save())
		to.home = from.home
	to.members.append(one)


# --- every frame -------------------------------------------------------------------------------------------------------------------

func run() -> void:
	for id: String in with.keys():
		var one := _game.alife.person(id)
		if one == null or not one.is_out():
			with.erase(id)
		elif _game.squad.rescue.has(one) or _game.alife.is_hostile(one, _game.survivor):
			drop(one)
		elif one.is_awake() and one.place == _place() and absf(one.x - _game.survivor.world_x) < HEARS_STEPS and not _game.survivor.is_hidden() and Walking.shut_between(_game, one.place, one.x, _game.survivor.world_x) == null:
			one.mind.senses.notice("player", one.place, _game.survivor.world_x)


func _place() -> String:
	return _game.level.scene_file_path


## In place of what they would do by themselves, see Band.run.
func live(one: Folk, delta: float) -> void:
	if one.does == Soldier.Does.SLEEPS:
		one.start(Soldier.Does.STANDS)
	if one.does in [Soldier.Does.EATS, Soldier.Does.DRINKS] or one is Officer and one.fills_up():
		return
	if _game.alife.orders.stays(one, delta):
		return
	var to := _next(one, delta)
	if to.is_empty():
		if _game.alife.following.has_lost(one, "player"):
			_is_alone(one, delta)
		else:
			with[one.id_of()].waits = 0.0
			_stands(one)
		return
	if _game.alife.band_of(one).travel(one, to[0], to[1], to[2], delta) and one.place != to[0]:
		_game.alife.following.cannot_get_there(one)


## Where to go: [place, x, how fast], or [] while they stand near enough, or know no more where to look.
func _next(one: Folk, delta: float) -> Array:
	var following := _game.alife.following
	if not following.keeps_up_with(one, "player", _place()):
		var to := following.search_for(one, "player", delta)
		return [to[0], to[1], Person.HURRIES] if to else []
	var at := _game.survivor.world_x
	var gap := absf(at - one.x)
	var wants := BEHIND + EACH * with.keys().find(one.id_of())
	if gap <= wants + (4.0 if one.does == Soldier.Does.WALKS else SLACK):
		return []
	return [one.place, at - signf(at - one.x) * wants, Person.RUNS if gap > RUNS_FROM else (Person.HURRIES if gap > HURRIES_FROM else Person.WALKS)]


## Beside the survivor there is time to eat. The first of them looks back the way they came.
func _stands(one: Folk) -> void:
	var levels := one.needs.levels
	if levels.food < Person.EATS_BELOW and one.kit.rations > 0:
		one.start(Soldier.Does.EATS)
	elif levels.water < Person.EATS_BELOW and one.kit.water > 0:
		one.start(Soldier.Does.DRINKS)
	elif one.does != Soldier.Does.STANDS:
		one.start(Soldier.Does.STANDS)


## The survivor went where they can't go, or was too quick. They wait there for a while, then they go back.
func _is_alone(one: Folk, delta: float) -> void:
	var about: Dictionary = with[one.id_of()]
	if one.does != Soldier.Does.LISTENS:
		one.start(Soldier.Does.LISTENS)
	about.waits += delta
	if about.waits > WAITS:
		_game.alife.orders._put_down(one)
		drop(one)
		one.loses_partner()


## The survivor slept, and they were there.
func skip(one: Folk, hours: float) -> void:
	if _game.alife.orders.at_once(one, hours):
		return
	if one.place != _place() and not one.is_shown():
		one.enter(_place(), clampf(_game.survivor.world_x + BEHIND, 60.0, _game.building.width(_place()) - 60.0))
	one.does = Soldier.Does.SLEEPS # one after the other
	one.pass_time(hours)
	one.does = Soldier.Does.STANDS
	one.have_meals()


# --- keeping it -------------------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {with = with.duplicate(true), sent = _game.alife.orders.sent.duplicate(true), scouted = _game.alife.orders.scouted.duplicate()}


## Before the bands are read, so that theirs exist.
func from_save(kept: Dictionary) -> void:
	for one: Folk in all():
		drop(one)
	_game.alife.orders.sent = kept.get("sent", {}).duplicate(true)
	_game.alife.orders.scouted = kept.get("scouted", {}).duplicate()
	for id: String in kept.get("with", {}):
		var one := _game.alife.person(id)
		if one:
			add(one)
			with[id].merge(kept.with[id], true)
