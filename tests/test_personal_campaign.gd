extends SceneTree
## Model/persistence checks; the released ending fixture is not a new battle playthrough.
const Session = preload("res://scripts/campaign_session.gd")
const Personal = preload("res://scripts/personal_campaign.gd")
const Campaign = preload("res://scripts/campaign.gd")
const MAIN: String = "res://.tools/test_lorn_main.json"
var checks: int = 0
var failures: int = 0

func _initialize() -> void: call_deferred("run")

func check(value: bool, label: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		push_error(label)
	return value

func cleanup() -> void:
	for path: String in [MAIN, Session.replay_path(MAIN), Session.personal_path(MAIN)]:
		for suffix: String in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(path + suffix)

func write(path: String, value: Variant) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(value))
	file.close()

func main_ending(covenant: String) -> Dictionary:
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/v048-completed-main.json"))
	var campaign := Campaign.new()
	if not check(campaign.restore(fixture.progress).ok, "released main ending loads"): return {}
	var replay: Dictionary = campaign.replay_from("chapter_18", true)
	if not check(replay.ok, "authored covenant is reachable from completed fixture"): return {}
	campaign = replay.campaign
	if not check(campaign.story.choose(covenant, campaign.story.current().revision).ok, "select actual final covenant"): return {}
	for step: int in range(300):
		var page: Dictionary = campaign.story.current()
		if page.type == "end": return campaign.snapshot()
		if not check(page.type == "dialogue" and campaign.story.advance(page.revision).ok, "read final covenant aftermath"): return {}
	return {}

func finish(personal: RefCounted, route: int) -> bool:
	var choice_index: int = 0
	for step: int in range(500):
		var page: Dictionary = personal.current()
		if page.type == "end": return true
		var result: Dictionary
		if page.type == "dialogue": result = personal.advance(personal.token())
		elif page.type == "choice":
			result = personal.choose(page.options[-1 if (route & (1 << choice_index)) != 0 else 0].id, personal.token())
			choice_index += 1
		else:
			check(false, "personal chapter has no unannounced tactical battle")
			return false
		if not check(result.ok and result.get("saved", false), "personal page/choice persists"): return false
	return check(false, "personal route terminates")

