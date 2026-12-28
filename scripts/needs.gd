class_name Needs
extends RefCounted
## What the body needs. Every level goes from 1, fine, to 0, and runs down with the hours of the game.
## Add a need by giving it a line in ALL and a picture in art/ui.

## `lasts` is hours from full to empty. `words` are the survivor's own, for each of the three stages.
const ALL := {
	"health": {name = "Health", lasts = 0.0, words = ["That stings.", "I'm hurt.", "I'm in bad shape."]},
	"blood": {name = "Blood", lasts = 0.0, words = ["I feel light-headed.", "My hands are cold.", "Everything goes grey."], stages = [0.75, 0.55, 0.35]},
	"food": {name = "Food", lasts = 60.0, words = ["I could eat.", "My stomach hurts.", "I'm starving."]},
	"water": {name = "Water", lasts = 30.0, words = ["My mouth is dry.", "I need water.", "I'm parched."]},
	"rest": {name = "Rest", lasts = 40.0, words = ["I'm tired.", "I can barely focus.", "I'm falling asleep."]},
	"sanity": {name = "Sanity", lasts = 60.0, words = ["I need a break.", "Did I hear that?", "This isn't real."]},
}
## Below these a need is in its first, second and third stage.
const STAGES := [0.4, 0.25, 0.1]
const LOW := 0.4
const VERY_LOW := 0.1
## Nobody dies yet: health stops here.
const LEAST_HEALTH := 0.05
## Hours without food or water at all that take all health.
const WASTES_IN := 72.0
## Hours of being fed that heal everything.
const HEALS_IN := 48.0
## Awake, health comes back only up to here, and a medic can bring it no further either. The rest takes sleep.
const HEALS_AWAKE := 0.7
## Whoever is hurt has blood on them until they are this well again. See Blood.keep_up.
const BLOODY_BELOW := 0.9

## A wound takes blood, not health, for as long as it bleeds: so many times what Body.KINDS says, each hour. What hits
## somebody also spills this share of the health it takes, at once.
const BLEEDS := 1.5
const SPILLS := 0.3
## Whoever has no limbs to dress, which is everybody but the survivor, bleeds on by this share of it each hour. It clots:
## after this many hours it is half as much.
const SEEPS := 0.35
const CLOTS_IN := 1.0
## Below this somebody is weaker, and at VERY_THIN as weak as it gets: slower, sooner out of breath and sooner tired.
const THIN := 0.8
const VERY_THIN := 0.3
## Below this nobody runs.
const TOO_THIN_TO_RUN := 0.35
## Below this health does not come back, and is lost instead: all of it in so many hours without any blood.
const TOO_THIN := 0.6
const FADES_IN := 16.0
## Blood never falls below this.
const LEAST_BLOOD := 0.1
## Hours in which the body makes all of it anew, fed and not bleeding.
const REGROWS_IN := 96.0
## What one bag gives back.
const BAG := 0.3
## Being in the dark for long wears down the mind: from the first many hours on, at its worst after the second, and then so much
## of it goes each hour on top of everything else. In the light they get over it so many times faster than it came.
const DARK_FROM := Vector2(1.0, 5.0)
const DARK_TAKES := 0.06
const DARK_EASES := 4.0

## A whole body, in litres.
const LITRES := 5.0

## A week after it began.
var levels := {"health": 1.0, "blood": 1.0, "food": 0.62, "water": 0.55, "rest": 0.72, "sanity": 0.65}
## How fast sanity goes: more in the dark and in hiding, less in the light. Set by the game.
var dread := 1.0
## The Mimic is in view, which takes sanity by the second. Set by the game, see ItsSight.
var sees_it := false
## Sanity gained each hour from something that calms right now, such as the TV. Set by it every frame.
var soothing := 0.0
## For everybody but the survivor: how much faster food and water run down than ALL says. Empty for the survivor, whose career
## decides. See Person.wears_of.
var wears := {}
var drink := Drink.new()
## How bright it is around them, from 0 to 1, and for how many hours they have been in the dark by now. Set the first by the
## game, see Brightness.
var bright := 1.0
var dark_for := 0.0
## Calories and fatigue, and what the watch measures.
var vitals := Vitals.new()
var _day := -1
## Set it while hours of sleep pass.
var asleep := false
## Health lost without a wound: to hunger, bad air or a shock. That leaves no blood on anybody.
var bloodless := 0.0
## Blood that runs out each hour besides that of the injuries in `body`.
var bleeds := 0.0
## Injuries, limb by limb.
var body := Body.new()
var _last := -1.0
## Seconds until a sleeping pill wins. 0 without one.
var drowsy := 0.0
const PILL_TAKES := 45.0
## Of the body, in degrees. It sweats when it gets too warm, and tires when it gets cold.
var warmth := FINE
const FINE := 37.0
## Clothes that feel right indoors, degrees for each point more or less, and what the rest adds or takes.
const RIGHT_CLOTHES := 7.0
const CLOTHES := 0.09
const RUNNING := 2.0
## So much more does running heat, for each degree that clothes and the room are too warm already.
const RUNS_HOTTER := 0.07
const WALKING := 0.25
## A room that feels right, and what each degree more or less does to the body.
const RIGHT_ROOM := 18.0
const ROOM := 0.13
## Degrees a second towards all that, going up and going down.
const WARMS := 0.05
const COOLS := 0.02
const SWEATS := Vector2(37.5, 38.7)
const FREEZES := Vector2(36.3, 35.2)

