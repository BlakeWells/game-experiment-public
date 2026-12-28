class_name Band
extends RefCounted
## People who go about together: one, or a few. Every second they decide what matters most: an enemy before their eyes, something
## they heard or found, food, sleep, and only then what they are here for (`does`, see Folk.DATA). They only go by what
## they know themselves. A fight ends with somebody running, and whoever runs from their home has lost it.

enum Wants {REST, ROAM, LOOT, HUNT, LOOK, FIGHT, FLEE, HIDE, DO}

const THINKS := 0.8
## How near they come to an enemy with a gun, how near they let the monster come before they step back, and how far a
## shot is worth it.
const SHOOTS_FROM := 560.0
const TOO_NEAR := 170.0
const AIMS_FOR := 0.5
const LIT_HELPS := 1.25
## Seconds without a sight of the enemy until it is over, and until those who ran feel safe.
const LOSES := 9.0
const KNIFE_LOSES := 4.0
const SAFE_AFTER := 18.0
const HIDES := 70.0
## Whoever runs from the thing with a gun turns round for it when the way out leads past it and it is nearer than this. They
## keep at it until it is so far off again, or the way is free: anybody runs faster than it does. After so many seconds of
## running they look for another way out first.
const CORNERED := 420.0
const GETS_OUT := 520.0
const LOOKS_FOR_WAY := 1.0
## Whoever hides with a gun and hears it as near as this points gun and light there, for so many game hours.
const HEARS_IT_COME := 260.0
const POINTS_FOR := 4.0 / 180.0
## Whoever steps back from it goes on until there is room, and stops for it only when it is so much nearer again.
const STANDS_ITS_GROUND := 45.0
## Seconds they look round at the end of a way, search a flat, and stay in between.
const LOOKS := 4.0
const SEARCHES := 14.0
const RESTS := Vector2(25.0, 90.0)
const TIRES := 150.0
## Hours until a flat that was searched is worth it again, and how often there is something.
const EMPTY_FOR := 40.0
const FINDS := 0.6
const HUNGRY := 0.5
const STARVES := 0.3
## News less sure than this is not worth a walk.
const WORTH_A_LOOK := 0.22
## A place this bad is no home any more.
const TOO_BAD := 0.75
## How strong they think others are.
const IT_IS := 2.4
const A_SOLDIER := 1.6
const ARMED := 1.0
## Hurt more than this even somebody in a rage thinks of themselves.
const BACKS_OUT := 0.45
const BLADE := 0.55
## How often somebody dies of a knife where nobody sees it.
const STABBED := 0.4
const UNARMED := 0.25
## A kick against a front door: seconds between two, and how loud.
const KICKS := 1.3
const KICK_LOUD := 1.3
const BESIDE := 44.0
## Hours until somebody whom the police took in sits down somewhere else by day.
const SITS_THERE := 3.0
## Two who walk the same way closer than that look like one. The second of them falls back a little.
const TOO_CLOSE := 30.0
const FALLS_BACK := 0.6
## How many times they tell somebody to leave their home, and seconds in between.
const WARNS := 3
const WARNS_EVERY := 5.0

var id := ""
var members: Array[Folk] = []
## Short name of the place where they live now, or "".
var home := ""
## The home out of which they have just driven somebody.
var _drove_out := ""
var does := "holds"
var wants := Wants.REST
## Where they are going: [place, x], or [].
var goal: Array = []
## What they do there is done after so many seconds.
var _there := 0.0
var _for := 0.0
var _until := 0.0
var _think := 0.0
var _foe := ""
## Those who stand and shoot although they would rather run.
var _cornered: Array[Folk] = []
## Until when somebody who hides points their gun at what they hear.
var _points := {}
var _unseen := 0.0
## Seconds that they have run after the survivor without seeing them, and whether they still do.
var _chased := 0.0
var _chases := false
var _dead := 0
## Whom they went for with a knife, however strong that one is, whom they let go after that, and seconds of running after them.
var _set_on := ""
var _spares := ""
var _knife_runs := 0.0
var _looked := {}
## Flats of which they know whether somebody lives there: {place: true or false}. See `lived_in`.
var _lives := {}
## The home in which nobody was before them.
var _settled := ""
var _ways := {}
var _kicks := 0.0
var _warned := 0
var _warn_wait := 0.0
## What they do all day, for those who look after themselves, or null. See Living.
var living: Living
var _game: Game


func _init(game: Game, called: String, first: Folk) -> void:
	_game = game
	id = called
	does = first.data.does
	home = first.data.home
	var group := game.factions.of(first.faction)
	if home == "" and group and group.holds:
		home = group.holds.pick_random()
	_think = randf()
	if Living.WAYS.has(does):
		living = (Duty if Living.WAYS[does].get("police", false) else RunawayLife if Living.WAYS[does].get("runaway", false) else Living).new(game, self, does)


func fit() -> Array:
	return members.filter(func(one: Folk) -> bool: return one.is_fit())


func is_alive() -> bool:
	return members.any(func(one: Folk) -> bool: return one.is_out())


## The first of them who is up, or anybody.
func leader() -> Folk:
	var up := fit()
	if up:
		if up.size() > 1 and up[0] is Outlaw: # the other one goes on while the police have him
			for one: Outlaw in up:
				if not one.is_caught():
					return one
		return up[0]
	for one in members:
		if one.is_out():
			return one
	return null


func faction() -> String:
	return members[0].faction if members else ""


func place() -> String:
	var first := leader()
	return first.place if first else ""


## Where each of them stays at home.
func spot_at_home(one: Folk) -> float:
	if home == Flats.HOME: # the bed is mine, and others may live there as well
		var mine := _game.building.width(Building.place(home))
		return clampf(mine * 0.42 + BESIDE * 1.6 * _game.favors.roommates().find(one), 60.0, mine - 60.0)
	var wide := _game.building.width(Building.place(home))
	return clampf(wide * 0.42 + BESIDE * 1.6 * _place_of(one), 60.0, wide - 60.0)


## Which bed is whose. Where several bands live together, the officers come first and their guests after them.
func _place_of(one: Folk) -> int:
	if home == VanceFamily.HOME and VanceFamily.is_one(one.data): # each of them goes about alone
		return _game.alife.family.all().find(one)
	if living == null or not living.is_shared():
		return members.find(one)
	var all: Array = _game.alife.alive().filter(func(who: Folk) -> bool: return _game.alife.band_of(who) != null and _game.alife.band_of(who).home == home)
	return (all.filter(func(who: Folk) -> bool: return who is Officer) + all.filter(func(who: Folk) -> bool: return not who is Officer)).find(one)


## Where they belong at this hour: [place, x]. At night that is a bed, which may be upstairs.
func rests_at(one: Folk) -> Array:
	if home == Building.NYPD.meals.home:
		if one.does in [Soldier.Does.EATS, Soldier.Does.DRINKS] and Building.home_of(Building.short(one.place)) == home: # they finish that first
			return [one.place, one.x]
		if not Person.is_in(one.schedule[0], _game.clock.hour):
			var meal := _eats_at(one)
			if meal:
				return meal
	if home != Flats.HOME and Person.is_in(one.schedule[0], _game.clock.hour):
		var bed := _bed_for(one)
		if bed:
			return bed
	elif living and living.is_guest() and home == Building.NYPD.meals.home and one.sits_down():
		return [one.place, one.x] if _is_seen_to_soon(one) else _by_day(one)
	elif living and one is Civilian and one.sits_down() and not _keeps_watch(one): # by day there is something better than the middle of the room
		return [Building.place(home), _game.alife.seats.of(one.id_of(), Building.place(home), spot_at_home(one)).x]
	return [Building.place(home), spot_at_home(one)]


## The one they lie in or stand beside, else the first with room in it. Whoever the police took in sleeps in the room for guests, as
## long as there is room, and nobody climbs into an upper bed while a lower one is free.
func _bed_for(one: Folk) -> Array:
	var others := _game.alife.alive().filter(func(other: Folk) -> bool: return other != one and other.does == Soldier.Does.SLEEPS and Building.home_of(Building.short(other.place)) == home)
	var free := []
	var is_guest := living != null and living.is_guest()
	for room: String in Building.storeys(home):
		if is_guest and room != Building.NYPD.guest_beds and home == Building.NYPD.meals.home: # the crew keeps its room to itself
			continue
		var place := Building.place(room)
		var from := _game.building.width(place) * 0.42 if room == home else float(Building.UPSTAIRS[room][2])
		var is_meant: bool = (room == Building.NYPD.guest_beds) == is_guest
		for bed: Bed in InBed.beds(_game, place):
			if Walking.shut_between(_game, place, from, bed.position.x) != null:
				continue
			var spots := InBed.spots(bed)
			for i in spots.size():
				var near := func(other: Folk) -> bool: return other.place == place and absf(other.x - bed.position.x) < InBed.NEAR
				if spots[0] == spots[-1] and others.filter(near).size() > i or spots[0] != spots[-1] and others.any(func(other: Folk) -> bool: return near.call(other) and absf(other.x - spots[i]) < InBed.UPPER / 2.0):
					continue
				if one.place == place and absf(one.x - spots[i]) < 4.0:
					return [place, spots[i]]
				free.append([place, spots[i], int(spots[i] > bed.position.x) + (0 if is_meant else 2)])
	if free.is_empty():
		return []
	var least: int = free.map(func(spot: Array) -> int: return spot[2]).min()
	return free.filter(func(spot: Array) -> bool: return spot[2] == least)[0].slice(0, 2)


