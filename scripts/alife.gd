class_name Alife
extends Node
## Life in the building that goes on by itself: everybody who lives in it or comes into it, seen or not. It gives them
## eyes and ears for each other, spreads sounds and evidence, settles who is whose enemy, and remembers how fights ended:
## who holds which place since then. Who these people are is data (see Folk.DATA and Factions.read), and the game itself
## brings none. What a group does is in Band.

## What people make out in good light, and how much harder it is while something stands still.
const FAR_PERSON := 560.0
const STILL := 0.65
## A shot, a step of the monster, and the least that anybody turns round for.
const SHOT_LOUD := 2.6
const STEP_LOUD := 0.42
const FAR_NOISE := 0.9
## Seconds that what lies about in a place, and how light it is, stays as it was last looked up.
const KEEPS_SIGNS := 1.0
const KEEPS_LIGHT := 0.4
## A sound that nobody can put a name to.
const SOMEBODY := "somebody"
const SHOTS := "shots"
## The monster has hold of somebody for so many seconds. How likely that is the end: with nobody near, and so much less
## for everybody beside them who has a gun. Without a weapon of their own hardly anybody gets free: most residents are meant
## to die (the designer, 26 Dec: half to three quarters of them in three days).
const HELD_FOR := 1.4
const DIES := 0.6
const DIES_UNARMED := 0.88
const HELP := 0.22
## How much of that somebody gets out of who knows everything about it, and how loud a screech is.
const KNOWING_HELPS := 0.35
const SCREECH := 1.0
const GRABS := 26.0
## How often it makes up its mind about somebody it can see, in seconds, and how likely it goes for them.
const IT_MINDS := 0.5
const IT_WANTS := 0.12
## Meeting somebody counts like so many of those chances. After so many seconds it makes up its mind about them again. From this
## near it stops to look at whomever it lets be.
const WEIGHS := 5.0
## While it lets people live, see ItsHunt.is_sated: so much of all that is left.
const LETS_LIVE := 0.03
const JUDGES_AGAIN := 40.0
## A group is a bigger target: so much more likely for each one more.
const GROUP_TEMPTS := 0.12
## Somebody unarmed who runs is prey, and so is somebody that close: how likely it goes for them at least while it has bodies enough,
## and while it lets people live, see ItsHunt.is_sated. While it is short of a body it goes for everybody.
const RUNS_FROM_IT := [0.6, 0.05]
const BESIDE_IT := [0.2, 0.0]
## Whoever it brushes against, without armor, it has: nobody is walked through.
const TOUCHES := 30.0
const CLOSE := 160.0
const LOOKS_OVER := 280.0
## What a wound and a death do to how one group thinks of the other. What single people think of whoever did it is in Social.
const WOUND := 0.12
const DEATH := 0.4
## So near they talk to each other, and so many hours pass until they do again.
const TALKS := 130.0
const TALKS_EVERY := 2.0
const SHOWN := 40

var people: Array[Folk] = []
## Time passes for everybody once in so many frames, or as soon as it is so many hours.
const TURNS := 4
const TIME_AT_ONCE := 0.004
## Where somebody was found last, see band_of.
var _last_band := {}
var bands: Array[Band] = []
## How fights ended, the newest last: {place, at, won, lost, dead}.
var outcomes: Array = []
## By place: the hour in which somebody searched it for food.
var looted := {}
## For tests: nobody makes decisions.
var are_still := false
var its_sight: ItsSight
## Whose death the survivor has seen: {id: true}.
var seen_dying := {}
## Hours for which a reason to shoot somebody holds, and how near a death has to be for the survivor to have seen it.
const MEANT_FOR := 3.0
const SEEN_BY_ME := 700.0
var social: Social
## Whom the police take along.
var custody: Custody
var arrests: Arrests
var seats: Seats
## Whoever comes along with the survivor, see Partners.
var partners: Partners
var elbow_room: ElbowRoom
## What the survivor told them to do.
var orders: Orders
var ascent: Ascent
var withdrawal: Withdrawal
## The two-way radio of the police: what it still needs, and whom they reach with it.
var police_radio: PoliceRadio
var door_rounds: DoorRounds
## The one family that soldiers and police were told to find.
var important: Important
## What they make of a gun in the survivor's hands.
var gunpoint: Gunpoint
## Whom the survivor told to stop, get down or run home.
var shouts: Shouts
## And what the police do about it.
var gun_orders: GunOrders
var holding: Holding
var grille_watch: GrilleWatch
var briefing: Briefing
var stops: Stops
var armory := Armory.new()
var quartermaster: Quartermaster
var watch_gear: WatchGear
var following: Following
## What people of one side do for each other.
var teams: Teamwork
## Who is lonely, and who stays together. And who argues about what.
var company: Company
## Who belongs together, and what they are after.
var groups: Groups
## Where factions live, and who steals from them.
var bases: Bases
## Who stops whom to talk.
var greetings: Greetings
var overhears: Overhearing
var madness: Madness
var thoughts: Thoughts
## What people say about the survivor under the shower.
var bystanders: Bystanders
var quarrels: Quarrels
## The Vances of floor 22.
var family: VanceFamily
var ransom: Ransom
var barter: Barter
var _signs := {}
var _lights := {}
var _lived := 0.0 # seconds, for what is kept a moment
var _held: Folk
## They were lying there already, with nobody left to help.
var _surely := false
## By id: when it last made up its mind about somebody, how hungry it was, and whether it has stopped to look at them.
var _judged := {}
var _it_minds := 0.0
var _it_was := ["", 0.0]
var _to_step := 31.0
var _talked := {}
var _last := -1.0
var _game: Game


func setup(game: Game) -> void:
	_game = game
	its_sight = ItsSight.new(game)
	social = Social.new(game)
	barter = Barter.new(game)
	custody = Custody.new(game)
	arrests = Arrests.new(game)
	seats = Seats.new(game)
	partners = Partners.new(game)
	elbow_room = ElbowRoom.new(game)
	orders = Orders.new(game)
	ascent = Ascent.new(game)
	withdrawal = Withdrawal.new(game)
	police_radio = PoliceRadio.new(game)
	door_rounds = DoorRounds.new(game)
	important = Important.new(game)
	quartermaster = Quartermaster.new(game)
	watch_gear = WatchGear.new(game)
	gunpoint = Gunpoint.new(game)
	shouts = Shouts.new(game)
	gun_orders = GunOrders.new(game)
	holding = Holding.new(game)
	grille_watch = GrilleWatch.new(game)
	briefing = Briefing.new(game)
	stops = Stops.new(game)
	following = Following.new(game)
	teams = Teamwork.new(game)
	company = Company.new(game)
	groups = Groups.new(game)
	bases = Bases.new(game)
	greetings = Greetings.new(game)
	overhears = Overhearing.new(game)
	madness = Madness.new(game)
	thoughts = Thoughts.new(game)
	bystanders = Bystanders.new(game)
	quarrels = Quarrels.new(game)
	family = VanceFamily.new(game)
	ransom = Ransom.new(game)
	for man: Soldier in game.squad.everybody():
		man.mind = Mind.new(game, man, game.squad.senses.of(man))
		_teach(man)
	var residents := Civilians.for_this_game(game)
	for about: Dictionary in Factions.read().people + Outlaw.for_this_game(residents) + residents + Police.for_this_game():
		var one := add(about)
		if one: # that takes a moment, so not when they walk into view
			Folk.dressed(one.data)
	if SaveGame.pending.is_empty():
		company.acquaint()
	social.know_their_own()
	Police.first_notes(game)
	Police.fill_storage(game)
	quartermaster.fill_shelves()
	game.noise.connect(func(at: Vector2, loud: float) -> void:
		noise(game.level.scene_file_path, at.x, loud, game.survivor)
		game.findings.was_loud(game.level.scene_file_path, loud))


