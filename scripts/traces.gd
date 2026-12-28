class_name Traces
extends RefCounted
## What the survivor leaves behind, in every place of the building: scuffs, sweat, hair, blood. Each mark has a
## number, and whoever goes from one to the next higher one follows the survivor. They fade with the hours, and can
## be wiped away: see wiping.gd. Anything may add marks: `add(place, x, kind, strength)`.
## Most are gone after a minute or two. A few plain ones stay for hours, more of them the worse the survivor is off.
## A mimic that has read a mark takes it away, see `learn`: what it says is then in the head of the mimic.

## `lasts` is in hours of the game, `smells` is how plain it is to a mimic, `wipes` the seconds to get rid of it.
const KINDS := {
	"scuff": {name = "Scuff mark", lasts = 0.5, smells = 0.8, wipes = 0.9},
	"print": {name = "Footprint", lasts = 0.35, smells = 0.7, wipes = 0.9},
	"sweat": {name = "Sweat", lasts = 0.8, smells = 1.0, wipes = 0.7},
	"hair": {name = "A hair", lasts = 24.0, smells = 0.45, wipes = 0.5},
	"blood": {name = "Blood", lasts = 30.0, smells = 1.4, wipes = 1.9},
	"bloody": {name = "Bloody footprint", lasts = 12.0, smells = 1.0, wipes = 1.4}, # see bloody_soles.gd
	"wet": {name = "Wet print", lasts = 0.3, smells = 0.6, wipes = 0.7},
	"dirt": {name = "Dirty print", lasts = 5.0, smells = 0.7, wipes = 1.1},
	"ooze": {name = "Black print, sticky", lasts = 6.0, smells = 1.5, wipes = 1.4},
	"touch": {name = "Smudged fingerprints", lasts = 3.0, smells = 0.6, wipes = 0.6},
	"litter": {name = "Something stepped on", lasts = 12.0, smells = 0.7, wipes = 0.7}, # see litter.gd: that is what one sees and clears away
	"run": {name = "Skid mark, somebody ran", lasts = 0.8, smells = 0.0, wipes = 0.8},
}
## What the mimic leaves: `foot` where it goes, `drag` where it pulled a body along. It never follows these.
const STRANGE := {
	"foot": {name = "A bare foot. Too long.", lasts = 4.0},
	"drag": {name = "Something bled, and was dragged", lasts = 72.0},
	"smear": {name = "Blood. Somebody was dragged through here", lasts = 16.0},
	"ooze": {name = "Something black. It moves a little", lasts = 48.0},
}
const MOST_STRANGE := 90
## Hours until blood is dry.
const DRIES := 3.5
## No place keeps more than this. The faintest goes first.
const MOST := 20
## Marks of the same kind this close together are one.
const TOGETHER := 12.0
## Whoever runs leaves a skid mark every so many pixels, and one on each side of a corner or a door. Plain to anybody who
## looks at the floor, but a mimic goes by its nose and gets nothing from them. No place keeps more than so many.
const SKIDS := 130.0
const SKIDS_AT_DOOR := 26.0
const MOST_SKIDS := 16
## All other people together have as much room again, or theirs would push out those of the survivor.
const MOST_OTHERS := 24
## Prints with blood under them are counted for themselves too, or one body would push out all the other marks.
const MOST_BLOODY := 40
const ON_THEIR_OWN := {"run": MOST_SKIDS, "bloody": MOST_BLOODY}
## The line of each foot.
const FEET := [313.0, 319.0]
## These smell while they are wet.
const BLOODY := ["blood", "bloody"]
## What people make out on the floor and follow.
const SEEN := ["run", "blood", "bloody", "print", "wet", "dirt", "litter"]
## Too faint for a mimic.
const FAINT := 0.12
## Too faint for people to make anything of.
const TELLS := 0.25
## How far apart two marks may be for a mimic to get from one to the next.
const GAP := 700.0
## One mark in so many, at best and at worst, is a plain one that lasts this many times longer.
const PLAIN := Vector2(0.06, 0.35)
const PLAIN_LASTS := 10.0
## Reading a mark also tells all about the older ones this close to it.
const READS := 700.0
## How often hands leave something on a door or a piece of furniture.
const TOUCHES := 0.15
## Pixels between marks, from and to.
const SCUFFS := Vector2(520.0, 840.0)
const PRINTS := Vector2(600.0, 960.0)
const DRIPS := Vector2(640.0, 1040.0)
const HAIRS := Vector2(5200.0, 9600.0)
const BLEEDS := Vector2(300.0, 110.0)
const SOLES := 40.0
## Grime in an hour, what being soaked adds, pixels in a duct for all of it, and what a bottle of water takes off again.
const GRIMES := 0.012
const SWEATS_IN := 0.06
const DUCTS := 9000.0
const RINSES := 0.5
const RINSED_FOR := 1.5
const STINKS := 0.75
## Walking leaves this part of what sprinting does, sneaking this. Clean shoes leave less, dirty ones more.
const WALKING := 0.4
const SNEAKING := 0.05
const SHOES := Vector2(0.5, 1.8)
## Pixels in the building until the shoes are as dirty as they get, what rubble adds, and from where it shows.
const DIRTY_AFTER := 32000.0
const RUBBLE := 0.25
const FILTHY := 0.6
## Freshly washed, this much of the sweat and hair is left.
const WASHED := 0.12
## Seconds at a sprint until sweat drips, and seconds until it stops.
const HEATS := 7.0
const COOLS := 45.0

