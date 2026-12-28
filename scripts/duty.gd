class_name Duty
extends Living
## How officers get through a day: like everybody else, by doing the most useful thing next, but for the whole floor and not only
## for themselves. They know which halls of it are dark once they have been there, and they share one locker.

## How many floors above and below the checkpoint they look after.
const REACH := 3
## And how many they search for supplies.
const SEARCHES := 2
## Hours until they look again at a switch that they could not repair.
const LOOKS_AGAIN := 30.0
## And until they go and look at the generator again, when it is dark although they took it to run.
const DOUBTS := 5.0
## How often in an hour a call for help reaches them while nobody could see it, for each convert on their floors.
const HEARS_UNSEEN := 0.015
const SPARE_MEALS := 2
## Until the end of this day they stay together on their own floor: the generator and the furniture on the stairs take all of them,
## and nobody goes out for anything else.
const STAYS_TOGETHER := 1
## Hours in which they still turn round for somebody they have walked past.
const JUST_SEEN := 0.06
## Seconds for a door on their own floor. The super left them his keys when they took it over, so nobody hears that.
const UNLOCKS_FOR := 3.5
## What whoever leads carries for all of them, and how many meals and bottles each of the others keeps.
const PARTS := ["flare", "spark_plug", "repaired_plug", "makeshift_plug", "broken_plug", "scrap_metal", "electric_scrap", "lockpick", UvLamps.ITEM, WatchGear.CAMERA, WatchGear.SENSOR]
const KEEPS_EACH := 2
## What one of them may do alone outside of the checkpoint: bring people in who are on their way already, and see to their own floor.
const ALONE := ["escort", "take_tag", "report", "catch_up", "guard_flight", "assist", "await", "go_home", "guard_stairs", "walk_floor"]
## What they stop doing then.
const ERRANDS := ["check_family", "collect", "knock", "check_doors", "sound_off", "roam", "secure"]
## How far apart they walk at the most, once they know why, and seconds until the first of them goes on without the others.
const STRAYS := 420.0
const WAITS := 25.0
## Hours until they look into the same eyes again.
const LOOKS_INTO_AGAIN := 6.0
## And until they greet a survivor from the police again.
const GREETS_AGAIN := 8.0

## Halls of their floor without light: {hall: {why, at}}. `why` is "dark", "broken", "wire", "dead" or "mains".
var dark := {}
## Halls of their floor that have power where they saw lamps that are off, see DeedsOfLamps.LightTheBase.
var unlit := {}
## They need a plug for it, or what makes one, and there is still somewhere to look.
var looks_for_plug := false
var _knows_floor := false
var _waited := 0.0
## What each of them does right now at the furniture on the stairs, see DeedsOfPolice.ClearPost.
var at_furniture := {}
## Hours that pass at once.
var skips := 0.0
var _looked_into := {}


func _init(of_game: Game, whose: Band, how: String) -> void:
	super(of_game, whose, how)


func post_floor() -> int:
	return game.building.floor_of(home_path()) if band.home else game.building.floor_of(band.place())


func halls() -> Array:
	return Building.HALLS.get(post_floor(), []).map(func(hall: String) -> String: return Building.place(hall))


## Nobody gets from their floor to another one, as long as the furniture is on the stairs. They put it there, so they know.
func is_cut_off() -> bool:
	return game.building.post_shut and post_floor() == Police.FLOOR


## Somebody is on the way to them. Until those are here they patrol and hold their own floor, and nobody goes to another one.
func holds_floor() -> bool:
	return post_floor() == Police.FLOOR and game.alife.police_radio.are_coming()


func is_in_reach(place: String) -> bool:
	if holds_floor() and game.building.floor_of(place) != post_floor():
		return false
	if is_cut_off() and game.building.floor_of(place) != post_floor():
		return false
	return absi(game.building.floor_of(place) - post_floor()) <= REACH and not Building.is_duct(place) and not Building.is_outside(place) and not band._is_theirs(place)


## They keep nobody waiting, they do not rob, and they do not give up on the floor.
func _think_over(_one: Civilian) -> void:
	pass


## On the way up, whoever knows enough goes out for the way itself and for what they have to eat, and for nothing else.
func keeps_in() -> bool:
	var first := band.leader() as Officer
	return first != null and first.is_schooled() and game.alife.ascent.has_begun() and not game.alife.ascent.has_joined


