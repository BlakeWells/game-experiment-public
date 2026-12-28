class_name CivilianTalk
extends RefCounted
## What people who only want to survive say: to themselves, into empty halls, through doors, to soldiers and to me. They
## tell what they really know, where they have looked and what they are short of. Nobody comes along. See Dialogue for the trees.

## On a note for the player, for somebody they know: where they live from now on.
const GONE := ["I have moved. You find me in {room}. Knock and say who you are, or I won't open.", "This place is no good any more. I am in {room} now. Come by if you need something.", "Not here any more. {room}. Don't tell anybody who asks for me through a door."]
const GONE_IN_FEAR := ["It was in here. I can't stay. I have gone to {room}. Be quiet when you come.", "Don't go in! It knows this flat. I am in {room}. Please come alone."]
const CALLS := ["Hello? Is anybody there?", "Anybody! Please!", "I know somebody is up here! I heard you!", "I have a flat! I can share!", "Is this floor empty? Hello!", "I'm a person! Don't be scared!"]
const MUMBLES := ["Keep going. Just keep going.", "One more door. Then I sit down.", "It smells of dust. Only dust.", "Don't think about it. Walk.", "Where did I put... no. No, that was before.",
	"Quiet, feet. Be quiet.", "Somebody must have left something."]
const HUNGRY := ["A tin. One tin. That's all I ask for.", "I could eat the wallpaper.", "Bread. Real bread. Warm.", "If I sit down now I won't get up again."]
const THIRSTY := ["My tongue sticks to everything.", "Water. There must be water somewhere.", "The pipes can't all be dry."]
const SCARED := ["It isn't here. It isn't here. It isn't here.", "That was the lift. Only the lift.", "Don't look up. Don't look up at the vents."]
const ROBBERS := ["Somebody up here has food. I can smell it.", "They open the door or I open it.", "Better them than me."]
const BEGS := ["Is somebody in there? I only need something to eat.", "Please. I haven't eaten since Tuesday. Anything.", "I live on this floor. I'm not one of them. Do you have food?", "I can hear you breathing. Please. One tin."]
const THREATS := ["Stop there. Your food. All of it.", "Hands where I see them! What have you got to eat?", "I don't want to hurt you. So give me the food."]
const TO_SOLDIERS := ["You're real. Tell me you're real. Get me out of here!", "Are you Navy? Take me with you, please!", "Over here! I'm alive! I live here!", "Finally. Finally! Where is the helicopter?"]
const HUNGRY_TO_SOLDIERS := ["Do you have food? Water? Anything!", "Please. I have nothing left in there. Can you spare something?", "I'm starving up here. You have rations, right?"]
const SOLDIERS_GIVE := ["Here. Food and water. Now get inside.", "Take it. Go back in and lock the door.", "One ration. Make it last. Move."]
const FROM_SOLDIERS := ["Not now. Get inside, lock the door, wait for us.", "Get out of the hall. We'll come for you.", "Stay down and stay quiet. We'll be back."]
## They see somebody and want to talk: me, by reason, and each other.
const MEETS := ["Hey. I don't know you. Do you live here?", "Wait. Who are you? I haven't seen you before.", "Hold on. You're a person, right? Who are you?"]
const ASKS_THEM := ["Hey. Wait. Can we talk?", "You there. Are you all right? Hold on.", "Hey. Don't run. I only want to talk."]
const STOPS := ["All right. Come here.", "Yes? What is it?", "Fine. Not too loud."]
const NO_TIME := ["Not now.", "No. Leave me alone.", "I can't stop. Not out here."]
const NEVER_MIND := ["All right. Never mind.", "Fine. Go, then.", "No? All right."]
const MOURNS := ["No. No, no, no. Not you.", "I knew you. I used to say good morning to you.", "Somebody should say something. I don't know what.", "I'm so sorry. I heard it. I didn't open."]

