class_name Doings
extends RefCounted
## "What are you doing?" The survivor can ask that of everybody they talk to (`game.doings`). The answer is what that person is
## really at or on their way to, as they would say it themselves. Behavior says the same in the words of the test console.
##
## Whoever dislikes the survivor keeps it to themselves, whoever does not quite trust them leaves out where they go, and
## whoever is after somebody's things lies. What only looks like a person has an answer that suits it. Words are in DoingsTalk.

## Seconds that it counts what somebody was busy with when the survivor called or walked up to them, because they stop for it.
const JUST_NOW := 90.0
## Names of rooms that are no homes, by the beginning of their short name.
const ROOMS := {
	"machine": "the generator room", "storage": "the storage room", "laundry": "the laundry", "maintenance": "the maintenance room", "vending": "the vending machines",
	"checkpoint": "the checkpoint", "mailroom": "the mailroom", "duct": "the vents", "site": "the construction floor",
}
const ON := {"stairs": "the stairs", "escape": "the fire escape", "roof": "the roof"}

## By id: [what they did with their hands, when].
var _was := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game


## They are about to stop because of the survivor.
func notes(one: Person) -> void:
	if one is Soldier and not (one.does == Soldier.Does.STANDS and _is_new(_was.get(one.id_of(), [0, -INF]))): # already stopped
		_was[one.id_of()] = [one.does, GameSpeed.seconds()]


func _is_new(was: Array) -> bool:
	return GameSpeed.seconds() - was[1] < JUST_NOW


func _busy_with(one: Soldier) -> Soldier.Does:
	var was: Array = _was.get(one.id_of(), [])
	return was[0] if was and one.does == Soldier.Does.STANDS and _is_new(was) else one.does


# --- asking ------------------------------------------------------------------------------------------------------------

func talk_of(one: Person, tree: Dictionary) -> Dictionary:
	if one.mind == null or tree.is_empty() or one is Civilian and one.is_robbing_me():
		return tree
	notes(one)
	return Topic.new(tree, "doings", "", [
		{say = DoingsTalk.ASKS, topic = "Ask", do = func() -> Dictionary: return Topic.reply("doings", func(who: Person) -> Array: return [answer(who)], one)},
	], true).tree


func answer(one: Person) -> String:
	if one is TurnedSoldier:
		return DoingsTalk.TURNED.pick_random()
	if one is Convert:
		return DoingsTalk.CONVERTS.get(Convert.Does.keys()[one.does], DoingsTalk.CONVERTS[""]).pick_random()
	if one is Civilian and (one.lies_to_me() or not one is Officer and _is_up_to_something(one)):
		return DoingsTalk.LIES.pick_random()
	var likes := one.mind.opinions.of("player")
	if likes <= Opinions.DISLIKES:
		return (DoingsTalk.REFUSES_OFFICIAL if HearsayTalk._reports(one) else DoingsTalk.REFUSES).pick_random()
	if one is Folk:
		return _of_folk(one, likes < 0.0)
	return DoingsTalk.PILOT[_pilot(one)] if one == _game.squad.pilot else _of_soldier(one)


## The same for somebody who was stopped with a gun: nobody tells the survivor then that it is none of their business.
func when_stopped(one: Person) -> String:
	if one is Civilian and not one.lies_to_me() and not _is_up_to_something(one) and not one.is_robbing_me():
		return _of_folk(one, false)
	return DoingsTalk.LIES.pick_random() if one is Civilian else answer(one)


static func _is_up_to_something(one: Civilian) -> bool:
	return one.living() != null and one.living().job.get("deed", "") == "rob"


# --- people who live here, and officers ------------------------------------------------------------------------------------

func _of_folk(one: Folk, is_vague: bool) -> String:
	var treats := _treats(one)
	if treats:
		return treats
	var at := _folk(one)
	if at[0] == "deed":
		return _deed(one, at[1], is_vague)
	var words: Array = DoingsTalk.POLICE[at[0]] if one is Officer and DoingsTalk.POLICE.has(at[0]) else DoingsTalk.FOLK[at[0]]
	return (words.pick_random() as String).format({who = _name(at[1]) if at.size() > 1 else "", hours = _hours(_game.alife.holding.hours_left(one)) if at[0] in ["locked_up", "looked_at"] else ""})


static func _hours(left: float) -> String:
	return "an hour" if left <= 1.0 else "%d hours" % ceili(left)


