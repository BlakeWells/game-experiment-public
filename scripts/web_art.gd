class_name WebArt
extends RefCounted
## How the dark webs look, painted by code so that no two are the same: [what hangs behind whoever goes through, what hangs before them].

const STYLES := ["veil", "orb", "veins", "funnel"]
const INK := Color("08080b")
const DARK := Color("15161b")
const MIDDLE := Color("2f343b")
const EDGE := Color("59626a")
const GLINT := Color("a3adb3")
const FLESH := Color("2a1a22")
const WET := Color("6d5560")

var back: Image
var front: Image
var _wide := 0
var _high := 0
var _dice := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()


static func paint(style: String, its_seed: int, wide: int, high: int) -> Array:
	var art := WebArt.new()
	art._wide = wide
	art._high = high
	art._dice.seed = its_seed
	art._noise.seed = its_seed
	art._noise.frequency = 1.0
	art.back = Image.create_empty(wide, high, false, Image.FORMAT_RGBA8)
	art.front = Image.create_empty(wide, high, false, Image.FORMAT_RGBA8)
	art.call("_" + style)
	if style in ["veil", "veins"]:
		art._fray()
	return [art.back, art.front]


## Nothing ends in a straight line at the sides.
func _fray() -> void:
	for y in _high:
		var left := 11.0 + 11.0 * _noise.get_noise_1d(y * 0.045) + 5.0 * _noise.get_noise_1d(y * 0.4)
		var right := 11.0 + 11.0 * _noise.get_noise_1d(y * 0.045 + 300.0) + 5.0 * _noise.get_noise_1d(y * 0.4 + 90.0)
		for on: Image in [back, front]:
			for x in maxi(0, int(left)):
				on.set_pixel(x, y, Color(0, 0, 0, 0))
			for x in maxi(0, int(right)):
				on.set_pixel(_wide - 1 - x, y, Color(0, 0, 0, 0))


func _dot(on: Image, x: int, y: int, ink: Color) -> void:
	if x >= 0 and y >= 0 and x < _wide and y < _high:
		on.set_pixel(x, y, on.get_pixel(x, y).blend(ink) if ink.a < 1.0 else ink)


func _line(on: Image, from: Vector2, to: Vector2, ink: Color, every := 0, glint := GLINT) -> void:
	var many := maxi(1, ceili(maxf(absf(to.x - from.x), absf(to.y - from.y))))
	for i in many + 1:
		var at := from.lerp(to, float(i) / many)
		_dot(on, roundi(at.x), roundi(at.y), glint if every and _dice.randi() % every == 0 else ink)


## A thread that hangs through in the middle.
func _hung(on: Image, from: Vector2, to: Vector2, sag: float, ink: Color, every := 0) -> void:
	var last := from
	for i in 8:
		var part := (i + 1) / 8.0
		var next := from.lerp(to, part) + Vector2(0, sag * 4.0 * part * (1.0 - part))
		_line(on, last, next, ink, every)
		last = next


static func _bayer(x: int, y: int) -> float:
	const GRID := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	return (GRID[(y % 4) * 4 + x % 4] + 0.5) / 16.0


# --- torn veils: sheets as fine as smoke, one behind the other -------------------------------------------------------------

func _veil() -> void:
	# [from, to at the ceiling, from, to at the hem, how low, how dense, in front], in parts of the whole
	for sheet: Array in [[0.02, 0.98, 0.1, 0.9, 0.42, 0.62, false], [0.0, 0.42, -0.02, 0.2, 0.97, 0.7, false], [0.55, 1.0, 0.76, 1.02, 0.9, 0.7, false], [0.3, 0.72, 0.42, 0.62, 0.72, 0.5, false], [0.05, 0.3, 0.02, 0.26, 0.6, 0.55, true]]:
		_sheet(front if sheet[6] else back, sheet)


