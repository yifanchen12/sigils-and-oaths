class_name EffectForecast
extends RefCounted
## Read-only, numeric target previews. Legality and damage values come from Battle.

## Only direct draws can exhaust the deck during play. Death effects, reserve
## draws and traps that may trigger on a later turn are not immediate draws.
static func fatigue(battle: Battle, side: int, card: Dictionary = {}, renewal: bool = false) -> Dictionary:
	if battle.winner != -1: return {}
	if renewal and battle.tactics_revision >= 3: return {}
	var count: int = 1
	if not card.is_empty():
		var effective := battle.card_for_play(card, side)
		count = int(effective.amount) if effective.get("effect") == "draw" else int(effective.get("entry", {}).get("draw", 0))
	var damage := battle.draw_fatigue(side, count)
	if damage == 0: return {}
	var leader: Dictionary = battle.commander(side)
	if leader.is_empty(): return {}
	var heal: int = mini(2, int(leader.max_hp) - int(leader.hp)) if renewal else 0
	var absorbed := mini(int(leader.shield), damage)
	var after := maxi(0, int(leader.hp) + heal - damage + absorbed)
	return {"draws": count, "empty": count - battle.players[side].deck.size(), "damage": damage,
		"heal": heal, "absorbed": absorbed, "before": leader.hp, "after": after, "lethal": after == 0}

static func fatigue_text(risk: Dictionary, show_hp: bool = true) -> String:
	if risk.is_empty(): return ""
	var text := "空抽 %d 次，疲劳伤害 %d" % [risk.empty, risk.damage]
	if risk.heal > 0: text = "先恢复 %d 生命，" % risk.heal + text
	if risk.absorbed > 0: text += "，护盾抵消 %d" % risk.absorbed
	if show_hp: text += "。指挥官生命 %d → %d" % [risk.before, risk.after]
	return text + "。"

