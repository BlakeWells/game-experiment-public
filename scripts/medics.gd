class_name Medics
extends RefCounted
## Whoever is a medic looks after hurt people: kneels beside somebody in the same place, dresses the wounds, and brings them
## back to HEALS_TO. Above that only sleep helps, see Needs. It takes a while, everybody can see it, and nobody does it in a
## fight or shortly after the monster was noticed. That stops the bleeding as well. Whoever has lost too much blood gets a
## bag of it, as long as the soldiers have one, or out of the pocket of the survivor.
## Rynn is one by a switch in Cast ("medic"), people of a map by "medic" in Folk.DATA. The survivor has to ask.
## A nurse from the building whom the soldiers rescued becomes one of theirs, see Rescue.nurse(), with their bandages. And a
## survivor who is a nurse can dress their wounds, see `begins_on`.
## Lt. Kowalski is the medic of the police. Whom she knows to be hurt on her floor is in `knows_of`: seen, heard screaming, or told by
## another officer. She goes there (DeedsOfPolice.Tend), and every treatment takes first aid out of her pack or the storage.
## Some residents are medics by their work or story, see "medic" in texts/residents.txt and Civilians._may_be_medic. They help anybody
## they don't dislike, strangers too, with what is in their own pack or drawers, and only wounds: no bandage helps against hunger.
## The two robbers do it for each other alone, see `can_dress`.

const HEALS_TO := Needs.HEALS_AWAKE
## Not worth the time.
const SCRATCH := 0.03
## Seconds that it takes for somebody with a small wound, and for each tenth of health more.
const TAKES := 4.0
const TAKES_MORE := 3.6
## Below this somebody gets a bag of blood, and it takes so many seconds longer.
const THIN := 0.7
const BAG_TAKES := 8.0
const BAG := "blood_bag"
## Whoever loses more than this in an hour is dressed, however well they are otherwise.
const SEEPING := 0.05
## How far from the other one a medic kneels, from where on that one waits for it, and how far away the survivor may be.
const ARM := 48.0
const SLIPS := 30.0
const WAITS_WITHIN := 190.0
const LOSES := 150.0
## Seconds of walking until a medic gives up, and hours until the next try.
const WALKS_FOR := 25.0
const AGAIN := 0.12
## Seconds after seeing or hearing the monster in which nobody puts a gun down.
const CLEAR_FOR := 25.0
const LOOKS_EVERY := 0.5
## How often it can be heard, and how far.
const RUSTLES_EVERY := 3.0
const LOUD := 0.15
## The survivor and others sit down for it: seconds until they are on the floor.
const SITS_DOWN := 0.35
## What closes a wound for the police, the first of these that they have. Something to clean it goes with a bandage.
const FIRST_AID := ["bandage", "medkit", "trauma_kit"]
## Seconds that the survivor has to stand still before an officer begins by herself, how near, and hours of peace for whoever walks off.
const STANDS_STILL := 3.0
const COMES_WITHIN := 500.0
const LEFT_ALONE := 1.0
## So far from the bars of a cell both of them stop.
const AT_BARS := 30.0
## Hours that somebody hurt is remembered, and until she says again that nothing is left.
const REMEMBERS := 6.0
const SAYS_AGAIN := 4.0

const SAYS := {
	"james": {begins = ["Hold still. Let me see it.", "Sit down. I need to see the wound.", "Stay down. I've got you."], ends = ["Bleeding's stopped. Sleep will do the rest.", "You're patched up. Get some sleep."],
		bag = ["You've lost blood. Hanging a bag. Hold still.", "Blood pressure's low. You're getting a unit."], none = "You're low on blood and I'm out of bags. Eat, drink, rest.",
		leaves = "I'm not done. Come back and hold still.", alone = "I'm hit. Give me a minute."},
	"police": {begins = ["Sit. Let me see it.", "Hold still. I've done this before.", "That needs closing. Sit down."], ends = ["That holds. Now get some sleep.", "It's closed. The rest is sleep."],
		bag = ["You're pale. This goes in first."], none = "You lost a lot of blood, and we have none here. Eat and drink.",
		leaves = "I'm not done. Come back when you can sit still.", alone = "I'm hit. Give me a minute."},
	"resident": {begins = ["Hold still. I know how to do this.", "Sit down. Let me look at that."], ends = ["The wound is closed. You need sleep now.", "That's clean, and it's closed. Now rest."],
		bag = ["You're white as a sheet. This bag goes in first."], none = "The wound is closed. But you lost a lot of blood. Eat, drink, lie down.",
		leaves = "I wasn't done. Come back when you can sit still.", alone = "Damn. I have to look at this wound first."},
	"": {begins = ["Hold still. I know how to do this.", "Sit down. Let me look at that."], ends = ["That's all I can do. You need sleep now.", "It's clean and it's closed. Now rest."],
		bag = ["You're white as a sheet. This bag goes in first."], none = "You lost a lot of blood, and I have none to give you. Eat and drink.",
		leaves = "I wasn't done. Come back when you can sit still.", alone = "Damn. I have to look at this first."},
}

