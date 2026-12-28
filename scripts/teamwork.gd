class_name Teamwork
extends RefCounted
## People who are on the same side and what they do for each other (`game.alife.teams`): they call out what happens to
## them in a fight, pass each other magazines, count what is left afterwards, and talk about having survived it. When one
## of them dies, the others want the tag back. All words are in TeamworkTalk.
##
## It only watches what everybody does and tells nobody what to do, so a new group needs nothing but a faction. Whoever
## speaks about the thing has it before their eyes at that moment. It has dice of its own, so that a fight goes the same
## way with and without it, except for what is really handed over.

## Seconds between two looks.
const EVERY := 0.15
## Seconds between two calls in one team, and until the same person calls the same thing again.
const GAP := 1.7
const AGAIN := {"reload": 5.0, "cover": 9.0, "low": 20.0, "last": 8.0, "one_left": 8.0, "dry": 12.0, "flash": 1.0, "stunned": 6.0, "charge": 9.0, "hole": 14.0, "down": 10.0}
## These are worth talking over somebody else.
const URGENT := ["flash", "dry", "down", "cover", "need", "gives"]
const COVERS_AFTER := 1.0
const COVERS := 0.7
## How far a magazine is thrown in a fight, and how near they stand when they hand something over in peace.
const THROWS := 260.0
const HANDS := 170.0
## Nobody gives away the last one. Without a fight they even it out from this difference on.
const KEEPS := 1
const EVENS_FROM := 2
const TOSS := 0.55
const SHARES_AGAIN := 25.0
## Seconds without it before anybody's eyes until it is over, and how long somebody has to have been in it.
const OVER_AFTER := 7.0
const COUNTS_FROM := 1.5
## Seconds that they wait for a quiet moment to talk about it.
const WAITS := 150.0
const NEAR := 460.0
## Hours in which somebody still greets me with it.
const FRESH := 4.0
## How often they call me over because of a tag, and from how near.
const CALLS_ME := 3.0
const CALLS_ME_FROM := 300.0
## What a group thinks better of me for a tag, and what they give for it.
const WORTH := 0.12
const THANKS := {"military": ["mre", "bandage", "bullets_9mm:12"], "police": ["noodles", "bandage", "bullets_45:8"]}
## What soldiers and officers wear around the neck.
const TAG := "dog_tag"
## Magazines for the guns that they carry, for whoever brings them some.
const FITS := {"mp5": ["mp5_magazine"], "p12": ["p12_magazine"], "shotgun": ["shells_12"]}

## Who died and wore one: {id: {called, side, she, place, x, at, asked, accepted, done, who, taken_by}}. What each of the others
## does about it is up to `duty`.
var tags := {}
var duty: TagDuty
## What is going on with the thing right now: {foe id: {people, place, since, last, me, lost, drove_off}}.
var meets := {}
var _before := {}
var _said_at := {}
var _spoke_at := {}
var _shared_at := {}
## Calls that follow in a moment: [seconds, who, kind].
var _soon := []
## Talks that wait for a quiet moment: [until, lines].
var _talks := []
var _it := {}
var _now := 0.0
var _wait := 0.0
var _dice := RandomNumberGenerator.new()
var _game: Game


func _init(game: Game) -> void:
	_game = game
	duty = TagDuty.new(self, game)


# --- who belongs together ---------------------------------------------------------------------------------------------

## Everybody on the same side who is out here. Civilians have no side, only whoever they live with.
func team_of(one: Soldier) -> Array:
	if one is Folk and not Social.has_name(one.faction):
		var band := _game.alife.band_of(one)
		return band.members.filter(func(other: Folk) -> bool: return other == one or other.place != "" and not other.does in [Soldier.Does.ABOARD, Soldier.Does.DEAD]) if band else [one]
	return _game.alife.everybody().filter(func(other: Soldier) -> bool: return is_with(one, other))