func deeds() -> Array:
	if not keeps_in():
		return super()
	return super().filter(func(id: String) -> bool: return not id in ERRANDS and (id != "supply" or not content() or needs_part()))


## Nobody goes out alone, not even for the furniture. Who has nothing left to eat or to drink does.
func can_go(one: Civilian, a_job: Dictionary, deed: Deed) -> bool:
	if _is_taken(one, a_job, Deeds.ALL.find_key(deed)):
		return false
	if holds_floor() and not _is_starving(one) and game.building.floor_of(a_job.place) != post_floor():
		return false
	if a_job.place != home_path() and a_job.place != store_path() and not game.alife.partners.has(one) and not _may_go_out(one, a_job.place, Deeds.ALL.find_key(deed)):
		return false
	return super(one, a_job, deed)


## One body, one lamp and one grille are work for one of them.
func _is_taken(_one: Civilian, a_job: Dictionary, deed: Variant) -> bool:
	if not deed in ["strip_body", "bag_body", "pick_up", "secure", "weld"]:
		return false
	return game.alife.bands.any(func(other: Band) -> bool: return other != band and other.living is Duty and other.living.job.get("deed", "") == deed and other.living.job.place == a_job.place and absf(other.living.job.x - a_job.x) < 60.0)


## They tell each other over the radio which drawers are empty.
func has_searched(drawer: String) -> void:
	for other: Band in game.alife.bands:
		if other.living is Duty:
			other.living.been_through[drawer] = now()


func has_searched_all(path: String) -> void:
	super(path)
	for other: Band in game.alife.bands:
		if other.living is Duty:
			for one: Folk in other.members:
				one.mind.searched.hears(path, band.leader().id_of())


func _may_go_out(one: Civilian, to: String, deed: Variant) -> bool:
	if deed in ["bag_body", "set_uv", "set_gear", "base_light", "take_light", "tend"] and game.building.floor_of(to) == post_floor() or deed == "supply" and may_leave_post() and game.building.floor_of(to) == post_floor() or deed == "secure" and is_our_hall(to): # what keeps the rest of them alive, and it is only down the hall
		return true
	if deed == "collect" and game.building.floor_of(to) == post_floor() and (band.fit().size() > 1 or one.place == to): # nobody walks around on their floor whom they have not talked to, on the first day either
		return true
	if deed == "check_doors" and game.building.floor_of(to) == post_floor(): # with somebody beside them, on the first day too
		return band.fit().size() > 1 or _all_of_them().size() == 1
	if deed in ["wash", "toilet"] + CLEANS: # that is still at home
		return true
	if deed in ALONE or deed in ["start_engine", "clear_post"] and _all_of_them().size() == 1:
		return true
	if _is_starving(one) or home_path() == "" or game.alife.ascent.has_begun():
		return true
	if game.clock.day <= STAYS_TOGETHER and not deed in ["start_engine", "secure", "clear_post"] and not (deed == "supply" and needs_part()):
		return false
	return band.fit().size() > 1 or _all_of_them().any(func(other: Folk) -> bool: return not other in band.members and other.is_awake() and (other.place == to or other.place == one.place and other.living() is Duty and other.living().job.get("place", "") == to))


## Whoever holds the post looks through the rooms of their own floor too, once the lamps burn, and never while people sit at the
## base who cannot defend themselves.
func may_leave_post() -> bool:
	return way == "guards" and game.clock.day > STAYS_TOGETHER and engine == "runs" and has_nobody_to_guard()


func has_nobody_to_guard() -> bool:
	return not game.alife.custody.guests().any(func(one: Folk) -> bool: return one.place == home_path())


func _all_of_them() -> Array:
	return game.alife.alive().filter(func(other: Folk) -> bool: return other is Officer and other.is_fit())


## How many of them there still are, those who lie on the ground among them.
static func _up(of_band: Band) -> int:
	return of_band.members.filter(func(one: Folk) -> bool: return one.is_out() and one.does != Soldier.Does.DEAD).size()


## The box in that one is what the lamps of their base hang on.
func is_our_hall(hall: String) -> bool:
	return home_path() != "" and hall == game.building.section_of(home_path())