## A resident with nothing left to help with, before somebody who bleeds to death.
const NOTHING_LEFT := ["I know what to do, but I have no bandages left!", "I need a bandage! Does anybody have a bandage?"]
## The nerve that it takes a resident to go to somebody who cries for help, and to somebody with a smaller wound. Hours after which they
## dare to go where the monster was on that floor.
const NERVE_FOR_CRIES := 0.2
const NERVE := 0.35
const DARES_AFTER := 1.0

## By the id of the medic: {medic, who, from, to, walked, done, sits, asked}. `from` is the health it began with, or -1 before that.
var cases := {}
## The soldier whose wound the survivor dresses right now, or is about to.
var _by_me: Soldier
var _looks := {}
## By the id of a medic from the police or the building: {who: {place, x, at, cries}}. `cries`: they only heard that one, or saw them lie there.
var knows_of := {}
var _still := 0.0
var _said_none := -INF
var _rests := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game


static func is_medic(who: Object) -> bool:
	if who is Folk:
		return who.data.medic
	return who is Soldier and Cast.has(who.look, "medic") and Cast.of(who.look, "medic")


## Whether they can do it at all. The two robbers know enough for each other, and do it for nobody else.
static func can_dress(who: Object) -> bool:
	return is_medic(who) or who is Outlaw


static func is_nurse(one: Folk) -> bool:
	return one.data.get("career", "") == "nurse" or str(one.data.get("work", "")).begins_with("Nurse")


## Somebody who lives here and knows how to do it. Officers are not meant.
static func is_resident(one: Object) -> bool:
	return one is Civilian and not one is Officer and one.living() != null


## The one of them who can treat others, or null.
func medic_in(band: Band) -> Civilian:
	for one: Folk in band.fit():
		if one is Civilian and is_medic(one) and one.is_awake() and one.mind.madness == "":
			return one
	return null


# --- what others ask ------------------------------------------------------------------------------------------------------

## Somebody is with them, or on the last steps to them: they stay where they are.
func holds(who: Object) -> bool:
	return who != null and who == _by_me or cases.values().any(func(one: Dictionary) -> bool: return one.who == who and one.medic != who and _is_close(one))


## Busy with it, on either side.
func uses(who: Object) -> bool:
	return cases.has(Alife.id_of(who)) or holds(who)


## Whether a medic knows of somebody near them who is hurt.
func is_needed(medic: Soldier) -> bool:
	return is_medic(medic) and _find(medic) != null


## Whom a medic looks after now, or null.
func patient_of(medic: Object) -> Object:
	return cases[Alife.id_of(medic)].who if cases.has(Alife.id_of(medic)) else null


## How much of what a medic does now is done, from 0 to 1, or -1.
func done(medic: Object) -> float:
	var one: Dictionary = cases.get(Alife.id_of(medic), {})
	return one.done / _takes(one) if one else -1.0


func medic_of(who: Object) -> Soldier:
	for one: Dictionary in cases.values():
		if one.who == who:
			return one.medic
	return null


## A medic of theirs knows of the wound and has something for it: they wait there, and do not walk off to sit down somewhere else.
func is_awaited_by(who: Folk, medic: Civilian) -> bool:
	return medic != null and medic != who and medic.place == who.place and _needs_it(who, medic) and knows_of.get(medic.id_of(), {}).has(who.id_of()) and not is_out_of_aid(medic)


## Seconds that somebody has been sitting there for it, or -1.
func sits_for(who: Object) -> float:
	for one: Dictionary in cases.values():
		if one.who == who and one.medic != who and one.sits > 0.0:
			return one.sits
	return -1.0


# --- the survivor ---------------------------------------------------------------------------------------------------------

func can_treat_survivor(medic: Soldier) -> bool:
	return is_medic(medic) and not uses(medic) and _is_quiet(medic) and _can_see_to(_game.survivor, medic)


## For the talk with an officer or a resident: "treats", or why not.
func answer_of(medic: Civilian) -> String:
	if medic.mind.opinions.of("player") <= Opinions.DISLIKES:
		return "treats_not"
	if not _is_quiet(medic) or uses(medic):
		return "treats_later"
	if can_treat_survivor(medic):
		asked(medic)
		return "treats" if medic is Officer or _first_aid_of(medic) != "" or _is_theirs(medic) else "treats_with_mine"
	return "treats_there" if _has_first_aid(medic) else "treats_nothing"


func is_survivor_hurt(medic: Soldier = null) -> bool:
	return _is_hurt(_game.survivor) and (not is_resident(medic) or _has_wound(_game.survivor))


