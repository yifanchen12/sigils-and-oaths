extends SceneTree
## Chapter 8 diagnostic. Only the blue pilot, opening exchange and difficulty
## vary. This does not estimate human win rates or change campaign difficulty.
const Session = preload("res://scripts/campaign_session.gd")
const Campaign = preload("res://scripts/campaign.gd")
const AI = preload("res://scripts/opponent.gd")
const Focus = preload("res://tests/fixtures/sunspire_focus_pilot.gd")
const EXCHANGES := {"none": 0, "healer": 1, "second_mage": 1, "both_mages": 2}

func _initialize() -> void:
	call_deferred("run")

func exchange_ids(battle: Battle, plan: String) -> Array[int]:
	var remove: Array[int] = []
	var mages := 0
	for card: Dictionary in battle.opening_eligible(0):
		if card.card_id == "healer" and plan == "healer":
			remove.append(card.uid)
		if card.card_id == "mage":
			mages += 1
			if plan == "both_mages" or (plan == "second_mage" and mages == 2):
				remove.append(card.uid)
	return remove

func play(setup: Dictionary, difficulty: String, pilot: String, plan: String) -> Dictionary:
	var result: Dictionary = Session.create_encounter(setup, "", {}, difficulty, true)
	if not result.ok: return {}
	var battle: Battle = result.battle
	var remove := exchange_ids(battle, plan)
	if remove.size() != EXCHANGES[plan] or not battle.confirm_opening(0, remove).ok: return {}
	var red: Array[int] = AI.choose_opening(battle, 1)
	if not battle.confirm_opening(1, red).ok: return {}
	var hand: Array[String] = []
	for instance: Dictionary in battle.players[0].hand: hand.append(instance.card_id)
	var moves := 0
	var peak := 0
	while battle.winner == -1 and moves < 1000:
		var side := battle.active_side
		var action: Dictionary = Focus.choose(battle) if side == 0 and pilot == "focus" else AI.choose(battle)
		battle.advance_clock(0.35)
		if side != battle.active_side or not battle.apply_action(action).ok: return {}
		moves += 1
		peak = maxi(peak, battle.objective.streak)
	if battle.winner == -1: return {}
	return {"mode": difficulty, "pilot": pilot, "exchange": plan, "hand": hand, "streak": peak,
		"winner_side": battle.winner, "turn": battle.turn, "actions": moves, "red_swaps": red}

func run() -> void:
	var setup: Dictionary = Campaign.new().index.scenarios.c08_isolate.duplicate(true)
	# The school escort route contributes a fixed, ineligible card.
	setup.bonus_card = "lantern_stretcher"
	var hands := {}
	var reference_red: Array[int] = []
	var games := 0
	for pilot: String in ["focus", "base"]:
		for mode: String in ["standard", "story"]:
			for plan: String in EXCHANGES:
				var row := play(setup, mode, pilot, plan)
				if row.is_empty():
					push_error("Invalid opening or interrupted match for %s / %s / %s" % [pilot, mode, plan])
					quit(1)
					return
				if games == 0: reference_red.assign(row.red_swaps)
				if hands.get(plan, row.hand) != row.hand or reference_red != row.red_swaps:
					push_error("Starting hand or opposing exchange differs within the comparison")
					quit(1)
					return
				hands[plan] = row.hand
				print("ISOLATE ", JSON.stringify(row))
				games += 1
				await process_frame
	print("ISOLATE GAMES: %d | SEED: %d" % [games, setup.seed])
	quit(0 if games == 16 else 1)
