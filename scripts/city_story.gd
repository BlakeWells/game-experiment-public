class_name CityStory
extends Node
## What happens to the city outside, day by day. Every window and the balcony show the same city.
##
## To add a day, add rows to CHANGES. A row lists only what is different from the row before it.
## `takes` is how many game hours the change needs; 0 is at once.

## Places that can burn: where they are on the middle row of buildings.
const SPOTS := {
	"office": Vector2(120, 62), "flats": Vector2(438, 110), "mall": Vector2(755, 103),
	"tower": Vector2(612, 40), "rubble": Vector2(612, 176), "corner": Vector2(545, 108),
}
## Flames and smoke, 0 to 1. Leave a spot out when nothing burns there.
const CHANGES := [
	{day = 1, hour = 0.0, lights = 0.12, jam = 1.0, haze = 0.08, dark = Vector2.ZERO, fallen = 0.0,
		fires = {"office": Vector2(0.9, 1.0), "flats": Vector2(0.7, 0.8)}},
	{day = 1, hour = 10.0, takes = 4.0, haze = 0.14, fires = {"office": Vector2(0.15, 0.9), "flats": Vector2(0.5, 0.8)}},
	{day = 1, hour = 19.0, takes = 1.0, lights = 0.10, fires = {"flats": Vector2(1.0, 1.0), "tower": Vector2(0.7, 0.6)}},
	{day = 1, hour = 21.9, dark = Vector2(640, 1024), lights = 0.08}, # the power fails in part of the city
	{day = 1, hour = 22.4, takes = 0.05, fires = {"flats": Vector2(1.0, 1.0), "tower": Vector2(1.0, 1.0), "mall": Vector2(1.0, 0.9)}},
	{day = 2, hour = 3.0, takes = 2.0, lights = 0.05, jam = 0.45, haze = 0.42},
	{day = 2, hour = 4.0, fallen = 1.0, fires = {"flats": Vector2(0.3, 1.0), "rubble": Vector2(0.5, 1.0), "mall": Vector2(0.6, 1.0)}}, # the tower comes down
	{day = 2, hour = 12.0, takes = 4.0, haze = 0.34, jam = 0.25, fires = {"rubble": Vector2(0.25, 1.0), "mall": Vector2(0.4, 0.9), "corner": Vector2(0.5, 0.7)}},
	{day = 2, hour = 19.0, takes = 1.0, lights = 0.035, dark = Vector2(420, 1024), fires = {"rubble": Vector2(0.4, 0.8), "corner": Vector2(1.0, 1.0), "mall": Vector2(0.6, 0.9)}},
	{day = 2, hour = 23.0, takes = 0.05, jam = 0.12, fires = {"rubble": Vector2(0.4, 0.8), "corner": Vector2(1.0, 1.0), "mall": Vector2(0.6, 0.9), "office": Vector2(1.0, 1.0)}},
	{day = 3, hour = 2.0, takes = 5.0, lights = 0.025, jam = 0.03, haze = 0.36, burnt = 0.6, crows = 0.3, fires = {"corner": Vector2(0.5, 1.0), "office": Vector2(0.4, 1.0), "mall": Vector2(0.15, 0.7), "rubble": Vector2(0.0, 0.5)}},
	{day = 3, hour = 9.0, takes = 3.0, sheets = 1.0, haze = 0.24}, # those who are left hang sheets out of their windows
	{day = 3, hour = 19.0, takes = 1.0, dark = Vector2(200, 1024), lights = 0.015},
	{day = 4, hour = 3.0, takes = 4.0, burnt = 0.85, crows = 0.6, jam = 0.0, haze = 0.2, fires = {"corner": Vector2(0.12, 0.7), "office": Vector2(0.0, 0.5)}},
	{day = 4, hour = 19.0, takes = 1.0, campfires = 0.34}, # on a few roofs somebody is still alive
	{day = 4, hour = 20.0, takes = 2.0, lights = 0.006, fires = {"corner": Vector2(0.1, 0.4)}},
	{day = 5, hour = 1.0, takes = 5.0, lights = 0.0, dark = Vector2(0, 1024), burnt = 1.0, crows = 1.0, haze = 0.1, fires = {"corner": Vector2(0.0, 0.25)}}, # the last window goes dark
	{day = 5, hour = 17.5, takes = 3.0, campfires = 1.0},
	{day = 6, hour = 6.0, takes = 6.0, haze = 0.05, sheets = 0.6, campfires = 0.5, fires = {}},
	{day = 6, hour = 16.0, takes = 1.5, campfires = 1.0},
	{day = 6, hour = 17.8, takes = 0.4, war = 1.0}, # they shoot at something, for hours. See CityWar
	{day = 6, hour = 19.0, takes = 2.0, campfires = 0.3},
	{day = 6, hour = 20.8, takes = 1.0, war = 0.3},
	{day = 6, hour = 21.9, takes = 0.3, war = 0.0, campfires = 0.0}, # and then nobody does any more
	{day = 7, hour = 6.0, takes = 6.0, haze = 0.02, sheets = 0.35},
]
## From the third day on the weather is what changes: these days it rains, and on those fog stands between the buildings.
const RAINY := [4, 9, 12, 17, 18, 23, 26]
const FOGGY := [6, 11, 16, 20, 25]
## From here on nobody out there answers a light.
const SILENT_FROM := 5
## What a row can change besides fires, and what it is before anything happened.
const CHANGING := {"lights": 0.1, "jam": 1.0, "haze": 0.1, "dark": Vector2.ZERO, "fallen": 0.0, "burnt": 0.0, "crows": 0.0, "sheets": 0.0, "campfires": 0.0, "war": 0.0}
## Those over the city: pixels in a second, how high, how big (half as big is far away), and where they begin. On the first
## two days there are a few, and on the days on which they look for people the sky is full of them.
const HELICOPTERS := [[21.0, 22.0, 1.0, 0.0], [-13.0, 44.0, 0.5, 300.0], [9.0, 34.0, 0.5, 640.0], [-26.0, 12.0, 1.0, 820.0], [16.0, 55.0, 0.5, 90.0],
	[-19.0, 30.0, 1.0, 480.0], [12.0, 62.0, 0.5, 930.0], [17.0, 8.0, 1.0, 560.0], [-10.0, 50.0, 0.5, 710.0]]