## Whoever leads does the work, so what the others picked up for it goes to that one as soon as they stand together.
func _hands_over(first: Civilian) -> void:
	for one: Folk in (band.fit() if first else []):
		if one == first or not one is Officer or one.place != first.place:
			continue
		for id: String in one.pack.duplicate():
			var many: int = one.pack.count(id)
			if id in PARTS or id in Civilian.FOOD and one.kit.rations > KEEPS_EACH or id == "water" and many > KEEPS_EACH or id == "medkit" and many > 1 or id.begins_with(WorkLights.THEIRS):
				one.loses(id)
				first.gets(id)


## The last one of two joins the others, so that somebody covers their back again.
func _closes_ranks() -> void:
	var first := band.leader()
	if _up(band) != 1 or game.alife.partners.has(first):
		return
	for other: Band in game.alife.bands:
		if other != band and other.living is Duty and other.home == band.home and _up(other) == 1 and not game.alife.partners.has(other.leader()):
			game.alife.company.join(first as Civilian, other.leader() as Civilian).living.live_so("patrols")
			return


func choose() -> void:
	if game.alife.partners.holds(band.leader()):
		return
	_come_back()
	_closes_ranks()
	if not band in game.alife.bands: # they go with the others from now on
		return
	_look_at_floor()
	var first := band.leader() as Civilian
	_hands_over(first)
	_shares_tools(first)
	_weigh_engine(first)
	if first and game.alife.custody.led(band): # those people come first, whatever the hour
		stop()
		var next := Deeds.of("escort").plan(self, first)
		if next:
			begin("escort", next)
			return
		game.alife.custody.drop_all(band)
	if first is Officer and first.is_schooled():
		for one: Folk in band.members: # they sleep at the same hours, and one of them stays awake
			one.schedule = first.schedule
	if first is Officer and first.is_schooled() and band.members.any(func(one: Folk) -> bool: return one.is_out() and one.does == Soldier.Does.SLEEPS): # not one of them goes out before all are up
		stop()
		_rest(0.3)
		return
	super()


## Somebody before their eyes comes before what they are at.
func drops_it_for_somebody() -> bool:
	var first := band.leader() as Civilian
	if first == null or not first.is_awake() or job.get("deed", "") in ["escort", "collect", "report", "tend", "signal", "assist", "guard_flight"] or game.alife.custody.led(band):
		return false
	for deed: String in ["report"] if keeps_in() else ["report", "collect"]:
		var next := Deeds.of(deed).plan(self, first)
		if next and (first.mind.senses.has(next.who) or now() - next.get("seen", -INF) < JUST_SEEN) and can_go(first, next, Deeds.of(deed)):
			stop()
			begin(deed, next)
			return true
	var hurt := Deeds.of("tend").plan(self, first)
	if hurt and can_go(first, hurt, Deeds.of("tend")):
		stop()
		begin("tend", hurt)
		return true
	return false


## They wait for each other: nobody who knows what it does walks ahead alone. True as long as the first of them has to.
func waits_for_others(delta: float) -> bool:
	var first := band.leader() as Officer
	if first == null or not first.is_schooled():
		return false
	var behind := band.fit().any(func(one: Folk) -> bool: return one.place != first.place or absf(one.x - first.x) > STRAYS)
	_waited = _waited + delta if behind else 0.0
	return behind and _waited < WAITS


func work(one: Civilian, delta: float) -> void:
	var first := band.leader() as Officer
	if first and first.is_schooled() and (one as Officer).fills_up():
		return
	if one == first and job and waits_for_others(delta):
		one.start(Soldier.Does.LISTENS if one.does != Soldier.Does.LISTENS else one.does)
		return
	if one != first and job.get("deed", "") == "clear_post" and job.get("there", false) and one.place == job.place:
		(Deeds.of("clear_post") as DeedsOfPolice.ClearPost).takes_part(self, one, delta)
		return
	super(one, delta)


