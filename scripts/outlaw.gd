class_name Outlaw
extends ArmedResident
## The two robbers: the criminal with thirty rounds, and the hacker (Civilians.ROBBER) as his partner, in every game that was dealt. They
## share the flat of the hacker on floor 21 and go everywhere together, one band with Curtis Vane in front. They live like every other
## resident, out of drawers and pockets, only that the pockets are other people's. They hold somebody up at gunpoint, put them in
## handcuffs, take what they can use and let most of them go (the deed "hold_up", see DeedsOfOutlaw). The handcuffs are those of
## Stops, and there the partner covers. Whoever of them is alone does all of it with one hand.
##
## Officers and whoever wears a Navy uniform they shoot at sight, and lose nearly every time. Once they know that a face can lie
## (the lesson "faces") they shoot everybody. Each begins with a bandage, and they dress each other's wounds, see Medics. When one of
## the daughters of floor 22 runs into them, they keep her for a ransom, see Ransom. The monster frightens them like anybody. They are
## the faction of the robbers, nobody else, and know only what they see and hear. They have nothing to do with the careers.

const ID := "the_criminal"
const SIDE := Living.ROBBERS
const WAY := "holds_up"
const ENTRY := {
	id = ID, name = "Curtis Vane", faction = SIDE, does = WAY, work = "Armed robbery, twice convicted",
	wears = {"top": "black_hoodie", "jacket": "coat", "trousers": "jeans", "shoes": "sneakers", "face": "balaclava"}, beard = 1,
	gun = "p12", rounds = 12, all_rounds = 30, silenced = true, vest = false, aim = 0.5, brave = 0.75, careful = 0.45, curious = 0.6, loud = 0.35, temper = 0.8, intelligence = 3,
	picks = true, light = true, cares = false, sleeps = [3.0, 9.0], pack = ["beans", "water", "lockpick", "lockpick", "cigarettes", "bandage"],
}
## What the hacker has instead of what a resident gets. `all_rounds` is everything for the pistol on the first day, with what is in it.
const PARTNER := {
	band = ID, gun = "p12", rounds = 12, all_rounds = 18, silenced = true, vest = false, aim = 0.4, brave = 0.6, careful = 0.45, loud = 0.35, temper = 0.7, intelligence = 4,
	picks = true, light = true, cares = false, sleeps = [3.0, 9.0], pack = ["noodles", "water", "lockpick", "kitchen_knife", "bandage"],
}
## They live right above the police, so that they meet early.
const FLOORS := [Flats.ROBBERS_FLOOR, 22]
## Where they live when that flat is not there and no other is empty.
const SERVICE := ["machine_21", "storage_22_north", "storage_22_east", "maintenance_22", "machine_22"]
## What he takes, the most wanted first. Weapons always, so that nobody shoots him in the back, and so many other things.
const WEAPONS := ["p12", "mp5", "shotgun", "p12_magazine", "mp5_magazine", "bullets_45", "bullets_9mm", "shells_12", "flashbang", "kitchen_knife", "shiv", "fire_axe"]
const LOOT := ["mre", "beans", "noodles", "water", "bandage", "medkit", "hot_beans", "hot_noodles", "open_beans", "painkillers", "batteries", "lockpick", "cigarettes"]
const TAKES := 5
## So much of it buys me off.
const PRICE := 2
## How likely he can be talked out of it, and what each level of my intelligence above the first adds.
const LISTENS := 0.3
const LISTENS_MORE := 0.1

## What became of the hold-up that he is at: "", "paid", "talked", "refused" or "done".
var _ended := ""


# --- in this game ---------------------------------------------------------------------------------------------------------------

## The entry of the criminal for Alife.add: he lives with the hacker. Without one he has the flat that is rented by the week, on the same
## floor (see Flats.roll), else an empty one or a service room near there. Whoever plays one of the two only meets the other one.
## `residents` are the entries of all others.
static func for_this_game(residents: Array) -> Array:
	if Flats.seed_now == 0 or GameMap.is_own():
		return []
	if Careers.chosen == "criminal": # one of the two is me
		return []
	for one: Dictionary in residents:
		if one.get("does", "") == WAY:
			return [ENTRY.merged({home = one.home})]
	var rented := Flats.door_of(Flats.RENTED)
	if rented and _free(residents, func(room: String) -> bool: return room == rented):
		return [ENTRY.merged({home = rented})]
	var free := _free(residents, Building.is_apartment)
	if free.is_empty():
		free = _free(residents, func(room: String) -> bool: return room in SERVICE)
	if free.is_empty():
		return []
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([Flats.seed_now, ID])
	return [ENTRY.merged({home = free[dice.randi_range(0, free.size() - 1)]})]


