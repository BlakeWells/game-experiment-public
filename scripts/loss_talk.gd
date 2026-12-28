class_name LossTalk
extends RefCounted
## What the soldiers say after one of them died: to each other face to face and by radio (`exchanges`), to people of the
## building who are with them or in their way (`WITH_PEOPLE`, see ServiceTalk), and to everybody who can hear them (`CALLS`).
## Each one takes it in his own way. Rynn does what has to be done next, counts, and gives himself the blame. Wells wants to
## hit back, keeps moving, and does what Doc would have done. Reyes looks after whoever is left and minds the time. The two
## privates are new and try not to show that they are afraid.
##
## Short, and professional in front of others, see SoldierTalk. {dead} is the one who died last, {hours} what is left of the
## day, {private} a private who is alive. Nobody says his own name.

## Who is left, who died ("" for anybody), and the lines. The first one of a pair speaks to the second. "back" are for the team that
## has come back with two more men, all others for the day after the loss.
const LINES := [
	["james", "conner", [["pilot", "How are you holding up?"], ["james", "Functional. Ask me again on the ship."], ["pilot", "I will."]]],
	["james", "conner", [["james", "Wells went in first every time. He did it by the book."], ["pilot", "I know he did. Put it in the report."], ["james", "It's written."]]],
	["james", "conner", [["pilot", "Rynn, that one isn't on you."], ["james", "I gave the orders. It's on me. How long do we have?"], ["pilot", "{hours}."]]],
	["james", "conner", [["james", "I'm not opening a new floor without a pointman."], ["pilot", "Agreed. Bring up who you have. I'll keep her ready."]]],
	["james", "conner", [["james", "Tell the ship I want two Marines on the next flight. And more light."], ["pilot", "Already asked. You'll get both."]]],
	["james", "conner", [["pilot", "Eat something, Doc."], ["james", "Later."], ["pilot", "That wasn't a suggestion."], ["james", "Aye, ma'am."]]],
	["james", "conner", [["james", "I had six years with a battalion. I should be used to this."], ["pilot", "Nobody gets used to it. {hours}. Stay with me."]]],
	["james", "conner", [["james", "Count the dressings. Count the rounds. Keep moving."]]],
	["james", "conner", [["james", "He never once asked me to go first."]]],
	["conner", "james", [["pilot", "Wells, talk to me."], ["conner", "I'm good, ma'am. Still moving."], ["pilot", "That's not what I asked."], ["conner", "I know, ma'am."]]],
	["conner", "james", [["conner", "I had one job. Get Doc home."], ["pilot", "Now it's getting those people home. And yourself."], ["conner", "Yes, ma'am."]]],
	["conner", "james", [["conner", "I want another shot at that thing."], ["pilot", "I want you on my aircraft. People first."], ["conner", "Roger. People first."]]],
	["conner", "james", [["conner", "Doc would've had everyone in line by now."], ["pilot", "Then do it the way he did."], ["conner", "Trying to, ma'am."]]],
	["conner", "james", [["pilot", "When did you last sleep?"], ["conner", "When Doc was on watch."], ["pilot", "{hours}, Wells. Then you sleep on the ship."]]],
	["conner", "james", [["conner", "Who's the medic on the next flight?"], ["pilot", "There isn't one. He was one of the last."], ["conner", "Then I'll do the tests."]]],
	["conner", "james", [["conner", "We're coming back for it. Right, ma'am?"], ["pilot", "We come back for people. Bring me the ones you've got."]]],
	["conner", "james", [["conner", "I've got this, Doc. I've got it."]]],
	["conner", "james", [["conner", "Should've been me in front. It's always me in front."]]],
	# a private died, and two are left, or one
	["james", "private", [["james", "{dead} did everything right. It didn't matter."], ["pilot", "I flew him in, Doc. Now I'm flying you out."]]],
	["conner", "private", [["conner", "I told {dead} to stay behind me."], ["pilot", "You brought the others this far. Finish it."], ["conner", "Yes, ma'am."]]],
	["conner", "private", [["conner", "That's two times now, ma'am."], ["pilot", "I can count, Wells. Bring the rest home."]]],
	["private", "", [["private", "Is it always like this, sir?"], ["james", "I'm not a sir. Light up, stay close. We're almost done here."]]],
	["private", "", [["private", "I can still hear {dead} on the radio."], ["conner", "I know. Eyes front. We grieve on the ship."]]],
	["private", "", [["private", "Ma'am, {dead} is gone."], ["pilot", "I heard. {hours}. Stay with your team and do your job."]]],
	["private", "", [["private", "Okay. Okay. Keep moving."]]],
	# they are back with two more
	["back", "james", [["private", "What happened to your medic, PFC?"], ["conner", "He died in here. That's why nobody walks alone."]]],
	["back", "james", [["conner", "Doc's rules. Name, branch, hour. Light first, then shoot."], ["private", "Roger."]]],
	["back", "james", [["pilot", "Same building, Wells. I'm bringing everyone home this time."], ["conner", "Yes, ma'am. Everyone."]]],
	["back", "james", [["private", "You came back here on your own?"], ["conner", "Somebody has to show you the way."]]],
	["back", "conner", [["james", "Rule one. Nobody goes through a door alone."], ["private", "Understood, Doc."]]],
	["back", "conner", [["private", "The PFC who was here before us. Was he good?"], ["james", "He was the best I had. Watch your side."]]],
	["back", "conner", [["pilot", "Rynn. You good to do this again?"], ["james", "No. Let's get it done."]]],
	["back", "conner", [["james", "Drink. Both of you. I'm not losing anyone to something stupid."], ["private", "Aye, Doc."]]],
]

