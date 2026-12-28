class_name MyBreach
extends RefCounted
## The survivor shoots a front door open with the shotgun (`game.breach`), see DoorBreach for the door and BreachLook for how it
## looks. They walk to their spot beside the lock, and stop when they are seized, or when I walk off before the kick.

const WORDS := "Breach the door"
const LOUD := Pistol.LOUD

var _game: Game
var _room := ""
var _spot := []
var _gun: Item


func _init(game: Game) -> void:
	_game = game


## The room whose door this is, if its lock can be shot out from here, or "".
func room_of(door: RoomDoor) -> String:
	var room := door.front_of(_game)
	return room if room and DoorBreach.hall_of(room) == _game.level.scene_file_path and DoorBreach.trouble(_game, room) == "" else ""


## With the shotgun in the hands and enough in it, that is what R does at a locked door.
func is_ready_for(door: RoomDoor) -> bool:
	var gun := _game.pistol.gun()
	return gun != null and gun.id == "shotgun" and _game.pistol.is_ready() and room_of(door) != "" and gun.rounds >= DoorBreach.shells(room_of(door))


## For the list of a door: [words, what comes with it], or [].
func row_for(door: RoomDoor) -> Array:
	var room := room_of(door)
	var gun := _shotgun()
	if room == "" or gun == null:
		return []
	var needs := DoorBreach.shells(room)
	return [WORDS, "%d shells, very loud, for good" % needs if gun.rounds >= needs else "needs %d shells in the shotgun" % needs]


func _shotgun() -> Item:
	var all := _game.inventory.carried().filter(func(item: Item) -> bool: return item.id == "shotgun")
	all.sort_custom(func(one: Item, other: Item) -> bool: return one.rounds > other.rounds)
	return all[0] if all else null


func start(door: RoomDoor) -> void:
	var room := room_of(door)
	var gun := _shotgun()
	var survivor := _game.survivor
	if room == "" or gun == null or is_going_on() or not survivor.is_free():
		return
	if gun.rounds < DoorBreach.shells(room):
		_game.say("I need %d shells in the shotgun for that lock." % DoorBreach.shells(room))
		return
	if _game.pistol.gun() != gun:
		_game.throwing.ready_up(gun)
	_game.tried[room] = true
	_room = room
	_gun = gun
	_spot = DoorBreach.stand(_game, room)
	var far := absf(_spot[0] - survivor.world_x)
	survivor.facing = signf(_spot[0] - survivor.world_x) if far > 3.0 else survivor.facing
	survivor.act([{clip = "walk", time = 0.05 + far / 110.0, x = _spot[0], rounds = 0.1 + far / 90.0},
		{clip = "idle", time = BreachLook.lasts(DoorBreach.shells(room)) + 0.5, turns = _spot[1], breaches = true}])


func is_going_on() -> bool:
	return _room != ""


func update(delta: float) -> void:
	if _room == "":
		return
	var survivor := _game.survivor
	var breach := survivor.breaching
	if not survivor.will_breach() or _game.is_seized() or survivor.direction != 0.0 and (breach == null or breach.time < BreachLook.kicks_at(breach.shots)):
		_stop()
		return
	if breach == null:
		if not survivor.is_breaching():
			return
		breach = DoorBreach.new(_game, _room, _spot[1])
		survivor.breaching = breach
	match breach.live(delta):
		"shot":
			_gun.rounds -= 1
			_game.sounds.play("shotgun_shot", _game, survivor.world_x, 0.95)
			_game.show_sound(survivor.position, LOUD)
			_game.be_heard(survivor.position, LOUD, true)
			_game.alife.noise(breach.place, survivor.world_x, Alife.SHOT_LOUD, survivor, true)
		"pump":
			_game.sounds.play("shotgun_pump", _game, survivor.world_x, 0.8)
		"open":
			_game.sounds.play("door_breaks", _game, survivor.world_x, 0.8)
			_game.be_heard(survivor.position, Kick.NOISE)
			_game.alarms.forced(_room)
	if breach.is_over():
		survivor.world_x = breach.ends_at(survivor.world_x)
		_stop()
		_game.say("It's open. Everyone heard that.")


func _stop() -> void:
	_room = ""
	if _game.survivor.breaching:
		_game.survivor.breaching.drop()
		_game.survivor.breaching = null
	if _game.survivor.will_breach() and not _game.is_seized():
		_game.survivor.let_go()
