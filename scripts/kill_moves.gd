class_name KillMoves
extends RefCounted
## How a convert kills somebody, as timetables for two KillFigures: `it` and `they`, and `legs` for what is left standing of
## somebody torn in two. ConvertKill plays them, and does all that happens at a certain moment.
##
## A key is {t = seconds, p = a pose of Doll, x, up = how high the feet are, n and f = palms from the near shoulder, nt and ft =
## how the hands are turned, pn and pf = where they hold on instead: [who, what, further], hard = it comes suddenly, shakes, maw,
## bulge, gutted, dock = its mouth is over the face of the other}. What a key does not say stays as in the one before. The other one
## stands ahead of it, to the right.

const KINDS := ["guts", "mauls", "bites", "halves"]
## When it is too late for them, when all of it is over, and how far to the right of the middle it takes room.
const FATAL := {"guts": 1.62, "mauls": 2.15, "bites": 1.84, "halves": 1.5}
const LASTS := {"guts": 4.8, "mauls": 5.4, "bites": 4.6, "halves": 5.0}
const ROOM := {"guts": 66.0, "mauls": 112.0, "bites": 118.0, "halves": 126.0}
const ROOM_BEHIND := 52.0
## Whoever lies there already is not thrown down first: it begins that much later.
const LYING_FROM := 0.16
## It comes running, with both arms ahead.
const RUNS_IN := [0, 24, 2, -34, 26, 10, 26, 62, 50]

const STAND := [0, 0, 0, 0, 0, 0, 0, 0, 0]
const LUNGE := [3, 22, -8, -38, 6, 0, 30, 48, 34]
const BRACED := [0, 8, -4, -26, 6, 0, 22, 34, 14]
const PULLS := [-5, -20, -10, -30, 2, 0, 16, 34, 10]
const FEEDS := [6, 34, 14, -44, 14, 0, 30, 58, 44]
const RECOILS := [-2, -14, -10, -18, 6, 0, 20, 30, 12]
const FOLDS := [0, 24, 26, -20, 26, 0, 6, 30, 10]
const HANGS := [0, 6, -14, -14, 22, 44, 8, 30, 52]
const KICKS := [0, -4, -24, -52, 20, 30, 24, 70, 70]
const KICKS_2 := [0, 4, -20, 14, 62, 66, -40, 12, 30]
const LIMP := [0, 10, 44, -8, 14, 46, 4, 20, 50]
const BUCKLES := [2, 14, 20, -34, 48, 16, -24, 58, 30]
const KNEELS := [-1, 6, 30, 3, 84, 145, 0, 84, 145]
const KNEELS_BACK := [-1, -24, -30, -6, 84, 145, -10, 84, 145]
const ON_FRONT := [4, 90, 72, 79, 91, 162, 78, 90, 158]
const FALLS_BACK := [-6, -48, -20, -62, -8, -20, -40, 14, 0]
const ON_BACK := [-10, -90, -76, -84, -86, -70, -98, -70, -60]
const ON_BACK_KICKS := [-10, -88, -60, -128, -40, -30, -92, -80, -60]
const ON_BACK_KICKS_2 := [-10, -88, -96, -90, -84, -66, -132, -48, -40]
const SITS_ON := [0, 34, 20, -36, 92, 120, -28, 96, 124]
const SITS_UP := [-2, 6, -6, -36, 92, 120, -28, 96, 124]
const SITS_DOWN := [4, 66, 40, -40, 90, 118, -32, 94, 122]
const LEAPS := [0, 40, 0, -70, 40, 30, 20, 70, 60]
const HANG_DOWN := 1.5



static func of(kind: String, lies := false, bed := 0.0) -> Dictionary:
	match kind:
		"mauls": return _mauls(lies, bed)
		"bites": return _bites()
		"halves": return _halves()
	return _guts()


## Everything about the moment `now`, between two keys.
static func at(keys: Array, now: float) -> Array:
	var i := 0
	while i < keys.size() - 2 and now >= keys[i + 1].t:
		i += 1
	var part := clampf(inverse_lerp(keys[i].t, keys[i + 1].t, now), 0.0, 1.0)
	return [keys[i], keys[i + 1], part * part * part if keys[i + 1].get("hard", false) else smoothstep(0.0, 1.0, part)]


## The keys with all that they do not say themselves.
static func full(keys: Array) -> Array:
	var all := {n = Vector2(3, 31), f = Vector2(7, 30), nt = HANG_DOWN, ft = HANG_DOWN, up = 0.0, shakes = 0.0, maw = 0.0, bulge = 0.0, gutted = 0.0, dock = 0.0, pn = [], pf = []}
	var done := []
	for key: Dictionary in keys:
		all.erase("hard")
		all.merge(key, true)
		done.append(all.duplicate())
	return done


