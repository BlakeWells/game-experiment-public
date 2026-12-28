class_name ServiceTalk
extends RefCounted
## What people who live here and people in uniform say to each other while nothing else happens: in a hall, in the camp of the
## soldiers, at the checkpoint of the police. The survivor may overhear it. Social decides when two of them talk and in what
## mood (`kind`); whatever is said during an arrest, a blood test or a job is written where that happens.
##
## An entry is [kind, conditions, lines]. A line begins with who says it: "c" lives here, "s" is in uniform. All conditions
## have to hold, see `holds`, because what they say has to be true. The more of them one has, the more likely it is taken.
## In {}: see `words`. Soldiers get to the point and never tell the story of their life.

const MILITARY := [
	# somebody they meet in a hall
	["chat", "stranger", ["c Are you taking people out?", "s Bring your ID and keep your mask on. We test you first.", "c And then?", "s Then you wait for the result. Four hours."]],
	["chat", "stranger", ["s You shouldn't be out here.", "c I live here.", "s Then go home and lock the door."]],
	["chat", "stranger", ["c Is it over? Is that why you're here?", "s No. Stay inside."]],
	["chat", "stranger", ["c Nobody told us you were coming.", "s Nobody knew who was left. Do you have ID on you?", "c At home.", "s Get it. You'll need it."]],
	["chat", "stranger", ["s How many people on your floor?", "c Alive? I hear doors at night. Two, maybe three.", "s Don't knock on them. We'll do it."]],
	["chat", "stranger hungry", ["c Do you have anything to eat? Anything?", "s Medic hands out rations at the camp. After the test.", "c After the test. Of course."]],
	["chat", "stranger thirsty", ["c My tap is dry. How long can I last?", "s Three days. Check the toilet tank. That water's clean.", "c You're serious.", "s Very."]],
	["chat", "stranger home", ["c I've got the couch against the door.", "s Good. Do you have a vent in there?", "c In the bathroom.", "s Then the couch goes there."]],
	["chat", "dark", ["c Can you do anything about the lights?", "s Needs a spark plug for the generator. If you find one, bring it."]],
	["chat", "stranger alone", ["s Are you by yourself?", "c Since the second day.", "s Come to the camp when we call. Don't do this alone."]],
	["chat", "stranger group", ["s Is that person with you?", "c We stay together.", "s You both get tested. No exceptions."]],
	["chat", "stranger night", ["s Why are you out at this hour?", "c I can't sleep.", "s Nobody can. Do it behind a locked door."]],
	["chat", "knows_it", ["c I know where it was. I can show you.", "s Tell me. Don't show me."]],
	["chat", "saw_it", ["c I saw it. It's taller than the doors.", "s What did it do when you had a light on it?", "c I didn't have a light.", "s Get one."]],
	["chat", "saw_it", ["c You shoot it and it just goes away?", "s For a while.", "c And then?", "s Then we reload."]],
	["chat", "wounded", ["s You're bleeding.", "c It's nothing.", "s It smells that. Get it wrapped, now."]],
	["chat", "works stranger", ["s What did you do before this?", "c {Work}.", "s All right. Tell the medic when they check you in."]],
	["chat", "", ["c Can you tell me what's going on out there?", "s The city's gone dark. The ship's still running. That's what matters."]],
	["chat", "looks_for_vance", ["s We're looking for a Garret Vance. Apartment 2202. Do you know him?", "c The rich one? What about the rest of us?", "s You're on the list too. He's just higher up on it."]],
	["chat", "", ["c Where does the ship go after this?", "s Nowhere. It's anchored in the bay. You'll see it from the air."]],
	["chat", "", ["c How do I know it's you at the door?", "s Name, branch, hour. If one is missing, don't open."]],
	["chat", "", ["c What do I do if I hear it in the wall?", "s Stop moving. Stop talking. Wait until it's gone, then wait again."]],
	["chat", "lost_one", ["c There were more of you.", "s There were.", "c I'm sorry.", "s Keep your voice down."]],
	["chat", "helicopter", ["c I heard the helicopter. Is it still up there?", "s It's on the roof. It doesn't wait forever."]],
	# those who are with them
	["chat", "rescued waiting", ["c How long until you know?", "s {Hours}.", "c And if it's bad?", "s Let's wait for the result."]],
	["chat", "rescued waiting", ["c I feel fine. Doesn't that count?", "s They all feel fine. Sit down."]],
	["chat", "rescued in_line", ["c Does the needle hurt?", "s Less than everything else in this building."]],
	["chat", "rescued in_line", ["c Can't you test all of us at once?", "s One kit. One at a time. Stay in line."]],
	["chat", "rescued clean", ["c Clean. I'm really clean?", "s You're clean. Pack light and stay close.", "c I don't have anything to pack.", "s Even better."]],
	["chat", "rescued clean", ["c I've never been in a helicopter.", "s Head down, belt on, don't touch anything.", "c And if I get sick?", "s Aim out the door."]],
	["chat", "rescued", ["c What's it like on the ship?", "s Crowded. Warm. The doors lock."]],
	["chat", "rescued", ["c Do they have showers?", "s You'll get one before they let you in. Everybody does."]],
	["chat", "rescued", ["s Stay where I can see you.", "c I only wanted to stretch my legs.", "s Stretch them here."]],
	["chat", "rescued", ["c Do you want me to keep watch? I can keep watch.", "s You can sleep. We've got it."]],
	["chat", "rescued hungry", ["c Is there another ration?", "s One a day. We don't know how long this takes."]],
	["chat", "rescued night", ["s Get some sleep, {name}.", "c You first.", "s Doesn't work that way."]],
	["chat", "rescued lost_one", ["c I heard what happened to {dead}.", "s Then you know why we stay together."]],
	["chat", "rescued works", ["c I was {work}. If you need somebody who can do something.", "s I'll let the medic know. Thanks."]],
	# Rynn, Wells and Reyes
	["chat", "james", ["s Any cuts? Bites? Anybody grab you?", "c No. No, nobody.", "s Tell me if that changes. Me first, before anybody else."]],
	["chat", "james", ["s When did you last drink something?", "c This morning.", "s Drink now. I don't want to carry you."]],
	["chat", "james shaken", ["s Look at me. Breathe in. Slower.", "c I can't get it out of my head.", "s You don't have to. Just breathe."]],
	["chat", "conner", ["c You look young for this.", "s I'm old enough to kick that door in."]],
	["chat", "conner", ["c Aren't you scared?", "s I'm busy."]],
	["chat", "conner", ["s Walk behind me, not next to me.", "c Why?", "s Because I shoot forward."]],
	["chat", "pilot rescued", ["c You fly that thing?", "s When everybody is on board. Not before, not after."]],
	["chat", "pilot", ["c Can't you just take us now?", "s I need fuel, a clear roof, and a clean test. In that order."]],
	# what weighs on them
	["deep", "dead", ["c There are bodies up here. Somebody should do something.", "s We will. The living come first."]],
	["deep", "dead", ["c I knew one of them.", "s Remember the name. Somebody will ask you."]],
	["deep", "shaken", ["c I keep hearing it. Even now.", "s If I don't hear it, it isn't here. I'll tell you when."]],
	["deep", "", ["c My family is in Queens. Did anybody get out of Queens?", "s Some. There are lists on the ship. I'd start there."]],
	["deep", "", ["c Do you think it ever ends?", "s Today ends. Start with that."]],
	["deep", "", ["c How many people did you get out so far?", "s Not enough. That's why we're here."]],
	["deep", "rescued", ["c Why did you come back for us?", "s It's the job.", "c That's not a reason.", "s It is for me."]],
	["deep", "lost_one", ["c Did {dead} have family?", "s They'll hear it from us. Not from you."]],
	["deep", "stranger home", ["c I don't want to leave. My whole life is in that apartment.", "s Take a photo off the wall. Leave the rest."]],
	# good and bad blood
	["kind", "", ["c Thank you for coming. I mean it.", "s Appreciate it. Now get inside."]],
	["kind", "", ["c I had given up on anybody coming.", "s Don't do that again."]],
	["kind", "rescued", ["c I slept. First time in a week.", "s Good. Do it again tonight."]],
	["kind", "rescued", ["c If you want my share, take it. You're the ones doing the walking.", "s Eat it yourself. That's an order."]],
	["slight", "", ["c You took your time.", "s We're here now."]],
	["slight", "", ["c You make more noise than that thing does.", "s Then stay away from us."]],
	["slight", "rescued", ["c Other people get to go home.", "s Nobody's going home. Sit down."]],
	["insult", "", ["c You let the whole city die.", "s Step back.", "c You did!", "s I won't say it twice."]],
	["insult", "", ["c You're only here for yourselves.", "s Go cool down. That's an order."]],
]

