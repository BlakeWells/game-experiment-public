class_name VanceFamily
extends RefCounted
## The rich family of floor 22 (`game.alife.family`): Garret Vance, CFO of Vanguard Security Inc, his daughters Alice and Kathrine,
## and two men of the company who guard them. They are in every game that was dealt, whoever else is. Their mother is dead.
##
## The daughters are the first to run off, one up and one down, see Runaway and RunawayLife. Garret looks for them, gets his
## intercom to work and calls for help over it, see DeedsOfFamily. For everybody who wants to know about them: `father`, `daughters`,
## `missing`, `calls`, `is_heard_by`. Nothing here tells anybody where a daughter is. That they have to see or hear.
##
## The girls are children, so nothing gruesome is ever shown of them, alive or not: whoever gets one of them only makes her
## disappear, see Vanishing. There is no body and nothing to search. Hours later she may come back as one of the Mimic's own, see
## TurnedDaughter.

const HOME := "apt_2202"
const FATHER := "resident_garret_vance"
const ALICE := FamilyTalk.ALICE
const KATHRINE := FamilyTalk.KATHRINE
const DAUGHTERS := [ALICE, KATHRINE]
const GUARDS := ["resident_marcus_stroud", "resident_dorian_pryce"]
## What each kind has on top of what every resident gets, by the line `family` in texts/residents.txt.
const ENTRIES := {
	"father": {does = "heads_family", gun = "p12", rounds = 12, papers = true, picks = false, light = true, gun_light = true, cares = true, vest = false, loud = 0.9, careful = 0.2, brave = 0.5, aim = 0.3, curious = 0.3, temper = 0.6,
		sleeps = [0.0, 6.0], pack = ["water", "noodles", "beans"]},
	"guard": {does = "guards_family", gun = "p12", rounds = 12, papers = true, picks = false, light = true, gun_light = true, cares = false, vest = false, loud = 0.4, careful = 0.35, brave = 0.7, aim = 0.5, curious = 0.4, temper = 0.35,
		knows = ["guns"], pack = ["water", "beans"]},
	"up": {does = "runs_off", papers = false, picks = false, light = false, cares = false, loud = 1.0, careful = 0.0, brave = 0.75, curious = 0.9, temper = 0.2, eats = 0.7, sleeps = [3.0, 7.0], pack = ["water", "water", "noodles", "noodles"]},
	"down": {does = "runs_off", papers = false, picks = false, light = false, cares = false, loud = 1.0, careful = 0.0, brave = 0.6, curious = 0.8, temper = 0.2, eats = 0.7, sleeps = [3.0, 7.0], pack = ["water", "water", "noodles", "noodles"]},
}
## The stairs with furniture on them.
const HEAPS := [["stairs_22", "stairs_23"], ["stairs_20", "stairs_21"]]
## The exit door of floor 24.
const EXIT := ["hall_24_south", "stairs_low"]
## Game hours until one that was taken comes back, and how long after that she still may, if there is no room for her yet.
const COMES_BACK := Vector2(2.0, 5.0)
const TRIES_FOR := 60.0
## What Garret gives for the first one that somebody brings back, and for the second.
const REWARD := ["p12:12", "p12_magazine:12", "p12_magazine:12", "bullets_45:4"]
const REWARD_AGAIN := ["bandage", "beans", "water"]
## How often Garret goes out himself as well, how many hours without any of his men make him go, and how long he waits for one who
## is said to be on her way.
const GOES_HIMSELF := 0.15
## Hours after which the man at the door and the one inside change, and for how long they go after one of the family.
const CHANGES := 3.0
const FOLLOWS_FOR := 0.4
## Where the two violet lamps lie in the flat, and where they go.
const VIOLET_LIES := [1650.0, 1700.0]
const VIOLET_STANDS := [1610.0, 2150.0]
## How likely a neighbor behind a door hears who took her in, for how many hours people know such things, how close they have to be
## to be asked, and when they are asked again.
const HEARS_IT := 0.5
const REMEMBERS := 14.0
const ASKS_WITHIN := 260.0
const ASKS_AGAIN := 5.0
const ALONE_AFTER := 5.0
const WAITS_FOR_HER := 3.0
## The share of the games in which his intercom is burnt through.
const BROKEN := 0.6

