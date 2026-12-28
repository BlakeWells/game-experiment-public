class_name Opinions
extends RefCounted
## What one person thinks of each of the others, from -100 to 100. It is nothing but the sum of what they remember: each
## thing that somebody did is worth something, fades until it is forgotten, and counts a little less each time it happens
## again. The idea is RimWorld's. Nobody has an opinion of somebody whom they never met, saw or were told about.
##
## Every Mind has one (`mind.opinions`). Something happens in one place only: `game.alife.social.did(...)`, which finds out
## who noticed it. `remember` is for what only concerns the one who remembers it. Talking passes it on, see `tell`.

## `me`: worth for whom it was done to, `saw`: for those who saw it done to somebody else (0: nobody else cares), and hours
## until it is forgotten. `first` are the words for whoever it was done to, `third` for others about {to}, `gossip` for
## things that are worth telling. `most` is what all of one kind together can be worth. `sized`: `me` and `saw` are for each
## point that it was worth, so no two are the same, and Trading already counts a further one less.
const KINDS := {
	"chat": {me = 3.0, saw = 0.0, hours = 72.0, most = 9.0, first = "We talked"},
	"deep": {me = 14.0, saw = 0.0, hours = 240.0, most = 30.0, first = "We talked about what matters"},
	"kind": {me = 10.0, saw = 0.0, hours = 240.0, most = 25.0, first = "Said something kind"},
	"yelled_at": {me = -3.0, saw = 0.0, hours = 48.0, most = 12.0, first = "Yelled at me"},
	"slight": {me = -7.0, saw = 0.0, hours = 168.0, most = 25.0, first = "Was rude to me"},
	"insult": {me = -16.0, saw = 0.0, hours = 240.0, most = 45.0, first = "Insulted me"},
	"fed": {me = 28.0, saw = 8.0, hours = 240.0, most = 60.0, first = "Gave me food", third = "gave {to} food"},
	"watered": {me = 24.0, saw = 6.0, hours = 240.0, most = 50.0, first = "Gave me water", third = "gave {to} water"},
	"gave": {me = 1.0, saw = 0.25, hours = 240.0, most = 75.0, sized = true, first = "Gave me things", third = "gave {to} things"},
	"traded": {me = 12.0, saw = 0.0, hours = 168.0, most = 25.0, first = "Traded fairly with me"},
	"treated": {me = 30.0, saw = 10.0, hours = 360.0, most = 60.0, first = "Treated my wounds", third = "patched {to} up"},
	"rescued": {me = 45.0, saw = 12.0, hours = 480.0, most = 60.0, first = "Got me out of danger", third = "got {to} out of danger"},
	"saved": {me = 85.0, saw = 25.0, hours = 900.0, most = 95.0, first = "Saved my life when I was bleeding to death", third = "saved {to} from bleeding to death"},
	"brought_girl": {me = 90.0, saw = 20.0, hours = 900.0, most = 95.0, first = "Brought my daughter back", third = "brought {to} a daughter back"},
	"warned": {me = 8.0, saw = 0.0, hours = 120.0, most = 16.0, first = "Warned me"},
	"taught": {me = 12.0, saw = 4.0, hours = 360.0, most = 40.0, first = "Told me how to survive that thing", third = "told {to} how to survive that thing"},
	"fought": {me = 12.0, saw = 12.0, hours = 240.0, most = 30.0, first = "Fought that thing", third = "stood up to that thing"},
	"killed_one": {me = 16.0, saw = 16.0, hours = 360.0, most = 40.0, first = "Killed one of them", third = "killed one of them"},
	"brought": {me = 20.0, saw = 8.0, hours = 240.0, most = 40.0, first = "Brought what was needed", third = "brought supplies"},
	"survived": {me = 14.0, saw = 0.0, hours = 360.0, most = 40.0, first = "We got through it together"},
	"tag": {me = 35.0, saw = 0.0, hours = 600.0, most = 60.0, first = "Brought back what a dead friend wore"},
	"neighbor": {me = 12.0, saw = 0.0, hours = 600.0, most = 12.0, first = "We were neighbors before"},
	"comrade": {me = 45.0, saw = 0.0, hours = INF, most = 100.0, first = "One of my own"},
	"mourned": {me = 14.0, saw = 0.0, hours = 480.0, most = 36.0, first = "We miss the same person"},
	"relief": {me = 9.0, saw = 0.0, hours = 240.0, most = 18.0, first = "Talked to me when I was alone"},
	"achieved": {me = 10.0, saw = 0.0, hours = 240.0, most = 30.0, first = "We reached what we wanted, together"},
	"company": {me = 5.0, saw = 0.0, hours = 96.0, most = 30.0, first = "We live together"},
	"drove_off": {me = -20.0, saw = -4.0, hours = 120.0, most = 50.0, first = "Drove me away from food", third = "drove {to} away from food"},
	"refused": {me = -8.0, saw = 0.0, hours = 72.0, most = 20.0, first = "Sent me away hungry"},
	"intrudes": {me = -60.0, saw = 0.0, hours = 60.0, most = 90.0, first = "Would not leave my home"},
	"hosted": {me = 12.0, saw = 0.0, hours = 360.0, most = 36.0, first = "Had me over to talk"},
	"stood_up": {me = -6.0, saw = 0.0, hours = 72.0, most = 18.0, first = "Invited me and left me at the door"},
	"accused": {me = -20.0, saw = -4.0, hours = 240.0, most = 40.0, first = "Said I'm not human", third = "said that {to} is not human"},
	"suspected": {me = -30.0, saw = 0.0, hours = 36.0, most = 30.0, first = "May not be human"},
	"lied": {me = -30.0, saw = 0.0, hours = 360.0, most = 50.0, first = "Told me that it was gone"},
	"kept_word": {me = 14.0, saw = 0.0, hours = 360.0, most = 30.0, first = "Kept a promise"},
	"broke_word": {me = -14.0, saw = 0.0, hours = 240.0, most = 40.0, first = "Broke a promise"},
	"took_in": {me = 25.0, saw = 0.0, hours = 600.0, most = 25.0, first = "Took me in"},
	"kicked": {me = -15.0, saw = 0.0, hours = 72.0, most = 60.0, first = "Kicked at my door"},
	"threatened": {me = -14.0, saw = -4.0, hours = 168.0, most = 30.0, first = "Threatened me", third = "threatened {to}"},
	"held_up": {me = -26.0, saw = -12.0, hours = 240.0, most = 40.0, first = "Threatened me with a weapon", third = "threatened {to} with a weapon"},
	"frisked": {me = -40.0, saw = -12.0, hours = 360.0, most = 60.0, first = "Went through my pockets with a gun in my face", third = "searched {to} at gunpoint"},
	"called_it": {me = -30.0, saw = 0.0, hours = 60.0, most = 60.0, first = "Somebody says they are not human any more"},
	"driven_out": {me = -12.0, saw = -8.0, hours = 360.0, most = 30.0, first = "Drove me out of my home", third = "drove {to} out of their home"},
	"let_pack": {me = 6.0, saw = 0.0, hours = 120.0, most = 6.0, first = "Let me take my things"},
	"cornered": {me = -80.0, saw = 0.0, hours = 3.0, most = 80.0, first = "Came at me with a weapon"},
	"defied": {me = -80.0, saw = 0.0, hours = 10.0, most = 80.0, first = "Said no to me"},
	"enraged": {me = -90.0, saw = 0.0, hours = 10.0, most = 90.0, first = "Would not leave me what was mine"},
	"pulled_knife": {me = -60.0, saw = -10.0, hours = 48.0, most = 80.0, first = "Pulled a knife on me", third = "pulled a knife on {to}"},
	"stole": {me = -50.0, saw = -14.0, hours = 240.0, most = 90.0, first = "Stole my food", third = "stole from {to}"},
	"looted_base": {me = -100.0, saw = 0.0, hours = 72.0, most = 100.0, first = "Stole our supplies"},
	"broke_in": {me = -35.0, saw = -10.0, hours = 240.0, most = 60.0, first = "Broke my door open", third = "broke open the door of {to}"},
	"took_plug": {me = -30.0, saw = -18.0, hours = 240.0, most = 60.0, first = "Took the plug out of our generator", third = "took the plug out of a generator"},
	"robbed": {me = -65.0, saw = -25.0, hours = 360.0, most = 100.0, first = "Robbed me", third = "robbed {to}"},
	"shot": {me = -70.0, saw = -25.0, hours = 240.0, most = 100.0, first = "Attacked me", third = "attacked {to}"},
	"killed": {me = -90.0, saw = -60.0, hours = 600.0, most = 100.0, first = "Killed somebody", third = "killed {to}"},
}
## Each further one of the same kind counts so much of the one before.
const AGAIN := 0.8
const TRUSTS := 60.0
const LIKES := 20.0
const DISLIKES := -20.0
const HATES := -60.0
## What is told counts half, and nothing below this is told at all, or believed from somebody they do not like.
const TOLD := 0.5
const WORTH_TELLING := 3.0
const MOST := 40

