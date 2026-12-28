class_name HeadHelp
extends Node2D
## Somebody bends over whoever has a parasite on their head, or stands in front of them, and does one of two things. They pull at it with
## both hands: it sits as tight as before, and each pull only tears the face under it, see HeadStruggle.tears. Or they drive a knife
## through it, which kills both. The figure is a KillFigure, so this works for all clothes, and nothing is drawn for it. Out of
## sight only the time goes by. Whoever sees that pulling does nothing and has a knife may take that then.

enum Phase {BENDS, PULLS, STABS, RISES}

const BENDS := 0.45
const RISES := 0.5
## One pull, and how many there are.
const PULL := 1.2
const PULLS := 4
## The knife goes up, comes down, and once more.
const STAB := 0.95
const STABS := 2
const DOWN_AT := 0.54
## How likely somebody with a knife ends it after they have pulled in vain.
const ENDS_IT := 0.6

const KNEELS := [2, 62, 28, -36, 90, 118, -28, 94, 122]
const LEANS_BACK := [-5, 14, 22, -30, 90, 118, -22, 94, 122]
const KNEELS_UP := [-2, 8, 30, -36, 90, 118, -28, 94, 122]
const GRABS := [-3, 16, 14, -26, 14, 0, 14, 26, 14]
const HEAVES := [-6, -14, 6, -38, 24, 0, 12, 22, 12]
const LIFTS := [0, -8, 8, -20, 8, 0, 14, 24, 12]
## Pixels a second that they go along with whoever staggers.
const FOLLOWS := 110.0
const STEEL := [Color("3a3f44"), Color("8d979d"), Color("cfd6d8")]
const HANDLE := Color("241a14")

const MINE := ["It won't come off. I'm only making it bleed more.", "It doesn't move at all. It is tearing their face."]
const BEGINS := ["Hold still! I'll get it off you!", "I've got it! Hold on!", "Get off! Get off their face!"]
const IN_VAIN := ["It won't come off! It just keeps bleeding!", "It doesn't let go! There is so much blood!", "I can't. I'm only making it worse."]
const LAST := ["There is nothing else left. I'm sorry.", "I'm sorry. I'm so sorry.", "Forgive me. This has to stop."]

var of: HeadStruggle
var who: Object
var stabs := false
var phase := Phase.BENDS
var figure: KillFigure
var _for := 0.0
var _side := 1.0
var _low := false
var _done := 0
var _turned := 0.0
## Where that head was last: once it is over they fall away from there, and the hands do not follow.
var _face_at := Vector2.ZERO
var _was := PackedFloat32Array()
var _shape := PackedFloat32Array()
var _knife := Node2D.new()
var _knife_turn := 0.0
var _game: Game
var _all: Parasites


static func begin(game: Game, all: Parasites, it: HeadStruggle, one: Object, with_knife: bool) -> HeadHelp:
	var help := HeadHelp.new()
	help._game = game
	help._all = all
	help.of = it
	help.who = one
	help.stabs = with_knife
	help._low = it.is_low()
	help.z_index = 1
	help.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
	var x := Alife.x_of(one)
	var face := it.position.x + it._face_off().x
	help._side = signf(face - x) if face != x else 1.0
	all.helps.append(help)
	game.world.add_child(help)
	if one is Survivor:
		one.facing = help._side
		one.act([{clip = "idle", time = 1.0, hold = true}])
		game.needs.take({"sanity": -0.04})
	else:
		one.facing = help._side
		one.start(Soldier.Does.HELD)
		one.say((LAST if with_knife else BEGINS).pick_random(), "parasite", 0.0)
	return help


func live(delta: float) -> void:
	_for += delta
	if not is_instance_valid(who) or not _still_there():
		_goes()
		return
	if not (is_instance_valid(of) and of.has_it()) and phase in [Phase.BENDS, Phase.PULLS]: # something else ended it
		_starts(Phase.RISES)
	if is_instance_valid(of) and of.has_it() and phase != Phase.RISES:
		_stays_near(delta)
	visible = _game.level != null and Alife.x_of(who) != INF and _place() == _game.shown_place()
	match phase:
		Phase.BENDS:
			if _for >= BENDS:
				_starts(Phase.STABS if stabs else Phase.PULLS)
		Phase.PULLS: _pulls()
		Phase.STABS: _stabs()
		Phase.RISES:
			if _for >= RISES:
				_ends()
				return
	if who is Survivor:
		who.self_modulate.a = 0.0
	if visible:
		_show()