## One more person, out of an entry like those in Folk.DATA. Returns null when there is no such faction or no place.
func add(about: Dictionary) -> Folk:
	var way: Dictionary = Living.WAYS.get(about.get("does", ""), {})
	var one: Folk = Officer.new() if way.get("police", false) else Outlaw.new() if way.get("outlaw", false) else NightGuard.new() if way.get("security", false) else VanceMan.new() if way.get("family_man", false) else Runaway.new() if way.get("runaway", false) else (Civilian.new() if way else Folk.new())
	about = about.duplicate(true)
	if about.get("id", "") == "":
		about.id = "%s_%d" % [str(about.get("name", "somebody")).to_snake_case(), people.size()]
	if person(about.id):
		one.free()
		return null
	one.set_up(_game, about)
	_game.world.add_child(one)
	_game.world.move_child(one, _game.survivor.get_index()) # behind the survivor
	people.append(one)
	_teach(one)
	var group := _game.factions.of(one.faction)
	if group:
		group.members.append(one)
	one.comes_at = 0.0 if int(one.data.day) <= 1 else int(one.data.day) * 24.0 + 8.0 + randf() * 8.0
	_band_for(one).members.append(one)
	return one


func _teach(one: Person) -> void:
	var group := _game.factions.of(one.faction)
	for what: String in (group.knows if group else []) + (one.data.knows if one is Folk else []):
		one.mind.lessons[what] = 1.0
	if one is Soldier and not one is Folk and group:
		for about: Dictionary in group.roster:
			if about.get("id", "") == Soldier.wears(one.look):
				one.mind.brave = Cast.of(one.look, "brave")
				for what: String in Cast.of(one.look, "knows"):
					one.mind.lessons[what] = 1.0


## One of the soldiers who came later, see Squad.PRIVATES.
func knows_soldier(man: Soldier) -> void:
	man.mind = Mind.new(_game, man, _game.squad.senses.of(man))
	_teach(man)
	social.know_their_own()


func _band_for(one: Folk) -> Band:
	var called: String = one.data.band if one.data.band else one.data.id
	for band in bands:
		if band.id == called:
			return band
	var band := Band.new(_game, called, one)
	bands.append(band)
	return band


func person(id: String) -> Folk:
	for one in people:
		if one.data.id == id:
			return one
	return null


func band_of(one: Folk) -> Band:
	var last: Band = _last_band.get(one)
	if last and one in last.members and last in bands: # asked hundreds of times a frame, and nearly always still so
		return last
	for band in bands:
		if one in band.members:
			_last_band[one] = band
			return band
	return null


func alive() -> Array:
	var out := []
	for one in people:
		if one.place != "" and not one.does in [Soldier.Does.ABOARD, Soldier.Does.DEAD]: # is_out, without the calls
			out.append(one)
	return out


## Everybody the monster can go for: the soldiers and all others.
func everybody() -> Array[Soldier]:
	var all := _game.squad.everybody()
	all.append_array(alive())
	return all


## The one nearest to a spot, those in the same place first, or null. See Squad.nearest.
func nearest(place: String, x: float, standing := false) -> Folk:
	var best: Folk
	var least := INF
	for one: Folk in alive():
		if standing and not one.is_awake():
			continue
		var far := absf(one.x - x) if one.place == place else 10000.0 + 3000.0 * absi(_game.building.floor_of(one.place) - _game.building.floor_of(place)) + absf(one.x - x)
		if far < least:
			least = far
			best = one
	return best


# --- who is whose enemy ------------------------------------------------------------------------------------------------

static func id_of(who: Object) -> String:
	if who is Survivor:
		return "player"
	if who is Mimic:
		return Mind.IT
	return who.id_of() if who is Person or who is Parasite else ""


## From -1 to 1: what their people think of the other's, what they think of that one, and what the survivor has done.
func feels(one: Object, other: Object) -> float:
	if other is Survivor and one is Officer and one.trusts_colleague():
		return 1.0
	var side := Factions.side_of(other)
	if other is Convert and not other.is_open() and not (one is Person and one.mind and one.mind.knows_face(other.id_of())): # from outside there is nothing to see
		side = "survivors"
	var mine := Factions.side_of(one)
	var all := _game.factions.feels(mine, side) if mine != "survivors" or side != "survivors" else 0.0 # they are no group: strangers, until they know each other
	if one is Person and one.mind:
		all += one.mind.opinions.of(id_of(other)) / 100.0
	if other is Survivor and one is Person and _game.factions.of(one.faction):
		all += _game.factions.of(one.faction).standing
	return clampf(all, -1.0, 1.0)


func is_hostile(one: Object, other: Object) -> bool:
	if other is Parasite: # nobody has to be told
		return not one is Convert
	if one is Folk and other is Folk and (band_of(one) == band_of(other) or groups.are_together(one, other)):
		return false
	if one is Officer and other is Officer: # whatever one of them has seen the other one do
		return false
	if one is Officer and stops.is_armed(other):
		return true
	if one is Soldier and one is not Folk and _game.squad.rescue.is_enemy(other) or other is Soldier and other is not Folk and _game.squad.rescue.is_enemy(one):
		return true
	if one is Outlaw and (Outlaw.is_soldier(other, _game) or other is Officer or one.trusts_nobody(other)):
		return true
	if one is NightGuard and one.goes_after(other):
		return true
	return feels(one, other) <= Faction.HOSTILE


## Nobody fires past somebody of their own, or somebody whom they like.
func is_friend(one: Object, other: Object) -> bool:
	return one is Person and other is Person and (one.faction == other.faction and one.faction != "survivors" or feels(one, other) >= Faction.FRIENDLY)


## Whoever answers to that id, wherever they are, or null.
func who_is(id: String) -> Object:
	if id == "player":
		return _game.survivor
	if id == Mind.IT:
		return _game.mimic
	for one: Person in everybody() + _game.converts.alive():
		if one.id_of() == id:
			return one
	return _game.parasites.who_is(id) if id.begins_with("parasite:") else null


func place_of(who: Object) -> String:
	return _game.level.scene_file_path if who is Survivor else who.place


static func x_of(who: Object) -> float:
	return who.world_x if who is Survivor else who.x


# --- every frame -------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_lived += delta
	if _game == null or _game.level == null:
		return
	var now := _game.traces.now()
	var hours := now - _last if _last >= 0.0 else 0.0
	_last = now
	delta = minf(delta, 0.1)
	for man: Soldier in _game.squad.everybody():
		if man.is_awake():
			man.mind.watch(delta)
	its_sight.take(delta)
	_game.trash.run(delta)
	_game.toxic_air.run(_game, delta)
	ShotFall.prepare(_game)
	social.run(delta)
	custody.run(delta)
	arrests.run(delta)
	partners.run()
	orders.run(delta)
	ascent.run()
	police_radio.run(delta)
	withdrawal.run(delta)
	important.run(delta)
	quartermaster.run()
	gunpoint.run(delta)
	shouts.run(delta)
	gun_orders.run(delta)
	holding.run(delta)
	grille_watch.run(delta)
	briefing.run(delta)
	stops.run(delta)
	teams.run(delta)
	company.run(delta)
	groups.run(delta)
	if not are_still:
		family.run()
		ransom.run()
		quarrels.run(delta)
		greetings.run(delta)
		thoughts.run(delta)
		bystanders.run(delta)
	overhears.run(delta)
	barter.run(delta)
	if people.is_empty():
		if _game.converts.alive():
			_look(delta)
		return
	for one in people:
		if one.place == "" and one.does == Soldier.Does.ABOARD and now >= one.comes_at:
			_comes(one)
	_hear_it(delta)
	_share_out(delta)
	for one: Folk in alive():
		if hours > 0.0 and hours < 0.2: # what they need changes slowly, so everybody has their turn on another frame
			one.waits_for += hours
			if one.waits_for > TIME_AT_ONCE or (Engine.get_process_frames() + one.get_index()) % TURNS == 0:
				one.pass_time(one.waits_for)
				one.waits_for = 0.0
		var goes_by := goes_by_for(one, delta)
		if goes_by > 0.0:
			one.live(goes_by)
	_look(delta)
	if not are_still:
		elbow_room.run(delta)
		_mind_touch()
		_mind_grip()
		_mind_it(delta)
		for band in bands:
			var goes_by: float = _goes_by.get(band, delta)
			if goes_by > 0.0:
				band.run(goes_by)
		_let_them_talk(true)
	for one in people:
		var goes_by := delta if one.visible else goes_by_for(one, delta) # whoever just left the picture has to vanish now
		if goes_by > 0.0:
			one.show_himself(goes_by)


