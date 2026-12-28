class_name Sounds
extends Node
## Everything that can be heard, from where the survivor stands. Sounds from this room come from the left or
## the right; sounds from elsewhere come dull, from the door or corner that leads there.
## Whatever gets through also shows as a line with its direction, see HeardSounds. `play` is for what the survivor does or
## has at hand, which gets no line; all others make their sounds with `play_from`, `play_shot` or `play_across`.

const FOLDER := "res://audio/%s.wav"
## Pixels to one side until a sound comes from there alone, and how much is left of it far away.
const ASIDE := 520.0
const FAR := 1000.0
const LEFT_FAR_AWAY := 0.1
const SPOTS: Array[float] = [-0.75, -0.4, 0.0, 0.4, 0.75]
const DULL := 700.0
## What is left of a noise from out in the city.
const OPEN_AIR := 0.7
const THROUGH_GLASS := 0.45
const THROUGH_WALLS := 0.14
const VOICES := 20
## What goes on all the time: how loud it can get.
const LOOPS := {"building": 0.16, "generator": 0.5, "mimic_near": 0.42, "tv": 0.4, "am_static": 0.65, "shower": 0.3, "helicopter": 0.85}
## How much faster the static of a radio comes and goes than other loops, and how much longer it lasts than what is said.
const AIR_COMES := 3.0
const AIR_AFTER := 0.5
## Seconds between two jumps of it when the Mimic is near.
const AIR_JUMPS := Vector2(0.08, 0.5)
## Seconds between two breaths or clicks of a mimic in this hallway, and how near makes the heart beat.
const BREATHES := Vector2(3.5, 7.5)
const HEART_NEAR := 330.0
const HEART_EVERY := 0.95

## After a screech right into the ears: seconds until everything is as dull as it gets and until it is clear again, how dull
## that is, and what rings in them meanwhile, on a line of its own. The scream itself has to be heard first.
const GOES_DULL := 1.0
const CLEARS := 3.2
const DEAF := 520.0
const OPEN := 20000.0
const EARS := "Ears"
var _deaf := INF
## How high a sound can be and still get through.
var _hears_to := OPEN

var _voices: Array[AudioStreamPlayer] = []
var _loops := {}
var _streams := {}
var _breath_in := 4.0
## The static around a voice on a radio: seconds left, how loud, how far to one side, and whether it is in another place.
var _air := {left = 0.0, loud = 0.0, away = 0.0, dull = false}
var _jump := 1.0
var _jumps_in := 0.0
var interference := Interference.new()
var impacts := Impacts.new()
var _beat_in := 0.0
var _was_holding := false
var _was_state := Mimic.State.AWAY


func _ready() -> void:
	if AudioServer.get_bus_effect_count(0) == 0: # nothing ever gets painfully loud
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -3.0
		AudioServer.add_bus_effect(0, limit)
	for dull: bool in [false, true]:
		for spot in SPOTS:
			var bus := _add_bus(_bus(spot, dull), spot)
			_add_dullness(bus, DULL if dull else OPEN)
	_add_bus(EARS, 0.0)
	_add_dullness(_add_bus(Interference.BUS, 0.0), OPEN)
	add_child(interference)
	add_child(impacts)
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	for what: String in LOOPS:
		var bus := _add_bus("Loop " + what, 0.0)
		_add_dullness(bus, 20000.0)
		var stream := load(FOLDER % what) as AudioStreamWAV
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = "Loop " + what
		player.volume_linear = 0.0
		add_child(player)
		_loops[what] = player


## Something in the room the survivor is in. `from`: seconds into the recording at which it begins.
func play(what: String, game: Game, at_x: float, loud := 1.0, from := 0.0) -> void:
	_play_here(what, game, at_x, loud, true, from)


func _play_here(what: String, game: Game, at_x: float, loud: float, by_hand := false, from := 0.0) -> void:
	var left := _left_after(at_x - game.survivor.world_x, loud)
	_sound(what, game, game.level.scene_file_path, at_x - game.survivor.world_x, left, false, from)
	game.heard.hear(what, game.level.scene_file_path, at_x, loud, left, at_x, by_hand)


## How loud something still is that sounds so far away in the same room.
func _left_after(away: float, loud: float) -> float:
	return loud * lerpf(1.0, LEFT_FAR_AWAY, clampf(absf(away) / FAR, 0.0, 1.0))