## The officers' medic is about to look after them.
func _is_seen_to_soon(one: Folk) -> bool:
	return _game.alife.alive().any(func(other: Folk) -> bool: return other is Officer and Medics.is_medic(other) and other.is_awake() and _game.medics.is_awaited_by(one, other))


## Where people sit by day whom the police took in: a bench, the table upstairs, somewhere else every few hours.
func _by_day(one: Folk) -> Array:
	var all: Array = Building.NYPD.by_day
	if one.needs.levels.health < Medics.HEALS_TO: # up front, where their medic sees that
		all = all.filter(func(at: Array) -> bool: return at[0] == home)
	var spot: Array = all[(_game.alife.custody.guests().find(one) + int(_game.traces.now() / SITS_THERE)) % all.size()]
	var place := Building.place(spot[0])
	return [place, _game.alife.seats.of(one.id_of(), place, spot[1]).x]


## Whoever lives at the base of the police eats in its kitchen: [place, x], or [] when they are not hungry or have nothing.
func _eats_at(one: Folk) -> Array:
	var levels := one.needs.levels
	if home != Building.NYPD.meals.home or levels.food >= Person.EATS_BELOW or one.kit.rations <= 0 or _keeps_watch(one):
		return []
	var all: Array = Building.NYPD.meals.at
	return [Building.place(Building.NYPD.meals.room), all[maxi(0, _place_of(one)) % all.size()]]


## They have just told somebody to leave, and stand up for that.
func is_warning() -> bool:
	return _warn_wait > 0.0


## How much it wants them when it meets them. Civilians are food: once it has eaten it lets most of them be, for a while.
func tempts(hunger: Hunger) -> float:
	return 1.0 if living == null or hunger.is_hungry() else (0.07 if hunger.is_fed() else 0.45)


func keys() -> Array:
	return ([home] if home else []) + (["nypd_keycard"] if members.any(func(one: Folk) -> bool: return one is Civilian and "nypd_keycard" in one.pack) else []) + (_game.alife.orders.keys_of(leader()) if leader() else []) + (living.to_bring.map(func(each: Array) -> String: return each[0]) if living else [])


# --- every frame -------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	for one: Folk in members: # nobody else wakes them in the morning
		if one.does == Soldier.Does.SLEEPS and not Person.is_in(one.schedule[0], _game.clock.hour):
			one.start(Soldier.Does.STANDS)
	if not is_alive() or fit().is_empty():
		return
	if not members.any(func(one: Folk) -> bool: return _game.hail.holds(one) or _game.medics.uses(one) or one.is_chatting() or _game.alife.gunpoint.holds(one) or _game.alife.shouts.holds(one) or _game.alife.gun_orders.holds(one) or _game.alife.holding.asks(one) or _game.alife.stops.holds(one) or _game.alife.arrests.has(one)): # what they are at waits
		_for += delta
	_think -= delta
	_warn_wait = maxf(0.0, _warn_wait - delta)
	if _think <= 0.0:
		_think = THINKS
		_mind_homes()
		_decide()
	for one: Folk in fit():
		if not one.is_talking() and _game.alife.elbow_room.works(one, delta):
			continue
		if (one.is_talking() or one.is_chatting()) and not _game.alife.greetings.walks(one):
			one.stand_still()
		if one.is_busy() or one.is_talking() or one.is_chatting():
			continue
		if living and not living.is_shared() and _waits_for_leader(one):
			one.stand_still()
			continue
		_light(one)
		if not wants in [Wants.FIGHT, Wants.FLEE] and _game.alife.stops.works(one, delta):
			continue
		if _game.alife.arrests.works(one, delta):
			continue
		if not wants in [Wants.FIGHT, Wants.FLEE] and (_game.alife.shouts.works(one, delta) or _game.alife.gunpoint.works(one, delta) or _game.alife.gun_orders.works(one)):
			continue
		if not wants in [Wants.FIGHT, Wants.FLEE, Wants.HIDE] and (_game.converts.turning.works(one, delta) or _game.parasites.works(one, delta) or _game.parasites.watch.works(one, delta)):
			continue
		if not wants in [Wants.FIGHT, Wants.FLEE] and _game.alife.grille_watch.works(one, self, delta):
			continue
		if not wants in [Wants.FIGHT, Wants.FLEE, Wants.HIDE] and _game.alife.briefing.works(one, self, delta):
			continue
		if _game.alife.holding.has(one) and not _game.medics.holds(one):
			_game.alife.holding.live(one)
			continue
		if not wants in [Wants.FIGHT, Wants.FLEE] and (_game.alife.holding.runs_there(one, self, delta) or _game.alife.holding.works(one, delta) or _game.alife.holding.goes_there(one, self, delta)):
			continue
		if living and not wants in [Wants.FIGHT, Wants.FLEE, Wants.HIDE] and living.escape.reads(one, delta):
			continue
		if _game.medics.works(one, delta) or _game.medics.holds(one):
			continue
		if living and _game.squad.rescue.keeps(one):
			_game.squad.rescue.live(one, delta)
			continue
		if _game.alife.custody.keeps(one):
			_game.alife.custody.live(one, delta)
			continue
		if _game.dangers.works(one, delta):
			continue
		if _game.alife.partners.keeps(one):
			_game.alife.partners.live(one, delta)
			continue
		match wants:
			Wants.FIGHT: _fight(one, delta)
			Wants.FLEE: _flee(one, delta)
			Wants.HIDE: _hide(one, delta)
			Wants.REST: _rest(one, delta)
			Wants.DO: living.work(one, delta)
			_: _go(one, delta)


func want(what: Wants, where := []) -> void:
	if wants != what:
		_for = 0.0
	wants = what
	goal = where
	_there = 0.0
	_until = 0.0
	_ways.clear()
	_cornered.clear()
	_points.clear()
	_kicks = 0.0


## Whoever knows that light hurts it uses it when it is about. Otherwise they need it to see, and careful people do without.
func _light(one: Folk) -> void:
	var dark: bool = _game.brightness.still(one.place, one.x) < Brightness.DIM
	if dark and wants != Wants.HIDE and _game.alife.following.is_on(one): # behind somebody they want to see and be seen
		one.set_light(true)
		_game.glowsticks.mind(one, one is Officer or not one.data.light)
		return
	if wants == Wants.HIDE and _hears_it_come(one):
		one.set_light(true)
	elif one.mind.knows_that("light") and one.mind.sure_of(Mind.IT) > 0.35:
		one.set_light(wants != Wants.HIDE or one is Officer and one.is_schooled())
	elif one is Officer and one.is_schooled() and wants != Wants.HIDE: # on the way home as well
		one.set_light(dark and one.place != Building.place(home))
	else:
		one.set_light(dark and not wants in [Wants.HIDE, Wants.REST] and (one.data.careful < 0.7 or wants in [Wants.LOOT, Wants.FIGHT]))
	var out := dark and not wants in [Wants.HIDE, Wants.REST]
	_game.glowsticks.mind(one, out and (one.gun_light_on if one is Officer else not one.data.light and one.data.careful < 0.7))


# --- what matters most ---------------------------------------------------------------------------------------------------

