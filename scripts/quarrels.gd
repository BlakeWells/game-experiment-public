class_name Quarrels
extends RefCounted
## Arguments over places with food (`game.alife.quarrels`). Two who are no friends meet at the same cupboards, or one finds the
## other in their home. The calm ones share it. The others shout at each other, which everything in the building gets to hear, and
## one of them has to go. When neither will, it boils over, see `boils_over`: that is where an argument becomes an attack.
##
## Only people who see each other can argue.

## Deeds that count as being after what lies there.
const AT_IT := ["search", "strip_body", "pick_up", "claim"]
## The same out in a hall of the floor where the other one lives.
const AT_IT_OUTSIDE := ["search", "strip_body", "pick_up", "claim", "look_around", "scout"]
const LOOKS_EVERY := 0.5
## Hours until the same two argue again.
const AGAIN := 3.0
## How likely it is that somebody starts, by temper and by how desperate they are. A friend is never shouted at.
const STARTS := 0.2
const BY_TEMPER := 0.6
const BY_NEED := 0.35
## Out in a hall it takes more to begin: so much of that.
const OUTSIDE := 0.8
## So near they have to be. Across a room is near enough.
const NEAR := 420.0
## Whoever is at home stands their ground, as if they were so much stronger.
const AT_HOME := 0.5

## By pair: the hour of the last time.
var _last := {}
## Those that are going on: {one, other, home, outside, anger}.
var going: Array = []
var _wait := 0.0
var _game: Game


func _init(game: Game) -> void:
	_game = game


