class_name Guests
extends RefCounted
## The people whom the soldiers have found. They sit around the fire on the roof, next to the helicopter, and fly out with
## it. They are somewhere in this building until Conner knocks at their door.

## A look and a name for each. Nobody for now: the people to be rescued are still to be written.
const WHO := []
## Where they sit, around RoofCamp.FIRE_AT.
const SPOTS := [-92.0, 96.0, -170.0, 176.0]

var all: Array[Refugee] = []
## Those who flew out.
var saved := []
var _game: Game
var _squad: Squad


func _init(game: Game, squad: Squad) -> void:
	_game = game
	_squad = squad
	for one: Array in WHO:
		var guest := Refugee.new()
		guest.setup(game, squad, one[1], one[0])
		all.append(guest)


func called(look: String) -> Refugee:
	for one in all:
		if one.look == look:
			return one
	return null


func spot_of(one: Refugee) -> float:
	return RoofCamp.FIRE_AT + SPOTS[all.find(one)]


func up_here() -> Array:
	return all.filter(func(one: Refugee) -> bool: return one.is_out() and one.place == Squad.ROOF)


## Somebody whom nobody has found yet, or null.
func one_below() -> Refugee:
	var left := all.filter(func(one: Refugee) -> bool: return not one.is_out() and not one.look in saved)
	return left.pick_random() if left else null


## They sit down at the fire.
func settle(one: Refugee) -> void:
	one.enter(Squad.ROOF, spot_of(one))
	one.facing = signf(RoofCamp.FIRE_AT - one.x)
	one.start(Soldier.Does.READS)


func arrive() -> void:
	for one in all:
		one.start(Soldier.Does.ABOARD)


## The helicopter takes all of them who are up there.
func leave() -> void:
	for one in all:
		if one.is_out() and one.place == Squad.ROOF and not one.look in saved:
			saved.append(one.look)
		one.does = Soldier.Does.ABOARD


func run(delta: float) -> void:
	for one in all:
		if one.is_out():
			one.live(delta)
			if one.place == Squad.ROOF and one != _squad.sweep.brings:
				one.have_day(delta)
		one.show_himself(delta)


func to_save() -> Dictionary:
	return {saved = saved.duplicate(), all = all.map(func(one: Refugee) -> Dictionary: return one.to_save())}


func from_save(kept: Dictionary) -> void:
	saved = kept.get("saved", []).duplicate()
	var there: Array = kept.get("all", [])
	for i in all.size():
		all[i].does = Soldier.Does.ABOARD
		if i < there.size():
			all[i].from_save(there[i])
			if all[i].is_out():
				settle(all[i])