func _decide() -> void:
	var first := leader()
	_share()
	if living and _game.squad.rescue.keeps(first) or _game.alife.custody.keeps(first) or _game.alife.holding.has(first): # the soldiers or the police look after them
		return
	if first is Civilian and not _game.alife.stops.holds(first) and _game.alife.madness.decide(self, first): # nothing else counts for them
		return
	var foe := _enemy_in_sight()
	if foe:
		_foe = Alife.id_of(foe)
		_unseen = 0.0
		_chased = 0.0
		var stays: bool = living is Duty and (living as Duty).stands_by(foe)
		if wants == Wants.FLEE and not stays:
			return
		if stays or _dares(foe):
			if wants != Wants.FIGHT:
				want(Wants.FIGHT)
				_dead = 0
				first.say(_battle_cry(foe) if not first is Officer else PoliceTalk.battle_cry(foe), "fight", 0.2)
		else:
			_run_from(foe)
		return
	if _game.alife.stops.holds(first):
		return
	_mind_guest()
	if living is Duty and not wants in [Wants.FIGHT, Wants.FLEE]:
		(living as Duty).sees_colleague()
	if living is Duty:
		(living as Duty).looks_at_strangers()
	if not wants in [Wants.FIGHT, Wants.FLEE] and _game.alife.grille_watch.holds(first): # guns up, and nobody runs or hides
		if wants != Wants.REST:
			want(Wants.REST)
		return
	if living is Duty and wants != Wants.FIGHT and (living as Duty).minds_the_fallen():
		return
	match wants:
		Wants.FIGHT:
			_unseen += THINKS * float(not _chases)
			_chases = false
			if _unseen > (LOSES if not living or first.can_shoot() else KNIFE_LOSES):
				_fight_is_over()
			return
		Wants.FLEE:
			_unseen += THINKS
			if _unseen > SAFE_AFTER or goal and first.place == goal[0] and absf(first.x - goal[1]) < 30.0 and _unseen > 3.0:
				want(Wants.REST if first.stands_tall() else Wants.HIDE)
				_until = HIDES * lerpf(0.5, 1.4, first.data.careful)
			return
		Wants.HIDE:
			if _for < _until:
				return
			_leave_bad_home()
			want(Wants.REST)
	if _game.alife.orders.is_at_work(first): # the survivor sent them
		_game.alife.orders.decide(first)
		return
	if _game.alife.partners.has(first): # nothing else counts as long as nothing is after them
		if wants != Wants.REST:
			want(Wants.REST)
		return
	if home == "" and wants != Wants.LOOT and living == null: # the others go and see it first, see DeedsOfHome.Scout
		_look_for_home()
	if living is Duty and (living as Duty).drops_it_for_somebody() or living and not living is Duty and living.goes_to_the_hurt():
		return
	var news := _something_new() if not first.stays_inside() else {}
	if news and news.who != Mind.IT and wants == Wants.DO and living and living.job and Deeds.of(living.job.deed).after_somebody:
		news = {}
	if news:
		_looked[news.who] = news.at
		if news.who == Mind.IT and not _dares(_game.mimic):
			first.say((FamilyTalk.STANDS_TALL if first.stands_tall() else ["Shh. It's out there.", "Quiet. Nobody moves.", "Not a sound."]).pick_random(), "hides", 0.5)
			want(Wants.REST if first.stands_tall() else Wants.HIDE)
			_until = HIDES * 0.5
			return
		if wants != Wants.LOOK and not first.mind.tracks.has_just_said(news.at): # else they have just said whose it is
			first.say(["What was that?", "Somebody's there. Come on.", "I want to see what that was."].pick_random() if news.how != "found" else "Look at this. This is fresh.", "look", 0.2)
		want(Wants.LOOK, [news.place, news.x])
		return
	if wants in [Wants.REST] and _for < _until and not _is_hungry(STARVES):
		return
	if wants == Wants.DO and living.is_busy():
		return
	if not goal.is_empty() and _for < TIRES and wants != Wants.DO and not (wants == Wants.REST and living and living.prowls()): # most stay at home for that long
		return
	_choose()


## What one of them sees, those beside them know at once.
func _share() -> void:
	for one: Folk in fit():
		for other: Folk in fit():
			if one != other and one.place == other.place and absf(one.x - other.x) < 500.0:
				one.mind._tell(other.mind)


## The nearest enemy that any of them has before their eyes, or null.
func _enemy_in_sight() -> Object:
	var best: Object
	var least := INF
	for one: Folk in fit():
		for who: String in one.mind.senses.knows:
			if not one.mind.senses.has(who):
				continue
			var other := _game.alife.who_is(who)
			if other == null or not _is_foe(one, other):
				continue
			var far := absf(Alife.x_of(other) - one.x)
			if far < least:
				least = far
				best = other
	return best


func _is_foe(one: Folk, other: Object) -> bool:
	if _spares and other is Civilian and other.id_of() == _spares and other.in_hand == "":
		return false
	if other is Soldier and (other.does in [Soldier.Does.DOWN, Soldier.Does.DEAD, Soldier.Does.FALLS] or not other.is_out()):
		return false
	if other is Mimic and other.state == Mimic.State.AWAY or other is Survivor and _game._dying:
		return false
	if other is Mimic and one.mind.can_let_it_pass() and absf(other.x - one.x) > STAYS_CLEAR:
		return false
	if living and living.is_guest() and living.is_at_home() and (other is Survivor or other is Officer) and not ATTACKS.any(func(what: String) -> bool: return one.mind.opinions.sum_of(Alife.id_of(other), what) < 0.0):
		return false
	return _game.alife.is_hostile(one, other)


## Guests of the police put up with everybody there who has done none of these.
const ATTACKS := ["shot", "killed", "pulled_knife", "robbed"]
## Nearer than this nobody trusts it, however much it has eaten.
const STAYS_CLEAR := 150.0


## How much they can do, all together.
func strength() -> float:
	var all := 0.0
	for one: Folk in fit():
		all += (ARMED if one.can_shoot() else (BLADE if one is Civilian and one.has_blade() else UNARMED)) * (0.4 + 0.6 * one.needs.levels.health)
	return all + (_game.alife.partners.beside(leader()) if all > 0.0 else 0.0)


## Whether they stand their ground. Without a gun nobody does, unless the other one has none either.
func _dares(foe: Object) -> bool:
	var first := leader()
	if _set_on and (foe is Folk or foe is Survivor) and Alife.id_of(foe) == _set_on and first.needs.levels.health > BACKS_OUT:
		return true
	if first is Outlaw and first.stands_against(foe):
		return true
	var armed: bool = fit().any(func(one: Folk) -> bool: return one.can_shoot() or one is Civilian and one.has_blade())
	if foe is Parasite: # too quick for a blade
		return fit().any(func(one: Folk) -> bool: return one.can_shoot())
	var theirs := UNARMED
	if foe is Mimic:
		theirs = IT_IS - (0.6 if first.mind.knows_that("light") else 0.0) - (0.5 if first.mind.knows_that("guns") else 0.0) + (0.4 if first.mind.knows_that("alone") and fit().size() < 2 else 0.0)
	elif foe is Survivor:
		theirs = ARMED if _game.pistol.is_aiming() else UNARMED
	elif foe is Soldier:
		for one: Soldier in _game.alife.everybody():
			if one.is_awake() and one.place == foe.place and one.faction == foe.faction and _stands_by(one, foe):
				theirs += A_SOLDIER if one is not Folk else (ARMED if one.can_shoot() else (BLADE if one.in_hand else UNARMED))
	if armed and foe is Survivor and first is Civilian and first.is_robber() and first.needs.levels.health > BACKS_OUT: # not by whom they live off
		return true
	if not armed:
		return theirs <= UNARMED and strength() > theirs and first.mind.nerve() > 0.6
	return strength() >= theirs * lerpf(1.5, 0.35, first.mind.nerve())


## Residents are no group: only whoever goes about with somebody stands by them.
func _stands_by(one: Soldier, foe: Object) -> bool:
	return one == foe or not (one is Folk and foe is Folk) or one.faction != "survivors" or _game.alife.band_of(one) == _game.alife.band_of(foe)


func _battle_cry(foe: Object) -> String:
	if foe is Parasite:
		return ["It's on the floor! Shoot it!", "Shoot that thing before it jumps!", "There! It's fast!"].pick_random()
	if foe is Mimic:
		return ["There! Shoot it!", "It's here! Light on it!" if leader().mind.knows_that("light") else "What is that? Shoot!"].pick_random()
	if leader() is Outlaw:
		return (OutlawTalk.SOLDIERS if Outlaw.is_soldier(foe, _game) else OutlawTalk.OFFICERS if foe is Officer else OutlawTalk.ANYBODY if leader().trusts_nobody(foe) else OutlawTalk.REFUSED).pick_random()
	if leader() is Civilian and foe is Civilian:
		return ["Come here!", "You're not leaving!", "Now it's you or me!"].pick_random()
	return ["There they are!", "You picked the wrong floor.", "Don't let them through!"].pick_random()


## The newest and surest thing they have not gone to see yet, or {}.
func _something_new() -> Dictionary:
	var first := leader()
	if living and living.is_indoors() or living is Duty and (living as Duty).keeps_in(): # whatever that was, they do not go and find out
		return {}
	if wants == Wants.LOOK and _for < 6.0 or living and living.is_shut_in(): # nobody takes boards down to go and look
		return {}
	for one: Dictionary in first.mind.news():
		if wants == Wants.DO and living.job.has("who") and one.who != Mind.IT: # they are after somebody
			continue
		if living is Duty and (living as Duty).passes_over(one):
			continue
		if one.who == Alife.SOMEBODY and one.how != "found" and not first.mind.senses.knows[one.who].get("is_alarm", false) and first.mind.work.explains(one.place, one.x, one.at): # that is only somebody at work
			continue
		if one.sure < lerpf(0.5, WORTH_A_LOOK, first.data.curious) or one.how == "saw" and not one.who == Mind.IT or one.at <= _looked.get(one.who, -INF) + 0.01:
			continue
		var is_bad: bool = one.who in [Mind.IT, Alife.SHOTS] or not one.who in [Alife.SOMEBODY, "player"]
		if one.who not in [Mind.IT, Alife.SHOTS, Alife.SOMEBODY] and not _hates(one.who) and not _wonders(one):
			continue
		if absi(_game.building.floor_of(one.place) - _game.building.floor_of(first.place)) > (1 if does == "hunts" else 0) or Building.is_duct(one.place) or Building.is_outside(one.place):
			continue
		if is_bad and one.who == Alife.SHOTS and first.mind.nerve() < 0.5:
			continue
		if _is_theirs(one.place) or not _can_reach(one.place, one.x):
			continue
		return one
	return {}