const ASKS := [
	{"say": "Who are you?", "to": "who", "once": true},
	{"say": "How are you holding up?", "to": "how", "do": "ask_after", "if": "can_ask_after"},
	{"say": "Have you seen that thing anywhere?", "to": "news"},
	{"say": "Have you seen {lost_girl} Vance?", "to": "lost_girl", "if": "am_i_after_her"},
	{"say": "Where have you looked for food?", "to": "looked"},
	{"say": "Do you have anything to spare?", "to": "ask", "do": "share_food", "if": "has_not_shared"},
	{"say": "Here. Eat something.", "do": "take_food", "to": "thanks", "if": "player_has_food"},
	{"say": "Here is some water.", "do": "take_water", "to": "thanks", "if": "player_has_water"},
	{"say": "I'm hurt. Can you look at my wound?", "do": "looks_at_me", "to": "treats", "if": "may_look_at_me", "topic": "Ask"},
	{"say": "Do you know how to treat a wound?", "to": "medic", "once": true},
	{"say": "How do you stay alive in here?", "to": "advice", "once": true},
	{"say": "Are you alone up here?", "to": "company", "once": true},
	{"say": "Come with me.", "to": "alone", "once": true, "if": "is_no_friend"},
	{"say": "Stay out of my way.", "to": "slighted", "do": "be_slighted", "once": true},
	{"say": "Be careful.", "to": ""},
]

const FACE := {start = "hello", nodes = {
	"hello": {says = "{hello}", answers = ASKS},
	"how": {says = "{answer}"},
	"slighted": {says = ["Charming. You're the one who came to me.", "Fine. Remember that when you need something."], ends = true, answers = []},
	"who": {says = "{who}"},
	"news": {says = "{news}"},
	"lost_girl": {says = "{saw_her}"},
	"looked": {says = "{looked}"},
	"advice": {says = "{advice}"},
	"company": {says = "{company}"},
	"medic": {says = "{medic}"},
	"treats": {says = ["Sit down. Show me the wound.", "Let me see the wound. Sit down."], ends = true, answers = []},
	"treats_with_mine": {says = "I have no bandages left. Give me yours and sit down.", ends = true, answers = []},
	"treats_not": {says = "After what you did? Do it yourself."},
	"treats_later": {says = "Not now. It isn't safe here. Ask me again when it's quiet."},
	"treats_there": {says = "I have bandages at home, not on me. Ask me there."},
	"treats_nothing": {says = "I could close that wound, but I have no bandages left. Bring me one."},
	"ask": {says = "{no_food}"},
	"no_food": {says = "{no_food}"},
	"shares": {says = ["Take this. Don't tell anybody where you got it.", "Here. One. Because you asked and didn't just take it."]},
	"thanks": {says = ["You don't know what that means. Thank you.", "For me? You're sure? God. Thank you."]},
	"thanks_with": {says = "Wait. Take this for it. {gave}. I don't owe anybody."},
	"alone": {says = ["No. Two make twice the noise. I'm better off alone.", "With you? The last one who went along with somebody is lying in the hall.", "I'm not leaving my things. No."]},
}}

const ROBBER := {start = "hello", nodes = {
	"hello": {says = ["I said food. Now.", "You heard me. What's in the bag?"], answers = [
		{"say": "Here. Take it.", "do": "take_food", "to": "paid", "if": "player_has_food"},
		{"say": "I have nothing myself.", "to": "nothing", "if": "!player_has_food"},
		{"say": "No.", "do": "refuse_them", "to": "refused"},
	]},
	"paid": {says = "That's what I thought.", ends = true, answers = []},
	"thanks": {says = "That's what I thought.", ends = true, answers = []},
	"thanks_with": {says = "That's what I thought.", ends = true, answers = []},
	"nothing": {says = "Everybody says that.", ends = true, answers = []},
	"refused": {says = "Your choice.", ends = true, answers = []},
}}

