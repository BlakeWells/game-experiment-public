class_name Careers
extends RefCounted
## What the survivor did before all this. It decides their home, their clothes, what they start with, what they are good
## and bad at, and how some people take them. Everybody else in ALL lives in the building too: see Flats and Residents.
##
## Only those in PLAYED can be picked. The others are neighbours: a name, clothes and a flat (flat_<id>), nothing more. A
## game that began as one of them, from when they could be picked, goes on with ordinary skills.

## Who it is when nothing else is known: in old saved games, on their own flat's papers and in the checks.
const DEFAULT := "office"
## Who can be picked, in the order of the menu. The first one is chosen there from the start.
const PLAYED := ["police", "office", "pilot", "gamer", "hacker", "nurse", "soldier", "criminal"]
## The soldiers take these for their own: they talk more, share what they have and are content with one blood test.
const MILITARY := ["police", "soldier"]
## Everybody with a job in the building. The criminal is not one of them: nobody but the player ever is. Every second one is a woman when nobody plays them.
const ORDER := ["office", "unemployed", "police", "firefighter", "nurse", "maintenance", "guard", "chef", "gamer", "hacker", "retired", "pilot", "soldier", "pest", "courier", "electrician"]
## Days without shaving after which a man's beard gets longer, see art/clothes/beard_1 to 3.
const BEARDS := [3, 7, 13]