## For each place its marks: n, who, kind, x, y, at (hours since the first day), lasts (hours), strong (0 to 1), side
## and shape. `who` is "player" for the survivor. Others who walk about leave their own. Who that was only the mimic can tell,
## and survivors with enough perception, see `left_by`.
var marks := {}
## Marks that were wiped away, for as long as they would have lasted. Only the cleverest still find those, see Stats.
var covered := {}
## The same for the mimic's. Their `who` is whoever left it or, for "drag" and "smear", whoever bled.
var strange := {}
## For each place, by person, the bed that smells of them: {x, at}. It smells so for a day or two, see ItsSleepers.
var beds := {}
## How many marks there have ever been.
var count := 0
## 0 is dry, 1 is soaked.
var heat := 0.0
## The shoes, from 0, clean, to 1.
var dirt := 0.0
## The body itself, from 0, washed, to 1. Grows with the hours, with sweat, and in the ducts.
var grime := 0.15
var _grime_at := -1.0
## In hours since the first day.
var washed_until := 0.0
var _soles := ""
var _soles_left := 0
var _to := {"scuff": 60.0, "sweat": 80.0, "hair": 500.0, "blood": 20.0, "soles": 20.0, "skid": 20.0}
var _ran := false
var _place := ""
var _x := 0.0
var others := OtherTracks.new(self)
## The same marks as a nose takes them: one trail for each person.
var trails: Trails
var _game: Game


func _init(game: Game) -> void:
	_game = game
	trails = Trails.new(self, game)


func sleeps(place: String, x: float, who := "player") -> void:
	beds.get_or_add(place, {})[who] = {x = x, at = now()}


## The sheets are off that bed, and the smell goes with them. True when there was any.
func airs(place: String, x: float) -> bool:
	var here: Dictionary = beds.get(place, {})
	var gone := here.keys().filter(func(who: String) -> bool: return absf(here[who].x - x) < InBed.NEAR)
	for who: String in gone:
		here.erase(who)
	return not gone.is_empty()


func width(place: String) -> float:
	return _game.building.width(place)


