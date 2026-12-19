class_name Battle
extends RefCounted
## The only authority for rules. UI and AI both submit actions here.

signal changed

const CATALOG = preload("res://data/cards.tres")
const MAPS = preload("res://data/maps.tres")
const HEROES = preload("res://data/heroes.tres")
const DECKS = preload("res://data/decks.tres")
const ControlObjective = preload("res://scripts/control_objective.gd")
const Traps = preload("res://scripts/trap_rules.gd")
const Formation = preload("res://scripts/formation_cards.gd")
const Orders = preload("res://scripts/timed_orders.gd")
var width: int = 8
var height: int = 6
const HAND_LIMIT: int = 8
const CURRENT_TACTICS: int = 3
const UNIT_LIMIT: int = 6
const GLOBAL_EFFECTS: Array[String] = ["draw", "mana", "weather", "clear_weather", "recall_fallen", "supply", "reclaim"]
const DIRECTIONS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const ADVANTAGE: Dictionary = {"sword": "spear", "spear": "cavalry", "cavalry": "sword"}
const TERRAIN: Dictionary = {
	"plain": {"name": "平地", "defense": 0, "description": "基础移动费用 1。"},
	"forest": {"name": "森林", "defense": 1, "description": "防御 +1；步/枪费用 1，其他步行单位 2，骑兵 3。"},
	"mountain": {"name": "山地", "defense": 0, "description": "无法通行或部署。"},
	"road": {"name": "军道", "defense": 0, "description": "移动费用 1；从军道出发的骑兵移动力 +1。"},
	"bridge": {"name": "桥梁", "defense": 0, "description": "过河通路；费用 1，骑兵从桥上出发移动力 +1。"},
	"water": {"name": "河流", "defense": 0, "description": "无法通行或部署，需从桥梁渡河。"},
	"hill": {"name": "高地", "defense": 1, "description": "防御 +1，攻击非高地目标伤害 +1，远程射程 +1；进入费用 2。"},
	"ruins": {"name": "遗迹", "defense": 0, "description": "移动费用 1；己方回合开始恢复驻守部队 1 生命。"},
	"fort": {"name": "工事", "defense": 2, "description": "防御 +2，移动费用 1。"}
}
const WEATHER: Dictionary = {
	"clear": {"name": "晴朗", "description": "无额外影响。"},
	"rain": {"name": "暴雨", "description": "骑兵在军道/桥梁外移动费用 +1；火焰法术伤害 -1。"},
	"fog": {"name": "浓雾", "description": "双方单位的最终射程上限为 2。"},
	"sun": {"name": "烈日", "description": "火焰法术伤害 +1，医师回合治疗 +1。"},
	"snow": {"name": "寒潮", "description": "普通部队移动力 -1（至少 1）；森林再提供 1 防御。"},
	"tailwind": {"name": "疾风", "description": "双方普通部队移动力 +1。"},
	"lanterns": {"name": "灯夜", "description": "双方新部署的普通部队获得 1 护盾。"}
}

var players: Array[Dictionary] = []
var units: Array[Dictionary] = []
var terrain: Dictionary = {}
var active_side: int = 0
var turn: int = 1
var tactics_revision: int = CURRENT_TACTICS
var hand_played_this_turn: bool = false
var winner: int = -1 # -1 ongoing; 0/1 winner; 2 draw
var log_lines: Array[String] = []
var rng := RandomNumberGenerator.new()
var next_id: int = 1
var match_seed: int = 0
var deck_size: int = 0
var map_definition: Dictionary = {}
var weather: String = "clear"
var weather_remaining: int = 0
var turn_time_limit: float = 90.0
var time_remaining: float = 90.0
var objective: Dictionary = {}
var traps: Array[Dictionary] = []
var pending_orders: Array[Dictionary] = []
# Created only by the constructor. An empty record is an immediate-start/legacy match.
var opening: Dictionary = {}
# Transient resolved feedback, never used to choose actions or stored in saves.
var last_trap_events: Array[Dictionary] = []
var last_order_event: Dictionary = {}
var last_movement_path: Array[Vector2i] = []
var last_combat: Dictionary = {}