## [{what, who, to, worth, how, at, key}], the oldest first. `who` did it, `to` is whom they did it to ("" for the one who
## remembers), `how` is "me", "saw" or "told".
var all: Array = []
var _game: Game


func _init(game: Game) -> void:
	_game = game


## `key` names the event itself, so that nobody counts it twice, whoever tells them.
func remember(what: String, who: String, how := "me", to := "", key := "", worth := NAN, size := 1.0) -> bool:
	if who == "" or key and knows(key):
		return false
	var by: float = worth if not is_nan(worth) else (KINDS[what].me if how == "me" else KINDS[what].saw) * size
	if by == 0.0:
		return false
	all.append({what = what, who = who, to = to, worth = by, how = how, at = _game.traces.now(), key = key, size = size})
	_tidy()
	return true


## They let go of it before its time.
func forget(what: String, who: String) -> void:
	all = all.filter(func(one: Dictionary) -> bool: return one.what != what or one.who != who)


func knows(key: String) -> bool:
	return all.any(func(one: Dictionary) -> bool: return one.key == key)


## From -100 to 100.
func of(who: String) -> float:
	if not has_any(who):
		return 0.0
	return clampf(reasons(who).reduce(func(sum: float, one: Array) -> float: return sum + one[1], 0.0), -100.0, 100.0)