## By id of a daughter: the hour in which she comes back as something else, and where she was taken.
var taken := {}
## The same for those who did.
var came_back := {}
## What Garret said over the intercom: [{to = "police" or "army", at, about = ids of the daughters, answered}], the newest last.
var calls := []
## Ids of daughters for whom the survivor has had something already.
var rewarded := []
## And those whom the survivor has brought home.
var brought := []
## Those of whom Garret has told the survivor.
var told_me := []
var _thanks_for := ""
var _game: Game


func _init(game: Game) -> void:
	_game = game


static func is_one(about: Dictionary) -> bool:
	return about.get("family", "") != ""


## Their entry in the game, see Civilians.
static func complete(about: Dictionary, one: Dictionary) -> void:
	about.merge(ENTRIES[one.family].duplicate(true), true)
	about.family = one.family
	about.important = "vance" # for the soldiers and the police, see Important
	about.faction = "survivors"
	about.band = about.id # each goes about alone
	if one.family == "father" and hash([Flats.seed_now, "scrap"]) % 100 < 35:
		about.pack.append("electric_scrap")


## The company built the door between the stairs and floor 22 and the exit door of floor 24, and its card opens both. They fall shut behind them. The girls also squeeze
## through the furniture on the stairs. For Walking.
static func gets_past(game: Game, who: Object, here: String, there: String) -> bool:
	if not who is VanceMan and not who is Runaway:
		return false
	here = Building.short(here)
	there = Building.short(there)
	if game.building._is_locked_out(here, there) or game.building.exit_shut and here in EXIT and there in EXIT:
		return true
	return who is Runaway and HEAPS.any(func(both: Array) -> bool: return here in both and there in both)


# --- who there is ---------------------------------------------------------------------------------------------------------

func father() -> VanceMan:
	var one := _game.alife.person(FATHER)
	return one as VanceMan if one and one.is_out() else null


func daughters() -> Array:
	return DAUGHTERS.map(func(id: String) -> Folk: return _game.alife.person(id)).filter(func(one: Folk) -> bool: return one != null and one.is_out())


## Everybody of them who is alive, the guards as well.
func all() -> Array:
	return _game.alife.alive().filter(func(one: Folk) -> bool: return is_one(one.data) and one.is_out())


## Whether there is anybody left in the flat to answer for them.
func is_somebody_home() -> bool:
	return all().any(func(one: Folk) -> bool: return Building.home_of(Building.short(one.place)) == HOME)


## The daughters of whom Garret does not know where they are. That one is gone for good nobody has told him.
func missing() -> Array:
	var him := father()
	return him.memory.get("misses", []) if him else []


func misses(id: String) -> void:
	var him := father()
	if him and not id in him.memory.get_or_add("misses", []):
		him.memory.misses.append(id)
		him.memory.missed_since = _game.traces.now()
		him.memory.team = randi_range(1, 2)
		him.memory.goes_himself = randf() < GOES_HIMSELF


func is_found(id: String) -> void:
	var him := father()
	if him:
		him.memory.get_or_add("misses", []).erase(id)
		him.memory.get_or_add("held", {}).erase(id)


# --- where the two men stand ----------------------------------------------------------------------------------------------------

## Of those who are not out looking for a daughter one stands at the door and one is inside. They change every CHANGES hours. So does
## one who is alone.
func is_inside(guard: Folk) -> bool:
	var free := guards().filter(func(one: Folk) -> bool: return one.is_fit() and one.memory.get("sent_for", "") == "")
	return (free.find(guard) + int(_game.traces.now() / CHANGES)) % 2 == 1


## Whom he stays with: Garret, else a daughter who is at home. As far as he knows: [place, x], or [] when nobody is left.
func ward_of(guard: Folk) -> Array:
	var all_: Array = ([father()] if father() else []) + daughters().filter(func(girl: Folk) -> bool: return girl is Runaway and (girl as Runaway).is_back_home())
	for one: Folk in all_:
		if one.place == guard.place:
			return [one.place, one.x]
		var known := guard.mind.senses.last_known(one.id_of())
		if known and _game.traces.now() - known.at < FOLLOWS_FOR:
			return [known.place, known.x]
	return [Building.place(HOME), _game.building.width(Building.place(HOME)) * 0.42] if all_ else []


