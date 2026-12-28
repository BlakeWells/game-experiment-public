class_name PoliceRadio
extends RefCounted
## The two-way radio of the police on floor 20 (`game.alife.police_radio`). It still receives, but nobody hears them: the RF
## power module of its transmitter is burnt out. The radio repeater of the building has the same one, and a spare for it lies in
## the main maintenance room on floor 23. They go and get it (DeedsOfRadio), or somebody brings it to them. Then it takes TAKES
## hours of work at the desk. As soon as it works they call: soldiers who are in the building answer at once, else a team of four
## lands within ARRIVES hours. Only two in the building ask how bad it is, see `tells`. If it is, they fly out with whoever is
## clean, and come back with two more. From then on both sides hear each other, wherever they are, and the soldiers make their way to the
## checkpoint: two of a team of four at once, see Vanguard, else all of them later (`Objectives`, "link"). Once they have met, the police leave with them, see Withdrawal.

const PART := "rf_module"
## Where the spare lies, see Extras.MASKS.
const LIES_IN := "maintenance_23"
const TAKES := 5.0
## Hours of work for one of them to pry the steel door of that room open. Two halve it: twenty hours, as the designer
## wants it. The survivor can also crawl through the vent of that room. How long they live to work there shows dev/radio_days with PRIES=999.
const PRIES := 40.0
## Hours from the call until they land. Three at the most.
const ARRIVES := Vector2(1.5, 2.9)
## The day from which they no longer put off the way to the roof for it.
const GIVES_UP := 9
## Where one works on it, as long as the checkpoint has no desk of its own for it (a marker called TwoWayRadio).
const MARKER := "TwoWayRadio"
const DESK_AT := 1336.0
## So far from the radio they stand up from the chair in front of it.
const SEAT := -32.0
## Hours between two talks over the air, between two calls that nobody comes for, and until the soldiers try to get there again.
const TALKS_EVERY := 2.5
const CALLS_EVERY := 24.0
const TRIES_AGAIN := 3.0
const TRIES := 3
## Hours for which they still call it bad after they noticed the Mimic.
const BAD_FOR := 12.0
## Hours that the soldiers need to get down to them while nobody watches.
const GETS_THERE := 1.5
## Every so many seconds the soldiers say where they are, once they are on that floor.
const REPORTS_EVERY := 4.0

enum Stage {BROKEN, FITTED, WORKS}

var stage := Stage.BROKEN
## Hours of work on the steel door so far, and how many it takes.
var pried := 0.0
var pries_for := PRIES
## Hours of work on it so far, and when the part went in.
var worked := 0.0
var brought_by := ""
var fitted_at := 0.0
## Whoever of them had it last, and all of them know that.
var carrier := ""
## They were in that room, and the part was not.
var is_gone := false
## When they last called, or below 0.
var called_at := -INF
## Soldiers have answered, and are still here.
var has_contact := false
var has_met := false
var tries := 0
## The survivor works on it now, or somebody has just left it to them.
var is_mine := false
var is_lent := false
var _talks_at := 0.0
var _goes_at := 0.0
var _on_way := 0.0
var _reports_in := 0.0
## What is still to be said over the air: [[who, what], ...]. Nobody as `who` is the ship.
var _air := []
var _pause := 0.0
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- how far they are --------------------------------------------------------------------------------------------------------

func now() -> float:
	return _game.traces.now()


func needs_part() -> bool:
	return stage == Stage.BROKEN


func officers() -> Array:
	return _game.alife.people.filter(func(one: Folk) -> bool: return one is Officer and one.is_out())


## One of them has it, or it lies in their locker.
func has_part() -> bool:
	return officers().any(func(one: Officer) -> bool: return PART in one.pack or one.living() is Duty and (one.living() as Duty).stored([PART]) > 0)


## Nobody has it yet, so whoever brings it is welcome.
func wants_part() -> bool:
	return needs_part() and not has_part()


## The part is still up there as far as they know, and nobody has it.
func is_to_be_fetched() -> bool:
	return needs_part() and not is_gone and not has_part()


## They are still at their checkpoint and can hope for it, so they do not leave for the roof.
func keeps_them() -> bool:
	if _game.alife.ascent.has_joined or _game.clock.day >= GIVES_UP and stage == Stage.BROKEN and not has_part():
		return false
	match stage:
		Stage.BROKEN: return has_part() or not is_gone
		Stage.FITTED: return true
	return has_contact and tries < TRIES or is_on_its_way()