## Call every frame. `clothes` is Inventory.warmth(), `room` is how warm it is around, in degrees.
func warm_up(delta: float, runs: bool, walks: bool, room: float, clothes: float) -> void:
	var too_warm := maxf(0.0, clothes - RIGHT_CLOTHES) + maxf(0.0, room - RIGHT_ROOM)
	var wanted := FINE + (clothes - RIGHT_CLOTHES) * CLOTHES + (RUNNING * (1.0 + RUNS_HOTTER * too_warm) if runs else (WALKING if walks else 0.0)) + (room - RIGHT_ROOM) * ROOM
	if runs:
		vitals.ran(delta)
	warmth = move_toward(warmth, clampf(wanted, 34.5, 39.8), delta * (WARMS if wanted > warmth else COOLS))


## From 0, dry, to 1, dripping.
func sweating() -> float:
	return smoothstep(SWEATS.x, SWEATS.y, warmth)


func freezing() -> float:
	return smoothstep(FREEZES.x, FREEZES.y, warmth)


func words_for_warmth() -> String:
	if freezing() > 0.6:
		return "Shivering"
	if freezing() > 0.0:
		return "Cold"
	if sweating() > 0.6:
		return "Dripping with sweat"
	return "Sweating" if sweating() > 0.1 else "Fine"


## Below these, everything done by hand takes longer, and the mind starts to make things up.
const SLOW_BELOW := 0.35
const UNREAL_BELOW := 0.12
## A mind at its end makes rest run down so much faster: by this share.
const WEIGHS := 0.8
## Tired eyes: below this much rest looking closely gets slower, but never slower than this share.
const EYES_TIRE_BELOW := 0.6
const SLEEPY := 0.3


## Call every frame. Jumps in time, such as the testing keys make, are left out.
func follow(clock: DayClock) -> void:
	var now := clock.day * 24.0 + clock.hour
	var hours := now - _last
	if _last >= 0.0 and hours > 0.0 and hours < 1.0:
		pass_time(hours)
	_last = now
	if _day >= 0 and clock.day != _day:
		vitals.start_day(hours < 0.0 or hours > 12.0)
		_change("rest", -0.2 * vitals.fatigue)
	_day = clock.day


func pass_time(hours: float) -> void:
	# In small steps while alcohol wears off, because a lot changes within one night.
	# The same while blood is lost, because health hangs on it.
	while (drink.is_active() or is_bleeding() or levels.blood < TOO_THIN) and hours > 0.25:
		_pass(0.25)
		hours -= 0.25
	_pass(hours)


func _pass(hours: float) -> void:
	drink.pass_time(hours)
	if not asleep: # nobody minds the dark in their sleep
		dark_for = maxf(0.0, dark_for + (hours if is_in_dark() else -hours * DARK_EASES))
	for id: String in ALL:
		var by := rate(id) * _own(id) * hours
		if id == "health" and by > 0.0:
			recover(by)
			continue
		if id == "health" and is_wasting():
			bloodless += hours / WASTES_IN
		_change(id, by)
	bleeds = bleeds * pow(0.5, hours / CLOTS_IN) if bleeds > 0.01 else 0.0
	body.pass_time(hours)


func is_wasting() -> bool:
	return levels.food == 0.0 or levels.water == 0.0


# --- blood ------------------------------------------------------------------------------------------------------------

func is_bleeding() -> bool:
	return bleeds > 0.01 or body.is_bleeding()


## A hit that takes this much health, for whoever has no limbs to dress: some blood at once, and more until it clots or
## somebody sees to it.
func wound(takes: float) -> void:
	spill(takes * SPILLS)
	bleeds += maxf(0.0, takes) * SEEPS


func spill(much: float) -> void:
	_change("blood", -maxf(0.0, much))


