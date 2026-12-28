extends SceneTree
## Compare public previews with real Battle actions. Only the live action can trigger an enemy trap.
const Model = preload("res://scripts/battle.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const Effects = preload("res://scripts/effect_forecast.gd")
const Fall = preload("res://scripts/fall_preview.gd")
const Fixture = preload("res://tests/fixtures/saved_battle.gd")
const HERO := {"type": "hero", "target": Vector2i(4, 2)}
var checks := 0
var failures := 0
var cases := 0
var emissions := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func fresh(shield := 0, map := "greenwood") -> Battle:
	var battle := Model.new(8127, map, "pyromancer", "warden")
	battle.commander(0).hp = 1
	battle.commander(0).shield = shield
	battle.commander(0).pos = Vector2i(2, 2)
	battle.commander(1).pos = Vector2i(7, 3)
	battle.players[0].mana = 10
	battle.players[0].max_mana = 10
	battle.changed.connect(func(): emissions += 1)
	return battle

func troop(battle: Battle, card: String, x: int, y: int, hp: int, side := 1) -> Dictionary:
	var unit := Fixture.troop(battle, card, Vector2i(x, y), side)
	unit.hp = hp
	return unit

func trap(battle: Battle, who: Dictionary, card: String) -> void:
	var instance := Fixture.give(battle, card, who.side)
	battle.players[who.side].hand.erase(instance)
	battle.traps.append({"side": who.side, "unit_id": who.id, "pos": Vector2i(-1, -1), "card": instance})

func play(battle: Battle, id: String, target := Vector2i(4, 2)) -> Dictionary:
	return {"type": "play", "card_uid": Fixture.give(battle, id).uid, "target": target}

func fingerprint(battle: Battle) -> String:
	return JSON.stringify([Snapshot.capture(battle), battle.last_combat, battle.last_trap_events,
		battle.last_movement_path, battle.last_order_event, battle.rng.state], "", true, true).sha256_text()

func preview(battle: Battle, action: Dictionary) -> Dictionary:
	var direct: Dictionary
	if action.type == "attack" or (action.type == "unit_skill" and battle.get_unit(action.unit_id).kind == "archer"):
		direct = battle.attack_forecast(battle.get_unit(action.unit_id), battle.unit_at(action.target), 1 if action.type == "unit_skill" else 0)
	else:
		direct = Effects.predict(battle, action)
	return Fall.predict(battle, action, direct)

func resolve(label: String, battle: Battle, action: Dictionary, count: int, lethal: bool, winner := -1) -> Dictionary:
	cases += 1
	var start := fingerprint(battle)
	var signals := emissions
	var prediction := preview(battle, action)
	check(prediction == preview(battle, action), label + " repeated preview")
	check(signals == emissions and start == fingerprint(battle), label + " snapshot, feedback, RNG and signals unchanged")
	check(prediction.get("changes", []).size() == count, label + " number of secondary health/shield changes")
	check(prediction.get("commander_falls", false) == lethal, label + " commander risk")
	check(Fall.hint(prediction).is_empty() == (count == 0) and Fall.describe(prediction).is_empty() == (count == 0), label + " visible warning")
	check(battle.apply_action(action).ok, label + " legal action")
	check(battle.winner == winner, label + " actual outcome")
	check(emissions == signals + 1, label + " only real action emits changed")
	if not prediction.is_empty() and not prediction.uncertain:
		check(prediction.winner == battle.winner, label + " projected outcome")
		for change: Dictionary in prediction.changes:
			var unit := battle.get_unit(change.unit_id)
			check(unit.get("hp", 0) == change.hp_after and unit.get("shield", 0) == change.shield_after, label + " final hp and shield")
	return prediction

func test_hero() -> void:
	var battle := fresh()
	troop(battle, "cairn_colossus", 4, 2, 4)
	var fatal := resolve("fatal", battle, HERO, 1, true, 1)
	check(Fall.hint(fatal).contains("失利") and Fall.describe(fatal).contains("生命 1 → 0"), "fatal message")
	battle = fresh(1)
	troop(battle, "cairn_colossus", 4, 2, 4)
	var shielded := resolve("shield", battle, HERO, 1, false)
	check(Fall.describe(shielded).contains("护盾 1 → 0") and battle.commander(0).hp == 1, "shield saves")
	for pos: Vector2i in [Vector2i(5, 2), Vector2i(3, 3)]:
		battle = fresh()
		troop(battle, "cairn_colossus", pos.x, pos.y, 4)
		resolve("outside cross", battle, {"type": "hero", "target": pos}, 0, false)
	battle = fresh()
	troop(battle, "cairn_colossus", 4, 2, 5)
	resolve("survives", battle, HERO, 0, false)
	battle = fresh()
	troop(battle, "archer", 4, 2, 2)
	resolve("no fall", battle, HERO, 0, false)
	battle = fresh()
	troop(battle, "cairn_colossus", 4, 2, 4)
	battle.weather = "rain"
	resolve("rain prevents kill", battle, HERO, 0, false)
	battle = fresh()
	troop(battle, "cairn_colossus", 4, 2, 5)
	battle.weather = "sun"
	resolve("sun enables kill", battle, HERO, 1, true, 1)
	battle = fresh()
	var stone := troop(battle, "cairn_colossus", 4, 2, 4)
	battle.players[0].mana = 2
	check(preview(battle, HERO).is_empty(), "insufficient mana")
	battle.players[0].mana = 3
	battle.players[0].skill_cooldown = 1
	check(preview(battle, HERO).is_empty(), "cooldown")
	battle.players[0].skill_cooldown = 0
	stone.pos = Vector2i(7, 2)
	check(preview(battle, {"type": "hero", "target": stone.pos}).is_empty(), "beyond casting range")

func test_combat() -> void:
	var battle := fresh()
	troop(battle, "cairn_colossus", 4, 2, 3)
	var mage := troop(battle, "mage", 3, 2, 3, 0)
	resolve("mage", battle, {"type": "unit_skill", "unit_id": mage.id, "target": HERO.target}, 2, true, 1)
	battle = fresh()
	troop(battle, "cairn_colossus", 4, 2, 2)
	var bow := troop(battle, "archer", 4, 4, 4, 0)
	resolve("precise shot", battle, {"type": "unit_skill", "unit_id": bow.id, "target": HERO.target}, 2, true, 1)
	battle = fresh()
	var stone := troop(battle, "cairn_colossus", 4, 2, 3)
	var guard := troop(battle, "shale_lancer", 4, 3, 1)
	guard.guarding = true
	bow = troop(battle, "archer", 3, 3, 4, 0)
	resolve("guard", battle, {"type": "attack", "unit_id": bow.id, "target": stone.pos}, 1, false)
	check(stone.hp == 3 and bow.hp == 2 and battle.get_unit(guard.id).is_empty(), "guard intercepted")
	battle = fresh()
	stone = troop(battle, "cairn_colossus", 4, 2, 1, 0)
	var cavalry := troop(battle, "cavalry", 5, 2, 5)
	cavalry.shield = 1
	var counter := resolve("attacker falls", battle, {"type": "attack", "unit_id": stone.id, "target": cavalry.pos}, 1, false)
	if not counter.is_empty():
		check(counter.changes[0].net_loss == 5 and counter.changes[0].hp_before == 1 and counter.changes[0].net_shield == -1, "net change includes attack and fall")

func test_cards_and_chains() -> void:
	var battle := fresh()
	troop(battle, "cairn_colossus", 4, 2, 4)
	resolve("bolt", battle, play(battle, "bolt"), 1, true, 1)
	battle = fresh()
	troop(battle, "cairn_colossus", 4, 2, 3)
	troop(battle, "cairn_colossus", 4, 3, 3, 0)
	var last := troop(battle, "archer", 5, 3, 3)
	var chain := resolve("chain reaction", battle, HERO, 3, true, 1)
	check(chain.get("sources", []).size() == 2 and battle.get_unit(last.id).is_empty(), "two waves")
	check(chain.get("blast", []).size() == 9 and not chain.blast.has(last.pos), "allied riposte is not marked as an enemy blast")
	battle = fresh()
	troop(battle, "cairn_colossus", 4, 2, 4)
	resolve("entrant also hit", battle, play(battle, "copper_gate_requiem", Vector2i(3, 2)), 2, true, 1)
	check(battle.unit_at(Vector2i(3, 2)).get("hp", 0) == 3, "new unit suffers damage")
	battle = fresh(1)
	troop(battle, "cairn_colossus", 4, 2, 2)
	troop(battle, "cairn_colossus", 3, 2, 2)
	var burst := resolve("simultaneous hits", battle, play(battle, "nova"), 1, true, 1)
	check(burst.get("sources", []).size() == 2, "two pulses remove shield and commander")
	check(burst.get("blast", []).size() == 14, "two overlapping five-wide crosses share four cells")
	for objective: bool in [false, true]:
		battle = fresh(0, "rivergate")
		if objective:
			check(battle.configure_objective({"cells": [[3, 4], [8, 4]], "required": 2, "round_limit": 8}).ok, "two bridges")
		troop(battle, "cairn_colossus", 4, 2, 3)
		battle.commander(1).pos = Vector2i(5, 2)
		battle.commander(1).hp = 1
		var simultaneous := resolve("both commanders fall", battle, play(battle, "nova"), 1, true, 1 if objective else 2)
		check(Fall.hint(simultaneous).contains("失利" if objective else "平局"), "campaign tiebreak or draw")

func test_traps() -> void:
	var battle := fresh()
	var stone := troop(battle, "cairn_colossus", 4, 2, 4)
	trap(battle, stone, "countercurrent_ward")
	var known := preview(battle, HERO)
	var enemy: Dictionary = battle.players[1]
	enemy.deck.append(enemy.hand.pop_back())
	enemy.hand.append(enemy.deck.pop_front())
	enemy.deck.reverse()
	check(known == preview(battle, HERO), "hidden opponent card identities and order cannot change a public preview")
	var protected := resolve("hidden ward", battle, HERO, 1, true)
	battle = fresh()
	troop(battle, "cairn_colossus", 4, 2, 4)
	trap(battle, battle.commander(1), "quiet_veil")
	var other := resolve("other trap", battle, HERO, 1, true, 1)
	check(protected == other and other.get("uncertain", false), "same hidden count means identical forecast despite opposite outcomes")
	check(Fall.hint(other).contains("伏设") and Fall.describe(other).contains("隐藏陷阱"), "unknown traps disclosed")
	battle = fresh()
	troop(battle, "cairn_colossus", 4, 2, 4)
	trap(battle, battle.commander(0), "countercurrent_ward")
	resolve("own spell ward", battle, HERO, 1, false)
	check(battle.commander(0).shield == 2, "friendly protection was considered")

func test_objectives() -> void:
	var battle := fresh(1)
	var escort := {"mode": "escort", "escort_start": [3, 2], "cells": [[8, 2]], "required": 1, "round_limit": 8}
	check(battle.configure_objective(escort).ok, "escort deployed")
	battle.escort_unit().hp = 3
	troop(battle, "cairn_colossus", 4, 2, 4)
	var loss := resolve("escort falls", battle, HERO, 2, false, 1)
	check(Fall.hint(loss).contains("失利") and not battle.commander(0).is_empty(), "defeat without commander death")
	battle = fresh()
	battle.commander(1).pos = Vector2i(4, 3)
	battle.commander(1).hp = 1
	var stone := troop(battle, "cairn_colossus", 4, 2, 1, 0)
	var cavalry := troop(battle, "cavalry", 5, 2, 5)
	cavalry.shield = 1
	var win := resolve("fall wins battle", battle, {"type": "attack", "unit_id": stone.id, "target": cavalry.pos}, 2, false, 0)
	check(Fall.hint(win).contains("获胜"), "victory after counterattack")
	battle = fresh()
	troop(battle, "quay_lantern", 4, 2, 2)
	var injured := troop(battle, "archer", 5, 2, 2)
	var healed := resolve("healing fall", battle, HERO, 1, false)
	if not healed.is_empty():
		check(healed.changes[0].net_loss == -1 and injured.hp == 3, "healing uses a negative net loss")

func run() -> void:
	test_hero()
	test_combat()
	test_cards_and_chains()
	test_traps()
	test_objectives()
	print("FALL PREVIEW: %d cases, %d checks, %d failures" % [cases, checks, failures])
	quit(0 if failures == 0 else 1)
