class_name FindingsPage
extends RefCounted
## The tab "Facts" of the app Info on the phone: what the survivor has found out about the monster, how, whom they told,
## and what they are still not sure of. See Findings.

const HOW := {"saw": "I saw it myself, on floor %s, day %d.", "camera": "I saw it on a camera, floor %s, day %d."}
## Less than this is not even a suspicion.
const SUSPECTS := 0.08


## [[name, all about it, one line, how sure from 0 to 100], ...]
static func all(game: Game) -> Array:
	var of := game.findings
	var rows := []
	for id: String in of.cases:
		var one: Dictionary = of.cases[id]
		if one.how == "told":
			rows.append([FindingsTalk.who(one), "%s says that this is no human. %s\n\n%s" % [one.by, "They saw it, or know somebody who did." if one.sure else "They can't prove it.", _told(of, "case:" + id)], "Hearsay", 70.0 if one.sure else 35.0])
			continue
		var lives := game.converts.alive().any(func(it: Convert) -> bool: return it.id_of() == id)
		rows.append([FindingsTalk.who(one), "%s\n\n%s\n\n%s" % ["I saw somebody dead get up." if one.rose else "I saw what is under that face.", HOW[one.how] % [one.floor, one.day], _told(of, "case:" + id) if lives else "It's dead now."], "Not human" if lives else "Dead", 100.0])
	if of.knows_hive():
		var number := game.building.floor_of(of.hive.place)
		rows.append(["Where it sleeps", "Its nest is on floor %d, %s.\n\n%s\n\nWhoever knows this: They will stay off that floor.\n\n%s" % [number, HiveNews.room_words(of.hive.place), "%s told me. I haven't seen it myself." % (of.hive.by if of.hive.by else "Somebody") if of.hive.how == "told" else "I saw it myself.", _told(of, "hive:" + of.hive.place)], "Hearsay" if of.hive.how == "told" else "Seen", 70.0 if of.hive.how == "told" else 100.0])
	for what: String in Mind.LESSONS:
		if of.knows_that(what):
			var how: Dictionary = of.how.get(what, {how = "told", by = "Somebody", day = 1, where = ""})
			var from: String = "%s told me, day %d. I haven't seen it myself." % [how.by if how.by else "Somebody", how.day] if how.how == "told" else HOW[how.how] % [how.where, how.day]
			rows.append([FindingsTalk.TITLES[what], "%s\n\n%s\n\nWhoever knows this: %s\n\n%s" % [Mind.LESSONS[what] + _hours(of, what), from, FindingsTalk.HELPS[what], _told(of, what)], "Hearsay" if how.how == "told" else "Seen", of.sure[what] * 100.0])
	for what: String in Mind.LESSONS:
		if not of.knows_that(what) and of.sure.get(what, 0.0) > SUSPECTS:
			rows.append(["Something about it", "I'm onto something, but I'm not sure yet.\n\nI have to watch it longer. Looking closely helps, and a camera is safer.", "Not sure yet", of.sure[what] * 100.0])
	return rows


static func _hours(of: Findings, what: String) -> String:
	return "\n\nI saw it asleep between %02d:%02d and %02d:%02d." % [int(of.sleeps_at.x), int(fmod(of.sleeps_at.x, 1.0) * 60.0), int(of.sleeps_at.y), int(fmod(of.sleeps_at.y, 1.0) * 60.0)] if what == "sleeps" and of.sleeps_at != Vector2.ZERO else ""


static func _told(of: Findings, key: String) -> String:
	return "I told: " + ", ".join(of.taught[key]) if of.taught.has(key) else "I haven't told anybody."


## From left to right.
static func draw_scale(on: BagScreen, at: Vector2, value: float) -> void:
	var box := Rect2(at + ContactsPage.SCALE.position, ContactsPage.SCALE.size)
	on.draw_rect(box, PhonePage.BACK)
	on.draw_rect(Rect2(box.position, Vector2(roundf(value / 100.0 * box.size.x), box.size.y)), ContactsPage.GOOD if value >= Mind.KNOWS_FROM * 100.0 else PhonePage.FAINT)
