extends "res://tests/test_campaign_requisition_ui.gd"

const Snapshot = preload("res://scripts/battle_snapshot.gd")
const Orders = preload("res://scripts/field_orders.gd")
const Field = preload("res://scripts/campaign_field_view.gd")
const CHANNEL := "res://tests/fixtures/v057-channel-result.json"
const SLOT := "user://field-window-acceptance.json"

func press_key(code: Key) -> void:
	for state: bool in [true,false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.pressed = state
		root.push_input(ev,true)
	await settle()

func proof(label: String) -> void:
	if DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().has("--field-proof"): return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("user://field-" + label + ".png") == OK, "write isolated field proof")

func check_panel(panel: Field) -> void:
	var area := root.get_visible_rect().grow(1)
	var rail := panel.sidebar.get_global_rect().grow(1)
	for item: Control in [panel.board, panel.sidebar, panel.leaders, panel.opening_button, panel.previous_button, panel.reach_button, panel.deploy_button]:
		if item.is_visible_in_tree(): check(area.encloses(item.get_global_rect()), "field controls fit: " + item.name)
	for item: Control in [panel.reason, panel.advice, panel.progress, panel.deadline, panel.scroll] + panel.tabs + panel.points.get_children():
		if item.is_visible_in_tree(): check(rail.encloses(item.get_global_rect()), "pinned task and buttons fit: " + item.name)
	check(panel.scroll.size.y >= 64, "active tab leaves room for text below the pinned orders")

