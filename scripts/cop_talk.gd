class_name CopTalk
extends RefCounted
## Everything the survivor says when they are the police officer, and what people say to one. Conversations are written once, for
## a resident. This swaps the words just before they are shown or spoken, by the words that stand in the tree: whatever keeps
## count of answers, sorts them or looks for one of them goes on by those. So a new answer needs a line here, or its own
## `police = "words"` right beside `say`. Check: dev/cop_talk.
##
## MINE holds for the whole career. What people say to a uniform (THEIRS) needs one that they can see. Nobody else than a
## trooper knows the detective without it.

const COP := "cop"
const BOSS := "boss"
const ARMY := "army"

const MINE := {
	# --- to residents ---
	"Who are you?": "I'm a detective. Who are you, and do you live here?",
	"How are you holding up?": "You look like you haven't slept. How are you doing?",
	"Have you seen that thing anywhere?": "Where did you last see that thing?",
	"Have you seen {lost_girl} Vance?": "{lost_girl} Vance is missing. When did you last see her?",
	"Where have you looked for food?": "Which flats have you searched for food?",
	"Do you have anything to spare?": "My people are running short. Can you spare anything?",
	"Here. Eat something.": "Take this food. That's an order.",
	"Here is some water.": "Take this water. Drink it slowly.",
	"How do you stay alive in here?": "You made it this far. How do you stay safe?",
	"Are you alone up here?": "Is anybody else with you, or are you on your own?",
	"Come with me.": "Stay behind me. I'm taking you along.",
	"Stay out of my way.": "Don't get in the way of police work.",
	"Be careful.": "Lock your door tonight. Stay safe.",
	"Nothing.": "Nothing for now.",
	"Do you know how to treat a wound?": "My people get hurt. Can you treat a wound?",
	"Where did you learn to treat wounds?": "Who trained you to treat wounds?",
	"Yes. Please.": "Go ahead. Make it quick.",
	"No. I'm fine.": "It can wait. I'm on duty.",
	"Nothing. Take care.": "That's all for now. Stay safe.",
	"Take care.": "Stay safe out here.",
	"What's your name?": "I need your name, please.",
	"Did you hear anything nearby?": "Any noises around here? Tell me what you heard.",
	"What are you doing?": "What's going on here? What are you doing?",
	"There's something you should know.": "Police warning. You need to hear this.",
	"That's all.": "That's all I have for you.",
	"Let's trade.": "Show me what you have. I'll trade fairly.",
	"That doesn't sound right.": "I've heard a lot of statements. Yours doesn't add up.",
	"The time you said.": "The time in your statement.",
	"The place you're talking about.": "The place in your statement.",
	"Who you say you are.": "Your name. I don't believe it.",
	"The story you're telling.": "What you say happened.",
	"Whose blood is that?": "There's blood on you. Start with whose it is.",
	"Something else.": "Next question.",
	"I have a job for you.": "The police could use your help.",

	# --- requests and favors ---
	"Which apartment do you stay in?": "Which apartment do you stay in? I'll check on it.",
	"It's not safe out here. Stay inside.": "These halls are off limits. Stay inside.",
	"Come to my apartment. We can talk there.": "Come to my apartment. I'll take your statement there.",
	"I need to be alone now. Could you go?": "I have work to do. Please go home now.",
	"You can't live with me any more.": "You can't stay at my place any more. Pack up.",
	"Could you stay off this floor for a while? Please.": "I'm clearing this floor for a while. Please stay off it.",
	"Get lost. Now.": "Move along. Right now.",
	"I'm sorry about before.": "I was out of line before. I apologize.",
	"Hey. Breathe. Look at me.": "Look at me, not at the hall. Breathe with me.",
	"I'll bring you something to eat. I promise.": "I'll get you something to eat. You have my word.",
	"About that thing out there...": "I have a report on that thing...",
	"Look at this one! That's not a person!": "Everybody step back! That one isn't human!",
	"Who were you, before all this?": "What did you do for a living, before all this?",
	"Did you lose somebody?": "Is anybody from your family missing?",
	"Keep watch here for me.": "I need a lookout in this spot. Can you do that?",
	"Could you look for something for me?": "The police need supplies. Can you look for some?",
	"Did you find what I asked for?": "Did you find those supplies?",
	"Can I stay at your place tonight?": "I'm off duty. Can I sleep at your place tonight?",
	"Come and live with me. I have room.": "Move in with me. You'd be under police protection.",
	"It's right here on this floor. Run.": "It was reported on this floor. Leave now.",
	"It's upstairs. Don't go up there.": "It was reported upstairs. Nobody goes up there.",
	"It's downstairs. Don't go down there.": "It was reported downstairs. Nobody goes down there.",
	"It's gone. I saw it leave.": "We have the all-clear. It left the building.",
	"Something to eat.": "Food for the checkpoint.",
	"Water.": "Bottles of water for the checkpoint.",
	"Something for wounds.": "Bandages or a first aid kit.",
	"Batteries.": "Batteries for our flashlights.",
	"Anything to fix the power.": "Spark plugs or electrical scrap for the generator.",

	# --- when they stop me ---
	"Thank you. I'll keep away.": "Good report. I'll warn the others.",
	"I know. I saw it.": "I can confirm that. I saw it myself.",
	"Maybe you're wrong.": "Are you certain? I can't send people out on a guess.",
	"How do I tell those things from people?": "I read faces for a living. What gave that one away?",
	"Thank you. I'll go around.": "Thanks. I'll have that hall marked.",
	"Does a mask help against the gas?": "Would a police gas mask be enough for that air?",
	"I have to get through that gas.": "I have to get my people through that gas.",
	"I'm sorry.": "I'm sorry for your loss.",
	"Did that thing do it?": "What killed them? Was it that thing?",
	"Where is the body now?": "Where is the body? I have to look at it.",
	"No. I cut myself.": "No contact. I cut myself on the job.",
	"Yes. It had hold of me.": "Yes. It grabbed me before I got away.",
	"It's nothing.": "I've had worse on the job.",
	"Where do I find bandages?": "I'm out of bandages. Where can I find some?",
	"It got me, yes.": "It got hold of me. I got away from it.",
	"I'm fine.": "I can still do my job.",
	"That was me.": "That noise was me. Police work.",
	"I heard it too.": "I heard it as well. I'm looking into it.",
	"No. I heard nothing.": "No. That's the first report I get of it.",
	"Thanks for telling me.": "Thank you. I'll put that in my notes.",
	"I heard something else.": "I have another witness who says something else.",
	"I'm not so sure.": "I check what I'm told. I'll look into that myself.",
	"Good to know. Thank you.": "Useful. Thank you for coming to me.",
	"How do you know that?": "Did you see that yourself, or did somebody tell you?",
	"I knew that already.": "I already have a report on that.",
	"That's your problem.": "I can't help everybody. Move along.",
	"Try the toilet tank. It's clean.": "Drink from the toilet tank. That water is clean.",
	"Look in the bathrooms. Behind the mirrors.": "Search the bathrooms. Look behind the mirrors.",
	"Tie something around it, tight.": "Tie it off above the cut, as tight as you can.",
	"One or two.": "A few. I have their names on my list.",
	"Nobody.": "I found nobody alive there.",
	"I don't open doors to find out.": "I don't have enough people to check every door.",
	"No. It's been quiet.": "Nothing to report. It's been quiet.",
	"I heard something in the walls.": "Yes. Something moved in the walls.",
	"I don't want to talk about it.": "I'll put it in my report. Not now.",
	"That talk was private.": "That was police business. Forget you heard it.",
	"Not that I know.": "Not by my last report.",
	"Closer than I like.": "Yes. It's too close to this floor.",
	"There may be a helicopter on the roof.": "The military may land a helicopter on the roof.",
	"Not yet.": "We're working on a way out. Not yet.",
	"I'm still looking.": "I have people out looking for some.",
	"Not for everybody.": "What we have is counted. It's not enough for all.",
	"It's taken care of.": "They've been treated. It's under control.",
	"I need bandages.": "I need bandages for my people.",
	"You're right.": "Fair point. I should know better.",

	# --- threats and robberies ---
	"Show the {weapon}.": "You see this {weapon}? Good.",
	"Get off this floor. And don't come back.": "Police order. Leave this floor and don't come back.",
	"Get out of {area}, and stay out.": "Police order. Get out of {area}, and stay away.",
	"Never mind.": "Forget it. You can go on.",
	"Pack. Be quick.": "You have five minutes. Take what you need.",
	"No. You go now.": "No. Leave everything here and go.",
	"Here. Take it.": "Easy. Take the food. Nobody has to get hurt.",
	"I have nothing myself.": "I'm not carrying any food. Look for yourself.",
	"No.": "You're robbing a police officer. No.",
	"Did you see that thing?": "Did you run into that thing?",
	"I'm leaving.": "I never saw you. Not this time.",
	"Okay. Take it.": "All right. I'm getting down. No shooting.",
	"Food and water. Take that and leave me the rest.": "You get food and water. My gear stays with me.",
	"One shot, and that thing is here. For both of us.": "Shoot a cop, and that thing hears it too. Think.",
	"Okay, okay. I'm getting down.": "Fine. I'm going down. Finger off that trigger.",
	"Food and water. That's all you get.": "Food and water. You won't get more from the police.",
	"Then shoot.": "I've been shot at before. Go ahead.",

	# --- through doors and by intercom ---
	"Which flat are you from?": "This is the police. Which flat are you from?",
	"I'll slide something under the door.": "I'm pushing some food under the door. Take it.",
	"Did you see that thing out there?": "Did you see that thing out in the hall?",
	"I have nothing. Go away.": "There's no food here. Go home and lock your door.",
	"I'm here. How are you holding up?": "Police. I'm listening. How are you doing out there?",
	"Not so loud. Go home.": "Keep your voice down and go home.",
	"Somebody who lives here. Who are you?": "NYPD, detective. Who's in there?",
	"Have you seen that thing out there?": "Has that thing been near this door?",
	"Is that thing gone?": "Is that thing gone? Can I send people through?",
	"Let me in.": "Police. Open the door and let me in.",
	"Go away.": "This is the police. Step away from the door.",
	"Come in.": "It's open. Come in and wipe your feet.",
	"Wait. I'll unlock the door.": "Stay there. I'm unlocking the door.",
	"Which apartment are you from?": "Which apartment are you from? I have to ask.",
	"Not now. Go home.": "I can't have visitors now. Go straight home.",
	"Are you all right?": "This is a police check. Are you all right?",
	"Have you seen it?": "Any sign of that thing on your floor?",
	"I'm in %s. Call me if something happens.": "The police are in %s. Report anything you see.",
	"(Hang up)": "(End the call)",
	"What is your name?": "NYPD. State your name.",
	"What time is it?": "Tell me the time. Exactly.",
	"%s. %s. I'm in here.": "%s. Detective %s, NYPD. I'm in here.",
	"You are not them. Go away.": "You're not who you say. Get away from my door.",
	"Where do you live?": "Which flat do you live in?",
	"What happened?": "Tell me what happened out there.",
	"I live here.": "NYPD. I'm the detective from the checkpoint.",
	"How do I know you are real?": "Prove that you're real military.",

	# --- those who only look like people ---
	"Which flat did you say?": "Say that again. Which flat?",
	"Who is hurt?": "Who is hurt, and how badly?",
	"Wait there. I'm coming out.": "Stay where you are. An officer is coming out.",
	"That's not where {name} lives.": "I have the tenant list. {name} doesn't live there.",
	"What happened to the woman?": "What happened to her? Start at the beginning.",
	"That's not where {name} lives. What are you?": "{name} doesn't live there. What are you?",
	"No. I can't help you.": "I'm in the middle of a case. I can't help you.",
	"I'm coming.": "Go on. I'm right behind you.",
	"I changed my mind.": "Stop right there. We're not going any further.",
	"I have to go.": "I'm needed somewhere else.",
	"Who is the dead man?": "First question: who is the victim?",
	"Where is the dead man?": "Where exactly is the victim?",
	"What kind of food do you have?": "What food is that, and where is it from?",
	"Which apartment is the food in?": "Which apartment do you keep that food in?",
	"Why would you give me your food?": "Nobody gives food away. What do you want for it?",
	"Yes, I'm alone.": "I'm working alone.",
	"No, my friends are right behind me.": "No. Two troopers are right behind me.",
	"What's your sister's name?": "I need her full name for the search.",
	"When did you last see your sister?": "When was your sister last seen, and where?",
	"I haven't seen your sister.": "I have no report on your sister.",
	"How many seats does the helicopter have?": "How many people can that helicopter carry?",
	"Why wait here for the soldiers?": "Why would the soldiers come through this hall?",
	"I'll go and look for the soldiers.": "I'll go and find the soldiers myself.",
	"Who sent you to this floor?": "Who gave you the order to hold this floor?",
	"Where is your team?": "Where's the rest of your unit?",
	"Why do we have to guard this hall?": "What are we guarding in this hall?",
	"The monster didn't hurt me.": "That thing never touched me. I'm fit for duty.",
	"How many soldiers are you?": "What's your strength? How many soldiers?",
	"Don't you have to test my blood?": "Your people always take blood. Why don't you?",
	"How do you get me out of the building?": "What's your route out of the building?",
	"Which ship are you from?": "Name the ship that sent you.",
	"Why don't we leave right now?": "What's keeping us here? We could leave now.",
	"Where does the helicopter take me?": "Where does that helicopter land?",
	"Is the monster close to us?": "How far away is the monster right now?",
	"Where is {other}?": "Where did you leave {other}?",
	"Which branch did you say?": "Repeat your branch and your unit.",
	"Do I need my ID?": "Don't you want to see my police ID?",
	"What about the blood test?": "Your people test everybody's blood. Why not mine?",
	"I'm coming out.": "All right. Detective coming out.",
	"{surname} is {right}. You're not {surname}.": "I met {surname}. {surname} is {right}. You're not.",
	"Fine. Put the handcuffs on.": "Handcuffs, for a cop. Fine. Go ahead.",
	"Don't you need my blood for the test?": "Shouldn't you take my blood first?",
	"Why don't you use a flashlight?": "Where's your flashlight, soldier?",
	"{surname} is {right}. What are you?": "I know that {surname} is {right}. What are you?",
	"No. I'm staying here.": "Negative. I don't leave my people.",

	# --- somebody who has lost their mind ---
	"Listen to me. Breathe. You're not alone.": "I'm a police officer. You're safe. Breathe with me.",
	"I'm going now.": "I'll come back and check on you.",

	# --- the people on the roof ---
	"What did he find?": "What did the soldier find when he went back?",
	"What was it like at the start?": "What did you see in the first days?",
	"Did the test help at the clinic?": "Did the clinic get the blood tests in time?",
	"How do you tell who is real?": "You've seen patients. How do you spot a false one?",
	"Could you fix the stairs?": "I need those stairs. Could you repair them?",
	"What did you eat?": "Six days in a kitchen. What did you live on?",
	"What does?": "Who looks up at you from down there?",
	"Will you be all right?": "Is somebody looking after you up here?",

	# --- to the quartermaster ---
	"I have what you asked for.": "Here's your delivery.",
	"I did what you asked.": "It's done. You can cross it off.",
	"What do you need, Lieutenant?": "What does the base need, Lieutenant?",
	"Is there anything I can do?": "What does the base need from me?",
	"What did you want me to get for you?": "Remind me what I'm out looking for.",
	"I can't do that for you.": "I have to drop that job. I can't get to it.",
	"What do the cameras show?": "Report on the cameras.",
	"What is in the storage?": "How are we doing on supplies?",
	"I'll do it.": "I'll handle that one myself.",
	"Not now.": "That has to wait.",
	"A first aid kit.": "Sign out a first aid kit for me.",
	"Something to eat and drink.": "I could use a meal and some water.",
	"Lend me one of your people.": "I'm taking one of your people with me.",
	"Nothing. Keep them running.": "Nothing for me. Keep the sensors running.",

	# --- to soldiers ---
	"I'm hurt. Can you look at my wound?": "I'm wounded. Can you take a look at it?",
	"I'm hurt. Can you help?": "I'm wounded. Do you know first aid?",
	"Take the blood test.": "Go ahead, take my blood. Same rules for everybody.",
	"How long until my blood test?": "How far down the line am I?",
	"Can you test me before the others?": "I have people waiting for me. Can you test me first?",
	"One of them in your line isn't human.": "Check your line. One of them isn't human.",
	"Is my blood test done?": "Do you have my result?",
	"I have the blood test kit.": "I recovered your blood test kit.",
	"How long does the blood test take?": "How long does your test take?",
	"I'm ready. Let's go up.": "I'm ready to go up.",
	"I want to help. What do you need?": "The NYPD can lend a hand. What do you need?",
	"What did you want me to do for you?": "Tell me again what your team needs.",
	"When does the helicopter leave?": "When does the helicopter take off?",
	"What about everybody else in the building?": "I have residents to protect. What about them?",
	"Fine. Put them on.": "I've put these on people for years. Go ahead.",
	"No. Not with my hands tied.": "No. I don't ride in handcuffs.",
	"How do I get out of here?": "What's the evacuation plan?",
	"Do you have anything to eat?": "Could you share a ration with the police?",
	"Who are you people?": "Which unit are you with?",
	"What happens on the ship?": "What happens to people once they're on your ship?",
	"What is that thing?": "What does the military know about that thing?",
	"What happened to the city?": "We lost contact with the city. What happened?",
	"How do you get people up there?": "How do you move people up to the roof?",
	"Can't we just take the stairs?": "Why can't I send people up the stairs?",
	"Stay here for now.": "Hold this position for me.",
	"How do I know a voice is yours?": "How do my people know it's really you calling?",
	"Are you looking for anybody in here?": "Which name comes first on your list?",
	"Who else have you found?": "Which residents have you found so far?",
	"You scout the lower floors alone?": "You patrol down there without a partner?",
	"Why don't we all climb down?": "Can't we take everybody down on the ropes?",
	"Aren't you afraid of that thing?": "You've faced that thing. Doesn't it scare you?",
	"What are you reading?": "What's the book?",
	"I found a spotlight.": "I got you a spotlight for the roof.",
	"Here is a repair kit.": "I found a repair kit for your helicopter.",
	"What is wrong with the helicopter?": "What's keeping your helicopter on the ground?",
	"Do you need anything?": "Can the police do anything for you up here?",
	"When do we leave?": "When do you fly us out?",
	"What is left in the helicopter?": "What supplies are left in the helicopter?",
	"Why do you stay on the roof?": "What keeps you on the roof? We need you downstairs.",
	"What does the city look like from the air?": "You've flown over the city. How bad is it?",
	"Doesn't she have a searchlight?": "Doesn't your helicopter have a searchlight?",
	"Is that a P12?": "That's a P12, isn't it? I carry one too.",
	"I'm sorry about Wells.": "I'm sorry about Wells. I've lost partners too.",
	"I'm sorry about Rynn.": "I'm sorry about Rynn. He was good at his job.",
	"Do you know how to do the test?": "Can you run the blood test without him?",
	"Take me out of here.": "My work here is done. Take me out.",
	"I'll bring it to you.": "If I find it, you get it from me.",
	"I can't promise that.": "I can't make you a promise on that.",
	"Where did {dead} die?": "Where was {dead} killed?",
	"I have {dead}'s dog tag.": "I recovered {dead}'s dog tag.",
	"I found ammunition for you.": "I have some ammunition for you.",
	"What happened in that fight?": "Give me a report on that fight.",
	"How much ammunition do you have?": "What's your ammunition count?",
	"Here is my ID. (Show it)": "NYPD. Here is my ID. (Show it)",
	"Here. (Hold it up to the peephole)": "NYPD. (Hold the ID up to the peephole)",
	"I don't have it on me.": "My ID is still at the base.",
	"And who are you?": "I'll need your name and unit too.",
	"Can I ask you something?": "Now I have some questions.",
	"Thank you.": "Thanks. Good luck out there.",
	"It's bad. People are dying down here.": "It's bad. We're losing people. Send everything.",
	"We're holding. Come down when you can.": "The checkpoint is holding. Come when you can.",

	# --- on the radio ---
	"Where are you?": "What's your location?",
	"I need help. I'm {here}.": "Officer needs assistance. I'm {here}.",
	"I saw it {where}, {when}.": "Confirmed sighting {where}, {when}.",
	"What do you need?": "What do you need from me?",
	"Who is this?": "Identify yourself.",
	"I'm on my way.": "Copy. I'm on my way to you.",
	"I'm {here}.": "My location is {here}.",
	"Everybody, report in.": "All units, report in.",
	"Has anybody seen it?": "All units, any sightings?",
	"(Let go of the button)": "(Over and out)",
	"I live here. I'm only a resident.": "NYPD. I'm the detective at the checkpoint here.",
	"I found this radio on a body.": "I took this radio from one of your dead.",
	# The family of floor 22, see FamilyTalk and TurnedDaughter.
	"Are your daughters all right?": "Are both of your daughters accounted for?",
	"What does Vanguard Security do?": "What exactly does Vanguard Security do, Mr. Vance?",
	"Have you called anybody for help?": "Who have you called for help so far?",
	"Your intercom is broken. I have some scrap for it.": "Your intercom is out. You can have some of my scrap.",
	"Keep your voices down in here.": "I heard you from the stairs. Keep your voices down.",
	"Come down to the police with me, all of you.": "Pack your things. All of you are coming down to our base.",
	"I'll look for {girl}.": "I'll find {girl}. You stay right here.",
	"What do I get if I bring {girl} back?": "If I bring {girl} back, you do what I tell you. Agreed?",
	"Which way did {girl} go?": "Which way did {girl} go? Think.",
	"That's not my problem.": "I don't have the people for a search.",
	"Come down to the police with me. Your daughters are safer there.": "Bring your daughters down to our base. It's safer.",
	"Lock the door, and keep her inside.": "Lock this door, and keep an eye on her.",
	"Whom are you guarding?": "Who are you protecting here?",
	"Where are the girls?": "Where are the two Vance girls right now?",
	"I'll take you home to your father.": "I'm a detective. Your father sent me. I'll take you home.",
	"What are you doing out here?": "Why aren't you at home with your father?",
	"Has anybody let you in?": "Did anybody open their door for you?",
	"Keep your voice down!": "Quiet, kid! Voice down!",
	"Not far now. Stay behind me.": "Stay right behind me, kid. We're almost there.",
	"Quiet! It can hear us!": "Not a sound, kid! It can hear us!",
	"You're on your own from here.": "I have to go. Hide, and stay quiet.",
	"Stay inside this time.": "You stay in this apartment. That's a police order.",
	"Come in, quick. You can stay for a while.": "Get in here, quick. You're safe with the police.",
	"No. Go away.": "I can't let you in. Go back to your father.",
	"How do I know you're human?": "Prove to me that you're human first.",
	"Quiet! It can hear you!": "Quiet out there, kid! It can hear you!",
	"Where have you been?": "Where have you been since you ran away?",
	"Who is waiting for you at home?": "Tell me who is waiting for you at home.",
	"Your mother is dead. What are you?": "I read the file. Your mother is dead. What are you?",
	"Come on, I'll take you home.": "Come on, kid. I'm taking you home.",
	"No. I can't take you with me.": "No. You're not coming with me.",
}

