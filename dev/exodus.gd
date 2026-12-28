extends "res://dev/radio_days.gd"
## Development only: whole games without the survivor in which the radio of the police works early, to see whether they get to the helicopter
## (see Withdrawal). After `--`: the first game and how many. START=30 is the hour at which the radio works, LASTS=20 how many hours it goes on.

var _began := -1.0
var _was := -1
var _stage := -1


func _is_decided(radio: PoliceRadio) -> bool:
	var now := game.traces.now()
	var start := float(OS.get_environment("START")) if OS.has_environment("START") else 30.0
	if _began < 0.0 and now >= start and radio.stage != PoliceRadio.Stage.WORKS:
		_began = now
		game.building.post_shut = false
		radio.fit("the check")
		radio.fitted_at -= 20.0
		radio.work(20.0)
	var leaving := game.alife.withdrawal
	if leaving.stage != _stage or int(now * 6.0) != _was:
		_was = int(now * 6.0)
		_stage = leaving.stage
		var rescue := game.squad.rescue
		print("%5.1f %-8s %-6s soldiers %s pair %s | %s" % [now, Withdrawal.Stage.keys()[leaving.stage], Squad.Task.keys()[game.squad.task], game.squad.men.map(func(man: Soldier) -> String: return Building.short(man.place)), game.squad.vanguard.men.map(func(man: Soldier) -> String: return Building.short(man.place)), radio.officers().map(func(one: Officer) -> String: return "%s %s %s%s" % [one.surname(), Building.short(one.place), one.living().job.get("deed", "") if one.living() and not rescue.has(one) else "with", " clean" if rescue.may_go_up(one) else ""])])
		if leaving.stage >= Withdrawal.Stage.MOVES:
			print("        ", radio.officers().map(func(one: Officer) -> String: return "%s %s x%d %s health %.2f it %.1f" % [one.surname(), Building.short(one.place), one.x, Soldier.Does.keys()[one.does], one.needs.levels.health, one.mind.sure_of(Mind.IT)]), " it ", Building.short(game.mimic.place), " escorted ", leaving.escorted().size())
		if leaving.stage == Withdrawal.Stage.OUT and OS.has_environment("LINE"):
			var line := game.squad.test_line
			var medic := game.squad.screening.tester()
			print("        line %s kit busy %s lost %s with %s | %s %s x%d %s | %s" % [line.waiting(), game.squad.test_kit.is_busy(), game.squad.test_kit.is_lost(), game.squad.test_kit.is_with(medic), medic.surname(), Building.short(medic.place), medic.x, Soldier.Does.keys()[medic.does], rescue.with.keys().map(func(id: String) -> String: return "%s x%d %s %s senses %s next %.1f" % [id, game.alife.person(id).x, Soldier.Does.keys()[game.alife.person(id).does], rescue.with[id], medic.mind.senses.has(id), rescue._next_check.get(id, 0.0)])])
	return radio.officers().is_empty() or _began >= 0.0 and now > _began + (float(OS.get_environment("LASTS")) if OS.has_environment("LASTS") else 20.0)
