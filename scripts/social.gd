class_name Social
extends RefCounted
## People and each other (`game.alife.social`): who notices what somebody did, what that does to opinions, what the player's
## name is worth with each group, and two people who stand and talk about something. What an opinion is made of is in
## Opinions, the words are in SocialTalk.
##
## Nothing here is known to anybody by itself. `did` asks everybody in that place whether they saw it. A group hears of it
## only from one of its own who lived long enough to pass it on: soldiers by radio, others when they next meet.

## What the player's deeds are worth to a group when one of its own reports them, from -100 to 100. `foe` counts when it was
## done to somebody who is that group's enemy.
const WORTH := {
	"fed": {all = 4.0, foe = 0.0}, "watered": {all = 3.0, foe = 0.0}, "treated": {all = 6.0, foe = 0.0}, "brought": {all = 10.0, foe = 0.0}, "fought": {all = 5.0, foe = 5.0}, "killed_one": {all = 8.0, foe = 8.0},
	"gave": {all = 0.2, foe = 0.0}, "taught": {all = 6.0, foe = 0.0}, "warned": {all = 4.0, foe = 0.0},
	"held_up": {all = -8.0, foe = 0.0}, "stole": {all = -10.0, foe = 0.0}, "robbed": {all = -20.0, foe = 0.0}, "shot": {all = -20.0, foe = 3.0}, "killed": {all = -60.0, foe = 12.0},
}
## Seconds until a soldier has called it in, and hours until word has got round where nobody has a radio.
const REPORTS_AFTER := 7.0
const WORD_TRAVELS := 0.75
## A name fades like everything else: so much a day, towards nothing.
const FADES := 2.0
## At this, soldiers shoot on sight. Below `COLD` they do no favours, from `WARM` on they do.
const OUTLAWED := -75.0
const COLD := -20.0
const WARM := 25.0

## Hours until the same two talk again without any news, and how near they have to be.
const AGAIN := Vector2(0.7, 1.6)
## The same while one of them is at work. They say it without stopping.
const AT_WORK_AGAIN := Vector2(1.5, 3.0)
## What people are at that leaves them time to stand and talk.
const LEISURE := ["look_around", "visit", "guest", "mourn", "swap", "call_out", "guard_stairs", "walk_floor", "watch_screens", "await", "stand_watch", "guard_round", "guard_family", "guard_halls"]
const FIRST := 0.02
## The same for one place and everybody there who talks to somebody in uniform, or a camp would never be quiet.
const SERVED_AGAIN := Vector2(0.12, 0.3)
## How often each kind of talk comes up. The rest depends on who they are and what they think of each other.
const TALKS := {"chat": 1.0, "deep": 0.3, "kind": 0.14, "slight": 0.12, "insult": 0.045}
## Hours until somebody who likes the player warns them again, and until the player can ask how they are.
const WARNS_EVERY := 0.4
const ASKED_EVERY := 0.5
const CALMS := {"chat": 0.01, "deep": 0.03, "kind": 0.03, "slight": -0.01, "insult": -0.03}
## Seconds after which any talk is over.
const LONGEST := 45.0
## The same fight with the monster is one thing, not one for each bullet.
const SAME_FIGHT := 0.4
## Seconds that a door stays open for whoever was asked in.
const DOOR_STAYS := 25.0

var _game: Game
## Two who are at it: {people, until}.
var talking: Array = []
var _next := {}
var _next_served := {}
## What was seen and has not been passed on: {group, by, what, foe, at}.
var reports: Array = []
var _count := 0
var _fought := {}
var _wait := 0.0
var _last := -1.0
## Doors that somebody opened for the player: {door, room, left, been}.
var _open := []


func _init(game: Game) -> void:
	_game = game
	game.bullets.landed.connect(_on_hit)


# --- those who came here together -----------------------------------------------------------------------------------------------

## What two of the same group think of each other from the start: partners who go everywhere together, and all others. Each
## pair is a little different, see `suits`. Residents and robbers are no group, they have to get to know each other.
const PARTNERS := 62.0
const COMRADES := 45.0
const VARIES := 13.0


static func is_in_group(one: Person) -> bool:
	return has_name(one.faction) and (one is not Civilian or one is Officer) and one is not Convert