## The same questions to the troopers, who are young and look up to an experienced detective.
const TO_COPS := {
	"Have you seen that thing anywhere?": "Where did you last see that thing? Take your time.",
	"Come with me.": "You're with me, trooper. Stay close and watch.",
	"Go back to your post.": "You did fine. Go back to the base.",
	"Are you looking for anybody in here?": "Whose name is first on our list?",
	"What do you need?": "What are we short of?",
	"I'm hurt. Can you look at my wound?": "I took a hit. Can you close the wound?",
	"I found a signal flare. It's yours.": "I found a signal flare. Put it somewhere safe.",
	"How is the radio coming along?": "How far are you with the radio?",
	"I have the part for your radio.": "Here's the part for our radio.",
	"The person behind you is not human.": "Watch your back. The one behind you isn't human.",
	"I have a part for you. For the lights.": "Here's a part for our hall lights.",
	"What are the violet lamps for?": "Brief me on the violet lamps.",
	"About the UV lights.": "Let's talk about our UV lights.",
	"Is anybody coming to rescue us?": "Did we hear from anybody outside?",
	"Does your radio work?": "Is our radio working?",
	"How do I get onto the roof?": "How do we get onto the roof?",
	"Why are the stairs blocked?": "What's the situation on the stairs?",
	"Where do you take your people next?": "Where do we move next?",
	"Carry on.": "Good work, trooper. Carry on.",
	"Let me take over for a while.": "Take a break, kid. I'll do that for a while.",
	"What are you doing?": "What are you working on?",
	"What are you doing there?": "Walk me through it. What are you doing there?",
	"What happens when it works?": "Who do we call once it works?",
	"I'll leave you to it.": "I'll let you work.",
	"How do I know you're the police?": "Name and shield number, before I open.",
	"What do you need out there?": "What do you need out in the hall?",
	"I'm staying here.": "Go ahead without me. I'm staying here.",
	"Put one here.": "I want a UV light right here.",
	"You place them again.": "You decide where the lights go from now on.",
	"Good.": "Good. Leave it like that.",
	"I'll place all three myself.": "I'll set up all three on my own.",
	"Leave them where they are.": "They stay where they are.",
	"None of them.": "Not one of those. Leave them.",
	"Let's trade.": "Let me see your gear. We'll swap.",
	"There's something you should know.": "Listen up, trooper. New information.",
	"That's all.": "That's the briefing.",
	"Are you all right?": "Talk to me, trooper. Are you all right?",
	"I'm sorry about before.": "I was hard on you before. My mistake.",
	"That doesn't sound right.": "Think again, trooper. That doesn't add up.",
	"Did you hear anything nearby?": "Any noises on your watch? What did you hear?",
	"What's your name?": "Remind me of your name, trooper.",
	"Something else.": "Next point.",
	"I have a job for you.": "I have orders for you.",
}
## The same to the Lieutenant, who stands above me. What is missing here is what I say to the troopers.
const TO_BOSS := {
	"Have you seen that thing anywhere?": "Any news of that thing, Lieutenant? Where was it last?",
	"Are you looking for anybody in here?": "Who is first on our list, Lieutenant?",
	"What do you need?": "What are we short of, Lieutenant?",
	"What do you need, Lieutenant?": "What does the base need, Lieutenant?",
	"I'm hurt. Can you look at my wound?": "I took a hit, Lieutenant. Can you close the wound?",
	"I found a signal flare. It's yours.": "I found a signal flare, Lieutenant. It's yours.",
	"How is the radio coming along?": "How far along is the radio, Lieutenant?",
	"I have the part for your radio.": "I have the part for the radio, Lieutenant.",
	"The person behind you is not human.": "Lieutenant, step away. The one behind you isn't human.",
	"I have a part for you. For the lights.": "I have a part for the hall lights, Lieutenant.",
	"What are the violet lamps for?": "What are those violet lamps for, Lieutenant?",
	"About the UV lights.": "Can we talk about the UV lights, Lieutenant?",
	"Is anybody coming to rescue us?": "Did anybody outside answer us, Lieutenant?",
	"Does your radio work?": "Is our radio working yet, Lieutenant?",
	"How do I get onto the roof?": "What's our way onto the roof, Lieutenant?",
	"Why are the stairs blocked?": "How bad are the stairs, Lieutenant?",
	"Where do you take your people next?": "Where do we go next, Lieutenant?",
	"Carry on.": "That's all, Lieutenant. I'll get back to work.",
	"Let me take over for a while.": "Get some rest, Lieutenant. I can do that.",
	"What are you doing?": "What are you working on, Lieutenant?",
	"What are you doing there?": "What are you fixing there, Lieutenant?",
	"What happens when it works?": "Who do you want to call once it works?",
	"I'll leave you to it.": "I'll let you work, Lieutenant.",
	"I'm staying here.": "I'm staying here for now, Lieutenant.",
	"You place them again.": "The lights are your call again, Lieutenant.",
	"I'll place all three myself.": "Let me set up all three, Lieutenant.",
	"Leave them where they are.": "They're fine where they are, Lieutenant.",
	"Good.": "Good. I'd leave it like that.",
	"Let's trade.": "Can we swap some things, Lieutenant?",
	"There's something you should know.": "I have something to report, Lieutenant.",
	"That's all.": "That's my report, Lieutenant.",
	"Are you all right?": "Are you all right, Lieutenant?",
	"I'm sorry about before.": "I was out of line, Lieutenant. I apologize.",
	"That doesn't sound right.": "With respect, Lieutenant, that doesn't add up.",
	"Did you hear anything nearby?": "Did you hear any noises around here, Lieutenant?",
	"Something else.": "One more thing, Lieutenant.",
	"I have what you asked for.": "Here's what you asked for, Lieutenant.",
	"I did what you asked.": "It's done, Lieutenant.",
	"What did you want me to get for you?": "What was it you wanted from me, Lieutenant?",
	"I can't do that for you.": "I can't get to that job, Lieutenant.",
	"What do the cameras show?": "What's on the cameras, Lieutenant?",
	"What is in the storage?": "How much is left in the storage, Lieutenant?",
	"I'll do it.": "I'm on it, Lieutenant.",
	"Not now.": "Not right now, Lieutenant.",
	"A first aid kit.": "A first aid kit would help, Lieutenant.",
	"Something to eat and drink.": "A meal and some water, Lieutenant.",
	"Lend me one of your people.": "Can you spare a trooper for me, Lieutenant?",
	"Nothing. Keep them running.": "Nothing, Lieutenant. Those sensors help us all.",
}
const TO_ARMY := {
	"Who are you?": "NYPD. Who am I talking to?",
	"Come with me.": "I need you with me again.",
	"What are you doing?": "What's your job up here?",
	"Have you seen that thing anywhere?": "Any contact? Where was that thing last?",
	"There's something you should know.": "I have information for your team.",
	"I have what you asked for.": "I have what your team asked for.",
	"Let's trade.": "Your supplies for mine. Want to trade?",
	"Did you hear anything nearby?": "Did you pick up any noises close by?",
	"What's your name?": "Name and rank, please.",
	"Not yet.": "Not yet. I still have people in here.",
	"Are you all right?": "You lost somebody. Are you all right?",
	"That doesn't sound right.": "That doesn't add up, soldier.",
}

