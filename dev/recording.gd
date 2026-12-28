extends "res://dev/civilians.gd"
## Development only: the recorded message on the intercoms, see RecordingEvent.


func _checks() -> Array:
	return ["plays", "unseen"]


func _plays() -> void:
	var event: RecordingEvent = game.factions.event("recording")
	game.building.live[25] = true
	game.level.set_power(true)
	var at := VoiceCall.near(game)
	if at == null:
		for node in game.level.get_children():
			if node is Intercom:
				node.broken = false
				at = node
	var one := one_who("settles", "apt_2403", 900.0)
	one.mind.ways.clear()
	game.clock.hour = 8.9
	event._last = game.traces.now()
	event.update(0.25)
	game.clock.advance(0.12)
	event.update(0.25)
	print("      %s, can speak %s" % [one.mind.ways.keys(), VoiceCall.near(game) != null])
	check("nobody beside a dead intercom hears it", one.mind.ways.is_empty() == not game.room_calls.can_ring(one.place))


func _unseen() -> void:
	var event: RecordingEvent = game.factions.event("recording")
	game.building.live[24] = true
	var one := one_who("settles", "apt_2403", 900.0)
	one.mind.ways.clear()
	for node in game.place_called(one.place).get_children():
		if node is Intercom:
			node.broken = false
			node.volume = 2
	print("      rings %s" % game.room_calls.can_ring(one.place))
	event._last = game.traces.now()
	game.clock.hour = 8.0
	event._last = game.traces.now()
	game.clock.advance(4.0)
	event.update(0.25)
	check("once is not enough to believe it", one.mind.ways.has("flare") and not one.mind.believes("flare"))
	game.clock.advance(24.0)
	event.update(0.25)
	check("a day later they do", one.mind.believes("flare") and one.mind.believes("evacuation"))
	game.clock.day = 40
	event._last = game.traces.now()
	one.mind.ways.clear()
	game.clock.advance(20.0)
	event.update(0.25)
	check("nobody sends after the last day", one.mind.ways.is_empty())
