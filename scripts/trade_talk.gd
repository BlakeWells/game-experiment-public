class_name TradeTalk
extends RefCounted
## What people say once somebody has traded with them or given them something, see Trading. By group; "" is everybody else.

const REFUSES := ["Not with you.", "Not now."]
## What pretends to be a person has nothing, and does not want anything that one could carry.
const REFUSES_FALSE := ["I don't have anything with me right now.", "Maybe later. Come with me first."]

## `gift`: they got more than they gave, `spent`: the other way round, `fair`: about the same.
const AFTER := {
	"": {
		gift = ["For me? Thank you. I won't forget that.", "You don't know how much that helps.", "That's kind of you. Really."],
		spent = ["All right. Because it's you.", "Take it. You've earned it.", "Here. But I can't do that every day."],
		fair = ["That works for both of us.", "Fair trade.", "Good. We both needed that."],
	},
	"military": {
		gift = ["Appreciated.", "Good. We can use that.", "Thanks. That helps the team."],
		spent = ["It's yours. Use it well.", "That's what I can spare.", "Take it. You've earned it."],
		fair = ["Fair trade.", "That works for us."],
	},
	"police": {
		gift = ["Appreciated.", "Thanks. We're short on everything.", "That helps. Thank you."],
		spent = ["Take it. Don't waste it.", "You've earned it. Be careful out there."],
		fair = ["Fair enough.", "That works."],
	},
}


## Two people about a trade. {x} is what the first one offers, {y} what they want.
const OFFERS := ["I have {x}. I could use {y}.", "You have {y}? I'd give you {x} for it.", "{y} for {x}. What do you say?"]
const AGREES := ["Fine. Put yours down first.", "That's fair. Here.", "Deal. Slowly."]
const ASKS := ["Can you spare {y}? I have nothing to give for it.", "I'm out. Could I have {y}? You know me."]
const FAVOR := ["Because it's you. Here.", "Take it. You'd do the same.", "All right. But then we're even."]
const ASKS_IN_VAIN := {"food": "Do you have anything to eat? I'd trade for it.", "water": "Do you have any water? I'd trade for it.", "bandage": "I'm hurt. Do you have a bandage to trade?"}
const HAS_NONE := ["Nothing I can spare. I'm sorry.", "No. I have to keep what I have.", "Not today."]
## Soldiers and officers say it shorter.
const AGREES_DUTY := ["Deal.", "That works.", "Fair. Here."]
const FAVOR_DUTY := ["Here. Make it last.", "Take it."]


static func between(first: Soldier, second: Soldier, gives: Array, gets: Array, is_favor: bool) -> Array:
	var on_duty := second.faction in ["military", "police"]
	var line: String = (ASKS if is_favor else OFFERS).pick_random().format({x = in_words(gives), y = in_words(gets)})
	return [[first, line.left(1).to_upper() + line.substr(1)], [second, ((FAVOR_DUTY if on_duty else FAVOR) if is_favor else (AGREES_DUTY if on_duty else AGREES)).pick_random()]]


static func in_vain(first: Soldier, second: Soldier, kind: String) -> Array:
	return [[first, ASKS_IN_VAIN[kind]], [second, HAS_NONE.pick_random()]]


## "a bandage", "two cans of beans" would need a list, so what comes in several has none.
const SEVERAL := ["beans", "noodles", "matches", "batteries", "cigarettes", "painkillers", "beta blockers", "sleeping pills", "headphones", "night goggles", "gloves", "bullets", "shells", "scrap", "metal", "cloth", "disinfectant", "whisky", "food", "slippers", "shoes", "sneakers", "boots", "jeans", "trousers", "sweatpants", "overalls", "scrubs", "armor"]


static func in_words(codes: Array) -> String:
	if codes.size() == 2 and codes[0] == codes[1]:
		var one := Item.new(codes[0]).called()
		return "two bottles of water" if codes[0] == "water" else "two packs of " + one if one.ends_with("noodles") else "two cans of beans" if one.ends_with("beans") else "two of my %s" % one
	return " and ".join(codes.map(func(code: String) -> String:
		var one := Item.new(code).called()
		if SEVERAL.any(func(word: String) -> bool: return one.ends_with(word)):
			return "some " + one
		return ("an " if one.left(1) in ["a", "e", "i", "o", "u"] or one.begins_with("mp5") else "a ") + one))


## `special` is a node of SoldierTalk that has words of its own for what they got.
static func after(game: Game, one: Person, special: String, gave: bool, took: bool, rest: float) -> String:
	if special and one is not Folk:
		return (SoldierTalk.of(one.look).nodes[special].says as String).format(one.words())
	var words: Dictionary = AFTER.get(one.faction, AFTER[""])
	if gave and took and absf(rest) < Trading.EQUAL:
		return words.fair.pick_random()
	return (words.gift if rest > 0.0 else words.spent).pick_random()
