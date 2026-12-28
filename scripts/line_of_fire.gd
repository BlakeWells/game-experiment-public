class_name LineOfFire
extends RefCounted
## Who a bullet goes past, `game.bullets.line`. Nobody hits somebody of their own side, however far away and whoever stands
## where: officers and soldiers, partners, groups that stand together. That ends as soon as one of the two is the other's enemy.
## And a shot at the Mimic, or at a convert with an open face, is only for that: it goes past everybody in between.
##
## A convert with a shut face is whoever it plays here as well. A shot must never tell what somebody is.

## So near to the outside of a body the mouse is still on it.
const ON_IT := 12.0
## The same for the lock of a gate.
const ON_LOCK := 7.0
## The corners around whoever would be hit: how long they are, how far outside, and how strong.
const CORNER := 5.0
const AROUND := 4.0
## The pictures of people stand a little further back on the floor than what bullets take for their feet.
const STANDS_HIGHER := 8.0
const MARK := Color("d8d4c8", 0.55)
const MARK_EDGE := Color(0.03, 0.035, 0.045, 0.45)

var _game: Game


func _init(game: Game) -> void:
	_game = game


func goes_past(bullet: Dictionary, who: Object) -> bool:
	var meant: Object = bullet.get("meant")
	if who == meant:
		return false
	if meant and is_monster(meant, bullet.by):
		return not is_monster(who, bullet.by)
	return is_on_side(bullet.by, who)


## What everybody can see is one, and what `by` knows to be one.
func is_monster(one: Object, by: Object = null) -> bool:
	if one is Parasite or one is Cocoon:
		return true
	if one is Mimic:
		return not one.looks_human()
	if one is Convert:
		return one.is_open() or one.unmasked or (one.memory.get("known", false) if by is Survivor else by is Person and by.mind != null and by.mind.knows_face(one.id_of()))
	return false


# --- sides ---------------------------------------------------------------------------------------------------------------

func is_on_side(one: Object, other: Object) -> bool:
	if one is Survivor:
		return _is_with_me(other)
	if not one is Person or other is Mimic or is_monster(other, one):
		return false
	var alife := _game.alife
	if other is Survivor:
		if one is Officer and one.trusts_colleague():
			return true
		if one is Convert or alife.is_hostile(one, other) or _is_of_team(one) and _game.squad.outlaw != "":
			return false
		return one is Folk and alife.partners.has(one) or alife.feels(one, other) >= Faction.FRIENDLY
	if not other is Person or alife.is_hostile(one, other) or not other is Convert and alife.is_hostile(other, one):
		return false
	var mine := Factions.side_of(one)
	var side := _side_shown(other)
	if mine == side and mine != "survivors" or one is Folk and other is Folk and alife.band_of(one) == alife.band_of(other):
		return true
	return alife.feels(one, other) >= Faction.FRIENDLY or mine != side and maxf(_game.factions.feels(mine, side), _game.factions.feels(side, mine)) >= Faction.FRIENDLY


## Whoever I cannot hit: other officers when I am one, the team when I am an officer or a soldier, and whoever goes with me.
func _is_with_me(other: Object) -> bool:
	if not other is Person or is_monster(other, _game.survivor):
		return false
	if other is Officer and other.trusts_colleague():
		return true
	if _is_of_team(other):
		return _game.squad.outlaw == "" and (Careers.chosen == "police" or Careers.is_military() or _game.looks_like_soldier())
	return other is Folk and _game.alife.partners.has(other) and not _game.alife.is_hostile(other, _game.survivor)


## One of the soldiers, or what walks around as one.
static func _is_of_team(one: Object) -> bool:
	return one is Soldier and not one is Folk or one is TurnedSoldier


static func _side_shown(one: Object) -> String:
	if one is Convert:
		return "military" if one is TurnedSoldier else "survivors"
	return Factions.side_of(one)


# --- my own aim ------------------------------------------------------------------------------------------------------------

