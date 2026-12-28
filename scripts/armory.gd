class_name Armory
extends RefCounted
## What the officers have left to shoot with (`game.alife.armory`): it lies in the gun safe of their checkpoint, counted in single
## rounds. Nobody finds more of it anywhere, so every shot is one less. Officers fill up when they are at home, see KitUp.

const STOCK := {"shotgun": 60, "p12": 100}
## How many times each of them can fill the gun again out of what they carry.
const SPARE := {"shotgun": 1, "p12": 1}
## Below so many rounds for the pistols they give none away.
const KEEPS_BACK := 12

var left: Dictionary = STOCK.duplicate()


## The guns that somebody carries, the one in hand first: [{gun, rounds, magazines, loose}]. What is in hand is a copy.
static func guns_of(one: Officer) -> Array:
	return ([{gun = one.data.gun, rounds = one.kit.rounds, magazines = one.kit.magazines, loose = one.kit.get("loose", 0)}] if one.has_gun() else []) + ([one.side] if one.side else [])


static func _lack(gun: Dictionary) -> int:
	var holds: int = Folk.GUNS[gun.gun].holds
	return holds - gun.rounds + holds * (SPARE.get(gun.gun, 1) - gun.magazines) - gun.loose


## Whether there is something for one of the guns that is no longer full. A few rounds are not worth the way.
func has_for(one: Officer) -> bool:
	return guns_of(one).any(func(gun: Dictionary) -> bool: return left.get(gun.gun, 0) > 0 and _lack(gun) * 3 >= Folk.GUNS[gun.gun].holds)


func fill(one: Officer) -> void:
	for gun: Dictionary in guns_of(one):
		_put_into(one, gun, _take(gun.gun, _lack(gun)))
	one.takes_better_gun()


## For good: everything that is left is shared out among them.
func share_out(all: Array) -> void:
	for one: Officer in all:
		fill(one)
	for kind: String in left:
		var takers := all.filter(func(one: Officer) -> bool: return guns_of(one).any(func(gun: Dictionary) -> bool: return gun.gun == kind))
		var at := 0
		while takers and left[kind] > 0:
			var one: Officer = takers[at % takers.size()]
			for gun: Dictionary in guns_of(one):
				if gun.gun == kind:
					_put_into(one, gun, _take(kind, Folk.GUNS[kind].holds))
			at += 1


## For the night guard: what they can spare for his pistol, as an item, or "".
func spares(many: int) -> String:
	var got := _take("p12", mini(many, left.get("p12", 0) - KEEPS_BACK))
	return "%s:%d" % [Folk.GUNS.p12.rounds, got] if got > 0 else ""


func _take(kind: String, many: int) -> int:
	var got := clampi(many, 0, left.get(kind, 0))
	left[kind] = left.get(kind, 0) - got
	return got


## First into the gun, then into pockets: whole boxes or magazines, and what is over loose.
func _put_into(one: Officer, gun: Dictionary, many: int) -> void:
	var holds: int = Folk.GUNS[gun.gun].holds
	var into := mini(many, holds - gun.rounds)
	gun.rounds += into
	gun.loose += many - into
	while gun.loose >= holds:
		gun.loose -= holds
		gun.magazines += 1
	if one.has_gun() and gun.gun == one.data.gun:
		one.kit.rounds = gun.rounds
		one.kit.magazines = gun.magazines
		one.kit.loose = gun.loose


func to_save() -> Dictionary:
	return left.duplicate()


func from_save(kept: Dictionary) -> void:
	left = kept.duplicate() if kept else STOCK.duplicate()