## Fresh traces of somebody they know: they go after them if it is blood of a friend, see WhoseTracks, or if they are curious. Nobody runs after people they can't stand.
func _wonders(news: Dictionary) -> bool:
	if news.how != "found":
		return false
	var thinks := leader().mind.opinions.of(news.who)
	return leader().mind.tracks.is_friend(news.who) or thinks > Opinions.DISLIKES and leader().data.curious >= WhoseTracks.CURIOUS


func _hates(who: String) -> bool:
	var other := _game.alife.who_is(who)
	return other != null and _game.alife.is_hostile(leader(), other)


## The survivor's own flat is left alone, and nobody can walk in there anyway.
static func _is_theirs(path: String) -> bool:
	return Building.home_of(Building.short(path)) == Flats.HOME


## Nobody wants anything where they were told to stay away from.
func _can_reach(where: String, at_x: float, dares := false) -> bool:
	return not leader().mind.keep_out.bars(where, dares) and is_way_to(where, at_x)


func is_way_to(where: String, at_x: float) -> bool:
	var first := leader()
	var is_straight := where == first.place and Walking.shut_between(_game, where, first.x, at_x, first) == null
	if is_straight and _game.dangers.costs(first, where, first.x, at_x) == 0.0:
		return true
	var way := Walking.find(_game, first.place, first.x, where, at_x, keys(), {}, first)
	return (is_straight or not way.is_empty()) and not _game.dangers.refuses(first, where, way, at_x)


func _is_hungry(least: float) -> bool:
	return members.any(func(one: Folk) -> bool: return one.is_out() and one.needs.levels.food < least and one.kit.rations <= 0)


# --- what they are here for ---------------------------------------------------------------------------------------------

func _choose() -> void:
	if living:
		living.choose()
		return
	var first := leader()
	if Person.is_in(first.schedule[0], _game.clock.hour) and home:
		_go_home()
		return
	var next := does
	if _is_hungry(HUNGRY):
		next = "loots"
	elif wants != Wants.REST and randf() < 0.5 and home: # home again in between
		next = "holds"
	match next:
		"roams":
			var to := first.mind.stalest(_halls_around(1))
			if to and _can_reach(to, _middle(to)):
				want(Wants.ROAM, [to, _middle(to)])
				return
		"loots":
			var to := first.mind.stalest(_unsearched_around(1))
			if to:
				want(Wants.LOOT, [to, _middle(to)])
				return
		"hunts":
			for one: Dictionary in first.mind.news():
				if one.who != Mind.IT and one.sure > 0.08 and _hates(one.who) and not _is_theirs(one.place) and one.at > _looked.get(one.who, -INF) + 0.01:
					_looked[one.who] = one.at
					want(Wants.HUNT, [one.place, one.x])
					return
			var to := first.mind.stalest(_halls_around(2))
			if to and _can_reach(to, _middle(to)):
				want(Wants.HUNT, [to, _middle(to)])
				return
	_go_home()


func _go_home() -> void:
	want(Wants.REST, [Building.place(home), 0.0] if home else [])
	_until = randf_range(RESTS.x, RESTS.y) * (1.0 if does != "holds" else 4.0)


func _middle(where: String) -> float:
	return _game.building.width(where) * randf_range(0.3, 0.7)


func _floors_around(far: int) -> Array:
	var from := _game.building.floor_of(Building.place(home) if home else place())
	if living is Duty and (living as Duty).is_cut_off():
		return [from]
	return Building.HALLS.keys().filter(func(number: int) -> bool: return absi(number - from) <= far)


func _halls_around(far: int) -> Array:
	var all := []
	for number: int in _floors_around(far):
		all.append_array(Building.HALLS[number].map(func(hall: String) -> String: return Building.place(hall)))
	return all


## Flats that they have not searched lately and in which, as far as they know, nobody lives whom they like. Whether they are
## locked shows once they stand before the door.
func _flats_around(far: int) -> Array:
	var now := _game.traces.now()
	var floors := _floors_around(far)
	return Building.ROOMS.keys().filter(func(room: String) -> bool:
		var path := Building.place(room)
		if room == home or _is_theirs(path) or not Flats.exists(Building.place(room)) or not _game.building.floor_of(path) in floors or now - _looked.get("empty " + path, -INF) < EMPTY_FOR or now - _looked.get(path, -INF) < 12.0:
			return false
		return (not lived_in(path) or _is_free_to_take(path)) and not (living and leader() and _game.alife.bases.is_off_limits(living, leader(), path))).map(func(room: String) -> String: return Building.place(room))


## The same without those that their leader knows to be searched.
func _unsearched_around(far: int) -> Array:
	return _flats_around(far).filter(func(path: String) -> bool: return not leader().mind.searched.knows(path))


## All of them who are in there have seen that nothing is left.
func has_searched(path: String) -> void:
	for one: Folk in members:
		if one.is_out() and one.place == path:
			one.mind.searched.did(path)


# --- who lives where ----------------------------------------------------------------------------------------------------

## Whether somebody else lives there, as far as they know. Neighbours on one floor knew each other before all this, friends say
## where they live, and everything else they find out by going in, or by listening at a door.
func lived_in(path: String) -> bool:
	return _lives.get(path, members.any(func(one: Folk) -> bool: return Building.home_of(Building.short(path)) in one.memory.get("homes", {}).values()))


## They would take what is in there although somebody lives there.
func _is_free_to_take(path: String) -> bool:
	var holder := _others_in(path)
	return holder == null or leader() != null and holder.leader() != null and _game.alife.is_hostile(leader(), holder.leader())


## They stand in it and see whether anybody lives there.
func _mind_homes() -> void:
	if leader() == null:
		return
	if _lives.is_empty():
		var number := _game.building.floor_of(Building.place(home) if home else place())
		for room: String in Building.ROOMS:
			var path := Building.place(room)
			if Building.is_apartment(room) and _game.building.floor_of(path) == number:
				_lives[path] = _others_in(path) != null
		_settled = home
	var here := place()
	if not Building.is_apartment(Building.short(here)):
		return
	var other := _others_in(here)
	_lives[here] = other != null
	if home == "" or here != Building.place(home) or _settled == home:
		return
	if other == null or _is_free_to_take(here) or living is Duty or other.living is Duty or _game.alife.custody.has(leader()) or _game.alife.partners.has(leader()):
		_settled = home
		return
	home = "" # those who were there first keep it
	leader().say(["Oh. I'm sorry. I thought it was empty.", "Somebody lives here. All right. I'm going."].pick_random(), "scouts", 0.0)


## Whoever lives there besides them, or null.
func _others_in(path: String) -> Band:
	var room := Building.home_of(Building.short(path))
	for band in _game.alife.bands:
		if band != self and band.is_alive() and not (members and VanceFamily.is_one(members[0].data) and VanceFamily.is_one(band.members[0].data)) and (band.home == room or band.living and room in band.living.also) and not (band.living and Living.WAYS[band.living.way].get("guest", false)):
			return band
	return null


## With an ear on the door, before anybody kicks it in: whoever moves about in there is heard.
func hears_somebody_behind(room: String) -> bool:
	var path := Building.place(room)
	if not _game.alife.alive().any(func(one: Folk) -> bool: return one.place == path and one.is_awake() and not one in members):
		return false
	_lives[path] = true
	return not _is_free_to_take(path)


## Somewhere with a door that they can shut, on this floor if there is one.
func _look_for_home() -> void:
	if living is Duty: # they were posted there, whatever happened
		home = _game.alife.ascent.home()
		return
	var first := leader()
	var rooms := Building.ROOMS.keys().filter(func(room: String) -> bool:
		var path := Building.place(room)
		return not _is_theirs(path) and not first.mind.keep_out.bars(path) and not Civilians.stays_empty(room) and Flats.exists(Building.place(room)) and absi(_game.building.floor_of(path) - _game.building.floor_of(first.place)) <= 1 and not lived_in(path) and first.mind.fears(path) < 0.3 and _looked.get("home " + room, -INF) < _game.traces.now() - 6.0)
	rooms.sort_custom(func(a: String, b: String) -> bool: return _far_to(a) < _far_to(b))
	for room: String in rooms.slice(0, 4):
		_looked["home " + room] = _game.traces.now()
		if _can_reach(Building.place(room), _middle(Building.place(room))):
			home = room
			first.say("This will do. Nobody lives here any more.", "home", 1.0)
			return


