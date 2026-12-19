extends SceneTree
## Both profile surfaces and their native controls, with the other chapter in progress.
const Main = preload("res://scenes/main.tscn")
const Session = preload("res://scripts/campaign_session.gd")
const Art = preload("res://scripts/art_library.gd")
const MIRI := "personal_miri_01"
const NORMAL := Vector2i(1440, 1000)
const SMALL := Vector2i(1008, 672)
const WIDE := Vector2i(1920, 1080)
var fixture := "res://tests/fixtures/v048-completed-main.json"
var proof := ""
var game: Control
var slot := ""
var checks := 0
var failures := 0
var frames: Array[Dictionary] = []

func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--proof-dir="): proof = arg.trim_prefix("--proof-dir=")
		if arg.begins_with("--completed-save="): fixture = arg.trim_prefix("--completed-save=")
	create_timer(240).timeout.connect(func() -> void: push_error("Personal archive timeout"); quit(2))
	call_deferred("run")

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error("PERSONAL ARCHIVE: " + label)
	return ok

func settle() -> void:
	for frame: int in range(8): await process_frame

func resize(extent: Vector2i) -> void:
	if DisplayServer.get_name() == "headless": root.size = extent
	else: DisplayServer.window_set_size(extent)
	await settle()
	await settle()

func capture(label: String) -> void:
	if proof.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var path := proof.path_join(label + ".png")
	var picture := root.get_texture().get_image()
	check(picture.save_png(path) == OK, "native frame " + label)
	frames.append({"file": label + ".png", "size": [picture.get_width(), picture.get_height()], "sha256": FileAccess.get_sha256(path)})