## Orders to a resident, and to an officer.
const ORDERS := {
	"follow": ["Stop that and stay close to me.", "Drop that. You're with me."], "power": ["Try to get the power back on.", "Get the power back up."],
	"food": ["Search for food. Only in open flats.", "Search the flats for food."], "water": ["Search for water. Check the bathrooms.", "Find us some water."],
	"bandages": ["Search for bandages and medicine.", "Bring back first aid supplies."], "parts": ["Search for spark plugs and metal scrap.", "We need plugs and scrap. Find some."],
	"batteries": ["Search for batteries.", "Collect every battery you can find."], "stay": ["Wait here. Shout if you see anything.", "Hold this position."],
	"home": ["You can go home now. Lock the door.", "Return to base."], "stairs": ["Help me clear the stairs.", "Get this furniture off the stairs."],
	"board": ["Nail this door shut.", "Board this door up."], "uv": ["Set up a UV light right here.", "I want a UV light on this spot."],
	"breach": ["Shoot the lock out of this door.", "Breach this door."],
	"supplies": ["Search for anything we can use.", "Bring in anything we can use."], "engine": ["Get the generator going again.", "Get that generator running."], "guard": ["Keep an eye on this place.", "Post yourself here. Nobody gets past."],
	"patrol": ["Walk the halls. Call me if you see anything.", "Patrol the halls and report back."], "return": ["Come back to me now.", "Fall back to me."],
	"scout": ["Scout that floor. Come back and tell me.", "Scout that floor and report back."], "bodies": ["Help me get the bodies out of here.", "Get those bodies out of here."],
}