## Where one sits to work on it: {place, x}, or {} on a map without the checkpoint.
func desk() -> Dictionary:
	if Police.post() == "":
		return {}
	var place := Building.place(Police.post())
	var marker := _game.place_called(place).find_child(MARKER, true, false) as Node2D
	return {place = place, x = (marker.position.x if marker else DESK_AT) + SEAT}


## Whoever of them sits at it now, or null.
func who_works() -> Officer:
	for one: Officer in officers():
		if one.is_at_radio():
			return one
	return null


func hours_left() -> int:
	return maxi(1, ceili(TAKES - worked))


## For whoever asks how far they are.
func words() -> String:
	match stage:
		Stage.BROKEN: return "It receives, but nobody hears us. The power module burnt out, the part that puts out the signal. The building's repeater takes the same one, and the spare is in the main maintenance room on 23." if not is_gone else "It receives, but nobody hears us. The spare power module was on 23. Somebody was there before us."
		Stage.FITTED: return "The new module is in. Now solder, tune, test. About %d hours of work left." % hours_left()
	if _game.alife.ascent.has_joined:
		return "It works. We are with the soldiers now."
	if has_contact:
		return "It works. The soldiers hear us, and they are coming down to us."
	if is_on_its_way():
		return "It works. The ship heard us. A team is on its way."
	return "It works, but right now nobody answers."


func is_on_its_way() -> bool:
	return stage == Stage.WORKS and called_at > -INF and _game.flight.is_called()


# --- the part ----------------------------------------------------------------------------------------------------------------

## The survivor gives it to one of them. False when there is nothing to give, or no need.
func take_part(by: Officer) -> bool:
	if not wants_part() or not _game.inventory.has(PART):
		return false
	_game.inventory.use_up(PART)
	by.gets(PART)
	carrier = str(by.data.id)
	_game.alife.social.did(_game.survivor, "brought", by)
	for one: Officer in officers(): # they tell each other at once
		one.mind.opinions.remember("brought", "player", "me", "", "radio %s" % by.id_of(), Officer.GRATEFUL)
	_game.event_log.note("radio", "You brought the police the part for their radio", by.place)
	return true


## Work on the steel door in front of it. True once it is open.
func pry(hours: float) -> bool:
	pried += hours
	return pried >= pries_for


## Why they can work on it at all, for the console: without the part nobody can.
func how_it_came() -> String:
	return "%s brought the part from floor 23. It has been in the radio since day %d, %02d:%02d" % [brought_by if brought_by else "Somebody", int(fitted_at / 24.0), int(fposmod(fitted_at, 24.0)), int(fposmod(fitted_at, 1.0) * 60.0)]


func is_carrier(body: String) -> bool:
	return needs_part() and carrier != "" and body == "folk:" + carrier


func was_found(by: Person) -> void:
	carrier = str(by.data.id)
	_game.event_log.note("radio", "%s has the part for the police radio" % by.called, by.place)


## It is in, and the real work begins. `by` is whoever brought it, by name.
func fit(by := "") -> void:
	if stage != Stage.BROKEN:
		return
	stage = Stage.FITTED
	fitted_at = now()
	brought_by = by
	_game.event_log.note("radio", "The part from floor 23 is in the police radio%s. %d hours of work are left" % [", %s brought it" % by if by else "", TAKES], desk().get("place", ""))


## Only one pair of hands fits in there, so it never goes faster than the clock. True once it works.
func work(hours: float) -> bool:
	if stage == Stage.FITTED:
		worked = minf(worked + hours, now() - fitted_at + 0.01)
		if worked >= TAKES:
			stage = Stage.WORKS
			_game.event_log.note("radio", "The police radio works again", desk().get("place", ""))
	return stage == Stage.WORKS


# --- calling -----------------------------------------------------------------------------------------------------------------

func are_soldiers_here() -> bool:
	return _game.squad.is_out() and not _game.squad.men.is_empty()


## Whoever leads them, or null.
func _man() -> Soldier:
	if are_soldiers_here() and _game.squad.vanguard.is_on(): # they are the ones on their way
		return _game.squad.vanguard.first()
	return _game.squad.leader() if are_soldiers_here() else null


## The team that the police called for has landed, and says so.
func meets_team(line: String, answer: String) -> void:
	has_contact = true
	tries = 0
	_goes_at = now() + TRIES_AGAIN
	_on_way = 0.0
	_talks_at = now() + TALKS_EVERY
	_air.clear()
	adds(line, answer)


