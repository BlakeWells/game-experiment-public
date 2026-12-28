class_name NightGuard
extends ArmedResident
## The night guard of the building, one of the residents of floor 20 in every game that was dealt: always alive, in his own flat
## (see Flats.GUARDS), in his uniform and with a pistol. He belongs to no group and lives on what he finds, like all residents.
## But he does not leave his floor to anybody: he stands at the scanner and outside the NYPD, walks the halls, looks in on the
## officers and does jobs for them (DeedsOfNightGuard), and goes out for food when he runs low. He sleeps in the morning, so
## that somebody is up while two of the officers sleep.
##
## The police have known him since they came: they do not stop him, and he may carry his pistol. The soldiers do not shoot at
## him for it either, but he shows his ID and is tested like everybody. A survivor from the police can give him orders,
## see Orders. The criminal does not hold him up.

const CAREER := "guard"
const ID := Civilians.ID + CAREER
const SEEN_AS := "Security guard"
## On top of what every resident gets, see Civilians.
const ENTRY := {
	does = "stands_guard", faction = "survivors", gun = "p12", rounds = 12, papers = true, picks = false, light = true, cares = true, vest = false,
	aim = 0.5, brave = 0.75, careful = 0.4, curious = 0.6, loud = 0.4, temper = 0.15, intelligence = 3, sleeps = [6.0, 12.0], knows = ["guns"], obeys = "police",
	pack = ["water", "beans", "batteries", "bandage"], lines = NightGuardTalk.HELLO,
}
## What he has for the pistol on the first day, with what is in it.
const ROUNDS := 24


func is_licensed() -> bool:
	return true


func rounds_at_first() -> int:
	return ROUNDS


## Somebody with a gun out who is none of the police or the soldiers, before his eyes. Of all others only the criminal does that by himself.
func goes_after(other: Object) -> bool:
	return other is Outlaw and other.place == place and other.shows_gun() and can_shoot() and mind.senses.has(other.id_of())


## He is the one who sends people away here.
func can_be_threatened() -> bool:
	return false


func mumble() -> String:
	return super() if mind.sure_of(Mind.IT) > 0.15 or mind.fears(place) > 0.3 else NightGuardTalk.MUMBLES.pick_random()


func words() -> Dictionary:
	var all := {who = NightGuardTalk.WHO % called}
	if _game.alife.holding.is_colleague() and mind.opinions.of("player") > Opinions.DISLIKES and not _game.squad.rescue.has(self):
		all.hello = NightGuardTalk.TO_DETECTIVE.pick_random()
	return super().merged(all, true)


# --- a bed with the police --------------------------------------------------------------------------------------------------------

## The Lieutenant or a detective asked him to sleep in the crew's room. His work stays what it is.
func is_in_crew() -> bool:
	return Police.post() != "" and living() != null and living().band.home == Police.post()


## Beside the officers themselves there has to be a bed for him, and he goes to nobody he does not like.
func may_join_crew() -> bool:
	var home := _game.alife.ascent.home()
	return living() != null and home != "" and home == Police.post() and not is_in_crew() and _game.alife.custody.head_count() > 0 and not _game.squad.rescue.has(self) \
		and _game.alife.custody.head_count() < InBed.beds(_game, Building.place(Building.NYPD.beds.room)).size() * 2


func joins_crew() -> void:
	var band := living().band
	memory.own_flat = band.home
	memory.was_asked_in = true
	mind.keep_out.lets_into(Building.place(Police.post()))
	living().stop()
	if living().is_shut_in():
		living().take_down_at_once()
	band.home = Police.post()
	band.want(Band.Wants.REST)


## Back to his own flat, as long as nobody else lives there by now.
func leaves_crew() -> void:
	var band := living().band
	var own: String = memory.get("own_flat", "")
	living().stop()
	band.home = own if own and _game.alife.holder_of(Building.place(own)) == null else ""
	memory.erase("own_flat")
	band.want(Band.Wants.REST)


# --- orders of a survivor from the police ---------------------------------------------------------------------------------------

func may_come() -> bool:
	return _game.alife.holding.is_colleague() and not _game.alife.partners.has(self) and not _game.squad.rescue.has(self) and mind.opinions.of("player") > Opinions.DISLIKES


func comes_along() -> void:
	_game.alife.partners.add(self)


func loses_partner() -> void:
	say(NightGuardTalk.LOST_YOU.pick_random(), "", 0.0)