## Something anywhere in the building, as far as it gets through to here. `clear`: it is the door of this very room that
## sounds, so nothing dulls it and it only gets quieter with the way to that door.
func play_from(where: String, what: String, game: Game, at_x: float, loud := 1.0, from := 0.0, clear := false) -> void:
	if not _has_breath(what):
		return
	var here := game.level.scene_file_path
	if where == here:
		_play_here(what, game, at_x, loud, false, from)
		return
	var got := game.building.carry(where, at_x, loud, here, game.survivor.world_x)
	if clear and got[1] != INF:
		var left := _left_after(got[1] - game.survivor.world_x, loud)
		_sound(what, game, where, got[1] - game.survivor.world_x, left, false, from)
		game.heard.hear(what, where, at_x, loud, left, got[1])
	elif got[0] > 0.04:
		_play_through(what, game, where, at_x, loud, got[0], got[1], from)


## So loud that it gets through every floor, only duller.
func play_across(where: String, what: String, game: Game, at_x: float) -> void:
	if not _has_breath(what):
		return
	var here := game.level.scene_file_path
	if where == here:
		_play_here(what, game, at_x, 1.0)
		return
	var got := game.building.carry(where, at_x, 1.0, here, game.survivor.world_x, 3.0)
	_play_through(what, game, where, at_x, 1.0, maxf(got[0], 0.3), got[1] if got[0] > 0.0 else game.heard.way_from(where, at_x))


## How loud a gun still is on the same floor, and one to five floors away.
const FLOORS_AWAY := [0.7, 0.5, 0.38, 0.28, 0.2, 0.13]
const GUN := 0.95
## From two floors away on the screams of the Mimic and of converts are another recording, the same for both: nobody can tell
## from there which of them it was. How loud they are on the same floor and one to five floors away.
const SCREAMS := ["screech", "mimic_hunts", "mimic_hurt", "convert_screams", "convert_hurt"]
const FAR_SCREAM := "far_scream"
const FAR_FROM := 2
const FAR_SCREAM_LEFT := [0.95, 0.85, 0.28, 0.23, 0.18, 0.14]
## The Mimic has one throat: seconds until it is heard again. Only a full screech cuts in on the others.
const ITS_SCREAMS := ["screech", "mimic_hunts", "mimic_hurt"]
const THROAT_RESTS := 1.6
var _now := 0.0
var _its_last := ["", -INF]


func _has_breath(what: String) -> bool:
	if not what in ITS_SCREAMS:
		return true
	if _now - _its_last[1] < THROAT_RESTS and (what != "screech" or _its_last[0] == "screech"):
		return false
	_its_last = [what, _now]
	return true


func _floors_apart(where: String, game: Game) -> int:
	return absi(game.building.floor_of(where) - game.building.floor_of(game.level.scene_file_path))


## Gunfire and its screams: through every wall on the same floor, and up and down five floors. What is less
## loud than a gun gets through as much less.
func play_shot(where: String, what: String, game: Game, at_x: float, loud := 0.95) -> void:
	if not _has_breath(what):
		return
	var here := game.level.scene_file_path
	if where == here:
		_play_here(what, game, at_x, loud)
		return
	var apart := _floors_apart(where, game)
	if apart >= FLOORS_AWAY.size():
		return
	var got := game.building.carry(where, at_x, loud, here, game.survivor.world_x)
	var left := maxf(got[0], (FAR_SCREAM_LEFT if what in SCREAMS else FLOORS_AWAY)[apart] * minf(1.0, loud / GUN))
	_play_through(what, game, where, at_x, loud, left, got[1] if got[0] > 0.0 else game.heard.way_from(where, at_x))


## How loud a flashbang is right here and at the far end of the same floor, and how many pixels of way that is.
const FLASHBANG := [1.0, 0.55]
const FLOOR_LONG := 3000.0