## The hacker as his partner, for Civilians.
static func joins(about: Dictionary) -> void:
	about.merge(PARTNER.duplicate(true), true)


static func _free(residents: Array, fits: Callable) -> Array:
	var mine: String = Building.ROOMS[Flats.HOME][1]
	return Building.ROOMS.keys().filter(func(room: String) -> bool:
		var hall: String = Building.ROOMS[room][1]
		return fits.call(room) and Flats.exists(Building.place(room)) and not Civilians.stays_empty(room) and not room == Mimic.NEST.get_file().get_basename() \
			and not residents.any(func(one: Dictionary) -> bool: return one.get("home", "") == room) \
			and FLOORS.any(func(number: int) -> bool: return hall in Building.HALLS[number] and not mine in Building.HALLS[number]))


func set_up(game: Game, about: Dictionary) -> void:
	super(game, about)
	WorkArms.look_of(data, key_of(data)) # takes a tenth of a second, so not in the middle of the game


func rounds_at_first() -> int:
	return int(data.get("all_rounds", data.rounds))


# --- the two of them --------------------------------------------------------------------------------------------------------------

## The other one, as long as they are up and about, or null.
func partner() -> Outlaw:
	for one: Folk in _game.alife.band_of(self).members:
		if one != self and one is Outlaw and one.is_fit() and not one.is_caught():
			return one
	return null


## The same, right here.
func partner_here() -> Outlaw:
	var other := partner()
	return other if other and other.place == place and other.is_awake() else null


## Somebody else says where they go now.
func is_caught() -> bool:
	return yields.cuffed or _game.alife.custody.has(self) or _game.alife.holding.has(self) or _game.squad.rescue.has(self)


## That is left to the other one, see Medics.
func dresses_own_wounds() -> bool:
	return partner_here() == null


# --- who he is up against --------------------------------------------------------------------------------------------------------

## Whom he takes for a soldier: also me in their uniform, and the thing that wears one.
static func is_soldier(who: Object, game: Game) -> bool:
	if who is Survivor:
		return game.looks_like_soldier()
	return who is TurnedSoldier or who is Soldier and not who is Folk


## They fire at those for as long as they can.
func stands_against(foe: Object) -> bool:
	return (is_soldier(foe, _game) or foe is Officer or trusts_nobody(foe)) and can_shoot() and needs.levels.health > Band.BACKS_OUT


## Once they know that something walks about with the face of a person, they shoot whoever they see. Only each other and the
## daughters of floor 22 they spare, and whoever plays one of the two.
func trusts_nobody(who: Object) -> bool:
	if not mind.knows_that("faces"):
		return false
	if who is Survivor:
		return not Careers.chosen in ["criminal", Civilians.ROBBER]
	return who is Convert and not who.is_open() and not who is TurnedDaughter or who is Civilian and not who.is_child() and who.faction != faction


# --- what he takes ---------------------------------------------------------------------------------------------------------------

## Out of somebody's pockets. Returns how many things. Cards, flares, tools and whatever else only I need stay with me.
func takes_from(who: Object) -> int:
	var took := []
	if who is Survivor:
		for item: Item in _best(_game.inventory.carried(), func(item: Item) -> String: return item.id):
			_game.inventory.remove(item)
			gets(item.code())
			took.append(item.title().to_lower())
		if took:
			_game.say("They took %s." % _list(took))
	elif who is Civilian:
		for id: String in _best(who.pack.duplicate(), func(code: String) -> String: return Item.new(code).id):
			if who.loses(id):
				gets(id)
				took.append(id)
		who.memory.was_robbed = _game.traces.now()
		who.memory.cuffed_by = id_of()
	counts()
	_game.alife.social.did(self, "robbed", who)
	_game.event_log.note("robbed", "%s robbed %s: %d things" % [called, Stops._name_of(who), took.size()], place)
	return took.size()


