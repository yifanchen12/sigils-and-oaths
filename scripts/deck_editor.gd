class_name DeckEditor
extends ConfirmationDialog

signal deck_saved(definition: Dictionary)

const CATALOG = preload("res://data/cards.tres")
const DECKS = preload("res://data/decks.tres")
const CardControl = preload("res://scripts/card_view.gd")
const CardSearch = preload("res://scripts/card_search.gd")
var store: DeckStore
var draft: Dictionary = {}
var rows: Dictionary = {}
var source_choice: OptionButton
var copy_button: Button
var collection_mode := false
var owned: Dictionary = {}
var owned_only: CheckButton
var reset_button: Button
var _initial_cards: Dictionary
var _heading: Label
var _instructions: Label
var summary: Label
var status: Label
var details: Label
var selected_list: RichTextLabel
var grid: GridContainer
var filter_buttons: Dictionary = {}
var set_choice: OptionButton
var cost_choice: OptionButton
var search_input: LineEdit
var included_only: CheckButton
var clear_filters_button: Button
var results_label: Label
var empty_label: Label
var selected_kind: String = "all"
var cost_curve: CostCurve

class CostCurve extends Control:
	var counts: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	func _draw() -> void:
		var font: Font = get_theme_default_font()
		var width: float = size.x / counts.size()
		var peak: int = maxi(1, counts.max())
		for index: int in range(counts.size()):
			var height: float = 44.0 * counts[index] / peak
			var x: float = width * index + 5
			draw_rect(Rect2(Vector2(x, 51 - height), Vector2(width - 10, height)), Color("70b8c9"))
			draw_line(Vector2(x, 52), Vector2(x + width - 10, 52), Color("c3ad7e"), 1)
			draw_string(font, Vector2(x, 70), str(index), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("b8ccd6"))
			if counts[index] > 0: draw_string(font, Vector2(x + 3, 46 - height), str(counts[index]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("e6d7b4"))


func _ready() -> void:
	title = "纹章与誓约 · 自定义组牌"
	size = Vector2i(1100, 820)
	min_size = Vector2i(900, 590)
	exclusive = true
	dialog_hide_on_ok = false
	get_ok_button().text = "保存套牌"
	get_cancel_button().text = "取消"
	confirmed.connect(_save)
	window_input.connect(_search_shortcut)
	size_changed.connect(_adjust_columns)
	_build()
	_adjust_columns()

func _label(text: String, font_size: int = 15) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	return label

func _build() -> void:
	var content := VBoxContainer.new()
	add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 20
	content.offset_top = 18
	content.offset_right = -20
	content.offset_bottom = -65
	content.add_theme_constant_override("separation", 12)
	_heading = _label("编 成 军 势    /    DECK WORKSHOP", 25)
	content.add_child(_heading)
	_instructions = _label("", 13)
	content.add_child(_instructions)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 12)
	content.add_child(tools)
	source_choice = OptionButton.new()
	source_choice.custom_minimum_size.x = 180
	for deck: Dictionary in DECKS.decks:
		source_choice.add_item(deck.name)
		source_choice.set_item_metadata(source_choice.item_count - 1, deck.id)
	tools.add_child(source_choice)
	copy_button = Button.new()
	copy_button.text = "复制预组牌"
	copy_button.pressed.connect(_copy_preset)
	tools.add_child(copy_button)
	reset_button = Button.new()
	reset_button.text = "还原草稿"
	reset_button.tooltip_text = "恢复本次打开时的牌组，不影响已保存的套牌。"
	reset_button.pressed.connect(func() -> void:
		draft = _initial_cards.duplicate()
		_refresh("已还原本次打开时的牌组。"))
	tools.add_child(reset_button)
	summary = _label("", 16)
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tools.add_child(summary)
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 8)
	content.add_child(filters)
	var group := ButtonGroup.new()
	for kind: String in ["all", "unit", "spell", "environment", "trap"]:
		var filter := Button.new()
		filter.text = {"all": "全部卡牌", "unit": "部队", "spell": "法术", "environment": "环境", "trap": "陷阱"}[kind]
		filter.toggle_mode = true
		filter.button_group = group
		filter.button_pressed = kind == "all"
		filter.pressed.connect(_filter.bind(kind))
		filters.add_child(filter)
		filter_buttons[kind] = filter
	set_choice = OptionButton.new()
	set_choice.add_item("全部来源")
	for set_id: String in CATALOG.SET_NAMES:
		set_choice.add_item(CATALOG.SET_NAMES[set_id])
		set_choice.set_item_metadata(set_choice.item_count - 1, set_id)
	set_choice.item_selected.connect(_apply_filters.unbind(1))
	filters.add_child(set_choice)
	cost_choice = OptionButton.new()
	cost_choice.add_item("全部费用", 0)
	for cost: int in range(1, 11): cost_choice.add_item("%d 费" % cost, cost)
	cost_choice.item_selected.connect(_apply_filters.unbind(1))
	filters.add_child(cost_choice)
	var search_row := HBoxContainer.new()
	search_row.add_theme_constant_override("separation", 8)
	content.add_child(search_row)
	search_input = LineEdit.new()
	search_input.placeholder_text = "搜索名称、效果、兵种或技能"
	search_input.tooltip_text = "输入多个关键词可同时匹配；Ctrl+F 聚焦搜索。"
	search_input.clear_button_enabled = true
	search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_input.text_changed.connect(_apply_filters.unbind(1))
	search_row.add_child(search_input)
	owned_only = CheckButton.new()
	owned_only.text = "仅看已获"
	owned_only.toggled.connect(_apply_filters.unbind(1))
	search_row.add_child(owned_only)
	included_only = CheckButton.new()
	included_only.text = "仅看已编入"
	included_only.tooltip_text = "只显示当前军势中的卡牌，点击 − 移除。"
	included_only.toggled.connect(_apply_filters.unbind(1))
	search_row.add_child(included_only)
	clear_filters_button = Button.new()
	clear_filters_button.text = "清除筛选"
	clear_filters_button.pressed.connect(_clear_filters)
	search_row.add_child(clear_filters_button)
	results_label = _label("", 13)
	search_row.add_child(results_label)
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 18)
	content.add_child(columns)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(scroll)
	var results := VBoxContainer.new()
	results.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(results)
	empty_label = _label("", 15)
	empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty_label.visible = false
	results.add_child(empty_label)
	grid = GridContainer.new()
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 12)
	results.add_child(grid)
	for card: Dictionary in CATALOG.cards:
		if card.get("generated_only", false): continue
		var cell := VBoxContainer.new()
		grid.add_child(cell)
		var view: CardView = CardControl.new()
		view.configure(card, -1, 10, false, false)
		view.pressed.connect(_change.bind(String(card.id), 1))
		view.mouse_entered.connect(_inspect.bind(card))
		view.focus_entered.connect(_inspect.bind(card))
		cell.add_child(view)
		var stock := _label("", 13)
		stock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stock.visible = false
		cell.add_child(stock)
		var controls := HBoxContainer.new()
		controls.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_child(controls)
		var minus := Button.new()
		minus.text = "−"
		minus.custom_minimum_size.x = 42
		minus.pressed.connect(_change.bind(String(card.id), -1))
		controls.add_child(minus)
		var count := _label("0", 16)
		count.custom_minimum_size.x = 46
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		controls.add_child(count)
		var plus := Button.new()
		plus.text = "+"
		plus.custom_minimum_size.x = 42
		plus.pressed.connect(_change.bind(String(card.id), 1))
		controls.add_child(plus)
		rows[card.id] = {"cell": cell, "card": card, "minus": minus, "plus": plus, "count": count, "view": view, "stock":stock}
	var sidebar := PanelContainer.new()
	sidebar.custom_minimum_size.x = 280
	sidebar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("102136")
	skin.border_color = Color("b5a176")
	skin.set_border_width_all(1)
	for edge: String in ["left", "right", "top", "bottom"]: skin.set("content_margin_" + edge, 12)
	sidebar.add_theme_stylebox_override("panel", skin)
	# The readable curve, rules and selected list may exceed a small window's
	# height; scroll this column instead of forcing the entire dialog off screen.
	var sidebar_scroll := ScrollContainer.new()
	sidebar_scroll.custom_minimum_size.x = 296
	sidebar_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(sidebar_scroll)
	sidebar_scroll.add_child(sidebar)
	var side := VBoxContainer.new()
	sidebar.add_child(side)
	side.custom_minimum_size.x = 250
	side.add_theme_constant_override("separation", 10)
	side.add_child(_label("自定义军势", 22))
	side.add_child(_label("MANA CURVE  /  法力分布", 11))
	cost_curve = CostCurve.new()
	cost_curve.custom_minimum_size.y = 74
	side.add_child(cost_curve)
	side.add_child(HSeparator.new())
	details = _label("悬停查看卡牌，点击卡面或 + 加入，− 移除。", 14)
	details.custom_minimum_size = Vector2(250, 92)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(details)
	selected_list = RichTextLabel.new()
	selected_list.bbcode_enabled = true
	selected_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	selected_list.custom_minimum_size.y = 180
	side.add_child(selected_list)
	var note := _label("保存后在战前菜单选用，可以自选对手预组。", 13)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(note)
	status = _label("", 14)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(status)

