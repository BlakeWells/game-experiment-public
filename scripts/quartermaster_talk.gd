class_name QuartermasterTalk
extends RefCounted
## What whoever runs the base of the police says about the storage and about errands, see Quartermaster. Short.

const REFUSES := "From you? No. Stay where I can see you."
const NOTHING := ["Not today. Eat something and stay off the halls.", "We have what we need. For now. Ask me tomorrow."]
const LATER := ["Understood. It isn't going away.", "Fine. You know where I am."]
const GIVES_UP := ["Then somebody else has to. No hard feelings.", "All right. Better you tell me now."]
const OWES := ["The shelves are empty. I owe you one.", "I have nothing to give you for it today. I'll remember it."]
const NOT_HERE := "Ask me when I'm back at the storage."

## `asks` for it, says something once I agree (`takes`), and `thanks` me. `note` is what stands in the phone.
const ERRANDS := {
	"radio": {
		asks = "Our two-way radio. One part is burnt out, the RF power module. There should be a spare in maintenance on 23. With that, we can call somebody.",
		takes = "RF power module. A flat metal thing with gold legs. Floor 23. Don't go loud.",
		note = "An RF power module for their two-way radio. It should be in maintenance on floor 23.",
		thanks = "That's it. That is actually it. Now we need a few quiet hours."},
	"plug": {
		asks = "The generator on this floor has no spark plug. Bring me one, or the scrap to build one.",
		takes = "A plug. Or two pieces of scrap metal and two of electrical scrap.",
		note = "A spark plug for the generator on floor {home}. Two pieces of scrap metal and two of electrical scrap will do as well.",
		thanks = "Good. That's our light."},
	"gear": {
		asks = "I have a {what} in the case and nobody free to set it up. It belongs {where}. Would you do it?",
		takes = "Here. Set it up {where}. It's on our computer already, so I see it the moment it stands.",
		note = "Set up their {what} {where}. It is connected already.",
		thanks = "I have it on the screen. Good spot. One thing less to be afraid of."},
	"smashed": {
		asks = "It has started to hit our cameras. One is scrap by now. Bring me another one, or three pieces of electrical scrap, and we have eyes again.",
		takes = "A tripod camera, or three pieces of electrical scrap. What's left of the old one still lies there.",
		note = "A tripod camera for the police, or three pieces of electrical scrap to build one. The Mimic smashed theirs.",
		thanks = "That will do. This one goes where it doesn't look."},
	"batteries": {
		asks = "Our motion sensors run dry, and I have no batteries left. Bring me two sets. I'll make it worth your while, you say how.",
		takes = "Two sets. Look in remotes, in toys, in anything with a lid.",
		note = "Two sets of batteries for their motion sensors. I can ask for a favor in return.",
		thanks = "Three more days that nothing walks past us. So. What do you want for it?"},
	"food": {
		asks = "We're going through the food too fast. Three meals. Anything in a can.",
		takes = "Three meals. Don't get killed over beans.",
		note = "Three meals for their storage. Any kind.",
		thanks = "Three. That's a day for all of us."},
	"water": {
		asks = "Water is running low. I need three full bottles.",
		takes = "Three bottles, full ones.",
		note = "Three full bottles of water for their storage.",
		thanks = "Good. Nobody has to drink from the pipe."},
	"medicine": {
		asks = "I'm short on first aid. Two bandages and a disinfectant. A whole kit is even better.",
		takes = "Check the bathrooms. People leave that behind.",
		note = "Two bandages and a disinfectant for their storage, or one first aid kit.",
		thanks = "That will keep somebody alive."},
	"metal": {
		asks = "There are vents on this floor that we can't close. I need three pieces of scrap metal.",
		takes = "Three pieces. Anything we can weld on.",
		note = "Three pieces of scrap metal, to close the vents on floor {home}.",
		thanks = "That's one hole less."},
	"guest": {
		asks = "There are people behind those doors who don't know we're here. Find one and send them down to us. Alive.",
		takes = "One person. Tell them floor {home}, and tell them to knock.",
		note = "Tell one resident about the police on floor {home}, so that they go there.",
		thanks = "They made it. They said you sent them."},
	"scout": {
		asks = "I have no word from floor {floor}. Walk every hall up there once, then come back and tell me.",
		takes = "Just look. Don't open anything for me.",
		note = "Walk through every hall of floor {floor}, then report to them.",
		thanks = "Good. That goes on the board."},
}

## The errand "medicine", once nothing at all is left.
const NO_FIRST_AID := "We're out of first aid. I can't treat anybody. Two bandages and a disinfectant, or a whole kit."

