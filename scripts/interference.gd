class_name Interference
extends Node
## What comes through when the Mimic is near (`game.sounds.interference`): static, somebody who searches the dial, and a voice
## that spells the alphabet. Now and then, never all the time, and one after the other. The voice is
## broken and seldom, but it gets furthest: see `words` in `sources`.
##
## It needs something that receives (`sources`): a radio that the survivor carries and that is on, one in the room that is on,
## or an intercom that works, when the Mimic is one door, corner or flight of stairs away from it. Without any of them there are
## only its footsteps, until it is in the same place. There it is heard with bare ears. Converts do none of this.
## The voice gets further than that: a carried radio brings it from two floors away, a radio in the room and an intercom from two
## doors, and bare ears hear it from next door.
##
## It also gets into what is said on a radio (`disturbs`, `break_up`): words are lost or stutter, and static cuts in. That
## is so near the survivor and near whoever speaks. What comes out of a radio is a little noise, for the Mimic and converts too: see Game.radio_sounds.

enum From { ROOM, CARRIED, SET, INTERCOM }

## Seconds until the first one, far away and close. In the same place it comes at once.
const FIRST := Vector2(5.0, 1.0)
const AT_ONCE := 0.3
## Seconds of quiet between two of them, far away and close, and how much shorter or longer they get by chance.
const RESTS := Vector2(16.0, 6.0)
const VARIES := Vector2(0.7, 1.4)
## How often one really comes when it is time for it.
const COMES := Vector2(0.45, 0.9)
const LOUD := Vector2(0.3, 0.8)
## The voice with the alphabet: how near it seems from one and two floors away and from two doors or next door, seconds between
## two times, and how often it is that and nothing else once it can be.
const WORDS_FLOORS := [0.12, 0.06]
const WORDS_DOORS := 0.15
const WORDS_WAYS := 2
const WORDS_NEXT_DOOR := 0.25
const WORDS_REST := Vector2(60.0, 120.0)
const WORDS_COME := 0.6
## How much of a line gets lost, far away and close, and how many of the words that are left stutter.
const LOSES := Vector2(0.12, 0.6)
const STUTTERS := 0.25
## How often static cuts into a line when it is right here, and seconds that must have passed since the last thing that came through.
const CUTS_IN := 0.8
const CUTS_REST := 8.0
const ROOM_WIDE := 1300.0
## By volume of the intercom.
const INTERCOM := [0.0, 0.3, 0.6]
## How loud the carried one is for people who listen, unless headphones are plugged in.
const HEARD := Vector2(0.12, 0.6)
const BUS := "Interference"

var player := AudioStreamPlayer.new()
## What plays now, and out of what.
var plays := ""
var from := From.ROOM
var _in := INF
var _was_here := false
## It has just come into the same place: that is always heard, and always as static.
var _greets := false
var _loud := 0.0
## Seconds until the alphabet may come again, and since anything came.
var _words_in := 0.0
var _quiet_for := INF
## The next one is static, because it cuts into a line.
var _cuts := false
## How bad the line is that comes out now, and for how many seconds more.
var _bad := 0.0
var _bad_for := 0.0


func _ready() -> void:
	player.bus = BUS
	add_child(player)


## Everything that it comes through now: {from, how near from 0 to 1, x, loud}, and `words` when it is only the voice.
static func sources(game: Game) -> Array:
	var mimic := game.mimic
	var all := []
	if mimic.state == Mimic.State.AWAY and game.parasites.near() == null:
		return all
	var here := game.level.scene_file_path
	var me := game.survivor.world_x
	var strength := Receiver.strength_of(game)
	if strength > 0.0 and (game.handsets.running() or game.hauling.carries_sound()):
		all.append({from = From.CARRIED, near = strength, x = me, loud = lerpf(LOUD.x, LOUD.y, strength)})
	elif mimic.state != Mimic.State.AWAY and (game.handsets.running() or game.hauling.carries_sound()):
		var floors := game.handsets.floors_apart(mimic.place, here)
		if floors > 0 and floors <= WORDS_FLOORS.size():
			var far: float = WORDS_FLOORS[floors - 1]
			all.append({from = From.CARRIED, near = far, x = me, loud = lerpf(LOUD.x, LOUD.y, far), words = true})
	if mimic.is_here():
		var near := clampf(1.0 - mimic.gap() / ROOM_WIDE, 0.0, 1.0)
		all.append({from = From.ROOM, near = near, x = mimic.x, loud = lerpf(LOUD.x, LOUD.y, near)})
	elif mimic.state != Mimic.State.AWAY:
		var way := game.building.way_to(here, mimic.place)
		if way:
			all.append({from = From.ROOM, near = WORDS_DOORS, x = way[1], loud = WORDS_NEXT_DOOR, words = true})
	for node: Node in game.level.get_children():
		if node.is_queued_for_deletion():
			continue
		if node is Radio and node.on:
			var near: float = node.feels(game, here)
			if near > 0.0:
				all.append({from = From.SET, near = near, x = node.position.x, loud = game.sounds._left_after(node.position.x - me, lerpf(LOUD.x, LOUD.y, near))})
			elif _is_some_doors_away(game, here):
				all.append({from = From.SET, near = WORDS_DOORS, x = node.position.x, loud = game.sounds._left_after(node.position.x - me, lerpf(LOUD.x, LOUD.y, WORDS_DOORS)), words = true})
		elif node is Intercom and node.can_speak(game) and _is_some_doors_away(game, here):
			var next_door := not game.building.way_to(mimic.place, here).is_empty()
			var one := {from = From.INTERCOM, near = 0.6 if next_door else WORDS_DOORS, x = node.position.x, loud = game.sounds._left_after(node.position.x - me, INTERCOM[node.volume])}
			if not next_door:
				one.words = true
			all.append(one)
	return all