func visible_traps(viewer: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for trap: Dictionary in traps:
		if trap.side == viewer: result.append({"pos": Traps.position(self, trap), "card_id": trap.card.card_id, "unit_id": trap.unit_id})
	return result

func _move_unit(unit: Dictionary, destination: Vector2i) -> void:
	var path: Array[Vector2i] = movement_path(unit, destination)
	last_movement_path = [unit.pos]
	for cell: Vector2i in path.slice(1):
		unit.pos = cell
		unit.last_move_distance += 1
		last_movement_path.append(cell)
		Traps.stepped(self, unit)
		if unit.hp <= 0 or int(unit.rooted_turns) > 0: break

func configure_objective(config: Dictionary) -> Dictionary:
	if turn != 1 or winner != -1 or not objective.is_empty(): return _error("目标只能在开战前设置一次。")
	var problem: String = ControlObjective.validate_config(config, map_definition)
	if not problem.is_empty(): return _error(problem)
	if ControlObjective.is_escort(config):
		var start: Vector2i = ControlObjective.position(config.escort_start)
		if not passable(start) or not unit_at(start).is_empty() or army_count(0) >= UNIT_LIMIT:
			return _error("担架队起点或部队位已被占用。")
		var sentry_start := Vector2i(-1, -1)
		if config.has("sentry_start"):
			sentry_start = ControlObjective.position(config.sentry_start)
			if not passable(sentry_start) or not unit_at(sentry_start).is_empty() or army_count(1) >= UNIT_LIMIT:
				return _error("岗哨起点或部队位已被占用。")
		objective = ControlObjective.initial(config)
		var escort: Dictionary = _place_objective_unit(ControlObjective.ESCORT_CARD, start, 0)
		escort["name"] = ControlObjective.ESCORT_NAME
		escort["short"] = "担"
		objective["escort_id"] = escort.id
		if config.has("sentry_start"):
			var sentry: Dictionary = _place_objective_unit(config.get("sentry_card", ControlObjective.SENTRY_CARD), sentry_start, 1)
			sentry["name"] = "晒场弩手"
		return {"ok": true}
	objective = ControlObjective.initial(config)
	return {"ok": true}

func _place_objective_unit(card_id: String, cell: Vector2i, side: int) -> Dictionary:
	var id: int = _spawn(definition(card_id), cell, side)
	var unit: Dictionary = get_unit(id)
	unit["card"] = {"uid": _id(), "card_id": card_id, "unit_id": id}
	unit.moved = false
	unit.attacked = false
	unit.summoning = false
	players[side].card_total += 1
	return unit

func escort_unit() -> Dictionary:
	return get_unit(int(objective.get("escort_id", -1)))

func is_escort_unit(unit_id: int) -> bool:
	return unit_id > 0 and unit_id == int(objective.get("escort_id", -1))

func result_reason() -> String:
	if winner == -1: return ""
	if ControlObjective.is_escort(objective) and escort_unit().is_empty():
		return ControlObjective.result_text(objective, false, true)
	if winner == 2: return "双方指挥官同时倒下，平局。"
	if commander(0).is_empty(): return "我方指挥官%s倒下，本次战斗失利。" % hero(0).name
	if commander(1).is_empty(): return "敌方指挥官%s倒下，我方取得胜利。" % hero(1).name
	if not objective.is_empty(): return ControlObjective.result_text(objective, winner == 0)
	return "%s取得胜利。" % side_name(winner)

func objective_status() -> String:
	if objective.is_empty(): return ""
	var cells: PackedStringArray = []
	for cell: Array in objective.cells: cells.append(cell_name(Vector2i(int(cell[0]), int(cell[1]))))
	if ControlObjective.is_escort(objective):
		var escort: Dictionary = escort_unit()
		var location: String = cell_name(escort.pos) if not escort.is_empty() else "已倒下"
		return "担架队 %s → 出口 %s · 已过 %d/%d 轮\n担架队可移动和治疗。抵达立即胜利。担架队和我方指挥官须存活。击破敌方指挥官也可解除封锁。" % [location, cells[0], (turn - 1) / 2, objective.round_limit]
	if ControlObjective.is_relay(objective):
		var next: String = cells[int(objective.streak)] if objective.streak < objective.required else "已完成"
		return "接力路线 %s\n已接应 %d/%d 处 · 下一站 %s · 已过 %d/%d 轮。己方回合开始时，当前接力点有友军即记一处，已接应的位置可离开。击败敌指挥官也可获胜。" % [" → ".join(cells), objective.streak, objective.required, next, (turn - 1) / 2, objective.round_limit]
	return "守住 %s\n己方回合开始时两格均有友军，连续 %d/%d 次；%s。击败敌指挥官也可获胜。" % ["、".join(cells), objective.streak, objective.required, ControlObjective.elapsed_text(objective, turn)]

func _init(seed_value: int = 42, map_id: String = "greenwood", blue_hero: String = "warden", red_hero: String = "pyromancer", blue_deck: String = "balanced", red_deck: String = "balanced", seconds_per_turn: float = 90.0, blue_custom: Dictionary = {}, prepare_opening: bool = false) -> void:
	match_seed = seed_value
	turn_time_limit = maxf(1.0, seconds_per_turn)
	rng.seed = seed_value
	map_definition = MAPS.find(map_id)
	width = str(map_definition.rows[0]).length()
	height = map_definition.rows.size()
	var symbols: Dictionary = {".": "plain", "f": "forest", "m": "mountain", "r": "road", "w": "water", "b": "bridge", "h": "hill", "t": "fort"}
	for y: int in range(height):
		for x: int in range(width):
			terrain[Vector2i(x, y)] = symbols[map_definition.rows[y][x]]
	for cell: Vector2i in map_definition.ruins: terrain[cell] = "ruins"
	for side: int in range(2):
		var deck: Array = []
		var deck_definition: Dictionary = DECKS.find(blue_deck if side == 0 else red_deck)
		if side == 0 and blue_deck == "custom":
			var custom_error: String = DECKS.validate_counts(blue_custom.get("cards", {}), CATALOG.cards)
			if custom_error.is_empty():
				deck_definition = {"id": "custom", "name": "自定义军势", "description": "本地自定义套牌。", "cards": DECKS.canonical_counts(blue_custom.cards, CATALOG.cards)}
			else: _record("自定义套牌无效，改用均衡军势：" + custom_error)
		for definition: Dictionary in CATALOG.cards:
			if definition.get("generated_only", false): continue
			for copy_index: int in range(int(deck_definition.cards.get(definition.id, 0))):
				deck.append({"uid": _id(), "card_id": definition.id})
		# Fisher-Yates uses this match's RNG, never the process-global shuffle.
		for index: int in range(deck.size() - 1, 0, -1):
			var other: int = rng.randi_range(0, index)
			var saved: Dictionary = deck[index]
			deck[index] = deck[other]
			deck[other] = saved
		deck_size = deck.size()
		var hero: Dictionary = HEROES.find(blue_hero if side == 0 else red_hero)
		players.append({"deck": deck, "hand": [], "discard": [], "mana": 0, "max_mana": 0, "fatigue": 0,
			"hero_id": hero.id, "deck_id": deck_definition.id, "deck_definition": deck_definition.duplicate(true), "skill_cooldown": 0, "spell_boost_used": false, "card_total": deck.size()})
		units.append({"id": _id(), "side": side, "name": hero.name,
			"kind": "commander", "short": hero.short, "hp": hero.hp, "max_hp": hero.hp, "atk": hero.atk,
			"defense": hero.defense, "move": 0, "range": hero.range, "shield": 0,
			"pos": map_definition.spawns[side], "last_move_distance": 0, "rooted_turns": 0,
			"moved": false, "attacked": false, "summoning": false})
		_draw(side, 4 if side == 0 else 5)
		if side == 1: add_generated_card(side, "initiative")
	_start_turn()
	if prepare_opening:
		opening = {"phase": "pending", "confirmed": [false, false], "eligible_uids": [[], []], "reserved_draws": [[], []]}
		for side: int in range(2):
			for instance: Dictionary in players[side].hand:
				if not definition(instance.card_id).get("generated_only", false):
					opening.eligible_uids[side].append(instance.uid)
	_record("战斗开始：推进部队，即可向前延伸部署范围。")

func opening_pending() -> bool:
	return opening.get("phase", "") == "pending"

func opening_eligible(side: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not opening_pending() or side not in [0, 1] or opening.confirmed[side]: return result
	for instance: Dictionary in players[side].hand:
		if opening.eligible_uids[side].has(instance.uid) and not definition(instance.card_id).get("generated_only", false):
			result.append(instance.duplicate(true))
	return result

func confirm_opening(side: int, replaced_uids: Array) -> Dictionary:
	if not opening_pending() or side not in [0, 1]: return _error("当前不能调整起手牌。")
	if opening.confirmed[side]: return _error("本方已确认起手牌，每局只能调整一次。")
	var selected: Dictionary = {}
	var eligible: Dictionary = {}
	for instance: Dictionary in opening_eligible(side): eligible[int(instance.uid)] = true
	for value: Variant in replaced_uids:
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)) or float(value) != floorf(float(value)) or value < 1 or value >= next_id:
			return _error("起手牌实例编号无效。")
		var uid: int = int(value)
		if selected.has(uid): return _error("同一张起手牌不能重复选择。")
		if not eligible.has(uid): return _error("只能更换本方原始起手牌；先机和额外增援牌不能更换。")
		selected[uid] = true
	var player: Dictionary = players[side]
	var reserves: Array = opening.reserved_draws[side].duplicate(true)
	var reserved_ids: Dictionary = {}
	var reserved_slots: Dictionary = {}
	for reservation: Dictionary in reserves:
		var draw: int = int(reservation.get("draw", 0))
		var uid: int = int(reservation.get("uid", -1))
		if draw < 1 or draw > player.deck.size() or reserved_ids.has(uid) or reserved_slots.has(draw) or int(player.deck[player.deck.size() - draw].uid) != uid:
			return _error("军备预约抽位无效，无法调整起手牌。")
		reserved_ids[uid] = player.deck[player.deck.size() - draw]
		reserved_slots[draw] = true
	if selected.size() > player.deck.size() - reserves.size(): return _error("牌库非预约余牌不足，无法完成所选换牌。")
	# Validate everything before touching zones, the seeded RNG, logs or confirmation.
	var returned: Array[Dictionary] = []
	var drawn_uids: Array[int] = []
	if not selected.is_empty():
		player.deck = player.deck.filter(func(instance: Dictionary) -> bool: return not reserved_ids.has(int(instance.uid)))
	for index: int in range(player.hand.size()):
		if not selected.has(int(player.hand[index].uid)): continue
		returned.append(player.hand[index])
		player.hand[index] = player.deck.pop_back()
		drawn_uids.append(int(player.hand[index].uid))
	# Replacement comes from the original deck. Only then can returned entities rejoin it.
	if not returned.is_empty():
		player.deck.append_array(returned)
		for index: int in range(player.deck.size() - 1, 0, -1):
			var other: int = rng.randi_range(0, index)
			var saved: Dictionary = player.deck[index]
			player.deck[index] = player.deck[other]
			player.deck[other] = saved
		reserves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.draw) < int(b.draw))
		for reservation: Dictionary in reserves:
			player.deck.insert(player.deck.size() + 1 - int(reservation.draw), reserved_ids[int(reservation.uid)])
	opening.confirmed[side] = true
	_record("%s确认起手牌，换回 %d 张。" % [side_name(side), returned.size()])
	if opening.confirmed[0] and opening.confirmed[1]:
		opening.phase = "complete"
		time_remaining = turn_time_limit
	changed.emit()
	return {"ok": true, "message": log_lines.back(), "replaced_count": returned.size(), "drawn_uids": drawn_uids}

func _id() -> int:
	var value: int = next_id
	next_id += 1
	return value

func inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < width and cell.y >= 0 and cell.y < height

func distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)

func ground(cell: Vector2i) -> String:
	return terrain.get(cell, "plain")

func hero(side: int) -> Dictionary:
	if players[side].has("hero_display"): return players[side].hero_display
	return HEROES.find(players[side].hero_id, tactics_revision < 3)

func commander_art_id(side: int) -> String:
	return preload("res://scripts/rival_portraits.gd").resolve(hero(side))

func unit_art_id(unit: Dictionary) -> String:
	if unit.kind == "commander": return commander_art_id(unit.side)
	return str(unit.get("card", {}).get("card_id", unit.kind))

func set_commander_identity(side: int, display_name: String, portrait_id: String) -> void:
	# Campaign NPCs share a rules class, never the companion's personal identity.
	var display: Dictionary = HEROES.find(players[side].hero_id, tactics_revision < 3).duplicate(true)
	display.name = display_name
	display.portrait = portrait_id
	display.short = "守"
	players[side]["hero_display"] = display
	var leader: Dictionary = commander(side)
	if not leader.is_empty():
		leader.name = display_name
		leader.short = display.short

func deck(side: int) -> Dictionary:
	return players[side].deck_definition

func passable(cell: Vector2i) -> bool:
	return inside(cell) and ground(cell) not in ["mountain", "water"]

func terrain_defense(unit: Dictionary) -> int:
	return int(TERRAIN[ground(unit.pos)].defense) + (1 if weather == "snow" and ground(unit.pos) == "forest" else 0)

func aura_defense(unit: Dictionary) -> int:
	if unit.kind == "commander" or hero(unit.side).id != "warden": return 0
	var leader: Dictionary = commander(unit.side)
	return 1 if not leader.is_empty() and distance(unit.pos, leader.pos) == 1 else 0

func movement_allowance(unit: Dictionary, sky: String = weather) -> int:
	if unit.move == 0: return 0
	var allowance: int = int(unit.move)
	if unit.kind == "cavalry" and ground(unit.pos) in ["road", "bridge"]: allowance += 1
	if sky == "snow": allowance -= 1
	if sky == "tailwind": allowance += 1
	return maxi(1, allowance)

func movement_cost(unit: Dictionary, cell: Vector2i, sky: String = weather) -> int:
	if not passable(cell): return 999
	var cost: int = 1
	if ground(cell) == "hill": cost = 2
	if ground(cell) == "forest":
		cost = 3 if unit.get("kind", "") == "cavalry" else (1 if unit.get("kind", "") in ["sword", "spear"] else 2)
	if sky == "rain" and unit.get("kind", "") == "cavalry" and ground(cell) not in ["road", "bridge"]: cost += 1
	return cost

func attack_range(unit: Dictionary, sky: String = weather) -> int:
	var result: int = unit.range
	if ground(unit.pos) == "hill" and result > 1: result += 1
	if sky == "fog": result = mini(2, result)
	return result

func get_unit(unit_id: int) -> Dictionary:
	for unit: Dictionary in units:
		if unit.id == unit_id:
			return unit
	return {}

func unit_at(cell: Vector2i) -> Dictionary:
	for unit: Dictionary in units:
		if unit.pos == cell:
			return unit
	return {}

func commander(side: int) -> Dictionary:
	for unit: Dictionary in units:
		if unit.side == side and unit.kind == "commander":
			return unit
	return {}

func definition(card_id: String) -> Dictionary:
	return CATALOG.find(card_id)

func combo_ready(card: Dictionary, side: int) -> bool:
	return side == active_side and hand_played_this_turn and card.has("combo")

func escalation_ready(card: Dictionary, side: int, mana_cap: int = -1) -> bool:
	var available_cap: int = int(players[side].max_mana) if mana_cap < 0 else mana_cap
	return card.has("escalation") and available_cap >= int(card.escalation.threshold)

func card_for_play(card: Dictionary, side: int, mana_cap: int = -1) -> Dictionary:
	var effective: Dictionary = card.merged(card.combo, true) if combo_ready(card, side) else card
	if escalation_ready(card, side, mana_cap): effective = effective.merged(card.escalation.bonus, true)
	return effective

func hand_card(side: int, uid: int) -> Dictionary:
	for card: Dictionary in players[side].hand:
		if card.uid == uid:
			return card
	return {}

func add_generated_card(side: int, card_id: String) -> bool:
	if side < 0 or side >= players.size() or definition(card_id).is_empty(): return false
	var instance: Dictionary = {"uid": _id(), "card_id": card_id}
	players[side].card_total += 1
	if players[side].hand.size() < HAND_LIMIT: players[side].hand.append(instance)
	else: players[side].discard.append(instance)
	return true

func army_count(side: int) -> int:
	var count: int = 0
	for unit: Dictionary in units:
		if unit.side == side and unit.kind != "commander":
			count += 1
	return count

