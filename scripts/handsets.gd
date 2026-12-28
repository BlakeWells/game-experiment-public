class_name Handsets
extends RefCounted
## The hand radios of the police and of the soldiers (`game.handsets`). Each side keeps to one frequency, and everybody on it
## hears everybody else: officers and soldiers carry one, whoever takes one from a body has it too, and so has the Mimic, see
## ItsRadio. The survivor can tune theirs to any frequency, also the pocket radio, which only receives. What is said there is
## heard while it is switched on in a hand, a pocket or the bag, and can be answered: see RadioPanel and HandsetTalk. What
## comes out of it is heard by people who are near, unless headphones are plugged in, and by the Mimic and converts too. When it
## is near, on either end, words are lost: see Interference.
##
## The concrete of the building swallows it (`reaches`): up to `CLEAR` floors apart every word is clear. Further away the
## survivor gets less and less of it, and nobody else understands anything. They don't know that, so they go on asking.
##
## The radio on the desk of the police that reaches the military is another one, see PoliceRadio.

const POLICE := "police"
const ARMY := "army"
const ITEMS := {POLICE: "police_radio", ARMY: "army_radio"}
## In MHz: where both sides are, and where a pocket radio is before anybody turns its knob.
const TUNED_TO := {POLICE: "482.106", ARMY: "138.475"}
const POCKET := "receiver"
const HISSES_AT := "162.400"
const LOWEST := 30.0
const HIGHEST := 512.0
## So many floors apart they understand each other, and how much the survivor still gets of a line for each floor more.
const CLEAR := 2
const GETS := [0.7, 0.5, 0.32, 0.18]
## Lines kept for each frequency.
const KEEPS := 40
## Game hours that it runs on one set of batteries.
const LASTS := 30.0
## How far it can be heard by others, and the voice of whoever talks into it.
const SOUNDS := 0.3
const TALKS := 0.35
## Seconds between two checks among the officers, and until the other one answers.
const EVERY := Vector2(70.0, 160.0)
const ANSWERS := 1.2
## Hours that they don't believe somebody who gave a false name.
const DISTRUSTS := 12.0
## Seconds in which an answer is meant for whoever spoke last.
const JUST_NOW := 60.0

## To somebody who is too far away to hear it.
const UPDATE := ["{other}, {me}. Status?", "{other}, {me}. Where are you?", "{other}, {me}. Give me an update."]
const NO_WORD := ["{other}, come in.", "{other}, do you copy? ... Nothing.", "{other}, answer me. ... No answer."]

## How they know the survivor on each channel: "own", "resident" or "finder". Only by voice: a badge they have not seen.
var known := {}
var distrusts_until := {}
## When help was asked for there last.
var asked_help := {}
## The last voice on each channel: {by, at}. `by` is null for the survivor.
var last := {}
## {MHz: [{at, line, mine}]}, what the survivor heard and said there.
var log := {}
## {MHz: what it is called} for the frequencies that the survivor has come across.
var stations := {}
## The one that looks for voices by itself, see `scan`.
var scans: Item
## What is still to be answered on the radio of the survivor: [{by, channel, line, wait}].
var replies := []
var fooled: Fooled
var _next := 60.0
var _talk := []
var _in := 0.0
var _game: Game


func _init(game: Game) -> void:
	_game = game
	fooled = Fooled.new(game)


static func channel_of_item(id: String) -> String:
	return str(ITEMS.find_key(id)) if id in ITEMS.values() else ""


# --- that of the survivor ------------------------------------------------------------------------------------------------------

## Every radio on them that can be tuned.
func carried() -> Array:
	return (ITEMS.values() + [POCKET]).map(func(id: String) -> Item: return _game.inventory.find(id)).filter(func(one: Item) -> bool: return one != null)


## One that is carried and on, for this channel. Null when there is none.
func one_for(channel: String) -> Item:
	for item: Item in running():
		if channel_on(item) == channel:
			return item
	return null


func running() -> Array:
	return carried().filter(func(one: Item) -> bool: return one.runs and one.charge > 0.0)


## The one that is looked at first: where somebody spoke last. One that is on comes before one that is off.
func first() -> Item:
	var all := running() if running() else carried()
	all.sort_custom(func(a: Item, b: Item) -> bool: return _heard_at(a) > _heard_at(b))
	return all[0] if all else null


static func can_be_tuned(id: String) -> bool:
	return id == POCKET or id in ITEMS.values()


## A pocket radio only receives.
static func can_send(item: Item) -> bool:
	return item.id in ITEMS.values()