## In a talk. It begins once that is over.
func asked(medic: Soldier) -> void:
	_begin(medic, _game.survivor)
	cases[medic.id_of()].asked = true


# --- every frame ----------------------------------------------------------------------------------------------------------

## A medic goes on with it, or finds somebody. True while busy: then do nothing else with them.
func works(medic: Soldier, delta: float) -> bool:
	if not can_dress(medic) or medic.mind and medic.mind.madness:
		return false
	var id := medic.id_of()
	if cases.has(id) and not (is_instance_valid(cases[id].medic) and is_instance_valid(cases[id].who)): # one of them is out of the game
		cases.erase(id)
	if not cases.has(id):
		_looks[id] = _looks.get(id, 0.0) - delta
		if _looks[id] > 0.0:
			return false
		_looks[id] = LOOKS_EVERY
		if medic is Officer or is_resident(medic):
			_learns(medic)
		var who := _find(medic)
		if who == null:
			return false
		_begin(medic, who)
	var one: Dictionary = cases[id]
	if not _goes_on(one):
		_drop(one, not _needs_it(one.who, medic))
		return false
	if medic.is_talking() or one.who is Person and one.who.is_talking():
		return true
	if one.who == _game.survivor and not _mind_survivor(one):
		return false
	if _is_close(one):
		_keep_still(one, delta)
	if one.from >= 0.0 and one.who != one.medic and absf(medic.x - Alife.x_of(one.who)) > _reach_to(one): # pushed apart: from the start
		one.from = -1.0
		one.done = 0.0
	if one.from < 0.0:
		return _come(one, delta)
	_treat(one, delta)
	return true


## In place of what the soldiers were doing. The others go on with their day, or keep watch.
func soldiers_treat(delta: float) -> bool:
	var squad := _game.squad
	var busy: Array[Soldier] = []
	for man in squad.men:
		if works(man, delta):
			busy.append(man)
	if busy.is_empty() and not squad.men.any(holds):
		return false
	var alone := squad.sweep.solo and squad.task == Squad.Task.SEARCH
	if alone and not squad.leader() in busy and not holds(squad.leader()): # the one below goes on by himself
		return false
	for i in squad.men.size():
		var man := squad.men[i]
		if uses(man) or not man.is_awake() or squad.screening.uses(man) or squad.rescue.checks(man):
			continue
		if alone or squad.task in [Squad.Task.POST, Squad.Task.CAMP, Squad.Task.CHECKPOINT]:
			squad._have_day(i, delta)
		elif man.does in [Soldier.Does.WALKS, Soldier.Does.STANDS]:
			man.start(Soldier.Does.GUARDS)
			if busy and man.place == busy[0].place:
				man.facing = -busy[0].facing
	return true


## Hours went by at once: there was time for everybody who was near a medic. Call it before they sleep through those hours.
func pass_hours() -> void:
	for one: Dictionary in cases.values():
		_drop(one)
	var all := _game.alife.everybody()
	for medic in all:
		if not is_medic(medic) or not medic.is_out() or medic.does == Soldier.Does.DOWN or not _is_quiet(medic):
			continue
		for who in all:
			var together: bool = medic in _game.squad.men and who in _game.squad.men or who.place == medic.place and not _are_enemies(medic, who)
			if together and who.is_out() and _can_see_to(who, medic):
				if _is_up_to(who, medic) and _has_dressings(medic) and _would_help(medic, who):
					var to := _heals_to(who, medic)
					_uses_dressings(medic)
					who.needs.levels.health = maxf(who.needs.levels.health, to)
					who.needs.stop_bleeding()
					if who is Folk and who.dying:
						who.dying.be_saved(medic)
				if _gets_blood(who, medic):
					_give_bag(who, medic)


static func _words(medic: Soldier) -> Dictionary:
	return SAYS.police if medic is Officer else OutlawTalk.PATCHES if medic is Outlaw else SAYS.resident if is_resident(medic) else SAYS.get(medic.look, SAYS[""])


## The first words to somebody: to a stranger a resident says where they have it from.
func _first_words(medic: Soldier, who: Object) -> String:
	var own: String = medic.data.get("medic_begins", "") if medic is Folk else ""
	var told: Array = medic.memory.get_or_add("told_medic", []) if own else []
	var id := Alife.id_of(who)
	if own == "" or id in told:
		return _words(medic).begins.pick_random()
	told.append(id)
	return own


# --- one of them ----------------------------------------------------------------------------------------------------------

func _begin(medic: Soldier, who: Object) -> void:
	cases[medic.id_of()] = {medic = medic, who = who, from = -1.0, to = HEALS_TO, walked = 0.0, done = 0.0, sits = 0.0, asked = false, bag = _gets_blood(who, medic), hurt = _is_up_to(who, medic) and _has_dressings(medic, who)}