## `side` is the way somebody was going: -1, 1, or 0 for unknown.
func add(place: String, x: float, kind: String, strength := 1.0, side := 0.0, who := "player", plain := false) -> void:
	if trails.is_time_to_clear():
		_tidy()
	count += 1
	var lasts: float = KINDS[kind].lasts * (PLAIN_LASTS if plain else 1.0)
	var here: Array = marks.get_or_add(place, [])
	for mark: Dictionary in here:
		if mark.kind == kind and whose(mark) == who and absf(mark.x - x) < TOGETHER:
			mark.merge({n = count, at = now(), lasts = maxf(lasts, mark.get("lasts", 0.0)), strong = maxf(mark.strong * left(mark), strength), side = side}, true)
			trails.note(place, mark)
			return
	var is_step := kind == "bloody"
	var foot := 0 # left and right in turn
	for mark: Dictionary in here:
		if is_step and mark.kind == kind and whose(mark) == who:
			foot = 1 - mark.get("foot", 0)
	here.append({n = count, who = who, lasts = lasts, kind = kind, x = x, y = (FEET[foot] if is_step else randf_range(311.0, 324.0)) - _height(place, x), at = now(), strong = strength, side = side, shape = count % 1000 if is_step else randi() % 1000})
	if is_step:
		here[-1].foot = foot
	trails.note(place, here[-1])
	if kind in ON_THEIR_OWN:
		var same := here.filter(func(mark: Dictionary) -> bool: return mark.kind == kind and (whose(mark) == "player") == (who == "player"))
		if same.size() > ON_THEIR_OWN[kind]:
			here.erase(same[0])
		return
	var alike := here.filter(func(mark: Dictionary) -> bool: return not mark.kind in ON_THEIR_OWN and (whose(mark) == "player") == (who == "player"))
	if alike.size() > (MOST if who == "player" else MOST_OTHERS):
		var least: Dictionary = alike[0]
		for mark: Dictionary in alike:
			if smell(mark) < smell(least):
				least = mark
		here.erase(least)


## `blood` is how much of that is under a foot, from 0 to 1. `who` as in `strange`: somebody's id, or that of a body.
func add_strange(place: String, x: float, kind: String, strength: float, side: float, blood := 0.0, who := "") -> void:
	var here: Array = strange.get_or_add(place, [])
	for mark: Dictionary in here:
		if mark.kind == kind and mark.get("who", "") == who and absf(mark.x - x) < TOGETHER * 1.5:
			mark.merge({at = now(), strong = maxf(mark.strong, strength), side = side, blood = maxf(mark.get("blood", 0.0), blood)}, true)
			return
	here.append({kind = kind, who = who, blood = blood, x = x, y = randf_range(311.0, 322.0) - _height(place, x), at = now(), strong = strength, side = side, shape = randi() % 1000})
	if here.size() > MOST_STRANGE:
		var feet := here.filter(func(mark: Dictionary) -> bool: return mark.kind == "foot")
		here.erase(feet[0] if feet else here[0])


## Marks lie on the steps where there are some.
func _height(place: String, x: float) -> float:
	return _game.place_called(place).height_at(x) if _game.is_loaded(place) else 0.0


func strange_in(place: String) -> Array:
	return strange.get(place, [])


## How much of one of those is left, from 1 to 0.
func strange_left(mark: Dictionary) -> float:
	return clampf(1.0 - (now() - mark.at) / STRANGE[mark.kind].lasts, 0.0, 1.0)


## The next few steps leave prints of this kind: "wet" after water, "dirt" after rubble.
func step_in(kind: String, steps := 8) -> void:
	_soles = kind
	if kind == "dirt":
		_dirty(RUBBLE)
	_soles_left = steps


func clean_shoes() -> void:
	dirt = 0.0
	_game.bloody_soles.clean("player")
	if _soles == "dirt":
		_soles_left = 0


## After a shower: hardly any sweat and hair for so many hours.
func washed(hours: float) -> void:
	washed_until = maxf(washed_until, now() + hours)
	heat = 0.0
	grime = 0.0
	_game.survivor.stains.clear()


## A bottle of water and a rag: not a shower, but it helps for a while.
func rinsed() -> void:
	washed_until = maxf(washed_until, now() + RINSED_FOR)
	heat *= 0.4
	grime = maxf(0.0, grime - RINSES)
	step_in("wet", 5)


## How the body looks and smells.
func grime_words() -> String:
	if grime < 0.2:
		return "Clean enough."
	if grime < 0.45:
		return "I could use a wash."
	return "Grey streaks down my neck, and I smell." if grime < STINKS else "I can smell myself. So can it."


func _mind_grime() -> void:
	var hours := maxf(0.0, now() - _grime_at) if _grime_at >= 0.0 else 0.0
	_grime_at = now()
	grime = minf(1.0, grime + hours * (GRIMES + SWEATS_IN * heat))
	if grime >= STINKS and hours > 0.0:
		_game.needs.take({"sanity": -0.008 * hours})


func is_washed() -> bool:
	return now() < washed_until


func _dirty(by: float) -> void:
	var before := dirt
	dirt = clampf(dirt + by, 0.0, 1.0)
	if before < FILTHY and dirt >= FILTHY:
		_game.say("My shoes leave dirt everywhere.")


