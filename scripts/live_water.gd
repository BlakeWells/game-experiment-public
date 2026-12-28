class_name LiveWater
extends DangerousGround
## Water across the hallway with a torn cable hanging into it. While this part of the building has power, whoever steps in
## gets a shock. Switching the hall off makes it safe. Then the survivor can mop it up and tie the
## cable out of the way, and the power may come back. Soldiers and police lay a plank across it instead.

const SHOCK := 0.7
const RESTS := 1.6
const PUSH := 46.0
const SPARK_EVERY := Vector2(1.4, 3.2)
## Seconds that mopping takes with bare hands, and the share of it with something that soaks it up.
const MOPS_FOR := 12.0
const WITH_CLOTH := 0.5
const SOAKS := ["cloth", "sheet", "curtain"]
## How the survivor does it: down on the knees at the edge.
const MOPS := {clip = "crouch", pictures = [1, 2, 2, 1], lands = 2, every = 0.8, noise = 0.12, arm = 0.0, sound = "soft"}
## So much of the cable hangs down, and so much once it is tied up.
const HANGS := 37
const TIED := 7
## How far the plank reaches beyond the water on both sides.
const PLANK_OVER := 14.0

## How much of it is mopped up, from 0 to 1.
var dried := 0.0

var _rest := 0.0
var _spark_in := 1.0
var _glow := GlowDots.new()
var _work := Work.new()


func _init() -> void:
	grab = Vector2(50, 14)
	label_at = Vector2(0, -90)
	visibility_layer = PixelRenderer.ART
	needs_power = true


func _ready() -> void:
	reach = half + 34.0
	add_child(_glow)
	_mind_shine()


func is_gone() -> bool:
	return dried >= 1.0


func is_live() -> bool:
	return not is_gone() and (get_parent() as Level).power


## Only the place on the screen always knows about its power.
func is_dangerous(game: Game) -> bool:
	if not is_open():
		return false
	var level := get_parent() as Level
	return level.power if level == game.level or not game.building.knows(level.scene_file_path) else game.building.has_power(level.scene_file_path)


func prompt() -> String:
	if is_gone():
		return "Look at the cable"
	return "Look at the water" if is_live() else "Hold to mop it up"


func seen_as() -> String:
	if is_gone():
		return "The cable is tied up. Dry floor."
	if planked:
		return "A plank across the water. That cable is live." if is_live() else "A plank across the water."
	if splintered:
		return "That plank was thick. Something broke it like a match."
	return "It hums. The cable is live." if is_live() else "Water. The cable is dead."


func use(game: Game) -> void:
	if is_gone():
		game.say("Dry, and the cable is out of the way.")
	elif is_live() and planked:
		game.say("As long as I stay on the plank, the water can't get me.")
	elif is_live():
		game.say("The cable is live. The power for this hallway has to go first.")
	else:
		# Right where they stand, turned to it.
		_work.start(game, position, MOPS.merged({arm = clampf(absf(game.survivor.world_x - position.x), 24.0, half + 8.0)}, true), true)


func _process(delta: float) -> void:
	var game := get_tree().get_first_node_in_group("game") as Game
	if game == null or game.level != get_parent():
		return
	_rest = maxf(0.0, _rest - delta)
	_flicker(delta)
	if is_gone():
		return
	var survivor := game.survivor
	if not planked and is_on_it(survivor.world_x) and survivor.velocity != 0.0:
		game.traces.step_in("wet", 9)
	_mop(game, delta)
	if _rest <= 0.0 and is_live() and not planked and is_on_it(survivor.world_x) and not survivor.is_hiding():
		_rest = RESTS
		_shock(game)


func _mop(game: Game, delta: float) -> void:
	if not _work.is_going():
		return
	if is_live(): # the power came back
		_work.stop()
		return
	var worked := _work.update(delta)
	if worked <= 0.0:
		return
	var soaks := SOAKS.any(func(id: String) -> bool: return game.inventory.has(id))
	dried = minf(1.0, dried + worked / (MOPS_FOR * (WITH_CLOTH if soaks else 1.0) * game.needs.slowness()))
	queue_redraw()
	if dried >= 1.0:
		_work.stop()
		_mind_shine()
		game.say("Dry. And the cable is tied up. The power can come back on.")


## The light of the cable on the water goes with it.
func _mind_shine() -> void:
	for node: Node in get_parent().get_children():
		if is_gone() and node is PixelLight and str(node.name).begins_with("WaterGlow") and absf(node.position.x - position.x) < half:
			node.switched_on = false


func _shock(game: Game) -> void:
	var survivor := game.survivor
	var side := signf(survivor.world_x - global_position.x)
	survivor.stumble()
	survivor.place(global_position.x + (side if side != 0.0 else 1.0) * (half + PUSH * 0.4))
	game.body.hurt("left_leg" if randf() < 0.5 else "right_leg", "burn")
	game.needs.take({"sanity": -0.05})
	game.sounds.play("plug_out", game, global_position.x, 0.8)
	game.noise_meter.add(SHOCK)
	game.noise.emit(global_position, SHOCK)
	game.say("The water is live. The hall has to be switched off first.")