func _filter(kind: String) -> void:
	selected_kind = kind
	_apply_filters()

func _apply_filters() -> void:
	var set_id: String = "" if set_choice.selected == 0 else str(set_choice.get_selected_metadata())
	var cost: int = cost_choice.get_selected_id()
	var found: int = 0
	for row: Dictionary in rows.values():
		row.cell.visible = ((selected_kind == "all" or row.card.type == selected_kind)
			and (set_id.is_empty() or row.card.get("set_id", "") == set_id)
			and (cost == 0 or row.card.cost == cost)
			and (not owned_only.button_pressed or _limit(row.card.id) > 0)
			and (not included_only.button_pressed or int(draft.get(row.card.id, 0)) > 0)
			and CardSearch.matches(row.card, search_input.text))
		if row.cell.visible: found += 1
	results_label.text = "显示 %d / %d" % [found, rows.size()]
	results_label.tooltip_text = "当前条件匹配 %d 种卡牌；牌库共 %d 种可编入卡牌。" % [found, rows.size()]
	empty_label.visible = found == 0
	empty_label.text = ("当前筛选下，没有已编入的卡牌。取消“仅看已编入”可寻找新卡，或清除筛选查看全部。"
		if included_only.button_pressed else "没有匹配的卡牌。试试缩短关键词，或清除筛选查看全部。")
	if owned_only.button_pressed and not included_only.button_pressed:
		empty_label.text = "收藏中没有符合条件的卡牌。取消“仅看已获”可查找未获卡，或清除筛选查看全部。"

