extends SceneTree
## Real lobby pointer/keyboard paths and native geometry; not a visual quality score.
const MainScene = preload("res://scenes/main.tscn")
const Session = preload("res://scripts/campaign_session.gd")
const Store = preload("res://scripts/deck_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const Art = preload("res://scripts/art_library.gd")
var game: Control
var checks := 0
var failures := 0
var proof_dir := ""
var fixture_root := ""
var slot := ""
var captures: Array[Dictionary] = []
var results: Array[Dictionary] = []

func _initialize() -> void:
	fixture_root = ProjectSettings.globalize_path("res://tests/fixtures")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--proof-dir="): proof_dir = arg.trim_prefix("--proof-dir=")
		if arg.begins_with("--fixture-root="): fixture_root = arg.trim_prefix("--fixture-root=")
	call_deferred("run")
	create_timer(180).timeout.connect(func() -> void: push_error("HOME LOBBY timed out"); quit(2))

func check(ok: bool, label: String, detail: Variant = "") -> void:
	checks += 1
	results.append({"check":label, "passed":ok, "detail":detail})
	if not ok:
		failures += 1
		push_error("HOME LOBBY: " + label + " " + str(detail))

func settle() -> void:
	for frame: int in range(8): await process_frame

func click(control: Control) -> void:
	var target: Viewport = control.get_viewport()
	var point := control.get_global_rect().get_center()
	if target is Window and target != root and target.is_embedded():
		point += Vector2(target.position)
		target = root
	var hover := InputEventMouseMotion.new()
	hover.position = point
	hover.global_position = point
	target.push_input(hover, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.pressed = down
		target.push_input(event, true)
	await settle()

func key(code: Key, viewport: Viewport = null) -> void:
	var target: Viewport = root if viewport == null else viewport
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		target.push_input(event, true)
	await settle()

func activate(control: Button, keyboard: bool) -> void:
	check(control.is_visible_in_tree() and not control.disabled, "requested entry is visible and enabled", control.text)
	if keyboard:
		control.grab_focus()
		await key(KEY_ENTER, control.get_viewport())
	else: await click(control)

func stable_state() -> Dictionary:
	var files := {}
	for path: String in [slot, Session.replay_path(slot), slot + ".deck", slot + ".settings"]:
		for suffix: String in ["", ".bak", ".tmp"]:
			files[path + suffix] = FileAccess.get_sha256(path + suffix) if FileAccess.file_exists(path + suffix) else "missing"
	return {"files":files, "battle":Snapshot.capture(game.battle), "rng":game.session_rng.state,
		"main":game.campaign_session.campaign.snapshot() if game.campaign_session.campaign.story != null else {}}

func screenshot(label: String) -> void:
	if proof_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var path := proof_dir.path_join(label + ".png")
	var picture: Image = root.get_texture().get_image()
	check(picture.save_png(path) == OK, "saved native screenshot", label)
	captures.append({"file":label + ".png", "size":[picture.get_width(),picture.get_height()], "sha256":FileAccess.get_sha256(path)})

func home_buttons() -> Array:
	var council: Control = game.council
	return [council.home_tab, council.exit_button, council.skirmish_tab, council.campaign_button, council.new_campaign_button,
		council.muster_button, council.home_library_button, council.home_editor_button, council.character_stories_button,
		council.lore_button, council.replay_button, council.training_button, council.settings_button,
		council.resume_button] + Array(council.home_hero_buttons)

func label_problems(node: Node, viewport: Rect2, problems: Array[String]) -> void:
	if node is Control and not node.is_visible_in_tree(): return
	if node is Label and not node.text.is_empty():
		var ancestor := node.get_parent()
		var in_scroll := false
		while ancestor != null:
			in_scroll = in_scroll or ancestor is ScrollContainer
			ancestor = ancestor.get_parent()
		# Offscreen text is intentional inside a scroll viewport. Its last line is
		# checked separately by scrolling with real input, without shrinking it.
		if not in_scroll and not viewport.grow(1).encloses(node.get_global_rect()): problems.append("outside viewport: " + node.text)
		if node.size.y + 1 < node.get_minimum_size().y: problems.append("clipped vertically: " + node.text)
	for child: Node in node.get_children(): label_problems(child, viewport, problems)

func geometry(label: String) -> void:
	var viewport: Rect2 = root.get_visible_rect()
	var controls: Array = home_buttons().filter(func(button: Button) -> bool: return button.is_visible_in_tree())
	var outside: Array[String] = []
	var overlap: Array[String] = []
	var tiny: Array[String] = []
	for index: int in range(controls.size()):
		var button: Button = controls[index]
		var rect: Rect2 = button.get_global_rect()
		if not viewport.grow(1).encloses(rect): outside.append(button.text)
		if rect.size.x < 32 or rect.size.y < 32: tiny.append(button.text)
		for other_index: int in range(index + 1, controls.size()):
			var other: Button = controls[other_index]
			if rect.grow(-1).intersects(other.get_global_rect().grow(-1)): overlap.append(button.text + " / " + other.text)
	check(outside.is_empty(), label + " all visible home actions stay inside viewport", outside)
	check(overlap.is_empty(), label + " independent clickable actions do not overlap", overlap)
	check(tiny.is_empty(), label + " home action hit areas remain usable", tiny)
	var clipped: Array[String] = []
	label_problems(game.council, viewport, clipped)
	check(clipped.is_empty(), label + " visible labels fit vertically and within viewport", clipped)
	check(game.council.home_showcase.is_visible_in_tree() and viewport.grow(1).encloses(game.council.home_showcase.get_global_rect()), label + " home full character stage fits")
	var sheet: Control = game.council.campaign_frame
	var covered: Array[String] = []
	for target: Button in [game.council.lore_button,game.council.replay_button,game.council.character_stories_button,
		game.council.muster_button,game.council.home_library_button,game.council.home_editor_button,game.council.skirmish_tab]:
		if target.is_visible_in_tree() and sheet.get_global_rect().grow(-1).intersects(target.get_global_rect().grow(-1)):
			covered.append(target.text if not target.text.is_empty() else target.tooltip_text)
	check(covered.is_empty(),label + " campaign sheet does not cover other clickable navigation",{"sheet":str(sheet.get_global_rect()),"covered":covered})

func browse_entry(entry: String, keyboard: bool) -> void:
	var council: Control = game.council
	var before := stable_state()
	match entry:
		"characters":
			await activate(council.character_stories_button, keyboard)
			check(game.character_archive.visible, "character memory entry opens real view")
			await click(game.character_archive.close_button)
			check(council.character_stories_button.has_focus(), "character return restores entry focus")
		"library":
			await activate(council.home_library_button, keyboard)
			var dialog: AcceptDialog = game.get_node("%CardsDialog")
			check(dialog.visible, "library entry opens real catalog")
			await click(dialog.get_ok_button())
			check(not dialog.visible and council.home_library_button.has_focus(), "library closes and restores entry focus")
		"editor":
			await activate(council.home_editor_button, keyboard)
			check(game.deck_editor.visible, "deck entry opens actual editor")
			await click(game.deck_editor.get_cancel_button())
			check(not game.deck_editor.visible and council.home_editor_button.has_focus(), "deck cancel restores entry focus")
		"lore":
			await activate(council.lore_button, keyboard)
			check(game.lore_book.visible, "lore entry opens actual codex")
			await click(game.lore_book.close_button)
			check(council.lore_button.has_focus(), "codex return restores entry focus")
		"replay":
			await activate(council.replay_button, keyboard)
			check(game.replay_view.visible, "replay entry opens actual chapter selector")
			await click(game.replay_view.close_button)
			check(council.replay_button.has_focus(), "replay return restores entry focus")
		"settings":
			await activate(council.settings_button, keyboard)
			check(game.options.visible, "settings entry opens actual preferences")
			await click(game.options.get_cancel_button())
			check(not game.options.visible and council.settings_button.has_focus(), "settings cancel restores entry focus")
		"skirmish":
			await activate(council.skirmish_tab, keyboard)
			check(council.page_id == "skirmish" and council.start_button.is_visible_in_tree(), "skirmish entry reveals actual setup")
			await key(KEY_ESCAPE)
			check(council.page_id == "home", "Escape returns from skirmish to home")
	check(council.visible and council.page_id == "home", entry + " returns to home")
	check(stable_state() == before, entry + " browsing preserves saves, battle and RNG")

func native_sizes() -> void:
	var before := stable_state()
	for screen: Vector2i in [Vector2i(1008,700),Vector2i(1440,1000),Vector2i(1920,1080),Vector2i(2560,1080)]:
		if DisplayServer.get_name() == "headless": root.size = screen
		else: DisplayServer.window_set_size(screen)
		await settle()
		await settle()
		var label := "%dx%d" % [screen.x,screen.y]
		geometry(label)
		await screenshot("lobby-" + label)
		await activate(game.council.character_stories_button, false)
		check(game.character_archive.visible, label + " pointer still reaches destination")
		await click(game.character_archive.close_button)
	check(stable_state() == before, "resizing and native browsing preserve saves and live state")

func longest_campaign_layout() -> void:
	# Exercise the real longest authored objective, not a fabricated lorem-ipsum string.
	# A main save paused at chapter 14 can coexist with an independent earlier replay.
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign.json"))
	var scenario: Dictionary = index.scenarios.c14_upstream_channel
	var longest := true
	for candidate: Dictionary in index.scenarios.values():
		longest = longest and str(candidate.objective).length() <= str(scenario.objective).length()
	check(longest, "layout stress fixture is a longest currently authored objective", {"scenario":"c14_upstream_channel","characters":str(scenario.objective).length()})
	var chapter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/narrative/chapters/chapter_14.json"))
	var previous: Dictionary = game.council.campaign_summary.duplicate(true)
	var before := stable_state()
	game.council.set_campaign_summary({"available":true,"completed":13,"chapter":chapter.title,
		"phase":"战斗进行中  ·  标准难度  ·  已完成 13/18 章",
		"detail":str(scenario.title) + "\n" + str(scenario.objective),"background":chapter.nodes.gate_brief.background,
		"notice":"有尚未保存的进度，请先处理保存提示。",
		"branch":"你正在独立分支中；选择「继续主线」返回主线。可在「章节重走」继续分支。"})
	for screen: Vector2i in [Vector2i(1008,700),Vector2i(1440,1000),Vector2i(1920,1080),Vector2i(2560,1080)]:
		if DisplayServer.get_name() == "headless": root.size = screen
		else: DisplayServer.window_set_size(screen)
		await settle()
		await settle()
		var label := "long-objective-%dx%d" % [screen.x,screen.y]
		game.council.campaign_scroll.scroll_vertical = 0
		await settle()
		geometry(label)
		await screenshot(label)
		var scroll: ScrollContainer = game.council.campaign_scroll
		var original_cta: Rect2 = game.council.campaign_button.get_global_rect()
		var scrollbar: VScrollBar = scroll.get_v_scroll_bar()
		if scrollbar.max_value > scrollbar.page:
			scroll.grab_focus()
			await key(KEY_END)
			check(scroll.scroll_vertical > 0 and scroll.get_global_rect().grow(1).encloses(game.council.branch_notice.get_global_rect()), label + " keyboard reaches final branch notice without moving primary action")
			scroll.scroll_vertical = 0
			await settle()
			var point: Vector2 = scroll.get_global_rect().get_center()
			var hover := InputEventMouseMotion.new()
			hover.position = point
			hover.global_position = point
			root.push_input(hover, true)
			for step: int in range(30):
				var wheel := InputEventMouseButton.new()
				wheel.position = point
				wheel.global_position = point
				wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
				wheel.pressed = true
				root.push_input(wheel, true)
				wheel = wheel.duplicate()
				wheel.pressed = false
				root.push_input(wheel, true)
			await settle()
			check(scroll.scroll_vertical > 0 and scroll.get_global_rect().grow(1).encloses(game.council.branch_notice.get_global_rect()), label + " mouse wheel reaches final branch notice")
			check(game.council.campaign_button.get_global_rect() == original_cta, label + " primary campaign action stays fixed while reading")
			await screenshot(label + "-scrolled")
			scroll.scroll_vertical = 0
			await settle()
	game.council.set_campaign_summary(previous)
	game.council.campaign_scroll.scroll_vertical = 0
	await settle()
	check(stable_state() == before, "long-objective layout preview does not mount or alter any save")

func run() -> void:
	root.gui_embed_subwindows = true
	root.size = Vector2i(1440,1000)
	var directory := "user://home-lobby-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(directory)
	if not proof_dir.is_empty(): DirAccess.make_dir_recursive_absolute(proof_dir)
	slot = directory.path_join("main.json")
	check(DirAccess.copy_absolute(fixture_root.path_join("v048-completed-main.json"), slot) == OK, "copy completed main into isolated test profile")
	game = MainScene.instantiate()
	game.deck_store = Store.new(slot + ".deck")
	game.settings_store = Settings.new(slot + ".settings")
	game.campaign_session = Session.new(slot)
	root.add_child(game)
	current_scene = game
	await settle()
	game.set_process(false)
	game.audio.stop_playback()
	if game.council.has_method("set_reduced_motion"): game.council.set_reduced_motion(true)
	check(game.council.campaign_progress.value == 18, "real main-slot preview supplies completed progress")
	await native_sizes()
	await longest_campaign_layout()
	if DisplayServer.get_name() == "headless": root.size = Vector2i(1440,1000)
	else: DisplayServer.window_set_size(Vector2i(1440,1000))
	await settle()
	for keyboard: bool in [false,true]:
		for entry: String in ["characters","library","editor","lore","replay","settings","skirmish"]:
			await browse_entry(entry, keyboard)
	var before_heroes := stable_state()
	for index: int in range(game.council.home_hero_buttons.size()):
		await activate(game.council.home_hero_buttons[index], index == 1)
		var expected_id: String = game.battle.HEROES.heroes[index].id
		check(game.council.selected_hero == expected_id and game.council.home_showcase.texture == Art.get_narrative_portrait(expected_id), "home commander choice shows matching full portrait", expected_id)
		await screenshot("lobby-" + expected_id)
	check(stable_state() == before_heroes, "changing lobby commander does not change active battle or campaign")
	var before_training := stable_state()
	await activate(game.council.training_button, false)
	check(game.training != null and not game.council.visible, "training entry enters real lesson")
	await click(game.training_panel.exit_button)
	check(game.training == null and game.council.visible, "lesson exit returns to home")
	check(stable_state() == before_training, "training round trip restores live battle and preserves campaign bytes")
	var stored := Session.new(slot)
	check(stored.load_campaign().ok, "completed fixture remains loadable")
	var saved: Dictionary = stored.campaign.snapshot()
	var digest := FileAccess.get_sha256(slot)
	await activate(game.council.campaign_button, true)
	check(game.story_view.visible and game.campaign_session.campaign.snapshot() == saved, "campaign Enter resumes exact saved story without advancing")
	check(FileAccess.get_sha256(slot) == digest, "primary continue leaves main bytes unchanged")
	game._open_council(false)
	await settle()
	await activate(game.council.new_campaign_button, false)
	check(game.campaign_confirmation.visible, "new campaign still requests replacement confirmation")
	await click(game.campaign_confirmation.get_cancel_button())
	check(FileAccess.get_sha256(slot) == digest, "cancelled replacement keeps previous main save")
	if not proof_dir.is_empty():
		var report := FileAccess.open(proof_dir.path_join("lobby-result.json"),FileAccess.WRITE)
		report.store_string(JSON.stringify({"checks":checks,"failures":failures,"display":DisplayServer.get_name(),"screenshots":captures,"results":results,"scope":"Native pointer and keyboard navigation, save integrity and geometric fit; screenshots require visual review. Battle rules and narrative quality are not assessed."},"\t"))
	game.queue_free()
	await settle()
	print("HOME LOBBY: %d CHECKS | %d FAILURES | DISPLAY: %s" % [checks,failures,DisplayServer.get_name()])
	quit(0 if failures == 0 else 1)