# --- whoever nobody looks at -------------------------------------------------------------------------------------------

## So many seconds at once for people whom nobody has before their eyes. They do all the same things, only not on every frame.
## `dev/weeks` steps everybody like this for whole weeks.
const FAR_STEP := 0.1
const SPREAD := 6
## Seconds that are still to come for each group.
var _owed := {}
## Seconds that go by for each group on this frame, 0 for those whose turn it is not.
var _goes_by := {}
var _beat := 0.0
var _beat_before := 0.0


## Whoever is in the picture or with the survivor lives on every frame, all others have their turn ten times a second, each group on
## a frame of its own. So what the building costs depends on who is near, not on how many live in it.
func _share_out(delta: float) -> void:
	_goes_by.clear()
	var near := [_game.shown_place(), _game.level.scene_file_path]
	_beat_before = _beat
	_beat += delta
	for i in bands.size():
		var band := bands[i]
		var owed: float = _owed.get(band, 0.0) + delta
		if is_turn_of(i) or owed > FAR_STEP - 0.001 or band.members.any(func(one: Folk) -> bool: return one.place in near):
			_goes_by[band] = owed
			_owed[band] = 0.0
		else:
			_goes_by[band] = 0.0
			_owed[band] = owed
	for band: Band in _owed.keys():
		if not _goes_by.has(band):
			_owed.erase(band)


## Whether number `i` has its turn on this frame. It comes once in FAR_STEP, by the clock, and never all of them on the same frame.
func is_turn_of(i: int) -> bool:
	var turn := FAR_STEP * float(posmod(i, SPREAD)) / SPREAD
	return floorf((_beat + turn) / FAR_STEP) > floorf((_beat_before + turn) / FAR_STEP)


## Seconds that go by for one of them on this frame.
func goes_by_for(one: Folk, delta: float) -> float:
	return _goes_by.get(band_of(one), delta)


## They are at home when the game begins. Whoever comes later comes up from below.
func _comes(one: Folk) -> void:
	var band := band_of(one)
	var home := band.home
	if int(one.data.day) <= 1 and home and Flats.exists(Building.place(home)):
		_game.place_called(Building.place(home)) # to know where the beds are
		var at := band.rests_at(one)
		_game.place_called(at[0])
		one.enter(at[0], at[1])
		one.start(Soldier.Does.SLEEPS if Person.is_in(one.schedule[0], _game.clock.hour) else Soldier.Does.STANDS)
		return
	else:
		var low: int = Building.HALLS.keys().min()
		var from := _game.building.at_stairs(low)
		one.enter(Building.place(from[0] if from else Building.HALLS[low][0]), (from[1] if from else 200.0) + 30.0 * band.members.find(one))
	_game.place_called(one.place)
	one.start(Soldier.Does.STANDS)


# --- eyes and ears -----------------------------------------------------------------------------------------------------

func _look(delta: float) -> void:
	var by_place := {}
	for one: Object in alive() + _game.squad.everybody().filter(func(man: Soldier) -> bool: return man.is_out()) + _game.converts.alive():
		if _game.parasites.is_wrapped(one): # from outside there is nobody
			continue
		by_place.get_or_add(one.place, []).append(one)
	if not _game.survivor.is_hidden() and not _game.is_between_places():
		by_place.get_or_add(_game.level.scene_file_path, []).append(_game.survivor)
	if _game.mimic.state != Mimic.State.AWAY:
		by_place.get_or_add(_game.mimic.place, []).append(_game.mimic)
	for one: Parasite in _game.parasites.alive():
		if one.can_be_hit() and one.holds == null: # nobody shoots at somebody's head
			by_place.get_or_add(one.place, []).append(one)
	for one: Object in everybody():
		if not one.is_out():
			continue
		var goes_by := goes_by_for(one, delta) if one is Folk else delta
		if goes_by == 0.0:
			continue
		var senses: Senses = one.mind.senses
		if not one.is_awake():
			if one is Folk:
				senses.close_eyes()
			continue
		var there := {}
		for other: Object in by_place.get(one.place, []):
			if other == one or one is not Folk and other is not Folk and other is not Convert and other is not Parasite: # the soldiers see to the rest themselves
				continue
			var id := id_of(other)
			there[id] = true
			var clear := clear_to(one, other)
			var keeps := 1.0 if senses.has(id) and absf(x_of(other) - one.x) < senses.far and senses.is_open(x_of(other)) else 0.0
			senses.look(id, one.place, x_of(other), clear, keeps, 1.6 if senses.sure(id) > 0.0 else 1.0, goes_by)
			if other is Parasite and one is Folk and senses.has(id):
				_game.parasites.has_seen(one, other)
			if other is Convert and other.does == Convert.Does.RISES and senses.has(id) and not one.mind.knows_face(id):
				one.mind.learn("turns", 1.0)
				one.mind.remember_face(id)
			if other is Convert and one is not Folk and senses.has(id) and not one.mind.knows_face(id) and Cast.of("convert", "seen_through"):
				_game.squad.recognizes(one, other)
			if other is Convert and one is Folk and senses.has(id) and not one.mind.knows_face(id):
				other.guilt.gives_away(one)
			if other is Convert and other.is_open() and senses.has(id) and not one.mind.knows_face(id):
				one.mind.learn("faces", 1.0)
				one.mind.remember_face(id)
				if one is not Folk:
					_game.squad.saw_face(one, other)
		for id: String in senses.knows:
			if not there.has(id) and (one is Folk or person(id) or id.begins_with("convert:") or id.begins_with("parasite:")):
				senses.look(id, one.place, 0.0, 0.0, 0.0, 1.0, goes_by)
		if one is Folk:
			one.mind.watch(goes_by)


## How well one of them sees another now, from 0 to 1. People, soldiers and converts have the same eyes.
func clear_to(one: Person, other: Object) -> float:
	var senses := one.mind.senses
	var at := x_of(other)
	if absf(at - one.x) > senses.far or not senses.is_open(at):
		return 0.0
	var lit := light_at(one.place, at)
	var still := STILL
	var behind := Senses.BEHIND
	var shows := 1.0
	if other is Survivor:
		shows = Senses.shows_in_dark(other)
		lit = maxf(_game.exposure(), lit * (0.5 if _game.cover and _game.cover.hides() else (0.7 if other.crouching else 1.0)))
		still = STILL if absf(other.velocity) < 6.0 else 1.0
		behind = Senses.BEHIND_CROUCHING if other.crouching else behind
	elif other is Soldier:
		lit = maxf(lit, 0.8 if other.gun_light_on else 0.0) # whoever carries a light is seen by it
		var moves: bool = other.does in [Soldier.Does.WALKS, Soldier.Does.SHOOTS]
		still = 1.0 if moves else (STILL if not other.kneels else STILL * 0.6)
		shows = 1.0 if moves else Senses.STILL_IN_DARK
	else:
		still = 1.0
	return senses.sees_at(at, lit, senses.far if other is Mimic else (FAR_PERSON if one is Folk or one is Convert else FAR_PERSON * Cast.of(one.look, "far_person") / SoldierSenses.FAR_PERSON), behind, one is Soldier and one.sees == Soldier.Sees.NIGHT_VISION, shows) * still


