extends "res://tests/test_home_lobby.gd"
## Additional real-user edges for the lobby redesign. Images still need human review.
var presentation_directory := ""

func create_profile(label: String, fixture: String = "", opening_lines: int = 0, reuse: bool = false) -> void:
	slot = presentation_directory.path_join(label + ".json")
	if not reuse:
		if not fixture.is_empty():
			check(DirAccess.copy_absolute(fixture_root.path_join(fixture),slot) == OK, "isolate presentation fixture",fixture)
		elif opening_lines > 0:
			var session := Session.new(slot)
			check(session.new_campaign().ok, "create real partial campaign")
			for line: int in range(opening_lines):
				if not session.advance(session.token()).ok:
					check(false,"advance actual partial campaign")
					break
	game = MainScene.instantiate()
	game.deck_store = Store.new(slot + ".deck")
	game.settings_store = Settings.new(slot + ".settings")
	game.campaign_session = Session.new(slot)
	root.add_child(game)
	current_scene = game
	await settle()
	game.audio.stop_playback()
	# Leave normal processing enabled: the menu itself must pause gameplay.
	check(game.council.visible and game.council.page_id == "home", "profile starts in the lobby",label)

func destroy_profile() -> void:
	game.audio.stop_playback()
	game.queue_free()
	await settle()
	game = null

func resize_to(value: Vector2i) -> void:
	if DisplayServer.get_name() == "headless": root.size = value
	else: DisplayServer.window_set_size(value)
	await settle()
	await settle()

func presentation_geometry(label: String) -> void:
	var viewport := root.get_visible_rect()
	var controls: Array = home_buttons().filter(func(control: Button) -> bool: return control.is_visible_in_tree())
	var problems: Array[String] = []
	for index: int in range(controls.size()):
		var control: Button = controls[index]
		var rect := control.get_global_rect()
		if not viewport.grow(1).encloses(rect): problems.append("outside: " + control.tooltip_text + control.text)
		for other: int in range(index+1,controls.size()):
			if rect.grow(-1).intersects(controls[other].get_global_rect().grow(-1)):
				problems.append("overlap: " + control.text + " / " + controls[other].text)
	check(problems.is_empty(),label + " visible action regions fit and remain separate",problems)
	var labels: Array[String] = []
	label_problems(game.council,viewport,labels)
	check(labels.is_empty(),label + " non-scrolling labels fit; scroll content keeps full line height",labels)
	check(viewport.grow(1).encloses(game.council.home_showcase.get_global_rect()),label + " full-portrait stage stays within view")
	check(game.council.home_showcase.is_visible_in_tree() and game.council.home_showcase.modulate.a > 0.98,label + " portrait remains visible after settling")

func status_views(label: String, fixture: String = "", opening_lines: int = 0) -> void:
	await create_profile(label,fixture,opening_lines)
	var before := stable_state()
	for resolution: Vector2i in [Vector2i(1008,672),Vector2i(2560,1080)]:
		await resize_to(resolution)
		var tag := "%s-%dx%d" % [label,resolution.x,resolution.y]
		presentation_geometry(tag)
		await screenshot(tag)
		await click(game.council.character_stories_button)
		check(game.character_archive.visible,tag + " actual character entry remains reachable")
		await key(KEY_ESCAPE)
		check(game.council.character_stories_button.has_focus(),tag + " Escape returns focus to the visible entry")
	check(stable_state() == before,label + " browsing and resize leave files, live battle, campaign and RNG unchanged")
	if label == "fresh":
		check(not FileAccess.file_exists(slot) and not game.council.campaign_button.disabled and game.council.replay_button.disabled,"fresh lobby offers start without inventing progress")
	elif label == "partial":
		check(game.council.campaign_summary.get("available",false) and game.council.campaign_progress.value == 0,"partial story remains continuable without completed chapters")
	elif label == "ending":
		check(game.council.campaign_button.text.contains("结局") and game.council.campaign_progress.value == 18,"completed main still offers ending revisit")
	else:
		check(game.council.campaign_phase.text.contains("战斗进行中"),"saved encounter is distinguished from a new campaign")
	await destroy_profile()

func focus_name(control: Control) -> String:
	if control == null: return "none"
	if control is Button: return control.text if not control.text.is_empty() else control.tooltip_text
	return control.get_class()

func tab(reverse: bool = false) -> void:
	for pressed: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode = KEY_TAB
		event.physical_keycode = KEY_TAB
		event.shift_pressed = reverse
		event.pressed = pressed
		root.push_input(event,true)
	await process_frame
	await process_frame