const POLICE := [
	# in the hall, and new at the checkpoint
	["chat", "stranger", ["c Real police?", "s Real police. Keep your hands where I can see them and we're good."]],
	["chat", "stranger", ["c Is 911 still a thing?", "s You're looking at it."]],
	["chat", "stranger", ["s What floor are you on?", "c Why?", "s So I know where to look if you stop showing up."]],
	["chat", "stranger", ["c Are there more of you?", "s In this building? No. This is it."]],
	["chat", "stranger", ["s Got ID on you?", "c Yes. Somewhere.", "s Find it. Carry it. The Navy asks too."]],
	["chat", "stranger home", ["s Does your door still lock?", "c The top one does.", "s Use it. And don't open for a voice."]],
	["chat", "stranger alone", ["s Anybody checking on you?", "c There's nobody left to do that.", "s There is now."]],
	["chat", "stranger night", ["s Little late for a walk.", "c I needed water.", "s Next time wait for daylight."]],
	["chat", "knows_it", ["c It was close. I can still feel it in my teeth.", "s Which way did it go?", "c I didn't look.", "s Next time, look. Then run."]],
	["chat", "saw_it", ["c You won't believe what I saw.", "s Try me. I've had a week."]],
	["chat", "wounded", ["s That needs a bandage.", "c I don't have one.", "s Press on it. Hard. Don't let go."]],
	["chat", "dark", ["c How do you work in this dark?", "s Slowly."]],
	["chat", "looks_for_vance", ["s Have you seen Garret Vance? Apartment 2202.", "c The security company man? He never said hello.", "s He's the CFO. City Hall called about him twice."]],
	["chat", "", ["c When does somebody relieve you?", "s Day before yesterday, I think."]],
	["chat", "", ["c Did you try the radio?", "s Every hour. It's a nice radio. Nobody's on it."]],
	["chat", "", ["c So what's the plan?", "s Stay loud enough for people, quiet enough for that thing."]],
	["chat", "", ["c What happened to the other cops?", "s They got sent to the bridges."]],
	["chat", "cut_off", ["c How do you get off this floor?", "s Same way we closed it. One couch at a time."]],
	["chat", "cut_off", ["c Who put all that furniture on the stairs?", "s We did. Best idea we had. Then we needed the stairs."]],
	["chat", "engine_down", ["c Is the power coming back?", "s Find me a spark plug and I'll say yes."]],
	["chat", "engine_runs guest", ["c You got the lights on.", "s Enjoy it. Every hour of it is noise."]],
	["chat", "no_flare", ["c What are you looking for all the time?", "s A signal flare. One flare on that roof, and somebody lands here."]],
	["chat", "lost_one", ["c Weren't there three of you?", "s Yeah.", "c I'm sorry. I didn't think.", "s It's all right. Eat something."]],
	# those who stay with them
	["chat", "guest", ["c Can I do something? I can't just sit here.", "s Sweep. Sort the food. Stay off the stairs."]],
	["chat", "guest", ["s You sleep okay?", "c On a bench? Best night in a week."]],
	["chat", "guest", ["c Is this the safest place in the building?", "s It's the only one with somebody awake all night."]],
	["chat", "guest", ["s Shoes on when you sleep.", "c Why?", "s You'll see why if you ever need them."]],
	["chat", "guest", ["c What do I do if it gets in?", "s Behind the desk, head down. Leave the rest to us."]],
	["chat", "guest hungry", ["c When do we eat?", "s When everybody's back. We eat together here."]],
	["chat", "guest works", ["s So what did you do, before?", "c {Work}.", "s Huh. We could've used you on Monday."]],
	["chat", "guest night", ["c Do you ever sleep?", "s In shifts. You go ahead."]],
	["chat", "guest group", ["s You two know each other from before?", "c From this week. That's long enough."]],
	["chat", "full", ["c It's getting tight in here.", "s I know. Breathe in."]],
	["chat", "full", ["c That's {guests} of us now. How long does the food last?", "s Shorter than it did yesterday. Let me worry about it."]],
	["chat", "full", ["c Somebody took my spot.", "s There are no spots. There's floor, and there's more floor."]],
	["chat", "full", ["c Are you going to throw somebody out?", "s Nobody goes out. But nobody else comes in for a while."]],
	["chat", "helps", ["c Tell me again what I'm looking for.", "s Food, water, spark plugs. In and out. No heroes."]],
	["chat", "helps", ["s You don't have to do this, you know.", "c You feed me. I can carry a bag."]],
	["chat", "helps", ["c What if I find nothing?", "s Then you come back with nothing. Coming back is the job."]],
	# what they did to each other
	["chat", "cuffed", ["c My wrists still hurt.", "s I had to be sure.", "c And now?", "s Now I'm sure."]],
	["chat", "cuffed", ["c Do you put everybody in handcuffs?", "s This week? Yes."]],
	["slight", "cuffed", ["c You could at least say sorry for the cuffs.", "s I could."]],
	["deep", "cuffed", ["c I thought you were going to shoot me.", "s I thought about it. You talk like a person. That helped."]],
	["chat", "robbed", ["c That was my food you took.", "s I know what it was."]],
	["slight", "robbed", ["c Do you still get to wear that badge?", "s Keep walking."]],
	["insult", "robbed", ["c You're thieves with a uniform.", "s Say it louder. See who comes."]],
	["deep", "robbed", ["c You robbed me. I called you for help and you robbed me.", "s We were out of everything. I'm not proud of it."]],
	# Delgado, Boyd and Kowalski
	["chat", "frank", ["c You're in charge?", "s Me? No. I'm only a trooper."]],
	["chat", "frank", ["c How old are you?", "s Old enough for the uniform. Barely."]],
	["chat", "frank guest", ["s House rules. No fires, no yelling, nobody goes out alone.", "c And who checks?", "s Me, I guess."]],
	["chat", "marcus", ["c You don't say much.", "s I don't want to say something stupid."]],
	["chat", "marcus", ["c Did you really kick in every door on this floor?", "s Not the ones that were open."]],
	["chat", "nina guest", ["s Did you eat?", "c I'm fine.", "s That's not what I asked."]],
	["chat", "nina", ["c You sound tired.", "s I've had the same shift since Tuesday."]],
	# what weighs on them
	["deep", "dead", ["c There's somebody lying up there. Just lying there.", "s Tell me where. I'll write it down. Somebody should."]],
	["deep", "shaken", ["c My hands won't stop.", "s Hold this flashlight. Now they have something to do."]],
	["deep", "", ["c Do you have people out there?", "s Everybody does. Ask me when this is over."]],
	["deep", "", ["c Why did you stay?", "s Nobody came to pick us up.", "c No, really.", "s You were still up there. All of you."]],
	["deep", "guest", ["c I keep thinking I should have knocked on more doors.", "s Me too. We'll knock on the next one."]],
	["deep", "lost_one", ["c I didn't even know the name.", "s {Dead}. Now you do."]],
	["deep", "home stranger", ["c I heard my neighbor through the wall. I turned the TV up. There wasn't even a picture.", "s You're alive to feel bad about it. Do better with the next one."]],
	# good and bad blood
	["kind", "", ["c I never said thank you to a cop before.", "s First time for everything. You're welcome."]],
	["kind", "guest", ["c I'd be dead without this place.", "s Then it was worth moving all that furniture."]],
	["kind", "guest", ["c Sit down for a minute. I'll watch the door.", "s Five minutes. Wake me if it so much as creaks."]],
	["slight", "", ["c Did you come to write me a ticket?", "s Funny. Go home."]],
	["slight", "", ["c Where were you a week ago?", "s Here. Where were you?"]],
	["slight", "guest", ["c The coffee is terrible.", "s There is no coffee.", "c Then what did I drink?"]],
	["insult", "", ["c You people are useless.", "s Then you won't mind standing over there."]],
	["insult", "", ["c Take off the helmet and you're as scared as I am.", "s That's why I keep it on."]],
]

