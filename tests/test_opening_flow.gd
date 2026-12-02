extends SceneTree
## Actual main scene, real campaign persistence, and the real opening resolver.
const MainScene = preload("res://scenes/main.tscn")
const Session = preload("res://scripts/campaign_session.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const Store = preload("res://scripts/deck_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Enemy = preload("res://scripts/opponent.gd")
var checks := 0
var failures := 0
var game: Control
var directory := ""
var slot := ""
var proof_dir := ""

func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--proof-dir="): proof_dir = arg.trim_prefix("--proof-dir=")
	directory = "user://opening-flow-" + str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	call_deferred("run")
	create_timer(150).timeout.connect(func() -> void: push_error("opening flow timed out"); quit(2))

func check(value: bool, label: String) -> bool:
	checks += 1
	if not value: failures += 1; push_error("OPENING FLOW: " + label)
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

func key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event, true)
	await settle()

func capture(name: String) -> void:
	if proof_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(proof_dir)
	check(root.get_texture().get_image().save_png(proof_dir.path_join(name + ".png")) == OK, "capture " + name)

func create_game(label: String) -> void:
	slot = directory.path_join(label + ".json")
	game = MainScene.instantiate()
	game.deck_store = Store.new(slot + ".deck")
	game.settings_store = Settings.new(slot + ".settings")
	game.campaign_session = Session.new(slot)
	root.add_child(game)
	current_scene = game
	await settle()
	game.set_process(false)
	game.draw_presentation.set_process(false)
	game.audio.stop_playback()

func destroy_game() -> void:
	game.audio.stop_playback()
	game.queue_free()
	await settle()

func skirmish() -> void:
	await create_game("skirmish")
	game._start_from_council("greenwood", "warden", "balanced")
	game._open_settings()
	await settle()
	check(game.options.visible and not game.opening_view.visible, "same-frame settings defers preparation")
	game.options.get_cancel_button().pressed.emit()
	await settle()
	check(not game.options.visible, "settings Cancel control closes actual dialog")
	check(game.opening_view.visible and game.battle.opening_pending(), "new skirmish opens actual preparation")
	check(game.battle.players[0].hand.size() == 5 and game.battle.players[1].hand.size() == 6, "five own cards; enemy five plus initiative")
	check(not game.draw_presentation.is_presenting(), "no duplicate flight before confirmation")
	var untouched: Dictionary = Snapshot.capture(game.battle)
	game._process(60)
	game._end_turn()
	check(Snapshot.capture(game.battle) == untouched and not game._player_can_act(), "preparation pauses clock and all normal controls")
	await click(game.opening_view.card_buttons[0])
	await key(KEY_2)
	check(game.opening_view.selected_uids.size() == 2, "pointer and key select two actual hand UIDs")
	await capture("01-select-opening")
	var selected: Array = game.opening_view.selected_uids.duplicate()
	await key(KEY_F10)
	check(game.options.visible and not game.opening_view.interaction_enabled, "settings owns interaction")
	await key(KEY_3)
	check(game.opening_view.selected_uids == selected and Snapshot.capture(game.battle) == untouched, "settings input never toggles or confirms hand")
	await key(KEY_ESCAPE)
	await settle()
	check(not game.options.visible and game.opening_view.interaction_enabled, "Escape closes settings and restores preparation input")
	await click(game.opening_view.back_button)
	check(game.council.visible and not game.opening_view.visible, "preparation returns to illustrated home")
	game._start_training()
	await settle()
	check(game.training != null and not game.battle.opening_pending() and not game.opening_view.visible, "scripted tutorial bypasses mulligan")
	game._leave_training()
	await settle()
	game._resume_battle()
	await settle()
	check(game.opening_view.visible and game.opening_view.selected_uids == selected, "training and lobby return preserve selections")
	check(Snapshot.capture(game.battle) == untouched, "menu and training round trip keep hand, RNG and time exact")
	await click(game.opening_view.confirm_button)
	check(not game.battle.opening_pending() and not game.opening_view.visible, "one confirmation settles both sides")
	check(game.opening_reveal_active and game.draw_presentation.events.size() == 11, "confirmed hands fly once")
	for event: Dictionary in game.draw_presentation.events:
		if event.side == 1: check(not event.has("uid") and not event.has("card_id"), "enemy animation carries no private identity")
	var resolved: Dictionary = Snapshot.capture(game.battle)
	game._process(8)
	check(Snapshot.capture(game.battle) == resolved and not game._player_can_act(), "entrance animation consumes no turn time")
	game.draw_presentation._process(.55)
	await capture("02-confirmed-deal")
	await key(KEY_SPACE)
	check(not game.opening_reveal_active and game._player_can_act() and game.battle.turn == 1, "Space skips animation without ending the turn")
	game._process(1)
	check(is_equal_approx(game.battle.time_remaining, 89), "first actionable second starts from full ninety")
	var ready: Dictionary = Snapshot.capture(game.battle)
	game._confirm_opening_hand(selected)
	check(Snapshot.capture(game.battle) == ready, "late duplicate confirmation has no effect")
	game._new_match(82, null, true)
	game._new_match(83)
	await settle()
	check(not game.opening_view.visible and not game.draw_presentation.is_presenting(), "stale deferred opener cannot attach to another match")
	await destroy_game()

