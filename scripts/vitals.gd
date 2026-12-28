class_name Vitals
extends RefCounted
## What was eaten today against the daily goal, and what the watch measures: steps and heart.
## A day that ends below the goal leaves the survivor fatigued until enough is eaten on the next.

## Calories for one day.
const GOAL := 2000.0
## Running makes hungry: seconds of it that a day takes for nothing, calories for each one after that, and the most.
const RUNS_FREE := 40.0
const RUNNING := 1.6
const RUNNING_MOST := 600.0
## What was eaten before the game begins, late on the first day.
const EATEN_BEFORE := 1300.0
## Fatigue after a day just below the goal, and after a day without any food.
const FATIGUE := Vector2(0.4, 1.0)
## Heartbeats a minute.
const HEART_AT_REST := 68.0
const HEART := {Survivor.State.SNEAK: 88.0, Survivor.State.WALK: 96.0, Survivor.State.RUN: 168.0}
const HEART_HOLDING := 40.0 # more, with the last of the breath
const HEART_AFRAID := 14.0
## Pixels in one sneaking step.
const SNEAK_STEP := 22.0

var eaten := EATEN_BEFORE
## 0 is none, 1 is the worst.
var fatigue := 0.0
var steps := 0.0
var heart := HEART_AT_REST


var run_for := 0.0


## What this day asks for.
func goal() -> float:
	return GOAL + ran_off()


func ran_off() -> float:
	return clampf((run_for - RUNS_FREE) * RUNNING, 0.0, RUNNING_MOST)


func ran(seconds: float) -> void:
	run_for += seconds


func eat(calories: float) -> void:
	eaten += calories
	if eaten >= goal():
		fatigue = 0.0


## A new day. After a jump in time nobody can say what was eaten, so nothing is held against anyone.
func start_day(jumped: bool) -> void:
	var missing := 1.0 - eaten / goal()
	fatigue = lerpf(FATIGUE.x, FATIGUE.y, missing) if missing > 0.0 and not jumped else 0.0
	eaten = 0.0
	run_for = 0.0
	steps = 0.0


## Call every frame. Steps only count while the watch is worn.
func measure(survivor: Survivor, has_watch: bool, afraid: bool, delta: float) -> void:
	var pace := absf(survivor.velocity)
	if has_watch:
		steps += pace * delta / (SNEAK_STEP if survivor.state == Survivor.State.SNEAK else survivor._two_steps() / 2.0)
	var wanted: float = HEART.get(survivor.state, HEART_AT_REST) if pace > 4.0 else HEART_AT_REST
	if survivor.holding_breath:
		wanted += HEART_HOLDING * (1.0 - survivor.breath)
	if afraid:
		wanted += HEART_AFRAID
	wanted = Stats.heart(wanted, HEART_AT_REST)
	heart = lerpf(heart, wanted, 1.0 - exp(-delta * (0.45 if wanted > heart else 0.15))) # up quickly, down slowly