# --- lamps -----------------------------------------------------------------------------------------------------------------------

## Two violet ones lie folded in their flat, left over from some show of the company. To them those are lamps like others.
func deals_lights(uv: UvLamps) -> void:
	if not Flats.exists(Building.place(HOME)):
		return
	for x: float in VIOLET_LIES:
		uv.put(Building.place(HOME), x).flat = HOME


# --- who has seen them ---------------------------------------------------------------------------------------------------------

## Somebody has opened for her. Whoever stands in that hall saw it, and whoever is at home there may have heard it: she is loud.
func is_seen_going_in(girl: Runaway, room: String, hall: String) -> void:
	for who: Folk in _game.alife.alive():
		if not who is Civilian or who == girl or not who.is_awake():
			continue
		var home := Building.home_of(Building.short(who.place))
		var lives_there: bool = home != room and Building.ROOMS.has(home) and Building.place(Building.ROOMS[home][1]) == hall
		if home == room or who.place == hall and who.mind.senses.has(girl.id_of()) or lives_there and randf() < HEARS_IT:
			who.memory.get_or_add("girls_seen", {})[girl.id_of()] = {room = room, at = _game.traces.now()}


## What somebody can say about her: {room, at} when they know who took her in, {place, x, at} when they saw or heard her, or {}.
func clue_of(who: Folk, id: String) -> Dictionary:
	var seen: Dictionary = who.memory.get("girls_seen", {}).get(id, {})
	var known := who.mind.senses.last_known(id)
	var is_fresh: bool = not seen.is_empty() and _game.traces.now() - seen.at < REMEMBERS
	if known and _game.traces.now() - known.at < REMEMBERS and (not is_fresh or known.at > seen.at + 0.1 and Building.home_of(Building.short(known.place)) != seen.room):
		return {place = known.place, x = known.x, at = known.at}
	return seen if is_fresh else {}


func tells_of(who: Folk, id: String) -> String:
	var clue := clue_of(who, id)
	var girl := first_name(id)
	if clue.is_empty():
		return (FamilyTalk.SAW_NOTHING.pick_random() as String).format({girl = girl})
	if clue.has("room"):
		if Building.home_of(Building.short(who.place)) == clue.room:
			return (FamilyTalk.SAW_HER.here.pick_random() as String).format({girl = girl})
		return (FamilyTalk.SAW_HER.room.pick_random() as String).format({girl = girl, number = clue.room.trim_prefix("apt_")})
	return (FamilyTalk.SAW_HER.floor.pick_random() as String).format({girl = girl, floor = _game.building.floor_of(clue.place)})


## His men and Garret ask whoever they meet on the way.
func _asks_around(man: Folk) -> void:
	var id: String = man.memory.get("sent_for", "") if not (man as VanceMan).is_father() else missing()[0] if missing() and man.living().job.get("deed", "") == "family_search" else ""
	if id == "" or not man.is_awake() or man.is_in_fight() or man.is_talking():
		return
	for who: Folk in _game.alife.alive():
		if who.place != man.place or not who is Civilian or is_one(who.data) or not man.mind.senses.has(who.id_of()) or absf(who.x - man.x) > ASKS_WITHIN or who.is_talking() or not who.is_fit() or not who.is_awake() or who.is_in_fight():
			continue
		var asked: Dictionary = man.memory.get_or_add("asked_about", {})
		if _game.traces.now() - asked.get(who.id_of(), -INF) < ASKS_AGAIN:
			continue
		asked[who.id_of()] = _game.traces.now()
		_game.speech.exchange([[man, (FamilyTalk.ASKS_AROUND.pick_random() as String).format({girl = first_name(id)})], [who, tells_of(who, id)]])
		var clue := clue_of(who, id)
		if clue:
			man.memory.clue = clue.merged({id = id})
		return


## Garret has told the survivor about them.
func am_told() -> void:
	told_me = missing().duplicate()


## The one about whom the survivor can ask people, or "".
func sought_by_me() -> String:
	for id: String in told_me:
		if id in missing():
			return id
	return ""


# --- somebody holds her -----------------------------------------------------------------------------------------------------------