## On the same floor the bang itself, with the ringing after it, quieter with the way there. From one to five floors away
## another recording, quieter with each floor.
func play_flashbang(where: String, game: Game, at_x: float) -> void:
	var here := game.level.scene_file_path
	var apart := absi(_height(where, game) - _height(here, game))
	if apart >= FLOORS_AWAY.size():
		return
	var way := absf(at_x - game.survivor.world_x) if where == here else game.building.walk(where, at_x, here, game.survivor.world_x)
	var left: float = FLOORS_AWAY[apart] if apart > 0 else lerpf(FLASHBANG[0], FLASHBANG[1], clampf(way / FLOOR_LONG, 0.0, 1.0))
	if where == here:
		_play("flashbang", at_x - game.survivor.world_x, left, false)
		game.heard.hear("flashbang", here, at_x, 1.0, left, at_x)
		return
	_play_through("flashbang" if apart == 0 else "flashbang_far", game, where, at_x, 1.0, left, game.heard.way_from(where, at_x))


## The floor as one would count it from outside: the construction site and the roof are above 26 here.
func _height(place: String, game: Game) -> int:
	if Building.short(place).begins_with("roof") and Building.short(place) != "roof_access" and not GameMap.is_own():
		return HeardSounds.ROOF
	return game.building.called_floor(place)


## From elsewhere, through the walls or not. `x` is where it comes in, or INF.
func _play_through(what: String, game: Game, where: String, at_x: float, loud: float, left: float, x: float, from := 0.0) -> void:
	var is_far := what in SCREAMS and _floors_apart(where, game) >= FAR_FROM
	if is_far: # recorded from there, so nothing has to dull it
		what = FAR_SCREAM
	_sound(what, game, where, x - game.survivor.world_x if x != INF else 0.0, left, not is_far, from)
	game.heard.hear(what, where, at_x, loud, left, x)


## Out in the city: through the windows of a flat or in the open, and hardly at all in the halls.
func play_outside(what: String, game: Game, loud: float) -> void:
	var here := Building.short(game.level.scene_file_path)
	var clear := game.level.outdoors or Building.is_apartment(here)
	var left := loud * (OPEN_AIR if game.level.outdoors else (THROUGH_GLASS if clear else THROUGH_WALLS))
	_play(what, 0.0, left, not game.level.outdoors)
	game.heard.hear_city(what, left)


func deafen() -> void:
	_deaf = 0.0
	_play("ears_ring", 0.0, 0.3, false, EARS)


func _mind_ears(delta: float) -> void:
	if _deaf > CLEARS and _hears_to >= OPEN:
		return
	_deaf += delta
	var gone := smoothstep(0.0, GOES_DULL, _deaf) * (1.0 - smoothstep(GOES_DULL, CLEARS, _deaf))
	_hears_to = OPEN * pow(DEAF / OPEN, gone)
	for spot in SPOTS:
		(AudioServer.get_bus_effect(AudioServer.get_bus_index(_bus(spot, false)), 1) as AudioEffectLowPassFilter).cutoff_hz = _hears_to
	impacts.mind_ears(_hears_to)

## Seconds for which somebody else's shower is still heard in here, see Shower.
var runs_near := 0.0


func update(game: Game, delta: float) -> void:
	_now += delta
	_mind_ears(delta)
	_swell("building", LOOPS.building, 0.0, false, delta)
	_hear_mimic(game, delta)
	interference.update(game, delta)
	_hear_air(game, delta)
	_hear_tv(game, delta)
	_hear_generator(game, delta)
	_hear_helicopter(game, delta)
	runs_near = maxf(runs_near - delta, 0.0)
	_swell("shower", LOOPS.shower if game.washing else (LOOPS.shower * 0.6 if runs_near > 0.0 else 0.0), 0.0, false, delta)
	var survivor := game.survivor
	if survivor.holding_breath != _was_holding:
		_was_holding = survivor.holding_breath
		play("breath_in" if _was_holding else "breath_out", game, survivor.world_x, 0.45)
	_beat_in -= delta
	var near := 1.0 - game.mimic.gap() / HEART_NEAR
	if near > 0.0 and _beat_in <= 0.0:
		_beat_in = HEART_EVERY * lerpf(1.0, 0.62, near)
		_play("heart", 0.0, 0.3 + 0.4 * near, false)