## The same to the detective. The first words say what it is about, then comes what there is and how long it lasts, and the
## detective says what to do about it, see Quartermaster.supply_talk.
const TO_DETECTIVE := {
	"food": ["Detective. A word about our supplies.", "Detective. We have to talk about the food."],
	"water": ["Detective. A word about our supplies.", "Detective. We have to talk about the water."],
	"medicine": ["Detective. A word about our supplies.", "Detective. We're low on first aid."],
	"batteries": ["Detective. A word about our supplies.", "Detective. The motion sensors run dry."],
	"radio": ["Detective. It's about the two-way radio.", "Detective. I know what our radio needs."],
	"plug": ["Detective. It's about the generator.", "Detective. We have no spark plug."],
	"gear": ["Detective. I have something to set up.", "Detective. I need a pair of hands for our gear."],
	"smashed": ["Detective. We lost a camera.", "Detective. It's about our cameras."],
	"metal": ["Detective. It's about the vents.", "Detective. We have open vents on this floor."],
	"guest": ["Detective. It's about the residents.", "Detective. There are people up there who don't know about us."],
	"scout": ["Detective. We're blind on floor {floor}.", "Detective. I have no word from floor {floor}."],
}
const NONE_LEFT := {"food": "There is no food left in the storage. Not one meal, for %d of us.", "water": "There is no water left in the storage. Not one bottle, for %d of us."}
const LEFT := {"food": "%d meals in the storage, for %d of us. That's %s.", "water": "%d bottles of water in the storage, for %d of us. That's %s."}
const FIRST_AID := "%d first aid kits and %d bandages, for %d of us. One bad night and that's gone."
const NO_BATTERIES := "The motion sensors run dry within hours, and there isn't one battery in the storage."
const HOW := " How do we handle it?"
const RATIONED := " And that's with everybody on short rations."
const KIND := {"food": "food", "water": "water", "medicine": "first aid", "batteries": "batteries", "plug": "a spark plug", "metal": "scrap metal"}
const SENDS := ["%s is on the way. I'll tell you when I hear something.", "Good. %s goes now. Give it a few hours."]
const SENDS_NOT := "%s can't go right now. Somebody else, or it waits."
const RATIONS := {"food": "One meal a day for everybody, then. They'll be tired, and they'll complain. To me.", "water": "Half a bottle at a time, then. They won't like it. Neither do I."}
const RATIONS_END := "Good. They'll be glad to hear that."
const ASKS_LATER := ["Understood. I'll ask again later, Detective.", "All right. Not too long, Detective."]
const BOSS_ASKS_LATER := ["Think fast, Detective. I'll ask again.", "All right. But I want an answer today, Detective."]
## Somebody who was sent for it is back.
const BACK := "Detective. %s is back."
const BACK_WITH := "%s is back and brought %s. It's in the storage."
const BACK_WITHOUT := "%s is back with empty hands. The flats around here are picked clean."
const PUTS_AWAY := ["%s. It goes into the storage.", "Back. %s, for the shelves."]
const FOUND_NOTHING := ["Nothing. Somebody was there before me.", "Empty hands. Sorry, Lieutenant."]

## What I can have for the batteries.
const FAVORS := {medkit = "Take it. I hope you won't need it.", food = "Here. Eat it before somebody asks where it went.", officer = "{who} walks with you for a while. Bring them back to me in one piece.",
	nothing = "Then I owe you. I don't forget that.", nobody = "I can't spare anybody right now. Ask for something else."}

## Residents who are told about the base.
const SENT_BACK := "Anything else?"
const GOES := ["The police? Here in the building? Then I'll try.", "Floor by floor, then. Okay. Thank you."]
const STAYS := ["That's a long way down. I don't know.", "And who says they're still alive? No."]


static func pays(what: Array) -> String:
	var names := []
	for id: String in what:
		names.append(TradeTalk.in_words([id]))
	return "This is yours: %s." % " and ".join(names)


static func stock(meals: int, bottles: int, kits: int) -> String:
	return "%d meals, %d bottles, %d first aid kits. Some of that I can trade. Ammunition I can't." % [meals, bottles, kits]


## The same to the detective, who eats from it.
static func report(meals: int, bottles: int, kits: int) -> String:
	return "%d meals, %d bottles, %d first aid kits, Detective. Take what you need." % [meals, bottles, kits]


## How long something lasts, in words that somebody says.
static func lasts(days: float) -> String:
	if days < 0.75:
		return "not even a day"
	return "about a day" if days < 1.5 else "about %d days" % roundi(days)