## How light it is at a spot, from 0 to 1, whoever's lamp that is.
func light_at(place: String, x: float) -> float:
	var carried := 0.0
	for one: Folk in alive():
		if one.place == place:
			carried = maxf(carried, one.light_on(x))
	if carried == 1.0:
		return 1.0
	var key := "%s %d" % [place, roundi(x / 40.0)]
	if not _lights.has(key) or _lived - _lights[key][1] > KEEPS_LIGHT or _lights[key][2] != Brightness._stirs:
		_lights[key] = [_game.squad.senses.light_at(place, x), _lived, Brightness._stirs]
	return maxf(carried, _lights[key][0])


## Their lights weaken the monster as well, but only when they point at it.
func lights(place: String, x: float) -> bool:
	return alive().any(func(one: Folk) -> bool: return one.place == place and one.light_on(x) == 1.0)


## Something was loud. `by` is whoever made it, `what` what it sounds like, one of Hearsay.WORTH, or "" to go by who and how loud.
func noise(place: String, x: float, loud: float, by: Object, shot := false, what := "", far := 1.0) -> void:
	if by is Person and by.mind:
		by.mind.was_loud(loud)
	if _game.building.knows(place):
		if not by is Parasite: # they know its steps
			_game.converts.hear(place, x, loud, id_of(by) if by else SOMEBODY)
		_game.parasites.hear(place, x, loud, id_of(by) if by else SOMEBODY)
		if shot:
			_game.converts.hear_shots(place, x, loud, by)
		_soldiers_remember(place, x, loud, by, Hearsay.kind_of(loud, by, shot, what))
	if people.is_empty() or not _game.building.knows(place):
		return
	for one: Folk in alive():
		if one == by or _game.hail.is_for(one) or by and social.partner(one) == by or one.does == Soldier.Does.DOWN or by is Folk and band_of(by) == band_of(one):
			continue
		if one is Officer and by is Officer and by.is_clearing(): # they know what that is
			continue
		if loud < FAR_NOISE and place != one.place and _game.building.floor_of(place) != _game.building.floor_of(one.place):
			continue
		var asleep := one.does == Soldier.Does.SLEEPS
		var got := one.mind.senses.hears(place, x, loud, asleep, far)
		if got.is_empty():
			continue
		var is_work := one.mind.work.hears(by, Hearsay.kind_of(loud, by, shot, what), place, x)
		if by and one.mind.senses.has(id_of(by)):
			continue
		if asleep:
			one.start(Soldier.Does.STANDS)
		if what == GrilleWatch.SOUND and by is Mimic and one is Officer: # nothing else sounds like that for so long
			grille_watch.is_heard_by(one, place, x)
		if one is Officer and by is Convert and by.cell.holds():
			holding.is_heard_by(one, by)
		if is_work: # they know who that is and what they are at
			continue
		# Whoever has seen it once knows how it walks, and whoever was told of the screech knows what that is. Anything else is somebody,
		# unless they follow the one whose steps these are.
		var id := SHOTS if shot else (Mind.IT if by is Mimic and (one.mind.senses.knows.has(Mind.IT) or loud >= SCREECH and one.mind.knows_that("screech")) \
			else (id_of(by) if following.knows_step(one, by) else SOMEBODY))
		var about := x + randf_range(-0.12, 0.12) * absf(x - one.x) * float(place == one.place)
		one.mind.senses.notice(id, place, about)
		one.mind.senses.knows[id].is_alarm = KnownWork.is_alarm(by, Hearsay.kind_of(loud, by, shot, what))
		_game.hearsay.remember(one, Hearsay.kind_of(loud, by, shot, what), place, about, id == Mind.IT and not _game.mimic.looks_human(), _is_mine(by, what))
		if shot:
			one.mind.was_loud(loud)
			one.mind.keep_for_others("shots", place, x)
		if not one.is_busy():
			var band := band_of(one)
			if band.wants != Band.Wants.FIGHT and band.wants != Band.Wants.FLEE and one.does != Soldier.Does.WALKS:
				one.facing = 1.0 if got[1] > one.x else -1.0


## What the soldiers do about a noise is up to their own senses, see SoldierSenses. This is only so that they can tell of it.
func _soldiers_remember(place: String, x: float, loud: float, by: Object, what: String) -> void:
	var soldiers := _game.squad.everybody()
	if by is Soldier and by in soldiers: # they know each other's steps
		return
	for man: Soldier in soldiers:
		if not man.is_out() or loud < FAR_NOISE and place != man.place and _game.building.floor_of(place) != _game.building.floor_of(man.place):
			continue
		if man.mind == null or _game.squad.senses.hears(man, place, x, loud).is_empty() or man.mind.work.hears(by, what, place, x) or by and man.mind.senses.has(id_of(by)):
			continue
		_game.hearsay.remember(man, what, place, x, by is Mimic and not by.looks_human() and man.mind.senses.knows.has(Mind.IT), _is_mine(by, what))


func _is_mine(by: Object, what: String) -> bool:
	return by is Survivor or what == "call" # that is how only the survivor calls


func _hear_it(_delta: float) -> void:
	var mimic := _game.mimic
	var moved := absf(mimic.x - _it_was[1]) if mimic.place == _it_was[0] else 0.0
	_it_was = [mimic.place, mimic.x]
	if mimic.state == Mimic.State.AWAY or moved <= 0.0 or moved > 60.0:
		return
	_to_step -= moved
	if _to_step <= 0.0:
		_to_step = 62.0
		noise(mimic.place, mimic.x, STEP_LOUD, mimic)


## What can be found in a place: {key, kind, x, at, who, bad}. `who` is whom it speaks of, or "".
func signs_in(place: String) -> Array:
	if _signs.has(place) and _lived - _signs[place][1] < KEEPS_SIGNS:
		return _signs[place][0]
	var all := []
	for mark: Dictionary in _game.traces.strange_in(place):
		all.append(_sign(mark.kind, place, mark.x, mark.at, Mind.IT, 0.03 if mark.kind == "foot" else 0.1))
	for mark: Dictionary in _game.traces.in_place(place):
		var is_plain: bool = mark.kind in Traces.BLOODY or Traces.whose(mark) == "player" and mark.kind != "touch"
		if (mark.kind in Traces.SEEN or mark.kind == "touch") and (is_plain or Stats.is_recent(_game.traces.age(mark))) and _game.traces.left(mark) * mark.strong > 0.25:
			var sign := _sign(mark.kind, place, mark.x, mark.at, SOMEBODY, {"blood": 0.08, "bloody": 0.04}.get(mark.kind, 0.0))
			sign.by = Traces.whose(mark)
			sign.key += " " + sign.by
			all.append(sign)
	var dens := _game.mimic.dens
	if place == _game.mimic.nest or dens.has(place):
		var hive := _sign("hive", place, dens.get(place, _game.mimic._sleeps_at()), 0.0, "", 0.0)
		hive.is_warm = place == _game.mimic.nest
		all.append(hive)
	for one in _game.carrion.all():
		if one.place == place:
			var body := _sign("body", place, one.x, 0.0, "", 0.4 if one.body.bagged == "" else 0.12)
			body.key = ("body " if one.body.bagged == "" else Undertaking.IN_BAG) + one.id # nobody sees who is in there
			all.append(body)
	var fought := _game.bullets.scars.fight_in(place)
	if fought > -INF:
		var brass: Array = _game.bullets.scars.in_place(place).brass
		if brass:
			var sign := _sign("brass", place, brass[-1][0], fought, SHOTS, 0.1)
			sign.key = "brass " + place
			all.append(sign)
	for one: Dictionary in _game.bullets.scars.seeping.in_place(place):
		var drips := _sign("drips", place, one.x, one.from, "", 0.2)
		drips.key = "drips " + one.id
		all.append(drips)
	for thing: Array in _game.squad.leads._things_in(place):
		all.append(_sign(thing[0], place, thing[1], 0.0, "", 0.05))
	_signs[place] = [all, _lived]
	return all


