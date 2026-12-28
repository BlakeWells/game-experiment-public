class_name HandsetWords
extends RefCounted
## What the Mimic says on a hand radio, and what those answer who belong there. It sounds like them, but words come twice.

const ITS_TALK := {
	"police": ["Post, patrol. Hall is clear. Is clear.", "Copy. Copy that. All quiet. Quiet.", "Say again. Say again, who is there?", "Post. Where are you? Where are you, post?"],
	"army": ["Wells, Rynn. Radio check. Check.", "Copy. No contact. No contact here. Come up.", "Station calling, say again. Again.", "All quiet. All quiet. Where are you?"],
}
const ITS_HELP := {
	"police": ["Officer down. Officer down {where}. Need help. Help.", "I'm hit. {Where}. Come quick. Quick.", "Anybody on this channel. {Where}. Please. Please come."],
	"army": ["Man down {where}. Man down. Need a medic. A medic.", "I'm hit, I'm hit. {Where}. Come get me. Come get me.", "Any station. {Where}. I can't move. Can't move."],
}
const ASKS_IT := {
	"police": ["Unit calling, identify yourself.", "Who is this? Say your name.", "That's not one of ours. Nobody answers that."],
	"army": ["Station calling, identify yourself.", "Who's on this net? Name and unit.", "Nobody answer that. That's not one of us."],
}


## Its way to repeat somebody: the last words once more.
static func twice(line: String) -> String:
	var words := line.trim_suffix(".").trim_suffix("!").trim_suffix("?").split(" ", false)
	var last := " ".join(words.slice(-mini(2, words.size())))
	return "%s %s." % [line, BoardTalk._big(last)]