## [what, and more about it], in the same order as in Behavior.
func _folk(one: Folk) -> Array:
	var alife := _game.alife
	var band := alife.band_of(one)
	var rescue := _game.squad.rescue
	if alife.greetings.waits_for_me(one):
		return ["meets"]
	match _busy_with(one):
		Soldier.Does.SLEEPS: return ["sleeps"]
		Soldier.Does.EATS: return ["eats"]
		Soldier.Does.DRINKS: return ["drinks"]
	if alife.grille_watch.holds(one):
		return ["grille"]
	if alife.holding.has(one):
		return ["looked_at" if alife.holding.inside[one.id_of()].get("look", false) else "locked_up"]
	if alife.holding.asks(one):
		return ["asks_id"]
	if alife.holding.sends(one):
		return ["cell"]
	if alife.custody.is_held(one):
		return ["led_first" if alife.custody.with[one.id_of()].get("look", false) else "led"]
	if rescue.keeps(one):
		if rescue.is_up(one):
			return ["fire"]
		var about: Dictionary = rescue.with.get(one.id_of(), {})
		if about.get("escorted", false):
			return ["escorted"]
		return ["clean"] if about.get("clean", false) else (["result"] if about.get("sampled", false) else ["line"])
	if rescue.listed.has(one.id_of()) and rescue.must_stay_in(one) and rescue._is_home(one):
		return ["listed"]
	if band == null:
		return ["thinks"]
	if alife.custody.keeps(one):
		return ["custody", alife.custody.escort_of(one)]
	if alife.partners.keeps(one):
		return ["keeps_watch"] if alife.orders.order_of(one) else (["follows"] if alife.partners.with[one.id_of()].waits <= 0.0 else ["waits"])
	if one != band.leader() and band.wants in [Band.Wants.ROAM, Band.Wants.LOOT, Band.Wants.HUNT, Band.Wants.LOOK, Band.Wants.DO]:
		return ["with", band.leader()]
	match band.wants:
		Band.Wants.FIGHT: return ["fights"]
		Band.Wants.FLEE: return ["flees"]
		Band.Wants.HIDE: return ["hides"]
		Band.Wants.LOOK: return ["looks"]
		Band.Wants.HUNT: return ["hunts"]
		Band.Wants.LOOT: return ["loots"]
		Band.Wants.ROAM: return ["roams"]
		Band.Wants.DO: return ["deed", band.living.job] if band.living and band.living.job else ["thinks"]
	if band.home == "":
		return ["no_home"]
	if Building.home_of(Building.short(one.place)) != band.home:
		return ["goes_home"]
	return ["boarded"] if band.living and band.living.is_boarded() else ["home"]


func _deed(one: Folk, job: Dictionary, is_vague: bool) -> String:
	var own: Array = DoingsTalk.POLICE_DEEDS.get(job.deed, []) if one is Officer else []
	var words: Array = own if own else DoingsTalk.DEEDS.get(job.deed, DoingsTalk.POLICE_DEEDS.get(job.deed, []))
	if words.is_empty(): # a new one
		return DoingsTalk.BUSY
	if DoingsTalk.GAS.has(job.deed) and one.mind.keep_out.gas.keys().any(one.mind.keep_out.chokes_in):
		return DoingsTalk.GAS[job.deed]
	if is_vague and words.size() > 2:
		return words[2]
	var to := place_words(one, job.place, true)
	var line: String = words[1 if job.get("there", false) or one.place == job.place else 0]
	line = line.format({"to": to, "To": to.left(1).to_upper() + to.substr(1), "in": place_words(one, job.place, false)})
	if one is Officer or not job.deed in DoingsTalk.FOR_FOOD:
		return line
	return line + DoingsTalk.HUNGER.get("starving" if one.needs.levels.food < 0.2 else ("hungry" if one.needs.levels.food < Behavior.LOW else ""), "")


## "to 2404", "home", "to the roof" or "in 2404", "at home", "on the roof", as this person calls it.
func place_words(one: Folk, place: String, is_goal: bool) -> String:
	var short := Building.short(place)
	var home := Building.home_of(short)
	var band := _game.alife.band_of(one)
	if place == one.place:
		return "over there" if is_goal else "in here"
	if home == Flats.HOME:
		return "to your place" if is_goal else "at your place"
	if band and band.home == home:
		return "home" if is_goal else "at home"
	if Building.is_apartment(home):
		return ("to %s" if is_goal else "in %s") % Building.ROOMS[home][0]
	var number := _game.building.floor_of(place)
	var is_near := number == _game.building.floor_of(one.place)
	var kind := short.get_slice("_", 0)
	if ON.has(kind):
		return ("to %s" if is_goal else "on %s") % ON[kind] + ("" if is_near or kind == "roof" else " on floor %d" % number)
	if ROOMS.has(kind):
		return ("to %s" if is_goal else "in %s") % ROOMS[kind] + ("" if is_near or kind == "site" else " on floor %d" % number)
	if is_near:
		return "around the corner"
	return ("to floor %d" if is_goal else "on floor %d") % number


