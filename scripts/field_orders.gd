extends RefCounted
## Read the board after each action. Only ControlObjective awards progress.

const Objective = preload("res://scripts/control_objective.gd")
const TITLES := {"hold": "双点驻守", "relay": "依次接应", "escort": "护送担架队"}

static func describe(battle: Battle) -> Dictionary:
	if battle == null or battle.objective.is_empty(): return {}
	var goal := battle.objective
	var kind := "relay" if Objective.is_relay(goal) else ("escort" if Objective.is_escort(goal) else "hold")
	var ended := battle.winner != -1
	var needed: int = goal.required - goal.streak
	# The enemy half-turn still belongs to the round due at the next blue turn.
	var remaining := -1
	if Objective.has_deadline(goal):
		remaining = maxi(0, int(goal.round_limit) - floori((battle.turn - 1) / 2.0))
	# A missed hold resets the whole streak. A missed relay only costs one check.
	# Escorts win on arrival and can still reach the exit during the final round.
	var timed := not ended and remaining >= 0
	var too_late := timed and kind != "escort" and remaining < needed
	var required_after_miss: int = goal.required if kind == "hold" else needed
	var last_chance := timed and not too_late and remaining - 1 < required_after_miss
	var deadline := "剩 %d 轮" % remaining if remaining >= 0 else "不限轮次"
	var points: Array[Dictionary] = []
	var labels: PackedStringArray = []
	var wounded: PackedStringArray = []
	for index: int in range(goal.cells.size()):
		var cell := Objective.position(goal.cells[index])
		var unit := battle.unit_at(cell)
		if unit.get("hidden", false): unit = {}
		var state := "empty" if unit.is_empty() else ("held" if unit.side == 0 else "enemy")
		if needed == 0 or (kind == "relay" and index < goal.streak): state = "done"
		elif kind == "relay" and index > goal.streak: state = "later"
		var label := battle.cell_name(cell)
		labels.append(label)
		if kind == "hold" and state == "held" and unit.hp == 1: wounded.append(label)
		points.append({"cell": cell, "label": label, "state": state,
			"active": not ended and state not in ["done", "later"], "occupant": unit.get("name", "")})

	var progress := ""
	var rules := ""
	var advice := ""
	match kind:
		"hold":
			progress = "连续 %d/%d" % [goal.streak, goal.required]
			rules = "首回合不计。此后己方回合开始时，%s 两处都有友军才计一次，缺守则归零。连续守住 %d 次达标。守军可以换人，撤下伤兵后本回合补位。" % ["、".join(labels), goal.required]
		"relay":
			progress = "接应 %d/%d" % [goal.streak, goal.required]
			rules = "接应顺序  %s\n首回合不计。此后每次己方回合开始时只检查当前一站。有友军在场即记一站。已接应的站点可以离开，中断保留进度。" % " → ".join(labels)
		"escort":
			var escort := battle.escort_unit()
			var location := battle.cell_name(escort.pos) if not escort.is_empty() else ""
			progress = "%s → %s" % [location, labels[0]]
			if escort.is_empty(): progress = "担架队倒下"
			elif needed == 0: progress = "已抵达 " + labels[0]
			rules = "护送担架队到出口 %s。担架队可移动和治疗，不能普攻或反击。担架队须在行动结算后存活并停在出口，届时立即获胜。其他友军不能代替它。担架队倒下即败。" % labels[0]
			if not ended: advice = _escort_advice(points[0], location, escort, battle.active_side, last_chance)
	if remaining >= 0:
		rules += "\n限 %d 轮，%s。" % [goal.round_limit, deadline]
		rules += "最后一轮结束后仍未送达即超时。" if kind == "escort" else "最后一次检查先判达标，再判超时。"
	else: rules += "\n不限轮次。"
	rules += "我方指挥官必须存活。击败敌方指挥官也可获胜。"
	if ended:
		advice = _review(battle, kind, points)
	elif kind != "escort":
		if too_late:
			advice = "还需 %d 次，只剩 %d 次检查。可改攻敌方指挥官。" % [needed, remaining]
		else:
			advice = _station_advice(points, battle.active_side, kind == "relay", goal.streak, last_chance, "、".join(wounded))
	return {"kind": kind, "title": TITLES[kind], "progress": progress, "deadline": deadline,
		"remaining": remaining, "urgent": timed and (remaining <= 2 or last_chance or too_late),
		"last_chance": last_chance, "too_late": too_late,
		"advice": advice, "detail": rules + "\n" + advice, "points": points}