## `finished` or not, both are free again.
func _drop(one: Dictionary, finished := false) -> void:
	cases.erase(one.medic.id_of())
	if not finished:
		_rests[Alife.id_of(one.who)] = _game.traces.now() + (LEFT_ALONE if one.who == _game.survivor else AGAIN)
	elif knows_of.has(one.medic.id_of()):
		knows_of[one.medic.id_of()].erase(Alife.id_of(one.who))
	if one.medic is Outlaw and one.medic.pose == "winds":
		one.medic.pose = ""
	if one.medic.does == Soldier.Does.WORKS or one.medic.does == Soldier.Does.WALKS:
		one.medic.start(Soldier.Does.STANDS)
	if one.who == _game.survivor:
		if one.sits > 0.0 and _game.survivor.is_acting():
			_game.survivor.act([{clip = "crouch", time = 0.3, pictures = [2, 1, 0]}])
	else:
		_stands_up(one.who)


func _stands_up(who: Soldier) -> void:
	if who.does == Soldier.Does.AIMS:
		who.kneels = false
		who.start(Soldier.Does.STANDS)


func _health_of(who: Object) -> float:
	return _needs_of(who).levels.health


func _needs_of(who: Object) -> Needs:
	return _game.needs if who == _game.survivor else who.needs


func _is_hurt(who: Object) -> bool:
	return _health_of(who) < HEALS_TO - SCRATCH or _needs_of(who).bleeds > SEEPING or who == _game.survivor and _game.body.injuries.any(func(one: Body.Injury) -> bool: return not one.is_treated())


## Something that a bandage helps against, and that others can see. Hunger and bad air leave no wound.
func _has_wound(who: Object) -> bool:
	return _needs_of(who).wounds() > SCRATCH or _needs_of(who).bleeds > SEEPING or who == _game.survivor and _game.body.injuries.any(func(one: Body.Injury) -> bool: return not one.is_treated())


## Residents only see to wounds, see `_heals_to`.
func _is_up_to(who: Object, medic: Soldier) -> bool:
	return _is_hurt(who) and (not is_resident(medic) or _has_wound(who))


func _heals_to(who: Object, medic: Soldier) -> float:
	return minf(HEALS_TO, _health_of(who) + _needs_of(who).wounds()) if is_resident(medic) else HEALS_TO


## Whether they would do it for this one without being asked. A resident lets nobody bleed to death, but does no favors for somebody
## they dislike, and keeps away from whoever has lost their mind.
func _would_help(medic: Soldier, who: Soldier) -> bool:
	if medic is Outlaw:
		return who is Outlaw
	if not is_resident(medic) or who is Folk and who.dying:
		return true
	return medic.mind.opinions.of(who.id_of()) > Opinions.DISLIKES and not (who.mind and who.mind.madness)


func _needs_it(who: Object, medic: Soldier) -> bool:
	return _is_up_to(who, medic) or _gets_blood(who, medic)


## The same, and there is something to do it with. A bag of blood alone takes no bandage.
func _can_see_to(who: Object, medic: Soldier) -> bool:
	return _is_up_to(who, medic) and _has_dressings(medic, who) or _gets_blood(who, medic)


# --- blood ---

func _is_thin(who: Object) -> bool:
	return _needs_of(who).levels.blood < THIN


func _gets_blood(who: Object, medic: Soldier) -> bool:
	return _is_thin(who) and (_has_bag(medic) or who == _game.survivor and _game.inventory.has(BAG))


## In the box beside them, in the helicopter, or in the medic's own bag: see Supplies.
func _has_bag(medic: Soldier) -> bool:
	return _game.squad.supplies.has_one(BAG, medic)


func _give_bag(who: Object, medic: Soldier) -> void:
	if not _has_bag(medic) or not _game.squad.supplies.pays(BAG, medic):
		if who != _game.survivor or not _game.inventory.has(BAG):
			return
		_game.inventory.use_up(BAG)
	_needs_of(who).take({"blood": Needs.BAG})


## The soldiers' medic lives on what Reyes brings down, see Supplies, the police on their storage, and residents on what they have
## themselves, or on the survivor's own bandage for the survivor. Other people of a map have enough.
func _has_dressings(medic: Soldier, who: Object = null) -> bool:
	if medic is Officer:
		return _first_aid_of(medic) != ""
	if is_resident(medic) and (_first_aid_of(medic) != "" or who == _game.survivor and _game.inventory.has("bandage")):
		return true
	if is_resident(medic) and not _is_theirs(medic):
		return false
	return not _is_theirs(medic) or _who_has("bandage", medic) != null


## The medic, with what lies beside them, or for a nurse also one of the soldiers there who has some on him.
func _who_has(what: String, medic: Soldier) -> Soldier:
	for one: Soldier in [medic] + (_game.squad.men.filter(func(man: Soldier) -> bool: return man.place == medic.place) if medic is Folk else []):
		if _game.squad.supplies.has_one(what, one):
			return one
	return null


