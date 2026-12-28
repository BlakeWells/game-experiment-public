class_name Trading
extends RefCounted
## Giving things to people and getting things from them (`game.trading`). What they have to spare lies beside my own things
## in BagScreen, like in a drawer. Each thing has a worth. What I give counts for me, what I take counts against me, and
## what is left over once I am done is settled in reputation: given, it is a present that they remember (`gave` in
## Opinions); taken, it uses up what they thought of me. Nobody gets more than that is worth.
##
## With somebody of a group both count, what they think of me and my name with that group. Civilians have no group.
## What somebody can spare, and where it goes when they get something, is up to them: `to_trade`, `parts_with`, `is_given`
## and `owns` in Person, Soldier and Civilian.

## What one of it is worth to somebody who has none. Whatever is not in here is worth CLOTHES or OTHER, but things that
## stay with me for good (`keeps` in Item) and those in MINE are never given away.
const WORTH := {
	"mre": 28.0, "beans": 22.0, "open_beans": 22.0, "hot_beans": 24.0, "noodles": 14.0, "hot_noodles": 18.0, "burnt_food": 5.0,
	"water": 18.0, "whisky": 16.0, "cigarettes": 14.0, "matches": 3.0, "lighter": 5.0,
	"bandage": 14.0, "disinfectant": 14.0, "cloth": 2.0, "splint": 8.0, "medkit": 25.0, "trauma_kit": 40.0, "blood_bag": 25.0,
	"painkillers": 14.0, "beta_blockers": 12.0, "sleeping_pills": 8.0,
	"police_radio": 25.0, "army_radio": 25.0, "batteries": 10.0, "flashlight": 14.0, "penlight": 7.0, "can_wire": 6.0, "hand_torch": 12.0, "heavy_torch": 20.0, "glow_green": 6.0, "glow_orange": 6.0, "glow_blue": 6.0, "glow_pink": 6.0, "glow_uv": 6.0, "glow_spent": 0.0, "goggles": 35.0, "receiver": 10.0, "headphones": 4.0, "thermometer": 3.0, "motion_sensor": 12.0, "puck_light": 8.0, "led_strip_blue": 8.0, "led_strip_pink": 8.0, "led_strip_green": 8.0, "lantern": 16.0, "work_light": 18.0, "warning_lamp": 14.0, "usb_stick": 20.0, "tripod_camera": 14.0, "uv_stand": 20.0,
	"lockpick": 14.0, "scrap_metal": 4.0, "electric_scrap": 6.0, "rf_module": 20.0, "spark_plug": 25.0, "makeshift_plug": 14.0, "can_opener": 12.0, "repaired_plug": 16.0, "broken_plug": 6.0, "toolbox": 36.0, "field_kit": 28.0,
	"slat": 4.0, "short_rope": 5.0, "sheet_rope": 10.0, "sheet": 5.0, "trash_bag": 3.0, "curtain": 5.0, "grappling_hook": 18.0,
	"crowbar": 18.0, "fire_axe": 22.0, "kitchen_knife": 12.0, "shiv": 7.0, "welder": 20.0, "screwdriver": 10.0, "power_driver": 16.0,
	"flashbang": 30.0, "flare": 40.0, "p12": 45.0, "silencer": 35.0, "mp5": 60.0, "shotgun": 55.0, "p12_magazine": 16.0, "mp5_magazine": 20.0,
	"bullets_45": 1.2, "bullets_9mm": 1.0, "shells_12": 2.5,
	"gas_mask": 25.0, "filter": 12.0, "n95": 10.0, "face_mask": 12.0, "rag_mask": 3.0, "sewn_mask": 5.0,
	"body_armor": 35.0, "police_vest": 35.0, "navy_olive": 60.0, "navy_grey": 60.0, "navy_flight": 50.0, "duffel": 15.0, "police_pack": 18.0, "trek_pack": 14.0, "bag": 8.0, "tool_belt": 8.0,
	"sleeping_bag": 10.0, "alarm_clock": 4.0, "watch": 5.0, "staff_card": 15.0, "key_card": 25.0, "book": 4.0, "cleaner": 4.0, "sewing_kit": 6.0,
	"can": 0.0, "bottle": 0.0, "glass_shard": 0.0, "mug": 0.0, "jug": 0.0, "bowl": 0.0, "photo": 0.0,
}
const CLOTHES := 4.0
const OTHER := 2.0
const MINE := ["wallet", "id_card", "military_id", "phone", "passcode", "blood_kit", "repair_kit", "spotlight", "laptop"]
## What a group wants to be told about and not to find among other things: there is an answer of its own for it.
const ASKED_FOR := {"police": ["flare", "rf_module"]}
const CURES := ["bandage", "disinfectant", "medkit", "trauma_kit", "painkillers", "splint", "blood_bag"]
## What they want for their own things, compared to what they give for mine: a stranger, and somebody they trust.
const MARKUP := Vector2(1.4, 1.1)
## Each one of a kind that they have already makes another one worth so much less, but never below LEAST.
const HAS_ENOUGH := 0.85
const LEAST := 0.35
## Need makes it worth more: hungry or thirsty, hurt, and soldiers who ran out of cigarettes.
const NEEDY := 1.5
const HURT := 1.4
const SMOKERS := 1.8
## So many of the eight places are theirs, so that there is room for mine.
const SHOWN := 6
## Further away than this it is over.
const APART := 130.0
## Below this nothing is left over: a fair trade.
const EVEN := 0.5
const EQUAL := 3.0