## Whether somebody knows whose tracks those are: their own, or of one they walk with.
func is_one_of_theirs(who: Person, by: String) -> bool:
	if by == who.id_of():
		return true
	if who is Folk:
		var band := band_of(who)
		return band != null and band.members.any(func(one: Folk) -> bool: return one.id_of() == by)
	return who is Soldier and _game.squad.everybody().any(func(man: Soldier) -> bool: return man.id_of() == by)


## Takes somebody out again, as if they had never been there. For tests and for the console.
func remove(one: Folk) -> void:
	var band := band_of(one)
	band.members.erase(one)
	if band.members.is_empty():
		bands.erase(band)
	if _held == one:
		_held = null
	people.erase(one)
	var group := _game.factions.of(one.faction)
	if group:
		group.members.erase(one)
	one.queue_free()


static func _sign(kind: String, place: String, x: float, at: float, who: String, bad: float) -> Dictionary:
	return {key = "%s %s %d" % [kind, place, roundi(x / 60.0)], kind = kind, x = x, at = at, who = who, bad = bad}


## People who stand together and do not hate each other tell each other what they know.
## With `in_turns` each place only now and then, see `is_turn_of`.
func _let_them_talk(in_turns := false) -> void:
	var by_place := {} # only those in one place can talk, so nobody is compared with the whole building
	for one: Soldier in everybody():
		if one.is_awake() and one.mind != null and one.mind.madness == "":
			by_place.get_or_add(one.place, []).append(one)
	for place: String in by_place:
		if not in_turns or _beat - _beat_before > FAR_STEP - 0.001 or is_turn_of(place.hash()):
			_let_talk(by_place[place])


func _let_talk(all: Array) -> void:
	for i in all.size():
		for j in range(i + 1, all.size()):
			var one: Soldier = all[i]
			var other: Soldier = all[j]
			if absf(one.x - other.x) > TALKS or one is not Folk and other is not Folk or greetings.wants_me(one) or greetings.wants_me(other):
				continue
			if stops.holds(one) or stops.holds(other) or stops.comes_first(one, other):
				continue
			var key := one.id_of() + " " + other.id_of()
			var is_old: bool = _game.traces.now() - _talked.get(key, -INF) < TALKS_EVERY
			if one.is_in_fight() or other.is_in_fight() or is_hostile(one, other) or is_hostile(other, one) or is_old and social.meet(one, other) or is_old:
				continue
			_talked[key] = _game.traces.now()
			var news := FolkTalk.new_to(one, other)
			var theirs := FolkTalk.new_to(other, one)
			var has_news := one.mind.talk_with(other.mind) > 0
			var lines: Array = (FolkTalk.between(_game, one, other, news) if news else FolkTalk.between(_game, other, one, theirs)) if has_news else []
			lines.append_array(_of_places(one, other))
			if lines:
				social.begin(one, other, lines, true)
				continue
			if has_news:
				for who: Soldier in [one, other]:
					if who is Folk:
						who.say(["Listen. You should know this.", "Keep it down. I'll tell you what I saw.", "You hear anything new?"].pick_random(), "talks", 1.0)
						break


## Where neither has to look for food any more. Soldiers don't search flats for it, so nobody tells them.
func _of_places(one: Soldier, other: Soldier) -> Array:
	if one is not Folk or other is not Folk:
		return []
	return one.mind.searched.lines_for(other) + other.mind.searched.lines_for(one)


## They talked to the survivor, and heard from them in return that somebody lives here who does no harm.
func tells_survivor(one: Folk) -> void:
	one.mind.senses.be_told("player", _game.level.scene_file_path, _game.survivor.world_x)
	if not one.memory.has("chatted"):
		one.memory.chatted = true
		one.mind.opinions.remember("chat", "player")
	company.talked(one, _game.survivor)


# --- wounds and deaths --------------------------------------------------------------------------------------------------

func was_hurt(one: Folk, by: Object) -> void:
	if by == null or by == one:
		return
	_game.event_log.was_hit(one, by)
	var id := id_of(by)
	one.memory.hurt_by = [id, KnownDeaths._name_of(by), KnownDeaths.side_of(by), _game.event_log.harm_of(one), reason_for(one, by)] # for whoever saw that, see KnownDeaths
	if one.faction != "survivors":
		_game.factions.offend(Factions.side_of(by), one.faction, WOUND)
	for other: Folk in band_of(one).members:
		if other.is_out() and (other == one or other.place == one.place):
			other.mind.senses.be_told(id, place_of(by), x_of(by))
	social.did(by, "shot", one)


## For good. The body lies there with what they had, and those who saw it remember.
func lose(one: Folk, by: Object) -> void:
	if one.does == Soldier.Does.DEAD:
		return
	if one is Runaway:
		_vanish(one, by)
		return
	var entry := _game.event_log.died(one, by)
	var why := reason_for(one, by)
	one.memory.died_of = {cause = entry.get("cause", ""), after = entry.get("after", "")} # the body shows that
	one.memory.killed_by = id_of(by) if by else "wounds" # for the console
	var band := band_of(one)
	var where := one.place
	var alone := not band.members.any(func(other: Folk) -> bool: return other != one and other.is_out() and other.place == where)
	var body := ShotFall.leave(_game, one, by).body
	_fill_pockets(one, body)
	_game.glowsticks.fall_off(one, _game.place_called(where), body.position.x)
	var is_known := false
	for witness: Soldier in everybody():
		if witness != one and witness.is_awake() and witness.place == where and _notices_death(witness, one, by):
			var saw_who := by != null and (witness == by or has_noticed(witness, by))
			is_known = is_known or saw_who and witness.faction == one.faction
			var known := witness.mind.deaths.saw(one, entry, by if saw_who else null, why)
			witness.mind.saw_death(where, one.x, alone, by is Mimic and saw_who, one.id_of(), known)
			thoughts.saw_die(witness, one, by if saw_who else null)
			var body_is := "body folk:" + str(one.data.id)
			witness.mind.found[body_is] = _game.traces.now() # they know where that is
			witness.mind.bodies[body_is] = [where, body.position.x]
	_others_saw(one, entry, by, why)
	teams.died(one, body)
	if by is Mimic:
		_game.findings.saw_death(where, one.x, alone)
	if by:
		if one.faction != "survivors" and is_known: # nobody speaks for them, they only have what each of them saw. Nor does a group know what none of them has seen
			_game.factions.offend(Factions.side_of(by), one.faction, DEATH)
		social.did(by, "killed", one)
	if by is Folk:
		band_of(by)._dead += 1
		by.mind.trauma.did_kill(one.id_of(), where)
	if by is Survivor or one.is_shown():
		_game.needs.take({"sanity": -0.2 if by is Survivor else -0.08})
	one.drop_light()
	one.die()
	one.comes_at = INF
	if _held == one:
		_held = null
	band.lost_somebody(by)
	if by is Mimic:
		by._takes_home.append([where, body.position.x, _game.traces.now() + Mimic.WANTS_DEAD])
		by.has_killed(one)


## One of the daughters of Garret Vance is gone, see Vanishing: nobody sees more than that, and there is no body. Whoever was there knows it.
func _vanish(one: Runaway, by: Object) -> void:
	var entry := _game.event_log.died(one, by)
	entry.note = "gone without a trace"
	one.memory.killed_by = id_of(by) if by else "wounds"
	if _held == one:
		_held = null
	partners.drop(one)
	custody.with.erase(one.id_of())
	for witness: Soldier in everybody():
		if witness != one and witness.is_awake() and witness.place == one.place and _notices_death(witness, one, by):
			witness.mind.be_scared(one.place, 0.6)
			thoughts.saw_die(witness, one, by if by and has_noticed(witness, by) else null)
			if witness is VanceMan and witness.is_father():
				family.is_found(one.id_of()) # there is nobody left to look for
	if one.is_shown():
		_game.needs.take({"sanity": -0.08})
		Vanishing.show_at(_game, one)
	_game.sounds.play_from(one.place, "vanishes", _game, one.x, 0.8)
	one.say(FamilyTalk.SCREAMS.pick_random(), "", 0.0)
	if by is Mimic or by is Convert or one.memory.get("found_by_it", false):
		family.is_taken(one)
	var band := band_of(one)
	one.drop_light()
	one.die()
	one.visible = false
	one.comes_at = INF
	band.lost_somebody(by)
	if by is Mimic:
		by.has_killed(one)


