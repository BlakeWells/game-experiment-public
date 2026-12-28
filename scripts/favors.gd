class_name Favors
extends RefCounted
## What the survivor can say to somebody that is more than a question (`game.favors`). With anybody: accuse them, lie about where
## the monster is, calm them down, say sorry, promise food. With friends, whose opinion is at least Opinions.LIKES: ask them to
## keep watch, to look for something, to come along (then see Orders), who they were, for a night at their place, or to come and live at mine.
##
## All of it stands behind one answer in the usual conversation, see `talk_of`. What somebody has said yes to is kept in their
## memory, so a save keeps it too, and they do it themselves: see DeedsOfFavor, and `run` for what goes on until it is over.
## A convert is asked the same things and says yes to nearly all of them. Words are in FavorsTalk.

## From 0 to 1, for a friend whom nothing holds back, and what one point of opinion adds.
const WATCHES := 0.45
const LOOKS := 0.45
const HOSTS := 0.35
const MOVES_IN := 0.15
const COMES := 0.5
const PER_POINT := 0.012
## The same for those things that also work with strangers.
const CALMS := 0.45
const FORGIVES := 0.5
const BELIEVES := 0.6
const BELIEVES_BAD := 0.3
## Hours: how long they keep watch, how long they go on looking, how long a night is, until when I have to have brought the
## food, how long a no stays a no, how long they do not calm down again, and until a lie cannot be held against me.
const WATCHES_FOR := 6.0
const LOOKS_FOR := 10.0
const NIGHT := 14.0
const PROMISE := 24.0
const PROMISES := {"food": "food", "water": "water", "bandage": "a bandage"}
const MEANS_IT := 1.5
const CALM_AGAIN := 1.0
const LIE_LASTS := 4.0
## So long they stay at home after they were told that it is right here.
const HIDES_FOR := 3.0
## How much calming down gives back, and how much is left of what they hold against me after I said sorry.
const COMFORT := 0.3
const SORRY := 0.45
## How far others hear an accusation, and how badly a lie scares.
const OVERHEARS := 420.0
const SCARES := 0.4
## No more than so many live with me.
const MOST := 3
const EVERY := 0.25
## A night with somebody else in the room.
const NOT_ALONE := 0.1
## What they can look for: how many of it they try to find.
const THINGS := {
	"food": {ids = Civilian.FOOD, many = 4}, "water": {ids = ["water"], many = 4}, "bandages": {ids = ["bandage", "disinfectant", "painkillers"], many = 2},
	"batteries": {ids = ["batteries"], many = 2}, "parts": {ids = Plugs.PARTS, many = 3},
}
## Things that somebody can say sorry for.
const FORGIVABLE := ["slight", "insult", "threatened", "held_up", "driven_out", "drove_off", "kicked", "intrudes", "accused", "stood_up", "refused", "broke_word", "lied"]

var _game: Game
var _wait := 0.0


func _init(game: Game) -> void:
	_game = game