func _far_to(room: String) -> float:
	return 5000.0 * absi(_game.building.floor_of(Building.place(room)) - _game.building.floor_of(place())) + (0.0 if Building.place(Building.ROOMS[room][1]) == place() else 1500.0)


## It came to them there, or somebody died: they will not sleep there again.
func _leave_bad_home() -> void:
	if living and living.is_guest(): # nowhere is safer
		return
	if home and leader().mind.fears(Building.place(home)) > TOO_BAD:
		if living and living.must_go:
			return
		leader().say("We can't stay here. Not after that.", "leaves", 1.0)
		if living: # not before they have seen something better
			living.must_go = true
			living.next_home = ""
		else:
			home = ""


# --- going there ----------------------------------------------------------------------------------------------------------

## Somebody goes the same way right where they walk.
func _walks_inside(one: Folk) -> bool:
	for other: Folk in _game.alife.people:
		if other == one: # whoever comes first in the list goes on as before
			return false
		if other.place == one.place and other.does == Soldier.Does.WALKS and other.facing == one.facing and absf(other.x - one.x) < TOO_CLOSE and other.is_out():
			return true
	return false


## One step on the way. True once there, or when there is no way: then `goal` is given up by whoever leads.
func travel(one: Folk, to: String, to_x: float, speed: float, delta: float, quietly := false, avoids := {}) -> bool:
	if living and living.has_to_unboard(one, to, delta):
		return false
	if not wants in [Wants.FIGHT, Wants.FLEE] and _walks_inside(one):
		speed *= FALLS_BACK
	var is_straight := one.place == to and Walking.shut_between(_game, to, one.x, to_x, one) == null
	if is_straight and _game.dangers.costs(one, to, one.x, to_x) == 0.0:
		return one.go(_game.place_called(to).to_stand(to_x), speed, delta, quietly)
	avoids = avoids.merged(one.mind.keep_out.avoids())
	if one.mind.keep_out.chokes_in(one.place):
		speed = maxf(speed, Person.HURRIES)
	var way: Dictionary = _ways.get(one, {})
	if way.get("to", "") != to or way.list.is_empty() or way.at != one.place:
		var list := Walking.find(_game, one.place, one.x, to, to_x, keys() + _game.alife.following.opens(one), avoids, one)
		var stays := not wants in [Wants.FIGHT, Wants.FLEE] and _game.dangers.refuses(one, to, list, to_x)
		if list.is_empty() and is_straight and not stays:
			return one.go(to_x, speed, delta, quietly)
		if list.is_empty() or stays:
			if one.does == Soldier.Does.WALKS:
				one.start(Soldier.Does.STANDS)
			return true
		way = {to = to, list = list, at = one.place}
		_ways[one] = way
	var next: Array = way.list[0]
	var level := _game.place_called(one.place)
	if Walking.shut_between(_game, one.place, one.x, next[1], one) != null: # they did not know that
		_ways.erase(one)
		return Walking.find(_game, one.place, one.x, to, to_x, keys() + _game.alife.following.opens(one), avoids, one).is_empty()
	if one.go(clampf(next[1], level.walk_from, level.walk_to), speed, delta, quietly):
		if next[3] == Building.Way.DOOR:
			_game.sounds.play_from(one.place, _game.building.door_sound(one.place, next[0]), _game, one.x, 0.4)
			_game.alife.noise(one.place, one.x, 0.35, one, false, "door")
		_game.place_called(next[0])
		one.enter(next[0], next[2])
		way.list.pop_front()
		way.at = one.place
	return false


## Roaming, searching, hunting, looking: there, a moment of work, and on.
func _go(one: Folk, delta: float) -> void:
	if goal.is_empty():
		one.start(Soldier.Does.STANDS)
		return
	var first := one == leader()
	var speed := Person.HURRIES if wants == Wants.HUNT else Person.WALKS
	var quietly: bool = one.data.careful > 0.6 or one.mind.knows_that("noise") or wants == Wants.LOOK
	var behind := BESIDE * maxi(0, fit().find(one))
	var level_wide := _game.building.width(goal[0])
	var to_x := clampf(goal[1] - behind * signf(goal[1] - one.x if one.place == goal[0] else 1.0), 40.0, level_wide - 40.0) if not first else clampf(goal[1], 40.0, level_wide - 40.0)
	if first and living is Duty and (living as Duty).waits_for_others(delta):
		one.start(Soldier.Does.LISTENS if one.does != Soldier.Does.LISTENS else one.does)
		return
	if _stands_at_door(one):
		if first:
			_at_the_door(one, delta)
		else:
			one.start(Soldier.Does.STANDS)
		return
	var done := travel(one, goal[0], to_x, speed, delta, quietly)
	if not done:
		return
	if one.place != goal[0] or _game.dangers.costs(one, one.place, one.x, to_x) > 0.0:
		if first and not _goes_to_door(one, delta):
			_give_up()
		return
	if first:
		_there += delta
	match wants:
		Wants.LOOT:
			one.start(Soldier.Does.WORKS)
			if first and _there > SEARCHES:
				_find_food()
				_give_up()
		_:
			one.start(Soldier.Does.AIMS if one.has_gun() and wants != Wants.ROAM else Soldier.Does.STANDS)
			if first and fmod(_there, 1.6) < delta:
				one.facing = -one.facing
			if first and _there > LOOKS:
				_give_up()


func _give_up() -> void:
	if goal and not (wants == Wants.LOOK and living is Duty): # to look where a noise came from is no search
		_looked[goal[0]] = _game.traces.now()
	goal = []
	_choose()


## The door of a flat that they want into and cannot open: [hall, x], or [].
func _door() -> Array:
	var room := Building.home_of(Building.short(goal[0])) if goal else ""
	return [Building.place(Building.ROOMS[room][1]), Building.ROOMS[room][2], room] if Building.ROOMS.has(room) and not room in keys() and _game.is_locked(room) else []


func _stands_at_door(one: Folk) -> bool:
	if not wants in [Wants.LOOT, Wants.HUNT] or one.place == goal[0]:
		return false
	var door := _door()
	return not door.is_empty() and one.place == door[0] and absf(one.x - door[1]) < 60.0


## As far as the door at least. False when there is no way there either.
func _goes_to_door(one: Folk, delta: float) -> bool:
	var door := _door()
	if door.is_empty() or not wants in [Wants.LOOT, Wants.HUNT]:
		return false
	return not travel(one, door[0], door[1], Person.WALKS, delta, one.data.careful > 0.6) or one.place == door[0]


## Whoever only wants food leaves a locked door alone. Whoever is after somebody behind it kicks it in, and everybody
## hears that. Metal is left alone.
func _at_the_door(one: Folk, delta: float) -> void:
	var door := _door()
	if wants != Wants.HUNT or _game.alife.holder_of(goal[0]) == null or Building.is_metal(door[2]):
		_give_up()
		return
	one.start(Soldier.Does.LISTENS)
	if kick(one, door[2], delta):
		_for = 0.0


## One kick after the other. True once it gives in.
func kick(one: Folk, short: String, delta: float) -> bool:
	_kicks += delta
	if _kicks < KICKS:
		return false
	_kicks = 0.0
	_for = 0.0
	var room := Building.place(short)
	_game.sounds.play_from(one.place, "bang", _game, one.x, 0.9)
	_game.hint_from(one.place, one.x, KICK_LOUD)
	_game.alife.noise(one.place, one.x, KICK_LOUD, one, false, "bang")
	_game.mimic.hear_people(one.place, one.x, KICK_LOUD, one.id_of())
	_game.building.doors[room] = maxi(0, _game.building.doors[room] - 1)
	if _game.building.doors[room] > 0:
		return false
	break_in(short)
	_game.sounds.play_from(one.place, "door_breaks", _game, one.x, 1.0)
	return true


## The lock is gone for good, and so is whatever stood behind it.
func break_in(short: String) -> void:
	var room := Building.place(short)
	_game.building.doors[room] = 0
	_game.building.bolted.erase(short)
	_game.unlock_broken(room)
	var boards := _game.place_called(room).get_node_or_null("ToHallway/Barricade") as Barricade
	if boards and boards.is_up():
		boards._fall(1)
	_game.mimic._dress_doors()


func _find_food() -> void:
	var path: String = goal[0]
	_looked["empty " + path] = _game.traces.now()
	_game.alife.looted[path] = _game.traces.now()
	_mind_homes()
	if _lives.get(path, false) and not _is_free_to_take(path):
		return
	has_searched(path)
	for one: Folk in members:
		if one.is_out() and randf() < FINDS:
			one.kit.rations += randi_range(1, 2)
			one.kit.water += randi_range(0, 2)
			if one.has_gun() and randf() < 0.25:
				one.kit.magazines += 1


