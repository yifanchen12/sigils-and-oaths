extends Control
## Character-first navigation over already-read scenes; never changes a save.
signal closed
signal personal_requested
signal personal_restart_requested
const Memories = preload("res://scripts/character_archive.gd")
const Art = preload("res://scripts/art_library.gd")
const GOLD := Color("d0b579")
const INK := Color("eee8db")
var data: Dictionary = {}
var selected_id := ""
var selected_scene := ""
var reading_size := 100
var origin_focus: Control
var close_button: Button
var personal_entry: Dictionary = {}
var personal_button: Button
var personal_restart_button: Button
var personal_status: Label
var personal_section: VBoxContainer
var roster: VBoxContainer
var roster_buttons: Dictionary = {}
var context: Label
var tally: Label
var heading: Label
var subtitle: Label
var memory: Label
var companions: Label
var portrait: TextureRect
var latest_button: Button
var scene_list: ItemList
var reader: RichTextLabel
var reader_title: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	hide()
	resized.connect(queue_redraw)

func _draw() -> void:
	var backdrop: Texture2D = Art.get_texture("chapter_replay_archive")
	if backdrop != null: Art.draw_cover(self, backdrop, Rect2(Vector2.ZERO, size))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.06, 0.10, 0.95))

func _label(text: String, font_size: int, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _build() -> void:
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 32)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 18)
	margin.add_child(layout)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	layout.add_child(header)
	var title := _label("同行者的记忆", 32)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(title)
	close_button = Button.new()
	close_button.text = "返回  Esc"
	close_button.custom_minimum_size = Vector2(160, 48)
	close_button.pressed.connect(close)
	header.add_child(close_button)
	context = _label("", 15, GOLD)
	layout.add_child(context)
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 24)
	layout.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 226
	columns.add_child(left)
	tally = _label("", 18, GOLD)
	left.add_child(tally)
	var roster_scroll := ScrollContainer.new()
	roster_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	roster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(roster_scroll)
	roster = VBoxContainer.new()
	roster.size_flags_horizontal = SIZE_EXPAND_FILL
	roster.add_theme_constant_override("separation", 9)
	roster_scroll.add_child(roster)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	columns.add_child(right)
	var identity := HBoxContainer.new()
	identity.add_theme_constant_override("separation", 22)
	right.add_child(identity)
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(195, 248)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	identity.add_child(portrait)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 9)
	identity.add_child(details)
	heading = _label("", 29)
	subtitle = _label("", 16, GOLD)
	memory = _label("", 20, Color("b6d6d0"))
	memory.max_lines_visible = 3
	memory.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	companions = _label("", 14, Color("99aeba"))
	companions.max_lines_visible = 2
	companions.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for control: Control in [heading, subtitle, memory, companions]: details.add_child(control)
	latest_button = Button.new()
	latest_button.text = "回到最近记忆"
	latest_button.size_flags_horizontal = SIZE_SHRINK_BEGIN
	latest_button.pressed.connect(_latest)
	details.add_child(latest_button)
	_build_personal_entry(details)
	right.add_child(HSeparator.new())
	var reading := HBoxContainer.new()
	reading.size_flags_vertical = SIZE_EXPAND_FILL
	reading.add_theme_constant_override("separation", 18)
	right.add_child(reading)
	var navigation := VBoxContainer.new()
	navigation.custom_minimum_size.x = 240
	reading.add_child(navigation)
	navigation.add_child(_label("已读登场篇章", 17, GOLD))
	scene_list = ItemList.new()
	scene_list.size_flags_vertical = SIZE_EXPAND_FILL
	scene_list.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	scene_list.add_theme_constant_override("v_separation", 15)
	scene_list.item_selected.connect(_scene_selected)
	navigation.add_child(scene_list)
	var text_column := VBoxContainer.new()
	text_column.size_flags_horizontal = SIZE_EXPAND_FILL
	reading.add_child(text_column)
	reader_title = _label("", 18, GOLD)
	text_column.add_child(reader_title)
	reader = RichTextLabel.new()
	reader.size_flags_vertical = SIZE_EXPAND_FILL
	reader.selection_enabled = true
	reader.bbcode_enabled = false
	reader.add_theme_color_override("default_color", INK)
	reader.add_theme_constant_override("line_separation", 7)
	text_column.add_child(reader)
	layout.add_child(_label("回到已读片段，重温旅途中说过的话。", 14, Color("99aeba")))
	set_reading_size(reading_size)

func open(campaign: RefCounted, preferred_id: String = "warden", context_label: String = "当前战役") -> void:
	origin_focus = get_viewport().gui_get_focus_owner()
	data = Memories.build(campaign)
	context.text = context_label + "  /  按人物回到已经走过的故事"
	tally.text = "已结识 %d / %d" % [data.unlocked_count, data.profiles.size()]
	for child: Node in roster.get_children():
		roster.remove_child(child)
		child.queue_free()
	roster_buttons.clear()
	for person: Dictionary in data.profiles:
		var button := Button.new()
		button.text = person.title + ("\n%d 章 · %d 段记忆" % [person.chapters.size(), person.scenes.size()] if person.unlocked else "")
		button.custom_minimum_size = Vector2(220, 60)
		button.disabled = not person.unlocked
		button.toggle_mode = true
		button.pressed.connect(select_character.bind(str(person.id)))
		roster.add_child(button)
		roster_buttons[person.id] = button
	var preferred: Dictionary = Memories.profile(data, preferred_id)
	if not preferred.get("unlocked", false):
		preferred = {}
		for person: Dictionary in data.profiles:
			if person.unlocked:
				preferred = person
				break
	if preferred.is_empty(): _empty()
	else: select_character(str(preferred.id))
	show()
	move_to_front()
	close_button.grab_focus()

