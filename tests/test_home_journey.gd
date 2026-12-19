extends SceneTree
## Independent integration acceptance: real main controls, isolated saved slots.
const MainScene = preload("res://scenes/main.tscn")
const Session = preload("res://scripts/campaign_session.gd")
const Store = preload("res://scripts/deck_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const CardNames = preload("res://scripts/card_names.gd")
var checks := 0
var failures := 0
var game: Control
var slot := ""
var directory := ""
var proof_dir := ""
var fixture_root := ""
var screenshots: Array[Dictionary] = []

func _initialize() -> void:
	fixture_root = ProjectSettings.globalize_path("res://tests/fixtures")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--proof-dir="): proof_dir = arg.trim_prefix("--proof-dir=")
		if arg.begins_with("--fixture-root="): fixture_root = arg.trim_prefix("--fixture-root=")
	call_deferred("run")
	create_timer(150).timeout.connect(func() -> void: push_error("Independent home acceptance timed out"); quit(2))

func check(value: bool, label: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		push_error("INDEPENDENT HOME: " + label)
	return value

func settle() -> void:
	for index: int in range(6): await process_frame

func click(control: Control) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = control.get_global_rect().get_center()
		event.global_position = event.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
	await settle()

func escape() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.pressed = down
		root.push_input(event, true)
	await settle()

func file_state() -> Dictionary:
	var result := {}
	for path: String in [slot, Session.replay_path(slot), slot + ".deck", slot + ".settings"]:
		for suffix: String in ["", ".bak", ".tmp"]:
			result[path + suffix] = FileAccess.get_sha256(path + suffix) if FileAccess.file_exists(path + suffix) else "missing"
	return result

func state() -> Dictionary:
	return {"files": file_state(), "battle": Snapshot.capture(game.battle), "rng": game.session_rng.state,
		"campaign": game.campaign_session.campaign.snapshot() if game.campaign_session.campaign.story != null else {},
		"token": game.campaign_session.token()}

func create_game(label: String, fixture: String = "", first_lines: int = 0) -> void:
	slot = directory.path_join(label + ".json")
	if not fixture.is_empty():
		check(DirAccess.copy_absolute(fixture_root.path_join(fixture), slot) == OK, "copy immutable fixture to an isolated slot")
	elif first_lines > 0:
		var session := Session.new(slot)
		check(session.new_campaign().ok, "start actual partial campaign")
		for index: int in range(first_lines): check(session.advance(session.token()).ok, "advance a real opening line")
	game = MainScene.instantiate()
	game.deck_store = Store.new(slot + ".deck")
	game.settings_store = Settings.new(slot + ".settings")
	game.campaign_session = Session.new(slot)
	root.add_child(game)
	current_scene = game
	await settle()
	game.set_process(false)
	game.audio.stop_playback()
	check(game.council.visible and game.council.page_id == "home", "fresh main scene opens on home")

func destroy_game() -> void:
	game.audio.stop_playback()
	game.queue_free()
	await settle()

func assert_archive_read_boundary() -> void:
	var data: Dictionary = game.character_archive.data
	var history: Array = game.home_campaign.backlog() if game.home_campaign.story != null else []
	var known := {}
	for row: Dictionary in history: known[row.id] = row
	var all_lines_known := true
	var exact_text := true
	var real_participants := true
	for scene: Dictionary in data.scenes.values():
		var speakers := {}
		for line: Dictionary in scene.lines:
			all_lines_known = all_lines_known and known.has(line.id)
			if known.has(line.id): exact_text = exact_text and line.text == CardNames.display_text(known[line.id].text) and line.speaker_id == known[line.id].speaker_id
			if line.speaker_id != "narrator": speakers[line.speaker_id] = true
		for person: Dictionary in scene.participants: real_participants = real_participants and speakers.has(person.id)
	check(all_lines_known, "every archive line belongs to the actual main read history")
	check(exact_text, "archive keeps the actual authored text and attribution")
	check(real_participants, "same-scene people have genuinely read speech in that scene")
	for profile: Dictionary in data.profiles:
		if not profile.unlocked:
			check(profile.portrait.is_empty() and profile.scenes.is_empty() and profile.last_line.is_empty() and profile.companions.is_empty(), "locked character hides portrait, text, chapters and companions")

func browse_without_mutation() -> void:
	var before := state()
	await click(game.council.skirmish_tab)
	check(game.council.page_id == "skirmish" and game.council.start_button.is_visible_in_tree(), "free battle tab reveals actual setup")
	await click(game.council.home_tab)
	check(game.council.page_id == "home", "home tab returns without starting a battle")
	await click(game.council.character_stories_button)
	check(game.character_archive.visible, "physical home click opens character navigation")
	assert_archive_read_boundary()
	var archive: Control = game.character_archive
	for profile: Dictionary in archive.data.profiles:
		if not profile.unlocked: continue
		await click(archive.roster_buttons[profile.id])
		check(archive.selected_id == profile.id, "visible roster button selects its character")
		check(not archive.reader.text.is_empty(), "unlocked person opens actual read prose")
		# One physical selection is sufficient; later rows may intentionally scroll.
		break
	await escape()
	check(not archive.visible and game.council.visible, "Esc closes only the character navigation")
	check(game.council.character_stories_button.has_focus(), "archive returns keyboard focus to its actual entry")
	check(state() == before, "home tabs and archive browsing preserve files, campaign, battle and RNG")

func capture(label: String) -> void:
	if proof_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await settle()
	await RenderingServer.frame_post_draw
	var path := proof_dir.path_join(label + ".png")
	var picture: Image = root.get_texture().get_image()
	check(picture.save_png(path) == OK, "capture " + label)
	screenshots.append({"file": label + ".png", "width": picture.get_width(), "height": picture.get_height(), "sha256": FileAccess.get_sha256(path)})

func bounds(controls: Array, label: String) -> void:
	var viewport: Rect2 = root.get_visible_rect()
	for control: Control in controls:
		check(viewport.grow(1).encloses(control.get_global_rect()), label + " control inside viewport: " + control.get_class())

func native_sizes() -> void:
	if DisplayServer.get_name() == "headless": return
	var before := state()
	for size: Vector2i in [Vector2i(1920,1080), Vector2i(1008,700), Vector2i(1440,1000)]:
		DisplayServer.window_set_size(size)
		await settle()
		await settle()
		bounds([game.council.exit_button, game.council.muster_button, game.council.skirmish_tab, game.council.campaign_button, game.council.character_stories_button, game.council.home_library_button, game.council.home_editor_button, game.council.replay_button], "home")
		await capture("home-%dx%d" % [size.x,size.y])
		await click(game.council.skirmish_tab)
		bounds([game.council.start_button,game.council.deck_choice,game.council.opponent_choice], "skirmish")
		await capture("skirmish-%dx%d" % [size.x,size.y])
		await click(game.council.home_tab)
		await click(game.council.character_stories_button)
		game.character_archive.set_reading_size(130)
		await settle()
		bounds([game.character_archive.close_button,game.character_archive.heading,game.character_archive.scene_list,game.character_archive.reader,game.character_archive.latest_button], "archive")
		check(game.character_archive.reader.size.x >= 260 and game.character_archive.reader.size.y >= 150, "archive keeps a readable prose viewport at 130 percent")
		await capture("archive-130-%dx%d" % [size.x,size.y])
		await escape()
	check(state() == before, "native resizing and 130 percent reading leave saved data and RNG unchanged")

func run() -> void:
	root.gui_embed_subwindows = true
	root.size = Vector2i(1440,1000)
	directory = "user://v066-independent-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(directory)
	if not proof_dir.is_empty(): DirAccess.make_dir_recursive_absolute(proof_dir)
	await create_game("fresh")
	check(not game.council.campaign_summary.get("available",false) and not game.council.campaign_button.disabled, "new save offers an actionable first campaign")
	await browse_without_mutation()
	check(game.character_archive.data.unlocked_count == 0 and game.character_archive.selected_id.is_empty(), "new save exposes no character identity or scene")
	await capture("fresh-home")
	await destroy_game()
	await create_game("partial", "", 8)
	check(game.council.campaign_summary.get("available",false) and game.council.campaign_progress.value == 0, "saved opening shows real unfinished main progress")
	await browse_without_mutation()
	check(game.character_archive.data.unlocked_count > 0 and game.character_archive.data.unlocked_count < game.character_archive.data.profiles.size(), "only actually met opening characters unlock")
	await click(game.council.character_stories_button)
	check(not game.character_archive.reader.text.contains(game.home_campaign.story.current().text), "current unread paragraph is absent from the archive")
	await capture("partial-archive")
	await escape()
	await destroy_game()
	await create_game("completed", "v048-completed-main.json")
	check(game.council.campaign_progress.value == 18 and game.council.campaign_phase.text.contains("已抵达结局"), "completed main shows actual ending and eighteen chapters")
	await browse_without_mutation()
	await native_sizes()
	var main_hash := FileAccess.get_sha256(slot)
	await click(game.council.replay_button)
	check(game.replay_view.visible, "home chapter replay entry opens the actual branch selector")
	game.replay_view.chapters.select(16)
	game.replay_view.chapters.item_selected.emit(16)
	await settle()
	await click(game.replay_view.start_button)
	check(game.parked_main_campaign != null and game.campaign_session.store.path == Session.replay_path(slot), "replay opens a separate live session and save slot")
	check(FileAccess.get_sha256(slot) == main_hash, "starting a replay leaves the completed main file unchanged")
	game._open_council(false)
	await settle()
	check(game.council.branch_notice.visible and game.council.campaign_progress.value == 18, "home distinguishes active branch from completed main progress")
	var branch_state := state()
	await click(game.council.character_stories_button)
	check(game.character_archive.context.text.contains("主线"), "branch browsing labels the archive's main-history scope")
	assert_archive_read_boundary()
	await escape()
	check(state() == branch_state, "main memories leave the independent branch save and cursor unchanged")
	await click(game.council.campaign_button)
	check(game.parked_main_campaign == null and game.campaign_session.store.path == slot, "continue main returns from the branch to the correct session")
	check(FileAccess.get_sha256(slot) == main_hash, "returning to main does not rewrite the original completed slot")
	await destroy_game()
	await create_game("active", "v047-court-encounter.json")
	check(game.council.campaign_phase.text.contains("战斗进行中") and game.council.campaign_progress.value == 5, "active save preview shows its live battle and five completed chapters")
	await browse_without_mutation()
	var saved := Session.new(slot)
	check(saved.load_campaign().ok and saved.encounter != null, "active fixture remains loadable")
	var expected_battle: Dictionary = Snapshot.capture(saved.encounter)
	await click(game.council.campaign_button)
	check(game.campaign_session.encounter != null and Snapshot.capture(game.battle) == expected_battle, "continue main mounts the exact saved battle without RNG or clock advance")
	await destroy_game()
	if not proof_dir.is_empty():
		var report := FileAccess.open(proof_dir.path_join("integration-result.json"),FileAccess.WRITE)
		report.store_string(JSON.stringify({"checks":checks,"failures":failures,"renderer":DisplayServer.get_name(),"screenshots":screenshots},"\t"))
	print("INDEPENDENT HOME INTEGRATION: %d CHECKS | %d FAILURES" % [checks,failures])
	quit(0 if failures == 0 else 1)
