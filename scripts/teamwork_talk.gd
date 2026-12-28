class_name TeamworkTalk
extends RefCounted
## The words for Teamwork: short calls in a fight, a magazine that changes hands, what is left afterwards, having survived
## it, and a comrade's tag. Every side has a voice of its own in VOICES, and whoever has none talks like PLAIN. Soldiers and
## officers say an order, a question or a fact, and then stop. What they report is what really happened, with real numbers.
##
## {name} is whoever is meant by it, {n} a number, {dead} somebody who died, {he}, {him} and {his} that person, {where} where,
## {thing} the tag, and {me} where I live.

const VOICES := {
	"military": {
		"reload": ["Reloading!", "Changing mags!", "Mag change! Cover me!"],
		"cover": ["Covering!", "Got you covered!", "I've got it, go!"],
		"low": ["Ten rounds!", "Running low!"],
		"last": ["Last mag!", "Last mag, make it count!"],
		"one_left": ["One mag left after this!", "Down to one spare!"],
		"dry": ["I'm out!", "I'm dry!"],
		"flash": ["Flashbang out!", "Flash out! Eyes!", "Throwing flash!"],
		"stunned": ["It's stunned! Pour it on!", "It's blind! Keep firing!"],
		"charge": ["It's charging!", "Here it comes!", "Coming at us!"],
		"hole": ["It's in the vent!", "Vent! Watch the vent!"],
		"need": ["I need a mag!", "I'm out! Mag!"],
		"gives": ["Mag! Catch!", "Take mine!", "Here, last one I can spare!"],
	},
	"police": {
		"reload": ["Reloading!", "Loading! Cover me!"],
		"cover": ["Covering!", "I got you!", "Go, I'm on it!"],
		"low": ["I'm almost out!", "Couple of rounds left!"],
		"last": ["That's my last reload!", "Last one's in!"],
		"one_left": ["One reload left!", "I got one more after this!"],
		"dry": ["I'm empty!", "I'm out!"],
		"flash": ["Flashbang! Look away!", "Banger out!", "Flash out!"],
		"stunned": ["It can't see! Shoot it!", "It's down on its knees! Keep going!"],
		"charge": ["It's coming!", "It's rushing us! Hold!"],
		"hole": ["It's in the wall! In the vent!", "Vent! Eyes on the vent!"],
		"down": ["Officer down! {name}, stay with me!", "{name}'s hit! Officer down!"],
		"need": ["I'm out! Who's got ammo?", "I need rounds!"],
		"gives": ["Here! Catch!", "Take these!"],
	},
}
const PLAIN := {
	"reload": ["Hold on, I have to reload!", "Reloading!"], "cover": ["Go on, I've got you!"], "low": ["I'm nearly out!"], "last": ["That's all I have left!"],
	"one_left": ["One more after this!"], "dry": ["I'm out!", "It's empty!"], "flash": ["Close your eyes!"], "stunned": ["It can't see! Now!"], "charge": ["It's coming!"],
	"hole": ["It's in the wall!"], "down": ["{name}! Get up!"], "need": ["I need bullets!"], "gives": ["Here, catch!"],
}

