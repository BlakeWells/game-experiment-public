class_name WhoseTracks
extends RefCounted
## What somebody makes of traces that are still recent, see Stats.RECENT: they can tell who left them. `finds` is called by
## Mind for what they have before their own eyes. Somebody they have never met is no name to them, only a pair of shoes, until
## they meet. What they watched somebody leave is no news to them, and the tracks of a friend never are: see `passes_over`. All of
## that is only in their own head, the marks stay on the floor for everybody else. When their food is gone or their door is broken, the one whose fresh traces they find there gets the blame.

## Hours until they say something about the same one again, and in which they still bring it up when they meet.
const SAYS_AGAIN := 1.0
const BRINGS_UP := 12.0
const MOST := 12
## So close to a door they stood right in front of it.
const AT_DOOR := 90.0

const KNOWN := ["{Name} came through here. Just now.", "I know those shoes. {Name}."]
const DISLIKED := ["{Name} again. Just now. Stay away from me.", "{Name} was here. I don't like that."]
const STRANGER := ["{Shoes}. Fresh. Nobody I know.", "Somebody just walked through here. {Shoes}.", "Those are fresh. {Shoes}. Who is that?"]
const HURT := ["That's fresh blood. {Name} is hurt.", "{Name} is bleeding. This is from just now."]
const STRANGER_HURT := ["Fresh blood. Somebody's hurt.", "Blood, still wet. Who was that?"]
const SAME_SHOES := ["Those shoes. That was you, {where}, {when}.", "Wait. I've seen those shoe prints. {Where}, {when}. That was you."]
const SAW_YOURS := ["You were {where}, {when}. I saw your tracks.", "I found your tracks {where}. That was {when}, right?"]
const BLAMES := {
	"stole": ["My food is gone. And those are the tracks of {name}. Thief!", "{Name} was in here. {Name} took my food!"],
	"broke_in": ["My door. {Name} broke my door open!", "Look at that door. And those tracks. That was {name}."],
}
const BLAMES_STRANGER := {
	"stole": ["{Shoes}, in my kitchen. And my food is gone. I'll know those shoes when I see them.", "Somebody took it. {Shoes}. I'll remember that."],
	"broke_in": ["{Shoes}, right at my broken door. I'll remember that.", "Somebody kicked it in. {Shoes}. I'll know them when I see them."],
}
const ACCUSES := {
	"stole": ["You were in my kitchen. I know your shoes. Where is my food?", "Those shoes. You took my food. Don't lie to me."],
	"broke_in": ["You broke my door. I saw your tracks right in front of it.", "Those shoes. My door. That was you."],
}

## Most residents make nothing of any tracks but the monster's. Only those as curious as this do, one in six, and for that many
## hours whoever was robbed or had their door broken.
const CURIOUS := 0.8
const STAYS_WARY := 48.0

## A mark belongs to what they watched when it was made this close to it, in seconds. They watch only so many stretches of time.
const WATCHES := 2.0
const MOST_WATCHED := 40
## Fresh blood of a friend: for so many hours they follow it, and then leave it alone until so many have gone by.
const FOLLOWS_BLOOD := 0.2
const BLOOD_AGAIN := 1.0

## Until then they look at everybody's tracks.
var wary_until := -999.0
## By id, whose recent traces they saw: {place, x, at, kind, told, blamed}.
var seen := {}
## When they had whom before their eyes, and where, the oldest first: [{who, place, from, to}], in hours.
var watched: Array = []
## By friend, the hour when they first found blood of theirs.
var _blood_of := {}
var _who: Person
var _game: Game


func _init(game: Game, who: Person) -> void:
	_game = game
	_who = who


## Whether they know who that is, from a talk or as a neighbour.
func has_met(id: String) -> bool:
	if id == "player":
		return _who.memory.get("met", false)
	if _is_colleague(_game.alife.person(id)):
		return true
	return not _who is Civilian or BoardTalk.name_of(_game, id, _who) != BoardTalk.SOMEBODY


func _is_colleague(other: Person) -> bool:
	return other != null and other.faction == _who.faction and _who.faction != "survivors"