## What somebody answers who has just heard me say so. It holds with or without the uniform.
const REPLIES := {
	"And you still walk around? You're braver than me.": "And you go back out there? You're braver than me.",
	"I hope so. I really do.": "I'm as certain as I can be. I really hope I'm wrong.",
	"You don't. Not until it's too late. That's the problem.": "The face opened. Before that there was nothing. That's the problem.",
	"One breath and your legs go. Not without a real mask.": "One breath and your legs go. Not without a real gas mask.",
	"Then hold your breath and don't stop. I wouldn't.": "Then tell them to hold their breath and not to stop.",
	"It isn't. Wrap it up before you drip through my hall.": "It doesn't look like it. Wrap that up before you go on.",
	"You don't look fine. But all right.": "If you say so. You don't look like it.",
	"Smart. Keep it that way.": "Understood. We'll help where we can.",
	"Not yet. I like the yet.": "You're working on it. That's good to hear.",
	"Then you were lucky.": "Then somebody told you wrong.",
	"The tank. God. No, you're right. I'll try it.": "From the tank. God. All right. I'll try it.",
	"Copy. Then it's real. Stay off that floor.": "Copy. Then it's real. Tell your people to stay off that floor.",
	"No? Maybe it's only me, then.": "Nobody reported it? Maybe it's only me, then.",
}