func arrive(session: RefCounted) -> void:
	check(session.new_campaign().ok, "create isolated campaign")
	while session.current().type == "dialogue": check(session.advance(session.token()).ok, "advance actual opening text")
	check(session.choose("road", session.token()).ok, "choose authored road encounter")
	while session.current().type == "dialogue": check(session.advance(session.token()).ok, "advance road briefing")

func campaign() -> void:
	await create_game("campaign")
	arrive(game.campaign_session)
	var started: Dictionary = game.campaign_session.begin_battle(game.campaign_session.token())
	if not check(started.ok, "start actual campaign encounter"): return
	var saved := Session.new(slot)
	check(saved.load_campaign().ok and saved.encounter.opening_pending(), "initial disk checkpoint is pending before mounting UI")
	check(Snapshot.capture(started.battle) == Snapshot.capture(saved.encounter), "save round trip preserves original hands and pending RNG")
	game.campaign_active = true
	game._mount_campaign_encounter(started)
	await settle()
	check(game.opening_view.visible, "pending campaign restore opens preparation without deal flag")
	var old_disk: String = FileAccess.get_sha256(slot)
	game.campaign_session.store.path = directory.path_join("missing/subdir/save.json")
	await click(game.opening_view.card_buttons[0])
	await click(game.opening_view.confirm_button)
	check(game.battle.opening.confirmed[0] and not game.battle.opening.confirmed[1], "failed first save keeps only the already resolved own confirmation")
	check(game.opening_view.visible and game.opening_view.confirmed and not game.opening_view.confirm_button.disabled, "failed save exposes retry with hand locked")
	check(FileAccess.get_sha256(slot) == old_disk, "failed write does not overwrite last good pending file")
	var locked: Dictionary = Snapshot.capture(game.battle)
	game._process(30)
	await click(game.opening_view.card_buttons[1])
	await click(game.opening_view.confirm_button)
	check(Snapshot.capture(game.battle) == locked, "retry while storage unavailable does not reroll or consume time")
	await capture("03-save-retry")
	var expected: Dictionary = Snapshot.restore(locked)
	check(expected.ok and expected.battle.confirm_opening(1, Enemy.choose_opening(expected.battle)).ok, "reproduce only pending enemy choice")
	game.campaign_session.store.path = slot
	await click(game.opening_view.confirm_button)
	check(not game.battle.opening_pending() and not game.campaign_session.unsaved, "recovered storage permits play")
	check(Snapshot.capture(game.battle) == Snapshot.capture(expected.battle), "successful retry preserves prior own result and exact expected RNG")
	saved = Session.new(slot)
	check(saved.load_campaign().ok and not saved.encounter.opening_pending(), "both confirmations persisted before play")
	game._finish_opening_reveal()
	game.campaign_session = saved
	game._mount_campaign_encounter(saved.resume_encounter())
	await settle()
	check(not game.opening_view.visible and not game.draw_presentation.is_presenting(), "completed save never reopens or redeals")
	await destroy_game()

