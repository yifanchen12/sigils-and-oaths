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
	create_timer(240).timeout.connect(func() -> void: push_error("PERSONAL CHAPTER UI timed out"); quit(2))

func check(ok: bool, label: String, detail: Variant = "") -> void:
	checks += 1
	results.append({"check":label, "passed":ok, "detail":detail})
	if not ok:
		failures += 1
		push_error("PERSONAL CHAPTER UI: " + label + " " + str(detail))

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

func protected_files() -> Dictionary:
	var value := {}
	for path: String in [slot,Session.replay_path(slot),slot+".deck",slot+".settings"]:
		for suffix: String in ["",".bak",".tmp"]:
			value[path+suffix]=FileAccess.get_sha256(path+suffix) if FileAccess.file_exists(path+suffix) else "missing"
	return value

func screenshot(label: String) -> void:
	if proof_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var path := proof_dir.path_join(label + ".png")
	var picture: Image = root.get_texture().get_image()
	check(picture.save_png(path) == OK, "saved native screenshot", label)
	captures.append({"file":label + ".png", "size":[picture.get_width(),picture.get_height()], "sha256":FileAccess.get_sha256(path)})


func make_game() -> void:
	game=MainScene.instantiate()
	game.deck_store=Store.new(slot+".deck")
	game.settings_store=Settings.new(slot+".settings")
	game.campaign_session=Session.new(slot)
	root.add_child(game)
	current_scene=game
	await settle()
	game.set_process(false)
	game.audio.stop_playback()

func remove_game() -> void:
	game.audio.stop_playback()
	game.queue_free()
	await settle()

func open_lorn(archive: bool=false) -> void:
	await click(game.council.character_stories_button if archive else game.council.lore_button)
	var view: Control=game.character_archive if archive else game.lore_book
	await click(view.roster_buttons.sword if archive else view.entry_buttons.sword)
	check(view.selected_id == "sword" and view.personal_section.is_visible_in_tree(), "Lorn profile shows the real personal chapter entry")

func sizes() -> void:
	for extent: Vector2i in [Vector2i(1008,672),Vector2i(1440,1000),Vector2i(1920,1080)]:
		if DisplayServer.get_name() == "headless": root.size=extent
		else: DisplayServer.window_set_size(extent)
		await settle()
		await settle()
		var viewport: Rect2=root.get_visible_rect()
		for control: Control in [game.lore_book.personal_button,game.lore_book.personal_status,game.lore_book.close_button]:
			check(viewport.grow(1).encloses(control.get_global_rect()), "personal profile entry fits native viewport",str(extent))
		await screenshot("lorn-profile-%dx%d" % [extent.x,extent.y])
	if DisplayServer.get_name() == "headless": root.size=Vector2i(1440,1000)
	else: DisplayServer.window_set_size(Vector2i(1440,1000))
	await settle()

func finish_reading() -> void:
	var captured_lorn := false
	# Session traverses long dialogue stretches; actual choices and final return
	# use rendered controls. Model route coverage is a separate test suite.
	for guard: int in range(1000):
		var page: Dictionary=game.personal_session.current()
		if page.type == "end":
			game._show_story()
			await settle()
			return
		if page.type == "dialogue":
			if not captured_lorn and page.get("speaker_id","") == "sword":
				game._show_story()
				await settle()
				check(game.story_view.illustration.visible and game.story_view.illustration.texture==Art.get_narrative_portrait("sword"),"Lorn's own dialogue uses his matching full portrait")
				await screenshot("lorn-dialogue")
				captured_lorn=true
			var next: Dictionary=game.personal_session.advance(game.personal_session.token())
			if not next.ok:
				check(false,"personal dialogue advances",next)
				return
		elif page.type == "choice":
			game._show_story()
			await settle()
			check(game.story_view.actions.get_child_count() > 1,"personal choice renders authored alternatives")
			var label := "lorn-choice-"+str(page.node)
			await screenshot(label)
			if DisplayServer.get_name() == "headless": root.size=Vector2i(1008,672)
			else: DisplayServer.window_set_size(Vector2i(1008,672))
			await settle()
			await settle()
			var viewport: Rect2=root.get_visible_rect()
			var body: RichTextLabel=game.story_view.text_body
			check(body.is_visible_in_tree() and viewport.grow(1).encloses(body.get_global_rect()),label+" minimum window retains the visible prompt viewport")
			check(body.get_content_height()<=body.size.y+1,label+" minimum window shows complete choice prompt")
			for option: Button in game.story_view.actions.get_children():
				check(option.is_visible_in_tree() and viewport.grow(1).encloses(option.get_global_rect()),label+" minimum window shows each complete choice button")
				check(not option.get_global_rect().grow(-1).intersects(body.get_global_rect().grow(-1)),label+" choice button does not overlap prompt")
			await screenshot(label+"-1008x672")
			if DisplayServer.get_name() == "headless": root.size=Vector2i(1440,1000)
			else: DisplayServer.window_set_size(Vector2i(1440,1000))
			await settle()
			await settle()
			await click(game.story_view.actions.get_child(0))
		else:
			check(false,"personal chapter remains dialogue/choice/end",page.type)
			return
	check(false,"personal chapter terminates within bounded authored content")

