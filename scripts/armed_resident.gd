class_name ArmedResident
extends Civilian
## Somebody who lives here and has a pistol: the criminal (Outlaw) and the night guard (NightGuard). They have no magazines, only
## the rounds in the gun and those loose in a pocket, and there are no more than there are. Anybody else can find one, see Civilian.wants_gun.


## All that they have for it on the first day, with what is in it.
func rounds_at_first() -> int:
	return int(data.rounds)


func set_up(game: Game, about: Dictionary) -> void:
	super(game, about)
	full.magazines = 0
	kit.magazines = 0
	kit.loose = maxi(0, rounds_at_first() - int(data.rounds))
