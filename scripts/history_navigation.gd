extends HBoxContainer
## Index exactly the words already present in the player's history.
var chapter := OptionButton.new()
var query := LineEdit.new()
var status := Label.new()
var previous := Button.new()
var next := Button.new()
var latest := Button.new()
var body: RichTextLabel
var plain := ""
var found: PackedInt32Array
var selected := -1

func setup(label: RichTextLabel) -> void:
	body = label
	body.resized.connect(refocus_match)
	add_theme_constant_override("separation", 10)
	chapter.fit_to_longest_item = false
	chapter.allow_reselect = true
	chapter.tooltip_text = "跳到已经读过的章节"
	chapter.size_flags_horizontal = SIZE_EXPAND_FILL
	chapter.custom_minimum_size = Vector2(205, 44)
	chapter.get_popup().max_size.y = 570
	chapter.item_selected.connect(_jump)
	add_child(chapter)
	query.placeholder_text = "查找已读内容   Ctrl+F"
	query.clear_button_enabled = true
	query.max_length = 80
	query.keep_editing_on_text_submit = true
	query.size_flags_horizontal = SIZE_EXPAND_FILL
	query.custom_minimum_size.x = 212
	query.text_changed.connect(func(_text: String) -> void: _clear_result())
	query.text_submitted.connect(func(_text: String) -> void: _search(1))
	add_child(query)
	status.custom_minimum_size.x = 102
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.add_theme_color_override("font_color", Color("f3d197"))
	add_child(status)
	_control(previous, "上一处", _search.bind(-1))
	_control(next, "下一处", _search.bind(1))
	_control(latest, "读到最后", _end)

func _control(button: Button, title: String, callback: Callable) -> void:
	button.text = title
	button.custom_minimum_size = Vector2(88, 44)
	button.pressed.connect(callback)
	add_child(button)

func reset() -> void:
	plain = ""
	selected = -1
	found.clear()
	status.text = ""
	query.clear()
	chapter.clear()

func add_heading(title: String, position: int) -> void:
	chapter.add_item(title)
	chapter.set_item_metadata(chapter.item_count - 1, position)

func begin(prose: String) -> void:
	plain = prose
	body.text = plain
	chapter.disabled = chapter.item_count == 0
	if not chapter.disabled: chapter.select(0)
	_clear_result()
	body.scroll_to_line(0)
	_mark_destination(0)

func _mark_destination(offset: int) -> void:
	# Never query the RichTextLabel layout inside its own scrollbar callbacks.
	for i: int in range(chapter.item_count - 1, -1, -1):
		if chapter.get_item_metadata(i) <= offset:
			chapter.select(i)
			break

func refocus_match() -> void:
	if selected < 0 or not is_visible_in_tree(): return
	_scroll_to_match.call_deferred()

func _scroll_to_match() -> void:
	if selected >= 0 and is_visible_in_tree():
		body.scroll_to_line(maxi(0, body.get_character_line(found[selected]) - 2))

func _clear_result() -> void:
	if selected >= 0:
		var bar := body.get_v_scroll_bar()
		var offset := bar.value
		body.clear()
		body.add_text(plain)
		bar.value = offset
	selected = -1
	found.clear()
	status.text = ""
	previous.disabled = query.text.strip_edges().is_empty()
	next.disabled = previous.disabled

func _search(direction: int) -> void:
	var term := query.text.strip_edges()
	if term.is_empty(): return
	if found.is_empty():
		var cursor := plain.findn(term)
		while cursor >= 0:
			found.append(cursor)
			cursor = plain.findn(term, cursor + term.length())
		if found.is_empty():
			status.text = "未找到"
			return
		selected = 0 if direction > 0 else found.size() - 1
	else:
		selected = posmod(selected + direction, found.size())
	var start := found[selected]
	# Use literal text spans, so pasted brackets cannot create formatting or links.
	body.clear()
	body.add_text(plain.left(start))
	body.push_bgcolor(Color("f3d197"))
	body.push_color(Color("11213a"))
	body.add_text(plain.substr(start, term.length()))
	body.pop()
	body.pop()
	body.add_text(plain.substr(start + term.length()))
	_mark_destination(start)
	_scroll_to_match()
	status.text = "%d / %d" % [selected + 1, found.size()]

func _jump(index: int) -> void:
	if index < 0 or index >= chapter.item_count: return
	var offset: int = chapter.get_item_metadata(index)
	query.clear()
	_clear_result()
	body.scroll_to_line(body.get_character_line(offset))
	_mark_destination(offset)

func _end() -> void:
	query.clear()
	_clear_result()
	var bar := body.get_v_scroll_bar()
	bar.value = bar.max_value
	_mark_destination(plain.length())