## Told to go away, with words or with a weapon. What they answer is up to Threat.
const DEMANDS := [
	{"say": "Show the {weapon}.", "to": "shown", "do": "is_shown_weapon", "if": "can_be_shown"},
	{"say": "Get off this floor. And don't come back.", "to": "stays", "do": "is_told_off_floor"},
	{"say": "Get out of {area}, and stay out.", "to": "stays", "do": "is_told_out"},
	{"say": "Never mind."},
]
const THREAT := {start = [["sees_weapon", "shown"], ["", "asks"]], nodes = {
	"asks": {says = ["What? What did I do?", "What's your problem?", "Why are you looking at me like that?"], answers = DEMANDS},
	"shown": {says = ["{sees}"], answers = DEMANDS},
	"stays": {says = ["{no}"]},
	"stays_armed": {says = ["I have one too. So. Now what?", "Put it away. You're not the only one here with a weapon.", "Try it. See who walks away."]},
	"no_way": {says = ["Where to? There's no way out of here. You try it!", "I can't! Everything is shut! I can't get out!"]},
	"goes": {says = ["{goes}"], ends = true, answers = []},
	"asks_to_pack": {says = ["All right. All right! But my things. Let me get my things first. Please.", "I'll go. I'll go! Just let me pack. Five minutes. It's all I have.", "Okay. Can I get my food? Please. I won't last a day without it."], answers = [
		{"say": "Pack. Be quick.", "to": "packs", "do": "may_pack"},
		{"say": "No. You go now.", "to": "goes_with_nothing", "do": "may_not_pack"},
	]},
	"packs": {says = ["Thank you. Five minutes. Then I'm gone.", "Yes. Yes. I'm quick. You won't see me again."], ends = true, answers = []},
	"goes_with_nothing": {says = ["You're killing me. You know that? You're killing me.", "That was all I had. All of it.", "I hope it finds you."], ends = true, answers = []},
	"fights": {says = ["No. You first!", "Wrong person. Wrong day!"], ends = true, answers = []},
}}
const SEES := ["Whoa. Whoa! Easy! What do you want?", "Please. Please put that down.", "Okay! Okay. Look. My hands are up."]
const SEES_ARMED := ["So that's how it is. I have one too.", "Careful with that. I'm not empty-handed either."]
const GOES := ["All right. I'm going.", "Fine. There's nothing here anyway.", "You could have asked nicely. I'm gone."]
const GOES_IN_FEAR := ["I'm going! I'm going! Don't!", "Okay! Okay. I was never here.", "Don't hurt me. Please. I'm leaving. See? I'm leaving."]
const NO := ["No. Who do you think you are?", "It's everybody's building. I'm staying.", "You don't scare me. Not after this week."]
const NO_AT_HOME := ["I live here. You leave.", "This is my home. Where would I go?", "I've lived on this floor for years. No."]
const NO_AS_GUEST := ["The police said I can stay. Ask them.", "They brought me here. I'm not in anybody's way.", "Please. I have nowhere else to go."]
const NO_AGAIN := ["I said no.", "Still no.", "You heard me the first time."]


## Yelled at in the survivor's own flat.
const YELLED_OUT := ["Okay! Okay! I'm going! Stop yelling!", "Fine! Quiet! I'm out!", "All right! It'll hear you! I'm going!"]
const STAYS_IN := ["Scream all you want. I'm staying.", "Make me."]


