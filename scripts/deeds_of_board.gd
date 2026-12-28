class_name DeedsOfBoard
extends RefCounted
## Writing to the neighbours on a computer, see Board.


## Whoever has something to tell sits down at a computer that works: at home, or in an empty flat where they have been. A
## password only stops those who do not live there. A laptop lives on its battery when there is no power.
class Write:
	extends Deed
	const TAKES := 9.0
	## Hours between two times, when it is urgent, and just to read what is new.
	const AGAIN := 2.0
	const AT_ONCE := 0.3
	const READS := 5.0
	## What such a visit takes out of the battery.
	const DRAINS := 0.08

	func _init() -> void:
		words = "writes on the message board"
		goes_out = false # see plan
		lasts = 60.0

	func plan(life: Living, one: Civilian) -> Dictionary:
		var board := life.game.board
		if not board.is_online():
			return {}
		var is_urgent := board.is_urgent(one)
		var has_news := is_urgent or not board.to_tell(one).is_empty() or board.is_new_here(one)
		if not life.is_due("board", AT_ONCE if is_urgent else AGAIN if has_news else READS) or not has_news and board.unread(one.id_of()).is_empty():
			return {}
		var best := {}
		for place: String in _places(life, one):
			var is_home := life.is_mine(Building.home_of(Building.short(place)))
			for node: Node in life.game.place_called(place).get_children():
				if not works(life.game, node, place, is_home):
					continue
				var far := distance(life, one, place, node.position.x) - (100000.0 if is_home else 0.0)
				if best.is_empty() or far < best.far:
					best = {place = place, x = node.position.x, worth = 0.9 if is_urgent else 0.6 if has_news else 0.4, what = str(node.name), far = far}
		best.erase("far")
		return best

	## Home, and unless they are afraid the empty flats they know.
	func _places(life: Living, one: Civilian) -> Array:
		var is_afraid := life.is_afraid()
		return one.mind.been.keys().filter(func(place: String) -> bool:
			var room := Building.home_of(Building.short(place))
			if not Building.is_apartment(room) or not life.game.is_loaded(place):
				return false
			return life.is_mine(room) or not is_afraid and not Civilians.stays_empty(room) and not life.band.lived_in(place) and not life.game.is_locked(room))

	static func works(game: Game, node: Node, place: String, is_home: bool) -> bool:
		if node is ComputerDesk:
			return is_home and game.building.has_power(place)
		if not node is Laptop or node.password and not is_home:
			return false
		return game.building.has_power(place) and node.plugged or not node.needs_power and node.battery > DRAINS

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not life.game.board.is_online():
			return true
		one.say(["There's wifi. There is actually wifi.", "Come on. Load. Load.", "Somebody has to know about this."].pick_random(), "board", 20.0)
		if busy(life, one, job, delta, "search", "soft", 1.3, 0.12) < TAKES:
			return false
		at_once(life, one, job)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.did("board")
		var on := life.game.place_called(job.place).get_node_or_null(job.what)
		if on == null or not works(life.game, on, job.place, life.is_mine(Building.home_of(Building.short(job.place)))):
			return
		if on is Laptop and not on.needs_power and not life.game.building.has_power(job.place):
			on.battery = maxf(0.0, on.battery - DRAINS)
			on.glow.switched_on = on.battery > 0.0
		life.game.board.visit(one)