func has_any(who: String) -> bool:
	return all.any(func(one: Dictionary) -> bool: return one.who == who)


## What it is made of: [[entry, what it counts now], ...], the weightiest first. Only the newest of each kind and whom it
## was done to counts in full.
func reasons(who: String) -> Array:
	var sums := {}
	var times := {}
	var found := []
	for i in range(all.size() - 1, -1, -1):
		var one: Dictionary = all[i]
		if one.who != who:
			continue
		var now: float = _left(one) * one.worth * (1.0 if KINDS[one.what].get("sized", false) else pow(AGAIN, times.get(one.what, 0)))
		times[one.what] = times.get(one.what, 0) + 1
		var most: float = KINDS[one.what].most
		var before: float = sums.get(one.what, 0.0)
		sums[one.what] = clampf(before + now, -most, most)
		now = sums[one.what] - before
		if absf(now) >= 0.5:
			found.append([one, now])
	found.sort_custom(func(a: Array, b: Array) -> bool: return absf(a[1]) > absf(b[1]))
	return found


static func size_of(one: Dictionary) -> float:
	return one.get("size", 1.0)


## What all of one kind counts now.
func sum_of(who: String, what: String) -> float:
	return reasons(who).reduce(func(sum: float, one: Array) -> float: return sum + (one[1] if one[0].what == what else 0.0), 0.0)