## What a trooper says to the detective, in place of what everybody else gets. They are young, not sure of much, and look up to me.
const FROM_COPS := {
	"Not today. Eat something and stay off the halls.": "Nothing today, Detective. I checked the list twice.",
	"We have what we need. For now. Ask me tomorrow.": "I think we have what we need, Detective.",
	"Understood. It isn't going away.": "Okay, Detective. I'll keep it on the list.",
	"Fine. You know where I am.": "Yes, Detective. I'll be here.",
	"Then somebody else has to. No hard feelings.": "All right, Detective. I'll ask somebody else.",
	"All right. Better you tell me now.": "Understood. Thanks for telling me, Detective.",
	"Three meals. Don't get killed over beans.": "Three meals. Please come back in one piece, Detective.",
	"They're in shock. You would be too. Leave them alone.": "They're in shock, Detective. I think. They only need some rest.",
	"I've heard that about eleven people this week. Ten of them were just scared.": "I've heard that about eleven people this week, Detective. Ten were only scared.",
	"Look at them. They can hardly walk. Step aside, please.": "Look at them, Detective. They can hardly walk.",
	"Another one? You're better at this than we are. Thank you.": "Another one? How do you do that, Detective?",
	"NYPD. You all right in there? We hold floor {floor}. There is room.": "Detective? Are you all right in there? We hold floor {floor}.",
	"Police. We're bringing people to floor {floor}. Do you want to come?": "Detective? We're heading back to floor {floor}. Are you coming?",
	"You don't. Look through the peephole when we walk off.": "Shield 4471, Detective. You can look through the peephole.",
	"Shield 4471. You can't check that either. Fair enough.": "Shield 4471, Detective. Did I do that right?",
	"Understood. Keep it locked. Floor {floor}, if that changes.": "Yes, Detective. We're on floor {floor} when you're ready.",
	"All right. Don't open for anybody. Not even for us.": "Okay, Detective. Keep that door locked, please.",
	"Anybody still alive on your floor?": "Detective, did you find anybody alive up there?",
	"Have you seen other residents? We need to know who's left.": "Detective, did you meet any residents? I'm keeping the list.",
	"Hold up. We're looking for other residents.": "Detective. Do you have a minute? It's about the residents.",
	"Quick question. Who else lives on your floor?": "Detective. Can you help me with the list?",
	"Good. Tell them to stay inside and answer when we knock.": "Good. I'll add them to the list and we knock there.",
	"All right. We check it anyway.": "Oh. I'm sorry. We'll look again anyway.",
	"Smart. Keep it that way.": "Yes, Detective. One floor at a time.",
	"Then do it quieter. Everything in here has ears.": "That was you, Detective? I nearly called it in.",
	"Then don't say it where everybody hears it.": "Yes, Detective. I didn't hear a thing.",
	"It isn't. Wrap it up before you drip through my hall.": "It doesn't look like nothing, Detective. Please get it wrapped.",
	"And you're still walking. Get it closed. Then keep away from people for a while.": "And you're still walking? Please get that closed, Detective.",
	"All right. If you do, tell us.": "Okay, Detective. I'll keep listening.",
	"Copy. Then it's real. Stay off that floor.": "Then it's real. Okay. I'll keep everybody off that floor, Detective.",
	"Do that. And keep your light off people's doors.": "Yes, Detective. I'll pass it on.",
	"I hope so. I really do.": "I'm pretty sure, Detective. I'd rather be wrong.",
	"You're bleeding. Hold up.": "Detective, you're bleeding.",
	"Hey. Whose blood is that?": "Detective? Is that your blood?",
	"Hold up. There's something you need to know.": "Detective. I think you should know something.",
	"Wait. I have bad news.": "Detective. I have bad news.",
}

