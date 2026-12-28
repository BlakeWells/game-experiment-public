class_name Body
extends RefCounted
## What is wrong with the body, limb by limb, and what helps. Add an injury to KINDS or a treatment to
## STEPS, and the body screen shows it.

const PARTS := {
	"head": "Head", "torso": "Torso", "left_arm": "Left arm", "right_arm": "Right arm",
	"left_leg": "Left leg", "right_leg": "Right leg",
}
## `steps` is what helps, in order. `bleeds` is how fast it bleeds until it is bandaged, see Needs.BLEEDS.
## `hurts` is how much the limb is out of use, and `heals` the hours it takes once it is treated.
const KINDS := {
	"cut": {name = "Cut", steps = ["clean", "bandage"], bleeds = 0.012, hurts = 0.3, heals = 30.0, open = true},
	"deep": {name = "Deep wound", steps = ["press", "clean", "stitch", "bandage"], bleeds = 0.09, hurts = 0.6, heals = 90.0, open = true},
	"shot": {name = "Gunshot wound", steps = ["press", "clean", "stitch", "bandage"], bleeds = 0.12, hurts = 0.7, heals = 110.0, open = true},
	"sprain": {name = "Sprain", steps = ["bandage"], bleeds = 0.0, hurts = 0.5, heals = 40.0, open = false},
	"fracture": {name = "Fracture", steps = ["splint"], bleeds = 0.0, hurts = 1.0, heals = 140.0, open = false},
	"burn": {name = "Burn", steps = ["cool", "bandage"], bleeds = 0.0, hurts = 0.4, heals = 50.0, open = true},
}
## `with` lists what can be used, best first. Nothing means that bare hands do.
const STEPS := {
	"press": {name = "Press on it", seconds = 4.0, with = []},
	"clean": {name = "Clean it", seconds = 2.5, with = ["disinfectant", "water", "medkit", "trauma_kit"]},
	"disinfect": {name = "Disinfect it", seconds = 2.5, with = ["disinfectant", "medkit", "trauma_kit"]},
	"cool": {name = "Cool it", seconds = 3.0, with = ["water", "trauma_kit"]},
	"stitch": {name = "Stitch it", seconds = 6.0, with = ["trauma_kit", "sewing_kit"]},
	"bandage": {name = "Bandage it", seconds = 3.0, with = ["bandage", "medkit", "trauma_kit", "cloth"]},
	"splint": {name = "Splint it", seconds = 5.0, with = ["splint", "trauma_kit"]},
}
## Hours until an open injury that nobody cleaned is infected, and one that was dressed with a rag.
const INFECTED_AFTER := 12.0
const RAG_INFECTED_AFTER := 30.0
const INFECTION_TAKES := 0.02


class Injury:
	var part := ""
	var kind := ""
	## The steps already taken.
	var done: Array[String] = []
	var hours := 0.0
	var healed := 0.0
	var infected := false
	var rag := false

	func name() -> String:
		return KINDS[kind].name

	func is_treated() -> bool:
		return not infected and KINDS[kind].steps.all(func(step: String) -> bool: return step in done)

	func bleeding() -> float:
		var left: float = KINDS[kind].bleeds
		if "bandage" in done:
			return 0.0 if not kind in ["deep", "shot"] or "stitch" in done else left * 0.15
		return left * (0.3 if "press" in done else 1.0)

	## What still helps, in order. An infection comes first.
	func steps() -> Array[String]:
		var left: Array[String] = []
		if infected:
			left.append("disinfect")
		for step: String in KINDS[kind].steps:
			if not step in done:
				left.append(step)
		# Nobody has to hold a wound that is dressed already.
		if "bandage" in done:
			left.erase("press")
		return left

	## It takes blood or health by the hour until something is done.
	func is_bad() -> bool:
		return infected or bleeding() > 0.05

	func words() -> String:
		if infected:
			return "Infected. Hot and swollen."
		if bleeding() > 0.05:
			return "Bleeding badly."
		if bleeding() > 0.0:
			return "Bleeding slowly."
		if is_treated():
			return "Healing."
		return "Not dirty, but open." if "clean" in done else "Sore."


var injuries: Array[Injury] = []
## Hours for which painkillers still work.
var numb_for := 0.0
const NUMB := 0.25


## From 0 to 1, the worst injury and a little for each other one.
func pain() -> float:
	var worst := 0.0
	var all := 0.0
	for injury: Injury in injuries:
		var hurts: float = (KINDS[injury.kind].hurts * (0.45 if injury.is_treated() else 1.0) + (0.25 if injury.infected else 0.0)) * (1.0 - injury.healed)
		worst = maxf(worst, hurts)
		all += hurts
	return clampf(worst + 0.3 * (all - worst), 0.0, 1.0) * (NUMB if numb_for > 0.0 else 1.0)