func keyboard_loop() -> void:
	var before := stable_state()
	var first: Control = root.gui_get_focus_owner()
	check(first == game.council.campaign_button,"fresh page initially focuses its primary campaign action")
	var required: Array = home_buttons().filter(func(button: Button) -> bool: return button.is_visible_in_tree() and not button.disabled and button.focus_mode == Control.FOCUS_ALL)
	var sequence: Array[Control] = []
	var labels: Array[String] = []
	var wrapped := false
	for step: int in range(required.size()+12):
		var owner: Control = root.gui_get_focus_owner()
		if step > 0 and owner == first:
			wrapped = true
			break
		if owner == null or not owner.is_visible_in_tree():
			check(false,"Tab never loses focus or enters a hidden page")
			break
		sequence.append(owner)
		labels.append(focus_name(owner))
		await tab()
	var missed: Array[String] = []
	for control: Control in required:
		if not sequence.has(control): missed.append(focus_name(control))
	check(wrapped and missed.is_empty(),"real Tab loop reaches every enabled lobby action and returns to start",{"sequence":labels,"missed":missed})
	if wrapped:
		var reversible := true
		for step: int in range(sequence.size()):
			await tab(true)
			reversible = reversible and root.gui_get_focus_owner() == sequence[sequence.size()-1-step]
		check(reversible,"Shift+Tab reverses the same visible focus loop")
	check(stable_state() == before,"keyboard navigation alone does not advance story, spend time or alter saves")

func hero_views() -> void:
	var before := stable_state()
	for resolution: Vector2i in [Vector2i(1008,672),Vector2i(2560,1080)]:
		await resize_to(resolution)
		for index: int in range(game.council.home_hero_buttons.size()):
			await click(game.council.home_hero_buttons[index])
			# Let normal presentation finish; do not disable motion to hide broken fades.
			for frame: int in range(24): await process_frame
			var hero: Dictionary = game.battle.HEROES.heroes[index]
			var tag := "%s-%dx%d" % [hero.id,resolution.x,resolution.y]
			check(game.council.selected_hero == hero.id and game.council.home_showcase.texture == Art.get_narrative_portrait(hero.id),tag + " displayed identity and texture match")
			presentation_geometry(tag)
			await screenshot(tag)
	check(stable_state() == before,"wide-pose hero selection does not rewrite campaign, active battle or RNG")

func state_except_preferences() -> Dictionary:
	var value := stable_state()
	for path: String in value.files.keys():
		if path.begins_with(slot + ".settings"): value.files.erase(path)
	return value

func send_click_now(control: Control) -> void:
	var target: Viewport = control.get_viewport()
	var point: Vector2 = control.get_global_rect().get_center()
	if target is Window and target != root and target.is_embedded():
		point += Vector2(target.position)
		target = root
	for pressed: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.position=point; event.global_position=point
		event.button_index=MOUSE_BUTTON_LEFT
		event.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed=pressed
		target.push_input(event,true)

func apply_motion(value: bool) -> void:
	await key(KEY_F10)
	check(game.options.visible,"F10 opens actual preferences above lobby")
	if game.options.motion.button_pressed != value: await click(game.options.motion)
	await click(game.options.get_ok_button())
	check(game.settings.values.reduce_motion == value and game.council.reduced_motion == value,"saved motion preference reaches the visible lobby",value)

func motion_preferences() -> void:
	await resize_to(Vector2i(1440,1000))
	var before := state_except_preferences()
	await apply_motion(false)
	send_click_now(game.council.home_hero_buttons[0])
	await settle()
	# Interrupt a new selection immediately with the actual modal settings route.
	send_click_now(game.council.home_hero_buttons[1])
	var transition_was_running: bool = game.council.hero_fade != null and game.council.hero_fade.is_running()
	for pressed: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode=KEY_F10; event.pressed=pressed
		root.push_input(event,true)
	await process_frame
	check(game.options.visible,"settings can be opened while a portrait is switching")
	if not game.options.motion.button_pressed: send_click_now(game.options.motion)
	send_click_now(game.options.get_ok_button())
	if transition_was_running:
		check(not game.council.hero_fade.is_running() and game.council.home_showcase.modulate.a > 0.98 and game.council.hero_showcase.modulate.a > 0.98,"saving reduced motion cancels the in-flight fade and restores both portraits immediately")
	await settle()
	check(game.settings.values.reduce_motion and game.council.reduced_motion,"turning off movement during selection applies immediately")
	check(game.council.home_showcase.modulate.a > 0.98 and game.council.home_showcase.texture == Art.get_narrative_portrait("pyromancer"),"interrupting transition leaves the selected character fully visible")
	await screenshot("motion-reduced")
	await key(KEY_F10)
	await click(game.options.motion)
	await click(game.options.get_cancel_button())
	check(game.settings.values.reduce_motion and game.council.reduced_motion,"cancelled motion change leaves the saved reduced setting active")
	await click(game.council.home_hero_buttons[2])
	await click(game.council.character_stories_button)
	check(game.character_archive.visible,"reduced animation does not disable the actual character entry")
	await key(KEY_ESCAPE)
	check(state_except_preferences() == before,"preference changes touch no campaign, deck, live battle or RNG")
	var saved_preferences: Dictionary = game.settings.values.duplicate(true)
	await destroy_profile()
	await create_profile("inputs","",0,true)
	check(game.settings.values == saved_preferences and game.council.reduced_motion,"cold scene reload applies saved lobby motion preference")
	await apply_motion(false)
	check(not game.council.reduced_motion,"normal presentation can be re-enabled through settings")

