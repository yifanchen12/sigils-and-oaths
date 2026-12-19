extends SceneTree
## Run the actual editor against a disposable deck slot at the minimum game size.

const Editor = preload("res://scripts/deck_editor.gd")
const Store = preload("res://scripts/deck_store.gd")
const GameTheme = preload("res://scripts/game_theme.gd")
const DECKS = preload("res://data/decks.tres")
var checks := 0
var failures := 0
var saves: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")
	create_timer(40).timeout.connect(func() -> void: push_error("Deck test timeout"); quit(2))

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func settle() -> void:
	for frame in range(5): await process_frame

func run() -> void:
	root.gui_embed_subwindows = true
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(1008, 672)
	var host := Control.new()
	root.add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var editor := Editor.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "sans-serif"])
	editor.theme = Theme.new()
	editor.theme.default_font = font
	GameTheme.apply(editor.theme)
	var path := "user://muster-deck-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	editor.store = Store.new(path)
	editor.deck_saved.connect(func(definition: Dictionary) -> void: saves.append(definition))
	host.add_child(editor)
	var balanced: Dictionary = DECKS.find("balanced")
	var owned: Dictionary = balanced.cards.duplicate()
	owned.onslaught = 1
	var old_deck: Dictionary = DECKS.find("assault")
	check(editor.store.save_deck(old_deck.cards).ok, "Seed a valid, currently unowned deck")
	var previous := FileAccess.get_sha256(path)
	editor.open_collection(editor.store.load_deck().definition, owned)
	await settle()
	check(editor.collection_mode and editor.visible, "Collection editor opens")
	check(editor.draft == balanced.cards and editor.status.text.contains("均衡"), "Explain fallback to a playable deck")
	check(editor.slot_index == 1 and editor.status.text.contains("原套牌仍保留"), "Use a free slot and tell the player the original deck is safe")
	check(editor.source_choice.is_item_disabled(1), "Unavailable preset is disabled")
	check(editor.owned_only.button_pressed and editor.rows.onslaught.cell.visible and not editor.rows.repulse.cell.visible, "Initial filter includes new acquisitions only alongside starter cards")
	check(editor.rows.onslaught.stock.text.contains("剩余 1"), "Available count is correct")
	var bounds := Rect2(Vector2.ZERO, Vector2(editor.size))
	var frame := Rect2(Vector2(editor.position) - Vector2(2, 36), Vector2(editor.size) + Vector2(4, 38))
	check(root.get_visible_rect().size == Vector2(1008, 672) and root.get_visible_rect().encloses(frame), "Dialog including title fits 1008 x 672: %s in %s" % [frame, root.get_visible_rect()])
	for item: Control in [editor.owned_only, editor.search_input, editor.reset_button, editor.results_label, editor.get_ok_button(), editor.get_cancel_button(), editor.status, editor.rows.sword.stock, editor.rows.sword.minus]:
		check(bounds.encloses(item.get_global_rect()), "Control fits: %s %s" % [item, item.get_global_rect()])
	check(editor.grid.columns == 3 and editor.search_input.size.x >= 200, "Small window uses three columns with a readable search box")
	editor.source_choice.select(1)
	editor.copy_button.pressed.emit()
	check(editor.draft == balanced.cards, "Programmatic preset copy cannot bypass availability")
	editor.rows.sword.minus.pressed.emit()
	editor.rows.onslaught.view.pressed.emit()
	check(editor.draft.onslaught == 1 and not editor.get_ok_button().disabled, "Card face adds the new acquisition")
	check(editor.rows.onslaught.stock.text.contains("剩余 0") and editor.rows.onslaught.plus.disabled, "Used copies update immediately")
	editor.rows.mage.minus.pressed.emit()
	editor.rows.onslaught.plus.pressed.emit()
	editor.rows.onslaught.view.pressed.emit()
	check(editor.draft.onslaught == 1 and editor._total() == 29, "Direct signals cannot exceed owned quantity")
	editor.search_input.text = editor.rows.repulse.card.name
	editor.search_input.text_changed.emit(editor.search_input.text)
	check(editor.empty_label.visible and editor.empty_label.text.contains("仅看已获"), "Search explains hidden cards")
	editor.owned_only.button_pressed = false
	check(editor.rows.repulse.cell.visible and editor.rows.repulse.view.disabled and editor.rows.repulse.plus.disabled, "Unowned card visible but locked after clearing filter")
	editor.rows.repulse.view.pressed.emit()
	check(not editor.draft.has("repulse"), "Unowned card cannot enter draft")
	editor.draft["repulse"] = 1
	check(DECKS.validate_counts(editor.draft, Editor.CATALOG.cards).is_empty(), "Unauthorized card fixture is valid in free construction")
	editor.confirmed.emit()
	check(editor.visible and saves.is_empty() and FileAccess.get_sha256(path) == previous, "Even an otherwise valid 30-card draft is checked before writing")
	check(editor.status.text.contains("收藏"), "Save explains the shortage: " + editor.status.text)
	editor.reset_button.pressed.emit()
	check(editor.draft == balanced.cards and not editor.get_ok_button().disabled, "Reset restores original playable deck")
	editor.hide()
	check(FileAccess.get_sha256(path) == previous and not FileAccess.file_exists(path + ".bak"), "All edits and cancellation leave the old deck untouched")
	editor.open_collection(balanced, owned)
	await settle()
	editor.rows.sword.minus.pressed.emit()
	editor.rows.onslaught.plus.pressed.emit()
	editor.included_only.button_pressed = true
	editor.confirmed.emit()
	var loaded: Dictionary = Store.new(path).load_deck().definition
	check(not editor.visible and saves.size() == 1 and saves[0] == loaded and loaded.cards.onslaught == 1, "One save signal matches a fresh load")
	check(owned.sword == 3 and owned.onslaught == 1 and FileAccess.get_sha256(path + ".bak") == previous, "Saving spends no copies and keeps the old deck backup")
	check(loaded.slot == 1 and editor.store.load_library().slots[0].cards == old_deck.cards, "An unavailable deck survives the collection save in slot one")
	editor.open_collection(loaded, owned)
	await settle()
	check(editor.draft == loaded.cards and editor.source_choice.selected == 0, "Compatible saved deck restored; stale preset selection cleared")
	editor.hide()
	editor.open_deck(old_deck)
	await settle()
	check(not editor.collection_mode and not editor.owned_only.visible and not editor.owned_only.button_pressed and editor.owned.is_empty(), "Free construction drops ownership limits and filters")
	check(editor.draft == old_deck.cards and not editor.source_choice.is_item_disabled(1) and not editor.rows.repulse.stock.visible, "Free mode restores all presets and hides stock")
	check(editor.rows.repulse.cell.visible and not editor.rows.repulse.view.disabled and editor.get_ok_button().text == "保存套牌", "Free mode restores card interaction and original save action")
	editor.rows.sword.minus.pressed.emit()
	editor.rows.repulse.plus.pressed.emit()
	check(editor.draft.repulse == 2 and not editor.get_ok_button().disabled, "Free mode can still add unowned cards")
	host.queue_free()
	await settle()
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(path + suffix)
	print("MUSTER DECK CHECKS: %d | FAILURES: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