static func predict(battle: Battle, action: Dictionary) -> Dictionary:
	if battle.winner != -1 or not action.get("target") is Vector2i: return {}
	var cell: Vector2i = action.target
	var target: Dictionary = battle.unit_at(cell)
	var title: String = ""
	var effect: String = ""
	var amount: int = 0
	var side: int = battle.active_side
	match str(action.get("type", "")):
		"unit_skill":
			var caster: Dictionary = battle.get_unit(int(action.get("unit_id", -1)))
			if caster.is_empty() or not battle.skill_targets(caster).has(cell): return {}
			title = battle.unit_skill(caster).name
			match String(caster.kind):
				"mage": effect = "damage"; amount = battle.fire_damage(3)
				"healer": effect = "heal"; amount = 3
				"sword": effect = "shield"; amount = 3
				_: return {}
		"play":
			var instance: Dictionary = battle.hand_card(side, int(action.get("card_uid", -1)))
			if instance.is_empty(): return {}
			var card: Dictionary = battle.card_for_play(battle.definition(instance.card_id), side)
			if card.cost > battle.players[side].mana or not battle.card_targets(instance.uid, side).has(cell): return {}
			title = card.name
			effect = str(card.get("effect", ""))
			var readiness: String = "\n连携已就绪，预估按强化效果计算。" if battle.combo_ready(card, side) else ""
			if battle.escalation_ready(card, side): readiness += "\n法力上限已达到 %d，预估包含强化。" % int(card.escalation.threshold)
			var entry: Dictionary = card.get("entry", {})
			if (entry.get("target_side", "") == "enemy" or entry.has("shape")) and battle.entry_active(entry, cell):
				return _formation_preview(battle, card, entry, cell, side, readiness)
			if effect == "choice":
				var mode: Dictionary = battle.choice_mode(card, cell, side)
				return _formation_preview(battle, card, mode, cell, side, "\n当前选择 · " + str(mode.label) + readiness)
			if effect == "muster":
				var cells: Array[Vector2i] = []
				var troops := PackedStringArray()
				for landing: Dictionary in battle.muster_plan(card, cell, side):
					cells.append(landing.cell)
					troops.append("%s · %s" % [battle.cell_name(landing.cell), battle.definition(landing.instance.card_id).name])
				var shield: int = int(card.get("self_shield", 0)) + int(battle.weather == "lanterns")
				var note: String = "从牌库征召 %d 支部队\n%s\n下个己方回合可行动，不结算进场效果。" % [troops.size(), "\n".join(troops)]
				if shield > 0: note += "\n每支带 %d 护盾。" % shield
				return {"title": title, "effect": effect, "art": card.id, "amount": 0, "target_id": -1, "changes": [], "cells": cells, "note": note}
			if effect == "formation":
				return _formation_preview(battle, card, card, cell, side, readiness)
			if effect == "scheduled":
				var note: String = "落点公开。对手有一个完整回合调整站位，军令在第 %d 回合开始时生效。\n%s" % [battle.turn + 2, card.text]
				return {"title": title, "effect": effect, "art": card.id, "amount": int(card.get("damage", 0)), "target_id": -1, "changes": [],
					"cells": battle.Formation.footprint(battle, cell, int(card.radius), str(card.get("shape", ""))), "note": note}
			if effect == "commission":
				amount = int(card.amount)
				var change: Dictionary = _change(target, "damage", amount)
				var note: String = "按实际击破结算补给。隐藏的术击反制可改变结果。"
				return {"title": title, "effect": effect, "art": card.id, "amount": amount, "target_id": target.id, "changes": [change], "note": note}
			if effect == "roadwork":
				var ground: String = card.get("terrain", "road")
				var sites: Array[Vector2i] = battle.roadwork_cells(cell, card)
				var gains: Array[Dictionary] = []
				var reinforce: int = int(card.get("reinforce", 0))
				if reinforce > 0:
					for site: Vector2i in sites:
						var occupant: Dictionary = battle.unit_at(site)
						if not occupant.is_empty() and occupant.side == side:
							gains.append(_change(occupant, "shield", mini(5, int(occupant.shield) + reinforce)))
				var note: String = "标出的格子将成为%s，桥梁和不可通行地形保留。" % battle.TERRAIN[ground].name
				if ground == "fort": note += "\n双方均可利用地形防御。"
				return {"title": title, "effect": effect, "art": card.id, "amount": 0, "target_id": -1, "changes": gains,
					"cells": sites, "ground_name": battle.TERRAIN[ground].name, "note": note + readiness}
			if effect == "redeploy":
				var troop: Dictionary = battle.definition(battle.fallen_cards(card, side)[0].card_id)
				var shield: int = int(card.get("self_shield", 0)) + int(battle.weather == "lanterns")
				return {"title": title, "effect": effect, "art": card.id, "amount": 0, "target_id": -1, "changes": [],
					"cells": [cell], "note": "「%s」以 %d 生命和 %d 护盾返场。下个己方回合可行动。" % [troop.name, troop.hp, shield]}
			if effect == "pullback":
				var change: Dictionary = _change(target, "heal", int(card.healing))
				var destination: Vector2i = battle.pullback_destination(target, side, int(card.steps))
				change["position_after"] = destination
				change["cleanse"] = card.get("cleanse", false) and target.rooted_turns > 0
				return {"title": title, "effect": effect, "art": card.id, "amount": 0, "target_id": target.id, "changes": [change],
					"cells": [cell] if destination == cell else [cell, destination], "note": "蓝色区域标示原位置和退回位置。"}
			if effect == "recall":
				return {"title": title, "effect": effect, "art": card.id, "amount": 0, "target_id": target.id, "changes": [],
					"note": "%s将返回手牌，附着伏设随之移除。" % target.name}
			if effect == "verdict":
				amount = battle.verdict_damage(card, target)
				var change: Dictionary = _change(target, "shatter_bolt" if card.get("shatter", false) else "damage", amount)
				var note: String = "预估按公开战况计算，隐藏陷阱可能改写结果。"
				if card.get("shatter", false) and target.shield > 0: note = "先清除当前护盾。\n" + note
				if card.has("kill_draw") and change.hp_after == 0 and not battle.players[side].deck.is_empty(): note = "若击破目标，抽1张。\n" + note
				if card.has("kill_mana"): note = "若击破目标，返还 %d 点本回合法力。\n" % int(card.kill_mana) + note
				if card.when == "flanked": note = ("已达成两面夹击。" if amount > card.amount else "尚未达成两面夹击。") + "\n" + note
				if card.when == "isolated": note = ("目标处于孤立。" if amount > card.amount else "目标有相邻友军。") + "\n" + note
				return {"title": title, "effect": effect, "art": card.id, "amount": amount, "target_id": target.id, "changes": [change], "note": note + readiness}
			if effect not in ["damage", "area", "heal", "shield", "dispel", "repulse", "shatter_bolt", "rally_heal", "cleanse_root"]: return {}
			if effect in ["damage", "area", "shatter_bolt"]: amount = battle.spell_damage(card, side)
			elif effect == "repulse": amount = int(card.amount) + (1 if battle.repulse_destination(target, side) == cell else 0)
			else: amount = int(card.get("amount", 0))
		"hero":
			var hero: Dictionary = battle.hero(side)
			if battle.players[side].skill_cooldown > 0 or battle.players[side].mana < hero.cost or not battle.hero_targets(side).has(cell): return {}
			title = hero.skill
			effect = "damage" if hero.effect == "firestrike" else str(hero.effect)
			if effect == "damage": amount = battle.fire_damage(int(hero.amount))
			elif effect == "blessing": amount = int(hero.amount)
			elif effect == "renewal" and battle.tactics_revision >= 3:
				return _renewal_preview(battle, side, hero)
			else: return {}
		_: return {}
	if target.is_empty() and effect != "rally_heal": return {}
	var changes: Array[Dictionary] = []
	if effect == "rally_heal":
		for ally: Dictionary in battle.units:
			if ally.side == side and battle.distance(ally.pos, cell) <= 1: changes.append(_change(ally, "heal", amount))
	elif effect == "area":
		for victim: Dictionary in battle.units:
			if victim.side != side and battle.distance(victim.pos, cell) <= 1: changes.append(_change(victim, "damage", amount))
	else:
		var change: Dictionary = _change(target, effect, amount)
		if effect == "repulse":
			change["position_after"] = battle.repulse_destination(target, side) if change.hp_after > 0 else target.pos
		changes.append(change)
	var note: String = ""
	match effect:
		"shatter_bolt": note = "先移除全部护盾，再结算法术伤害；不触发援护或受击陷阱。"
		"rally_heal": note = "目标格与相邻四格的友军同时恢复生命；不恢复行动。"
		"cleanse_root": note = "解除定身并恢复1生命；已经消耗的移动与攻击不会重置。"
		"damage", "area": note = "法术无视防御，护盾先抵挡；不触发援护或反击。"
		"heal": note = "恢复不超过生命上限；不会恢复目标的行动次数。"
		"shield": note = "护盾变为%d，不叠加。" % amount
		"blessing": note = "恢复 2 生命，增加 %d 护盾，护盾上限 5。" % amount
		"dispel": note = "仅移除护盾，不造成生命伤害。"
		"repulse": note = "退路受阻时增加1伤害；击破后不再位移。"
	if str(action.get("type", "")) == "unit_skill": note += "\n消耗1法力，结束施术部队的行动。"
	return {"title": title, "effect": effect, "amount": amount, "target_id": target.get("id", -1), "changes": changes, "note": note}

