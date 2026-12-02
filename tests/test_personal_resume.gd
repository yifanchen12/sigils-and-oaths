extends SceneTree
## Run --phase=write, let that process exit, then run --phase=read.
const Session = preload("res://scripts/campaign_session.gd")
const ID: String = "personal_lorn_01"
const DIR: String = "res://.tools/v070/personal-crossprocess"
const MAIN: String = DIR + "/main.json"
const REPORT: String = DIR + "/evidence.json"
var checks: int = 0
var failures: int = 0
var numeric_normalizations: Array[String] = []
var snapshot_differences: Array[String] = []

func _initialize() -> void: call_deferred("run")

func check(value: bool, label: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		push_error(label)
	return value

func record(value: Dictionary) -> bool:
	var file := FileAccess.open(REPORT, FileAccess.WRITE)
	if not check(file != null, "evidence is writable"): return false
	var stored: bool = file.store_string(JSON.stringify(value, "\t", true, true))
	file.close()
	return check(stored, "evidence was written")

func compare_saved_value(actual: Variant, expected: Variant, path: String) -> void:
	# Godot's JSON parser represents every number as float. Story.restore
	# deliberately restores integral cursors, revisions and attempts as int.
	# Check each value and collection shape; allow only numerically identical
	# int/float representation changes, recording every such path as evidence.
	if typeof(actual) in [TYPE_INT, TYPE_FLOAT] and typeof(expected) in [TYPE_INT, TYPE_FLOAT]:
		if actual != expected: snapshot_differences.append(path + ": numeric value differs")
		elif typeof(actual) != typeof(expected): numeric_normalizations.append(path)
		return
	if typeof(actual) != typeof(expected):
		snapshot_differences.append(path + ": type differs")
		return
	if actual is Dictionary:
		if actual.size() != expected.size(): snapshot_differences.append(path + ": key count differs")
		for key: Variant in actual:
			if not expected.has(key): snapshot_differences.append(path + "/" + str(key) + ": missing key")
			else: compare_saved_value(actual[key], expected[key], path + "/" + str(key))
	elif actual is Array:
		if actual.size() != expected.size(): snapshot_differences.append(path + ": array length differs")
		for index: int in range(mini(actual.size(), expected.size())):
			compare_saved_value(actual[index], expected[index], path + "/" + str(index))
	elif actual != expected: snapshot_differences.append(path + ": value differs")

func writer() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for path: String in [MAIN, Session.replay_path(MAIN), Session.personal_path(MAIN), REPORT]:
		for suffix: String in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(path + suffix)
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/v048-completed-main.json"))
	var primary := Session.new(MAIN)
	if not check(primary.store.save_progress(fixture.progress).ok and primary.load_campaign().ok, "writer loads released completed main fixture"): return
	var branch := Session.new(Session.replay_path(MAIN))
	if not check(branch.start_replay_from(primary, "chapter_18").ok, "writer creates independent main replay"): return
	var main_hash: String = FileAccess.get_sha256(MAIN)
	var branch_hash: String = FileAccess.get_sha256(branch.store.path)
	var personal := Session.new(Session.personal_path(MAIN), ID)
	if not check(personal.start_from(primary).ok, "writer starts from durable main end"): return
	for step: int in range(300):
		var page: Dictionary = personal.current()
		if page.type == "choice" and personal.campaign.story.state.decisions.size() == 1:
			if not check(personal.save().ok, "writer persists second choice before answering"): return
			check(FileAccess.get_sha256(MAIN) == main_hash and FileAccess.get_sha256(branch.store.path) == branch_hash, "writer preserves main and branch bytes")
			record({"phase": "written", "writer_pid": OS.get_process_id(), "main_sha256": main_hash, "branch_sha256": branch_hash,
				"personal_sha256": FileAccess.get_sha256(personal.store.path), "expected": personal.campaign.snapshot(), "writer_checks": checks, "writer_passed": failures == 0})
			return
		var result: Dictionary
		if page.type == "dialogue": result = personal.advance(personal.token())
		elif page.type == "choice": result = personal.choose(page.options[-1].id, personal.token())
		else:
			check(false, "second authored choice is reachable")
			return
		if not check(result.ok and result.get("saved", false), "writer advances through persisted story"): return
	check(false, "writer reaches second choice in bounded steps")

func reader() -> void:
	if not check(FileAccess.file_exists(REPORT), "writer evidence exists"): return
	var evidence: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(REPORT))
	if not check(evidence.get("writer_passed", false) and evidence.get("phase") == "written", "writer completed before reader"): return
	if not check(int(evidence.writer_pid) != OS.get_process_id(), "reader is a distinct OS process"): return
	var personal := Session.new(Session.personal_path(MAIN), ID)
	check(FileAccess.get_sha256(personal.store.path) == evidence.personal_sha256, "reader sees the exact writer file bytes")
	if not check(personal.load_campaign().ok, "new process loads personal slot"): return
	compare_saved_value(personal.campaign.snapshot(), evidence.expected, "snapshot")
	check(snapshot_differences.is_empty(), "new process restores exact node, stable line, flags, choices, read history and frozen origin: " + str(snapshot_differences))
	check(personal.current().type == "choice" and personal.campaign.story.state.decisions.size() == 1, "reader resumes unanswered second choice")
	var chosen: String = personal.current().options[0].id
	if not check(personal.choose(chosen, personal.token()).ok, "reader answers second choice through session"): return
	for step: int in range(300):
		var page: Dictionary = personal.current()
		if page.type == "end":
			check(personal.save().ok and personal.campaign.story.state.decisions.size() == 2, "reader commits finished two-choice story")
			check(FileAccess.get_sha256(MAIN) == evidence.main_sha256 and FileAccess.get_sha256(Session.replay_path(MAIN)) == evidence.branch_sha256, "reader completion preserves both main and branch bytes")
			evidence.merge({"phase": "read_complete", "reader_pid": OS.get_process_id(), "reader_checks": checks,
				"reader_passed": failures == 0, "ending": page.ending, "final_personal_sha256": FileAccess.get_sha256(personal.store.path),
				"snapshot_value_differences": snapshot_differences, "json_integer_normalization_paths": numeric_normalizations}, true)
			record(evidence)
			return
		if not check(page.type == "dialogue" and personal.advance(personal.token()).ok, "reader completes authored aftermath"): return
	check(false, "reader reaches a real ending")

func run() -> void:
	var phase: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--phase="): phase = argument.trim_prefix("--phase=")
	if phase == "write": writer()
	elif phase == "read": reader()
	else: check(false, "specify --phase=write or --phase=read")
	print("PERSONAL CROSS-PROCESS %s: %d CHECKS | %d FAILURES" % [phase, checks, failures])
	quit(0 if failures == 0 else 1)
