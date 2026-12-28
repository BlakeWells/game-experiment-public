class_name HoldingTalk
extends RefCounted
## What officers say when they ask for an ID, and to those in the cells. See Holding, and Dialogue for how a tree works.

const HALT := ["NYPD! Stop right there. ID.", "Police. Hold on. I need to see an ID.", "Stop. NYPD. Who are you? ID, slowly."]
const HALT_AGAIN := ["I said stop. ID. Now.", "Don't walk off. I need to see an ID."]
const ESCAPED := ["That's the one from the cell! Stay where you are!", "Hey! Who let you out? Hands on your head!"]
const CUFFS := ["Turn around. Hands behind your back. You come with us.", "Hands. Behind you. Nobody hurts you. You sit in a cell until we're sure."]
const IN_CELL := ["Twelve hours. If you still have a face by then, you get out. Your things are in the evidence locker.", "Sit down. Half a day. If you're a person, you walk. Your things stay with us until then."]
const WANTED := "I know that name. You stay in there for two days, and I'm being nice."
const LETS_ME_OUT := ["Twelve hours, same face. You're free to go. Here are your things.", "All right. You're a person. Out. These are yours."]
const LOCKED := ["You can't leave me in here.", "How long? How long do I sit in here?", "It's a cell. Okay. At least it locks."]
const LETS_OUT := ["A day in there, and you're still you. Come out. There's room for you.", "Door's open. You're one of us. Go and eat something."]
const SENDS_ROBBER_HOME := ["You're out. Rob one more person and I lose that key.", "Time's up. Go home, and keep your hands to yourself.", "Out. We remember your face now."]
const IS_OUT := ["I told you. I live here.", "Thank you. I think. Is there food?"]
const IN_THERE := ["In there. Sit down. One day.", "Cell's open. Go in, please. Nobody hurts you."]
## Who has an ID, and still sits there for some hours: they have seen what a face can do.
const CELL_FIRST := ["Okay. You sit in a cell for a few hours first. Everybody does now.", "You can come. But first a few hours behind bars. Some faces open.", "One rule. New people sit in a cell first. Four hours, then you eat with us."]
const CELL_ANSWERS := ["Four hours. Fine. As long as it locks.", "You think I'm one of them? Fine. Watch me.", "A cell. Okay. Better than out here."]
const IN_THERE_FIRST := ["In there. Four hours. Nothing personal.", "Sit down in there. If your face stays shut, you're out soon."]
const LETS_OUT_SOON := ["Four hours, same face. Come out. Welcome.", "Okay. You're a person. Door's open."]
## Food and water through the bars: the Lieutenant's own words, and a trooper's when she can't.
const BRINGS := ["Food and water. Nobody goes hungry in my cells.", "Eat. Slowly. There's more in eight hours.", "Here. I ate the same thing."]
const BRINGS_BANDAGE := ["Food, water, and a bandage. Keep that wound clean.", "Let me see that cut. Use this bandage, then eat."]
const BRINGS_TROOPER := ["Food and water. The Lieutenant says you eat too.", "Here's your food. Step back from the bars first."]
const AT_THE_BARS := ["The cells! Something is in the cells!", "That's the cell door. Guns up.", "It opened! In the cells!"]
const FREED := ["It's open? It's open. Thank you.", "The door. I'm out of here."]
## Residents: the question, and what they say to it, with their name. What only looks like one of them says the same.
const ASKS := ["NYPD. ID first.", "Police. Let me see an ID.", "Hold it. ID, please."]
const HAS_ONE := ["Here. %s. I live here.", "I have it. %s. Look, that's me."]
const HAS_NONE := ["I don't have it. %s. I live here, I swear.", "It's gone. I ran without my bag. %s."]
const NO_ID := ["No ID, then you sit in a cell until we're sure. One day. Stay behind me.", "Then I don't know who you are. You come with us, and we lock you up for a day. It's warm in there."]

const NODES := {
	"papers": {says = ["NYPD. Show me your ID. Slowly.", "Police. ID. Nobody walks around here without one."], answers = [
		{"say": "Here is my ID. (Show it)", "do": "sees_my_id", "to": "id_ok", "if": "has_my_id"},
		{"say": "Here. (Show somebody else's ID)", "do": "sees_no_id", "to": "id_other", "if": "has_other_id"},
		{"say": "It's in my flat. I can get it.", "do": "waits_for_my_id", "to": "id_later", "if": "may_get_my_id"},
		{"say": "I don't have one. I live here.", "do": "sees_no_id", "to": "id_none"},
	]},
	"cell": {says = ["You sit in a cell until we're sure. Hands behind your back.", "You come with us. Half a day behind bars. Turn around."], answers = [
		{"say": "Okay. (Let them handcuff me)", "do": "takes_me_in"},
		{"say": "No. Nobody locks me up.", "do": "leaves_me_out", "to": "cell_not"},
	]},
	"cell_not": {says = ["Then stay away from our doors. Next time I see you, we do this again.", "I'm not going to shoot you over it. But I'll remember your face. Go."], ends = true, answers = []},
	"id_ok": {says = ["{my_name}. Photo matches. Okay. You're a resident. What do you need?", "Let me see. {my_name}. That's your face. Good. Put it away."], answers_of = "hello"},
	"id_other": {says = "That's not your face.", ends = true, answers = []},
	"id_wanted": {says = "{my_name}. I know that name.", ends = true, answers = []},
	"id_none": {says = ["No ID. Then I don't know who you are, and you sit in a cell until I do.", "Everybody says that. No ID, you come with us."], ends = true, answers = []},
	"id_later": {says = "Go and get it. Come back with it. If I see you again without one, you sit in a cell.", ends = true, answers = []},
}