## Everybody who belongs somewhere knows their own people. Does nothing for those who do already.
func know_their_own() -> void:
	var all := _game.alife.people.filter(is_in_group) + _game.squad.everybody().filter(func(one: Soldier) -> bool: return one.mind != null)
	_knows_guard()
	for one: Person in all:
		if one is Officer and _game.alife.holding.is_colleague() and not one.mind.opinions.knows("comrade player"): # their detective
			one.mind.opinions.remember("comrade", "player", "me", "", "comrade player", COMRADES + VARIES * suits(one.id_of(), "player"))
			one.memory.met = true
		for other: Person in all:
			var key := "comrade " + other.id_of()
			if one != other and one.faction == other.faction and not one.mind.opinions.knows(key):
				one.mind.opinions.remember("comrade", other.id_of(), "me", "", key, bond(one, other))


## The night guard has been on the same floor as the officers since they came.
func _knows_guard() -> void:
	for one: Folk in _game.alife.people:
		if not one is NightGuard:
			continue
		if _game.alife.holding.is_colleague() and not one.mind.opinions.knows("comrade player"):
			one.mind.opinions.remember("comrade", "player", "me", "", "comrade player", COMRADES)
			one.memory.met = true
		for other: Folk in _game.alife.people:
			if other is Officer:
				for pair: Array in [[one, other], [other, one]]:
					var key: String = "comrade " + pair[1].id_of()
					if not pair[0].mind.opinions.knows(key):
						pair[0].mind.opinions.remember("comrade", pair[1].id_of(), "me", "", key, COMRADES)


func bond(one: Person, other: Person) -> float:
	var go_together: bool = _game.alife.band_of(one) == _game.alife.band_of(other) if one is Folk and other is Folk else one is not Folk and other is not Folk and not "pilot" in [one.look, other.look]
	return (PARTNERS if go_together else COMRADES) + VARIES * suits(one.id_of(), other.id_of())


# --- something happened ------------------------------------------------------------------------------------------------------

## `by` did that to `to`, here and now. `size` is for what is `sized` in Opinions.KINDS. Whoever it was done to knows, and so does everybody who saw both of them.
func did(by: Object, what: String, to: Object = null, tells_group := true, size := 1.0) -> void:
	if by == null or by == to:
		return
	var who := Alife.id_of(by)
	var whom := Alife.id_of(to) if to else ""
	_count += 1
	var key := "%s %s %s %.3f %d" % [who, what, whom, _game.traces.now(), _count]
	if to is Person and to.mind and what != "killed" and to.is_out():
		to.mind.opinions.remember(what, who, "me", "", key, NAN, size)
		if by is Survivor and tells_group:
			_will_report(to, what, to, size)
	var where := _game.alife.place_of(by)
	for one: Soldier in _game.alife.everybody():
		if one == by or one == to or not one.is_awake() or one.mind == null or one.place != where or not sees(one, by):
			continue
		if to and _game.alife.place_of(to) == where and what != "killed" and not sees(one, to):
			continue
		one.mind.opinions.remember(what, who, "saw", whom, key, _worth_to(one, what, whom, to) * size, size)
		if by is Survivor and tells_group:
			_will_report(one, what, to, size)


## What it is worth to somebody who saw it. Nobody minds what happens to those they hate.
func _worth_to(one: Person, what: String, whom: String, to: Object) -> float:
	var worth: float = Opinions.KINDS[what].saw
	if to == null or worth == 0.0:
		return worth
	if one is Folk and to is Folk and _game.alife.band_of(one) == _game.alife.band_of(to): # as if it had been them
		return Opinions.KINDS[what].me
	var likes := one.mind.opinions.of(whom)
	if worth < 0.0 and _game.alife.is_hostile(one, to):
		return -worth * 0.3
	return worth * clampf(1.0 + likes / 100.0, 0.3, 2.0)


## The soldiers have their own eyes for the survivor, everybody else has them in Mind.
func sees(one: Soldier, other: Object) -> bool:
	return one.mind != null and one.mind.senses.has(Alife.id_of(other))


func _on_hit(what: Object, _place: String, _at: Vector2, by: Object) -> void:
	if by == null or not (what is Mimic or what is Convert and what.is_open() or what is Soldier and what is not Folk and by is Survivor):
		return
	if what is Soldier:
		did(by, "shot", what)
		return
	var key := Alife.id_of(by)
	if _game.traces.now() - _fought.get(key, -INF) < SAME_FIGHT:
		return
	_fought[key] = _game.traces.now()
	did(by, "fought")


# --- what a group thinks of the player -----------------------------------------------------------------------------------------