## A thing changes hands in peace: what the one says who needs it, what the other one says, and the thanks.
const SHARES := {
	"military": {
		"magazines": [["I'm at {n}. Can you spare any?", "I'm running short. {n} left."], ["Take some of mine.", "Here. Now we're even."], ["Thanks.", "Good. Appreciate it."]],
		"flashbangs": [["I'm out of flashbangs.", "No flash left on me."], ["I have two. Take one.", "Take one. Use it early."], ["Copy.", "Will do."]],
		"rations": [["I'm out of rations.", "Got anything to eat?"], ["Here. Half my box is still full.", "Take one. Eat now, not later."], ["Thanks. I owe you one.", "Thanks."]],
		"water": [["My canteen's empty.", "I'm out of water."], ["Take mine.", "Here. Drink it slowly."], ["Thanks."]],
	},
	"police": {
		"magazines": [["I'm down to {n}. You got extra?", "How are you on ammo? I'm at {n}."], ["Yeah, here. Split it.", "Take some of mine."], ["Thanks, partner.", "Appreciate it."]],
		"flashbangs": [["I used my flashbangs.", "I'm out of bangers."], ["Take one. That leaves one each.", "Here. Don't drop it."], ["Got it.", "Thanks."]],
		"rations": [["You got anything to eat?", "I haven't eaten since yesterday."], ["Here. It's cold, but it's food.", "Take it. I ate already."], ["You're a good cop.", "Thanks."]],
		"water": [["You got any water?", "I'm out of water."], ["Take the bottle.", "Here, finish it."], ["Thanks."]],
	},
	"": {
		"magazines": [["I'm nearly out of bullets."], ["Here. We need you to shoot too."], ["Thanks."]],
		"flashbangs": [["I don't have any of those left."], ["Take one of mine."], ["Thanks."]],
		"rations": [["I've got nothing left to eat."], ["Take this. We share."], ["Thank you.", "I'll make it up to you."]],
		"water": [["Is there any water left?"], ["Have mine."], ["Thank you."]],
	},
}

const ASKS_COUNT := {"military": ["Ammo check.", "Count off. What do you have left?"], "police": ["Everybody check your ammo.", "What have you got left?"], "": ["How many bullets do we have left?"]}

## Afterwards, two of them: [when it fits, what the first says, what the other one answers].
const SURVIVED := {
	"military": [
		["held", ["It had you. I thought that was it.", "You all right? It had its hands on you."], ["So did I. Good shooting.", "Still in one piece. You got it off me. Thanks."]],
		["lost", ["We lost {dead}.", "{dead}'s gone."], ["I know. We finish this for {him}.", "Say it again when we're on the ship. Not now."]],
		["hurt", ["You're bleeding.", "You took a hit. How bad?"], ["It can wait. Is the hall clear?", "I can walk. Let's move."]],
		["drove_off", ["It ran. We made a Prime run.", "That's how it's done. Light and rounds."], ["It'll be back. Reload and stay sharp.", "It ran because it's smart. Watch the vents."]],
		["", ["Everyone up?", "Clear. You good?"], ["I'm up.", "Good. That was too close.", "Good. Let's not do that twice."]],
	],
	"police": [
		["held", ["Jesus. It had you by the neck.", "I thought you were gone."], ["So did I. You didn't run. I won't forget that.", "You got it off me. Drinks are on me. For life."]],
		["lost", ["{dead}'s dead.", "We lost {dead}."], ["I know. I saw it. Keep moving, or we're next.", "{His} family's going to hear it from me. Not from a stranger."]],
		["hurt", ["You're bleeding. Let me see.", "You're hit."], ["It's a scratch. Watch the door.", "Later. Is it gone?"]],
		["drove_off", ["It ran. You see that? It ran from us.", "We hurt it. It can be hurt."], ["Yeah. Tell everybody. Light and bullets.", "Good. Next time it'll know who we are."]],
		["", ["You okay?", "Still with me?"], ["Yeah. Yeah, I'm okay.", "Ask me tomorrow.", "Twelve years on the job. Never seen anything like that."]],
	],
	"": [
		["held", ["It had you! Are you hurt?"], ["I can still feel its hands. Don't let go of me.", "You pulled me out of there. Thank you."]],
		["lost", ["{dead} is dead.", "{dead}. Just like that."], ["I know. I heard it.", "Don't. Please. Not now."]],
		["hurt", ["You're bleeding.", "Let me look at that arm."], ["It's not deep. I think.", "Is it gone? First tell me if it's gone."]],
		["", ["Is it gone?", "Are you all right?", "We're alive. We're both alive."], ["I think so. Keep your voice down.", "I can't stop shaking.", "I thought that was the end.", "Stay close to me for a while. Please."]],
	],
}
## The same over the radio, for whoever was alone with it.
const REPORTS := {
	"conner": [["Doc, Wells. Contact broken. {left}.", "Doc, Wells. It came at me. I'm still up. {left}."], ["Copy. Are you hurt?", "Copy, Wells. Condition?"], ["{state}"]],
	"james": [["Wells, Rynn. It was here. It's gone. {left}.", "Wells, Rynn. Contact at my position, broken off. {left}."], ["Copy, Doc. Are you hit?"], ["{state}"]],
}