## Who I trade with, or null.
var with: Person
var wares: Stash
## Theirs, as they lay there in the beginning: [{item, code, count}].
var _theirs := []
var _has := {}
var _markup := 1.0
var _purse := 0.0
var _game: Game


func _init(game: Game) -> void:
	_game = game


# --- beginning and end -------------------------------------------------------------------------------------------------

## The tree of a conversation with the question on top. What only pretends to be a person has to be asked as well: a missing
## question would give it away.
func talk_of(one: Person, tree: Dictionary) -> Dictionary:
	if tree.is_empty() or one is Civilian and one.is_robbing_me():
		return tree
	var ways: Array = [tree.start] if tree.start is String else tree.start.map(func(way: Array) -> String: return way[1])
	var all: Dictionary = tree.nodes.duplicate()
	if all.has("hello") and not "hello" in ways: # they began with something else, and come back to this
		ways.append("hello")
	for id: String in ways:
		var node: Dictionary = all[id]
		if node.get("ends", false) or node.get("answers", []).size() < 3:
			continue
		node = node.duplicate()
		node.answers = node.answers.duplicate()
		node.answers.insert(1, {say = "Let's trade.", to = "", do = ask.bind(one)})
		all[id] = node
	all.trades_not = {says = TradeTalk.REFUSES_FALSE if one is Convert else TradeTalk.REFUSES}
	return tree.merged({nodes = all}, true)


func ask(one: Person) -> String:
	if not can_trade(one):
		return "trades_not"
	begin.call_deferred(one) # once the conversation is over
	return ""


func can_trade(one: Person) -> bool:
	return one.mind != null and one is Soldier and one.is_fit_to_trade() and _opinion(one) > Opinions.HATES


func begin(one: Person) -> void:
	if with or not can_trade(one) or not CloseUp.can_open(_game) or _game.bag_screen.visible:
		return
	with = one
	_purse = purse_with(one)
	_markup = markup_at(standing_with(one))
	_has.clear()
	_theirs.clear()
	wares = Stash.new()
	wares.what = Names.shown(one)
	wares.reach = 0.0
	wares.visible = false
	wares._filled = true
	wares.set_meta("seen", true)
	_game.bag_screen.add_child(wares)
	for code: String in _pick(one.to_trade() if sells(one) else []):
		var item := Item.new(code)
		wares.items[_theirs.size()] = item
		_theirs.append({item = item, code = code, count = item.count})
	_follow()
	one.look_at_survivor()
	_game.bag_screen.open(wares)
	if not _game.bag_screen.visible:
		_forget()


## One of each kind first, then a second one, as far as there is room. The most valuable ones first.
func _pick(codes: Array) -> Array:
	var all := codes.filter(func(code: String) -> bool: return is_goods(Item.new(code)))
	all.sort_custom(func(a: String, b: String) -> bool: return base_worth(Item.new(a)) > base_worth(Item.new(b)))
	var chosen := []
	for round_no in 2:
		for code: String in all:
			if chosen.size() < SHOWN and chosen.count(code) == round_no and all.count(code) > round_no:
				chosen.append(code)
	return chosen


## Every frame: whoever has to go, goes.
func update() -> void:
	if with == null:
		return
	if not is_instance_valid(with) or not is_there():
		_game.bag_screen.close()
		return
	_follow()


func is_there() -> bool:
	return with.is_shown() and with.is_fit_to_trade() and absf(with.x - _game.survivor.world_x) < APART