## From -100 to 100.
func name_with(group: String) -> float:
	var one := _game.factions.of(group)
	return one.standing * 100.0 if one else 0.0


static func word(value: float) -> String:
	if value <= OUTLAWED:
		return "Outlaw"
	if value <= COLD:
		return "Distrusted"
	return "Trusted" if value >= 60.0 else ("Respected" if value >= WARM else "Neutral")


## Civilians are no group: each of them has only their own opinion.
static func has_name(group: String) -> bool:
	return not group in ["", "survivors", "mimics", "father"]


func _will_report(one: Person, what: String, to: Object, size := 1.0) -> void:
	if not has_name(one.faction) or not WORTH.has(what) or _game.factions.of(one.faction) == null:
		return
	var foe := to is Person and to != one and _game.alife.is_hostile(one, to)
	reports.append({group = one.faction, by = one.id_of(), what = what, foe = foe, at = _game.traces.now(), key = "%s %d" % [what, _count], size = size})


## Whoever saw it has to live to tell it. Several who saw the same thing count once.
func _pass_on() -> void:
	var now := _game.traces.now()
	for one: Dictionary in reports.duplicate():
		var who := _game.alife.who_is(one.by) as Soldier
		if who == null or not who.is_awake():
			if who == null or who.does == Soldier.Does.DEAD:
				reports.erase(one)
			continue
		var after: float = REPORTS_AFTER / _game.clock.seconds_per_hour if who is not Folk else WORD_TRAVELS
		if now - one.at < after:
			continue
		reports = reports.filter(func(other: Dictionary) -> bool: return other.group != one.group or other.key != one.key)
		_game.factions.of(one.group).feel((WORTH[one.what].foe if one.foe else WORTH[one.what].all) * one.get("size", 1.0) / 100.0)
		return


## They have had enough. It begins when one of them sees the player, not before.
func _mind_outlaw() -> void:
	var squad := _game.squad
	if squad.outlaw == "" and name_with("military") <= OUTLAWED and squad.is_out() and not squad.task in [Squad.Task.AWAY, Squad.Task.BOARD, Squad.Task.CONTACT] and squad.men.any(func(man: Soldier) -> bool: return man.is_awake() and man.place == _game.level.scene_file_path and sees(man, _game.survivor)):
		squad.turn_against("reputation")


# --- every frame ----------------------------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_mind_doors(delta)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.25
	var now := _game.traces.now()
	if _last >= 0.0 and now > _last:
		fade(now - _last)
	_last = now
	talking = talking.filter(_goes_on)
	_pass_on()
	_mind_outlaw()
	for one: Folk in _game.alife.alive():
		_warn_of_it(one)


func fade(hours: float) -> void:
	for id: String in _game.factions.all:
		if has_name(id):
			var group: Faction = _game.factions.all[id]
			group.standing = move_toward(group.standing, 0.0, FADES / 100.0 * hours / 24.0)


# --- two people talk ------------------------------------------------------------------------------------------------------------

## Whether they stand there because they talk to somebody.
func holds(one: Person) -> bool:
	return talking.any(func(pair: Dictionary) -> bool: return one in pair.people)


func partner(one: Person) -> Person:
	for pair: Dictionary in talking:
		if one in pair.people:
			return pair.people[1 - pair.people.find(one)]
	return null


func _goes_on(pair: Dictionary) -> bool:
	if not pair.people.all(is_instance_valid):
		return false
	var one: Soldier = pair.people[0]
	var other: Soldier = pair.people[1]
	return _game.traces.now() < pair.until and one.place == other.place and one.is_awake() and other.is_awake() and not one.is_in_fight() and not other.is_in_fight() and _game.speech.is_in_exchange(one)


