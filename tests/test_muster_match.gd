extends SceneTree
## Real free battle, using the live scene's reward path. Pass the printed
## --verify-run=<id> to a second process with the same isolated user directory.
const MainScene = preload("res://scenes/main.tscn")
const Session = preload("res://scripts/campaign_session.gd")
const DeckSlot = preload("res://scripts/deck_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const AI = preload("res://scripts/opponent.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const DECKS = preload("res://data/decks.tres")
const PACK_SEED := 710042
const RECRUIT := "night_surveyor"
const REPLACED := "trail"

var checks := 0
var failures := 0
var game: Control
var slot: String

func _initialize() -> void:
	call_deferred("run")
	create_timer(180).timeout.connect(func() -> void: push_error("Muster skirmish timed out"); quit(2))

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error("MUSTER MATCH: " + label)
	return ok

func settle() -> void:
	for frame: int in range(4): await process_frame

func mount() -> void:
	game = MainScene.instantiate()
	game.deck_store = DeckSlot.new(slot + ".deck")
	game.settings_store = Settings.new(slot + ".settings")
	game.campaign_session = Session.new(slot)
	root.add_child(game)
	current_scene = game
	# Step the real battle clock explicitly. No UI timers or automatic AI compete
	# with the deterministic quarter-second cadence of the two policy players.
	game.set_process(false)
	game.draw_presentation.set_process(false)
	await settle()
	game.audio.stop_playback()

func unmount() -> void:
	game.queue_free()
	await settle()

func expected_deck() -> Dictionary:
	var counts: Dictionary = DECKS.find("balanced").cards.duplicate()
	counts.erase(REPLACED)
	counts[RECRUIT] = 1
	return counts

func recruit_and_save() -> void:
	var store: RefCounted = game.muster_store
	if not check(not FileAccess.file_exists(store.path) and store.state.tickets == 3 and store.state.owned == DECKS.find("balanced").cards and game.custom_deck.is_empty(), "new profile with starter collection"): return
	game.council.muster_button.pressed.emit()
	var view: Control = game.muster_view
	if not check(view.visible and view.page == "muster" and not view.open_button.disabled, "lobby opens the recruitment desk"): return
	store._rng.seed = PACK_SEED
	view.open_button.pressed.emit()
	if not check(view.page == "reveal" and store.state.pending.size() == 5 and store.state.tickets == 2, "first pack spends one ticket"): return
	if not check(store.state.pending.any(func(entry: Dictionary) -> bool: return entry.id == RECRUIT and entry.status == "首获"), "first pack really contains the new unit"): return
	view.skip_button.pressed.emit()
	view.finish_button.pressed.emit()
	if not check(view.page == "muster" and store.state.pending.is_empty(), "reveal and acknowledge all five cards"): return
	var ownership: Dictionary = store.state.owned.duplicate()
	view.collection_button.pressed.emit()
	if not check(view.page == "collection" and view.rows.has(RECRUIT), "new recruit appears in collection"): return
	view.build_button.pressed.emit()
	await settle()
	var editor: Window = game.deck_editor
	if not check(editor.visible and editor.collection_mode and editor.draft == DECKS.find("balanced").cards, "real collection editor starts with balanced deck"): return
	editor.rows[REPLACED].minus.pressed.emit()
	editor.rows[RECRUIT].plus.pressed.emit()
	if not check(not editor.get_ok_button().disabled and editor.draft.get(RECRUIT) == 1, "one newly owned card fits in the legal deck"): return
	editor.confirmed.emit()
	await settle()
	var saved: Dictionary = game.deck_store.load_deck()
	if not check(saved.ok and saved.definition.cards == expected_deck() and game.custom_deck == saved.definition, "editor writes the exact changed deck"): return
	check(game.council.selected_deck == "custom" and store.state.owned == ownership, "saved custom deck selected without spending the card")

func play() -> void:
	game._start_from_council("greenwood", "pyromancer", game.council.selected_deck, "balanced")
	await settle()
	var battle: Battle = game.battle
	var match_id: String = game.muster_match_id
	if not check(battle == game.muster_match and not match_id.is_empty() and not game.campaign_active and game.training == null, "council mounts a new eligible skirmish"): return
	if not check(battle.match_seed == 1 and battle.deck(0).id == "custom" and battle.deck(0).cards == expected_deck() and battle.deck(1).id == "balanced", "actual skirmish has deterministic opening and selected deck"): return
	if not check(battle.opening_pending() and game.opening_view.visible, "normal opening gate reached"): return
	game._confirm_opening_hand(AI.choose_opening(battle, 0))
	game._finish_opening_reveal()
	if not check(battle.opening.confirmed == [true, true] and not battle.opening_pending() and battle.time_remaining == 90, "both policies have confirmed and the first turn is ready"): return
	var before: Dictionary = game.muster_store.state.duplicate(true)
	var actions := 0
	var deployed_at := 0
	while battle.winner == -1 and actions < 600:
		var side: int = battle.active_side
		var action: Dictionary = AI.choose(battle)
		var deploying: bool = side == 0 and action.type == "play" and battle.hand_card(0, action.card_uid).card_id == RECRUIT
		battle.advance_clock(0.25)
		if not check(side == battle.active_side and battle.apply_action(action).ok, "legal policy action %d" % (actions + 1)): return
		actions += 1
		if deploying:
			deployed_at = actions
			check(battle.units.any(func(unit: Dictionary) -> bool: return unit.side == 0 and unit.get("card", {}).get("card_id") == RECRUIT), "the recruited unit entered the battlefield")
		if actions % 12 == 0: await process_frame
	print("MUSTER SKIRMISH ", JSON.stringify({"pack_seed": PACK_SEED, "seed": battle.match_seed, "map": battle.map_definition.id,
		"hero": battle.hero(0).id, "opponent": battle.hero(1).id, "opponent_deck": battle.deck(1).id,
		"replaced": REPLACED, "recruited": RECRUIT, "deployed_at": deployed_at, "actions": actions, "turn": battle.turn, "winner": battle.winner}))
	if not check(deployed_at > 0 and battle.winner == 0 and Snapshot.validate(Snapshot.capture(battle)).ok, "recruited card played and earned a legal victory"): return
	if not check(game.get_node("%ResultOverlay").visible and game.get_node("%ResultDetail").text.contains("招募令 +1"), "winning action opened the actual reward display"): return
	var after: Dictionary = game.muster_store.state.duplicate(true)
	if not check(after.wins.size() == 1 and after.wins.has(match_id) and after.tickets == before.tickets + 1 and before.owned == after.owned, "win pays one ticket, keeps collection"): return
	var digest := FileAccess.get_sha256(game.muster_store.path)
	for render: int in range(3): game._refresh()
	check(game.muster_store.state == after and FileAccess.get_sha256(game.muster_store.path) == digest, "re-rendering victory never rewrites payout")

func verify_restart() -> void:
	var store: RefCounted = game.muster_store
	if not check(game.custom_deck.get("cards") == expected_deck() and store.state.owned.get(RECRUIT, 0) == 1, "saved recruit and deck survive restart"): return
	if not check(store.state.wins.size() == 1 and store.state.tickets == 3 and store.state.pending.is_empty() and store.state.chapters == 0, "one paid victory, no automatic extra tickets"): return
	var digest := FileAccess.get_sha256(store.path)
	var duplicate: Dictionary = store.award_win(store.state.wins.keys()[0])
	game._refresh()
	check(duplicate.ok and duplicate.awarded == 0 and store.state.tickets == 3 and FileAccess.get_sha256(store.path) == digest, "repeated win after restart leaves the file byte-identical")
	print("MUSTER RESTART tickets=", store.state.tickets, " wins=", store.state.wins.size(), " sha256=", digest)

func run() -> void:
	root.gui_embed_subwindows = true
	var verify := false
	var run_id := str(int(Time.get_unix_time_from_system() * 1000))
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--verify-run="):
			verify = true
			run_id = arg.trim_prefix("--verify-run=")
	if not check(run_id.is_valid_int() and run_id.length() <= 19, "numeric test run ID"): quit(1); return
	slot = "user://muster-match-" + run_id + ".json"
	await mount()
	if not verify:
		await recruit_and_save()
		if not failures: await play()
		await unmount()
		if not failures:
			print("MUSTER RECHECK --verify-run=" + run_id)
			await mount()
	if not failures: verify_restart()
	if is_instance_valid(game): await unmount()
	print("MUSTER MATCH CHECKS: %d | FAILURES: %d" % [checks, failures])
	quit(1 if failures else 0)
