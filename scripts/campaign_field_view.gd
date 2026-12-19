extends PanelContainer
## The board receives a detached battle. Its inspection signals never execute moves.

signal close_requested
signal switch_requested(previous: bool)
signal deploy_requested

const Board = preload("res://scripts/board_view.gd")
const Difficulty = preload("res://scripts/campaign_difficulty.gd")
const FieldOrders = preload("res://scripts/field_orders.gd")
const GOLD := Color("e2c58e")
const PAPER := Color("edf0e5")
const MUTED := Color("b1c5c5")
const JADE := Color("97e3cc")
const CORAL := Color("ffafa0")
const POINT_LABELS := {"held":"我方驻守", "enemy":"敌方占据", "empty":"空地", "done":"已接应", "later":"后续站"}
enum Page { TILE, RECORD, RULES }

var board: BoardView
var mission: Label
var subtitle: Label
var reason: Label
var objective: Label
var points: HBoxContainer
var leaders: HBoxContainer
var advice: Label
var progress: Label
var deadline: Label
var tabs: Array[Button] = []
var _markers: Dictionary = {}
var detail: Label
var record_heading: Label
var record: Label
var opening_button: Button
var previous_button: Button
var reach_button: Button
var deploy_button: Button
var sidebar: PanelContainer
var scroll: ScrollContainer
var selected_cell := Vector2i(-1, -1)
var previous: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", _surface(Color("101c29"), Color("526566"), 24))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var headings := VBoxContainer.new()
	headings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(headings)
	mission = _label(headings, 32, GOLD)
	subtitle = _label(headings, 18, MUTED)
	_button(header, "返回简报  Esc", close_requested.emit)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	column.add_child(body)
	var map_column := VBoxContainer.new()
	map_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_column.add_theme_constant_override("separation", 8)
	body.add_child(map_column)
	var table := PanelContainer.new()
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table.add_theme_stylebox_override("panel", _surface(Color("15252b"), Color("4c6667"), 6))
	map_column.add_child(table)
	leaders = HBoxContainer.new()
	leaders.alignment = BoxContainer.ALIGNMENT_CENTER
	leaders.add_theme_constant_override("separation", 10)
	map_column.add_child(leaders)
	board = Board.new()
	table.add_child(board)
	board.grid_visible = true
	board.set_reduced_motion(true)
	board.set_process(false)
	board.cell_clicked.connect(func(cell: Vector2i, button: int) -> void:
		if button == MOUSE_BUTTON_LEFT: inspect(cell))
	board.cell_hovered.connect(func(cell: Vector2i) -> void:
		if (board.keyboard_active or (not previous and board.enemy_reach_visible)) and board.battle != null and board.battle.inside(cell):
			inspect(cell, not board.keyboard_active))
	sidebar = PanelContainer.new()
	sidebar.add_theme_stylebox_override("panel", _surface(Color("192b36"), Color("516264"), 12))
	body.add_child(sidebar)
	var rail := VBoxContainer.new()
	rail.add_theme_constant_override("separation", 9)
	sidebar.add_child(rail)
	var heading := HBoxContainer.new()
	rail.add_child(heading)
	progress = _label(heading, 20, GOLD)
	progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deadline = _label(heading, 17, MUTED)
	deadline.autowrap_mode = TextServer.AUTOWRAP_OFF
	deadline.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	reason = _label(rail, 18, CORAL)
	points = HBoxContainer.new()
	points.add_theme_constant_override("separation", 6)
	rail.add_child(points)
	advice = _label(rail, 18, PAPER)
	var bar := HBoxContainer.new()
	rail.add_child(bar)
	var group := ButtonGroup.new()
	for caption: String in ["地格", "战报", "规则"]:
		var tab := _button(bar, caption, _page.bind(tabs.size()))
		tab.toggle_mode = true
		tab.button_group = group
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_color_override("font_pressed_color", GOLD)
		tab.add_theme_stylebox_override("pressed", _surface(Color("314c52"), GOLD, 6))
		tabs.append(tab)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	rail.add_child(scroll)
	var notes := VBoxContainer.new()
	notes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes.add_theme_constant_override("separation", 10)
	scroll.add_child(notes)
	detail = _label(notes, 18, PAPER)
	record_heading = _label(notes, 21, GOLD)
	record = _label(notes, 17, MUTED)
	objective = _label(notes, 18, PAPER)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	column.add_child(footer)
	opening_button = _button(footer, "本次开局", switch_requested.emit.bind(false))
	previous_button = _button(footer, "上次终局", switch_requested.emit.bind(true))
	reach_button = Button.new()
	reach_button.text = Board.EnemyReach.CAPTION
	reach_button.tooltip_text = Board.EnemyReach.HELP
	reach_button.toggle_mode = true
	reach_button.custom_minimum_size.y = 44
	reach_button.toggled.connect(set_enemy_reach)
	footer.add_child(reach_button)
	var controls := _label(footer, 16, MUTED)
	controls.text = "点选地格或用方向键查看 · 滚轮缩放 · 中键拖动"
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(footer, "全图", func() -> void: board.fit_map(); board.grab_focus())
	deploy_button = _button(footer, "率军出征", deploy_requested.emit)
	resized.connect(_resize_sidebar)
	_resize_sidebar()
	hide()