# --- at home ----------------------------------------------------------------------------------------------------------------

## The one in front has stopped to talk to somebody, so the others do not walk on without them.
func _waits_for_leader(one: Folk) -> bool:
	var first := leader()
	return one != first and first != null and (first.is_chatting() or first.is_talking()) and not wants in [Wants.FIGHT, Wants.FLEE, Wants.HIDE] and first.place == one.place and one.mind.senses.has(first.id_of())


func _rest(one: Folk, delta: float) -> void:
	var at := _game.alife.elbow_room.instead_of(one, rests_at(one)) if home else []
	if home and not (one.place == at[0] and absf(one.x - at[1]) < 4.0):
		if one.does in [Soldier.Does.EATS, Soldier.Does.DRINKS, Soldier.Does.SLEEPS]:
			one.start(Soldier.Does.STANDS)
		if travel(one, at[0], at[1], Person.WALKS, delta, one.mind.knows_that("noise") and not one.stands_tall()) and Building.home_of(Building.short(one.place)) != home and one == leader():
			_looked["home " + home] = _game.traces.now() # shut out
			home = ""
		return
	if one.does in [Soldier.Does.EATS, Soldier.Does.DRINKS] or one is Officer and one.fills_up():
		return
	var levels := one.needs.levels
	if levels.food < Person.EATS_BELOW and one.kit.rations > 0:
		one.start(Soldier.Does.EATS)
	elif levels.water < Person.EATS_BELOW and one.kit.water > 0:
		one.start(Soldier.Does.DRINKS)
	elif Person.is_in(one.schedule[0], _game.clock.hour) and (home or living) and not _keeps_watch(one) and one.mind.madness == "":
		if one.does != Soldier.Does.SLEEPS and living and one is Civilian and living.puts_lights_out(one):
			return
		one.start(Soldier.Does.SLEEPS)
	elif one.does != Soldier.Does.STANDS:
		one.start(Soldier.Does.STANDS)
	if _keeps_watch(one) and one.does == Soldier.Does.STANDS:
		var door: float = Building.ROOMS[home][3] if Building.ROOMS.has(home) else one.x + one.facing
		one.facing = signf(door - one.x) if absf(door - one.x) > 1.0 else one.facing


## Once they know that something is out there, one of several stays awake.
func _keeps_watch(one: Folk) -> bool:
	return fit().size() > 1 and one == fit()[int(_game.clock.hour / 3.0) % fit().size()] and (one.mind.lessons.size() > 0 or one.mind.sure_of(Mind.IT) > 0.05)


## The survivor stands in their home: they say so, a few times, and then they mean it.
func _mind_guest() -> void:
	if living and living.is_guest(): # it is not theirs, and they were wrong if they ever said so
		if _warned > 0:
			_warned = 0
			for one: Folk in members:
				one.mind.opinions.forget("intrudes", "player")
		return
	var survivor := _game.survivor
	if home in ["", Flats.HOME] or _game.shown_place() != Building.place(home) or _warn_wait > 0.0:
		return
	var sees := fit().filter(func(one: Folk) -> bool: return one.place == Building.place(home) and one.mind.senses.has("player"))
	if sees.is_empty() or _is_welcome(sees[0]) or sees[0].is_talking():
		return
	_warn_wait = WARNS_EVERY
	_warned += 1
	sees[0].look_at_survivor()
	if _warned <= WARNS:
		sees[0].say(["This is our home. Turn around.", "I said out. Now.", "Last time. Leave, or I'll make you."][_warned - 1], "warns", 0.0)
	else:
		for one: Folk in fit():
			one.mind.opinions.remember("intrudes", "player")


## Whoever they like may stay, and so may anybody whom they opened the door for.
func _is_welcome(host: Folk) -> bool:
	return host is Officer and host.mind.opinions.of("player") > Opinions.DISLIKES or _game.alife.feels(host, _game.survivor) >= Faction.FRIENDLY or host.mind.opinions.of("player") >= Opinions.LIKES or host.memory.get("guest_until", -INF) > _game.traces.now()


# --- fighting ---------------------------------------------------------------------------------------------------------------

func _fight(one: Folk, delta: float) -> void:
	var foe := _game.alife.who_is(_foe)
	if foe == null:
		return
	if one.does == Soldier.Does.SLEEPS:
		one.start(Soldier.Does.STANDS)
	var senses := one.mind.senses
	if one is Officer and foe is Mimic and one.gives_ground(delta):
		return
	if not senses.has(_foe):
		one.kneels = false
		var known := senses.last_known(_foe)
		if foe is Survivor and known and one.place == known.place and absf(one.x - known.x) < 30.0 and senses.track(_foe):
			known = senses.last_known(_foe)
		if known and one.mind.nerve() > 0.45 and not Building.is_duct(known.place) and not _is_theirs(known.place) and one.can_shoot() and not (one.place == known.place and absf(one.x - known.x) < 30.0):
			travel(one, known.place, known.x, Person.RUNS if foe is Survivor else Person.WALKS, delta)
			if foe is Survivor and _chased < Squad.CHASES:
				_chased += delta / maxi(1, fit().size())
				_chases = true
		elif one.does != Soldier.Does.RELOADS:
			one.start(Soldier.Does.AIMS if one.has_gun() else Soldier.Does.STANDS)
		return
	if one is Officer and one.throws_flash(foe):
		return
	var at := Alife.x_of(foe)
	var gap := absf(at - one.x)
	one.facing = signf(at - one.x) if at != one.x else one.facing
	if foe is Soldier and foe.does in [Soldier.Does.DOWN, Soldier.Does.FALLS]: # nobody stabs whoever lies there
		one.start(Soldier.Does.STANDS)
		return
	if one is Civilian and one.has_blade() and not one.can_shoot():
		if not one.has_drawn(foe):
			return
		if gap > Civilian.STABS_FROM:
			_knife_runs += delta
			if (foe is Civilian or foe is Survivor) and _knife_runs > lerpf(Civilian.CHASES.x, Civilian.CHASES.y, one.data.temper):
				one.start(Soldier.Does.STANDS)
				_lets_them_go(one)
				return
			one.go(at, Person.RUNS, delta)
		elif one._since_shot >= Civilian.STABS_EVERY:
			one.stab(foe)
		else:
			one.start(Soldier.Does.STANDS)
		return
	if not one.can_shoot():
		if foe is not Mimic and gap > 60.0:
			_back_away(one, delta)
		return
	if gap > SHOOTS_FROM:
		one.go(at, Person.HURRIES, delta)
		return
	if foe is Mimic and gap < TOO_NEAR - (0.0 if one.does == Soldier.Does.WALKS else STANDS_ITS_GROUND) and one._since_shot < one.burst_every and _back_away(one, delta):
		return
	if not one.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS]:
		one.start(Soldier.Does.AIMS)
	if one.does == Soldier.Does.AIMS and one._for < AIMS_FOR or not one.is_ready():
		return
	if one.fire():
		_shoot(one, foe)


## One of them has had enough of somebody, see Civilian.turn_on.
func turns_on(other: Object) -> void:
	if living:
		living.stop()
	want(Wants.FIGHT)
	_foe = Alife.id_of(other)
	_set_on = _foe
	_unseen = 0.0
	_knife_runs = 0.0
	_dead = 0


## They only wanted them gone.
func _lets_them_go(one: Folk) -> void:
	one.mind.opinions.forget("enraged", _foe)
	one.mind.opinions.forget("defied", _foe)
	one.mind.opinions.forget("cornered", _foe)
	one.say(["And stay away!", "Run! Go on, run!", "Don't come back here!"].pick_random(), "over", 0.0)
	_spares = _foe
	_foe = ""
	_go_home()


## `calmly`: how much better they aim at somebody who stands still for it.
func _shoot(one: Folk, foe: Object, calmly := 1.0) -> void:
	var gun: Dictionary = Folk.GUNS[one.data.gun]
	one.sound_shot()
	var steady: float = calmly * lerpf(0.7, 1.3, one.data.aim) * (LIT_HELPS if _game.alife.light_at(one.place, Alife.x_of(foe)) > 0.5 else 1.0) * (Squad.RUNS_AT_THEM if foe is Mimic and foe.is_charging() else 1.0)
	if one is Officer:
		steady *= lerpf(1.0, Officer.AIMS_BETTER, one.insight())
	_game.bullets.fire_at(one, one.place, one.muzzle(), foe, gun.name, gun.many, steady)
	var kind: Dictionary = Guns.ALL[one.data.gun]
	if kind.has("cycle"):
		_game.get_tree().create_timer(kind.cycle.after).timeout.connect(func() -> void:
			if is_instance_valid(one):
				_game.sounds.play_from(one.place, kind.slides, _game, one.x, 0.7))


