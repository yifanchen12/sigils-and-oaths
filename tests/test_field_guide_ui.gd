extends "res://tests/test_home_lobby.gd"

const Guide = preload("res://scripts/field_guide.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Course = preload("res://scripts/training.gd")
var scenarios: Dictionary = Campaign.new().index.scenarios
var routes: Dictionary

func run() -> void:
	root.gui_embed_subwindows = true
	root.size = Vector2i(1920, 1080)
	slot = "user://field-guide-%d.json" % OS.get_process_id()
	game = MainScene.instantiate()
	game.deck_store = Store.new(slot + ".deck")
	game.settings_store = Settings.new(slot + ".settings")
	game.campaign_session = Session.new(slot)
	root.add_child(game)
	current_scene = game
	await settle()
	game.audio.stop_playback()
	game.council.hide()
	game.has_started = true
	game.set_process(false)
	if not game.expanded_battlefield: game._toggle_battlefield()
	var guide: Control = game.field_guide
	await mount(Session.create_encounter(scenarios.c08_isolate, "", {}, "standard", true).battle)
	await key(KEY_T)
	check(not guide.visible and game.battle.opening_pending(), "opening cannot be bypassed")
	await mount(Session.create_encounter(scenarios.c08_isolate).battle)
	var before := Snapshot.capture(game.battle)
	check(game.order_strip.visible and not game.order_strip.guide.disabled, "live strip ready")
	await key(KEY_T)
	check(guide.visible and not game._player_can_act(), "keyboard opens and blocks play")
	game._process(7.0)
	await key(KEY_SPACE)
	await key(KEY_F10)
	await key(KEY_1)
	check(not game.options.visible and Snapshot.capture(game.battle) == before, "no timer, play or settings behind guide")
	await key(KEY_ESCAPE)
	check(not guide.visible and game.board.has_focus(), "escape returns focus to board")
	game._process(0.5)
	check(game.battle.time_remaining == float(before.time_remaining) - 0.5, "resume clock")
	routes = JSON.parse_string(FileAccess.get_file_as_string(fixture_root.path_join("field-orders-routes.json")))
	await play("hold_deploy", "c08_isolate", 18, Vector2i(7, 5), "deploy", 1)
	await play("hold_attack", "c08_isolate", 52, Vector2i(4, 4), "attack", 73)
	await play("hold_move", "c08_isolate", 101, Vector2i(4, 4), "move", 71)
	await play("relay_move", "c17_runner", 5, Vector2i(4, 8), "move", 65)
	await play("relay_deploy", "c17_runner", 93, Vector2i(11, 4), "deploy", 6)
	await play("escort_move", "c07_saltlane_school", 26, Vector2i(2, 9), "move", 65)
	check(game.battle.winner == 0, "arrival settles escort victory")
	var last_stand: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(fixture_root.path_join("last-stand.json")))
	routes.c08_isolate.opening = last_stand.opening
	routes.c08_isolate.actions = last_stand.actions
	await deadline(114, "最后机会", "last-stand")
	await deadline(125, "转攻敌将", "counter")
	root.size = Vector2i(1008, 672)
	game.settings.values.reading_size = 130
	if game.expanded_battlefield: game._toggle_battlefield()
	await deadline(114, "最后机会", "last-small")
	await deadline(125, "转攻敌将", "counter-small")
	await current_relief()
	await support_post()
	await mount(Session.create_encounter(scenarios.c17_runner).battle)
	await settle()
	check(game.order_strip.pins.size() == 3 and game.order_strip.pins.back().is_visible_in_tree(), "three relay stations")
	check(game.unit_skill_button.get_global_rect().end.x <= game.board.get_global_rect().end.x + 1, "split view controls fit")
	await click(game.order_strip.guide)
	await check_panel("relay")
	await click(guide.point_buttons.back())
	check(guide.choices_box.get_child_count() == 0, "later relay station offers no action")
	await screenshot("field-small")
	await key(KEY_ESCAPE)
	await mount(Session.create_encounter(scenarios.c07_saltlane_school).battle)
	await key(KEY_T)
	await check_panel("escort")
	await key(KEY_ESCAPE)
	game._new_match(42)
	await key(KEY_T)
	check(not game.order_strip.visible and not guide.visible, "skirmish has no mission UI")
	root.size = Vector2i(1920, 1080)
	game.settings.values.reading_size = 100
	await support_post()
	await bridge_opening(last_stand.bridge)
	print("FIELD GUIDE UI: %d CHECKS | %d FAILURES | DISPLAY: %s" % [checks, failures, DisplayServer.get_name()])
	game.queue_free()
	await settle()
	quit(0 if failures == 0 else 1)

