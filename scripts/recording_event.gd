class_name RecordingEvent
extends WorldEvent
## The recorded message of the Navy (Evacuation.INTERCOM) comes out of every intercom that works, at the same hours every day from the
## first one on. Residents who are awake beside one take it in, a little more each time. The Mimic hears voices in there as well.

const HOURS := [9.0, 15.0, 20.5]
## How much of it somebody believes after having heard it once. After three times they go by it.
const TELLS := 0.25
## Whoever is there within so many hours hears it, for the survivor.
const LATE := 0.1

var _last := -1.0


func update(_delta: float) -> void:
	var now := _game.traces.now()
	if _last < 0.0 or not on:
		_last = now
		return
	var from := _last
	_last = now
	var began := now - _game.clock.hour
	for day in range(int(floorf((from - began) / 24.0)), 1):
		for hour: float in HOURS:
			var at := began + day * 24.0 + hour
			if at > from and at <= now and _game.clock.day + day <= Evacuation.LAST_DAY:
				plays(now - at < LATE)


## `now`: not in hours that went by at once, so whoever stands beside one hears it.
func plays(now := true) -> void:
	var rooms := _game.room_calls
	var rings := {}
	for one: Folk in _game.alife.alive():
		if not one is Civilian or one is Officer or not one.is_awake():
			continue
		var room := RoomCalls.room_of(one.place)
		if not rings.has(room):
			rings[room] = room in RoomCalls.rooms() and rooms.can_ring(Building.place(room))
		if rings[room]:
			for what: String in ["evacuation", "flare"]:
				one.mind.hears_of(what, TELLS, "told")
	if not now:
		return
	var here := RoomCalls.room_of(_game.mimic.place)
	if here in RoomCalls.rooms() and rooms.can_ring(Building.place(here)):
		_game.mimic.calls.hears_line(_game.mimic.place, _game.mimic.x)
	var intercom := VoiceCall.near(_game)
	if intercom:
		intercom.speak(_game, Evacuation.INTERCOM)


func to_save() -> Dictionary:
	return {last = _last}


func from_save(kept: Dictionary) -> void:
	_last = kept.get("last", -1.0)