## The same from the Lieutenant, who gives the orders.
const FROM_BOSS := {
	"Not today. Eat something and stay off the halls.": "Nothing today, Detective. Eat something. That's an order.",
	"We have what we need. For now. Ask me tomorrow.": "We have what we need for now, Detective.",
	"Understood. It isn't going away.": "All right. But it isn't going away, Detective.",
	"Fine. You know where I am.": "Fine, Detective. Don't make me ask twice.",
	"Then somebody else has to. No hard feelings.": "All right, Detective. I'll put somebody else on it.",
	"All right. Better you tell me now.": "Good that you tell me now, Detective.",
	"Three meals. Don't get killed over beans.": "Three meals. Don't get killed over beans, Detective.",
	"They're in shock. You would be too. Leave them alone.": "They're in shock, Detective. Let them rest.",
	"I've heard that about eleven people this week. Ten of them were just scared.": "I've heard that about eleven people this week, Detective. Ten were only scared.",
	"Look at them. They can hardly walk. Step aside, please.": "Look at them, Detective. They can hardly walk. Step aside.",
	"Another one? You're better at this than we are. Thank you.": "Another one? Good work, Detective.",
	"NYPD. You all right in there? We hold floor {floor}. There is room.": "Detective? Are you all right in there? We hold floor {floor}.",
	"Police. We're bringing people to floor {floor}. Do you want to come?": "Detective? I need you back on floor {floor}. Are you coming?",
	"You don't. Look through the peephole when we walk off.": "Look through the peephole, Detective. You know my face.",
	"Shield 4471. You can't check that either. Fair enough.": "Shield 4471, Detective. Good that you ask.",
	"Understood. Keep it locked. Floor {floor}, if that changes.": "Fine. But I need you on floor {floor}, Detective. Don't take long.",
	"All right. Don't open for anybody. Not even for us.": "Understood. Keep that door locked, Detective.",
	"Anybody still alive on your floor?": "Detective, did you find anybody alive up there?",
	"Have you seen other residents? We need to know who's left.": "Detective, did you meet any residents? I'm updating the list.",
	"Hold up. We're looking for other residents.": "Detective. A word about the residents.",
	"Quick question. Who else lives on your floor?": "Detective. I need you for the list.",
	"Good. Tell them to stay inside and answer when we knock.": "Good. I'll add them to the list and we knock there.",
	"All right. We check it anyway.": "I'm sorry to hear that. We'll look again anyway.",
	"Smart. Keep it that way.": "That's how we do it, Detective. One floor at a time.",
	"Then do it quieter. Everything in here has ears.": "That was you, Detective? Do it quieter next time.",
	"Then don't say it where everybody hears it.": "Then don't talk about it in the hall, Detective.",
	"It isn't. Wrap it up before you drip through my hall.": "It isn't nothing, Detective. Get it wrapped.",
	"And you're still walking. Get it closed. Then keep away from people for a while.": "Get it closed, Detective. Then stay away from people for a while.",
	"All right. If you do, tell us.": "All right. If you do, I want to know, Detective.",
	"Copy. Then it's real. Stay off that floor.": "Then it's real, Detective. Nobody goes to that floor alone.",
	"Do that. And keep your light off people's doors.": "Do that, Detective. And keep your light off people's doors.",
	"I hope so. I really do.": "I'm certain, Detective. I'd rather be wrong.",
	"You're bleeding. Hold up.": "Hold up, Detective. You're bleeding.",
	"Hey. Whose blood is that?": "Detective. Whose blood is that?",
	"Hold up. There's something you need to know.": "Detective. There's something you need to know.",
	"Wait. I have bad news.": "Detective. I have bad news.",
}