static func _on(who: String, what: String, further := Vector2.ZERO) -> Array:
	return [who, what, further]


static func _guts() -> Dictionary:
	var it := [
		{t = 0.0, p = RUNS_IN, x = -52.0, n = Vector2(26, 2), f = Vector2(30, -8), nt = 0.0, ft = -0.2},
		{t = 0.22, p = PULLS, x = -40.0, n = Vector2(-16, 22), f = Vector2(26, 4), nt = 0.5, ft = 0.0},
		{t = 0.36, p = LUNGE, x = -28.0, pn = _on("they", "belly", Vector2(2, 0)), pf = _on("they", "chest", Vector2(0, -6)), nt = -0.2, ft = 0.0, hard = true},
		{t = 0.7, p = BRACED, x = -24.0, nt = -0.7},
		{t = 1.1, p = BRACED, x = -24.0, shakes = 3.0},
		{t = 1.3, p = LUNGE, x = -24.0, shakes = 0.0, pf = _on("they", "belly", Vector2(3, 3)), ft = 0.0, nt = 0.0},
		{t = 1.62, p = PULLS, x = -34.0, pn = [], pf = [], n = Vector2(6, -16), f = Vector2(22, 24), nt = -0.9, ft = 0.8, hard = true},
		{t = 2.2, p = PULLS, x = -44.0, n = Vector2(10, -20), f = Vector2(24, 18), nt = -1.0},
		{t = 2.7, p = PULLS, x = -48.0, n = Vector2(20, -20), f = Vector2(24, -14), nt = -0.9, ft = -0.7, maw = 0.7},
		{t = 3.1, p = BRACED, x = -48.0, n = Vector2(22, -14), f = Vector2(24, -12), maw = 1.7},
		{t = 3.4, p = PULLS, x = -48.0, maw = 0.9},
		{t = 3.7, p = BRACED, x = -48.0, maw = 1.7},
		{t = 4.1, p = BRACED, x = -48.0, maw = 1.0},
		{t = 4.6, p = BRACED, x = -50.0, maw = 0.3, n = Vector2(8, 29), f = Vector2(12, 28), nt = 1.3, ft = 1.3},
	]
	var arm := {pn = _on("it", "hand", Vector2(-12, -2)), pf = _on("it", "hand", Vector2(-16, 0)), nt = 0.4, ft = 0.4}
	var hole := {pn = _on("they", "belly", Vector2(1, 2)), pf = _on("they", "belly", Vector2(5, 6)), nt = 2.4, ft = 2.2}
	var they := [
		{t = 0.0, p = STAND, x = 22.0, nt = NAN, ft = NAN},
		{t = 0.24, p = RECOILS, x = 24.0, n = Vector2(24, -6), f = Vector2(26, -10), nt = -1.0, ft = -1.0},
		{t = 0.36, p = RECOILS, x = 22.0},
		{t = 0.46, p = FOLDS, x = 29.0, n = Vector2(26, 14), f = Vector2(28, 8), nt = 0.4, ft = 0.2, hard = true},
		{t = 0.72, p = HANGS, x = 28.0, up = 13.0}.merged(arm),
		{t = 0.92, p = KICKS, x = 28.0, up = 15.0},
		{t = 1.12, p = KICKS_2, x = 28.0, up = 13.0},
		{t = 1.32, p = FOLDS, x = 29.0, up = 0.0},
		{t = 1.62, p = RECOILS, x = 30.0, pn = [], pf = [], n = Vector2(26, -4), f = Vector2(28, -8), nt = -0.6, ft = -0.7, gutted = 1.0, hard = true},
		{t = 1.95, p = [0, 14, 44, -16, 14, 0, 14, 30, 14], x = 28.0}.merged(hole),
		{t = 2.5, p = [0, 24, 40, -20, 24, 4, 10, 32, 14], x = 29.0},
		{t = 2.75, p = BUCKLES, x = 29.0},
		{t = 2.95, p = KNEELS, x = 29.0, hard = true},
		{t = 3.6, p = [-1, 18, 46, 3, 84, 145, 0, 84, 145], x = 29.0},
		{t = 3.95, p = ON_FRONT, x = 30.0, pn = [], pf = [], n = Vector2(20, 22), f = Vector2(30, -8), nt = 0.6, ft = 0.0, hard = true},
	]
	return {it = it, they = they}