func is_with(one: Soldier, other: Soldier) -> bool:
	if one == other:
		return true
	if Social.has_name(one.faction):
		return other.faction == one.faction
	return one is Folk and other is Folk and _game.alife.band_of(one) == _game.alife.band_of(other)


static func gun_of(one: Soldier) -> String:
	if one is Folk:
		return one.data.gun if one.has_gun() else ""
	return "p12" if one.look == "pilot" else "mp5"


static func is_she(one: Soldier) -> bool:
	return one.data.woman if one is Folk else one.look == "pilot"


static func _key(one: Soldier) -> String:
	return one.faction if Social.has_name(one.faction) else one.id_of()


static func _is_up(one: Soldier) -> bool:
	return one.is_awake() and not one.does in [Soldier.Does.HELD, Soldier.Does.FALLS, Soldier.Does.DOWN, Soldier.Does.CLIMBS, Soldier.Does.LANDS]


func _near(one: Soldier, other: Soldier, reach: float) -> bool:
	return one.place == other.place and absf(one.x - other.x) < reach


func _pick(list: Array) -> Variant:
	return list[_dice.randi_range(0, list.size() - 1)]


# --- every frame --------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_now += delta
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	var people: Array[Soldier] = []
	for one: Soldier in _game.alife.everybody():
		if one.mind and one.is_out():
			people.append(one)
	for one in people:
		_watch(one)
	_watch_it(people)
	_go_on()
	_share(people)
	_follow_meets(people)
	_talk()
	duty.run(people)
	_mind_tags(people)


# --- calling it out ------------------------------------------------------------------------------------------------------

## What changed about somebody since the last look.
func _watch(one: Soldier) -> void:
	var id := one.id_of()
	var now := {does = one.does, rounds = one.kit.get("rounds", 0), magazines = one.kit.get("magazines", 0)}
	var was: Dictionary = _before.get(id, now)
	_before[id] = now
	if not one.is_in_fight():
		return
	if now.does != was.does:
		match now.does:
			Soldier.Does.THROWS: call_out(one, "flash")
			Soldier.Does.RELOADS:
				if call_out(one, "reload"):
					var other := _covers(one)
					if other and _dice.randf() < COVERS:
						_soon.append([_now + COVERS_AFTER, other, "cover"])
			Soldier.Does.DOWN when one is Folk: # soldiers have words of their own for that, see Casualty
				var other := _covers(one)
				if other:
					call_out(other, "down", one)
	if gun_of(one) == "" or not _is_up(one):
		return
	if now.rounds > was.rounds and now.magazines < was.magazines and now.magazines <= 1:
		call_out(one, "last" if now.magazines == 0 else "one_left")
	elif now.rounds < was.rounds and one.out_of_ammo():
		call_out(one, "dry")
	elif now.rounds < was.rounds and now.magazines == 0 and now.rounds <= one.full.rounds / 3 and was.rounds > one.full.rounds / 3:
		call_out(one, "low")


## The nearest of the others who can still shoot from there.
func _covers(one: Soldier) -> Soldier:
	var best: Soldier = null
	for other: Soldier in team_of(one):
		if other != one and _is_up(other) and _near(one, other, NEAR) and not other.does in [Soldier.Does.RELOADS, Soldier.Does.THROWS] and (best == null or absf(other.x - one.x) < absf(best.x - one.x)):
			best = other
	return best


## What the thing does, called by the nearest one who sees it.
func _watch_it(people: Array[Soldier]) -> void:
	var mimic := _game.mimic
	var now := {"charge": mimic.is_charging(), "stunned": mimic.is_stunned(), "hole": mimic.is_in_hole()}
	for kind: String in now:
		if now[kind] and not _it.get(kind, false):
			var sees := people.filter(func(one: Soldier) -> bool: return one.place == mimic.place and _is_up(one) and one.is_in_fight() and one.mind.senses.has(Mind.IT) and gun_of(one) != "" and team_of(one).size() > 1)
			sees.sort_custom(func(a: Soldier, b: Soldier) -> bool: return absf(a.x - mimic.x) < absf(b.x - mimic.x))
			if sees:
				call_out(sees[0], kind)
	_it = now


