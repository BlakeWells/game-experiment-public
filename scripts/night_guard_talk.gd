class_name NightGuardTalk
extends RefCounted
## All words for NightGuard and what he does, see DeedsOfNightGuard.

const HELLO := ["Building security. Hands where I can see them, and we'll get along.", "Security. If you live here, go home and lock your door.", "Easy. I'm the night guard here. Who are you visiting?"]
const TO_DETECTIVE := ["Detective. The halls are quiet so far.", "Evening, Detective. Scanner's still mine. Do you need me somewhere?", "Detective. Tell me where you want me."]
const WHO := "%s. I'm the night guard of this building. Fifteen years. Nobody told me to stop."
const MUMBLES := ["All quiet. Write it down. All quiet.", "Fifteen years, and nobody ever put a hand on that belt.", "Scanner, door, stairs. Scanner, door, stairs.", "They'd fire me for the pistol. If there was anybody left to do it.", "Twelve rounds in it. Count them again later."]
const LOST_YOU := ["Lost you. I'm going back to my post.", "I can't find you. You know where I stand."]

## At his posts, and at the end of a round.
const AT_SCANNER := ["Bags on the belt, please. Old habit.", "Nobody at the scanner. Good."]
const AT_DOOR := ["Police are behind me. I'm right out here.", "Door's covered."]
const ROUND_DONE := ["Round's done. All four halls are quiet.", "Every door on 20 is shut. That's how I like it."]

## Looking in on the officers: he says how it is, they answer.
const REPORTS := ["Security, checking in. The halls on 20 are quiet.", "It's Whitlock. Nothing at the scanner, nothing at your door."]
const SAW_IT := ["Security, checking in. That thing was on floor %d, %s.", "It's Whitlock. It's about the monster. Floor %d, %s."]
const HEARD_HIM := ["Good. Keep it that way.", "Copy. Thanks, Whitlock.", "Good to have you out there."]
const HEARD_BAD := ["Copy. Nobody stands alone in the dark tonight.", "Understood. You see it, you come in here."]
const OFFERS := ["Do you need anything done?", "Got a job for me?", "I have time. What do you need?"]
## A bed in the crew's room at the base: the Lieutenant or a detective asks him, and sends him home again.
const STAY_WITH_US := ["You sleep alone across the hall? Take a bunk in our crew room, Whitlock.", "Whitlock, there's a free bunk in the crew room. It's yours. I want you close."]
const STAYS_WITH_THEM := ["In the crew room? With the police? Yes, ma'am. I'll get my toothbrush.", "A door with four guns behind it. I'll take the bunk."]
const ASK_IN := "Stay in the crew room with us from now on."
const TELL_OUT := "Sleep in your own flat again. We need the bunk."
const COMES_IN := ["The crew room? Gladly, Detective. I still do my rounds.", "A bunk with you people. I'll sleep better, Detective."]
const GOES_OUT := ["Okay, Detective. Back to my own bed, then.", "Understood. You know which door is mine."]
const NO_JOB := ["Nothing right now. Hold the hall.", "Not today. Just be where you always are."]
const JOBS := {"food": ["We're out of food soon. Can you look for some?", "Food and water. Whatever you find."], "stairs": ["Watch the stairs for us for a while.", "Somebody should stand at the stairs. Can you?"]}
const TAKES_JOB := {"food": ["I'll go door to door. I know where people keep things.", "On it. You get what I find."], "stairs": ["Stairs. I'm on my way.", "Nobody comes down there without me seeing it."]}
const GETS_FOOD := ["Take this. You haven't eaten.", "Here. Eat something first."]
const GETS_ROUNDS := ["And take these for your pistol.", "Here, some rounds. Make them count."]
const NOBODY_UP := ["Nobody's in. I'll come back later.", "All out or asleep. Then later."]

## Doing the job, and bringing what he found.
const AT_STAIRS := ["Stairs are quiet.", "Nobody on the stairs. I'll wait a bit longer."]
const BRINGS := ["Here. That's what I found for you.", "Door to door, like I said. It's in the locker."]
const IS_THANKED := ["That helps. Thank you, Whitlock.", "Good work. We'll share it out."]