## To me, after I stood there with them.
const TO_ME := {
	"military": {"drove_off": ["{me}. You stayed. Most people run.", "You all right? You did fine. It ran."], "lost": ["You saw what it did to {dead}. That's why we test everyone.", "Go home and lock the door. I have to see to {dead}."],
		"": ["You still in one piece? Good. Stay behind us next time.", "That was a Prime. Now you know why we carry lights."]},
	"police": {"drove_off": ["You okay? You didn't run. I saw that.", "You see it run? You tell people about that."], "lost": ["You saw it. If I don't make it, somebody has to tell them how {dead} died.", "Get inside. I can't lose anybody else today."],
		"": ["You hurt? No? Then breathe. It's gone.", "You and me, we just lived through that. Remember it."]},
	"": {"": ["You saw it too. Tell me you saw it too.", "We made it. I don't know how, but we made it."]},
}

const CALLS_ME := {"military": ["{me}. A minute. It's about {dead}.", "Hold up, {me}. I need to ask you something."], "police": ["Hey. You got a minute? It's about {dead}.", "You move around a lot. I need a favor."]}

## To me, about one of theirs, in the order of `how` they know it. {gets} is what became of the tag.
const TELLS := {
	"military": {"saw": ["{called} is dead. {where}, {when}. I saw it. I couldn't do anything.{gets}", "We lost {called}. {where}, {when}. I was right there.{gets}"], "found": ["{called} is dead. {where}, {when}. I got there too late.{gets}"],
		"told": ["{called} is dead. {where}, {when}. I wasn't there.{gets}", "We lost {called}. {where}, {when}. I got it over the radio.{gets}"]},
	"police": {"saw": ["{called} is dead. It happened {where}, {when}. I saw it. I couldn't do anything.{gets}", "I saw {called} die {where}, {when}. Please stay inside.{gets}"], "found": ["{called} is dead. It happened {where}, {when}. I got there too late.{gets}"],
		"told": ["{called} is dead. It happened {where}, {when}. I wasn't there.{gets}"]},
}
const GETS := {true: " I have {his} dog tag.", false: ""}
## Beside the body, with the tag in the hand.
const TAKES := {
	"military": ["I've got your tag, {dead}. You're going home.", "Got {his} tag. Move."],
	"police": ["I've got it, {dead}. I'll tell them.", "I'm sorry, {dead}. I'm taking this home for you."],
}