func support_post() -> void:
	var field: Battle = Session.create_encounter(scenarios.c14_tower_channel).battle
	var course := Course.new()
	var cell := Vector2i(5, 6)
	var guard := course._place(field, "sword", cell, 0)
	var spear := course._place(field, "spear", cell + Vector2i.DOWN, 0)
	var medic := course._place(field, "healer", cell + Vector2i.RIGHT, 0)
	guard.hp = 1
	course._set_mana(field, 5)
	await mount(field)
	game._show_hint("携带军备和军需出征。".repeat(16), false)
	await settle()
	var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	check(screen.encloses(game.hint.get_global_rect()), "long resume text fits the screen")
	check(game.hint.get_line_count() <= 2 and game.hint.tooltip_text == game.hint.text, "wrapped hint has its full tooltip")
	var board_rect: Rect2 = game.board.get_global_rect()
	game._show_hint("守住据点", false)
	await settle()
	check(game.board.get_global_rect() == board_rect, "long and short hints keep the board still")
	var guide: Control = game.field_guide
	var first_click := true
	for member: Dictionary in [medic, medic, spear, guard]:
		var before := Snapshot.capture(field)
		await key(KEY_T)
		await click(guide.point_buttons[0])
		var actions := Guide.choices(field, cell)
		var idx := actions.find_custom(func(item: Dictionary) -> bool: return item.kind == "support" and item.unit == member.id)
		check(idx >= 0 and idx < guide.choices_box.get_child_count(), "legal aid button", member.kind)
		if idx < 0 or idx >= guide.choices_box.get_child_count():
			await key(KEY_ESCAPE)
			return
		var target: Vector2i = spear.pos if member == spear else cell
		var button: Button = guide.choices_box.get_child(idx)
		button.grab_focus()
		await settle()
		check(button.text.contains(field.cell_name(target)) and screen.encloses(button.get_global_rect()), "aid shows its clickable cell", member.kind)
		await click(button)
		check(game.using_unit_skill and game.selected_unit == member.id and not guide.visible, "arm support without casting", member.kind)
		check(game.board.order_focus_cell == target and Snapshot.capture(field) == before, "only focus the skill target")
		if first_click:
			first_click = false
			await key(KEY_ESCAPE)
			check(not game.using_unit_skill and Snapshot.capture(field) == before, "cancel before spending mana")
			continue
		var mana: int = field.players[0].mana
		await click_cell(target)
		check(not game.error_message and not game.using_unit_skill and field.players[0].mana == mana - 1, "confirm once on the board", member.kind)
		check(Guide.choices(field, cell).all(func(item: Dictionary) -> bool: return item.unit != member.id), "used action removed")
	check(guard.hp == 4 and guard.shield == 3 and spear.guarding and field.objective.streak == 0, "heal, guard and shield without advancing objective")

func current_relief() -> void:
	# Use the seventh exercise's live position with the normal, unrestricted field guide.
	var field := Course.new().prepare(6)
	await mount(field)
	var guide: Control = game.field_guide
	check(field.tactics_revision == Battle.CURRENT_TACTICS and field.hero(0).get("max_cost") == 2 and field.hero(1).cost == 3, "current Moonlit Echo and Blessing rules")
	check(game.unit_action_label.text.contains("I5") and game.unit_action_label.text.contains("若换防"), "wounded rider named in the live strip")
	await click(game.order_strip.pins[1])
	await click_cell(Course.EAST_POST)
	await click_cell(Course.FALLBACK)
	check(field.unit_at(Course.FALLBACK).get("kind") == "cavalry" and field.unit_at(Course.EAST_POST).is_empty(), "rider leaves the east post")
	var before := Snapshot.capture(field)
	await key(KEY_T)
	await check_panel("hold")
	check(guide.progress.text.contains("1/2") and guide.advice.text.contains("补位 I5"), "next checkpoint and vacancy survive the withdrawal")
	await screenshot("field-relief")
	var options := Guide.choices(field, Course.EAST_POST)
	var index := options.find_custom(func(item: Dictionary) -> bool: return item.kind == "deploy" and item.uid == field.players[0].hand[0].uid)
	var available: bool = index >= 0 and index < guide.choices_box.get_child_count() and guide.selected.cell == Course.EAST_POST
	check(available, "live deployment choice for the vacant point")
	if not available:
		await key(KEY_ESCAPE)
		return
	await click(guide.choices_box.get_child(index))
	check(not guide.visible and game.selected_card == options[index].uid and Snapshot.capture(field) == before, "choosing the medic only selects the card")
	await click_cell(Course.EAST_POST)
	check(field.unit_at(Course.EAST_POST).get("kind") == "healer" and field.objective.streak == 1 and not game.unit_action_label.text.contains("补位"), "medic fills the point without early credit")