## Somebody has told Garret in which flat she is held. His men go there.
func is_told_held(id: String, room: String) -> void:
	var him := father()
	if him:
		him.memory.get_or_add("held", {})[id] = room
		if not id in missing():
			misses(id)


# --- Garret sends his men after them -----------------------------------------------------------------------------------------

## The two men of his company, those who are alive.
func guards() -> Array:
	return all().filter(func(one: Folk) -> bool: return one.data.family == "guard")


func searchers(id: String) -> Array:
	return guards().filter(func(one: Folk) -> bool: return one.memory.get("sent_for", "") == id)


## Whether one of them is alive, as far as Garret knows.
func has_men() -> bool:
	var him := father()
	return him != null and not GUARDS.all(func(id: String) -> bool: return not him.mind.deaths.of(id).is_empty())


## Mostly he stays in the flat, at the intercom. He goes when he feels like it, when he knows that both of his men are dead, or when
## none of them has come by for hours.
func goes_himself() -> bool:
	var him := father()
	if him == null:
		return false
	if him.memory.get("goes_himself", false) or not has_men():
		return true
	return him.memory.get("sent_at", -INF) < him.memory.get("missed_since", 0.0) and _game.traces.now() - him.memory.get("missed_since", INF) > ALONE_AFTER


## Whether one of his men hears him: in the same place, or outside the door of the flat while he is inside.
func _hears(him: VanceMan, guard: Folk) -> bool:
	if not guard.is_awake() or not guard.is_fit() or guard.is_in_fight() or guard.is_talking() or him.is_talking():
		return false
	return guard.place == him.place or him.place == Building.place(HOME) and guard.place == Building.place(Building.ROOMS[HOME][1])


## One of them for a daughter, or both when they look for the same one and he thinks of it. The girl nobody looks for comes first.
func _sends_them(him: VanceMan) -> void:
	for guard: Folk in guards():
		if not _hears(him, guard):
			continue
		var found: String = guard.memory.get("found", "")
		if found:
			guard.memory.erase("found")
			if found in missing():
				him.memory.get_or_add("comes_home", {})[found] = _game.traces.now()
				_game.speech.exchange([[guard, (FamilyTalk.GUARD_HAS_HER.pick_random() as String).format({girl = first_name(found)})], [him, FamilyTalk.IS_TOLD.pick_random()]])
				return
		var gone := missing()
		var sent: String = guard.memory.get("sent_for", "")
		if sent and not sent in gone: # she is back, and he did not know
			guard.memory.erase("sent_for")
			_game.speech.exchange([[him, (FamilyTalk.CALLS_THEM_OFF.pick_random() as String).format({girl = first_name(sent)})], [guard, FamilyTalk.GUARD_RELIEVED.pick_random()]])
			return
		if sent and searchers(sent).size() > 1 and gone.any(func(id: String) -> bool: return searchers(id).is_empty()): # the other one is gone too
			guard.memory.erase("sent_for")
			guard.memory.erase("has_report")
			sent = ""
		if sent and guard.memory.get("has_report", false):
			guard.memory.erase("has_report")
			_game.speech.exchange([[guard, (FamilyTalk.GUARD_REPORTS.pick_random() as String).format({girl = first_name(sent)})], [him, FamilyTalk.SENDS_AGAIN.pick_random()]])
			return
		gone = gone.filter(func(id: String) -> bool: return _game.traces.now() - him.memory.get("comes_home", {}).get(id, -INF) > WAITS_FOR_HER)
		if sent or gone.is_empty():
			continue
		gone.sort_custom(func(a: String, b: String) -> bool: return searchers(a).size() < searchers(b).size())
		var id: String = gone[0]
		if searchers(id).size() >= (him.memory.get("team", 1) if gone.size() == 1 else 1):
			continue
		guard.memory.sent_for = id
		guard.memory.clue = {room = him.memory.held[id], at = _game.traces.now(), id = id} if him.memory.get("held", {}).has(id) else {}
		guard.memory.search_at = 0
		guard.memory.looked = 0
		him.memory.sent_at = _game.traces.now()
		_game.event_log.note("daughter", "%s sends %s to look for %s" % [him.called, guard.called, first_name(id)], guard.place)
		_game.speech.exchange([[him, (FamilyTalk.SENDS[id].pick_random() as String).format({name = guard.surname()})], [guard, FamilyTalk.IS_SENT.pick_random()]])
		guard.living().stop()
		return