static func _renewal_preview(battle: Battle, side: int, hero: Dictionary) -> Dictionary:
	var changes: Array[Dictionary] = []
	var healed := 0
	for ally: Dictionary in battle.renewal_allies(side):
		var change := _change(ally, "heal", int(hero.amount))
		changes.append(change)
		healed += int(change.healing)
	var returning := battle.renewal_return(side)
	var note := "暂无符合条件的阵亡部队"
	if battle.players[side].hand.size() >= battle.HAND_LIMIT:
		note = "手牌已满，本次只治疗"
	elif not returning.is_empty():
		var card := battle.definition(returning.card_id)
		note = "收回「%s」· %d 费" % [card.name, card.cost]
	return {"title":hero.skill, "effect":"renewal", "target_id":battle.commander(side).id,
		"changes":changes, "amount":healed, "note":note, "return_id":returning.get("card_id", "")}

static func _formation_preview(battle: Battle, card: Dictionary, spec: Dictionary, cell: Vector2i, side: int, combo_note: String) -> Dictionary:
	var note: String = "预估按公开战况计算，实际结算可能触发隐藏陷阱。"
	if spec.has("grounds"):
		var names := PackedStringArray()
		for ground: String in spec.grounds: names.append(battle.TERRAIN[ground].name)
		note = "只影响处在%s的敌军。" % "、".join(names)
	if spec.has("draw"):
		note += "\n随后将从牌库抽最多%d张。" % mini(int(spec.draw), battle.players[side].deck.size())
	if spec.has("reclaim"):
		var cards: Array[Dictionary] = battle.reclaim_cards(side, spec.reclaim)
		if not cards.is_empty(): note += "\n可从弃牌堆收回%d张，受手牌上限约束。" % cards.size()
	return {"title": card.name, "effect": "formation", "art": card.id, "amount": battle.Formation.damage(battle, spec, side), "target_id": -1,
		"changes": battle.Formation.changes(battle, spec, cell, side), "cells": battle.Formation.footprint(battle, cell, int(spec.get("radius", 1)), str(spec.get("shape", ""))),
		"commander_amount": battle.Formation.damage(battle, spec, side, true), "note": note + combo_note}

static func _change(unit: Dictionary, effect: String, amount: int) -> Dictionary:
	var hp: int = unit.hp
	var shield: int = unit.shield
	if effect == "shatter_bolt": hp = maxi(0, hp - amount); shield = 0
	elif effect in ["damage", "area", "repulse"]:
		hp = maxi(0, hp - maxi(0, amount - shield))
		shield = maxi(0, shield - amount)
	elif effect in ["heal", "cleanse_root"]: hp = mini(int(unit.max_hp), hp + amount)
	elif effect == "shield": shield = amount
	elif effect == "dispel": shield = 0
	elif effect == "blessing":
		hp = mini(int(unit.max_hp), hp + 2)
		shield = mini(5, shield + amount)
	return {"unit_id": unit.id, "name": unit.name, "position_before": unit.pos, "hp_before": unit.hp, "hp_after": hp,
		"shield_before": unit.shield, "shield_after": shield, "hp_loss": maxi(0, int(unit.hp) - hp),
		"healing": maxi(0, hp - int(unit.hp)), "shield_delta": shield - int(unit.shield)}