## In the pack of an officer or a resident, or in a drawer of theirs in the room where they stand. "" when there is none.
func _first_aid_of(medic: Civilian) -> String:
	for id: String in FIRST_AID:
		if id in medic.pack or medic.living() and medic.place == medic.living().store_path() and medic.living().stored([id]) > 0:
			return id
	return ""


## The same, wherever they are.
func _has_first_aid(medic: Civilian) -> bool:
	return _first_aid_of(medic) != "" or medic.living() and medic.living().stored(FIRST_AID) > 0


## Whoever runs the base cannot treat anybody any more, see Quartermaster.
func is_out_of_aid(medic: Civilian) -> bool:
	return is_medic(medic) and not _has_first_aid(medic)


func _takes_aid(medic: Civilian, id: String) -> void:
	if not medic.loses(id) and medic.living():
		medic.living().takes_from_drawer(id, medic)


func _is_theirs(medic: Soldier) -> bool:
	return medic in _game.squad.men or medic is Folk and _game.squad.rescue.has(medic)


## One bandage for each of them, and something to clean the wound with as long as there is any.
func _uses_dressings(medic: Soldier, who: Object = null) -> void:
	var id := _first_aid_of(medic) if medic is Officer or is_resident(medic) else ""
	if id == "" and is_resident(medic) and who == _game.survivor and _game.inventory.has("bandage"):
		_game.inventory.use_up("bandage")
		return
	if medic is Officer or id:
		_takes_aid(medic, id)
		if id == "bandage":
			_takes_aid(medic, "disinfectant")
		return
	if _is_theirs(medic):
		for what: String in ["bandage", "disinfectant"]:
			var from := _who_has(what, medic)
			if from:
				_game.squad.supplies.pays(what, from)


func _is_close(one: Dictionary) -> bool:
	return one.medic.place == _game.alife.place_of(one.who) and absf(one.medic.x - Alife.x_of(one.who)) < WAITS_WITHIN


func _are_enemies(one: Object, other: Object) -> bool:
	return one != other and (_game.alife.is_hostile(one, other) or _game.alife.is_hostile(other, one))


## The nearest one who needs it and whom they know about. Somebody else comes before themselves.
func _find(medic: Soldier) -> Object:
	if not _is_free(medic) or not _is_quiet(medic):
		return null
	if _may_begin_on_survivor(medic):
		return _game.survivor
	var best: Soldier
	for who in _game.alife.everybody():
		if who == medic or who.place != medic.place or not _can_see_to(who, medic) or not _can_be_treated(who) or _rests.get(who.id_of(), 0.0) > _game.traces.now():
			continue
		var knows := medic in _game.squad.men and who in _game.squad.men or medic.mind.senses.has(who.id_of())
		if not knows or not medic.mind.senses.is_open(who.x) or _is_shut_off(medic, who) or _are_enemies(medic, who) or medic_of(who) or not _would_help(medic, who):
			continue
		if best == null or absf(who.x - medic.x) < absf(best.x - medic.x):
			best = who
	if best == null and (not medic is Outlaw or medic.dresses_own_wounds()) and _can_see_to(medic, medic) and _rests.get(medic.id_of(), 0.0) <= _game.traces.now():
		return medic
	return best


## The police don't wait to be asked by somebody who stands before them, but they run after nobody.
func _may_begin_on_survivor(medic: Soldier) -> bool:
	var survivor := _game.survivor
	if not medic is Officer or medic.place != _game.level.scene_file_path or survivor.direction != 0.0 or not survivor.is_free() or survivor.is_hidden() or Handwork.is_going_on() or Conversation.current(_game):
		_still = 0.0
		return false
	_still += LOOKS_EVERY
	return _still >= STANDS_STILL and medic.mind.senses.has("player") and absf(medic.x - survivor.world_x) < COMES_WITHIN and _can_see_to(survivor, medic) and _rests.get("player", 0.0) <= _game.traces.now() \
		and medic.mind.senses.is_open(survivor.world_x) and not _is_shut_off(medic, survivor) and not _are_enemies(medic, survivor) and medic.mind.opinions.of("player") > Opinions.DISLIKES and not _game.alife.stops.has_me() and medic_of(survivor) == null


## Something closed between them. The bars of a cell are nothing that keeps an officer from it.
func _is_shut_off(medic: Soldier, who: Object) -> bool:
	return _game.building.is_barred(medic.place, medic.x, Alife.x_of(who)) or Walking.shut_between(_game, medic.place, medic.x, Alife.x_of(who)) is CellDoor and _bars(medic, who) == null


## The one closed door of a cell between an officer and somebody who can come up to it, or null.
func _bars(medic: Soldier, who: Object) -> CellDoor:
	if not medic is Officer or who is Convert:
		return null
	return Walking.shut_between(_game, medic.place, medic.x, Alife.x_of(who)) as CellDoor