## A step back, with the eyes still on it. False with a wall behind.
func _back_away(one: Folk, delta: float) -> bool:
	if one.room_behind() < 6.0:
		return false
	var side := one.facing
	one.go(one.x - side * 20.0, Person.HURRIES, delta)
	one.facing = side
	return true


func _fight_is_over() -> void:
	var first := leader()
	var foe := _game.alife.who_is(_foe)
	var side := Factions.side_of(foe) if foe else ""
	var where := first.place
	_game.alife.has_ended(where, self, side, _dead)
	if side == "mimics":
		first.mind.learn("guns", 0.3)
	_set_on = ""
	if first is Outlaw:
		first.lets_go_of(_foe)
	first.say((["What did I do. What did I do.", "I had to. I had to.", "Nobody saw that."] if foe is Civilian and not first.can_shoot() and not foe.is_fit() else ["They're gone. Reload.", "That was close.", "Is everybody all right?"]).pick_random(), "over", 0.1)
	# A home that was fought for goes to whoever is still there.
	var holder := _game.alife.holder_of(where)
	if (holder == null or holder != self and _game.alife.is_hostile(first, holder.leader())) and Building.is_apartment(Building.short(where)) and (home == "" or does == "hunts"):
		if holder:
			holder.home = ""
		home = Building.short(where)
	elif _drove_out and _game.alife.holder_of(Building.place(_drove_out)) == null and (home == "" or does == "hunts"): # they ran after them, and come back for it
		home = _drove_out
	_drove_out = ""
	for one: Folk in members: # those who lie there are helped up
		if one.is_out() and one.does == Soldier.Does.DOWN:
			one.comes_to = minf(one.comes_to, 8.0)
	_foe = ""
	_go_home()
	if foe is Folk and foe.dying: # away from there first, and nobody sits down beside that
		var halls := _halls_around(0).filter(func(hall: String) -> bool: return hall != where)
		if halls:
			var hall: String = halls.pick_random()
			want(Wants.ROAM, [hall, _middle(hall)])


func lost_somebody(_by: Object) -> void:
	if living:
		living.stop()
		living.enough = 0
	if not is_alive():
		home = ""


# --- a voice that calls for help ------------------------------------------------------------------------------------------------

## Somebody begs for help over there. Returns what they make of it: "falls" (they go there), "wary" (they go and look from
## afar) or "stays". It may be a person. It may be something else.
func hears_plea(where: String, x: float, by: Object = null) -> String:
	var first := leader()
	if fit().is_empty() or wants in [Wants.FIGHT, Wants.FLEE] or living and living.is_shut_in() or not _can_reach(where, x):
		return "stays"
	if by is TurnedDaughter and first is VanceMan: # they have been listening for that voice for days
		living.stop()
		first.say((FamilyTalk.HEARS_HER.pick_random() as String).format({girl = by.called.get_slice(" ", 0)}), "comes", 0.1)
		want(Wants.LOOK, [where, x])
		return "falls"
	var thinks: String = (first as Officer).judges(by, where) if first is Officer else Living.judges(first, where)
	if thinks != "stays" and first is Officer and first.walks_into(where, x):
		thinks = "stays"
	if living:
		living.stop()
	match thinks:
		"falls":
			first.say((["Hold on! I'm coming!", "Where are you? Keep talking!", "I hear you! Don't move!"] if not first is Officer else PoliceTalk.COMES).pick_random(), "comes", 0.1)
			want(Wants.LOOK, [where, x])
		"wary":
			first.say(["Who is that? Come into the light!", "Say your name first!", "Why don't you get up?"].pick_random(), "comes", 0.1)
			want(Wants.LOOK, [where, x + (300.0 if (first.x if first.place == where else _game.building.width(where)) > x else -300.0)])
		_:
			first.say(["No. No, that's not a person.", "I'm not opening. I'm not going out."].pick_random(), "hides", 0.1)
			first.mind.learn("faces", 0.1)
			if first is Officer and first.is_schooled() and home and first.place != Building.place(home): # away from it, and behind their own door
				want(Wants.REST, [Building.place(home), 0.0])
				_until = HIDES * 0.4
				return thinks
			want(Wants.REST if first.stands_tall() else Wants.HIDE)
			_until = HIDES * 0.4
	return thinks


# --- running and hiding --------------------------------------------------------------------------------------------------------

func _run_from(foe: Object) -> void:
	var first := leader()
	var where := _game.alife.place_of(foe)
	first.say((["Run!", "Go, go, go!", "Don't look at it, run!"] if foe is Mimic else ["Run! Don't let it get to your face!", "Get out! It jumps!", "Run, that thing jumps at people!"] if foe is Parasite else ["Stay away from me!", "He has a knife!" if not foe.data.woman else "She has a knife!", "Please! Don't!"] if foe is Civilian and foe.in_hand else (["Stay away from me!", "Leave me alone!"] if foe is Survivor and first is Civilian and not first is Officer else ["Too many. Go!", "Fall back!"])).pick_random(), "runs", 0.1)
	first.mind.be_scared(where, 0.3)
	var avoids := {where: 4000.0}
	var best := []
	var least := INF
	var spots := _halls_around(1)
	if home:
		spots.append(Building.place(home))
	for to: String in spots:
		if to == where:
			continue
		var list := Walking.find(_game, first.place, first.x, to, _game.building.width(to) / 2.0, keys(), avoids, first)
		if list.is_empty():
			continue
		# Not past it.
		var past: bool = first.place == where and (list[0][1] - first.x) * (Alife.x_of(foe) - first.x) > 0.0 and absf(list[0][1] - first.x) > absf(Alife.x_of(foe) - first.x)
		var cost := (6000.0 if past else 0.0) + first.mind.fears(to) * 3000.0 - 500.0 * mini(list.size(), 4) - (1500.0 if to == Building.place(home) else 0.0) + randf() * 400.0
		if cost < least:
			least = cost
			best = [to, _game.building.width(to) * randf_range(0.35, 0.65)]
	if home and where == Building.place(home) and foe is not Survivor and foe is not Parasite: # whoever runs from their home has lost it
		if foe is Folk:
			_game.alife.band_of(foe)._drove_out = home
		_looked["home " + home] = _game.traces.now()
		home = ""
		if foe is Folk:
			_game.alife.has_ended(where, _game.alife.band_of(foe), faction(), _dead)
	want(Wants.FLEE, best)
	_unseen = 0.0


## No way out: it stands between them and the door. Whoever has a gun uses it then, brave or not.
func is_cornered(one: Folk) -> bool:
	var foe := _game.alife.who_is(_foe)
	if not foe is Mimic or one is Officer or not one.can_shoot() or not one.mind.senses.has(_foe) or foe.place != one.place:
		_cornered.erase(one)
		return false
	var gap := absf(foe.x - one.x)
	if one in _cornered:
		if gap > GETS_OUT or not _leads_past(one, foe.x):
			_cornered.erase(one)
	elif gap < CORNERED and _leads_past(one, foe.x):
		if one == leader() and _for > LOOKS_FOR_WAY and goal:
			_for = 0.0
			_run_from(foe)
			return false
		_cornered.append(one)
		one.say(["Stay back! Stay back!", "No, no, no!", "Get away from me!"].pick_random(), "cornered", 0.1)
	return one in _cornered


## They hide, and it comes straight for them. Only by what they hear, and only with a gun.
func _hears_it_come(one: Folk) -> bool:
	if one is Officer or not one.can_shoot():
		return false
	var known := one.mind.senses.last_known(Mind.IT)
	if known and known.place == one.place and absf(known.x - one.x) < HEARS_IT_COME and one.mind.senses.since(Mind.IT) < 1.0:
		_points[one] = _game.traces.now() + POINTS_FOR
	return _game.traces.now() < _points.get(one, -INF)


func _leads_past(one: Folk, x: float) -> bool:
	var way: Dictionary = _ways.get(one, {})
	if goal.is_empty() or not way or not way.list or way.at != one.place:
		return goal.is_empty()
	return (x - one.x) * (way.list[0][1] - one.x) > 0.0 and absf(way.list[0][1] - one.x) > absf(x - one.x)


func _flee(one: Folk, delta: float) -> void:
	one.kneels = false
	if is_cornered(one):
		_fight(one, delta)
		return
	if goal.is_empty(): # with the back to the wall
		var foe := _game.alife.who_is(_foe)
		if foe and one.can_shoot() and one.mind.senses.has(_foe):
			_fight(one, delta)
		else:
			_hide(one, delta)
		return
	if one.place == goal[0] and absf(one.x - goal[1]) < 40.0 * maxi(1, members.find(one)) and one.does == Soldier.Does.STANDS:
		return
	if travel(one, goal[0], clampf(goal[1] + BESIDE * members.find(one), 40.0, _game.building.width(goal[0]) - 40.0), Person.RUNS, delta):
		one.start(Soldier.Does.STANDS)
		if one.place != goal[0]:
			goal = []


