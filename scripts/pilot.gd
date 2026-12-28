class_name Pilot
extends Soldier
## Alma Reyes, who flies the helicopter. She has a day like the two others, with meals, coffee, a rest and sleep, but all
## of it within a few steps of the helicopter, and all of it stops when something is near. Twice a day she takes supplies down to the others, see Supplies. Who comes close without the
## others is up to CraftGuard. Cap, headset and dark glasses, and a P12 like those of the others.

const NAME := "LT Alma Reyes"
## Spots, counted from the door of the helicopter: her beat, where she sits down with a coffee or a pack, and where she
## sleeps against the skids.
const BEAT := Vector2(-300.0, -60.0)
const SITS_AT := -150.0
const SLEEPS_AT := -96.0
## Her cup is all she has, for eating as well: "eat" and "drink" are the same pictures.
const HERS := {
	"idle": [0, 2, 0.8], "walk": [2, 16, 0.0], "run": [18, 8, 0.0], "raise": [26, 6, 12.0], "aim": [32, 2, 0.9], "shoot": [34, 3, 10.0],
	"reload": [37, 14, 5.0], "drink": [51, 12, 2.6], "sit": [63, 2, 0.8], "board": [65, 1, 1.0], "eat": [51, 12, 2.6], "sleep": [78, 2, 0.5],
	"die": [80, 11, 14.0], "hit": [82, 3, 12.0], "held": [95, 6, 7.0], "work": [101, 8, 5.0], "wounded": [90, 1, 1.0],
	"radio_up": [120, 5, 10.0], "radio": [125, 8, 4.0], "ear_up": [134, 4, 9.0], "ear": [138, 8, 2.5],
	"radio_seat_up": [147, 3, 8.0], "radio_seat": [150, 8, 4.0], "ear_seat_up": [159, 2, 8.0], "ear_seat": [161, 8, 2.5],
	"down": [180, 2, 0.0], "crawl": [184, 9, 0.0],
	"load_up": [193, 2, 8.0], "load": [195, 14, 6.0], "fix_up": [209, 8, 9.0], "fix": [217, 6, 6.0],
}
## Her pistol, and what she has with her.
const GUN := {burst = 1, burst_every = 1.25, reloads_for = 2.8}
const CARRIES := {rounds = 12, magazines = 5, flashbangs = 0, rations = 3, water = 3, battery = 1.0, field_kit = Toolbox.USES}
const COFFEE := 6.0
## Hours of the night in which she sleeps, when nothing keeps her up, and seconds that a break and a turn of her beat take.
const SLEEPS := [22.5, 5.0]
const BREAK := 45.0
const TURNS := Vector2(14.0, 34.0)
## Where she works on the helicopter when it is broken, and seconds at the fire to light it.
const TAIL_AT := 210.0
const LIGHTS_FOR := 3.0
## While nothing is near and it is light, every so many turns of her beat are for the helicopter: the tail, or its rear wheel.
const TENDS_EVERY := 3
const WHEEL_AT := 107.0
## Seconds of guard between two breaks.
const WORKS := 150.0
const LIES := preload("res://art/down_pilot.png")

var _beat := 0.0
var _beat_to := -120.0
var _to_break := WORKS
var _lit_on := 0
var _turn := 0
var _tends := false


func _init() -> void:
	clips = HERS
	full = CARRIES
	barrel = Vector2(46, -37)
	sip = COFFEE
	face_at = Rect2(44, 4, 40, 40)


func lines() -> Array:
	return Cast.of(look, "lines")


func talk() -> Dictionary:
	return _game.alife.teams.talk_of(self, SoldierTalk.PILOT)


func is_down() -> bool:
	return does in [Does.DOWN, Does.DEAD, Does.FALLS]


## What she needs from the survivor, and what they brought. See SoldierTalk.PILOT.
func has_job() -> bool:
	return _squad.roof_lamps < RoofCamp.LAMPS_AT.size()