## `much` is what differs from an ordinary person, 1 being ordinary: see what each kind means below in `much()`.
## `stats` are the four levels from 1 to 5, see Stats. `good` and `bad` say the same as `much` in words. `tops` are the colours to choose from, the first one is usual.
## `worn`, `hands`, `pockets` and `bag` are what they have on them on the first morning. Whoever wears a belt has six pockets, the last two on it.
## `at_home` is what waits in their flat besides, only while they are played: [stash, id, how many]. `papers = false`: no ID.
## `door` is where they live when that is not floor 25: one of Flats.SLOTS. 2301 is between the two gates of floor 23, with the stairs.
## `begins` is where a new game starts when that is not their own flat: [place, x].
## `faces` are the heads out of Wardrobe.LOOKS of the man and the woman, when they are played and have one of their own.
## Neighbours have only what others see of them.
const ALL := {
	"office": {name = "Office worker", surname = "Marsh", first = ["Daniel", "Dana"],
		story = "Claims assistant at Norrvale Mutual. Worked from home that week.\nThe last e-mail said to stay calm and stay logged in.",
		worn = ["jacket", "slacks", "sneakers", "bag", "watch"], tops = ["hoodie", "tee_white", "shirt"], pockets = ["flashlight", "", "phone"], hands = [], bag = [],
		stats = {intelligence = 2, agility = 2, strength = 2, perception = 2},
		much = {}, good = ["Nothing in particular"], bad = ["Nothing in particular"], special = "The home everybody knows. A workshop, a thin wall, a good bed."},
	"pilot": {name = "Pilot", surname = "Varga", first = ["Csaba", "Clara"],
		story = "Flew passengers and freight, never a gun. Then supplies, until the airfield fell.\nGrounded up here, with a view of the sky.",
		worn = ["flight_jacket", "flight_trousers", "flight_boots", "watch"], tops = ["tee_white", "tee_black", "shirt_plain"], pockets = ["phone", "flashlight"], hands = [], bag = [],
		stats = {intelligence = 3, agility = 2, strength = 2, perception = 4},
		much = {dread = 0.8, sway = 0.8, tire = 0.9, thirst = 1.15, hands = 1.05}, good = ["Keeps calm", "Rests well anywhere"], bad = ["Thirsty sooner"],
		special = "A civilian who can fly a helicopter that was left behind. The military needs pilots and treats them well. A military ID from the supply flights lies at home."},
	"gamer": {name = "Shut-in gamer", surname = "Hale", first = ["Jonah", "Joy"],
		story = "Had not been outside since the winter before last.\nOrdered in bulk. For once that was the right thing to do.",
		worn = ["sweatpants", "slippers"], tops = ["game_tee", "game_tee_blue", "black_hoodie"], pockets = ["phone", "beta_blockers", "batteries"], hands = [], bag = [],
		stats = {intelligence = 2, agility = 1, strength = 1, perception = 3},
		much = {dread = 0.65, sprint = 0.88, wind = 0.75, hands = 0.85, climb = 1.2}, good = ["Slow to lose their nerve", "Quick fingers"], bad = ["Slow sprint, short breath", "Climbs badly", "No ID"],
		special = "Food, water and pills for weeks. A PC with the hacker's programs, and an old friend online who asks odd things.", papers = false,
		at_home = [["Stash1", "noodles", 4], ["Stash5", "beans", 3], ["Stash7", "beans", 2], ["Stash6", "water", 5], ["InFridge", "water", 5], ["Stash9", "painkillers", 3], ["Stash9", "bandage", 2], ["Stash9", "disinfectant", 1]]},
	# the keycard goes from the hand into the wallet, see dress
	"police": {name = "Detective", surname = "Novak", first = ["Radek", "Renata"],
		story = "Many years a detective. A lieutenant and two rookies are left.\nThe order was to hold floor 20 and wait for relief.",
		faces = ["inspector", "veteran"],
		worn = ["police_vest", "tool_belt", "police_trousers", "police_boots", "police_pack", "flashlight", "watch"], tops = ["detective_shirt", "police_shirt", "tee_black", "tee_white"], pockets = ["phone", "receiver", "police_badge", "police_radio", "p12:12", "flashbang"], hands = ["nypd_keycard"], bag = [],
		stats = {intelligence = 4, agility = 2, strength = 3, perception = 3}, begins = ["checkpoint_20", 1140.0],
		much = {dread = 0.8, kick = 1.4, sway = 0.6, hunger = 1.2, steps = 1.1}, good = ["Calm, steady aim, reads tracks", "Pistol, flashbang, strong kick"], bad = ["Hungry sooner", "Heavy steps"],
		special = "You begin in the police base on 20. The troopers take your orders. Your flat is on 25, behind blocked stairs."},
	"nurse": {name = "Nurse", surname = "Duarte", first = ["Miguel", "Marta"],
		story = "Eleven nights on a ward where the dead did not stay down.\nWalked home on the twelfth morning and locked the door.",
		worn = ["scrub_trousers", "sneakers", "n95", "watch"], tops = ["scrubs", "scrubs_green", "tee_white"], pockets = ["phone", "bandage", "disinfectant", "latex_gloves"], hands = [], bag = [],
		stats = {intelligence = 3, agility = 2, strength = 2, perception = 3},
		much = {heal = 0.6, care = 0.5, hunger = 1.1, kick = 0.7, tire = 0.85}, good = ["Dresses wounds twice as fast", "Wounds heal sooner", "Used to long nights"], bad = ["Weak kick", "Little food at home"],
		special = "A real medicine cabinet, and a mask from the hospital."},
	"soldier": {name = "Soldier on leave", surname = "Holt", first = ["Ben", "Beth"],
		story = "Nine days of leave, four of them asleep.\nThen the recall came, and no road back to the base.",
		worn = ["cargo", "boots", "bag", "watch"], tops = ["army_shirt", "tee_black", "tee_white"], pockets = ["phone", "bandage", "flashlight", "army_radio"], hands = [], bag = ["gas_mask"],
		stats = {intelligence = 3, agility = 3, strength = 4, perception = 3},
		much = {sprint = 1.05, wind = 1.15, sway = 0.5, hunger = 1.3, dread = 1.2, steps = 1.1}, good = ["Fit, steady aim", "Long breath"], bad = ["Always hungry", "Sleeps with bad dreams"],
		special = "A gas mask from the kit bag. The military trusts its own and lets them help from the start. A military ID lies at home."},
	"hacker": {name = "Hacker", surname = "Sato", first = ["Eiji", "Emi"],
		story = "Was inside the building's network a week after moving in.\nOnly for fun. Then the cameras began to show things.",
		worn = ["jeans", "sneakers", "bag"], tops = ["black_hoodie", "hoodie", "tee_black"], pockets = ["phone", "batteries", "screwdriver"], hands = [], bag = ["card_breaker", "batteries", "noodles"],
		stats = {intelligence = 4, agility = 1, strength = 1, perception = 3},
		much = {hands = 0.9, tire = 1.1, sprint = 0.95, dread = 1.1}, good = ["Sees through walls, in a way", "Good with small parts"], bad = ["Nervous, tires sooner", "Wanted, and has no ID"],
		special = "A keycard breaker opens any card reader. NETSCAN on the phone shows who and what is near. Both eat batteries. Starts on floor 23, where it is not safe.", papers = false, door = "apt_2301",
		at_home = [["Stash4", "lockpick", 1]]},
	"criminal": {name = "Criminal", surname = "Rourke", first = ["Vince", "Vera"],
		story = "A thief, and known for it. Rents by the week and never says for how long.\nWas the first here to build a room that nothing gets into.",
		worn = ["balaclava", "body_armor", "cargo", "boots"], tops = ["black_hoodie", "tee_black", "old_hoodie"], pockets = ["phone", "p12:12/silenced", "card_breaker"], hands = [], bag = [],
		stats = {intelligence = 2, agility = 4, strength = 3, perception = 3},
		much = {picks = 1.35, steps = 0.88, hands = 0.85, climb = 0.9, dread = 1.1, tire = 1.05}, good = ["Good with locks, quiet feet", "Armor, pistol, keycard breaker"], bad = ["Wanted by the soldiers", "No ID"],
		special = "A bunker at home. With its wheel turned, not even the monster gets in.", papers = false},
	# Neighbours.
	"unemployed": {name = "Unemployed", surname = "Kessler", first = ["Tobias", "Tessa"], worn = ["old_hoodie", "jeans", "sneakers", "face_mask"], tops = ["old_hoodie", "red_hoodie", "hoodie"]},
	"firefighter": {name = "Firefighter", surname = "Brandt", first = ["Lars", "Lena"], worn = ["jeans", "boots"], tops = ["tee_red", "tee_black", "tee_white"]},
	"maintenance": {name = "Maintenance worker", surname = "Kowal", first = ["Piotr", "Paula"], worn = ["overalls", "boots", "work_gloves"], tops = ["work_shirt", "tee_white", "tee_red"]},
	"guard": {name = "Night guard", surname = "Whitlock", first = ["Samuel", "Sonja"], worn = ["guard_vest", "tool_belt", "slacks", "boots", "flashlight", "watch"], tops = ["guard_shirt", "shirt", "tee_black"]}, # see NightGuard
	"chef": {name = "Chef", surname = "Ferrante", first = ["Aldo", "Ada"], worn = ["slacks", "dress"], tops = ["chef_jacket", "chef_black", "tee_white"]},
	"retired": {name = "Retired", surname = "Lindgren", first = ["Harald", "Hilde"], worn = ["cardigan", "slacks", "felt_shoes", "watch"], tops = ["shirt_plain", "shirt", "tee_white"]},
	"pest": {name = "Pest controller", surname = "Moreau", first = ["Guy", "Gwen"], worn = ["overalls", "boots", "gas_mask"], tops = ["tee_white", "work_shirt", "tee_black"]},
	"courier": {name = "Courier", surname = "Adeyemi", first = ["Nathan", "Nia"], worn = ["courier_jacket", "slacks", "sneakers", "trek_pack"], tops = ["tee_red", "tee_white", "tee_black"]},
	"electrician": {name = "Electrician", surname = "Strand", first = ["Wim", "Wanda"], worn = ["hi_vis", "cargo", "boots"], tops = ["work_shirt", "tee_white", "tee_black"]},
}