func now() -> float:
	return _game.clock.day * 24.0 + _game.clock.hour


## How much of a mark time has left, from 1 to 0.
func left(mark: Dictionary) -> float:
	return clampf(1.0 - age(mark) / mark.get("lasts", KINDS[mark.kind].lasts), 0.0, 1.0)


## In hours.
func age(mark: Dictionary) -> float:
	return maxf(0.0, now() - mark.at)


static func whose(mark: Dictionary) -> String:
	return mark.get("who", "player")


## The name of whoever left a mark, or bled: "" for the survivor, Mind.IT for the mimic, and "somebody" when nobody knows them.
func name_of(who: String) -> String:
	if who in ["player", Mind.IT]:
		return "" if who == "player" else Mind.IT
	if who.begins_with("convert:"):
		var career := who.trim_prefix("convert:")
		var one := Convert.resident(career)
		if one:
			return one.name
		if Careers.ALL.has(career):
			return "%s %s" % [Careers.first_name(career, Residents.is_woman(career)), Careers.surname(career)]
		who = career # one of the soldiers, see TurnedSoldier
	var id := who.trim_prefix("folk:").trim_prefix("fallen:")
	for one: Person in (_game.alife.people as Array) + _game.squad.everybody():
		if one.id_of() == id:
			return one.called
	for one: Dictionary in _game.squad.fallen:
		if one.look == id:
			return one.called
	if id == "soldier": # from games that were saved before every man left his own
		return "a soldier"
	var body := _game.carrion.called(who)
	return "my neighbour from 2504" if body and body.body.is_neighbour() and who == "hallway:Corpse" else "somebody"


## Who that was, in one sentence, for those who can tell. "" when there is nothing to say.
func left_by(mark: Dictionary, is_strange: bool) -> String:
	if not is_strange:
		var name_of_them := name_of(whose(mark))
		if name_of_them == "":
			return "My own"
		if whose(mark).begins_with("convert:"):
			return "From whatever looks like " + name_of_them
		return "From " + name_of_them
	var who: String = mark.get("who", "")
	if who == "":
		return "It left this" if mark.kind == "foot" else ""
	var name_of_them := name_of(who)
	if name_of_them == "somebody" and mark.kind in ["drag", "smear"]:
		return ""
	if mark.kind in ["drag", "smear"]:
		return "My own blood" if who == "player" else "This was " + name_of_them
	return "It left this" if who == Mind.IT else "From whatever looks like " + name_of_them


## Somebody has read it: it is gone, and so are the older ones of the same person around it. What it says comes back:
## who, place, x, side, at and n.
func learn(place: String, mark: Dictionary) -> Dictionary:
	var who := whose(mark)
	for all: Dictionary in [marks, covered]:
		if all.has(place):
			all[place] = all[place].filter(func(one: Dictionary) -> bool:
				return whose(one) != who or one.n > mark.n or absf(one.x - mark.x) > READS)
	trails.forget(place, who, mark.n)
	return {who = who, place = place, x = mark.x, side = mark.side, at = mark.at, n = mark.n}


## Brooms and the like: each mark between two spots goes with this chance. Blood stays longer than that.
## Only those of `kinds`, if any are given.
func scrub(place: String, from_x: float, to_x: float, share := 1.0, kinds := []) -> int:
	var before := in_place(place)
	marks[place] = before.filter(func(mark: Dictionary) -> bool:
		return kinds and not mark.kind in kinds or mark.x < minf(from_x, to_x) or mark.x > maxf(from_x, to_x) or randf() > share * (0.5 if mark.kind in BLOODY else 1.0))
	var gone := before.filter(func(mark: Dictionary) -> bool: return not marks[place].has(mark))
	_cover(place, gone)
	if share > 0.5:
		trails.wipe(place, from_x, to_x)
	return gone.size()


## All blood between two spots is mopped up, whoever it is from, and what was dragged through it.
func mop(place: String, from_x: float, to_x: float) -> void:
	scrub(place, from_x, to_x, 2.0, BLOODY) # 2, because blood holds on twice as long
	if strange.has(place):
		strange[place] = strange[place].filter(func(mark: Dictionary) -> bool: return not mark.kind in Scars.DRAGGED or mark.x < from_x or mark.x > to_x)