## Down, without a light and without a sound. Not below a hole, for those who know.
func _hide(one: Folk, delta: float) -> void:
	var level := _game.place_called(one.place)
	if absf(level.to_stand(one.x) - one.x) > 4.0: # not right at the corner
		one.kneels = false
		one.go(level.to_stand(one.x), Person.WALKS, delta, true)
		return
	if one.mind.knows_that("holes"):
		for sign: Dictionary in _game.alife.signs_in(one.place):
			if sign.kind in ["vent", "hatch"] and absf(sign.x - one.x) < 130.0:
				var side := signf(one.x - sign.x) if one.x != sign.x else 1.0
				var to := level.to_stand(sign.x + side * 150.0)
				if absf(to - one.x) > 5.0:
					one.kneels = false
					one.go(to, Person.WALKS, delta, true)
					return
	if one is Officer and one.covers_door():
		return
	if _hears_it_come(one):
		var known := one.mind.senses.last_known(Mind.IT)
		one.kneels = false
		one.facing = signf(known.x - one.x) if known and known.x != one.x else one.facing
		one.start(Soldier.Does.AIMS)
		return
	if one.does != Soldier.Does.LISTENS:
		one.start(Soldier.Does.LISTENS)
	one.kneels = true


# --- hours at once ------------------------------------------------------------------------------------------------------------

## Half an hour of all that at a time, while nobody could see it.
func skip(hours: float, hour: float) -> void:
	for one in members:
		if one.place == "" and one.does == Soldier.Does.ABOARD and _game.traces.now() >= one.comes_at:
			_game.alife._comes(one)
	if not is_alive():
		return
	if living:
		living.skip(hours, hour)
		return
	var first := leader()
	var asleep: bool = Person.is_in(first.schedule[0], hour) and home != ""
	if home == "":
		_look_for_home()
	want(Wants.REST)
	var to := Building.place(home) if home else place()
	if not asleep and (does != "holds" or _is_hungry(HUNGRY)) and randf() < 0.6:
		var places := _halls_around(1) if does in ["roams", "hunts"] and not _is_hungry(HUNGRY) else _unsearched_around(1).filter(func(path: String) -> bool: return not _game.is_locked(Building.short(path)))
		var there := first.mind.stalest(places)
		if there and _can_reach(there, _middle(there)):
			to = there
			wants = Wants.LOOT if not _game.building.is_hall(there) else Wants.ROAM
			goal = [there, _middle(there)]
			if wants == Wants.LOOT:
				_find_food()
	for one in members:
		if not one.is_out():
			continue
		if one.dying: # they stay where they are
			one.pass_time(hours)
			continue
		if not one.is_shown():
			var at := rests_at(one) if home and to == Building.place(home) else [to, INF]
			_game.place_called(at[0])
			one.enter(at[0], at[1] if at[1] < INF else clampf(_middle(to), 60.0, _game.building.width(to) - 60.0))
		if one.does == Soldier.Does.DOWN:
			one.comes_to = 0.1
			one.needs.levels.health = maxf(one.needs.levels.health, 0.35)
		one.does = Soldier.Does.SLEEPS if asleep else Soldier.Does.STANDS
		one.mind.been[to] = _game.traces.now()
		one.pass_time(hours)
		one.have_meals()
	want(Wants.REST)


## Two bands met where nobody saw it. Shots, somebody falls, and one side runs.
func shoot_it_out(other: Band) -> void:
	var where := place()
	var ours := strength() * randf_range(0.5, 1.5)
	var theirs := other.strength() * randf_range(0.5, 1.5)
	var won := self if ours >= theirs else other
	var lost := other if won == self else self
	var dead := 0
	var by := won.leader()
	for one: Folk in lost.members.duplicate():
		if one.is_out() and by.has_gun() and randf() < 0.45:
			_game.alife.lose(one, by)
			dead += 1
		elif one.is_fit() and not by.has_gun() and by is Civilian and by.has_blade() and randf() < STABBED:
			_leaves_bleeding(one, by, where)
	for one: Folk in won.members:
		if one.is_out() and lost.fit().any(func(who: Folk) -> bool: return who.can_shoot()) and randf() < 0.4:
			_game.event_log.hurt(one, "shot", lost.leader())
			var takes := randf_range(0.2, 0.5)
			one.needs.levels.health = maxf(0.15, one.needs.levels.health - takes)
			one.needs.wound(takes)
	if (won.members + lost.members).any(func(one: Folk) -> bool: return one.has_gun()):
		for i in randi_range(4, 12):
			_game.bullets.scars.hit_wall(where, Vector2(_middle(where), randf_range(160.0, 250.0)))
		_game.bullets.scars.casing(where, _middle(where), 1.0, randi_range(4, 10))
	for one: Folk in won.members + lost.members:
		if one.is_out():
			one.mind.be_scared(where, 0.4)
	if lost.home and Building.place(lost.home) == where:
		if won.home == "" or won.does == "hunts":
			won.home = lost.home
		lost.home = ""
	if lost.is_alive():
		var halls := lost._halls_around(1).filter(func(hall: String) -> bool: return hall != where)
		for one: Folk in lost.members:
			if one.is_out() and one.dying == null:
				one.enter(halls[0] if halls else where, 300.0)
	_game.alife.has_ended(where, won, lost.faction(), dead)
	_game.event_log.fought_unseen(where, won.faction(), lost.faction(), dead)


## The knife stays there, as in _let_go of Civilian.
func _leaves_bleeding(one: Folk, by: Civilian, where: String) -> void:
	_game.event_log.hurt(one, "stabbed", by)
	var blade := by.blade()
	by.loses(blade)
	one.lie_bleeding(clampf(_middle(where) + randf_range(-160.0, 160.0), 70.0, _game.building.width(where) - 70.0))
	Stash.drop(_game.place_called(where), Item.new(blade), one.x + 30.0)
	one.mind.opinions.remember("shot", by.id_of())


## It came by while nobody watched.
func is_found_by_it() -> void:
	var one: Folk = members.filter(func(who: Folk) -> bool: return who.is_out()).pick_random()
	_game.event_log.hurt(one, "mimic", _game.mimic)
	one.mind.senses.be_told(Mind.IT, one.place, one.x, 1.0)
	one.mind.learn("holes", 0.3)
	one.mind.met_it = _game.traces.now()
	one.mind.be_scared(one.place, 0.6)
	one.memory.found_by_it = true
	if one.dying or randf() < 0.45 / (0.5 + strength()) * (1.0 - Alife.KNOWING_HELPS * one.mind.insight()):
		_game.alife.lose(one, null)
		_game.traces.add_strange(place() if is_alive() else one.place, one.x + 30.0, "ooze", 1.0, 0.0, 0.0, Mind.IT)
	else:
		one.needs.levels.health = maxf(0.2, one.needs.levels.health - 0.3)
		one.needs.wound(0.3)
		one.memory.erase("found_by_it")
		one.mind.learn("guns" if one.has_gun() else "noise", 0.4)
	if is_alive():
		_leave_bad_home()


## The same with one of the Mimic's own, which nobody could tell from a neighbour.
func is_found_by_convert(it: Convert) -> void:
	var one: Folk = members.filter(func(who: Folk) -> bool: return who.is_out()).pick_random()
	one.mind.be_scared(one.place, 0.6)
	if randf() < (0.75 - (0.4 if one.mind.knows_that("faces") else 0.0)) / (0.6 + strength()):
		_game.alife.lose(one, it)
		it.own.has_killed(one)
		it.own.pass_hours()
	else:
		one.mind.learn("faces", 1.0)
		one.mind.remember_face(it.id_of())
	if is_alive():
		_leave_bad_home()


# --- keeping it ------------------------------------------------------------------------------------------------------------------

func words() -> String:
	if living:
		return "%s (%s): %s, %s, home %s" % [id, faction(), Wants.keys()[wants].to_lower(), living.words(), home if home else "none"]
	return "%s (%s, %s): %s%s, home %s" % [id, faction(), does, Wants.keys()[wants].to_lower(), " to " + Building.short(goal[0]) if goal else "", home if home else "none"]


func to_save() -> Dictionary:
	return {id = id, order = members.map(func(one: Folk) -> String: return one.id_of()), home = home, looked = _looked.duplicate(), lives = _lives.duplicate(), settled = _settled, warned = _warned, living = living.to_save() if living else {}}


func from_save(kept: Dictionary) -> void:
	var order: Array = kept.get("order", []) # the first one leads
	if order:
		members.sort_custom(func(a: Folk, b: Folk) -> bool: return order.find(a.id_of()) < order.find(b.id_of()))
	home = kept.get("home", home)
	if home and not Flats.exists(Building.place(home)):
		home = ""
	_looked = kept.get("looked", {}).duplicate()
	_lives = kept.get("lives", {}).duplicate()
	_settled = kept.get("settled", home)
	_warned = kept.get("warned", 0)
	if living and kept.get("living", {}):
		living.from_save(kept.living)
	want(Wants.REST)
