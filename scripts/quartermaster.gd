class_name Quartermaster
extends RefCounted
## Whoever runs the base of the police (`game.alife.quartermaster`): Lt. Kowalski, and after her the next officer on the
## roster who is still alive. That one trades out of the storage and not only out of a bag, and has work for the survivor:
## one errand at a time, picked by what they are really short of. Everything is real. What is brought lies in a drawer
## afterwards, and what is paid comes out of one. The words are in QuartermasterTalk.
##
## A new errand is a line in ERRANDS, words for it in QuartermasterTalk.ERRANDS, and a line in `_is_needed`.

## In this order: the first one that is needed is asked for. `needs` is what to bring, any one of its lines will do.
## `gives` is the pay, of which `many` come out of the storage, as far as it has them.
const ERRANDS := {
	"radio": {needs = [{"rf_module": 1}], gives = ["medkit", "mre", "batteries", "water"], many = 4},
	"plug": {needs = [{"spark_plug": 1}, {"repaired_plug": 1}, {"makeshift_plug": 1}, {"broken_plug": 1, "electric_scrap": 1}, {"scrap_metal": 2, "electric_scrap": 2}], gives = ["medkit", "batteries", "mre", "water"], many = 2},
	"food": {needs = [{"food": 3}], gives = ["medkit", "batteries", "painkillers", "disinfectant", "filter"], many = 2},
	"water": {needs = [{"water": 3}], gives = ["mre", "beans", "noodles", "medkit", "batteries"], many = 2},
	"medicine": {needs = [{"bandage": 2, "disinfectant": 1}, {"medkit": 1}, {"trauma_kit": 1}], gives = ["mre", "beans", "water", "batteries", "noodles"], many = 2},
	"smashed": {needs = [{"tripod_camera": 1}, {"electric_scrap": 3}], gives = ["medkit", "mre", "water", "bandage"], many = 3},
	"batteries": {needs = [{"batteries": 2}], gives = [], many = 0},
	"gear": {gives = ["mre", "water", "batteries", "medkit"], many = 2},
	"metal": {needs = [{"scrap_metal": 3}], gives = ["water", "beans", "noodles", "mre"], many = 1},
	"guest": {gives = ["medkit", "mre", "batteries", "water"], many = 2},
	"scout": {gives = ["mre", "water", "batteries", "glow_green"], many = 2},
}
## They are short of it below so many.
const LOW := {"food": 7, "water": 7, "medkit": 4}
## What lies on the shelves besides the food, the water and the first aid kits of Police.SUPPLIES. No ammunition: nobody
## gets any of that, and they do not get more of it either.
const SHELVES := {"batteries": 2, "bandage": 2, "disinfectant": 1, "painkillers": 1, "filter": 1, "n95": 1, "hand_torch": 1, "glow_green": 2, "cigarettes": 1}
## What was in the drawers before and makes room for that.
const LITTER := ["can", "sheet", "matches", "candle", "penlight", "puck_light"]
## So much of it is never for sale. What they need for the generator and the vents is not either.
const HOLDS_BACK := {"food": 4, "water": 4, "medkit": 2}
const NOT_FOR_SALE := ["flare", UvLamps.ITEM, WatchGear.CAMERA, WatchGear.SENSOR, "roof_card", "nypd_keycard", "spark_plug", "makeshift_plug", "scrap_metal", "electric_scrap", "rf_module", "dog_tag", "repaired_plug", "broken_plug", "toolbox", "field_kit"]
## Hours until the same is asked for again.
const AGAIN := 20.0
const FLOORS_UP := 3
## What an officer looks for when one is sent for it, as in Orders.ALL, how many floors away they go, and how many
## hours nobody asks again while they are out.
const SENT_FOR := {"food": "food", "water": "water", "medicine": "bandages", "batteries": "batteries", "plug": "parts", "metal": "parts"}
const REACH := 3
const OUT_FOR := 12.0
## It is rationed: for so many hours at most, or until there is enough again. They use so much of it then, and
## tire so much faster.
const RATIONED_FOR := 48.0
const SHORT := 0.6
const TIRES := 1.25
## The detective said "not now": hours until the next try.
const LATER := 4.0
const TITLE := "For the police"