func run() -> void:
	root.gui_embed_subwindows=true
	root.size=Vector2i(1440,1000)
	var directory := "user://personal-ui-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(directory)
	if not proof_dir.is_empty(): DirAccess.make_dir_recursive_absolute(proof_dir)
	slot=directory.path_join("main.json")
	await make_game()
	await open_lorn()
	check(game.lore_book.personal_button.disabled and not game.lore_book.personal_status.text.is_empty(),"new profile explains persistent-ending lock")
	check(not FileAccess.file_exists(Session.personal_path(slot)),"browsing locked entry creates no personal file")
	await screenshot("lorn-locked")
	await remove_game()
	check(DirAccess.copy_absolute(fixture_root.path_join("v048-completed-main.json"),slot)==OK,"copy completed main to isolated test slot")
	await make_game()
	var primary: RefCounted=game.campaign_session
	var branch := Session.new(Session.replay_path(slot))
	check(branch.start_replay_from(primary,"chapter_17").ok,"create actual independent replay before personal entry")
	game._activate_replay_branch(primary,branch)
	await settle()
	check(game.campaign_mode == "replay","replay has explicit mode")
	var branch_token: Dictionary=branch.token()
	game._open_council(false)
	await settle()
	var protected: Dictionary=protected_files()
	var rng_before: int=game.session_rng.state
	await open_lorn()
	check(not game.lore_book.personal_button.disabled,"persisted main ending unlocks personal entry while replay is active")
	await sizes()
	await click(game.lore_book.personal_button)
	check(game.campaign_mode == "personal" and game.story_view.visible,"profile button starts actual personal story")
	if game.campaign_mode != "personal":
		print("PERSONAL CHAPTER UI: %d CHECKS | %d FAILURES" % [checks,failures]); quit(1); return
	check(game.campaign_session == primary and game.parked_main_campaign == null,"personal entry restores main session and keeps separate personal session")
	check(game.personal_session.store.path==Session.personal_path(slot) and game.personal_session.mode=="personal","personal saves use distinct model and path")
	check(game.story_view.heading.text.contains("人物篇") and not game.story_view.heading.text.begins_with("分支"),"personal heading is never labelled main replay")
	check(protected_files()==protected,"entering personal story preserves main and replay bytes")
	var own_before: Dictionary=game.personal_session.campaign.snapshot()
	game._advance_story(branch_token)
	check(game.personal_session.campaign.snapshot()==own_before,"stale replay callback cannot advance personal session")
	game._show_story()
	await settle()
	await screenshot("lorn-opening")
	for step: int in range(3):
		if game.personal_session.current().type == "dialogue": await key(KEY_SPACE)
	var paused: Dictionary=game.personal_session.campaign.snapshot()
	await key(KEY_ESCAPE)
	check(game.campaign_mode == "main" and game.council.visible and not game.story_view.visible,"Escape saves personal progress and returns to main home")
	check(not game.council.branch_notice.visible,"personal home return does not claim a replay is active")
	check(protected_files()==protected,"returning home does not save over main/replay")
	check(game.session_rng.state==rng_before,"personal entry and mid-chapter return preserve the current process battle RNG")
	await remove_game()
	await make_game()
	rng_before=game.session_rng.state
	await open_lorn(true)
	check(game.character_archive.personal_button.text.begins_with("继续人物篇"),"cold-start memory archive offers continue")
	await click(game.character_archive.personal_button)
	check(game.campaign_mode=="personal" and game.personal_session.campaign.snapshot()==paused,"cold-start resume retains exact personal cursor and decisions")
	var safe_path: String=game.personal_session.store.path
	var blocker: String=directory.path_join("blocked-parent")
	var file := FileAccess.open(blocker,FileAccess.WRITE)
	file.store_string("isolated test blocks directory creation"); file.close()
	game.personal_session.store.path=blocker.path_join("save.json")
	await key(KEY_ESCAPE)
	check(game.campaign_mode=="personal" and game.story_view.visible and not game.council.visible,"failed personal save keeps story open rather than silently losing progress")
	check(not game.story_view.status.text.is_empty(),"failed personal save presents a recoverable status")
	game.personal_session.store.path=safe_path
	game._save_campaign()
	check(not game.personal_session.unsaved,"retry restores personal save after transient failure")
	await finish_reading()
	check(game.personal_session.current().type=="end" and game.story_view.actions.get_child(0).text=="返回洛恩档案","ending offers profile return rather than next main chapter or replay")
	await screenshot("lorn-ending")
	await click(game.story_view.actions.get_child(0))
	check(game.character_archive.visible and game.character_archive.selected_id=="sword" and game.campaign_mode=="main","ending returns to originating Lorn memory profile")
	check(game.character_archive.personal_restart_button.visible,"completed chapter separately offers confirmed reread")
	var completed_hash := FileAccess.get_sha256(safe_path)
	await click(game.character_archive.personal_button)
	check(game.campaign_mode=="personal" and game.personal_session.current().type=="end","completed primary entry only rereads ending without reset")
	await click(game.story_view.actions.get_child(0))
	check(FileAccess.get_sha256(safe_path)==completed_hash,"ending review preserves completed personal decisions")
	await click(game.character_archive.personal_restart_button)
	check(game.personal_confirmation.visible,"reread requires concrete replacement confirmation")
	await key(KEY_ESCAPE,game.personal_confirmation)
	check(game.character_archive.visible and FileAccess.get_sha256(safe_path)==completed_hash,"cancel preserves personal completion and originating profile")
	await click(game.character_archive.personal_restart_button)
	await click(game.personal_confirmation.get_ok_button())
	check(game.campaign_mode=="personal" and game.personal_session.current().type=="dialogue","confirmed reread starts only the individual chapter")
	check(protected_files()==protected,"completion and confirmed reread preserve main/replay/settings/deck bytes")
	await key(KEY_ESCAPE)
	await click(game.council.campaign_button)
	check(game.campaign_mode=="main" and game.campaign_session.store.path==slot and game.campaign_session.current().type=="end","continue main after personal work still opens original final ending")
	check(game.session_rng.state==rng_before,"resumed personal browsing and choices preserve the new process battle RNG")
	game._open_council(false)
	await settle()
	await click(game.council.replay_button)
	await click(game.replay_view.continue_button)
	check(game.campaign_mode=="replay" and game.campaign_session.store.path==Session.replay_path(slot),"original chapter replay remains independently resumable after the personal chapter")
	check(protected_files()==protected,"resuming the preserved replay still leaves original slots unchanged")
	await remove_game()
	if not proof_dir.is_empty():
		var report := FileAccess.open(proof_dir.path_join("personal-ui-result.json"),FileAccess.WRITE)
		report.store_string(JSON.stringify({"checks":checks,"failures":failures,"renderer":DisplayServer.get_name(),"screenshots":captures,"results":results},"\t"))
	print("PERSONAL CHAPTER UI: %d CHECKS | %d FAILURES" % [checks,failures])
	quit(0 if failures==0 else 1)