## An officer and a soldier. "c" is the officer.
const COLLEAGUES := [
	["chat", "", ["c How's your ammo?", "s Counting it. Yours?", "c Same."]],
	["chat", "", ["c Your people have a bed for us on that ship?", "s Same as everybody. Test, wait, bed."]],
	["chat", "", ["s What works for you?", "c Shotgun and a bright light. In that order.", "s Same here. Light first."]],
	["chat", "", ["s You held this floor with three people?", "c We held a hallway. The floor holds itself."]],
	["chat", "", ["c Anything we should know?", "s It goes for whoever is alone. Stay in pairs."]],
	["chat", "lost_one", ["s Sorry about {dead}.", "c Yeah. Sorry about all of it."]],
	["deep", "", ["c What's it like at the bridges?", "s Don't ask me that.", "c Okay."]],
	["kind", "", ["c Good to hear another radio.", "s Likewise, officer."]],
]

## What they answer to somebody who tells them about the monster, about other people, and what somebody else has done.
const HEARS := {
	"military": {"it": ["Copy. Which way did it go?", "Copy. Stay off that floor.", "Understood. Get inside, we'll look."], "people": ["Copy. We'll check on them.", "Did they look sick?"], "good": ["Good to know."], "bad": ["Copy. We'll keep an eye on that.", "Understood."]},
	"police": {"it": ["Okay. Stay here. Which way?", "Thanks. Now stay away from there.", "Got it. Don't go back that way."], "people": ["Were they hurt?", "I'll go by and check."], "good": ["Good. We need more of those."], "bad": ["Okay. I'll have a word with them.", "Noted. Stay clear of them."]},
}