## Hands on something, a door or a drawer.
func touch(place: String, x: float) -> void:
	if _game.building.knows(place) and randf() < TOUCHES * Stats.leaves() * _game.inventory.leaves("touch"):
		add(place, x, "touch", 0.7, 0.0)


## Whether the next mark is one of those that last.
func _is_plain(runs: bool) -> bool:
	var bad := (untidy() - 1.0) * 0.4 + dirt * 0.4 + (0.25 if runs else 0.0)
	return randf() < lerpf(PLAIN.x, PLAIN.y, clampf(bad, 0.0, 1.0))


func smell(mark: Dictionary) -> float:
	return mark.strong * (wet(mark) if mark.kind in BLOODY else left(mark)) * KINDS[mark.kind].smells


## How fresh blood still is, from 1 to 0. Dry, it smells of nothing.
func wet(mark: Dictionary) -> float:
	return clampf(1.0 - (now() - mark.at) / DRIES, 0.0, 1.0)


func in_place(place: String) -> Array:
	return marks.get(place, [])


func remove(place: String, mark: Dictionary) -> void:
	in_place(place).erase(mark)
	_cover(place, [mark])
	trails.wipe(place, mark.x - TOGETHER, mark.x + TOGETHER)


func _cover(place: String, gone: Array) -> void:
	var here: Array = covered.get_or_add(place, [])
	here.append_array(gone)
	covered[place] = here.slice(-MOST)


## Where the trail goes on under what was wiped away, for somebody of that level: [place, mark], or []. `who` as in `near`.
func next_covered(place: String, x: float, after: int, level: int, who := "") -> Array:
	if level < Stats.SEES_COVERED:
		return []
	var spots := [[place, x, 0.0]]
	for way: Array in _game.building.ways(place):
		if absf(way[1] - x) < GAP and not _game.building.is_barred(place, x, way[1]):
			spots.append([way[0], way[2], absf(way[1] - x)])
	var best := []
	for spot: Array in spots:
		for mark: Dictionary in covered.get(spot[0], []):
			if mark.n > after and who in ["", whose(mark)] and KINDS[mark.kind].smells > 0.0 and left(mark) > 0.0 and spot[2] + absf(mark.x - spot[1]) < GAP and (best.is_empty() or mark.n > best[1].n) and not _game.building.is_barred(spot[0], spot[1], mark.x) and Stats.finds_covered(level, mark):
				best = [spot[0], mark]
	return best


## The one with this number, if nobody has read it yet.
func forget(place: String, number: int) -> void:
	for mark: Dictionary in in_place(place).filter(func(one: Dictionary) -> bool: return one.n == number):
		remove(place, mark)


## Whether a mimic would follow it: those that it made itself are no prey.
func _is_prey(mark: Dictionary) -> bool:
	return not whose(mark).begins_with("convert:")


## The newest mark close to a spot that is newer than `after`, or an empty one. Blood is noticed from further off.
## `who` for the marks of only one person.
func near(place: String, x: float, reach: float, after := 0, who := "") -> Dictionary:
	var best := {}
	for mark: Dictionary in in_place(place):
		if mark.n > after and who in ["", whose(mark)] and absf(mark.x - x) < reach * maxf(1.0, KINDS[mark.kind].smells * 1.5) and smell(mark) > FAINT and _is_prey(mark) and (best.is_empty() or mark.n > best.n) and not _game.building.is_barred(place, x, mark.x):
			best = mark
	return best


## Where the trail goes on from here, also through doors, round corners and over stairs: [place, mark], or []. `who` as in `near`.
func next(place: String, x: float, after: int, who := "") -> Array:
	var best := []
	for mark: Dictionary in in_place(place):
		if mark.n > after and who in ["", whose(mark)] and absf(mark.x - x) < GAP and smell(mark) > FAINT and _is_prey(mark) and (best.is_empty() or mark.n > best[1].n) and not _game.building.is_barred(place, x, mark.x):
			best = [place, mark]
	for way: Array in _game.building.ways(place):
		var far := absf(way[1] - x)
		if far > GAP or _game.building.is_barred(place, x, way[1]):
			continue
		for mark: Dictionary in in_place(way[0]):
			if mark.n > after and who in ["", whose(mark)] and far + absf(mark.x - way[2]) < GAP * 1.3 and smell(mark) > FAINT and _is_prey(mark) and (best.is_empty() or mark.n > best[1].n):
				best = [way[0], mark]
	return best


