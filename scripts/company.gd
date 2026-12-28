class_name Company
extends RefCounted
## Not being alone (`game.alife.company`). Whoever talks to nobody grows more anxious by the hour (`Civilian.anxiety`), and
## that drives people out to look for somebody. Two who have become friends may decide to stay together: from then on they are
## one Band, live in one flat, share what they have and go everywhere together. That is louder than one, and it makes them a
## bigger target. When they fall out one of them goes. The words are in CompanyTalk.

## Hours without a word until somebody who was at ease has none of it left. Everybody begins half way.
const LONELY_IN := 72.0
const AT_FIRST := 0.5
## What a talk takes off it. A kind word does more than small talk, a rude one is still better than nobody.
const RELIEF := {"chat": 0.1, "deep": 0.3, "kind": 0.25, "slight": 0.03, "insult": 0.0, "news": 0.1}
## From here on they look for somebody, and from here on it wears down their mind: sanity in an hour, at the worst.
const SEEKS := 0.55
const GNAWS := 0.7
const WEARS := 0.02
## How many of those who live at most so many floors apart knew each other before: they know the door, and like each other a little.
const KNEW := 0.6
const KNEW_FLOORS := 3
## No more than so many live together.
const MOST := 3
## Hours until the same two bring it up again.
const ASKS_AGAIN := 5.0
## How often friends who stay in two homes agree to stand by each other all the same.
const ALLIES := 0.5
## Friends that the noise of two frightens are harder to win over.
const WARY := 0.2
## Nobody who wants to get out of here likes to go alone.
const GOES_ALONG := 0.25
## Living together keeps people friends, a little, every so many hours.
const TOGETHER_EVERY := 6.0
## Below this somebody has had enough of the others.
const HAD_ENOUGH := -5.0

## By pair: the hour in which one of them asked last.
var asked := {}
var _counts := 0
var _wait := 0.0
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- talking to somebody -----------------------------------------------------------------------------------------------------

## Those two have talked. `other` may be the survivor.
func talked(one: Object, other: Object, kind := "chat") -> void:
	for pair: Array in [[one, other], [other, one]]:
		var who := pair[0] as Civilian
		if who == null:
			continue
		if who.anxiety > SEEKS and kind != "insult" and pair[1] is Civilian: # after days alone a voice counts for more
			who.mind.opinions.remember("relief", pair[1].id_of())
		who.anxiety = maxf(0.0, who.anxiety - RELIEF.get(kind, 0.1))
		who.talked_at = _game.traces.now()
		var whom := pair[1] as Civilian
		if whom and whom.living() and whom.living().band.home and whom.mind.opinions.of(who.id_of()) > Opinions.DISLIKES: # they say where they live
			who.memory.get_or_add("homes", {})[whom.id_of()] = whom.living().band.home


## Hours pass, and nobody says a word to them. Among the police nobody is alone.
func pass_time(one: Civilian, hours: float) -> void:
	if one.living() and one.living().is_shared():
		return
	if one.does != Soldier.Does.SLEEPS:
		one.anxiety = minf(1.0, one.anxiety + hours / LONELY_IN)
	if one.anxiety > GNAWS:
		one._add("sanity", -WEARS * hours * (one.anxiety - GNAWS) / (1.0 - GNAWS))


## At the start of a game: who was a good neighbor of whom. The same for the same seed.
func acquaint() -> void:
	var all := _game.alife.people.filter(func(one: Folk) -> bool: return one is Civilian and not one is Officer and one.living() != null and one.living().band.home != "" and not one.is_robber())
	var dice := RandomNumberGenerator.new()
	for i in all.size():
		for j in range(i + 1, all.size()):
			var homes := [all[i].living().band.home, all[j].living().band.home]
			dice.seed = hash([Flats.seed_now, "knew", _pair(all[i], all[j])])
			if homes[0] == homes[1]: # a family
				for pair: Array in [[all[i], all[j]], [all[j], all[i]]]:
					pair[0].mind.opinions.remember("deep", pair[1].id_of())
					pair[0].mind.opinions.remember("kind", pair[1].id_of())
				continue
			if absi(_floor(homes[0]) - _floor(homes[1])) > KNEW_FLOORS or dice.randf() >= KNEW:
				continue
			for pair: Array in [[all[i], all[j], homes[1]], [all[j], all[i], homes[0]]]:
				pair[0].mind.opinions.remember("neighbor", pair[1].id_of())
				pair[0].memory.get_or_add("homes", {})[pair[1].id_of()] = pair[2]