## The tree of a conversation with these in it.
func talk_of(one: Person, tree: Dictionary) -> Dictionary:
	if not Requests.can_ask(one) or tree.is_empty():
		return tree
	var asks := func(what: Callable) -> Callable: return func() -> Dictionary: return Topic.reply("favors", what, one)
	var friend := func() -> bool: return is_friend(one)
	var talk := Topic.new(tree, "favors", FavorsTalk.of(one, "back"), [
		{say = "I'm sorry about before.", topic = "Tell", to = "", do = asks.call(sorry), "if" = holds_grudge.bind(one)},
		{say = "Hey. Breathe. Look at me.", topic = "Suggest", to = "", do = asks.call(calm), "if" = needs_calm.bind(one)},
		{say = "I'll bring you something to eat. I promise.", topic = "Tell", to = "", do = asks.call(promise), "if" = func() -> bool: return not has_promise(one, "food")},
		{say = "About that thing out there...", topic = "Tell", to = "favors_lies"},
		{say = "Look at this one! That's not a person!", topic = "Demand", to = "", do = asks.call(accuse), "if" = func() -> bool: return not witnesses(one).is_empty()},
		{say = "Who were you, before all this?", topic = "Ask", once = true, to = "", do = asks.call(was), "if" = friend},
		{say = "Did you lose somebody?", topic = "Ask", once = true, to = "", do = asks.call(lost), "if" = friend},
		{say = "Come with me.", topic = "Suggest", to = "", do = asks.call(come), "if" = func() -> bool: return is_friend(one) and not (one is Folk and _game.alife.partners.has(one))},
		{say = "Keep watch here for me.", topic = "Favor", to = "", do = asks.call(watch), "if" = func() -> bool: return is_friend(one) and not is_watching(one)},
		{say = "Could you look for something for me?", topic = "Favor", to = "favors_things", "if" = func() -> bool: return is_friend(one) and not is_looking(one)},
		{say = "Did you find what I asked for?", topic = "Favor", to = "", do = asks.call(found), "if" = func() -> bool: return is_friend(one) and is_looking(one)},
		{say = "Can I stay at your place tonight?", topic = "Favor", to = "", do = asks.call(host), "if" = func() -> bool: return is_friend(one) and not is_roommate(one) and not is_hosting(one)},
		{say = "Come and live with me. I have room.", topic = "Favor", to = "", do = asks.call(move_in), "if" = func() -> bool: return is_friend(one) and not is_roommate(one) and _game.requests.has_home()},
	])
	talk.add("favors_lies", FavorsTalk.of(one, "lies"), [
		{say = "It's right here on this floor. Run.", topic = "Tell", do = asks.call(lie.bind(0))},
		{say = "It's upstairs. Don't go up there.", topic = "Tell", do = asks.call(lie.bind(1))},
		{say = "It's downstairs. Don't go down there.", topic = "Tell", do = asks.call(lie.bind(-1))},
		{say = "It's gone. I saw it leave.", topic = "Tell", do = asks.call(lie_gone)},
	])
	talk.add("favors_things", FavorsTalk.of(one, "things"), FavorsTalk.THINGS.keys().map(func(what: String) -> Dictionary:
		return {say = FavorsTalk.THINGS[what], topic = "Ask", do = asks.call(look_for.bind(what))}))
	return talk.tree


func is_friend(one: Person) -> bool:
	return one.mind.opinions.of("player") >= Opinions.LIKES


# --- with anybody. What they say to it: [words, whether the talk is over] ----------------------------------------------

func _grudges(one: Person) -> Array:
	return one.mind.opinions.all.filter(func(it: Dictionary) -> bool: return it.who == "player" and it.worth < 0.0 and it.what in FORGIVABLE and not it.get("sorry", false))


func holds_grudge(one: Person) -> bool:
	return not _grudges(one).is_empty()


## Nobody takes that from somebody who still points something at them, and once for each thing is all there is.
func sorry(one: Person) -> Array:
	if one is Convert:
		for it: Dictionary in _grudges(one):
			it.sorry = true
		return [FavorsTalk.of(one, "sorry")]
	if Threat.in_view(_game) != Threat.Weapon.NONE:
		return [FavorsTalk.SORRY_ARMED.pick_random()]
	if not _agrees(one, "sorry", FORGIVES - (float(one.data.temper) - 0.3) * 0.5, 0.3):
		return [FavorsTalk.SORRY_NO.pick_random(), true]
	for it: Dictionary in _grudges(one):
		it.worth *= SORRY
		it.sorry = true
	return [FavorsTalk.SORRY_YES.pick_random()]


## Of those who only look like people some do as well, or that would tell them apart.
func needs_calm(one: Person) -> bool:
	if one.memory.get("calmed", -INF) > _game.traces.now() - CALM_AGAIN:
		return false
	if one is Convert:
		return absi(hash(one.id_of())) % 2 == 0
	return Voice.panic(one) > 0.0 or one.mind.is_afraid() or (one as Civilian).anxiety > Company.GNAWS


func calm(one: Person) -> Array:
	one.memory.calmed = _game.traces.now()
	if one is Convert:
		return [FavorsTalk.of(one, "calm")]
	var who := one as Civilian
	if not _agrees(who, "calm", CALMS + (0.3 - float(who.data.temper)) * 0.5 - (0.3 if who.mind.sure_of(Mind.IT) > 0.7 else 0.0)):
		return [FavorsTalk.CALM_NO.pick_random()]
	who.needs.levels.sanity = minf(1.0, who.needs.levels.sanity + COMFORT)
	for place: String in who.mind.fear:
		who.mind.fear[place][0] *= 0.5
	who.mind.opinions.remember("kind", "player")
	_game.alife.company.talked(who, _game.survivor, "kind")
	return [FavorsTalk.CALM_YES.pick_random()]


## Something that I said I would bring them: "food", "water", "bandage", or whichever it is.
func has_promise(one: Person, what := "") -> bool:
	return one.memory.has("promised_" + what) if what else promised(one) != ""