## Whoever still fights with it staggers about, and then they fall.
func _stays_near(delta: float) -> void:
	if of.is_low() != _low:
		_low = not _low
		_was = _shape.duplicate()
		_turned = _for
	var face := of.position.x + of._face_off().x
	var x := move_toward(Alife.x_of(who), of._room(face - _side * (HeadStruggle.HELP_NEAR.y if _low else HeadStruggle.HELP_NEAR.x)), FOLLOWS * delta)
	if who is Survivor:
		who.move_to(x)
	else:
		who.x = x


func _place() -> String:
	return _game.level.scene_file_path if who is Survivor else who.place


func _still_there() -> bool:
	if who is Survivor:
		return not _game._dying and not _game.is_held_fast() and _place() == of.place if is_instance_valid(of) else not _game._dying
	return who.is_out() and who.does == Soldier.Does.HELD


func _starts(what: Phase) -> void:
	phase = what
	_for = 0.0
	_turned = 0.0
	_was = _shape.duplicate()


## From 0 to 1 and back within one pull.
func _pull() -> float:
	var part := fposmod(_for, PULL) / PULL
	return smoothstep(0.12, 0.5, part) * (1.0 - smoothstep(0.72, 0.9, part)) if phase == Phase.PULLS else 0.0


func _pulls() -> void:
	of.tug = _pull() * (1.0 + 0.12 * sin(_for * 38.0))
	of.tugs_to = -_side
	var number := int((_for - PULL * 0.42) / PULL)
	if _for > PULL * 0.42 and number >= _done and _done < PULLS:
		_done += 1
		of.tears(-_side)
		_stains()
	if _for < PULL * PULLS:
		return
	of.tug = 0.0
	if who is Survivor:
		_game.say(MINE.pick_random())
	else:
		who.mind.be_scared(who.place, 0.2)
		if not of.who is Survivor and who is Civilian and who.has_blade() and randf() < ENDS_IT:
			stabs = true
			who.say(LAST.pick_random(), "parasite", 0.0)
			_starts(Phase.STABS)
			return
		who.say(IN_VAIN.pick_random(), "parasite", 0.0)
	_starts(Phase.RISES)


func _stabs() -> void:
	var number := int((_for - STAB * DOWN_AT) / STAB)
	if _for > STAB * DOWN_AT and number >= _done - (PULLS if _done >= PULLS else 0):
		_done += 1
		_stains()
		if is_instance_valid(of) and of.has_it():
			if number == 0:
				of.tears(_side)
			else:
				of.is_stabbed(_game.survivor if who is Survivor else who)
	if _for >= STAB * STABS + 0.25:
		_starts(Phase.RISES)


func _stains() -> void:
	Blood.stain(who.stains, 1)
	if figure:
		figure.stain(1)


func _ends() -> void:
	var one := who
	_goes()
	if one is Folk and one.does == Soldier.Does.HELD:
		one.start(Soldier.Does.STANDS)


func _goes() -> void:
	_all.helps.erase(self)
	if is_instance_valid(of):
		of.tug = 0.0
	if is_instance_valid(who) and who is Survivor:
		if not _all.has_survivor():
			who.self_modulate.a = 1.0
			if not _game.is_held_fast() and not _game._dying:
				who.let_go()
	queue_free()


# --- the picture ---------------------------------------------------------------------------------------------------------------

