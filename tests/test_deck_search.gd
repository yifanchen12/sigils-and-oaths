extends SceneTree
## Exercises the real deck editor and its signals without touching a player's deck.

const MainScene = preload("res://scenes/main.tscn")
const Store = preload("res://scripts/deck_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Session = preload("res://scripts/campaign_session.gd")
const CATALOG = preload("res://data/cards.tres")
const DECKS = preload("res://data/decks.tres")
var checks: int = 0
var failures: int = 0
var editor: DeckEditor
var host: Control
var save_path: String
var proof_dir: String = "user://deck-search-proof"

func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--proof-dir="): proof_dir = argument.trim_prefix("--proof-dir=")
	call_deferred("run")
	create_timer(90).timeout.connect(func() -> void: push_error("Deck search test timed out"); quit(2))

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + message)

func settle() -> void:
	for frame: int in range(3): await process_frame

func visible_ids() -> Array[String]:
	var result: Array[String] = []
	for id: String in editor.rows:
		if editor.rows[id].cell.visible: result.append(id)
	return result

func search(query: String) -> void:
	editor.search_input.text = query
	editor.search_input.text_changed.emit(query)

func choose(option: OptionButton, index: int) -> void:
	option.select(index)
	option.item_selected.emit(index)

func select_type(kind: String) -> void:
	editor.filter_buttons[kind].button_pressed = true
	editor.filter_buttons[kind].pressed.emit()

func key(code: Key, unicode_value: int = 0, ctrl: bool = false) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.unicode = unicode_value
		event.ctrl_pressed = ctrl
		event.pressed = pressed
		# Enter through the host viewport so its embedded Window receives input.
		root.push_input(event, true)
	await settle()

func count_matches_display() -> void:
	check(editor.results_label.text == "显示 %d / %d" % [visible_ids().size(), editor.rows.size()], "result count describes currently visible cards")
	check(editor.empty_label.visible == visible_ids().is_empty(), "empty explanation follows actual results")

func photograph(filename: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(proof_dir))
	check(root.get_texture().get_image().save_png(proof_dir.path_join(filename)) == OK, "capture " + filename)

func check_native_resizing() -> void:
	if DisplayServer.get_name() == "headless": return
	for physical_size: Vector2i in [Vector2i(1920, 1080), Vector2i(1008, 700), Vector2i(1440, 1000)]:
		DisplayServer.window_set_size(physical_size)
		await settle()
		await settle()
		await settle()
		var bounds := Rect2(Vector2.ZERO, Vector2(editor.size))
		for control: Control in [editor.search_input, editor.included_only, editor.clear_filters_button, editor.results_label, editor.set_choice, editor.cost_choice, editor.get_ok_button(), editor.get_cancel_button()]:
			check(bounds.encloses(control.get_global_rect()), "editor control fits resized window: " + control.get_class())
		var frame := Rect2(Vector2(editor.position) - Vector2(2, 36), Vector2(editor.size) + Vector2(4, 38))
		check(root.get_visible_rect().encloses(frame), "editor including title fits physical resized window")
		check(editor.search_input.size.x >= 200, "search keeps a readable width")
		search("铁壁援护")
		editor.included_only.button_pressed = true
		await settle()
		await photograph("deck-search-%dx%d.png" % [physical_size.x, physical_size.y])
		if physical_size.x == 1008:
			search("不存在的卡牌关键词")
			await settle()
			check(bounds.encloses(editor.empty_label.get_global_rect()), "empty explanation fits the small editor")
			await photograph("deck-search-empty-small.png")
	editor.clear_filters_button.pressed.emit()
	await settle()
	await photograph("36-deck-workshop.png")