static var chosen := DEFAULT
static var is_woman := false
## What was picked in the menu: top (an id).
static var look := {}
## The day of the last shave, and how long the beard is by now, 0 to 3.
static var shaved := 1
static var beard := 0
## What the menu has set up for the game that starts next: {chosen, woman, look, seed}. Empty for the usual one.
static var next := {}


static func is_military() -> bool:
	return chosen in MILITARY


## The soldiers are kinder to them, and don't let them wait: one of their own, or somebody who can fly.
static func is_valued() -> bool:
	return is_military() or can_fly()


## Whether they can keep a helicopter in the air.
static func can_fly() -> bool:
	return chosen == "pilot"


## Whether there is an ID with their name on it. The soldiers want to see one.
static func has_papers() -> bool:
	return ALL[chosen].get("papers", true)


## Whether a military ID lies beside the other one: the soldier has one, and so has the pilot, who flew supplies for them
## under a contract. For whoever shows it they drop everything else, see Callers.
static func has_military_id() -> bool:
	return chosen in ["soldier", "pilot"]


## Whether it lies in their flat on the first morning. Whoever begins somewhere else has it on them.
static func has_papers_at_home() -> bool:
	return has_papers() and not ALL[chosen].has("begins")


## The ten digits on it.
static func service_number() -> String:
	return "1%09d" % (hash([chosen, surname(), "service"]) % 1000000000)


