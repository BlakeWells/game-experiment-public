class_name EscapeTalk
extends RefCounted
## What residents say about getting out of here: what they have read, what they make of it, and to whom they pass it on. They
## only say what they know, see Escape.

## In front of a note, by the first thing it tells.
const READS := {
	"police": ["Police. There are police in this building.", "NYPD. They are still here. Somebody is still here.", "Read it again. Police. A whole checkpoint."],
	"evacuation": ["They take people out. From the roof.", "Helicopters. So that's what they are doing up there.", "An ID. I need my ID."],
	"flare": ["A flare. They come for a flare.", "One flare. That's all it takes?"],
	"flares_on_roof": ["One flare. In the red locker. On the roof.", "So there is one left. Up there."],
	"flare_left": ["A flare. Somebody hid a flare.", "So that's where it went."],
	"": ["Somebody wrote this for us.", "So that's how it works."],
}
## They have made up their minds.
const DECIDES := {
	"seeks": ["There has to be a way out of here. I'm going to look.", "I'm not dying in this building. I'll find a way."],
	"stays": ["I'm not going out there. I stay behind my door.", "Let the others go. My door is shut and it stays shut.", "Every one who went out there is dead. I'm staying."],
	"down": ["Then I go down to them. Slowly. Food first.", "The police. That's where I'm going.", "Floor by floor. I look first, then I move. I can do that."],
	"up": ["Then I have to get up there. To the roof.", "The roof. When I have enough to eat I'm going up.", "Up. That's the way out."],
	"flare": ["Somebody must have a flare. I'll find one.", "One flare and they come. It has to be somewhere."],
}
## To somebody else, by what it is. {room} is where the police are.
const TELLS := {
	"police": ["Listen. The police are in the building. {room}.", "There's a police checkpoint. {room}. They take people in.", "You know there are cops in here? {room}."],
	"evacuation": ["They fly people out. From the roof. You need an ID.", "The Navy takes people. Helicopters, on the roof. I'm serious."],
	"flare": ["They come if you light a flare on the roof. A signal flare. Do you have one?", "If you see a flare anywhere, take it. That's how you call them."],
	"flares_on_roof": ["There's one flare left. Red locker, on the roof. The door up there wants a card.", "Don't look for a flare down here. The last one is on the roof."],
	"flare_left": ["Somebody hid a signal flare. {room}. I read it.", "You want a flare? {room}. That's what it says."],
	"card": ["The door to the roof wants a card. I stood in front of it.", "I was up at the roof door. It's steel, and it wants a card."],
}
const FROM_POLICE := ["NYPD. We have a checkpoint. {room}. Come there if you can.", "There's a safe room. {room}. Bring your ID and keep quiet on the stairs."]
const NO_ROOM := "Farther down"
const BELIEVES := ["Is that true?", "I hope you're right.", "Then somebody is still doing something.", "All right. I'll remember that."]
const DOUBTS := ["Who told you that? I don't believe it.", "People say a lot of things.", "And why are you still here, then?"]
## What the one who told it is going to do.
const GOES := {
	"down": ["I'm going there. As soon as I have enough to eat.", "I'm on my way down. One floor at a time."],
	"up": ["I'm going up there. Not today. Soon.", "I want to be up there when they come."],
}
const SCOUTS := ["Quiet. I could stay here for a night.", "All right. This floor next.", "Nobody. Good. Then I get my things."]
const NO_PLACE := ["Nowhere to stay on this floor.", "All locked. I can't sleep in the hall."]
const WORKS := ["It moves. A little.", "Come on. Come on.", "Too loud. This is much too loud."]
const OPENED := ["It's open. It's really open.", "Through. Now quick."]
const ARRIVES := ["Hello? Don't shoot! I'm a person! I live here!", "Police? Please. I read your note. Let me in."]
const NOBODY_HERE := ["There's nobody here. They're gone.", "Hello? ... No. No, they said they'd be here."]
const NEEDS_CARD := ["A card. It wants a card. All this way for a card.", "Steel. And a card reader. Then the hard way."]
const ON_ROOF := ["The sky. I forgot how big it is.", "I'm up. I'm really up here. Now come."]
## Up there, and the locker is empty.
const NONE_LEFT := ["No flare. All this way, and no flare.", "It's empty. They fly past and they don't even look."]
const LIGHTS := ["Here! We're here! Please see it!", "Burn. Burn. Somebody look up here!"]
const NO_FLARE := ["No flare in here.", "Nothing. The next one, then."]
const FOUND := ["There it is. A flare. A real one.", "I have it. I have the flare."]
const GONE := ["It's gone. Somebody was here before me.", "Nothing. Somebody took it."]
const RED_LOCKER := ["On the roof. The last one is on the roof."]


static func tells(game: Game, one: Folk, key: String) -> String:
	var room: String = Escape._room_of(game, one, key)
	var lines: Array = FROM_POLICE if one is Officer else TELLS[key]
	if key == "flare_left":
		var hides := FlareClue.called(room) if Building.ROOMS.has(room) else NO_ROOM
		return (lines.pick_random() as String).format({room = hides.left(1).to_upper() + hides.substr(1)})
	return (lines.pick_random() as String).format({room = game.left_notes.room_words(room).left(1).to_upper() + game.left_notes.room_words(room).substr(1) if room else NO_ROOM})