func _sheet(on: Image, sheet: Array) -> void:
	var seed_at := _dice.randf() * 900.0
	var tips := _dice.randi_range(3, 5)
	var holes := []
	for i in 7:
		holes.append(Vector3(_dice.randf_range(0.1, 0.9), _dice.randf_range(0.3, 0.95), _dice.randf_range(3.0, 9.0)))
	var edge := {}
	for y in _high:
		var low := y / (_high * float(sheet[4]))
		var bend := smoothstep(0.0, 1.0, minf(low, 1.0))
		var left := lerpf(sheet[0], sheet[2], bend) * _wide + 4.0 * sin(low * 5.0 + seed_at)
		var right := lerpf(sheet[1], sheet[3], bend) * _wide + 4.0 * sin(low * 4.0 + seed_at * 2.0)
		for x in range(maxi(0, floori(left)), mini(_wide, ceili(right) + 1)):
			var across := (x - left) / maxf(1.0, right - left)
			var hem := 0.7 + 0.3 * pow(absf(cos(across * PI * tips + seed_at)), 1.6) + 0.05 * _noise.get_noise_1d(x * 0.5 + seed_at)
			if low > hem:
				continue
			var rim := 1.0
			for hole: Vector3 in holes: # longer than wide, as it tears along its threads
				var off := Vector2(x - lerpf(left, right, hole.x), (y - hole.y * _high * sheet[4]) * 0.42)
				rim = minf(rim, off.length() - hole.z * (1.0 + 0.3 * _noise.get_noise_1d(y * 0.35 + hole.z * 40.0)))
			if rim < 0.0:
				continue
			var fold := sin(across * (9.0 + tips * 2.0) + 1.6 * _noise.get_noise_2d(across * 3.0 + seed_at, low * 1.2)) # as cloth falls
			var fiber := _noise.get_noise_2d(across * 46.0 + seed_at, y * 0.02)
			var ink := MIDDLE if fold > 0.72 else (DARK if fold > 0.0 else INK)
			if fiber > 0.38:
				ink = EDGE if fold > 0.3 else MIDDLE
			var thick: float = sheet[5] + 0.22 * absf(fold) + 0.25 * maxf(fiber, 0.0) - 0.28 * low
			if low > hem - 0.012 or rim < 1.0:
				ink = EDGE
				thick = 0.9
				edge[x] = y
			_dot(on, x, y, Color(ink, clampf(thick, 0.2, 0.95)))
	for x: int in edge: # what it has frayed into
		if _dice.randf() < 0.3:
			_hung(on, Vector2(x, edge[x]), Vector2(x + _dice.randf_range(-5, 5), edge[x] + _dice.randf_range(4, 30)), 0.0, MIDDLE if _dice.randf() < 0.5 else EDGE)


# --- the big round one, with parts that are in the wrong place -------------------------------------------------------------

func _orb() -> void:
	var middle := Vector2(_wide * _dice.randf_range(0.42, 0.58), _high * 0.46)
	var ways := []
	const MANY := 18
	for i in MANY:
		var turn := TAU * i / MANY + _dice.randf_range(-0.1, 0.1)
		var way := Vector2.from_angle(turn)
		var far := INF
		far = minf(far, ((_wide - 1.0 if way.x > 0.0 else 0.0) - middle.x) / way.x if absf(way.x) > 0.01 else INF)
		far = minf(far, ((_high - 1.0 if way.y > 0.0 else 0.0) - middle.y) / way.y if absf(way.y) > 0.01 else INF)
		ways.append(way * far)
	for i in MANY:
		_line(back, middle, middle + ways[i], INK)
		_line(back, middle + Vector2(1, 0), middle + ways[i] + Vector2(1, 0), Color(EDGE, 0.75), 7)
	for i in MANY:
		var a: Vector2 = ways[i]
		var b: Vector2 = ways[(i + 1) % MANY]
		var least := minf(a.length(), b.length())
		var at := 9.0 + i * 0.35 # it is one thread that winds outwards
		while at < least * 0.97:
			if _dice.randf() > 0.07:
				var from := middle + a.normalized() * at
				var to := middle + b.normalized() * at
				var inwards := (middle - (from + to) / 2.0).normalized() * at * 0.035
				var bent := (from + to) / 2.0 + inwards + Vector2(0, 1)
				var ink := INK if int(at) % 3 else DARK
				_line(back, from, bent, ink)
				_line(back, bent, to, ink)
				_line(back, from + Vector2(0, 1), bent + Vector2(0, 1), Color(EDGE, 0.5), 11)
				_line(back, bent + Vector2(0, 1), to + Vector2(0, 1), Color(EDGE, 0.5), 11)
			at += lerpf(5.0, 9.5, at / least)
	for i in 6: # blocks that sit where they do not belong
		var box := Rect2i(_dice.randi_range(0, _wide - 40), _dice.randi_range(10, _high - 40), _dice.randi_range(18, 44), _dice.randi_range(5, 15))
		var piece := back.get_region(box)
		var to := box.position + Vector2i(_dice.randi_range(5, 11) * (1 if i % 2 else -1), 0)
		back.fill_rect(box, Color(0, 0, 0, 0))
		back.blit_rect(piece, Rect2i(Vector2i.ZERO, box.size), to)
	for i in 4:
		var from := middle + (ways[(i * 5 + 1) % MANY] as Vector2) * 0.1
		_line(front, from, middle + ways[(i * 5 + 1) % MANY], INK, 9, EDGE)
		for part: float in [0.3, 0.45, 0.6, 0.78]:
			_hung(front, middle + (ways[(i * 5 + 1) % MANY] as Vector2) * part, middle + (ways[(i * 5 + 2) % MANY] as Vector2) * part, 1.5, INK, 12)
	for i in 5:
		_blob(back, middle + Vector2(_dice.randf_range(-3, 3), _dice.randf_range(-4, 4)), _dice.randf_range(2.5, 5.0))
	for i in 3: # what got caught
		var way: Vector2 = ways[_dice.randi() % MANY]
		var at := middle + way * _dice.randf_range(0.35, 0.7)
		for j in 3:
			_blob(back, at + Vector2(_dice.randf_range(-2, 2), j * 3.0), 3.4 - j * 0.6)