## The way the soldiers say it: who that is to them.
static func service_words() -> String:
	return "Contract pilot, cleared to fly with us" if can_fly() else "Army, on leave"


## What waits in their own flat for them alone: [stash, id] for each.
static func stores() -> Array:
	var all := []
	for one: Array in ALL[chosen].get("at_home", []):
		for i: int in one[2]:
			all.append([one[0], one[1]])
	return all


## On the wanted list that the soldiers carry.
static func is_wanted() -> bool:
	return chosen in ["criminal", "hacker"]


static func me() -> Dictionary:
	return ALL[chosen]


static func surname(id := chosen) -> String:
	return ALL[id].surname


static func first_name(id := chosen, woman := is_woman) -> String:
	return ALL[id].first[int(woman)]


## The head out of Wardrobe.LOOKS that they have when they are played, or "" for the usual one.
static func face(id := chosen, woman := is_woman) -> String:
	return ALL[id].faces[int(woman)] if ALL[id].has("faces") else ""


## As it stands on cards and bells.
static func short_name(id := chosen, woman := is_woman) -> String:
	return "%s. %s" % [first_name(id, woman)[0], surname(id)]


## What an ordinary person has as 1. More is more of it: `hunger`, `thirst`, `tire` and `dread` run down faster,
## `night` and `day` the same for tiredness at that time, `sprint` and `wind` are speed and breath, `steps` is noise,
## `hands`, `craft`, `care`, `chop`, `climb` and `vents` are how long or hard something is, `picks` how forgiving locks are,
## `heal` how long wounds take, `kick` how hard, `sway` how unsteady the aim, `meal` what food gives, `burn` how late it burns.
static func much(kind: String) -> float:
	return ALL[chosen].get("much", {}).get(kind, 1.0) * Stats.much(kind)


## True when the beard has got longer or shorter since the last call.
static func grows(day: int) -> bool:
	var now := 0 if is_woman else BEARDS.filter(func(after: int) -> bool: return day - shaved >= after).size()
	if now == beard:
		return false
	beard = now
	return true


static func top() -> String:
	return look.get("top", ALL[chosen].tops[0])