## The newest track from here on that people can see and that is newer than `after`, also round a corner, over the stairs or
## behind an open door: [place, mark], or []. Whoever does not know tracks well, by `level`, may take one that leads back.
func tracks_ahead(place: String, x: float, after: int, level := Stats.MOST) -> Array:
	var best := []
	var spots := [[place, x, 0.0]]
	for way: Array in _game.building.ways(place):
		if absf(way[1] - x) < GAP and not _game.building.is_barred(place, x, way[1]) and not Building.is_duct(way[0]):
			spots.append([way[0], way[2], absf(way[1] - x)])
	for spot: Array in spots:
		for mark: Dictionary in in_place(spot[0]):
			if mark.n > after and mark.kind in SEEN and whose(mark) == "player" and left(mark) * mark.strong > 0.25 and spot[2] + absf(mark.x - spot[1]) < GAP and (best.is_empty() or mark.n > best[1].n) and not _game.building.is_barred(spot[0], spot[1], mark.x):
				best = [spot[0], mark]
	if best and not Stats.finds_way(level, age(best[1])):
		var ahead: float = signf(best[1].x - x) if best[0] == place else 0.0
		for mark: Dictionary in in_place(place):
			var gap: float = mark.x - x
			if mark.n <= after and mark.kind in SEEN and whose(mark) == "player" and absf(gap) > SKIDS_AT_DOOR and absf(gap) < GAP and gap * ahead <= 0.0 and not _game.building.is_barred(place, x, mark.x):
				return [place, mark.merged({n = after}, true)] # the real one is still ahead of them afterwards
	return best


## Call every frame, after the survivor has moved.
func follow(delta: float) -> void:
	var survivor := _game.survivor
	var place := _game.level.scene_file_path
	if place != _place:
		if not survivor.crouching or randf() < SNEAKING: # hands on the door, and the first step behind it
			if _game.building.knows(_place):
				touch(_place, _x)
			if _place and _game.building.knows(place):
				touch(place, survivor.world_x)
		if _place and _game.building.knows(_place) and _game.building.knows(place):
			if _ran:
				_skid_through(_place, _x, place, survivor.world_x)
			Senses.saw_leave(_game, "player", _place, _x, place, survivor.world_x)
		_place = place
		_tidy()
	_x = survivor.world_x
	var fast := absf(survivor.velocity)
	var runs := survivor.state == Survivor.State.RUN
	if fast > 6.0:
		_ran = runs
	_game.needs.warm_up(delta, runs, fast > 6.0, _game.climate.at(_game, _game.level.scene_file_path), _game.inventory.warmth(_game.climate.at(_game, _game.level.scene_file_path)))
	_mind_grime()
	heat = move_toward(heat, _game.needs.sweating(), delta / (HEATS if _game.needs.sweating() > heat else COOLS))
	if survivor.is_acting() or survivor.is_hiding() or not _game.building.knows(place): # the balcony is outside its world
		return
	var moved := fast * delta * Stats.leaves() # so much further from one mark to the next
	var side := signf(survivor.velocity) * survivor.facing
	var bleeding: float = _game.body.bleeding()
	if bleeding > 0.0 and _is_due("blood", moved + delta * 8.0 * Stats.leaves()):
		add(place, _x, "blood", clampf(0.45 + bleeding * 6.0, 0.0, 1.0), side)
		_to.blood = lerpf(BLEEDS.x, BLEEDS.y, clampf(bleeding / 0.09, 0.0, 1.0))
	if moved == 0.0:
		return
	if _game.level.low:
		grime = minf(1.0, grime + fast * delta / DUCTS)
	if place != Mimic.APARTMENT:
		_dirty(fast * delta / DIRTY_AFTER)
	var part := SNEAKING if survivor.crouching else (1.0 if runs else WALKING)
	var body := WASHED if is_washed() else 1.0
	if _soles_left > 0 and _is_due("soles", moved * (0.4 if survivor.crouching else 1.0)):
		add(place, _x, _soles, 0.3 + 0.08 * _soles_left, side)
		_soles_left -= 1
		_to.soles = SOLES
	if runs and _is_due("skid", moved):
		add(place, _x, "run", 0.9, side)
		_to.skid = SKIDS
	var plain := _is_plain(runs)
	if heat > 0.3 and _is_due("sweat", moved * heat * untidy() * body * (SNEAKING if survivor.crouching else 1.0)):
		add(place, _x, "sweat", heat, side, "player", plain)
		_to.sweat = randf_range(DRIPS.x, DRIPS.y)
	if _is_due("scuff", moved * _game.inventory.leaves("print") * untidy() * part * lerpf(SHOES.x, SHOES.y, dirt)):
		var dirty := dirt >= FILTHY and randf() < dirt * 0.6
		add(place, _x, "dirt" if dirty else ("scuff" if runs else "print"), 1.0 if runs else 0.6 + 0.3 * dirt, side, "player", plain)
		_to.scuff = randf_range(SCUFFS.x, SCUFFS.y) if runs else randf_range(PRINTS.x, PRINTS.y)
	if _is_due("hair", moved * untidy() * body * (SNEAKING if survivor.crouching else 1.0)):
		add(place, _x, "hair", 1.0, side)
		_to.hair = randf_range(HAIRS.x, HAIRS.y)