func promised(one: Person) -> String:
	for what: String in PROMISES:
		if one.memory.has("promised_" + what):
			return what
	return ""


## It is noted on the phone, with who it was and where, until it is kept or too late.
func promise(one: Person, what := "food") -> Array:
	one.memory["promised_" + what] = _game.traces.now() + PROMISE
	Volunteer.put_note(_game, _title(one, what), "I promised to bring %s to %s, before this time tomorrow.\n\nThat was %s." % [PROMISES[what], Names.shown(one), BoardTalk.where(_game, one.place)])
	if one is Convert:
		return [FavorsTalk.of(one, "promise")]
	return [(FavorsTalk.PROMISE_AGAIN if one.memory.get("broke_word", false) else FavorsTalk.PROMISE).pick_random()]


func _title(one: Person, what: String) -> String:
	return "Promise: %s for %s" % [PROMISES[what], Names.shown(one)]


func _is_over(one: Person, what: String) -> void:
	one.memory.erase("promised_" + what)
	Volunteer.put_note(_game, _title(one, what), "")
	Volunteer.put_note(_game, "Promise: %s for %s" % [PROMISES[what], Names.describe(one)], "") # from before I knew their name


## They got it from me, see Civilian.take_food and Trading.
func was_given(one: Person, what: String) -> void:
	if has_promise(one, what):
		_is_over(one, what)
		one.memory.erase("broke_word")
		one.mind.opinions.remember("kept_word", "player")


## Whoever stands near enough to hear it, and is awake.
func witnesses(one: Person) -> Array:
	return (_game.alife.everybody() + _game.converts.alive()).filter(func(other: Person) -> bool:
		return other != one and other.mind != null and other.place == one.place and other.is_awake() and absf(other.x - one.x) < OVERHEARS and Walking.shut_between(_game, one.place, one.x, other.x) == null and not (other is Convert and other.is_open()))


## Loud, and in front of others. It costs them the trust of whoever believes it, and what is no human has nothing to lose.
func accuse(one: Person) -> Array:
	var around := witnesses(one)
	_game.be_heard(_game.survivor.position, FavorsTalk.LOUD, true)
	_game.alife.noise(one.place, _game.survivor.world_x, FavorsTalk.LOUD, _game.survivor, false, "voice")
	if one is Convert:
		one.is_called_out.call_deferred()
		return [FavorsTalk.of(one, "accused"), true]
	one.memory.accused = _game.traces.now()
	_game.alife.social.did(_game.survivor, "accused", one)
	var lines := []
	for other: Person in around:
		var line := ""
		if other is Convert:
			line = FavorsTalk.of(other, "witness")
		elif other is Soldier and not other is Folk: # they have a test for that
			continue
		elif _believes_it_of(other, one):
			other.mind.opinions.remember("suspected", one.id_of())
			line = FavorsTalk.WITNESS_BELIEVES.pick_random()
		else:
			line = FavorsTalk.WITNESS_NOT.pick_random() % one.spoken_name()
		lines.append([other, line])
	_game.speech.exchange(lines.slice(0, 2)) # not all of them at once
	return [FavorsTalk.ACCUSED.pick_random(), true]


func _believes_it_of(other: Person, one: Person) -> bool:
	if other is Folk and one is Folk and _game.alife.band_of(other) == _game.alife.band_of(one):
		return false
	return randf() < clampf(BELIEVES_BAD + other.mind.opinions.of("player") * PER_POINT - other.mind.opinions.of(one.id_of()) * PER_POINT + (0.25 if other.mind.knows_that("faces") else 0.0), 0.0, 0.95)


# --- where it is, whether that is true or not -----------------------------------------------------------------------------

## `floors`: 0 for right here, 1 for upstairs, -1 for downstairs. They stay away from there, and whoever lives near goes home.
func lie(one: Person, floors: int) -> Array:
	if one is Convert:
		return [FavorsTalk.of(one, "lied"), floors == 0]
	var who := one as Civilian
	if who.mind.senses.has(Mind.IT):
		return [FavorsTalk.LIE_SEES.pick_random()]
	if not _believes_me(who):
		return [FavorsTalk.LIE_NO.pick_random()]
	var number := _game.building.floor_of(who.place) + floors
	var halls: Array = Building.HALLS.get(number, []).map(func(hall: String) -> String: return Building.place(hall)) if floors else [who.place]
	if halls.is_empty():
		return [FavorsTalk.LIE_NO_FLOOR.pick_random()]
	for hall: String in halls:
		who.mind.be_scared(hall, SCARES)
	who.mind.senses.notice(Mind.IT, halls[0], who.x if floors == 0 else _game.building.width(halls[0]) / 2.0, "told")
	who.memory.erase("told_gone")
	if floors == 0 and who.living().band.home:
		who.memory.told_inside = _game.traces.now() + HIDES_FOR
	_think_again(who)
	return [(FavorsTalk.LIE_HERE if floors == 0 else FavorsTalk.LIE_THERE).pick_random(), floors == 0]


