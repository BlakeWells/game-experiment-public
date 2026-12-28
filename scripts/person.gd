class_name Person
extends Interactable
## Somebody who is not the survivor: with the same needs, things they carry and use up, a day of their own, and a memory
## of the survivor. They live on where nobody sees them. Extend it for each kind of people and override what they do;
## what a group does together belongs to its faction, see factions.gd.

const FEET := 68.0
## Nobody is called by one of these alone.
const RANKS := ["Officer", "Trooper", "Det.", "Sgt.", "Lt.", "Capt.", "Chief", "Dr."]
## How near is near enough for a word.
const REACH := 60.0
## Only this close E is for them by itself. Further away one has to point at them.
const WORD_FROM := 34.0
## Somebody who lies there reaches so far to each side.
const LYING := 60.0
const WALKS := 78.0
const HURRIES := 122.0
const RUNS := 212.0
## Hurt, they run so much slower.
const LIMPS := 0.82
## What a meal, a bottle and an hour of sleep are worth.
const RATION := 0.5
const BOTTLE := 0.5
## So many meals and bottles everybody but the survivor needs in a day. The soldiers climb in full gear and drink more.
## Residents and officers have their own number, Folk.DATA.eats, which begins with this one (Cast "eats"). What each faction
## has to begin with is counted in days of this: Police.SUPPLIES and Supplies.STOCK.
const A_DAY := 1.5
const SOLDIERS_DRINK := 2.5
## They eat and drink at the latest below this.
const EATS_BELOW := 0.55
const SLEEP := 1.0 / 9.0

## Which faction, by its id there.
var faction := ""
var called := ""
@export var look := ""
var place := ""
var x := 0.0
var facing := -1.0
var needs := _their_needs()
## What they believe, remember and have learned. Only those have one who make up their own mind.
var mind: Mind
var kit := {}
## How fast they are and how much they stand, compared to others.
var pace := 1.0
var tough := 1.0
## Hours of the day and what they do then, as [from, to, what]. A span may go past midnight.
var schedule := []
## What they think of the survivor: `trust` from -1 to 1, whether they met, and lines that were said.
var memory := {trust = 0.0, met = false, said = 0}
var _game: Game
## Seconds in this picture's movement, and in what they do.
var _time := 0.0
var _for := 0.0
var _way := 0.0
var _crawl := Crawl.new()
## The door they are just coming out of, which draws them meanwhile. Or null. And for how many seconds they do not walk on yet.
var passing: DoorPass
var stays := 0.0
var _to_step := 0.0


## The last of their names, without the rank.
func surname() -> String:
	return called.get_slice(" ", called.get_slice_count(" ") - 1)


## What others say when they call them or talk about them: the first name, or the rank and the last name of whoever has one.
func spoken_name() -> String:
	return say_name(called)


static func say_name(whole: String) -> String:
	var first := whole.get_slice(" ", 0)
	return "%s %s" % [first, whole.get_slice(" ", whole.get_slice_count(" ") - 1)] if first in RANKS else first


## By this name others remember them, see Senses.
func id_of() -> String:
	return look if look else called


static func is_in(span: Array, hour: float) -> bool:
	hour = fposmod(hour, 24.0)
	return hour >= span[0] and hour < span[1] if span[0] < span[1] else hour >= span[0] or hour < span[1]


## What the schedule has for this hour, or `otherwise`.
func due(hour: float, otherwise := "") -> String:
	for span: Array in schedule:
		if is_in(span, hour):
			return span[2]
	return otherwise


## Whether they are anywhere in the building. Override it.
func is_out() -> bool:
	return place != ""


## In the place that is shown.
func is_shown() -> bool:
	return is_out() and _game != null and _game.level != null and place == _game.shown_place()


func is_known() -> bool:
	return is_shown()


func prompt() -> String:
	return "Talk" if is_shown() else ""


## Whether talking to them comes before everything else around. Override it for when they have other worries.
func is_open_to_talk() -> bool:
	return prompt() == "Talk"


## Where the label with their name or "Talk" ends, right above the hair.
func above_head() -> Vector2:
	return Vector2(global_position.x, Pointing.grab_of(self).position.y - 2.0)