## The last ones that were heard, so that none comes again soon.
const REMEMBERS := 45
## So much more likely with each condition.
const FITS := 1.5
## From so many guests on it is crowded.
const FULL := 4
const REMEMBERS_CUFFS := 48.0
## Hours of the night.
const NIGHT := Vector2(22.0, 6.0)

static var _told: Array[String] = []


# --- who ------------------------------------------------------------------------------------------------------------------

## "military", "police", or "" for everybody else.
static func side_of(one: Person) -> String:
	if one is Officer:
		return "police"
	return "military" if one is Soldier and one is not Folk else ""


## [who lives here, who is in uniform], or [] when this is no such talk. Between two in uniform the officer comes first.
static func pair_of(one: Soldier, other: Soldier) -> Array:
	var sides := [side_of(one), side_of(other)]
	if sides[0] == sides[1]:
		return []
	if sides[1] == "" or sides[0] == "military" :
		return [other, one]
	return [one, other]


# --- what -----------------------------------------------------------------------------------------------------------------

## Lines for Speech.exchange, or [] when nothing fits.
static func between(game: Game, one: Soldier, other: Soldier, kind: String) -> Array:
	var two := pair_of(one, other)
	if two.is_empty():
		return []
	var talk := pick(game, two[0], two[1], kind)
	for other_kind: String in ["chat", "deep", "kind"]:
		if talk.is_empty():
			talk = pick(game, two[0], two[1], other_kind)
	if talk.is_empty(): # all of it was said, so what is longest ago
		var fits := fitting(game, two[0], two[1], "chat")
		fits.sort_custom(func(a: Array, b: Array) -> bool: return _told.find(a[2][0]) < _told.find(b[2][0]))
		talk = fits[0] if fits else []
	if talk.is_empty():
		return []
	_told.erase(talk[2][0])
	_told.append(talk[2][0])
	if _told.size() > REMEMBERS:
		_told.pop_front()
	return lines_of(game, two[0], two[1], talk)