static func _mauls(lies: bool, bed: float) -> Dictionary:
	var chest := _on("they", "ribs", Vector2(2, 2))
	var it := [
		{t = 0.0, p = RUNS_IN, x = -64.0, n = Vector2(26, 2), f = Vector2(30, -8), nt = 0.0, ft = -0.2},
		{t = 0.16, p = FEEDS, x = -52.0, n = Vector2(20, 14), f = Vector2(24, 8), nt = 0.0, ft = 0.0, maw = 0.5},
		{t = 0.36, p = LEAPS, x = -14.0, up = 24.0, pn = _on("they", "chest"), pf = _on("they", "chest", Vector2(4, -4)), maw = 0.8},
		{t = 0.62, p = SITS_ON, x = 28.0, up = 0.0, hard = true},
	]
	var strikes := [0.95, 1.25, 1.55, 1.85, 2.15, 2.45]
	for i in strikes.size():
		var near_one := i % 2 == 0
		var raised := {t = strikes[i] - 0.13, p = SITS_UP}
		var hits := {t = strikes[i], p = SITS_ON, hard = true}
		raised["pn" if near_one else "pf"] = []
		raised["n" if near_one else "f"] = Vector2(4, -32)
		raised["nt" if near_one else "ft"] = -1.3
		raised["pf" if near_one else "pn"] = _on("they", "ribs", Vector2(4, -4))
		raised["ft" if near_one else "nt"] = 0.9
		hits["pn" if near_one else "pf"] = chest
		hits["nt" if near_one else "ft"] = 1.1
		it += [raised, hits]
	it += [
		{t = 2.75, p = SITS_UP, maw = 1.0},
		{t = 2.95, p = SITS_DOWN, maw = 1.7, hard = true, pf = chest, pn = _on("they", "chest"), nt = 1.0, ft = 1.0},
		{t = 3.2, p = SITS_DOWN, shakes = 6.0},
		{t = 3.7, p = SITS_DOWN, shakes = 6.0},
		{t = 3.86, p = [-2, -8, -26, -36, 92, 120, -28, 96, 124], shakes = 0.0, maw = 2.0, hard = true},
		{t = 4.4, p = SITS_UP, maw = 1.2, bulge = 0.6},
		{t = 4.7, p = SITS_ON, maw = 2.0, bulge = 0.0},
		{t = 5.3, p = SITS_DOWN, maw = 1.6},
	]
	var wards := {pn = _on("it", "chest", Vector2(8, 0)), pf = _on("it", "face", Vector2(0, 6)), nt = -1.0, ft = -1.1}
	var they := [
		{t = 0.0, p = STAND, x = 14.0, nt = NAN, ft = NAN},
		{t = 0.3, p = RECOILS, x = 18.0, n = Vector2(24, -8), f = Vector2(26, -12), nt = -1.0, ft = -1.0},
		{t = 0.44, p = FALLS_BACK, x = 24.0, up = 8.0},
		{t = 0.62, p = ON_BACK, x = 34.0, up = 0.0, hard = true},
		{t = 0.8, p = ON_BACK_KICKS, x = 34.0}.merged(wards),
		{t = 1.1, p = ON_BACK_KICKS_2, x = 34.0},
		{t = 1.4, p = ON_BACK_KICKS, x = 34.0},
		{t = 1.7, p = ON_BACK_KICKS_2, x = 34.0, pn = [], n = Vector2(20, -22), nt = -0.8},
		{t = 2.0, p = ON_BACK_KICKS, x = 34.0, n = Vector2(14, 22), nt = 1.0},
		{t = 2.3, p = ON_BACK, x = 34.0, pf = [], f = Vector2(-20, -24), ft = -2.3},
		{t = 2.95, p = ON_BACK, x = 34.0},
		{t = 3.2, p = [-10, -88, -60, -88, -86, -66, -100, -72, -60], x = 34.0, shakes = 3.0},
		{t = 3.7, p = ON_BACK, x = 34.0, shakes = 3.0},
		{t = 3.86, p = [-10, -78, -96, -84, -86, -70, -98, -70, -60], x = 34.0, shakes = 0.0, hard = true},
		{t = 4.1, p = ON_BACK, x = 34.0, hard = true},
	]
	if lies: # out of their bed, or where they are on the floor
		they = [{t = 0.0, p = ON_BACK, x = 34.0, up = bed, n = Vector2(10, 26), nt = 1.2}, {t = 0.5, p = ON_BACK_KICKS, up = bed}, {t = 0.66, p = ON_BACK, up = 0.0, hard = true}] + they.slice(4)
	return {it = it, they = they}