const FLYING := {1: 5, 2: 4}
## The roof on which one lands on Evacuation.ELSEWHERE, where it comes from, and hours that it takes to get down or away.
const LANDS_ON := Vector2(682, 71)
const COMES_FROM := Vector2(-430, -52)
const LANDING := 0.3
const WIDE := 1024.0
## Explosions: day, hour and where.
const BLASTS := [[1, 22.4, "mall"], [2, 4.0, "rubble"], [2, 23.0, "office"]]
## Seconds until the shock of an explosion arrives.
const SOUND_DELAY := 2.0

## Windows on the near row where somebody has a flashlight. On day 2 the answer comes from another building.
const FRIEND := Vector2(708, 111)
const OTHER := Vector2(783, 191)

## Shakes the picture, in pixels.
var shake := 0.0
## The light of an explosion right beside the building, through every window. It swells and fades once.
var near_light := 0.0
var _since_near := 99.0

var _clock: DayClock
var _now := {}
var _last := -1.0
var _blast := 0.0
var _blast_at := Vector2.ZERO
var _since_blast := 99.0
var _time := 0.0
var war := CityWar.new()
## Flashes still to give, and the time until the next change.
var _flashes := 0
var _wait := 4.0
var _shining := false
var _seen := 0
var _seen_ago := 0.0
var _answered := false


func setup(clock: DayClock) -> void:
	_clock = clock
	_last = _hours()


## Call when the player's flashlight goes on where the city can see it.
func saw_flash() -> void:
	_seen += 1
	_seen_ago = 0.0


## True once, right after somebody answered the player.
func take_answer() -> bool:
	var was := _answered
	_answered = false
	return was


func strike_near() -> void:
	_since_near = 0.0


func _hours() -> float:
	return _clock.day * 24.0 + _clock.hour


func _process(delta: float) -> void:
	_time += delta
	_now = at(_clock.day, _clock.hour)
	for blast: Array in BLASTS:
		var when: float = blast[0] * 24.0 + blast[1]
		if _last < when and _hours() >= when and _hours() - when < 1.0:
			_blast_at = SPOTS[blast[2]]
			_since_blast = 0.0
	_last = _hours()
	_since_blast += delta
	_blast = 0.0 if _since_blast > 4.0 else 1.2 * minf(_since_blast / 0.35, 1.0) * exp(-_since_blast * 1.3)
	var felt := _since_blast - SOUND_DELAY
	shake = 2.0 * exp(-felt * 3.0) if felt > 0.0 and felt < 1.6 else 0.0
	_since_near += delta
	near_light = 0.0 if _since_near > 7.0 else 1.6 * smoothstep(0.0, 0.5, _since_near) * exp(-maxf(0.0, _since_near - 0.5) * 0.8)
	var near := _since_near - Blackout.SHOCK
	if near > 0.0 and near < 2.4:
		shake = maxf(shake, 4.0 * exp(-near * 1.9))
	war.run(delta, _now.war)
	_signal(delta)