func deadline(steps: int, title: String, capture: String) -> void:
	var checkpoint := replay("c08_isolate", steps)
	check(checkpoint.ok, "legal deadline replay", checkpoint.get("message", ""))
	if not checkpoint.ok: return
	var field: Battle = checkpoint.battle
	await mount(field)
	var before := Snapshot.capture(field)
	var hint: String = game.unit_action_label.text
	check(game.order_strip.guide.text.begins_with(title), "deadline shortcut", capture)
	var selected := false
	for unit: Dictionary in field.units:
		if unit.side != 0 or field.unit_skill(unit).is_empty(): continue
		game._on_cell_clicked(unit.pos, MOUSE_BUTTON_LEFT)
		selected = game.selected_unit == unit.id
		break
	await settle()
	check(selected and game.unit_action_label.text == hint and not hint.is_empty(), "skill selection keeps the deadline", capture)
	check(game.unit_skill_button.tooltip_text in game.unit_action_label.tooltip_text, "skill details preserved", capture)
	check(game.unit_skill_button.get_global_rect().end.x <= game.board.get_global_rect().end.x + 1, "deadline controls fit", capture)
	await screenshot(capture + "-strip")
	await key(KEY_T)
	check(game.field_guide.visible and game.field_guide.report.advice == hint, "same advice on panel", capture)
	check(game.field_guide.rival.visible == (steps == 125), "commander shortcut follows objective deadline")
	if steps == 125:
		check(game.field_guide.choices_box.get_child_count() == 0, "no obsolete target suggestions")
		var label: Label = game.field_guide.rival_info
		check(label.position.x >= 90 and label.get_parent().get_global_rect().encloses(label.get_global_rect()), "rival text clears portrait")
		check(field.hero(1).name in label.text and field.cell_name(field.commander(1).pos) in label.text, "rival identity and location")
	await screenshot(capture)
	if steps == 125:
		var selection: int = game.selected_unit
		await click(game.field_guide.rival)
		check(game.board.order_focus_cell == field.commander(1).pos and selection == game.selected_unit, "find the commander without deselecting or attacking")
	else: await key(KEY_ESCAPE)
	check(before == Snapshot.capture(field), "deadline UI leaves board untouched", capture)

func bridge_opening(progress: Dictionary) -> void:
	var session = Session.new(slot + ".bridge")
	check(session.store.save_progress(progress).ok and session.load_campaign().ok, "load earned bridge checkpoint")
	var started: Dictionary = session.begin_battle(session.token())
	check(started.ok, "start bridge from preflight")
	if not started.ok: return
	game.campaign_session = session
	game.campaign_active = true
	game._mount_campaign_encounter(started)
	await settle()
	var view: Control = game.opening_view
	var early := 0
	for instance: Dictionary in game.battle.players[0].hand:
		var card: Dictionary = game.battle.definition(instance.card_id)
		if card.type == "unit" and card.cost <= 3: early += 1
	check(view.visible and "桥头抢位" in view.context_label.text and ("%d 张" % early if early else "没有") in view.context_label.text, "bridge briefing counts the visible hand")
	check(view.selected_uids.is_empty(), "briefing leaves all mulligans to the player")
	await screenshot("bridge")
	root.size = Vector2i(1008, 672)
	view.set_reading_size(130)
	await settle()
	check(view.context_label.get_global_rect().end.y <= view.rule_label.get_global_rect().position.y, "minimum size bridge advice fits")
	await screenshot("bridge-small")

func mount(field: Battle) -> void:
	game._new_match(field.match_seed, field)
	await settle()

func check_panel(title: String) -> void:
	await settle()
	var guide: Control = game.field_guide
	check(guide.visible and guide.report.kind == title, "correct mission", title)
	check(game.get_global_rect().encloses(guide.main_panel.get_global_rect()), "panel fits", title)
	check(guide.rules.get_global_rect().end.y <= guide.back.get_global_rect().position.y, "rules fit", title)
	for i: int in range(12):
		await key(KEY_TAB)
		check(guide.is_ancestor_of(root.gui_get_focus_owner()), "focus trapped", title)