## As in ServiceTalk.MILITARY, after a death.
const WITH_PEOPLE := [
	["chat", "just_lost", ["c There was another one with you.", "s There was. We're leaving. Stay ready."]],
	["chat", "just_lost", ["c How long are you still here?", "s {left}. Then we lift."]],
	["chat", "just_lost stranger", ["c Are you leaving us here?", "s We're coming back with more people. Until then, stay in your apartment."]],
	["chat", "just_lost stranger", ["s Go home. Lock the door. Stay there until you hear us again.", "c And if I don't hear you again?", "s Light a flare on the roof. Give us a day."]],
	["chat", "just_lost lost_to_it rescued", ["c Did it get him?", "s Yes. It won't get you. Stay where I can see you."]],
	["deep", "just_lost james", ["c Were you close?", "s We worked well together. Drink your water."]],
	["deep", "just_lost james", ["c You don't have to be strong for us.", "s Somebody does. Any fever? Any cuts?"]],
	["deep", "just_lost james", ["c It isn't your fault.", "s I'll decide that later. Right now I have you to look after."]],
	["deep", "just_lost conner", ["c I'm sorry about your friend.", "s Doc came here to get people out. You're next. That's how we do this."]],
	["deep", "just_lost conner", ["c Your hands are shaking.", "s They're steady when it counts."]],
	["deep", "just_lost conner", ["c Do you want to talk about it?", "s I want to get you on that helicopter. Then maybe."]],
	["deep", "just_lost pilot", ["c Do you ever lose people?", "s Today. Stay near the fire."]],
	["kind", "just_lost rescued", ["c He was kind to me. The one who died.", "s He was. Thank you."]],
	["kind", "just_lost rescued conner", ["c He looked at my hands when I couldn't stop shaking. Your medic.", "s Yeah. That was Doc."]],
	["slight", "just_lost lost_to_it", ["c So even you can't stop it.", "s No. So do what I tell you."]],
]

## The first words about it, to the pilot and whoever is near. "again" is for another one during the same day.
const REPORTS := {
	"james": "{dead} is dead. I'm calling off the search. We evacuate. {hours} for whoever I can reach, then we lift.",
	"conner": "{dead} is dead. I'm not leaving empty. We evacuate, {hours}, and I bring everyone I can reach.",
	"": "We lost {dead}. We evacuate. {hours}, then we lift.",
	"again": "We lost {dead} too. {hours} left. We bring up who we have.",
	"goes_on": "{dead} is dead. The rest of us are fit. We continue.",
}
const COPIES := {
	"james": "Copy, Rynn. I'm sorry. {hours}, then we lift and get you more people.",
	"conner": "Copy, Wells. I'm sorry. {hours}. After that we get reinforcements. No heroics.",
	"goes_on": "Copy. I'm sorry. One more and I'm calling it. Stay together.",
	"": "Copy. I'm sorry. {hours}, not a minute more. Then we get reinforcements.",
}

## To everybody in the building, out of every intercom that works: at first, when half of the day is over, and in the end.
const CALLS := {
	"james": ["This is HM1 Rynn, U.S. Navy, to everyone in the building. Stay in your apartment. Lock the door, keep quiet and wait. We fly out in {hours} and come back with more people. Do not go looking for us.",
		"U.S. Navy, to all apartments. {hours} until we lift. If you're at home, stay there. Do not cross the halls to reach us.",
		"U.S. Navy. We lift in {hours}. Stay in your apartment and save your food and water. A signal flare on the roof brings us back within a day."],
	"conner": ["Listen up, all apartments. PFC Wells, U.S. Marines. Get home, lock the door, stay there. We fly out in {hours} and we come back with reinforcements. Nobody walks the halls.",
		"U.S. Marines, all apartments. {hours} until we lift. Stay home. I mean it. Stay home.",
		"U.S. Marines. We lift in {hours}. Sit tight and lock your doors. Light a flare on the roof and a day later we're back."],
	"": ["U.S. Marines, to all apartments. Stay home and lock your doors. We fly out in {hours} and come back with more people. Wait for us.",
		"U.S. Marines, all apartments. {hours} until we lift. Stay home and wait.",
		"U.S. Marines. We lift in {hours}. Stay in your apartments. A signal flare on the roof brings us back within a day."],
}
## The same in a hall, for whoever is behind the doors there.
const SHOUTS := {
	"james": ["U.S. Navy! Stay in your apartments and lock the doors! We come back for you!", "Navy! Do not come out! Stay home and wait for us!"],
	"conner": ["Marines! Stay inside! Lock your doors! We're coming back for you!", "Stay in your apartments! Nobody walks these halls!"],
	"": ["Marines! Stay in your apartments and lock the doors! We're coming back!"],
}


## Everything about it that somebody could say now, in the form that SmallTalk and SquadRadio use, names filled in.
static func exchanges(squad: Squad) -> Array:
	var last := squad.last_man
	if not last.mourns():
		return []
	var found := []
	var dead: String = last.lost.look
	var private := ""
	for man in squad.men:
		if man.look.begins_with("private_") and man.is_awake():
			private = man.look
	for one: Array in LINES:
		if one[0] == "back" and last.came_back < last.lost.at or one[0] != "back" and not last.is_on() or one[1] and not dead.begins_with(one[1]):
			continue
		if private == "" and one[2].any(func(line: Array) -> bool: return line[0] == "private"):
			continue
		found.append(one[2].map(func(line: Array) -> Array: return [private if line[0] == "private" else line[0], fill(squad, line[1])]))
	return found


static func of(from: Dictionary, look: String) -> Variant:
	return from.get(look, from[""])


static func fill(squad: Squad, line: String) -> String:
	var hours := squad.last_man.hours_in_words()
	line = line.format({dead = squad.last_man.lost.get("name", "One of us"), hours = hours})
	return line.left(1).to_upper() + line.substr(1)