## Why somebody was killed, for DeathTalk.WHY. `shoots_for` says it beforehand, the rest shows in what they are to each other.
func reason_for(one: Person, by: Object) -> String:
	if by == null or by is Mimic or by is Convert:
		return ""
	var meant: Array = one.memory.get("shot_for", [])
	if meant and by is Person and meant[1] == by.faction and _game.traces.now() - meant[2] < MEANT_FOR:
		return meant[0]
	if by is Soldier and not by is Folk and _game.squad.rescue.infected.has(one.id_of()):
		return "blood"
	return "robbery" if KnownDeaths.side_of(by) == "robber" else ""


## Somebody of that faction is about to shoot this one, and that is the reason.
func shoots_for(one: Person, why: String, by: Person) -> void:
	one.memory.shot_for = [why, by.faction, _game.traces.now()]


## The survivor was there: nobody has to bring them that news. And what only looks like a person can be asked about it, too.
func _others_saw(one: Person, entry: Dictionary, by: Object, why: String) -> void:
	if one.place == _game.level.scene_file_path and one.is_shown() and not _game._dying and not _game.is_between_places() and absf(one.x - _game.survivor.world_x) < SEEN_BY_ME:
		seen_dying[one.id_of()] = true
	for other: Convert in _game.converts.alive():
		if other.place == one.place and other != by and absf(other.x - one.x) < SEEN_BY_ME:
			other.mind.deaths.saw(one, entry, null, why)


## One of the soldiers is dead. Whoever was there knows it, and nobody else until they are told or find him.
func soldier_dies(man: Soldier, by: Object, entry := {}) -> void:
	var why := reason_for(man, by)
	man.memory.died_of = {cause = entry.get("cause", ""), after = entry.get("after", "")}
	_others_saw(man, entry, by, why)
	for witness: Soldier in everybody():
		if witness != man and witness.mind and witness.is_awake() and witness.place == man.place and _notices_death(witness, man, by):
			witness.mind.trauma.loses(man.id_of(), "saw", man.place)
			witness.mind.deaths.saw(man, entry, by if by and (witness == by or has_noticed(witness, by)) else null, why)


## Seconds for which somebody still has in mind whom they just had before their eyes, and how near a death is heard in the dark.
const STILL_IN_MIND := 3.0
const HEARS_DEATH := 260.0


func has_noticed(who: Soldier, other: Object) -> bool:
	return who.mind.senses.since(id_of(other)) < STILL_IN_MIND


## In the same place is not enough: they had one of the two before their eyes or ears, or were so near that they heard it.
func _notices_death(witness: Soldier, one: Soldier, by: Object) -> bool:
	return witness.mind.senses.is_open(one.x) and (absf(witness.x - one.x) < HEARS_DEATH or has_noticed(witness, one) or by != null and has_noticed(witness, by))


## A resident's ID, if there is one, and what they carried.
func fill_pockets_of(about: Dictionary, pack: Array, body: Corpse) -> void:
	var has := (["other_id:" + str(about.name)] if Residents.has_id(about) and str(about.get("room", "")) else []) + pack
	body.carry(has)


func _fill_pockets(one: Folk, body: Corpse) -> void:
	var has := []
	if one is Civilian:
		fill_pockets_of(one.data, one.belongings() + ([FolkTorch.of(one)] if one.data.light else []), body)
		return
	if one.has_gun():
		var gun: Dictionary = Folk.GUNS[one.data.gun]
		# A pistol lies beside what was in it. In a long gun it stays, with a few more in a pocket.
		has.append(one.gun_code(one.kit.rounds if gun.carries else 0))
		has.append("%s:%d" % [gun.rounds, randi_range(2, 5) if gun.carries else clampi(int(one.kit.rounds), 1, 9)])
	for i in mini(2, int(one.kit.rations)):
		has.append("noodles")
	if one.kit.water > 0:
		has.append("water")
	has += one.things()
	body.carry(has)


## Somebody lies there with nobody left to help, and it is over them. See Squad.finish.
func finish(one: Folk) -> void:
	if one.is_out() and one.does == Soldier.Does.DOWN:
		if _game.mimic.grab.can_lift(one) and seize(one, true):
			return
		_game.sounds.play_from(one.place, "mimic_hunts", _game, one.x, 0.9)
		lose(one, _game.mimic)


## It ran right into them.
func run_over(one: Folk) -> void:
	if one.is_fit():
		_game.event_log.hurt(one, "mimic", _game.mimic)
		one.needs.levels.health -= 0.15
		one.be_struck(_game.mimic.x)
		if randf() < 0.45 or one.needs.levels.health < Folk.FALLS_AT:
			one.bring_down(randf_range(6.0, 20.0))


## It feels whom it touches, in the dark as well, and however still or low they are, whatever it was on its way to. The designer's rule: it
## goes for them at once, also when it has had enough or has converts for that. Whoever has plates on is too heavy to lift, so it
## runs them down.
func _mind_touch() -> void:
	var mimic := _game.mimic
	if _held or mimic.is_hurt() or mimic.looks_human() or mimic.state in [Mimic.State.AWAY, Mimic.State.SLEEP, Mimic.State.GRAB, Mimic.State.HURT, Mimic.State.CHARGE, Mimic.State.LASH, Mimic.State.BLIND, Mimic.State.FLEE, Mimic.State.WITHDRAW]:
		return
	for one in everybody():
		if one.place != mimic.place or absf(one.x - mimic.x) > TOUCHES or not one.is_awake() and not one is Folk or _game.building.is_barred(one.place, one.x, mimic.x):
			continue
		mimic.senses.notice(one.id_of(), one.place, one.x, "felt")
		mimic.hunt.bumps_into(one)
		if not Grab.is_armoured(one):
			if seize(one, true):
				return
		elif mimic.state != Mimic.State.PURSUE and mimic.attack_men() and mimic.state == Mimic.State.PURSUE:
			mimic._begin_charge(one.x)
			return


## It gets hold of somebody. Those beside them shoot it off them, or they get free, or it is too late.
func _mind_grip() -> void:
	var mimic := _game.mimic
	if _held:
		if _held.does != Soldier.Does.HELD:
			_held = null
		elif mimic.grab.is_deadly(): # their neck is broken, and the rest is only how they fall
			pass
		elif mimic.grab.has(_held) and mimic.state != Mimic.State.HURT: # somebody drove it off before that
			var free := _held
			_held = null
			mimic.grab.let_go()
			free.memory.was_held = true
			free.mind.trauma.was_held(free.place)
			free.start(Soldier.Does.STANDS)
		elif _held._for >= HELD_FOR:
			var one := _held
			_held = null
			var near := everybody().filter(func(other: Soldier) -> bool: return other != one and other.is_awake() and other.place == one.place and absf(other.x - one.x) < 500.0 and (other is not Folk or other.can_shoot()) and not is_hostile(other, one))
			if _surely or randf() < (DIES if one.can_shoot() else DIES_UNARMED) - HELP * near.size() - (0.1 if one.data.vest else 0.0) + (0.15 if one.needs.levels.health < 0.5 else 0.0) - KNOWING_HELPS * one.mind.insight():
				if mimic.grab.has(one):
					_held = one
					mimic.hold_somebody(Grab.ENDS)
					mimic.grab.kill(func() -> void: lose(one, mimic))
				else:
					lose(one, mimic)
			else:
				mimic.grab.let_go()
				mimic.be_flashed(1.6)
				one.memory.was_held = true # it shows in the blood, see Rescue
				one.mind.trauma.was_held(one.place)
				_game.event_log.hurt(one, "mimic", mimic)
				one.needs.levels.health -= 0.3
				one.needs.wound(0.3)
				one.start(Soldier.Does.STANDS)
				one.be_struck(mimic.x, 2)
				if one.needs.levels.health < Folk.FALLS_AT:
					one.bring_down()
		else:
			mimic.keep_hold(HELD_FOR - _held._for + 0.2)
		return
	if mimic.state != Mimic.State.PURSUE:
		return
	for one: Folk in alive():
		if (one.is_fit() or one.does == Soldier.Does.SLEEPS) and one.does != Soldier.Does.FLINCHES and one.place == mimic.place and absf(one.x - mimic.x) < GRABS and seize(one):
			return