## A gun in the survivor's hands, and one that points at them, see Gunpoint. Converts say the same.
const GUN_SEEN := ["That's a gun. You have a gun.", "Easy with that thing.", "Is that real?", "Okay. You're armed. Okay."]
const GUN_SCARED := ["Is that loaded? Please keep it down.", "I don't want any trouble. I'm just walking.", "Don't. I have nothing. Really."]
const GUN_ARMED := ["You carry yours in the open. I don't.", "Nice piece. Keep it pointed at the floor.", "I see it. Just so you know, I'm not empty-handed."]
const GUN_FRIEND := ["Good. One of us should have one.", "You got a gun? I'm glad it's you.", "Stay close with that, will you?"]
const GUN_FOE := ["So that's how it is now.", "Are you going to shoot me with that?", "Of course you have a gun."]
const GUN_UNIFORM := ["At least somebody up here is armed.", "Is it on this floor? Is that why you have that out?"]
const GUN_ROBBER := ["Forget it. Keep your food.", "Whoa. Wrong door. I'm gone.", "All right. All right. I was only asking."]
## By Gunpoint.Way.
const AIMED := {
	"HANDS_UP": ["Okay! My hands are up! Look!", "Don't shoot. Please. Don't shoot.", "Whoa. Hands up. See? Nothing in them."],
	"BEGS": ["Please don't. Please. Please.", "No, no, no. I didn't do anything!", "I don't want to die up here. Please."],
	"CALLS": ["Help! Somebody! They have a gun!", "Help me! They're going to shoot!", "Somebody! Anybody! Help!"],
	"BACKS": ["I'm backing off. See? I'm backing off.", "Easy. Easy. I'm going back.", "Put it down. I'm not coming any closer."],
	"RUNS": ["No! Don't!", "Oh God. Oh God!", "Don't shoot!"],
	"YELLS": ["Are you out of your mind? Get that out of my face!", "Put that down! There are things out there, and you point it at me?", "What is wrong with you?!"],
	"STANDS": ["Don't. I have one too.", "Think about it. We both get hurt.", "Lower it. I won't say it twice."],
	"DRAWS": ["You first!", "Wrong person!", "Big mistake!"],
}
const DRAWS_KNIFE := ["Then shoot!", "You think I'm scared of that?", "Come on! Come on then!"]
const DRAWS_ROBBER := ["You picked the wrong one!", "Nobody robs me!", "I'll take that gun off you!"]
const FRISKED := ["Take it. Take it all. Just don't shoot.", "Left pocket. That's everything I have.", "I need that. Please. I need that."]
const WAS_ROBBED := ["I hope it finds you first.", "I'll remember your face.", "That was my food. You know what you just did?"]
const WAS_FRISKED := ["Happy now? Never come near me again.", "You could have asked. You could have just asked."]
const AIMED_AT_HOME := ["Take what you want. It's in the kitchen. Just don't shoot.", "This is my home. Where am I supposed to go?", "I live here. I just live here. Please."]
const AIMED_NO_WAY := ["I can't go anywhere. Please. Put it down.", "What do you want from me? Just say it.", "My arms hurt. Please. Can you lower it?"]
const AIMED_NO_MORE := ["Never do that again.", "God. My heart.", "Okay. Okay. Nobody got hurt."]


## What the survivor calls the place where somebody stands.
static func area(game: Game, place: String) -> String:
	return "this hall" if game.building.is_hall(place) else ("this flat" if Building.is_apartment(Building.home_of(Building.short(place))) else "here")


## Through my own door. It is only a voice, and I have to decide what it is.
const BEGGAR := {start = "hello", nodes = {
	"hello": {says = ["Thank God. I'm hungry, that's all. Do you have anything?", "You're there. Please. Anything you can miss."], answers = [
		{"say": "Which flat are you from?", "to": "flat", "once": true},
		{"say": "I'll slide something under the door.", "do": "feed_through_door", "to": "fed", "if": "player_has_food"},
		{"say": "Did you see that thing out there?", "to": "news"},
		{"say": "I have nothing. Go away.", "do": "send_away", "to": "away"},
	]},
	"flat": {says = "{flat}"},
	"news": {says = "{news}"},
	"fed": {says = ["You're a good person. I'll remember this door.", "Thank you. Thank you. I'm going. Thank you."], ends = true, answers = []},
	"away": {says = ["All right. I would say the same.", "I hope you never have to knock anywhere."], ends = true, answers = []},
}}