## The state of the city at any moment.
static func at(day: int, hour: float) -> Dictionary:
	var state := {fires = {}}
	state.merge(CHANGING)
	var now := day * 24.0 + hour
	for change: Dictionary in CHANGES:
		var since: float = now - change.day * 24.0 - change.hour
		if since < 0.0:
			break
		var part := clampf(since / change.takes, 0.0, 1.0) if change.get("takes", 0.0) > 0.0 else 1.0
		for key: String in CHANGING:
			if change.has(key):
				state[key] = lerp(state[key], change[key], part) if key != "dark" else change[key]
		if change.has("fires"):
			var mixed := {}
			for spot: String in SPOTS:
				var fire: Vector2 = (state.fires.get(spot, Vector2.ZERO) as Vector2).lerp(change.fires.get(spot, Vector2.ZERO), part)
				if fire != Vector2.ZERO:
					mixed[spot] = fire
			state.fires = mixed
	state.rain = _weather(RAINY, now)
	state.fog = _weather(FOGGY, now) * smoothstep(20.0, 12.0, hour)
	state.helicopters = FLYING.get(day, HELICOPTERS.size() if Evacuation.is_on(day, hour) else 0)
	state.helicopter = state.helicopters > 0
	return state


## 0 to 1: it comes in the early morning of such a day and is gone by its night.
static func _weather(days: Array, now: float) -> float:
	var most := 0.0
	for one: int in days:
		var since := now - one * 24.0
		most = maxf(most, smoothstep(2.0, 6.0, since) * smoothstep(23.5, 21.0, since))
	return most


## Places that burn right now, for the glow on the walls inside: x, y, flames, smoke.
func fires() -> PackedVector4Array:
	var list := PackedVector4Array()
	for spot: String in _now.get("fires", {}):
		var fire: Vector2 = _now.fires[spot]
		list.append(Vector4(SPOTS[spot].x, SPOTS[spot].y, fire.x, fire.y))
	return list


## x, y, how big, and which way it looks. No size: not there.
func helicopters() -> PackedVector4Array:
	var list := PackedVector4Array()
	for i: int in _now.get("helicopters", 0):
		var one: Array = HELICOPTERS[i]
		list.append(Vector4(fposmod(one[3] + _time * one[0], WIDE), one[1] + 6.0 * one[2] * sin(_time * 0.4 + i * 1.7), one[2], signf(one[0])))
	list.resize(HELICOPTERS.size() + 1)
	list[-1] = _one_that_lands(_hours())
	return list


## Somebody over there lit a flare too. It comes down on their roof, stands there for a day, and flies off.
static func _one_that_lands(now: float) -> Vector4:
	var when: Array = Evacuation.ELSEWHERE
	var since: float = now - when[0] * 24.0 - when[1]
	var until: float = when[2] * 24.0 + when[3] - now
	if since < 0.0 or until < 0.0:
		return Vector4.ZERO
	var off := pow(1.0 - minf(1.0, minf(since, until) / LANDING), 2.0)
	var at := LANDS_ON + COMES_FROM * off * Vector2(1.0 if since < until else -1.0, 1.0)
	return Vector4(at.x, at.y, 1.0, 1.0)


func send_to(city: ShaderMaterial) -> void:
	var burning := fires()
	burning.resize(6)
	city.set_shader_parameter("fires", burning)
	for key: String in CHANGING.keys() + ["rain", "fog"]:
		if key == "war": # that is what the tracers are for
			continue
		city.set_shader_parameter(key, _now[key])
	city.set_shader_parameter("blast", Vector3(_blast_at.x, _blast_at.y, _blast) if _blast > near_light else Vector3(SPOTS.corner.x, 170.0, near_light))
	city.set_shader_parameter("helis", helicopters())
	city.set_shader_parameter("tracers", war.tracers())
	city.set_shader_parameter("glows", war.glows())
	var from := FRIEND if _clock.day < 2 else OTHER
	city.set_shader_parameter("blink_at", Vector4(from.x, from.y, 1.0 if _shining else 0.0, 0.0))


## On the first night somebody across the street signals, and answers with as many flashes as they get.
## On the second night that window stays dark, but there is still an answer.
func _signal(delta: float) -> void:
	_seen_ago += delta
	_wait -= delta
	if _clock.night() < 0.5 or _clock.day >= SILENT_FROM:
		_flashes = 0
		_shining = false
		_seen = 0
		return
	if _seen > 0 and _seen_ago > 1.6 and _flashes == 0:
		_flashes = mini(_seen, 6)
		_seen = 0
		_wait = 0.4
		_answered = true
	if _wait > 0.0:
		return
	if _shining:
		_shining = false
		_flashes -= 1
		_wait = 0.35 if _flashes > 0 else 9.0
	elif _flashes > 0:
		_shining = true
		_wait = 0.28
	elif _clock.day < 2:
		_flashes = 3