## The survivor always hears that it is in the same place: a hum under everything, louder when it is near,
## and its breath or a clicking in its throat from where it is.
func _hear_mimic(game: Game, delta: float) -> void:
	var mimic := game.mimic
	var here := mimic.is_here()
	var near := clampf(1.0 - mimic.gap() / 1300.0, 0.0, 1.0) if here else 0.0
	var shows := lerpf(0.3, 1.0, mimic.turned) # as a person it is quieter
	_swell("mimic_near", LOOPS.mimic_near * (0.28 + 0.72 * near * near) * shows if here else 0.0, (mimic.x - game.survivor.world_x) if here else 0.0, false, delta)
	if mimic.state != _was_state:
		_was_state = mimic.state
		if _was_state == Mimic.State.HUNT and not mimic.screech.is_on():
			play_from(mimic.place, "mimic_hunts", game, mimic.x, 0.9)
		elif _was_state == Mimic.State.HURT:
			play_from(mimic.place, "mimic_hurt", game, mimic.x, 0.7)
	if not here or mimic.state in [Mimic.State.AWAY, Mimic.State.HUNT, Mimic.State.HURT] or mimic.looks_human(): # from elsewhere only its steps
		return
	_breath_in -= delta
	if _breath_in <= 0.0:
		var fed := mimic.hunger.is_fed()
		var hungry := mimic.hunger.is_hungry() # it clicks all the time then, and breathes slowly once it has eaten
		_breath_in = randf_range(BREATHES.x, BREATHES.y) * (1.5 if fed else (0.5 if hungry else 1.0))
		play_from(mimic.place, "mimic_breath" if randf() < (0.95 if fed else (0.3 if hungry else 0.65)) else "mimic_click", game, mimic.x, 0.45 if fed else (0.75 if hungry else 0.6))


## Static of a radio there for so many seconds: while somebody talks on it, or turns it on or its knob. Never for longer.
func air(seconds: float, where: String, game: Game, at_x: float, loud := 0.6) -> void:
	var here := game.level.scene_file_path
	var away := at_x - game.survivor.world_x
	var left := _left_after(away, loud)
	if where != here:
		var got := game.building.carry(where, at_x, loud, here, game.survivor.world_x)
		left = got[0]
		away = got[1] - game.survivor.world_x
	if left < 0.05 or _air.left > 0.0 and _air.loud > left:
		return
	_air = {left = maxf(seconds + AIR_AFTER, _air.left if is_equal_approx(_air.away, away) else 0.0), loud = left, away = away, dull = where != here}


## With the Mimic near it is louder and comes in bursts.
func _hear_air(game: Game, delta: float) -> void:
	_air.left -= delta
	var rough := interference.roughness(game) if _air.left > 0.0 else 0.0
	_jumps_in -= delta
	if _jumps_in <= 0.0:
		_jumps_in = randf_range(AIR_JUMPS.x, AIR_JUMPS.y)
		_jump = randf_range(0.5, 2.0)
	_swell("am_static", minf(1.0, LOOPS.am_static * _air.loud * lerpf(1.0, _jump, rough)) if _air.left > 0.0 else 0.0, _air.away, _air.dull, delta * AIR_COMES * (1.0 + 3.0 * rough))


## The nearest television that is on.
func _hear_tv(game: Game, delta: float) -> void:
	var loud := 0.0
	var away := 0.0
	for tv: Television in get_tree().get_nodes_in_group("televisions"):
		if tv.is_running() and game.level.is_ancestor_of(tv):
			var gap := tv.global_position.x - game.survivor.world_x
			if _left_after(gap, 1.0) > loud:
				loud = _left_after(gap, 1.0)
				away = gap
	_swell("tv", LOOPS.tv * loud, away, false, delta)


func _hear_generator(game: Game, delta: float) -> void:
	var loud := 0.0
	var away := 0.0
	var dull := false
	for hum: Generator.Hum in get_tree().get_nodes_in_group("generator_hums"):
		var got := game.building.carry(hum.place, hum.at.x, 1.0, game.level.scene_file_path, game.survivor.world_x)
		if got[0] > loud:
			loud = got[0]
			away = got[1] - game.survivor.world_x
			dull = hum.place != game.level.scene_file_path
		game.heard.hum("generator", hum.place, hum.at.x, got[0], got[1])
	_swell("generator", LOOPS.generator * loud, away, dull, delta)


## How loud the one on the roof is in a flat and anywhere else inside, right below the roof, and what each floor further down takes.
const BELOW_ROOF := [0.55, 0.35]
const EACH_FLOOR := 0.06