func play(id: String, scenario: String, n: int, cell: Vector2i, kind: String, expected: int) -> void:
	var checkpoint := replay(scenario, n)
	check(checkpoint.ok, "legal replay", id)
	if not checkpoint.ok: return
	var saved := Snapshot.capture(checkpoint.battle)
	var field: Battle = Snapshot.restore(saved).battle
	check(Snapshot.capture(field) == saved, "restored match", id)
	await mount(field)
	var guide: Control = game.field_guide
	var before := Snapshot.capture(field)
	await click(game.order_strip.guide)
	check(guide.visible, "strip opens", id)
	if not guide.visible: return
	var idx := -1
	for i: int in guide.report.points.size():
		if guide.report.points[i].cell == cell: idx = i
	check(idx >= 0, "target is an actual station", id)
	if idx < 0: return
	await click(guide.point_buttons[idx])
	var choices := Guide.choices(field, cell)
	var match_index := -1
	for i: int in choices.size():
		if choices[i].kind == kind and choices[i].get("uid", choices[i].get("unit")) == expected:
			match_index = i
	check(match_index >= 0, "legal choice listed", [id, choices])
	if match_index < 0: return
	if id == "hold_deploy": await screenshot("field-guide")
	if id == "escort_move": await screenshot("field-escort")
	var button: Button = guide.choices_box.get_child(match_index)
	button.grab_focus()
	await settle()
	await click(button)
	check(not guide.visible and (game.selected_card if kind == "deploy" else game.selected_unit) == expected, "select without committing", id)
	check(Snapshot.capture(field) == before, "no mutation on select", id)
	await key(KEY_T)
	await click(guide.locate)
	check(game.board.order_focus_cell == cell and Snapshot.capture(field) == before, "locate only", id)
	await click(game.order_strip.pins[idx])
	check((game.selected_card if kind == "deploy" else game.selected_unit) == expected and Snapshot.capture(field) == before, "pin preserves selection", id)
	if id == "relay_deploy": await screenshot("field-relay")
	await click_cell(cell)
	check(not game.error_message and Snapshot.capture(field) != before, "confirm on live board", id)
	if kind != "attack": check(field.unit_at(cell).get("side") == 0, "occupies requested point", id)

func click_cell(cell: Vector2i) -> void:
	var point: Vector2 = game.board.global_position + game.board.cell_center(cell)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.pressed = down
		root.push_input(event, true)
	await settle()

# [type, card uid or unit id, x, y]. Hero actions use 0. End turn has no target.
static func action_at(entry: Array) -> Dictionary:
	var action := {"type": str(entry[0])}
	if action.type == "end_turn": return action
	if action.type == "play": action.card_uid = int(entry[1])
	elif action.type != "hero": action.unit_id = int(entry[1])
	action.target = Vector2i(int(entry[2]), int(entry[3]))
	return action

# n = completed actions. Return the live battle and the next unplayed action.
func replay(scenario: String, n: int) -> Dictionary:
	var route: Dictionary = routes[scenario]
	if n < 0 or n > route.actions.size(): return {"ok":false, "message":"Invalid action index"}
	var campaign := Campaign.new()
	var setup: Dictionary = campaign.index.scenarios[scenario]
	# The chapter-eight checkpoint carries the school rescue from chapter seven.
	# Use the actual campaign resolver so the earned supply gets its original UID.
	if route.has("cursor"):
		var loaded := campaign._source(route.chapter)
		if not loaded.ok: return loaded
		campaign.story = Campaign.Story.new(loaded.source)
		var restored: Dictionary = campaign.story.restore(route.cursor)
		if not restored.ok: return restored
		setup = campaign.scenario()
	var start := Session.create_encounter(setup, route.get("requisition", ""), {}, "standard", true)
	if not start.ok: return start
	var battle: Battle = start.battle
	# field-orders-routes (0.73.0) and last-stand (0.73.2) were recorded under revision 2.
	# The encounter cached the rival's display and skills before the revision was selected.
	battle.tactics_revision = 2
	battle.set_commander_identity(1, setup.enemy_name, setup.enemy_portrait)
	for side: int in range(2):
		var hand := battle.confirm_opening(side, route.opening[side])
		if not hand.ok: return hand
	for i: int in range(n):
		battle.advance_clock(0.35)
		var result := battle.apply_action(action_at(route.actions[i]))
		if not result.ok: return {"ok":false,"message":"%s #%d %s" % [scenario, i, result.message]}
	var next := action_at(route.actions[n]) if n < route.actions.size() else {}
	return {"ok": true, "battle": battle, "next": next}