static func _bites() -> Dictionary:
	var grips := {pn = _on("they", "chest", Vector2(-2, -4)), pf = _on("they", "chest", Vector2(4, -4)), nt = 0.3, ft = 0.3}
	var bites := [2, 16, 4, -34, 8, 0, 26, 42, 26]
	var it := [
		{t = 0.0, p = RUNS_IN, x = -56.0, n = Vector2(26, 2), f = Vector2(30, -8), nt = 0.0, ft = -0.2},
		{t = 0.28, p = LUNGE, x = -44.0, n = Vector2(32, -4), f = Vector2(34, -6), nt = 0.0, ft = 0.0, maw = 0.7},
		{t = 0.42, p = BRACED, x = -34.0, maw = 1.0}.merged(grips),
		{t = 0.74, p = PULLS, x = -30.0, maw = 1.0},
		{t = 0.88, p = bites, x = -32.0, maw = 1.9, dock = 1.0, hard = true},
		{t = 1.0, p = bites, maw = 2.0, shakes = 5.0},
		{t = 1.7, p = bites, shakes = 8.0},
		{t = 1.84, p = PULLS, x = -34.0, dock = 0.0, shakes = 0.0, bulge = 1.0, hard = true, pn = [], pf = [], n = Vector2(24, 6), f = Vector2(27, 2), nt = 0.3, ft = 0.2},
		{t = 2.3, p = PULLS, x = -38.0, bulge = 0.2},
		{t = 2.6, p = PULLS, x = -40.0, bulge = 0.9, n = Vector2(16, 24), f = Vector2(20, 22), nt = 0.9, ft = 0.9},
		{t = 3.0, p = BRACED, x = -40.0, maw = 2.0, bulge = 0.4},
		{t = 3.16, p = LUNGE, x = -40.0, maw = 0.8, bulge = 0.0, hard = true},
		{t = 3.6, p = BRACED, x = -40.0, maw = 0.3},
		{t = 4.5, p = STAND, x = -40.0, n = Vector2(6, 30), f = Vector2(9, 29), nt = 1.4, ft = 1.4},
	]
	var pulls := {pn = _on("it", "face", Vector2(4, 12)), pf = _on("it", "face", Vector2(8, 8)), nt = -0.6, ft = -0.6}
	var they := [
		{t = 0.0, p = STAND, x = 22.0, nt = NAN, ft = NAN},
		{t = 0.3, p = RECOILS, x = 26.0, n = Vector2(24, -8), f = Vector2(26, -12), nt = -1.0, ft = -1.0},
		{t = 0.45, p = RECOILS, x = 22.0},
		{t = 0.72, p = RECOILS, x = 20.0},
		{t = 0.86, p = BRACED, x = 20.0}.merged(pulls),
		{t = 1.05, p = KICKS, x = 20.0, up = 7.0, shakes = 5.0},
		{t = 1.25, p = KICKS_2, x = 20.0, up = 9.0, shakes = 6.0},
		{t = 1.45, p = KICKS, x = 20.0, up = 7.0},
		{t = 1.65, p = HANGS, x = 20.0, up = 6.0, shakes = 5.0},
		{t = 1.84, p = RECOILS, x = 22.0, up = 0.0, shakes = 0.0, pn = [], pf = [], n = Vector2(22, 4), f = Vector2(26, 0), nt = 0.3, ft = 0.2, hard = true},
		{t = 2.2, p = BRACED, x = 24.0, n = Vector2(12, 26), f = Vector2(18, 20), nt = 1.0, ft = 0.8},
		{t = 2.5, p = BUCKLES, x = 24.0, n = Vector2(2, 33), f = Vector2(6, 32), nt = 1.6, ft = 1.5},
		{t = 2.75, p = KNEELS_BACK, x = 24.0, hard = true},
		{t = 3.2, p = KNEELS_BACK, x = 24.0, n = Vector2(-4, 32), f = Vector2(0, 32)},
		{t = 3.55, p = ON_BACK, x = 34.0, n = Vector2(8, 28), f = Vector2(-20, -22), nt = 1.2, ft = -2.4, hard = true},
	]
	return {it = it, they = they}


