extends "res://scripts/campaign.gd"
## A separate narrative journey anchored to a frozen, finished main campaign.

const MainCampaign = preload("res://scripts/campaign.gd")
# The original slot remains the default for existing callers and saves.
const ID: String = "personal_lorn_01"
const CHARACTERS: Dictionary = {ID: "sword", "personal_miri_01": "healer"}
const PERSONAL_INDEX: String = "res://data/personal_chapters.json"
const FACTS: Array[String] = ["camp_company", "harbor_shelter", "covenant"]
const ENDINGS: Dictionary = {"joint": "shared_lanterns", "split": "streams_apart", "hold": "quiet_reservoir"}
var personal_id: String = ID
var origin: Dictionary = {}

func _init(chapter_id: String = ID) -> void:
	personal_id = chapter_id
	index = {}
	error_message = ""
	if not CHARACTERS.has(chapter_id):
		error_message = "没有找到该人物篇章。"
		return
	if not FileAccess.file_exists(PERSONAL_INDEX):
		error_message = "人物篇章目录尚未就绪。"
		return
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(PERSONAL_INDEX))
	if not value is Dictionary or value.get("version") != 1 or not value.get("chapters") is Array or not value.get("scenarios") is Dictionary:
		error_message = "人物篇章目录无法读取。"
		return
	var chapters := {}
	for entry: Variant in value.chapters:
		if not entry is Dictionary or not entry.get("id") is String or not CHARACTERS.has(entry.id) or chapters.has(entry.id):
			error_message = "人物篇章目录无效。"
			return
		var expected_path: String = "res://data/narrative/chapters/" + entry.id + ".json"
		if entry.get("character_id") != CHARACTERS[entry.id] or entry.get("path") != expected_path or not entry.get("title") is String or entry.title.strip_edges().is_empty():
			error_message = "人物篇章目录无效。"
			return
		chapters[entry.id] = entry
	if chapters.size() != CHARACTERS.size() or not value.scenarios.is_empty():
		error_message = "人物篇章目录无效。"
		return
	# Each personal campaign has exactly one chapter, never a route into a sibling.
	index = {"version": 1, "chapters": [chapters[chapter_id]], "scenarios": {}}

func _source(chapter_id: String) -> Dictionary:
	var result: Dictionary = super._source(chapter_id)
	if not result.ok: return result
	var graph: Dictionary = result.source
	if graph.title != index.chapters[0].title:
		return {"ok": false, "message": "人物篇章标题与目录不一致。"}
	var inherits: Array = graph.get("inherits", [])
	if inherits.size() != FACTS.size() or not graph.get("optional_inherits", []).is_empty():
		return {"ok": false, "message": "人物篇章继承事实不完整。"}
	for fact: String in FACTS:
		if fact not in inherits: return {"ok": false, "message": "人物篇章缺少继承事实：" + fact}
	for node: Dictionary in graph.nodes.values():
		if node.type == "battle": return {"ok": false, "message": "这篇人物故事不包含战斗。"}
	return result

static func validate_origin(payload: Variant) -> Dictionary:
	if payload is Dictionary and payload.has("scope"):
		return {"ok": false, "message": "人物篇章只能承接主线结局。"}
	var main := MainCampaign.new()
	var result: Dictionary = main.restore(payload)
	if not result.ok: return result
	var page: Dictionary = main.story.current()
	if main.story.graph.id != "chapter_18" or main.completed_chapter_count() != 18 or page.type != "end":
		return {"ok": false, "message": "完成并保存主线终章后，可开启人物篇章。"}
	var covenant: String = str(main.story.state.flags.get("covenant", ""))
	if main.story.state.decisions.get("covenant") != covenant or ENDINGS.get(covenant, "") != page.ending:
		return {"ok": false, "message": "主线结局与誓约选择不一致。"}
	return {"ok": true, "campaign": main, "ending": page.ending, "ending_title": page.get("ending_title", "")}

func start(_chapter_id: String = ID) -> Dictionary:
	return {"ok": false, "message": "请从已保存的主线结局开启人物篇章。"}

func start_from(main_snapshot: Variant) -> Dictionary:
	var validated: Dictionary = validate_origin(main_snapshot)
	if not validated.ok: return validated
	var loaded: Dictionary = _source(personal_id)
	if not loaded.ok: return loaded
	var candidate: RefCounted = Story.new(loaded.source)
	var issue: String = _inherit(candidate, validated.campaign.story, false)
	if not issue.is_empty(): return {"ok": false, "message": issue}
	candidate._enter(candidate.graph.start)
	story = candidate
	origin = validated.campaign.snapshot()
	completed.clear()
	armory.clear()
	requisition = ""
	difficulty = Difficulty.STANDARD
	return {"ok": true}

func next_chapter() -> Dictionary:
	return {}

func armory_progress() -> int:
	return 0

func replay_chapters() -> Array[Dictionary]:
	return []

func replay_from(_chapter_id: String, _at_covenant: bool = false) -> Dictionary:
	return {"ok": false, "message": "请从人物档案重走独立篇章。"}

func snapshot() -> Dictionary:
	if story == null: return {}
	return {"scope": "personal", "personal_id": personal_id, "origin": origin.duplicate(true), "story": story.snapshot()}

func restore(payload: Variant) -> Dictionary:
	if not payload is Dictionary or payload.get("scope") != "personal" or payload.get("personal_id") != personal_id:
		return {"ok": false, "protected": true, "message": "存档不属于这篇人物故事，原文件已保留。"}
	for key: Variant in payload:
		if key not in ["scope", "personal_id", "origin", "story"]:
			return {"ok": false, "message": "人物篇章存档包含不支持的进度字段。"}
	var validated: Dictionary = validate_origin(payload.get("origin"))
	if not validated.ok: return validated
	var loaded: Dictionary = _source(personal_id)
	if not loaded.ok: return loaded
	var candidate: RefCounted = Story.new(loaded.source)
	var result: Dictionary = candidate.restore(payload.get("story"))
	if not result.ok: return result
	for fact: String in FACTS:
		if not payload.story.flags.has(fact): return {"ok": false, "message": "人物篇章缺少已保存的继承事实。"}
	var issue: String = _inherit(candidate, validated.campaign.story, true)
	if not issue.is_empty(): return {"ok": false, "message": issue}
	# This chapter has no battles: replay choices to validate that flags, read
	# lines and the cursor really belong to one coherent authored route.
	var replay: RefCounted = Story.new(loaded.source)
	_inherit(replay, validated.campaign.story, false)
	replay._enter(replay.graph.start)
	var target: Dictionary = candidate.snapshot()
	for step: int in range(loaded.source.strings.size() + loaded.source.nodes.size() + 1):
		var page: Dictionary = replay.current()
		if page.node == target.node and replay.snapshot().line_id == target.line_id:
			if replay.snapshot() != target: return {"ok": false, "message": "人物篇章的选择、已读内容或进度不一致。"}
			story = candidate
			origin = validated.campaign.snapshot()
			completed.clear()
			armory.clear()
			requisition = ""
			difficulty = Difficulty.STANDARD
			return {"ok": true}
		if page.type == "dialogue": result = replay.advance(page.revision)
		elif page.type == "choice": result = replay.choose(str(target.decisions.get(page.node, "")), page.revision)
		else: break
		if not result.ok: break
	return {"ok": false, "message": "人物篇章进度无法沿已保存的选择到达。"}
