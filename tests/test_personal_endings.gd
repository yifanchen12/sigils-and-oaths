extends SceneTree
## --script res://tests/test_personal_endings.gd -- --routes-root=<earned-save directory>
## Read only copies of the three earned endings. Test story traversal on each
## line and real disk saves/reloads at decisions, after answers and at endings.
const Session = preload("res://scripts/campaign_session.gd")
const FIXTURES := {"joint":"standard-joint", "split":"standard-split", "hold":"hold-complete"}
const CHAPTERS := {"personal_lorn_01":"sword", "personal_miri_01":"healer"}
const FACTS := ["camp_company", "harbor_shelter", "covenant"]
var checks := 0
var failures := 0
var reloads := 0
var routes: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
	return ok

func run() -> void:
	var source := "res://.tools/v074/fresh"
	var args := OS.get_cmdline_user_args()
	if args.size() == 1 and args[0].begins_with("--routes-root="):
		source = args[0].trim_prefix("--routes-root=")
	elif args.size() == 2 and args[0] == "--routes-root":
		source = args[1]
	elif not args.is_empty():
		push_error("Expected --routes-root=<earned-save directory>")
		quit(2)
		return
	var work := "user://personal-endings-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if not check(DirAccess.make_dir_absolute(work) == OK, "create isolated personal slots"):
		quit(2)
		return
	for covenant: String in FIXTURES:
		var path := source.path_join(FIXTURES[covenant] + "-next.json.save")
		check(test_ending(path, work.path_join(covenant + ".json"), covenant), "earned ending " + covenant)
	print("PERSONAL_ENDINGS_RESULTS ", JSON.stringify(routes))
	print("PERSONAL ENDINGS %d CHECKS | %d FAILURES | %d ROUTES | %d RELOADS" % [checks, failures, routes.size(), reloads])
	quit(0 if failures == 0 else 1)

func test_ending(source: String, path: String, covenant: String) -> bool:
	if not check(DirAccess.copy_absolute(source, path) == OK, "copy " + source.get_file()): return false
	var main_hash := FileAccess.get_sha256(source)
	var primary := Session.new(path)
	if not check(primary.load_campaign().ok and primary.current().type == "end" and primary.campaign.completed_chapter_count() == 18, "earned terminal save"): return false
	var origin: Dictionary = primary.campaign.snapshot()
	if not check(origin.story.flags.covenant == covenant and primary.current().ending == Session.PersonalCampaign.ENDINGS[covenant], "matching final covenant"): return false
	var branch := Session.new(Session.replay_path(path))
	if not check(branch.start_replay_from(primary, "chapter_18").ok, "create live replay alongside main"): return false
	var stable := {path: main_hash, branch.store.path: FileAccess.get_sha256(branch.store.path)}
	# Start both before walking either, so the other slot always contains a real save.
	for id: String in CHAPTERS:
		var slot: String = Session.personal_path(path, id)
		var entry: Dictionary = Session.personal_entry(primary, id)
		if not check(entry.ok and entry.unlocked and not entry.exists and entry.character_id == CHAPTERS[id], "unlock " + id): return false
		if not check(Session.new(slot, id).start_from(primary).ok, "seed " + id): return false
		stable[slot] = FileAccess.get_sha256(slot)
	for id: String in CHAPTERS:
		var slot: String = Session.personal_path(path, id)
		stable.erase(slot)
		var seed := Session.new(slot, id)
		if not check(seed.load_campaign().ok and seed.campaign.story.graph.id == id, "load independent " + id): return false
		var graph: Dictionary = seed.campaign.story.graph
		var flags: Dictionary = graph.defaults.duplicate()
		for fact: String in FACTS:
			flags[fact] = origin.story.flags[fact]
			if not check(seed.campaign.story.state.flags[fact] == flags[fact], "inherited " + fact): return false
		var plans: Array[Dictionary] = []
		enumerate(graph, graph.start, flags, {}, [], plans)
		if not check(plans.size() > 1, "branching personal story " + id): return false
		for plan: Dictionary in plans:
			if not check(play(primary, origin, slot, id, plan), id + " " + str(plan.choices)): return false
			for other: String in stable:
				if not check(FileAccess.get_sha256(other) == stable[other], "unchanged main, replay or sibling " + other.get_file()): return false
		stable[slot] = FileAccess.get_sha256(slot)
		print("PERSONAL ", covenant, " ", id, " routes=", plans.size())
	return check(primary.campaign.snapshot() == origin and FileAccess.get_sha256(source) == main_hash, "source unchanged")

# Build expected histories independently of Story.current/advance/choose.
func allows(item: Dictionary, flags: Dictionary) -> bool:
	for key: String in item.get("when", {}):
		if flags[key] != item.when[key]: return false
	return true

func enumerate(graph: Dictionary, node_id: String, flags: Dictionary, answers: Dictionary, history: Array, plans: Array[Dictionary]) -> void:
	var node: Dictionary = graph.nodes[node_id]
	match node.type:
		"dialogue":
			for line: Dictionary in node.lines:
				if allows(line, flags): history.append(line.id)
			enumerate(graph, node.next, flags, answers, history, plans)
		"choice":
			for option: Dictionary in node.options:
				if not allows(option, flags): continue
				var choices := answers.duplicate()
				choices[node_id] = option.id
				enumerate(graph, option.next, flags.merged(option.get("set", {}), true), choices, history + [node.prompt, option.text], plans)
		"end":
			plans.append({"choices":answers, "flags":flags, "history":history, "node":node_id, "ending":node.ending})
		_:
			check(false, "unexpected personal scene " + node_id)

func resume(slot: Session) -> Session:
	var fresh := Session.new(slot.store.path, slot.personal_id)
	if not check(fresh.load_campaign().ok and fresh.campaign.snapshot() == slot.campaign.snapshot(), "exact independent reload " + slot.personal_id): return null
	reloads += 1
	return fresh

func play(primary: Session, origin: Dictionary, path: String, id: String, plan: Dictionary) -> bool:
	var slot := Session.new(path, id)
	if not check(slot.start_from(primary).ok and slot.campaign.origin == origin, "restart from frozen ending"): return false
	for step: int in range(plan.history.size() + 1):
		var page: Dictionary = slot.current()
		if page.type == "dialogue":
			if not check(slot.campaign.story.advance(page.revision).ok, "advance " + page.line_id): return false
			continue
		if not check(slot.save().ok, "persist " + page.node): return false
		slot = resume(slot)
		if slot == null: return false
		if page.type == "choice":
			var result: Dictionary = slot.choose(plan.choices.get(page.node, ""), slot.token())
			if not check(result.ok and result.get("saved", false), "choose and autosave " + page.node): return false
			slot = resume(slot)
			if slot == null: return false
			continue
		if not check(page.type == "end" and page.node == plan.node and page.ending == plan.ending and page.next_chapter.is_empty(), "expected ending"): return false
		var state: Dictionary = slot.campaign.story.state
		if not check(state.flags == plan.flags and state.decisions == plan.choices and state.history == plan.history, "exact branch consequences and read lines"): return false
		var entry: Dictionary = Session.personal_entry(primary, id)
		if not check(entry.ok and entry.resumable and entry.completed and entry.choices == plan.choices and entry.origin_ending == primary.current().ending and slot.campaign.origin == origin, "completed archive entry retains origin"): return false
		routes.append({"covenant":state.flags.covenant, "chapter":id, "choices":plan.choices, "ending":page.ending, "history":state.history.size()})
		return true
	return check(false, "route exceeded expected history length")
