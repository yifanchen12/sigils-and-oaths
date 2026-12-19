extends SceneTree

const Model = preload("res://scripts/battle.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const Requisition = preload("res://scripts/campaign_requisition.gd")
var checks: int = 0
var failures: int = 0

func _initialize() -> void: call_deferred("run")
func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition: failures += 1; push_error(label)

func fresh(seed_value: int = 43) -> RefCounted:
	return Model.new(seed_value, "greenwood", "warden", "pyromancer", "balanced", "balanced", 90, {}, true)

func uids(cards: Array) -> Array[int]:
	var result: Array[int] = []
	for card: Dictionary in cards: result.append(int(card.uid))
	return result

func all_uids(battle: RefCounted) -> Array[int]:
	var result: Array[int] = []
	for player: Dictionary in battle.players:
		for zone: String in ["deck", "hand", "discard"]: result.append_array(uids(player[zone]))
	result.sort()
	return result

func roundtrip(battle: RefCounted) -> Dictionary:
	return Snapshot.restore(JSON.parse_string(JSON.stringify(Snapshot.capture(battle), "", true, true)))

func unchanged_rejection(battle: RefCounted, side: int, selected: Array, label: String) -> void:
	var before: Dictionary = Snapshot.capture(battle)
	check(not battle.confirm_opening(side, selected).ok, label + " rejected")
	check(Snapshot.capture(battle) == before, label + " leaves state, RNG and logs unchanged")

func test_initial_and_gate() -> void:
	var battle: RefCounted = fresh()
	var direct: RefCounted = Model.new(43)
	var actual: Dictionary = Snapshot.capture(battle)
	actual.opening = {}
	check(actual == Snapshot.capture(direct), "preparation preserves existing opening hands, resources and turn-start effects")
	check(battle.players[0].hand.size() == 5 and battle.players[1].hand.size() == 6, "opening totals stay five and six")
	check(battle.opening_eligible(0).size() == 5 and battle.opening_eligible(1).size() == 5, "initiative excluded from five eligible entities")
	check(battle.get_legal_actions(0).is_empty() and battle.get_legal_actions(1).is_empty(), "preparation offers no ordinary actions")
	battle.last_combat = {"test": "preserved"}
	var before: Dictionary = Snapshot.capture(battle)
	for action: Dictionary in [{"type": "end_turn"}, {"type": "play", "target": Vector2i.ZERO}, {"type": "move", "target": Vector2i.ZERO}, {"type": "attack", "target": Vector2i.ZERO}, {"type": "hero", "target": Vector2i.ZERO}, {"type": "unit_skill", "target": Vector2i.ZERO}]:
		check(not battle.apply_action(action).ok, "blocked pending action " + action.type)
	check(not battle.end_turn().ok and not battle.advance_clock(999), "direct end-turn and timeout blocked")
	check(Snapshot.capture(battle) == before and battle.last_combat == {"test": "preserved"}, "blocked actions change no state or feedback")
	check(not direct.opening_pending() and not direct.get_legal_actions(0).is_empty(), "model fixtures may still start immediately")
	unchanged_rejection(direct, 0, [], "immediate-start cannot request preparation later")
	check(not battle.has_method("begin_opening"), "no API can reopen preparation mid-match")
	var resource_before: Array = [battle.players[0].mana, battle.players[0].max_mana, battle.players[1].mana, battle.players[1].max_mana]
	check(battle.confirm_opening(1, []).ok and battle.opening_pending(), "red may confirm independently before active side")
	unchanged_rejection(battle, 1, [], "second red confirmation")
	check(battle.confirm_opening(0, []).ok and not battle.opening_pending(), "two zero-card confirmations begin action")
	check(battle.time_remaining == 90 and battle.turn == 1 and battle.active_side == 0, "full first-turn time and parity preserved")
	check([battle.players[0].mana, battle.players[0].max_mana, battle.players[1].mana, battle.players[1].max_mana] == resource_before, "confirm does not charge mana or repeat turn-start gain")
	check(battle.players[0].hand == direct.players[0].hand and battle.players[1].hand == direct.players[1].hand and battle.rng.state == direct.rng.state, "zero swaps neither redraw nor shuffle")
	check(not battle.advance_clock(1.25) and battle.time_remaining == 88.75, "clock resumes only after both confirmations")
	unchanged_rejection(battle, 0, [], "complete phase cannot reopen")
	check(battle.end_turn().ok and battle.turn == 2 and battle.active_side == 1 and battle.players[1].hand.size() == 7, "next turn draws exactly one card")

func test_invalid_and_extra_cards() -> void:
	var battle: RefCounted = fresh()
	var uid: int = int(battle.players[0].hand[0].uid)
	for selected: Array in [[uid, uid], [-1], [0], [999999], [true], ["1"], [1.25], [NAN], [INF], [battle.players[1].hand[0].uid], [battle.players[0].deck[0].uid], [uid, 999999]]:
		unchanged_rejection(battle, 0, selected, "invalid UID list " + str(selected))
	unchanged_rejection(battle, -1, [], "invalid negative side")
	unchanged_rejection(battle, 2, [], "invalid third side")
	var initiative: Dictionary = {}
	for instance: Dictionary in battle.players[1].hand:
		if instance.card_id == "initiative": initiative = instance
	unchanged_rejection(battle, 1, [initiative.uid], "generated initiative")
	check(battle.add_generated_card(0, "sword"), "campaign bonus ordinary card added")
	var bonus_uid: int = int(battle.players[0].hand.back().uid)
	unchanged_rejection(battle, 0, [bonus_uid], "campaign bonus outside frozen eligibility")
	check(battle.opening_eligible(0).size() == 5 and roundtrip(battle).ok, "bonus preserves five eligible identities and saves")
	var eligible_copy: Array[Dictionary] = battle.opening_eligible(0)
	eligible_copy[0].card_id = "initiative"
	check(battle.players[0].hand[0].card_id != "initiative", "eligibility query cannot mutate actual cards")
	var setup: Dictionary = {"deck": "balanced", "requisition": {"replace": battle.players[0].hand[0].card_id, "offers": ["glassroad_runner"]}}
	var requisitioned: Dictionary = Requisition.apply(battle, setup, "glassroad_runner")
	check(requisitioned.ok and battle.hand_card(0, uid).card_id == "glassroad_runner", "requisition retains initial entity UID")
	check(battle.confirm_opening(0, [uid]).ok and battle.hand_card(0, bonus_uid).card_id == "sword", "requisition entity can swap while bonus stays")
	check(roundtrip(battle).ok, "requisition and bonus partial confirmation roundtrip")

func test_swaps_conservation_and_rng() -> void:
	for seed_value: int in range(1, 21):
		var battle: RefCounted = fresh(seed_value)
		var twin: RefCounted = fresh(seed_value)
		var before: Array[int] = all_uids(battle)
		var counts: Array = [battle.players[0].card_total, battle.players[1].card_total]
		for side: int in range(2):
			var selected: Array[int] = uids(battle.opening_eligible(side))
			var expected: Array[int] = []
			for index: int in range(selected.size()): expected.append(int(battle.players[side].deck[-1 - index].uid))
			var swapped: Dictionary = battle.confirm_opening(side, selected)
			selected.reverse()
			check(swapped.ok and twin.confirm_opening(side, selected).ok, "all five swappable seed/side %d/%d" % [seed_value, side])
			check(swapped.drawn_uids == expected, "replacements come from original deck in hand order")
			for uid: int in selected: check(not uids(battle.players[side].hand).has(uid), "same entity never immediately redrawn")
		check(all_uids(battle) == before and [battle.players[0].card_total, battle.players[1].card_total] == counts, "UID multiset and card totals conserved")
		check(Snapshot.capture(battle) == Snapshot.capture(twin), "input selection order does not change deterministic outcome")
		check(roundtrip(battle).ok, "fully swapped snapshot valid")
	var battle: RefCounted = fresh(1)
	var original: Dictionary = {}
	var matching: int = -1
	for instance: Dictionary in battle.players[0].hand:
		for index: int in range(battle.players[0].deck.size()):
			if battle.players[0].deck[index].card_id == instance.card_id:
				matching = index
				original = instance
				break
		if matching >= 0: break
	check(matching >= 0, "same-name copy fixture exists")
	if matching >= 0:
		var copy: Dictionary = battle.players[0].deck.pop_at(matching)
		battle.players[0].deck.append(copy)
		check(battle.confirm_opening(0, [original.uid]).ok and battle.hand_card(0, copy.uid).card_id == original.card_id, "another entity with same name may be drawn")

func test_short_deck() -> void:
	var battle: RefCounted = fresh()
	var before_uids: Array[int] = all_uids(battle)
	while battle.players[0].deck.size() > 1: battle.players[0].discard.append(battle.players[0].deck.pop_front())
	var selected: Array[int] = uids(battle.opening_eligible(0))
	unchanged_rejection(battle, 0, selected, "short deck refuses whole swap atomically")
	check(battle.confirm_opening(0, [selected[0]]).ok, "exact available count works")
	check(all_uids(battle) == before_uids and battle.players[0].fatigue == 0, "short deck neither loses entities nor deals fatigue")
	var empty: RefCounted = fresh()
	empty.players[0].discard.append_array(empty.players[0].deck)
	empty.players[0].deck.clear()
	unchanged_rejection(empty, 0, [empty.players[0].hand[0].uid], "empty deck swap")
	check(empty.confirm_opening(0, []).ok and empty.players[0].fatigue == 0, "empty deck keep-hand still legal without fatigue")

func test_snapshot_and_legacy() -> void:
	var battle: RefCounted = fresh()
	for state: int in range(3):
		var restored: Dictionary = roundtrip(battle)
		check(restored.ok, "pending/partial/complete JSON snapshot validates " + str(state))
		if not restored.ok: push_error(restored.message); return
		check(Snapshot.capture(battle) == Snapshot.capture(restored.battle), "all opening fields survive roundtrip " + str(state))
		if state < 2:
			var selected: Array = [battle.opening_eligible(state)[0].uid]
			check(battle.confirm_opening(state, selected) == restored.battle.confirm_opening(state, selected), "same next confirmation result after load")
			check(Snapshot.capture(battle) == Snapshot.capture(restored.battle), "same post-confirm zones and RNG after load")
		else: unchanged_rejection(restored.battle, 0, [], "completed reload cannot confirm again")
	var partial: RefCounted = fresh()
	partial.confirm_opening(1, [])
	var pending_load: Dictionary = roundtrip(partial)
	check(pending_load.ok and pending_load.battle.opening_pending() and pending_load.battle.opening.confirmed == [false, true], "red-only confirmation remains pending")
	var legacy: RefCounted = Model.new(43)
	legacy.tactics_revision = 2
	legacy.advance_clock(2)
	var data: Dictionary = Snapshot.capture(legacy)
	data.version = 14
	data.erase("opening")
	var restored: Dictionary = Snapshot.restore(data)
	check(restored.ok and restored.battle.opening.is_empty() and restored.battle.time_remaining == 88, "v14 loads as started with exact remaining clock")
	if restored.ok:
		unchanged_rejection(restored.battle, 0, [], "v14 migration cannot grant late swap")
		check(roundtrip(restored.battle).ok, "v14 resave to v15 remains started")
	legacy = fresh()
	legacy.tactics_revision = 2
	data = Snapshot.capture(legacy)
	data.version = 14
	check(not Snapshot.validate(data).ok, "v14 cannot smuggle opening entitlement")
	var valid: Dictionary = Snapshot.capture(fresh())
	for mode: String in ["missing", "phase", "confirm", "duplicates", "foreign", "turn", "timer", "played", "initiative", "missing_hand", "new_key"]:
		var broken: Dictionary = valid.duplicate(true)
		match mode:
			"missing": broken.erase("opening")
			"phase": broken.opening.phase = "complete"
			"confirm": broken.opening.confirmed[0] = 1
			"duplicates": broken.opening.eligible_uids[0][1] = broken.opening.eligible_uids[0][0]
			"foreign": broken.opening.eligible_uids[0][0] = broken.players[1].hand[0].uid
			"turn": broken.turn = 3
			"timer": broken.time_remaining = 89
			"played": broken.hand_played_this_turn = true
			"initiative": broken.opening.eligible_uids[1][0] = broken.players[1].hand.back().uid
			"missing_hand": broken.opening.eligible_uids[0][0] = broken.players[0].deck[0].uid
			"new_key": broken.opening.unexpected = true
		check(not Snapshot.validate(broken).ok, "malformed opening rejected " + mode)

func reserve(battle: RefCounted) -> Array[int]:
	var result: Array[int] = []
	for draw: int in [2, 5, 8]:
		var uid: int = int(battle.players[0].deck[-draw].uid)
		battle.opening.reserved_draws[0].append({"uid": uid, "draw": draw})
		result.append(uid)
	return result

func test_reserved_draws() -> void:
	var battle: RefCounted = fresh()
	var reserved: Array[int] = reserve(battle)
	var original_uids: Array[int] = all_uids(battle)
	check(roundtrip(battle).ok, "prepared reserved draw positions save")
	var loaded: Dictionary = roundtrip(battle)
	var swapped: Dictionary = battle.confirm_opening(0, uids(battle.opening_eligible(0)))
	if loaded.ok:
		check(loaded.battle.confirm_opening(0, uids(loaded.battle.opening_eligible(0))) == swapped, "reserved replacement results survive JSON loading")
		check(Snapshot.capture(loaded.battle) == Snapshot.capture(battle), "reserved post-swap deck and RNG exactly match after load")
	check(swapped.ok and all_uids(battle) == original_uids, "all-hand swap preserves reservation entities")
	for index: int in range(3):
		check(not swapped.drawn_uids.has(reserved[index]), "reserved entity cannot become replacement")
		check(battle.players[0].deck[-[2, 5, 8][index]].uid == reserved[index], "reserved draw position preserved")
	check(roundtrip(battle).ok, "partially confirmed reservations save")
	battle.confirm_opening(1, [])
	for draw: int in range(1, 9):
		var card: Dictionary = battle.players[0].deck.pop_back()
		battle.players[0].discard.append(card)
		if draw in [2, 5, 8]: check(card.uid == reserved[[2, 5, 8].find(draw)], "promised future draw remains exact")
	check(roundtrip(battle).ok, "completed opening reservations may later leave deck")
	var keeper: RefCounted = fresh()
	reserve(keeper)
	var before: Dictionary = Snapshot.capture(keeper)
	check(keeper.confirm_opening(0, []).ok and keeper.players[0].deck == before.players[0].deck and str(keeper.rng.state) == before.rng_state, "keeping hand leaves reserved deck and RNG untouched")
	var bad: Dictionary = before.duplicate(true)
	bad.opening.reserved_draws[0][0].draw = 3
	check(not Snapshot.validate(bad).ok, "save rejects reservation at wrong physical position")
	bad = before.duplicate(true)
	bad.opening.reserved_draws[0].append(bad.opening.reserved_draws[0][0].duplicate())
	check(not Snapshot.validate(bad).ok, "save rejects duplicate reservation")
	var short: RefCounted = fresh()
	while short.players[0].deck.size() > 1: short.players[0].discard.append(short.players[0].deck.pop_front())
	short.opening.reserved_draws[0] = [{"uid": short.players[0].deck.back().uid, "draw": 1}]
	unchanged_rejection(short, 0, [short.players[0].hand[0].uid], "reserved-only deck has no replacements")

func run() -> void:
	test_initial_and_gate()
	test_invalid_and_extra_cards()
	test_swaps_conservation_and_rng()
	test_short_deck()
	test_snapshot_and_legacy()
	test_reserved_draws()
	print("OPENING HAND: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