func _floor(room: String) -> int:
	return _game.building.floor_of(Building.place(room))


# --- staying together --------------------------------------------------------------------------------------------------------

static func size_of(band: Band) -> int:
	return band.members.filter(func(one: Folk) -> bool: return one.is_out()).size()


## Whether the two of them could, however much they want to. Friends only, and robbers only with each other.
## `likes`: how much they have to like each other for that.
func could_join(one: Object, other: Object, likes := Opinions.LIKES) -> bool:
	if one is not Civilian or other is not Civilian:
		return false
	var mine := _game.alife.band_of(one)
	var theirs := _game.alife.band_of(other)
	if _game.alife.partners.has(one) or _game.alife.partners.has(other):
		return false
	if mine and theirs and Flats.HOME in [mine.home, theirs.home]: # who lives with the survivor is up to the survivor
		return false
	if mine == null or theirs == null or mine == theirs or mine.living == null or theirs.living == null or mine.living.is_shared() or theirs.living.is_shared() or mine.living.stays_put() or theirs.living.stays_put() or size_of(mine) + size_of(theirs) > MOST or one.faction != other.faction:
		return false
	for who: Folk in mine.members + theirs.members:
		if who.is_out() and (is_with_soldiers(who) or not who.is_awake()):
			return false
	return one.mind.opinions.of(other.id_of()) >= likes and other.mind.opinions.of(one.id_of()) >= likes


## Or with the police.
func is_with_soldiers(one: Folk) -> bool:
	var rescue := _game.squad.rescue
	return rescue.has(one) or rescue.keeps(one) or rescue.must_stay_in(one) or _game.alife.custody.keeps(one)


## From 0 to 1: how much somebody wants to live with others right now. Lonely and desperate people do, the bad-tempered and
## those who have learned that it comes to noise less so.
func wants(one: Civilian) -> float:
	return clampf(0.3 + 0.6 * one.anxiety + 0.3 * one.living().desperation() + (GOES_ALONG if one.living().escape.travels() else 0.0) - 0.35 * one.data.temper - (WARY if one.mind.knows_that("noise") else 0.0) + (WARY if one.mind.knows_that("alone") else 0.0), 0.05, 0.95)


## Two friends met. One of them may ask, and the other says yes or no. Returns what they say about it, or [].
func bring_up(one: Object, other: Object) -> Array:
	for pair: Array in [[one, other], [other, one]]:
		var lines := DeedsOfEngine.Gather.brings_up(pair[0], pair[1])
		if lines:
			return lines
	var gives := _game.alife.groups.helps(one, other)
	if gives:
		return gives
	if not could_join(one, other):
		return _allies(one, other)
	var key := _pair(one, other)
	if _game.traces.now() - asked.get(key, -INF) < ASKS_AGAIN:
		return []
	asked[key] = _game.traces.now()
	if randf() > wants(one):
		return _allies(one, other, true)
	var lines := [[one, CompanyTalk.asks(one, other)]]
	if randf() > wants(other):
		lines.append([other, CompanyTalk.NO.pick_random()])
		return lines + _allies(one, other, true)
	lines.append([other, CompanyTalk.YES.pick_random()])
	join(one, other)
	return lines


## They keep their own homes, but from now on they are one group, see Groups. `again`: they have just talked about it.
func _allies(one: Object, other: Object, again := false) -> Array:
	var groups := _game.alife.groups
	if not groups.could_ally(one, other):
		return []
	var key := _pair(one, other)
	if not again and _game.traces.now() - asked.get(key, -INF) < ASKS_AGAIN:
		return []
	asked[key] = _game.traces.now()
	if randf() > ALLIES:
		return []
	groups.ally(one, other)
	return [[one, CompanyTalk.named(GroupTalk.ALLIES.pick_random(), other)], [other, GroupTalk.ALLIES_YES.pick_random()]]


static func _pair(one: Person, other: Person) -> String:
	var ids := [one.id_of(), other.id_of()]
	ids.sort()
	return " ".join(ids)


