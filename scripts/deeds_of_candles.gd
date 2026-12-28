class_name DeedsOfCandles
extends RefCounted
## Candles, and going to bed. Whoever has no power at home lights one where they are, and those without the courage to go out and
## start the generator sit beside it until it is day. Before they sleep they put out whatever burns.

## Below this courage they don't go down to a generator, see DeedsOfEngine.
const TIMID := 0.45


static func is_dark_at_home(life: Living, one: Civilian) -> bool:
	return one.place == life.home_path() and life.game.brightness.still(one.place, one.x) < Brightness.DIM


## Lights one that stands there, or puts down one of their own.
class LightOne:
	extends Deed
	const TAKES := 2.0

	func _init() -> void:
		words = "lights a candle"
		goes_out = false
		lasts = 40.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not DeedsOfCandles.is_dark_at_home(life, one) or DeedsOfLight.SeeToLight.dark_switch(life, one) and not life.is_afraid():
			return {}
		var best := INF
		for each: Array in Candle.all_in(life.game.place_called(one.place), false):
			var x: float = each[0].position.x
			if absf(x - one.x) < absf(best - one.x) and Walking.shut_between(life.game, one.place, one.x, x) == null:
				best = x
		if best == INF:
			if not Candle.ID in one.pack:
				return {}
			best = one.x
		return {place = one.place, x = best, worth = 1.05 if one.mind.nerve() <= TIMID else 0.75}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "low") < TAKES:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var level := life.game.place_called(job.place)
		for each: Array in Candle.all_in(level, false):
			if absf(each[0].position.x - job.x) < 40.0:
				Candle.light(each[0].items[each[1]])
				each[0].redraw()
				return
		if one.loses(Candle.ID):
			var item := Item.new(Candle.ID)
			Candle.light(item)
			Stash.drop(level, item, job.x + 24.0 * (one.facing if one.facing else 1.0))
			one.say(["There. A little light.", "One more day of light. Then what?", "It doesn't look at candles. I hope."].pick_random(), "candle", 6.0)


## The timid ones stay with it as long as it is dark, unless they are starving.
class SitBeside:
	extends Deed
	const FOR := 150.0

	func _init() -> void:
		words = "sits by a candle"
		goes_out = false
		lasts = FOR + 20.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if one.place != life.home_path() or one.mind.nerve() > TIMID or life._is_starving(one) or life.game.building.has_power(one.place):
			return {}
		if life.game.brightness.still(one.place, one.x, true) >= Brightness.DIM and life.game.clock.night() < 0.5:
			return {}
		for each: Array in Candle.all_in(life.game.place_called(one.place), true):
			var x: float = each[0].position.x
			if Walking.shut_between(life.game, one.place, one.x, x) == null:
				return {place = one.place, x = x - 40.0 * (signf(x - one.x) if x != one.x else 1.0), worth = remap(one.mind.nerve(), 0.0, TIMID, 1.3, 0.6), at = x}
		return {}

	func work(_life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if one.does != Soldier.Does.STANDS:
			one.start(Soldier.Does.STANDS)
		one.kneels = true
		one.facing = signf(job.at - one.x) if job.at != one.x else one.facing
		job.busy = job.get("busy", 0.0) + delta
		return job.busy > FOR

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		one.kneels = false


## Lamps off and candles out before they lie down. Asked for only then, see Living.choose.
class LightsOut:
	extends Deed
	const TAKES := 1.0

	func _init() -> void:
		words = "puts the lights out"
		goes_out = false
		lasts = 40.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if one.place != life.home_path() or life.is_shared():
			return {}
		var level := life.game.place_called(one.place)
		for each: Array in Candle.all_in(level, true):
			if Walking.shut_between(life.game, one.place, one.x, each[0].position.x) == null:
				return {place = one.place, x = each[0].position.x, worth = 1.0}
		var lit := DeedsOfSetLights.nearest(life, one, func(about: Dictionary) -> bool: return about.id != SetLights.WARNER and SetLights.is_lit(about))
		if lit:
			return {place = one.place, x = SetLights.middle_of(lit), worth = 1.0, row = lit}
		if not life.game.building.has_power(one.place):
			return {}
		var switch: Node2D = DeedsOfLight.SeeToLight.nearest(life, one, func(node: Node) -> bool: return node is LightSwitch and node.on_wall and node.is_on())
		return {place = one.place, x = switch.position.x, worth = 1.0, what = str(switch.name)} if switch else {}

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "search" if job.has("what") or job.has("row") and job.row[2] < 230.0 else "low") < TAKES:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, _one: Civilian, job: Dictionary) -> void:
		var level := life.game.place_called(job.place)
		if job.has("row"):
			SetLights.turn(job.row[4], false)
			life.game.sounds.play_from(job.place, "switch", life.game, job.x, 0.3)
			return
		if job.has("what"):
			(level.get_node(job.what) as LightSwitch).turn(false)
			life.game.sounds.play_from(job.place, "switch", life.game, job.x)
			return
		for each: Array in Candle.all_in(level, true):
			if absf(each[0].position.x - job.x) < 40.0:
				Candle.put_out(each[0].items[each[1]])
				each[0].redraw()