func _surface(fill: Color, edge: Color, inset: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	for side: Side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]: style.set_content_margin(side,inset)
	return style

func _label(parent: Control, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _button(parent: Control, caption: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 44
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(pressed)
	parent.add_child(button)
	return button

func _resize_sidebar() -> void:
	sidebar.custom_minimum_size.x = clampf(size.x*0.31, 352, 494)

func set_reading_size(percent: int) -> void:
	for label: Label in [objective, detail, record, reason, advice]:
		label.add_theme_font_size_override("font_size", roundi(18.0 * percent / 100.0))

func _page(index: int) -> void:
	tabs[index].button_pressed = true
	detail.visible = index == Page.TILE
	record_heading.visible = index == Page.RECORD
	record.visible = index == Page.RECORD
	objective.visible = index == Page.RULES
	scroll.scroll_vertical = 0

func open(field: Battle, setup: Dictionary, mode: String, review: bool, attempts: int, has_history: bool) -> void:
	previous = review
	board.battle = field
	board.reset_effects()
	board.fit_map()
	mission.text = setup.title
	var stage := "第 %d 次出征的终局 · 第 %d 轮" % [attempts, ceili(field.turn/2.0)] if previous else "本次开局 · 尚未计时"
	if previous and not field.objective.is_empty() and not field.commander(0).is_empty() and not field.commander(1).is_empty():
		stage = "第 %d 次出征的终局 · 已过 %d 个完整轮次" % [attempts,(field.turn-1)/2]
	subtitle.text = "%s   /   %s难度   /   %s" % [field.map_definition.name, "剧情" if mode == Difficulty.STORY else "标准", stage]
	reason.text = field.result_reason() if previous else ""
	reason.visible = previous
	tabs[Page.RECORD].text = "战报" if previous else "起手牌"
	_markers.clear()
	for row: HBoxContainer in [leaders, points]:
		for child: Node in row.get_children():
			row.remove_child(child)
			child.queue_free()
	var focus := Vector2i(field.width / 2, field.height / 2)
	for side: int in [0, 1]:
		var leader: Dictionary = field.commander(side)
		if leader.is_empty(): continue
		var loc: Vector2i = leader.pos
		_leader("我方指挥" if side == 0 else "敌方指挥", loc)
		if side == 0: focus = loc
	var escort: Dictionary = field.escort_unit()
	if not escort.is_empty(): _leader("担架队", escort.pos)
	var orders := FieldOrders.describe(field)
	points.visible = not orders.is_empty()
	deadline.visible = points.visible
	if orders.is_empty():
		progress.text = "指挥官对决"
		deadline.text = ""
		advice.text = "击败%s，保护%s。" % [field.hero(1).name, field.hero(0).name]
		objective.text = advice.text if setup.has("control") else setup.get("objective", advice.text)
		if previous: advice.text = "下次留一支部队挡住通往指挥官的路。"
	else:
		progress.text = "%s  ·  %s" % [orders.title, orders.progress]
		deadline.text = orders.deadline
		deadline.add_theme_color_override("font_color", CORAL if orders.remaining == 0 or orders.urgent else JADE)
		advice.text = orders.advice
		objective.text = orders.detail.trim_suffix("\n" + orders.advice)
		focus = _targets(orders)
	var lines := PackedStringArray()
	if previous:
		record_heading.text = "末段战报"
		for entry: String in field.log_lines:
			if not entry.contains("回合 · 法力") and entry != reason.text: lines.append(entry)
		lines = lines.slice(maxi(0,lines.size()-5))
	else:
		record_heading.text = "我方起手 · %d 法力" % int(field.players[0].mana)
		for instance: Dictionary in field.players[0].hand:
			var card: Dictionary = field.definition(instance.card_id)
			lines.append("%d 费  %s" % [card.cost, card.name])
	record.text = "\n".join(lines)
	opening_button.visible = has_history
	previous_button.visible = has_history
	opening_button.disabled = not previous
	previous_button.disabled = previous
	deploy_button.visible = not previous
	deploy_button.text = "重新出征" if has_history else "率军出征"
	reach_button.visible = not previous
	show()
	inspect(focus)
	_page(Page.RECORD)
	board.grab_focus()

func _jump(cell: Vector2i) -> void:
	board.reveal_cell(cell)
	inspect(cell)
	board.grab_focus()

func _leader(label: String, cell: Vector2i) -> void:
	_button(leaders, label + "   " + board.battle.cell_name(cell), _jump.bind(cell))

func _targets(orders: Dictionary) -> Vector2i:
	# A completed relay station may already have been vacated. Treat recorded
	# progress separately from the current occupant and open the missed station.
	var focus: Vector2i = orders.points[0].cell
	var found := false
	for i: int in range(orders.points.size()):
		var point: Dictionary = orders.points[i]
		var state: String = point.state
		var cell: Vector2i = point.cell
		var caption: String = point.label
		var status: String = POINT_LABELS[state]
		if orders.kind == "relay":
			caption = "%d  ·  %s" % [i + 1, caption]
			if state == "empty": status = "未接应" if previous else "待接应"
		elif orders.kind == "escort":
			caption = "出口  " + caption
			if state == "done": status = "已抵达"
		elif state == "done": status = "已守住"
		if not found and (state in ["enemy", "empty"] or (orders.kind == "relay" and state == "held")):
			focus = cell
			found = true
		var marker := _button(points, caption + "\n" + status, _jump.bind(cell))
		marker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		marker.tooltip_text = "%s   %s" % [caption, point.occupant if not point.occupant.is_empty() else "当前空地"]
		var accent := MUTED
		if state == "enemy": accent = CORAL
		elif state in ["held", "done"]: accent = JADE
		elif state != "later": accent = GOLD
		marker.add_theme_color_override("font_color", accent)
		marker.add_theme_stylebox_override("normal", _surface(Color("10212c"), Color(accent, 0.5), 5))
		marker.add_theme_stylebox_override("pressed", _surface(Color("2a4654"), accent, 5))
		marker.add_theme_color_override("font_pressed_color", accent)
		marker.toggle_mode = true
		_markers[cell] = marker
	return focus

func set_enemy_reach(value: bool) -> void:
	reach_button.set_pressed_no_signal(value)
	if board.enemy_reach_visible == value: return
	board.enemy_reach_visible = value
	if is_visible_in_tree(): inspect(selected_cell)

func inspect(cell: Vector2i, from_pointer: bool = false) -> void:
	var field: Battle = board.battle
	if field == null or not field.inside(cell): return
	if not from_pointer: _page(Page.TILE)
	selected_cell = cell
	for target: Vector2i in _markers:
		_markers[target].set_pressed_no_signal(target == cell)
	board.keyboard_cell = cell
	board.keyboard_active = not from_pointer
	board.hover_cell = cell
	var ground: Dictionary = field.TERRAIN[field.ground(cell)]
	var unit := field.unit_at(cell)
	board.selected_unit = unit.get("id",-1)
	detail.text = "%s  ·  %s\n%s" % [field.cell_name(cell), ground.name, ground.description]
	if not unit.is_empty():
		detail.text += "\n%s · %s   生命 %d/%d   护盾 %d" % ["我方" if unit.side == 0 else "敌方", unit.name, unit.hp, unit.max_hp, unit.shield]
		if unit.get("guarding", false) and int(unit.rooted_turns) == 0: detail.text += "\n正在援护相邻友军"
	if board.enemy_reach_visible and not previous:
		detail.text += "\n\n" + Board.EnemyReach.legend(field) + "\n" + board.enemy_reach_text(cell)
	board.queue_redraw()
