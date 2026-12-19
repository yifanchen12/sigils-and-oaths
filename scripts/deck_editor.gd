class_name DeckEditor
extends Window

signal confirmed

signal deck_saved(definition: Dictionary)

const CATALOG = preload("res://data/cards.tres")
const DECKS = preload("res://data/decks.tres")
const CardControl = preload("res://scripts/card_view.gd")
const CardSearch = preload("res://scripts/card_search.gd")
var store: DeckStore
var library: Dictionary
var shelf := preload("res://scripts/deck_shelf.gd").new()
var shelf_button := Button.new()
var slot_index := -1
var slot_name := LineEdit.new()
var guard := ConfirmationDialog.new()
var _after_confirm: Callable
var _workshop := VBoxContainer.new()
var _save_as := Button.new()
var _ok := Button.new()
var _cancel := Button.new()
var _initial_name := ""
var _new_copy := false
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
var selected_list: ScrollContainer
var _overview: Label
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


func _init() -> void:
	visible = false

func get_ok_button() -> Button:
	return _ok

func get_cancel_button() -> Button:
	return _cancel

func _ready() -> void:
	title = "纹章与誓约 · 自定义组牌"
	size = Vector2i(1100, 820)
	min_size = Vector2i(900, 590)
	exclusive = true
	transient = true
	close_requested.connect(_cancel_edit)
	_cancel.pressed.connect(_cancel_edit)
	_ok.pressed.connect(confirmed.emit)
	guard.confirmed.connect(func() -> void:
		var action := _after_confirm
		_after_confirm = Callable()
		if action.is_valid(): action.call_deferred())
	guard.canceled.connect(func() -> void: _after_confirm = Callable())
	add_child(guard)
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
	var frame := PanelContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var trim := StyleBoxFlat.new()
	trim.bg_color = Color("0b1c30")
	trim.border_color = Color("bda16b")
	trim.set_border_width_all(1)
	trim.content_margin_left = 16
	trim.content_margin_right = 16
	trim.content_margin_bottom = 10
	trim.content_margin_top = 10
	frame.add_theme_stylebox_override("panel", trim)
	var page := VBoxContainer.new()
	frame.add_child(page)
	var content := _workshop
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 7)
	page.add_child(content)
	shelf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shelf.requested.connect(_on_shelf_requested)
	shelf.hide()
	page.add_child(shelf)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 12)
	content.add_child(heading)
	_heading = _label("", 22)
	_heading.add_theme_font_override("font", preload("res://assets/fonts/SourceHanSerifCN-SemiBold.otf"))
	_heading.add_theme_color_override("font_color", Color("f4cf89"))
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(_heading)
	slot_name.placeholder_text = "给套牌命名"
	slot_name.max_length = DeckStore.MAX_NAME
	slot_name.custom_minimum_size.x = 242
	slot_name.tooltip_text = "最多 12 个字，六册不能重名。"
	slot_name.text_changed.connect(func(_value: String) -> void: _refresh("修改仅在保存后生效。"))
	heading.add_child(slot_name)
	_save_as.text = "另存新册"
	_save_as.tooltip_text = "把当前修改转到一个空位，保留原册。"
	_save_as.pressed.connect(_save_as_new)
	heading.add_child(_save_as)
	shelf_button.pressed.connect(_open_shelf)
	heading.add_child(shelf_button)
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
		slot_name.text = _initial_name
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
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	_overview = _label("", 18)
	_overview.add_theme_color_override("font_color", Color("efd095"))
	side.add_child(_overview)
	side.add_child(_label("MANA CURVE  /  法力分布", 11))
	cost_curve = CostCurve.new()
	cost_curve.custom_minimum_size.y = 74
	side.add_child(cost_curve)
	side.add_child(HSeparator.new())
	details = _label("悬停查看卡牌，点击卡面或 + 加入，− 移除。", 14)
	details.custom_minimum_size = Vector2(250, 92)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(details)
	side.add_child(_label("当前套牌    /    点击条目移除一张", 13))
	selected_list = ScrollContainer.new()
	selected_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	selected_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	selected_list.custom_minimum_size.y = 180
	side.add_child(selected_list)
	var entries := VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entries.add_theme_constant_override("separation", 1)
	selected_list.add_child(entries)
	for cost: int in range(11):
		for row: Dictionary in rows.values():
			var card: Dictionary = row.card
			if card.cost != cost: continue
			var entry := Button.new()
			entry.flat = true
			entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
			entry.clip_text = true
			entry.add_theme_font_size_override("font_size", 14)
			entry.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			entry.tooltip_text = "从套牌中移除一张「%s」" % card.name
			entry.mouse_entered.connect(_inspect.bind(card))
			entry.focus_entered.connect(_inspect.bind(card))
			entry.pressed.connect(_change.bind(String(card.id), -1))
			entries.add_child(entry)
			row.entry = entry
	var note := _label("战役使用剧情指定的出战编制。", 13)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(note)
	status = _label("", 14)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	page.add_child(footer)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(status)
	for button: Button in [_cancel, _ok]:
		button.custom_minimum_size = Vector2(110, 38)
		footer.add_child(button)
	_ok.add_theme_color_override("font_color", Color("ffdb8c"))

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
	if not visible or guard.visible: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		set_input_as_handled()
		_cancel_edit()
		return
	if shelf.visible: return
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
	_open(starting, "按已获份数组牌，保存不会消耗收藏。")