func talks_from() -> float:
	return WORD_FROM


## Beside the head or the feet of somebody on the ground is close enough.
func distance_from(at: float) -> float:
	return maxf(0.0, super(at) - (LYING if _game != null and _game.alife.shouts.has_down(self) else 0.0))


## On the ground or with their hands up because of the survivor. Then they come before everything else around, see SurrenderTalk.
func has_given_up() -> bool:
	return _game != null and _game.alife.shouts.has_given_up(self)


## Override it for whoever can be told to go away, see Threat. Whatever only looks like a person has to offer it as well.
func can_be_threatened() -> bool:
	return false


## In the survivor's own flat anybody can be yelled at, whoever it is, see Threat.yell.
func is_guest() -> bool:
	return is_shown() and Band._is_theirs(place)


## Override it: what they do about that. `Threat.yell` has made the noise already.
func is_yelled_out() -> void:
	pass


## Somebody with their hands up lets me look into their pockets, see Frisk.
func can_be_searched() -> bool:
	return _game != null and (self is Civilian or self is Convert) and _game.frisk.can_search(self)


func second_prompt() -> String:
	if can_be_searched():
		return "Search them"
	return Threat.YELL if is_guest() else ("Threaten" if can_be_threatened() else "")


## They stop for it like for a "Hey", but it is louder, and nobody has to like it.
func second_use(game: Game) -> void:
	if can_be_searched():
		game.frisk.begin(self)
	elif is_guest():
		Threat.yell(game)
	else:
		be_threatened(game)


func be_threatened(game: Game) -> void:
	if not can_be_threatened():
		return
	if game.can_reach(self) and not reacts_alone():
		threaten(game)
	else:
		game.hail.threatens(self)


## Override it: the survivor stands before them and is not friendly.
func threaten(_with: Game) -> void:
	pass


func seen_as() -> String:
	return Names.shown(self) if is_shown() else ""


## How loud they talk by nature, from 0 to 1, and whether they keep it down right now. See Voice.
func voice() -> float:
	return 0.5


func keeps_voice_down() -> bool:
	return false


## Override this: what they have to say now, for people without a whole conversation.
func lines() -> Array:
	return []


## Override this for a conversation: see Dialogue.
func talk() -> Dictionary:
	return {}


## What stands for the words in {} in there.
func words() -> Dictionary:
	return {}


## The big picture of their face, for whoever has one.
func face() -> Texture2D:
	return null


## Their face as [picture, part of it], or [].
func portrait() -> Array:
	return []


func has_met() -> bool:
	return memory.met


func look_at_survivor() -> void:
	if _game.hail.is_about_to_turn(self): # one thing after the other
		return
	facing = signf(_game.survivor.world_x - x) if absf(_game.survivor.world_x - x) > 2.0 else facing


## Also once they were called and wait for the survivor to say more.
func is_talking() -> bool:
	if _game.hail.holds(self) or _game.trading.with == self:
		return true
	var talking := Conversation.current(_game)
	return talking != null and talking.with == self


## Whether they stand there because they talk to somebody else, see Social.
func is_chatting() -> bool:
	return false


## What is over their mouth and nose, as an id of Item.ALL, or "". Soldiers have a gas mask on.
func mask() -> String:
	return "" if memory.get("mask_gone", false) else "gas_mask"


## Something has broken it on their face.
func lose_mask() -> void:
	memory.mask_gone = true


# --- being called, see Hail ---

## What the survivor calls them, once they know it.
func first_name() -> String:
	return spoken_name() if Names.knows(self) else ""


func hears_call(from: String, from_x: float, loud: float) -> bool:
	return _game.building.carry(from, from_x, loud, place, x)[0] > 0.12


## Override it: they are being talked to already, or cannot hear. Then using them does what it always does.
func is_past_calling() -> bool:
	return false


## Override it: a short line for when they have no time, or "".
func turns_away() -> String:
	return ""


## Override it for whoever deals with it in another way. It is asked once, when they hear it.
func reacts_alone() -> bool:
	return false


