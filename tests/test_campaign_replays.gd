extends SceneTree
const Model = preload("res://scripts/battle.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const CardNames = preload("res://scripts/card_names.gd")
const PATH: String = "res://tests/fixtures/campaign_v017_replays.json"
var checks: int = 0
var failures: int = 0
func _initialize() -> void: call_deferred("run")
func check(value: bool, label: String) -> void:
	checks += 1
	if not value: failures += 1; push_error(label)
static func action_from(raw: Dictionary) -> Dictionary:
	var action: Dictionary = raw.duplicate(true)
	if action.get("target") is Array: action.target = Vector2i(int(action.target[0]), int(action.target[1]))
	for key: String in ["card_uid", "unit_id"]:
		if action.has(key): action[key] = int(action[key])
	return action
static func state_without_clock(battle: RefCounted) -> Dictionary:
	var state: Dictionary = Snapshot.capture(battle)
	state.erase("time_remaining")
	return JSON.parse_string(JSON.stringify(state, "", true, true))

static func terminal_log_ok(battle: Battle) -> bool:
	if battle.winner < 0 or battle.log_lines.is_empty(): return false
	if battle.winner == 2 or (Model.ControlObjective.is_escort(battle.objective) and battle.escort_unit().is_empty()):
		return battle.log_lines.back() == battle.result_reason()
	if battle.commander(0).is_empty() or battle.commander(1).is_empty():
		return battle.log_lines.back() == "%s取得胜利！" % battle.side_name(battle.winner)
	return not battle.objective.is_empty() and battle.log_lines.back() == battle.result_reason()

## Through 0.73.2 a terminal draw or objective check appended a spurious turn
## header. Reconstruct that exact old write on the *comparison copy* only.
## A full 80-line ring lost one leading entry. Every recorded line must match.
static func project_legacy_turn_log(battle: Battle, actual: Dictionary, recorded: Dictionary, trace: Array) -> bool:
	if trace.is_empty() or recorded.log.size() < 2 or not terminal_log_ok(battle): return false
	var last: Dictionary = trace.back()
	if last.action.type != "end_turn" or int(last.side) != 1 - battle.active_side or int(last.turn_after) != battle.turn: return false
	var player: Dictionary = battle.players[battle.active_side]
	var header := "%s回合 · 法力 %d/%d" % [battle.side_name(battle.active_side), player.mana, player.max_mana]
	if recorded.log.back() != header or recorded.log[-2] != actual.log.back(): return false
	actual.log.append(header)
	if actual.log.size() > 80: actual.log.pop_front()
	return true

func run() -> void:
	var source: String = PATH
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--fixture="): source = arg.trim_prefix("--fixture=")
	var report: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source))
	var catalog: RefCounted = Campaign.new()
	var wins: int = 0
	var moves: int = 0
	var expected_ids: Array = []
	var coverage: String = report.get("coverage", "all_scenarios")
	check(coverage in ["all_scenarios", "objective_scenarios", "selected_scenarios"], "fixture declares a recognized coverage scope")
	if coverage == "selected_scenarios":
		expected_ids = report.get("scenario_ids", [])
		check(not expected_ids.is_empty(), "selected scope names at least one scenario")
		var seen: Dictionary = {}
		for id: String in expected_ids:
			check(catalog.index.scenarios.has(id) and not seen.has(id), "selected scenario exists and is not duplicated")
			seen[id] = true
	else:
		for id: String in catalog.index.scenarios:
			if coverage != "objective_scenarios" or catalog.index.scenarios[id].has("control"): expected_ids.append(id)
	# Freeze "all" at the authored catalog, independently checked against
	# data/campaign.json in d64f264, d6a9695, 3799941 and 4a71046. New suites
	# continue to require every current scenario for the declared scope.
	var fixture: String = source.get_file().get_basename()
	if fixture == "campaign_v018_cautious":
		check(coverage == "objective_scenarios", "original objective scope")
		expected_ids = ["c02_relief_bridge", "c02_seed_bridge", "c03_vent"]
	elif fixture in ["campaign_v023_before", "campaign_v023_selfplay", "campaign_v027_before", "campaign_v027_selfplay", "campaign_v028_selfplay"]:
		check(coverage == "all_scenarios", "original catalog scope")
		expected_ids = ["c01_road", "c01_river", "c01_bridge", "c02_relief_bridge", "c02_seed_bridge", "c02_dispatch", "c03_vent", "c03_ridge", "c04_dock", "c04_pump", "c05_nursery", "c05_channel", "c06_court"]
		if not fixture.begins_with("campaign_v023"): expected_ids.append_array(["c08_isolate", "c08_buffer"])
	var recorded_ids: Array = report.games.map(func(row: Dictionary): return row.scenario)
	expected_ids.sort(); recorded_ids.sort()
	check(expected_ids == recorded_ids, "every scenario in the declared suite has exactly one trace including losses")
	if failures > 0: quit(1); return
	for row: Dictionary in report.games:
		var config: Dictionary = catalog.index.scenarios[row.scenario]
		var recorded: Dictionary = row.final
		var blue: Dictionary = recorded.players[0]
		var red: Dictionary = recorded.players[1]
		# A historical trace starts with its recorded scenario setup; later briefings may field another army.
		var battle: Battle = Model.new(int(recorded.match_seed), recorded.map_id, blue.hero_id, red.hero_id, blue.deck_id, red.deck_id, recorded.turn_time_limit)
		battle.tactics_revision = int(recorded.get("tactics_revision", 1))
		if not red.identity.is_empty(): battle.set_commander_identity(1, red.identity.name, red.identity.portrait)
		# The archived pump duels predate the rider and account for exactly
		# the starting deck. Injecting her would also shift every later UID.
		var legacy_pump: bool = row.scenario == "c04_pump" and int(blue.card_total) == int(battle.players[0].card_total)
		if config.has("bonus_card") and not legacy_pump:
			check(battle.add_generated_card(0, str(config.bonus_card)), "authored starting card appears in the replay")
		if not recorded.objective.is_empty(): battle.configure_objective(Model.ControlObjective.config(recorded.objective))
		for step: Dictionary in row.trace:
			check(battle.active_side == int(step.side) and battle.winner == -1, "recorded action belongs to current live turn")
			battle.advance_clock(float(step.elapsed))
			var outcome: Dictionary = battle.apply_action(action_from(step.action))
			check(outcome.ok and battle.turn == int(step.turn_after), "replay action accepted by canonical rules")
			if not outcome.ok: break
			moves += 1
		var expected: Dictionary = row.final.duplicate(true)
		if int(expected.version) < Snapshot.VERSION:
			var migrated: Dictionary = Snapshot.restore(expected)
			check(migrated.ok, "historical fixture uses the explicit additive expansion migration")
			if not migrated.ok: continue
			expected = Snapshot.capture(migrated.battle)
			expected = JSON.parse_string(JSON.stringify(expected, "", true, true))
			# Before version 11 the combo marker was not serialized. Infer its
			# expected value from the recorded commands, never from the replay.
			if int(recorded.version) < 11:
				for step: Dictionary in row.trace:
					if step.action.type == "play" and int(step.turn_after) == int(recorded.turn) and int(step.side) == int(recorded.active_side):
						expected["hand_played_this_turn"] = true
						break
			# Old saves preserve the original log verbatim, but replaying the same
			# actions prints today's card names. Translate only the expected prose.
			for index: int in range(expected.log.size()):
				expected.log[index] = CardNames.display_text(expected.log[index])
		check(absf(battle.time_remaining - float(expected.time_remaining)) < 0.00001, "recorded action cadence preserves clock")
		expected.erase("time_remaining")
		check(terminal_log_ok(battle), "the last battle log entry announces the result")
		var actual := state_without_clock(battle)
		if int(recorded.version) == 2: project_legacy_turn_log(battle, actual, expected, row.trace)
		check(actual == expected, "entire final state including cards, units, RNG and objective reproduces")
		check(battle.winner == int(row.winner), "reported result is actual rules result")
		check(Snapshot.validate(Snapshot.capture(battle)).ok, "final full save is valid")
		if battle.winner == 0: wins += 1
	print("CAMPAIGN REPLAY CHECKS: %d | FAILURES: %d | ACTIONS: %d | PLAYER_POLICY_WINS: %d/%d" % [checks, failures, moves, wins, report.games.size()])
	quit(0 if failures == 0 else 1)