## A survivor from the police comes in: once one of them has seen who that is, the guns go down.
func sees_colleague() -> void:
	var seen := band.fit().filter(func(one: Folk) -> bool: return one is Officer and one.is_awake() and one.mind.senses.has("player") and one.trusts_colleague() and one.is_player_police())
	if seen.is_empty():
		return
	var by := seen[0] as Officer
	if band.wants == Band.Wants.LOOK and band.goal and band.goal[0] == by.place:
		band.want(Band.Wants.REST)
	for one: Folk in band.fit():
		if one.does == Soldier.Does.AIMS and one.place == by.place:
			one.start(Soldier.Does.STANDS)
	if by.is_talking() or game.alife.greetings.waits_for_me(by) or not is_due("greets", GREETS_AGAIN):
		return
	for other: Band in game.alife.bands: # one greeting is enough
		if other.living is Duty and other.place() == by.place:
			other.living.did("greets")
	did("greets")
	by.look_at_survivor()
	by.say(PoliceTalk.by_rank(by, PoliceTalk.ONE_OF_US, PoliceTalk.BOSS_ONE_OF_US).pick_random(), "", 0.0)


## One of them lies somewhere: whoever is up goes there and stays until they can walk. Those who do not know that it comes
## back for them think only of themselves.
func minds_the_fallen() -> bool:
	var first := band.leader() as Officer
	if first == null or not first.is_schooled() or not first.can_shoot():
		return false
	for one: Folk in band.members:
		if one.is_out() and one.does == Soldier.Does.DOWN and band._can_reach(one.place, one.x):
			if band.wants != Band.Wants.LOOK or band.goal.is_empty() or band.goal[0] != one.place:
				stop()
				band.want(Band.Wants.LOOK, [one.place, one.x])
			return true
	return false


## Nobody they do not know gets near them before they have looked into both eyes, from as far as a lamp reaches. Whoever of
## them sees somebody first does it.
func looks_at_strangers() -> void:
	var first := band.leader() as Officer
	if first == null or not first.is_schooled():
		return
	for one: Folk in band.fit():
		if one is Officer and one.is_awake() and one.looks_into_eyes() and _looks_at_stranger(one):
			return


func _looks_at_stranger(by: Officer) -> bool:
	for who: String in by.mind.senses.knows:
		if not by.mind.senses.has(who) or now() - _looked_into.get(who, -INF) < LOOKS_INTO_AGAIN:
			continue
		var one := game.alife.who_is(who) as Person
		if one is Officer or not (one is Civilian or one is Convert) or by.sees_through(one) or one.place != by.place or absf(one.x - by.x) > Officer.EYES_FROM or not one.is_awake() or game.alife.custody.has(one):
			continue
		_looked_into[who] = now()
		by.facing = signf(one.x - by.x) if one.x != by.x else by.facing
		game.alife.custody.looks_into_eyes(one, by)
		return true
	return false


## Whether they stay and fight for one of theirs, or because they were ready for it, whatever else they would do.
func stands_by(foe: Object) -> bool:
	var first := band.leader() as Officer
	if first != null and foe is Mimic and first.can_shoot() and game.alife.grille_watch.holds(first):
		return true
	if first != null and first.can_shoot() and (foe is Mimic or foe is Convert) and game.alife.stops.has_guests_here(first) and foe.place == first.place: # nobody they took in is left alone with it
		return true
	return first != null and first.is_schooled() and first.can_shoot() and band.members.any(func(one: Folk) -> bool: return one.does in [Soldier.Does.HELD, Soldier.Does.DOWN] and one.place == game.alife.place_of(foe))


func begin(deed: String, next: Dictionary) -> void:
	job = next
	job.deed = deed
	band.want(Band.Wants.DO, [job.place, job.x])
	band._for = 0.0
	_there = 0.0


## They were driven out of there, and take it back.
func _come_back() -> void:
	if band.home == "":
		band.home = game.alife.ascent.home()


## Nothing of what they knew about lamps and vents holds on another floor.
func comes_to_new_floor() -> void:
	dark.clear()
	engine = ""
	_knows_floor = true
	stores.clear()
	counted.clear()


## What they see with their own eyes. When the game begins they have been here for days.
func _look_at_floor() -> void:
	var here := band.place()
	_mind_engine(here)
	for hall: String in halls():
		if hall != here and hall != game.building.section_of(here) and _knows_floor: # their own rooms go dark with the hall outside
			continue
		if hall == here:
			_mind_lamps(hall)
		if game.building.has_power(hall):
			dark.erase(hall)
		elif not dark.has(hall):
			dark[hall] = {why = "dark", at = now()}
	_knows_floor = true