func _empty() -> void:
	selected_id = ""
	_refresh_personal_entry()
	selected_scene = ""
	heading.text = "旅程中的第一次相遇"
	subtitle.text = "尚未留下人物记忆"
	memory.text = "开始或继续战役，读过的发言会在这里留下踪迹。"
	companions.text = "未读的人物和篇章会保持隐藏。"
	portrait.texture = null
	latest_button.disabled = true
	scene_list.clear()
	reader_title.text = "等待故事开始"
	reader.text = "这里不会替你推进剧情，也不会展示尚未走到的分支。"

func select_character(id: String) -> void:
	var person: Dictionary = Memories.profile(data, id)
	if not person.get("unlocked", false): return
	selected_id = id
	_refresh_personal_entry()
	heading.text = person.title
	subtitle.text = person.subtitle
	portrait.texture = Art.get_narrative_portrait(str(person.portrait))
	memory.text = "最近的原话：\n“%s”" % str(person.last_line.text)
	memory.tooltip_text = person.last_line.text
	latest_button.disabled = false
	for key: String in roster_buttons: roster_buttons[key].set_pressed_no_signal(key == id)
	scene_list.clear()
	var chapter_order: Dictionary = {}
	for scene_id: String in person.scenes:
		var scene: Dictionary = data.scenes[scene_id]
		chapter_order[scene.chapter_id] = int(chapter_order.get(scene.chapter_id, 0)) + 1
		var index: int = scene_list.add_item("%s · %d" % [scene.chapter, chapter_order[scene.chapter_id]])
		scene_list.set_item_metadata(index, scene_id)
		scene_list.set_item_tooltip(index, "%s\n已读 %d 段；%s" % [scene.chapter, scene.lines.size(), "、".join(scene.participants.map(func(row: Dictionary) -> String: return row.name))])
	_latest()

func _latest() -> void:
	if scene_list.item_count == 0: return
	var index: int = scene_list.item_count - 1
	scene_list.select(index)
	scene_list.ensure_current_is_visible()
	_scene_selected(index)

func _scene_selected(index: int) -> void:
	if index < 0 or index >= scene_list.item_count: return
	selected_scene = str(scene_list.get_item_metadata(index))
	var scene: Dictionary = data.scenes[selected_scene]
	var person: Dictionary = Memories.profile(data, selected_id)
	var others: PackedStringArray = []
	for participant: Dictionary in scene.participants:
		if participant.id != selected_id: others.append(participant.name)
	companions.text = "此段同场：" + "、".join(others) if not others.is_empty() else "此段尚无其他人的已读发言"
	companions.tooltip_text = "已读记忆中同场 %d 人：%s" % [person.companions.size(), "、".join(person.companions.values())]
	reader_title.text = scene.chapter + " · 已读片段"
	var blocks: PackedStringArray = []
	for line: Dictionary in scene.lines: blocks.append("%s：\n%s" % [line.speaker, line.text])
	reader.text = "\n\n".join(blocks)
	reader.scroll_to_line(0)

func set_reading_size(percent: int) -> void:
	reading_size = clampi(percent, 80, 150)
	if reader != null: reader.add_theme_font_size_override("normal_font_size", roundi(20.0 * reading_size / 100.0))
	if memory != null: memory.add_theme_font_size_override("font_size", roundi(20.0 * reading_size / 100.0))


func _build_personal_entry(parent: Control) -> void:
	personal_section=VBoxContainer.new()
	personal_section.add_theme_constant_override("separation",6)
	parent.add_child(personal_section)
	var actions := HBoxContainer.new()
	personal_section.add_child(actions)
	personal_button=Button.new()
	personal_button.size_flags_horizontal=SIZE_EXPAND_FILL
	personal_button.custom_minimum_size.y=44
	personal_button.add_theme_font_size_override("font_size",18)
	personal_button.pressed.connect(func() -> void: personal_requested.emit())
	actions.add_child(personal_button)
	personal_restart_button=Button.new()
	personal_restart_button.text="重读人物篇"
	personal_restart_button.custom_minimum_size.y=44
	personal_restart_button.pressed.connect(func() -> void: personal_restart_requested.emit())
	actions.add_child(personal_restart_button)
	personal_status=Label.new()
	personal_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	personal_status.add_theme_font_size_override("font_size",14)
	personal_status.add_theme_color_override("font_color",Color("c7b598"))
	personal_section.add_child(personal_status)
	_refresh_personal_entry()

func set_personal_entry(entry: Dictionary) -> void:
	personal_entry=entry.duplicate(true)
	_refresh_personal_entry()

func _refresh_personal_entry() -> void:
	if personal_section == null: return
	personal_section.visible=selected_id == "sword"
	var completed: bool=personal_entry.get("completed",false)
	var resumable: bool=personal_entry.get("resumable",false)
	personal_button.text=("回看结尾" if completed else ("继续人物篇" if resumable else "人物篇"))+" · 屋檐下的球门"
	personal_button.disabled=not resumable and (not personal_entry.get("unlocked",false) or personal_entry.get("exists",false))
	personal_restart_button.visible=completed
	personal_restart_button.disabled=not personal_entry.get("unlocked",false)
	personal_status.text=personal_entry.get("message","完成主线终章并保存后解锁。")

func set_personal_status(message: String) -> void:
	personal_status.text=message

func close() -> void:
	hide()
	if is_instance_valid(origin_focus) and origin_focus.is_visible_in_tree(): origin_focus.grab_focus()
	closed.emit()

func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
