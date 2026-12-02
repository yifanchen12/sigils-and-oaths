extends SceneTree
const Campaign = preload("res://scripts/campaign.gd")
const Memories = preload("res://scripts/character_archive.gd")
const Names = preload("res://scripts/card_names.gd")
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")

func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(label)

func verify_read_only(campaign: RefCounted) -> Dictionary:
	var before: Dictionary = campaign.snapshot()
	var data: Dictionary = Memories.build(campaign)
	var read: Dictionary = {}
	for row: Dictionary in campaign.backlog(): read[str(row.chapter_id) + ":" + str(row.id)] = row
	for scene: Dictionary in data.scenes.values():
		var heard: Dictionary = {}
		for line: Dictionary in scene.lines:
			var key: String = scene.chapter_id + ":" + line.id
			check(read.has(key), "scene line is already read: " + key)
			if read.has(key):
				check(line.text == Names.display_text(read[key].text) and line.speaker_id == read[key].speaker_id, "scene preserves authored text and speaker")
			if line.speaker_id != "narrator": heard[line.speaker_id] = line.speaker
		check(scene.participants.size() == heard.size(), "only actually read speaking participants appear")
		for person: Dictionary in scene.participants: check(heard.get(person.id) == person.name, "participant name comes from authored speaker")
	for person: Dictionary in data.profiles:
		var unlocked: bool = campaign.backlog().any(func(row: Dictionary) -> bool: return row.speaker_id == person.id)
		check(person.unlocked == unlocked, "character unlock requires a saved utterance: " + person.id)
		if not person.unlocked:
			check(person.title == "尚未结识的同伴" and person.portrait.is_empty() and person.scenes.is_empty() and person.last_line.is_empty() and person.companions.is_empty(), "unknown identity and future story remain concealed")
		for scene_id: String in person.scenes:
			check(data.scenes[scene_id].participants.any(func(row: Dictionary) -> bool: return row.id == person.id), "appearance requires actual speech in that scene")
	check(campaign.snapshot() == before, "building memories preserves every save field")
	return data

func run() -> void:
	var empty: Dictionary = Memories.build(null)
	check(empty.unlocked_count == 0 and empty.profiles.size() == 9 and empty.scenes.is_empty(), "no save exposes no character or scene")
	var campaign = Campaign.new()
	check(campaign.start().ok, "start ordinary campaign")
	var initial: Dictionary = verify_read_only(campaign)
	check(initial.unlocked_count == 0, "first current but unread page grants no memory")
	for i: int in range(3): campaign.story.advance(campaign.story.current().revision)
	var three: Dictionary = verify_read_only(campaign)
	check(three.unlocked_count == 1 and Memories.profile(three, "warden").unlocked, "only Eileen has been heard after the first three pages")
	check(not Memories.profile(three, "cavalry").unlocked, "a character later in the same scene is still hidden")
	var first_scene: Dictionary = three.scenes.values()[0]
	check(first_scene.lines.size() == 3 and first_scene.participants.size() == 1, "same-scene future paragraphs and participants remain hidden")
	for i: int in range(5): campaign.story.advance(campaign.story.current().revision)
	var eight: Dictionary = verify_read_only(campaign)
	var warden: Dictionary = Memories.profile(eight, "warden")
	check(Memories.profile(eight, "cavalry").unlocked, "newly read companion becomes available")
	check(warden.companions.has("courier") and warden.companions.has("cavalry"), "known NPC and companion co-presence follows actual read lines")
	check(not warden.companions.has("pyromancer"), "future scene speakers are not projected into a relationship")
	var before: Dictionary = campaign.snapshot()
	var restored = Campaign.new()
	check(restored.restore(before).ok and Memories.build(restored) == eight, "same save reconstructs identical memories without a schema change")
	eight.scenes.values()[0].lines[0].text = "altered"
	check(Memories.build(campaign).scenes.values()[0].lines[0].text != "altered", "derived mutable view data cannot alter authored story")
	var completed_save: String = "res://tests/fixtures/v048-completed-main.json"
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--completed-save="): completed_save = argument.trim_prefix("--completed-save=")
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(completed_save))
	var completed = Campaign.new()
	check(completed.restore(fixture.progress).ok, "released completed save restores")
	var complete: Dictionary = verify_read_only(completed)
	check(complete.unlocked_count == 9, "all nine authored protagonist identities are supported")
	check(Memories.profile(complete, "warden").chapters.size() == 18, "eighteen read chapters remain reachable by character")
	var fork: Dictionary = completed.replay_from("chapter_17")
	check(fork.ok, "existing independent chapter replay remains available")
	var branch: Dictionary = verify_read_only(fork.campaign)
	check(not branch.scenes.values().any(func(row: Dictionary) -> bool: return row.chapter_id in ["chapter_17", "chapter_18"]), "fresh replay branch excludes future memories from main completion")
	check(Memories.build(completed) == complete, "branch inspection leaves main memories intact")
	print("CHARACTER ARCHIVE: %d CHECKS | %d FAILURES" % [checks, failures])
	quit(0 if failures == 0 else 1)