func _follow() -> void:
	wares.global_position = Vector2(with.x, _game.survivor.position.y)


## BagScreen has closed.
func finish() -> void:
	if with == null:
		return
	var one := with
	var gifts := given()
	var bought := taken()
	var rest := net()
	var there := is_instance_valid(one) and one.is_out() and one.is_fit_to_trade()
	_forget(false)
	if not there: # what I gave lies on the floor, and nobody thinks anything of it
		for item: Item in gifts:
			Stash.drop(_game.level, item, _game.survivor.world_x)
	if is_instance_valid(one):
		for what: Dictionary in bought:
			one.parts_with(what.code, what.count)
	if there:
		var says := ""
		for item: Item in gifts:
			var special := one.is_given(item)
			says = special if special else says
			_game.favors.was_given(one, "food" if item.id in Civilian.FOOD else item.id)
		if rest > EVEN:
			_game.alife.social.did(_game.survivor, "gave", one, true, present_for(one, rest))
		elif rest < -EVEN:
			spend(one, -rest)
		if gifts or bought:
			_game.speech.say(TradeTalk.after(_game, one, says, gifts.size() > 0, bought.size() > 0, rest), one)
	_theirs.clear()
	wares.queue_free()
	wares = null


func _forget(all := true) -> void:
	with = null
	if all:
		_theirs.clear()
		wares.queue_free()
		wares = null


# --- reputation --------------------------------------------------------------------------------------------------------

func _opinion(one: Person) -> float:
	return one.mind.opinions.of("player")


func _name_with(one: Person) -> float:
	return _game.alife.social.name_with(one.faction) if Social.has_name(one.faction) else 0.0


func standing_with(one: Person) -> float:
	return _opinion(one) + _name_with(one)


## Whoever thinks badly of me, or belongs to people who do, lets me give and nothing else.
func sells(one: Person) -> bool:
	return _opinion(one) > Opinions.DISLIKES and _name_with(one) > Social.COLD


## So much of it can be spent.
func purse_with(one: Person) -> float:
	return maxf(0.0, standing_with(one)) if sells(one) else 0.0


## Both pay their share, so neither falls below nothing.
func spend(one: Person, much: float) -> void:
	var opinion := maxf(0.0, _opinion(one))
	var named := maxf(0.0, _name_with(one))
	if opinion + named <= 0.0:
		return
	much = minf(much, purse_with(one))
	one.mind.opinions.spend("player", much * opinion / (opinion + named))
	if named > 0.0:
		_game.factions.of(one.faction).feel(-much * named / (opinion + named) / 100.0)


static func markup_at(standing: float) -> float:
	return lerpf(MARKUP.x, MARKUP.y, clampf(standing / Opinions.TRUSTS, 0.0, 1.0))


## The more they got from somebody already, the less another present changes.
func present_for(one: Person, much: float, from := "player") -> float:
	var most: float = Opinions.KINDS.gave.most
	var room := maxf(0.0, most - one.mind.opinions.sum_of(from, "gave"))
	return room * (1.0 - exp(-much / most))


# --- what things are worth ---------------------------------------------------------------------------------------------

static func base_worth(item: Item) -> float:
	var about: Dictionary = Item.ALL[item.id]
	var worth: float = WORTH.get(item.id, CLOTHES if about.has("slot") else OTHER)
	if Item.STACKS.has(item.id):
		worth *= item.count
	elif Guns.holds(item.id) and not Guns.is_gun(item):
		worth *= 0.2 + 0.8 * item.rounds / Guns.holds(item.id)
	if about.get("sips", 0) > 0:
		worth *= float(item.sips) / about.sips
	if about.has("charge") and item.charge >= 0.0:
		worth *= 0.6 + 0.4 * item.charge
	if about.has("air"):
		worth *= item.air
	if item.is_broken:
		worth *= 0.5 if item.is_outfit() else 0.1
	return worth * (item.whole if item.is_outfit() else 1.0)


## Whether it changes hands at all.
func is_goods(item: Item) -> bool:
	return not item.id in MINE and (WORTH.has(item.id) or not Item.ALL[item.id].get("keeps", false)) and base_worth(item) > 0.0


## Food is food, and one thing against wounds is like the other.
static func kind_of(id: String) -> String:
	return "food" if id in Civilian.FOOD else id


