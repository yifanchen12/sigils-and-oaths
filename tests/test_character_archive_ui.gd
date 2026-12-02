extends SceneTree
const Campaign = preload("res://scripts/campaign.gd")
const View = preload("res://scripts/character_archive_view.gd")
const GameTheme = preload("res://scripts/game_theme.gd")
var checks := 0
var failures := 0
var proof_dir := ""
var completed_save := "res://tests/fixtures/v048-completed-main.json"
var frames: Array[Dictionary] = []

func _initialize() -> void: call_deferred("run")

func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(label)

func settle() -> void:
	for frame: int in range(4): await process_frame

func photograph(filename: String) -> void:
	if proof_dir.is_empty(): return
	await RenderingServer.frame_post_draw
	var picture: Image = root.get_texture().get_image()
	check(picture.save_png(proof_dir.path_join(filename)) == OK, "capture " + filename)
	frames.append({"file": filename, "width": picture.get_width(), "height": picture.get_height()})

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--proof-dir="): proof_dir = argument.trim_prefix("--proof-dir=")
		elif argument.begins_with("--completed-save="): completed_save = argument.trim_prefix("--completed-save=")
	if not proof_dir.is_empty():
		check(proof_dir.is_absolute_path() and DisplayServer.get_name() != "headless", "proof needs an absolute output folder and native rendering")
		if failures > 0: quit(1); return
		check(DirAccess.make_dir_recursive_absolute(proof_dir) == OK, "create proof directory")
	root.size = Vector2i(1440, 1000)
	root.content_scale_size = Vector2i(1440, 1000)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var host := Control.new()
	root.add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var origin := Button.new()
	origin.text = "人物记忆"
	host.add_child(origin)
	origin.grab_focus()
	var view = View.new()
	view.theme = Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "sans-serif"])
	view.theme.default_font = font
	GameTheme.apply(view.theme)
	host.add_child(view)
	await settle()
	var campaign = Campaign.new()
	view.open(campaign)
	await settle()
	check(view.visible and view.selected_id.is_empty() and view.portrait.texture == null, "unstarted campaign shows an anonymous empty state")
	check(view.roster_buttons.size() == 9 and view.roster_buttons.values().all(func(button: Button) -> bool: return button.disabled and button.text == "尚未结识的同伴"), "all unmet roster entries hide identities")
	check(view.scene_list.item_count == 0 and view.latest_button.disabled, "empty archive cannot jump into unread content")
	await photograph("character-archive-unmet.png")
	view.close()
	check(origin.has_focus(), "closing restores the originating control")
	campaign.start()
	for i: int in range(8): campaign.story.advance(campaign.story.current().revision)
	var before: Dictionary = campaign.snapshot()
	view.open(campaign, "cavalry", "主线记忆")
	await settle()
	check(view.selected_id == "cavalry" and view.heading.text.contains("莉希") and view.portrait.texture != null, "known character receives its own identity and artwork")
	check(view.context.text.begins_with("主线记忆"), "archive labels the supplied source without merging profiles")
	check(view.reader.text.contains("旁白：") and view.reader.text.contains("莉希："), "scene reading preserves narration and real dialogue attribution")
	check(not view.reader.bbcode_enabled, "authored square brackets remain literal text")
	check(not view.reader.text.contains(campaign.story.current().text), "the current unread page is not shown")
	check(view.companions.text.contains("艾琳") and not view.companions.text.contains("维洛"), "co-presence includes only read speakers")
	view.roster_buttons.warden.pressed.emit()
	check(view.selected_id == "warden" and view.scene_list.item_count == 1, "real roster signal switches the character and read scene list")
	var selected: String = view.selected_id
	view.select_character("grove")
	check(view.selected_id == selected, "programmatic selection cannot bypass an unmet character lock")
	view.set_reading_size(130)
	check(view.reader.get_theme_font_size("normal_font_size") == 26, "reading size applies to memory text")
	view.latest_button.pressed.emit()
	check(view.selected_scene == str(view.scene_list.get_item_metadata(view.scene_list.item_count - 1)), "latest-memory control locates an actual read scene")
	check(campaign.snapshot() == before, "all UI selection and reading keeps the original campaign untouched")
	await photograph("character-archive-first-meeting.png")
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	view._input(event)
	check(not view.visible, "Escape closes the archive")
	var fixture_bytes: PackedByteArray = FileAccess.get_file_as_bytes(completed_save)
	var fixture: Dictionary = JSON.parse_string(fixture_bytes.get_string_from_utf8())
	var completed = Campaign.new()
	check(completed.restore(fixture.progress).ok, "completed fixture loads without a user save")
	var complete_before: Dictionary = completed.snapshot()
	view.open(completed, "warden", "主线记忆")
	await settle()
	check(view.data.unlocked_count == 9 and view.scene_list.item_count > 18, "completed route exposes actual character scenes across chapters")
	view.scene_list.select(0)
	view.scene_list.item_selected.emit(0)
	check(view.selected_scene.begins_with("chapter_01:") and view.reader.text.contains("艾琳："), "selecting the earliest list entry returns to its attributed text")
	if DisplayServer.get_name() != "headless":
		for physical: Vector2i in [Vector2i(1920, 1080), Vector2i(1008, 700), Vector2i(1440, 1000)]:
			DisplayServer.window_set_size(physical)
			await settle()
			await settle()
			var bounds := root.get_visible_rect()
			for control: Control in [view.close_button, view.portrait, view.heading, view.memory, view.latest_button, view.scene_list, view.reader, view.reader_title]:
				check(bounds.encloses(control.get_global_rect()), "archive content fits actual resized canvas: " + control.get_class())
			check(view.reader.size.x >= 400 and view.reader.size.y >= 300, "reading pane keeps useful space at 130 percent")
			await photograph("character-archive-%dx%d.png" % [physical.x, physical.y])
	view.latest_button.pressed.emit()
	check(view.selected_scene.begins_with("chapter_18:"), "latest memory reaches a read final-chapter scene")
	var current_names: PackedStringArray = []
	for person: Dictionary in view.data.scenes[view.selected_scene].participants:
		if person.id != view.selected_id: current_names.append(person.name)
	check(view.companions.text == "此段同场：" + "、".join(current_names), "visible co-presence updates to the selected scene instead of all eighteen chapters")
	check(completed.snapshot() == complete_before, "full archive navigation does not change the completed campaign")
	if not proof_dir.is_empty():
		var report := {"checks": checks, "failures": failures, "completed_fixture_sha256": FileAccess.get_sha256(completed_save), "frames": frames}
		var output := FileAccess.open(proof_dir.path_join("verification.json"), FileAccess.WRITE)
		output.store_string(JSON.stringify(report, "\t") + "\n")
	host.queue_free()
	await process_frame
	print("CHARACTER ARCHIVE UI: %d CHECKS | %d FAILURES" % [checks, failures])
	quit(0 if failures == 0 else 1)