## True when they said it. Nobody calls for nobody: somebody alone keeps quiet, except when a soldier has a radio.
func call_out(one: Soldier, kind: String, about: Soldier = null) -> bool:
	var team := _key(one)
	var own := one.id_of() + " " + kind
	if not _is_up(one) or _now - _said_at.get(own, -INF) < AGAIN.get(kind, 1.0):
		return false
	if not kind in URGENT and (_now - _spoke_at.get(team, -INF) < GAP or one is not Folk and _game.squad._says_wait > 4.0 - GAP):
		return false
	if not team_of(one).any(func(other: Soldier) -> bool: return other != one and other.is_out() and _near(one, other, INF)):
		return false
	_said_at[own] = _now
	_spoke_at[team] = _now
	_say(one, TeamworkTalk.call_of(self, one, kind, about))
	return true


## How loud that is and who hears it is up to Speech.
func _say(one: Soldier, line: String) -> void:
	if one is Folk:
		one.say(line, "", 0.0)
	else:
		_game.speech.say(line, one, Speech.loud_of(line))
		_game.hint_from(one.place, one.x, Speech.loud_of(line))


func _go_on() -> void:
	for one: Array in _soon.duplicate():
		if _now >= one[0]:
			_soon.erase(one)
			if is_instance_valid(one[1]) and one[1].is_in_fight():
				call_out(one[1], one[2])


# --- sharing ----------------------------------------------------------------------------------------------------------------

func _share(people: Array[Soldier]) -> void:
	for one in people:
		if not _is_up(one) or one.does in [Soldier.Does.THROWS, Soldier.Does.RELOADS] or _now - _shared_at.get(one.id_of(), -INF) < (2.0 if one.is_in_fight() else SHARES_AGAIN):
			continue
		var fights := one.is_in_fight()
		var what := _lacks(one, fights)
		if what.is_empty():
			continue
		for other: Soldier in team_of(one):
			if other == one or not _is_up(other) or other.does == Soldier.Does.THROWS or not _near(one, other, THROWS if fights else HANDS) or other.is_in_fight() != fights:
				continue
			if not fights and not (_game.alife.social.has_time(one) and _game.alife.social.has_time(other) and not _game.speech.is_in_exchange(one) and not _game.speech.is_in_exchange(other)):
				continue
			var thing := ""
			for id: String in what:
				if can_spare(other, one, id, fights):
					thing = id
					break
			if thing:
				hand_over(other, one, thing, fights)
				break


## What somebody needs, the most urgent first. In a fight that is only ammunition.
func _lacks(one: Soldier, fights: bool) -> Array:
	var what := []
	if gun_of(one):
		if fights:
			return ["magazines"] if one.kit.magazines <= 0 and one.kit.rounds <= one.full.rounds / 2 else []
		what.append("magazines")
		if one.kit.get("flashbangs", 0) <= 0:
			what.append("flashbangs")
	elif fights:
		return what
	if one.kit.get("rations", 0) <= 0:
		what.append("rations")
	if one.kit.get("water", 0) <= 0:
		what.append("water")
	return what


func can_spare(one: Soldier, to: Soldier, what: String, fights := false) -> bool:
	var has: int = one.kit.get(what, 0)
	if what == "magazines":
		return gun_of(one) == gun_of(to) and gun_of(one) != "" and has > KEEPS and (fights or has - to.kit.magazines >= EVENS_FROM)
	if what == "flashbangs" and gun_of(to) == "p12" and to is not Folk: # she has never been taught to
		return false
	return has > KEEPS