func _reach_to(one: Dictionary) -> float:
	return WAITS_WITHIN if one.who is Soldier and one.who.does == Soldier.Does.DOWN and _bars(one.medic, one.who) else ARM + SLIPS


# --- medics of the police and from the building ---

## Somebody lies there and cries for help. Every medic whose ears it reaches knows about where that is. Nobody else has to understand it.
func hear_a_cry(who: Folk, loud: float) -> void:
	for medic: Folk in _game.alife.alive():
		if medic == who or not medic is Civilian or not can_dress(medic) or medic is Outlaw and not who is Outlaw or _are_enemies(medic, who) or medic.mind.senses.has(who.id_of()):
			continue
		if medic.mind.senses.hears(who.place, who.x, loud, medic.does == Soldier.Does.SLEEPS):
			knows_of.get_or_add(medic.id_of(), {})[who.id_of()] = {place = who.place, x = who.x + randf_range(-0.12, 0.12) * absf(who.x - medic.x) * float(who.place == medic.place), at = _game.traces.now(), cries = true}


## Whether a resident goes out for somebody of whom they know that: it takes nerve, and nothing heard of the monster on that floor lately.
func dares(medic: Civilian, known: Dictionary) -> bool:
	if medic.mind.nerve() < (NERVE_FOR_CRIES if known.get("cries", false) else NERVE):
		return false
	var it := medic.mind.senses.last_known(Mind.IT)
	return it.is_empty() or _game.building.floor_of(it.place) != _game.building.floor_of(known.place) or _game.traces.now() - it.at > DARES_AFTER


## Who is hurt, as far as they can know: before their eyes, screaming on their floor, or for an officer in the words of another one.
func _learns(medic: Civilian) -> void:
	var known: Dictionary = knows_of.get_or_add(medic.id_of(), {})
	var now := _game.traces.now()
	for id: String in known.keys():
		if now - known[id].at > REMEMBERS:
			known.erase(id)
	var others: Array = [] if not medic is Officer else _game.alife.alive().filter(func(one: Folk) -> bool: return one is Officer and one != medic and one.is_awake() and not one.is_in_fight() and (one.place == medic.place or _game.handsets.reaches(one.place, medic.place)))
	for who: Object in _game.alife.everybody() + [_game.survivor]:
		var id := Alife.id_of(who)
		var place := _game.alife.place_of(who)
		if who == medic or _are_enemies(medic, who) or who is Soldier and not who.is_out():
			known.erase(id)
			continue
		if medic.mind.senses.has(id) and place == medic.place:
			if _is_up_to(who, medic) and (medic is Officer or who is Soldier and _would_help(medic, who)):
				known[id] = {place = place, x = Alife.x_of(who), at = now, cries = who is Folk and who.dying != null}
			else:
				known.erase(id)
		elif _is_hurt(who):
			var heard := medic.mind.senses.last_known(id)
			if who is Folk and who.dying and heard and heard.how == "heard" and now - heard.at < SAYS_AGAIN:
				known[id] = {place = heard.place, x = heard.x, at = heard.at}
			for by: Officer in others:
				if by == who or by.place == place and by.mind.senses.has(id):
					known[id] = {place = place, x = Alife.x_of(who), at = now}
					break
	if not medic is Officer:
		if is_out_of_aid(medic) and now - medic.memory.get("said_no_aid", -INF) > SAYS_AGAIN and not medic.is_talking() and _is_quiet(medic) and _game.alife.alive().any(func(one: Folk) -> bool: return one.dying != null and one.place == medic.place and medic.mind.senses.has(one.id_of()) and known.has(one.id_of())):
			medic.memory.said_no_aid = now
			medic.say(NOTHING_LEFT.pick_random(), "", 0.0)
		return
	if known and is_out_of_aid(medic) and now - _said_none > SAYS_AGAIN and known.values().any(func(it: Dictionary) -> bool: return it.place == medic.place) and not medic.is_talking() and _is_quiet(medic):
		_said_none = now
		medic.say(PoliceTalk.NO_FIRST_AID.pick_random(), "", 0.0)


## Nothing in their hands that they cannot put down.
func _is_free(medic: Soldier) -> bool:
	return medic.is_awake() and medic.carries == null and not medic.is_talking() and not _game.squad.screening.uses(medic) and not _game.squad.rescue.checks(medic) \
		and medic.does in [Soldier.Does.STANDS, Soldier.Does.GUARDS, Soldier.Does.WALKS, Soldier.Does.READS, Soldier.Does.LISTENS, Soldier.Does.AIMS, Soldier.Does.WORKS]