static func all_for(who: Soldier, uniform: Soldier) -> Array:
	return COLLEAGUES if side_of(who) != "" else (POLICE if side_of(uniform) == "police" else MILITARY + LossTalk.WITH_PEOPLE)


static func pick(game: Game, who: Soldier, uniform: Soldier, kind: String) -> Array:
	var fits := fitting(game, who, uniform, kind).filter(func(talk: Array) -> bool: return not talk[2][0] in _told)
	var worth := fits.map(func(talk: Array) -> float: return 1.0 + FITS * talk[1].split(" ", false).size())
	var dice: float = randf() * worth.reduce(func(sum: float, by: float) -> float: return sum + by, 0.0)
	for i in fits.size():
		dice -= worth[i]
		if dice <= 0.0:
			return fits[i]
	return fits[-1] if fits else []


static func fitting(game: Game, who: Soldier, uniform: Soldier, kind: String) -> Array:
	return all_for(who, uniform).filter(func(talk: Array) -> bool:
		return talk[0] == kind and Array(talk[1].split(" ", false)).all(func(what: String) -> bool: return holds(game, who, uniform, what)))


static func lines_of(game: Game, who: Soldier, uniform: Soldier, talk: Array) -> Array:
	var with := words(game, who, uniform)
	return talk[2].map(func(line: String) -> Array: return [who if line.begins_with("c ") else uniform, line.substr(2).format(with)])


