extends SceneTree
## Use -- --cross-process in the source tree to also start a second headless Godot.
## The regular tests can run against an exported PCK with --fixture-root=<path>.
const Session = preload("res://scripts/campaign_session.gd")
var fixtures := "res://tests/fixtures"
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
	return ok

func hashes(path: String) -> Array:
	return [FileAccess.get_sha256(path), FileAccess.get_sha256(path + ".bak")]

func copy_fixture(name: String, path: String) -> bool:
	return check(DirAccess.copy_absolute(fixtures.path_join(name), path) == OK, "install isolated " + name)

func stale_story(first: RefCounted) -> void:
	var path: String = first.store.path
	var other := Session.new(path, first.personal_id)
	var reader := Session.Store.new(path, first.personal_id)
	if not check(other.load_campaign().ok and reader.load_progress().ok, "second reader mounts same story"): return
	var token := other.token()
	if not check(first.advance(first.token()).get("saved", false), "first reader moves ahead"): return
	var written := hashes(path)
	check(other.store.load_progress().ok, "read-only previews may inspect latest data")
	check(other.advance(token).get("conflict", false) and other.token() == token, "stale page cannot advance in memory")
	check(not reader.save_progress(other.campaign.snapshot()).ok, "a stale store cannot save over another writer")
	check(other.save().get("conflict", false) and other.unsaved and other.notice.contains("重新打开"), "manual save tells the player how to reopen")
	check(not other.save().ok and not other.leave_battle().ok and hashes(path) == written, "repeated retries preserve primary and backup")
	check(other.load_campaign().ok and not other.unsaved and other.save().ok, "deliberate reload re-enables saving")

func test_main(path: String) -> void:
	var reader := Session.Store.new(path)
	check(reader.load_progress().get("missing", false), "observe empty slot")
	var first := Session.new(path)
	if not check(first.new_campaign().ok, "new campaign starts"): return
	check(not reader.save_progress(first.campaign.snapshot()).ok, "an empty slot changed while open")
	stale_story(first)
	check(first.new_campaign().ok and first.current().line_id == "c01.a01", "intentional restart still works")
	if not check(first.advance(first.token()).get("saved", false), "prepare a healthy backup"): return
	var backup := FileAccess.get_sha256(path + ".bak")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	var repair := Session.new(path)
	if not check(repair.load_campaign().ok and repair.notice.contains("备份"), "corrupt main recovers the previous checkpoint"): return
	check(repair.save().ok and FileAccess.get_sha256(path + ".bak") == backup, "repair preserves the good backup")
	check(not first.save().ok, "a pre-repair session must reload")

func test_side_slots(path: String) -> void:
	if not copy_fixture("v048-completed-main.json", path): return
	var main := Session.new(path)
	if not check(main.load_campaign().ok, "load released ending"): return
	var main_hash := FileAccess.get_sha256(path)
	var replay := Session.new(Session.replay_path(path))
	if not check(replay.start_replay_from(main, "chapter_17").ok, "create independent replay"): return
	stale_story(replay)
	var replay_hashes := hashes(replay.store.path)
	var personal := Session.new(Session.personal_path(path), Session.PersonalCampaign.ID)
	if not check(personal.start_from(main).ok, "create independent personal chapter"): return
	stale_story(personal)
	check(hashes(replay.store.path) == replay_hashes and FileAccess.get_sha256(path) == main_hash, "the three slots stay independent")

func test_battle(path: String) -> void:
	if not copy_fixture("v047-court-encounter.json", path): return
	var first := Session.new(path)
	var other := Session.new(path)
	if not check(first.load_campaign().ok and other.load_campaign().ok and first.encounter != null, "mount an active battle twice"): return
	first.encounter.advance_clock(1.25)
	if not check(first.autosave_tick(5).saved and first.current().revision == other.current().revision, "timer-only save leaves story revision unchanged"): return
	var written := hashes(path)
	other.encounter.advance_clock(0.25)
	check(not other.autosave_tick(5).ok and other.unsaved, "stale battle autosave rejected")
	check(not other.leave_battle().ok and hashes(path) == written, "leaving cannot undo the newer battle")
	check(other.load_campaign().ok and other.encounter.time_remaining == first.encounter.time_remaining, "reread restores the exact timer")

func child(mode: String, path: String) -> void:
	var session := Session.new(path)
	if not check(session.load_campaign().ok, "child opens shared slot"): return
	if mode == "blocked":
		check(not session.save().ok, "live lock blocks another process at the same revision")
	else:
		check(session.advance(session.token()).get("saved", false), "child commits on its turn")

func launch(mode: String, id: String) -> bool:
	var output := []
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", get_script().resource_path,
		"--log-file", ProjectSettings.globalize_path("user://conflict-" + id + ".log"), "--", "--child", mode, id]
	var status := OS.execute(OS.get_executable_path(), args, output, true)
	return check(status == 0 and str(output).contains("CHILD OK"), "child process " + mode)

func test_processes(id: String, path: String) -> void:
	var session := Session.new(path)
	if not check(session.new_campaign().ok, "shared slot initialized"): return
	var lock := DeckStore.new(path)
	var writer := lock._claim_writer()
	if not check(writer != null, "first process has exclusive access"): return
	var blocked := launch("blocked", id)
	lock._release_writer(writer)
	if not blocked or not launch("advance", id): return
	var written := hashes(path)
	check(not session.save().ok and hashes(path) == written, "parent cannot overwrite the child's progress")
	check(session.load_campaign().ok and session.save().ok, "parent can reload and resume")
	DirAccess.remove_absolute("user://conflict-" + id + ".log")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 3 and args[0] == "--child" and args[2].is_valid_int():
		child(args[1], "user://conflict-" + args[2] + "/shared.json")
		if failures == 0: print("CHILD OK")
		quit(0 if failures == 0 else 1)
		return
	for arg: String in args:
		if arg.begins_with("--fixture-root="): fixtures = arg.trim_prefix("--fixture-root=")
	var id := str(OS.get_process_id()) + str(Time.get_ticks_usec())
	var folder := "user://conflict-" + id
	if DirAccess.make_dir_absolute(folder) != OK:
		quit(1)
		return
	test_main(folder + "/main.json")
	test_side_slots(folder + "/ended.json")
	test_battle(folder + "/battle.json")
	if args.has("--cross-process"): test_processes(id, folder + "/shared.json")
	for file: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	check(DirAccess.remove_absolute(folder) == OK, "writers leave no lock directory")
	print("CAMPAIGN CONFLICTS: %d CHECKS | %d FAILURES" % [checks, failures])
	quit(0 if failures == 0 else 1)
