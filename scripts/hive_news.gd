class_name HiveNews
extends RefCounted
## What somebody knows about where the monster sleeps, its hive. Every Mind has one (`mind.hive`). They know nothing until they
## see what it lies on, see it asleep, follow the trail of a body that was dragged there up to its door, or are told by
## somebody who knew. It moves (Mimic.leaves_hive and Mimic._migrates) and nobody is told: then they stay wrong until they see the old
## one cold, or hear something newer.
##
## Most people want nothing on that floor any more, see `shuns` and KeepOut. The bravest and the starving go all the same, and
## so does whoever is on the way out of the building (Deed.dares). Whoever lives there looks for another flat. Soldiers attack it
## when it is on the floor of their outpost, see Objectives.

## Hours after which nobody goes by it any more, when nothing new is heard of it.
const KEEPS := 120.0
## With this much nerve they do not care what sleeps there. About one in ten.
const DARES := 0.7
## The last mark of a trail lies at most so far before the door it went through, or a little behind it.
const BEFORE_DOOR := 170.0
const PAST_DOOR := 40.0
## Marks made within so many hours belong to one trail.
const ONE_TRAIL := 1.0
## What is newer by less than this is the same news.
const SAME := 0.02

const ROOMS := {"laundry": "in the laundry room", "storage": "in a storage room", "maintenance": "in the maintenance room", "vending": "in the snack room", "machine": "in the generator room", "mailroom": "in the mail room"}

## {place, x, at, how, by}, or {}: `at` is the hour when somebody last saw that it is there.
var known := {}
## Old ones by place: when somebody saw them cold.
var cold := {}
var _who: Person
var _game: Game


func _init(game: Game, who: Person) -> void:
	_game = game
	_who = who


func knows() -> bool:
	return not known.is_empty() and _game.traces.now() - known.at < KEEPS


## The floor of it, or 0.
func floor_of_it() -> int:
	return _game.building.floor_of(known.place) if knows() else 0


# --- finding it ------------------------------------------------------------------------------------------------------------

## They stand before what it lies on, warm or cold, or see it sleep there. True when that is news to them.
func sees(place: String, x: float, is_warm: bool) -> bool:
	var now := _game.traces.now()
	if not is_warm:
		var is_new := not cold.has(place)
		cold[place] = now
		if known and known.place == place:
			known = {}
			return true
		return is_new
	var knew: bool = knows() and known.place == place and known.how == "saw"
	cold.erase(place)
	known = {place = place, x = x, at = now, how = "saw", by = ""}
	if not knew:
		_understands()
	return not knew


## The marks of a body that was dragged through a hall. It only ever takes them home, so where they end at a door that is the
## place. True when they understand that.
func follows(place: String, x: float) -> bool:
	if knows() or not _game.building.is_hall(place):
		return false
	var trail := _game.traces.strange_in(place).filter(func(mark: Dictionary) -> bool: return mark.kind in ["drag", "smear"] and mark.side != 0.0)
	for mark: Dictionary in trail:
		var goes := -signf(mark.side) # it walks backwards
		if absf(mark.x - x) > 1.0 or trail.any(func(other: Dictionary) -> bool: return signf(other.side) == signf(mark.side) and absf(other.at - mark.at) < ONE_TRAIL and (other.x - mark.x) * goes > 1.0):
			continue
		for room: String in Building.ROOMS:
			var gap: float = (Building.ROOMS[room][2] - mark.x) * goes
			var path := Building.place(room)
			if Building.place(Building.ROOMS[room][1]) == place and gap > -PAST_DOOR and gap < BEFORE_DOOR and mark.at > cold.get(path, -INF) and not _goes_on(place, mark.x, goes, absf(gap)):
				known = {place = path, x = _game.building.width(path) / 2.0, at = mark.at, how = "found", by = ""}
				_understands()
				return true
	return false


## Whether there is another way on that is as near to the end of the trail as the door: a vent, the stairs, the next hall. Then it
## tells nothing.
func _goes_on(place: String, x: float, goes: float, door: float) -> bool:
	return _game.building.ways(place).any(func(way: Array) -> bool:
		var gap: float = (way[1] - x) * goes
		return way[3] != Building.Way.DOOR and gap > -PAST_DOOR and absf(gap) <= door + PAST_DOOR)