func _blob(on: Image, at: Vector2, big: float) -> void:
	for x in range(floori(at.x - big - 1), ceili(at.x + big + 2)):
		for y in range(floori(at.y - big - 1), ceili(at.y + big + 2)):
			var off := Vector2(x, y) - at
			if off.length() <= big + 0.6:
				_dot(on, x, y, INK if off.length() > big - 0.8 else (WET if off.x + off.y < -big * 0.75 and off.length() < big * 0.8 else FLESH))


# --- veins: it grows out of the ceiling and out of the floor ------------------------------------------------------------------

func _veins() -> void:
	var roots := []
	for i in 6:
		roots.append([Vector2((i + 0.5) / 6.0 * _wide + _dice.randf_range(-6, 6), -2.0), PI / 2.0 + _dice.randf_range(-0.4, 0.4), _dice.randf_range(3.4, 6.0), _high * _dice.randf_range(0.55, 1.0), i == 2 or i == 4])
	for i in 5:
		roots.append([Vector2((i + 0.5) / 5.0 * _wide + _dice.randf_range(-8, 8), _high + 1.0), -PI / 2.0 + _dice.randf_range(-0.5, 0.5), _dice.randf_range(2.4, 4.4), _high * _dice.randf_range(0.2, 0.5), i == 1])
	for x in _wide: # skin in the angle of the ceiling
		for y in int(_high * 0.3):
			var falls := (1.0 - pow(absf(x * 2.0 / _wide - 1.0), 3.0)) * (0.1 + 0.13 * absf(sin(x * PI * 6.0 / _wide)) + 0.05 * _noise.get_noise_2d(x * 0.12, 3.0))
			if float(y) / _high < falls * (0.6 + 0.4 * absf(cos(x * PI * 6.0 / _wide))) and _noise.get_noise_2d(x * 0.1, y * 0.1) < 0.3:
				_dot(back, x, y, Color(FLESH if _noise.get_noise_2d(x * 0.4, y * 0.12) > 0.1 else INK, 0.88))
	for root: Array in roots:
		_grow(front if root[4] else back, root[0], root[1], root[2], root[3], 0)