func _mind_lamps(hall: String) -> void:
	if game.building.has_power(hall) and game.place_called(hall).get_children().any(func(node: Node) -> bool: return node is LightSwitch and node.on_wall and node.leaves_dark()):
		unlit[hall] = true
	else:
		unlit.erase(hall)


# --- the generator ---------------------------------------------------------------------------------------------------------------

## Whoever stands beside it sees how it is, and from the hall outside they hear whether it runs. They have been on their first
## floor for days. A dark hall alone says nothing about it: only when nothing arrives at its switch they go and look again, and
## when it runs after all and still nothing arrives, the cabinets on 26 are left (`why` is "mains", see DeedsOfPolice.Secure).
func _mind_engine(here: String) -> void:
	var at := engine_at()
	if at.is_empty():
		return
	var room := Building.place(at[0])
	var hears: bool = Building.ROOMS.has(at[0]) and here == Building.place(Building.ROOMS[at[0]][1])
	if here == room or not _knows_floor:
		knows_engine(_state_of_engine())
	elif hears and (engine == "runs") != game.building.is_engine_on(post_floor()):
		knows_engine("" if engine == "runs" else "runs")
	elif engine == "runs" and dark.get(here, {}).get("why", "") == "dead" and not game.building.has_power(here) and not game.blackout.has_mains(post_floor()) and is_due("engine", DOUBTS):
		did("engine")
		knows_engine("")


## The place and the x of the generator of their floor, or [].
func engine_at() -> Array:
	return Sweep.engine_at(post_floor())


func _state_of_engine() -> String:
	var it := game.building.generator_of(post_floor())
	return "runs" if it == null or it.running else "wrecked" if it.wrecked else ("has plug" if it.has_plug else "no plug")


## Whoever finds that out tells the others over the radio.
func knows_engine(what: String) -> void:
	for other: Band in game.alife.bands:
		if other.living is Duty and (other.living as Duty).post_floor() == post_floor():
			(other.living as Duty)._takes_in(what)
	_takes_in(what)


## Once it runs, the halls that got nothing from it are worth another look.
func _takes_in(what: String) -> void:
	if what == "runs" and engine != "runs":
		for hall: String in dark:
			if dark[hall].why == "dead":
				dark[hall].why = "dark"
	engine = what


## What the generator takes before a plug is of any use.
func _for_wreck() -> int:
	return Plugs.WRECK.electric_scrap if engine == "wrecked" else 0


func can_mend_plug() -> bool:
	return total(Plugs.BROKEN) > 0 and total("electric_scrap") >= Plugs.MENDS.electric_scrap + _for_wreck()


func can_make_plug() -> bool:
	return can_mend_plug() or total("scrap_metal") >= Plugs.MAKES.scrap_metal and total("electric_scrap") >= Plugs.MAKES.electric_scrap + _for_wreck()


func plugs() -> int:
	return Plugs.FIT.reduce(func(sum: int, id: String) -> int: return sum + total(id), 0)


func has_plug() -> bool:
	return plugs() > 0 and total("electric_scrap") >= _for_wreck()


func is_engine_down() -> bool:
	return engine != "runs" and not engine_at().is_empty()


func needs_part() -> bool:
	return is_engine_down() and engine in ["no plug", "wrecked"] and not has_plug() and not can_make_plug()


## They have keys for the doors of the floor that they hold, and none for others. Lockpicks they keep for the door to floor 22.
func lock_of(room: String) -> LockedDoor:
	var path := Building.place(room)
	if not Building.ROOMS.has(room) or game.building.floor_of(path) != game.building.floor_of(Building.place(Police.post())) or Extras.CARDS.has(room) or game.building.is_shut_in(path) or band._is_theirs(path):
		return null
	for node: Node in game.place_called(Building.place(Building.ROOMS[room][1])).get_children():
		if node is LockedDoor and node.leads_to == path and node.locked and not node.is_bolted():
			return node
	return null


func _has_way_in(room: String) -> bool:
	return lock_of(room) != null


func may_pick(room: String) -> bool:
	return _has_way_in(room) or may_force(room)


