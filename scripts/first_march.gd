extends RefCounted
## Advice for the two possible opening battles. Only the visible hand and board matter.
const Difficulty = preload("res://scripts/campaign_difficulty.gd")

static func opening_tip(battle: Battle, scenario: String, difficulty: String, cards: Array) -> String:
	if scenario not in ["c01_road", "c01_river"] or not Difficulty.is_valid(difficulty): return ""
	if not battle.opening_pending() or battle.opening.confirmed[0] or cards.is_empty(): return ""
	var road := scenario == "c01_road"
	if battle.map_definition.id != ("greenwood" if road else "rivergate"): return ""
	var front := Vector2i(5, 8) if road else Vector2i(4, 9)
	if battle.height != 10 or not battle.deployment_cells(0).has(front): return ""
	if road:
		if battle.ground(Vector2i(5, 6)) != "forest": return ""
	elif battle.ground(Vector2i(3, 5)) != "bridge": return ""
	var held := {}
	for entry: Dictionary in cards:
		held[entry.definition.id] = held.get(entry.definition.id, false) or entry.exchangeable
	if difficulty == Difficulty.STANDARD:
		if not battle.objective.is_empty() or battle.players[0].mana != 1: return ""
		if not held.has("sword"):
			return "首轮只有 1 费。可换牌找一支 1 费部队，先站稳脚跟。" if held.values().has(true) else ""
		if not held.has("spear"): return "留住洛恩。下轮先移动，再从他身旁部署援军。"
		if road: return "留洛恩和芙蕾。洛恩先上 F2，下轮走到 F4，再把芙蕾部署到 F5。"
		return "留洛恩和芙蕾。洛恩先上 E1，下轮走到 D2，再派芙蕾上 D3，准备过西桥。"

	# Older saved duels may use the same map without today's control points.
	var goal := battle.objective
	var cells := [[5, 3], [6, 4]] if road else [[3, 5], [3, 6]]
	if goal.get("cells", []) != cells or goal.required != 1 or battle.players[0].mana < 3: return ""
	if not held.has("sword") or not held.has("archer" if road else "spear"):
		return "新兵身旁也能部署援军。两处据点都要留人，守到己方下回合开始。"
	if road:
		var lead := "可换走伊瑟。" if held.get("mage", false) else ""
		return lead + "希弥先上 F2，洛恩接到 F3，向 F7、G6 两处据点推进。"
	return "留芙蕾和洛恩。芙蕾先上 E1，洛恩接到 D1，下轮沿西桥向 D4、D5 增援。"