## The one that is open, or "".
var open := ""
## By errand: when it was done.
var done_at := {}
var helped := 0
## For "scout": the floor, and which of its halls I have been in since. For "guest": who came because I sent them.
var floor_no := 0
var halls := {}
var guest := ""
## For "gear": where it goes (WatchGear.SPOTS), and the number on it.
var spot := ""
var tag := 0
## By errand: until what hour somebody is out for it. And who came back last, {who, name, things}, until the detective heard it.
var out := {}
var back := {}
## "food" and "water": until what hour they are rationed.
var rationed := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game


## Once, at the beginning, after Police.fill_storage.
func fill_shelves() -> void:
	if Police.for_this_game().is_empty():
		return
	var shelves := _game.place_called(Police.storage()).get_children().filter(func(node: Node) -> bool: return node is Stash and node.name in [&"Storage", &"Storage2", &"Crates", &"Locker"])
	for id: String in SHELVES:
		for i in SHELVES[id]:
			for shelf: Stash in shelves:
				var at := shelf.items.find(null)
				if at < 0:
					at = shelf.items.find_custom(func(item: Item) -> bool: return item.id in LITTER)
				if at >= 0:
					shelf.items[at] = Item.new(id)
					shelf.changed()
					break


# --- who it is ---------------------------------------------------------------------------------------------------------

## Null once nobody of them is left.
func head() -> Officer:
	var all := _game.alife.alive().filter(func(one: Folk) -> bool: return one is Officer)
	var first := all.filter(func(one: Officer) -> bool: return one.data.get("head", false))
	return first[0] if first else all[0] if all else null


func is_head(one: Person) -> bool:
	return one is Officer and one == head()


## In the storage, or at their desk a door away from it.
func is_at_storage(one: Officer) -> bool:
	return one.living() is Duty and one.place in [one.living().home_path(), one.living().store_path()]


func _duty() -> Duty:
	var one := head()
	return one.living() as Duty if one else null


# --- the storage, for Trading -------------------------------------------------------------------------------------------

## What can be had, by code.
func for_sale(one: Officer) -> Array:
	var left := {}
	var all := []
	if is_at_storage(one):
		for item: Item in _stored():
			var kind := Trading.kind_of(item.id)
			left[kind] = left.get(kind, 0) + 1
			if left[kind] > HOLDS_BACK.get(kind, 0) and not item.id in NOT_FOR_SALE and not Guns.is_gun(item) and not Item.STACKS.has(item.id):
				all.append(item.code())
	return all


func _stored() -> Array:
	var all := []
	for drawer: Stash in _duty().drawers() if _duty() else []:
		all.append_array(drawer.items.filter(func(item: Item) -> bool: return item != null))
	return all


func count(kind: String) -> int:
	return _stored().filter(func(item: Item) -> bool: return Trading.kind_of(item.id) == kind).size()


## One of it out of a drawer.
func take_out(code: String) -> bool:
	for drawer: Stash in _duty().drawers() if _duty() else []:
		for i in drawer.items.size():
			if drawer.items[i] and drawer.items[i].code() == code:
				drawer.items[i] = null
				drawer.changed()
				return true
	return false


## The first drawer that has room, or null.
func with_room() -> Stash:
	for drawer: Stash in _duty().drawers() if _duty() else []:
		if null in drawer.items:
			return drawer
	return null


## Into the first drawer with room for it. False when all are full.
func put_in(item: Item) -> bool:
	if item.id == "burnt_food": # they count what they have
		item = Item.new("beans")
	for drawer: Stash in _duty().drawers() if _duty() else []:
		if null in drawer.items:
			drawer.items[drawer.items.find(null)] = item
			drawer.changed()
			return true
	return false


# --- errands ------------------------------------------------------------------------------------------------------------