func run() -> void:
	DisplayServer.window_set_size(Vector2i(1008,672))
	var setup = Settings.new("user://field-window-settings.cfg")
	check(setup.save_preferences({"reading_size":130,"music":0,"effects":0}).ok,"large-text QA profile")
	check(DirAccess.copy_absolute(CHANNEL,SLOT) == OK,"copy previous published terminal save into an isolated slot")
	game = MainScene.instantiate()
	game.settings_store = setup
	game.campaign_session = Session.new(SLOT)
	root.add_child(game)
	current_scene = game
	await settle()
	var resume: Button = game.council.campaign_button
	if not resume.is_visible_in_tree() or resume.disabled:
		check(false, "campaign button available")
		quit(1); return
	await click(resume.get_global_rect().get_center())
	var view: Control = game.story_view
	if not view.field_button.is_visible_in_tree() or not view.text_body.text.contains("期限"):
		check(false,"the normal continue button opens the authentic failed briefing")
		quit(1); return
	await click(view.field_button.get_global_rect().get_center())
	var panel: Field = view.field_view
	var zone: Rect2 = root.get_visible_rect().grow(1)
	check(panel.visible and not view.content_margin.visible and panel.previous, "review takes focus from the briefing")
	check(panel.reason.text.contains("期限") and panel.record.text.contains("疲劳伤害") and panel.subtitle.text.contains("22 个完整轮次"),"saved outcome, turn and public log are readable")
	check_panel(panel)
	var old_state := Snapshot.capture(panel.board.battle)
	check(panel.progress.text.contains("连续 0/2") and panel.deadline.text == "剩 0 轮" and panel.record.is_visible_in_tree(), "actual streak and terminal log open by default")
	check(panel.advice.text.contains("F6、K9") and panel.points.get_child_count() == 2 and panel.points.get_child(1).text.contains("敌方"), "review identifies both missed points and the enemy occupation")
	await proof("review")
	var seal: String = FileAccess.get_sha256(SLOT)
	await click(panel.tabs[Field.Page.RULES].get_global_rect().get_center())
	check(panel.objective.is_visible_in_tree() and panel.objective.text.contains("连续守住 2 次") and not panel.objective.text.contains(panel.advice.text), "full objective rules do not repeat the pinned advice")
	var badge: Button = panel.points.get_child(-1)
	await click(badge.get_global_rect().get_center())
	check(panel.detail.is_visible_in_tree() and panel.detail.text.contains("K9") and panel.board.has_focus(),"clicking the second objective switches from rules to the correct cell")
	await click(panel.tabs[Field.Page.RECORD].get_global_rect().get_center())
	check(panel.record.is_visible_in_tree() and not panel.detail.is_visible_in_tree(), "return to the battle log without losing the selected target")
	await click(badge.get_global_rect().get_center())
	var from: Vector2i = panel.selected_cell
	await press_key(KEY_LEFT)
	check(panel.selected_cell == from+Vector2i.LEFT, "the keyboard can inspect an adjacent tile")
	await click(panel.board.global_position+panel.board.cell_center(panel.selected_cell),MOUSE_BUTTON_WHEEL_UP)
	check(panel.board.zoom > 1.0 and game.campaign_session.encounter == null, "zoom does not start the encounter")
	await click(panel.opening_button.get_global_rect().get_center())
	check(not panel.previous and panel.deploy_button.is_visible_in_tree() and panel.record_heading.text.contains("起手"),"switching shows the actual opening hand and deployment")
	check_panel(panel)
	check(panel.board.battle.opening_pending() and panel.record.is_visible_in_tree() and panel.deadline.text == "剩 22 轮" and not panel.reason.visible, "fresh opening restores the full deadline and pre-mulligan hand")
	await proof("opening")
	await press_key(KEY_V)
	check(panel.reach_button.button_pressed and panel.board.enemy_reach_visible and not panel.board.enemy_reach.is_empty(), "the independent briefing's V key draws the active army before deployment")
	var attacker: Dictionary = panel.board.battle.commander(1)
	await click(panel.board.global_position + panel.board.cell_center(attacker.pos))
	check(panel.detail.text.contains("只看" + str(attacker.name)) and panel.detail.text.contains("双齿"), "map inspection identifies the focused enemy and uses shape as well as colour")
	check(zone.encloses(panel.reach_button.get_global_rect()) and zone.encloses(panel.deploy_button.get_global_rect()),"range controls and deploy still fit the minimum-size briefing")
	check(FileAccess.get_sha256(SLOT) == seal and panel.board.battle.time_remaining == 90.0, "reading both maps does not write the save or start the clock")
	await press_key(KEY_ESCAPE)
	check(not panel.visible and view.visible and view.field_button.has_focus(),"Escape returns to the briefing and restores focus")
	view.difficulty_choice.select(1)
	view.difficulty_choice.item_selected.emit(1)
	await settle()
	check(game.campaign_session.campaign.difficulty == "story" and not game.campaign_session.unsaved, "new difficulty saved via the briefing")
	seal = FileAccess.get_sha256(SLOT)
	await click(view.field_button.get_global_rect().get_center())
	check(panel.previous and panel.subtitle.text.contains("标准") and panel.points.get_child(1).text.contains("K9") and Snapshot.capture(panel.board.battle) == old_state, "changing difficulty preserves the previous standard battlefield and tasks")
	await click(panel.opening_button.get_global_rect().get_center())
	var first: Dictionary = Snapshot.capture(panel.board.battle)
	check(panel.subtitle.text.contains("剧情") and panel.deadline.text == "剩 25 轮" and panel.progress.text.contains("0/1") and panel.points.get_child(1).text.contains("M9"), "story mode updates the new target, deadline and required checks")
	check(panel.record_heading.text.contains("3 法力") and panel.objective.text.contains("M9") and not panel.advice.text.contains("K9"), "story opening has its own rules, cards and starting mana")
	await proof("story")
	await click(panel.previous_button.get_global_rect().get_center())
	check(panel.previous and panel.board.enemy_reach.is_empty() and Snapshot.capture(panel.board.battle) == old_state, "switching back still restores the original review without a live range overlay")
	await click(panel.opening_button.get_global_rect().get_center())
	check(panel.board.battle.opening_pending() and Snapshot.capture(panel.board.battle) == first and FileAccess.get_sha256(SLOT) == seal, "repeated inspection preserves the pending hand, RNG and campaign save")
	game.set_process(false)
	await click(panel.deploy_button.get_global_rect().get_center())
	check(game.has_started and not view.visible and Snapshot.capture(game.battle) == first, "deploy starts the previewed battle through the standard button")
	if not game.opening_view.visible:
		check(false, "retry needs an opening confirmation")
		quit(1); return
	await click(game.opening_view.confirm_button.get_global_rect().get_center())
	if game.skip_deal_button.visible: await click(game.skip_deal_button.get_global_rect().get_center())
	check(not game.battle.opening_pending() and not game.opening_reveal_active and game.battle.time_remaining == 90.0, "retry hand confirmed and full turn available")
	check(game.reach_button.button_pressed and game.board.enemy_reach_visible and game.map_legend.is_visible_in_tree(), "battle inherits the briefing overlay and its visible key")
	await press_key(KEY_TAB)
	check(game.map_legend.is_visible_in_tree() and zone.encloses(game.reach_button.get_global_rect()), "both battlefield layouts expose the toggle and legend")
	await press_key(KEY_V)
	check(not game.board.enemy_reach_visible and game.board.enemy_reach.is_empty(), "live shortcut releases the projection")
	game.audio.stop_playback()
	await check_other_fields()
	await create_timer(0.15,true,false,true).timeout
	game.queue_free()
	await process_frame
	print("CAMPAIGN FIELD NATIVE ",checks," CHECKS | ",failures," FAILURES")
	quit(0 if failures == 0 else 1)