## Out of one bag into the other. That is what counts; the words and the thing in the air are only for whoever watches.
func hand_over(one: Soldier, to: Soldier, what: String, fights := false) -> void:
	_shared_at[to.id_of()] = _now
	_shared_at[one.id_of()] = maxf(_shared_at.get(one.id_of(), -INF), _now - SHARES_AGAIN + 4.0)
	var shows := _icon_for(one, what)
	if one is Civilian and what in ["rations", "water"]:
		var id: String = one.a_meal() if what == "rations" else "water"
		one.loses(id)
		if to is Civilian:
			to.gets(id)
		else:
			to.kit[what] += 1
		shows = id
	else:
		var many: int = 1 if fights or what != "magazines" else maxi(1, (one.kit[what] - to.kit.get(what, 0)) / 2)
		to.memory.had = to.kit.get(what, 0)
		one.kit[what] -= many
		to.kit[what] = to.kit.get(what, 0) + many
	if what in ["rations", "water"]:
		_game.alife.social.did(one, "fed" if what == "rations" else "watered", to)
	if fights:
		_said_at[to.id_of() + " dry"] = _now
		_spoke_at[_key(one)] = _now + GAP
		_say(to, TeamworkTalk.call_of(self, to, "need"))
		_soon.append([_now + 0.7, one, "gives"])
	else:
		_game.alife.social.begin(to, one, TeamworkTalk.shares(self, one, to, what))
	_toss(one, to, shows, fights)


static func _icon_for(one: Soldier, what: String) -> String:
	match what:
		"flashbangs": return "flashbang"
		"rations": return "mre"
		"water": return "water"
	return Guns.ALL[gun_of(one)].get("magazine", "") if Guns.ALL.has(gun_of(one)) else ""


## One small thing on its way from hand to hand.
func _toss(one: Soldier, to: Soldier, id: String, high: bool) -> void:
	if not one.is_shown() or not Item.ALL.has(id):
		return
	var thing := Sprite2D.new()
	thing.texture = Item.new(id).floor_picture()
	thing.visibility_layer = PixelRenderer.ART
	thing.z_index = 1
	thing.add_to_group("alive") # only seen where the survivor can see
	_game.level.add_child(thing)
	var from := one.position + Vector2(signf(to.x - one.x) * 18.0, -Person.FEET + 2.0)
	var end := to.position + Vector2(signf(one.x - to.x) * 18.0, -Person.FEET + 2.0)
	var rises := 34.0 if high else 3.0
	thing.position = from
	var flies := thing.create_tween()
	flies.tween_interval(0.7 if high else 1.2)
	flies.tween_method(func(part: float) -> void: thing.position = (from.lerp(end, part) - Vector2(0, sin(part * PI) * rises)).round(), 0.0, 1.0, TOSS)
	flies.tween_callback(func() -> void:
		if to: # may be gone by the time it lands
			_game.sounds.play_from(to.place, "soft", _game, to.x, 0.5))
	flies.tween_callback(thing.queue_free)


# --- having survived it ---------------------------------------------------------------------------------------------------------