static func first_name(id: String) -> String:
	return "Alice" if id == ALICE else "Kathrine"


## "Alice", or "Alice and Kathrine".
static func names_of(ids: Array) -> String:
	return " and ".join(ids.map(first_name))


# --- calls for help ---------------------------------------------------------------------------------------------------------

## Whether somebody would hear him over the intercom of his flat, if that works.
func is_heard_by(whom: String) -> bool:
	if whom == "army":
		var army := _game.factions.event("sealed_door") as SealedDoorEvent
		return army != null and army.is_listening()
	return _officer() != null


## An officer at the desk of the checkpoint, where their intercom is.
func _officer() -> Officer:
	var post := Police.post()
	if post == "":
		return null
	for one: Folk in _game.alife.alive():
		if one is Officer and one.is_fit() and one.is_awake() and not one.is_in_fight() and Building.home_of(Building.short(one.place)) == Building.home_of(Building.short(Building.place(post))):
			return one
	return null


## He has them on the line. They answer, and the officer who does knows from then on whom to look for.
func calls_for_help(by: VanceMan, whom: String) -> void:
	var about := missing().duplicate()
	var important: Object = _game.alife.get("important")
	if important: # they answer in their own words, and act on it
		var by_whom: String = important.family_calls(by)
		calls.append({to = {"military": "army", "police": "police"}.get(by_whom, whom), at = _game.traces.now(), about = about, answered = by_whom != ""})
		return
	var call := {to = whom, at = _game.traces.now(), about = about, answered = is_heard_by(whom)}
	calls.append(call)
	var kind := "girls" if about else "home"
	var line := (FamilyTalk.CALLS[whom][kind].pick_random() as String).format({girls = names_of(about)})
	by.say(line, "", 0.0)
	_on_the_air(line, by.place)
	_game.mimic.calls.hears_line(by.place, by.x)
	if not call.answered:
		return
	var answer := (FamilyTalk.ANSWERS[whom][kind].pick_random() as String).format({girls = names_of(about), name = by.surname()})
	if whom == "police":
		var officer := _officer()
		_game.speech.exchange([[officer, answer]])
		_tells_who_is_there(by, officer, about)
	_said_back(answer, by.place)


## The police have one of them already.
func _tells_who_is_there(by: VanceMan, officer: Officer, about: Array) -> void:
	for id: String in about:
		var girl := _game.alife.person(id)
		if girl and girl.is_out() and girl.place == officer.place:
			var line := (FamilyTalk.IS_HERE.pick_random() as String).format({girl = first_name(id)})
			_game.speech.exchange([[officer, line], [girl, FamilyTalk.AT_POLICE.pick_random()]])
			_said_back(line, by.place)
			is_found(id)


## Whoever has an intercom that works hears him in between. He presses the button for all of them.
func _on_the_air(line: String, from: String) -> void:
	var intercom := VoiceCall.near(_game)
	if intercom and _game.level.scene_file_path != from and intercom.can_speak(_game):
		intercom.speak(_game, line)


## Their answer, out of the intercom beside him.
func _said_back(line: String, place: String) -> void:
	if _game.shown_place() != place:
		return
	var intercom := RoomCalls.intercom_in(_game.place_called(place))
	if intercom:
		_game.speech.say_from(line, place, intercom.position.x, Intercom.SPEAKS[1], Speech.How.RADIO)


# --- one of the daughters is taken, and comes back ----------------------------------------------------------------------------

## By the Mimic or by one of its own.
func is_taken(one: Folk) -> void:
	taken[one.id_of()] = {place = one.place, x = one.x, at = _game.traces.now() + randf_range(COMES_BACK.x, COMES_BACK.y)}


func _let_come_back() -> void:
	for id: String in taken.keys():
		var about: Dictionary = taken[id]
		if _game.traces.now() < about.at:
			continue
		if _game.traces.now() > about.at + TRIES_FOR or not GameMap.has_converts():
			taken.erase(id)
			continue
		var place: String = _game.mimic.nest if _game.mimic.nest else about.place
		if place == _game.shown_place() or Cast.of("convert", "most") <= 0.0: # they do not count, but with none at all they stay away, too
			continue
		taken.erase(id)
		came_back[id] = _game.traces.now()
		_game.converts.make_daughter(id.trim_prefix(Civilians.ID), place, _game.building.width(place) / 2.0)