## For a medic at work and for whoever is looked after, or "".
func _treats(one: Soldier) -> String:
	var whom: Object = _game.medics.patient_of(one)
	if whom is Survivor:
		return DoingsTalk.TREATS_ME
	if whom and whom != one:
		return DoingsTalk.TREATS[0 if _busy_with(one) == Soldier.Does.WORKS else 1].format({who = _name(whom)})
	if _game.medics.holds(one) and _game.medics.medic_of(one):
		return DoingsTalk.TREATED.format({who = _name(_game.medics.medic_of(one))})
	return ""


func _name(who: Object) -> String:
	return who.surname() if who is Soldier and not who is Folk else (who.called.get_slice(" ", 0) if who is Person else "somebody")


# --- soldiers ------------------------------------------------------------------------------------------------------------

func _of_soldier(man: Soldier) -> String:
	var treats := _treats(man)
	if treats:
		return treats
	var squad := _game.squad
	var at := _soldier(man)
	return DoingsTalk.MILITARY[at[0]].format({who = _name(at[1]) if at.size() > 1 else "", hours = _hours(squad.sweep.rope_left()),
		floor = squad.sweep.floor_now, until = "%02d00" % int(_guards_until(man))})


func _soldier(man: Soldier) -> Array:
	var squad := _game.squad
	var sweep := squad.sweep
	var does := _busy_with(man)
	match does:
		Soldier.Does.EATS: return ["eats"]
		Soldier.Does.DRINKS: return ["drinks"]
		Soldier.Does.READS: return ["reads"]
		Soldier.Does.SLEEPS: return ["sleeps"]
		Soldier.Does.TESTS: return ["tests"]
	if squad.vanguard.has(man):
		return [["to_police", "to_police", "with_police", "to_others", "brings_police"][squad.vanguard.stage]]
	var hurt: Soldier = squad.casualty.wounded()
	if hurt and hurt != man:
		return ["wounded" if does == Soldier.Does.WORKS else "covers_wounded", hurt]
	if sweep.is_at_ropes(man):
		return ["ropes"]
	if does == Soldier.Does.WORKS and not squad.breach.is_at_it():
		return ["engine" if Building.GENERATORS.values().any(func(at: Array) -> bool: return man.place == Building.place(at[0])) else "box"]
	if squad.leads.is_on() and man == squad.leads.follower():
		return ["noise" if squad.leads.now.kind in ["noise", "seen"] else "trail"]
	if sweep.is_with_you() and man == squad.called("conner"):
		return ["with_you"]
	match squad.task:
		Squad.Task.CHECK: return ["check"]
		Squad.Task.DETAIN: return ["holds_you"]
		Squad.Task.ESCORT: return ["escort"]
		Squad.Task.BOARD: return ["boards"]
		Squad.Task.SEARCH:
			if not (sweep.solo and man != squad.leader()):
				return _searches(man)
		Squad.Task.CHECKPOINT:
			if not _game.building.checkpoint:
				return ["stacks"]
	if _guards_until(man) >= 0.0:
		return ["guards"]
	if Medics.is_medic(man) and man.place == squad._base().place and squad.test_line.waiting():
		return ["tests_people"]
	var which := squad.men.find(man)
	return ["bed" if which >= 0 and Person.is_in(Squad.SLEEP[which], _game.clock.hour) else "off"]


func _searches(man: Soldier) -> Array:
	var squad := _game.squad
	var sweep := squad.sweep
	if squad._packs:
		return ["packs"]
	if sweep.brings:
		return ["brings", sweep.brings]
	if squad.breach.is_at_it():
		return ["breaks"]
	if squad.raid.is_on():
		return ["hive"]
	if man != squad.leader():
		return ["covers", squad.leader()]
	if squad._lamps_left > 0:
		return ["sets_up"]
	if squad._target:
		return ["noise"]
	if sweep.stacks():
		return ["stacks"]
	if sweep.is_scouting():
		return ["scouts"]
	if squad._door:
		return ["door"]
	return ["searches"] if sweep.floor_now else ["back"]


## The hour at which their guard ends, or -1 while it is not theirs.
func _guards_until(man: Soldier) -> float:
	var which := _game.squad.men.find(man)
	if which >= 0:
		for span: Array in Squad.GUARD[which]:
			if Person.is_in(span, _game.clock.hour):
				return span[1]
	return -1.0


func _pilot(man: Soldier) -> String:
	var squad := _game.squad
	if squad.supplies.is_out():
		return {Supplies.Step.LOADS: "loads", Supplies.Step.DOWN: "down", Supplies.Step.THERE: "there"}.get(squad.supplies.step, "up")
	match _busy_with(man):
		Soldier.Does.READS, Soldier.Does.EATS, Soldier.Does.DRINKS: return "reads"
		Soldier.Does.WORKS: return "repairs" if squad.craft_guard.can_repair() else ("checks" if (man as Pilot).is_tending() else "fire")
	return "alone" if squad.task == Squad.Task.ALONE else "guards"