## They are near each other and have nothing new to say about where anybody is. So they talk about whatever moves them.
## `Alife` calls this for every two who stand together. True when they began.
func meet(one: Soldier, other: Soldier) -> bool:
	var key := pair_key(one, other)
	var now := _game.traces.now()
	if not _next.has(key):
		_next[key] = now + FIRST
	var served := ServiceTalk.pair_of(one, other)
	if served and (now < _next_served.get(one.place, 0.0) or ServiceTalk.is_at_work(one) and one is Officer or ServiceTalk.is_at_work(other) and other is Officer):
		return false
	if now < _next[key] or not _has_ear(one) or not _has_ear(other) or _game.speech.is_in_exchange(one) or _game.speech.is_in_exchange(other):
		return false
	var came_for_it: bool = _next[key] <= 0.0 # see at_once
	var works := not came_for_it and (is_at_work(one) or is_at_work(other))
	var again := AT_WORK_AGAIN if works else AGAIN
	_next[key] = now + randf_range(again.x, again.y) * maxf(one.mind.trauma.silence(), other.mind.trauma.silence())
	if not works and _game.alife.barter.meet(one, other):
		return true
	if served:
		one = served[0]
		other = served[1]
		_next_served[one.place] = now + randf_range(SERVED_AGAIN.x, SERVED_AGAIN.y)
	elif randf() < 0.5 and other is Folk: # soldiers do not begin
		var first := one
		one = other
		other = first
	var lines := _game.alife.company.bring_up(one, other)
	if lines.is_empty():
		lines = Escape.talk(_game, one, other)
	if lines.is_empty():
		lines = _gossip(one, other)
	if lines:
		_game.alife.company.talked(one, other, "news")
	else:
		var kind := kind_between(one, other)
		lines = SocialTalk.between(_game, one, other, kind)
		felt(one, other, kind)
		if kind != "insult":
			lines = lines + _game.alife.company.bring_up(one, other)
	begin(one, other, lines, not came_for_it)
	return true


## Whether they do something that has to get done. Whoever goes along with somebody at work is at work too.
func is_at_work(one: Soldier) -> bool:
	var band: Band = _game.alife.band_of(one) if one is Folk else null
	return band != null and band.living != null and band.wants == Band.Wants.DO and not band.living.job.is_empty() and not band.living.job.deed in LEISURE


## Hands that are at work leave the mouth free.
func _has_ear(one: Soldier) -> bool:
	if one.does == Soldier.Does.WORKS and is_at_work(one):
		var alife := _game.alife
		if alife.stops.holds(one) or alife.stops.is_stopped(one) or alife.holding.has(one) or alife.holding.asks(one) or alife.custody.has(one) or alife.grille_watch.holds(one):
			return false
		return one.is_awake() and not one.is_in_fight() and not one.is_talking() and not _game.medics.uses(one) and not _game.squad.rescue.uses(one) and one.mind.sure_of(Mind.IT) < 0.5
	return ServiceTalk.may_talk(_game, one)


## Somebody came to talk, so they do not wait until it is time again.
func at_once(one: Person, other: Person) -> void:
	_next[pair_key(one, other)] = 0.0
	_next[pair_key(other, one)] = 0.0


## The hour from which on those two have something to say to each other again.
func next_talk(one: Person, other: Person) -> float:
	return maxf(_next.get(pair_key(one, other), 0.0), _next.get(pair_key(other, one), 0.0))


static func pair_key(one: Person, other: Person) -> String:
	return one.id_of() + " " + other.id_of()


## The two stop, turn to each other and say it. `can_wait`: it is not worth putting work down for, so they say it on the way or with
## their hands at it.
func begin(one: Soldier, other: Soldier, lines: Array, can_wait := false) -> void:
	if lines.is_empty():
		return
	var stay := has_time(one) and has_time(other) and not (can_wait and (is_at_work(one) or is_at_work(other)))
	_game.speech.exchange(lines)
	if not stay: # said in passing
		return
	talking.append({people = [one, other], until = _game.traces.now() + LONGEST / _game.clock.seconds_per_hour})
	for who: Array in [[one, other], [other, one]]:
		if who[0] is Folk and who[0].x != who[1].x:
			who[0].stand_still()
			who[0].facing = signf(who[1].x - who[0].x)


## They have to break off.
func interrupt(one: Person) -> void:
	talking = talking.filter(func(pair: Dictionary) -> bool: return not one in pair.people)


## Nobody chats while they work, sleep, hide or run. Whoever goes along with the soldiers says it on the way.
## A medic with somebody hurt before them has no time either.
func has_time(one: Soldier) -> bool:
	if one.mind and one.mind.madness or _game.squad.rescue.uses(one) or one is Folk and _game.alife.partners.has(one) and not AtPost.is_on(one, _game) or _game.alife.stops.holds(one):
		return false
	if not one.is_awake() or one.is_in_fight() or one.is_talking() or holds(one) or _game.medics.uses(one) or _game.medics.is_needed(one) or not one.does in [Soldier.Does.STANDS, Soldier.Does.WALKS, Soldier.Does.LISTENS, Soldier.Does.GUARDS]:
		return false
	if _game.is_loaded(one.place) and _game.place_called(one.place).to_stand(one.x) != one.x: # right at a corner: once they are round it
		return false
	var band: Band = _game.alife.band_of(one) if one is Folk else null
	if band and band.living and band.living.job.has("who"): # they want something from somebody
		return false
	return band == null or not band.wants in [Band.Wants.FIGHT, Band.Wants.FLEE, Band.Wants.HIDE, Band.Wants.LOOK, Band.Wants.HUNT] and one.mind.sure_of(Mind.IT) < 0.5