## Somebody of their own group or of a friendly one, or whom they like. Survivors are no group: with them it takes more than that
## people mean well in general, or soldiers would look for nobody.
func is_friend(id: String) -> bool:
	var other := _game.alife.who_is(id)
	if other == null: # dead or gone, but they still know the shoes
		other = _game.alife.person(id)
	if _who.mind.opinions.of(id) <= Opinions.DISLIKES or other and _game.alife.is_hostile(_who, other):
		return false
	if _who.mind.opinions.of(id) >= Opinions.LIKES or _is_colleague(other as Person) or id == "player" and _who is Officer and _who.trusts_colleague():
		return true
	return other != null and "survivors" not in [_who.faction, Factions.side_of(other)] and _game.alife.feels(_who, other) >= Faction.FRIENDLY


## Call it whenever they look around: whoever is before their eyes leaves nothing that they do not know about, and neither
## does the first step behind a door that they saw somebody take.
func watch() -> void:
	var slack := WATCHES / _game.clock.seconds_per_hour
	for id: String in _who.mind.senses.knows:
		var one: Dictionary = _who.mind.senses.knows[id]
		if id == Mind.IT or not one.how in ["saw", "went"] or _game.traces.now() - one.at > slack:
			continue
		var i := watched.rfind_custom(func(it: Dictionary) -> bool: return it.who == id)
		if i >= 0 and watched[i].place == one.place and one.at - watched[i].to <= slack:
			watched[i].to = one.at
			continue
		watched.append({who = id, place = one.place, from = one.at, to = one.at})
		if watched.size() > MOST_WATCHED:
			watched.pop_front()


## Whether they had that one before their eyes there, at that hour.
func has_watched(id: String, place: String, at: float) -> bool:
	var slack := WATCHES / _game.clock.seconds_per_hour
	return watched.any(func(it: Dictionary) -> bool: return it.who == id and it.place == place and at >= it.from - slack and at <= it.to + slack)


## Whether it is nothing to them: they watched it being left by somebody who is no enemy, or it is from a friend. Only fresh blood
## of a friend whom they have not seen since makes them look, once.
func passes_over(sign: Dictionary) -> bool:
	var id: String = sign.by
	var is_from_friend := is_friend(id)
	if not is_from_friend:
		var other := _game.alife.who_is(id)
		return has_watched(id, _who.place, sign.at) and not (other and _game.alife.is_hostile(_who, other))
	if sign.kind == "blood" and Stats.is_recent(_game.traces.now() - sign.at) and not _has_seen_since(id, sign.at) and _worries(id):
		return false
	seen.erase(id)
	if _who.mind.is_at_home(): # should something be missing there, it comes back to them
		finds(sign)
		if seen.has(id):
			seen[id].told = true
	return true


func _has_seen_since(id: String, at: float) -> bool:
	var known := _who.mind.senses.last_known(id)
	return known and known.how in ["saw", "went"] and known.at >= at


func _worries(id: String) -> bool:
	var hours: float = _game.traces.now() - _blood_of.get(id, -INF)
	if hours > BLOOD_AGAIN:
		_blood_of[id] = _game.traces.now()
		return true
	return hours <= FOLLOWS_BLOOD


## Whether they look at tracks at all that are not the monster's. Soldiers and officers always do.
func cares() -> bool:
	var one := _who as Folk
	return one == null or one is Officer or one.data.curious >= CURIOUS or _game.traces.now() < wary_until


## They have come home and see that somebody did that to them.
func be_wary() -> void:
	wary_until = _game.traces.now() + STAYS_WARY


## They have one of those before them, see Alife.signs_in. Returns who it was as far as their senses go: an id, or SOMEBODY.
func finds(sign: Dictionary) -> String:
	if sign.by.begins_with("convert:") or not Stats.is_recent(_game.traces.now() - sign.at):
		return sign.who
	var before: Dictionary = seen.get(sign.by, {})
	if before.is_empty() or before.at < sign.at:
		seen[sign.by] = {place = _who.place, x = sign.x, at = sign.at, kind = sign.kind, told = not cares(), blamed = before.get("blamed", "")}
		if seen.size() > MOST:
			seen.erase(seen.keys()[0])
	return sign.by if has_met(sign.by) or not _who is Folk else sign.who # soldiers have only one stranger to look for


