extends SceneTree

const Campaign = preload("res://scripts/campaign.gd")
const StoryView = preload("res://scripts/story_view.gd")
const ReplayView = preload("res://scripts/chapter_replay_view.gd")
const Cards = preload("res://data/cards.tres")
const FIXTURE := "res://tests/fixtures/v048-completed-main.json"

var checks: int = 0
var failures: int = 0
var proof_dir: String = ""
var completed_save: String = FIXTURE
var proof_frames: Array[Dictionary] = []

func _initialize() -> void: call_deferred("run")

func check(value: bool, label: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		push_error(label)
	return value

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--proof-dir="): proof_dir = argument.trim_prefix("--proof-dir=")
		elif argument.begins_with("--completed-save="): completed_save = argument.trim_prefix("--completed-save=")
	if completed_save != FIXTURE and not completed_save.is_absolute_path():
		check(false, "an external completed save uses an absolute path")
		quit(1); return
	if not proof_dir.is_empty():
		if not check(proof_dir.is_absolute_path() and DisplayServer.get_name() != "headless", "proof capture requires an absolute output path and native renderer"):
			quit(1); return
		if not check(DirAccess.make_dir_recursive_absolute(proof_dir) == OK, "create isolated proof output directory"):
			quit(1); return
	var campaign = Campaign.new()
	if not check(campaign.start().ok, "start the real first chapter"): quit(1); return
	for step: int in range(8): campaign.story.advance(campaign.story.current().revision)
	var saved: Dictionary = campaign.snapshot()
	var history: Array[Dictionary] = campaign.backlog()
	check(history.map(func(row: Dictionary): return row.id) == saved.story.history, "only actual read line IDs appear, in their saved order")
	check(history[0].speaker_id == "narrator" and history[0].speaker == "旁白", "the authored narrator remains the narrator")
	check(history[2].id == "c01.a03" and history[2].speaker_id == "warden" and history[2].speaker == "艾琳", "the opening direct command retains its actual speaker")
	check(history[4].speaker_id == "courier" and history[4].speaker == campaign.story.graph.speakers.courier, "an NPC speaker does not require a portrait or player-card identity")
	check(history[7].speaker_id == "cavalry" and history[7].speaker == "莉希", "later direct dialogue retains its own speaker")
	check(campaign.snapshot() == saved, "deriving speaker and chapter labels does not alter saved progress")
	history[2].speaker = "changed"
	check(campaign.backlog()[2].speaker == "艾琳", "derived metadata cannot mutate the source graph")
	var restored = Campaign.new()
	check(restored.restore(saved).ok and restored.snapshot() == saved, "the unchanged save schema restores the original cursor and history")
	check(restored.backlog() == campaign.backlog(), "speaker metadata is reconstructed after restore")

	var view = StoryView.new()
	root.add_child(view)
	var replay = ReplayView.new()
	root.add_child(replay)
	await process_frame
	view.open(campaign.story.current(), {}, {}, campaign.backlog(), "", false)
	view._toggle_history()
	check(view.text_body.text.contains("艾琳：\n" + campaign.story.graph.strings["c01.a03"]), "the reader can attribute the command to Eileen")
	check(view.text_body.text.contains("旁白：\n" + campaign.story.graph.strings["c01.a01"]), "narration remains explicitly attributed without rewriting its prose")
	check(not view.text_body.text.contains(campaign.story.current().text), "the current unread paragraph is not appended to history")

	var fixture_bytes: PackedByteArray = FileAccess.get_file_as_bytes(completed_save)
	var fixture: Dictionary = JSON.parse_string(fixture_bytes.get_string_from_utf8())
	var completed = Campaign.new()
	if not check(completed.restore(fixture.progress).ok, "the released completed save still restores"): quit(1); return
	var completed_state: Dictionary = completed.snapshot()
	var complete_history: Array[Dictionary] = completed.backlog()
	view.open(completed.story.current(), {}, {}, complete_history, "", false)
	view._toggle_history()
	var previous_position: int = -1
	for chapter: Dictionary in completed.index.chapters:
		var heading: String = "—— %s ——" % chapter.title
		var position: int = view.text_body.text.find(heading)
		check(position > previous_position and view.text_body.text.count(heading) == 1, "one chronological divider for " + chapter.id)
		previous_position = position
	check(complete_history.back().id == completed.story.graph.nodes[completed.story.state.node].text and complete_history.back().speaker.is_empty(), "the earned final page is retained without inventing a dialogue speaker")
	check(completed.snapshot() == completed_state, "reading all eighteen chapters preserves the completed route")

	for choice: String in ["runner", "screen"]:
		var fork: Dictionary = completed.replay_from("chapter_17")
		if not check(fork.ok, "fork the already earned chapter for " + choice): continue
		var branch: RefCounted = fork.campaign
		while branch.story.current().type == "dialogue": branch.story.advance(branch.story.current().revision)
		if not check(branch.story.current().node == "kit", "reach the original chapter seventeen choice"): continue
		view.open(branch.story.current(), {}, {}, branch.backlog(), "", false)
		var card_id: String = "march" if choice == "runner" else "oath_ward"
		var new_name: String = Cards.find(card_id).name
		var old_name: String = "疾行军令" if choice == "runner" else "回誓屏障"
		var option_index: int = 0 if choice == "runner" else 1
		var button_text: String = view.actions.get_child(option_index).text
		check(button_text.contains(new_name) and not button_text.contains(old_name), "choice button uses the current card name for " + choice)
		branch.story.choose(choice, branch.story.current().revision)
		var branch_state: Dictionary = branch.snapshot()
		var chosen: Dictionary = branch.backlog().back()
		check(chosen.id == "c17.kit." + choice and chosen.text.contains(old_name) and chosen.speaker.is_empty(), "the authored choice record and its lack of dialogue speaker remain intact")
		view.open(branch.story.current(), {}, branch.scenario(), branch.backlog(), "", false)
		view._toggle_history()
		check(view.text_body.text.contains(button_text) and not view.text_body.text.contains(old_name), "history matches the selected visible option for " + choice)
		check(branch.snapshot() == branch_state, "renaming displayed history leaves the branch state unchanged")

	var entries: Array[Dictionary] = completed.replay_chapters()
	replay.open(entries, "", false, "")
	replay._select(16)
	var earned_kit: String = fixture.progress.completed[16].story.decisions.kit
	check(earned_kit in ["runner", "screen"], "completed save records a valid chapter seventeen kit")
	var earned_card := "march" if earned_kit == "runner" else "oath_ward"
	var legacy_name := "疾行军令" if earned_kit == "runner" else "回誓屏障"
	var replay_text: String = replay.detail.get_parsed_text()
	check(replay_text.contains(Cards.find(earned_card).name) and not replay_text.contains(legacy_name), "chapter replay names the card earned on the saved route: " + earned_kit)
	check(completed.snapshot() == completed_state and FileAccess.get_file_as_bytes(completed_save) == fixture_bytes, "viewing choices does not change the legacy save or main route")

	var literal := "[b]保留括号[/b]"
	var label := "[color=red]署名[/color]"
	view.open(campaign.story.current(), {}, {}, [{"text": literal, "speaker": label, "chapter": "括号章节"}], "", false)
	view._toggle_history()
	check(view.text_body.get_parsed_text().contains(label + "：\n" + literal), "speaker names and prose render bracket text literally")
	var presentation_entry: Dictionary = entries[16].duplicate(true)
	presentation_entry.decisions = PackedStringArray([literal])
	presentation_entry.end_text = literal + " 红灯担架 「疾行军令」"
	replay.open([presentation_entry], "", false, "")
	check(replay.detail.get_parsed_text().contains(literal + " 红灯担架 「" + Cards.find("march").name + "」"), "replay keeps prose literal and resolves quoted card references")
	var stretcher: String = completed._source("chapter_08").source.strings["c08.rope.saltlane.school"]
	view.open(campaign.story.current(), {}, {}, [{"text": stretcher, "speaker": "旁白", "chapter": "学堂"}], "", false)
	view._toggle_history()
	check(view.text_body.get_parsed_text().contains(stretcher), "chapter eight keeps the physical red lantern stretcher in narration")

	if not proof_dir.is_empty(): await capture_native_reading(view, replay, campaign, completed, earned_card)
	view.queue_free()
	replay.queue_free()
	await process_frame
	print("STORY BACKLOG: %d CHECKS | %d FAILURES" % [checks, failures])
	quit(0 if failures == 0 else 1)

func settle() -> void:
	for frame: int in range(3): await process_frame

func scroll_to_text(label: RichTextLabel, text: String, context_lines: int = 0) -> void:
	await settle()
	var position: int = label.get_parsed_text().find(text)
	if not check(position >= 0, "the captured reading location exists in actual history"): return
	label.scroll_to_line(maxi(0, label.get_character_line(position) - context_lines))
	await settle()

func capture(name: String, expected_pixels: Vector2i) -> void:
	await settle()
	await RenderingServer.frame_post_draw
	var picture: Image = root.get_texture().get_image()
	if not check(picture != null and picture.get_size() == expected_pixels, "native window pixels match " + name): return
	var path: String = proof_dir.path_join(name + ".png")
	if check(picture.save_png(path) == OK, "save native reading proof " + name):
		proof_frames.append({"file": name + ".png", "width": picture.get_width(), "height": picture.get_height(), "sha256": FileAccess.get_sha256(path)})

func capture_native_reading(view: StoryView, replay: ReplayView, beginning: RefCounted, completed: RefCounted, earned_card: String) -> void:
	var saved: Dictionary = completed.snapshot()
	# Only the supplied output directory is written. Campaign fixtures are read
	# into memory; no CampaignStore, settings, or user save slot is opened here.
	root.size = Vector2i(1920, 1080)
	replay.hide()
	view.set_reading_size(100)
	view.open(beginning.story.current(), {}, {}, beginning.backlog(), "已读记录 · 源自当前章节实际游标", false)
	view._toggle_history()
	await scroll_to_text(view.text_body, "艾琳：", 4)
	await capture("01-history-speakers", Vector2i(1920, 1080))

	view.open(completed.story.current(), {}, {}, completed.backlog(), "已读记录 · 已完成战役存档", false)
	view._toggle_history()
	await scroll_to_text(view.text_body, "—— %s ——" % completed.index.chapters[1].title, 3)
	await capture("02-completed-cross-chapter", Vector2i(1920, 1080))
	await scroll_to_text(view.text_body, "开局手牌加入「%s」" % Cards.find(earned_card).name, 3)
	await capture("03-history-current-card-name", Vector2i(1920, 1080))

	view.hide()
	replay.set_reading_size(100)
	var entries: Array[Dictionary] = completed.replay_chapters()
	replay.open(entries, "分支存档 · 验收未创建", false, "展示主线已完成存档中的实际抉择")
	replay.chapters.select(16)
	replay._select(16)
	await capture("04-replay-current-card-name", Vector2i(1920, 1080))

	# Resize the actual Window with the project's canvas_items/expand mapping.
	root.size = Vector2i(1008, 700)
	replay.hide()
	view.set_reading_size(130)
	view.open(beginning.story.current(), {}, {}, beginning.backlog(), "已读记录 · 阅读字号 130%", false)
	view._toggle_history()
	await scroll_to_text(view.text_body, "艾琳：", 2)
	await capture("05-small-130-speakers", Vector2i(1008, 700))
	view.open(completed.story.current(), {}, {}, completed.backlog(), "已读记录 · 阅读字号 130%", false)
	view._toggle_history()
	await scroll_to_text(view.text_body, "—— %s ——" % completed.index.chapters[1].title, 3)
	await capture("06-small-130-cross-chapter", Vector2i(1008, 700))
	view.hide()
	replay.set_reading_size(130)
	replay.open(entries, "分支存档 · 验收未创建", false, "阅读字号 130% · 主线实际抉择")
	replay.chapters.select(16)
	replay._select(16)
	await capture("07-small-130-replay", Vector2i(1008, 700))
	check(completed.snapshot() == saved, "native proof leaves the earned campaign and its original history unchanged")
	var report := {"scope": "Native reading proof from authored first-chapter actions and the released completed-main save; no campaign store writes", "fixture": FIXTURE if completed_save == FIXTURE else "external completed save", "fixture_sha256": FileAccess.get_sha256(completed_save), "renderer": DisplayServer.get_name(), "reading_sizes": [100, 130], "screenshots": proof_frames, "checks": checks, "failures": failures}
	var output := FileAccess.open(proof_dir.path_join("story-backlog-proof.json"), FileAccess.WRITE)
	if check(output != null, "write isolated reading proof report"):
		report.checks = checks
		report.failures = failures
		output.store_string(JSON.stringify(report, "  ", true))
		output.close()