func run() -> void:
	cleanup()
	var primary := Session.new(MAIN)
	var slot: String = Session.personal_path(MAIN)
	var personal := Session.new(slot, Personal.ID)
	check(personal.mode == "personal" and primary.mode == "main", "session kinds remain distinct")
	check(slot != MAIN and slot != Session.replay_path(MAIN), "personal save is separate from both existing slots")
	check(not personal.new_campaign().ok and not personal.start_from(primary).ok, "personal cannot start without durable ending")
	check(primary.new_campaign().ok, "ordinary campaign still starts")
	check(not Session.personal_entry(primary).unlocked, "unfinished main stays locked")
	var live_end: Dictionary = main_ending("joint")
	check(primary.campaign.restore(live_end).ok, "fixture can be present only in memory")
	check(not personal.start_from(primary).ok and not Session.personal_entry(primary).unlocked, "unsaved live ending does not unlock")
	var seen_routes: Dictionary = {}
	for covenant: String in Personal.ENDINGS:
		var finished: Dictionary = main_ending(covenant)
		if not check(primary.store.save_progress(finished).ok, "persist genuine final chapter: " + covenant): break
		var main_bytes: String = FileAccess.get_sha256(MAIN)
		var branch := Session.new(Session.replay_path(MAIN))
		check(branch.start_replay_from(primary, "chapter_18").ok, "main replay slot still works")
		var branch_bytes: String = FileAccess.get_sha256(branch.store.path)
		check(Session.personal_entry(primary).unlocked, "durable final chapter unlocks: " + covenant)
		for route: int in range(4):
			personal = Session.new(slot, Personal.ID)
			if not check(personal.start_from(primary).ok, "independent start/replay: " + covenant): continue
			var origin: Dictionary = personal.campaign.origin.duplicate(true)
			check(origin == finished and personal.campaign.completed.is_empty(), "full main context frozen without fake completed chapters")
			var invalid_graph: Dictionary = personal.campaign.story.graph.duplicate(true)
			for node: Dictionary in invalid_graph.nodes.values():
				if node.type == "choice":
					node.options[0].set["covenant"] = "joint"
					break
			check(not Campaign.Story.validate(invalid_graph).is_empty(), "authored choices may not overwrite inherited main facts")
			for fact: String in Personal.FACTS:
				check(personal.campaign.story.state.flags[fact] == finished.story.flags[fact], "fact comes from actual source: " + fact)
			var token: Dictionary = personal.token()
			check(not personal.advance(primary.token()).ok, "main token cannot operate personal chapter")
			check(personal.advance(token).ok and not personal.advance(token).ok, "stale callback is rejected")
			var before: Dictionary = personal.campaign.snapshot()
			var resumed := Session.new(slot, Personal.ID)
			check(resumed.load_campaign().ok and resumed.campaign.snapshot() == before, "fresh session restores exact cursor and frozen source")
			check(not personal.advance(resumed.token()).ok, "cross-instance token is rejected")
			personal = resumed
			if not finish(personal, route): continue
			var page: Dictionary = personal.current()
			seen_routes[str(personal.campaign.story.state.flags.roof_plan) + ":" + str(personal.campaign.story.state.flags.staying)] = page.ending
			var status: Dictionary = Session.personal_entry(primary)
			check(status.completed and status.resumable and status.origin_ending == Personal.ENDINGS[covenant], "entry derives completion and remembers original main ending")
			check(status.choices.size() == 2 and personal.campaign.origin == origin, "two local choices never mutate main context")
			check(page.next_chapter.is_empty() and not personal.next_chapter(personal.token()).ok, "personal ending adds no main chapter")
			check(not personal.begin_battle(personal.token()).ok, "narrative ending cannot fabricate battle")
			var complete: Dictionary = personal.campaign.snapshot()
			for field: String in ["covenant", "roof_plan"]:
				var tampered: Dictionary = complete.duplicate(true)
				tampered.story.flags[field] = ("joint" if covenant == "hold" else "hold") if field == "covenant" else "none"
				check(not Personal.new().restore(tampered).ok, "tampered inherited/local fact rejected: " + field)
			var tampered: Dictionary = complete.duplicate(true)
			tampered.story.history.clear()
			check(not Personal.new().restore(tampered).ok, "forged empty history at completed ending rejected")
			tampered = complete.duplicate(true)
			tampered.origin.completed.pop_back()
			check(not Personal.new().restore(tampered).ok, "truncated origin is rejected")
			check(FileAccess.get_sha256(MAIN) == main_bytes and FileAccess.get_sha256(branch.store.path) == branch_bytes, "personal choices and replay preserve both main and branch files byte for byte")
	check(seen_routes.size() == 4, "all four local choice combinations retain distinct consequences")
	var saved_personal: Dictionary = personal.campaign.snapshot()
	check(primary.new_campaign().ok, "main can independently restart later")
	var old_status: Dictionary = Session.personal_entry(primary)
	check(not old_status.unlocked and old_status.resumable, "frozen personal story remains resumable after main reset")
	var recovered := Session.new(slot, Personal.ID)
	check(recovered.load_campaign().ok and recovered.campaign.snapshot() == saved_personal, "resumption never silently rebinds new main facts")
	check(not Session.new(MAIN, Personal.ID).load_campaign().ok, "personal factory refuses main path")
	check(not Session.new(Session.replay_path(MAIN), Personal.ID).start_from(primary).ok, "personal start refuses replay path")
	var branch := Session.new(Session.replay_path(MAIN))
	check(not personal.start_from(branch).ok and not branch.start_replay_from(personal, "chapter_18").ok, "personal and main replay cannot cross their roles")
	var original_bytes: String = FileAccess.get_file_as_string(slot)
	check(primary.store.save_progress(main_ending("joint")).ok, "restore finished primary for protected-restart check")
	write(slot, {"version": Session.Store.VERSION + 1, "progress": saved_personal, "encounter": {}})
	var future_bytes: String = FileAccess.get_sha256(slot)
	check(not recovered.load_campaign().ok and not recovered.save().ok and FileAccess.get_sha256(slot) == future_bytes, "future primary is neither loaded via backup nor overwritten")
	check(not personal.start_from(primary).ok and personal.campaign.snapshot() == saved_personal, "failed restart keeps the active personal model intact")
	write(slot, JSON.parse_string(original_bytes))
	write(slot + ".bak", {"version": Session.Store.VERSION + 1})
	check(not recovered.save().ok, "future backup blocks replacement")
	write(slot + ".bak", JSON.parse_string(original_bytes))
	write(slot, {"broken": true})
	check(recovered.load_campaign().ok and recovered.notice.contains("备份"), "corrupt primary recovers valid personal backup")
	write(slot + ".bak", {"broken": true})
	var corrupt: String = FileAccess.get_sha256(slot)
	check(not recovered.save().ok and FileAccess.get_sha256(slot) == corrupt, "unrecoverable corruption is preserved for inspection")
	DirAccess.remove_absolute(slot)
	check(not Session.personal_entry(primary).ok, "a lone corrupt backup is reported rather than described as an empty slot")
	cleanup()
	print("PERSONAL CAMPAIGN: %d CHECKS | %d FAILURES" % [checks, failures])
	quit(0 if failures == 0 else 1)
