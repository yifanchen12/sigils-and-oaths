extends SceneTree

const Orders = preload("res://scripts/field_orders.gd")
const Guide = preload("res://scripts/field_guide.gd")
const Model = preload("res://scripts/battle.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Session = preload("res://scripts/campaign_session.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const Fixture = preload("res://tests/fixtures/saved_battle.gd")
const AI = preload("res://scripts/opponent.gd")
const LEFT := Vector2i(3, 5)
const RIGHT := Vector2i(8, 5)
var scenarios: Dictionary = Campaign.new().index.scenarios
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		push_error("FIELD ORDERS: " + label)
	return condition

func run() -> void:
	test_campaign_openings()
	test_hold()
	test_relief()
	test_last_hold()
	test_relay()
	test_relay_with_spare_round()
	test_escort()
	test_hidden()
	print("FIELD ORDERS CHECKS: %d | FAILURES: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)

func inspect(battle: Battle) -> Dictionary:
	var before := Snapshot.capture(battle)
	var report := Orders.describe(battle)
	check(report == Orders.describe(battle) and Snapshot.capture(battle) == before, "queries preserve battle, RNG, hand, log and progress")
	if battle.objective.is_empty():
		check(report.is_empty(), "plain encounter has no orders")
		return report
	check(not report.advice.is_empty() and report.advice.length() <= 32 and report.detail.contains(report.advice), "short advice included in detail: " + report.advice)
	check(report.points.size() == battle.objective.cells.size() and report.detail.contains("指挥官"), "all objectives and alternate victory explained")
	if battle.winner != -1:
		check(not report.urgent and report.points.all(func(point: Dictionary) -> bool: return not point.active), "finished encounters have no pending orders")
		check(not report.too_late and not report.last_chance, "review replaces both deadline warnings")
		check(report.advice != battle.result_reason(), "review is distinct from the result reason")
	return report

func test_campaign_openings() -> void:
	check(Orders.describe(null).is_empty() and Orders.describe(Model.new()).is_empty(), "no battlefield or objective")
	var kinds := {}
	for id: String in scenarios:
		for mode: String in ["standard", "story"]:
			var result := Session.create_encounter(scenarios[id], "", {}, mode, true)
			if not check(result.ok, "authored opening %s %s" % [id, mode]): continue
			var battle: Battle = result.battle
			var first := inspect(battle)
			check(battle.opening_pending() and battle.confirm_opening(0, []).ok and battle.confirm_opening(1, []).ok, "real opening confirmation " + id)
			check(first == Orders.describe(battle), "confirming hands earns no progress " + id)
			if first.is_empty(): continue
			kinds[first.kind] = true
			var limit: int = battle.objective.round_limit
			check(first.remaining == (-1 if limit == 0 else limit), "use the configured difficulty deadline " + id)
			if limit == 0:
				check(first.deadline == "不限轮次" and not first.urgent, "unlimited objective never raises deadline warning")
			for point: Dictionary in first.points:
				check(point.label == battle.cell_name(point.cell) and point.state in ["held", "enemy", "empty", "later"], "initial station uses board coordinates " + id)
	check(kinds.size() == 3, "catalog exercises hold, relay and escort")
	print("Authored scenarios: %d across standard and story difficulty" % scenarios.size())

func round_trip(battle: Battle) -> Battle:
	var loaded := Snapshot.restore(JSON.parse_string(JSON.stringify(Snapshot.capture(battle), "", true, true)))
	if not check(loaded.ok, "checkpoint restores"): return battle
	check(Orders.describe(loaded.battle) == Orders.describe(battle), "checkpoint preserves displayed orders")
	return loaded.battle

func full_round(battle: Battle) -> void:
	check(battle.end_turn().ok and battle.end_turn().ok, "both sides end the round")

func hold(limit: int) -> Battle:
	var battle := Model.new(2317, "rivergate")
	check(battle.configure_objective({"cells": [[3, 5], [8, 5]], "required": 2, "round_limit": limit}).ok, "configure hold")
	return battle

func test_hold() -> void:
	var battle := hold(3)
	var left := Fixture.troop(battle, "spear", LEFT)
	var report := inspect(battle)
	check(report.kind == "hold" and report.progress == "连续 0/2" and report.remaining == 3 and not report.urgent, "turn one gets no free credit")
	check(report.points[0].occupant == left.name and report.points[0].state == "held" and report.points[1].state == "empty", "occupied and empty bridgeheads differ")
	check(report.advice.contains("I5") and not report.advice.contains("D5"), "only the missing bridgehead needs a new unit")
	report.points[0].label = "changed"
	check(Orders.describe(battle).points[0].label == "D5", "caller owns a detached point list")
	Fixture.troop(battle, "sword", RIGHT)
	battle.end_turn()
	report = inspect(battle)
	check(report.remaining == 3 and report.progress == "连续 0/2" and report.advice.contains("结算"), "standing on both cells during enemy turn is not yet a credit")
	battle.end_turn()
	report = inspect(battle)
	check(report.progress == "连续 1/2" and report.urgent and report.remaining == 2 and report.points[0].active, "next blue turn gives one credit and still needs both guards")
	check(report.last_chance and report.advice.contains("断守"), "one missed hold resets the streak and leaves too few checks to recover")
	var interrupted := round_trip(battle)
	check(interrupted.apply_action({"type": "move", "unit_id": left.id, "target": LEFT + Vector2i.DOWN}).ok, "guard leaves the point by legal movement")
	report = inspect(interrupted)
	check(report.progress == "连续 1/2" and report.advice.contains("D5"), "vacating a cell is not an immediate reset")
	full_round(interrupted)
	report = inspect(interrupted)
	check(report.progress == "连续 0/2" and report.remaining == 1 and report.advice.contains("敌方指挥官"), "insufficient checks suggest alternate victory")
	full_round(interrupted)
	report = inspect(interrupted)
	check(interrupted.winner == 1 and report.remaining == 0 and report.advice.contains("D5"), "timeout review names the absent guard")
	full_round(battle)
	report = inspect(battle)
	check(battle.winner == 0 and report.points[0].state == "done" and report.points[1].state == "done", "full streak completes both points")
	battle = hold(2)
	full_round(battle)
	Fixture.troop(battle, "sword", LEFT)
	Fixture.troop(battle, "spear", RIGHT)
	full_round(battle)
	report = inspect(battle)
	check(battle.winner == 1 and report.advice.contains("1/2") and report.points[0].state == "held", "both cells on deadline can still be one check short")
	battle = hold(0)
	full_round(battle)
	report = inspect(battle)
	check(report.remaining == -1 and not report.last_chance and not report.too_late, "no artificial deadline after a full round")
	for side: int in [0, 1]:
		var ended := hold(3)
		ended.commander(side).hp = 0
		ended._cleanup()
		ended._check_winner()
		report = inspect(ended)
		check(report.advice.contains("我方指挥官" if side == 0 else "敌方指挥官") and report.progress == "连续 0/2", "commander defeat is distinct from timeout or objective completion")

func test_relief() -> void:
	for limit: int in [0, 3]:
		var battle := hold(limit)
		var guard := Fixture.troop(battle, "spear", LEFT)
		var relief := Fixture.troop(battle, "sword", LEFT + Vector2i.LEFT)
		var other := Fixture.troop(battle, "archer", RIGHT)
		guard.hp = 1
		check(not inspect(battle).advice.contains("换防"), "establish control before discussing rotations")
		full_round(battle)
		var report := inspect(battle)
		check(report.advice.contains("D5") and not report.advice.contains("I5") and report.advice.contains("若换防") and report.advice.contains("本回合"), "conditional relief advice names the wounded guard")
		check(report.last_chance == (limit == 3) and report.advice.contains("断守") == report.last_chance, "rotation keeps the last-chance warning")
		check(report.detail.contains("守军可以换人") and report.detail.contains("两处都有友军才计一次"), "explain which occupation counts")
		other.hp = 1
		other.rooted_turns = 1
		check(inspect(battle).advice.contains("D5、I5") and battle.movement_cells(other).is_empty(), "both guards can be at risk even if one cannot retreat")
		other.hp = other.max_hp
		var enemy_turn := round_trip(battle)
		enemy_turn.end_turn()
		check(not inspect(enemy_turn).advice.contains("换防"), "do not offer relief while the enemy acts")
		check(battle.apply_action({"type":"move", "unit_id":guard.id, "target":LEFT + Vector2i.DOWN}).ok, "wounded guard leaves by ordinary movement")
		report = inspect(battle)
		check(report.progress == "连续 1/2" and report.advice.contains("补位 D5") and report.advice.contains("下次己方回合开始"), "vacancy names the point and next check before the streak changes")
		var exposed := round_trip(battle)
		var enemy := Fixture.troop(exposed, "sword", LEFT, 1)
		enemy.hidden = true
		check(inspect(exposed) == report, "hidden opposition does not alter the vacancy hint")
		enemy.hidden = false
		check(inspect(exposed).advice.contains("夺取"), "visible opposition must be dislodged first")
		var vacant := round_trip(battle)
		vacant.end_turn()
		check(inspect(vacant).advice.contains("敌方行动中"), "cannot promise a replacement during enemy actions")
		check(battle.apply_action({"type":"move", "unit_id":relief.id, "target":LEFT}).ok, "a different unit can cover the point this turn")
		report = inspect(battle)
		check(report.progress == "连续 1/2" and not report.advice.contains("补位"), "replacement clears the hint without granting early credit")
		full_round(battle)
		check(battle.winner == 0 and inspect(battle).progress == "连续 2/2", "the new guard carries the same streak at the next check")

func test_last_hold() -> void:
	var battle := hold(3)
	var left := Fixture.troop(battle, "sword", LEFT + Vector2i.DOWN)
	var report := inspect(battle)
	check(not report.last_chance and not report.too_late, "a spare round is still available")
	full_round(battle)
	report = inspect(battle)
	check(report.last_chance and not report.too_late and report.advice.contains("本轮必须同时占住 D5、I5"), "both empty points need guards now")
	check(Guide.choices(battle, LEFT).any(func(item: Dictionary) -> bool: return item.get("unit") == left.id), "the last window keeps legal choices")
	var late := round_trip(battle)
	late.end_turn()
	report = inspect(late)
	check(report.last_chance and report.advice.contains("敌方行动中"), "no blue actions promised during the enemy half-turn")
	late.end_turn()
	report = inspect(late)
	check(not report.last_chance and report.too_late and report.advice.contains("敌方指挥官"), "advise the remaining victory path after a missed check")
	check(LEFT in late.movement_cells(late.get_unit(left.id)) and Guide.choices(late, LEFT).is_empty(), "stop suggesting otherwise legal moves to a lost objective")
	check(battle.apply_action({"type":"move", "unit_id":left.id, "target":LEFT}).ok, "fill one point")
	report = inspect(battle)
	check(report.last_chance and report.advice.contains("I5") and report.advice.contains("另一处"), "do not pull a guard off the first point")
	Fixture.troop(battle, "spear", RIGHT)
	report = inspect(battle)
	check(report.last_chance and report.advice.contains("守住 D5、I5"), "occupied points need protection instead of new deployments")
	full_round(battle)
	full_round(battle)
	check(battle.winner == 0 and inspect(battle).remaining == 0, "a hold can still start two checks from the deadline")

func test_relay() -> void:
	var battle := Model.new(17031, "lamplanding")
	var goal: Dictionary = scenarios.c17_runner.control.duplicate(true)
	goal.round_limit = 4
	check(battle.configure_objective(goal).ok, "configure a short relay on the authored route")
	var second := Fixture.troop(battle, "sword", Vector2i(8, 6))
	full_round(battle)
	var report := inspect(battle)
	check(report.kind == "relay" and report.detail.contains("E4 → I6 → L8") and report.progress == "接应 0/3", "pre-positioning at a later station earns nothing")
	check(report.points[0].active and report.points[1].state == "later" and not report.points[1].active and report.points[1].occupant == second.name, "public occupant does not change the specified order")
	check(report.urgent and report.last_chance and report.remaining == 3 and report.advice.contains("本轮必须占住第1站 E4"), "three stations left in three checks")
	var first := Fixture.troop(battle, "spear", Vector2i(4, 8))
	full_round(battle)
	second.hp = 1
	report = inspect(battle)
	check(report.progress == "接应 1/3" and report.points[0].state == "done" and report.points[1].state == "held" and report.advice.contains("I6"), "one credit even with multiple stations occupied")
	check(report.last_chance and report.advice.contains("守住第2站 I6") and not report.advice.contains("换防"), "a wounded runner still needs only the current station")
	var late := round_trip(battle)
	check(late.apply_action({"type":"move", "unit_id":second.id, "target":Vector2i(9, 6)}).ok, "leave next station")
	full_round(late)
	report = inspect(late)
	check(report.progress == "接应 1/3" and report.advice.contains("敌方指挥官"), "missed station keeps prior progress but too few checks remain")
	check(report.too_late and not report.last_chance and Guide.choices(late, Vector2i(8, 6)).is_empty(), "no stale directions to the missed relay")
	full_round(late)
	check(late.winner == 1 and inspect(late).advice.contains("I6"), "timeout identifies next uncompleted station")
	check(battle.apply_action({"type":"move", "unit_id":first.id, "target":Vector2i(4, 9)}).ok, "leave completed station")
	full_round(battle)
	report = inspect(battle)
	check(report.points[0].state == "done" and report.points[0].occupant.is_empty() and report.points[2].active, "completed station can be vacated")
	check(report.last_chance and not report.too_late and report.advice.contains("第3站 L8"), "the final relay check remains possible")
	Fixture.troop(battle, "archer", Vector2i(11, 4))
	full_round(battle)
	report = inspect(battle)
	check(battle.winner == 0 and report.remaining == 0 and report.progress == "接应 3/3" and report.points[2].state == "done", "delivery on final check precedes timeout")

func test_relay_with_spare_round() -> void:
	var battle := Model.new(17031, "lamplanding")
	check(battle.configure_objective({"mode":"relay", "cells":[[4, 8], [8, 6]], "required":2, "round_limit":3}).ok, "two stations and one spare round")
	Fixture.troop(battle, "spear", Vector2i(4, 8))
	full_round(battle)
	var report := inspect(battle)
	check(report.progress == "接应 1/2" and report.remaining == 2 and not report.last_chance, "unlike a hold, a relay can safely miss a check with one spare round")
	full_round(battle)
	report = inspect(battle)
	check(report.progress == "接应 1/2" and report.last_chance and not report.too_late, "the missed relay keeps progress and uses the spare round")

func escort() -> Battle:
	var battle := Model.new(7410, "greenwood")
	check(battle.configure_objective({"mode":"escort", "escort_start":[5, 8], "cells":[[4, 8]], "required":1, "round_limit":1}).ok, "one-round escort")
	return battle

func test_escort() -> void:
	var exit := Vector2i(4, 8)
	var blocked := escort()
	Fixture.troop(blocked, "sword", exit)
	var report := inspect(blocked)
	check(blocked.winner == -1 and report.points[0].state == "held" and report.advice.contains("让出"), "ordinary ally must vacate the exit")
	blocked.end_turn()
	report = inspect(blocked)
	check(report.last_chance and report.advice.contains("敌方行动中") and not report.too_late, "a pending escort deadline is not a failed station check")
	blocked.end_turn()
	check(blocked.winner == 1 and inspect(blocked).advice.contains("超时"), "other troops cannot deliver the patient")
	var lost := escort()
	Fixture.troop(lost, "sword", exit, 1)
	report = inspect(lost)
	check(report.points[0].state == "enemy" and report.advice.contains("守敌"), "enemy at exit must be cleared")
	lost.escort_unit().hp = 0
	lost._cleanup()
	lost._check_winner()
	check(lost.winner == 1 and inspect(lost).advice.contains("担架队倒下"), "escort loss takes priority over the deadline")
	var short_route := escort()
	report = inspect(short_route)
	check(report.last_chance and not report.too_late and report.advice.contains("抵达") and not Guide.choices(short_route, exit).is_empty(), "final round keeps the immediate delivery move")
	check(short_route.apply_action({"type":"move", "unit_id":short_route.escort_unit().id, "target":exit}).ok, "move marked team onto exit")
	report = inspect(short_route)
	check(short_route.turn == 1 and short_route.winner == 0 and report.points[0].state == "done" and report.progress.contains("已抵达"), "arrival resolves immediately on the last playable turn")
	var prepared := Session.create_encounter(scenarios.c07_saltlane_school)
	if not check(prepared.ok, "real salt lane escort starts"): return
	var battle: Battle = prepared.battle
	report = inspect(battle)
	check(report.progress == "H9 → C3" and report.remaining == 8 and report.urgent == false, "actual rescue starts at the authored coordinates")
	var actions := 0
	while battle.winner == -1 and actions < 150:
		var decision := AI.choose(battle)
		if not check(battle.apply_action(decision).ok, "legal escort action"): return
		actions += 1
		report = inspect(battle)
		if battle.winner == -1:
			check(report.progress.begins_with(battle.cell_name(battle.escort_unit().pos)), "escort progress follows the marked unit")
	check(battle.winner == 0 and battle.objective.streak == 1 and report.progress == "已抵达 C3", "the real rescue ends by delivery")
	print("Salt lane rescue: %d actions, turn %d, %s" % [actions, battle.turn, report.progress])

func test_hidden() -> void:
	var battle := Model.new(74, "greenwood", "warden", "warden", "balanced", "ambush")
	check(battle.configure_objective({"cells":[[6, 1], [6, 0]], "required":1, "round_limit":0}).ok, "objective in enemy casting range")
	battle.end_turn()
	if battle.players[1].mana < 2: full_round(battle)
	var card := Fixture.give(battle, "anchor_snare", 1)
	var before := inspect(battle)
	check(battle.apply_action({"type":"play", "card_uid":card.uid, "target":Vector2i(6, 1)}).ok, "enemy plays a real hidden trap on the point")
	check(battle.visible_traps(1).size() == 1 and battle.visible_traps(0).is_empty() and inspect(battle) == before, "trap and hand information cannot leak into orders")
	var hidden := Fixture.troop(battle, "sword", Vector2i(6, 1), 1)
	hidden.hidden = true
	check(inspect(battle) == before, "a non-public unit cannot expose its name or occupation")