## Then they come out, and go where they would not have gone.
func lie_gone(one: Person) -> Array:
	if one is Convert:
		return [FavorsTalk.of(one, "lied")]
	var who := one as Civilian
	if who.mind.senses.has(Mind.IT):
		return [FavorsTalk.LIE_SEES.pick_random()]
	if not _believes_me(who):
		return [FavorsTalk.LIE_NO.pick_random()]
	who.mind.senses.knows.erase(Mind.IT)
	who.mind.fear.clear()
	who.mind.met_it = -INF
	who.memory.erase("told_inside")
	who.memory.told_gone = _game.traces.now() + LIE_LASTS
	_think_again(who)
	return [FavorsTalk.LIE_GONE.pick_random()]


func _believes_me(who: Civilian) -> bool:
	return not who.memory.get("knows_i_lie", false) and _agrees(who, "believe", BELIEVES)


func _think_again(who: Civilian) -> void:
	if _game.alife.band_of(who).leader() == who:
		who.living().choose()


# --- with friends ----------------------------------------------------------------------------------------------------------

func is_watching(one: Person) -> bool:
	return one.memory.get("watches_until", 0.0) > _game.traces.now()


## Where they stand. In my own apartment that is the hall in front of my door.
func watch(one: Person) -> Array:
	if one is Convert:
		return [FavorsTalk.of(one, "watch"), true]
	var who := one as Civilian
	if _is_in_need(who):
		return [FavorsTalk.NEEDS_FIRST.pick_random()]
	if who.mind.is_afraid() and who.mind.nerve() < 0.5:
		return [FavorsTalk.TOO_AFRAID.pick_random()]
	if not _agrees(who, "watch", WATCHES + who.mind.nerve() * 0.3):
		return [FavorsTalk.WATCH_NO.pick_random()]
	var door: Array = _game.requests._door()
	who.memory.watches_at = [door[0], door[1] - 40.0] if Band._is_theirs(who.place) else [who.place, who.x]
	who.memory.watches_until = _game.traces.now() + WATCHES_FOR
	who.memory.erase("has_warned")
	_think_again(who)
	return [FavorsTalk.WATCH_YES.pick_random(), true]


## From then on they walk behind the survivor and do what they are told, see Partners and Orders.
func come(one: Person) -> Array:
	if one is Convert:
		return [FavorsTalk.of(one, "come"), true]
	var who := one as Civilian
	if _is_in_need(who):
		return [FavorsTalk.NEEDS_FIRST.pick_random()]
	if who.mind.is_afraid() and who.mind.nerve() < 0.5:
		return [OrdersTalk.COMES_AFRAID.pick_random()]
	if who.living().is_shared() or _game.alife.band_of(who).members.size() > 1:
		return [OrdersTalk.COMES_NOT_ALONE.pick_random()]
	if _game.squad.rescue.has(who) or _game.alife.custody.has(who) or not _agrees(who, "come", COMES + who.mind.nerve() * 0.3):
		return [OrdersTalk.COMES_NOT.pick_random()]
	for what: String in ["told_inside", "watches_until", "invited", "guest_since", "looks_for"]:
		who.memory.erase(what)
	_game.alife.partners.add(who)
	return [OrdersTalk.COMES.pick_random(), true]


func is_looking(one: Person) -> bool:
	return one.memory.has("looks_for")


func look_for(one: Person, what: String) -> Array:
	if one is Convert:
		one.memory.looks_for = {what = what, until = 1e9, found = [], tried = 0}
		return [FavorsTalk.of(one, "look"), true]
	var who := one as Civilian
	if _is_in_need(who):
		return [FavorsTalk.NEEDS_FIRST.pick_random()]
	if who.mind.is_afraid():
		return [FavorsTalk.TOO_AFRAID.pick_random()]
	if not _agrees(who, "look", LOOKS + who.mind.nerve() * 0.2):
		return [FavorsTalk.LOOK_NO.pick_random()]
	who.memory.looks_for = {what = what, until = _game.traces.now() + LOOKS_FOR, found = [], tried = 0}
	who.memory.erase("told_inside")
	_think_again(who)
	return [FavorsTalk.LOOK_YES.pick_random(), true]


