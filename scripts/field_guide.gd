extends ColorRect
## Tactical inspection only. The parent rechecks every choice before selecting it.
signal closed
signal located(cell: Vector2i)
signal picked(cell: Vector2i, choice: Dictionary)

const Orders = preload("res://scripts/field_orders.gd")
const Strip = preload("res://scripts/order_strip.gd")
const Art = preload("res://scripts/art_library.gd")
const Serif = preload("res://assets/fonts/SourceHanSerifCN-SemiBold.otf")
const GOLD := Color("f3d197")
const JADE := Color("91e1cb")
const PAPER := Color("f6f0e2")
const MUTED := Color("b6c9d8")

var field: Battle
var report: Dictionary
var selected: Dictionary
var point_buttons: Array[Button] = []
var choices_box := VBoxContainer.new()
var map := BoardView.new()
var heading := Label.new()
var progress := Label.new()
var advice := Label.new()
var commander := Control.new()
var rules := Label.new()
var caption := Label.new()
var tabs := HBoxContainer.new()
var rival := Button.new()
var rival_info := Label.new()
var locate := Button.new()
var back := Button.new()
var scroll := ScrollContainer.new()
var main_panel := PanelContainer.new()

# Use only visible pieces and the same legal targets as the hand and board.
static func choices(battle: Battle, cell: Vector2i) -> Array[Dictionary]:
	var direct: Array[Dictionary] = []
	if battle == null or battle.active_side != 0 or battle.winner != -1 or battle.opening_pending(): return direct
	var status := Orders.describe(battle)
	if status.get("too_late", false): return direct
	var point: Dictionary = {}
	var occupied: Array[Vector2i] = []
	for entry: Dictionary in status.get("points", []):
		if entry.active and entry.cell == cell: point = entry
		if entry.active and entry.state == "held": occupied.append(entry.cell)
	if point.is_empty(): return direct
	if status.kind == "hold" and point.state == "held": return _support_choices(battle, cell)
	var rescue: bool = status.kind == "escort"
	var advance: Array[Dictionary] = []
	for unit: Dictionary in battle.units:
		if unit.side != 0: continue
		var name_at := "%s    %s" % [unit.name, battle.cell_name(unit.pos)]
		if point.state == "enemy" and cell in battle.attack_targets(unit):
			direct.append({"unit": unit.id, "text": "普攻    " + name_at, "kind": "attack"})
		if unit.pos == cell:
			if rescue and not battle.movement_cells(unit).is_empty():
				direct.append({"unit": unit.id, "text": "让出出口    " + name_at, "kind": "clear"})
			continue
		if unit.pos in occupied or (rescue and not battle.is_escort_unit(unit.id)): continue
		if not rescue and point.state != "empty": continue
		var moves := battle.movement_cells(unit)
		if point.state == "empty" and cell in moves:
			direct.append({"unit": unit.id, "text": "移至 %s    %s" % [point.label, name_at], "kind": "move"})
		elif moves.any(func(dest: Vector2i) -> bool: return battle.distance(dest, cell) < battle.distance(unit.pos, cell)):
			advance.append({"unit": unit.id, "text": "向前推进    " + name_at, "kind": "approach"})
	if not rescue and point.state == "empty":
		var seen := {}
		for hand: Dictionary in battle.players[0].hand:
			var card := battle.card_for_play(battle.definition(hand.card_id), 0)
			if card.type != "unit" or card.cost > battle.players[0].mana or seen.has(hand.card_id): continue
			seen[hand.card_id] = true
			var cells := battle.card_targets(hand.uid, 0)
			if cells.is_empty(): continue
			var can_land := cell in cells
			var label: String = "部署至 " + point.label if can_land else "部署增援"
			var item := {"uid": hand.uid, "text": "%s    %s    %d 费" % [label, card.name, card.cost],
				"kind": "deploy" if can_land else "reinforce"}
			if can_land: direct.append(item)
			else: advance.append(item)
	return advance if direct.is_empty() else direct

static func _support_choices(battle: Battle, cell: Vector2i) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for unit: Dictionary in battle.units:
		if unit.side != 0 or unit.get("hidden", false): continue
		# Spearmen activate guard on their own square, not on the adjacent defender.
		var target: Vector2i = unit.pos
		match unit.kind:
			"healer": target = cell
			"spear":
				if battle.distance(unit.pos, cell) != 1: continue
			"sword":
				if unit.pos != cell: continue
			_: continue
		if target not in battle.skill_targets(unit): continue
		var skill := battle.unit_skill(unit)
		var at := battle.cell_name(unit.pos)
		var aim := "点 " + at if target == unit.pos else at + " → " + battle.cell_name(target)
		var text := "%s  %d费    %s    %s" % [skill.name, skill.cost, unit.name, aim]
		result.append({"unit": unit.id, "text": text, "kind": "support", "target": target})
	return result

