extends RefCounted
## Bounded, certain damage sequences from public state and our current hand.
## This does not simulate the battle or inspect hidden traps, cards or draws.
const MAX_ACTIONS := 3
const MAX_CANDIDATES := 22
const MAX_NODES := 12000

static func find_plan(battle: RefCounted) -> Dictionary:
	var report := {"actions": [], "nodes": 0, "candidates": 0, "budget_exhausted": false}
	if battle.winner != -1: return report
	var side: int = battle.active_side
	# Only the number of opposing face-down cards is public. Their effect and
	# protected unit are unknown, so no sequence is certified while any remain.
	if battle.Traps.count(battle, 1 - side) > 0: return report
	var defender: Dictionary = battle.commander(1 - side)
	if defender.is_empty(): return report
	var candidates := _candidates(battle, defender)
	report.candidates = candidates.size()
	if candidates.size() > MAX_CANDIDATES: return report
	# Even ignoring mana, shields and shared unit actions, these three largest
	# hits cannot finish. This cheap optimistic bound skips most healthy boards.
	var largest: Array[int] = []
	for candidate: Dictionary in candidates: largest.append(maxi(int(candidate.damage), int(candidate.later_damage)))
	largest.sort()
	var ceiling := 0
	for index: int in range(maxi(0, largest.size() - MAX_ACTIONS), largest.size()): ceiling += largest[index]
	if ceiling < int(defender.hp): return report
	var context := {"candidates": candidates, "report": report, "best": [], "best_cost": 1000}
	for depth: int in range(1, MAX_ACTIONS + 1):
		_search(context, depth, int(defender.hp), int(defender.shield), int(battle.players[side].mana),
			bool(battle.players[side].spell_boost_used), {}, [], 0)
		if not context.best.is_empty() or report.budget_exhausted: break
	report.actions = context.best
	return report

static func _candidates(battle: RefCounted, defender: Dictionary) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	var side: int = battle.active_side
	for instance: Dictionary in battle.players[side].hand:
		var card: Dictionary = battle.definition(instance.card_id)
		# Area damage and formation effects can kill other units and cause fall
		# effects. Combo/draw/reclaim chains also require a broader state model.
		if card.has("combo"): continue
		card = battle.card_for_play(card, side)
		if card.get("effect", "") not in ["damage", "shatter_bolt"]: continue
		if card.has("draw") or card.has("reclaim") or card.has("supply"): continue
		if not battle.card_targets(instance.uid, side).has(defender.pos): continue
		candidates.append({"action": {"type":"play", "card_uid":instance.uid, "target":defender.pos},
			"resource":"card:%d" % instance.uid, "cost":int(card.cost), "damage":battle.spell_damage(card, side),
			"later_damage":battle.fire_damage(int(card.amount)), "uses_first_spell":true,
			"shatter":card.effect == "shatter_bolt"})
	for unit: Dictionary in battle.units:
		if unit.side != side: continue
		if battle.attack_targets(unit).has(defender.pos):
			_add_attack(battle, candidates, unit, defender, false)
		if not battle.skill_targets(unit).has(defender.pos): continue
		if unit.kind == "archer": _add_attack(battle, candidates, unit, defender, true)
		elif unit.kind == "mage":
			candidates.append(_fixed({"type":"unit_skill", "unit_id":unit.id, "target":defender.pos},
				"unit:%d" % unit.id, int(battle.unit_skill(unit).cost), battle.fire_damage(3)))
	var hero: Dictionary = battle.hero(side)
	if hero.effect == "firestrike" and battle.players[side].skill_cooldown == 0 and battle.players[side].mana >= hero.cost and battle.hero_targets(side).has(defender.pos):
		candidates.append(_fixed({"type":"hero", "target":defender.pos}, "hero", int(hero.cost), battle.fire_damage(int(hero.amount))))
	return candidates

static func _fixed(action: Dictionary, resource: String, cost: int, damage: int) -> Dictionary:
	return {"action":action, "resource":resource, "cost":cost, "damage":damage,
		"later_damage":damage, "uses_first_spell":false, "shatter":false}

static func _add_attack(battle: RefCounted, candidates: Array[Dictionary], unit: Dictionary, defender: Dictionary, skill: bool) -> void:
	var forecast: Dictionary = battle.attack_forecast(unit, defender, 1 if skill else 0)
	# Guard removal and a dying attacker's fall effects need full combat state.
	# Retaliation can only shrink after earlier damage to this same commander.
	if forecast.intercepted or int(forecast.attacker_loss) >= int(unit.hp): return
	var action := {"type":"unit_skill" if skill else "attack", "unit_id":unit.id, "target":defender.pos}
	candidates.append(_fixed(action, "unit:%d" % unit.id, int(battle.unit_skill(unit).cost) if skill else 0, int(forecast.damage)))

static func _search(context: Dictionary, remaining: int, hp: int, shield: int, mana: int,
	spell_used: bool, used: Dictionary, path: Array, cost: int) -> void:
	if hp <= 0:
		if cost < context.best_cost:
			context.best_cost = cost
			context.best = path.duplicate(true)
		return
	if remaining == 0 or cost > context.best_cost: return
	for candidate: Dictionary in context.candidates:
		if used.has(candidate.resource) or candidate.cost > mana: continue
		if context.report.nodes >= MAX_NODES:
			context.report.budget_exhausted = true
			return
		context.report.nodes += 1
		var damage: int = candidate.later_damage if candidate.uses_first_spell and spell_used else candidate.damage
		var before_shield: int = 0 if candidate.shatter else shield
		var absorbed: int = mini(before_shield, damage)
		used[candidate.resource] = true
		path.append(candidate.action)
		_search(context, remaining - 1, hp - damage + absorbed, before_shield - absorbed, mana - int(candidate.cost),
			spell_used or candidate.uses_first_spell, used, path, cost + int(candidate.cost))
		path.pop_back()
		used.erase(candidate.resource)
		if context.report.budget_exhausted: return