func deployment_cells(side: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if army_count(side) >= UNIT_LIMIT:
		return result
	for unit: Dictionary in units:
		if unit.side != side:
			continue
		for direction: Vector2i in DIRECTIONS:
			var cell: Vector2i = unit.pos + direction
			if passable(cell) and unit_at(cell).is_empty() and not result.has(cell):
				result.append(cell)
	return result

func walk_distances(origin: Vector2i, unit: Dictionary = {}, occupancy_overrides: Dictionary = {}, max_cost: int = -1, sky: String = weather) -> Dictionary:
	# Overrides forecast a move/deployment without editing the live board.
	var distances: Dictionary = {origin: 0}
	var queue: Array[Vector2i] = [origin]
	while not queue.is_empty():
		var cheapest: int = 0
		for index: int in range(1, queue.size()):
			if int(distances[queue[index]]) < int(distances[queue[cheapest]]): cheapest = index
		var current: Vector2i = queue.pop_at(cheapest)
		for direction: Vector2i in DIRECTIONS:
			var cell: Vector2i = current + direction
			if not passable(cell) or bool(occupancy_overrides.get(cell, not unit_at(cell).is_empty())):
				continue
			var cost: int = int(distances[current]) + movement_cost(unit, cell, sky)
			if max_cost >= 0 and cost > max_cost: continue
			if not distances.has(cell) or cost < int(distances[cell]):
				distances[cell] = cost
				if not queue.has(cell): queue.append(cell)
	return distances

func movement_cells(unit: Dictionary, occupancy_overrides: Dictionary = {}, sky: String = weather) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if unit.is_empty() or unit.moved or unit.attacked or unit.move == 0 or int(unit.get("rooted_turns", 0)) > 0:
		return result
	if unit.summoning and not can_vanguard_move(unit):
		return result
	var allowance := movement_allowance(unit, sky)
	var distances: Dictionary = walk_distances(unit.pos, unit, occupancy_overrides, allowance, sky)
	for cell: Vector2i in distances:
		if cell != unit.pos:
			result.append(cell)
	return result

func can_vanguard_move(unit: Dictionary) -> bool:
	if not unit.summoning or unit.moved or unit.attacked or int(unit.rooted_turns) > 0: return false
	var card: Dictionary = definition(unit.get("card", {}).get("card_id", ""))
	return card.get("entry", {}).get("vanguard", false)

func movement_path(unit: Dictionary, destination: Vector2i) -> Array[Vector2i]:
	var distances: Dictionary = walk_distances(unit.pos, unit)
	var path: Array[Vector2i] = []
	if not distances.has(destination): return path
	var cell: Vector2i = destination
	while cell != unit.pos:
		path.append(cell)
		var found: bool = false
		for direction: Vector2i in DIRECTIONS:
			var previous: Vector2i = cell + direction
			if distances.has(previous) and int(distances[previous]) + movement_cost(unit, cell) == int(distances[cell]):
				cell = previous
				found = true
				break
		if not found: return []
	path.append(unit.pos)
	path.reverse()
	return path

func attack_targets(unit: Dictionary) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if unit.is_empty() or unit.attacked or unit.summoning or is_escort_unit(unit.id):
		return result
	for target: Dictionary in units:
		if target.side != unit.side and distance(unit.pos, target.pos) <= attack_range(unit):
			result.append(target.pos)
	return result

func unit_skill(unit: Dictionary) -> Dictionary:
	if unit.is_empty() or unit.kind == "commander": return {}
	return definition(unit.kind).get("skill", {})

func skill_targets(unit: Dictionary) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var skill: Dictionary = unit_skill(unit)
	if winner != -1 or skill.is_empty() or unit.side != active_side or unit.hp <= 0: return result
	if unit.summoning or unit.attacked or unit.get("skill_used", false) or players[active_side].mana < skill.cost: return result
	match String(unit.kind):
		"sword":
			if unit.shield < 3: result.append(unit.pos)
		"spear":
			if int(unit.get("rooted_turns", 0)) == 0 and not unit.get("guarding", false): result.append(unit.pos)
		"cavalry":
			if not unit.moved or int(unit.get("rooted_turns", 0)) > 0: return result
			var costs: Dictionary = walk_distances(unit.pos, unit)
			for cell: Vector2i in costs:
				if cell != unit.pos and int(costs[cell]) <= 2: result.append(cell)
		"archer": return attack_targets(unit)
		"mage", "healer":
			for target: Dictionary in units:
				if distance(unit.pos, target.pos) > 2: continue
				if unit.kind == "mage" and target.side != unit.side: result.append(target.pos)
				elif unit.kind == "healer" and target.side == unit.side and target.hp < target.max_hp: result.append(target.pos)
	return result

func attack_defender(attacker: Dictionary, target: Dictionary) -> Dictionary:
	# Only an initiating normal attack is intercepted; never recurse through guards.
	if target.is_empty() or attacker.is_empty() or attacker.side == target.side: return target
	var defender: Dictionary = target
	for guard: Dictionary in units:
		if guard.id == target.id or guard.side != target.side or guard.kind != "spear" or guard.hp <= 0: continue
		if not guard.get("guarding", false) or int(guard.get("rooted_turns", 0)) > 0: continue
		if distance(guard.pos, target.pos) != 1: continue
		if defender.id == target.id or guard.id < defender.id: defender = guard
	return defender

func attack_forecast(attacker: Dictionary, target: Dictionary, bonus: int = 0) -> Dictionary:
	var defender: Dictionary = attack_defender(attacker, target)
	if defender.is_empty() or attacker.is_empty(): return {}
	var damage: int = damage_preview(attacker, defender) + bonus
	var loss: int = mini(int(defender.hp), maxi(0, damage - int(defender.shield)))
	var counter: int = 0
	if defender.hp > loss and not is_escort_unit(defender.id) and distance(attacker.pos, defender.pos) <= attack_range(defender): counter = damage_preview(defender, attacker)
	return {"defender_id": defender.id, "protected_id": target.id, "intercepted": defender.id != target.id,
		"damage": damage, "counter_damage": counter, "target_loss": loss,
		"attacker_loss": mini(int(attacker.hp), maxi(0, counter - int(attacker.shield)))}

func _resolve_attack(unit: Dictionary, selected_target: Dictionary, bonus: int = 0) -> void:
	var target: Dictionary = attack_defender(unit, selected_target)
	unit.attacked = true
	unit.moved = true
	if target.id != selected_target.id: _record("%s援护%s，代为承受攻击。" % [target.name, selected_target.name])
	var retort: int = Traps.attacked(self, target)
	last_combat = attack_forecast(unit, selected_target, bonus)
	var damage: int = damage_preview(unit, target) + bonus
	_hurt(target, damage)
	var advantage_text: String = "（兵种克制 +2）" if ADVANTAGE.get(unit.kind, "") == target.kind else ""
	_record("%s攻击%s，造成 %d 点伤害%s。" % [unit.name, target.name, damage, advantage_text])
	if target.hp > 0 and not is_escort_unit(target.id) and distance(unit.pos, target.pos) <= attack_range(target):
		var counter: int = damage_preview(target, unit)
		_hurt(unit, counter)
		_record("%s反击，造成 %d 点伤害。" % [target.name, counter])
	if retort > 0 and unit.hp > 0:
		_hurt(unit, retort)
		last_combat["retort_damage"] = retort
		_record("反刺陷阱对%s造成 %d 点伤害。" % [unit.name, retort])

func _resolve_unit_skill(unit: Dictionary, cell: Vector2i) -> void:
	unit["skill_used"] = true
	match String(unit.kind):
		"sword": unit.shield = maxi(3, int(unit.shield))
		"spear": unit["guarding"] = true
		"cavalry":
			_move_unit(unit, cell)
		"archer": _resolve_attack(unit, unit_at(cell), 1)
		"mage": _spell_hit(unit_at(cell), fire_damage(3))
		"healer":
			var target: Dictionary = unit_at(cell)
			target.hp = mini(int(target.max_hp), int(target.hp) + 3)
	unit.moved = true
	if unit.kind != "cavalry": unit.attacked = true
	_record("%s发动「%s」。" % [unit.name, unit_skill(unit).name])

func unit_cast_range(unit: Dictionary) -> int:
	return 4 if unit.kind == "mage" else 3

func hero_cast_range(side: int) -> int:
	return int(hero(side).get("skill_range", 3))

func can_cast_at(cell: Vector2i, side: int) -> bool:
	if not inside(cell): return false
	for caster: Dictionary in units:
		if caster.side == side and distance(caster.pos, cell) <= unit_cast_range(caster): return true
	return false

func casting_cells(side: int, leader_only: bool = false) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var leader: Dictionary = commander(side)
	for y: int in range(height):
		for x: int in range(width):
			var cell := Vector2i(x, y)
			var covered: bool = (not leader.is_empty() and distance(leader.pos, cell) <= hero_cast_range(side)) if leader_only else can_cast_at(cell, side)
			if covered: result.append(cell)
	return result

static func is_global_card(card: Dictionary) -> bool:
	return card.get("effect", "") in GLOBAL_EFFECTS

func spell_cells(card: Dictionary, side: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var global_target: Array[Vector2i] = [Vector2i(-1, -1)]
	if card.type == "trap": return Traps.targets(self, card, side)
	if card.effect == "scheduled": return Orders.targets(self, side)
	if card.effect == "supply": return global_target if not supply_cards(side, card.supply).is_empty() else result
	if card.effect == "reclaim": return global_target if not reclaim_cards(side, card.reclaim).is_empty() else result
	if card.effect == "reveal_traps": return casting_cells(side)
	if card.effect == "recall_fallen": return global_target if not fallen_cards(card, side).is_empty() else result
	if card.effect == "redeploy": return deployment_cells(side) if not fallen_cards(card, side).is_empty() else result
	if card.effect == "muster": return deployment_cells(side) if not supply_cards(side, card.recruits).is_empty() else result
	if card.effect == "choice":
		for target: Dictionary in units:
			var mode: Dictionary = choice_mode(card, target.pos, side)
			if can_cast_at(target.pos, side) and not Formation.recipients(self, mode, target.pos, side).is_empty():
				result.append(target.pos)
		return result
	if card.effect == "formation" or card.effect == "roadwork":
		for cell: Vector2i in casting_cells(side):
			var useful: bool = not Formation.recipients(self, card, cell, side).is_empty() if card.effect == "formation" else passable(cell) and not roadwork_cells(cell, card).is_empty()
			if useful: result.append(cell)
		return result
	if card.effect == "rally_heal":
		for cell: Vector2i in casting_cells(side):
			for ally: Dictionary in units:
				if ally.side == side and ally.hp < ally.max_hp and distance(ally.pos, cell) <= 1:
					result.append(cell); break
		return result
	if card.effect == "mana": return global_target if players[side].mana < 10 else result
	if card.effect == "clear_weather": return global_target if weather != "clear" else result
	if card.effect in ["draw", "weather"]:
		return global_target
	if card.effect == "terrain":
		for y: int in range(height):
			for x: int in range(width):
				var cell := Vector2i(x, y)
				var occupant: Dictionary = unit_at(cell)
				if card.terrain == "bridge":
					if ground(cell) != "water": continue
					var supported: bool = false
					for direction: Vector2i in DIRECTIONS:
						if passable(cell + direction): supported = true
					if not supported: continue
				elif not passable(cell) or ground(cell) in ["bridge", String(card.terrain)]: continue
				if not can_cast_at(cell, side): continue
				if card.terrain == "fort" and (occupant.is_empty() or occupant.side != side): continue
				result.append(cell)
		return result
	for target: Dictionary in units:
		var friendly: bool = target.side == side
		var valid: bool = false
		match String(card.effect):
			"damage", "area", "shatter_bolt": valid = not friendly
			"commission": valid = not friendly and target.kind != "commander"
			"cleanse_root": valid = friendly and (target.hp < target.max_hp or int(target.rooted_turns) > 0)
			"heal": valid = friendly and target.hp < target.max_hp
			"shield": valid = friendly and target.shield < card.amount
			"march": valid = friendly and target.kind != "commander" and target.moved and not target.attacked and not target.summoning and int(target.get("rooted_turns", 0)) == 0
			"repulse": valid = not friendly and target.kind != "commander"
			"root": valid = not friendly and target.kind != "commander" and int(target.get("rooted_turns", 0)) < 2
			"dispel": valid = not friendly and target.shield > 0
			"exchange": valid = friendly and target.kind != "commander" and distance(commander(side).pos, target.pos) <= 3
			"onslaught": valid = friendly and target.kind != "commander" and target.attacked and not target.summoning
			"recall": valid = friendly and target.kind != "commander" and target.has("card") and not is_escort_unit(target.id)
			"pullback":
				valid = friendly and target.kind != "commander" and (target.hp < target.max_hp
					or (card.get("cleanse", false) and target.rooted_turns > 0)
					or pullback_destination(target, side, int(card.steps)) != target.pos)
			"verdict": valid = not friendly and target.kind != "commander"
		if valid and can_cast_at(target.pos, side):
			result.append(target.pos)
	return result

func choice_mode(card: Dictionary, cell: Vector2i, side: int) -> Dictionary:
	var target: Dictionary = unit_at(cell)
	if target.is_empty(): return {}
	return card.modes.ally if target.side == side else card.modes.enemy

func muster_plan(card: Dictionary, center: Vector2i, side: int) -> Array[Dictionary]:
	var plan: Array[Dictionary] = []
	if not deployment_cells(side).has(center): return plan
	var cells: Array[Vector2i] = [center]
	# Reserve troops extend from the selected landing in the same order for both seats.
	for direction: Vector2i in DIRECTIONS:
		var cell: Vector2i = center + (direction if side == 0 else -direction)
		if passable(cell) and unit_at(cell).is_empty(): cells.append(cell)
	var reserves: Array[Dictionary] = supply_cards(side, card.recruits)
	var count: int = mini(UNIT_LIMIT - army_count(side), mini(cells.size(), reserves.size()))
	for index: int in range(count):
		plan.append({"instance": reserves[index], "cell": cells[index]})
	return plan

func roadwork_cells(center: Vector2i, spec: Dictionary) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var new_ground: String = spec.get("terrain", "road")
	# Earlier cards listed the chosen tile first, followed by its four neighbors.
	var footprint: Array[Vector2i] = [center]
	if spec.has("shape"): footprint = Formation.footprint(self, center, int(spec.radius), str(spec.shape))
	else:
		for direction: Vector2i in DIRECTIONS: footprint.append(center + direction)
	for cell: Vector2i in footprint:
		if passable(cell) and ground(cell) not in [new_ground, "bridge"]: result.append(cell)
	return result

func repulse_destination(target: Dictionary, side: int) -> Vector2i:
	var origin: Vector2i = commander(side).pos
	var difference: Vector2i = target.pos - origin
	var direction: Vector2i = Vector2i(signi(difference.x), 0) if absi(difference.x) > absi(difference.y) else Vector2i(0, signi(difference.y))
	var destination: Vector2i = target.pos + direction
	if direction == Vector2i.ZERO or not passable(destination) or not unit_at(destination).is_empty(): return target.pos
	return destination

func pullback_destination(target: Dictionary, side: int, steps: int) -> Vector2i:
	var leader: Dictionary = commander(side)
	var cell: Vector2i = target.pos
	if leader.is_empty(): return cell
	for step_index: int in range(steps):
		var remaining: int = distance(cell, leader.pos)
		var closer: Vector2i = cell
		for direction: Vector2i in DIRECTIONS:
			var candidate: Vector2i = cell + direction
			if distance(candidate, leader.pos) < remaining and passable(candidate) and unit_at(candidate).is_empty():
				closer = candidate
				break
		if closer == cell: break
		cell = closer
	return cell

func fallen_cards(card: Dictionary, side: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var discard: Array = players[side].discard
	for index: int in range(discard.size() - 1, -1, -1):
		var instance: Dictionary = discard[index]
		if not instance.has("unit_id"): continue
		var troop: Dictionary = definition(instance.card_id)
		if troop.type != "unit" or int(troop.cost) > int(card.max_cost): continue
		result.append(instance)
		if result.size() >= int(card.get("count", 1)): break
	return result

func card_targets(uid: int, side: int) -> Array[Vector2i]:
	var instance: Dictionary = hand_card(side, uid)
	if instance.is_empty():
		return []
	var card: Dictionary = card_for_play(definition(instance.card_id), side)
	return deployment_cells(side) if card.type == "unit" else spell_cells(card, side)

func damage_preview(attacker: Dictionary, target: Dictionary) -> int:
	return int(damage_breakdown(attacker, target).damage)

func damage_breakdown(attacker: Dictionary, target: Dictionary) -> Dictionary:
	var advantage: int = 2 if ADVANTAGE.get(attacker.kind, "") == target.kind else 0
	var elevation: int = 1 if ground(attacker.pos) == "hill" and ground(target.pos) != "hill" else 0
	var charge: int = 1 if attacker.kind == "cavalry" and attacker.side == active_side and int(attacker.get("last_move_distance", 0)) >= 3 else 0
	var close_penalty: int = 1 if attacker.kind == "archer" and distance(attacker.pos, target.pos) == 1 else 0
	var terrain_bonus: int = terrain_defense(target)
	var aura: int = aura_defense(target)
	var stance: int = 1 if target.kind == "spear" and int(target.get("last_move_distance", 0)) == 0 else 0
	var total_armor: int = int(target.defense) + terrain_bonus + aura + stance
	var pierce: int = mini(1, total_armor) if attacker.kind == "mage" else 0
	return {"damage": maxi(1, int(attacker.atk) + advantage + elevation + charge - close_penalty - total_armor + pierce),
		"base": int(attacker.atk), "advantage": advantage, "elevation": elevation, "charge": charge,
		"close_penalty": close_penalty, "armor": int(target.defense), "terrain": terrain_bonus,
		"aura": aura, "stance": stance, "pierce": pierce}

func fire_damage(amount: int) -> int:
	return maxi(1, amount + (1 if weather == "sun" else (-1 if weather == "rain" else 0)))

func spell_damage(card: Dictionary, side: int) -> int:
	var bonus: int = 1 if hero(side).id == "pyromancer" and not players[side].spell_boost_used else 0
	return fire_damage(int(card.amount) + bonus)

func verdict_damage(card: Dictionary, target: Dictionary) -> int:
	var granted: bool = (card.when == "wounded" and target.hp < target.max_hp) or (card.when == "shielded" and target.shield > 0)
	if card.when in ["flanked", "isolated"]:
		var adjacent: int = 0
		for direction: Vector2i in DIRECTIONS:
			var unit: Dictionary = unit_at(target.pos + direction)
			if unit.is_empty(): continue
			if card.when == "isolated" and unit.side == target.side: adjacent += 1
			elif card.when == "flanked" and unit.side != target.side and unit.kind != "commander": adjacent += 1
		granted = adjacent >= 2 if card.when == "flanked" else adjacent == 0
	return int(card.amount) + (int(card.bonus) if granted else 0)

func renewal_allies(side: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var leader: Dictionary = commander(side)
	if leader.is_empty(): return result
	var radius := hero_cast_range(side)
	for unit: Dictionary in units:
		if unit.side == side and unit.hp < unit.max_hp and distance(leader.pos, unit.pos) <= radius:
			result.append(unit)
	return result

func renewal_return(side: int) -> Dictionary:
	var skill := hero(side)
	if not skill.has("max_cost") or players[side].hand.size() >= HAND_LIMIT: return {}
	var fallen := fallen_cards(skill, side)
	return {} if fallen.is_empty() else fallen[0]

func hero_targets(side: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if commander(side).is_empty(): return result
	var effect: String = hero(side).effect
	if effect == "renewal":
		if tactics_revision >= 3 and renewal_allies(side).is_empty() and renewal_return(side).is_empty(): return result
		return [Vector2i(-1, -1)]
	for unit: Dictionary in units:
		if distance(commander(side).pos, unit.pos) > hero_cast_range(side): continue
		if effect == "firestrike" and unit.side != side: result.append(unit.pos)
		if effect == "blessing" and unit.side == side and (unit.shield < 5 or unit.hp < unit.max_hp): result.append(unit.pos)
	return result

func get_legal_actions(side: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if opening_pending() or winner != -1 or side != active_side:
		return result
	for instance: Dictionary in players[side].hand:
		var card: Dictionary = definition(instance.card_id)
		if card.cost <= players[side].mana:
			for cell: Vector2i in card_targets(instance.uid, side):
				result.append({"type": "play", "card_uid": instance.uid, "target": cell})
	for unit: Dictionary in units:
		if unit.side != side:
			continue
		for cell: Vector2i in movement_cells(unit):
			result.append({"type": "move", "unit_id": unit.id, "target": cell})
		for cell: Vector2i in attack_targets(unit):
			result.append({"type": "attack", "unit_id": unit.id, "target": cell})
		for cell: Vector2i in skill_targets(unit):
			result.append({"type": "unit_skill", "unit_id": unit.id, "target": cell})
	if players[side].skill_cooldown == 0 and players[side].mana >= hero(side).cost:
		for cell: Vector2i in hero_targets(side): result.append({"type": "hero", "target": cell})
	result.append({"type": "end_turn"})
	return result

func apply_action(action: Dictionary) -> Dictionary:
	if opening_pending(): return _error("双方确认起手牌后才能行动。")
	last_trap_events.clear(); last_movement_path.clear(); last_combat.clear()
	last_order_event.clear()
	if winner != -1:
		return _error("对局已经结束，请重新开始。")
	var action_type: String = str(action.get("type", ""))
	if action_type == "end_turn":
		return end_turn()
	if not action.get("target") is Vector2i:
		return _error("请先选择一个有效目标。")
	var cell: Vector2i = action.target
	match action_type:
		"unit_skill":
			var caster: Dictionary = get_unit(int(action.get("unit_id", -1)))
			if caster.is_empty() or not skill_targets(caster).has(cell): return _error("技能不可用：检查己方单位、新兵/行动状态、1点法力、次数与目标范围。")
			players[active_side].mana -= int(unit_skill(caster).cost)
			_resolve_unit_skill(caster, cell)
		"hero":
			var leader_hero: Dictionary = hero(active_side)
			if players[active_side].skill_cooldown > 0: return _error("指挥官技能仍在冷却。")
			if players[active_side].mana < leader_hero.cost: return _error("法力不足，无法发动指挥官技能。")
			if not hero_targets(active_side).has(cell): return _error("目标超出指挥官技能范围，或不符合技能条件。")
			players[active_side].mana -= int(leader_hero.cost)
			players[active_side].skill_cooldown = int(leader_hero.cooldown)
			_resolve_hero(leader_hero, cell)
			_record("%s发动「%s」。" % [leader_hero.name, leader_hero.skill])
		"play":
			var instance: Dictionary = hand_card(active_side, int(action.get("card_uid", -1)))
			if instance.is_empty(): return _error("这张牌不在当前玩家手中。")
			var card: Dictionary = card_for_play(definition(instance.card_id), active_side)
			if card.cost > players[active_side].mana: return _error("法力不足，无法使用这张牌。")
			if not card_targets(instance.uid, active_side).has(cell):
				if card.get("effect", "") == "recall_fallen": return _error("弃牌堆中没有符合条件的阵亡部队。")
				if card.get("effect", "") == "redeploy": return _error("返场需要符合条件的阵亡部队、一处相邻空地和空余部队位。")
				if card.get("effect", "") == "supply": return _error("牌库里没有符合条件的补给牌。")
				if card.get("effect", "") == "reclaim": return _error("弃牌堆没有符合条件、可回收的牌。")
				if card.get("effect", "") == "muster": return _error("征召需要牌库有合适的部队、余下部队位和一处邻接友军的空地。")
				if card.get("effect", "") == "choice": return _error("请选择施法范围内有效的友军或敌军作为中心。")
				if card.get("effect", "") == "scheduled" and not Orders.for_side(self, active_side).is_empty(): return _error("己方已有一条待结算的地格军令。")
				return _error("部署需紧邻己方部队的空地（上下左右），最多 6 支部队。" if card.type == "unit" else "目标需在友军3格内（法师4格），且满足卡牌条件；换位限指挥官3格。")
			# All validation happens before resource payment or zone mutation.
			players[active_side].mana -= int(card.cost)
			players[active_side].hand.erase(instance)
			if combo_ready(card, active_side): _record("「%s」触发连携。" % card.name)
			if escalation_ready(card, active_side): _record("「%s」已达到法力上限强化。" % card.name)
			hand_played_this_turn = true
			if card.type == "unit":
				_resolve_entry(card, _deploy_card(instance, card, cell))
			elif card.type == "trap": Traps.place(self, instance, card, cell)
			elif card.effect == "scheduled": Orders.place(self, instance, card, cell)
			else:
				players[active_side].discard.append(instance)
				_resolve_spell(card, cell)
			if card.type != "trap" and card.get("effect", "") != "scheduled": _record("%s使用了「%s」。" % [side_name(active_side), card.name])
		"move", "attack":
			var unit: Dictionary = get_unit(int(action.get("unit_id", -1)))
			if unit.is_empty() or unit.side != active_side: return _error("请选择己方部队。")
			if action_type == "move":
				if not movement_cells(unit).has(cell): return _error("无法移动至此处：检查行动次数、阻挡和移动范围。")
				_move_unit(unit, cell)
				unit.moved = true
				_record("%s推进至 %s。" % [unit.name, cell_name(unit.pos)])
			else:
				if not attack_targets(unit).has(cell): return _error("无法攻击此目标：检查射程或本回合行动状态。")
				_resolve_attack(unit, unit_at(cell))
		_:
			return _error("未知的操作。")
	_cleanup()
	_check_winner()
	changed.emit()
	return {"ok": true, "message": log_lines.back()}

func end_turn() -> Dictionary:
	if opening_pending(): return _error("双方确认起手牌后才能结束回合。")
	if winner != -1:
		return _error("对局已经结束。")
	last_trap_events.clear(); last_movement_path.clear(); last_combat.clear()
	last_order_event.clear()
	active_side = 1 - active_side
	turn += 1
	_start_turn()
	changed.emit()
	return {"ok": true, "message": log_lines.back() if winner != -1 else "%s的回合" % side_name(active_side)}

func advance_clock(seconds: float) -> bool:
	if opening_pending() or winner != -1 or seconds <= 0 or not is_finite(seconds): return false
	time_remaining = maxf(0, time_remaining - seconds)
	if time_remaining > 0: return false
	_record("%s行动时间用尽，自动结束回合。" % side_name(active_side))
	end_turn()
	return true

static func ready_unit_for_turn(unit: Dictionary) -> void:
	unit.skill_used = false
	unit.guarding = false
	unit.moved = false
	unit.attacked = false
	unit.summoning = false
	unit.last_move_distance = 0
	unit.rooted_turns = maxi(0, int(unit.get("rooted_turns", 0)) - 1)

func _start_turn() -> void:
	time_remaining = turn_time_limit
	hand_played_this_turn = false
	if weather_remaining > 0:
		weather_remaining -= 1
		if weather_remaining == 0:
			_record("%s散去，战场恢复晴朗。" % WEATHER[weather].name)
			weather = "clear"
	if Orders.resolve(self):
		_cleanup()
		_check_winner()
		if winner != -1: return
	var player: Dictionary = players[active_side]
	player.skill_cooldown = maxi(0, int(player.skill_cooldown) - 1)
	player.spell_boost_used = false
	player.max_mana = mini(10, int(player.max_mana) + 1)
	player.mana = player.max_mana
	for unit: Dictionary in units:
		if unit.side == active_side:
			ready_unit_for_turn(unit)
			if ground(unit.pos) == "ruins" or (hero(active_side).id == "grove" and ground(unit.pos) == "forest"):
				unit.hp = mini(int(unit.max_hp), int(unit.hp) + 1)
	for healer: Dictionary in units:
		if healer.side == active_side and healer.kind == "healer":
			for target: Dictionary in units:
				if target.side == active_side and distance(healer.pos, target.pos) <= 1:
					target.hp = mini(int(target.max_hp), int(target.hp) + (2 if weather == "sun" else 1))
	_draw(active_side, 1)
	_cleanup()
	_check_winner()
	ControlObjective.check_turn(self)
	if winner != -1: return
	_record("%s回合 · 法力 %d/%d" % [side_name(active_side), player.mana, player.max_mana])

## Ordinary draws only. Supply, reclaim and reserve draws stop at available cards.
func draw_fatigue(side: int, amount: int) -> int:
	var missing: int = maxi(0, amount - players[side].deck.size())
	var total: int = 0
	for index: int in range(missing): total += int(players[side].fatigue) + index + 1
	return total

func _draw(side: int, amount: int) -> void:
	var player: Dictionary = players[side]
	for draw_index: int in range(amount):
		if player.deck.is_empty():
			player.fatigue += 1
			var leader: Dictionary = commander(side)
			if not leader.is_empty(): _hurt(leader, player.fatigue)
			_record("%s牌库耗尽，受到 %d 点疲劳伤害。" % [side_name(side), player.fatigue])
			continue
		var card: Dictionary = player.deck.pop_back()
		if player.hand.size() >= HAND_LIMIT:
			player.discard.append(card)
			_record("%s手牌已满，弃置「%s」。" % [side_name(side), definition(card.card_id).name])
		else:
			player.hand.append(card)

func _draw_reserves(side: int, amount: int) -> void:
	_draw(side, mini(amount, players[side].deck.size()))

func supply_cards(side: int, requests: Array) -> Array[Dictionary]:
	return _match_reserves(players[side].deck, requests)

func reclaim_cards(side: int, requests: Array) -> Array[Dictionary]:
	return _match_reserves(players[side].discard, requests, true)

func _match_reserves(zone: Array, requests: Array, reclaiming: bool = false) -> Array[Dictionary]:
	var matches: Array[Dictionary] = []
	for request: Dictionary in requests:
		for index: int in range(zone.size() - 1, -1, -1):
			var instance: Dictionary = zone[index]
			if matches.has(instance): continue
			var card: Dictionary = definition(instance.card_id)
			if card.type != request.type or int(card.cost) < int(request.get("min", 0)) or int(card.cost) > int(request.get("max", 10)): continue
			if reclaiming and (card.type == "unit" or card.has("reclaim")): continue
			matches.append(instance)
			break
	return matches

func draw_supply(side: int, requests: Array) -> void:
	if requests.is_empty(): return
	var player: Dictionary = players[side]
	var received: int = 0
	for instance: Dictionary in supply_cards(side, requests):
		if player.hand.size() >= HAND_LIMIT: break
		player.deck.erase(instance)
		player.hand.append(instance)
		received += 1
	if received > 0: _record("%s定向补给 %d 张牌。" % [side_name(side), received])

func recover_reserves(side: int, requests: Array) -> void:
	if requests.is_empty(): return
	var player: Dictionary = players[side]
	for instance: Dictionary in reclaim_cards(side, requests):
		if player.hand.size() >= HAND_LIMIT: break
		player.discard.erase(instance)
		player.hand.append(instance)
		_record("%s从弃牌堆收回「%s」。" % [side_name(side), definition(instance.card_id).name])

func _spawn(card: Dictionary, cell: Vector2i, side: int) -> int:
	var unit_id: int = _id()
	units.append({"id": unit_id, "side": side, "name": card.name, "kind": card.kind,
		"short": card.short, "hp": card.hp, "max_hp": card.hp, "atk": card.atk,
		"defense": card.defense, "move": card.move, "range": card.range,
		"shield": 0, "pos": cell, "moved": true, "attacked": true, "summoning": true, "last_move_distance": 0, "rooted_turns": 0, "skill_used": false, "guarding": false})
	return unit_id

func _deploy_card(instance: Dictionary, card: Dictionary, cell: Vector2i) -> Dictionary:
	instance["unit_id"] = _spawn(card, cell, active_side)
	var unit: Dictionary = units.back()
	unit["card"] = instance
	if weather == "lanterns": unit.shield = mini(5, int(unit.shield) + 1)
	return unit

func _resolve_entry(card: Dictionary, unit: Dictionary) -> void:
	var effects: Dictionary = card.get("entry", {})
	if effects.is_empty() or not entry_active(effects, unit.pos): return
	_record("%s结算进场效果。" % unit.name)
	if effects.get("guard", false): unit.guarding = true
	if effects.get("vanguard", false):
		unit.moved = false
		unit.attacked = false
	unit.shield = mini(5, int(unit.shield) + int(effects.get("self_shield", 0)))
	if effects.get("reveal", false): Traps.reveal(self, unit.pos, active_side)
	Formation.resolve(self, effects, unit.pos, active_side)
	var draws: int = int(effects.get("draw", 0))
	if draws > 0: _draw(active_side, draws)
	draw_supply(active_side, effects.get("supply", []))
	recover_reserves(active_side, effects.get("reclaim", []))

func entry_active(entry: Dictionary, cell: Vector2i) -> bool:
	return not entry.has("on_ground") or entry.on_ground.has(ground(cell))

func _return_fallen(instance: Dictionary) -> void:
	var player: Dictionary = players[active_side]
	player.discard.erase(instance)
	instance.erase("unit_id")
	player.hand.append(instance)
	_record("从阵亡记录中收回「%s」。" % definition(instance.card_id).name)

func _resolve_spell(card: Dictionary, cell: Vector2i) -> void:
	var target: Dictionary = unit_at(cell)
	match String(card.effect):
		"formation":
			Formation.resolve(self, card, cell, active_side)
			_draw_reserves(active_side, int(card.get("draw", 0)))
		"choice":
			var mode: Dictionary = choice_mode(card, cell, active_side)
			_record("「%s」执行「%s」。" % [card.name, mode.label])
			Formation.resolve(self, mode, cell, active_side)
		"muster":
			for landing: Dictionary in muster_plan(card, cell, active_side):
				var instance: Dictionary = landing.instance
				players[active_side].deck.erase(instance)
				var unit: Dictionary = _deploy_card(instance, definition(instance.card_id), landing.cell)
				unit.shield = mini(5, int(unit.shield) + int(card.get("self_shield", 0)))
				_record("%s由牌库征召至%s。" % [unit.name, cell_name(unit.pos)])
		"recall":
			var instance: Dictionary = target.card
			instance.erase("unit_id")
			units.erase(target)
			players[active_side].hand.append(instance)
			_record("%s返回手牌。" % target.name)
			_draw_reserves(active_side, int(card.get("draw", 0)))
		"recall_fallen":
			for instance: Dictionary in fallen_cards(card, active_side):
				if players[active_side].hand.size() >= HAND_LIMIT: break
				_return_fallen(instance)
		"redeploy":
			var instance: Dictionary = fallen_cards(card, active_side)[0]
			players[active_side].discard.erase(instance)
			var unit: Dictionary = _deploy_card(instance, definition(instance.card_id), cell)
			unit.shield = mini(5, int(unit.shield) + int(card.get("self_shield", 0)))
			_record("%s从阵亡记录返场。" % unit.name)
		"pullback":
			var destination: Vector2i = pullback_destination(target, active_side, int(card.steps))
			if destination != target.pos:
				target.pos = destination
				_record("%s被牵回%s。" % [target.name, cell_name(destination)])
			target.hp = mini(int(target.max_hp), int(target.hp) + int(card.healing))
			if card.get("cleanse", false): target.rooted_turns = 0
		"verdict":
			var damage: int = verdict_damage(card, target)
			if card.get("shatter", false): target.shield = 0
			_spell_hit(target, damage)
			if target.hp <= 0:
				_draw_reserves(active_side, int(card.get("kill_draw", 0)))
				var player: Dictionary = players[active_side]
				var refund: int = mini(10 - int(player.mana), int(card.get("kill_mana", 0)))
				if refund > 0:
					player.mana += refund
					_record("「%s」击破目标，返还 %d 点法力。" % [card.name, refund])
		"commission":
			_spell_hit(target, int(card.amount))
			if target.hp <= 0: draw_supply(active_side, card.supply)
		"supply": draw_supply(active_side, card.supply)
		"roadwork":
			var new_ground: String = card.get("terrain", "road")
			var reinforce: int = int(card.get("reinforce", 0))
			for site: Vector2i in roadwork_cells(cell, card):
				terrain[site] = new_ground
				_record("%s变为%s。" % [cell_name(site), TERRAIN[new_ground].name])
				if reinforce == 0: continue
				var occupant: Dictionary = unit_at(site)
				if not occupant.is_empty() and occupant.side == active_side: occupant.shield = mini(5, int(occupant.shield) + reinforce)
		"shatter_bolt":
			target.shield = 0
			_spell_hit(target, spell_damage(card, active_side))
		"rally_heal":
			for ally: Dictionary in units:
				if ally.side == active_side and distance(ally.pos, cell) <= 1: ally.hp = mini(int(ally.max_hp), int(ally.hp) + int(card.amount))
		"cleanse_root":
			target.rooted_turns = 0
			target.hp = mini(int(target.max_hp), int(target.hp) + int(card.amount))
		"reveal_traps": Traps.reveal(self, cell, active_side)
		"damage": _spell_hit(target, spell_damage(card, active_side))
		"area":
			for unit: Dictionary in units:
				if unit.side != active_side and distance(unit.pos, cell) <= 1:
					_spell_hit(unit, spell_damage(card, active_side))
		"heal": target.hp = mini(int(target.max_hp), int(target.hp) + int(card.amount))
		"shield": target.shield = card.amount
		"march": target.moved = false
		"draw": _draw(active_side, card.amount)
		"mana": players[active_side].mana = mini(10, int(players[active_side].mana) + int(card.amount))
		"weather":
			weather = card.weather
			weather_remaining = int(card.duration)
			_record("环境变为%s，持续 %d 个行动回合（双方回合都计时）。" % [WEATHER[weather].name, weather_remaining])
			if card.has("rally"): Formation.resolve(self, card.rally, commander(active_side).pos, active_side)
			_draw_reserves(active_side, int(card.get("draw", 0)))
			draw_supply(active_side, card.get("supply", []))
		"terrain":
			terrain[cell] = card.terrain
			_record("%s变为%s。" % [cell_name(cell), TERRAIN[String(card.terrain)].name])
		"repulse":
			var destination: Vector2i = repulse_destination(target, active_side)
			_spell_hit(target, int(card.amount) + (1 if destination == target.pos else 0))
			if target.hp > 0 and destination != target.pos:
				target.pos = destination
				_record("%s被击退到%s。" % [target.name, cell_name(destination)])
		"root": target.rooted_turns = 2
		"dispel": target.shield = 0
		"exchange":
			var leader: Dictionary = commander(active_side)
			var previous: Vector2i = leader.pos
			leader.pos = target.pos
			target.pos = previous
		"onslaught": target.attacked = false
		"clear_weather":
			weather = "clear"
			weather_remaining = 0
			_record("天气被驱散，战场恢复晴朗。")
	if card.effect in ["damage", "area", "shatter_bolt"] or card.get("fire", false): players[active_side].spell_boost_used = true
	if card.has("reclaim"): recover_reserves(active_side, card.reclaim)

func _resolve_hero(leader_hero: Dictionary, cell: Vector2i) -> void:
	var target: Dictionary = unit_at(cell)
	match String(leader_hero.effect):
		"blessing":
			target.hp = mini(int(target.max_hp), int(target.hp) + 2)
			target.shield = mini(5, int(target.shield) + int(leader_hero.amount))
		"firestrike": _spell_hit(target, fire_damage(int(leader_hero.amount)))
		"renewal":
			for unit: Dictionary in renewal_allies(active_side):
				unit.hp = mini(int(unit.max_hp), int(unit.hp) + int(leader_hero.amount))
			if tactics_revision < 3:
				_draw(active_side, 1)
			else:
				var returning := renewal_return(active_side)
				if not returning.is_empty(): _return_fallen(returning)

func _spell_hit(target: Dictionary, amount: int, source_side: int = -1) -> void:
	Traps.spelled(self, target, active_side if source_side == -1 else source_side)
	_hurt(target, amount)

func _hurt(target: Dictionary, amount: int) -> void:
	var absorbed: int = mini(int(target.shield), amount)
	target.shield -= absorbed
	target.hp -= amount - absorbed

func _cleanup() -> void:
	while true:
		var fallen: Array[Dictionary] = []
		for index: int in range(units.size() - 1, -1, -1):
			var unit: Dictionary = units[index]
			if unit.hp > 0: continue
			if unit.has("card"):
				players[unit.side].discard.append(unit.card)
				if definition(unit.card.card_id).has("fall"): fallen.append(unit)
			_record("%s倒下了。" % unit.name)
			units.remove_at(index)
		Traps.cleanup(self)
		if fallen.is_empty(): return
		# Remove each wave of casualties before their effects can hit survivors.
		for unit: Dictionary in fallen:
			var effect: Dictionary = definition(unit.card.card_id).fall
			_record("%s结算阵亡效果。" % unit.name)
			Formation.resolve(self, effect, unit.pos, unit.side)
			_draw_reserves(unit.side, int(effect.get("draw", 0)))
			draw_supply(unit.side, effect.get("supply", []))
			recover_reserves(unit.side, effect.get("reclaim", []))

func _check_winner() -> void:
	var blue_alive: bool = not commander(0).is_empty()
	var red_alive: bool = not commander(1).is_empty()
	if ControlObjective.is_escort(objective):
		var escort: Dictionary = escort_unit()
		if escort.is_empty():
			winner = 1
			_record(ControlObjective.result_text(objective, false, true))
			return
		if blue_alive and red_alive and escort.pos == ControlObjective.position(objective.cells[0]):
			objective["streak"] = 1
			winner = 0
			_record(ControlObjective.result_text(objective, true))
			return
	if blue_alive and red_alive: return
	winner = 2 if not blue_alive and not red_alive else (0 if blue_alive else 1)
	if not objective.is_empty() and not blue_alive: winner = 1
	_record("双方指挥官同时倒下，平局。" if winner == 2 else "%s取得胜利！" % side_name(winner))

func _record(message: String) -> void:
	log_lines.append(message)
	if log_lines.size() > 80: log_lines.pop_front()

func _error(message: String) -> Dictionary:
	return {"ok": false, "message": message}

func side_name(side: int) -> String:
	if players[side].has("hero_display"): return str(players[side].hero_display.name) + "所部"
	return "苍蓝军团" if side == 0 else "赤曜军团"

func cell_name(cell: Vector2i) -> String:
	return "%s%d" % [String.chr(65 + cell.x), height - cell.y]