func _grow(on: Image, from: Vector2, turn: float, thick: float, long: float, depth: int) -> void:
	var at := from
	var wants := turn
	var gone := 0.0
	var spots := []
	while gone < long:
		turn = lerpf(turn, wants, 0.08) + _dice.randf_range(-0.16, 0.16)
		at += Vector2.from_angle(turn)
		gone += 1.0
		var now := maxf(0.5, thick * pow(1.0 - gone / long, 0.55) + 0.7 * sin(gone * 0.22 + thick * 9.0) * float(thick > 2.0))
		spots.append([at, now])
		if depth < 3 and gone > 8.0 and _dice.randf() < (0.045 if depth == 0 else 0.03) and now > 1.0:
			_grow(on, at, turn + _dice.randf_range(0.5, 1.15) * (1.0 if _dice.randf() < 0.5 else -1.0), now * 0.6, (long - gone) * _dice.randf_range(0.35, 0.8), depth + 1)
	for spot: Array in spots:
		_disc(on, spot[0], spot[1] + 0.8, INK)
	for spot: Array in spots:
		if spot[1] > 1.2:
			_disc(on, spot[0] + Vector2(-0.4, -0.3), spot[1] - 0.6, FLESH)
	for i in spots.size(): # wet along one side
		if spots[i][1] > 1.4 and _noise.get_noise_1d(i * 0.09 + thick * 50.0) > -0.12:
			_dot(on, roundi(spots[i][0].x - spots[i][1] * 0.5), roundi(spots[i][0].y), WET if i % 7 else GLINT)
		elif spots[i][1] <= 1.4 and i % 4 == 0:
			_dot(on, roundi(spots[i][0].x), roundi(spots[i][0].y), EDGE)


func _disc(on: Image, at: Vector2, big: float, ink: Color) -> void:
	for x in range(floori(at.x - big), ceili(at.x + big) + 1):
		for y in range(floori(at.y - big), ceili(at.y + big) + 1):
			if (Vector2(x, y) - at).length() <= big:
				_dot(on, x, y, ink)


# --- the funnel: dense as felt, all around one dark hole that leads through ----------------------------------------------------

func _funnel() -> void:
	var middle := Vector2(_wide * 0.5, _high * 0.69)
	var hole := Vector2(_wide * 0.17, _high * 0.25)
	for x in _wide:
		for y in _high:
			var off := (Vector2(x + 0.5, y + 0.5) - middle)
			var near := (off / hole).length()
			if near < 1.0 + 0.07 * _noise.get_noise_1d(off.angle() * 9.0):
				continue
			var out := off.length()
			var turn := off.angle() + 1.1 * log(near) # it is spun in a spiral
			var fiber := _noise.get_noise_2d(cos(turn) * 23.0, sin(turn) * 23.0 + near * 0.5)
			var ring := _noise.get_noise_2d(near * 9.0, turn * 0.8 + 50.0)
			# As far as the walls let it, in points: it is held by a few thick threads.
			var ends := 0.5 + 0.38 * pow(absf(sin(off.angle() * 4.0 + 0.6)), 0.7) + 0.16 * _noise.get_noise_1d(off.angle() * 6.0 + 9.0)
			var reach := absf(off.x) / (_wide * 0.5)
			if reach > ends + 0.12 or y > middle.y and reach > ends * 0.9:
				continue
			var thick := 1.25 - 0.17 * near + fiber * 0.7 + ring * 0.35 - smoothstep(ends - 0.25, ends + 0.12, reach) * 0.8
			if thick < 0.42:
				continue
			var ink := INK
			if near < 1.12:
				ink = EDGE if fiber > 0.0 else MIDDLE
			elif fiber + ring * 0.5 > 0.45:
				ink = GLINT.darkened(0.3) if off.y < 0.0 and off.x < 0.0 else EDGE
			elif fiber + ring * 0.4 > 0.12:
				ink = MIDDLE
			elif fiber > -0.2:
				ink = DARK
			_dot(back, x, y, Color(ink, clampf(thick, 0.55, 0.97)))
			if out > 0.0 and near < 1.6 and x < middle.x - hole.x * 0.72: # its near side
				_dot(front, x, y, Color(ink, 0.97))
	for i in 7: # and a few across the hole
		var from := middle + Vector2.from_angle(_dice.randf_range(-2.6, -0.5)) * hole
		_hung(front if i % 3 == 0 else back, from, middle + Vector2.from_angle(_dice.randf_range(0.2, 2.9)) * hole, _dice.randf_range(0, 7), INK, 6)
