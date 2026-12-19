extends SceneTree
## Replay complete campaign reports from benchmark_campaign_continuous.gd.
## godot --headless --path . --script tests/test_continuous_replays.gd -- [--legacy-mana] report1.json report2.json ...
## Use --legacy-mana only for recordings made through 0.73.2.
const Replay = preload("res://tests/test_campaign_replays.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
var actions := 0
var reloads := 0
var wins := 0
var losses := 0
var draws := 0
var legacy_headers := 0
var legacy_mode := false

func _initialize() -> void: call_deferred("run")

func reject(reason: String) -> bool:
	push_error(reason)
	return false

func snapshot(battle: Battle) -> Dictionary:
	return JSON.parse_string(JSON.stringify(Snapshot.capture(battle), "", true, true))

func replay(row: Dictionary) -> bool:
	var start: Dictionary = Snapshot.restore(row.initial_after_opening)
	if not start.ok: return reject("opening save failed to restore")
	var battle: Battle = start.battle
	if snapshot(battle) != row.initial_after_opening or battle.winner != -1 or battle.opening_pending():
		return reject("opening state mismatch")
	var index := 0
	var checkpoint := int(row.reload_at_action)
	if checkpoint != -1 and (checkpoint <= 0 or checkpoint >= row.trace.size()):
		return reject("invalid mid-battle checkpoint")
	for step: Dictionary in row.trace:
		index += 1
		if battle.active_side != int(step.side) or battle.winner != -1 or battle.advance_clock(float(step.elapsed)):
			return reject("action %d has an invalid side, terminal state or expired clock" % index)
		var result: Dictionary = battle.apply_action(Replay.action_from(step.action))
		if not result.ok or battle.turn != int(step.turn_after):
			return reject("action %d failed or changed the wrong turn" % index)
		actions += 1
		if index == checkpoint:
			var saved := snapshot(battle)
			var resumed: Dictionary = Snapshot.restore(saved)
			if not resumed.ok or snapshot(resumed.battle) != saved: return reject("mid-battle reload mismatch")
			battle = resumed.battle
			reloads += 1
		if battle.winner != -1 and step.action.type == "end_turn" and result.message != battle.log_lines.back():
			return reject("end_turn returned a different message from the log")
	if index != int(row.actions) or battle.turn != int(row.turn) or battle.winner != int(row.winner):
		return reject("action count, final turn or winner differs")
	if not Replay.terminal_log_ok(battle): return reject("battle log does not end in the result")
	var actual := snapshot(battle)
	if not Snapshot.validate(actual).ok: return reject("invalid final save")
	if legacy_mode and Replay.project_legacy_turn_log(battle, actual, row.final, row.trace):
		legacy_headers += 1
	if actual != row.final:
		for key: String in row.final:
			if not actual.has(key) or actual[key] != row.final[key]: return reject("final mismatch in " + key)
		return reject("unexpected final fields")
	match battle.winner:
		0: wins += 1
		1: losses += 1
		2: draws += 1
		_: return reject("unfinished battle")
	return true

func run() -> void:
	var reports := 0
	for path: String in OS.get_cmdline_user_args():
		if path == "--legacy-mana" and reports == 0:
			legacy_mode = true
			continue
		var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if (not source is Dictionary or source.get("coverage") != "continuous_campaign"
				or source.get("failures") != 0 or source.get("reached_authored_end") != true
				or not source.get("games") is Array or source.games.is_empty()):
			reject("invalid campaign report " + path.get_file())
			quit(1)
			return
		var attempted := 0
		for row: Variant in source.games:
			attempted += 1
			if not row is Dictionary or replay(row) != true:
				reject("%s game %d" % [path.get_file(), attempted])
				quit(1)
				return
		print("Replayed %s | games %d | SHA256 %s" % [path.get_file(), attempted, FileAccess.get_sha256(path)])
		reports += 1
	if reports == 0:
		reject("pass one or more continuous campaign JSON paths after --")
		quit(1)
		return
	print("CONTINUOUS REPLAY | REPORTS %d | GAMES %d | ACTIONS %d | RELOADS %d | WINS %d | LOSSES %d | DRAWS %d | LEGACY HEADERS %d" % [reports, wins + losses + draws, actions, reloads, wins, losses, draws, legacy_headers])
	quit(0)