## The tree of a conversation with what there is to say about it.
func talk_of(one: Officer, tree: Dictionary) -> Dictionary:
	if not is_head(one):
		return tree
	var asks := func(what: Callable) -> Callable: return func() -> Dictionary: return what.call(one)
	var mine := [
		{say = "I have what you asked for.", topic = "Trade", to = "", do = asks.call(hand_over), "if" = has_goods, keeps = true},
		{say = "I did what you asked.", topic = "Tell", to = "", do = asks.call(hand_over), "if" = is_ready, keeps = true},
		{say = "What do you need, Lieutenant?" if one.is_player_police() and one.data.get("head", false) else "Is there anything I can do?", topic = "Ask", to = "", do = asks.call(offer), "if" = func() -> bool: return open == ""},
		{say = "What did you want me to get for you?", topic = "Ask", to = "", do = asks.call(remind), "if" = func() -> bool: return open != ""},
		{say = "I can't do that for you.", topic = "Tell", to = "", do = asks.call(give_up), "if" = func() -> bool: return open != "" and not has_goods() and not is_ready()},
		{say = "Let's plan what we do next.", topic = "Tell", to = "", do = asks.call(_game.alife.briefing.goes_through), "if" = func() -> bool: return one.is_player_police() and CopTalk.is_boss(one)},
		{say = "What do the cameras show?", topic = "Ask", to = "", do = func() -> Dictionary: return _says(GearTalk.report(_game)), "if" = func() -> bool: return Flats.exists(WatchGear.room())},
		{say = CleaningTalk.MY_ASK, police = CleaningTalk.MY_ASK_AS_COP, topic = "Ask", to = "", do = asks.call(sees_to_cleaning), "if" = func() -> bool: return one.living() is Duty and DeedsOfCleaning.dirt(one.living()) > 0},
		{say = "What is in the storage?", topic = "Ask", to = "", do = asks.call(inventory)},
		{say = "We can drop the rations, Lieutenant." if CopTalk.is_boss(one) else "No more rations. Everybody eats and drinks normally.", topic = "Tell", to = "", do = func() -> Dictionary:
			rationed.clear()
			return _says(QuartermasterTalk.RATIONS_END), "if" = func() -> bool: return one.is_player_police() and (is_rationed("food") or is_rationed("water"))},
	]
	var hello: Dictionary = tree.nodes.hello
	var others: Array = hello.answers.filter(func(answer: Dictionary) -> bool: return answer.get("to", "") != "need") # what she needs is what she asks for above
	return tree.merged({nodes = tree.nodes.merged({hello = hello.merged({answers = mine + others}, true)}, true)}, true) # first, or they would be behind "More..."


## Somebody from the guest room, or one of the officers when none of those can.
func sees_to_cleaning(one: Officer) -> Dictionary:
	var life := one.living()
	var at_it := DeedsOfCleaning.whoever_cleans(_game)
	if at_it:
		return _says(CleaningTalk.ALREADY % at_it[0].spoken_name())
	var who := DeedsOfCleaning.whom_to_ask(life)
	if who:
		DeedsOfCleaning.puts_on_duty(_game, who)
		return _says(CleaningTalk.SENDS.pick_random() % who.spoken_name())
	for band: Band in _game.alife.bands:
		if band.living is Duty:
			for deed: String in ["mop", "tidy"]:
				band.living.done_at.erase(deed)
	return _says(CleaningTalk.OURSELVES.pick_random())


static func _says(words: String) -> Dictionary:
	return {says = words, answers_of = "hello"}


func offer(one: Officer) -> Dictionary:
	if one.mind.opinions.of("player") <= Opinions.DISLIKES or _game.alife.social.name_with(Police.SIDE) <= Social.COLD:
		return _says(QuartermasterTalk.REFUSES)
	var id := next()
	if id == "":
		return _says(QuartermasterTalk.NOTHING.pick_random())
	if one.is_player_police():
		return _to_detective(one, id)
	return {says = QuartermasterTalk.NO_FIRST_AID if id == "medicine" and _game.medics.is_out_of_aid(one) else _words(id, "asks"), answers = [
		{say = "I'll do it.", topic = "Tell", to = "", do = func() -> Dictionary: return accept(id)},
		{say = "Not now.", topic = "Tell", to = "", do = func() -> Dictionary: return _says(QuartermasterTalk.LATER.pick_random())},
	]}


# --- what the detective says to it ---------------------------------------------------------------------------------------------