static func words(game: Game, who: Soldier, uniform: Soldier) -> Dictionary:
	var dead := _dead(game, uniform if side_of(who) == "" else who)
	var work := SocialTalk._job(who) if who is Folk else ""
	var with_article := ("an " if work.left(1) in ["a", "e", "i", "o", "u"] else "a ") + work
	var left: float = game.squad.rescue.with.get(who.id_of(), {}).get("result_at", 0.0) - game.traces.now()
	return {name = who.spoken_name(), work = with_article, Work = with_article.left(1).to_upper() + with_article.substr(1), dead = dead, Dead = dead, left = LossTalk.fill(game.squad, "{hours}"), guests = ["Four", "Five", "Six", "Seven", "Eight"][clampi(guests(game) - FULL, 0, 4)].to_lower(),
		Hours = "Less than an hour" if left < 1.0 else ("About %s" % ["an hour", "two hours", "three hours", "four hours"][clampi(roundi(left) - 1, 0, 3)])}


# --- what is true ----------------------------------------------------------------------------------------------------------

static func holds(game: Game, who: Soldier, uniform: Soldier, what: String) -> bool:
	var rescue := game.squad.rescue
	var side := side_of(uniform if side_of(who) == "" else who)
	var life: Living = who.living() if who is Civilian else null
	var about: Dictionary = rescue.with.get(who.id_of(), {})
	match what:
		"stranger": return about.is_empty() and not is_guest(who)
		"rescued": return not about.is_empty()
		"waiting": return about.get("sampled", false) and about.get("result_at", 0.0) > game.traces.now()
		"in_line": return not about.get("sampled", false) and who.id_of() in game.squad.test_line.waiting()
		"clean": return about.get("clean", false)
		"guest": return is_guest(who)
		"full": return is_guest(who) and guests(game) >= FULL
		"helps": return who.memory.has("helps_police")
		"cuffed": return game.traces.now() - who.memory.get("was_cuffed", -INF) < REMEMBERS_CUFFS
		"robbed": return who.mind.opinions.all.any(func(it: Dictionary) -> bool: return it.what == "robbed" and it.how == "me" and it.who == uniform.id_of())
		"home": return life != null and life.band.home != "" and not is_guest(who)
		"alone": return who is Civilian and who.anxiety > Company.GNAWS and game.alife.band_of(who).members.size() == 1
		"group": return who is Folk and game.alife.band_of(who).members.filter(func(one: Folk) -> bool: return one != who and one.place == who.place and one.is_awake()).size() == 1
		"night": return Person.is_in([NIGHT.x, NIGHT.y], game.clock.hour)
		"knows_it": return not who.mind.senses.last_known(Mind.IT).is_empty()
		"saw_it": return who.mind.senses.last_known(Mind.IT).get("how", "") == "saw"
		"looks_for_vance": return game.alife.important.is_looking(side) and not Important.is_family(who)
		"wounded": return who.needs.is_bleeding()
		"lost_one": return _dead(game, uniform if side_of(who) == "" else who) != ""
		"lost_to_it": return KnownDeaths.is_its(uniform.mind.deaths.of(game.alife.teams.duty.last_dead(uniform)))
		"just_lost": return side == "military" and game.squad.last_man.is_on()
		"helicopter": return side == "military" and game.flight.state == Flight.State.LANDED
		"cut_off": return _duty(uniform) != null and _duty(uniform).is_cut_off()
		"engine_down": return _duty(uniform) != null and _duty(uniform).is_engine_down()
		"engine_runs": return _duty(uniform) != null and _duty(uniform).engine == "runs"
		"no_flare": return _duty(uniform) != null and _duty(uniform).total("flare") == 0
		"james", "conner", "pilot": return uniform.look == what
		"frank", "marcus", "nina": return uniform.called.to_lower().contains(what)
		"hungry", "thirsty", "dark", "works", "dead", "shaken": return SocialTalk.holds(game, who, uniform, what)
	push_error("ServiceTalk knows no condition %s" % what)
	return false


