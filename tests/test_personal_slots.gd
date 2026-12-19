extends SceneTree
## Optional --legacy-slot=<old Lorn save> exercises an actual prior build's bytes.
const Session = preload("res://scripts/campaign_session.gd")
const LORN := "personal_lorn_01"
const MIRI := "personal_miri_01"
var fixtures := "res://tests/fixtures"
var legacy := ""
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, label: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		push_error(label)
	return value

func hashes(path: String) -> Array:
	return [FileAccess.get_sha256(path), FileAccess.get_sha256(path + ".bak")]

func replace_contents(path: String, contents: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: return false
	var ok := file.store_string(contents)
	file.close()
	return ok

func test_slots(main_path: String) -> bool:
	var main := Session.new(main_path)
	var old_path := Session.personal_path(main_path)
	var new_path := Session.personal_path(main_path, MIRI)
	var old := Session.new(old_path, LORN)
	var fresh := Session.new(new_path, MIRI)
	check(old_path == main_path.get_basename() + "_personal_lorn_01.json" and old_path == Session.personal_path(main_path, LORN), "original slot name and default are stable")
	check(new_path == main_path.get_basename() + "_personal_miri_01.json", "new chapter uses its own file")
	for unknown: String in ["", "healer", "../" + MIRI, MIRI.to_upper()]:
		check(Session.personal_path(main_path, unknown).is_empty() and not Session.personal_entry(main, unknown).ok, "unknown ID cannot select another chapter")
	var entries := Session.personal_entries(main)
	if not check(entries.has("sword") and entries.has("healer"), "both personal entries are indexed by character"): return false
	check(entries.sword.id == LORN and entries.healer.id == MIRI and entries.healer.title == "人物篇 · 一只船的空位", "catalog metadata and identity agree")
	check(not entries.healer.unlocked and not entries.sword.unlocked and not fresh.start_from(main).ok, "absent main locks both entries")
	check(not FileAccess.file_exists(old_path) and not FileAccess.file_exists(new_path), "preview never creates a slot")
	if not check(DirAccess.copy_absolute(fixtures.path_join("v048-completed-main.json"), main_path) == OK and main.load_campaign().ok, "load released campaign ending"): return false
	var main_hash := FileAccess.get_sha256(main_path)
	var branch := Session.new(main_path.get_basename() + "_finished_BRANCH.json")
	if not check(DirAccess.copy_absolute(main_path, branch.store.path) == OK, "install a finished branch with Windows case alias"): return false
	check(not Session.personal_entry(branch, MIRI).unlocked, "even a completed replay never authorizes a new personal slot")
	if legacy.is_empty():
		if not check(old.start_from(main).ok, "open original chapter"): return false
	else:
		if not check(DirAccess.copy_absolute(legacy, old_path) == OK and old.load_campaign().ok, "load prior build's Lorn slot"): return false
		check(FileAccess.get_sha256(legacy) == FileAccess.get_sha256(old_path), "loading the legacy file does not rewrite it")
	var old_hashes := hashes(old_path)
	var old_snapshot: Dictionary = old.campaign.snapshot()
	entries = Session.personal_entries(main)
	check(entries.sword.resumable and entries.sword == Session.personal_entry(main), "original entry still resolves by default")
	check(entries.healer.unlocked and not entries.healer.exists and not entries.healer.resumable, "old file never aliases Miri")
	check(not Session.new(old_path, MIRI).start_from(main).ok and not Session.new(old_path, MIRI).load_campaign().ok, "Miri cannot start or load from Lorn's path")
	check(not Session.new(old_path).new_campaign().ok and not Session.new(new_path).new_campaign().ok, "main cannot overwrite a reserved slot even if empty")
	var mixed := Session.new(Session.replay_path(main_path))
	if not check(DirAccess.copy_absolute(old_path, mixed.store.path) == OK and DirAccess.copy_absolute(main_path, mixed.store.path + ".bak") == OK, "simulate personal data misplaced over a replay with a valid main backup"): return false
	var misplaced := hashes(mixed.store.path)
	check(not mixed.load_campaign().ok and not mixed.start_replay_from(main, "chapter_18").ok and hashes(mixed.store.path) == misplaced, "a main replay cannot hide or overwrite a renamed personal slot")
	check(not Session.new(new_path, "../" + MIRI).start_from(main).ok, "unknown personal session cannot start")
	if not check(fresh.start_from(main).ok and fresh.advance(fresh.token()).get("saved", false), "start Miri and save first page turn"): return false
	var reader := Session.new(new_path, MIRI)
	if not check(reader.load_campaign().ok and reader.campaign.snapshot() == fresh.campaign.snapshot(), "fresh session restores exact new chapter"): return false
	check(not fresh.advance(old.token()).ok and not fresh.start_from(old).ok, "personal sessions share neither input nor origin")
	check(not old.store.save_progress(fresh.campaign.snapshot()).ok and not fresh.store.save_progress(old_snapshot).ok, "cross-slot snapshots are rejected")
	var forged: Dictionary = fresh.campaign.snapshot()
	forged.personal_id = LORN
	check(not old.store.save_progress(forged).ok, "changing only the chapter ID cannot forge Lorn's cursor")
	if not check(fresh.advance(fresh.token()).get("saved", false), "move beyond the second reader"): return false
	var written := hashes(new_path)
	check(reader.save().get("conflict", false) and reader.advance(reader.token()).get("conflict", false), "stale reader cannot roll back Miri")
	check(hashes(new_path) == written and hashes(old_path) == old_hashes and FileAccess.get_sha256(main_path) == main_hash, "failed writes preserve both personal files, backups and main")
	check(fresh.store.load_progress().progress == fresh.campaign.snapshot(), "same writer can read the full snapshot after saving both files")
	var blocker := new_path + ".tmp"
	if not check(DirAccess.make_dir_absolute(blocker) == OK, "block temporary file creation"): return false
	check(not fresh.save().ok and hashes(new_path) == written, "failed write leaves the previous pair intact")
	if not check(DirAccess.remove_absolute(blocker) == OK, "remove test blocker"): return false
	fresh.store.path = old_path
	check(not fresh.save().ok and hashes(old_path) == old_hashes, "failed writer cannot transfer prior validation to another slot")
	fresh.store.path = new_path
	var backup := new_path + ".bak"
	var good_backup := FileAccess.get_file_as_string(backup)
	if not check(replace_contents(backup, JSON.stringify({"version": Session.Store.VERSION + 1})), "replace previously saved backup with a newer version"): return false
	var future := hashes(new_path)
	check(fresh.save().get("future", false) and fresh.save().get("future", false) and hashes(new_path) == future, "writer retries never overwrite a newer backup")
	if not check(replace_contents(backup, good_backup) and hashes(new_path) == written, "restore the exact backup"): return false
	if not check(DirAccess.copy_absolute(old_path, new_path) == OK, "simulate wrongly renamed save"): return false
	var swapped := hashes(new_path)
	entries = Session.personal_entries(main)
	check(entries.sword.resumable and not entries.healer.ok and not entries.healer.resumable, "foreign primary is reported even with a valid local backup")
	check(not fresh.load_campaign().ok and not fresh.start_from(main).ok and hashes(new_path) == swapped, "foreign primary cannot be silently replaced")
	if not check(replace_contents(new_path, "{broken") and fresh.load_campaign().ok and fresh.notice.contains("备份"), "same writer recovers its last good Miri backup"): return false
	check(fresh.save().ok and hashes(new_path)[1] == written[1] and reader.load_campaign().ok, "repair preserves the backup and allows a second reader")
	check(main.new_campaign().ok, "restart the main campaign separately")
	entries = Session.personal_entries(main)
	check(not entries.healer.unlocked and not entries.sword.unlocked and entries.healer.resumable and entries.sword.resumable, "frozen slots remain accessible after a main restart")
	check(old.load_campaign().ok and old.campaign.snapshot() == old_snapshot and hashes(old_path) == old_hashes, "original progress survives all Miri operations exactly")
	return true

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--fixture-root="): fixtures = argument.trim_prefix("--fixture-root=")
		if argument.begins_with("--legacy-slot="): legacy = argument.trim_prefix("--legacy-slot=")
	var folder := "user://personal-slots-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if check(DirAccess.make_dir_absolute(folder) == OK, "create isolated test folder"):
		check(test_slots(folder.path_join("main.json")), "slot tests reached the end")
		for file: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
		check(DirAccess.remove_absolute(folder) == OK, "no pending writer")
	print("PERSONAL SLOTS: %d CHECKS | %d FAILURES | LEGACY INPUT: %s" % [checks, failures, not legacy.is_empty()])
	quit(0 if failures == 0 else 1)