func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("040e1bd9")
	z_index = 100
	mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_child(main_panel)
	main_panel.custom_minimum_size = Vector2(1130, 728)
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("102338")
	frame.border_color = Color("c6a86e")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(6)
	frame.set_content_margin_all(26)
	frame.shadow_size = 24
	frame.shadow_color = Color("02080c92")
	main_panel.add_theme_stylebox_override("panel", frame)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 16)
	main_panel.add_child(stack)
	var header := HBoxContainer.new()
	stack.add_child(header)
	_label(header, heading, 33, GOLD)
	heading.add_theme_font_override("font", Serif)
	_label(header, progress, 22, JADE)
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stack.add_child(HSeparator.new())
	var panels := HBoxContainer.new()
	panels.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panels.add_theme_constant_override("separation", 30)
	stack.add_child(panels)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 494
	left.add_theme_constant_override("separation", 10)
	panels.add_child(left)
	left.add_child(map)
	map.custom_minimum_size = Vector2(494, 320)
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.set_reduced_motion(true)
	map.set_process(false)
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.focus_mode = Control.FOCUS_NONE
	map.grid_visible = false
	_label(left, rules, 16, MUTED, true)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panels.add_child(right)
	right.add_child(tabs)
	tabs.add_theme_constant_override("separation", 8)
	var dispatch := HBoxContainer.new()
	dispatch.add_theme_constant_override("separation", 15)
	right.add_child(dispatch)
	dispatch.add_child(commander)
	commander.custom_minimum_size = Vector2(76, 76)
	commander.draw.connect(func() -> void:
		if field == null: return
		var at := commander.size / 2
		commander.draw_circle(at, 36, GOLD)
		commander.draw_circle(at, 34, Color("172f43"))
		Art.draw_round_portrait(commander, Art.get_texture(field.hero(0).portrait), at, 31))
	_label(dispatch, advice, 20, PAPER, true)
	right.add_child(HSeparator.new())
	_label(right, caption, 17, GOLD, true)
	right.add_child(rival)
	rival.custom_minimum_size.y = 94
	_label(rival, rival_info, 18, Color("ffb496"))
	rival_info.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rival_info.offset_left = 98
	rival_info.offset_right = -8
	rival_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rival_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rival_info.add_theme_constant_override("line_spacing", 7)
	rival.draw.connect(func() -> void:
		if field == null: return
		var portrait := Art.get_texture(field.commander_art_id(1))
		if portrait == null: return
		var face_at := Vector2(48, rival.size.y * 0.5)
		rival.draw_circle(face_at, 37, Color("ffb496"))
		Art.draw_round_portrait(rival, portrait, face_at, 35))
	rival.pressed.connect(func() -> void:
		var enemy := field.commander(1)
		if not enemy.is_empty() and not enemy.get("hidden", false): located.emit(enemy.pos))
	right.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.add_child(choices_box)
	choices_box.add_theme_constant_override("separation", 7)
	choices_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(locate)
	locate.custom_minimum_size.y = 48
	locate.add_theme_color_override("font_color", JADE)
	locate.pressed.connect(func() -> void: located.emit(selected.cell))
	stack.add_child(HSeparator.new())
	var footer := HBoxContainer.new()
	stack.add_child(footer)
	var note := Label.new()
	_label(footer, note, 16, MUTED)
	note.text = "计时已暂停    ·    选择部队或手牌后，回到战场点击目标格才会行动。"
	footer.add_child(back)
	back.custom_minimum_size = Vector2(190, 46)
	back.text = "返回战场    Esc"
	back.pressed.connect(closed.emit)