## Somebody who only wants to hear a voice, through my own door.
const LONELY := {start = "hello", nodes = {
	"hello": {says = ["There is somebody! Don't open. Just talk to me. A minute.", "Oh, thank God. I haven't said a word to anybody in days."], answers = [
		{"say": "I'm here. How are you holding up?", "do": "hear_out", "to": "heard"},
		{"say": "Did you see that thing out there?", "to": "news"},
		{"say": "Not so loud. Go home.", "do": "send_away", "to": "away"},
	]},
	"news": {says = "{news}"},
	"heard": {says = ["Badly. Better now. I had started to answer myself.", "I count the doors. I talk to the coat. But now I've talked to you. That's good. That's enough."], ends = true, answers = []},
	"away": {says = ["Sorry. Sorry. I'll be quiet.", "Right. Yes. Of course."], ends = true, answers = []},
}}


static func tree(one: Civilian) -> Dictionary:
	if one.mind and one.mind.madness:
		return MadnessTalk.tree(one)
	return ROBBER if one.is_robbing_me() else FACE


## To the survivor they say what it is about, see Openers.
static func asks_to_talk(one: Civilian, whom: String, why: Dictionary) -> String:
	if whom != "player":
		return ASKS_THEM.pick_random()
	var line := CopTalk.theirs(Openers.calls(one, why).pick_random(), one, one._game)
	return "%s %s" % [one._game.welcomes.first_words(one), line] if one._game.welcomes.owes(one) and why.kind != "urgent" else line


static func mumbles(one: Civilian) -> String:
	if one.mind.sure_of(Mind.IT) > 0.15 or one.mind.fears(one.place) > 0.3:
		return SCARED.pick_random()
	if one.is_robber():
		return ROBBERS.pick_random()
	if one.needs.levels.water < 0.4 and one.kit.water == 0:
		return THIRSTY.pick_random()
	if one.needs.levels.food < 0.5 and one.kit.rations == 0:
		return HUNGRY.pick_random()
	if one.anxiety > Company.GNAWS and randf() < 0.7:
		return CompanyTalk.LONELY.pick_random()
	return MUMBLES.pick_random()


## What stands for the words in {}, on top of what everybody can say.
static func words(one: Civilian) -> Dictionary:
	var life := one.living()
	var hello: String = ("%s. Still in one piece." % one._game.welcomes.name_for(one) if one._game.welcomes.name_for(one) else "You again. Still in one piece.") if one.memory.met else ["You're not one of them. Say something. All right. All right.", "Don't come closer. Fine. That's close enough.", "A person. A real one?"].pick_random()
	if one.data.lines and not one.memory.met:
		hello = one.data.lines[one.memory.said % one.data.lines.size()]
	if one._game.looks_like_soldier() and not one.memory.met:
		hello = ["Navy? You're Navy? Are they taking people out?", "A soldier. Thank God. Where are the others?"].pick_random()
	if CopTalk.shows(one._game) and not one.memory.met:
		hello = CopTalk.HELLO.pick_random()
	if one.mind.opinions.of("player") <= Opinions.DISLIKES:
		hello = "What do you want now? You've done enough."
	elif one.memory.get("saved", false):
		hello = ["There you are. I'm only alive because of you.", "I still have your bandage on. Anything you need. Ask."].pick_random()
	elif one.likes_me():
		hello = "It's you. Good. I'm glad it's you."
	var why := one._game.alife.greetings.reason_of(one)
	var open: String = one._game.favors.hello(one) if one.mind.opinions.of("player") > Opinions.DISLIKES and why in ["", "found", "promise"] else ""
	if open:
		hello = open
	if one.memory.get("knows_you", ""):
		hello = one.memory.knows_you
	var number: String = Building.ROOMS[life.band.home][0] if life and life.band.home else ""
	var looked: Array = one.mind.searched.own().map(Searched.number).filter(func(number: String) -> bool: return number != "")
	var room: String = one.data.get("room", "")
	var all := {} if not one.lies_to_me() else _lies(one)
	var trusts: bool = one.likes_me() or one.memory.get("told_home", "") != "" # nobody gives their door away to strangers, see Requests
	if one._game.requests.is_guest(one) and not why and open == "":
		hello = RequestsTalk.AT_MINE.pick_random()
	return all.merged({
		answer = str(one.memory.get("answer", "Still here.")),
		hello = hello,
		who = "%s. %s%s" % [one.called, one.data.work + ", before. " if one.data.work else "", "I live in this building. That's enough for now." if number and not trusts else (("I live in %s." % room) if room and room == number else (("I'm from %s. I'm in %s now." % [room, number]) if room and number else ("I'm from %s. I sleep wherever it's quiet." % room if room else "I sleep wherever it's quiet.")))],
		knocks = RequestsTalk.KNOCKS.pick_random().format({name = one.spoken_name()}),
		from = "%s. We talked in the hall." % number if number else "None. I sleep wherever it's quiet. We talked, remember?",
		looked = "I've been through %s. There is nothing left worth the noise." % ", ".join(looked.slice(-3)) if looked else "Only my own cupboards so far.",
		flat = "%s. My name is %s. I've lived here for years." % [room if room else "I had one downstairs", one.spoken_name()],
		no_food = "No. I'm sorry. I have to count every spoon." if one.kit.rations > 0 or life and life.meals() > 0 else "Look at me. Do I look like it?",
		gave = str(one.memory.get("gave", "it")).capitalize(),
		advice = _advice(one),
		medic = _medic(one),
		company = _company(one, number if trusts else ""),
		weapon = Threat.word_for(Threat.best(one._game)),
		area = area(one._game, one.place),
		sees = (SEES if Threat.their_weapon(one) == Threat.Weapon.NONE else SEES_ARMED).pick_random(),
		goes = (GOES_IN_FEAR if one.is_held_up() else GOES).pick_random(),
		no = (NO_AGAIN if one.memory.get("said_no_twice", false) else (NO_AS_GUEST if one.living().is_guest() else (NO_AT_HOME if Threat.lives_here(one) else NO))).pick_random(),
	})


