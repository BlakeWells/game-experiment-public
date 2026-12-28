class_name VanceMan
extends ArmedResident
## Garret Vance and the two men of his company who guard the family, see VanceFamily. All three have a pistol with the papers for it:
## neither the police nor the soldiers take them for somebody dangerous, and the criminal leaves them alone. Garret is somebody
## whom the police and the military know by name.

## What takes him away from floor 22.
const OUTSIDE := ["search", "pick_up", "fetch", "ask_soldiers", "bag_body", "gather_engine", "find_plug", "take_plug", "mains"]
const ROUNDS := {"father": 52, "guard": 24}


func rounds_at_first() -> int:
	return ROUNDS[data.family]


func is_licensed() -> bool:
	return true


## They are used to being in charge. No hiding, no whispering, and the lamps stay on.
func stands_tall() -> bool:
	return true


func sits_down() -> bool:
	return false


func is_father() -> bool:
	return data.family == "father"


func family() -> VanceFamily:
	return _game.alife.family


## The company built these doors, and its card opens them.
func opens_company_doors() -> bool:
	return true


## He needs wire, wherever he finds it.
func wants_thing(id: String) -> bool:
	return id == "electric_scrap" and is_father() and needs_scrap() or super(id)


func needs_scrap() -> bool:
	return DeedsOfFamily.broken_intercom(_game) != null and not "electric_scrap" in pack


func can_be_threatened() -> bool:
	return false


func seen_as() -> String:
	return super() if is_father() or Names.knows(self) or prompt() == "" else FamilyTalk.SEEN_AS


func mumble() -> String:
	return super() if mind.sure_of(Mind.IT) > 0.15 else FamilyTalk.MUMBLES[data.family].pick_random()


# --- talking ----------------------------------------------------------------------------------------------------------------

func talk() -> Dictionary:
	if mind.madness:
		return super()
	if is_father() and family().missing():
		family().am_told()
	return FamilyTalk.FATHER if is_father() else FamilyTalk.GUARD


func words() -> Dictionary:
	var all := super()
	var misses := family().missing()
	var hello: Array = FamilyTalk.FATHER_HELLO if is_father() else FamilyTalk.GUARD_HELLO
	if not _game.squad.rescue.has(self):
		all.hello = hello.pick_random()
	all.girl = family().thanks_for() if owes_thanks() else VanceFamily.names_of(misses)
	if is_father():
		var cop := is_captain()
		all.merge({
			girls_are = FamilyTalk.GIRLS_ARE.home if misses.is_empty() else (FamilyTalk.FATHER_SENT if misses.size() == 1 and memory.get("sent_at", -INF) >= memory.get("missed_since", INF) else FamilyTalk.GIRLS_ARE.out) % all.girl,
			called = FamilyTalk.CALLED[_called()],
			offers = ((FamilyTalk.OFFERS_COP if cop else FamilyTalk.OFFERS).pick_random() as String).format(all),
			way = FamilyTalk.WAYS["both" if misses.size() > 1 else "up" if VanceFamily.ALICE in misses else "down"],
			thanks = (FamilyTalk.THANKS.pick_random() as String).format(all),
			reward = (FamilyTalk.REWARDS if family().rewarded.size() < 2 else FamilyTalk.REWARDS_AGAIN).pick_random(),
		}, true)
	else:
		all.who = FamilyTalk.GUARD_WHO % called
		all.girls_are = FamilyTalk.GUARD_SEARCHES % VanceFamily.first_name(memory.sent_for) if memory.get("sent_for", "") else FamilyTalk.GUARD_GIRLS.home if misses.is_empty() else FamilyTalk.GUARD_GIRLS.out % all.girl
	return all


func _called() -> String:
	if family().calls.is_empty():
		return "never" if DeedsOfFamily.broken_intercom(_game) else "soon"
	var last: Dictionary = family().calls[-1]
	return last.to if last.answered else "nobody"


func misses_one() -> bool:
	return is_father() and family().missing().size() == 1


func misses_two() -> bool:
	return is_father() and family().missing().size() > 1


func owes_thanks() -> bool:
	return is_father() and family().owes_thanks()


## Garret stays in the flat as long as he has his men for whatever is outside, unless he is hungry. One of the two stays at the
## door and gets the food, the other one stays with the family. See Living._deeds.
func leaves_to_his_men() -> Array:
	if DeedsOfFamily._is_hungry(self):
		return []
	if is_father():
		return OUTSIDE if family().has_men() else []
	if memory.get("sent_for", "") or memory.get("brings_home", false):
		return []
	return OUTSIDE + ["guard_family", "guard_halls"] if family().is_inside(self) else ["guard_near"]


## Whoever plays the police: they get no gun, but the family listens to them.
func is_captain() -> bool:
	return _game.alife.holding.is_colleague()


func is_thanked() -> void:
	family().is_thanked()


func gives_reward() -> void:
	family().gives_reward()


func could_move_down() -> bool:
	return is_father() and is_captain() and family().can_be_asked_down() and not memory.get("moved_down", false)


## He only comes along once somebody has brought him a daughter, and not while another one is missing whom nobody has brought.
func moves_down() -> String:
	if not family().owes_thanks() and (family().missing() or family().brought.is_empty()):
		return "stays_down"
	return "goes_down" if family().move_down() > 0 else "no_room"


func needs_my_scrap() -> bool:
	return is_father() and needs_scrap() and _game.inventory.has("electric_scrap")


func gets_scrap() -> void:
	_game.inventory.use_up("electric_scrap")
	gets("electric_scrap")
	mind.opinions.remember("brought", "player")