## A talk with me. Which greeting comes first is up to `add_to`.
const TALK := {
	"military": {
		"tag_ask": ["{dead} is dead. {where} We had to leave {him}. If you find the body, take {his} dog tag and bring it to me.", "You know {dead} didn't make it. {where} I need {his} tag. It goes home, even if {he} can't."],
		"tag_yes": ["Thank you. Look for blood on the floor. It drags them off. If it's close, leave the tag and go.", "Good. One tag stays with the body, one comes to me. Don't get killed for it."],
		"tag_maybe": ["Understood. Nobody can order you to.", "Fair. If you come across {him}, you know where I am."],
		"tag_where": ["{where} If {he}'s not there, it moved {him}. Follow the blood.", "{where} That's all I have."],
		"tag_back": ["{dead}. That's the tag. I'll make sure it gets home. This is for you, and it isn't enough.", "You got it. You didn't have to do that. The whole ship will know {he} didn't just disappear. Take these."],
		"ammo": ["That fits. Good find.", "I'll take it. That's one more mag than I had."],
		"together": ["{me}. After last time, you get a straight answer from me. What do you need?", "You kept your head back there. Go ahead."],
		"fought": ["We had contact. Make it short.", "It was here. Stay off the halls for a while. What do you need?"],
		"hurt": ["You're bleeding. It smells that. What happened?", "You're hit. Sit down before you fall down."],
		"grief": ["We lost {dead}. We're still working. What do you need?", "{dead}'s gone. Go ahead, I'm listening."],
		"night": ["You should be asleep. Everything's louder at night.", "It's the middle of the night. This had better be good."],
	},
	"police": {
		"tag_ask": ["{dead}'s dead. {where} I had to run. {He} still has {his} dog tag on. If you find {him}, bring it to me. Please.", "We lost {dead}. {where} I had to leave {him} there. If you get to {him}, bring me {his} dog tag."],
		"tag_yes": ["Thank you. If there's a trail of blood, that's where it took {him}. Don't go in blind.", "I mean it, be careful. No tag is worth another body."],
		"tag_maybe": ["Yeah. I get it. I wouldn't either.", "That's okay. Just keep your eyes open."],
		"tag_where": ["{where} If {he}'s not there, look for blood. It drags them.", "{where} I don't know more than that."],
		"tag_back": ["That's {dead}'s. You really found it. {His} family gets this from my hand. Here. Take this, I don't want to hear no.", "You brought {him} back. The part we can carry, anyway. Thank you. This is yours."],
		"ammo": ["You sure? Thank you. I was counting them in my head.", "That helps. More than you know."],
		"together": ["There's my backup. What do you need?", "You and me against that thing. Go ahead, ask."],
		"fought": ["We just got hit. Give me a second. Okay. What is it?", "It was right here. Stay close to the light."],
		"hurt": ["Whoa. You're bleeding. Who did that?", "You're hurt. Get that wrapped, it can smell it."],
		"grief": ["{dead}'s gone. I keep turning around to tell {him} something. What do you need?", "We're one short. Go ahead."],
		"night": ["Can't sleep either? What's going on?", "It's the middle of the night. Get off the halls."],
	},
}
const FRESH_ANSWERS := {
	"tag_yes": "I'll bring it to you.", "tag_maybe": "I can't promise that.", "tag_where": "Where did {dead} die?",
	"give": "I have {dead}'s dog tag.", "ammo": "I found ammunition for you.", "fought": "What happened in that fight?", "left": "How much ammunition do you have?",
}
const NIGHT := [0.5, 4.5]
## Below this much health it shows.
const BLEEDS := 0.6
const GREETS_AGAIN := 3.0


# --- calls -----------------------------------------------------------------------------------------------------------------------

static func voice(one: Soldier) -> String:
	return one.faction if VOICES.has(one.faction) else ""


static func call_of(team: Teamwork, one: Soldier, kind: String, about: Soldier = null) -> String:
	var own: Dictionary = VOICES.get(voice(one), PLAIN)
	var line: String = team._pick(own.get(kind, PLAIN.get(kind, ["Watch out!"])))
	if kind == "low" and "Ten" in line: # only when it is true
		line = "%s rounds!" % number(one.kit.rounds).capitalize() if one.kit.rounds > 0 else "Running low!"
	return fill(line, {name = short(about) if about else ""})


## How they call each other.
static func short(one: Soldier) -> String:
	if voice(one) == "":
		return one.spoken_name()
	return "Doc" if one.look == "james" and one is not Folk else one.surname()


static func number(n: int) -> String:
	const WORDS := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]
	return WORDS[n] if n >= 0 and n < WORDS.size() else str(n)


static func fill(line: String, with: Dictionary) -> String:
	return line.format(with)


static func person(called: String, she: bool) -> Dictionary:
	var he := "she" if she else "he"
	var him := "her" if she else "him"
	var his := "her" if she else "his"
	return {dead = called, he = he, him = him, his = his, He = he.capitalize(), His = his.capitalize()}


static func of_dead(about: Dictionary) -> Dictionary:
	return person((about.called as String).get_slice(" ", (about.called as String).get_slice_count(" ") - 1), about.she)


# --- numbers ---------------------------------------------------------------------------------------------------------------------------