## What people say to a police officer in uniform. First the words that a stranger gets, then those for one.
const THEIRS := {
	# --- first meeting ---
	"Hey. I don't know you. Do you live here?": "Police? Are you here to help us?",
	"Wait. Who are you? I haven't seen you before.": "Officer, wait. I didn't know there were any police left.",
	"Hold on. You're a person, right? Who are you?": "Hold on, officer. Is that uniform real?",
	"You're not one of them. Say something. All right. All right.": "An officer. A real one. Say something. All right.",
	"Don't come closer. Fine. That's close enough.": "Police? Stop there. Let me see your badge. All right.",
	"A person. A real one?": "The police. Are you really the police?",
	"You again. Still in one piece.": "Officer. Still in one piece.",
	"What do you want now? You've done enough.": "What do the police want from me now? You've done enough.",
	"It's you. Good. I'm glad it's you.": "Officer. I'm glad it's you.",
	"Charming. You're the one who came to me.": "I pay taxes for that. You came to me, officer.",
	"Fine. Remember that when you need something.": "Yes, officer. Remember that when you need something.",
	"You don't know what that means. Thank you.": "From the police. Thank you. You don't know what that means.",
	"No. Two make twice the noise. I'm better off alone.": "No, officer. I'm better off alone. Two make twice the noise.",
	"With you? The last one who went along with somebody is lying in the hall.": "With the police? The last one who went along with somebody is lying in the hall.",

	# --- hello again, without a name ---
	"Hey. It's you. Good.": "Officer. It's you. Good.", "You again! I'm glad.": "You again, officer! I'm glad.", "There you are. You made it.": "There you are, officer. You made it.",
	"Oh, thank God. It's only you.": "Oh, thank God. It's only the police.", "Hey, you. Still in one piece?": "Officer. Still in one piece?",
	"You again.": "Officer. You again.", "Oh. It's you again.": "Oh. It's the police again.", "I know you. You're still alive.": "I know you, officer. You're still here.",
	"Still walking around, huh?": "Still on patrol, huh?", "You. We've seen each other before.": "Officer. We've seen each other before.",
	"You again. Stay over there.": "The police again. Stay over there.", "Oh no. Not you.": "Oh no. Not that cop.",
	"I remember you. Keep walking.": "I remember you, officer. Keep walking.", "You. Don't come any closer.": "I have nothing to say to the police. Stay there.",
	"Hey, you.": "Hey, officer.", "Oh, hi. Good.": "Oh, officer. Good.", "Hi. You all right?": "Officer. You all right?", "Hey. Take care, okay?": "Take care, officer.",
	"Hey.": "Officer.", "Hi.": "Hi, officer.", "Oh. Hi.": "Oh. Hello, officer.", "Hello.": "Hello, officer.", "Hey. Careful out here.": "Careful out here, officer.",

	# --- told to go ---
	"What? What did I do?": "What did I do, officer?",
	"What's your problem?": "Is there a problem, officer?",
	"Why are you looking at me like that?": "Am I in trouble?",
	"I have one too. So. Now what?": "I have one too, officer. So. Now what?",
	"Where to? There's no way out of here. You try it!": "Where to, officer? There's no way out of here!",
	"You're killing me. You know that? You're killing me.": "You're the police. You're supposed to help. You're killing me.",
	"No. You first!": "I don't care about your badge!",
	"Whoa. Whoa! Easy! What do you want?": "Whoa! Easy, officer! What did I do?",
	"Okay! Okay. Look. My hands are up.": "Okay, officer! Look. My hands are up.",
	"All right. I'm going.": "All right, officer. I'm going.",
	"You could have asked nicely. I'm gone.": "A please would have been enough, officer. I'm gone.",
	"I'm going! I'm going! Don't!": "I'm going, officer! Don't shoot!",
	"No. Who do you think you are?": "No. That badge means nothing any more.",
	"It's everybody's building. I'm staying.": "You can't order me around, officer. I'm staying.",
	"You don't scare me. Not after this week.": "Then arrest me. I'm staying.",
	"I live here. You leave.": "I live here, officer. You can't throw me out.",
	"This is my home. Where would I go?": "This is my home, officer. Where would I go?",
	"The police said I can stay. Ask them.": "Your own people said I can stay. Ask them.",
	"They brought me here. I'm not in anybody's way.": "Your officers brought me here. I'm not in the way.",

	# --- robbers ---
	"Stop there. Your food. All of it.": "Stop there, officer. Your food. All of it.",
	"Hands where I see them! What have you got to eat?": "Hands where I see them, cop! What have you got to eat?",
	"I don't want to hurt you. So give me the food.": "I don't want to hurt a cop. So give me the food.",
	"I said food. Now.": "I don't care about the badge. Food. Now.",
	"You heard me. What's in the bag?": "You heard me, officer. What's in the bag?",
	"Everybody says that.": "The police with nothing to eat? Sure.",
	"Stop right there. Gun, see it? On the floor. You give, I take, everybody lives.": "Stop right there, officer. See the gun? Down on the floor. I take your things, and everybody lives.",
	"Evening. Down on the floor, hands on your back. I only want your things.": "Evening, officer. This time you get down on the floor. I only want your things.",
	"I'll say it once more. The floor, or a bullet.": "I'll say it once more, cop. The floor, or a bullet.",

	# --- a gun in my hands ---
	"At least somebody up here is armed.": "Officer. I'm glad one of us has a gun.",
	"Is it on this floor? Is that why you have that out?": "Why is your gun out, officer? Is that thing here?",
	"Good. One of us should have one.": "Good. Keep that gun ready, officer.",
	"You got a gun? I'm glad it's you.": "I feel better with an armed officer here.",
	"Stay close with that, will you?": "Stay close with that gun, officer. Please.",
	"So that's how it is now.": "So that's how the police do it now.",
	"Are you going to shoot me with that?": "Are you going to shoot me, officer?",
	"Of course you have a gun.": "A cop with a gun out. Of course.",
	"Forget it. Keep your food.": "Forget it, officer. I didn't know you have a gun.",
	"Okay! My hands are up! Look!": "Okay, officer! My hands are up! Look!",
	"Whoa. Hands up. See? Nothing in them.": "Don't shoot, officer! See? Nothing in my hands!",
	"No, no, no. I didn't do anything!": "No, no, officer! I didn't do anything!",
	"Help! Somebody! They have a gun!": "Help! Somebody! The cop wants to shoot me!",
	"Help me! They're going to shoot!": "Help me! The police are going to shoot!",
	"Are you out of your mind? Get that out of my face!": "You're a cop! Get that gun out of my face!",
	"What is wrong with you?!": "You're supposed to protect us!",
	"Think about it. We both get hurt.": "Think about it, officer. We both get hurt.",
	"Take it. Take it all. Just don't shoot.": "Take it all, officer. Just don't shoot.",
	"I hope it finds you first.": "Robbed by the police. I hope it finds you first.",
	"I'll remember your face.": "I'll remember your badge.",
	"That was my food. You know what you just did?": "That was my food. And you call yourself police?",
	"Happy now? Never come near me again.": "Happy now, officer? Never come near me again.",
	"You could have asked. You could have just asked.": "You could have asked, officer. I would have shown you.",
	"Never do that again.": "Never do that again. I'm not a criminal.",
	"Okay! Okay! I'm going! Stop yelling!": "Okay, officer! I'm going! Stop yelling!",
	"Scream all you want. I'm staying.": "Then arrest me. I'm staying.",

	# --- soldiers ---
	"{name}. Navy corpsman, I'm in charge on the ground. I need a blood sample before you go near the helicopter. Keep your ID on you, keep your voice down, and don't touch anyone.":
		"{name}. Good to see the NYPD is still here. I'm the Navy corpsman in charge. You give a blood sample like everybody else before you go near the helicopter. Keep your ID on you.",
	"{name}, {room}. Marines. I clear the way, Doc does the medical. See him for your blood test.": "{name}, NYPD. Good, we can use another gun. We're Marines, I clear the way. See Doc for your blood test first.",
	"{name}, {room}. Marines. No blood test, no ride.": "{name}, NYPD. Marines. No blood test, no ride. That goes for cops too.",
	"I'm the pilot. You're {name}? You can wait up here, but stay clear of the tail. You don't board without a clean blood test.": "I'm the pilot. NYPD, right? You can wait up here, but stay clear of the tail. You don't board without a clean blood test.",
	"Did you see it on your way here?": "Officer, did you see it on your patrol?",
	"Any contact since we last talked? Sounds, tracks, anything.": "Any contact on your floors, officer? Sounds, tracks, anything.",
	"Again? You're all right, {name}.": "Again? You're all right, {name}, for a cop.",
}
## For whoever has not met me and sees the uniform, in place of what was written only for them.
const HELLO := ["Police? Here? Did somebody send you to get us out?", "An officer. Finally. Where have you been all week?", "Officer. I thought all of you had left the city.", "You're police. Thank God. Is it safe out here?"]