func partial_restore() -> void:
	await create_game("partial")
	arrive(game.campaign_session)
	var started: Dictionary = game.campaign_session.begin_battle(game.campaign_session.token())
	check(started.ok and started.battle.confirm_opening(0, []).ok and game.campaign_session.save().ok, "persist own-confirmed enemy-pending checkpoint")
	var session := Session.new(slot)
	check(session.load_campaign().ok, "load partial confirmation in independent coordinator")
	game.campaign_session = session
	game.campaign_active = true
	game._mount_campaign_encounter(session.resume_encounter())
	await settle()
	check(game.opening_view.visible and game.opening_view.confirmed and not game.opening_view.confirm_button.disabled, "partial restore offers continue, not another swap")
	var own: Array = game.battle.players[0].hand.duplicate(true)
	await click(game.opening_view.confirm_button)
	check(game.battle.players[0].hand == own and not game.battle.opening_pending(), "partial continuation preserves own hand")
	game._finish_opening_reveal()
	await destroy_game()

func ai_privacy() -> void:
	var battle := Battle.new(93, "greenwood", "warden", "pyromancer", "balanced", "balanced", 90, {}, true)
	var expected: Array = Enemy.choose_opening(battle)
	var rng_state: int = battle.rng.state
	battle.players[0].hand.reverse()
	battle.players[0].hand.clear()
	battle.players[1].deck.reverse()
	check(Enemy.choose_opening(battle) == expected and battle.rng.state == rng_state, "enemy preparation is independent of opposing hidden hand and own deck order")

func campaign_supply() -> void:
	await create_game("supply")
	var setup: Dictionary = {}
	for candidate: Dictionary in game.campaign_session.campaign.index.scenarios.values():
		if candidate.has("bonus_card"):
			setup = candidate
			break
	var picks: Dictionary = {}
	for reserve: Dictionary in Session.Campaign.Armory.SLOTS:
		picks[reserve.id] = Session.Campaign.Armory.options(reserve)[0].id
	var prepared: Dictionary = Session.create_encounter(setup, "", picks, Session.Difficulty.STORY, true)
	if not check(prepared.ok, "real bonus scenario with all three armory slots prepares successfully"): return
	game.has_started = true
	game.council.hide()
	game._new_match(int(setup.seed), prepared.battle)
	await settle()
	check(game.opening_view.cards.size() == 6 and game.battle.opening_eligible(0).size() == 5, "real campaign bonus makes six displayed cards but five exchangeable")
	check(game.opening_view.card_buttons[0].size.y > game.opening_view.card_buttons[0].size.x * 1.3, "six-card campaign hand retains portrait-shaped artwork")
	check(game.battle.opening.reserved_draws[0].size() == 3, "production armory factory registers all three reservations")
	var bonus: Dictionary = game.battle.players[0].hand.back()
	check(bonus.card_id == setup.bonus_card and not game.opening_view.cards.back().exchangeable, "actual authored supply is labelled fixed")
	await click(game.opening_view.card_buttons.back())
	check(game.opening_view.selected_uids.is_empty(), "fixed campaign supply cannot be selected")
	await click(game.opening_view.card_buttons[0])
	await capture("04-campaign-supply")
	var mana: int = game.battle.players[0].mana
	var shield: int = game.battle.commander(0).shield
	await click(game.opening_view.confirm_button)
	check(not game.battle.hand_card(0, int(bonus.uid)).is_empty(), "campaign supply remains in hand after exchange")
	check(game.battle.players[0].mana == mana and game.battle.commander(0).shield == shield, "story support applies once and survives preparation")
	for reservation: Dictionary in game.battle.opening.reserved_draws[0]:
		check(game.battle.players[0].deck[-int(reservation.draw)].uid == reservation.uid, "production reserved draw position retained")
	check(Snapshot.restore(Snapshot.capture(game.battle)).ok, "resolved campaign-supply battle remains saveable")
	game._finish_opening_reveal()
	await destroy_game()

func run() -> void:
	await skirmish()
	await campaign()
	await partial_restore()
	await campaign_supply()
	ai_privacy()
	print("OPENING FLOW: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