## What they tell each other about somebody else.
func _gossip(one: Soldier, other: Soldier) -> Array:
	for pair: Array in [[one, other], [other, one]]:
		var news: Dictionary = pair[0].mind.opinions.news_for(pair[1])
		if news:
			var believed: bool = pair[0].mind.opinions.tell(news, pair[0], pair[1])
			if news.who == "player" and believed:
				_told_group(pair[1], news)
			return SocialTalk.gossip(self, pair[0], pair[1], news, believed)
	return []


## A soldier who is told of a crime reports it as well, but that it was only told counts half.
func _told_group(to: Person, news: Dictionary) -> void:
	if has_name(to.faction) and WORTH.has(news.what) and _game.factions.of(to.faction):
		_game.factions.of(to.faction).feel(WORTH[news.what].all * Opinions.size_of(news) * Opinions.TOLD / 100.0)


## Two people either get along or they do not, always the same two in the same way. From -1 to 1.
static func suits(one: String, other: String) -> float:
	var names := [one, other]
	names.sort()
	return (absi(hash("%s and %s" % names)) % 2001) / 1000.0 - 1.0


## What kind of talk it becomes. As in RimWorld those who do not like each other are rude far more often.
func kind_between(one: Soldier, other: Object) -> String:
	var id := Alife.id_of(other)
	var likes := one.mind.opinions.of(id)
	var suit := suits(one.id_of(), id)
	var temper: float = minf(1.0, (one.data.temper if one is Folk else 0.1) + one.mind.trauma.bitterness())
	var lonely: float = one.anxiety if one is Civilian else 0.0
	var bad := (lerpf(1.0, 6.0, -likes / 100.0) if likes < 0.0 else maxf(0.0, 1.0 - likes / 60.0)) * (0.3 + 1.6 * temper) * (1.0 - 0.6 * suit)
	var weights := {
		"chat": TALKS.chat,
		"deep": TALKS.deep * (0.0 if likes <= Opinions.DISLIKES else maxf(0.1, 1.0 + suit)) * (0.5 + lonely),
		"kind": TALKS.kind * (1.0 - temper) * clampf(1.0 + likes / 40.0, 0.0, 2.0),
		"slight": TALKS.slight * bad if one is Folk else 0.0,
		"insult": TALKS.insult * bad if one is Folk else 0.0,
	}
	var dice: float = randf() * weights.values().reduce(func(sum: float, by: float) -> float: return sum + by, 0.0)
	for kind: String in weights:
		dice -= weights[kind]
		if dice <= 0.0:
			return kind
	return "chat"


## What it leaves behind. A chat and a deep talk are for both, the rest is what one does to the other.
func felt(one: Person, other: Object, kind: String) -> void:
	_game.alife.company.talked(one, other, kind)
	if other is Person and other.mind:
		other.mind.opinions.remember(kind, one.id_of())
		other._add("sanity", CALMS[kind])
	if kind == "deep":
		_mourn(one, other)
	if kind in ["chat", "deep"]:
		one.mind.opinions.remember(kind, Alife.id_of(other))
		one._add("sanity", CALMS[kind])


## What weighs on them gets a little lighter, and two who miss the same person are nearer to each other from then on.
func _mourn(one: Person, other: Object) -> void:
	one.mind.trauma.was_comforted()
	if other is not Person or other.mind == null:
		return
	other.mind.trauma.was_comforted()
	var dead := one.mind.trauma.shares_with(other.mind.trauma)
	if dead:
		one.mind.opinions.remember("mourned", other.id_of(), "me", "", "mourned %s %s" % [dead, other.id_of()])
		other.mind.opinions.remember("mourned", one.id_of(), "me", "", "mourned %s %s" % [dead, one.id_of()])