## The switches of their own halls come first.
func may_force(room: String) -> bool:
	if Extras.CARDS.has(room) and not needs_part() or Toolbox.beside(band.leader()) == null:
		return false
	var needs := maxi(0, broken_halls() - total("electric_scrap") / JunctionBox.MENDS.electric_scrap)
	return Toolbox.uses(Toolbox.beside(band.leader())) > needs and super(room)


func pick_open(room: String) -> void:
	if _forces(room):
		_force_open(room)
		return
	var door := lock_of(room)
	if door:
		door.locked = false
		game.sounds.play_from(Building.place(Building.ROOMS[room][1]), "pin_sets", game, Building.ROOMS[room][2], 0.5)


func picks_for() -> float:
	return UNLOCKS_FOR


func picking_words() -> Array:
	return PoliceTalk.UNLOCKS


## For a plug they also break into rooms that are no flats, and do not wait until the last door is forgotten.
func may_kick(room: String) -> bool:
	if game.clock.day <= STAYS_TOGETHER: # the whole building would hear it
		return false
	return super(room) or needs_part() and Building.ROOMS.has(room) and not Extras.CARDS.has(room) and not Building.is_fortified(room) \
		and game.building.doors.get(Building.place(room), 99) <= TOO_HARD and not game.building.is_shut_in(Building.place(room)) and not band._is_theirs(Building.place(room))


func _weigh_engine(first: Civilian) -> void:
	looks_for_plug = false
	if first and needs_part():
		looks_for_plug = not Deeds.of("supply").plan(self, first).is_empty()


## Whether other work has to wait for it. Once they have been through every room that they get into without a plug, they go on
## with the stairs: there may be one farther up.
func engine_comes_first() -> bool:
	return is_engine_down() and (not needs_part() or game.alife.bands.any(func(other: Band) -> bool: return other.living is Duty and (other.living as Duty).looks_for_plug and other.home == band.home))


## As long as the power is off they do not go after every step and every track, only after what could be a danger, or is right here.
func passes_over(news: Dictionary) -> bool:
	return engine_comes_first() and news.who == Alife.SOMEBODY and (news.how != "heard" or news.place != band.place())


## Whoever has used up their tools takes the box of somebody else at the post, as long as a switch on their floor is broken.
func _shares_tools(first: Civilian) -> void:
	if first == null or band.place() != home_path() or broken_halls() == 0 or JunctionBox.means(first) != "":
		return
	for other: Band in game.alife.bands:
		if other != band and other.living is Duty and other.home == band.home:
			for one: Folk in other.members:
				if one is Civilian and one.is_out() and one.place == first.place and Toolbox.uses(one) > 0:
					var code: String = Toolbox._carried(one)[0]
					one.loses(code)
					first.gets(code)
					return


## Whether there is something to do about that hall, as far as they know.
func can_mend(one: Civilian, hall: String) -> bool:
	match dark[hall].why:
		"dark": return true
		"broken": return JunctionBox.means(one) != ""
	return now() - dark[hall].at > LOOKS_AGAIN


## Grilles of rooms on their floor that they have seen and that are not welded shut, their own first: [room].
func open_vents(one: Civilian) -> Array:
	var rooms := Building.VENTS.keys().filter(func(room: String) -> bool:
		var path := Building.place(room)
		return game.building.floor_of(path) == post_floor() and Flats.exists(path) and (Building.VENTS[room][0] != "blocked" or game.building.vents_open.has(room)) and Building.VENTS[room][0] != "drop" and not game.building.vents_sealed.has(room) and (room == band.home or one.mind.been.has(path) and (not Building.ROOMS.has(room) or not game.is_locked(room)) and not band._is_theirs(path)))
	rooms.sort_custom(func(a: String, b: String) -> bool: return a == band.home and b != band.home)
	return rooms


## How much harder it is for anything to find them at night. Who knows its ways leaves it little to find, and at home there are the
## violet lamps while they burn.
func hidden() -> float:
	var first := band.leader() as Officer
	return super() * (lerpf(1.0, Officer.FOUND_LESS, first.insight()) if first else 1.0) * (UvLamps.FINDS if first and first.place == home_path() and game.uv_lamps.shields(band.home) else 1.0)


## Whether somebody comes for a flare that is lit now: the radio says so.
func flies_now() -> bool:
	return game.flight.would_come()