## How things are, and what can be done about it. All of it has an effect: somebody goes and brings what they find, everybody
## eats less, or I look for it myself.
func _to_detective(one: Officer, id: String) -> Dictionary:
	var all := []
	var is_supply: bool = QuartermasterTalk.KIND.has(id)
	var is_boss := CopTalk.is_boss(one) # the Lieutenant gets a proposal, and nobody else an order less
	all.append({say = "I'll look for %s myself." % QuartermasterTalk.KIND[id] if is_supply else "I'll do it.", topic = "Tell", to = "", do = func() -> Dictionary: return accept(id)})
	for who: Officer in _to_send().slice(0, 2) if is_supply else []:
		all.append({say = ("%s could look for %s." if is_boss else "Send %s to look for %s.") % [who.spoken_name(), QuartermasterTalk.KIND[id]], topic = "Tell", to = "", do = func() -> Dictionary: return _says(_sends(who, id))})
	if id in ["food", "water"] and not is_rationed(id):
		all.append({say = ("We should ration the %s." if is_boss else "Ration the %s. Everybody.") % id, topic = "Tell", to = "", do = func() -> Dictionary: return _says(ration(id))})
	all.append({say = "I need time to think about it, Lieutenant." if is_boss else "Not now. Ask me later.", topic = "Tell", to = "", do = func() -> Dictionary:
		_game.alife.greetings.comes_back(one, "job:" + id, LATER)
		return _says(PoliceTalk.by_rank(one, QuartermasterTalk.ASKS_LATER, QuartermasterTalk.BOSS_ASKS_LATER).pick_random())})
	return {says = _how_it_is(one, id), answers = all}


func _how_it_is(one: Officer, id: String) -> String:
	var many := mouths()
	match id:
		"food", "water":
			var there := count(id)
			if there == 0:
				return QuartermasterTalk.NONE_LEFT[id] % many + QuartermasterTalk.HOW
			return QuartermasterTalk.LEFT[id] % [there, many, QuartermasterTalk.lasts(days(id))] + (QuartermasterTalk.RATIONED if is_rationed(id) else "") + QuartermasterTalk.HOW
		"medicine":
			return (QuartermasterTalk.NO_FIRST_AID if _game.medics.is_out_of_aid(one) else QuartermasterTalk.FIRST_AID % [count("medkit"), count("bandage"), many]) + QuartermasterTalk.HOW
		"batteries":
			return QuartermasterTalk.NO_BATTERIES + QuartermasterTalk.HOW
	return _words(id, "asks")


## Everybody who eats out of the storage: the officers, and whoever they keep or shelter. Not the detective.
func mouths() -> int:
	var all := {}
	for one: Folk in _game.alife.alive():
		if _eats_here(one):
			all[one.id_of()] = true
	return all.size()


func _eats_here(one: Person) -> bool:
	return one is Officer or _game.alife.custody.has(one) or _game.alife.holding.has(one)


## How many days that much food or water lasts.
func days(kind: String) -> float:
	return count(kind) / (mouths() * Person.A_DAY * (SHORT if is_rationed(kind) else 1.0))


## Who is free to go: in or around the base, awake and well, and never whoever runs it.
func _to_send() -> Array:
	return _game.alife.alive().filter(func(one: Folk) -> bool: return one is Officer and one != head() and one.is_fit() and one.is_awake() and not one.is_in_fight() and not one.needs.is_bleeding() and _game.building.floor_of(one.place) == _duty().post_floor() and not one.comes_with_me() and not one.is_with_somebody())


func _sends(who: Officer, id: String) -> String:
	if not who in _to_send() or not _game.alife.orders.send_for(who, id, SENT_FOR[id], REACH):
		return QuartermasterTalk.SENDS_NOT % who.spoken_name()
	done_at[id] = _game.traces.now()
	out[id] = _game.traces.now() + OUT_FOR
	return QuartermasterTalk.SENDS.pick_random() % who.spoken_name()


## From Orders: they gave up or have enough. What they carry goes into the drawers once they stand before them.
func is_back(who: Civilian, id: String, things: Array) -> void:
	out.erase(id)
	if _duty() == null or who.place != _duty().home_path():
		return
	for what: String in things:
		if who.loses(what) and not put_in(Item.new(what)):
			who.gets(what)
	who.say((QuartermasterTalk.PUTS_AWAY.pick_random() % _begins_with(OrdersTalk.things(things))) if things else QuartermasterTalk.FOUND_NOTHING.pick_random(), "", 0.0)
	back = {who = who.id_of(), name = who.spoken_name(), things = things}
	_game.alife.greetings.comes_back(head(), "back:" + who.id_of(), 0.0)


static func _begins_with(words: String) -> String:
	return words[0].to_upper() + words.substr(1)


func tells_who_is_back(one: Officer, about: Dictionary) -> Dictionary:
	back = {}
	return {says = QuartermasterTalk.BACK_WITH % [about.name, OrdersTalk.things(about.things)] if about.things else QuartermasterTalk.BACK_WITHOUT % about.name, answers = [
		{say = "What else do we need?", topic = "Ask", to = "", do = func() -> Dictionary: return offer(head())},
		{say = "Good to hear, Lieutenant." if CopTalk.is_boss(one) else "Good. Carry on.", topic = "Tell", to = ""},
	]}