## Whose recent traces they saw in there, or near `x`, the newest, or "".
func who_was_in(place: String, since: float, x := INF) -> String:
	var best := ""
	for id: String in seen:
		if seen[id].place == place and seen[id].at >= since and (x == INF or absf(seen[id].x - x) < AT_DOOR) and (best == "" or seen[id].at > seen[best].at):
			best = id
	return best


## What that one did to them, as far as they can tell. They pass it on like anything else that they saw.
func blame(id: String, what: String) -> void:
	seen[id].blamed = what
	seen[id].told = false
	_who.mind.opinions.remember(what, id, "me", "", "tracks %s %s %s %.2f" % [id, what, _who.id_of(), seen[id].at])
	(_who as Folk).say(fill((BLAMES if has_met(id) else BLAMES_STRANGER)[what].pick_random(), id), "blames", 0.0)


## A word to themselves about whose traces those are, unless that one stands before them.
func remark(id: String) -> void:
	var one := _who as Folk
	if one == null or not seen.has(id) or one.mind.senses.has(id) or one.is_in_fight() or one.is_talking() or not one.is_awake():
		return
	var is_known := has_met(id)
	var thinks := one.mind.opinions.of(id)
	var lines := STRANGER
	if seen[id].kind == "blood":
		lines = HURT if is_known else STRANGER_HURT
	elif is_known:
		lines = DISLIKED if thinks <= Opinions.DISLIKES else KNOWN
	one.say(fill(lines.pick_random(), id), "tracks of " + id, SAYS_AGAIN)


## Whether what they know of that hour is one of those.
func has_just_said(at: float) -> bool:
	return seen.values().any(func(it: Dictionary) -> bool: return absf(it.at - at) < 0.001)


## The first thing they say to me when they have put two and two together, or "". Only once.
func hello() -> String:
	var it: Dictionary = seen.get("player", {})
	if it.is_empty() or it.told or _game.traces.now() - it.at > BRINGS_UP:
		return ""
	it.told = true
	if it.blamed:
		return ACCUSES[it.blamed].pick_random()
	if _who.mind.opinions.of("player") <= Opinions.DISLIKES:
		return ""
	return fill((SAW_YOURS if has_met("player") else SAME_SHOES).pick_random(), "player")


func fill(line: String, id: String) -> String:
	var name_of := "somebody"
	if id == "player":
		name_of = _game.alife.social.name_of(id)
	elif has_met(id):
		name_of = Person.say_name(_game.traces.name_of(id))
	var it: Dictionary = seen[id]
	var where := HearsayTalk.where(_game, _who, it)
	return line.format({name = name_of, Name = _big(name_of), Shoes = _shoes(id), where = where, Where = _big(where), when = HearsayTalk.when(_game.traces.now() - it.at)})


static func _big(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## What the prints look like.
func _shoes(id: String) -> String:
	var wears := {}
	if id == "player":
		for slot: String in ["top", "shoes"]:
			var worn: Item = _game.inventory.worn[Item.SLOTS.find(slot)]
			wears[slot] = worn.id if worn else ""
	else:
		var one := _game.alife.person(id)
		wears = FolkArms.wears_of(one.data) if one else {shoes = "boots"}
	if Wardrobe.OUTFITS.has(wears.get("top", "")): # they go with every uniform
		return "Boots"
	var on: String = wears.get("shoes", "")
	return Item.ALL[on].name if Item.ALL.has(on) else "Bare feet"


func to_save() -> Dictionary:
	return {seen = seen.duplicate(true), wary_until = wary_until, watched = watched.duplicate(true), blood_of = _blood_of.duplicate()}


func from_save(kept: Dictionary) -> void:
	seen = kept.get("seen", {}).duplicate(true)
	wary_until = kept.get("wary_until", -999.0)
	watched = kept.get("watched", []).duplicate(true)
	_blood_of = kept.get("blood_of", {}).duplicate()