func run() -> void:
	root.size = Vector2i(1440, 1000)
	root.gui_embed_subwindows = true
	save_path = "user://test-deck-search-%d.json" % OS.get_process_id()
	host = MainScene.instantiate()
	host.deck_store = Store.new(save_path)
	host.settings_store = Settings.new(save_path + ".settings.cfg")
	host.campaign_session = Session.new(save_path + ".campaign.json")
	root.add_child(host)
	current_scene = host
	await settle()
	host.set_process(false)
	host._new_match(65)
	host.council.hide()
	editor = host.deck_editor
	editor.open_deck(DECKS.find("balanced"))
	await settle()
	check(editor.visible, "editor opens for the preset")
	check(editor.rows.size() == CATALOG.cards.size() - 1 and not editor.rows.has("initiative"), "generated-only card is excluded from construction")
	check(visible_ids().size() == editor.rows.size(), "fresh editor shows every constructible card")
	check(editor.search_input.clear_button_enabled, "search has an inline clear button")
	count_matches_display()
	await check_native_resizing()
	var unchanged: Dictionary = editor.draft.duplicate(true)

	search("折锋芙蕾")
	check(visible_ids() == ["spear"], "search locates a punctuated card name")
	count_matches_display()
	search("铁壁援护")
	var spear_count: int = 0
	for card: Dictionary in CATALOG.cards:
		if card.type == "unit" and card.kind == "spear": spear_count += 1
	check(visible_ids().size() == spear_count and spear_count > 1, "inherited active skill discovers every spear card")
	for id: String in visible_ids(): check(editor.rows[id].card.kind == "spear", "skill results contain spear cards only")
	search("一线 焚星")
	check(visible_ids() == ["bolt"], "multiple words combine in a name search")
	search("不存在的卡牌关键词")
	check(visible_ids().is_empty() and editor.empty_label.text.contains("清除筛选"), "empty results explain how to recover")
	count_matches_display()

	editor.clear_filters_button.pressed.emit()
	var source_card: Dictionary = {}
	for card: Dictionary in CATALOG.cards:
		if card.type == "unit" and card.get("set_id", "") != "":
			source_card = card
			break
	check(not source_card.is_empty(), "source-filter fixture exists")
	select_type("unit")
	for index: int in range(editor.set_choice.item_count):
		if editor.set_choice.get_item_metadata(index) == source_card.set_id: choose(editor.set_choice, index)
	choose(editor.cost_choice, editor.cost_choice.get_item_index(int(source_card.cost)))
	search(str(source_card.name))
	check(visible_ids() == [str(source_card.id)], "name, source, cost and type filters compose")
	select_type("trap")
	check(visible_ids().is_empty(), "incompatible type makes the combined result empty")
	check(editor.draft == unchanged, "searching and combining filters never alter the deck")
	count_matches_display()
	editor.clear_filters_button.pressed.emit()
	check(editor.selected_kind == "all" and editor.set_choice.selected == 0 and editor.cost_choice.selected == 0 and editor.search_input.text.is_empty(), "clear filters resets all fields")
	check(editor.draft == unchanged, "clearing filters preserves edited counts")

	editor.included_only.button_pressed = true
	check(visible_ids().size() == unchanged.size(), "included-only shows each card present in the deck")
	check(editor.rows.spear.cell.visible and not editor.rows[source_card.id].cell.visible, "included-only hides absent source cards")
	search("芙蕾")
	check(visible_ids() == ["spear"], "included-only combines with search")
	for copy: int in range(int(unchanged.spear)):
		editor.rows.spear.minus.pressed.emit()
	check(int(editor.draft.spear) == 0 and visible_ids().is_empty(), "removing the final copy immediately removes its filtered card")
	check(editor.empty_label.text.contains("仅看已编入"), "included-only empty state explains the active restriction")
	count_matches_display()
	editor.included_only.button_pressed = false
	check(visible_ids() == ["spear"], "disabling included-only restores the addable card")
	editor.rows.spear.plus.pressed.emit()
	editor.included_only.button_pressed = true
	check(int(editor.draft.spear) == 1 and visible_ids() == ["spear"], "adding a card immediately appears in included-only results")
	editor.rows.spear.minus.pressed.emit()
	check(visible_ids().is_empty(), "removal refreshes repeated edits")
	editor.source_choice.select(1)
	editor.copy_button.pressed.emit()
	check(editor.draft == DECKS.decks[1].cards, "copying a preset replaces only the draft counts")
	check(visible_ids() == ["spear"] and editor.search_input.text == "芙蕾" and editor.included_only.button_pressed, "copied preset immediately refreshes current filters")
	count_matches_display()

	search("")
	editor.search_input.grab_focus()
	await key(KEY_NONE, "芙".unicode_at(0))
	await key(KEY_NONE, "蕾".unicode_at(0))
	check(editor.search_input.text == "芙蕾" and visible_ids() == ["spear"], "real Unicode input reaches the editor and filters cards")
	editor.copy_button.grab_focus()
	await key(KEY_F, 0, true)
	check(editor.search_input.has_focus() and editor.search_input.get_selected_text() == "芙蕾", "Ctrl+F focuses and selects the current query inside the dialog")
	editor.hide()
	editor.search_input.release_focus()
	await key(KEY_F, 0, true)
	check(not editor.search_input.has_focus(), "hidden editor does not capture the search shortcut")
	editor.open_deck(DECKS.find("balanced"))
	await settle()
	check(editor.draft == unchanged and visible_ids().size() == editor.rows.size(), "reopening resets filters and restores the requested deck")
	check(not editor.included_only.button_pressed and editor.search_input.text.is_empty(), "reopening clears both query and included-only toggle")
	search("芙蕾")
	editor.included_only.button_pressed = true
	check(visible_ids() == ["spear"], "saving fixture keeps a filtered view active")
	editor.confirmed.emit()
	var saved: Dictionary = Store.new(save_path).load_deck()
	check(saved.ok and saved.definition.cards == unchanged, "saved deck contains the whole draft rather than the filtered list")
	check(not editor.visible, "successful save closes the dialog")
	host.audio.stop_playback()
	host.queue_free()
	await settle()
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(save_path + suffix): DirAccess.remove_absolute(save_path + suffix)
	for suffix: String in [".settings.cfg", ".campaign.json", ".campaign.json.bak", ".campaign.json.tmp"]:
		if FileAccess.file_exists(save_path + suffix): DirAccess.remove_absolute(save_path + suffix)
	print("DECK SEARCH CHECKS: %d | FAILURES: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
