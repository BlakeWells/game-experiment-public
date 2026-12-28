class_name DeedsOfImportant
extends RefCounted
## What the police do for the one family that they were told to look after, see Important.


## At the intercom of their base: is the family alive? Again after some hours when nobody picks up.
class AskThem:
	extends Deed
	const PICKS_UP := 0.8

	func _init() -> void:
		words = "calls the Vance apartment over the intercom"
		lasts = 110.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		if not life is Duty or not one is Officer or life.home_path() == "" or life.game.alife.ascent.has_joined or one.mind.sure_of(Mind.IT) > 0.3 or not life.game.alife.important.may_call(Important.POLICE):
			return {}
		var intercom := RoomCalls.intercom_in(life.game.place_called(life.home_path()))
		if intercom == null or not intercom.can_speak(life.game):
			return {}
		return {place = life.home_path(), x = intercom.position.x - 22.0, worth = 1.05 if (life as Duty).way == "guards" else 0.94} # whoever stays at the base has the time for it

	func work(life: Living, one: Civilian, job: Dictionary, _delta: float) -> bool:
		if one.does != Soldier.Does.LISTENS:
			one.start(Soldier.Does.LISTENS)
			one.facing = 1.0
		if not job.has("called"):
			job.called = true
			life.game.alife.important.calls(Important.POLICE, one)
			return false
		return not life.game.alife.important.is_on_line(one)

	## The hours went by at once: somebody who is at home and awake may have picked up.
	func at_once(life: Living, _one: Civilian, _job: Dictionary) -> void:
		var important := life.game.alife.important
		var about: Dictionary = important.sides[Important.POLICE]
		about.calls += 1
		about.next_at = life.now() + Important.CALLS_AGAIN[mini(about.calls, Important.CALLS_AGAIN.size() - 1)]
		about.state = Important.State.SILENT
		if not life.game.room_calls.can_ring(Important.path()):
			return
		for who: Folk in important.family():
			if RoomCalls.room_of(who.place) == Important.ROOM and who.is_awake() and who.is_fit() and randf() < PICKS_UP:
				important._hears_who_is_missing(who)
				important._is_to_come(Important.POLICE, false)
				return


## Up to their door, two of them, and back down with all who come along (DeedsOfPolice.BringIn).
class CheckOnThem:
	extends DeedsOfPolice.Knock
	const WORTH := 0.985
	## They have promised to come at once: before lamps and doors, not before food and the generator.
	const URGENT := 1.6
	## Once they are out of their base for it, nothing on the way there is more important.
	const UNDER_WAY := 2.0

	func _init() -> void:
		super()
		words = "goes to the Vance apartment to check on the family"
		speed = Person.HURRIES
		lasts = 400.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var important := life.game.alife.important
		var about: Dictionary = important.sides[Important.POLICE]
		if not life is Duty or not one is Officer or not about.comes or life.now() < about.goes_at or life.game.alife.ascent.has_begun() or life.game.alife.ascent.has_joined or (life as Duty).is_cut_off() or life._is_starving(one):
			return {}
		if (life as Duty).way == "guards" and (life as Duty)._all_of_them().size() > 1: # somebody stays at the post
			return {}
		if not about.urgent and not important._is_day():
			return {}
		var x := Important.door_x() - Deed.ARM
		if not life.band._can_reach(Important.hall(), x):
			return {}
		var is_near := life.game.building.floor_of(one.place) in [21, 22]
		return {place = Important.hall(), x = x, worth = UNDER_WAY if is_near else URGENT if about.urgent else WORTH, room = Important.ROOM}

	func _ask_who_lives_there(life: Living, one: Civilian, _job: Dictionary) -> void:
		life.game.alife.important.answers_police(one as Officer)

	func help(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		guards(life, one, job.x, life.band.leader() as Civilian, delta)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		life.game.alife.important.answers_police(one as Officer)