## Who is in it with whom. Somebody who only sees it walk by, and is not seen, has not survived anything.
func _follow_meets(people: Array[Soldier]) -> void:
	var foes := {}
	if _game.mimic.place:
		foes[Mind.IT] = _game.mimic
	for one: Convert in _game.converts.alive():
		if one.is_open():
			foes[one.id_of()] = one
	for id: String in foes:
		var foe: Object = foes[id]
		var here := people.filter(func(one: Soldier) -> bool: return one.place == foe.place and (one.does == Soldier.Does.HELD or one.mind.senses.has(id) and (one.is_in_fight() or one.does == Soldier.Does.DOWN)))
		if here.is_empty():
			continue
		if not meets.has(id):
			meets[id] = {people = {}, since = _now, me = false, lost = [], drove_off = false, place = foe.place}
		var meet: Dictionary = meets[id]
		meet.last = _now
		meet.place = foe.place
		meet.drove_off = foe is Mimic and _game.mimic.is_hurt() or foe is Convert and not foe.is_out()
		for one: Soldier in here:
			var it: Dictionary = meet.people.get_or_add(one.id_of(), {seconds = 0.0, held = false, health = one.needs.levels.health, fired = one.kit.get("rounds", 0) + one.kit.get("magazines", 0) * one.full.get("rounds", 0)})
			it.seconds += EVERY
			it.held = it.held or one.does == Soldier.Does.HELD
		meet.me = meet.me or foe.place == _game.shown_place() and not _game.survivor.is_hidden() and here.any(func(one: Soldier) -> bool: return _game.alife.social.sees(one, _game.survivor))
	for id: String in meets.keys():
		var meet: Dictionary = meets[id]
		if id == Mind.IT and _game.mimic.is_hurt():
			meet.drove_off = true
		var still := people.any(func(one: Soldier) -> bool: return meet.people.has(one.id_of()) and one.is_in_fight())
		if _now - meet.last > OVER_AFTER * (4.0 if still else 1.0):
			meets.erase(id)
			_is_over(id, meet, people)


func _is_over(foe: String, meet: Dictionary, people: Array[Soldier]) -> void:
	var left := people.filter(func(one: Soldier) -> bool: return meet.people.has(one.id_of()) and (meet.people[one.id_of()].seconds >= COUNTS_FROM or meet.people[one.id_of()].held))
	if left.is_empty():
		return
	var key := "survived %s %.3f" % [foe, _game.traces.now()]
	for one: Soldier in left:
		var it: Dictionary = meet.people[one.id_of()]
		one.memory.fight = {at = _game.traces.now(), foe = foe, place = meet.place, lost = meet.lost.duplicate(), hurt = it.health - one.needs.levels.health > 0.05, held = it.held, drove_off = meet.drove_off, me = meet.me}
		for other: Soldier in left:
			if other != one and other.place == one.place:
				one.mind.opinions.remember("survived", other.id_of(), "me", "", key + other.id_of())
		if meet.me:
			one.mind.opinions.remember("survived", "player", "me", "", key + "player")
	var groups := []
	for one: Soldier in left:
		if not groups.any(func(group: Array) -> bool: return is_with(group[0], one) or group[0] is Folk and one is Folk and not Social.has_name(group[0].faction) and not Social.has_name(one.faction) and group[0].place == one.place):
			groups.append(left.filter(func(other: Soldier) -> bool: return is_with(one, other) or not Social.has_name(one.faction) and not Social.has_name(other.faction) and other.place == one.place))
	for group: Array in groups:
		_plan_talk(group, meet)


## First what is left, then what they have to say about it. Whoever is alone reports it, if there is somebody to report to.
func _plan_talk(group: Array, meet: Dictionary) -> void:
	var here := group.filter(func(one: Soldier) -> bool: return _near(one, group[0], NEAR))
	if here.size() > 1:
		if here.all(func(one: Soldier) -> bool: return gun_of(one) != ""):
			_talks.append([_now + WAITS, func() -> Array: return TeamworkTalk.counts(self, here)])
		_talks.append([_now + WAITS, func() -> Array: return TeamworkTalk.survived(self, here, meet)])
	elif here[0] is not Folk and _game.squad.men.size() > 1 and here[0] in _game.squad.men:
		_talks.append([_now + WAITS, func() -> Array:
			var other := _game.squad._partner(here[0])
			if other and here[0] in _game.squad.men and not _game.squad.radio.is_on(): # either may be dead by now
				_game.squad.radio.talk(TeamworkTalk.reports(self, here[0], other))
			return []])
	if meet.me:
		_talks.append([_now + WAITS, func() -> Array: return _to_me(here)])


