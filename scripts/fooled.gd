class_name Fooled
extends RefCounted
## Who falls for the calls for help that the Mimic sends over a hand radio (`game.handsets.fooled`), see ItsRadio. Everybody
## believes the first one. Each time that they went for nothing they believe the next one half as often, for as long as they live.
## Whoever believes it says so and goes into that room, so the Mimic knows that somebody comes, and waits there.

const BELIEVES := 1.0
const LESS := 0.5
const GOES := "goes"
const BELIEVED := "believed"
## Near enough to see that nobody is there.
const THERE := 90.0
const COMES := {
	"police": ["Copy, hold on! I'm coming to you.", "I hear you. Stay awake, I'm on my way.", "10-4, officer down. I'm moving."],
	"army": ["Copy, man down. I'm moving to you.", "Hold on. I'm coming to you.", "Copy. Stay on the net, I'm on my way."],
}
const CANNOT := {
	"police": ["I hear you! We can't get through to you from here. Hold on.", "There's no way to you from here. Press on the wound and stay awake."],
	"army": ["Copy, man down. I have no way to you. Hold on.", "Negative, I can't reach you. Stay awake. Stay on the net."],
}
const NOBODY := {
	"police": ["Nobody's here. That wasn't one of us.", "Empty. Somebody is playing with our radio."],
	"army": ["Nobody here. That call was a fake.", "Room's empty. Something has one of our radios."],
}

## {id: how many times}
var times := {}
## {id: {place, x, channel}} for those on their way.
var going := {}
## For measuring: nobody believes anything.
var is_off := false
var _game: Game


func _init(game: Game) -> void:
	_game = game


func chance(one: Person) -> float:
	return 0.0 if is_off else BELIEVES * pow(LESS, times.get(one.id_of(), 0))


## Somebody calls for help out of that room. The nearest who believes it goes, with those who are with them. Gives GOES, or
## BELIEVED when somebody would but cannot, or "". `from` is where the Mimic speaks: further off nobody hears it.
func hear(channel: String, place: String, x: float, seconds: float, from := "") -> String:
	var there := _game.handsets.who_answers(channel, from)
	var on := _game.building.floor_of(place)
	there.sort_custom(func(a: Person, b: Person) -> bool: return absi(_game.building.floor_of(a.place) - on) < absi(_game.building.floor_of(b.place) - on))
	var stuck: Person
	for one: Person in there:
		if randf() >= chance(one):
			continue
		var all := _officer_goes(one, place, x) if channel == Handsets.POLICE else _soldier_goes(one, place, x)
		if all.is_empty():
			stuck = stuck if stuck else one
			continue
		for each: Person in all:
			times[each.id_of()] = times.get(each.id_of(), 0) + 1
		going[one.id_of()] = {place = place, x = x, channel = channel}
		_game.sightings.answers(one, COMES[channel].pick_random(), seconds)
		return GOES
	if stuck: # believes it, and has learned nothing by it
		_game.sightings.answers(stuck, CANNOT[channel].pick_random(), seconds)
		return BELIEVED
	return ""


## Gives all who go, or [] when they cannot.
func _officer_goes(one: Officer, place: String, x: float) -> Array:
	var band := _game.alife.band_of(one)
	return band.fit() if band.leader() == one and _game.yelling.sends_officers(band, [place, x], true) else []


func _soldier_goes(man: Soldier, place: String, x: float) -> Array:
	var squad := _game.squad
	if man != squad.sweep.scout() or squad.men.size() < 2 and squad.rescue.people(): # nobody would be left with them
		return []
	if not squad.sweep.goes_to_voice(place, x, true):
		return []
	return [man] if squad.sweep.solo else squad.men.filter(func(one: Soldier) -> bool: return one.is_awake())


func update() -> void:
	for id: String in going.keys():
		var at: Dictionary = going[id]
		var one := _who(id)
		if one == null or not one.is_awake() or not _is_on_it(one, at):
			going.erase(id)
		elif one.place == at.place and absf(one.x - at.x) < THERE and one.mind.sure_of(Mind.IT) < 0.3 and not one.is_in_fight():
			going.erase(id)
			_game.sightings.answers(one, NOBODY[at.channel].pick_random(), 2.0)


func _who(id: String) -> Person:
	for man: Soldier in _game.squad.men:
		if man.id_of() == id:
			return man
	return _game.alife.person(id)


func _is_on_it(one: Person, at: Dictionary) -> bool:
	if not one is Officer:
		return _game.squad.task == Squad.Task.SEARCH and _game.squad._target == [at.place, at.x]
	var band := _game.alife.band_of(one)
	if band == null or band.wants != Band.Wants.LOOK or band.goal != [at.place, at.x]:
		return false
	band._for = 0.0 # it may be a long way, and somebody lies there
	return true


func to_save() -> Dictionary:
	return times.duplicate()


func from_save(kept: Dictionary) -> void:
	times = kept.duplicate()
	going.clear()
