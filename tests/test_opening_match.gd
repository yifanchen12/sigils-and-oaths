extends SceneTree
## Full rules/AI lifecycle regression. These four fixed games are not balance evidence.

const Model = preload("res://scripts/battle.gd")
const AI = preload("res://scripts/opponent.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const Session = preload("res://scripts/campaign_session.gd")
const TURN_LIMIT: int = 120
const ACTION_LIMIT: int = 2000
const LOADOUT: Dictionary = {"vanguard": "quiet_net", "company": "shoal_arbalest", "reserve": "copper_boltline"}
var checks: int = 0
var failures: int = 0
var opening_played: Dictionary = {}
var opening_units_fallen: Dictionary = {}
var opening_traps_spent: Dictionary = {}
var all_traps_spent: Dictionary = {}
var traps_placed: Dictionary = {}
var reservations_drawn: Dictionary = {}

func _initialize() -> void: call_deferred("run")

func check(condition: bool, label: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)
	return condition

func checkpoint(battle: Battle, label: String) -> Battle:
	var before: Dictionary = Snapshot.capture(battle)
	var restored: Dictionary = Snapshot.restore(JSON.parse_string(JSON.stringify(before, "", true, true)))
	if not check(restored.ok, label + ": " + str(restored.get("message", "roundtrip"))): return null
	if not check(Snapshot.capture(restored.battle) == before, label + " preserves all rules state, RNG and audit IDs"): return null
	return restored.battle

func note_zones(battle: Battle, label: String, initial: Dictionary, reserved: Dictionary) -> void:
	for side: int in range(2):
		var in_deck: Dictionary = {}
		for card: Dictionary in battle.players[side].deck: in_deck[int(card.uid)] = true
		for uid: int in reserved.get(side, []):
			if not in_deck.has(uid): reservations_drawn[label + ":" + str(uid)] = true
		for card: Dictionary in battle.players[side].discard:
			var key: String = label + ":" + str(card.uid)
			if battle.definition(card.card_id).type == "trap":
				all_traps_spent[key] = true
				if initial.has(int(card.uid)) and traps_placed.has(key): opening_traps_spent[key] = true
			if initial.has(int(card.uid)) and card.has("unit_id"): opening_units_fallen[key] = true

func exercise(battle: Battle, label: String) -> Dictionary:
	var row: Dictionary = {"match": label, "seed": battle.match_seed, "blue": battle.deck(0).id, "red": battle.deck(1).id,
		"actions": 0, "turn": battle.turn, "winner": -1, "unfinished": true, "status": "error", "error": "", "objective": battle.objective.duplicate(true)}
	if not check(battle.opening_pending(), label + " uses actual preparation constructor"):
		row.error = "missing preparation"
		return row
	var initial: Dictionary = {}
	var reserved: Dictionary = {0: [], 1: []}
	for side: int in range(2):
		for uid: int in battle.opening.eligible_uids[side]: initial[uid] = true
		for reservation: Dictionary in battle.opening.reserved_draws[side]: reserved[side].append(int(reservation.uid))
	for side: int in range(2):
		var result: Dictionary = battle.confirm_opening(side, AI.choose_opening(battle, side))
		if not check(result.ok, label + " AI confirms side " + str(side)):
			row.error = str(result.get("message", "opening rejected"))
			return row
		battle = checkpoint(battle, label + " opening side " + str(side))
		if battle == null:
			row.error = "opening checkpoint failed"
			return row
	check(not battle.opening_pending() and battle.time_remaining == 90, label + " begins once with full clock")
	while battle.winner == -1 and battle.turn <= TURN_LIMIT and row.actions < ACTION_LIMIT:
		var side: int = battle.active_side
		var action: Dictionary = AI.choose(battle)
		var is_trap: bool = action.type == "play" and battle.definition(battle.hand_card(side, int(action.card_uid)).card_id).type == "trap"
		var result: Dictionary = battle.apply_action(action)
		if not check(result.ok, label + " actual AI action accepted at " + str(row.actions)):
			row.error = str(result.get("message", "action rejected"))
			break
		row.actions += 1
		if is_trap: traps_placed[label + ":" + str(action.card_uid)] = true
		if action.type == "play" and initial.has(int(action.card_uid)):
			opening_played[label + ":" + str(action.card_uid)] = true
		note_zones(battle, label, initial, reserved)
		# Validate every single actual action, including terminal damage/cleanup.
		var valid: Dictionary = Snapshot.validate(Snapshot.capture(battle))
		if not check(valid.ok, label + " snapshot after action %d: %s" % [row.actions, valid.get("message", "valid")]):
			row.error = str(valid.get("message", "invalid snapshot"))
			break
		# Continue from real JSON decoding each new turn and after every original-hand play.
		if battle.active_side != side or (action.type == "play" and initial.has(int(action.card_uid))) or battle.winner != -1:
			var restored: Battle = checkpoint(battle, label + " action " + str(row.actions))
			if restored == null:
				row.error = "continued checkpoint failed"
				break
			battle = restored
		if int(row.actions) % 32 == 0: await process_frame
	row.winner = battle.winner
	row.turn = battle.turn
	row.unfinished = battle.winner == -1
	row.status = "error" if not row.error.is_empty() else ("finished" if not row.unfinished else ("turn_limit" if battle.turn > TURN_LIMIT else "action_limit"))
	row["final_objective"] = battle.objective.duplicate(true)
	return row

func run() -> void:
	var rows: Array[Dictionary] = []
	var fixtures: Array[Dictionary] = [
		{"seed": 68011, "blue": "balanced", "red": "ambush"},
		{"seed": 68012, "blue": "ambush", "red": "balanced"},
		{"seed": 68013, "blue": "ambush", "red": "ambush"},
	]
	for spec: Dictionary in fixtures:
		var battle: Battle = Model.new(spec.seed, "greenwood", "warden", "pyromancer", spec.blue, spec.red, 90, {}, true)
		var row: Dictionary = await exercise(battle, "%s-v-%s-%d" % [spec.blue, spec.red, spec.seed])
		rows.append(row)
		print("OPENING MATCH ", JSON.stringify(row))
	var catalog = Session.Campaign.new()
	var setup: Dictionary = catalog.index.scenarios.c17_screen.duplicate(true)
	var prepared: Dictionary = Session.create_encounter(setup, "", LOADOUT, Session.Difficulty.STANDARD, true)
	if check(prepared.ok, "real bonus scenario with all three authored armory slots constructs"):
		var actual_cells: Array[Vector2i] = []
		var expected_cells: Array[Vector2i] = []
		for cell: Variant in prepared.battle.objective.cells: actual_cells.append(Model.ControlObjective.position(cell))
		for cell: Variant in setup.control.cells: expected_cells.append(Model.ControlObjective.position(cell))
		check(prepared.battle.objective.mode == "relay" and actual_cells == expected_cells and prepared.battle.objective.required == setup.control.required and prepared.battle.objective.round_limit == setup.control.round_limit, "campaign's actual relay cells, goal and deadline retained")
		check(prepared.battle.opening.reserved_draws[0].size() == 3, "all three armory reservations persist")
		check(prepared.battle.players[0].hand.any(func(card: Dictionary) -> bool: return card.card_id == setup.bonus_card and not prepared.battle.opening.eligible_uids[0].has(int(card.uid))), "authored bonus remains outside mulligan entitlement")
		var row: Dictionary = await exercise(prepared.battle, "campaign-c17_screen-all-armory")
		rows.append(row)
		print("OPENING MATCH ", JSON.stringify(row))
	check(rows.size() == 4, "all four fixtures exercised")
	check(not opening_played.is_empty(), "original opening entities actually played and saved")
	check(not opening_units_fallen.is_empty(), "original opening troops actually died and remained saveable")
	check(not opening_traps_spent.is_empty(), "original opening traps actually reached discard and remained saveable")
	check(not reservations_drawn.is_empty(), "reserved armory entities actually left deck and remained saveable")
	var unfinished: int = rows.filter(func(row: Dictionary) -> bool: return row.unfinished).size()
	print("OPENING MATCH COVERAGE ", JSON.stringify({"opening_played": opening_played.size(), "opening_units_fallen": opening_units_fallen.size(), "opening_traps_placed_then_discarded": opening_traps_spent.size(), "all_traps_discarded": all_traps_spent.size(), "reservations_drawn": reservations_drawn.size()}))
	print("OPENING MATCH: %d checks, %d failures | matches %d | unfinished %d | turn_limit %d | action_limit %d | fixed-fixture regression, not balance evidence" % [checks, failures, rows.size(), unfinished, TURN_LIMIT, ACTION_LIMIT])
	quit(1 if failures else 0)