func ration(kind: String) -> String:
	rationed[kind] = _game.traces.now() + RATIONED_FOR
	done_at[kind] = _game.traces.now()
	return QuartermasterTalk.RATIONS[kind]


func is_rationed(kind: String) -> bool:
	return rationed.get(kind, -INF) > _game.traces.now()


## For Civilian.pass_time: how much faster than usual they get hungry, thirsty and tired, as far as that is different now.
func rations(one: Civilian) -> Dictionary:
	if rationed.is_empty() or not _eats_here(one):
		return {}
	var all := {}
	for kind: String in rationed.keys():
		if is_rationed(kind) and count(kind) < LOW[kind] + 2:
			all[kind] = Person.wears_of(one.data.eats, one.data.eats)[kind] * SHORT
			all.rest = TIRES
		else: # that was long enough, or there is enough again
			rationed.erase(kind)
	return all


## What they need most of all, or "".
func next() -> String:
	if head() and _game.medics.is_out_of_aid(head()) and not _is_out_for("medicine"): # that cannot wait until it is due again
		return "medicine"
	for id: String in ERRANDS:
		if _game.traces.now() - done_at.get(id, -INF) > AGAIN and not _is_out_for(id) and _is_needed(id):
			return id
	return ""


func _is_out_for(id: String) -> bool:
	return out.get(id, -INF) > _game.traces.now()


func _is_needed(id: String) -> bool:
	var duty := _duty()
	match id:
		"radio": return _game.alife.police_radio.wants_part()
		"plug": return duty.needs_part()
		"food", "water": return (duty.meals() if id == "food" else duty.bottles()) < LOW[id]
		"medicine": return count("medkit") < LOW.medkit
		"metal": return duty.total("scrap_metal") == 0 and not duty.open_vents(head()).is_empty()
		"gear": return _game.alife.watch_gear.next(head()) != "" and is_at_storage(head())
		"smashed": return _game.alife.watch_gear.lost.values().any(func(it: Dictionary) -> bool: return it.kind == WatchGear.CAMERA)
		"batteries": return not _game.alife.watch_gear.empty_ones(12.0).is_empty() and count("batteries") == 0
		"guest": return not duty.is_cut_off() and duty.meals() >= LOW.food
		"scout": return _floor_to_scout() > 0
	return false


func _floor_to_scout() -> int:
	for i in range(1, FLOORS_UP + 1):
		var number := _duty().post_floor() + i
		if Building.HALLS.has(number) and number != floor_no:
			return number
	return 0


func accept(id: String) -> Dictionary:
	if id == "scout":
		floor_no = _floor_to_scout()
	halls = {}
	guest = ""
	if id == "gear" and not _gives_gear():
		return _says(QuartermasterTalk.NOTHING.pick_random())
	open = id
	Volunteer.put_note(_game, TITLE, "%s asked me for this:\n\n" % (head().called if Names.knows(head()) else "The officer who runs the police base") + _words(id, "note"))
	return _says(_words(id, "takes"))


## One out of the case, with a number on it that their computer knows already.
func _gives_gear() -> bool:
	var gear := _game.alife.watch_gear
	spot = gear.next(head())
	var item := gear.take_out(WatchGear.SPOTS[spot][0]) if spot else null
	if item == null:
		return false
	_game.gadgets.last_tag += 1
	tag = _game.gadgets.last_tag
	item.tag = tag
	gear.connect_to(tag)
	var hand: Array[Item] = [item]
	if not _game.inventory.take(hand, 0):
		Stash.drop(_game.place_called(head().place), item, head().x + head().facing * 24.0)
	return true


## I give up on it and have it with me: then it goes back into the case.
func _takes_gear_back() -> void:
	for item: Item in _game.inventory.carried():
		if item != null and WatchGear.is_gear(item.id) and item.tag == tag and _game.alife.watch_gear.put_back(item.id):
			_game.inventory.remove(item)
			return


func remind(_one: Officer) -> Dictionary:
	return _says(_words(open, "note"))


func give_up(_one: Officer) -> Dictionary:
	if open == "gear":
		_takes_gear_back()
	_close()
	return _says(QuartermasterTalk.GIVES_UP.pick_random())