func _open(starting: Dictionary, notice: String) -> void:
	title = "纹章与誓约 · 收藏组牌" if collection_mode else "纹章与誓约 · 自定义组牌"
	_instructions.text = ("30 张  ·  至少 1 张部队  ·  按已获份数编入，每种最多 4 张  ·  收藏组牌与自由组牌共用六册"
		if collection_mode else "30 张  ·  至少 1 张部队  ·  每种最多 4 张  ·  点击卡面加入军势")
	owned_only.visible = collection_mode
	library = store.load_library()
	var index := -1
	if library.ok:
		if starting.get("id") == "custom" and library.active >= 0:
			starting = library.definition
			index = library.active
		if collection_mode and (not DECKS.validate_counts(starting.get("cards"), CATALOG.cards).is_empty() or not _ownership_error(starting.cards).is_empty()):
			starting = DECKS.find("balanced")
			index = -1
			notice = "收藏不足，已从「均衡军势」起步。原套牌仍保留。"
		if index < 0: index = _free_slot()
		if library.has("message"): notice = library.message + " " + notice
	else:
		notice = library.message
	_load_draft(index, starting, notice)
	if index < 0 and library.ok: _open_shelf()
	var requested := Vector2i(mini(1100, int(get_parent().get_viewport_rect().size.x) - 40), mini(820, int(get_parent().get_viewport_rect().size.y) - 80))
	popup_centered(requested)
	_adjust_columns()
	# Wrapped labels need their final widths before Window can shrink its minimum.
	await get_tree().process_frame
	await get_tree().process_frame
	if visible: popup_centered(requested)

func _free_slot() -> int:
	return library.slots.find({}) if library.ok else -1

func _suggest_name(index: int) -> String:
	var label := "军势 %02d" % (index + 1)
	var counter := 1
	var names := {}
	for entry: Dictionary in library.slots:
		if not entry.is_empty(): names[entry.name] = true
	while names.has(label):
		counter += 1
		label = "军势 %02d · %d" % [index + 1, counter]
	return label

func _load_draft(index: int, starting: Dictionary, notice: String, copied := false) -> void:
	slot_index = index
	_new_copy = copied
	_initial_name = "" if index < 0 else (_suggest_name(index) if library.slots[index].is_empty() else library.slots[index].name)
	slot_name.text = _initial_name
	details.text = "悬停查看卡牌，点击卡面或 + 加入，− 移除。"
	_initial_cards = starting.cards.duplicate()
	draft = _initial_cards.duplicate()
	selected_list.scroll_vertical = 0
	_clear_filters()
	owned_only.set_pressed_no_signal(collection_mode)
	var selected_index := 0
	for i: int in range(source_choice.item_count):
		var preset: Dictionary = DECKS.find(source_choice.get_item_metadata(i))
		var error := _ownership_error(preset.cards)
		source_choice.set_item_disabled(i, not error.is_empty())
		source_choice.get_popup().set_item_tooltip(i, error)
		if preset.id == starting.id: selected_index = i
	source_choice.select(selected_index)
	_show_draft(notice)

func _show_draft(notice := "") -> void:
	shelf.hide()
	_workshop.show()
	_cancel.show()
	_ok.show()
	_heading.text = ("收 藏 组 牌" if collection_mode else "编 成 军 势") + ("    /    第 %02d 册" % (slot_index + 1) if slot_index >= 0 else "")
	shelf_button.disabled = not library.ok
	shelf_button.text = "我的套牌  %d / 6" % (library.slots.size() - library.slots.count({}) if library.ok else 0)
	_save_as.disabled = slot_index < 0 or _free_slot() < 0 or library.slots[slot_index].is_empty()
	_refresh(notice if not notice.is_empty() else "保存后设为下次自由对战的出战套牌。")

func _save_as_new() -> void:
	var free := _free_slot()
	if free < 0 or slot_index < 0 or library.slots[slot_index].is_empty(): return
	var keep_name := slot_name.text != _initial_name and not slot_name.text.strip_edges().is_empty()
	slot_index = free
	_initial_name = _suggest_name(free)
	_initial_cards = draft.duplicate()
	if not keep_name: slot_name.text = _initial_name
	_new_copy = true
	_show_draft("已转至空册，原册未改动。请命名后保存。")
	slot_name.grab_focus()
	slot_name.select_all()

func _dirty() -> bool:
	return _new_copy or slot_name.text != _initial_name or DECKS.canonical_counts(draft, CATALOG.cards) != DECKS.canonical_counts(_initial_cards, CATALOG.cards)

