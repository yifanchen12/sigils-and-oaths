extends RefCounted
## Only run after a direct preview predicts a death with a fall effect.
## The live action and the preview both use Battle's cleanup order and victory rules.

class Rehearsal extends "res://scripts/battle.gd":
	var before_falls: Array[Dictionary] = []

	func _cleanup() -> void:
		# Include new deployments. Preserve any direct damage, counterattack or displacement.
		before_falls = units.duplicate(true)
		super._cleanup()

static func _has_fall(battle: Battle, unit: Dictionary) -> bool:
	return unit.has("card") and battle.definition(unit.card.card_id).has("fall")

static func _can_trigger(battle: Battle, action: Dictionary, direct: Dictionary) -> bool:
	if direct.has("defender_id"):
		var defender := battle.get_unit(direct.defender_id)
		var attacker := battle.get_unit(int(action.get("unit_id", -1)))
		return (_has_fall(battle, defender) and direct.target_loss >= defender.hp
			or _has_fall(battle, attacker) and direct.attacker_loss >= attacker.hp)
	for change: Dictionary in direct.get("changes", []):
		if change.hp_after <= 0 and _has_fall(battle, battle.get_unit(change.unit_id)): return true
	return false

static func _public_board(battle: Battle) -> Rehearsal:
	var side := battle.active_side
	var sim := Rehearsal.new(battle.match_seed, battle.map_definition.id)
	sim.active_side = side
	sim.tactics_revision = battle.tactics_revision
	sim.hand_played_this_turn = battle.hand_played_this_turn
	sim.turn = battle.turn
	sim.next_id = battle.next_id
	sim.weather = battle.weather
	sim.weather_remaining = battle.weather_remaining
	sim.terrain = battle.terrain.duplicate()
	sim.objective = battle.objective.duplicate(true)
	sim.units = battle.units.duplicate(true)
	sim.players[side] = battle.players[side].duplicate(true)
	# Enemy reserve draws cannot cause fatigue. Their private cards never enter this board.
	sim.players[1 - side] = {"hero_id": battle.players[1 - side].hero_id, "deck": [], "hand": [],
		"discard": [], "spell_boost_used": false}
	for trap: Dictionary in battle.traps:
		if trap.side == side: sim.traps.append(trap.duplicate(true))
	return sim

static func predict(battle: Battle, action: Dictionary, direct: Dictionary) -> Dictionary:
	if battle.winner != -1 or battle.opening_pending() or not _can_trigger(battle, action, direct): return {}
	var sim := _public_board(battle)
	if not sim.apply_action(action).ok: return {}
	var side := battle.active_side
	var sources: Array[String] = []
	var blast: Array[Vector2i] = []
	var changes: Array[Dictionary] = []
	var commander_falls := false
	for unit: Dictionary in sim.before_falls:
		var survivor := sim.get_unit(unit.id)
		if survivor.is_empty() and _has_fall(battle, unit):
			# Cleanup processes the first wave in reverse board order, before chained losses.
			if unit.hp <= 0: sources.push_front(unit.name)
			else: sources.append(unit.name)
			var effect: Dictionary = battle.definition(unit.card.card_id).fall
			if unit.side != side and effect.get("damage", 0) > 0:
				for cell: Vector2i in battle.Formation.footprint(battle, unit.pos, effect.get("radius", 1), effect.get("shape", "")):
					if not blast.has(cell): blast.append(cell)
		if unit.hp <= 0: continue
		var hp: int = survivor.get("hp", 0)
		var shield: int = survivor.get("shield", 0)
		if hp == unit.hp and shield == unit.shield: continue
		var leader: bool = unit.kind == "commander" and unit.side == side
		if leader and hp == 0: commander_falls = true
		# Text starts after the direct hit. Board bars need the net change from the live state.
		var origin := battle.get_unit(unit.id)
		var change := {"unit_id": unit.id, "name": unit.name, "friendly": unit.side == side, "position": unit.pos,
			"leader": leader, "hp_before": unit.hp, "hp_after": hp, "shield_before": unit.shield, "shield_after": shield,
			"net_loss": int(origin.get("hp", unit.hp)) - hp, "net_shield": shield - int(origin.get("shield", unit.shield))}
		if leader: changes.push_front(change)
		else: changes.append(change)
	if changes.is_empty() or sources.is_empty(): return {}
	return {"sources": sources, "changes": changes, "blast": blast, "side": side, "commander_falls": commander_falls,
		"winner": sim.winner, "uncertain": battle.Traps.count(battle, 1 - side) > 0}

static func _detail(change: Dictionary) -> String:
	var text := "我方" if change.friendly else "敌方"
	text += "指挥官" if change.leader else str(change.name)
	if change.hp_before != change.hp_after: text += " 生命 %d → %d" % [change.hp_before, change.hp_after]
	if change.shield_before != change.shield_after: text += " 护盾 %d → %d" % [change.shield_before, change.shield_after]
	return text

static func _outcome(result: Dictionary) -> String:
	if result.winner == 2: return "双方指挥官预计同时阵亡 · 平局"
	if result.winner == result.side: return "阵亡结算后预计获胜"
	if result.commander_falls: return "危险 · 我方指挥官预计阵亡，本战失利"
	if result.winner == 1 - result.side: return "危险 · 阵亡结算后预计失利"
	return ""

static func hint(result: Dictionary) -> String:
	if result.is_empty(): return ""
	var text := _outcome(result)
	if text.is_empty(): text = "阵亡效果 · " + _detail(result.changes[0])
	return text + (" · 未计敌方伏设" if result.uncertain else "")

static func describe(result: Dictionary) -> String:
	if result.is_empty(): return ""
	var lines := PackedStringArray()
	var outcome := _outcome(result)
	if not outcome.is_empty(): lines.append(outcome)
	var sources: Array = result.sources
	lines.append("阵亡效果 · " + (str(sources[0]) if sources.size() == 1 else "%d 名部队" % sources.size()))
	for change: Dictionary in result.changes: lines.append(_detail(change))
	if result.uncertain: lines.append("预估未计入敌方隐藏陷阱。")
	return "\n".join(lines)