func inventory(one: Officer) -> Dictionary:
	return _says((QuartermasterTalk.report if one.is_player_police() else QuartermasterTalk.stock).call(count("food"), count("water"), count("medkit")) if is_at_storage(one) else QuartermasterTalk.NOT_HERE)


func _words(id: String, which: String) -> String:
	return QuartermasterTalk.ERRANDS[id][which].format({floor = floor_no if open == id else _floor_to_scout(), home = PoliceTalk.home_floor(_game), what = _gear_words(id), where = WatchGear.SPOTS[_gear_spot(id)][5] if _gear_spot(id) else ""})


func _gear_spot(id: String) -> String:
	return "" if id != "gear" else spot if open == id else _game.alife.watch_gear.next(head())


func _gear_words(id: String) -> String:
	var at := _gear_spot(id)
	return "" if at == "" else "camera" if WatchGear.SPOTS[at][0] == WatchGear.CAMERA else "motion sensor"


# --- doing them ---------------------------------------------------------------------------------------------------------

## Which of the ways to bring it I have on me, or {}.
func _goods() -> Dictionary:
	for way: Dictionary in ERRANDS[open].get("needs", []) if open else []:
		if way.keys().all(func(kind: String) -> bool: return _carried(kind).reduce(func(sum: int, item: Item) -> int: return sum + item.count, 0) >= way[kind]):
			return way
	return {}


## What was half drunk or half used up is no help.
func _carried(kind: String) -> Array:
	return _game.inventory.carried().filter(func(item: Item) -> bool: return item != null and Trading.kind_of(item.id) == kind and item.sips >= Item.new(item.id).sips)


func has_goods() -> bool:
	return is_at_storage(head()) and not _goods().is_empty()


func is_ready() -> bool:
	match open:
		"scout": return Building.HALLS[floor_no].all(func(hall: String) -> bool: return halls.has(hall))
		"guest": return guest != ""
		"gear": return _game.alife.watch_gear.at_spot(spot) != []
	return false


## Changes hands, and is paid.
func hand_over(one: Officer) -> Dictionary:
	if open == "radio":
		if not _game.alife.police_radio.take_part(one):
			return remind(one)
	elif open == "smashed": # what they brought becomes a new camera, and lies in the case
		var way := _goods()
		for kind: String in way:
			_use_up(kind, way[kind])
		_game.alife.watch_gear.put_back(WatchGear.CAMERA)
		_game.alife.watch_gear.is_replaced(WatchGear.CAMERA)
	else:
		var way := _goods()
		for kind: String in way:
			_take(kind, way[kind], one)
		if open == "batteries":
			finish(one, false)
			return {says = _words("batteries", "thanks"), answers = _favors(one)}
	return _says(finish(one))


func _use_up(kind: String, many: int) -> void:
	for item: Item in _carried(kind):
		if many <= 0:
			return
		var part := mini(many, item.count)
		many -= part
		if part < item.count:
			item.count -= part
		else:
			_game.inventory.remove(item)


## For batteries I can ask for something. Only what they really have.
func _favors(one: Officer) -> Array:
	var gives := func(what: Array, words: String) -> Dictionary:
		for id: String in what:
			if take_out(id):
				one.hand_over(id)
		return _says(words)
	var all := [
		{say = "A first aid kit.", topic = "Tell", to = "", do = gives.bind(["medkit"], QuartermasterTalk.FAVORS.medkit), "if" = func() -> bool: return count("medkit") > 0},
		{say = "Something to eat and drink.", topic = "Tell", to = "", do = gives.bind(["mre", "water"], QuartermasterTalk.FAVORS.food), "if" = func() -> bool: return count("food") > 1 and count("water") > 1},
		{say = "Lend me one of your people.", topic = "Tell", to = "", do = func() -> Dictionary: return _says(_lends()), "if" = func() -> bool: return _to_lend() != null},
		{say = "Nothing. Keep them running.", topic = "Tell", to = "", do = func() -> Dictionary:
			_game.alife.social.did(_game.survivor, "gave", one)
			return _says(QuartermasterTalk.FAVORS.nothing)},
	]
	return all


## Somebody who can walk with me for a while: never whoever runs the base, and never the last one beside them.
func _to_lend() -> Officer:
	var all := _game.alife.alive().filter(func(one: Folk) -> bool: return one is Officer and one != head() and one.is_fit() and one.is_awake() and one.place == head().place and not one.comes_with_me() and not one.is_with_somebody())
	return all[0] if all.size() > 1 or all and _duty().has_nobody_to_guard() else null