## Does not finish the step.
func stops_short() -> bool:
	return false


func answers_in() -> float:
	return Hail.ANSWERS_IN


## Override it for whoever comes to the survivor when they are called from further off. True once they are on the way.
func comes_over() -> bool:
	return false


## Said over the last few steps, when the survivor is not close enough to talk.
func answer() -> String:
	return ["Yeah?", "What is it?"].pick_random()


## Override it: how it looks when they no longer walk.
func stand_still() -> void:
	pass


## Whether the talk that opens now was their idea.
func began_talk() -> bool:
	return _game != null and _game.alife.greetings.began(self)


## They talked to the survivor and got no answer.
func gives_up_talk() -> void:
	_game.speech.say(Openers.leaves(self).pick_random(), self)


## Whether they go on walking while they talk.
func walks_on() -> bool:
	return turns_away() != ""


func use(game: Game) -> void:
	look_at_survivor()
	var tree := game.trading.talk_of(self, game.findings.talk_of(self, game.alife.quartermaster.tells(self, talk())))
	tree = LureTalk.doubts(self, tree)
	tree = FollowUp.begins(game, self, tree)
	if tree:
		memory.knows_you = (self as Folk).mind.tracks.hello() if self is Folk and (self as Folk).mind else ""
		var dialogue := Dialogue.new(tree, self)
		Conversation.open(game, global_position, called, dialogue.step, self)
		memory.met = true
		return
	memory.met = true
	var all := lines()
	if all:
		game.speech.say(all[memory.said % all.size()], self)
		memory.said += 1


func enter(to: String, at_x: float) -> void:
	if place and place != to and _game and _game.level and _game.building.knows(place) and _game.building.knows(to):
		Senses.saw_leave(_game, id_of(), place, x, to, at_x)
		if self is Soldier and place != to:
			_game.traces.others.went_through(self, to, at_x)
	var from := place
	var from_x := x
	passing = null
	stays = 0.0
	place = to
	x = _game.place_called(to).within(at_x) if _game and to and _game.is_loaded(to) else at_x
	if from and _game and _game.level:
		DoorPass.show_way(_game, self, from, from_x, to, x)


## Override these: draw them as they are now, and the first picture and number of pictures of their walk,
## or zero to leave them as they are.
func show_now() -> void:
	pass


func walk_pictures() -> Vector2i:
	return Vector2i(Wardrobe.CLIPS.walk[0], Wardrobe.CLIPS.walk[1])


## For DoorPass: the pictures they are made of, how badly they are hurt, and whether they throw doors open.
func pieces() -> Array:
	return find_children("*", "Sprite2D", true, false)


func harm() -> float:
	return 1.0 - needs.levels.health


func rushes() -> bool:
	return false


## Override these: what shows while walking, and how loud a step is. Below 0 the mimic does not get to hear it.
func _show_walk(_speed: float) -> void:
	pass


func _step_loudness(speed: float) -> float:
	return 0.55 if speed == RUNS else 0.3


func _is_heard_by_mimic() -> bool:
	return true


## From 0 to 1: how far down they are to get through below a fallen ceiling.
func low() -> float:
	return _crawl.low(_game, place, x)


## Too badly hurt to run like others.
func is_limping() -> bool:
	return needs.levels.health < 0.6


## Walks towards a spot in the place they are in. True once there.
func walk_to(to: float, speed: float, delta: float) -> bool:
	if stays > 0.0:
		stays -= delta
		if stays > 0.0:
			return false
		passing = null
	if _game.is_loaded(place):
		to = _game.place_called(place).within(to)
	if absf(to - x) <= 1.5:
		return true
	if (is_talking() or is_chatting()) and not walks_on():
		stand_still()
		return false
	facing = signf(to - x)
	if _game.dangers.stops(self, to):
		rest_hands()
		return false
	_show_walk(speed)
	var before := x
	x = move_toward(x, to, _crawl.get_on(_game, place, x, to, speed * pace * _game.parasites.webs.slows(self, place, x) * needs.pace() * (LIMPS if speed == RUNS and is_limping() else 1.0), delta))
	_way += absf(x - before)
	if self is Soldier:
		_game.traces.others.walked(self, absf(x - before), speed == RUNS)
	_to_step -= absf(x - before)
	if _to_step <= 0.0:
		_to_step = 74.0 if speed == RUNS else 40.0
		var loud := _step_loudness(speed)
		_game.sounds.play_from(place, "step", _game, x, loud)
		_game.hint_from(place, x, loud)
		_game.alife.noise(place, x, loud, self, false, "steps")
		if _is_heard_by_mimic():
			_game.mimic.hear_people(place, x, loud, id_of())
	return false


