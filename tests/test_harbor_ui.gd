extends SceneTree
## Isolated story checkpoints test the harbor UI and save compatibility only.
## Full campaign victories are covered by benchmark_campaign_continuous.gd.
const Scene = preload("res://scenes/main.tscn")
const Session = preload("res://scripts/campaign_session.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
var checks := 0
var failures := 0
var game: Control
var directory := "user://"

func _initialize() -> void: call_deferred("run")

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
	return ok

func settle() -> void:
	for frame: int in range(6): await process_frame

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(directory.path_join(label + ".png")) == OK, "native capture " + label)

func checkpoint(id: String) -> RefCounted:
	var session := Session.new("user://harbor-%s-%d.json" % [id, Time.get_ticks_usec()])
	var campaign: RefCounted = session.campaign
	campaign.start()
	for i: int in range(800):
		var page: Dictionary = campaign.story.current()
		match page.type:
			"dialogue": campaign.story.advance(page.revision)
			"choice": campaign.story.choose(page.options[0].id, page.revision)
			"battle":
				if page.scenario == id: return session
				campaign.story.resolve_battle(0, page.revision)
			"end": campaign.advance_chapter()
	return null

func legacy(id: String) -> bool:
	var session: RefCounted = checkpoint(id)
	var setup: Dictionary = session.campaign.scenario().duplicate(true)
	setup.erase("control")
	setup.erase("bonus_card")
	var old: Battle = Session.create_encounter(setup, "", {}, "standard", true).battle
	for side: int in [0, 1]: check(old.confirm_opening(side, []).ok, "old encounter begins")
	old.advance_clock(2.5)
	var entry := {"scenario": id, "revision": session.current().revision, "battle": Snapshot.capture(old)}
	var save: String = session.store.path
	if not check(session.store.save_progress(session.campaign.snapshot(), entry).ok, "original duel can still be saved"): return false
	if id == "c04_dock":
		var legacy_file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save))
		check(legacy_file.encounter.get("dock_rule") == "duel", "old duel is marked explicitly on save")
		legacy_file.encounter.erase("dock_rule")
		var file := FileAccess.open(save, FileAccess.WRITE)
		file.store_string(JSON.stringify(legacy_file, "", true, true))
		file.close()
	var loaded := Session.new(save)
	if not check(loaded.load_campaign().ok and loaded.encounter != null, "restore a pre-0.74 encounter"): return false
	check(Snapshot.capture(loaded.encounter) == Snapshot.capture(old), "existing time, victory condition, cards and random state survive")
	check(not Session.Difficulty.objective_for(loaded.campaign.scenario(), "standard", true).contains("G3"), "a pre-update duel never promises a new objective")
	# Only the original configuration is accepted, not arbitrary victory conditions.
	old.configure_objective({"cells": [[6, 7], [8, 7]], "required": 3, "round_limit": 0})
	entry.battle = Snapshot.capture(old)
	check(Snapshot.validate(entry.battle).ok and not session.store.save_progress(session.campaign.snapshot(), entry).ok, "reject a valid but unrecognized harbor objective")
	var original: Battle = loaded.encounter
	original.commander(0).hp = 0
	original._cleanup()
	original._check_winner()
	check(loaded.finish_battle(original).ok, "original defeat records a review")
	var replay := Session.new(save)
	if not check(replay.load_campaign().ok, "old review loads after loss"): return false
	var previous: Dictionary = replay.inspect_field(replay.token(), true)
	check(previous.ok and previous.battle.objective.is_empty(), "previous battlefield keeps original objective")
	var retry: Dictionary = replay.begin_battle(replay.token())
	if not check(retry.ok, "retry recreates scenario"): return false
	if id == "c04_dock":
		check(retry.battle.objective.get("required") == 2, "new departure activates the current bridge rules")
	else:
		check(retry.battle.players[0].hand.back().card_id == "cinder_runner", "retry brings the vanguard")
	return true