# --- brought home by the survivor ------------------------------------------------------------------------------------------------

func run() -> void:
	if taken:
		_let_come_back()
	for girl: Folk in daughters(): # an officer has brought her there
		if girl is Runaway and Custody._is_here(girl):
			(girl as Runaway).run_of().stage = "police"
	for man: Folk in guards() + ([father()] if father() else []):
		_asks_around(man)
	for guard: Folk in guards():
		for girl: Folk in daughters():
			if guard.memory.get("sent_for", "") == girl.id_of() and girl.place == guard.place and guard.is_awake() and guard.mind.senses.has(girl.id_of()) and not guard.is_in_fight() and not _game.alife.partners.has(girl) and girl is Runaway:
				(girl as Runaway).meets_searcher(guard as VanceMan)
	var him := father()
	if him == null or not him.is_awake():
		return
	if not him.is_in_fight():
		_sends_them(him)
	for girl: Folk in daughters():
		if girl.place != him.place or not him.mind.senses.has(girl.id_of()) and not girl.mind.senses.has(FATHER) or him.is_in_fight():
			continue
		if _game.alife.partners.has(girl):
			_is_brought_back(him, girl)
		elif girl.id_of() in missing() and girl is Runaway:
			if (girl as Runaway).run_of().stage in ["walks_home", "back"]: # one of his men has found her
				is_found(girl.id_of())
				_game.speech.exchange([[him, (FamilyTalk.HAS_HER_AGAIN.pick_random() as String).format({girl = first_name(girl.id_of())})]])
			else:
				(girl as Runaway).meets_searcher(him)


func _is_brought_back(him: VanceMan, girl: Folk) -> void:
	var id := girl.id_of()
	_game.alife.partners.drop(girl)
	(girl as Runaway).is_home_again()
	is_found(id)
	him.mind.opinions.remember("brought_girl", "player")
	him.memory.erase("spoke_harshly")
	him.memory.met = true
	_thanks_for = id
	if not id in brought:
		brought.append(id)
	him.living().stop()
	him.look_at_survivor()
	_game.speech.exchange([[girl, FamilyTalk.HOME_AGAIN[id].pick_random()], [him, (FamilyTalk.HAS_HER_BACK.pick_random() as String).format({girl = first_name(id)})]])


## Whether he still has something to say to the survivor about that.
func owes_thanks() -> bool:
	return _thanks_for != ""


func is_thanked() -> void:
	_thanks_for = ""


func thanks_for() -> String:
	return first_name(_thanks_for) if _thanks_for else ""


## What is left to give, and it is handed over. A captain of the police gets their word instead, see `moves_down`.
func gives_reward() -> void:
	var things: Array = REWARD if rewarded.is_empty() else REWARD_AGAIN
	rewarded.append(_thanks_for)
	for code: String in things:
		var item := Item.new(code)
		if not _game.inventory.take([item], 0):
			Stash.drop(_game.level, item, _game.survivor.world_x + 24.0)
	is_thanked()


func can_be_asked_down() -> bool:
	return Police.post() != "" and _game.alife.custody.has_method("moves_in")


## All of them who are there go to the base of the police, as long as there is room.
func move_down() -> int:
	var many := 0
	is_thanked()
	for one: Folk in all():
		if one is Runaway and one.place != father().place or not _game.alife.custody.call("has_room", true):
			continue
		if _game.alife.custody.call("moves_in", one):
			one.memory.moved_down = true
			many += 1
	return many


func to_save() -> Dictionary:
	return {taken = taken.duplicate(true), came_back = came_back.duplicate(), calls = calls.duplicate(true), rewarded = rewarded.duplicate(), brought = brought.duplicate(), thanks_for = _thanks_for}


func from_save(kept: Dictionary) -> void:
	taken = kept.get("taken", {}).duplicate(true)
	came_back = kept.get("came_back", {}).duplicate()
	calls = kept.get("calls", []).duplicate(true)
	rewarded = kept.get("rewarded", []).duplicate()
	brought = kept.get("brought", []).duplicate()
	_thanks_for = kept.get("thanks_for", "")
