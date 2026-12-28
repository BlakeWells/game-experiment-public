class_name Residents
extends RefCounted
## Everybody in the building: who they are, where they live in this game, what is known of them, and what they wrote on
## Landing. It is written in texts/residents.txt, which also says how. Careers and Flats decide the rest. What the army
## has on its tablet (Manifest), the Residents app and Landing all come from here, so they never disagree.

const FILE := "res://texts/residents.txt"
## The last day in the game on which there was a network.
const LAST_ONLINE := -5
const GONE := "-"
## Names from before, which saved games still have, and what they are now.
const RENAMED := {"Unnamed": "Irene Calder"}
## The names of rooms in what people wrote are those from before anybody moved.
const OLD_NUMBERS := {"2504": "apt_2504", "2403": "apt_2403", "2404": "apt_2404", "2401": "apt_2401"}

static var _looks := {}
static var _written := []
static var _now := []
static var _for := 0


## Each is {name, named, room, work, status, age, since, about, heart, career, posts}, by room, those without a flat last.
## A post is {day, date, text}: `date` is only set for one that cannot be right.
static func all() -> Array:
	var state := hash([Flats.where, Careers.chosen, Careers.is_woman])
	if _now.is_empty() or _for != state:
		_for = state
		_now = _written_ones().filter(func(one: Dictionary) -> bool: return one.career != "criminal" or Careers.chosen == "criminal").map(_settle)
		_now.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _order(a) < _order(b))
	return _now


static func _order(one: Dictionary) -> String:
	return ("9999" if one.room == GONE else one.room) + "%03d" % one.place


static func of(room: String) -> Array:
	return all().filter(func(one: Dictionary) -> bool: return one.room == room)


## Room: the names that count for it. The first one is on the list of the army. Every flat is in it, also an empty one.
static func names() -> Dictionary:
	var by_room := {}
	for short: String in Building.ROOMS:
		if (Building.ROOMS[short][0] as String).is_valid_int():
			by_room[Building.ROOMS[short][0]] = []
	for one: Dictionary in all():
		if one.named and by_room.has(one.room):
			by_room[one.room].append(one.named)
	by_room.sort()
	return by_room


## Whether somebody with this career is a woman, when nobody plays them.
static func is_woman(career: String) -> bool:
	return Careers.is_woman if career == Careers.chosen else Careers.ORDER.find(career) % 2 == 1


## What somebody has on, by slot, with their own face. See Wardrobe.LOOKS.
static func wears_of(one: Dictionary) -> Dictionary:
	var wears := {}
	for id: String in str(one.get("wears", "")).split(" ", false):
		if "=" in id: # clothes that are no item
			wears[id.get_slice("=", 0)] = id.get_slice("=", 1)
		else:
			wears[Item.new(id).slot()] = id
	if one.get("looks", ""):
		wears.looks = one.looks
	return wears


## Such a resident as Folk draws people, for the picture on an ID or in a list.
static func looks_like(one: Dictionary) -> Dictionary:
	var about := {career = one.career if one.career else "unemployed", woman = is_woman(one.career) if one.career else one.get("body", "") in ["woman"] + Wardrobe.HER_BUILDS}
	if one.get("wears", ""):
		about.wears = wears_of(one)
	if one.get("body", "") not in ["", "man", "woman"]:
		about.body = one.body
	return about


## Hair and skin of whoever has this career, or "" for the usual ones.
static func looks_of(career: String) -> String:
	if _looks.is_empty():
		for one: Dictionary in _written_ones():
			if one.career:
				_looks[one.career] = one.get("looks", "")
	return _looks.get(career, "")


## Whether they still have an ID to show. The same in one game for the living and for those who lie somewhere: three out of
## four, see Cast, "civilian". Whoever has no papers as a career has none here either.
static func has_id(one: Dictionary) -> bool:
	if one.has("papers"):
		return one.papers
	if not Careers.ALL.get(one.get("career", ""), {}).get("papers", true):
		return false
	return float(posmod(hash([Flats.seed_now, "papers", one.get("name", "")]), 1000)) / 1000.0 < Cast.of("civilian", "papers")


## Somebody by the whole name, or {}.
static func called(name_of: String) -> Dictionary:
	for one: Dictionary in all():
		if one.name == name_of:
			return one
	return {}


## What somebody wrote, the newest first, as far as it has come by this day.
static func posts(one: Dictionary, today: int) -> Array:
	var seen: Array = one.posts.filter(func(post: Dictionary) -> bool: return post.day <= today)
	seen.reverse()
	return seen


## A date in words, as the network has it.
static func ago(post: Dictionary, today: int) -> String:
	if post.date:
		return post.date
	var days: int = today - post.day
	return "today" if days == 0 else "yesterday" if days == 1 else "%d days ago" % days if days < 60 else "%d months ago" % (days / 30)


## Room numbers in a text, put right for this game.
static func with_rooms(words: String) -> String:
	if Flats.seed_now == 0 and Flats.where.get("apt_2401", "apt_2401") == "apt_2401":
		return words
	var found := RegEx.create_from_string("\\b(2504|2403|2404|2401)\\b").search_all(words)
	found.reverse()
	for one in found:
		words = words.left(one.get_start()) + room_of(OLD_NUMBERS[one.get_string()], one.get_string()) + words.substr(one.get_end())
	return words


## The number on the door behind which a flat lies in this game.
static func room_of(file: String, otherwise := GONE) -> String:
	var door := Flats.door_of(file) if Flats.where else file
	return Building.ROOMS[door][0] if Building.ROOMS.has(door) else otherwise


static func _settle(written: Dictionary) -> Dictionary:
	var one := written.duplicate()
	if one.career:
		one.name = Careers.first_name(one.career, is_woman(one.career)) + " " + Careers.surname(one.career)
		one.named = Careers.surname(one.career)
		one.room = room_of(Flats.flat_of(one.career))
		if one.room == GONE:
			one.status = "Gave notice, things in storage"
	elif str(one.room).begins_with("flat_"):
		one.room = room_of(one.room)
	elif OLD_NUMBERS.has(one.room):
		one.room = room_of(OLD_NUMBERS[one.room], one.room)
	one.about = with_rooms(one.about)
	one.posts = one.posts.map(func(post: Dictionary) -> Dictionary: return {day = post.day, date = post.date, text = with_rooms(post.text)})
	return one


static func _written_ones() -> Array:
	if _written.is_empty():
		_written = parse(FileAccess.get_file_as_string(FILE))
	return _written


static func parse(words: String) -> Array:
	var found := []
	for raw in words.split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("//"):
			continue
		if line.begins_with("#"):
			var called := line.trim_prefix("#").strip_edges()
			found.append({name = called, named = "", room = GONE, work = "", status = "", age = "", since = "", about = "", heart = "", place = found.size(), posts = [],
				career = called.trim_prefix("career ") if called.begins_with("career ") else ""})
			continue
		var key := line.get_slice(":", 0)
		var value := line.substr(key.length() + 1).strip_edges()
		if key.is_valid_int():
			found[-1].posts.append({day = int(key), date = "", text = value})
		elif key.begins_with("?"):
			found[-1].posts.append({day = found[-1].posts[-1].day, date = key.trim_prefix("?"), text = value})
		else:
			found[-1][key] = value
	return found
