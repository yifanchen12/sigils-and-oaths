extends SceneTree
## Support choices are previews. Only an explicit order should spend the action.
const Guide = preload("res://scripts/field_guide.gd")
const Fixture = preload("res://tests/fixtures/saved_battle.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const POST := Vector2i(3, 5)
const OTHER := Vector2i(8, 5)
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error("FIELD AID: " + label)
	return ok

func _initialize() -> void:
	test_orders()
	test_limits()
	test_context()
	test_privacy()
	print("FIELD AID CHECKS: %d | FAILURES: %d" % [checks, failures])
	quit(1 if failures else 0)

func field() -> Battle:
	var battle := Battle.new(2317, "rivergate")
	check(battle.configure_objective({"cells": [[3, 5], [8, 5]], "required": 2, "round_limit": 3}).ok, "two bridgeheads")
	battle.players[0].mana = 3
	battle.players[0].max_mana = 3
	return battle

func test_orders() -> void:
	var battle := field()
	var holder := Fixture.troop(battle, "sword", POST)
	holder.hp = 1
	holder.shield = 2
	var guard := Fixture.troop(battle, "spear", POST + Vector2i.RIGHT)
	var medic := Fixture.troop(battle, "healer", POST + Vector2i.DOWN * 2)
	var enemy := Fixture.troop(battle, "sword", POST + Vector2i.LEFT, 1)
	var before := Snapshot.capture(battle)
	var options := Guide.choices(battle, POST)
	check(options.size() == 3 and options == Guide.choices(battle, POST), "three stable choices")
	check(Snapshot.capture(battle) == before, "inspection preserves units, RNG, cards, time and mana")
	for unit: Dictionary in [medic, holder, guard]:
		var index := options.find_custom(func(item: Dictionary) -> bool: return item.unit == unit.id)
		if not check(index >= 0, "offer " + unit.kind): continue
		var item: Dictionary = options[index]
		var target: Vector2i = guard.pos if unit == guard else POST
		check(item.kind == "support" and item.target == target and item.text.contains(battle.cell_name(target)), "correct click cell " + unit.kind)
		check(item.text.contains(battle.unit_skill(unit).name) and item.text.contains("1费") and item.text.contains(unit.name), "actor, skill and cost")
		var action := {"type": "unit_skill", "unit_id": item.unit, "target": item.target}
		check(battle.get_legal_actions(0).has(action) and battle.apply_action(action).ok, "real skill " + unit.kind)
		check(not Guide.choices(battle, POST).has(item) and unit.attacked and unit.moved and unit.skill_used, "spent action removed")
	check(holder.hp == 4 and holder.shield == 3 and guard.guarding, "heal 3, shield up to 3 and activate guard")
	check(battle.players[0].mana == 0 and battle.objective.streak == 0 and holder.pos == POST, "no movement or early credit")
	check(battle.end_turn().ok and Guide.choices(battle, POST).is_empty(), "no directions during enemy turn")
	check(battle.apply_action({"type": "attack", "unit_id": enemy.id, "target": POST}).ok, "enemy targets the holder")
	check(battle.last_combat.intercepted and battle.last_combat.defender_id == guard.id and holder.shield == 3, "adjacent guard actually intercepts")
	check(battle.end_turn().ok and not guard.guarding, "guard expires on next friendly turn")

func test_limits() -> void:
	var battle := field()
	var holder := Fixture.troop(battle, "sword", POST)
	holder.shield = 3
	var guard := Fixture.troop(battle, "spear", POST + Vector2i.UP)
	guard.guarding = true
	var medic := Fixture.troop(battle, "healer", POST + Vector2i.DOWN)
	Fixture.troop(battle, "spear", POST + Vector2i.ONE)
	Fixture.troop(battle, "sword", POST + Vector2i.RIGHT)
	Fixture.troop(battle, "healer", POST + Vector2i.LEFT, 1)
	Fixture.troop(battle, "healer", POST + Vector2i.DOWN * 3)
	check(Guide.choices(battle, POST).is_empty(), "full health and shield, active guard, diagonal spear, wrong side or too far")
	guard.guarding = false
	guard.rooted_turns = 1
	holder.hp -= 1
	for flag: String in ["summoning", "attacked", "skill_used", "hidden"]:
		medic[flag] = true
		check(Guide.choices(battle, POST).is_empty(), "rooted spear and unavailable healer " + flag)
		medic[flag] = false
	battle.players[0].mana = 0
	check(Guide.choices(battle, POST).is_empty(), "no mana")
	battle.players[0].mana = 1
	var options := Guide.choices(battle, POST)
	check(options.size() == 1 and options[0].unit == medic.id, "only useful action is a capped heal")
	check(battle.apply_action({"type":"unit_skill", "unit_id":medic.id, "target":POST}).ok and holder.hp == holder.max_hp, "heal capped at max HP")
	var own := Fixture.troop(battle, "healer", OTHER)
	own.hp -= 1
	battle.players[0].mana = 1
	options = Guide.choices(battle, OTHER)
	check(options.size() == 1 and options[0].unit == own.id and options[0].target == OTHER, "wounded medic on station can heal self")

func test_context() -> void:
	var battle := field()
	Fixture.troop(battle, "sword", POST)
	battle.turn = 5
	check(Guide.choices(battle, POST).is_empty(), "insufficient remaining checks")
	battle.turn = 1
	battle.winner = 1
	check(Guide.choices(battle, POST).is_empty(), "finished battle")
	var relay := Battle.new(17031, "lamplanding")
	check(relay.configure_objective({"mode":"relay", "cells":[[4, 8], [8, 6]], "required":2, "round_limit":3}).ok, "relay")
	Fixture.troop(relay, "sword", Vector2i(4, 8))
	check(Guide.choices(relay, Vector2i(4, 8)).is_empty(), "no support menu at relay stops")
	var escort := Battle.new(7410, "greenwood")
	check(escort.configure_objective({"mode":"escort", "escort_start":[5, 8], "cells":[[4, 8]], "required":1, "round_limit":1}).ok, "escort")
	var blocker := Fixture.troop(escort, "sword", Vector2i(4, 8))
	var options := Guide.choices(escort, blocker.pos)
	check(options.any(func(item: Dictionary) -> bool: return item.kind == "clear") and not options.any(func(item: Dictionary) -> bool: return item.kind == "support"), "clear the exit as before")

func test_privacy() -> void:
	var battle := Battle.new(74, "greenwood", "warden", "warden", "balanced", "ambush")
	var post := Vector2i(6, 1)
	check(battle.configure_objective({"cells":[[6, 1], [6, 0]], "required":1, "round_limit":0}).ok, "enemy casting range")
	battle.end_turn()
	if battle.players[1].mana < 2:
		battle.end_turn()
		battle.end_turn()
	var card := Fixture.give(battle, "anchor_snare", 1)
	check(battle.apply_action({"type":"play", "card_uid":card.uid, "target":post}).ok, "real enemy trap")
	battle.end_turn()
	var holder := Fixture.troop(battle, "sword", post)
	var options := Guide.choices(battle, post)
	check(battle.visible_traps(0).is_empty() and battle.visible_traps(1).size() == 1 and options.size() == 1 and options[0].unit == holder.id, "trap remains private")
	battle.traps.clear()
	battle.players[1].hand.clear()
	check(options == Guide.choices(battle, post), "removing enemy secrets cannot change prompts")