## The same while nobody could hear it.
func pass_hours(hours: float) -> void:
	fade(hours)
	var all := _game.alife.alive().filter(func(one: Folk) -> bool: return one.is_awake())
	for i in all.size():
		for j in range(i + 1, all.size()):
			var one: Folk = all[i]
			var other: Folk = all[j]
			if one.place == other.place and not _game.alife.is_hostile(one, other) and not _game.alife.is_hostile(other, one) and randf() < hours:
				one.mind.talk_with(other.mind)
				_game.alife.barter.at_once(one, other)
				if _game.alife.company.bring_up(one, other) or Escape.talk(_game, one, other):
					continue
				if _gossip(one, other).is_empty():
					felt(one, other, kind_between(one, other))


# --- with the player ---------------------------------------------------------------------------------------------------------------

## The player asked how they are. Returns the kind of answer that it got.
func ask_after(one: Soldier) -> String:
	one.memory.asked_at = _game.traces.now()
	var kind := kind_between(one, _game.survivor)
	one.mind.opinions.remember("chat" if kind in ["slight", "insult"] else kind, "player")
	_game.alife.company.talked(one, _game.survivor, kind)
	_game.needs.take({"sanity": CALMS[kind]})
	return kind


func can_ask(one: Soldier) -> bool:
	return _game.traces.now() - one.memory.get("asked_at", -INF) > ASKED_EVERY


## Whoever likes the player and knows where it is says so, the moment they see them.
func _warn_of_it(one: Folk) -> void:
	if one is not Civilian or not sees(one, _game.survivor) or not one.is_shown() or one.is_in_fight() or one.is_talking() or one.mind.opinions.of("player") < Opinions.LIKES or _game.traces.now() - one.memory.get("warned_at", -INF) < WARNS_EVERY:
		return
	var known := one.mind.senses.last_known(Mind.IT)
	if known.is_empty() or one.mind.sure_of(Mind.IT) < 0.35 or one.mind.senses.has(Mind.IT) or absi(_game.building.floor_of(known.place) - _game.building.floor_of(one.place)) > 1:
		return
	one.memory.warned_at = _game.traces.now()
	one.look_at_survivor()
	one.say(SocialTalk.WARNS.pick_random() % SocialTalk.where(_game, known, one.place), "", 0.0)


## Somebody at home opens for a voice that they know and like. The lock closes again behind the player.
func open_for_player(one: Civilian, door: Node2D) -> bool:
	var life := one.living()
	if life == null or life.band.home == "" or not door is RoomDoor or door.leads_to != Building.place(life.band.home):
		return false
	life.take_down_at_once()
	_game.sounds.play("pin_sets", _game, door.global_position.x)
	var front := door as LockedDoor
	if front and front.locked:
		front.locked = false
		_open.append({door = front, room = front.leads_to, left = DOOR_STAYS, been = false})
	one.memory.guest_until = maxf(one.memory.get("guest_until", 0.0), _game.traces.now() + 1.0)
	return true


func _mind_doors(delta: float) -> void:
	for one: Dictionary in _open.duplicate():
		if not is_instance_valid(one.door) or one.door.broken:
			_open.erase(one)
			continue
		if _game.shown_place() == one.room:
			one.been = true
			continue
		one.left -= delta
		if one.been or one.left <= 0.0:
			one.door.locked = true
			_open.erase(one)


# --- names ----------------------------------------------------------------------------------------------------------------------------

## What people call somebody when they talk about them.
func name_of(id: String) -> String:
	if id == "":
		return "somebody"
	if id == "player":
		return "the one from " + Manifest.HOME
	if id == Mind.IT:
		return "that thing"
	for one: Person in _game.alife.people + _game.squad.everybody():
		if one.id_of() == id:
			return one.spoken_name() if one is Folk else one.surname()
	return "somebody"


# --- keeping it -------------------------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {next = _next.duplicate(), reports = reports.duplicate(true), count = _count, open = _open.map(func(one: Dictionary) -> String: return one.room)}


func from_save(kept: Dictionary) -> void:
	_next = kept.get("next", {}).duplicate()
	reports = kept.get("reports", []).duplicate(true)
	_count = int(kept.get("count", 0))
	talking.clear()
	_open.clear()
	for room: String in kept.get("open", []):
		var about: Array = Building.ROOMS.get(Building.short(room), [])
		var door := _game.place_called(Building.place(about[1])).get_node_or_null("To" + about[0]) as LockedDoor if about else null
		if door:
			_open.append({door = door, room = room, left = DOOR_STAYS, been = false})
	_last = -1.0
