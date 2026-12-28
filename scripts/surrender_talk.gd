class_name SurrenderTalk
## Talking to somebody who has given up to the survivor: on the ground, or with their hands up, see Shouts and Gunpoint. It takes
## the place of whatever they talk about otherwise, until they are let go. They do what they are told: `game.alife.shouts` moves them.
##
## What only looks like a person is asked the same and says the same. Only what it is asked about itself is as wrong as ever.
## `police` beside an answer are the words of an officer.

const UP := "Get back up."
const HANDS_DOWN := "Put your hands down."
const DOWN := "Get down on the ground."
const DOWN_AGAIN := "Get back down on the ground."
const STAY := "Stay down. Don't move until I'm gone."
const HANDS := "Show me your hands."
const ARMED := "Are you carrying a weapon?"
const DROP := "Throw your weapons away."
const SEARCH := "Don't move. I'm going to search your pockets."
const FREE := "You can go."
const HOME := "Go back to your apartment and stay there."
const HERE := "What are you doing here?"
const LIVES := "Which apartment do you stay in?"
const SORRY := "I'm sorry. I had to be sure about you."

## By what they are like, and what they see in my hands.
const SCARED := ["Please don't shoot me. I did what you said.", "I'm not moving! What do you want from me?", "Please. I just live here. Don't hurt me."]
const CALM := ["I did what you said. What do you want?", "I'm not a danger to you. Tell me what you want."]
const FRIEND := ["It's me! Why are you doing this?", "You know me. Can you tell me what this is about?"]
const NO_GUN := ["You put the gun away. Can I get up now?", "Is it over? Can I get up?"]
const NO_GUN_UP := ["You put the gun away. Can I put my hands down?", "Is it over? Can I put my hands down?"]

const GETS_UP := ["Okay. I'm getting up. Slowly.", "Thank you. I'm getting up. No sudden moves, see?", "All right. I'm up in a second."]
const HANDS_COME_DOWN := ["Okay. Slowly. See? Nothing in them.", "Thank you. My arms were getting heavy."]
const GETS_DOWN := ["Okay! I'm going down! Don't shoot!", "Again? Okay. Okay! I'm down."]
const STAYS := ["I won't move. I promise. Just go.", "I'll stay right here. I won't even look up."]
const SHOWS := ["Here! My hands are empty!", "Look. Both of them. There's nothing in them."]
const NOTHING := ["No. I don't have a weapon. Search me.", "No! I have nothing. Look in my pockets."]
const ADMITS := ["Yes. I have a {weapon}. I won't touch it.", "A {weapon}. It's only to protect myself. I swear."]
const THROWS := ["Okay! There. That was my {weapon}. I have nothing else.", "Take the {weapon}! I don't want it. Just don't shoot."]
const HAS_NONE := ["I don't have a weapon! Search me if you don't believe me.", "I have nothing to throw away. Look in my pockets."]
const GOES := ["Thank you. I'm going.", "Okay. I'm leaving. Don't follow me.", "I can go? Okay. Okay. I'm gone."]
const GOES_HOME := ["Okay. I'm going home. I'll lock the door.", "Yes. Straight home. I won't come out."]
const LIVES_IN := ["In %s. Please don't come there.", "I live in %s."]
const LIVES_ON := ["On floor %d. I won't tell you which door.", "Floor %d. That's all I'm saying."]
const NO_HOME := ["Nowhere. I sleep where it's quiet.", "I don't have an apartment any more."]


static func fits(game: Game, one: Person) -> bool:
	return game.alife.shouts.has_given_up(one)


static func begin(game: Game, one: Person) -> void:
	game.alife.shouts.waits_for_word(one)
	one.look_at_survivor()
	if Conversation.open(game, one.global_position, one.called, Dialogue.new(tree(game, one), one).step, one):
		one.memory.met = true


