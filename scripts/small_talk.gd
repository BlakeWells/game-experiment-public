class_name SmallTalk
extends RefCounted
## What the soldiers say to each other while nothing happens. They talk whether anybody listens or not; the survivor hears
## as much of it as gets through. Nobody else is meant by it, so it also tells who is where to whoever keeps still.

## Real seconds between two of them.
const EVERY := Vector2(70.0, 170.0)
## So much sooner after a death, and how often it is about that then.
const SOONER := 0.45
const ABOUT_IT := 0.75
const CLOSE := 420.0
const LINES := [
	[["conner", "Doc, get some sleep. I've got the watch."], ["james", "Wake me at two."], ["conner", "Roger."]],
	[["james", "Ammo check."], ["conner", "Full load, one in the gun."], ["james", "Good. Keep it that way."]],
	[["conner", "How many people live in this building?"], ["james", "The list says a few hundred. Assume most of them are gone."], ["conner", "We'll still check every door."]],
	[["conner", "It's quiet."], ["james", "It listens. Keep your voice down."]],
	[["james", "Someone calls through a door. What do you ask for?"], ["conner", "Name, branch, hour."], ["james", "And if it gets one wrong?"], ["conner", "Door stays shut."]],
	[["conner", "Hudson's all dark from up here."], ["james", "It was lit up when we held the crossing. Stay off the windows."]],
	[["pilot", "Fuel for the flight home, plus ten minutes."], ["conner", "Ten minutes is plenty, ma'am."], ["pilot", "It's a reserve, Wells. We don't touch it."]],
	[["pilot", "Wind's picking up."], ["james", "Can you still take off?"], ["pilot", "For now. If that changes, I'll tell you."]],
]

var _wait := 40.0
var _told := []
## What they said about a death, by its first line. The radio looks here as well.
static var _grieved := []


func update(game: Game, delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 5.0
	var squad := game.squad
	if not squad.is_out() or not squad.task in [Squad.Task.POST, Squad.Task.CAMP, Squad.Task.CHECKPOINT] or squad.outlaw or squad._says_wait > 0.0 or Conversation.current(game):
		return
	var free := squad.everybody().filter(func(man: Soldier) -> bool: return man.is_out() and man.is_awake() and not man.is_in_fight() and man.does in [Soldier.Does.STANDS, Soldier.Does.GUARDS, Soldier.Does.LISTENS])
	var grief := LossTalk.exchanges(squad)
	var lines := LINES + SocialTalk.of_soldiers(game)
	var words := _about_it(grief, free, _grieved)
	if words:
		game.speech.exchange(words.map(func(one: Array) -> Array: return [_who(free, one[0]), one[1]]))
		_wait = randf_range(EVERY.x, EVERY.y) * SOONER
		return
	var all := range(lines.size()).filter(func(i: int) -> bool: return not i in _told and _can(lines[i], free))
	if all.is_empty():
		if _told.size() >= LINES.size():
			_told.clear()
		return
	var which: int = all.pick_random()
	_told.append(which)
	game.speech.exchange(lines[which].map(func(one: Array) -> Array: return [_who(free, one[0]), one[1]]))
	_wait = randf_range(EVERY.x, EVERY.y) * (SOONER if grief else 1.0)


## One that they have not said yet, most of the time. Empty for something else.
static func _about_it(grief: Array, free: Array, said: Array) -> Array:
	var now := grief.filter(func(lines: Array) -> bool: return not lines[0][1] in said and _can(lines, free))
	if now.is_empty() or randf() > ABOUT_IT:
		return []
	var words: Array = now.pick_random()
	said.append(words[0][1])
	return words


static func _who(free: Array, look: String) -> Soldier:
	for man: Soldier in free:
		if man.look == look:
			return man
	return null


## All of them are there, near each other.
static func _can(lines: Array, free: Array) -> bool:
	var first := _who(free, lines[0][0])
	return first != null and lines.all(func(one: Array) -> bool:
		var man := _who(free, one[0])
		return man != null and man.place == first.place and absf(man.x - first.x) < CLOSE)