## I get mine right away, when they have something. They keep the other half.
func found(one: Person) -> Array:
	if one is Convert:
		return [FavorsTalk.of(one, "found")]
	var mine := share_of(one as Civilian)
	if mine.is_empty():
		return [FavorsTalk.FOUND_NOTHING.pick_random()]
	one.memory.erase("looks_for")
	for id: String in mine:
		one.loses(id)
		one.hand_over(id)
	return [FavorsTalk.FOUND.pick_random() % " and ".join(mine.map(func(id: String) -> String: return Item.new(id).title().to_lower()))]


## The bigger half of what they found and still have.
func share_of(who: Civilian) -> Array:
	var left := who.pack.duplicate()
	var all := []
	for id: String in who.memory.get("looks_for", {}).get("found", []):
		if id in left:
			left.erase(id)
			all.append(id)
	return all.slice(0, ceili(all.size() / 2.0))


func is_hosting(one: Person) -> bool:
	return one.memory.get("hosts_until", 0.0) > _game.traces.now()


## They go home and wait there. See Civilian.let_in for their door.
func host(one: Person) -> Array:
	if one is Convert:
		return [FavorsTalk.of(one, "host"), true]
	var who := one as Civilian
	var life := who.living()
	if life.band.home == "":
		return [FavorsTalk.HOST_WHERE.pick_random()]
	if life.has_to_go():
		return [FavorsTalk.HOST_LEAVING.pick_random()]
	if not _agrees(who, "host", HOSTS + (who.anxiety - Company.AT_FIRST) * 0.5 - (0.2 if who.mind.knows_that("faces") else 0.0)):
		return [FavorsTalk.HOST_NO.pick_random()]
	var until := _game.traces.now() + NIGHT
	for other: Folk in life.band.members:
		other.memory.hosts_until = until
		other.memory.guest_until = until
		other.memory.told_inside = until
	who.memory.told_home = life.band.home
	_think_again(who)
	return [FavorsTalk.HOST_YES.pick_random() % Building.ROOMS[life.band.home][0], true]


## Everybody who lives with me.
func roommates() -> Array:
	return _game.alife.people.filter(func(one: Folk) -> bool: return is_roommate(one) and one.is_out())


func is_roommate(one: Person) -> bool:
	return one is Civilian and one.living() != null and one.living().band.home == Flats.HOME


## They bring what they have, take from every drawer what they need, and put into them what they find.
func move_in(one: Person) -> Array:
	if one is Convert:
		one.is_invited()
		return [FavorsTalk.of(one, "move_in"), true]
	var who := one as Civilian
	var band := _game.alife.band_of(who)
	if roommates().size() + Company.size_of(band) > MOST:
		return [FavorsTalk.MOVE_FULL.pick_random()]
	if who.mind.keep_out.bars(Building.place(Flats.HOME)):
		return [FavorsTalk.MOVE_NO.pick_random()]
	if not _agrees(who, "move_in", MOVES_IN + (who.anxiety - Company.AT_FIRST) * 0.4 + (0.4 if band.home == "" or who.living().must_go else 0.0) + who.living().desperation() * 0.2):
		return [FavorsTalk.MOVE_NO.pick_random()]
	var door: Array = _game.requests._door()
	if not Band._is_theirs(who.place) and not band.is_way_to(door[0], door[1]):
		return [RequestsTalk.NO_WAY.pick_random()]
	_settle(who, band)
	return [FavorsTalk.MOVE_YES.pick_random(), true]


func _settle(who: Civilian, band: Band) -> void:
	var life := band.living
	life.stop()
	if band.home:
		life.take_down_at_once()
		life.to_bring.append([band.home, who.id_of()])
	life.live_so("settles")
	life._ate = true
	life.also.clear()
	life.packs = false
	band.home = Flats.HOME
	life.old_home = Flats.HOME
	for each: Folk in band.members:
		for what: String in ["invited", "guest_since", "hosts_until", "guest_until", "told_inside"]:
			each.memory.erase(what)
		each.memory.told_home = Flats.HOME
		each.mind.opinions.remember("took_in", "player")
	band.want(Band.Wants.REST)
	life.choose()