## Painkillers.
func numb(hours: float) -> void:
	numb_for = maxf(numb_for, hours)


func hurt(part: String, kind: String) -> Injury:
	var injury := Injury.new()
	injury.part = part
	injury.kind = kind
	injuries.append(injury)
	return injury


func at(part: String) -> Array[Injury]:
	return injuries.filter(func(injury: Injury) -> bool: return injury.part == part)


## The health lost each hour. What bleeds takes blood instead.
func drain() -> float:
	return injuries.reduce(func(sum: float, injury: Injury) -> float: return sum + (INFECTION_TAKES if injury.infected else 0.0), 0.0)


## All that bleeds, together.
func bleeding() -> float:
	return injuries.reduce(func(sum: float, injury: Injury) -> float: return sum + injury.bleeding(), 0.0)


func is_bleeding() -> bool:
	return injuries.any(func(injury: Injury) -> bool: return injury.bleeding() > 0.0)


func is_urgent() -> bool:
	return injuries.any(func(injury: Injury) -> bool: return injury.is_bad())


## All of it in a word or two, for the line that leads to the body screen.
func summary() -> String:
	var open := injuries.filter(func(injury: Injury) -> bool: return not injury.is_treated()).size()
	if is_bleeding():
		return "bleeding"
	if injuries.any(func(injury: Injury) -> bool: return injury.infected):
		return "infected"
	if open == 0:
		return "healing" if injuries else ""
	return "one injury" if open == 1 else "%d injuries" % open


func pass_time(hours: float) -> void:
	numb_for = maxf(0.0, numb_for - hours)
	for injury: Injury in injuries.duplicate():
		injury.hours += hours
		var open: bool = KINDS[injury.kind].open
		var after := RAG_INFECTED_AFTER if injury.rag else INFECTED_AFTER
		if open and not injury.infected and (injury.rag or not _is_clean(injury)) and injury.hours > after:
			injury.infected = true
		if injury.is_treated():
			injury.healed += hours / (KINDS[injury.kind].heals * Careers.much("heal"))
			if injury.healed >= 1.0:
				injuries.erase(injury)


func _is_clean(injury: Injury) -> bool:
	return "clean" in injury.done or "cool" in injury.done


## The best carried thing for a step: its id, "" when bare hands do, or null when there is nothing.
static func supply(step: String, inventory: Inventory) -> Variant:
	if STEPS[step].with.is_empty():
		return ""
	for id: String in STEPS[step].with:
		if inventory.has(id):
			return id
	return null


## Takes the step and uses up what it needs. False when that is not carried.
func treat(injury: Injury, step: String, inventory: Inventory) -> bool:
	var id: Variant = supply(step, inventory)
	if id == null or not step in injury.steps():
		return false
	if id != "" and id != "kitchen_knife":
		inventory.use_up(id)
	if step == "disinfect":
		injury.infected = false
		injury.rag = false
		injury.hours = 0.0
		if not "clean" in injury.done:
			injury.done.append("clean")
	else:
		injury.done.append(step)
	if step == "bandage":
		injury.rag = id == "cloth"
	return true


## Somebody who knows how to and has everything with them sees to all of it.
func dress_all() -> void:
	for injury in injuries:
		if injury.is_treated():
			continue
		injury.infected = false
		injury.rag = false
		injury.hours = 0.0
		for step: String in injury.steps():
			injury.done.append(step)


## 0 while a limb works, 1 when it is of no use.
func trouble(part: String) -> float:
	var most := 0.0
	for injury in at(part):
		most = maxf(most, KINDS[injury.kind].hurts * (0.45 if injury.is_treated() else 1.0) + (0.2 if injury.infected else 0.0))
	return minf(most, 1.0)


## How much slower the survivor is on foot, from 0 to 1.
func lame() -> float:
	return 0.45 * maxf(trouble("left_leg"), trouble("right_leg"))


## Nobody runs on a broken leg, splint or not.
func can_run() -> bool:
	return not (at("left_leg") + at("right_leg")).any(func(injury: Variant) -> bool: return injury.kind == "fracture")


## How much longer things done by hand take. 1 is normal.
func clumsy() -> float:
	return 1.0 + 0.7 * maxf(trouble("left_arm"), trouble("right_arm")) + 0.3 * trouble("head")


## What the survivor feels of a limb, in a few words.
func effect(part: String) -> String:
	if trouble(part) == 0.0:
		return ""
	return {"head": "Hard to focus.", "torso": "Short of breath."}.get(part, "Slower on foot." if part.ends_with("leg") else "Hands take longer.")