func _best(all: Array, id_of_it: Callable) -> Array:
	var weapons := all.filter(func(one: Variant) -> bool: return id_of_it.call(one) in WEAPONS)
	var rest := all.filter(func(one: Variant) -> bool: return id_of_it.call(one) in LOOT)
	rest.sort_custom(func(one: Variant, other: Variant) -> bool: return LOOT.find(id_of_it.call(one)) < LOOT.find(id_of_it.call(other)))
	return weapons + rest.slice(0, TAKES)


static func _list(things: Array) -> String:
	var named := []
	for one: String in things:
		if not "my " + one in named:
			named.append("my " + one)
	return named[0] if named.size() == 1 else ", ".join(named.slice(0, -1)) + " and " + named[-1]


# --- before me -------------------------------------------------------------------------------------------------------------------

func is_robber() -> bool:
	return true


func is_holding_up() -> bool:
	return living() != null and living().job.get("deed", "") == "hold_up"


func is_robbing_me() -> bool:
	return is_holding_up() and living().job.get("who", "") == "player"


## He has said it and waits for what I say.
func holds_me_up() -> bool:
	return _game.alife.stops.robs_me(self)


func means_business() -> bool:
	return holds_me_up()


func talk() -> Dictionary:
	return OutlawTalk.HOLD_UP if holds_me_up() else OutlawTalk.FACE


func words() -> Dictionary:
	return super().merged({hello = (OutlawTalk.AGAIN if memory.met else OutlawTalk.HELLO).pick_random()}, true)


func mumble() -> String:
	return super() if mind.sure_of(Mind.IT) > 0.15 or mind.fears(place) > 0.3 else OutlawTalk.MUMBLES.pick_random()


func answer() -> String:
	return OutlawTalk.ANSWERS.pick_random()


func begins_hold_up() -> void:
	_ended = ""


func has_ended() -> bool:
	return _ended != ""


func gets_me_down() -> void:
	_ended = "done"
	_game.alife.stops.takes_me_down(self)


func can_buy_off() -> bool:
	return _price().size() >= PRICE


func _price() -> Array:
	return _game.inventory.carried().filter(func(item: Item) -> bool: return item.id in FOOD or item.id == "water")


func is_paid_off() -> void:
	_ended = "paid"
	for item: Item in _price().slice(0, PRICE):
		_game.inventory.remove(item)
		gets(item.code())
	_game.alife.stops.lets_me_be(self)


## Once in each hold-up. Whoever is clever finds better words.
func is_talked_to() -> String:
	if randf() >= LISTENS + LISTENS_MORE * (Stats.mine("intelligence") - 1):
		return "last"
	_ended = "talked"
	_game.alife.stops.lets_me_be(self)
	return "talked"


## They hold one of the daughters in here, and she stands right there.
func has_girl_here() -> bool:
	var girl := _game.alife.ransom.girl()
	return girl != null and girl.place == place and girl.is_in_that_room()


func is_paid_for_girl() -> void:
	for item: Item in _price().slice(0, PRICE):
		_game.inventory.remove(item)
		gets(item.code())
	_game.alife.ransom.ends("you paid for her")


## Once every so often.
func listens_about_girl() -> bool:
	return living() != null and living().is_due("girl_talk", 6.0)


func is_talked_into_it() -> String:
	living().did("girl_talk")
	if randf() >= LISTENS + LISTENS_MORE * (Stats.mine("intelligence") - 1):
		return "keeps"
	_game.alife.ransom.ends("you talked them into it")
	return "frees"


## I said no, or ran, or said nothing at all.
func is_refused() -> void:
	_game.alife.stops.lets_me_be(self)
	refused_by(_game.survivor)


func refused_by(who: Object) -> void:
	_ended = "refused"
	if not can_shoot(): # nobody has to know why
		say(OutlawTalk.EMPTY.pick_random(), "", 0.0)
		return
	say(OutlawTalk.REFUSED.pick_random(), "", 0.0)
	mind.opinions.remember("defied", Alife.id_of(who))
	_game.alife.band_of(self).turns_on(who)


## Whoever got away from him, he lets go. He robs them again when he can, and does not shoot them for it.
func lets_go_of(who: String) -> void:
	mind.opinions.forget("defied", who)