static func mhz(item: Item) -> String:
	return item.tuned if item.tuned else TUNED_TO.get(channel_of_item(item.id), HISSES_AT)


## Who talks where that one is tuned to: POLICE, ARMY or "".
static func channel_on(item: Item) -> String:
	return str(TUNED_TO.find_key(mhz(item))) if mhz(item) in TUNED_TO.values() else ""


func tune(item: Item, to: float) -> void:
	item.tuned = "%.3f" % clampf(to, LOWEST, HIGHEST)
	if scans == item:
		scans = null


## It goes through all of them until it catches a voice. That only works while somebody talks near enough.
func scan(item: Item) -> void:
	scans = null if scans == item else item


func meets(channel: String, named := "") -> void:
	var at: String = TUNED_TO[channel]
	if named or not stations.has(at):
		stations[at] = named if named else "Voices"


func called(channel: String) -> String:
	return "Police" if channel == POLICE else "Military"


## Gives the words for the screen it was switched on.
func turn(item: Item) -> String:
	if item.charge <= 0.0:
		item.runs = false
		return "Dead. It needs new batteries."
	item.runs = not item.runs
	_game.sounds.play("radio_click", _game, _game.survivor.world_x, 0.4)
	if item.runs:
		_game.sounds.air(1.5, _game.level.scene_file_path, _game, _game.survivor.world_x)
	return "%s MHz. Nobody is talking." % mhz(item) if item.runs else "Off."


## The key for it: the radio up close.
func press() -> void:
	var item := first()
	if item and not _game.is_seized():
		talk_on(item)


func _heard_at(item: Item) -> float:
	return last.get(channel_on(item), {}).get("at", -INF)


func talk_on(item: Item) -> void:
	RadioPanel.open(_game, item)


## A voice on that channel, for the survivor. False when they have no radio for it that is on. `from` is who speaks.
func comes_out(channel: String, line: String, from: Node2D) -> bool:
	var here := _game.level.scene_file_path
	last[channel] = {by = from, at = _game.traces.now()}
	if from is Person:
		_game.mimic.calls.radio.overhears(channel, line, from.place)
	else:
		_game.records.heard_from(from, line)
	var item := one_for(channel)
	if item == null and scans and scans in running():
		item = scans
		item.tuned = TUNED_TO[channel]
		scans = null
	if item == null:
		return false
	var words := _game.sounds.interference.over_the_air(_game, through(line, from.place, here), from)
	_game.sounds.play("radio_click", _game, _game.survivor.world_x, 0.3)
	var panel := RadioPanel.current(_game)
	if panel and panel.item == item: # it can be read there
		_game.speech.note(name_of(item), words, Speech.RADIO)
		_game.sounds.air(Speech.how_long(words), here, _game, _game.survivor.world_x)
	else:
		_game.speech.say_from(words, here, _game.survivor.world_x, Speech.TALK, Speech.How.RADIO, name_of(item))
	keep(channel, words)
	if not item.quiet:
		_game.be_heard_by_radio(SOUNDS)
	return true


static func name_of(item: Item) -> String:
	return Item.ALL[item.id].name


## Into the list of that frequency.
func keep(channel: String, line: String, mine := false, at := "") -> void:
	at = at if at else TUNED_TO[channel]
	var lines: Array = log.get_or_add(at, [])
	lines.append({at = _game.traces.now(), line = line, mine = mine})
	if lines.size() > KEEPS:
		lines.pop_front()
	if channel:
		meets(channel)


# --- how far it goes -------------------------------------------------------------------------------------------------------------

func floors_apart(one: String, other: String) -> int:
	return 0 if one == other else absi(_game.building.floor_of(one) - _game.building.floor_of(other))


## Near enough to understand a word. For everybody but the survivor that is all or nothing.
func reaches(one: String, other: String) -> bool:
	return floors_apart(one, other) <= CLEAR


## What is left of a line on its way through the building.
func through(line: String, from: String, to: String) -> String:
	var more := floors_apart(from, to) - CLEAR
	if more <= 0:
		return line
	var left := Speech.with_gaps(Speech.plain(line), GETS[mini(more, GETS.size()) - 1])
	return left if left else "..."


# --- who is on it ----------------------------------------------------------------------------------------------------------------

