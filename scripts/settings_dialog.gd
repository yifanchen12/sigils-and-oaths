extends ConfirmationDialog

signal save_requested(values: Dictionary)

const Preferences = preload("res://scripts/settings_store.gd")
const GameTheme = preload("res://scripts/game_theme.gd")
const Heading = preload("res://assets/fonts/SourceHanSerifCN-SemiBold.otf")
var display: OptionButton
var fps_limit: OptionButton
var reading: OptionButton
var motion: CheckButton
var music: HSlider
var effects: HSlider
var mute_unfocused: CheckButton
var defaults_button: Button
var credit_button: Button
var status: Label
var content: VBoxContainer
var music_credits: AcceptDialog

func _ready() -> void:
	title = "游戏设置"
	exclusive = true
	unresizable = true
	dialog_hide_on_ok = false
	ok_button_text = "保存设置"
	cancel_button_text = "取消"
	get_ok_button().theme_type_variation = &"PrimaryButton"
	confirmed.connect(func() -> void:
		if get_ok_button().disabled: return
		save_requested.emit({"fullscreen": display.selected == 1, "reading_size": reading.get_selected_id(),
			"reduce_motion": motion.button_pressed, "music": int(music.value), "effects": int(effects.value),
			"fps_limit": fps_limit.get_selected_id(), "mute_unfocused": mute_unfocused.button_pressed}))
	content = VBoxContainer.new()
	content.custom_minimum_size.x = 760
	content.add_theme_constant_override("separation", 14)
	add_child(content)
	var groups := HBoxContainer.new()
	groups.add_theme_constant_override("separation", 14)
	groups.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(groups)
	var video := _section(groups, "画面与阅读", "DISPLAY")
	display = OptionButton.new()
	display.add_item("窗口")
	display.add_item("全屏")
	_row(video, "显示模式", display)
	fps_limit = OptionButton.new()
	for limit in Preferences.FPS_LIMITS:
		fps_limit.add_item("%d 帧 / 秒" % limit if limit > 0 else "不限", limit)
	fps_limit.tooltip_text = "较低的帧率上限有助于降低功耗。实际帧率还受设备性能和垂直同步影响。"
	_row(video, "帧率上限", fps_limit)
	reading = OptionButton.new()
	for percent: int in Preferences.READING_SIZES: reading.add_item("%d%%" % percent, percent)
	reading.tooltip_text = "调整剧情正文、战前军议和已读回看字号。"
	_row(video, "剧情字号", reading)
	motion = CheckButton.new()
	motion.text = "简化动画"
	motion.tooltip_text = "减少位移动画、飞行特效和天气动效，保留命中、护盾和行动提示。"
	_row(video, "画面动效", motion)
	var audio := _section(groups, "声音与音乐", "AUDIO")
	music = _volume(audio, "背景音乐")
	effects = _volume(audio, "战斗音效")
	mute_unfocused = CheckButton.new()
	mute_unfocused.text = "自动静音"
	mute_unfocused.tooltip_text = "切换到其他应用时静音，回到游戏后恢复原来的音乐和音效音量。"
	_row(audio, "切到后台", mute_unfocused)
	music_credits = AcceptDialog.new()
	music_credits.title = "配乐署名"
	music_credits.dialog_text = FileAccess.get_file_as_string("res://assets/audio/MUSIC-CREDITS.txt")
	music_credits.get_label().add_theme_font_size_override("font_size", 15)
	music_credits.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	music_credits.exclusive = true
	add_child(music_credits)
	credit_button = Button.new()
	credit_button.text = "配乐署名"
	credit_button.pressed.connect(func() -> void: music_credits.popup_centered_clamped(Vector2i(595, 490), 0.9))
	_row(audio, "音乐来源", credit_button)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	content.add_child(footer)
	status = Label.new()
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status.add_theme_font_size_override("font_size", 14)
	footer.add_child(status)
	defaults_button = Button.new()
	defaults_button.text = "恢复默认"
	defaults_button.pressed.connect(func() -> void:
		_set_fields(Preferences.DEFAULTS)
		set_status("已恢复默认值。保存后生效，取消可放弃本次更改。"))
	footer.add_child(defaults_button)

func _section(parent: HBoxContainer, heading: String, subtitle: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", GameTheme.box(Color("0e1d30"), Color("53677b"), Vector2(20, 17)))
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var caption := Label.new()
	caption.text = heading
	caption.add_theme_font_override("font", Heading)
	caption.add_theme_font_size_override("font_size", 22)
	caption.add_theme_color_override("font_color", Color("efd19a"))
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(caption)
	var detail := Label.new()
	detail.text = subtitle
	detail.add_theme_font_size_override("font_size", 12)
	detail.add_theme_color_override("font_color", Color("9faec2"))
	header.add_child(detail)
	column.add_child(HSeparator.new())
	return column

func _row(column: VBoxContainer, label: String, field: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var heading := Label.new()
	heading.text = label
	heading.custom_minimum_size.x = 86
	row.add_child(heading)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size.y = 40
	row.add_child(field)
	column.add_child(row)
	return row

func _volume(column: VBoxContainer, label: String) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.add_theme_stylebox_override("slider", GameTheme.box(Color("344861"), Color("344861"), Vector2(0, 3)))
	slider.add_theme_stylebox_override("grabber_area", GameTheme.box(Color("e0bd83"), Color("e0bd83"), Vector2(0, 3)))
	var row: HBoxContainer = _row(column, label, slider)
	var value := Label.new()
	value.text = "0%"
	value.add_theme_color_override("font_color", Color("efd19a"))
	value.custom_minimum_size.x = 52
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	slider.value_changed.connect(func(percent: float) -> void: value.text = "%d%%" % int(percent))
	return slider

func _set_fields(values: Dictionary) -> void:
	display.select(1 if values.fullscreen else 0)
	fps_limit.select(Preferences.FPS_LIMITS.find(values.fps_limit))
	reading.select(Preferences.READING_SIZES.find(values.reading_size))
	motion.set_pressed_no_signal(values.reduce_motion)
	mute_unfocused.set_pressed_no_signal(values.mute_unfocused)
	music.value = values.music
	effects.value = values.effects

func open_preferences(values: Dictionary, notice: String, writable: bool) -> void:
	_set_fields(Preferences.normalize(values))
	get_ok_button().disabled = not writable
	defaults_button.disabled = not writable
	set_status(notice if not notice.is_empty() else "保存后生效。设置保存在本机，重新启动游戏时自动载入。")
	popup_centered(Vector2i(840, 440))
	display.grab_focus()

func set_status(value: String, failure: bool = false) -> void:
	status.text = value
	status.tooltip_text = value
	status.add_theme_color_override("font_color", Color("f08b76") if failure else Color("b7c7ce"))
