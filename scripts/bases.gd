class_name Bases
extends RefCounted
## The place that a faction lives in, and what everybody else makes of it (`game.alife.bases`). The door of the police has a sign,
## and somebody with a gun stands behind it: whoever has read of it, was told of it or has stood in that hall leaves their
## supplies alone. Only people who starve and dare to, and robbers, go in all the same (`dares`). Whoever lives there and sees
## somebody at the drawers takes it as what it is, see `sees_thief`: from then on they are enemies, and those people shoot.

## How much nerve and how much temper somebody needs to steal from people with guns, once they starve.
const NERVE := 0.5
const TEMPER := 0.4
## So many hours pass until the same one is called a thief again.
const AGAIN := 0.5

var _seen := {}
var _game: Game


func _init(game: Game) -> void:
	_game = game


## The faction that lives in this place, or in the flat that it belongs to, or "".
func whose(path: String) -> String:
	var room := Building.home_of(Building.short(path))
	if room and room in [Police.post(), _game.alife.ascent.home()]:
		return Police.SIDE
	return "military" if _game.building.camp and _game.squad._base().get("place", "") == path else ""


func lives_there(one: Folk, path: String) -> bool:
	if one is Officer:
		return whose(path) == Police.SIDE
	return one is Civilian and one.living() != null and (one.living().is_shared() and Building.home_of(Building.short(path)) == one.living().band.home or _game.alife.custody.has(one))


## As far as they know. They have been told where the police are, or have stood before that door or in there.
func knows(one: Folk, path: String) -> bool:
	var room := Building.home_of(Building.short(path))
	if one.place == path or one.mind.been.has(Building.place(room)):
		return true
	if whose(path) == Police.SIDE:
		var told: Dictionary = one.mind.ways.get("police", {})
		if one.mind.believes("police") and told.get("room", "") in ["", room]:
			return true
		return Building.ROOMS.has(room) and one.mind.been.has(Building.place(Building.ROOMS[room][1]))
	return true # a camp with a fire and soldiers is no secret to whoever comes by


## Whether they go in there for food although it may cost them their life.
func dares(life: Living, one: Civilian) -> bool:
	if Living.WAYS[life.way].get("robs", false):
		return not life.content() and one.mind.nerve() >= NERVE
	return life._is_starving(one) and one.mind.nerve() >= NERVE and one.data.temper >= TEMPER


## What lies in there they leave alone.
func is_off_limits(life: Living, one: Folk, path: String) -> bool:
	return one is Civilian and whose(path) != "" and not lives_there(one, path) and not dares(life, one) and knows(one, path) and not _is_deserted(one, path)


## They stand in it, and none of those people are left.
func _is_deserted(one: Folk, path: String) -> bool:
	return one.place == path and whose(path) == Police.SIDE and not _game.alife.alive().any(func(other: Folk) -> bool: return other is Officer)


## Somebody takes something out of a drawer. Everybody of that place who sees it knows a thief now.
func sees_thief(one: Folk) -> void:
	var side := whose(one.place)
	if side == "" or lives_there(one, one.place) or _game.traces.now() - _seen.get(one.id_of(), -INF) < AGAIN:
		return
	var key := "thief %s %.3f" % [one.id_of(), _game.traces.now()]
	var shouted := false
	for other: Soldier in _game.alife.everybody():
		if other == one or not other.is_awake() or other.place != one.place or other.faction != side or not _game.alife.social.sees(other, one):
			continue
		other.mind.opinions.remember("looted_base", one.id_of(), "me", "", key)
		if not shouted:
			shouted = true
			_seen[one.id_of()] = _game.traces.now()
			other.say((GroupTalk.THIEF.get(side, GroupTalk.THIEF[""]) as Array).pick_random(), "", 0.0)
			_game.event_log.note("theft", "%s was caught at the supplies of the %s" % [one.called, _game.factions.of(side).short], one.place)