## A few small sparks where the cable touches the water, never quickly one after the other.
func _flicker(delta: float) -> void:
	_spark_in -= delta
	if _spark_in < -0.25:
		_spark_in = randf_range(SPARK_EVERY.x, SPARK_EVERY.y)
		_glow.put([])
	elif _spark_in < 0.0 and _glow.dots.is_empty() and is_live():
		var dots := []
		for i in 4:
			dots.append([Rect2(randi_range(4, 12), randi_range(-6, 1), 1, 1), Color("b9dfe6")])
		_glow.put(dots)


func _draw() -> void:
	if not is_gone():
		_draw_water(half * (1.0 - 0.8 * dried))
	# The cable comes down from the ceiling.
	var before := Vector2(20, -222)
	for i in range(1, HANGS + 1 if not is_gone() else TIED):
		var at := Vector2(roundf(20.0 - 12.0 * smoothstep(0.0, 1.0, i / 37.0) + 3.0 * sin(i * 0.35)), -222.0 + i * 6.0)
		draw_line(before, at, Color("15171b"), 2.0)
		before = at
	if is_gone(): # tied up in a loop
		for step: Vector2 in [Vector2(5, 5), Vector2(1, 11), Vector2(-5, 7), Vector2(-3, -1), Vector2(1, -5)]:
			draw_line(before, before + step - Vector2(1, 5), Color("15171b"), 2.0)
			before += step - Vector2(1, 5)
	else:
		draw_rect(Rect2(before + Vector2(-1, 0), Vector2(1, 3)), Color("b98a4e"))
		draw_rect(Rect2(before + Vector2(1, 0), Vector2(1, 4)), Color("b98a4e"))
	if planked:
		_draw_plank()
	elif splintered:
		_draw_splinters()


## Laid flat on the floor in front of the cable, wet along its lower edge.
func _draw_plank() -> void:
	var wide := half + PLANK_OVER
	draw_rect(Rect2(-wide, -3, wide * 2.0, 8), FloorGap.WOOD[0])
	draw_rect(Rect2(-wide, -3, wide * 2.0, 1), FloorGap.WOOD[1])
	draw_rect(Rect2(-wide, 3, wide * 2.0, 2), FloorGap.WOOD[2])
	for grain: Array in [[-0.9, 0, 0.5], [-0.25, 1, 0.4], [0.3, 0, 0.55], [-0.6, 2, 0.3], [0.05, 2, 0.35]]:
		draw_rect(Rect2(roundf(wide * float(grain[0])), grain[1], roundf(wide * float(grain[2])), 1), FloorGap.WOOD[2])
	for nail: float in [-wide + 4.0, wide - 5.0]:
		draw_rect(Rect2(roundf(nail), -1, 1, 1), Color("3d454c"))


## Two ends that still lie at the edges, broken off in points, and what flew about.
func _draw_splinters() -> void:
	var wide := half + PLANK_OVER
	for side: float in [-1.0, 1.0]:
		for part: Array in [[-3, 0.42, 1], [-2, 0.5, 0], [0, 0.36, 0], [2, 0.46, 0], [3, 0.3, 2]]:
			var long := roundf(wide * float(part[1]))
			draw_rect(Rect2(-wide if side < 0.0 else wide - long, part[0], long, 2), FloorGap.WOOD[part[2]])
	for bit: Array in [[-0.2, 5, 7], [0.1, -6, 5], [0.28, 7, 4], [-0.08, 9, 5]]:
		draw_rect(Rect2(roundf(wide * float(bit[0])), bit[1], bit[2], 1), FloorGap.WOOD[1])


## Seen almost from the side: long flat shapes, one darker than the next.
func _draw_water(wide_half: float) -> void:
	var thin := 1.0 - 0.6 * dried
	for band: Array in [[-13, 0.62, "2c3a42"], [-11, 0.8, "31434c"], [-8, 0.95, "2c3a42"], [-3, 1.0, "26333b"], [3, 0.93, "2c3a42"], [8, 0.75, "26333b"], [12, 0.45, "2c3a42"]]:
		var wide := roundf(wide_half * float(band[1]))
		draw_rect(Rect2(-wide + absf(band[0]) * 0.4, roundf(band[0] * thin), wide * 2.0, 5), Color(band[2]))
	for line: Array in [[-0.6, -9, 22], [-0.1, -4, 30], [0.35, 2, 18], [-0.45, 6, 16], [0.2, 9, 12]]:
		draw_rect(Rect2(roundf(wide_half * float(line[0])), roundf(line[1] * thin), roundf(line[2] * wide_half / half), 1), Color("5d7480"))


func to_save() -> Dictionary:
	return {dried = dried, planked = planked, splintered = splintered}


func from_save(kept: Dictionary) -> void:
	dried = kept.get("dried", 0.0)
	planked = kept.get("planked", kept.get("mended", false)) # soldiers used to repair the cable
	splintered = kept.get("splintered", false)