static func tree(game: Game, one: Person) -> Dictionary:
	var shouts := game.alife.shouts
	var is_low := func() -> bool: return shouts.has_down(one)
	var is_up := func() -> bool: return not shouts.has_down(one)
	var has_hands_up := func() -> bool: return shouts.keeps_hands_up(one)
	var stands := func() -> bool: return not shouts.has_down(one) and not shouts.keeps_hands_up(one)
	var asked := {}
	var once := func(what: String) -> Callable: return func() -> bool: return not asked.has(what)
	var says := func(what: String, how: Callable) -> Callable: return func() -> Dictionary:
		asked[what] = true
		return {says = how.call(), answers_of = "hub"}
	var answers := [
		{say = UP, topic = "Demand", keeps = true, "if" = is_low, do = says.call("up", func() -> String:
			shouts.stands_up(one)
			return GETS_UP.pick_random())},
		{say = HANDS_DOWN, topic = "Demand", keeps = true, "if" = has_hands_up, do = says.call("up", func() -> String:
			shouts.stands_up(one)
			return HANDS_COME_DOWN.pick_random())},
		{say = STAY, topic = "Demand", "if" = is_low, do = func() -> Dictionary:
			shouts.stays_down(one)
			return {says = STAYS.pick_random(), ends = true, answers = []}},
		{say = DOWN, police = "Get on the ground. Hands where I can see them.", topic = "Demand", "if" = has_hands_up, do = says.call("down", func() -> String:
			shouts.goes_down(one)
			return GETS_DOWN[0])},
		{say = DOWN_AGAIN, topic = "Demand", "if" = stands, do = says.call("down", func() -> String:
			shouts.goes_down(one)
			return GETS_DOWN.pick_random())},
		{say = HANDS, topic = "Demand", "if" = once.call("hands"), do = says.call("hands", func() -> String: return SHOWS.pick_random())},
		{say = DROP, police = "Any weapons, throw them away. Slowly.", topic = "Demand", "if" = once.call("drop"), do = says.call("drop", _throws.bind(game, one))},
		{say = SEARCH, police = "Don't move. I'm going to search you.", topic = "Demand", "if" = is_low, do = func() -> String:
			game.frisk.begin.call_deferred(one) # once this is closed
			return ""},
		{say = FREE, police = "You're free to go.", topic = "Demand", do = func() -> Dictionary:
			shouts.lets_go(one, false)
			return {says = GOES.pick_random(), ends = true, answers = []}},
		{say = HOME, topic = "Demand", do = func() -> Dictionary:
			shouts.lets_go(one, true)
			return {says = GOES_HOME.pick_random(), ends = true, answers = []}},
		{say = Names.ASKS, topic = "Ask", "if" = func() -> bool: return not Names.knows(one), do = says.call("name", func() -> String:
			var line: String = Names.TELLS.pick_random().format({whole = one.called, short = one.called.get_slice(" ", 0)})
			Names.hears(one, line)
			return line)},
		{say = HERE, topic = "Ask", "if" = func() -> bool: return shouts.was_at(one) != "", do = says.call("here", func() -> String: return shouts.was_at(one))},
		{say = LIVES, topic = "Ask", "if" = once.call("lives"), do = says.call("lives", _lives.bind(game, one))},
		{say = ARMED, police = "Do you have any weapons on you?", topic = "Ask", "if" = once.call("armed"), do = says.call("armed", _is_armed.bind(game, one))},
		{say = SORRY, police = "Sorry about this. I have to check everybody.", topic = "Tell", "if" = once.call("sorry"), do = says.call("sorry", func() -> String: return game.favors.sorry(one)[0])},
		{say = "Nothing.", topic = Topic.GOODBYE, "if" = is_up},
	]
	return {start = "hub", nodes = {"hub": {says = _begins(game, one), answers = answers}}}


static func _begins(game: Game, one: Person) -> String:
	if one.mind.opinions.of("player") >= Opinions.LIKES:
		return FRIEND.pick_random()
	if Threat.in_view(game) == Threat.Weapon.NONE:
		return (NO_GUN if game.alife.shouts.has_down(one) else NO_GUN_UP).pick_random()
	return (SCARED if game.alife.gunpoint._nerve(one) < Gunpoint.TIMID else CALM).pick_random()


# --- what they have on them ------------------------------------------------------------------------------------------------------

## "knife", "pistol" or "".
static func weapon_of(one: Person) -> String:
	if not one is Civilian:
		return ""
	if one.has_gun():
		return Threat.GUNS.get(Folk.GUNS[one.data.gun].item, "gun")
	for id: String in one.pack:
		if id in Civilian.BLADES:
			return Threat.BLADES.get(id, "knife")
	return ""


## Whoever has the nerve for it says no, and only a search shows better. Nobody dares that with a gun before them twice.
static func _is_armed(game: Game, one: Person) -> String:
	var weapon := weapon_of(one)
	if weapon == "" or game.alife.gunpoint._nerve(one) >= Gunpoint.BRAVE:
		return NOTHING.pick_random()
	return ADMITS.pick_random().format({weapon = weapon})


static func _throws(game: Game, one: Person) -> String:
	var weapon := weapon_of(one)
	if weapon == "" or Threat.in_view(game) == Threat.Weapon.NONE and game.alife.gunpoint._nerve(one) >= Gunpoint.BRAVE:
		return HAS_NONE.pick_random()
	one.throws_weapons()
	return THROWS.pick_random().format({weapon = weapon})


# --- where they live -----------------------------------------------------------------------------------------------------------

static func _lives(game: Game, one: Person) -> String:
	if one is Convert:
		return LIVES_IN.pick_random() % one.words().wrong
	var who := one as Civilian
	var room: String = game.alife.band_of(who).home
	if room == "" or who.living() == null:
		return NO_HOME.pick_random()
	if who.lies_to_me():
		return LIVES_IN.pick_random() % game.requests._wrong_room(who)
	if game.alife.gunpoint._nerve(who) >= Gunpoint.BRAVE and who.mind.opinions.of("player") < Opinions.LIKES:
		return LIVES_ON.pick_random() % game.building.floor_of(Building.place(room))
	who.memory.told_home = room
	return LIVES_IN.pick_random() % Building.ROOMS[room][0]