static func _duty(uniform: Soldier) -> Duty:
	return uniform.living() as Duty if uniform is Officer else null


## They stay at the checkpoint.
static func is_guest(one: Soldier) -> bool:
	return one is Civilian and one is not Officer and Custody._is_here(one)


static func guests(game: Game) -> int:
	return game.alife.alive().filter(func(one: Folk) -> bool: return is_guest(one)).size()


## The last name of somebody of theirs who is dead, as far as they know, or "".
static func _dead(game: Game, uniform: Soldier) -> String:
	var id := game.alife.teams.duty.last_dead(uniform)
	if id == "":
		return ""
	var called: String = game.alife.teams.tags[id].called
	return called.get_slice(" ", called.get_slice_count(" ") - 1)


# --- when ----------------------------------------------------------------------------------------------------------------

## People who are with the soldiers do what they are told and have no time for anything else, but they talk while they wait.
static func may_talk(game: Game, one: Soldier) -> bool:
	for more: String in ["holding", "grille_watch", "briefing"]: # their own words come first
		var at: Variant = game.alife.get(more)
		if at and (at.has_method("asks") and at.asks(one) or at.has_method("holds") and at.holds(one)):
			return false
	var rescue := game.squad.rescue
	if one is Folk and rescue.has(one):
		return rescue.keeps(one) and rescue._is_quiet() and not rescue.checks(one) and one.is_awake() and not one.is_in_fight() and not one.is_talking() and not rescue.with[one.id_of()].get("wanders", 0.0) > 0.0 and one.mind.sure_of(Mind.IT) < 0.5
	if one is Folk and game.alife.custody.has(one):
		return false
	return game.alife.social.has_time(one)


## In the middle of a search nobody starts small talk with an officer.
static func is_at_work(one: Soldier) -> bool:
	return one is Civilian and one.living() != null and not one.living().job.is_empty() and not one.living().job.get("deed", "") in ["rest", "look_around", "roam"]
