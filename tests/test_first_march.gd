extends SceneTree
## Execute the suggested openings against the real red AI. Never edit either hand or board.
const March = preload("res://scripts/first_march.gd")
const Session = preload("res://scripts/campaign_session.gd")
const AI = preload("res://scripts/opponent.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error("FIRST MARCH: " + label)
	return ok

func _initialize() -> void:
	var catalog := Session.Campaign.new()
	for id: String in ["c01_road", "c01_river"]:
		for mode: String in ["standard", "story"]:
			var setup := Session.create_encounter(catalog.index.scenarios[id], "", {}, mode, true)
			if check(setup.ok, "fresh " + id): exercise(setup.battle, id, mode)
	print("FIRST MARCH %d CHECKS %d FAILURES" % [checks, failures])
	quit(0 if failures == 0 else 1)

func exercise(b: Battle, id: String, mode: String) -> void:
	var road := id == "c01_road"
	var story := mode == "story"
	var cards: Array[Dictionary] = []
	var replace: Array[int] = []
	for entry: Dictionary in b.opening_eligible(0):
		cards.append({"definition": b.definition(entry.card_id), "exchangeable": true})
		if story and road and entry.card_id == "mage": replace.append(entry.uid)
	var initial := Snapshot.capture(b)
	var tip := March.opening_tip(b, id, mode, cards)
	check(tip.contains("洛恩") and tip.contains("F2" if road else "E1"), "opening troop and square")
	check(tip.contains(("F7" if road else "D5") if story else ("F4" if road else "D2")), "correct objective or second move")
	check(March.opening_tip(b, "c01_bridge", mode, cards).is_empty(), "leave the bridge lesson alone")
	check(March.opening_tip(b, "c01_river" if road else "c01_road", mode, cards).is_empty(), "no coordinates for a mismatched map")
	check(March.opening_tip(b, id, "standard" if story else "story", cards).is_empty(), "do not change a loaded duel into control orders")
	var without_sword := cards.filter(func(c: Dictionary) -> bool: return c.definition.id != "sword")
	check(not March.opening_tip(b, id, mode, without_sword).contains("洛恩"), "no imaginary troop")
	if road and story:
		check(tip.contains("伊瑟") and replace.size() == 1, "one optional exchange")
		for card: Dictionary in cards: card.exchangeable = false
		check(not March.opening_tip(b, id, mode, cards).contains("伊瑟"), "no exchange advice for a locked card")
	check(Snapshot.capture(b) == initial, "advice consumes no resources or randomness")
	if not check(b.confirm_opening(0, replace).ok, "confirm blue"): return
	check(March.opening_tip(b, id, mode, cards).is_empty(), "hide after confirmation")
	if not check(b.confirm_opening(1, AI.choose_opening(b)).ok, "confirm red"): return
	if story:
		if road:
			if not play_round(b, ["archer F2", "sword F3"]): return
			if not play_round(b, ["F3 F5", "spear F6"]): return
			if not play_round(b, ["F6 G6", "F5 F6", "spear F7"]): return
		else:
			if not play_round(b, ["spear E1", "sword D1"]): return
			if not play_round(b, ["D1 D3", "archer D4", "archer D5"]): return
		check(b.winner == 0 and b.objective.streak == 1 and not b.commander(1).is_empty(), "both posts held through red's turn")
		return
	if road:
		if not play_round(b, ["sword F2"]): return
		if not play_round(b, ["F2 F4", "spear F5"]): return
		if not play_round(b, ["archer G5", "skill F4"]): return
		check(b.unit_at(Vector2i(5, 6)).get("shield", 0) == 3, "shielded infantry holds F4")
	else:
		if not play_round(b, ["sword E1"]): return
		if not play_round(b, ["E1 D2", "spear D3"]): return
		if not play_round(b, ["D3 D5", "archer D4", "D2 D3"]): return
		check(b.unit_at(Vector2i(3, 5)).get("kind") == "spear", "spear holds the west bridge")
	check(b.turn == 7 and b.army_count(0) == 3 and b.winner == -1 and b.objective.is_empty(), "three surviving troops, still a commander duel")

func play_round(b: Battle, orders: Array) -> bool:
	for order: String in orders:
		var tokens := order.split(" ")
		var action := {}
		for candidate: Dictionary in b.get_legal_actions(0):
			if not candidate.has("target") or b.cell_name(candidate.target) != tokens[1]: continue
			match candidate.type:
				"play":
					if b.hand_card(0, candidate.card_uid).card_id == tokens[0]: action = candidate
				"move":
					if b.cell_name(b.get_unit(candidate.unit_id).pos) == tokens[0]: action = candidate
				"unit_skill":
					if tokens[0] == "skill": action = candidate
			if not action.is_empty(): break
		if not check(not action.is_empty() and b.apply_action(action).ok, "legal order " + order): return false
	if not check(b.apply_action({"type": "end_turn"}).ok, "finish blue turn"): return false
	for i: int in range(60):
		if b.winner != -1 or b.active_side == 0: return true
		if not check(b.apply_action(AI.choose(b)).ok, "red reply"): return false
	return check(false, "red did not finish")