func run(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOKS_EVERY
	for each: Dictionary in going.duplicate():
		if not is_instance_valid(each.one) or not is_instance_valid(each.other):
			going.erase(each)
		elif _game.alife.social.partner(each.one) != each.other:
			going.erase(each)
			_ends(each)
	for one: Folk in _game.alife.alive():
		if one is Civilian and not one is Officer and one.is_fit() and not one.is_chatting():
			looks(one)


func is_in(one: Person) -> bool:
	return going.any(func(each: Dictionary) -> bool: return one in [each.one, each.other])


## Whether they are after what lies in that place right now.
static func is_after_it(one: Civilian) -> bool:
	var life := one.living()
	return life != null and life.job.get("deed", "") in AT_IT and life.job.place == one.place and Building.is_apartment(Building.home_of(Building.short(one.place)))


## Whoever lives on a floor takes what is left there for theirs.
static func is_on_own_floor(one: Civilian) -> bool:
	var life := one.living()
	return life != null and life.band.home != "" and not Building.is_apartment(Building.home_of(Building.short(one.place))) and life.game.building.floor_of(one.place) == life.game.building.floor_of(Building.place(life.band.home))


static func is_at_home(one: Civilian) -> bool:
	var life := one.living()
	return life != null and life.band.home != "" and one.place == life.home_path()


## Whether there is something to be angry about in what they see. Then it begins at once.
func looks(one: Civilian) -> void:
	if one.living() == null or one.living().is_shared():
		return
	var home := is_at_home(one)
	var outside := not home and is_on_own_floor(one)
	if not home and not outside and not is_after_it(one) or one.is_robber() or _game.alife.company.is_with_soldiers(one) or one.is_in_fight():
		return
	for id: String in one.mind.senses.knows:
		if not one.mind.senses.has(id):
			continue
		var other := _game.alife.person(id) as Civilian
		if other == null or other.living() == null or other.living().is_shared() or other.place != one.place or absf(other.x - one.x) > NEAR or not other.is_fit() or other.is_chatting() or other.is_in_fight() or other.is_robber() or not (other.living().job.get("deed", "") in AT_IT_OUTSIDE if outside else is_after_it(other)) or _game.alife.company.is_with_soldiers(other):
			continue
		if _game.alife.band_of(one) == _game.alife.band_of(other) or VanceFamily.is_one(one.data) and VanceFamily.is_one(other.data) or one.mind.opinions.of(id) >= Opinions.LIKES or _game.alife.is_hostile(one, other):
			continue
		var key := Company._pair(one, other)
		if _game.traces.now() - _last.get(key, -INF) < AGAIN:
			continue
		if outside:
			if is_on_own_floor(other) or _game.traces.now() - _last.get(key + " outside", -INF) < AGAIN:
				continue
			_last[key + " outside"] = _game.traces.now()
			if randf() > anger_of(one, other) * OUTSIDE:
				continue
		_last[key] = _game.traces.now()
		begin(one, other, home, outside)
		return


## From 0 to 1.
static func anger_of(one: Civilian, at: Civilian) -> float:
	var likes := one.mind.opinions.of(at.id_of())
	return clampf(STARTS + BY_TEMPER * one.data.temper + BY_NEED * one.living().desperation() + (0.2 if one.needs.levels.food < 0.35 else 0.0) - 0.006 * likes, 0.0, 1.0)


func begin(one: Civilian, other: Civilian, home := false, outside := false) -> void:
	var anger := anger_of(one, other)
	var is_calm := not home and not outside and randf() > anger
	for who: Civilian in [one, other]:
		who.living().stop()
		who.living().band.want(Band.Wants.REST)
		who.living().band._until = 3.0
		who.start(Soldier.Does.STANDS)
	if is_calm:
		var words: Array = CompanyTalk.SHARES.pick_random()
		_game.alife.social.begin(one, other, [[one, words[0]], [other, words[1]]])
		_game.alife.social.felt(one, other, "chat")
		_game.alife.company.talked(one, other)
		for who: Civilian in [one, other]:
			_goes_on(who)
		return
	_game.alife.social.begin(one, other, [[one, (CompanyTalk.MY_HOME if home else (CompanyTalk.MY_FLOOR if outside else CompanyTalk.LEAVE)).pick_random()], [other, (CompanyTalk.TALKS_BACK_OUTSIDE if outside else CompanyTalk.TALKS_BACK).pick_random()], [one, CompanyTalk.LOUDER.pick_random()]])
	going.append({one = one, other = other, home = home, outside = outside, anger = maxf(anger, anger_of(other, one))})


## They have said it all. Who gives way?
func _ends(each: Dictionary) -> void:
	var one: Civilian = each.one
	var other: Civilian = each.other
	if one.living() == null or other.living() == null or not one.is_fit() or not other.is_fit() or one.place != other.place or one.is_in_fight() or other.is_in_fight():
		return
	var ahead := _force(one) + (AT_HOME if each.home else 0.0) - _force(other)
	var wins := one if ahead >= 0.0 else other
	var loses := other if wins == one else one
	# The more it is clear who is stronger, the sooner the other one goes. Anger keeps them there.
	var gives_way := clampf(0.75 + absf(ahead) - 0.5 * anger_of(loses, wins), 0.1, 0.95)
	if randf() >= gives_way:
		var angry := one if one.data.temper >= other.data.temper else other
		if boils_over(angry, other if angry == one else one, each.anger):
			return
		loses.say(CompanyTalk.STAYS_ANGRY.pick_random(), "", 0.0)
		wins.mind.opinions.remember("insult", loses.id_of())
	else:
		loses.say(CompanyTalk.YIELDS.pick_random(), "", 0.0)
	_game.alife.social.did(wins, "drove_off", loses)
	_goes_away(loses, wins, each.get("outside", false))
	_goes_on(wins)


## How much weight somebody has in an argument, with whoever stands by them.
func _force(one: Civilian) -> float:
	var band := _game.alife.band_of(one)
	var near := band.fit().filter(func(who: Folk) -> bool: return who.place == one.place).size()
	return one.mind.nerve() + 0.4 * (near - 1) + (0.3 if one.has_blade() or one.can_shoot() else 0.0) + 0.2 * one.data.temper


## Neither of them gives way. Returns true when it came to blows, and then whoever does that looks after both of them.
func boils_over(angry: Civilian, other: Civilian, anger: float) -> bool:
	return angry.has_method("turn_on") and angry.call("would_turn_on", other, anger) and angry.call("turn_on", other)


## Back to the cupboards.
func _goes_on(who: Civilian) -> void:
	if is_at_home(who) or not Building.is_apartment(Building.home_of(Building.short(who.place))):
		return
	var life := who.living()
	life.job = {deed = "search", place = who.place, x = who.x, worth = 1.0, there = true}
	life.band.want(Band.Wants.DO, [who.place, who.x])


## Not here again for a while. Out in a hall it was about the whole floor.
func _goes_away(who: Civilian, winner: Civilian, outside: bool) -> void:
	for each: Civilian in who.living().own():
		if each.place != winner.place:
			continue
		if outside:
			each.mind.keep_out.stay_off_floor(_game.building.floor_of(winner.place), winner.id_of(), Living.DRIVEN_OFF)
		else:
			each.mind.keep_out.stay_out_of(winner.place, winner.id_of(), Living.DRIVEN_OFF)
	who.living().is_sent_away()


func to_save() -> Dictionary:
	return _last.duplicate()


func from_save(kept: Dictionary) -> void:
	_last = kept.duplicate()
	going.clear()