## Out here and in there, each pointing the way they went.
func _skid_through(from: String, from_x: float, to: String, to_x: float) -> void:
	var out := signf(from_x - _game.building.width(from) / 2.0)
	var into := -signf(to_x - _game.building.width(to) / 2.0)
	add(from, from_x - out * SKIDS_AT_DOOR, "run", 1.0, out)
	add(to, to_x + into * SKIDS_AT_DOOR, "run", 1.0, into)
	_to.skid = SKIDS


## 1 is a rested, healthy, sober body. Everything else loses more.
func untidy() -> float:
	var needs := _game.needs
	var fever := _game.body.injuries.any(func(one: Body.Injury) -> bool: return one.infected)
	return 1.0 + 0.4 * needs._lack("rest") + 0.4 * needs._lack("sanity") + 0.4 * needs.vitals.fatigue + 0.5 * needs.drink.drunk() + (0.6 if fever else 0.0) + 0.4 * smoothstep(0.45, 1.0, grime)


func _is_due(what: String, by: float) -> bool:
	_to[what] -= by
	return _to[what] <= 0.0


## Forgets what has faded altogether, and what others left once it is too faint for anybody to go by. That does not happen where
## the survivor is looking.
func _tidy() -> void:
	for place: String in beds.keys():
		for who: String in beds[place].keys():
			if now() - beds[place][who].at > ItsSleepers.BED_SMELLS:
				beds[place].erase(who)
		if beds[place].is_empty():
			beds.erase(place)
	trails.clear()
	var here := _game.level.scene_file_path if _game.level else ""
	for place: String in marks:
		marks[place] = marks[place].filter(func(mark: Dictionary) -> bool: return left(mark) > 0.0 and (place == here or whose(mark) == "player" or left(mark) * mark.strong > TELLS))
	for place: String in covered:
		covered[place] = covered[place].filter(func(mark: Dictionary) -> bool: return left(mark) > 0.0)
	for place: String in strange:
		strange[place] = strange[place].filter(func(mark: Dictionary) -> bool: return strange_left(mark) > 0.0)


func to_save() -> Dictionary:
	_tidy()
	return {beds = beds.duplicate(true), trails = trails.to_save(), marks = marks.duplicate(true), strange = strange.duplicate(true), covered = covered.duplicate(true), count = count, heat = heat, dirt = dirt, grime = grime, washed_until = washed_until}


func from_save(kept: Dictionary) -> void:
	marks = kept.marks.duplicate(true)
	beds = kept.get("beds", {}).duplicate(true)
	count = kept.count
	trails.from_save(kept.get("trails", {}))
	strange = kept.get("strange", {}).duplicate(true)
	covered = kept.get("covered", {}).duplicate(true)
	heat = kept.heat
	dirt = kept.get("dirt", 0.0)
	grime = kept.get("grime", 0.15)
	_grime_at = -1.0
	washed_until = kept.get("washed_until", 0.0)
