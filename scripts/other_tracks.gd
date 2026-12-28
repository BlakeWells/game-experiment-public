class_name OtherTracks
extends RefCounted
## What residents, soldiers and police leave where they go, also where nobody sees them: prints, scuffs and skid marks when
## they run, sweat, blood from an open wound, and hands on doors. The marks are those of the survivor, see Traces, with their
## id in `who`. Prints with blood under them are in bloody_soles.gd, what converts leave as well.

## Pixels from one mark to the next, from and to. `sweat` and `skid` only count while they run.
const EVERY := {"print": Vector2(300.0, 520.0), "scuff": Vector2(260.0, 440.0), "sweat": Vector2(420.0, 760.0), "skid": Vector2(130.0, 180.0)}
## An open wound drips this often, from hardly to badly, and how much `Needs.bleeds` is badly.
const DRIPS := Vector2(340.0, 90.0)
const BADLY := 0.12
## Whoever sneaks leaves this part of it, and each mark is so much fainter (the designer: some evidence, so that it is not so strong for them). The careful leave less, the careless more, and so do soldiers, who know better.
const SNEAKING := 0.55
const FAINT := 0.6
const CARE := Vector2(1.3, 0.6)
const DRILLED := 0.7
## One in so many prints is a plain one that lasts for hours, see Traces.PLAIN_LASTS.
const PLAIN := 0.08
## How often a hand smudges a door, and how often the first step behind it shows.
const TOUCHES := 0.25
const STEPS_IN := 0.6

## For everybody by their id: how far it is to the next mark of each kind.
var _to := {}
var _traces: Traces


func _init(traces: Traces) -> void:
	_traces = traces


## They went `by` pixels, up to where they are now.
func walked(who: Soldier, by: float, runs: bool) -> void:
	if Building.is_duct(who.place):
		return
	var id := who.id_of()
	var next: Dictionary = _to.get_or_add(id, {"print": 150.0, "scuff": 120.0, "sweat": 300.0, "skid": 20.0, "blood": 20.0})
	if who.needs.bleeds > 0.01:
		next.blood -= by
		if next.blood <= 0.0:
			var badly := clampf(who.needs.bleeds / BADLY, 0.0, 1.0)
			next.blood = lerpf(DRIPS.x, DRIPS.y, badly)
			_leave(who, "blood", lerpf(0.5, 1.0, badly))
	by *= untidy(who)
	if not runs:
		if _is_due(next, "print", by):
			_leave(who, "print", 0.8, randf() < PLAIN)
		return
	if _is_due(next, "scuff", by):
		_leave(who, "scuff", 1.0, randf() < PLAIN)
	if _is_due(next, "sweat", by):
		_leave(who, "sweat", 0.8)
	if _is_due(next, "skid", by):
		_leave(who, "run", 0.9)


## Out here and in there. Call it before they are on the other side.
func went_through(who: Soldier, to: String, to_x: float) -> void:
	var part := untidy(who)
	if not Building.is_duct(who.place) and randf() < TOUCHES * part:
		_traces.add(who.place, who.x, "touch", 0.7, 0.0, who.id_of())
	if not Building.is_duct(to) and randf() < STEPS_IN * part:
		var into := 1.0 if to_x < _traces.width(to) / 2.0 else -1.0
		_traces.add(to, to_x + into * 20.0, "print", 0.8, into, who.id_of())


## Bitten or shot: some of it is on the floor at once.
func bled(who: Soldier) -> void:
	if who.is_out() and not Building.is_duct(who.place):
		_traces.add(who.place, who.x, "blood", 1.0, 0.0, who.id_of())


## How much of all that this one leaves. 1 is somebody ordinary who walks upright.
static func untidy(who: Soldier) -> float:
	if who is Folk:
		return lerpf(CARE.x, CARE.y, who.data.careful) * (SNEAKING if who._sneaks else 1.0)
	return DRILLED


func _is_due(next: Dictionary, what: String, by: float) -> bool:
	next[what] -= by
	if next[what] > 0.0:
		return false
	next[what] = randf_range(EVERY[what].x, EVERY[what].y)
	return true


func _leave(who: Soldier, kind: String, strong: float, plain := false) -> void:
	_traces.add(who.place, who.x, kind, strong * (FAINT if who is Folk and who._sneaks and kind != "blood" else 1.0), who.facing, who.id_of(), plain)