func _ask(title_text: String, message: String, verb: String, action: Callable) -> void:
	_after_confirm = action
	guard.title = title_text
	guard.dialog_text = message
	guard.ok_button_text = verb
	guard.cancel_button_text = "取消"
	guard.popup_centered(Vector2i(440, 160))
	guard.get_cancel_button().grab_focus()

func _cancel_edit() -> void:
	if guard.visible: return
	if shelf.visible and slot_index >= 0:
		_show_draft()
		shelf_button.grab_focus()
	elif _dirty():
		_ask("放弃修改", "「%s」的修改还没有保存。确定要放弃吗？" % slot_name.text, "放弃修改", hide)
	else: hide()

func _open_shelf() -> void:
	if not library.ok: return
	_workshop.hide()
	_cancel.hide()
	_ok.hide()
	shelf.present(library, slot_index if slot_index >= 0 else library.active, collection_mode, owned)
	shelf.back_button.text = "返回组牌" if slot_index >= 0 else "关闭"
	status.text = "六册已满。请选一册编辑，或删除一册腾出空位。" if slot_index < 0 else ("返回组牌可继续编辑未保存的草稿。" if _dirty() else "出战选择会保留到下次启动，进行中的对局不受影响。")
	status.add_theme_color_override("font_color", Color("c7d8e4"))

func _on_shelf_requested(action: String, index: int) -> void:
	if not shelf.visible or guard.visible or not library.ok: return
	if action == "back":
		_cancel_edit()
		return
	if index < 0 or index >= library.slots.size(): return
	var entry: Dictionary = library.slots[index]
	if action == "delete" and not entry.is_empty():
		var warning := "同时放弃本册未保存的修改。" if index == slot_index and _dirty() else "其他套牌和正在进行的对局不受影响。"
		_ask("删除套牌", "确定删除第 %d 册「%s」？\n%s" % [index + 1, entry.name, warning], "删除", _delete_slot.bind(index))
		return
	if action not in ["edit", "copy", "equip"] or (entry.is_empty() and action != "edit"): return
	if action == "copy" and _free_slot() < 0: return
	if action == "edit" and index == slot_index:
		_cancel_edit()
		return
	if not entry.is_empty():
		var error := _ownership_error(entry.cards)
		if not error.is_empty():
			_error(error)
			return
	if _dirty():
		_ask("切换套牌", "「%s」有未保存的修改。放弃并继续吗？" % slot_name.text, "放弃修改", _switch.bind(action, index))
	else: _switch(action, index)

func _switch(action: String, index: int) -> void:
	var entry: Dictionary = library.slots[index]
	match action:
		"equip":
			var result := store.select_slot(index, library.revision)
			if result.ok:
				deck_saved.emit(result.definition)
				hide()
			else: _error(result.message)
		"copy":
			_load_draft(_free_slot(), entry, "已复制「%s」。保存后才会写入新册。" % entry.name, true)
		"edit":
			_load_draft(index, DECKS.find("balanced") if entry.is_empty() else entry, "修改仅在保存后生效。")
	if visible and not shelf.visible: slot_name.grab_focus()

func _delete_slot(index: int) -> void:
	var result := store.delete_slot(index, library.revision)
	if not result.ok:
		_error(result.message)
		return
	library = result
	deck_saved.emit(result.definition)
	if slot_index == index or slot_index < 0:
		_load_draft(index, DECKS.find("balanced"), "")
	_open_shelf()
	status.text = "第 %d 册已清空。" % (index + 1)

func _error(message: String) -> void:
	status.text = message
	status.add_theme_color_override("font_color", Color("ef8c79"))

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
	var mana := 0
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
		mana += int(card.cost) * count
		rows[card.id].entry.visible = count > 0
		if count > 0: rows[card.id].entry.text = "−   %d费   ×%d   %s" % [card.cost, count, card.name]
	cost_curve.queue_redraw()
	summary.text = "%d / 30张  ·  部队%d  ·  其他%d" % [total, troops, total - troops]
	_overview.text = "套牌概览    /    均费 %.1f" % (float(mana) / maxi(1, total))
	var invalid := _validation_error()
	get_ok_button().disabled = not invalid.is_empty()
	status.text = invalid if not invalid.is_empty() else notice
	status.add_theme_color_override("font_color", Color("ef8c79") if not invalid.is_empty() else Color("a7c3b4"))
	_apply_filters()

func _validation_error() -> String:
	if not library.ok: return library.message
	if slot_index < 0: return "请从我的套牌中选择一册。"
	if slot_name.text.strip_edges().is_empty(): return "请填写套牌名称。"
	var error: String = DECKS.validate_counts(draft, CATALOG.cards)
	return _ownership_error(draft) if error.is_empty() else error

func _save() -> void:
	if shelf.visible or guard.visible: return
	var invalid := _validation_error()
	if not invalid.is_empty():
		_error(invalid)
		return
	var result := store.save_slot(slot_index, slot_name.text, draft, library.revision)
	if not result.ok:
		_error(result.message)
		return
	deck_saved.emit(result.definition)
	hide()