static func _review(battle: Battle, kind: String, points: Array[Dictionary]) -> String:
	if battle.winner == 2: return "双方战平。下次进攻前先给己方指挥官留好退路。"
	if kind == "escort" and battle.escort_unit().is_empty():
		return "担架队倒下。下次让前队先清路，担架队跟进。"
	if battle.commander(0).is_empty():
		return "我方指挥官倒下。下次分兵推进时留人掩护。"
	if battle.commander(1).is_empty():
		return "击败敌方指挥官取胜。任务吃紧时也可尝试这条路。"
	var goal := battle.objective
	if kind == "escort":
		if battle.winner == 0: return "担架队抵达 %s。护送时记得为担架队留出出口。" % points[0].label
		return "护送超时。下次提前为担架队清出通往 %s 的路。" % points[0].label
	if kind == "relay":
		if battle.winner == 0: return "全线接应完成。接力时可让前站守军继续向前支援。"
		return "超时未接应第%d站 %s。下次可提前派人候在该站。" % [goal.streak + 1, points[goal.streak].label]
	if battle.winner == 0: return "双点驻守达标。两路都要守到己方回合开始。"
	var missing: PackedStringArray = []
	for point: Dictionary in points:
		if point.state != "held": missing.append(point.label)
	if not missing.is_empty(): return "到期时 %s 缺守军。下次提前补位，避免断守。" % "、".join(missing)
	return "到期时仅连守 %d/%d 次。下次更早同时占稳双点。" % [goal.streak, goal.required]

static func _station_advice(points: Array[Dictionary], side: int, relay: bool, streak: int, last_chance: bool, wounded: String) -> String:
	var missing: PackedStringArray = []
	var targets: PackedStringArray = []
	var contested := false
	for point: Dictionary in points:
		if not point.active: continue
		targets.append(point.label)
		if point.state != "held": missing.append(point.label)
		if point.state == "enemy": contested = true
	var station := "第%d站 " % (streak + 1) if relay else ""
	if missing.is_empty():
		if side == 0 and streak > 0 and not wounded.is_empty():
			if last_chance: return "%s 剩 1 点生命。若换防须本回合补位，切勿断守。" % wounded
			return "%s 剩 1 点生命。若换防，先确认本回合能补位。" % wounded
		if last_chance:
			if relay: return "本轮必须守住%s%s，等下次己方回合接应。" % [station, targets[0]]
			return "守住 %s 到下次己方回合，断守就来不及了。" % "、".join(targets)
		return "守住%s%s，等下个己方回合开始时结算。" % [station, "、".join(targets)]
	var destination := station + "、".join(missing)
	if last_chance and side == 1: return "敌方行动中，%s 缺守军，本次检查不能落空。" % destination
	if side == 1: return "敌方行动中，%s 尚缺友军，下回合初检查。" % destination
	if not relay and streak > 0 and missing.size() == 1 and not contested:
		if last_chance: return "本轮必须补位 %s，另一处也要守到下次己方回合开始。" % destination
		return "本回合补位 %s，下次己方回合开始检查两处。" % destination
	var order := "夺取" if contested else "占住"
	if last_chance:
		if relay: return "本轮必须%s%s，守到下次己方回合。" % [order, destination]
		if missing.size() == 1: return "本轮必须%s %s，另一处也不能断守。" % [order, destination]
		return "本轮必须同时%s %s，两处都要守住。" % [order, destination]
	return "%s%s，守到下个己方回合开始。" % [order, destination]

static func _escort_advice(exit_point: Dictionary, location: String, escort: Dictionary, side: int, last_chance: bool) -> String:
	var target: String = exit_point.label
	if last_chance:
		if side == 1: return "敌方行动中，担架队尚未抵达 %s，轮末将超时。" % target
		if exit_point.state == "held": return "最后一轮，友军须让出出口 %s，送担架队撤离。" % target
		if exit_point.state == "enemy": return "最后一轮，须清除 %s 的守敌，送担架队撤离。" % target
		return "本轮须让担架队抵达 %s，或击败敌方指挥官。" % target
	if side == 1: return "敌方行动中，留意 %s 的担架队和出口 %s。" % [location, target]
	if exit_point.state == "held": return "请友军让出出口 %s，再让 %s 的担架队进入。" % [target, location]
	if exit_point.state == "enemy": return "清除出口 %s 的守敌，再让 %s 的担架队进入。" % [target, location]
	if escort.moved or escort.attacked or escort.rooted_turns > 0:
		return "保护 %s 的担架队，清出通往 %s 的路。" % [location, target]
	return "护送 %s 的担架队，停在出口 %s。" % [location, target]