## They look at the spot where they took it to be, and there is nothing.
func misses(place: String) -> void:
	if known and known.place == place and known.how != "saw":
		cold[place] = _game.traces.now()
		known = {}


## Somebody says so. It is as old as it was, and they do not believe it of a place that they, or the other one, saw cold since then.
func is_told(place: String, x: float, at: float, by: String) -> bool:
	if _who is Convert or at <= cold.get(place, -INF) or knows() and at <= known.at + SAME or _game.traces.now() - at >= KEEPS:
		return false
	var knew: bool = knows() and known.place == place
	known = {place = place, x = x, at = at, how = known.how if knew else "told", by = known.by if knew else by}
	_wants_to_move()
	return not knew


func hears_from(other: HiveNews) -> int:
	if _who is Convert:
		return 0
	var told := 0
	for place: String in other.cold:
		if other.cold[place] > cold.get(place, -INF):
			cold[place] = other.cold[place]
			if known and known.place == place and known.at < cold[place]:
				known = {}
				told += 1
	if other.is_news_to(self) and is_told(other.known.place, other.known.x, other.known.at, other._who.id_of()):
		told += 1
	return told


## Whether the other one does not know yet what they know. To be asked before they talk, see FolkTalk.
func is_news_to(other: HiveNews) -> bool:
	return knows() and known.at > other.cold.get(known.place, -INF) and (not other.knows() or other.known.place != known.place and known.at > other.known.at + SAME)


## They found it out themselves: the others should know.
func _understands() -> void:
	var words := "%s finds its hive on floor %d, %s" if known.how == "saw" else "%s follows a trail and thinks its hive is on floor %d, %s"
	_game.event_log.note("mimic", words % [_who.called, _game.building.floor_of(known.place), room_words(known.place)], _who.place)
	_who.mind.be_scared(known.place, 0.3)
	_who.mind.keep_for_others("hive", known.place, known.x)
	_game.sightings.noted(_who, "hive", known.place, known.x)
	_wants_to_move()


# --- what they make of it ---------------------------------------------------------------------------------------------------

## Whether they want nothing in that place because of what sleeps on its floor. Their own flat is still behind a door.
func shuns(place: String) -> bool:
	if known.is_empty() or _who is not Civilian or _who is Officer or _who is Convert or Building.is_outside(place) or _game.building.floor_of(place) != floor_of_it():
		return false
	var life := (_who as Civilian).living()
	return _who.mind.nerve() < DARES and not _who.mind.keep_out._starves() and (life == null or life.band.home == "" or life.home_path() != Building.place(Building.home_of(Building.short(place))))


## They live on its floor, and do not want to.
func is_neighbor() -> bool:
	var life := (_who as Civilian).living() if _who is Civilian else null
	return knows() and life != null and life.band.home != "" and _game.building.floor_of(life.home_path()) == floor_of_it() and _who.mind.nerve() < DARES


## Not before they have seen something better, see DeedsOfHome.Scout.
func _wants_to_move() -> void:
	if _who is Officer or not is_neighbor():
		return
	var life := (_who as Civilian).living()
	if life.is_guest() or life.must_go or life.band.leader() != _who:
		return
	life.must_go = true
	life.next_home = ""
	if _who.is_awake():
		_who.say(["It sleeps on this floor. I can't stay here.", "Right here, on my own floor. I have to find something else."].pick_random(), "hive", 1.0)


## "in 2303", "in the laundry room". Everybody says it with "sleeps on floor 23" before it, that is how the survivor
## understands it, see Findings.hears.
static func room_words(place: String) -> String:
	var room := Building.home_of(Building.short(place))
	if Building.is_apartment(room) and Building.ROOMS.has(room):
		return "in %s" % Building.ROOMS[room][0]
	for kind: String in ROOMS:
		if room.begins_with(kind):
			return ROOMS[kind]
	return "in one of the back rooms"


func to_save() -> Dictionary:
	return {known = known.duplicate(), cold = cold.duplicate()}


func from_save(kept: Dictionary) -> void:
	known = kept.get("known", {}).duplicate()
	cold = kept.get("cold", {}).duplicate()