## Through the roof it is only a dull beat. With its engine off there is nothing to hear.
func _hear_helicopter(game: Game, delta: float) -> void:
	var craft := game.level.get_node_or_null("Helicopter") as Helicopter
	var passes := game.pamphlets.nearness() # the one with the leaflets
	var near := craft.nearness() if craft else 0.0
	if passes > near:
		_swell("helicopter", LOOPS.helicopter * passes, 0.0, not game.level.outdoors, delta)
		game.heard.hear_city("helicopter_passes", passes)
		return
	if craft == null:
		var flight := game.flight
		var here := game.level.scene_file_path
		var left := 0.0
		if flight.nearness() * flight.spin > 0.0 and game.building.knows(here):
			var down := maxi(0, HeardSounds.ROOF - 2 - game.building.floor_of(here))
			left = flight.nearness() * flight.spin * maxf(0.0, BELOW_ROOF[0 if game.level.outdoors or Building.is_apartment(Building.short(here)) else 1] - down * EACH_FLOOR)
		_swell("helicopter", LOOPS.helicopter * left, 0.0, not game.level.outdoors, delta)
		game.heard.hum("helicopter", Squad.ROOF, Flight.DOOR_X, left, INF)
		return
	_swell("helicopter", LOOPS.helicopter * near, craft.global_position.x - game.survivor.world_x, false, delta)
	game.heard.hum("helicopter", game.level.scene_file_path, craft.global_position.x, near, craft.global_position.x)


## Loops only ever get louder or quieter slowly.
func _swell(what: String, to: float, away: float, dull: bool, delta: float) -> void:
	var player: AudioStreamPlayer = _loops[what]
	player.volume_linear = move_toward(player.volume_linear, to, delta * 0.35)
	if player.volume_linear > 0.0 and not player.playing:
		player.play()
	elif player.volume_linear <= 0.0 and player.playing:
		player.stop()
	if player.playing:
		set_bus(player.bus, away, dull)


func set_bus(called: String, away: float, dull: bool) -> void:
	var bus := AudioServer.get_bus_index(called)
	(AudioServer.get_bus_effect(bus, 0) as AudioEffectPanner).pan = clampf(away / ASIDE, -0.75, 0.75)
	(AudioServer.get_bus_effect(bus, 1) as AudioEffectLowPassFilter).cutoff_hz = minf(DULL if dull else OPEN, _hears_to)


## Bodies that are hit sound like the place `where` they are, everything else only comes from its side.
func _sound(what: String, game: Game, where: String, away: float, volume: float, dull: bool, from: float) -> void:
	if Impacts.takes(what) and _pick(what):
		impacts.play(what, _pick(what), game, where, away, volume, dull, _hears_to)
	else:
		_play(what, away, volume, dull, "", from)


func _play(what: String, away: float, volume: float, dull: bool, line := "", from := 0.0) -> void:
	if _pick(what) == null: # not made yet
		return
	for voice in _voices:
		if not voice.playing:
			voice.stream = _pick(what)
			voice.volume_linear = clampf(volume, 0.0, 1.0)
			voice.pitch_scale = randf_range(0.96, 1.04)
			voice.bus = line if line else _bus(SPOTS[roundi((clampf(away / ASIDE, -1.0, 1.0) + 1.0) * 2.0)], dull)
			voice.play(from)
			return


func has_sound(what: String) -> bool:
	return _pick(what) != null


## One of the versions of a sound: step_0, step_1 and so on, or just the one.
func _pick(what: String) -> AudioStream:
	if not _streams.has(what):
		var found: Array[AudioStream] = []
		if ResourceLoader.exists(FOLDER % what):
			found.append(load(FOLDER % what))
		while ResourceLoader.exists(FOLDER % (what + "_%d" % found.size())):
			found.append(load(FOLDER % (what + "_%d" % found.size())))
		_streams[what] = found
	return _streams[what].pick_random() if _streams[what] else null


static func _bus(spot: float, dull: bool) -> String:
	return "%s %.2f" % ["Dull" if dull else "Clear", spot]


func _add_bus(called: String, pan: float) -> int:
	var bus := AudioServer.get_bus_index(called)
	if bus >= 0:
		return bus
	bus = AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus, called)
	var panner := AudioEffectPanner.new()
	panner.pan = pan
	AudioServer.add_bus_effect(bus, panner)
	return bus


func _add_dullness(bus: int, above: float) -> void:
	if AudioServer.get_bus_effect_count(bus) > 1:
		return
	var filter := AudioEffectLowPassFilter.new()
	filter.cutoff_hz = above
	AudioServer.add_bus_effect(bus, filter)