## The monster that I aim at, through whoever stands in front of it, or the gate whose lock the mouse is on, or null. Only one that I can see. Whoever attacks me and has
## the mouse on them is meant themselves.
func aimed_at() -> Object:
	if not _game.pistol.is_aiming():
		return null
	var from := _game.pistol.muzzle()
	var place := _game.level.scene_file_path
	var here := _game.bullets.who_is_in(place)
	for one: Object in here:
		if is_monster(one, _game.survivor) and _makes_out(one):
			var body := _game.bullets.body_of(one)
			var gap := absf(body.get_center().x - from.x)
			var ways := [tan(_game.pistol.angle)]
			if _is_mouse_on(body):
				ways.append((body.end.y - body.size.y * Bullets.AIMS_AT - from.y) / maxf(1.0, gap))
			for way: float in ways:
				var hit: Variant = _game.bullets.first_in_line(_game.survivor, place, from, Vector2(_game.pistol.aims_to, way), one)
				if hit is Object and hit == one: # it can be a wall as well
					return null if here.any(_is_meant_himself) else one
	return _lock_aimed_at(place, from)


func _lock_aimed_at(place: String, from: Vector2) -> Gate:
	for one in _game.level.get_children():
		var gate := one as Gate
		if gate == null or not gate.can_be_shot() or gate != _game.pistol.opens and not gate.lock_box().grow(ON_LOCK).has_point(_game.aim):
			continue
		var hit: Variant = _game.bullets.first_in_line(_game.survivor, place, from, Vector2(_game.pistol.aims_to, tan(_game.pistol.angle)), gate)
		if hit is Object and hit == gate: # nobody and no door before it
			return gate
	return null


## Who a shot would hit now, or the gate whose lock it would hit. Null: nobody, somebody I cannot make out, or another thing.
func would_hit() -> Object:
	if not _game.pistol.is_aiming():
		return null
	var meant := aimed_at()
	if meant:
		return meant
	var hit: Variant = _game.bullets.first_in_line(_game.survivor, _game.level.scene_file_path, _game.pistol.muzzle(), Vector2(_game.pistol.aims_to, tan(_game.pistol.angle)))
	return hit if (hit is Person or hit is Mimic or hit is Parasite) and _makes_out(hit) else null


func _is_meant_himself(one: Object) -> bool:
	if not one is Person or one is Convert or not _is_mouse_on(_game.bullets.body_of(one)):
		return false
	return _game.squad.outlaw != "" if _is_of_team(one) else _game.alife.is_hostile(one, _game.survivor)


func _is_mouse_on(body: Rect2) -> bool:
	return body.grow(ON_IT).has_point(_game.aim)


func _makes_out(one: Object) -> bool:
	return _game.findings._makes_out(Alife.x_of(one))


## Four faint corners around whoever would be hit, or the lock of a gate, on the screen, where no lamp changes them. The same for everybody.
func draw_mark(on: CanvasItem, zoom: float) -> void:
	var one := would_hit()
	if one == null:
		return
	var body := Rect2()
	if one is Gate:
		body = one.lock_box().grow(AROUND)
	else:
		body = _game.bullets.body_of(one).grow_individual(AROUND, AROUND, AROUND, 0.0)
		body.position.y -= STANDS_HIGHER
	var from: Vector2 = (_game.screen.to_screen(body.position) / zoom).floor()
	var to: Vector2 = (_game.screen.to_screen(body.end) / zoom).floor()
	for x: float in [from.x, to.x]:
		for y: float in [from.y, to.y]:
			var flat := Rect2(x if x == from.x else x - CORNER + 1.0, y, CORNER, 1.0)
			var tall := Rect2(x, y + 1.0 if y == from.y else y - CORNER + 1.0, 1.0, CORNER - 1.0)
			for part: Rect2 in [flat, tall]:
				on.draw_rect(Rect2(part.position + Vector2.ONE, part.size), MARK_EDGE)
			for part: Rect2 in [flat, tall]:
				on.draw_rect(part, MARK)
