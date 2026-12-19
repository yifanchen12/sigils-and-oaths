extends SceneTree
## Mount the release PCK with --script and pass a report directory plus three earned saves.
## Only count the displayed text of seen dialogue and ending pages. Do not count routes twice.
const Campaign = preload("res://scripts/campaign.gd")
const Story = preload("res://scripts/story_view.gd")
var unique_paragraphs := {}
var sentences := {}
var finals := {}
var reports: Array[Dictionary] = []
var checks := 0
var failures := 0
var target: String
var view: Story
var stretcher_seen := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 6: push_error(description)
	return ok

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not check(args.size() == 4, "Pass output directory, then three distinct completed main saves"):
		quit(2)
		return
	target = args[0]
	var game: Control = preload("res://scenes/main.tscn").instantiate()
	game.campaign_session = preload("res://scripts/campaign_session.gd").new("user://reading-suite.json")
	game.deck_store = preload("res://scripts/deck_store.gd").new("user://reading-deck.json")
	game.settings_store = preload("res://scripts/settings_store.gd").new("user://reading-preferences.json")
	root.add_child(game)
	current_scene = game
	await settle()
	game.audio.stop_playback()
	game.council.hide()
	view = game.story_view
	for i: int in range(1, args.size()):
		await read_route(args[i])
	var total := length_of(unique_paragraphs)
	check(finals.size() == 3, "three distinct endings")
	check(stretcher_seen, "physical stretcher visible in earned history")
	check(total >= 100000, "100,000 Han characters across displayed paragraphs")
	check(length_of(sentences) >= 100000, "100,000 Han characters after exact sentence deduplication")
	var result := {"scope": "Ordered exact matches against the in-game RichTextLabel after opening read history. Only dialogue and ending body text. Han-only normalization before exact deduplication. Sentence boundary sensitivity uses Chinese sentence terminators and newlines.",
		"routes": reports, "unique_paragraphs": unique_paragraphs.size(), "unique_han": total,
		"unique_sentences": sentences.size(), "sentence_han": length_of(sentences), "checks": checks, "failures": failures}
	var file := FileAccess.open(target.path_join("reading.json"), FileAccess.WRITE)
	if file == null: quit(2); return
	file.store_string(JSON.stringify(result, "  ", true, true))
	file.close()
	print("EARNED READING %d CHECKS | %d FAILURES | PARAGRAPH HAN %d | SENTENCE HAN %d" % [checks, failures, total, length_of(sentences)])
	quit(0 if failures == 0 else 1)

func length_of(entries: Dictionary) -> int:
	var total := 0
	for key: String in entries: total += key.length()
	return total

func normalize(text: String) -> String:
	var han := ""
	var sentence := ""
	for i: int in text.length():
		var cp := text.unicode_at(i)
		if (cp >= 0x3400 and cp <= 0x4dbf) or (cp >= 0x4e00 and cp <= 0x9fff) or (cp >= 0x20000 and cp <= 0x2ebef):
			han += text[i]
			sentence += text[i]
		elif text[i] in ["。", "！", "？", "…", "\n"] and not sentence.is_empty():
			sentences[sentence] = true
			sentence = ""
	if not sentence.is_empty(): sentences[sentence] = true
	return han

func settle() -> void:
	for i: int in 6: await process_frame