## Dressed. The injuries of the survivor are Body's.
func stop_bleeding() -> void:
	bleeds = 0.0


## From 0, all there, to 1, hardly on their feet.
func faint() -> float:
	return clampf((THIN - levels.blood) / (THIN - VERY_THIN), 0.0, 1.0)


## How fast somebody still walks for the blood they have.
func pace() -> float:
	return 1.0 - 0.25 * faint()


## "2.9 of 5 litres".
func blood_words() -> String:
	return "%.1f of %d litres" % [levels.blood * LITRES, int(LITRES)]


## Health that comes back by itself: awake only up to HEALS_AWAKE. Whoever is better than that stays so.
func recover(by: float) -> void:
	if levels.blood < TOO_THIN:
		return
	levels.health = minf(levels.health + by, 1.0 if asleep else maxf(levels.health, HEALS_AWAKE))


## Health that is missing because of wounds, or 0 for whoever is well enough to have no blood on them.
func wounds() -> float:
	bloodless = clampf(bloodless, 0.0, 1.0 - levels.health)
	return 0.0 if levels.health > BLOODY_BELOW - 0.001 else 1.0 - levels.health - bloodless


## What this person is like: how fast each of them runs down. It does not change what heals or calms.
func _own(id: String) -> float:
	if rate(id) >= 0.0:
		return 1.0
	if wears.has(id):
		return wears[id]
	match id:
		"food": return Careers.much("hunger")
		"water": return Careers.much("thirst")
		"sanity": return Careers.much("dread")
		"rest":
			var hour := fposmod(_last, 24.0)
			return Careers.much("tire") * Careers.much("night" if hour < 6.0 or hour >= 20.0 else "day")
	return 1.0


func is_in_dark() -> bool:
	return bright < Brightness.DIM


## What the dark takes from the mind each hour by now.
func darkness() -> float:
	return DARK_TAKES * smoothstep(DARK_FROM.x, DARK_FROM.y, dark_for) if is_in_dark() and not asleep else 0.0


## How much a level changes in an hour, the way things are now.
func rate(id: String) -> float:
	match id:
		"health":
			if is_wasting():
				return -1.0 / WASTES_IN - body.drain() - _fades()
			if body.drain() + _fades() > 0.0:
				return -body.drain() - _fades()
			return 1.0 / HEALS_IN if levels.food > LOW and levels.water > LOW and levels.health < (1.0 if asleep else HEALS_AWAKE) else 0.0
		"blood":
			if is_bleeding():
				return -body.bleeding() * BLEEDS - bleeds
			return 1.0 / REGROWS_IN if levels.food > LOW and levels.water > LOW and levels.blood < 1.0 else 0.0
		"rest": return -(1.0 + _lack("water") + 0.5 * faint() + 0.6 * vitals.fatigue + freezing() + WEIGHS * gloom()) / ALL.rest.lasts
		"water": return -(Drink.DRIES if drink.hangover > 0.0 else 1.0) * (1.0 + sweating()) / ALL.water.lasts
		"sanity": return soothing - dread / ALL.sanity.lasts - (Drink.GLOOM if drink.hangover > 0.0 else 0.0) - darkness()
	return -1.0 / ALL[id].lasts


## Health that goes each hour for want of blood.
func _fades() -> float:
	return maxf(0.0, 1.0 - levels.blood / TOO_THIN) / FADES_IN


## Why it changes, in a few words.
func reason(id: String) -> String:
	match id:
		"health":
			if levels.blood < TOO_THIN:
				return "Too little blood"
			if body.drain() > 0.0:
				return "Infected"
			if levels.food == 0.0 or levels.water == 0.0:
				return "Nothing left to live on"
			if levels.health == 1.0:
				return "Nothing wrong"
			if levels.health >= HEALS_AWAKE:
				return "Only sleep heals the rest"
			return "Healing" if rate(id) > 0.0 else "Too hungry or dry to heal"
		"blood":
			if is_bleeding():
				return "Bleeding"
			if levels.blood == 1.0:
				return "Nothing missing"
			return "Slowly coming back" if rate(id) > 0.0 else "Needs food and water"
		"food": return "Getting hungry"
		"rest":
			if vitals.fatigue > 0.0:
				return "Fatigued"
			if gloom() > 0.3:
				return "My head wears me out"
			if faint() > 0.2:
				return "Too little blood"
			return "Thirst tires me" if _lack("water") > 0.0 else "Awake"
		"water": return "Hungover" if drink.hangover > 0.0 else "Drying out"
		"sanity":
			if sees_it:
				return "I can see it"
			if soothing > 0.0:
				return "This calms me"
			if drink.hangover > 0.0:
				return "Hungover"
			if darkness() > 0.0:
				return "Too long in the dark"
			return "Hiding" if dread > 2.0 else ("The dark" if dread > 1.0 else "Some light")
	return ""