func _lends() -> String:
	var who := _to_lend()
	if who == null:
		return QuartermasterTalk.FAVORS.nobody
	who.comes_along()
	return QuartermasterTalk.FAVORS.officer.format({who = who.called})


func _take(kind: String, many: int, one: Officer) -> void:
	for item: Item in _carried(kind):
		if many <= 0:
			return
		var part := mini(many, item.count)
		many -= part
		var got := item
		if part < item.count:
			item.count -= part
			got = Item.new("%s:%d" % [item.id, part])
		else:
			_game.inventory.remove(item)
		for i in got.count if Item.STACKS.has(got.id) else 1: # they count single things
			var each := Item.new("%s:1" % got.id) if Item.STACKS.has(got.id) else got
			if not put_in(each):
				one.gets(each.id)


## The radio part was given to one of them without a word about the errand.
func was_brought(id: String) -> void:
	if head() and open and ERRANDS[open].get("needs", []).any(func(way: Dictionary) -> bool: return way.keys() == [id]):
		finish(head())


## The pay, and what they say to it.
func finish(one: Officer, pays := true) -> String:
	var id := open
	done_at[id] = _game.traces.now()
	helped += 1
	_close()
	if id != "radio": # that one counts as brought already
		_game.alife.social.did(_game.survivor, "brought", one)
	var pay := []
	for what: String in ERRANDS[id].gives:
		if pay.size() < ERRANDS[id].many and take_out(what):
			pay.append(what)
			one.hand_over(what)
	if not pays:
		return ""
	return _words(id, "thanks") + " " + (QuartermasterTalk.pays(pay) if pay else QuartermasterTalk.OWES.pick_random())


func _close() -> void:
	open = ""
	Volunteer.put_note(_game, TITLE, "")


## Every frame. Only what I walked through myself counts.
func run() -> void:
	if open == "":
		return
	if head() == null:
		_close()
	elif open == "scout":
		var here := Building.short(_game.level.scene_file_path)
		if here in Building.HALLS[floor_no] and not _game.survivor.is_hidden():
			halls[here] = true


# --- sending people there -------------------------------------------------------------------------------------------------

## Residents can be told about the base while they ask for people. What only looks like one hears it as well.
func tells(one: Person, tree: Dictionary) -> Dictionary:
	if open != "guest" or guest or not Requests.can_ask(one) or tree.is_empty():
		return tree
	return Topic.new(tree, "sends", QuartermasterTalk.SENT_BACK, [
		{say = "The police hold a safe room on floor {home}. Go there.".format({home = PoliceTalk.home_floor(_game)}), police = "My officers hold a safe room on floor %d. Go there." % PoliceTalk.home_floor(_game), topic = "Suggest", to = "", do = func() -> Dictionary: return Topic.reply("sends", send, one), "if" = func() -> bool: return not one.memory.has("sent_to_police") and not _game.alife.holding.is_colleague()}, # a detective has words of their own for that, see Arrests
	]).tree


func send(one: Person) -> Array:
	one.memory.sent_to_police = true
	if one is not Civilian:
		return [QuartermasterTalk.GOES.pick_random()]
	var who := one as Civilian
	var home := _game.alife.ascent.home()
	var sure := clampf(0.72 - 0.4 * who.data.careful + who.mind.opinions.of("player") / 100.0, 0.05, 0.95) # as in Escape.trust
	who.mind.hears_of("police", sure, "told", "player", home)
	return [(QuartermasterTalk.GOES if who.mind.believes("police") else QuartermasterTalk.STAYS).pick_random()]


## Somebody stands in the base who came by themselves, see Custody.receives.
func came(one: Person) -> void:
	if open == "guest" and guest == "" and one.memory.has("sent_to_police"):
		guest = one.id_of()


# --- keeping it -----------------------------------------------------------------------------------------------------------

func to_save() -> Dictionary:
	return {open = open, done_at = done_at.duplicate(), helped = helped, spot = spot, tag = tag, floor_no = floor_no, halls = halls.duplicate(), guest = guest, out = out.duplicate(), back = back.duplicate(), rationed = rationed.duplicate()}


func from_save(kept: Dictionary) -> void:
	for what: String in kept:
		if what in ["open", "done_at", "helped", "spot", "tag", "floor_no", "halls", "guest", "out", "back", "rationed"]:
			set(what, kept[what].duplicate() if kept[what] is Dictionary else kept[what])