## It takes hold of somebody right in front of it, whatever it was doing. Without body armor they are lifted by the throat, see
## Grab, and most of them do not survive that: nobody does with `surely`. It takes them out of their beds and off the floor too.
## False when it cannot.
func seize(one: Folk, surely := false) -> bool:
	var mimic := _game.mimic
	if _held or not (one.is_fit() or one.does in [Soldier.Does.SLEEPS, Soldier.Does.DOWN]) or one.place != mimic.place or mimic.state in [Mimic.State.AWAY, Mimic.State.GRAB, Mimic.State.FLEE, Mimic.State.WITHDRAW]:
		return false
	if one is Runaway: # it only makes her disappear
		mimic.hold_somebody(HELD_FOR * 0.5)
		noise(one.place, one.x, 1.4, one)
		lose(one, mimic)
		return true
	_held = one
	_surely = surely
	var lies := mimic.grab.how_lies(one)
	one.start(Soldier.Does.HELD)
	one.mind.senses.be_told(Mind.IT, mimic.place, mimic.x, 1.0)
	mimic.hold_somebody(HELD_FOR + 0.2)
	if mimic.grab.can_lift(one):
		mimic.grab.seize(one, lies)
	_game.sounds.play_from(one.place, "mimic_hunts", _game, one.x, 0.8)
	noise(one.place, one.x, 1.4, one)
	return true


## What it does when somebody is right there, also on its way to something else: it notices them, and makes up its mind about
## them, once. Either it goes for them, or it stops, looks them over and walks on. After a while, or hungrier, it thinks again.
func _mind_it(delta: float) -> void:
	_it_minds -= delta
	if _it_minds > 0.0:
		return
	_it_minds = IT_MINDS
	var mimic := _game.mimic
	if mimic.is_hurt() or mimic.is_here() and _game.survivor.is_free() and mimic.sure > 0.3 or not mimic.state in [Mimic.State.ROAM, Mimic.State.LISTEN, Mimic.State.SEARCH, Mimic.State.LEAVE, Mimic.State.LURK, Mimic.State.SPY, Mimic.State.GO, Mimic.State.LURE, Mimic.State.TRACK, Mimic.State.VISIT, Mimic.State.WAITS_IN]:
		return
	var one: Folk
	for other: Folk in alive(): # whom it sees, hears or smells right now
		if (other.is_fit() or other.does == Soldier.Does.SLEEPS) and other.place == mimic.place and mimic.senses.since(other.id_of()) < JUST_NOW and absf(other.x - mimic.x) < 460.0 and (one == null or absf(other.x - mimic.x) < absf(one.x - mimic.x)) and not _game.building.is_barred(other.place, other.x, mimic.x):
			one = other
	if one == null:
		return
	if mimic.hunt.is_short() and mimic.attack_men(): # that is what it is out for
		return
	var had := int(mimic.hunt.is_sated())
	var prey := 0.0 if one.can_shoot() else maxf(RUNS_FROM_IT[had] if one.is_running() else 0.0, BESIDE_IT[had] if absf(one.x - mimic.x) < CLOSE else 0.0)
	var before: Array = _judged.get(one.id_of(), [-INF, 0.0, true])
	if prey > (before[3] if before.size() > 3 else 0.0): # once for each of the two
		_judged[one.id_of()] = [before[0], before[1], before[2], prey]
		if randf() < prey and _goes_for(one):
			return
	if (_game.traces.now() - before[0]) * _game.clock.seconds_per_hour < JUDGES_AGAIN and mimic.hunger.level < before[1] + 0.15:
		if not before[2] and absf(one.x - mimic.x) < LOOKS_OVER: # near enough now to see what it lets be
			before[2] = true
			mimic.look_over(one)
		return
	var many := band_of(one).fit().filter(func(other: Folk) -> bool: return other.place == one.place).size()
	var wants: float = (IT_WANTS + 0.3 * mimic.anger + (0.2 if mimic.hunger.is_hungry() else 0.0) + (0.12 if many < 2 else 0.12 + (0.0 if band_of(one).living and band_of(one).living.is_shared() else GROUP_TEMPTS * (many - 1)))) * band_of(one).tempts(mimic.hunger)
	if mimic.hunt.is_sated():
		wants *= LETS_LIVE
	if randf() < 1.0 - pow(1.0 - clampf(wants, 0.0, 1.0), WEIGHS) and _goes_for(one):
		return
	_judged[one.id_of()] = [_game.traces.now(), mimic.hunger.level, false, prey]


## It has made up its mind about that one, also when it would let them live.
func _goes_for(one: Folk) -> bool:
	_game.mimic.hunt.fancies = one.id_of()
	return _game.mimic.attack_men()


# --- the soldiers and those who are their enemies ---------------------------------------------------------------------------

## The monster goes for people whom it has noticed within so many seconds.
const JUST_NOW := 2.0
## So long a soldier looks where he heard that.
const LOOKS_ROUND := 3.0


## In place of what the soldiers were doing: true while one of them has an enemy among the people in sight. With
## `only_faces` they are too busy for anybody but an open face.
func soldiers_fight(delta: float, only_faces := false) -> bool:
	if people.is_empty() and _game.converts.alive().is_empty() and _game.parasites.alive().is_empty():
		return false
	var fights := false
	for man: Soldier in _game.squad.everybody():
		var is_apart := _game.squad.vanguard.has(man) # what those two run into is not a fight of the others
		if not man.is_awake() or man.does in [Soldier.Does.HELD, Soldier.Does.CLIMBS, Soldier.Does.LANDS, Soldier.Does.CARRIES]:
			continue
		var foe: Node2D = null
		for one: Person in alive() + _game.converts.alive():
			if one.place == man.place and (one is Convert or not only_faces and (one.does != Soldier.Does.DOWN or _game.squad.rescue.is_enemy(one))) and man.mind.senses.has(one.id_of()) and is_hostile(man, one) and (foe == null or absf(one.x - man.x) < absf(foe.x - man.x)):
				foe = one
		for one: Parasite in _game.parasites.alive():
			if one.place == man.place and one.can_be_hit() and man.mind.senses.has(one.id_of()) and (foe == null or absf(one.x - man.x) < absf(foe.x - man.x)):
				foe = one
		if foe == null:
			for one: Convert in _game.converts.alive(): # he heard a face tear open, and looks where that was
				var known := man.mind.senses.last_known(one.id_of())
				if known and known.place == man.place and known.how == "heard" and man.mind.senses.since(one.id_of()) < LOOKS_ROUND and absf(known.x - man.x) > 4.0:
					fights = fights or not is_apart
					if is_apart:
						_game.squad.vanguard.shoots_at_others()
					man.facing = signf(known.x - man.x)
					if not man.does in [Soldier.Does.AIMS, Soldier.Does.FLINCHES, Soldier.Does.FALLS]:
						man.start(Soldier.Does.AIMS)
			continue
		fights = fights or not is_apart
		if is_apart:
			_game.squad.vanguard.shoots_at_others()
		if man.does in [Soldier.Does.RELOADS, Soldier.Does.FLINCHES, Soldier.Does.FALLS]:
			continue
		man.facing = signf(foe.x - man.x) if foe.x != man.x else man.facing
		if not man.does in [Soldier.Does.AIMS, Soldier.Does.SHOOTS]:
			man.start(Soldier.Does.AIMS)
		elif man.is_ready() and (man.does == Soldier.Does.SHOOTS or man._for > 0.5) and man.fire():
			_game.squad._sound_shots(man)
			_game.mimic.hear_people(man.place, man.x, Squad.SHOT_LOUD, man.id_of())
			_game.bullets.fire_at(man, man.place, _game.squad.muzzle_of(man), foe, "p12_hers" if man.look == "pilot" else "mp5", man.burst, (1.25 if light_at(foe.place, foe.x) > 0.5 else 1.0) * (Convert.THEY_AIM if foe is Convert else 1.0) * Cast.of(man.look, "aim"))
	return fights and delta >= 0.0