func long_minimum() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign.json"))
	var source: Dictionary = index.scenarios.c14_upstream_channel
	var chapter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/narrative/chapters/chapter_14.json"))
	var previous: Dictionary = game.council.campaign_summary.duplicate(true)
	var before := stable_state()
	game.council.set_campaign_summary({"available":true,"completed":13,"chapter":chapter.title,
		"phase":"战斗进行中  ·  标准难度  ·  已完成 13/18 章","detail":str(source.title)+"\n"+str(source.objective),
		"background":chapter.nodes.gate_brief.background,"notice":"有尚未保存的进度，请先处理保存提示。",
		"branch":"你正在独立分支中；选择「继续主线」返回主线。可在「章节重走」继续分支。"})
	await resize_to(Vector2i(1008,672))
	presentation_geometry("long-minimum")
	await screenshot("long-minimum")
	var primary: Rect2 = game.council.campaign_button.get_global_rect()
	game.council.campaign_scroll.grab_focus()
	await key(KEY_END)
	check(game.council.campaign_scroll.get_global_rect().grow(1).encloses(game.council.branch_notice.get_global_rect()),"minimum window can reach the final notice with keyboard")
	check(primary == game.council.campaign_button.get_global_rect(),"minimum-window primary action stays available while reading long objective")
	await screenshot("long-minimum-scrolled")
	game.council.set_campaign_summary(previous)
	game.council.campaign_scroll.scroll_vertical=0
	await settle()
	check(stable_state() == before,"long text presentation changes no runtime progression")

func preparation_round_trip() -> void:
	await resize_to(Vector2i(1008,672))
	await click(game.council.skirmish_tab)
	await click(game.council.start_button)
	check(game.opening_view.visible and game.battle.opening_pending(),"free battle enters real opening preparation")
	var target := -1
	for index: int in range(game.opening_view.cards.size()):
		if game.opening_view.cards[index].exchangeable:
			target=index
			break
	check(target >= 0,"actual opening contains a selectable card")
	if target >= 0: await click(game.opening_view.card_buttons[target])
	var selected: Array = game.opening_view.selected_uids.duplicate()
	var original: Dictionary = Snapshot.capture(game.battle)
	await click(game.opening_view.back_button)
	check(game.council.visible and game.council.resume_button.is_visible_in_tree(),"preparation back shows an actionable lobby resume")
	await click(game.council.home_tab)
	await screenshot("preparation-return-lobby")
	await click(game.council.resume_button)
	for frame: int in range(30): await process_frame
	check(game.opening_view.visible and game.battle.opening_pending() and game.opening_view.selected_uids == selected,"lobby resume restores pending preparation and selected cards")
	check(is_equal_approx(game.battle.time_remaining,90.0) and Snapshot.capture(game.battle) == original,"preparation round trip neither confirms nor redraws cards nor consumes the 90-second turn")
	await screenshot("preparation-restored")

func run() -> void:
	root.gui_embed_subwindows=true
	root.size=Vector2i(1440,1000)
	presentation_directory="user://home-presentation-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(presentation_directory)
	if not proof_dir.is_empty(): DirAccess.make_dir_recursive_absolute(proof_dir)
	await status_views("fresh")
	await status_views("partial","",8)
	await status_views("ending","v048-completed-main.json")
	await status_views("active","v047-court-encounter.json")
	await create_profile("inputs")
	await resize_to(Vector2i(1008,672))
	await keyboard_loop()
	await hero_views()
	await motion_preferences()
	await long_minimum()
	await preparation_round_trip()
	if not proof_dir.is_empty():
		var report := FileAccess.open(proof_dir.path_join("presentation-result.json"),FileAccess.WRITE)
		report.store_string(JSON.stringify({"checks":checks,"failures":failures,"display":DisplayServer.get_name(),"screenshots":captures,"results":results,
			"scope":"Real minimum-window and ultrawide inputs, status and hero visibility, focus traversal, preferences and opening-preparation return. Frame captures still require visual review; this is not an art-quality score."},"\t"))
	await destroy_profile()
	print("HOME PRESENTATION: %d CHECKS | %d FAILURES | DISPLAY: %s" % [checks,failures,DisplayServer.get_name()])
	quit(0 if failures == 0 else 1)
