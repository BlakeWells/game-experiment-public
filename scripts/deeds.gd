class_name Deeds
extends RefCounted
## Everything that people can do, by name. One line for each: see Deed for how to write one, and Living.WAYS for who does
## what. Those that belong together stand in one file: DeedsOfFood, DeedsOfHome, DeedsOfLight, DeedsOfEngine, DeedsOfBoard, DeedsOfPeople, DeedsOfFavor, DeedsOfOrders, DeedsOfLeaving, DeedsOfLocks,
## DeedsOfEscape, DeedsOfPolice, DeedsOfGuard, DeedsOfAscent, DeedsOfScreens, DeedsOfLamps, DeedsOfRadio, DeedsOfCandles, DeedsOfSetLights, DeedsOfMadness, DeedsOfDead, DeedsOfOutlaw, DeedsOfRansom, DeedsOfNightGuard, DeedsOfWashing, DeedsOfCleaning, DeedsOfRounds, DeedsOfBreach, DeedsOfImportant.

static var ALL := {
	"search": DeedsOfFood.Search.new(), "pick_up": DeedsOfFood.PickUp.new(), "strip_body": DeedsOfFood.StripBody.new(), "bag_body": DeedsOfDead.Bag.new(), "drink": DeedsOfFood.DrinkAtTap.new(),
	"store": DeedsOfHome.Store.new(), "fetch": DeedsOfHome.Fetch.new(), "board_up": DeedsOfHome.BoardUp.new(), "scout": DeedsOfHome.Scout.new(), "move": DeedsOfHome.Move.new(), "leave_word": DeedsOfHome.LeaveWord.new(), "claim": DeedsOfHome.Claim.new(), "take_own": DeedsOfHome.TakeOwn.new(), "go_home": DeedsOfHome.GoHome.new(),
	"call_out": DeedsOfPeople.CallOut.new(), "beg": DeedsOfPeople.Beg.new(), "rob": DeedsOfPeople.Rob.new(), "ask_soldiers": DeedsOfPeople.AskSoldiers.new(), "hold_up": DeedsOfOutlaw.HoldUp.new(),
	"lead_away": DeedsOfRansom.LeadAway.new(), "guard_girl": DeedsOfRansom.GuardGirl.new(), "ask_ransom": DeedsOfRansom.AskRansom.new(), "fetch_ransom": DeedsOfRansom.FetchRansom.new(), "pay_ransom": DeedsOfRansom.PayRansom.new(),
	"plead": DeedsOfPeople.Plead.new(), "warn": DeedsOfPeople.Warn.new(), "visit": DeedsOfPeople.Visit.new(), "guest": DeedsOfPeople.Guest.new(), "bring": DeedsOfHome.Bring.new(),
	"watch": DeedsOfFavor.Watch.new(), "look_for": DeedsOfFavor.LookFor.new(),
	"order_find": DeedsOfOrders.Find.new(), "order_engine": DeedsOfOrders.RunEngine.new(), "order_board": DeedsOfOrders.BoardThis.new(), "order_back": DeedsOfOrders.Back.new(), "order_look": DeedsOfOrders.Look.new(), "order_patrol": DeedsOfOrders.Patrol.new(), "order_switch": DeedsOfOrders.Switch.new(), "order_uv": DeedsOfOrders.PlaceLight.new(), "order_cell": DeedsOfOrders.ToCell.new(), "order_scout": DeedsOfOrders.Scout.new(), "order_bag": DeedsOfOrders.TakeAway.new(), "order_loot": DeedsOfOrders.TakeThings.new(), "order_put_by": DeedsOfOrders.PutBy.new(), "order_sweep": DeedsOfOrders.Sweeps.new(), "order_stack": DeedsOfOrders.StandsBy.new(), "order_knock": DeedsOfOrders.KnockThere.new(),
	"mourn": DeedsOfPeople.Mourn.new(), "swap": DeedsOfPeople.Swap.new(), "look_around": DeedsOfPeople.LookAround.new(),
	"clear_way": DeedsOfHome.ClearWay.new(), "light": DeedsOfLight.SeeToLight.new(), "let_light_in": DeedsOfLight.LetLightIn.new(), "power": DeedsOfLight.Power.new(), "mains": DeedsOfLight.Mains.new(), "engine": DeedsOfEngine.Run.new(), "gather_engine": DeedsOfEngine.Gather.new(), "find_plug": DeedsOfEngine.FindParts.new(), "take_plug": DeedsOfEngine.TakePlug.new(), "open_to_engine": DeedsOfEngine.OpenWay.new(),
	"board": DeedsOfBoard.Write.new(), "pick_door": DeedsOfLocks.PickFloorDoor.new(),
	"look_for_way": DeedsOfEscape.LookForWay.new(), "scout_ahead": DeedsOfEscape.ScoutAhead.new(), "open_way": DeedsOfEscape.OpenWay.new(), "get_there": DeedsOfEscape.GetThere.new(), "light_flare": DeedsOfEscape.LightFlare.new(), "seek_flare": DeedsOfEscape.SeekFlare.new(),
	"leave": DeedsOfLeaving.Leave.new(), "pack": DeedsOfLeaving.Pack.new(),
	"escort": DeedsOfPolice.BringIn.new(), "take_tag": DeedsOfPolice.TakeTag.new(), "report": DeedsOfPolice.Report.new(), "collect": DeedsOfPolice.Collect.new(), "tend": DeedsOfPolice.Tend.new(), "supply": DeedsOfPolice.Supply.new(),
	"kit_up": DeedsOfPolice.KitUp.new(), "deposit": DeedsOfPolice.Deposit.new(), "secure": DeedsOfPolice.Secure.new(), "start_engine": DeedsOfPolice.StartEngine.new(), "hang_note": DeedsOfPolice.HangNote.new(), "weld": DeedsOfPolice.Weld.new(), "sound_off": DeedsOfPolice.SoundOff.new(), "knock": DeedsOfPolice.Knock.new(), "check_doors": DeedsOfRounds.CheckDoors.new(), "clear_post": DeedsOfPolice.ClearPost.new(), "breach": DeedsOfBreach.ShootOpen.new(), "watch_screens": DeedsOfScreens.WatchScreens.new(), "ask_help": DeedsOfPolice.AskHelp.new(), "mend_mains": DeedsOfPolice.MendMains.new(),
	"scout_route": DeedsOfAscent.Scout.new(), "move_up": DeedsOfAscent.MoveUp.new(), "catch_up": DeedsOfAscent.CatchUp.new(), "clear_stairs": DeedsOfAscent.ClearStairs.new(), "hang_rope": DeedsOfAscent.HangRope.new(), "open_roof": DeedsOfAscent.OpenRoof.new(),
	"guard_stairs": DeedsOfGuard.GuardStairs.new(), "walk_floor": DeedsOfGuard.WalkFloor.new(),
	"stand_watch": DeedsOfNightGuard.StandWatch.new(), "guard_round": DeedsOfNightGuard.Round.new(), "check_in": DeedsOfNightGuard.CheckIn.new(), "police_job": DeedsOfNightGuard.PoliceJob.new(), "bring_to_police": DeedsOfNightGuard.BringToPolice.new(),
	"family_search": DeedsOfFamily.Search.new(), "guard_near": DeedsOfFamily.GuardNear.new(), "family_uv": DeedsOfFamily.SetUpViolet.new(), "is_led": DeedsOfFamily.IsLed.new(), "guard_search": DeedsOfFamily.GuardSearch.new(), "family_mend": DeedsOfFamily.MendIntercom.new(), "family_call": DeedsOfFamily.CallForHelp.new(), "family_shut": DeedsOfFamily.ShutIn.new(), "guard_family": DeedsOfFamily.GuardDoor.new(), "guard_halls": DeedsOfFamily.GuardHalls.new(), "run_on": DeedsOfFamily.RunOn.new(), "ask_shelter": DeedsOfFamily.AskShelter.new(), "hides_out": DeedsOfFamily.HidesOut.new(),
	"signal": DeedsOfAscent.SendSignal.new(), "await": DeedsOfAscent.AwaitThem.new(), "assist": DeedsOfAscent.Assist.new(), "guard_flight": DeedsOfAscent.GuardFlight.new(),
	"candle": DeedsOfCandles.LightOne.new(), "by_candle": DeedsOfCandles.SitBeside.new(), "lights_out": DeedsOfCandles.LightsOut.new(),
	"set_light": DeedsOfSetLights.SetUp.new(), "take_light": DeedsOfSetLights.TakeAlong.new(),
	"mad_screams": DeedsOfMadness.Screams.new(), "mad_stabs": DeedsOfMadness.Stabs.new(), "mad_bangs": DeedsOfMadness.Bangs.new(), "mad_writes": DeedsOfMadness.Writes.new(), "mad_worships": DeedsOfMadness.Worships.new(), "mad_accuses": DeedsOfMadness.Accuses.new(), "mad_hoards": DeedsOfMadness.Hoards.new(), "mad_whispers": DeedsOfMadness.Whispers.new(),
	"base_light": DeedsOfLamps.LightTheBase.new(), "set_uv": DeedsOfLamps.SetUpLights.new(),
	"set_gear": DeedsOfGear.SetUpGear.new(), "pin_map": DeedsOfGear.PinTheMap.new(), "ask_gear": DeedsOfGear.AskToSetUp.new(), "gear_for_police": DeedsOfGear.DoesIt.new(),
	"wash": DeedsOfWashing.Wash.new(), "toilet": DeedsOfWashing.UseToilet.new(),
	"bin_trash": DeedsOfCleaning.BinIt.new(), "tidy": DeedsOfCleaning.Tidy.new(), "mop": DeedsOfCleaning.Mop.new(), "assign_cleaning": DeedsOfCleaning.AskToClean.new(), "clean_duty": DeedsOfCleaning.CleaningDuty.new(),
	"ask_family": DeedsOfImportant.AskThem.new(), "check_family": DeedsOfImportant.CheckOnThem.new(),
	"clear_radio_way": DeedsOfRadio.ClearWay.new(), "force_store": DeedsOfRadio.ForceDoor.new(), "fetch_part": DeedsOfRadio.FetchPart.new(), "fit_part": DeedsOfRadio.FitPart.new(), "repair_radio": DeedsOfRadio.Repair.new(), "call_radio": DeedsOfRadio.CallThem.new(), "hold_post": DeedsOfRadio.HoldPost.new(),
}


static func of(id: String) -> Deed:
	return ALL.get(id)


## The best of these for somebody now, as {deed, place, x, ...}, or {}. A little chance, so that no two do the same.
static func best(life: Living, one: Civilian, from: Array) -> Dictionary:
	var best_job := {}
	var most := 0.02
	for id: String in from:
		var job := of(id).plan(life, one)
		if job.is_empty():
			continue
		var worth: float = life.game.alife.groups.lifts(life.band, id, job.worth) * randf_range(0.85, 1.15)
		if worth > most and life.can_go(one, job, of(id)):
			most = worth
			best_job = job
			best_job.deed = id
	return best_job