## The opposite of what they know: that it is gone from here, or on a floor where it is not. The same lie for a while.
static func _lies(one: Civilian) -> Dictionary:
	var game := one._game
	var here := game.building.floor_of(one.place)
	var known := one.mind.senses.last_known(Mind.IT)
	var there := game.building.floor_of(known.place) if known else here
	if there == here:
		return {news = "It's long gone from this floor. Walk around as you like.", near = "It's gone. You can come out."}
	return {news = "I saw that thing right here on this floor, just now. I'd go %s, if I were you." % ("up" if there > here else "down"), near = "It's right behind you. Run."}


## Whether they can treat others and where they learned it, or who has treated them, as far as they know.
static func _medic(one: Civilian) -> String:
	if Medics.is_medic(one):
		return "Yes. %s" % one.data.get("medic_learned", "I had to learn it.")
	for other: Folk in one._game.alife.alive():
		if other != one and Medics.is_medic(other) and one.mind.opinions.sum_of(other.id_of(), "treated") > 0.0 and one.mind.deaths.of(other.id_of()).is_empty():
			return "No, not me. But %s does. I was hurt, and %s closed the wound." % [other.spoken_name(), other.spoken_name()]
	return ["No. I can put on a plaster, and that's it.", "No. I can't even look at blood."][absi(hash(one.id_of())) % 2]


static func _company(one: Civilian, number: String) -> String:
	var others: Array = one.living().own().filter(func(other: Civilian) -> bool: return other != one).map(func(other: Civilian) -> String: return other.spoken_name()) if one.living() else []
	if others:
		return "No. %s and me. %s" % [" and ".join(others), "We stay in %s. Louder than alone, but I sleep." % number if number else "Louder than alone, but I sleep."]
	if one.anxiety > Company.GNAWS:
		return "Yes. And I can't take much more of it. Say something else. Anything."
	return "Alone, yes. You get used to it. That's a lie. You don't."


static func _advice(one: Civilian) -> String:
	var learned := Mind.LESSONS.keys().filter(func(what: String) -> bool: return one.mind.knows_that(what))
	if learned:
		return Mind.LESSONS[learned.pick_random()]
	return "Keep five meals in a drawer. And once it has seen you, boards on the door." if one.living() and Living.WAYS[one.living().way].stays else "I never sleep twice in the same place."