## What makes it worth more to them right now.
static func need_of(one: Person, kind: String) -> float:
	var levels := one.needs.levels
	if kind in ["food", "water"]:
		return NEEDY if levels[kind] < 0.4 else 1.0
	if kind in CURES:
		return HURT if levels.health < 0.7 else 1.0
	return SMOKERS if kind == "cigarettes" and one.faction == "military" else 1.0


## What another one is worth to somebody who has `many` of that kind.
static func share_at(many: int) -> float:
	return maxf(LEAST, pow(HAS_ENOUGH, maxi(0, many)))


## Worth of the thing to somebody who has `many` of its kind.
func _worth(item: Item, many: int) -> float:
	var kind := kind_of(item.id)
	return base_worth(item) * need_of(with, kind) * share_at(many)


## How many they have of a kind, before anything changed hands.
func _had(kind: String) -> int:
	if not _has.has(kind):
		_has[kind] = with.owns(kind)
	return _has[kind]


## What lies there now and is mine.
func given() -> Array:
	return wares.items.filter(func(item: Item) -> bool: return item != null and not _theirs.any(func(one: Dictionary) -> bool: return one.item == item))


## What is no longer there and was theirs: [{code, count, item}].
func taken() -> Array:
	var all := []
	for one: Dictionary in _theirs:
		var left: int = one.item.count if one.item in wares.items else 0
		if left < one.count:
			all.append({code = one.code, count = one.count - left, item = Item.new(one.code)})
			if Item.STACKS.has(one.item.id):
				all[-1].item.count = one.count - left
	return all


## What I gave, less what I took. `also` and `without` are as if they had changed sides already.
func net() -> float:
	return _sum(given(), taken().map(func(one: Dictionary) -> Item: return one.item))


func _sum(gifts: Array, bought: Array) -> float:
	var many := {}
	var sum := 0.0
	for item: Item in bought:
		var kind := kind_of(item.id)
		many[kind] = many.get(kind, _had(kind)) - 1
		sum -= _worth(item, many[kind]) * _markup
	for item: Item in gifts:
		var kind := kind_of(item.id)
		sum += _worth(item, many.get(kind, _had(kind)))
		many[kind] = many.get(kind, _had(kind)) + 1
	return sum


func is_theirs(item: Item) -> bool:
	return _theirs.any(func(one: Dictionary) -> bool: return one.item == item)


## What changes when this one goes to the other side now: above 0 what I get for it, below 0 what it costs me.
func changes(item: Item) -> float:
	var gifts := given()
	var bought := taken().map(func(one: Dictionary) -> Item: return one.item)
	var before := _sum(gifts, bought)
	if item in wares.items:
		if is_theirs(item):
			bought.append(item)
		else:
			gifts.erase(item)
	elif is_theirs(item):
		bought.remove_at(bought.find_custom(func(one: Item) -> bool: return one.id == item.id))
	else:
		gifts.append(item)
	return _sum(gifts, bought) - before


## Why this cannot go to the other side, or "".
func refuses(item: Item) -> String:
	if not item in wares.items and not is_theirs(item):
		if item.id in ASKED_FOR.get(with.faction, []):
			return "They have been looking for that. I should tell them I have it."
		if item.id in MINE or not WORTH.has(item.id) and Item.ALL[item.id].get("keeps", false):
			return "I need to keep that."
		if not is_goods(item):
			return "They have no use for that."
		if item.inside.any(func(it: Item) -> bool: return it != null):
			return "I have to empty it first."
	var by := changes(item)
	if by < 0.0 and net() + by < -_purse - 0.01:
		return "That costs %d. I have %d to spend with them." % [ceili(-by), floori(_purse + net())]
	return ""


# --- words for BagScreen ------------------------------------------------------------------------------------------------

## "+12" or "-28" on a thing, or "" for what nobody wants.
func tag_of(item: Item) -> String:
	if not item in wares.items and not is_goods(item):
		return ""
	return "%+d" % _whole(changes(item))


## Never better than it is.
static func _whole(by: float) -> int:
	return floori(by + 0.001)


func standing_now() -> float:
	return standing_with(with)


func standing_after() -> float:
	var rest := net()
	return standing_now() + (present_for(with, rest) if rest > 0.0 else rest)


func summary() -> String:
	if not sells(with):
		return "They won't give me anything. I can still give them something."
	var now := roundi(standing_now())
	var then := roundi(standing_after())
	var what := "Reputation with them" if Social.has_name(with.faction) else "What they think of me"
	return "%s: %d." % [what, now] if now == then else "%s: %d, then %d." % [what, now, then]