func _clear_filters() -> void:
	selected_kind = "all"
	filter_buttons.all.button_pressed = true
	set_choice.select(0)
	cost_choice.select(0)
	search_input.text = ""
	included_only.set_pressed_no_signal(false)
	owned_only.set_pressed_no_signal(false)
	_apply_filters()

func _search_shortcut(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F and event.ctrl_pressed:
		search_input.grab_focus()
		search_input.select_all()
		set_input_as_handled()

func _adjust_columns() -> void:
	if grid != null: grid.columns = 4 if size.x >= 1060 else 3

func open_deck(starting: Dictionary, notice: String = "") -> void:
	collection_mode = false
	owned.clear()
	_open(starting, notice)

func open_collection(starting: Dictionary, collection: Dictionary) -> void:
	collection_mode = true
	owned = collection.duplicate()
	var notice := "按已获份数组牌。保存不会消耗收藏。"
	if not DECKS.validate_counts(starting.get("cards"), CATALOG.cards).is_empty() or not _ownership_error(starting.cards).is_empty():
		starting = DECKS.find("balanced")
		notice = "收藏不足以编成原套牌，已从「均衡军势」起步。原套牌仍保留。"
	_open(starting, notice)

func _open(starting: Dictionary, notice: String) -> void:
	title = "纹章与誓约 · 收藏组牌" if collection_mode else "纹章与誓约 · 自定义组牌"
	_heading.text = "收 藏 组 牌    /    FIELD ROSTER" if collection_mode else "编 成 军 势    /    DECK WORKSHOP"
	_instructions.text = ("30张 · 至少1张部队 · 按已获份数编入，每种最多4张 · 保存将写入自由组牌共用的自定义套牌栏"
		if collection_mode else "30张 · 每种最多4张 · 至少1张部队 · 点击卡面加入军势")
	get_ok_button().text = "保存套牌"
	if collection_mode:
		get_ok_button().text = "覆盖自定义套牌" if FileAccess.file_exists(store.path) or FileAccess.file_exists(store.path + ".bak") else "保存为自定义套牌"
	details.text = "悬停查看卡牌，点击卡面或 + 加入，− 移除。"
	owned_only.visible = collection_mode
	reset_button.visible = collection_mode
	_initial_cards = starting.cards.duplicate()
	draft = _initial_cards.duplicate()
	_clear_filters()
	owned_only.set_pressed_no_signal(collection_mode)
	var selected_index := 0
	for index: int in range(source_choice.item_count):
		var preset: Dictionary = DECKS.find(source_choice.get_item_metadata(index))
		var error := _ownership_error(preset.cards)
		source_choice.set_item_disabled(index, not error.is_empty())
		source_choice.get_popup().set_item_tooltip(index, error)
		if preset.id == starting.id: selected_index = index
	source_choice.select(selected_index)
	_refresh(notice if not notice.is_empty() else "修改仅在保存后生效。")
	var requested := Vector2i(mini(1100, int(get_parent().get_viewport_rect().size.x) - 40), mini(820, int(get_parent().get_viewport_rect().size.y) - 80))
	popup_centered(requested)
	_adjust_columns()
	# Wrapped labels need their final widths before Window can shrink its minimum.
	await get_tree().process_frame
	await get_tree().process_frame
	if visible: popup_centered(requested)

func _limit(card_id: String) -> int:
	return clampi(int(owned.get(card_id, 0)), 0, DECKS.COPY_LIMIT) if collection_mode else DECKS.COPY_LIMIT

func _ownership_error(counts: Dictionary) -> String:
	if collection_mode:
		for card_id: String in counts:
			if counts[card_id] > _limit(card_id):
				return "「%s」需要%d张，收藏中有%d张。" % [rows[card_id].card.name, counts[card_id], _limit(card_id)]
	return ""

func _copy_preset() -> void:
	var preset: Dictionary = DECKS.find(source_choice.get_selected_metadata())
	var error := _ownership_error(preset.cards)
	if not error.is_empty():
		status.text = error
		return
	draft = preset.cards.duplicate()
	_refresh("已复制预组牌，尚未保存。")

func _total() -> int:
	var result: int = 0
	for count: int in draft.values(): result += count
	return result

func _change(card_id: String, amount: int) -> void:
	var next: int = int(draft.get(card_id, 0)) + amount
	if next < 0 or next > _limit(card_id): return
	if amount > 0 and _total() + amount > DECKS.DECK_SIZE:
		status.text = "套牌已满，请先点 − 移除一张。"
		return
	draft[card_id] = next
	_refresh("尚未保存。")

func _inspect(card: Dictionary) -> void:
	details.text = "%s · %d费\n%s\n%s" % [card.name, card.cost, card.tag, card.text]

func _refresh(notice: String) -> void:
	cost_curve.counts.fill(0)
	var total: int = _total()
	var troops: int = 0
	var selected: String = ""
	for card: Dictionary in CATALOG.cards:
		if card.get("generated_only", false): continue
		var count: int = int(draft.get(card.id, 0))
		if card.type == "unit": troops += count
		cost_curve.counts[int(card.cost)] += count
		var limit := _limit(card.id)
		var stock: Label = rows[card.id].stock
		stock.visible = collection_mode
		if collection_mode:
			stock.text = "已获 %d  ·  剩余 %d" % [limit, maxi(0, limit - count)] if limit > 0 else "尚未获得"
			stock.add_theme_color_override("font_color", Color("9cd9c4") if limit > count else Color("b1bfd2"))
		rows[card.id].view.disabled = limit == 0
		rows[card.id].count.text = "%d / %d" % [count, limit]
		rows[card.id].minus.disabled = count == 0
		rows[card.id].plus.disabled = count >= limit or total >= DECKS.DECK_SIZE
		rows[card.id].view.chosen = count > 0
		rows[card.id].view.deck_copies = count
		rows[card.id].view.queue_redraw()
		if count > 0: selected += "[color=#d0b579]%d费[/color]  %s  ×%d\n" % [card.cost, card.name, count]
	cost_curve.queue_redraw()
	summary.text = "%d / 30张  ·  部队%d  ·  其他%d" % [total, troops, total - troops]
	selected_list.text = selected
	var invalid := _validation_error()
	get_ok_button().disabled = not invalid.is_empty()
	status.text = invalid if not invalid.is_empty() else notice
	status.add_theme_color_override("font_color", Color("ef8c79") if not invalid.is_empty() else Color("a7c3b4"))
	_apply_filters()

func _validation_error() -> String:
	var error: String = DECKS.validate_counts(draft, CATALOG.cards)
	return _ownership_error(draft) if error.is_empty() else error

func _save() -> void:
	var invalid := _validation_error()
	if not invalid.is_empty():
		status.text = invalid
		status.add_theme_color_override("font_color", Color("ef8c79"))
		return
	var result: Dictionary = store.save_deck(draft)
	if not result.ok:
		status.text = result.message
		status.add_theme_color_override("font_color", Color("ef8c79"))
		return
	deck_saved.emit(result.definition)
	hide()
