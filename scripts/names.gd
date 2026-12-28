class_name Names
## Whose name the survivor knows, by the name itself. Nobody carries theirs on their forehead: until it was asked for, or read on
## an ID, everything that shows who somebody is has a plain description instead, "Officer" or "Woman in a grey hoodie". See
## `shown`, which is what labels have to ask for, and never `called`. The console and the spectating screens show `called`.
##
## What only looks like a person is described by the same words, is asked in the same way and answers in the same way.

const ASKS := "What's your name?"
const TELLS := ["{whole}.", "{whole}. That's me.", "I'm {whole}.", "{short}. {whole}."]
const TELLS_IN_UNIFORM := ["{short}.", "{whole}."]
const REFUSES := ["Why? So you can put it on a list?", "You don't need my name.", "No names. Not with you."]
const PILOT := "Pilot"
const SOLDIER := "Soldier"
const OFFICER := "Officer"
## Words for clothes that take no "a".
const CLOTHES := {"school_blazer": "a school uniform", "charcoal_suit": "a grey suit", "black_suit": "a black suit"} ## Clothes that are no items.
const NO_ARTICLE := ["scrubs", "overalls"]


## Whether the survivor knows what they are called. A detective knows the own people.
static func knows(one: Person) -> bool:
	if one == null or one._game == null:
		return false
	return one._game.known_names.has(one.called) or (one is Officer or one is NightGuard) and one._game.alife.holding.is_colleague()


static func learn(game: Game, called: String) -> void:
	if called:
		game.known_names[called] = true


## What a label says for them.
static func shown(one: Person) -> String:
	return one.called if knows(one) else describe(one)


## What can be seen of them.
static func describe(body: Node2D) -> String:
	if body is Neighbour:
		return (body as Neighbour).description()
	if body is Mimic:
		return of_clothes({career = body.looks_like, woman = Residents.is_woman(body.looks_like)})
	if body is TurnedSoldier or body is Soldier and not body is Folk:
		return PILOT if (body.career if body is TurnedSoldier else body.look) == "pilot" else SOLDIER
	if body is Officer:
		return OFFICER
	if body is NightGuard:
		return NightGuard.SEEN_AS
	if body is Convert:
		return of_clothes(body.looks())
	return of_clothes(body.data) if body is Folk else "Somebody"


## "Old man in a brown jacket", from what Folk draws somebody by.
static func of_clothes(looks: Dictionary) -> String:
	var who: String = "Girl" if looks.get("body", "") in Wardrobe.HER_BUILDS else "Woman" if looks.get("woman", false) else Wardrobe.BUILDS.get(looks.get("body", ""), "Man")
	var career: String = looks.get("career", "")
	var wears: Dictionary = looks.wears if looks.get("wears", {}) else Wardrobe.worn_by(career if Careers.ALL.has(career) else "unemployed")
	if wears.get("face", "") == "balaclava": # that is what anybody remembers
		return "%s in a balaclava" % who
	for slot: String in ["jacket", "top"]:
		if Item.ALL.has(wears.get(slot, "")):
			return "%s in %s" % [who, _with_article(Item.ALL[wears[slot]].name)]
		if CLOTHES.has(wears.get(slot, "")):
			return "%s in %s" % [who, CLOTHES[wears[slot]]]
	return who


static func _with_article(thing: String) -> String:
	var words := thing.left(1).to_lower() + thing.substr(1)
	if NO_ARTICLE.any(func(one: String) -> bool: return words.ends_with(one)):
		return words
	return ("an " if words.left(1) in ["a", "e", "i", "o", "u"] else "a ") + words


# --- asking --------------------------------------------------------------------------------------------------------------

## Whether it can be asked now: face to face, and only as long as it is not known.
static func can_ask(one: Person) -> bool:
	return one != null and one._game != null and one.is_shown() and not knows(one) and not (one is Outlaw and one.holds_me_up())


## What they say to it. Whoever cannot stand the survivor keeps it.
static func answer(one: Person) -> String:
	if one.mind and one.mind.opinions.of("player") <= Opinions.DISLIKES or one is Civilian and one.is_robbing_me():
		return REFUSES.pick_random()
	var in_uniform := one is Officer or one is TurnedSoldier or one is Soldier and one is not Folk
	var short := one.called.get_slice(" ", 0)
	if in_uniform:
		short = "%s %s" % [short, one.surname()]
	return ((TELLS_IN_UNIFORM if in_uniform else TELLS).pick_random() as String).format({whole = one.called, short = short})


## They have answered something. When their own name was in it, it is known from then on.
static func hears(one: Person, line: String) -> void:
	if one == null or one._game == null or knows(one):
		return
	for part: String in one.called.split(" ", false):
		if not part.ends_with(".") and part not in ["Officer", "Chief", "HM1", "PFC", "PVT", "LT"] and RegEx.create_from_string("\\b%s\\b" % part).search(line):
			learn(one._game, one.called)
			return
