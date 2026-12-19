extends SceneTree
## Exercise draft, disabled and save states in a real embedded settings window.

const Dialog = preload("res://scripts/settings_dialog.gd")
const Store = preload("res://scripts/settings_store.gd")
const GameTheme = preload("res://scripts/game_theme.gd")
var checks := 0
var failures := 0
var saved: Array[Dictionary] = []
var dialog := Dialog.new()

func _initialize() -> void:
	call_deferred("run")
	create_timer(30).timeout.connect(func() -> void: push_error("Settings test timeout"); quit(2))

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func settle() -> void:
	for frame in range(4): await process_frame

func click(control: Control) -> void:
	var window: Window = control.get_window()
	var point := control.get_global_rect().get_center() + Vector2(window.position)
	var hover := InputEventMouseMotion.new()
	hover.position = point
	hover.global_position = point
	root.push_input(hover, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		root.push_input(event, true)
	await settle()

func run() -> void:
	root.gui_embed_subwindows = true
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(1008, 672)
	dialog.theme = Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "sans-serif"])
	dialog.theme.default_font = font
	GameTheme.apply(dialog.theme)
	dialog.save_requested.connect(func(values: Dictionary) -> void:
		saved.append(values)
		dialog.hide())
	root.add_child(dialog)
	var legacy := {"reading_size":115,"music":67,"effects":13}
	dialog.open_preferences(legacy, "", true)
	await settle()
	var frame := Rect2(Vector2(dialog.position) - Vector2(2, 36), Vector2(dialog.size) + Vector2(4, 38))
	check(root.get_visible_rect().size == Vector2(1008, 672) and root.get_visible_rect().encloses(frame), "Settings including title bar %s must fit in %s" % [frame, root.get_visible_rect()])
	var bounds := Rect2(Vector2.ZERO, Vector2(dialog.size))
	for control: Control in [dialog.display, dialog.fps_limit, dialog.reading, dialog.motion, dialog.music, dialog.effects, dialog.mute_unfocused, dialog.credit_button, dialog.defaults_button, dialog.get_ok_button(), dialog.get_cancel_button()]:
		check(control.is_visible_in_tree() and bounds.encloses(control.get_global_rect()) and control.size.y >= 30, "Visible, usable control: %s" % control)
	check(dialog.fps_limit.get_selected_id() == 60 and not dialog.mute_unfocused.button_pressed, "Old values acquire defaults in the UI")
	check(dialog.music.value == 67 and dialog.effects.value == 13, "Non-step legacy volume values survive opening")
	for i: int in range(4):
		check(dialog.fps_limit.get_item_id(i) == [30,60,120,0][i], "Cap option %d has a stable ID" % i)
	if DisplayServer.get_name() != "headless":
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--proof-dir="):
				await RenderingServer.frame_post_draw
				var path := argument.trim_prefix("--proof-dir=").path_join("settings-minimum.png")
				check(root.get_texture().get_image().save_png(path) == OK, "Capture rendered settings")
	await click(dialog.mute_unfocused)
	await click(dialog.motion)
	check(dialog.motion.button_pressed and dialog.mute_unfocused.button_pressed, "Mouse reaches both switches")
	dialog.fps_limit.select(3)
	await click(dialog.get_ok_button())
	check(not dialog.visible and saved.size() == 1, "One click emits one save at %s in %s" % [dialog.get_ok_button().get_global_rect(), frame])
	if saved.size() != 1:
		quit(1)
		return
	var expected := Store.normalize(legacy)
	expected.merge({"fps_limit":0, "mute_unfocused":true, "reduce_motion":true}, true)
	check(saved[0] == expected, "Uncapped and mute values arrive with all other settings")
	dialog.open_preferences(saved[0], "", true)
	await settle()
	check(dialog.fps_limit.get_selected_id() == 0 and dialog.mute_unfocused.button_pressed, "Reopen uncapped selection and mute")
	await click(dialog.defaults_button)
	check(not dialog.mute_unfocused.button_pressed and dialog.fps_limit.get_selected_id() == 60 and not dialog.motion.button_pressed, "Defaults reset new and old controls together")
	await click(dialog.get_cancel_button())
	check(not dialog.visible and saved.size() == 1 and saved[0] == expected, "Cancel discards reset")
	dialog.open_preferences(saved[0], "", true)
	await settle()
	await click(dialog.defaults_button)
	await click(dialog.get_ok_button())
	check(saved.size() == 2 and saved[1] == Store.DEFAULTS, "Confirmed reset emits all canonical defaults")
	dialog.open_preferences(Store.DEFAULTS, "设置来自较新版本。", false)
	await settle()
	check(dialog.defaults_button.disabled and dialog.get_ok_button().disabled and dialog.status.text.contains("较新"), "Future preferences block overwrites")
	dialog.confirmed.emit()
	check(dialog.visible and saved.size() == 2, "An old confirmation event cannot overwrite a future file")
	await click(dialog.get_cancel_button())
	check(not dialog.visible, "Read-only settings can be closed")
	dialog.queue_free()
	await settle()
	print("SETTINGS DIALOG CHECKS: %d | FAILURES: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