static func _is_some_doors_away(game: Game, here: String) -> bool:
	return game.mimic.state != Mimic.State.AWAY and game.mimic.place != here and game.building.is_within(game.mimic.place, here, WORDS_WAYS)


# --- what it does to voices ----------------------------------------------------------------------------------------------------

## From 0 to 1, for a radio beside the survivor that brings the voice of `by`. The Mimic's own calls are as clear as any other,
## so that nothing tells them apart.
static func disturbs(game: Game, by: Node2D = null) -> float:
	var how := Receiver.strength_of(game)
	if by is Person and by.is_out():
		how = maxf(how, Receiver.strength_at(game, by.place, by.x))
	return how


## What is left of a line. The same words are lost each time.
static func break_up(line: String, how: float) -> String:
	if how <= 0.0:
		return line
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(line)
	var got := PackedStringArray()
	for word in Speech.plain(line).split(" ", false):
		if word == "..." or dice.randf() < lerpf(LOSES.x, LOSES.y, how):
			if got.is_empty() or got[-1] != "...":
				got.append("...")
		elif word.length() > 3 and dice.randf() < STUTTERS * how:
			got.append("%s- %s" % [word.left(2), word])
		else:
			got.append(word)
	return " ".join(got)


## A line that comes out of a radio here, as the survivor gets it.
func over_the_air(game: Game, line: String, by: Node2D = null) -> String:
	var how := disturbs(game, by)
	if how <= 0.0:
		return line
	_bad = how
	_bad_for = Speech.how_long(line)
	if _quiet_for > CUTS_REST and not player.playing and randf() < how * CUTS_IN:
		_in = _bad_for * randf_range(0.3, 0.7)
		_cuts = true
	return break_up(line, how)


## How much the static around a voice jumps up and down now.
func roughness(game: Game) -> float:
	return maxf(_bad if _bad_for > 0.0 else 0.0, Receiver.strength_of(game))


# --- what comes by itself ------------------------------------------------------------------------------------------------------

func update(game: Game, delta: float) -> void:
	_words_in -= delta
	_bad_for -= delta
	_quiet_for = 0.0 if player.playing else _quiet_for + delta
	var all := sources(game)
	if game.mimic.is_here() and not _was_here:
		_in = AT_ONCE
		_greets = true
	_was_here = game.mimic.is_here()
	_greets = _greets and _was_here
	if player.playing:
		_follow(game, all, delta)
		return
	var full := all.filter(func(one: Dictionary) -> bool: return not one.has("words"))
	if full: # those bring the voice as well
		all = full
	if all.is_empty():
		_in = INF
		_cuts = false
		return
	var near: float = all.map(func(one: Dictionary) -> float: return one.near).max()
	if _in == INF:
		_in = lerpf(FIRST.x, FIRST.y, near)
	_in -= delta
	if _in > 0.0:
		return
	_in = lerpf(RESTS.x, RESTS.y, near) * randf_range(VARIES.x, VARIES.y)
	if _greets:
		_begin(game, all.filter(func(one: Dictionary) -> bool: return one.from == From.ROOM)[0], "warn_static")
	elif _cuts:
		_begin(game, all.pick_random(), "warn_static")
	elif randf() < lerpf(COMES.x, COMES.y, near):
		var source: Dictionary = all.pick_random()
		var kind := _next_kind(source.has("words"))
		if kind:
			_begin(game, source, kind)
	_greets = false
	_cuts = false


## "" when only the voice gets here, and it is not time for it.
func _next_kind(only_words := false) -> String:
	if _words_in <= 0.0 and (only_words or randf() < WORDS_COME):
		_words_in = randf_range(WORDS_REST.x, WORDS_REST.y)
		return "warn_words"
	if only_words:
		return ""
	return ["warn_static", "warn_search"].pick_random()


func _begin(game: Game, source: Dictionary, what: String) -> void:
	plays = what
	from = source.from
	player.stream = game.sounds._pick(what)
	_loud = source.loud
	player.volume_linear = _loud
	_place(game, source.x)
	player.play()
	if from in [From.SET, From.INTERCOM]:
		game.heard.hear(what, game.level.scene_file_path, source.x, source.loud, source.loud, source.x)
		if from == From.SET:
			game.radio_sounds(source.x, source.loud)
	elif from == From.CARRIED and not _is_private(game):
		game.be_heard_by_radio(lerpf(HEARD.x, HEARD.y, source.near))


## It moves along with what it comes out of, and dies away when that is turned off or the Mimic goes.
func _follow(game: Game, all: Array, delta: float) -> void:
	var mine := all.filter(func(one: Dictionary) -> bool: return one.from == from)
	_loud = move_toward(_loud, mine[0].loud if mine else 0.0, delta * 0.8)
	player.volume_linear = _loud
	if mine:
		_place(game, mine[0].x)
	elif _loud <= 0.0:
		player.stop()


func _place(game: Game, x: float) -> void:
	game.sounds.set_bus(BUS, x - game.survivor.world_x, false)


## Every radio that is on has headphones plugged in.
static func _is_private(game: Game) -> bool:
	return not game.hauling.carries_sound() and game.handsets.running().all(func(one: Item) -> bool: return one.quiet)
