extends "res://dev/flats.gd"
## Development only: meets the living mimic in the dark north hall of floor 24, over and over, playing with real
## keys in one manner, and says how each meeting went. After `--`: a folder, the manner, and how many rounds.
## sneak: crouches past, standing still without a breath while it goes by. light: the same with the flashlight on.
## walk: just goes on. sprint: runs past. flee: turns and runs at the first sound of it.
## hide: into the nearest hiding place at the first sound. chased: sprints until it hunts, then hides.
## runs: the same, but runs round corners until it gives up. freezes: the same, but stands still without a breath.
const FAST := 4.0
const FROM := 330.0
const TO := 1150.0
const LASTS := 100.0
## Its steps show from this far, see Game.hint_sound.
const HEARD_FROM := 740.0

var m: Mimic
var s: Survivor
var held := {}
## From how near somebody hidden or frozen holds the breath. Out of breath, the key has to be let go for a while.
var holds_at := 70.0
var time := 0.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var manner: String = args[1]
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	get_window().unfocusable = true
	game.help.visible = false
	await wait(0.5)
	m = game.mimic
	s = game.survivor
	game.inventory.worn[Item.SLOTS.find("shoulder")] = Item.new("flashlight")
	Engine.time_scale = FAST
	if args.size() > 3:
		holds_at = float(args[3])
	var ends := {}
	var first := int(args[4]) if args.size() > 4 else 0
	for i in range(first, first + int(args[2])):
		seed(100 + i)
		var told := await _meet(manner, 900.0 + 90.0 * (i % 6))
		ends[told] = ends.get(told, 0) + 1
	print("SUM %s: %s" % [manner, ends])
	Engine.time_scale = 1.0
	get_tree().quit()


func hold(k: Key, down: bool) -> void:
	if held.get(k, false) != down:
		held[k] = down
		key(k, down)


func let_all_go() -> void:
	for k: Key in held:
		hold(k, false)


func _nearest() -> Closet:
	var best: Closet
	for node in game.level.get_children():
		if node is Closet and (best == null or absf(node.position.x - s.world_x) < absf(best.position.x - s.world_x)):
			best = node
	return best