func click(button: Button) -> void:
	if not check(button.is_visible_in_tree() and not button.disabled, "clickable " + button.text): return
	var viewport := button.get_viewport()
	var point := button.get_global_rect().get_center()
	if viewport is Window and viewport != root and viewport.is_embedded():
		point += Vector2(viewport.position)
		viewport = root
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	viewport.push_input(motion, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.pressed = down
		viewport.push_input(event, true)
	await settle()

func open_game() -> void:
	game = Main.instantiate()
	game.campaign_session = Session.new(slot)
	game.deck_store = preload("res://scripts/deck_store.gd").new(slot + ".deck")
	game.settings_store = preload("res://scripts/settings_store.gd").new(slot + ".settings")
	root.add_child(game)
	current_scene = game
	await settle()
	game.set_process(false)
	game.audio.stop_playback()

func close_game() -> void:
	game.queue_free()
	await settle()

func profile_layout(view: Control) -> void:
	for control: Control in [view.shortcut_buttons.sword, view.shortcut_buttons.healer, view.close_button,
			view.personal_button, view.personal_status]:
		check(control.is_visible_in_tree() and root.get_visible_rect().grow(1).encloses(control.get_global_rect()), "profile action fits viewport")
	check(not view.shortcut_buttons.healer.get_global_rect().intersects(view.close_button.get_global_rect()), "header controls do not overlap")

func finish_miri() -> void:
	var portrait_seen := false
	var wake_seen := false
	var decisions := 0
	var story: Control = game.story_view
	var session: RefCounted = game.personal_session
	for guard: int in range(400):
		var page: Dictionary = session.current()
		if page.type == "dialogue":
			if not portrait_seen and page.speaker_id == "healer":
				game._show_story()
				await settle()
				check(story.illustration.visible and story.illustration.texture == Art.get_narrative_portrait("healer"), "Miri has her own portrait")
				await capture("miri-dialogue")
				portrait_seen = true
			if not wake_seen and page.get("line_id", "") == "pm01.boat.12":
				game._show_story()
				await settle()
				check(story.tide.visible and story.tide.texture != null and story.tide.material.get_shader_parameter("wake"), "Miri boat wake appears with the reveal")
				await resize(WIDE)
				await capture("miri-tide")
				story.set_reduced_motion(true)
				check(story.tide.material.get_shader_parameter("still"), "reduced motion freezes the harbor")
				story.set_reduced_motion(false)
				wake_seen = true
			if page.get("line_id", "") == "pm01.boat.13":
				game._show_story()
				await settle()
				await capture("miri-lantern")
				await resize(NORMAL)
			if not check(session.advance(session.token()).ok, "advance Miri dialogue"): return
		elif page.type == "choice":
			game._show_story()
			await settle()
			check(story.speaker.text == "米芮的抉择" and story.actions.get_child_count() == 2, "Miri chooses at both forks")
			await capture("miri-choice-" + page.node)
			await resize(SMALL)
			var body: RichTextLabel = story.text_body
			check(body.get_content_height() <= body.size.y + 1, "choice prompt fits without scroll")
			for option: Button in story.actions.get_children():
				check(root.get_visible_rect().grow(1).encloses(option.get_global_rect()), "entire option visible")
				check(not option.get_global_rect().grow(-1).intersects(body.get_global_rect()), "option clear of prompt")
			await capture("miri-choice-" + page.node + "-1008x672")
			await click(story.actions.get_child(0))
			await resize(NORMAL)
			decisions += 1
		elif page.type == "end":
			game._show_story()
			await settle()
			check(choices_complete(session) and decisions == 2 and portrait_seen and wake_seen, "both rendered choices and illustrated scenes reached")
			check(story.actions.get_child(0).text == "返回米芮档案", "Miri ending returns to the correct profile")
			await capture("miri-ending")
			return
		else: break
	check(false, "Miri route terminated")

func choices_complete(session: RefCounted) -> bool:
	return session.campaign.story.state.decisions == {"sound": "drum", "tide": "boat"}

func run() -> void:
	root.gui_embed_subwindows = true
	await resize(NORMAL)
	var directory := "user://personal-archive-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	if not proof.is_empty(): DirAccess.make_dir_recursive_absolute(proof)
	slot = directory.path_join("main.json")
	await open_game()
	await click(game.council.character_stories_button)
	check(not game.character_archive.personal_shortcuts.visible, "memories reveal no unmet companions")
	await click(game.character_archive.close_button)
	await click(game.council.lore_button)
	await click(game.lore_book.shortcut_buttons.healer)
	check(game.lore_book.personal_button.disabled and not FileAccess.file_exists(Session.personal_path(slot, MIRI)), "browsing locked Miri creates no save")
	await close_game()
	if not check(DirAccess.copy_absolute(fixture, slot) == OK, "use a copied campaign ending"): quit(1); return
	var main_hash := FileAccess.get_sha256(slot)
	await open_game()
	var book: Control = game.lore_book
	await click(game.council.lore_button)
	await click(book.shortcut_buttons.sword)
	check(book.personal_button.text.contains("屋檐下的球门"), "Lorn has his own story")
	await click(book.personal_button)
	if not check(game.campaign_mode == "personal" and game.personal_session.personal_id == Session.PersonalCampaign.ID, "start Lorn from codex"): quit(1); return
	await click(game.story_view.actions.get_child(0))
	await click(game.story_view.menu_button)
	var lorn_hash := FileAccess.get_sha256(Session.personal_path(slot))
	await click(game.council.lore_button)
	await click(book.shortcut_buttons.healer)
	check(book.personal_button.text == "人物篇 · 一只船的空位" and book.shortcut_buttons.sword.text.contains("续读"), "Miri starts fresh with Lorn in progress")
	for extent: Vector2i in [NORMAL, WIDE, SMALL]:
		await resize(extent)
		profile_layout(book)
		await capture("miri-profile-%dx%d" % [extent.x, extent.y])
	await click(book.personal_button)
	if not check(game.campaign_mode == "personal" and game.personal_session.personal_id == MIRI, "start Miri at minimum size"): quit(1); return
	await click(game.story_view.actions.get_child(0))
	var paused: Dictionary = game.personal_session.campaign.snapshot()
	await click(game.story_view.menu_button)
	await close_game()
	await open_game()
	var archive: Control = game.character_archive
	await click(game.council.character_stories_button)
	await click(archive.shortcut_buttons.healer)
	profile_layout(archive)
	check(archive.personal_button.text == "继续人物篇 · 一只船的空位", "second profile surface reflects paused state")
	await click(archive.roster_buttons.warden)
	check(not archive.personal_section.visible, "unrelated companion never inherits chapter actions")
	await click(archive.roster_buttons.healer)
	await click(archive.personal_button)
	if not check(game.campaign_mode == "personal" and game.personal_session.campaign.snapshot() == paused, "resume exact cursor after reconstructing scene"): quit(1); return
	await resize(NORMAL)
	await finish_miri()
	await click(game.story_view.actions.get_child(0))
	check(archive.visible and archive.selected_id == "healer" and archive.personal_button.has_focus(), "return to Miri's memory and focus")
	check(archive.personal_restart_button.visible and archive.shortcut_buttons.healer.text.contains("已读"), "completed Miri has a separate reread action")
	await capture("miri-complete")
	await click(archive.close_button)
	book = game.lore_book
	await click(game.council.lore_button)
	await click(book.shortcut_buttons.healer)
	await click(book.personal_button)
	check(game.personal_session.current().type == "end" and choices_complete(game.personal_session), "review preserves completed choices")
	await click(game.story_view.actions.get_child(0))
	check(book.visible and book.selected_id == "healer" and book.personal_button.has_focus(), "ending restores codex as origin")
	await click(book.personal_restart_button)
	check(game.personal_confirmation.title.contains("米芮") and game.personal_confirmation.dialog_text.contains("一只船的空位"), "confirmation identifies exactly the replaced story")
	await click(game.personal_confirmation.get_cancel_button())
	check(book.visible and book.personal_entry.completed, "cancelling keeps the end available")
	await click(book.personal_restart_button)
	await click(game.personal_confirmation.get_ok_button())
	check(game.campaign_mode == "personal" and game.personal_session.personal_id == MIRI and game.personal_session.campaign.story.state.decisions.is_empty(), "confirmed reread starts Miri over")
	check(main_hash == FileAccess.get_sha256(slot) and lorn_hash == FileAccess.get_sha256(Session.personal_path(slot)), "Miri leaves Lorn and campaign bytes untouched")
	await close_game()
	if not proof.is_empty():
		var output := FileAccess.open(proof.path_join("personal-archive.json"), FileAccess.WRITE)
		output.store_string(JSON.stringify({"checks": checks, "failures": failures, "frames": frames, "fixture_sha256": main_hash}, "\t") + "\n")
	print("PERSONAL ARCHIVE: %d CHECKS | %d FAILURES" % [checks, failures])
	quit(0 if failures == 0 else 1)
