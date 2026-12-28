class_name SetLamp
extends PixelLight
## What a battery light lights, see SetLights. It asks its row at every moment, so it is right also where nobody is.

var kept := {}


func _init() -> void:
	needs_power = false


func of(about: Dictionary) -> void:
	kept = about
	var how: Dictionary = SetLights.ALL[about.id]
	kind = how.kind
	color = how.color
	reach = how.reach
	energy = how.energy
	long = how.get("long", 0.0)
	tilt = 1.36
	spread = 0.62


func _process(delta: float) -> void:
	pulse = 0.0 if kept.get("id", "") != SetLights.WARNER else (SetLights.SWELLS if kept.wails else SetLights.WAITING_SWELLS)
	super(delta)


func _steady_energy() -> float:
	return super() * SetLights.shines(kept) if kept else 0.0


func lights_up() -> Vector2:
	var how: Vector2 = SetLights.ALL[kept.id].sees if kept else Vector2.ZERO
	return Vector2(how.x, how.y / energy)


func reads_to() -> float:
	return SetLights.ALL[kept.id].reads if kept else 0.0