static func describe(forecast: Dictionary, battle: Battle, compact: bool = false) -> String:
	var lines := PackedStringArray()
	if forecast.effect == "renewal":
		lines.append(forecast.note + "\n")
		lines.append("治疗 %d 人  ·  共恢复 %d 生命" % [forecast.changes.size(), forecast.amount])
		for change: Dictionary in forecast.changes:
			lines.append("%s  %s  +%d" % [battle.cell_name(change.position_before), change.name, change.healing])
		lines.append("\n点击指挥官或再按一次技能确认。右键取消。")
		return "\n".join(lines)
	if forecast.effect == "formation" and forecast.amount > 0:
		var group: String = "部队 %d 伤害 · 指挥官 %d 伤害" % [forecast.amount, forecast.commander_amount] if forecast.amount != forecast.commander_amount else "每名敌军 %d 点伤害" % forecast.amount
		var hostile: int = 0
		for change: Dictionary in forecast.changes:
			if not change.friendly: hostile += 1
		lines.append("%s · 命中敌军 %d 名\n" % [group, hostile])
	if forecast.effect == "roadwork": lines.append("将 %d 格改为%s\n" % [forecast.cells.size(), forecast.ground_name])
	if forecast.effect in ["damage", "area", "shatter_bolt"]: lines.append("本次火焰伤害 %d\n" % forecast.amount)
	if forecast.effect == "verdict": lines.append("本次法术伤害 %d\n" % forecast.amount)
	if forecast.effect == "commission": lines.append("术击伤害 %d\n" % forecast.amount)
	if forecast.effect == "area": lines.append("范围命中 %d 名敌军\n" % forecast.changes.size())
	for change: Dictionary in forecast.changes:
		var label: String = "%s · %s" % [battle.cell_name(change.position_before), change.name]
		lines.append(("%s  %d → %d" if compact else "%s\n生命 %d → %d") % [label, change.hp_before, change.hp_after])
		if change.shield_before != change.shield_after: lines.append("护盾 %d → %d" % [change.shield_before, change.shield_after])
		if change.get("root", false): lines.append("下回合定身")
		if change.get("cleanse", false): lines.append("解除定身")
		if change.get("refresh_move", false): lines.append("恢复移动")
		if change.get("refresh_attack", false): lines.append("恢复攻击")
		if change.has("position_after"): lines.append("结算位置 · %s" % battle.cell_name(change.position_after))
		if change.hp_after == 0: lines.append("预计击破")
		if not compact: lines.append("")
	lines.append(forecast.note)
	lines.append("\n点击高亮目标确认。")
	return "\n".join(lines)

static func hint(forecast: Dictionary) -> String:
	if forecast.effect == "renewal":
		return "月华回响 · 恢复 %d 生命 · %s · 再按技能确认，右键取消。" % [forecast.amount, forecast.note]
	if forecast.effect == "muster": return "%s · 征召 %d 支部队 · 点击确认，右键取消。" % [forecast.title, forecast.cells.size()]
	if forecast.effect == "scheduled": return "%s · 标记 %d 格 · 下个己方回合结算 · 点击设置，右键取消。" % [forecast.title, forecast.cells.size()]
	if forecast.effect == "roadwork": return "%s预估 · %d格改为%s · 点击确认，右键取消。" % [forecast.title, forecast.cells.size(), forecast.ground_name]
	if forecast.effect == "recall": return "%s · 点击确认回收，右键取消。" % forecast.title
	if forecast.effect == "redeploy": return "%s · %s" % [forecast.title, forecast.note]
	var loss: int = 0
	var healing: int = 0
	var shield: int = 0
	for change: Dictionary in forecast.changes:
		loss += int(change.hp_loss)
		healing += int(change.healing)
		shield += int(change.shield_delta)
	var values := PackedStringArray()
	if loss > 0: values.append("生命损失%d" % loss)
	if healing > 0: values.append("恢复%d生命" % healing)
	if shield > 0: values.append("增加%d护盾" % shield)
	elif shield < 0: values.append("减少%d护盾" % -shield)
	if forecast.effect == "pullback":
		var change: Dictionary = forecast.changes[0]
		if change.position_before != change.position_after: values.append("向后撤回")
		if change.cleanse: values.append("解除定身")
	if values.is_empty(): values.append("调整定身或行动" if forecast.effect == "formation" else "不改变生命与护盾")
	return "%s预估 · %d个目标 · %s · 点击确认，右键取消。" % [forecast.title, forecast.changes.size(), " / ".join(values)]