## Uses up so much of what they think of somebody: every good memory loses the same share of its worth.
func spend(who: String, by: float) -> void:
	var good := all.filter(func(one: Dictionary) -> bool: return one.who == who and one.worth > 0.0)
	var worth := good.map(func(one: Dictionary) -> float: return one.worth)
	var goal := of(who) - by
	var low := 0.0
	var high := 1.0
	for i in 20: # what repeats and what is capped does not count in full, so the share has to be looked for
		var share := (low + high) / 2.0
		for k in good.size():
			good[k].worth = worth[k] * share
		if of(who) > goal:
			high = share
		else:
			low = share
	_tidy()


func _left(one: Dictionary) -> float:
	return clampf(1.0 - (_game.traces.now() - one.at) / KINDS[one.what].hours, 0.0, 1.0)


## Of whom they have an opinion, the strongest first.
func everybody() -> Array:
	var who := {}
	for one: Dictionary in all:
		who[one.who] = true
	var ids := who.keys().filter(func(id: String) -> bool: return absf(of(id)) >= 1.0)
	ids.sort_custom(func(a: String, b: String) -> bool: return absf(of(a)) > absf(of(b)))
	return ids


# --- telling others -----------------------------------------------------------------------------------------------------

## The most important thing that the other one does not know yet, or {}. Nobody tells people what they did themselves.
func news_for(other: Person) -> Dictionary:
	var best := {}
	for one: Dictionary in all:
		if one.key == "" or not KINDS[one.what].has("third") or one.who == other.id_of() or one.to == other.id_of() or other.mind.opinions.knows(one.key):
			continue
		if absf(worth_to_others(one)) >= WORTH_TELLING and (best.is_empty() or absf(worth_to_others(one)) > absf(worth_to_others(best))):
			best = one
	return best


## What somebody makes of it who only hears about it.
func worth_to_others(one: Dictionary) -> float:
	return (one.worth if one.how != "me" else float(KINDS[one.what].saw) * size_of(one)) * TOLD * _left(one)


## Returns false when the other one does not believe it, because they think little of whoever tells it.
func tell(one: Dictionary, from: Person, other: Person) -> bool:
	if other.mind.opinions.of(from.id_of()) <= DISLIKES:
		return false
	return other.mind.opinions.remember(one.what, one.who, "told", one.to if one.how != "me" else from.id_of(), one.key, worth_to_others(one), size_of(one))


# --- words ----------------------------------------------------------------------------------------------------------------

static func word(value: float) -> String:
	if value >= TRUSTS:
		return "Trusts you"
	if value >= LIKES:
		return "Likes you"
	if value <= HATES:
		return "Hates you"
	return "Dislikes you" if value <= DISLIKES else "Indifferent"


## Why, in a few words, from the side of whoever remembers it.
func why(one: Dictionary) -> String:
	if one.how == "me":
		return KINDS[one.what].first
	var third: String = KINDS[one.what].get("third", "")
	var words := third.format({to = _game.alife.social.name_of(one.to)})
	return ("Saw it: " if one.how == "saw" else "Was told: ") + words


# --- keeping it -----------------------------------------------------------------------------------------------------------

func _tidy() -> void:
	all = all.filter(func(one: Dictionary) -> bool: return _left(one) > 0.0)
	while all.size() > MOST: # what weighs least goes first
		var least := 0
		for i in all.size():
			if absf(all[i].worth) * _left(all[i]) < absf(all[least].worth) * _left(all[least]):
				least = i
		all.remove_at(least)


func to_save() -> Array:
	return all.duplicate(true)


func from_save(kept: Array) -> void:
	all = kept.filter(func(one: Dictionary) -> bool: return KINDS.has(one.get("what", ""))).duplicate(true)
