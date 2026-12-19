extends Control
## Shared chapter controls for the codex and the archive of read scenes.
signal personal_requested
signal personal_restart_requested

var selected_id := ""
var personal_entry: Dictionary = {}
var personal_entries: Dictionary = {}
var personal_button: Button
var personal_restart_button: Button
var personal_status: Label
var personal_section: VBoxContainer
var personal_shortcuts: HBoxContainer
var shortcut_buttons: Dictionary = {}

func _build_personal_shortcuts(header: Control) -> void:
	personal_shortcuts = HBoxContainer.new()
	personal_shortcuts.add_theme_constant_override("separation", 10)
	header.add_child(personal_shortcuts)
	var caption := Label.new()
	caption.text = "人物篇"
	caption.add_theme_font_size_override("font_size", 16)
	caption.add_theme_color_override("font_color", Color("d0b579"))
	personal_shortcuts.add_child(caption)
	personal_shortcuts.hide()

func _refresh_personal_shortcuts(directory: Dictionary, select: Callable) -> void:
	for old: Button in shortcut_buttons.values():
		personal_shortcuts.remove_child(old)
		old.queue_free()
	shortcut_buttons.clear()
	for id: String in personal_entries:
		# Never name an unknown companion in the read-only memories archive.
		var profile: Button = directory.get(id)
		if profile == null or profile.disabled: continue
		var button := Button.new()
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(172, 48)
		button.icon = preload("res://scripts/art_library.gd").get_texture(id)
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 34)
		button.add_theme_font_size_override("font_size", 16)
		button.set_meta("short_name", profile.text.get_slice(" · ", 0))
		button.pressed.connect(func() -> void:
			select.call(id)
			profile.get_parent().get_parent().ensure_control_visible(profile)
			if not personal_button.disabled: personal_button.grab_focus())
		personal_shortcuts.add_child(button)
		shortcut_buttons[id] = button
	personal_shortcuts.visible = not shortcut_buttons.is_empty()
	_refresh_personal_entry()

func _build_personal_entry(parent: Control) -> void:
	personal_section = VBoxContainer.new()
	personal_section.add_theme_constant_override("separation", 6)
	parent.add_child(personal_section)
	var actions := HBoxContainer.new()
	personal_section.add_child(actions)
	personal_button = Button.new()
	personal_button.theme_type_variation = "PrimaryButton"
	personal_button.add_theme_color_override("font_focus_color", Color("17263a"))
	personal_button.size_flags_horizontal = SIZE_EXPAND_FILL
	personal_button.custom_minimum_size.y = 44
	personal_button.add_theme_font_size_override("font_size", 18)
	personal_button.pressed.connect(func() -> void: personal_requested.emit())
	actions.add_child(personal_button)
	personal_restart_button = Button.new()
	personal_restart_button.text = "重读人物篇"
	personal_restart_button.custom_minimum_size.y = 44
	personal_restart_button.pressed.connect(func() -> void: personal_restart_requested.emit())
	actions.add_child(personal_restart_button)
	personal_status = Label.new()
	personal_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	personal_status.add_theme_font_size_override("font_size", 14)
	personal_status.add_theme_color_override("font_color", Color("c7b598"))
	personal_section.add_child(personal_status)
	_refresh_personal_entry()

func set_personal_entry(entry: Dictionary) -> void:
	var id: String = entry.get("character_id", "sword")
	personal_entries[id] = entry.duplicate(true)
	_refresh_personal_entry()

func set_personal_entries(entries: Dictionary) -> void:
	personal_entries = entries.duplicate(true)
	_refresh_personal_entry()

func _refresh_personal_entry() -> void:
	if personal_section == null: return
	for id: String in shortcut_buttons:
		var shortcut: Button = shortcut_buttons[id]
		var entry: Dictionary = personal_entries.get(id, {})
		shortcut.visible = not entry.is_empty()
		var state := "未读" if entry.get("unlocked", false) else "未解锁"
		if entry.get("resumable", false): state = "已读" if entry.completed else "续读"
		if not entry.get("ok", true): state = "异常"
		shortcut.text = "%s · %s" % [shortcut.get_meta("short_name"), state]
		shortcut.tooltip_text = entry.get("title", "") + "\n" + entry.get("message", "")
		shortcut.set_pressed_no_signal(id == selected_id)
	personal_entry = personal_entries.get(selected_id, {})
	personal_section.visible = not personal_entry.is_empty()
	var completed: bool = personal_entry.get("completed", false)
	var resumable: bool = personal_entry.get("resumable", false)
	var title := str(personal_entry.get("title", "")).trim_prefix("人物篇 · ")
	var prefix := "回看结尾" if completed else ("继续人物篇" if resumable else "人物篇")
	personal_button.text = prefix if title.is_empty() else prefix + " · " + title
	personal_button.disabled = not resumable and (not personal_entry.get("unlocked", false) or personal_entry.get("exists", false))
	personal_restart_button.visible = completed
	personal_restart_button.disabled = not personal_entry.get("unlocked", false)
	personal_status.text = personal_entry.get("message", "完成主线终章并保存后解锁。")

func set_personal_status(message: String) -> void:
	personal_status.text = message
