class_name Blows
extends RefCounted
## What hit somebody in the last moment, and how hard. Whoever dies of it is thrown that way, see Tumble.

## [when in seconds of Bullets.now, push ahead or back in the room, how much of it goes up, whether it was a shotgun]
var _all := []


## By a bullet of that gun of Bullets.GUNS. Pellets of one shot count together, and fewer of them hit from afar.
func add(game: Game, x: float, from_x: float, gun: Dictionary) -> void:
	var blast: bool = gun.has("cone")
	_forget(game)
	if blast and _all and _all[-1][3]: # another pellet of the same shot
		return
	var push := Tumble.PUSH
	if blast:
		push = Tumble.BLAST * lerpf(1.0, Tumble.BLAST_LEFT, clampf(absf(x - from_x) / Tumble.BLAST_FAR, 0.0, 1.0))
	_all.append([game.bullets.now, push.x * signf(x - from_x), push.y, blast])


## All of them as Ragdoll wants it, for somebody who looks to that side.
func felt(game: Game, side: float) -> Array:
	_forget(game)
	return _all.map(func(blow: Array) -> Array: return [blow[1] * side, blow[2]])


## Of a shell from a shotgun: how much of it hit home, from Tumble.BLAST_LEFT afar to 1, below 0 when it goes to the left. Else 0.
func blast(game: Game) -> float:
	_forget(game)
	for blow: Array in _all:
		if blow[3]:
			return blow[1] / Tumble.BLAST.x
	return 0.0


func _forget(game: Game) -> void:
	while _all and game.bullets.now - _all[0][0] > Tumble.FORGOTTEN:
		_all.pop_front()