## One of them says it to me, if I am still there.
func _to_me(here: Array) -> Array:
	var one: Soldier = here[0]
	if one.place != _game.shown_place() or not one.is_shown() or not _game.alife.social.sees(one, _game.survivor) or not is_on_terms(one):
		return []
	one.memory.together_said = true
	var line := TeamworkTalk.to_me(self, one)
	for id: String in one.memory.fight.lost: # I was there, so that was the news
		if duty.may_tell(one, id):
			duty.told(one, id)
	return [[one, line]]


## As soon as nobody is in the middle of something.
func _talk() -> void:
	if _talks.is_empty():
		return
	var next: Array = _talks[0]
	if _now > next[0]:
		_talks.pop_front()
		return
	if Conversation.current(_game) or _now - _spoke_at.get("talk", -INF) < 3.0:
		return
	var free := func(one: Soldier) -> bool: return is_instance_valid(one) and one.is_out() and one.is_awake() and not one.is_in_fight() and not _game.speech.is_in_exchange(one) and not one.does in [Soldier.Does.RELOADS, Soldier.Does.FLINCHES]
	if _game.alife.everybody().any(func(one: Soldier) -> bool: return one.is_out() and one.memory.has("fight") and _game.traces.now() - one.memory.fight.at < 0.2 and not free.call(one)):
		return
	_talks.pop_front()
	var lines: Array = next[1].call()
	if lines.is_empty() or not lines.all(func(one: Array) -> bool: return free.call(one[0]) and _near(one[0], lines[0][0], NEAR)):
		return
	_spoke_at.talk = _now
	if lines.size() == 1:
		_say(lines[0][0], lines[0][1])
	else:
		_game.speech.exchange(lines)


# --- those who do not come back ----------------------------------------------------------------------------------------------------

## Called for everybody who dies. Only soldiers and officers wear something with their name on it. It goes into the pockets, on top
## of everything else, and so do the tags that they took from others.
func died(one: Soldier, body: Corpse) -> void:
	for meet: Dictionary in meets.values():
		if meet.people.has(one.id_of()):
			meet.lost.append(one.id_of())
	if not TeamworkTalk.TALK.has(one.faction):
		return
	var id := one.id_of()
	if tags.has(id):
		return
	tags[id] = {called = one.called, side = one.faction, she = is_she(one), place = one.place, x = body.position.x, at = _game.traces.now(), asked = false, accepted = false, done = false}
	for whose: String in [id] + duty.held_by(id):
		var spot := body.items.find(null)
		if spot < 0: # the last thing there is what he needs least
			spot = body.items.rfind_custom(func(item: Item) -> bool: return item.id != TAG)
			body.lay_beside(body.items[spot])
		body.items[spot] = Item.new("%s:%s/%s" % [TAG, whose, tags[whose].called])
		tags[whose].erase("taken_by")
	body.changed()


## The tag that somebody asks me for, or asked me for before, by the id of who wore it, or "".
func missing(one: Soldier) -> String:
	for id: String in tags:
		if tags[id].side == one.faction and tags[id].asked and not tags[id].done and duty.knows(one, id):
			return id
	return duty.asks_for(one)


## One of those that I carry, for that side. Null when I have none.
func carried(side: String) -> Item:
	for item: Item in _game.inventory.carried():
		if item.id == TAG:
			var id := item.room.get_slice("/", 0)
			if tags.has(id) and tags[id].side == side:
				return item
	return null


## Whether somebody talks to me about such things at all.
func is_on_terms(one: Soldier) -> bool:
	if one.is_in_fight() or _game.alife.is_hostile(one, _game.survivor) or _game.alife.social.name_with(one.faction) <= Social.COLD or one.mind.opinions.of("player") <= Opinions.DISLIKES:
		return false
	return one is Folk or _game.squad.outlaw == "" and _game.squad.is_cleared()


func accept(one: Soldier) -> String:
	var id := missing(one)
	if id == "":
		return ""
	tags[id].accepted = true
	_write_down(id, one)
	return "tag_yes"