func read_route(path: String) -> void:
	var digest := FileAccess.get_sha256(path)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var campaign := Campaign.new()
	if not check(campaign.restore(data.progress).ok and campaign.story.current().type == "end", "earned ending"): return
	var before := campaign.snapshot()
	var history := campaign.backlog()
	var ending: String = history.back().id
	finals[ending] = true
	var eligible := {}
	for chapter: Dictionary in campaign.index.chapters:
		var graph: Dictionary = campaign._source(chapter.id).source
		for node: Dictionary in graph.nodes.values():
			if node.type == "end": eligible[chapter.id + "|" + node.text] = true
			elif node.type == "dialogue":
				for line: Dictionary in node.lines: eligible[chapter.id + "|" + line.id] = true
	var route := {}
	var sizes: Array[Dictionary] = []
	for percent: int in [100, 130]:
		root.size = Vector2i(1920, 1080) if percent == 100 else Vector2i(1008, 672)
		view.set_reading_size(percent)
		view.open(campaign.story.current(), {}, {}, history, "", false)
		await settle()
		view.backlog_button.grab_focus()
		for down: bool in [true, false]:
			var event := InputEventKey.new()
			event.keycode = KEY_ENTER
			event.pressed = down
			root.push_input(event, true)
		await settle()
		var label: RichTextLabel = view.text_body
		if not check(view.showing_history and label.is_visible_in_tree(), "keyboard opens visible read history"): return
		var shown := label.get_parsed_text()
		var nav := view.history_nav
		check(nav.chapter.item_count == 18, "index has only eighteen read chapters")
		check(root.get_visible_rect().encloses(nav.latest.get_global_rect()), "toolbar fits viewport")
		check(nav.query.text.is_empty() and nav.found.is_empty(), "history starts with no previous search")
		var position := 0
		var chapters := {}
		var count := 0
		for entry: Dictionary in history:
			if not eligible.has(entry.chapter_id + "|" + entry.id): continue
			var body := str(entry.text)
			var start := shown.find(body, position)
			if not check(start >= position and not body.is_empty(), "unavailable passage " + entry.id): continue
			position = start + body.length()
			if entry.id == "c08.rope.saltlane.school" and percent == 100 and not stretcher_seen:
				stretcher_seen = check(body.contains("红灯担架"), "chapter eight uses the original noun")
				nav.query.text = "红灯担架"
				nav.query.text_changed.emit(nav.query.text)
				nav.query.grab_focus()
				await press(KEY_ENTER)
				await settle()
				check(nav.selected >= 0 and nav.found[nav.selected] == start + body.find(nav.query.text), "search finds exact noun")
				check(label.get_parsed_text() == shown, "highlight keeps prose literal")
				check(on_screen(label, start + body.find("红灯担架")), "search scrolls match into view")
				if DisplayServer.get_name() != "headless":
					await RenderingServer.frame_post_draw
					var image := root.get_texture().get_image()
					check(image.save_png(target.path_join("school-history.png")) == OK, "record school passage")
			if not chapters.has(entry.chapter_id):
				var item := chapters.size()
				var offset: int = nav.chapter.get_item_metadata(item)
				check(shown.substr(offset).begins_with("—— %s ——" % entry.chapter), "heading points to correct text")
				nav.chapter.item_selected.emit(item)
				await process_frame
				check(on_screen(label, start), "scroll to " + entry.chapter_id)
				check(nav.chapter.text == entry.chapter, "chapter picker names the destination")
			chapters[entry.chapter_id] = true
			if percent == 100:
				var han := normalize(shown.substr(start, body.length()))
				if not han.is_empty():
					unique_paragraphs[han] = true
					route[han] = true
			count += 1
		check(chapters.size() == 18, "all chapters presented")
		check(position == shown.length(), "last eligible entry is also the final visible text")
		var scrollbar := label.get_v_scroll_bar()
		nav.query.text = "艾琳"
		nav.query.text_changed.emit(nav.query.text)
		nav.next.grab_focus()
		await press(KEY_ENTER)
		check(nav.found.size() > 1 and nav.selected == 0, "search starts at first mention")
		nav.previous.grab_focus()
		await press(KEY_ENTER)
		check(nav.selected == nav.found.size() - 1 and on_screen(label, nav.found[-1]), "previous wraps to final mention")
		nav.next.grab_focus()
		await press(KEY_ENTER)
		check(nav.selected == 0 and on_screen(label, nav.found[0]), "next wraps to first mention")
		nav.latest.grab_focus()
		await press(KEY_ENTER)
		await settle()
		check(nav.query.text.is_empty() and label.get_parsed_text() == shown, "latest restores full literal history")
		check(scrollbar.value > 0 and absf(scrollbar.value + scrollbar.page - scrollbar.max_value) < 2, "scroll to earned ending")
		check(root.get_visible_rect().encloses(label.get_global_rect()), "text body fits window")
		sizes.append({"percent": percent, "width": root.size.x, "height": root.size.y, "chapters": chapters.size(), "shown_entries": count, "lines": label.get_line_count()})
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			check(image.save_png(target.path_join("%s-%d.png" % [ending, percent])) == OK, "record proof image")
	check(campaign.snapshot() == before and digest == FileAccess.get_sha256(path), "no profile mutation")
	reports.append({"save_sha256": digest, "ending": ending, "paragraphs": route.size(), "han": length_of(route), "layouts": sizes})

func press(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event, true)
	await settle()

func on_screen(label: RichTextLabel, offset: int) -> bool:
	var bar := label.get_v_scroll_bar()
	var top := label.get_line_offset(label.get_character_line(offset))
	return top >= bar.value - 2 and top < bar.value + bar.page
