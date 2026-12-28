class_name ContactsPage
extends RefCounted
## Two tabs of the app Info on the phone. "Contacts": what the people whom the survivor has met think of them, and why. "Factions": the same for groups. The
## list and the page of one entry are drawn like notes, see PhonePage; this has the words and the little scales.

const GOOD := Color("7fae7a")
const SCALE := Rect2(90, 19, 36, 5)


## [[name, all about it, one line, value], ...] of every group they have met somebody of.
static func groups(game: Game) -> Array:
	var social := game.alife.social
	var all := []
	for id: String in game.factions.all:
		if Social.has_name(id) and _has_met(game, id):
			var group: Faction = game.factions.all[id]
			var value := social.name_with(id)
			all.append([group.short, "%s, %s\n\n%s\n\nWhat I do counts once one of them has seen it and passed it on." % [Social.word(value), number(value), _means(value)], "%s  %s" % [Social.word(value), number(value)], value])
	return all


## The same for people, those with the strongest feelings on top.
static func people_met(game: Game) -> Array:
	var all := []
	var people := (game.alife.people as Array) + game.squad.everybody()
	people = people.filter(func(one: Person) -> bool: return one.memory.get("met", false) and one.mind != null)
	people.sort_custom(func(a: Person, b: Person) -> bool: return absf(a.mind.opinions.of("player")) > absf(b.mind.opinions.of("player")))
	for one: Person in people:
		var opinions := one.mind.opinions
		var value := opinions.of("player")
		var lines := PackedStringArray(["%s, %s" % [Opinions.word(value), number(value)], ""])
		if one is not Folk and game.factions.of(one.faction): # a uniform says whose it is, a robber does not
			lines.insert(0, game.factions.of(one.faction).short)
		if one.memory.get("told_home", "") in Building.ROOMS:
			lines.insert(lines.size() - 1, "Lives with me." if game.favors.is_roommate(one) else "Stays in %s, they said." % Building.ROOMS[one.memory.told_home][0])
		var above := lines.size()
		for reason: Array in opinions.reasons("player").slice(0, 9):
			lines.append("%+d  %s" % [roundi(reason[1]), opinions.why(reason[0])])
		if lines.size() == above:
			lines.append("Nothing between us yet.")
		all.append([_title(one), "\n".join(lines), "%s  %s" % [Opinions.word(value), number(value)], value])
	return all


## Whoever was only heard in an intercom has no face yet.
static func _title(one: Person) -> String:
	return "Voice from " + str(Building.ROOMS[one.memory.only_heard][0]) if one.memory.get("only_heard", "") in Building.ROOMS and not Names.knows(one) else Names.shown(one)


static func number(value: float) -> String:
	return "%+d" % roundi(value) if roundi(value) else "0"


static func _has_met(game: Game, id: String) -> bool:
	return game.factions.all[id].members.any(func(one: Person) -> bool: return is_instance_valid(one) and one.memory.get("met", false))


static func _means(value: float) -> String:
	if value <= Social.OUTLAWED:
		return "They shoot on sight."
	if value <= Social.COLD:
		return "No food and no help from them."
	return "They share more, and treat wounds." if value >= Social.WARM else "They help a little."


## From the middle to the left what is bad, to the right what is good.
static func draw_scale(on: BagScreen, at: Vector2, value: float) -> void:
	var box := Rect2(at + SCALE.position, SCALE.size)
	on.draw_rect(box, PhonePage.BACK)
	var middle := box.position.x + box.size.x / 2.0
	var wide := roundf(absf(value) / 100.0 * box.size.x / 2.0)
	on.draw_rect(Rect2(middle if value > 0.0 else middle - wide, box.position.y, wide, box.size.y), GOOD if value > 0.0 else PhonePage.BAD)
	on.draw_rect(Rect2(middle, box.position.y - 1.0, 1, box.size.y + 2.0), PhonePage.FAINT)
