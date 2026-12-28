class_name Volunteer
extends RefCounted
## Helping the soldiers (`game.squad.volunteer`). Whoever they know can offer it to Rynn or Wells and gets one errand at a
## time: something to bring, or an hour of watch where they have their camp. Those they value may start right away,
## everybody else after a clean sample. Each errand helps them, is paid in supplies and is worth something with them. After
## `TRUSTED_AFTER` of them they hand out gear as they do to their own. The talk about it is in SoldierTalk.
##
## A new errand is a line in ERRANDS, and a node "errand_<id>" for whoever gives it.

## `by` has it on his list. `needs` is what to bring, or `watch` the hours to stand there. `gives` is the pay.
const ERRANDS := {
	"dressings": {by = "james", needs = {"bandage": 3}, gives = ["mre", "water"], note = "3 bandages, for HM1 Rynn."},
	"parts": {by = "james", needs = {"scrap_metal": 2, "electric_scrap": 1}, gives = ["mre", "filter"], note = "2 pieces of scrap metal and 1 of electrical scrap, for the rope system."},
	"batteries": {by = "conner", needs = {"batteries": 2}, gives = ["mre", "water"], note = "2 packs of batteries, for the night vision."},
	"watch": {by = "conner", watch = 1.0, gives = ["mre", "bandage"], note = "One hour of watch beside their camp. Stay in that hall, and stay awake."},
}
const WORTH := 0.12
const TRUSTED_AFTER := 2
## Hours of work on their ropes that the parts save, and how much rest a watch gives each of them.
const PARTS_SAVE := 0.5
const WATCH_RESTS := 0.25
## More than this at once was slept through, and is no watch.
const SLEPT := 0.1
const TITLE := "Errand"

## The one that is open, or "".
var open := ""
## Those done since they landed, and how many there ever were.
var done := []
var helped := 0
## Hours of watch so far.
var stood := 0.0
var _last := -1.0
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad


## A new crew list: they need the same things again.
func start_over() -> void:
	done.clear()
	_close()


func is_trusted() -> bool:
	return helped >= TRUSTED_AFTER


func can_offer() -> bool:
	return open == "" and _squad.is_cleared()


## The survivor offers to help him. Returns what he says to that.
func offer(man: Soldier) -> String:
	if _game.alife.social.name_with("military") <= Social.COLD:
		return "no_favors"
	if not Careers.is_valued() and _squad.screening.rounds == 0 and not _squad.screening.is_clean() and not is_trusted():
		return "errand_later"
	for id: String in ERRANDS:
		var by: String = ERRANDS[id].by
		if not id in done and (by == man.look or _squad.called(by) == null) and _makes_sense(id):
			open = id
			stood = 0.0
			_note(ERRANDS[id].note)
			return "errand_" + id
	return "errand_none"


func _makes_sense(id: String) -> bool:
	match id:
		"parts": return not _game.building.is_rigged(Sweep._lowest())
		"watch": return _squad.task in [Squad.Task.CAMP, Squad.Task.CHECKPOINT]
	return true


func has_goods() -> bool:
	return open != "" and ERRANDS[open].has("needs") and ERRANDS[open].needs.keys().all(func(id: String) -> bool: return _game.inventory.count(id) >= ERRANDS[open].needs[id])


## What was asked for changes hands. Returns what he says.
func hand_over(man: Soldier) -> String:
	for id: String in ERRANDS[open].needs:
		for i in ERRANDS[open].needs[id]:
			_game.inventory.use_up(id)
			_squad.supplies.gets(id, man)
	match open:
		"parts": _squad.sweep.add_work(PARTS_SAVE)
		"batteries":
			for other in _squad.men:
				other.kit.battery = 1.0
	return _finish(man)


func reminder() -> String:
	return ERRANDS[open].note if open else ""


func _finish(man: Soldier) -> String:
	_squad.give(ERRANDS[open].gives, man)
	_game.factions.all.military.feel(WORTH)
	done.append(open)
	helped += 1
	_close()
	return "errand_trusted" if helped == TRUSTED_AFTER and not Careers.is_valued() else "errand_done"


func _close() -> void:
	open = ""
	_note("")


## The watch: only time that is spent there and awake counts.
func run() -> void:
	var now: float = _game.traces.now()
	var hours := now - _last if _last >= 0.0 else 0.0
	_last = now
	if open != "watch" or hours > SLEPT or not _squad.task in [Squad.Task.CAMP, Squad.Task.CHECKPOINT] or _game.level.scene_file_path != _squad._base().place:
		return
	stood += hours
	var man := _squad.nearest(_game.level.scene_file_path, _game.survivor.world_x)
	if stood < ERRANDS.watch.watch or man == null or Conversation.current(_game):
		return
	for other in _squad.men:
		other.needs.levels.rest = minf(1.0, other.needs.levels.rest + WATCH_RESTS)
	_finish(man)
	_squad._say("\"That's your hour. Good watch. Here, this is yours.\"", man)


## One note about it in the phone, or none.
func _note(words: String) -> void:
	put_note(_game, TITLE, "The soldiers asked me for this:\n\n" + words if words else "")


static func put_note(game: Game, title: String, words: String) -> void:
	var phone := game.inventory.find("phone")
	if phone == null:
		return
	phone.notes = phone.notes.filter(func(note: Array) -> bool: return note[0] != title)
	if words:
		phone.notes.push_front([title, words, game.level.place_name, game.clock.day])


func to_save() -> Dictionary:
	return {open = open, done = done.duplicate(), helped = helped, stood = stood}


func from_save(kept: Dictionary) -> void:
	open = kept.get("open", "") if ERRANDS.has(kept.get("open", "")) else ""
	done = kept.get("done", []).duplicate()
	helped = kept.get("helped", 0)
	stood = kept.get("stood", 0.0)
	_last = -1.0