## The phone keeps it, where everything else is that I want to remember.
func _write_down(id: String, by: Soldier) -> void:
	var phone := _game.inventory.find("phone")
	if phone == null:
		return
	var about: Dictionary = tags[id]
	var title := TeamworkTalk.title_of(about)
	phone.notes = phone.notes.filter(func(note: Array) -> bool: return note[0] != title)
	var words := "%s is dead. %s\n\n%s wants the dog tag back." % [about.called, TeamworkTalk.where(_game, about), by.called if Names.knows(by) else "%s on floor %d" % ["An officer" if by is Officer else "A soldier", _game.building.called_floor(by.place)]]
	phone.notes.push_front([title, words, "For %s" % (by.surname() if Names.knows(by) else Names.describe(by).to_lower()), _game.clock.day])


## Everybody on their side hears of it, and it counts for all of them.
func give_back(one: Soldier) -> String:
	var tag := carried(one.faction)
	if tag == null:
		return ""
	var id := tag.room.get_slice("/", 0)
	_game.inventory.remove(tag)
	tags[id].done = true
	for other: Soldier in team_of(one):
		if other.is_out():
			other.mind.opinions.remember("tag", "player", "me", "", "tag %s %s" % [id, other.id_of()])
	var group := _game.factions.of(one.faction)
	if group:
		group.feel(WORTH)
	_game.squad.give(THANKS.get(one.faction, THANKS.military), one)
	_game.needs.take({"sanity": 0.05})
	var phone := _game.inventory.find("phone")
	if phone:
		phone.notes = phone.notes.filter(func(note: Array) -> bool: return note[0] != TeamworkTalk.title_of(tags[id]))
	one.memory.tag_back = id
	return "tag_back"


## A soldier who has to ask for one calls me over, now and then. Officers come to me, see Openers.
func _mind_tags(people: Array[Soldier]) -> void:
	if tags.is_empty() or Conversation.current(_game):
		return
	for one in people:
		if one is Folk or duty.asks_for(one) == "" or not one.is_shown() or absf(one.x - _game.survivor.world_x) > CALLS_ME_FROM or _game.traces.now() - one.memory.get("called_me", -INF) < CALLS_ME:
			continue
		if not is_on_terms(one) or not _game.alife.social.sees(one, _game.survivor) or not _game.alife.social.has_time(one) or _game.speech.is_in_exchange(one) or _talks:
			continue
		one.memory.called_me = _game.traces.now()
		one.look_at_survivor()
		_say(one, TeamworkTalk.calls_me(self, one))
		return


# --- ammunition from me --------------------------------------------------------------------------------------------------------------

func magazine_for(one: Soldier) -> Item:
	var fits: Array = FITS.get(gun_of(one), [])
	for item: Item in _game.inventory.carried():
		if item.id in fits and (item.rounds > 0 or not Guns.holds(item.id)):
			return item
	return null


func wants_ammo(one: Soldier) -> bool:
	return gun_of(one) != "" and one.kit.magazines <= 1 and magazine_for(one) != null and is_on_terms(one)


func take_ammo(one: Soldier) -> String:
	var item := magazine_for(one)
	if item == null:
		return ""
	_game.inventory.remove(item)
	one.kit.magazines += 1
	_game.alife.social.did(_game.survivor, "brought", one)
	return "ammo"


# --- talking to me -----------------------------------------------------------------------------------------------------------------------

## The tree of somebody, with what there is to say right now on top. Called when a talk begins.
func talk_of(one: Soldier, tree: Dictionary) -> Dictionary:
	if one.mind == null or tree.is_empty() or not TeamworkTalk.TALK.has(one.faction) or not is_on_terms(one) or one.is_wounded():
		return tree
	return TeamworkTalk.add_to(self, one, tree)


func to_save() -> Dictionary:
	return {tags = tags.duplicate(true)}


func from_save(kept: Dictionary) -> void:
	tags = kept.get("tags", {}).duplicate(true)
	meets.clear()
	_before.clear()
	_soon.clear()
	_talks.clear()