func offer_job() -> String:
	var clean := _squad.is_cleared() and (_squad.screening.rounds > 0 or _squad.screening.is_clean())
	return "job" if clean else "job_later"


func has_light() -> bool:
	return has_job() and _game.inventory.has("spotlight")


func take_light() -> String:
	_game.inventory.use_up("spotlight")
	_squad.roof_lamps += 1
	_squad.give(["mre", "mre", "bandage"] if _squad.roof_lamps == 1 else ["mre", "batteries", "bandage"], self)
	_game.factions.all.military.feel(0.2)
	return "light" if _squad.roof_lamps == 1 else "light_again"


func is_broken() -> bool:
	return _game.flight.broken


func has_kit() -> bool:
	return is_broken() and not _squad.craft_guard.can_repair() and _game.inventory.has("repair_kit")


func take_kit() -> String:
	_game.inventory.use_up("repair_kit")
	_squad.craft_guard.has_kit = true
	_squad.give(["mre", "mre", "bandage", "water"], self)
	_game.factions.all.military.feel(0.3)
	return "kit"


func words() -> Dictionary:
	return super().merged({hacker = Residents.room_of("flat_hacker", "2304")})


## Neither knocked out nor worse.
func can_fly() -> bool:
	return not is_down()


func is_far() -> bool:
	return absf(_game.survivor.world_x - x) > 90.0


func prompt() -> String:
	return "Look at her" if does == Does.DOWN else super()


func seen_as() -> String:
	return "She breathes" if does == Does.DOWN else super()


func use(game: Game) -> void:
	match does:
		Does.DOWN: game.say("She breathes. She will be angry when she wakes up.")
		Does.SLEEPS: game.say("She sleeps with one hand on the pistol.")
		_: super(game)


## With something heavy at hand.
func second_prompt() -> String:
	return "Hit her" if is_out() and does != Does.DOWN and _squad.craft_guard.weapon() != "" else ""


func second_use(_with: Game) -> void:
	_squad.craft_guard.hit()


func live(delta: float) -> void:
	super(delta)
	if _squad.craft_guard.is_warning(): # from where one has stopped
		reach = 330.0


## What she does while nobody comes. In danger she stands beside the door and waits for the others.
func have_day(delta: float, danger: bool) -> void:
	if does in [Does.RELOADS, Does.THROWS, Does.HELD] or _squad.seats.is_loading:
		return
	_fill_up()
	var at := _squad.door_x()
	if danger:
		if walk_to(at + BEAT.y, HURRIES, delta):
			start(Does.AIMS)
			facing = -1.0
		return
	if does in [Does.EATS, Does.DRINKS, Does.FLINCHES]:
		return
	if _squad.craft_guard.can_repair():
		if walk_to(at + TAIL_AT, WALKS, delta):
			start(Does.WORKS)
			facing = 1.0
		return
	if _game.clock.day != _lit_on and _game.clock.hour > RoofCamp.BURNS[0]: # somebody has to light the fire
		if does == Does.WORKS and _for > LIGHTS_FOR:
			_lit_on = _game.clock.day
			start(Does.STANDS)
		elif walk_to(RoofCamp.FIRE_AT + 40.0, WALKS, delta):
			start(Does.WORKS)
			facing = -1.0
		return
	if does == Does.WORKS and not _tends:
		start(Does.STANDS)
	var levels := needs.levels
	if levels.water < EATS_BELOW:
		if walk_to(at + SITS_AT, WALKS, delta):
			start(Does.DRINKS)
		return
	if levels.food < EATS_BELOW:
		if walk_to(at + SITS_AT, WALKS, delta):
			start(Does.EATS)
		return
	if Person.is_in(SLEEPS, _game.clock.hour) and _squad.craft_guard.is_quiet():
		if does == Does.SLEEPS or walk_to(at + SLEEPS_AT, WALKS, delta):
			start(Does.SLEEPS)
			facing = -1.0
		return
	if does == Does.SLEEPS:
		start(Does.STANDS)
	if does == Does.READS: # no book: she sits and looks at the sky
		if _for < BREAK:
			return
		start(Does.STANDS)
		_to_break = WORKS
	_to_break -= delta
	if _to_break <= 0.0:
		if walk_to(at + SITS_AT, WALKS, delta):
			start(Does.READS)
			_for = 0.0
		return
	if _on_air != "" and does != Does.WALKS: # she stops for it, there is nothing to hurry for
		return
	_beat -= delta
	if _beat <= 0.0:
		_beat = randf_range(TURNS.x, TURNS.y)
		_beat_to = randf_range(BEAT.x, BEAT.y)
		_turn += 1
		_tends = _turn % TENDS_EVERY == 0
		if _tends:
			_beat_to = TAIL_AT if _turn % (TENDS_EVERY * 2) else WHEEL_AT
	if _tends and not (_squad.craft_guard.is_quiet() and _game.clock.hour > RoofCamp.BURNS[1] and _game.clock.hour < RoofCamp.BURNS[0]):
		_tends = false
		_beat_to = BEAT.y
	if walk_to(at + _beat_to, WALKS, delta):
		start(Does.WORKS if _tends else Does.GUARDS)
		facing = 1.0 if _tends else -1.0


