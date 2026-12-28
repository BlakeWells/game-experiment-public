class_name DeedsOfScreens
extends RefCounted
## Officers and the cameras of their floor. Whoever holds the post sits down in the control room every now and then and goes
## through the pictures one by one, the tripods they have set up (see WatchGear) among them, and reads the sensors. They see what a camera shows and nothing else, and what they see they say over the radio.


class WatchScreens:
	extends Deed
	const NET := "cctv_20"
	## Hours until they sit down there again, and seconds that they stay.
	const AGAIN := 1.5
	const STAYS := 75.0
	## Whoever runs the base sits there most of all. The others only do while that one is not around, and they come back later.
	const HEAD_AGAIN := 0.75
	const HEAD_WORTH := 0.62
	## How long a picture lasts for whoever learns from it, see Mind.studies.
	const STUDIES := 2.0
	## Seconds for one camera.
	const EACH := 2.2
	const SURE := 0.75

	func _init() -> void:
		words = "watches the cameras"
		lasts = 150.0

	static func room() -> String:
		return Building.place(Building.NYPD.screens.room)

	func plan(life: Living, one: Civilian) -> Dictionary:
		var game := life.game
		if not life is Duty or life.band.home != Police.post() or not Flats.exists(room()) or not life.is_due("watch_screens", HEAD_AGAIN if _is_head(life, one) else AGAIN) or not _is_head(life, one) and _head_is_there(life) or not game.building.has_power(room()):
			return {}
		if one.mind.senses.has("player"): # somebody stands there and may want something
			return {}
		return {place = room(), x = Building.NYPD.screens.at, worth = HEAD_WORTH if _is_head(life, one) else 0.4, camera = 0, at_camera = 0.0}

	func _is_head(life: Living, one: Civilian) -> bool:
		return life.game.alife.quartermaster.is_head(one)

	func _head_is_there(life: Living) -> bool:
		var head := life.game.alife.quartermaster.head()
		return head != null and head.is_fit() and head.place in [life.home_path(), room()]

	func work(life: Living, one: Civilian, job: Dictionary, delta: float) -> bool:
		if not life.game.building.has_power(room()):
			return true
		var done := busy(life, one, job, delta, "low") >= STAYS
		job.at_camera += delta
		if job.at_camera < EACH:
			return done
		job.at_camera = 0.0
		_reads_sensors(life, one)
		var all := Cctv.cameras_of(life.game, NET) + life.game.alife.watch_gear.cameras()
		if all.is_empty():
			return true
		job.camera = (job.camera + 1) % all.size()
		return looks_at(life, one, all[job.camera]) or done

	## A sensor only says that something was there. When nobody of theirs answers for it, somebody goes and looks sooner.
	func _reads_sensors(life: Living, one: Civilian) -> void:
		var gone := life.game.alife.watch_gear.misses()
		if gone:
			one.say(GearTalk.GONE_DARK.pick_random().format({where = WatchGear.where(life.game, gone.place)}), "", 0.0)
			return
		var move := life.game.alife.watch_gear.reads_sensors(one)
		if move.is_empty() or life.game.traces.now() - move.at > 1.0:
			return
		one.say(GearTalk.MOVED.pick_random().format({where = WatchGear.where(life.game, move.place)}), "", 0.0)
		for other: Band in life.game.alife.bands:
			if other.living is Duty:
				other.living.done_at.erase("walk_floor")
				if Building.short(move.place).begins_with("stairs"):
					other.living.done_at.erase("guard_stairs")

	## True when that is a reason to get up.
	func looks_at(life: Living, one: Civilian, camera: WallCamera) -> bool:
		if not Cctv.is_live(life.game, camera):
			return false
		camera.watched.emit(camera, EACH)
		var gets_up := false
		var place := camera.level().scene_file_path
		for who: Object in Cctv.seen_by(life.game, camera):
			if who is Officer:
				continue
			var x := life.game.alife.x_of(who)
			if who is Mimic and not who.looks_human() or who is Convert and who.is_open():
				_calls_out(life, one, who, place, x, camera)
				life.game.alife.watch_gear.saw_it(place, "it" if who is Mimic else "convert", x)
				if who is Mimic:
					one.mind.studies(STUDIES)
				else:
					one.mind.learn("faces", 1.0)
				gets_up = true
			elif who is Survivor:
				one.mind.senses.be_told("player", place, x, SURE)
				gets_up = gets_up or place == life.home_path() # they come to us
			elif who is Person and not who.id_of() in life.game.alife.holding.inside:
				_tracks(life, one, who, place, x)
		return gets_up

	## Residents who walk about out there. The others hear of it too, so that somebody can fetch them: see DeedsOfPolice.Collect.
	func _tracks(life: Living, one: Civilian, who: Person, place: String, x: float) -> void:
		one.mind.senses.be_told(who.id_of(), place, x, SURE)
		if who is Civilian and Custody._is_here(who) or life.game.alife.custody.has(who):
			return
		var gear := life.game.alife.watch_gear
		var is_new: bool = life.game.traces.now() - gear.people.get(who.id_of(), {at = -INF}).at > 2.0
		gear.saw_person(who, place)
		if not is_new:
			return
		one.say(GearTalk.SEES_SOMEBODY.pick_random().format({where = WatchGear.where(life.game, place)}), "", 0.0)
		for other: Folk in life.game.alife.alive():
			if other is Officer and other != one and other.is_fit() and other.is_awake():
				other.mind.senses.be_told(who.id_of(), place, x, SURE)

	## Over the radio, like everybody who sees it, see Sightings. When nobody is far enough away for that they call out.
	func _calls_out(life: Living, one: Civilian, who: Object, place: String, x: float, camera: WallCamera) -> void:
		var id := Alife.id_of(who)
		var knew: bool = one.mind.senses.since(id) < 30.0
		one.mind.senses.be_told(id, place, x, SURE)
		if knew or who is Mimic and life.game.sightings.report({by = one, what = "it", who = "", place = place, x = x, at = life.game.sightings.now()}):
			return
		one.say(PoliceTalk.ON_CAMERA.pick_random().format({where = camera.camera_name}), "", 0.0)
		for other: Folk in life.game.alife.alive():
			if other is Officer and other.is_fit() and other.place in [one.place, life.home_path()]:
				other.mind.senses.be_told(id, place, x, SURE)

	func stop(life: Living, one: Civilian, job: Dictionary) -> void:
		super(life, one, job)
		if job.get("busy", 0.0) > 0.0:
			life.did("watch_screens")

	func at_once(life: Living, _one: Civilian, _job: Dictionary) -> void:
		life.did("watch_screens")