# --- who holds what -------------------------------------------------------------------------------------------------------

## A fight in that place is over.
func has_ended(place: String, won: Band, lost: String, dead: int) -> void:
	if outcomes and outcomes[-1].place == place and outcomes[-1].won == won.faction() and _game.traces.now() - outcomes[-1].at < 0.3: # the same one
		outcomes[-1].dead = maxi(outcomes[-1].dead, dead)
		return
	outcomes.append({place = place, at = _game.traces.now(), won = won.faction(), lost = lost, dead = dead})
	if outcomes.size() > SHOWN:
		outcomes.pop_front()


## Whose home a place is, or null.
func holder_of(place: String) -> Band:
	var short := Building.home_of(Building.short(place))
	for band in bands:
		if band.leader() is NightGuard and short == Police.post() and custody.head_count() > 0: # it is theirs, he has a bunk there
			continue
		if (band.home == short or band.living and short in band.living.also) and band.is_alive() and not (band.living and Living.WAYS[band.living.way].get("guest", false)):
			return band
	return null


## By floor: which factions have a home there.
func floors() -> Dictionary:
	var all := {}
	for band in bands:
		if band.home and band.is_alive():
			all.get_or_add(_game.building.floor_of(Building.place(band.home)), []).append(band.faction())
	if _game.building.camp:
		all.get_or_add(_game.squad.rests_on(), []).append("military")
	return all


# --- hours at once, and keeping it ------------------------------------------------------------------------------------------

## The survivor slept. Everybody lives through the same hours, half an hour at a time.
func pass_hours(hours: float) -> void:
	if people.is_empty():
		_game.toxic_air.gas.run(_game.traces.now())
		return
	var left := hours
	var hour := _game.clock.hour - hours
	while left > 0.0:
		var part := minf(left, 0.5)
		_game.board.behind = left
		for band in bands:
			band.skip(part, fposmod(hour, 24.0))
		_game.toxic_air.pass_hours(_game, part)
		_meet_in_passing(part)
		_game.converts.meet_in_passing(part)
		social.pass_hours(part)
		hour += part
		left -= part
	_game.board.behind = 0.0
	_last = _game.traces.now()


## Bands that hate each other and are in the same place shoot it out, and it finds some of those who are alone.
func _meet_in_passing(hours: float) -> void:
	for i in bands.size():
		for j in range(i + 1, bands.size()):
			var one := bands[i]
			var other := bands[j]
			if one.fit() and other.fit() and one.place() == other.place() and one.place() != _game.shown_place() and (is_hostile(one.leader(), other.leader()) or is_hostile(other.leader(), one.leader())):
				one.shoot_it_out(other)
	var mimic := _game.mimic
	if mimic.is_hurt() or mimic.state == Mimic.State.AWAY:
		return
	for band in bands:
		if band.is_alive() and _game.building.floor_of(band.place()) == _game.building.floor_of(mimic.place) and band.place() != _game.shown_place():
			var strength := band.strength()
			if randf() < 0.05 * hours * band.fit().size() * (2.0 if band.wants != Band.Wants.REST else 1.0) * (band.living.hidden() if band.living else 1.0) / (0.6 + strength):
				band.is_found_by_it()


func to_save() -> Dictionary:
	return {civilians = Civilians.of(people), people = people.map(func(one: Folk) -> Dictionary: return one.to_save()), bands = bands.map(func(band: Band) -> Dictionary: return band.to_save()), outcomes = outcomes.duplicate(true), seen_dying = seen_dying.duplicate(), looted = looted.duplicate(), social = social.to_save(), custody = custody.to_save(), arrests = arrests.to_save(), holding = holding.to_save(), stops = stops.to_save(), partners = partners.to_save(), armory = armory.to_save(), quartermaster = quartermaster.to_save(), watch_gear = watch_gear.to_save(), ascent = ascent.to_save(), withdrawal = withdrawal.to_save(), police_radio = police_radio.to_save(), door_rounds = door_rounds.to_save(), important = important.to_save(), teams = teams.to_save(), company = company.to_save(), groups = groups.to_save(), greetings = greetings.to_save(), briefing = briefing.to_save(), quarrels = quarrels.to_save(), family = family.to_save(), ransom = ransom.to_save(),
		minds = _game.squad.everybody().map(func(man: Soldier) -> Dictionary: return man.mind.to_save())}


## Somebody who is no longer in the data is gone, and somebody new begins as if the game had just begun for them.
func from_save(kept: Dictionary) -> void:
	for each: Dictionary in kept.get("people", []):
		var one := person(each.get("id", ""))
		if one and (each.get("place", "") == "" or Flats.exists(each.place)):
			one.from_save(each)
			if one.is_out():
				_game.place_called(one.place)
	partners.from_save(kept.get("partners", {})) # they have bands of their own
	for each: Dictionary in kept.get("bands", []):
		for band in bands:
			if band.id == each.id:
				band.from_save(each)
	social.from_save(kept.get("social", {}))
	custody.from_save(kept.get("custody", {}))
	arrests.from_save(kept.get("arrests", {}))
	holding.from_save(kept.get("holding", {}))
	stops.from_save(kept.get("stops", {}))
	armory.from_save(kept.get("armory", {}))
	quartermaster.from_save(kept.get("quartermaster", {}))
	watch_gear.from_save(kept.get("watch_gear", {}))
	ascent.from_save(kept.get("ascent", {}))
	withdrawal.from_save(kept.get("withdrawal", {}))
	police_radio.from_save(kept.get("police_radio", {}))
	door_rounds.from_save(kept.get("door_rounds", {}))
	important.from_save(kept.get("important", {}))
	teams.from_save(kept.get("teams", {}))
	company.from_save(kept.get("company", {}))
	groups.from_save(kept.get("groups", {}))
	greetings.from_save(kept.get("greetings", {}))
	briefing.from_save(kept.get("briefing", {}))
	quarrels.from_save(kept.get("quarrels", {}))
	family.from_save(kept.get("family", {}))
	ransom.from_save(kept.get("ransom", {}))
	outcomes = kept.get("outcomes", []).duplicate(true)
	seen_dying = kept.get("seen_dying", {}).duplicate()
	looted = kept.get("looted", {}).duplicate()
	var minds: Array = kept.get("minds", [])
	var men := _game.squad.everybody()
	for i in mini(minds.size(), men.size()):
		men[i].mind.from_save(minds[i])
	social.know_their_own() # a game from before they did
	_held = null


## For the console.
func doing() -> PackedStringArray:
	var lines := PackedStringArray()
	for band in bands:
		lines.append(band.words())
		for one in band.members:
			lines.append("   %s: %s, %s at %d   health %d   sanity %d   %s" % [one.called, Soldier.Does.keys()[one.does].to_lower(), Building.short(one.place) if one.place else "not here", one.x, one.needs.levels.health * 100.0, one.needs.levels.sanity * 100.0, one.mind.words()])
	for one: Dictionary in outcomes.slice(-3):
		lines.append("day %d: %s won against %s in %s, %d dead" % [int(one.at / 24.0), one.won, one.lost, Building.short(one.place), one.dead])
	return lines