func check_other_fields() -> void:
	# Also exercise a logical 1008×672 canvas, independently of display scaling.
	game.hide()
	root.content_scale_size = Vector2i(1008,672)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var panel := Field.new()
	panel.theme = game.theme
	root.add_child(panel)
	panel.set_reading_size(130)
	var scenarios: Dictionary = Campaign.new().index.scenarios
	var relay: Dictionary = scenarios.c17_runner
	var battle: Battle = Session.create_encounter(relay, "", {}, "standard", true).battle
	check(battle.confirm_opening(0, []).ok and battle.confirm_opening(1, []).ok, "relay hand confirmed")
	# Reach E4 with a real opening troop, leave it, then let the second station expire.
	var start := Vector2i(4, 10)
	var stop := Vector2i(4, 8)
	for card: Dictionary in battle.players[0].hand:
		if card.card_id == "sword":
			check(battle.apply_action({"type":"play","card_uid":card.uid,"target":start}).ok, "deploy at E2")
			break
	var guard := battle.unit_at(start)
	if guard.is_empty():
		check(false, "relay opening produced a guard")
		panel.queue_free()
		return
	check(battle.end_turn().ok and battle.end_turn().ok and battle.apply_action({"type":"move","unit_id":guard.id,"target":stop}).ok, "legal movement to E4")
	check(battle.end_turn().ok and battle.end_turn().ok and battle.apply_action({"type":"move","unit_id":guard.id,"target":start}).ok, "leave E4 after the first credit")
	for turn: int in range(2 * battle.objective.round_limit):
		if battle.winner != -1: break
		battle.end_turn()
	check(battle.winner == 1 and battle.objective.streak == 1 and battle.unit_at(stop).is_empty(), "relay history has one vacated station")
	panel.open(battle, relay, "standard", true, 1, true)
	await settle()
	check(root.get_visible_rect().size.is_equal_approx(Vector2(1008,672)), "minimum logical canvas")
	check_panel(panel)
	check(panel.progress.text.contains("1/3") and panel.advice.text.contains("I6") and panel.selected_cell == Vector2i(8,6), "relay loss focuses on the missed station")
	check(panel.points.get_child(0).text.contains("已接应") and panel.points.get_child(2).text.contains("后续"), "occupied now, reached earlier and not yet reached stay distinct")
	await proof("relay")
	await click(panel.points.get_child(0).get_global_rect().get_center())
	check(panel.detail.text.contains("E4") and panel.points.get_child(0).button_pressed, "completed station can still be inspected")
	panel.open(Session.create_encounter(relay, "", {}, "standard", true).battle, relay, "standard", false, 1, true)
	await settle()
	check(panel.progress.text.contains("0/3") and panel.selected_cell == stop and panel.advice.text.contains("E4"), "new relay starts at E4")
	var escort: Dictionary = scenarios.c07_saltlane_school
	battle = Session.create_encounter(escort).battle
	panel.open(battle, escort, "standard", false, 0, false)
	await settle()
	check_panel(panel)
	check(panel.progress.text.contains("H9 → C3") and panel.points.get_child_count() == 1 and panel.leaders.get_child_count() == 3, "escort shows the carrier and the sole exit")
	await click(panel.leaders.get_child(-1).get_global_rect().get_center())
	check(panel.selected_cell == battle.escort_unit().pos and panel.detail.text.contains("担架队"), "escort shortcut jumps to the live carrier")
	await click(panel.points.get_child(0).get_global_rect().get_center())
	check(panel.detail.text.contains("C3") and panel.objective.text.contains("其他友军不能代替"), "exit inspection and specific escort rules")
	await proof("escort")
	for turn: int in range(2 * battle.objective.round_limit):
		if battle.winner != -1: break
		battle.end_turn()
	panel.open(battle, escort, "standard", true, 1, true)
	await settle()
	check_panel(panel)
	check(battle.winner == 1 and panel.advice.text == Orders.describe(battle).advice and panel.advice.text.contains("超时") and panel.progress.text.contains("H9 → C3"), "surviving carrier missed the deadline")
	var road: Dictionary = scenarios.c01_road
	panel.open(Session.create_encounter(road).battle, road, "standard", false, 0, false)
	await settle()
	check(not panel.points.visible and not panel.deadline.visible and panel.leaders.get_child_count() == 2 and panel.record_heading.text.contains("起手"), "plain encounter clears old objective state and shortcuts")
	panel.queue_free()