## Halls of their floor whose switch does not work, as far as they know.
func broken_halls() -> int:
	return dark.values().filter(func(it: Dictionary) -> bool: return it.why in ["dark", "broken"]).size()


## What they need in their hands for the next job, and not in the locker: {id: how many}.
func needs_now(one: Civilian) -> Dictionary:
	var all := {}
	if flies_now() or game.alife.ascent.has_begun(): # it comes along
		all["flare"] = 1
	if is_engine_down():
		all["spark_plug"] = 1
		all["repaired_plug"] = 1
		all["makeshift_plug"] = 1
		if plugs() == 0 and can_make_plug():
			all.merge(Plugs.MENDS if can_mend_plug() else Plugs.MAKES)
	if broken_halls() > 0 and Toolbox.beside(one) == null:
		all["electric_scrap"] = all.get("electric_scrap", 0) + JunctionBox.MENDS.electric_scrap
	if open_vents(one):
		all["scrap_metal"] = 1
	all["medkit"] = 1
	if engine == "wrecked":
		all["electric_scrap"] = all.get("electric_scrap", 0) + _for_wreck()
	if game.alife.police_radio.needs_part(): # it goes to the desk and not into the locker
		all[PoliceRadio.PART] = 1
	if DeedsOfLocks.PickFloorDoor.is_on_the_way(self):
		all["lockpick"] = 1
		all["scrap_metal"] = DeedsOfLocks.PickFloorDoor.METAL
	return all


## Whoever goes through a room also reads what lies open in it: notes, and laptops without a password. That is how they find out
## that a flare lies in the red locker on the roof. The ship tells them as well, see PoliceRadio.
func reads_in(place: String, one: Civilian) -> void:
	if game.alife.ascent.knows_locker:
		return
	for node in game.place_called(place).get_children():
		var words := ""
		if node is Note:
			words = node.text
		elif node is Laptop and node.password == "" and node.battery > 0.0:
			words = "\n".join(node.mails) + "\n" + "\n".join(node.files)
		words = words.to_lower().replace("\n", " ")
		if "flare" in words and "red locker" in words and "roof" in words:
			game.alife.ascent.knows_locker = true
			one.say(PoliceTalk.READ_IT.pick_random(), "", 0.0)
			return


## What they still look for. A flare always: the roof is far away, and somebody in here may have one.
func lacks() -> bool:
	return needs_part() or total("flare") == 0 or not content() or plugs() < 1 or total("electric_scrap") < mini(broken_halls(), 2) * JunctionBox.MENDS.electric_scrap or total("scrap_metal") < 4 \
		or DeedsOfLocks.PickFloorDoor.is_on_the_way(self) and total("lockpick") == 0


func total(id: String) -> int:
	return stored([id]) + own().reduce(func(sum: int, one: Civilian) -> int: return sum + one.pack.count(id), 0)


# --- hours at once --------------------------------------------------------------------------------------------------------------

func skip(hours: float, hour: float) -> void:
	var first := band.leader() as Civilian
	if first and game.alife.partners.has(first):
		game.alife.partners.skip(first, hours)
		return
	_come_back()
	_look_at_floor()
	_weigh_engine(first)
	skips = hours
	super(hours, hour)
	if band.leader() == null:
		return
	for one: Convert in game.converts.alive():
		if randf() < HEARS_UNSEEN * hours and not one.is_open() and not one is TurnedSoldier and is_in_reach(one.place) and not band.leader().mind.knows_face(one.id_of()):
			game.alife.custody.comes_in_unseen(one, band)
			return


func to_save() -> Dictionary:
	return super().merged({dark = dark.duplicate(true), engine = engine, knows_floor = _knows_floor})


func from_save(kept: Dictionary) -> void:
	super(kept)
	dark = kept.get("dark", {}).duplicate(true)
	for it: Dictionary in dark.values():
		if it.why == "plug": # the halls had those once
			it.why = "dark"
	engine = kept.get("engine", "")
	_knows_floor = kept.get("knows_floor", false)


# --- what lies in the checkpoint ------------------------------------------------------------------------------------------------

## What belongs to somebody in a cell is not theirs.
func drawers() -> Array:
	return super().filter(func(drawer: Stash) -> bool: return drawer.name != &"Evidence")