## Neither gets up for it, nor is woken. Whoever lies there wounded waits for the fire on the roof first, see Casualty.
func _can_be_treated(who: Soldier) -> bool:
	if who in _game.squad.men and who.does == Soldier.Does.DOWN:
		return who.comes_to <= 0.0 and not who.is_carried and _game.squad.casualty._is_waiting()
	return who.is_out() and not who.is_carried and not _game.squad.rescue.checks(who) and not who.does in [Soldier.Does.SLEEPS, Soldier.Does.FALLS, Soldier.Does.HELD, Soldier.Does.CLIMBS, Soldier.Does.LANDS, Soldier.Does.DEAD, Soldier.Does.CARRIES] and _is_quiet(who)


## No fight, and nothing seen or heard of the monster for a while. By what they know themselves.
func _is_quiet(who: Soldier) -> bool:
	if who is Folk:
		var band := _game.alife.band_of(who)
		if band == null or band.wants in [Band.Wants.FIGHT, Band.Wants.FLEE, Band.Wants.HIDE] and who.does != Soldier.Does.DOWN:
			return false
	else:
		var squad := _game.squad
		if not squad.task in [Squad.Task.POST, Squad.Task.SEARCH, Squad.Task.CAMP, Squad.Task.CHECKPOINT] or squad.is_wary() or squad.casualty.keeps_waiting() or squad.casualty.needs_help() or squad._visits != "":
			return false
	if who.mind == null:
		return true
	for other: Folk in _game.alife.alive():
		if other.place == who.place and other.is_fit() and who.mind.senses.has(other.id_of()) and _game.alife.is_hostile(who, other):
			return false
	var it := who.mind.senses.last_known(Mind.IT)
	return it.is_empty() or not it.how in ["saw", "heard"] or (_game.traces.now() - it.at) * _game.clock.seconds_per_hour > CLEAR_FOR


func _goes_on(one: Dictionary) -> bool:
	var medic: Soldier = one.medic
	if not medic.is_awake() or _game.squad.rescue.checks(medic) or medic.does in [Soldier.Does.HELD, Soldier.Does.FLINCHES, Soldier.Does.FALLS, Soldier.Does.SHOOTS, Soldier.Does.RELOADS] or not _is_quiet(medic):
		return false
	if one.who == _game.survivor:
		return medic.place == _game.level.scene_file_path and not _game.survivor.is_hidden()
	return (one.hurt or one.bag) and one.who.place == medic.place and _can_be_treated(one.who) and one.walked < WALKS_FOR and one.who.does != Soldier.Does.FLINCHES


## Up to them, on the side where the medic comes from.
func _come(one: Dictionary, delta: float) -> bool:
	var medic: Soldier = one.medic
	var x := Alife.x_of(one.who)
	if medic != one.who:
		var level := _game.place_called(medic.place)
		var side := 1.0 if medic.x > x else -1.0
		var to := x + ARM * side
		var bars := _bars(medic, one.who)
		if bars:
			to = bars.position.x + bars.wall_width / 2.0 + AT_BARS * side
			if one.who is Folk and one.who.does != Soldier.Does.DOWN:
				one.sits = 0.0
				one.who.go(to - 2.0 * AT_BARS * side, Person.WALKS, delta)
		elif to < level.walk_from or to > level.walk_to: # with their back to a wall
			to = 2.0 * x - to
		one.walked += delta
		if absf(medic.x - to) > 5.0:
			if medic is Folk:
				medic.go(to, Person.WALKS, delta)
			else:
				medic.walk_to(to, Person.WALKS, delta)
			return true
		medic.facing = signf(x - medic.x)
		if bars and absf(x - medic.x) > _reach_to(one): # they are still on their way to the bars
			medic.stand_still()
			return true
	one.from = _health_of(one.who)
	one.to = _heals_to(one.who, medic)
	one.bag = _gets_blood(one.who, medic)
	_goes_to_work(medic)
	var words: Dictionary = _words(medic)
	_game.speech.say(words.alone if medic == one.who else words.bag.pick_random() if one.bag else _first_words(medic, one.who), medic)
	return true


func _goes_to_work(medic: Soldier) -> void:
	if medic is Outlaw:
		medic.pose = "winds"
	medic.start(Soldier.Does.WORKS)


static func _takes(one: Dictionary) -> float:
	return TAKES + (maxf(0.0, one.to - one.from) * 10.0 * TAKES_MORE if one.hurt else 0.0) + (BAG_TAKES if one.bag else 0.0)