static func _halves() -> Dictionary:
	var up := {pn = _on("they", "ribs", Vector2(-2, 4)), pf = _on("they", "ribs", Vector2(6, 2))}
	var it := [
		{t = 0.0, p = RUNS_IN, x = -52.0, n = Vector2(26, 2), f = Vector2(30, -8), nt = 0.0, ft = -0.2},
		{t = 0.3, p = LUNGE, x = -28.0, nt = 0.0, ft = 0.0}.merged(up),
		{t = 0.6, p = BRACED, x = -24.0, nt = -0.5, ft = -0.5},
		{t = 1.0, p = PULLS, x = -24.0, nt = -0.8, ft = -0.8},
		{t = 1.4, p = PULLS, x = -24.0, shakes = 5.0},
		{t = 1.56, p = [-4, -10, -16, -30, 2, 0, 16, 34, 10], x = -24.0, shakes = 0.0, nt = -1.0, ft = -1.0, hard = true},
		{t = 2.5, p = [-4, -12, -18, -30, 2, 0, 16, 34, 10], x = -26.0, maw = 0.6},
		{t = 2.66, p = LUNGE, x = -26.0, hard = true, pn = [], pf = [], n = Vector2(34, 6), f = Vector2(35, 2), nt = 0.3, ft = 0.2},
		{t = 3.2, p = BRACED, x = -26.0, n = Vector2(12, 26), f = Vector2(16, 24), nt = 1.1, ft = 1.1},
		{t = 4.9, p = [0, 14, 10, -26, 6, 0, 22, 34, 14], x = -26.0, maw = 0.2},
	]
	var holds := {pn = _on("it", "hand", Vector2(-10, -4)), pf = _on("it", "far_hand", Vector2(-10, -6)), nt = 0.6, ft = 0.6}
	var they := [
		{t = 0.0, p = STAND, x = 22.0, nt = NAN, ft = NAN},
		{t = 0.3, p = RECOILS, x = 20.0, n = Vector2(24, -6), f = Vector2(26, -10), nt = -1.0, ft = -1.0},
		{t = 0.6, p = HANGS, x = 17.0, up = 14.0}.merged(holds),
		{t = 0.8, p = KICKS, x = 16.0, up = 24.0},
		{t = 1.0, p = KICKS_2, x = 16.0, up = 28.0},
		{t = 1.2, p = KICKS, x = 16.0, up = 28.0, shakes = 5.0},
		{t = 1.4, p = HANGS, x = 16.0, up = 28.0, shakes = 5.0},
		{t = 1.56, p = [0, -22, -50, -14, 22, 44, 8, 30, 52], x = 15.0, up = 50.0, shakes = 0.0, pn = [], pf = [], n = Vector2(20, -22), f = Vector2(24, -26), nt = -1.0, ft = -1.2, hard = true},
		{t = 1.9, p = [0, 4, 30, 0, 0, 0, 0, 0, 0], x = 15.0, up = 46.0, n = Vector2(20, 14), f = Vector2(26, 6), nt = 0.4, ft = 0.0},
		{t = 2.5, p = [0, 8, 40, 0, 0, 0, 0, 0, 0], x = 15.0, up = 48.0, n = Vector2(8, 30), f = Vector2(12, 29), nt = 1.3, ft = 1.3},
		{t = 2.66, p = [0, -30, -20, 0, 0, 0, 0, 0, 0], x = 34.0, up = 40.0, n = Vector2(24, -10), f = Vector2(26, -14), nt = -0.4, ft = -0.5},
		{t = 2.9, p = [0, -84, -70, -90, -90, -90, -90, -90, -90], x = 66.0, up = -2.0, n = Vector2(10, -26), f = Vector2(-14, -28), nt = -1.2, ft = -2.0, hard = true},
		{t = 3.2, p = [0, -88, -60, -90, -90, -90, -90, -90, -90], x = 68.0, up = -4.0, n = Vector2(24, -16), f = Vector2(-16, -28), nt = -0.6, ft = -2.0},
		{t = 3.5, p = [0, -86, -84, -90, -90, -90, -90, -90, -90], x = 68.0, n = Vector2(30, 0), nt = 0.0},
		{t = 3.8, p = [0, -88, -64, -90, -90, -90, -90, -90, -90], x = 68.0, n = Vector2(22, -18), nt = -0.7},
		{t = 4.3, p = [0, -90, -82, -90, -90, -90, -90, -90, -90], x = 68.0, n = Vector2(14, 22), nt = 1.0},
	]
	var legs := [
		{t = 1.48, p = HANGS, x = 16.0, up = 28.0},
		{t = 1.66, p = BUCKLES, x = 18.0, up = 0.0, hard = true},
		{t = 1.85, p = BRACED, x = 18.0},
		{t = 2.15, p = [0, 0, 0, -10, 16, 0, 12, 26, 12], x = 19.0},
		{t = 2.5, p = BUCKLES, x = 19.0},
		{t = 2.75, p = KNEELS, x = 19.0, hard = true},
		{t = 3.0, p = KNEELS, x = 19.0},
		{t = 3.35, p = ON_FRONT, x = 16.0, hard = true},
	]
	return {it = it, they = they, legs = legs}