## How far he can step back, away from what he looks at.
func room_behind() -> float:
	if _game.building.is_barred(place, x, x - facing * 50.0):
		return 0.0
	var level := _game.place_called(place)
	return x - level.walk_from if facing > 0.0 else level.walk_to - x


## Override these: busy with something in front of them, and no longer.
func use_hands() -> void:
	pass


func rest_hands() -> void:
	pass


static func _their_needs() -> Needs:
	var all := Needs.new()
	all.wears = wears_of(A_DAY, SOLDIERS_DRINK)
	return all


## How much faster than the survivor's their hunger and thirst go, for so many meals and bottles in a day.
static func wears_of(meals: float, bottles: float) -> Dictionary:
	return {food = meals * RATION * Needs.ALL.food.lasts / 24.0, water = bottles * BOTTLE * Needs.ALL.water.lasts / 24.0}


## Hours went by at once: whatever they would have had in them.
func have_meals() -> void:
	while needs.levels.food < EATS_BELOW and eat():
		pass
	while needs.levels.water < EATS_BELOW and drink():
		pass


func eat() -> bool:
	return _use_up("rations", "food", RATION)


func drink() -> bool:
	return _use_up("water", "water", BOTTLE)


func _use_up(what: String, id: String, by: float) -> bool:
	if kit.get(what, 0) <= 0:
		return false
	kit[what] -= 1
	_game.trash.holds(self, what)
	_add(id, by)
	return true


# --- trading, see Trading ---

## Things that they got and have no other place for, by id as in Item._init.
func things() -> Array:
	return memory.get_or_add("things", [])


## Whether they are up, awake and have nothing worse to think of.
func is_fit_to_trade() -> bool:
	return false


## What they can spare, by id. Override it together with the next three.
func to_trade() -> Array:
	return things().duplicate()


## One of it is gone, or so many of what comes in one heap.
func parts_with(code: String, many := 1) -> void:
	if not code in things():
		return
	things().erase(code)
	var had := Item.new(code)
	if many < had.count:
		things().append("%s:%d" % [had.id, had.count - many])


## They keep it. Can return the name of what they have to say about it.
func is_given(item: Item) -> String:
	things().append(item.code())
	return ""


## How many of a kind they have, "food" being one kind.
func owns(kind: String) -> int:
	return things().filter(func(code: String) -> bool: return Trading.kind_of(code.get_slice(":", 0)) == kind).size()


## Not everything that hurts makes a wound.
func be_hurt(by: float, bleeds := true) -> void:
	if bleeds:
		needs.wound(by / tough)
	needs.levels.health = maxf(0.15, needs.levels.health - by / tough) # dying is up to whoever decides about them


func _add(id: String, by: float) -> void:
	needs.levels[id] = clampf(needs.levels[id] + by, 0.0, 1.0)


func to_save() -> Dictionary:
	return {place = place, x = x, facing = facing, out = is_out(), levels = needs.levels.duplicate(), bloodless = needs.bloodless, bleeds = needs.bleeds, kit = kit.duplicate(), memory = memory.duplicate(true)}


func from_save(kept: Dictionary) -> void:
	place = kept.get("place", "")
	x = kept.get("x", 0.0)
	facing = kept.get("facing", -1.0)
	needs.levels.merge(kept.get("levels", {}), true)
	needs.bloodless = kept.get("bloodless", 0.0)
	needs.bleeds = kept.get("bleeds", 0.0)
	kit.merge(kept.get("kit", {}), true)
	memory.merge(kept.get("memory", {}), true)
