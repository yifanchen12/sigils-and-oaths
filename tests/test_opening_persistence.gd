extends SceneTree
## Four real processes; may be passed as an external --script beside a release PCK.
## -- --phase=seed|partial|complete|verify --slot=user://opening-persistence.json
## Omit --phase to exercise Main's completed-opening save failure and retry.

const Session = preload("res://scripts/campaign_session.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const Enemy = preload("res://scripts/opponent.gd")
const PHASES: Array[String] = ["seed", "partial", "complete", "verify"]
var phase: String = ""
var slot: String = ""
var checks: int = 0
var failures: int = 0
var proof: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)
	return condition

func digest(value: Variant) -> String:
	return JSON.stringify(value, "", true, true).sha256_text()

func fingerprint(battle: RefCounted) -> Dictionary:
	var copied_rng := RandomNumberGenerator.new()
	copied_rng.seed = battle.rng.seed
	copied_rng.state = battle.rng.state
	var future: Array[String] = []
	for index: int in range(8): future.append(str(copied_rng.randi()))
	return {
		"battle": digest(Snapshot.capture(battle)),
		"hands": [digest(battle.players[0].hand), digest(battle.players[1].hand)],
		"rng_seed": str(battle.rng.seed), "rng_state": str(battle.rng.state), "future_rng": future,
	}

func write_checkpoint(session: RefCounted) -> bool:
	var before: Dictionary = fingerprint(session.encounter)
	if not check(session.save().ok, phase + " writes the real campaign encounter"): return false
	if not check(fingerprint(session.encounter) == before, "saving changes no cards, battlefield or RNG"): return false
	proof["phase"] = phase
	proof["fingerprint"] = before
	var file := FileAccess.open(slot + ".opening-proof.json", FileAccess.WRITE)
	if not check(file != null, "open the comparison sidecar"): return false
	file.store_string(JSON.stringify(proof, "\t", true, true))
	file.close()
	return check(FileAccess.get_file_as_string(slot + ".opening-proof.json").length() > 0, "comparison sidecar is readable")

func load_checkpoint(expected_phase: String) -> RefCounted:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot + ".opening-proof.json"))
	if not check(parsed is Dictionary and parsed.get("phase") == expected_phase and parsed.get("fingerprint") is Dictionary, "read the preceding process's proof"): return null
	proof = parsed
	var file_hash: String = FileAccess.get_sha256(slot)
	var session = Session.new(slot)
	if not check(session.load_campaign().ok and session.encounter != null, "a fresh process restores the actual encounter"): return null
	if not check(FileAccess.get_sha256(slot) == file_hash, "loading does not rewrite the source save"): return null
	var actual: Dictionary = fingerprint(session.encounter)
	for key: String in ["battle", "hands", "rng_seed", "rng_state", "future_rng"]:
		if not check(actual[key] == proof.fingerprint.get(key), "cross-process restoration preserves " + key): return null
	return session

func seed() -> bool:
	for suffix: String in ["", ".bak", ".tmp", ".opening-proof.json"]:
		if not check(not FileAccess.file_exists(slot + suffix), "seed requires a fresh dedicated slot: " + suffix): return false
	var session = Session.new(slot)
	if not check(session.new_campaign().ok, "start the real authored campaign"): return false
	for step: int in range(160):
		var page: Dictionary = session.current()
		match String(page.get("type", "")):
			"dialogue":
				if not check(session.advance(session.token()).ok, "advance authored opening dialogue"): return false
			"choice":
				if not check(page.node == "route" and session.choose("road", session.token()).ok, "choose the authored road route"): return false
			"battle":
				if not check(page.scenario == "c01_road", "reach the first actual road encounter"): return false
				var started: Dictionary = session.begin_battle(session.token())
				if not check(started.ok and session.encounter == started.battle, "begin the production encounter"): return false
				var battle: RefCounted = session.encounter
				if not check(battle.opening_pending() and battle.opening.confirmed == [false, false] and battle.time_remaining == 90, "save both unconfirmed with a full first turn"): return false
				return write_checkpoint(session)
			_:
				return check(false, "unexpected opening campaign page")
	return check(false, "the authored opening did not reach battle")

func partial() -> bool:
	var session: RefCounted = load_checkpoint("seed")
	if session == null: return false
	var battle: RefCounted = session.encounter
	if not check(battle.opening_pending() and battle.opening.confirmed == [false, false] and battle.time_remaining == 90, "pending reload grants neither confirmation nor elapsed time"): return false
	var choices: Array = battle.opening_eligible(0)
	if not check(not choices.is_empty(), "the player has a real eligible starting card"): return false
	var returned_uid: int = int(choices[0].uid)
	var count: int = battle.players[0].hand.size()
	var result: Dictionary = battle.confirm_opening(0, [returned_uid])
	if not check(result.ok and result.replaced_count == 1 and result.drawn_uids.size() == 1, "player replaces exactly one card"): return false
	var drawn_uid: int = int(result.drawn_uids[0])
	if not check(drawn_uid != returned_uid and battle.hand_card(0, returned_uid).is_empty() and not battle.hand_card(0, drawn_uid).is_empty() and battle.players[0].hand.size() == count, "replacement is a different real entity without changing hand size"): return false
	if not check(battle.opening_pending() and battle.opening.confirmed == [true, false] and battle.time_remaining == 90, "only the player's confirmation is committed"): return false
	proof["returned_uid"] = returned_uid
	proof["drawn_uid"] = drawn_uid
	return write_checkpoint(session)

