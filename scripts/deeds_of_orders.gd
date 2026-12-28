class_name DeedsOfOrders
extends RefCounted
## What somebody does because the survivor told them to, see Orders. Nobody plans these: Orders puts them into the job.


## Through one room, drawer after drawer, only for what was asked for.
class Find:
	extends DeedsOfFood.Search

	func _init() -> void:
		super()
		words = "looks for something for the player"
		tires = false

	func plan(_life: Living, _one: Civilian) -> Dictionary:
		return {}

	func _has_enough(life: Living, one: Civilian) -> bool:
		return life.game.alife.orders.has_enough(one)

	func _picks(life: Living, one: Civilian, item: Item) -> bool:
		return life.game.alife.orders.wants_thing(one, item.id)

	## Orders counts it, so nothing here ends the search too early.
	func _counts(life: Living, one: Civilian, id: String) -> int:
		life.game.alife.orders.order_of(one).found.append(id)
		return 0


## Whatever keeps the generator of the floor from running, see DeedsOfPolice.StartEngine.
class RunEngine:
	extends DeedsOfPolice.StartEngine

	func _init() -> void:
		super()
		speed = Person.WALKS

	func plan(_life: Living, _one: Civilian) -> Dictionary:
		return {}

	func _number(life: Living, one: Civilian) -> int:
		return life.game.building.floor_of(life.game.alife.orders.order_of(one).place)

	func _learns(life: Living, one: Civilian, what: String) -> void:
		life.game.alife.orders.knows_engine(one, what)
		if life is Duty and (life as Duty).post_floor() == _number(life, one):
			super(life, one, what)


## The door of the room where they were told to.
class BoardThis:
	extends DeedsOfHome.BoardUp

	func plan(_life: Living, _one: Civilian) -> Dictionary:
		return {}

	func _room(_life: Living, job: Dictionary) -> String:
		return Building.home_of(Building.short(job.place))


## Back to where they were sent off.
class Back:
	extends Deed

	func _init() -> void:
		words = "comes back to the player"
		speed = Person.HURRIES


## Somebody in handcuffs goes into a cell, see Arrests.
class ToCell:
	extends DeedsOfPolice.BringIn

	func _init() -> void:
		super()
		words = "brings somebody to a cell for the detective"

	func plan(_life: Living, _one: Civilian) -> Dictionary:
		return {}


## Whether the lamps burn in a hall, or whether a door is locked: they only have to stand there.
class Look:
	extends Deed

	func _init() -> void:
		words = "looks why it is dark"