## Those with a radio on that channel who could answer now, the one in charge first. With `from` only who hears it from there.
func who_answers(channel: String, from := "") -> Array:
	if channel == "":
		return []
	var all: Array = _game.squad.everybody() if channel == ARMY else _game.alife.alive()
	var some := all.filter(func(one: Person) -> bool:
		return _game.sightings.channel_of(one) == channel and Sightings.can_speak(one) and not one.is_in_fight() and (from == "" or reaches(from, one.place)))
	some.sort_custom(func(a: Person, b: Person) -> bool: return a.called < b.called and a.surname() != "Delgado" or b.surname() != "Delgado" and a.surname() == "Delgado")
	return some


func trusts(channel: String) -> String:
	return "" if _game.traces.now() < distrusts_until.get(channel, -INF) else "own" if channel == POLICE and Careers.chosen == "police" else known.get(channel, "")


# --- every frame -----------------------------------------------------------------------------------------------------------------

func update(delta: float) -> void:
	fooled.update()
	var hours := delta / _game.clock.seconds_per_hour
	if scans and not scans in running():
		scans = null
	for item: Item in carried():
		if can_send(item):
			meets(channel_of_item(item.id), called(channel_of_item(item.id)))
		if item.runs and item.id != POCKET: # that one counts for itself, see Receiver
			item.charge = maxf(0.0, item.charge - hours / LASTS)
			if item.charge <= 0.0:
				item.runs = false
				_game.say("The radio went dead.")
	_answer(delta)
	if _talk:
		_in -= delta
		if _in <= 0.0:
			var now: Array = _talk.pop_front()
			if now[0] in who_answers(POLICE):
				_in = Speech.how_long(now[1]) + ANSWERS
				_game.sightings.send(now[0], now[1], Speech.LOW, false)
			else:
				_talk.clear()
		return
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(EVERY.x, EVERY.y)
		if Conversation.current(_game) == null:
			_talk = checks()
			_in = 0.0


## What was asked on the radio of the survivor is answered one after the other.
func _answer(delta: float) -> void:
	if replies.is_empty():
		return
	replies[0].wait -= delta
	if replies[0].wait > 0.0:
		return
	var it: Dictionary = replies.pop_front()
	if not is_instance_valid(it.by):
		return
	if it.by is Mimic:
		if it.by.calls.radio.can_answer(it.channel):
			comes_out(it.channel, it.line, it.by)
	elif Sightings.can_speak(it.by):
		_game.sightings.send(it.by, it.line, Speech.LOW, false)


func reply(channel: String, by: Node2D, line: String) -> void:
	replies.append({by = by, channel = channel, line = line, wait = ANSWERS + (Speech.how_long(replies[-1].line) if replies else 0.0)})


## Two officers who are apart say where they are and what they do. All of it is true, as far as they know.
func checks() -> Array:
	var all := who_answers(POLICE)
	all.shuffle()
	for one: Officer in all:
		for other: Officer in all:
			if one != other and _game.sightings.is_apart(one, other):
				if not reaches(one.place, other.place): # nobody hears that, and they cannot know why
					return [[one, UPDATE.pick_random().format({other = other.surname(), me = one.surname()})], [one, NO_WORD.pick_random().format({other = other.surname()})]]
				if randf() < 0.4:
					return [[other, "%s, %s. Where are you?" % [one.surname(), other.surname()]], [one, "%s. %s" % [BoardTalk._big(where(one)), HandsetTalk.doing(_game, one)]], [other, HandsetTalk.COPIES.pick_random()]]
				return [[one, "%s, %s. I'm %s. %s" % [other.surname(), one.surname(), where(one), HandsetTalk.doing(_game, one)]], [other, HandsetTalk.COPIES.pick_random()]]
	return []


func where(one: Person) -> String:
	return "at the post" if one is Officer and one.living() and one.place == one.living().home_path() else BoardTalk.where(_game, one.place)


## What somebody calls themselves there.
func name_on_air(one: Person) -> String:
	return Squad.short_name(one) if _game.sightings.channel_of(one) == ARMY else one.surname()


func to_save() -> Dictionary:
	return {known = known.duplicate(), distrusts = distrusts_until.duplicate(), help = asked_help.duplicate(), fooled = fooled.to_save(), log = log.duplicate(true), stations = stations.duplicate()}


func from_save(kept: Dictionary) -> void:
	known = kept.get("known", {}).duplicate()
	distrusts_until = kept.get("distrusts", {}).duplicate()
	asked_help = kept.get("help", {}).duplicate()
	fooled.from_save(kept.get("fooled", {}))
	log = kept.get("log", {}).duplicate(true)
	stations = kept.get("stations", {}).duplicate()
	scans = null
	replies.clear()