func _meet(manner: String, mimic_x: float) -> String:
	let_all_go()
	m.settle()
	s.let_go()
	game._show(Building.place("hall_24_north"))
	await get_tree().process_frame
	s.place(FROM)
	s.space = game.level.space_around(FROM)
	s.breath = 1.0
	for need: String in game.needs.levels:
		game.needs.levels[need] = 0.8
	game.flashlight.on = manner == "light"
	m.place = game.level.scene_file_path
	m.x = mimic_x
	m._goal = 90.0
	m._goal_in = m.place
	m.facing = -1.0
	m.state = Mimic.State.ROAM
	m._followed = game.traces.count
	m.heat.clear()
	m.learned.clear()
	var cue := -1.0
	var hunted := -1.0
	var at_cue := 0.0
	var nearest := INF
	var into: Closet
	var hidden_at := -1.0
	var before := m._to_step
	var end := "nothing"
	var gap_hunted := 0.0
	var calm := 0.0
	var close_for := 0.0
	var gaps := []
	if manner in ["wanders", "cleans", "bleeds"]:
		s.place(1000.0)
		game.body.injuries.clear()
		if manner == "bleeds":
			game.body.hurt("left_arm", "deep")
		m.x = 700.0
		m.facing = 1.0
		m._goal = 1600.0
		m.heat.clear()
	time = 0.0
	while time < LASTS:
		await get_tree().process_frame
		time += get_process_delta_time()
		var gap := m.gap()
		nearest = minf(nearest, gap)
		if cue < 0.0 and gap < HEARD_FROM and m._to_step > before:
			cue = time
			at_cue = gap
		before = m._to_step
		if hunted < 0.0 and m.state in [Mimic.State.HUNT, Mimic.State.STALK]:
			hunted = time
			gap_hunted = gap
		if game.is_seized():
			end = "caught hidden" if into and s.is_hidden() else "caught"
			break
		match manner:
			"sneak", "light", "walk", "sprint":
				var ahead := m.x - s.world_x
				var waits := manner in ["sneak", "light"] and ahead > -95.0 and ahead < 150.0
				hold(KEY_SHIFT, manner == "sprint")
				hold(KEY_CTRL, manner in ["sneak", "light"])
				hold(KEY_Y, waits)
				hold(KEY_D, not waits)
				if s.world_x > TO:
					end = "past it"
					break
			"wanders", "cleans", "bleeds": # walks on through the halls and rests now and then, 300 pixels ahead of it
				var walks := fposmod(time, 22.0) < (5.0 if manner == "bleeds" else 12.0)
				hold(KEY_SHIFT, manner == "bleeds" and walks)
				hold(KEY_D, walks)
				if manner == "cleans":
					game.traces.marks.clear()
				if time > 10.0:
					gaps.append(minf(gap, 3000.0))
					close_for += get_process_delta_time() if gap < 400.0 else 0.0
			"flee":
				hold(KEY_SHIFT, cue >= 0.0)
				hold(KEY_D, cue < 0.0)
				hold(KEY_A, cue >= 0.0)
				if game.level.scene_file_path != Building.place("hall_24_north"):
					end = "round the corner"
					break
			"runs":
				hold(KEY_SHIFT, true)
				hold(KEY_D, hunted < 0.0)
				hold(KEY_A, hunted >= 0.0)
				calm = calm + get_process_delta_time() if hunted >= 0.0 and not m.state in [Mimic.State.HUNT, Mimic.State.GO, Mimic.State.STALK, Mimic.State.TRACK] else 0.0
				if calm > 2.0:
					end = "shook it off"
					break
			"freezes":
				hold(KEY_SHIFT, hunted < 0.0)
				hold(KEY_D, hunted < 0.0)
				hold(KEY_Y, hunted >= 0.0 and gap < holds_at and not s.winded)
				calm = calm + get_process_delta_time() if hunted >= 0.0 and gap > 300.0 and not m.state in [Mimic.State.HUNT, Mimic.State.GO, Mimic.State.STALK, Mimic.State.TRACK] else 0.0
				if calm > 2.0:
					end = "it went away"
					break
			"hide", "chased":
				var now := cue >= 0.0 if manner == "hide" else hunted >= 0.0
				if not now:
					hold(KEY_D, true)
					hold(KEY_SHIFT, manner == "chased")
				elif not s.is_hiding():
					into = _nearest()
					var way := into.position.x - s.world_x
					hold(KEY_SHIFT, manner == "chased")
					hold(KEY_D, way > 12.0)
					hold(KEY_A, way < -12.0)
					if absf(way) <= 12.0 and s.is_free():
						into.use(game)
				else:
					hold(KEY_A, false)
					hold(KEY_D, false)
					hold(KEY_SHIFT, false)
					hold(KEY_Y, gap < holds_at and not s.winded)
					if hidden_at < 0.0 and s.is_hidden():
						hidden_at = time
					if hidden_at >= 0.0 and time > hidden_at + 20.0 and gap > 300.0 and not m.state in [Mimic.State.HUNT, Mimic.State.SEARCH, Mimic.State.GO, Mimic.State.STALK, Mimic.State.TRACK]:
						end = "it went away"
						break
	print("%-6s %-16s after %4.1f s | first step heard %4.1f at %3.0f px | hunts %4.1f at %3.0f px | nearest %3.0f | hidden %4.1f | %s, sure %.1f, breath left %.2f%s" % [
		manner, end, time, cue, at_cue, hunted, gap_hunted, nearest, hidden_at, Mimic.State.keys()[m.state], m.sure, s.breath, ", gasping" if s.winded else ""])
	if manner in ["wanders", "cleans", "bleeds"]:
		gaps.sort()
		print("   half the time nearer than %.0f, within 400 pixels for %.0f s, met %d marks" % [gaps[gaps.size() / 2] if gaps else 0.0, close_for, roundi(m.heat.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0) / 0.08)])
	return end