## What I tell others about that thing, by the keys of FindingsTalk.SAYS.
const FINDINGS := {
	"light": "Keep a light on it. Light hurts that thing.", "holes": "It gets in through vents and ceilings.", "noise": "It goes after noise. Keep it down.", "alone": "It goes for people who are alone. Stay in pairs.",
	"guns": "Gunfire drives it off, if you hit it often enough.", "faces": "It can look like a person. Trust nobody's face.", "fed": "After a kill it leaves people alone for a while.", "turns": "The dead can get up again. Stay away from bodies.",
	"screech": "If it screeches, it has seen you.", "sleeps": "It sleeps, at the same hours every day.", "calls": "It uses the intercom. Don't pick up.",
	"sun": "Sunlight burns it worse than any lamp. Keep the blinds open by day.", "uv": "UV light keeps it away. Set up every UV lamp you can find.",
	"cocoons": "Don't fire at the cocoons. It comes when one of them is hurt.",
}

## Soldiers on their channel, once I have said who I am.
const OVER_THE_AIR := "Copy, NYPD. Good to hear somebody is still holding. Go ahead."

const CALLED := "Detective %s"
const ME := "I'm Detective %s, NYPD."

const HEYS := ["Excuse me. Police.", "Police. Do you have a minute?", "Hello. NYPD. A few questions.", "Hold on a second, please. Police."]
const HEYS_TO_COPS := ["Trooper. A word.", "Over here, kid.", "Trooper. Got a minute?"]
const HEYS_TO_BOSS := ["Lieutenant. A word?", "Lieutenant. Do you have a minute?"]
const HEYS_TO_ARMY := ["NYPD. Got a minute?", "Soldier. A word.", "NYPD, coming up to you."]
const BY_NAME := ["%s. A word, please.", "%s. It's the police."]
const BY_NAME_TO_COPS := ["%s. A word.", "%s. Over here."]
const THREATS := ["Police! Stay where you are!", "NYPD! Stop right there!"]
const YELLS := ["NYPD! Anybody on this floor?!", "Police! If you can hear me, call out!", "This is the police! Is anybody there?!"]
const YELLS_BACK := ["NYPD! I hear you! I'm on floor %d!", "Police! Floor %d! Come to my voice!", "I hear you! Police, floor %d!"]
const OUT_OF_MY_FLAT := ["Police! Get out of my apartment! Now!", "You broke into a detective's apartment! Out!", "NYPD! You picked the wrong flat! Out!"]
const BYES := ["Stay safe. Lock your door.", "That's all. Stay inside.", "Thank you for your time. Stay safe."]
const BYE_TO_COPS := "Good work, trooper. Carry on."
const BYE_TO_BOSS := "Understood, Lieutenant."
const BYE_TO_ARMY := "Stay safe out there, soldier."


static func is_on() -> bool:
	return Careers.chosen == "police"


## Whether people can see that an officer stands in front of them.
static func shows(game: Game) -> bool:
	return is_on() and game.squad.gun_law._is_officer()


# --- my words ----------------------------------------------------------------------------------------------------------

## The Lieutenant, whom the detective cannot order around.
static func is_boss(whom: Person) -> bool:
	return whom is Officer and whom.data.get("head", false)


static func side(whom: Person) -> String:
	if whom is Officer:
		return BOSS if is_boss(whom) else COP
	return ARMY if whom is TurnedSoldier or whom is Soldier and whom is not Folk else ""


## `said` is what stands in the tree, before anything is filled in.
static func mine(said: String, whom: Person = null) -> String:
	if not is_on():
		return said
	var of := side(whom)
	if of == BOSS and TO_BOSS.has(said):
		return TO_BOSS[said]
	var own: Dictionary = TO_COPS if of in [COP, BOSS] else (TO_ARMY if of == ARMY else {})
	return own.get(said, MINE.get(said, said))


## The words of an answer in a tree. `boss` is what I say to the Lieutenant instead of `police`.
static func words_of(answer: Dictionary, whom: Person) -> String:
	if is_on() and answer.has("boss") and is_boss(whom):
		return answer.boss
	return answer.police if is_on() and answer.has("police") else mine(answer.say, whom)


# --- their words -------------------------------------------------------------------------------------------------------

## One of the lines that somebody would say, as they say it to me.
static func theirs(line: String, who: Person, game: Game) -> String:
	if not is_on():
		return line
	if who is Officer and FROM_COPS.has(line):
		return (FROM_BOSS if is_boss(who) else FROM_COPS)[line]
	if REPLIES.has(line):
		return REPLIES[line]
	line = THEIRS.get(line, line) if shows(game) else line
	return by_rank(line) if who.memory.get("knows_name", false) or who.memory.get("knows_rank", false) else line


## Whoever was told that I am a detective does not say officer to me any more. "An officer" is not me.
static func by_rank(line: String) -> String:
	return RegEx.create_from_string("(^|[.!?] |, |Hey |Hi )[Oo]fficer(?=[.,!?])").sub(line, "$1Detective", true)


## How a stranger begins, and what I answer. Nobody asks a police officer which floor they are from.
static func meeting(one: Person, good: Callable, rude: Callable) -> Dictionary:
	var game := one._game
	var number := PoliceTalk.home_floor(game)
	var others := game.alife.alive().any(func(who: Folk) -> bool: return who is Officer)
	var sees := shows(game)
	var from := "I'm a detective, NYPD. We hold a checkpoint on floor %d." % number if others else "I'm a detective, NYPD. The last cop in this building."
	var to_it := "Floor %d. I'll remember that. I thought you had all left." % number if others else "The last one? God. Then take care of yourself."
	if not sees:
		to_it = "You're police? You don't look like it. All right. " + ("Floor %d." % number if others else "Good to know.")
	return {says = ["I haven't seen a police officer all week. Where did you come from?", "You're really police? Are there more of you in the building?"] if sees else ["I haven't seen you before. Which floor are you from?", "You live here? I know most of the faces. Not yours."], answers = [
		Openers._to(from, to_it, func() -> void:
			one.memory.knows_rank = true
			good.call()),
		Openers._to("I'm making a list. Who else lives on this floor?", "People who keep their doors shut. Knock, and say that you're police." if sees else "A list? For whom? I don't give out names to strangers."),
		Openers._to("Did anybody get hurt here? Do you need help?", "Not me. But thank you. Nobody has asked me that all week.", good),
		Openers._bye("That's police business. Move along.", "Move along. Sure. Some things never change.", rude),
	]}


static func hey(whom: Person) -> String:
	var name := whom.first_name()
	var of := side(whom)
	if of == BOSS:
		return HEYS_TO_BOSS.pick_random()
	if name and randf() < 0.6:
		return (BY_NAME if of == "" else BY_NAME_TO_COPS).pick_random() % name
	return (HEYS_TO_COPS if of == COP else (HEYS_TO_ARMY if of == ARMY else HEYS)).pick_random()


static func bye(whom: Person) -> String:
	var of := side(whom)
	if of == BOSS:
		return BYE_TO_BOSS
	return BYE_TO_COPS if of == COP else (BYE_TO_ARMY if of == ARMY else BYES.pick_random())