## What the body can do less well, one line each.
func effects() -> PackedStringArray:
	var lines := PackedStringArray()
	if vitals.fatigue > 0.0:
		lines.append("Fatigued. I ate too little yesterday.")
	if drink.drunk() > 0.0:
		lines.append("Drunk. Nothing stays still.")
	elif drink.hangover > 0.0:
		lines.append("Hungover. I need water.")
	var act := _strength_and_wind()
	for one: Array in [["Walking %d%% slower", 1.0 - (1.0 - body.lame()) * pace()], ["Sprint %d%% slower", 1.0 - act.x], ["Breath %d%% shorter", 1.0 - act.y], ["Hands take %d%% longer", slowness() / Careers.much("hands") - 1.0]]:
		if one[1] >= 0.005:
			lines.append(one[0] % roundi(one[1] * 100.0))
	if alertness() < 0.995:
		lines.append("Eyes %d%% slower" % roundi((1.0 - alertness()) * 100.0))
	if levels.blood <= TOO_THIN_TO_RUN:
		lines.append("I can't run. Too much blood is gone.")
	if lines.is_empty():
		lines.append("Nothing is holding me back.")
	return lines


## Adds to some levels at once, as eating does.
func take(gives: Dictionary) -> void:
	for id: String in gives:
		if id == "calories":
			vitals.eat(gives[id])
		elif id == "alcohol":
			drink.sip(gives[id])
		elif id == "numb":
			body.numb(gives[id])
		elif id == "drowsy":
			drowsy = PILL_TAKES if drowsy == 0.0 else drowsy
		else:
			_change(id, gives[id])


## Anything that takes the mind off things: a cigarette now, later a book, music, a drink.
func relax(amount: float) -> void:
	_change("sanity", amount)


## How heavy the mind is: 0 above SLOW_BELOW, 1 with no sanity left.
func gloom() -> float:
	return clampf(1.0 - levels.sanity / SLOW_BELOW, 0.0, 1.0)


## How much longer things done by hand take. 1 is normal.
func slowness() -> float:
	return Careers.much("hands") * body.clumsy() * (1.0 + 0.6 * drink.drunk()) * (1.0 + 0.8 * gloom()) * (1.0 + 0.5 * faint())


## How quick the eyes are: 1 is rested, and the lower the rest, the slower, down to a third.
func alertness() -> float:
	var awake := clampf(levels.rest / EYES_TIRE_BELOW, 0.0, 1.0) * (1.0 - 0.35 * vitals.fatigue) * (1.0 - 0.3 * faint())
	return maxf(awake, SLEEPY)


## The mind makes things up: see vision.gd.
func is_unreal() -> bool:
	return levels.sanity < UNREAL_BELOW


func _change(id: String, by: float) -> void:
	levels[id] = clampf(levels[id] + by, {"health": LEAST_HEALTH, "blood": LEAST_BLOOD}.get(id, 0.0), 1.0)


## 0 while all is well, then 1 to 3.
func stage(id: String) -> int:
	return ALL[id].get("stages", STAGES).filter(func(below: float) -> bool: return levels[id] < below).size()


## "" while all is well.
func words(id: String) -> String:
	if id == "rest" and vitals.fatigue > 0.0 and stage(id) < 2:
		return "Fatigued. Eat more."
	return ALL[id].words[stage(id) - 1] if stage(id) > 0 else ""


## Few effects, but ones that can be felt.
func act_on(survivor: Survivor) -> void:
	var act := _strength_and_wind()
	survivor.quickness = Stats.quickness()
	survivor.strength = act.x * Careers.much("sprint")
	survivor.wind = act.y * Careers.much("wind")
	survivor.pace = (1.0 - body.lame()) * pace()
	survivor.can_run = body.can_run() and levels.blood > TOO_THIN_TO_RUN


func _strength_and_wind() -> Vector2:
	return Vector2(1.0 - 0.22 * _lack("food") - 0.15 * _lack("health") - 0.12 * _lack("rest") - 0.12 * vitals.fatigue - 0.25 * faint(), (1.0 - 0.5 * _lack("water") - 0.2 * _lack("health") - 0.2 * _lack("rest")) * (1.0 - 0.4 * body.trouble("torso")) * (1.0 - 0.35 * faint()))


## 0 until a level is low, 1 when it is empty.
func _lack(id: String) -> float:
	return clampf(1.0 - levels[id] / LOW, 0.0, 1.0)
