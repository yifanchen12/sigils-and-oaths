extends RefCounted
## Campaign loadouts replace stock deck instances after the authored opener.

const Model = preload("res://scripts/battle.gd")
const Difficulty = preload("res://scripts/campaign_difficulty.gd")
const ARCHERS := {"vanguard": "reedglass_bow", "company": "shoal_arbalest", "reserve": "copper_boltline"}
const Requisition = preload("res://scripts/campaign_requisition.gd")
const SLOTS: Array[Dictionary] = [
	{"id": "vanguard", "name": "先遣补给", "min_cost": 1, "max_cost": 3, "unlock_after": 2, "draw": 2},
	{"id": "company", "name": "中坚军备", "min_cost": 4, "max_cost": 6, "unlock_after": 4, "draw": 5},
	{"id": "reserve", "name": "压阵重装", "min_cost": 7, "max_cost": 10, "unlock_after": 7, "draw": 8},
]

static func unlocked_count(completed: int) -> int:
	var count: int = 0
	for slot: Dictionary in SLOTS:
		if completed >= int(slot.unlock_after): count += 1
	return count

## Only offer tested loadouts on the matching route. Never change the player's requisition.
static func retry_advice(setup: Dictionary) -> Dictionary:
	if setup.get("armory_slots", 0) != SLOTS.size(): return {}
	var variant: String = setup.get("variant_id", "")
	var supply: String = setup.get("selected_requisition", "")
	if setup.get("difficulty") == Difficulty.STORY:
		if variant == "c08_isolate" and setup.get("bonus_card") == "lantern_stretcher":
			return {"picks": ARCHERS, "label": "外台军备",
				"brief": "学堂援助 · 打开「军备建议」预览外台配装。友军走到 E5 和 H4 后，再派新兵驻守 E6 和 H5。",
				"tip": "起手只换走米芮，留下两名伊瑟。借 E5、H4 的友军增援两座外台。" if supply.is_empty() else "已保留当前军需。若要按建议换走米芮，请在简报中选「沿用原定军势」。"}
		return {}
	if setup.get("difficulty") != Difficulty.STANDARD: return {}
	match variant:
		"c08_buffer":
			if setup.get("commander_shield") != 3: return {}
			if supply == "severed_pullcord":
				return {"picks": {"vanguard": "page_of_ash", "company": "shoal_arbalest", "reserve": "copper_boltline"},
					"label": "破阵军备", "brief": "调压院 · 打开「军备建议」试配瑟雅和八响破阵弦。想少换一张，可以只在压阵位装上破阵弦。",
					"tip": "先用灰页护住前排。敌军排成一横列时，用破阵弦清盾再打伤害。"}
			if supply == "first_wake":
				return {"picks": ARCHERS, "label": "双弓军备",
					"brief": "调压院 · 打开「军备建议」试配双弓。保留「拉你一把」，给前排留条退路。",
					"tip": "沐绮先到，瑟雅随后。把瑟雅派到敌军同一横列的两格内，进场就能打伤害。"}
			return {"brief": "敌军在院门口并排举盾时，试试横列破盾。军需选「悬刃失手」后，可在「军备建议」预览破阵配装。"}
		"c12_joint_depot":
			if supply.is_empty():
				return {"picks": ARCHERS, "label": "北岸军备",
					"brief": "北岸量轴 · 打开「军备建议」试配双弓。想少换牌，可只在压阵位装「八响破阵弦」。",
					"tip": "F9、K9 要同时守住两次。敌军并排挡路时，试用破阵弦清盾，再派兵补位。"}
		"c14_upstream_channel":
			if supply.is_empty(): return {"brief": "架桥夺闸 · 军需可选「无声弦·蓝铎」，先遣位配「澄弦·沐绮」。把蓝铎部署在桥上，可拆陷阱、加盾。"}
			if supply == "reed_watch": return {"brief": "蓝铎已随队，可让先遣位的沐绮掩护他过桥。先留人守 F6，再向 K9 增援。"}
		"c14_tower_channel":
			if supply == "reed_toll":
				return {"picks": {"vanguard": "rook_pickets", "company": "breakline_sappers", "reserve": "silver_bulwark"},
					"label": "护印军备", "brief": "护印夺闸 · 打开「军备建议」试配两名枪卫。先守 F6，再夺 K9，趁邻格有援兵时换防。",
					"tip": "F6 守军负伤时，可让他退到邻格，派瑟薇换防。K9 一空，趁机派兵补位。"}
			return {"brief": "护印夺闸 · 先守 F6，再夺 K9。军需选「暗中有人接应」后，可打开「军备建议」试配换防阵容。"}
	return {}

