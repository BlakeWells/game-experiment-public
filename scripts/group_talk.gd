class_name GroupTalk
extends RefCounted
## The words of people who belong to one group, see Groups.

## Whoever leads them says what they are after from now on, by goal.
const GOALS := {
	"stock": ["Food first. We put something by for everybody.", "Listen. Whatever we find goes into one pile, and everybody eats.", "We need more in the drawers than one meal. That's the plan."],
	"hold": ["We make this place safe. Door, light, food. In that order.", "Nobody gets in here. That's what we work on now.", "This is our home. We close every hole in it."],
	"power": ["We get the power back. All of us.", "No more sitting in the dark. We see to that generator.", "The lights come back on. That's what we do next."],
	"wait": ["We have what we need. Now we sit tight and wait for help.", "We stay together and we stay quiet. Somebody will come."],
	"live_off": ["Others have enough. We take it from them.", "We look after ourselves. Only ourselves."],
	"seeks": ["There has to be a way out. We find it together.", "We look for a way out of here. Eyes open."],
	"down": ["We go down to the police. Together, or not at all.", "The police are down there. That's where we take everybody."],
	"up": ["We go up to the roof. All of us.", "The roof. That's where they fly people out. We go together."],
	"flare": ["We need a flare. Look everywhere.", "One flare, and they come for us. We find one."],
}
const REACHED := ["We did it. Look at us. We did it.", "That's done. All of us, together.", "See? It works when we do it together."]
## Two friends who do not want to share one flat. "{name}" is the other one's first name.
const ALLIES := ["Keep your own door, {name}. But we look out for each other. Deal?", "We don't have to live together to help each other, {name}.", "Then two homes, {name}, and one plan."]
const ALLIES_YES := ["Deal. If I find something, you hear of it.", "I can live with that. Yes.", "All right. I'm with you."]
const GIVES := ["We have more than we need. Take this.", "Nobody of ours goes hungry. Here.", "That's yours. We said everybody eats."]
## Somebody goes through the drawers of a faction, and one of its people sees it.
const THIEF := {"police": ["Hey! Hands off! That's a thief!", "Drop it! Somebody's in our supplies!", "Thief! Step away from there!"], "": ["Thief! Get away from that!", "Hey! That's ours!"]}
## At the door of a base, by whoever goes in all the same, and by whoever leaves it alone.
const RISKS := ["They'll shoot me if they see me. I'm starving anyway.", "In and out. Before anybody turns round."]
const LEAVES_IT := ["That's theirs. I'm not getting shot over a tin.", "People with guns live here. Not this door."]