func exercise(id: String, story: bool) -> bool:
	var session: RefCounted = checkpoint(id)
	if story and not check(session.choose_difficulty("story", session.token()).ok, "select story mode"): return false
	game.campaign_session = session
	game.campaign_active = true
	game._show_story()
	await settle()
	var dock := id == "c04_dock"
	var label := id + ("-story" if story else "-standard")
	var briefing: String = game.story_view.text_body.text
	check(briefing.contains("G3") and briefing.contains("I3") if dock else briefing.contains("朵蓝"), "briefing fits the mission " + label)
	game._begin_campaign_battle(session.token())
	await settle()
	if not check(game.opening_view.visible and game.battle == session.encounter, "real opening at " + label): return false
	var opening: String = game.opening_view.context_label.text
	if dock:
		check(opening.contains("G3") and opening.contains("I3") and opening.contains("一次" if story else "两次"), "opening uses actual difficulty")
		check(game.battle.objective.required == (1 if story else 2), "bridge victory count")
	else:
		var rider: Dictionary = game.battle.players[0].hand.back()
		check(opening.contains("朵蓝") and not game.battle.opening_eligible(0).has(rider), "reinforcement is announced and protected")
		game.opening_view._toggle(rider.uid)
		check(game.opening_view.selected_uids.is_empty(), "locked rider stays in hand")
		if not story: await capture(label)
	game.opening_view.confirm_button.pressed.emit()
	await settle()
	game._finish_opening_reveal()
	await settle()
	if not check(game._player_can_act(), "opening completes"): return false
	if dock:
		game._open_guide()
		await settle()
		check(game.field_guide.visible, "bridge has a usable guide")
		if not story: await capture(label)
		game._close_guide()
	else:
		check(game.battle.objective.is_empty(), "pump stays a commander battle")
	var saved := Session.new(session.store.path)
	check(saved.load_campaign().ok and Snapshot.capture(saved.encounter) == Snapshot.capture(game.battle), "post-opening resume")
	if dock and not story:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(session.store.path))
		check(data.encounter.get("dock_rule") == "bridge", "new standard save identifies the bridge")
		data.encounter.battle.objective = {}
		check(not saved.store.save_progress(data.progress, data.encounter).ok, "missing objective cannot silently turn a new bridge save into a duel")
	return true

func verify_relay(setup: Dictionary) -> void:
	# Isolate the briefing's three adjacent cells from the rest of the mission.
	var field: Battle = Session.create_encounter(setup, "", {}, "standard", false).battle
	field.commander(0).pos = Vector2i(6, 7)
	field.players[0].mana = 10
	var middle := Vector2i(7, 7)
	var bank := Vector2i(8, 7)
	check(field.deployment_cells(0).has(middle) and not field.deployment_cells(0).has(bank), "G3 reaches H3 but cannot skip to I3")
	for cell: Vector2i in [middle, bank]:
		check(field.add_generated_card(0, "sword"), "supply relay infantry")
		check(field.apply_action({"type":"play", "card_uid":field.players[0].hand.back().uid, "target":cell}).ok, "relay deployment at " + str(cell))

func run() -> void:
	create_timer(80).timeout.connect(func() -> void: push_error("harbor UI timeout"); quit(2))
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--proof-dir="): directory = arg.trim_prefix("--proof-dir=")
	root.size = Vector2i(1920, 1080)
	game = Scene.instantiate()
	game.campaign_session = Session.new("user://harbor-test-start.json")
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.audio.set_levels(0, 0)
	await settle()
	verify_relay(Session.Campaign.new().index.scenarios.c04_dock)
	for id: String in ["c04_dock", "c04_pump"]:
		check(legacy(id), "legacy test finishes")
		check(await exercise(id, false), "standard UI finishes")
		root.size = Vector2i(1008, 700)
		await settle()
		check(await exercise(id, true), "story UI finishes")
		root.size = Vector2i(1920, 1080)
		await settle()
	game.audio.stop_playback()
	game.queue_free()
	await process_frame
	print("HARBOR UI: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