func _show() -> void:
	if figure == null:
		figure = KillFigure.new()
		add_child(figure)
		figure.dress(ConvertKill.about_of(_game, who), false)
		figure.bloody = mini(2 * who.stains.size(), 6)
		figure.doll.bend(Stance.STANDS)
		_shape = figure.shape_now(Stance.STANDS, [1.4, 1.3, 1.5, 1.4])
		_was = _shape.duplicate()
		_knife.visibility_layer = PixelRenderer.ART | PixelRenderer.OCCLUDER
		_knife.add_to_group("alive")
		_knife.draw.connect(_draw_knife)
		add_child(_knife)
	scale.x = _side
	var level := _game.level
	var x := Alife.x_of(who)
	position = Vector2(roundf(x), level.feet_y - roundf(level.height_at(x)) + (Corpse.NEARER.x * 0.5 if _low else 0.0))
	var wanted: PackedFloat32Array
	match phase:
		Phase.BENDS: wanted = _at_it(0.0)
		Phase.PULLS: wanted = _at_it(_pull())
		Phase.STABS: wanted = _with_knife()
		_:
			figure.doll.bend(Stance.STANDS)
			wanted = figure.shape_now(Stance.STANDS, [1.4, 1.3, 1.5, 1.4])
	var takes: float = {Phase.BENDS: BENDS, Phase.RISES: RISES}.get(phase, 0.12)
	_shape = Ragdoll.between(_was, wanted, smoothstep(0.0, takes, _for - _turned))
	figure.lay(_shape)
	_knife.visible = stabs and phase != Phase.RISES
	if _knife.visible:
		_knife.position = figure.doll.shoulder + figure._near[2].position + Vector2(0, 5).rotated(figure._near[2].rotation)
		_knife.queue_redraw()


## Where the thing is, from the near shoulder.
func _target() -> Vector2:
	if is_instance_valid(of) and of.has_it():
		_face_at = of.position + of._face_off()
	return (_face_at - position) * Vector2(_side, 1.0) - figure.doll.shoulder


func _between(one: Array, other: Array, part: float) -> Array:
	var pose := []
	for i in one.size():
		pose.append(lerpf(one[i], other[i], part))
	return pose


## Both hands on it. `part` is how far they lean back with it.
func _at_it(part: float) -> PackedFloat32Array:
	var pose := _between(KNEELS, LEANS_BACK, part) if _low else _between(GRABS, HEAVES, part)
	pose[Doll.TRUNK] += sin(_for * 37.0) * 1.2 * part
	figure.doll.bend(pose)
	var it := _target()
	return figure.shape_now(pose, figure.reach(it + Vector2(-3, 4), Vector2.ZERO) + figure.reach(it + Vector2(-1, -5), Arms.FAR_SHOULDER))


## One hand holds it down, the other one has the knife.
func _with_knife() -> PackedFloat32Array:
	var part := fposmod(_for, STAB) / STAB if _for < STAB * STABS else DOWN_AT + 0.1
	var up := smoothstep(0.0, 0.26, part) * (1.0 - smoothstep(0.42, DOWN_AT, part))
	var pose := _between(KNEELS, KNEELS_UP, up) if _low else _between(GRABS, LIFTS, up)
	figure.doll.bend(pose)
	var it := _target()
	var near := (it + Vector2(-5, -7)).lerp(Vector2(20, -28), up)
	_knife_turn = lerpf((it - near).angle(), PI * 0.1, up)
	return figure.shape_now(pose, figure.reach(near, Vector2.ZERO) + figure.reach(it + Vector2(-4, 5), Arms.FAR_SHOULDER))


## In the fist, with the blade down.
func _draw_knife() -> void:
	var way := Vector2.from_angle(_knife_turn)
	var across := way.orthogonal()
	for i in range(-3, 3):
		_knife.draw_rect(Rect2((way * i).round(), Vector2(2, 2)), HANDLE)
	for i in range(3, 16):
		var at := way * i
		_knife.draw_rect(Rect2(at.round(), Vector2.ONE), STEEL[2])
		if i < 14:
			_knife.draw_rect(Rect2((at + across).round(), Vector2.ONE), STEEL[1])
		if i < 11:
			_knife.draw_rect(Rect2((at + across * 2.0).round(), Vector2.ONE), STEEL[0] if _done == 0 else KillFigure.RED[2])