## "Two mags, one flash", exactly what he has.
static func left(one: Soldier) -> String:
	var many: int = one.kit.get("magazines", 0)
	var parts := PackedStringArray()
	if voice(one) == "military":
		parts.append("%s mag%s" % [number(many), "" if many == 1 else "s"])
	else:
		parts.append("%s reload%s" % [number(many), "" if many == 1 else "s"])
	if many == 0:
		parts[0] = "%s round%s" % [number(one.kit.rounds), "" if one.kit.rounds == 1 else "s"]
	if one.full.get("flashbangs", 0) > 0 or one.kit.get("flashbangs", 0) > 0:
		parts.append("%s flash" % number(one.kit.get("flashbangs", 0)))
	return ", ".join(parts)


static func _first_up(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


static func counts(team: Teamwork, here: Array) -> Array:
	var lines := [[here[0], team._pick(ASKS_COUNT[voice(here[0])])]]
	for one: Soldier in here.slice(1, 3):
		lines.append([one, _first_up(left(one)) + "."])
	lines.append([here[0], _first_up(left(here[0])) + (". " if here[0].kit.magazines > 1 else ". That won't be enough twice.")])
	lines[-1][1] = lines[-1][1].strip_edges()
	return lines


## `one` gives, `to` asks and thanks.
static func shares(team: Teamwork, one: Soldier, to: Soldier, what: String) -> Array:
	var words: Array = SHARES[voice(one)][what]
	var had: int = to.memory.get("had", 0)
	var n := "%s mag%s" % [number(had), "" if had == 1 else "s"] if voice(one) == "military" else number(had)
	var asks: String = team._pick(words[0])
	n = n if had else "zero"
	return [[to, fill(asks, {n = n if not asks.contains(". {n}") else _first_up(n)})], [one, team._pick(words[1])], [to, team._pick(words[2])]]


# --- afterwards ----------------------------------------------------------------------------------------------------------------------------

static func survived(team: Teamwork, here: Array, meet: Dictionary) -> Array:
	var one: Soldier = here[0]
	var other: Soldier = here[1]
	for pair: Array in [[here[0], here[1]], [here[1], here[0]]]: # the other one speaks of what happened to somebody
		if pair[1].memory.fight.held or pair[1].memory.fight.hurt and not other.memory.fight.held:
			one = pair[0]
			other = pair[1]
	var about := {"held": other.memory.fight.held, "hurt": other.memory.fight.hurt, "lost": not meet.lost.is_empty(), "drove_off": meet.drove_off, "": true}
	var with := {name = short(other)}
	if meet.lost:
		with.merge(_dead_of(team, meet.lost[0]))
		if voice(one) == "":
			about["lost"] = one.mind.found.has("body folk:" + meet.lost[0]) or here.any(func(it: Soldier) -> bool: return it.place == meet.place)
	for kind: Array in SURVIVED[voice(one)]:
		if about.get(kind[0], false):
			return [[one, fill(team._pick(kind[1]), with)], [other, fill(team._pick(kind[2]), with)]]
	return []


static func _dead_of(team: Teamwork, id: String) -> Dictionary:
	if team.tags.has(id):
		return of_dead(team.tags[id])
	var one := team._game.alife.person(id)
	return person(one.spoken_name(), one.data.woman) if one else person("one of us", false)


static func reports(team: Teamwork, one: Soldier, to: Soldier) -> Array:
	var lines: Array = REPORTS[Soldier.wears(one.look)]
	var names := "%s, %s." % [Squad.short_name(to), one.surname()]
	var state := "Took a hit. I can still walk." if one.memory.fight.hurt else "Negative. I'm good."
	return [[one.look, fill((team._pick(lines[0]) as String).replace("Doc, Wells.", names).replace("Wells, Rynn.", names), {left = _first_up(left(one))})], [to.look, (team._pick(lines[1]) as String).replace("Wells", one.surname())], [one.look, state]]


static func to_me(team: Teamwork, one: Soldier) -> String:
	var fight: Dictionary = one.memory.fight
	var all: Dictionary = TO_ME[voice(one)]
	var kind := "lost" if fight.lost and all.has("lost") and not team.duty.has_told(one, fight.lost[0]) and KnownDeaths.is_its(one.mind.deaths.of(fight.lost[0])) else ("drove_off" if fight.drove_off and all.has("drove_off") else "")
	return fill(team._pick(all[kind]), {me = Manifest.HOME}.merged(_dead_of(team, fight.lost[0]) if fight.lost else {}))


# --- a tag ------------------------------------------------------------------------------------------------------------------------------------

static func title_of(about: Dictionary) -> String:
	return "%s's dog tag" % of_dead(about).dead


static func where(game: Game, about: Dictionary) -> String:
	return "It happened %s." % spot(game, about.place)


static func spot(game: Game, place: String) -> String:
	var short_name := Building.short(place)
	if place == Squad.ROOF:
		return "on the roof"
	if Building.ROOMS.has(short_name):
		return "in %s" % Building.ROOMS[short_name][0]
	var number_of := game.building.floor_of(place)
	var side := short_name.get_slice("_", 2) if short_name.begins_with("hall_") else ""
	if short_name.begins_with("stairs"):
		return "on the stairs, floor %d" % number_of
	return "on floor %d%s" % [number_of, ", in the %s hall" % side if side else ""]


static func calls_me(team: Teamwork, one: Soldier) -> String:
	return fill(team._pick(CALLS_ME.get(one.faction, CALLS_ME.police)), {me = Manifest.HOME}.merged(of_dead(team.tags[team.missing(one)])))


static func takes(team: Teamwork, one: Soldier, about: Dictionary) -> String:
	return fill(team._pick(TAKES.get(one.faction, TAKES.police)), of_dead(about))


## The whole news of it, once for each of them, see TagDuty.
static func tells(team: Teamwork, one: Soldier, id: String) -> String:
	var about: Dictionary = team.tags[id]
	var words: Dictionary = TELLS.get(one.faction, TELLS.police)
	var with := of_dead(about).merged({called = about.called, where = BoardTalk.where(team._game, about.place), when = BoardTalk.when(team._game.board, about.at)})
	with.gets = fill(GETS[has_it(one, about)], with)
	var line := fill(team._pick(words.get(one.mind.trauma.of_dead(id).get("what", ""), words.told)), with)
	if one is not Folk: # "Dead. On floor 24."
		line = line.replace(". " + with.where, ". " + _first_up(with.where))
	return line + (" " + DeathTalk.short(team._game, one, one.mind.deaths.of(id))).rstrip(" ")


static func has_it(one: Soldier, about: Dictionary) -> bool:
	return about.get("taken_by", "") == one.id_of()


# --- talking to me -------------------------------------------------------------------------------------------------------------------------------

## A copy of the tree with what there is to say right now. My answers come first, and only while they make sense.
static func add_to(team: Teamwork, one: Soldier, tree: Dictionary) -> Dictionary:
	var words: Dictionary = TALK.get(one.faction, TALK.police)
	var hub: String = "again" if tree.nodes.has("again") else ("hello" if tree.nodes.has("hello") else tree.nodes.keys()[0])
	var id := team.missing(one)
	var dead := id if id else team.duty.news_of(one)
	var with := {me = Manifest.HOME}
	with.merge(of_dead(team.tags[dead]).merged({where = where(team._game, team.tags[dead])}) if dead else {})
	var mine := []
	var tag := team.carried(one.faction)
	if tag:
		mine.append({say = fill(FRESH_ANSWERS.give, of_dead(team.tags[tag.room.get_slice("/", 0)])), "do" = "give_tag", "if" = "has_tag_for_me"})
	elif id:
		mine.append({say = fill(FRESH_ANSWERS.tag_where, with), to = "tag_where"})
	if team.wants_ammo(one):
		mine.append({say = FRESH_ANSWERS.ammo, "do" = "take_ammo", "if" = "needs_ammo"})
	var fight: Dictionary = one.memory.get("fight", {})
	var fresh: bool = fight and team._game.traces.now() - fight.at < Teamwork.FRESH
	if fresh:
		mine.append({say = FRESH_ANSWERS.fought, to = "fight_told"})
	if fresh or Teamwork.gun_of(one) != "" and one.kit.get("magazines", 0) <= 1: # they don't bring it up themselves
		mine.append({say = FRESH_ANSWERS.left, to = "ammo_left"})
	var greeting := _greeting(team, one, dead if tag == null else "", fresh)
	if mine.is_empty() and greeting == "":
		return tree
	var all := {start = tree.start, nodes = tree.nodes.duplicate()}
	var answers: Array = mine + tree.nodes[hub].get("answers", [])
	for node: String in all.nodes:
		var had: Array = all.nodes[node].get("answers", [])
		if had and had[-1] == answers[-1]: # wherever everything can be asked
			all.nodes[node] = all.nodes[node].merged({answers = mine + had}, true)
	for node: String in words:
		if node != "tag_back" and (id or not node.begins_with("tag")) and (dead or node != "grief"):
			all.nodes[node] = {says = _filled(words[node], with), answers = answers}
	if tag:
		all.nodes["tag_back"] = {says = _filled(words.tag_back, of_dead(team.tags[tag.room.get_slice("/", 0)])), answers = answers}
	if fresh:
		all.nodes["fight_told"] = {says = told(team, one, fight), answers = answers}
	all.nodes["ammo_left"] = {says = "%s." % _first_up(left(one)), answers = answers}
	if greeting:
		if greeting == "tag_ask":
			all.nodes.tag_ask.answers = [{say = FRESH_ANSWERS.tag_yes, "do" = "accept_tag"}, {say = FRESH_ANSWERS.tag_maybe, to = "tag_maybe"}]
			team.tags[id].asked = true
		if greeting in ["tag_ask", "grief"]: # that was the news as well
			team.duty.told(one, dead)
		one.memory["greeted_" + greeting] = team._game.traces.now()
		all.start = greeting
	return all


static func _filled(lines: Array, with: Dictionary) -> Array:
	return lines.map(func(line: String) -> String: return fill(line, with))


## What is on their mind when I come up to them, or "" for the usual words. Everything only once in a while.
static func _greeting(team: Teamwork, one: Soldier, id: String, fresh: bool) -> String:
	var game := team._game
	if id and id == team.duty.asks_for(one):
		return "tag_ask"
	if not one.memory.met:
		return ""
	var fight: Dictionary = one.memory.get("fight", {})
	var fits := {
		"hurt": game.needs.levels.health < BLEEDS, "together": fresh and fight.me, "fought": fresh and game.traces.now() - fight.at < 1.0,
		"grief": id != "" and team.duty.may_tell(one, id) and not game.alife.greetings.reason_of(one) == "death", "night": Person.is_in(NIGHT, game.clock.hour),
	}
	for kind: String in fits:
		if fits[kind] and game.traces.now() - one.memory.get("greeted_" + kind, -INF) > GREETS_AGAIN:
			return kind
	return ""


## What happened, as it was.
static func told(team: Teamwork, one: Soldier, fight: Dictionary) -> String:
	var hours: float = team._game.traces.now() - fight.at
	var foe := "One of its converts came at us" if fight.foe != Mind.IT else "It came at us"
	var parts := PackedStringArray(["%s %s, %s." % [foe, spot(team._game, fight.place), "just now" if hours < 0.5 else ("an hour ago" if hours < 1.5 else "%s hours ago" % number(roundi(hours)))]])
	if fight.drove_off:
		parts.append("We drove it off." if fight.foe == Mind.IT else "It's dead.")
	else:
		parts.append("It got away.")
	if fight.lost and one.mind.deaths.of(fight.lost[0]) and not KnownDeaths.is_its(one.mind.deaths.of(fight.lost[0])):
		parts.append(DeathTalk.tells(team._game, one, one.mind.deaths.of(fight.lost[0]), false))
	elif fight.lost:
		parts.append("It killed %s." % _dead_of(team, fight.lost[0]).dead)
	elif fight.held:
		parts.append("It had its hands on me. I got lucky.")
	elif fight.hurt:
		parts.append("I took a hit.")
	else:
		parts.append("Nobody's hurt that I can see.")
	return " ".join(parts)