func adds(line: String, answer: String) -> void:
	_air.append([_man(), line])
	if _who_listens():
		_air.append([_who_listens(), answer])


## There is somebody to call.
func may_call() -> bool:
	return stage == Stage.WORKS and not has_contact and not _game.alife.ascent.has_joined and now() - called_at >= (0.2 if are_soldiers_here() else CALLS_EVERY) and not (is_on_its_way() and not are_soldiers_here())


## Whoever sits at it speaks. `by` is null for the survivor.
func call_them(by: Officer) -> void:
	called_at = now()
	var at := desk()
	if are_soldiers_here():
		_answers(by)
		return
	var comes := _game.flight.call_by_radio(randf_range(ARRIVES.x, ARRIVES.y))
	if by:
		_air = [[by, RadioTalk.CALL.format({count = RadioTalk.count(officers().size())})]]
	if comes:
		_air.append([null, RadioTalk.SHIP.pick_random()])
		if by:
			_air.append([by, RadioTalk.THANKS.pick_random()])
		_game.event_log.note("radio", "%s reached the ship by radio. A team of four lands within three hours" % ("The police" if by else "You"), at.get("place", ""))
	elif _game.flight.is_called() and by:
		_air.append([null, RadioTalk.SHIP_BUSY])
	elif _game.flight.can_answer():
		_air.append([null, RadioTalk.SHIP_LATER.pick_random()])


## A soldier hears them.
func _answers(by: Officer) -> void:
	var man := _man()
	if man == null or not man.is_awake():
		called_at = now() - CALLS_EVERY
		return
	has_contact = true
	tries = 0
	_goes_at = now()
	_on_way = 0.0
	_talks_at = now() + TALKS_EVERY
	if by == null:
		return
	_air = [[by, RadioTalk.HELLO.format({count = RadioTalk.count(officers().size())})], [man, RadioTalk.ANSWERS.pick_random()]]
	var asks := _game.squad.could_fetch_men()
	if asks:
		_air.append([man, RadioTalk.ASKS.pick_random()])
	if asks and is_bad(by):
		_air.append([by, RadioTalk.BAD.pick_random()])
		tells(true)
	else:
		_air.append([by, RadioTalk.BLOCKED if _game.building.is_cut_off(Police.FLOOR) else RadioTalk.HOLDS.pick_random()])
	_tells(by, man)
	_game.event_log.note("radio", "The police and the soldiers talk to each other by radio", by.place)


## What an officer makes of it: some of them are dead, somebody is hurt, they run out of rounds, or it was here a short time ago.
func is_bad(one: Officer) -> bool:
	var here := officers()
	var it: Dictionary = one.mind.senses.last_known(Mind.IT)
	return here.size() < Police.roster().size() or here.any(func(other: Officer) -> bool: return not other.is_fit() or other.out_of_ammo()) or not it.is_empty() and now() - it.at < BAD_FOR


## How it looks down here, as one of the two soldiers asked. When it is bad they leave at once with whoever is clean and come
## back with two more, see Squad.fetches_men.
func tells(bad: bool) -> void:
	var man := _man()
	if not bad or man == null or not _game.squad.could_fetch_men():
		return
	_air.append([man, RadioTalk.FETCHES.pick_random()])
	_game.squad.fetches_men()
	_game.event_log.note("radio", "The two soldiers fly out to come back with two more", man.place)


## What one knows of the Mimic and of people, the other knows from then on.
func _tells(one: Officer, man: Soldier) -> void:
	one.mind.talk_with(man.mind)
	for other: Officer in officers():
		if other != one and other.is_awake():
			other.mind.talk_with(man.mind)


# --- every frame -------------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_speaks(delta)
	if stage != Stage.WORKS:
		return
	if has_contact and not are_soldiers_here():
		has_contact = false
		called_at = now() - CALLS_EVERY + 1.0
	if _game.alife.ascent.has_joined:
		if not has_met:
			has_met = true
			_game.event_log.note("radio", "The soldiers and the police have found each other", _man().place if _man() else "")
		return
	if not has_contact:
		return
	var man := _man()
	var one := _who_listens()
	if man == null or one == null:
		return
	_reports_in -= delta
	if _reports_in <= 0.0 and (_game.squad.for_police or _game.squad.vanguard.is_on()) and _game.building.floor_of(man.place) == _game.building.floor_of(one.place):
		_reports_in = REPORTS_EVERY
		for other: Officer in officers():
			if other.is_awake() and not other.mind.senses.has(man.id_of()):
				other.mind.senses.be_told(man.id_of(), man.place, man.x)
	if now() >= _talks_at and _air.is_empty() and man.is_awake() and not man.is_in_fight() and not one.is_in_fight():
		_talks_at = now() + TALKS_EVERY
		_air = RadioTalk.news(_game, one, man)
		_tells(one, man)


