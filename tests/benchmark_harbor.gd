extends SceneTree
## Replayable chapter 4 diagnostic. Run in the project with --headless --script
## res://tests/benchmark_harbor.gd. Only blue's policy and the match seed vary
## by default. Optional --cases=<json> supplies scenario-specific trial settings.
## Report every game separately. These deterministic policies are not players.
const Session = preload("res://scripts/campaign_session.gd")
const AI = preload("res://scripts/opponent.gd")
const Focus = preload("res://tests/fixtures/bridge_focus_pilot.gd")
const Cautious = preload("res://tests/fixtures/campaign_pilot.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const PILOTS := {"base": AI, "focus": Focus, "cautious": Cautious}
const SCENARIOS := ["c04_dock", "c04_pump"]
const SEEDS := [74101, 74102, 74103, 74104, 74105, 74106, 74107, 74108]

func _initialize() -> void:
	call_deferred("run")

func play(setup: Dictionary, pilot: Script, options: Dictionary) -> Dictionary:
	var outcome := Session.create_encounter(setup, options.get("request", ""), {}, Session.Difficulty.STANDARD, true)
	if not outcome.ok: return {}
	var battle: Battle = outcome.battle
	for side: int in [0, 1]:
		var swaps := AI.choose_opening(battle, side)
		if not battle.confirm_opening(side, swaps).ok: return {}
	var hand: Array[String] = []
	for card: Dictionary in battle.players[0].hand: hand.append(card.card_id)
	var moves := 0
	var fatigue_turn := 0
	var fatigue_death := false
	var peak := 0
	var early_hp: Array[int] = []
	while battle.winner == -1 and moves < 1000:
		var side := battle.active_side
		var actor: Script = pilot if side == 0 else AI
		var action: Dictionary = actor.choose(battle)
		var previous := [battle.players[0].fatigue, battle.players[1].fatigue]
		battle.advance_clock(0.35)
		if side != battle.active_side or not battle.apply_action(action).ok: return {}
		moves += 1
		for team: int in [0, 1]:
			if battle.players[team].fatigue > previous[team]:
				if fatigue_turn == 0: fatigue_turn = battle.turn
				if battle.winner == 1 - team and battle.commander(team).is_empty(): fatigue_death = true
		if not battle.objective.is_empty(): peak = maxi(peak, int(battle.objective.streak))
		if battle.turn == 21 and early_hp.is_empty():
			for team: int in [0, 1]: early_hp.append(int(battle.commander(team).get("hp", 0)))
	if battle.winner == -1 or not Snapshot.validate(Snapshot.capture(battle)).ok: return {}
	var cause: String = "fatigue" if fatigue_death else "commander"
	if not battle.commander(0).is_empty() and not battle.commander(1).is_empty():
		cause = "secured" if battle.winner == 0 else "deadline"
	return {"winner": battle.winner, "turn": battle.turn, "actions": moves, "cause": cause,
		"first_fatigue": fatigue_turn, "opening": hand, "peak": peak, "hp_after_10_rounds": early_hp}

func run() -> void:
	var cases: Dictionary = {}
	var seeds: Array = SEEDS
	var pilots: Array = PILOTS.keys()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--cases="):
			var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(arg.trim_prefix("--cases=")))
			cases = config.cases
			seeds = config.get("seeds", SEEDS)
			pilots = config.get("pilots", pilots)
	if cases.is_empty():
		for id: String in SCENARIOS: cases[id] = {"scenario": id}
	var index: Dictionary = Session.Campaign.new().index.scenarios
	var games := 0
	for offset: int in range(-1, seeds.size()):
		for label: String in cases:
			var options: Dictionary = cases[label]
			var scenario: String = options.scenario
			if scenario not in SCENARIOS: quit(1); return
			var setup: Dictionary = index[scenario].duplicate(true)
			setup.merge(options.get("setup", {}), true)
			if offset >= 0: setup.seed = int(seeds[offset])
			for pilot: String in pilots:
				if not PILOTS.has(pilot): quit(1); return
				var row := play(setup, PILOTS[pilot], options)
				if row.is_empty():
					push_error("Invalid trial %s, %s, %s" % [label, setup.seed, pilot])
					quit(1)
					return
				row.merge({"case": label, "scenario": scenario, "seed": int(setup.seed), "authored": offset == -1, "pilot": pilot})
				print("HARBOR ", JSON.stringify(row))
				games += 1
				await process_frame
	print("HARBOR GAMES: %d" % games)
	quit(0 if games > 0 and games == cases.size() * (seeds.size() + 1) * pilots.size() else 1)