## They are one band from now on. Whoever goes out for food leads the way, and they live where it is better.
func join(one: Civilian, other: Civilian) -> Band:
	var band := _game.alife.band_of(one)
	var guest := _game.alife.band_of(other)
	if _leads(guest) > _leads(band):
		var was := band
		band = guest
		guest = was
	var life := band.living
	var theirs := guest.living
	life.stop()
	theirs.stop()
	var home := band.home if _is_better(band, guest) else guest.home
	for each: Band in [band, guest]:
		if each.home and each.home != home and each.living.stores.has(Building.place(each.home)) or each.home != home and each.living.tells_player():
			life.to_bring.append([each.home, each.leader().id_of()])
	for place: String in theirs.stores:
		if not life.stores.has(place):
			life.stores[place] = theirs.stores[place]
			life.counted[place] = theirs.counted.get(place, 0)
	life.to_bring.append_array(theirs.to_bring)
	life.been_through.merge(theirs.been_through)
	life.also = (life.also + theirs.also).filter(func(room: String) -> bool: return room != home).slice(0, Living.MOST_HOMES - 1)
	for one_more: Folk in guest.members.duplicate():
		guest.members.erase(one_more)
		band.members.append(one_more)
		one_more.data.band = band.id
	_game.alife.groups.joined(band, guest)
	_game.alife.bands.erase(guest)
	for each: Folk in band.members:
		each.data.band = band.id
		if each is Civilian:
			each.memory.together_at = _game.traces.now()
	band.home = home
	life.old_home = home
	life.next_home = ""
	life.must_go = false
	life.enough = 0
	life.moves_at = life.next_move()
	band.want(Band.Wants.REST)
	return band


## Whoever looks for food comes before those who stay in or beg.
static func _leads(band: Band) -> float:
	return (2.0 if not band.living.way in ["hoards", "begs"] else 0.0) + band.leader().mind.nerve() + 0.1 * size_of(band)


## Whether the first one's home is the better one: they have one, it does not scare them, and there is food in it.
func _is_better(band: Band, guest: Band) -> bool:
	var worth := func(each: Band) -> float:
		return -INF if each.home == "" else each.living.meals() + (3.0 if not each.living.must_go else 0.0) - 10.0 * maxf(band.leader().mind.fears(Building.place(each.home)), guest.leader().mind.fears(Building.place(each.home)))
	return worth.call(band) >= worth.call(guest)


## Somebody goes their own way, with what they carry. They keep the home only when there is nobody else in it.
func leave(one: Civilian, keeps_home := false) -> Band:
	var band := _game.alife.band_of(one)
	if band == null or size_of(band) < 2:
		return band
	var life := band.living
	life.stop()
	band.members.erase(one)
	_counts += 1
	while _game.alife.bands.any(func(each: Band) -> bool: return each.id == "%s_%d" % [one.id_of(), _counts]):
		_counts += 1
	one.data.band = "%s_%d" % [one.id_of(), _counts]
	one.data.home = band.home if keeps_home else ""
	one.data.does = life.way
	var own := Band.new(_game, one.data.band, one)
	own.home = one.data.home
	own.members.append(one)
	own.living._ate = true
	own.living.old_home = own.home
	_game.alife.bands.append(own)
	life.enough = 0
	band.want(Band.Wants.REST)
	return own


# --- every now and then -----------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.0
	mind_groups()


## Living together makes friends, until somebody has had enough. Whoever the soldiers take along goes without the others.
func mind_groups() -> void:
	var now := _game.traces.now()
	for band in _game.alife.bands.duplicate():
		if band.living == null or band.living.is_shared() or size_of(band) < 2:
			continue
		for one: Civilian in band.living.own():
			var others: Array = band.living.own().filter(func(each: Civilian) -> bool: return each != one)
			if is_with_soldiers(one):
				leave(one, true)
				break
			if now - one.memory.get_or_add("together_at", now) >= TOGETHER_EVERY:
				one.memory.together_at = now
				for other: Civilian in others:
					one.mind.opinions.remember("company", other.id_of())
			if one.is_fit() and not one.is_in_fight() and others and others.all(func(other: Civilian) -> bool: return one.mind.opinions.of(other.id_of()) < HAD_ENOUGH):
				one.say(CompanyTalk.LEAVES.pick_random(), "", 0.0)
				leave(one)
				break


# --- keeping it --------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {asked = asked.duplicate(), counts = _counts}


func from_save(kept: Dictionary) -> void:
	asked = kept.get("asked", {}).duplicate()
	_counts = int(kept.get("counts", 0))