## Before a game begins. `kept` is what a saved one holds, and empty for one from before there were careers.
static func begin(kept: Dictionary) -> void:
	chosen = kept.get("chosen", DEFAULT) if ALL.has(kept.get("chosen", DEFAULT)) else DEFAULT
	is_woman = kept.get("woman", false)
	look = kept.get("look", {}).duplicate()
	Stats.begin(kept.get("stats", ALL[chosen].get("stats", ALL[DEFAULT].stats)), kept.get("grown", {}))
	shaved = kept.get("shaved", 1)
	beard = 0
	next = {}
	Flats.settle(kept.get("home", Flats.OLD_DOOR if kept.has("where") or not kept.has("seed") else starts_behind(chosen))) # saved games go on where they began
	if kept.has("where"):
		Flats.lay_out(kept.where, int(kept.get("seed", 0)))
	elif kept.has("seed") and not GameMap.rule("homes_move"):
		Flats.lay_out(Flats.at_home(chosen), int(kept.seed))
	elif kept.has("seed"):
		Flats.lay_out(Flats.roll(int(kept.seed), chosen), int(kept.seed))
	else:
		Flats.lay_out(Flats.usual(), 0)


## The door behind which a new game begins: floor 25, but for whoever has a `door` of their own.
static func starts_behind(id: String) -> String:
	return ALL[id].get("door", Flats.starts_at) if Flats.starts_at == Flats.OLD_DOOR else Flats.starts_at


## Where that is, [path, x], or [] for their own flat. Built maps begin where they say.
static func begins_at() -> Array:
	var at: Array = ALL[chosen].get("begins", [])
	return [Building.place(at[0]), at[1]] if at and Flats.seed_now != 0 and not GameMap.is_own() and Flats.exists(Building.place(at[0])) else []


static func to_save() -> Dictionary:
	return {chosen = chosen, woman = is_woman, look = look.duplicate(), stats = Stats.levels.duplicate(), grown = Stats.to_save(), shaved = shaved, seed = Flats.seed_now, home = Flats.home_door, where = Flats.where.duplicate()}


## What they have on them on the first morning.
static func dress(inventory: Inventory) -> void:
	var one: Dictionary = ALL[chosen]
	var spot := 0
	for list: Array in [inventory.worn, inventory.hands, inventory.pockets]:
		list.fill(null)
	for id: String in [top()] + one.worn:
		var item := Item.new(id)
		if item.slot() != "":
			inventory.worn[Item.SLOTS.find(item.slot())] = item
	inventory.fasten()
	var hands: Array = one.get("hands", [])
	var pockets: Array = one.get("pockets", ["phone"])
	for i in hands.size():
		inventory.hands[i] = Item.new(hands[i])
	for i in pockets.size():
		if pockets[i]:
			var item := Item.new(pockets[i])
			item.runs = pockets[i] in Handsets.ITEMS.values() # on duty it is on
			inventory.pockets[i if i < Inventory.OWN_POCKETS else Inventory.LOOPS + i - Inventory.OWN_POCKETS] = item
	for id: String in one.get("bag", []):
		inventory.in_bag()[spot] = Item.new(id)
		inventory.settle()
		spot = inventory.in_bag().find(null)
	var card := [Item.new("keycard:office_apartment")]
	inventory.settle()
	if not inventory.take(card, 0):
		inventory.hands[inventory.hands.find(null)] = card[0]
	inventory.gather_cards()
	if has_papers() and not has_papers_at_home() and null in inventory.hands: # it goes into the wallet as well
		inventory.hands[inventory.hands.find(null)] = Item.new("id_card")
		inventory.gather_cards()
	for i in inventory.hands.size(): # the wallet takes the place of the first card, and it belongs in a pocket
		if inventory.hands[i] and inventory.hands[i].id == Inventory.WALLET:
			inventory.take(inventory.hands, i)
	inventory.clothes_changed.emit()


## Every id a career starts with, worn or carried, for the menu.
static func starts_with(id: String) -> Array:
	var one: Dictionary = ALL[id]
	return (one.hands + one.pockets + one.bag + one.worn).filter(func(item: String) -> bool: return item != "" and item != "phone")