func move_out(one: Person) -> Array:
	var who := one as Civilian
	for each: Folk in _game.alife.band_of(who).members:
		each.memory.erase("told_home")
		each.mind.opinions.remember("driven_out", "player")
		each.mind.keep_out.stay_out_of(Building.place(Flats.HOME), "player", NIGHT)
	who.living().is_sent_away()
	return [FavorsTalk.MOVE_OUT.pick_random(), true]


# --- who they were ----------------------------------------------------------------------------------------------------------

func was(one: Person) -> Array:
	return [_remembers(one, "was", FavorsTalk.WAS)]


func lost(one: Person) -> Array:
	return [_remembers(one, "lost", FavorsTalk.LOST)]


## Everybody has one story and tells it the same way each time. The first time brings people closer.
func _remembers(one: Person, what: String, all: Array) -> String:
	if one is Convert:
		return FavorsTalk.of(one, what)
	if not one.memory.has("told_" + what):
		one.memory["told_" + what] = true
		one.mind.opinions.remember("deep", "player")
		_game.alife.company.talked(one, _game.survivor, "deep")
	var work := str(one.data.get("work", ""))
	return (all[absi(hash(one.id_of() + what)) % all.size()] as String).format({work = ("I was a %s. " % work.to_lower()) if work else ""})


# --- what goes on until it is over ---------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	var now := _game.traces.now()
	for one: Folk in _game.alife.alive():
		if not one is Civilian or one is Officer:
			continue
		var sees_it: bool = one.is_awake() and one.mind.senses.has(Mind.IT) and not _game.mimic.looks_human()
		if one.memory.has("watches_until"):
			_mind_watch(one, sees_it)
		elif sees_it and is_hosting(one):
			_warns(one)
		if one.memory.has("told_gone"):
			if sees_it:
				one.memory.knows_i_lie = true
				one.mind.opinions.remember("lied", "player")
			if sees_it or now > one.memory.told_gone:
				one.memory.erase("told_gone")
		for what: String in PROMISES:
			if now > one.memory.get("promised_" + what, INF):
				_is_over(one, what)
				one.memory.broke_word = true
				one.mind.opinions.remember("broke_word", "player")


## Whatever they see coming they shout, and then they run like everybody else. That is the end of it.
func _mind_watch(one: Civilian, sees_it: bool) -> void:
	if sees_it:
		_warns(one)
		one.memory.erase("watches_until")
	elif not is_watching(one):
		one.memory.erase("watches_until")
		one.say(FavorsTalk.WATCH_OVER.pick_random(), "", 0.0)


func _warns(one: Civilian) -> void:
	if one.memory.get("has_warned", -INF) > _game.traces.now() - 0.5:
		return
	one.memory.has_warned = _game.traces.now()
	one.say(FavorsTalk.WARNS.pick_random(), "", 0.0)


## A night is better with somebody else in the room, who is no stranger.
func rests_better() -> float:
	var here := _game.level.scene_file_path
	return NOT_ALONE if _game.alife.alive().any(func(one: Folk) -> bool: return one.place == here and (is_roommate(one) or is_hosting(one))) else 0.0


## What they say first, when something is still open between us. Or "".
func hello(one: Civilian) -> String:
	if one.memory.get("broke_word", false):
		return FavorsTalk.HELLO_BROKE.pick_random()
	if has_promise(one):
		return FavorsTalk.HELLO_PROMISED[promised(one)].pick_random()
	if is_looking(one) and not share_of(one).is_empty():
		return FavorsTalk.HELLO_FOUND.pick_random()
	if is_hosting(one) and one.place == one.living().home_path():
		return FavorsTalk.HELLO_HOST.pick_random()
	return FavorsTalk.HELLO_ROOMMATE.pick_random() if is_roommate(one) else ""


# --- for all of them --------------------------------------------------------------------------------------------------------

func _is_in_need(who: Civilian) -> bool:
	return who.living()._is_starving(who) or who.needs.is_bleeding()


## A no holds for a while, so that asking again does not help.
func _agrees(one: Person, what: String, likely: float, least := 0.0) -> bool:
	var now := _game.traces.now()
	var no: Dictionary = one.memory.get_or_add("no_to", {})
	if now - no.get(what, -INF) < MEANS_IT:
		return false
	if randf() < clampf(likely + one.mind.opinions.of("player") * PER_POINT, least, 0.97):
		return true
	no[what] = now
	return false