## At the end of a hall they stop for a moment, listen and look back.
class Patrol:
	extends Deed
	const STOPS := 6.0

	func _init() -> void:
		words = "patrols"

	func work(_life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("busy"):
			one.start(Soldier.Does.LISTENS)
			one.facing = -one.facing
		job.busy = job.get("busy", 0.0) + delta
		return job.busy > STOPS


## The switch on the wall of the room where they were told to.
class Switch:
	extends DeedsOfLight.SeeToLight

	func _init() -> void:
		super()
		words = "switches the light on"

	func plan(_life: Living, _one: Civilian) -> Dictionary:
		return {}

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		for node: Node in life.game.place_called(job.place).get_children():
			if node is LightSwitch and node.on_wall and node.lights and absf(node.position.x - job.x) < 1.0:
				node.turn(true)
				life.game.sounds.play_from(job.place, "switch", life.game, job.x)
		life.game.alife.orders.order_of(one).fixed = true


## A violet light, exactly where they were told to. There it stays until the survivor wants it elsewhere.
class PlaceLight:
	extends DeedsOfLamps.SetUpLights

	func plan(_life: Living, _one: Civilian) -> Dictionary:
		return {}

	func _here(life: Living, job: Dictionary) -> UvLamps.Light:
		return life.game.uv_lamps.near(job.place, job.x + Deed.ARM / 2.0)

	func _stands(life: Living, one: Civilian) -> void:
		life.did("move_uv")
		var order := life.game.alife.orders.order_of(one)
		life.game.uv_lamps.near(order.place, order.x).pinned = true
		order.fixed = true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var uv := life.game.uv_lamps
		if job.does == "fetches":
			_hands_on(life, one, job)
			return
		var light := _here(life, job)
		if light == null and one.loses(UvLamps.ITEM):
			light = uv.put(job.place, job.x + Deed.ARM / 2.0)
		if light and uv.go_on(light, UvLamps.TAKES):
			_stands(life, one)


## At one end of a hall: they stand still and take it in.
class Scout:
	extends Patrol
	const SECONDS := 3.0

	func _init() -> void:
		words = "scouts for the player"

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("busy"):
			one.start(Soldier.Does.LISTENS)
			one.facing = 1.0 if job.x < life.game.building.width(job.place) / 2.0 else -1.0
			life.game.alife.orders.has_scouted(one, Building.short(job.place))
		job.busy = job.get("busy", 0.0) + delta
		return job.busy > SECONDS

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		life.game.alife.orders.has_scouted(one, Building.short(job.place))


## In a room, with the gun up: somebody could be in here.
class Sweeps:
	extends Deed
	const SECONDS := 2.2

	func _init() -> void:
		words = "looks for hostiles for the player"
		dares = true

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not job.has("busy"):
			one.start(Soldier.Does.AIMS if one.has_gun() else Soldier.Does.LISTENS)
			life.game.alife.orders.has_swept(one)
		var turned: bool = job.get("busy", 0.0) > SECONDS / 2.0
		job.busy = job.get("busy", 0.0) + delta
		if not turned and job.busy > SECONDS / 2.0:
			one.facing = -one.facing
		if job.busy < SECONDS:
			return false
		one.start(Soldier.Does.STANDS)
		return true

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		life.game.alife.orders.has_swept(one)


## Beside a door that somebody else is shooting open.
class StandsBy:
	extends Deed
	const PATIENCE := 45.0

	func _init() -> void:
		words = "waits beside a door"

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		one.facing = signf(Building.ROOMS[job.room][2] - one.x)
		job.busy = job.get("busy", 0.0) + delta
		return not life.game.is_locked(job.room) or job.busy > PATIENCE or not life.game.alife.orders.still_opens(one)


## A body goes into a bag and out of the way.
class TakeAway:
	extends DeedsOfDead.Bag

	func _init() -> void:
		super()
		words = "takes a body away for the player"
		tires = false

	func plan(_life: Living, _one: Civilian) -> Dictionary:
		return {}


## Everything out of one drawer, one heap or the pockets of one body.
class TakeThings:
	extends Deed
	const TAKES := 4.0

	func _init() -> void:
		words = "takes something for the player"

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		var from := life.game.alife.orders.thing_of(life.game.alife.orders.order_of(one))
		if from and busy(life, one, job, delta, "low" if from is Corpse or from.on_floor or from.position.y > 280.0 else "search", "soft", 1.6, DeedsOfFood.Search.RUMMAGES) < TAKES:
			return false
		at_once(life, one, job)
		one.pose = ""
		one.start(Soldier.Does.STANDS)
		return true

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		var order := life.game.alife.orders.order_of(one)
		var from := life.game.alife.orders.thing_of(order)
		order.took = true
		if from == null:
			return
		from._fill()
		for i in from.items.size():
			var item: Item = from.items[i]
			if item and order.found.size() < Orders.CARRIES and not item.inside.any(func(other: Item) -> bool: return other != null): # a full bag stays there
				one.gets(item.code())
				order.found.append(item.code())
				from.items[i] = null
		from.set_meta("searched_by", one.id_of())
		life.has_searched("%s %s" % [Building.short(job.place), from.name])
		life.game.traces.add(job.place, from.position.x, "touch", 1.0, 0.0, one.id_of())
		from.changed()


## Into the storage of the police with it, or on the floor of my apartment.
class PutBy:
	extends Deed

	func _init() -> void:
		words = "puts something away for the player"

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if busy(life, one, job, delta, "search", "soft", 1.5, 0.25) < 3.0:
			return false
		at_once(life, one, job)
		one.pose = ""
		return true

	func at_once(life: Living, one: Civilian, _job: Dictionary) -> void:
		life.game.alife.orders.puts_by(one)


## At one door. They listen, and tell me what they heard.
class KnockThere:
	extends DeedsOfPolice.Knock

	func plan(_life: Living, _one: Civilian) -> Dictionary:
		return {}

	func _ask_who_lives_there(life: Living, one: Civilian, job: Dictionary) -> void:
		var path := Building.place(job.room)
		life.game.alife.orders.order_of(one).answered = (life.game.alife.everybody() + life.game.converts.alive()).any(func(other: Person) -> bool: return other.place == path and other.is_out() and (other is Convert or other.is_awake()))

	func at_once(life: Living, one: Civilian, job: Dictionary) -> void:
		_ask_who_lives_there(life, one, job)
		super(life, one, job)