func _treat(one: Dictionary, delta: float) -> void:
	var medic: Soldier = one.medic
	var before: float = one.done
	_goes_to_work(medic)
	one.done += delta
	if fmod(one.done, RUSTLES_EVERY) < fmod(before, RUSTLES_EVERY):
		_game.sounds.play_from(medic.place, "cloth", _game, medic.x, LOUD)
		_game.alife.noise(medic.place, medic.x, LOUD, medic)
		_game.mimic.hear_people(medic.place, medic.x, LOUD)
	var takes := _takes(one)
	var levels := _needs_of(one.who).levels
	if one.hurt:
		levels.health = maxf(levels.health, lerpf(one.from, one.to, minf(1.0, one.done / takes)))
	if one.done < takes:
		return
	if one.hurt:
		_uses_dressings(medic, one.who)
		_needs_of(one.who).stop_bleeding()
	if one.bag:
		_give_bag(one.who, medic)
	if one.who == _game.survivor:
		if one.hurt:
			_game.body.dress_all()
	elif one.who is Folk and one.who.does == Soldier.Does.DOWN:
		if one.who.dying:
			one.who.dying.be_saved(medic)
		else:
			one.who.start(Soldier.Does.STANDS)
	_drop(one, true)
	_game.alife.social.did(medic, "treated", one.who)
	if medic != one.who:
		var words: Dictionary = _words(medic)
		_game.speech.say(words.none if _is_thin(one.who) and not _gets_blood(one.who, medic) else words.ends.pick_random(), medic)


## Soldiers keep watch from one knee meanwhile, all others sit down. See Folk.show_himself.
func _keep_still(one: Dictionary, delta: float) -> void:
	if one.who == one.medic:
		return
	one.sits += delta
	if one.who == _game.survivor:
		return
	var who: Soldier = one.who
	if who.does == Soldier.Does.DOWN:
		if who is Folk: # nobody bleeds to death under a medic's hands
			who.comes_to = maxf(who.comes_to, 5.0)
		return
	if who is Folk:
		who.start(Soldier.Does.STANDS)
		who.facing = signf(one.medic.x - who.x) if one.medic.x != who.x else who.facing
	else:
		_hold_still(who, one.medic.x)


func _hold_still(who: Soldier, from: float) -> void:
	who.start(Soldier.Does.AIMS)
	who.kneels = true
	who.facing = signf(who.x - from) if from != who.x else who.facing


## They sit down for it once the medic is there, and get up again by walking off. False when that is the end of it.
func _mind_survivor(one: Dictionary) -> bool:
	var survivor := _game.survivor
	if not one.asked and one.from < 0.0 and survivor.direction != 0.0: # they have something better to do
		_drop(one)
		return false
	var gone: bool = absf(survivor.world_x - one.medic.x) > LOSES and one.from >= 0.0
	if gone or survivor.direction != 0.0 and one.sits > SITS_DOWN or one.sits > SITS_DOWN and not survivor.is_acting():
		_game.speech.say(_words(one.medic).leaves, one.medic)
		_drop(one)
		return false
	if one.sits == 0.0 and _is_close(one) and survivor.is_free():
		survivor.velocity = 0.0
		var side := signf(one.medic.x - survivor.world_x) if one.medic.x != survivor.world_x else survivor.facing
		survivor.act([{clip = "sit", time = 2.4, pictures = [0, 1], loop = true, turns = side, waits = "tended"}])
	return true


# --- the survivor as a nurse ----------------------------------------------------------------------------------------------

## A wound that a nurse can see to: the hurt soldier holds still, and it takes a bandage, theirs or the survivor's own.
func can_begin_on(man: Soldier) -> bool:
	return Careers.chosen == "nurse" and not man is Folk and not uses(man) and man.is_awake() and _is_hurt(man) and _is_quiet(man) and (_game.inventory.has("bandage") or _game.squad.supplies.has_one("bandage", man))


## In a talk. It begins once that is over: the hands wind a bandage, as for a wound of their own.
func begin_on(man: Soldier) -> void:
	_by_me = man
	_has_begun = false


var _has_begun := false


## Every frame, with the soldiers.
func mind_mine() -> void:
	var man := _by_me
	if man == null:
		return
	var is_near := man.is_awake() and man.place == _game.level.scene_file_path and absf(man.x - _game.survivor.world_x) < WAITS_WITHIN and _is_quiet(man)
	if is_near and (Conversation.current(_game) or _has_begun and Handwork.is_going_on()):
		_hold_still(man, _game.survivor.world_x)
		return
	if not is_near or _has_begun or Handwork.is_going_on():
		_by_me = null
		_stands_up(man)
		return
	_has_begun = true
	var work := WoundWork.new()
	work.injury = Body.Injury.new()
	work.injury.kind = "cut"
	work.step = "bandage"
	work.on_done = _have_dressed.bind(man)
	if not Handwork.start(_game, work):
		work.free()


func _have_dressed(man: Soldier) -> void:
	if not _game.squad.supplies.has_one("bandage", man) or not _game.squad.supplies.pays("bandage", man):
		_game.inventory.use_up("bandage")
	man.needs.levels.health = maxf(man.needs.levels.health, HEALS_TO)
	man.needs.stop_bleeding()
	man.mind.opinions.remember("treated", "player")
	_game.speech.say("That's good work. Thanks.", man)