static func _fits(slot: Dictionary, card: Dictionary) -> bool:
	return (card.get("set_id", "") in ["moorings", "pilgrim", "glassroad"] and not card.get("generated_only", false)
		and int(card.cost) >= int(slot.min_cost) and int(card.cost) <= int(slot.max_cost))

static func options(slot: Dictionary) -> Array[Dictionary]:
	var cards: Array[Dictionary] = Model.CATALOG.cards.filter(func(card: Dictionary) -> bool: return _fits(slot, card))
	cards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.cost) < int(b.cost) if a.cost != b.cost else str(a.id) < str(b.id))
	return cards

static func validate(picks: Variant, completed: int) -> String:
	if not picks is Dictionary: return "军备编成格式无效。"
	var recognized: int = 0
	for slot: Dictionary in SLOTS:
		if not picks.has(slot.id): continue
		recognized += 1
		var card_id: Variant = picks[slot.id]
		if completed < int(slot.unlock_after): return "「%s」尚未解锁。" % slot.name
		if not card_id is String or not _fits(slot, Model.CATALOG.find(card_id)):
			return "所选卡牌不属于「%s」。" % slot.name
	return "" if recognized == picks.size() else "军备包含未知的补给位。"

static func prepare(setup: Dictionary, requisition: String, picks: Dictionary, prepare_opening: bool = false) -> Dictionary:
	var battle := Model.new(int(setup.seed), setup.map, setup.hero, setup.enemy_class, setup.deck, setup.enemy_deck, 90, {}, prepare_opening)
	var requisitioned: Dictionary = Requisition.apply(battle, setup, requisition)
	if not requisitioned.ok: return requisitioned
	if picks.is_empty(): return {"ok": true, "battle": battle, "swaps": {}}
	var problem: String = validate(picks, int(SLOTS.back().unlock_after))
	if not problem.is_empty(): return {"ok": false, "message": problem}
	var player: Dictionary = battle.players[0]
	var remaining: Array = player.deck.duplicate(true)
	var counts: Dictionary = battle.deck(0).cards.duplicate()
	var reserved: Array[Dictionary] = []
	var swaps: Dictionary = {}
	for slot: Dictionary in SLOTS:
		var card_id: String = picks.get(slot.id, "")
		if card_id.is_empty(): continue
		var incoming: Dictionary = battle.definition(card_id)
		var index: int = _candidate(remaining, incoming)
		if index < 0: return {"ok": false, "message": "原定牌库没有可换给「%s」的同类牌。" % incoming.name}
		var instance: Dictionary = remaining.pop_at(index)
		var outgoing: String = instance.card_id
		counts[outgoing] = int(counts[outgoing]) - 1
		if counts[outgoing] == 0: counts.erase(outgoing)
		counts[card_id] = int(counts.get(card_id, 0)) + 1
		instance.card_id = card_id
		reserved.append({"instance": instance, "draw": slot.draw})
		swaps[slot.id] = {"incoming": card_id, "outgoing": outgoing, "draw": slot.draw}
	problem = Model.DECKS.validate_counts(counts, Model.CATALOG.cards)
	if not problem.is_empty(): return {"ok": false, "message": problem}
	# Blue draws from the back. Reinsert from nearest to farthest draw so
	# each later insertion preserves every earlier slot's final position.
	for reserve: Dictionary in reserved:
		remaining.insert(remaining.size() + 1 - int(reserve.draw), reserve.instance)
		if prepare_opening:
			battle.opening.reserved_draws[0].append({"uid": int(reserve.instance.uid), "draw": int(reserve.draw)})
	player.deck = remaining
	player.deck_id = "custom"
	player.deck_definition = {"id": "custom", "name": "自定义军势", "description": "本关战役军备。", "cards": Model.DECKS.canonical_counts(counts, Model.CATALOG.cards)}
	return {"ok": true, "battle": battle, "swaps": swaps}

static func _candidate(deck: Array, incoming: Dictionary) -> int:
	var best_index: int = -1
	var best_weight: int = 999
	for index: int in range(deck.size()):
		var current: Dictionary = Model.CATALOG.find(deck[index].card_id)
		if current.id == incoming.id or (current.type == "unit") != (incoming.type == "unit"): continue
		var weight: int = absi(int(current.cost) - int(incoming.cost)) * 2 + int(current.type != incoming.type)
		if weight >= best_weight: continue
		best_index = index
		best_weight = weight
	return best_index