func complete() -> bool:
	var session: RefCounted = load_checkpoint("partial")
	if session == null: return false
	var battle: RefCounted = session.encounter
	if not check(battle.opening_pending() and battle.opening.confirmed == [true, false] and battle.time_remaining == 90, "partial reload keeps the player locked and opponent pending"): return false
	if not check(battle.opening_eligible(0).is_empty() and not battle.hand_card(0, int(proof.drawn_uid)).is_empty() and battle.hand_card(0, int(proof.returned_uid)).is_empty(), "the exchanged entity and locked selection survive restart"): return false
	var before: Dictionary = fingerprint(battle)
	if not check(not battle.confirm_opening(0, []).ok and fingerprint(battle) == before, "player cannot claim another adjustment after restart"): return false
	var selected: Array[int] = Enemy.choose_opening(battle, 1)
	if not check(fingerprint(battle) == before, "opponent selection does not advance RNG or mutate battle"): return false
	if not check(battle.confirm_opening(1, selected).ok, "opponent confirms using its production opening policy"): return false
	if not check(not battle.opening_pending() and battle.opening.confirmed == [true, true] and battle.time_remaining == 90, "both confirmations begin a full first turn"): return false
	return write_checkpoint(session)

func verify() -> bool:
	var session: RefCounted = load_checkpoint("complete")
	if session == null: return false
	var battle: RefCounted = session.encounter
	if not check(not battle.opening_pending() and battle.opening.confirmed == [true, true] and battle.time_remaining == 90, "completed opening never reappears after restart"): return false
	var before: Dictionary = fingerprint(battle)
	for side: int in range(2):
		if not check(not battle.confirm_opening(side, []).ok and fingerprint(battle) == before, "completed side %d cannot adjust again" % side): return false
	battle.advance_clock(1.0)
	if not check(battle.time_remaining == 89 and battle.turn == 1 and battle.active_side == 0, "normal first-turn clock now advances to 89"): return false
	if not check(not battle.get_legal_actions(0).is_empty(), "restored completed battle offers ordinary legal actions"): return false
	return write_checkpoint(session)

func main_retry() -> bool:
	if not self.seed(): return false
	var session: RefCounted = load_checkpoint(phase)
	if session == null: return false
	var battle: RefCounted = session.encounter
	var missing_path: String = slot + ".missing/save.json"
	if not check(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(missing_path.get_base_dir())), "the failure destination really has no parent directory"): return false
	# Connect before Main mounts this battle, so the real final-confirmation save fails.
	var fail_final_save: Callable = func() -> void:
		if battle.opening.confirmed[1]: session.store.path = missing_path
	battle.changed.connect(fail_final_save)
	var game = load("res://scenes/main.tscn").instantiate()
	game.campaign_session = session
	game.deck_store = preload("res://scripts/deck_store.gd").new(slot + ".deck")
	game.settings_store = preload("res://scripts/settings_store.gd").new(slot + ".settings")
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.campaign_active = true
	game._mount_campaign_encounter(session.resume_encounter())
	await process_frame
	await process_frame
	if not check(game.opening_view.visible and game.opening_view_battle == battle, "real Main shows the authoritative opening selection"): return false
	var choices: Array = battle.opening_eligible(0)
	if not check(not choices.is_empty(), "Main offers an exchangeable player card"): return false
	game.opening_view._toggle(int(choices[0].uid))
	game.opening_view.confirm_button.pressed.emit()
	if not check(battle.opening.confirmed == [true, true] and not battle.opening_pending(), "both sides resolved before the final disk failure"): return false
	if not check(session.unsaved and session.store.path == missing_path and game.opening_save_blocked_for == battle, "failed real write keeps Main's save gate closed"): return false
	if not check(game.opening_view.visible and not game.opening_view.notice.is_empty() and not game._player_can_act(), "the locked hands show a retryable error and block gameplay"): return false
	var resolved: Dictionary = fingerprint(battle)
	game._process(1.0)
	if not check(battle.time_remaining == 90 and fingerprint(battle) == resolved, "failed-save preparation does not consume time or cards"): return false
	var persisted = Session.new(slot)
	if not check(persisted.load_campaign().ok and persisted.encounter.opening.confirmed == [true, false], "the last durable checkpoint still contains only the player confirmation"): return false
	if not check(digest(persisted.encounter.players[0].hand) == resolved.hands[0], "the already confirmed player hand is durable despite final-save failure"): return false
	session.store.path = slot
	game.opening_view.confirm_button.pressed.emit()
	if not check(not session.unsaved and game.opening_save_blocked_for == null and not game.opening_view.visible, "the production retry saves successfully and leaves preparation"): return false
	if not check(fingerprint(battle) == resolved, "retry saves the exact resolved battle without a second exchange or RNG step"): return false
	if not check(persisted.load_campaign().ok and fingerprint(persisted.encounter) == resolved, "a fresh session receives both confirmations and the exact resolved battle"): return false
	game._finish_opening_reveal()
	game._process(1.0)
	if not check(battle.time_remaining == 89 and game._player_can_act(), "after retry and reveal Main resumes the ordinary first-turn timer"): return false
	battle.changed.disconnect(fail_final_save)
	game.audio.stop_playback()
	game.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	return true

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--phase="): phase = argument.trim_prefix("--phase=")
		elif argument.begins_with("--slot="): slot = argument.trim_prefix("--slot=")
	if not check((phase.is_empty() or phase in PHASES) and slot.begins_with("user://") and slot.ends_with(".json"), "provide an optional --phase=seed|partial|complete|verify and a dedicated --slot=user://...json"):
		quit(1)
		return
	if phase.is_empty():
		phase = "main-retry"
		check(await main_retry() == true, "the real Main save-retry flow finished without a runtime abort")
	else:
		check(call(phase) == true, "the requested process phase finished without a runtime abort")
	print("OPENING PERSISTENCE %s | %d CHECKS | %d FAILURES | DISPLAY: %s" % [phase, checks, failures, DisplayServer.get_name()])
	quit(0 if failures == 0 else 1)