## She looks after the helicopter, which isn't broken.
func is_tending() -> bool:
	return _tends and does in [Does.WORKS, Does.WALKS] and not _squad.craft_guard.can_repair() and not _squad.supplies.is_out()


## How she works: boxes at the height of a table, a wrench above her head, or a wrench on the ground. The last one goes with
## everything that is not said here, like a generator.
func work_clip() -> String:
	if _squad.supplies.step in [Supplies.Step.LOADS, Supplies.Step.THERE]:
		return "load"
	if place != Squad.ROOF:
		return "work"
	if absf(x - RoofCamp.FIRE_AT) < 60.0: # wood into the drum
		return "load"
	return "fix" if absf(x - _squad.door_x() - TAIL_AT) < 60.0 else "work"


## The wrench comes off her belt first, and her hands come up.
func _picture() -> int:
	if not clips.has(_clip + "_up") or not _clip in ["load", "fix"]:
		return super()
	var up: Array = clips[_clip + "_up"]
	var clip: Array = clips[_clip]
	var shown := int(_time * up[2])
	return up[0] + shown if shown < up[1] else clip[0] + posmod(int((_time - up[1] / up[2]) * clip[2]), clip[1])


func pass_time(hours: float) -> void:
	super(hours)
	if does == Does.WORKS:
		_squad.craft_guard.pass_time(hours)


## Rounds for her pistol she has enough of. What she eats comes out of the helicopter like everything else.
func _fill_up() -> void:
	kit.rounds = full.rounds
	kit.magazines = full.magazines
	_squad.supplies.top_up(self, Supplies.ROOF)


## Hours went by at once.
func pass_day(hours: float) -> void:
	if is_down():
		return
	_fill_up()
	if _game.clock.hour > RoofCamp.BURNS[0]:
		_lit_on = _game.clock.day
	needs.asleep = Person.is_in(SLEEPS, _game.clock.hour - hours * 0.5)
	needs.pass_time(hours)
	for id: String in ["food", "water", "rest", "sanity"]:
		needs.levels[id] = maxf(needs.levels[id], 0.7)
	if not is_out():
		enter(Squad.ROOF, _squad.door_x() - 120.0)
	start(Does.STANDS)


## She has no goggles, only the lights of the helicopter.
func _choose_light() -> void:
	sees = Sees.EYES
	gun_light_on = false


func _picture_of() -> Texture2D:
	return frames("pilot")


func show_himself(delta: float) -> void:
	super(delta)
	if does == Does.READS and visible:
		_play("sit")
		_body.frame = _picture()
		_show_radio()
	if does != Does.DOWN:
		_body.region_enabled = false
		return
	_body.texture = LIES
	_body.hframes = 1
	_body.vframes = 1
	_body.frame = 0
	_body.position = Vector2(0, -LIES.get_height() / 2.0 + 2.0 + PICTURE.y / 2.0)
