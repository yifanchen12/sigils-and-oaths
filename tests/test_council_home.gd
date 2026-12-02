extends SceneTree
## Real menu and session integration. No test fixtures are required by the PCK.
const MainScene = preload("res://scenes/main.tscn")
const Session = preload("res://scripts/campaign_session.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const Art = preload("res://scripts/art_library.gd")
var game: Control
var checks := 0
var failures := 0
var proof_dir := "user://council-home-proof"
var save_path := ""

func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--proof-dir="): proof_dir = argument.trim_prefix("--proof-dir=")
	call_deferred("run")
	create_timer(60).timeout.connect(func() -> void: push_error("Council home timed out"); quit(2))

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("COUNCIL HOME: " + label)

func settle() -> void:
	for i: int in range(5): await process_frame

func key(value: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = value; event.pressed = down
		root.push_input(event, true)
	await settle()

func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().has("--no-screenshots"): return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(proof_dir))
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(proof_dir.path_join(name + ".png")) == OK, "write real viewport " + name)

func run() -> void:
	root.size = Vector2i(1440, 1000)
	game = MainScene.instantiate()
	root.add_child(game)
	await settle()
	save_path = "user://council-test-%d.json" % Time.get_ticks_usec()
	game.campaign_session = Session.new(save_path)
	game._refresh_home_campaign()
	var council: Control = game.council
	check(council.page_id == "home" and council.home_page.is_visible_in_tree() and not council.skirmish_page.is_visible_in_tree(), "first launch prioritizes campaign home")
	check(council.campaign_button.text.contains("开始") and not council.campaign_button.disabled, "no save presents an actionable new campaign")
	check(not council.new_campaign_button.visible and council.replay_button.disabled, "fresh game hides duplicate new action and locks replay")
	check(council.hero_showcase.texture == Art.get_narrative_portrait(council.selected_hero), "home showcase uses full character illustration")
	council.set_campaign_summary({"available":true, "at_ending":true, "completed":18})
	check(council.campaign_button.text.contains("回看结局"), "completed main story labels its ending revisit action")
	game._refresh_home_campaign()
	var original: Dictionary = Snapshot.capture(game.battle)
	var rng: int = game.session_rng.state
	council.skirmish_tab.pressed.emit()
	await settle()
	check(council.start_button.is_visible_in_tree() and council.map_buttons.size() == 6, "free battle retains all six battlefields")
	check(council.deck_choice.item_count >= 23 and council.opponent_choice.item_count >= 24, "free battle retains both preset selectors")
	council.home_tab.pressed.emit()
	await settle()
	check(Snapshot.capture(game.battle) == original and game.session_rng.state == rng, "navigation changes neither live rules nor RNG")
	await shot("home-new")
	council.character_stories_button.pressed.emit()
	await settle()
	check(game.character_archive.visible and game._modal_open() and game._draw_presentation_blocked(), "character memory pauses battle and draw presentation")
	game._open_settings()
	await settle()
	check(game.options.visible and not game.character_archive.is_processing_input(), "settings own input above character memories")
	game.options.hide()
	await settle()
	check(game.character_archive.is_processing_input(), "closing settings restores memory input")
	await key(KEY_ESCAPE)
	check(not game.character_archive.visible and council.visible and council.page_id == "home", "Escape closes top memory view only")
	check(council.character_stories_button.has_focus(), "memory close restores its real home button")
	check(not FileAccess.file_exists(save_path), "browsing fresh menus does not create campaign saves")
	council.campaign_button.pressed.emit()
	await settle()
	check(game.story_view.visible and FileAccess.file_exists(save_path), "primary new action enters real authored story and saves")
	game._open_council(false)
	await settle()
	check(council.campaign_summary.available and council.campaign_heading.text.contains("河门来信"), "home names the actual main campaign chapter")
	check(council.campaign_button.text.contains("继续") and council.new_campaign_button.visible, "existing save prioritizes continue with separate replace action")
	var digest := FileAccess.get_sha256(save_path)
	var progress: Dictionary = game.campaign_session.campaign.snapshot()
	# Cold-start summary reads disk without mounting the live session.
	game.campaign_session = Session.new(save_path)
	game._refresh_home_campaign()
	check(game.campaign_session.campaign.story == null and game.home_campaign.story != null, "cold main-slot preview does not mount or mutate live campaign")
	check(game.home_campaign.snapshot() == progress and FileAccess.get_sha256(save_path) == digest, "preview matches disk without changing save bytes")
	await shot("home-continue")
	council.character_stories_button.pressed.emit()
	await settle()
	game.character_archive.close()
	check(FileAccess.get_sha256(save_path) == digest, "opening existing memories leaves save bytes unchanged")
	# The next failed slot read cannot retain the prior valid preview.
	game.campaign_session = Session.new(save_path + ".missing")
	game._refresh_home_campaign()
	check(game.home_campaign.story == null and not council.campaign_summary.get("available", false), "missing slot clears previous preview")
	var file := FileAccess.open(save_path + ".invalid", FileAccess.WRITE)
	file.store_string("invalid-json"); file.close()
	game.campaign_session = Session.new(save_path + ".invalid")
	game._refresh_home_campaign()
	check(game.home_campaign.story == null and council.campaign_button.disabled and council.campaign_heading.text.contains("不可读"), "invalid slot shows failure and cannot leak prior memories")
	game.campaign_session = Session.new(save_path)
	game._refresh_home_campaign()
	council.campaign_button.pressed.emit()
	await settle()
	check(game.story_view.visible and game.campaign_session.campaign.snapshot() == progress, "continue mounts exactly the previewed main slot")
	game._open_council(false)
	game._open_character_archive()
	game._start_training()
	await settle()
	check(not game.character_archive.visible and game.training != null, "training transition clears memory overlay")
	game._leave_training()
	game._open_character_archive()
	game._request_new_campaign()
	await settle()
	check(not game.character_archive.visible and game.campaign_confirmation.visible, "replace request clears overlay and still asks existing confirmation")
	game.campaign_confirmation.hide()
	check(FileAccess.get_sha256(save_path) == digest, "cancelled replacement preserves main save")
	game.queue_free()
	await settle()
	for suffix: String in ["", ".bak", ".tmp", ".invalid"]:
		if FileAccess.file_exists(save_path + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path + suffix))
	print("COUNCIL HOME CHECKS: %d | FAILURES: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