func _label(parent: Control, target: Label, pixels: int, ink: Color, wrap: bool = false) -> void:
	parent.add_child(target)
	target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target.add_theme_font_size_override("font_size", pixels)
	target.add_theme_color_override("font_color", ink)
	target.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if wrap: target.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func present(battle: Battle, reading: int, preferred: Vector2i) -> void:
	report = Orders.describe(battle)
	if report.is_empty(): return
	field = battle
	commander.queue_redraw()
	map.battle = battle
	map.fit_map()
	heading.text = report.title + "   /   战术指引"
	progress.text = report.progress + "     ·     " + report.deadline
	progress.add_theme_color_override("font_color", Color("ff9e7e") if report.urgent else JADE)
	rules.add_theme_font_size_override("font_size", roundi(16.0 * reading / 100.0))
	rules.text = report.detail.trim_suffix("\n" + report.advice)
	advice.text = report.advice
	var enemy := field.commander(1)
	rival.visible = report.too_late and not enemy.is_empty() and not enemy.get("hidden", false)
	if rival.visible:
		var ready := 0
		for unit: Dictionary in field.units:
			if unit.side == 0 and enemy.pos in field.attack_targets(unit): ready += 1
		var distance_hint := "暂无部队可普攻" if ready == 0 else "可普攻的部队 %d 支" % ready
		rival_info.text = "定位敌将   %s   ·   %s\n生命 %d / %d    护盾 %d    ·    %s" % [field.hero(1).name, field.cell_name(enemy.pos), enemy.hp, enemy.max_hp, enemy.shield, distance_hint]
		rival.accessibility_name = rival_info.text
		rival.tooltip_text = "只移动视野，保留当前选择。普攻仍可能被援护。"
	_clear(tabs)
	point_buttons.clear()
	var initial: int = 0
	var missing := false
	for point: Dictionary in report.points:
		if point.active and not missing:
			initial = point_buttons.size()
			missing = point.state != "held"
		var pin := Button.new()
		tabs.add_child(pin)
		pin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pin.custom_minimum_size.y = 52
		pin.toggle_mode = true
		pin.text = "%s    %s" % [point.label, Strip.STATES[point.state]]
		pin.add_theme_color_override("font_color", Color(Strip.INKS[point.state]))
		pin.pressed.connect(_inspect.bind(point))
		point_buttons.append(pin)
	for i: int in report.points.size():
		if report.points[i].cell == preferred: initial = i
	show()
	_inspect(report.points[initial])
	point_buttons[initial].grab_focus()

func _inspect(point: Dictionary) -> void:
	selected = point
	for i: int in point_buttons.size():
		point_buttons[i].set_pressed_no_signal(report.points[i].cell == point.cell)
	map.focus_order_cell(point.cell)
	locate.text = "在战场上定位    " + point.label
	_clear(choices_box)
	scroll.scroll_vertical = 0
	var options := choices(field, point.cell)
	var title := "%s    %s" % [point.label, point.occupant]
	if report.too_late:
		caption.text = title + "    余下轮次不足，仍可定位查看战场。"
	elif not point.active:
		caption.text = title + ("    已完成接应，可离开此处。" if point.state == "done" else "    请先接应前一站。")
	elif point.state == "held" and report.kind != "escort":
		caption.text = title + "    请守到下次己方回合开始。"
		if not options.is_empty(): caption.text += "可就地支援，选中后到战场确认。"
	elif options.is_empty():
		caption.text = title + "    暂无可选部队，先查看战场和手牌。"
	elif options[0].kind in ["approach", "reinforce"]:
		caption.text = title + ("    推进后仍须本轮到位。" if report.last_chance else "    暂不能直接抵达，可先向目标推进。")
	elif point.state == "enemy":
		caption.text = title + "    敌军占位，普攻可能被援护。"
	else:
		caption.text = title + "    本回合可选"
	for item: Dictionary in options:
		var button := Button.new()
		button.custom_minimum_size.y = 62
		button.text = "                " + item.text
		var asset: String = field.hand_card(0, item.uid).card_id if item.has("uid") else field.unit_art_id(field.get_unit(item.unit))
		var portrait := Art.get_texture(asset)
		button.draw.connect(func() -> void:
			var center := Vector2(36, button.size.y / 2)
			button.draw_circle(center, 25, GOLD if item.has("uid") else JADE)
			button.draw_circle(center, 24, Color("12253b"))
			if portrait != null: Art.draw_round_portrait(button, portrait, center, 22))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.tooltip_text = "选中后在战场上确认    " + item.text
		button.pressed.connect(picked.emit.bind(point.cell, item))
		choices_box.add_child(button)
	# Keep keyboard and controller navigation inside this modal even after changing tabs.
	var focus: Array = point_buttons.duplicate()
	if rival.visible: focus.append(rival)
	focus.append_array(choices_box.get_children())
	focus.append_array([locate, back])
	for i: int in focus.size():
		var button: Button = focus[i]
		var prev := button.get_path_to(focus[i - 1])
		var next := button.get_path_to(focus[(i + 1) % focus.size()])
		button.focus_next = next
		button.focus_previous = prev
		button.focus_neighbor_bottom = next
		button.focus_neighbor_top = prev
		button.focus_neighbor_right = next
		button.focus_neighbor_left = prev

func dismiss() -> void:
	hide()
	map.battle = null
	field = null

func _clear(box: Control) -> void:
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()