func _who_listens() -> Officer:
	for one: Officer in officers():
		if one.is_awake():
			return one
	return null


## One line after the other. It comes out of the set on the desk, and the survivor beside that hears it. What the soldiers
## get on their end is in their headsets.
func _speaks(delta: float) -> void:
	_pause -= delta
	if _air.is_empty() or _pause > 0.0:
		return
	var next: Array = _air.pop_front()
	var speaker: Person = next[0] if is_instance_valid(next[0]) else null
	if speaker and (not speaker.is_out() or not speaker.is_awake() or speaker.is_in_fight()):
		_air.clear()
		return
	var line: String = next[1]
	if speaker:
		_game.speech.say(line, speaker)
	var at := desk()
	if at and not speaker is Officer and at.place == _game.shown_place() and (speaker == null or speaker.place != at.place):
		_game.sounds.play_from(at.place, "radio_click", _game, at.x, 0.3)
		_game.speech.say_from(_game.sounds.interference.over_the_air(_game, line, speaker), at.place, at.x, Speech.TALK, Speech.How.RADIO, "Desk radio")
	_pause = Speech.how_long(line) + 0.4


# --- the soldiers on their way to them -----------------------------------------------------------------------------------------

## Whether they want to go down there now, and whether there is a way as far as the police told them.
func wants_link() -> bool:
	return has_contact and not _game.squad.vanguard.is_on() and not _game.squad.wants_men and not _game.alife.ascent.has_joined and tries < TRIES and now() >= _goes_at and not _game.building.is_cut_off(_game.building.floor_of(_meets_in())) and _who_listens() != null


## One of them is on the way out to the soldiers, so those do not turn round now.
func comes_out() -> bool:
	return officers().any(func(one: Officer) -> bool: return one.living() is Duty and one.living().job.get("deed", "") == "report")


func _meets_in() -> String:
	return Building.place(_game.alife.ascent.home())


## A team is on its way to the roof, or down to them.
func are_coming() -> bool:
	return stage == Stage.WORKS and not _game.alife.ascent.has_joined and (has_contact or is_on_its_way())


## The soldiers have called from the floor above, or are on this one.
func are_near() -> bool:
	var man := _man()
	return man != null and (_game.squad.for_police or _game.squad.vanguard.is_on()) and _game.building.floor_of(man.place) <= link_floor() + 1 and man.place != Squad.ROOF


func link_floor() -> int:
	return _game.building.floor_of(_meets_in())


func sets_out() -> void:
	tries += 1
	_goes_at = now() + TRIES_AGAIN


## Hours went by at once: they get there, unless something is in the way.
func passes(hours: float) -> void:
	if not wants_link() or _game.squad.objectives.protects():
		return
	_on_way += hours
	if _on_way >= GETS_THERE:
		var one := _who_listens()
		_tells(one, _man())
		_game.alife.ascent.joins()


# --- keeping it --------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {stage = stage, carrier = carrier, pried = pried, worked = worked, brought_by = brought_by, fitted_at = fitted_at, is_gone = is_gone, called_at = called_at if called_at > -INF else -1.0, has_contact = has_contact, has_met = has_met, tries = tries, talks_at = _talks_at, goes_at = _goes_at}


func from_save(kept: Dictionary) -> void:
	stage = kept.get("stage", Stage.BROKEN)
	carrier = kept.get("carrier", "")
	pried = kept.get("pried", 0.0)
	worked = kept.get("worked", 0.0)
	brought_by = kept.get("brought_by", "")
	fitted_at = kept.get("fitted_at", 0.0)
	is_gone = kept.get("is_gone", false)
	called_at = kept.get("called_at", -1.0)
	if called_at < 0.0:
		called_at = -INF
	has_contact = kept.get("has_contact", false)
	has_met = kept.get("has_met", false)
	tries = kept.get("tries", 0)
	_talks_at = kept.get("talks_at", 0.0)
	_goes_at = kept.get("goes_at", 0.0)
	_air.clear()
