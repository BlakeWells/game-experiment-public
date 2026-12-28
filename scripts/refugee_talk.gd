class_name RefugeeTalk
extends RefCounted
## What the people on the roof have to say, each about one thing only. See Dialogue for how to read it.

const ALL := {
	"old": ["Harlan. They got me off a roof on Fourth. I asked them to go back for my wife. The young one did go back.", [
		["What did he find?", "He came up again and said she was not there. He was very pale. I didn't ask twice."],
		["What was it like at the start?", "The sirens stopped on the second day. I thought, good, they have it under control."]]],
	"nurse": ["Mabel. I worked nights at the clinic. If you cut yourself, clean it. Boil the water first.", [
		["Did the test help at the clinic?", "It came on day five, in a cooler, with a nice letter. There were two of us left to read it."],
		["How do you tell who is real?", "Real people are embarrassed when they cry. The other ones look whether it works."]]],
	"worker": ["Dov. I was in my kitchen for six days with a chair against the door. Then somebody knocked once and said what time it was.", [
		["Could you fix the stairs?", "With steel and a week, yes. I've looked at it. The whole flight has to be poured again. The elevator is the better bet."],
		["What did you eat?", "Dry rice. You can do that. You shouldn't."]]],
	"girl": ["Ines. Don't stand so close to the edge, it looks up sometimes.", [
		["What does?", "I don't know. Somebody down in the street with my brother's jacket. My brother has it on here. See?"],
		["Will you be all right?", "Reyes says there's a ship with beds. Real ones. I'm going to sleep until I'm thirty."]]],
}


static func of(look: String) -> Dictionary:
	var one: Array = ALL[look]
	var asks := []
	var nodes := {}
	for i in one[1].size():
		asks.append({say = one[1][i][0], to = "about_%d" % i, once = true})
		nodes["about_%d" % i] = {says = one[1][i][1]}
	asks.append({say = "Take care.", to = ""})
	nodes.first = {says = one[0], answers = asks}
	nodes.again = {says = ["The fire helps.", "Is it day already?", "You're still here. Good."], answers = asks}
	return {start = [["has_met", "again"], ["", "first"]], nodes = nodes}
