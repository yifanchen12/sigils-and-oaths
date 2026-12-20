extends SceneTree
## A diagnostic, not a claim that heuristic-AI win rates equal human balance.
## Add -- --map 0 --seeds 307,619 --output user://matches.json to run one shard.
## Use --deck PRESET to give both sides the same preset (default: balanced).
## Give concurrent processes separate output paths or isolated user directories.

const BattleModel = preload("res://scripts/battle.gd")
const EnemyAI = preload("res://scripts/opponent.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")

func _initialize() -> void:
	call_deferred("run")

func _settings(args: PackedStringArray) -> Dictionary:
	var options: Dictionary = {}
	if args.size() % 2: return {}
	for i: int in range(0, args.size(), 2):
		var key: String = args[i]
		if key not in ["--map", "--seeds", "--deck", "--output"] or options.has(key) or args[i + 1].is_empty(): return {}
		options[key] = args[i + 1]
	var deck_id: String = options.get("--deck", "balanced")
	var preset: Dictionary = BattleModel.DECKS.find(deck_id)
	# DeckData.find falls back to the first deck for unknown IDs.
	if preset.id != deck_id or not BattleModel.DECKS.validate_counts(preset.cards, BattleModel.CATALOG.cards).is_empty(): return {}
	var available: Array[Dictionary] = BattleModel.MAPS.available()
	var maps: Array[Dictionary] = []
	for i: int in range(available.size()):
		if not options.has("--map") or options["--map"] in [str(i), available[i].id]:
			maps.append(available[i])
	if maps.is_empty(): return {}
	var seeds: Array[int] = []
	for value: String in options.get("--seeds", "307,619").split(","):
		var number := int(value)
		if not value.is_valid_int() or str(number) != value or number < 0 or number > 2147483647 or number in seeds: return {}
		seeds.append(number)
	if seeds.is_empty(): return {}
	var output: String = "res://docs/balance-v08-positioning.json" if args.is_empty() else "user://matches.json"
	return {"maps": maps, "seeds": seeds, "deck": deck_id, "output": options.get("--output", output)}

func run() -> void:
	var settings: Dictionary = _settings(OS.get_cmdline_user_args())
	if settings.is_empty():
		push_error("Expected [--map INDEX_OR_ID] [--seeds 307,619] [--deck PRESET] [--output FILE]")
		quit(2)
		return
	var reports: Array[Dictionary] = []
	var totals: Dictionary = {}
	var blue_wins: int = 0
	for hero: Dictionary in BattleModel.HEROES.heroes:
		totals[hero.id] = {"games": 0, "wins": 0, "hero_skills": 0, "weather_cards": 0}
	var pairs: Array = [["warden", "pyromancer"], ["pyromancer", "grove"], ["grove", "warden"]]
	for map: Dictionary in settings.maps:
		for pair: Array in pairs:
			for match_seed: int in settings.seeds:
				for reverse_order: bool in [false, true]:
					var blue: String = pair[1] if reverse_order else pair[0]
					var red: String = pair[0] if reverse_order else pair[1]
					var game: Battle = BattleModel.new(match_seed, map.id, blue, red, settings.deck, settings.deck)
					var actions: int = 0
					var skills: Array[int] = [0, 0]
					var weather: Array[int] = [0, 0]
					var final_action: String = ""
					while game.winner == -1 and actions < 1200:
						var side: int = game.active_side
						var action: Dictionary = EnemyAI.choose(game)
						if action.type == "hero": skills[side] += 1
						if action.type == "play":
							var instance: Dictionary = game.hand_card(side, action.card_uid)
							if game.definition(instance.card_id).type == "environment": weather[side] += 1
						var result: Dictionary = game.apply_action(action)
						if not result.ok:
							push_error("Illegal benchmark action: " + result.message)
							quit(1)
							return
						final_action = action.type
						actions += 1
					if game.winner == -1:
						push_error("Benchmark game did not terminate")
						quit(1)
						return
					if game.winner == 0: blue_wins += 1
					for side: int in range(2):
						var key: String = blue if side == 0 else red
						totals[key].games += 1
						if game.winner == side: totals[key].wins += 1
						totals[key].hero_skills += skills[side]
						totals[key].weather_cards += weather[side]
					var row := {"map": map.id, "seed": match_seed, "blue": blue, "red": red, "winner": game.winner,
						"turn": game.turn, "actions": actions, "skills": skills, "weather": weather, "final_action": final_action,
						"last_events": game.log_lines.slice(-3)}
					if settings.deck != "balanced": row["deck"] = settings.deck
					reports.append(row)
	var report: Dictionary = {"note": "Heuristic AI diagnostic with balanced decks, all hero pairings and mirrored sides.",
		"version": ProjectSettings.get_setting("application/config/version"), "rules": Snapshot.rules_signature(),
		"matches": reports.size(), "first_player_wins": blue_wins, "heroes": totals, "games": reports}
	if settings.deck != "balanced":
		report.note = "Heuristic AI diagnostic with mirrored preset decks, all hero pairings and mirrored sides."
	var file: FileAccess = FileAccess.open(settings.output, FileAccess.WRITE)
	if file == null:
		push_error("Cannot save balance report")
		quit(1)
		return
	file.store_string(JSON.stringify(report, "\t"))
	file.flush()
	if file.get_error() != OK:
		push_error("Cannot write balance report")
		quit(1)
		return
	file.close()
	print("BALANCE MATCHES: ", reports.size(), " | FIRST PLAYER WINS: ", blue_wins)
	for hero_id: String in totals:
		print(hero_id, ": ", totals[hero_id])
	quit(0)
