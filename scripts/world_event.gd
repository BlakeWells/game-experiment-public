class_name WorldEvent
extends RefCounted
## Something that a faction does on some days. When it may happen is one line in Factions.EVENTS; what happens is a script
## that extends this. It is drawn for each day whether it happens, and that is saved, so loading does not draw again.

var id := ""
var faction: Faction
var on := true
var first_day := 1
var last_day := 28
## For each day, from 0 to 1.
var chance := 1.0
## Hours of the day in which it may begin.
var hours := Vector2(0.0, 24.0)
## At exactly this hour, or as soon after it as it can. Below 0 the hour is drawn too.
var at_hour := -1.0
var is_running := false
var _drawn_on := 0
var _comes := false
var _comes_at := 0.0
var _game: Game


func setup(game: Game, data: Dictionary, of: Faction) -> void:
	_game = game
	faction = of
	id = data.id
	on = data.get("on", true)
	first_day = data.get("first_day", 1)
	last_day = data.get("last_day", 28)
	chance = data.get("chance", 1.0)
	hours = data.get("hours", hours)
	at_hour = data.get("at_hour", -1.0)


## Called several times a second.
func update(delta: float) -> void:
	var clock := _game.clock
	if is_running:
		if not on or clock.day > last_day or not _run(delta):
			stop()
		return
	if not on or clock.day < first_day or clock.day > last_day:
		return
	if _drawn_on != clock.day:
		_drawn_on = clock.day
		_comes = randf() < chance * _likely()
		_comes_at = randf_range(hours.x, lerpf(hours.x, hours.y, 0.8)) if hours.y - hours.x < 24.0 else 0.0 # at any time means as soon as it can
		if at_hour >= 0.0:
			_comes_at = at_hour
	if _comes and clock.hour >= _comes_at and clock.hour < hours.y and _can_begin():
		start()


func start() -> void:
	is_running = true
	_begin()


func stop() -> void:
	if is_running:
		is_running = false
		_comes = false
		_end()


# Override these.

## More or less likely than its line says, by what has happened so far.
func _likely() -> float:
	return 1.0


## Whether everything it needs is there right now.
func _can_begin() -> bool:
	return true


func _begin() -> void:
	pass


## False when it is over.
func _run(_delta: float) -> bool:
	return true


func _end() -> void:
	pass


func to_save() -> Dictionary:
	return {running = is_running, drawn_on = _drawn_on, comes = _comes, comes_at = _comes_at}


func from_save(kept: Dictionary) -> void:
	_drawn_on = kept.get("drawn_on", 0)
	_comes = kept.get("comes", false) or kept.get("running", false) # it begins again where it can
	_comes_at = kept.get("comes_at", 0.0)
