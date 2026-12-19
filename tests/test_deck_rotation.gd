extends SceneTree
## Full-scene deck rotation. Repeat --verify-run=<id> with the same user directory
## to reload the library and the independent battle checkpoint in a fresh process.
const MainScene = preload("res://scenes/main.tscn")
const Session = preload("res://scripts/campaign_session.gd")
const Store = preload("res://scripts/deck_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const AI = preload("res://scripts/opponent.gd")
const DECKS = preload("res://data/decks.tres")
const WATCH := "夜渡巡队"
const REVISED := "东桥守备"
const SCOUT := "night_surveyor"

var game: Control
var path: String
var checks := 0
var saved: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")
	create_timer(180).timeout.connect(func() -> void: push_error("Deck rotation timed out"); quit(2))

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok: push_error("DECK ROTATION: " + label)
	return ok

func settle() -> void:
	for frame: int in range(4): await process_frame

func mount() -> void:
	game = MainScene.instantiate()
	game.deck_store = Store.new(path + ".deck")
	game.campaign_session = Session.new(path)
	game.settings_store = Settings.new(path + ".settings")
	root.add_child(game)
	current_scene = game
	game.deck_editor.deck_saved.connect(func(deck: Dictionary) -> void: saved.append(deck.duplicate(true)))
	# Step the real clock and draw queue explicitly, without automatic AI or timers.
	game.set_process(false)
	game.draw_presentation.set_process(false)
	await settle()
	game.audio.stop_playback()

func unmount() -> void:
	game.queue_free()
	await settle()

func patrol() -> Dictionary:
	var counts: Dictionary = DECKS.find("balanced").cards.duplicate()
	counts.erase("trail")
	counts[SCOUT] = 1
	return counts

func write_json(destination: String, data: Dictionary) -> bool:
	var file := FileAccess.open(destination, FileAccess.WRITE)
	if file == null: return false
	var ok := file.store_string(JSON.stringify(data, "", true, true))
	file.flush()
	var error := file.get_error()
	file.close()
	return ok and error == OK

func library(active: int, label: String, cards: Dictionary) -> bool:
	var data: Dictionary = Store.new(path + ".deck").load_library()
	if not check(data.ok and data.slots.size() == 6 and data.active == active, "six slots with expected selection"): return false
	var legacy: Dictionary = data.slots[0]
	var second: Dictionary = data.slots[1]
	if not check(legacy.slot == 0 and legacy.name == "自定义军势" and legacy.cards == DECKS.find("balanced").cards, "original v1 deck preserved"): return false
	if not check(second.slot == 1 and second.name == label and second.cards == cards, "second name and all 30 cards persisted"): return false
	if not check(data.slots.slice(2).all(func(deck: Dictionary) -> bool: return deck.is_empty()), "unused slots stay empty"): return false
	var council: Control = game.council
	if not check(game.custom_deck == data.slots[active] and council.custom_definition == game.custom_deck, "main and council agree with disk"): return false
	if not check(council.selected_deck == "custom" and council.deck_choice.get_selected_metadata() == "custom", "custom deck selected by default"): return false
	var menu: OptionButton = council.deck_choice
	if not check(menu.item_count == DECKS.decks.size() + 2, "one choice per saved deck"): return false
	for index: int in range(2):
		var item: int = DECKS.decks.size() + index
		var key := "custom" if index == active else "slot_%d" % index
		if not check(menu.get_item_metadata(item) == key and menu.get_item_text(item).contains(data.slots[index].name), "menu labels both saved decks"): return false
	for index: int in range(council.opponent_choice.item_count):
		var key: String = council.opponent_choice.get_item_metadata(index)
		if key == "custom" or key.begins_with("slot_"): return check(false, "opponent must use a preset")
	return true

func shelf(action: String, index: int) -> bool:
	var council: Control = game.council
	if council.page_id != "home": council.home_tab.pressed.emit()
	council.home_editor_button.pressed.emit()
	await settle()
	var editor: Window = game.deck_editor
	if not check(editor.visible and not editor.collection_mode, "home opens unrestricted editor"): return false
	editor.shelf_button.pressed.emit()
	await settle()
	var picker: Control = editor.shelf
	if not check(picker.is_visible_in_tree() and picker.buttons.size() == 6, "six visible slot covers"): return false
	picker.buttons[index].pressed.emit()
	var button: Button = picker.get(action + "_button")
	if not check(picker.selected_index == index and not button.disabled, "slot action enabled: " + action): return false
	button.pressed.emit()
	await settle()
	if action == "equip":
		return check(not editor.visible and council.visible and council.page_id == "home", "equipping returns to home")
	return check(editor.visible and not editor.shelf.visible, "draft editor visible")

func start_match(own: Dictionary, enemy: String) -> bool:
	var council: Control = game.council
	council.skirmish_tab.pressed.emit()
	await settle()
	if not check(council.page_id == "skirmish" and council.selected_deck == "custom", "free battle keeps active custom slot"): return false
	for i: int in range(Battle.HEROES.heroes.size()):
		if Battle.HEROES.heroes[i].id == "pyromancer": council.hero_buttons[i].pressed.emit()
	for i: int in range(council.opponent_choice.item_count):
		if council.opponent_choice.get_item_metadata(i) == enemy:
			council.opponent_choice.select(i)
			council.opponent_choice.item_selected.emit(i)
	if not check(council.selected_opponent == enemy, "selected independent opponent preset"): return false
	council.start_button.pressed.emit()
	await settle()
	var battle: Battle = game.battle
	if not check(battle.match_seed == 1 and battle.map_definition.id == "greenwood" and battle.hero(0).id == "pyromancer", "seeded first free match"): return false
	if not check(battle.deck(0).id == "custom" and battle.deck(0).cards == own, "actual army matches selected slot"): return false
	if not check(battle.deck(1).id == enemy and battle.deck(1).cards == DECKS.find(enemy).cards, "enemy preset independent of player library"): return false
	return check(game.opening_view.visible and battle.opening_pending() and not game.campaign_active and game.training == null, "skirmish opening gate")

func rotate() -> bool:
	var starter: Dictionary = DECKS.find("balanced").cards
	if not check(write_json(path + ".deck", {"version": 1, "cards": starter}), "write real v1 format"): return false
	var original := FileAccess.get_sha256(path + ".deck")
	await mount()
	if not check(game.custom_deck.slot == 0 and game.custom_deck.cards == starter, "read old save in main scene"): return false
	if not await shelf("copy", 0): return false
	var editor: Window = game.deck_editor
	if not check(editor.slot_index == 1 and editor.draft == starter, "copy into first free draft"): return false
	editor.slot_name.text = WATCH
	editor.slot_name.text_changed.emit(WATCH)
	editor.rows.trail.minus.pressed.emit()
	editor.rows[SCOUT].plus.pressed.emit()
	if not check(not editor.get_ok_button().disabled and DECKS.canonical_counts(editor.draft, Battle.CATALOG.cards) == patrol(), "legal scout substitution"): return false
	if not check(saved.is_empty() and FileAccess.get_sha256(path + ".deck") == original, "draft never overwrites legacy file"): return false
	editor.get_ok_button().pressed.emit()
	await settle()
	if not check(saved.size() == 1 and saved.back() == game.custom_deck, "saving emits the active deck exactly once"): return false
	if not library(1, WATCH, patrol()): return false
	if not await shelf("equip", 0) or not library(0, WATCH, patrol()): return false
	if not await start_match(starter, "assault"): return false
	game.opening_view.back_button.pressed.emit()
	await settle()
	# Switch back via the free-battle dropdown. Selection must survive a restart.
	var council: Control = game.council
	if council.page_id != "skirmish": council.skirmish_tab.pressed.emit()
	var menu: OptionButton = council.deck_choice
	for item: int in range(menu.item_count):
		if menu.get_item_metadata(item) == "slot_1":
			menu.select(item)
			menu.item_selected.emit(item)
			break
	await settle()
	if not check(council.selected_opponent == "assault", "switching slots preserves the opponent"): return false
	if not library(1, WATCH, patrol()): return false
	await unmount()
	await mount()
	if not library(1, WATCH, patrol()): return false
	return await start_match(patrol(), "balanced")

func confirm_hand() -> bool:
	var battle: Battle = game.battle
	var view: Control = game.opening_view
	var swaps: Array = AI.choose_opening(battle, 0)
	for i: int in range(view.cards.size()):
		if swaps.has(view.cards[i].uid): view.card_buttons[i].pressed.emit()
	view.confirm_button.pressed.emit()
	var draw: Control = game.draw_presentation
	if not check(battle.opening.confirmed == [true, true] and game.opening_reveal_active and draw.is_presenting(), "both hands confirmed and opening animation queued"): return false
	if not check(draw.events.size() == battle.players[0].hand.size() + battle.players[1].hand.size(), "every opening card flies out"): return false
	for event: Dictionary in draw.events:
		if event.side == 0:
			if not check(event.opening and battle.hand_card(0, event.uid).card_id == event.card_id, "face matches new opening hand"): return false
		elif not check(event.opening and not event.has("card_id") and not event.has("uid"), "opposing card stays hidden"): return false
	var initial: Vector2 = draw.geometry(draw.events[0]).center
	draw._process(0.2)
	if not check(draw.geometry(draw.events[0]).center != initial and game.skip_deal_button.visible, "draw travels from the deck before skip"): return false
	game.skip_deal_button.pressed.emit()
	return check(not game.opening_reveal_active and not draw.is_presenting() and battle.time_remaining == 90, "skip returns full turn time")

func reload_battle(expected: Dictionary = {}) -> bool:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path + ".battle"))
	if not check(raw is Dictionary, "read saved battle JSON"): return false
	var restored: Dictionary = Snapshot.restore(raw)
	if not check(restored.ok, "restore battle after changing the library"): return false
	var battle: Battle = restored.battle
	if not check(battle.deck(0).cards == patrol() and battle.deck(1).id == "balanced", "original cards recover from battle alone"): return false
	if not expected.is_empty() and not check(Snapshot.capture(battle) == expected, "snapshot round trip preserves exact state"): return false
	return check(JSON.parse_string(JSON.stringify(Snapshot.capture(battle), "", true, true)) == raw, "restore keeps every serialized field")

func change_after_deal() -> bool:
	var battle: Battle = game.battle
	var before := Snapshot.capture(battle)
	if not check(write_json(path + ".battle", before), "persist battle separately from deck selection"): return false
	game.get_node("%Restart").pressed.emit()
	await settle()
	if not await shelf("edit", 1): return false
	var editor: Window = game.deck_editor
	if not check(editor.slot_index == 1 and editor.slot_name.text == WATCH and editor.draft == patrol(), "edit populated slot"): return false
	for i: int in range(editor.source_choice.item_count):
		if editor.source_choice.get_item_metadata(i) == "bastion": editor.source_choice.select(i)
	editor.copy_button.pressed.emit()
	editor.slot_name.text = REVISED
	editor.slot_name.text_changed.emit(REVISED)
	if not check(not editor.get_ok_button().disabled and editor.draft == DECKS.find("bastion").cards, "editable next-match preset"): return false
	editor.get_ok_button().pressed.emit()
	await settle()
	if not library(1, REVISED, DECKS.find("bastion").cards): return false
	game.council.resume_button.pressed.emit()
	await settle()
	if not check(not game.council.visible and game.battle == battle and Snapshot.capture(battle) == before, "later edit leaves live skirmish untouched"): return false
	return reload_battle(before)

func play() -> bool:
	var battle: Battle = game.battle
	var actions := 0
	var deployed := 0
	while battle.winner == -1 and actions < 600:
		var side := battle.active_side
		var action: Dictionary = AI.choose(battle)
		var scout: bool = side == 0 and action.type == "play" and battle.hand_card(0, action.card_uid).card_id == SCOUT
		battle.advance_clock(0.25)
		actions += 1
		if not check(side == battle.active_side and battle.apply_action(action).ok, "legal action %d" % actions): return false
		if scout:
			deployed = actions
			if not check(battle.units.any(func(unit: Dictionary) -> bool: return unit.side == 0 and unit.get("card", {}).get("card_id") == SCOUT), "original recruit actually deployed"): return false
		if actions % 12 == 0: await process_frame
	print("ROTATION scout=", deployed, " actions=", actions, " turn=", battle.turn, " winner=", battle.winner)
	return check(deployed > 0 and battle.winner == 0 and game.get_node("%ResultOverlay").visible and Snapshot.validate(Snapshot.capture(battle)).ok, "complete original skirmish after editing")

func run() -> void:
	root.gui_embed_subwindows = true
	var verify := false
	var run_id := str(int(Time.get_unix_time_from_system() * 1000))
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--verify-run="):
			verify = true
			run_id = arg.trim_prefix("--verify-run=")
	if not check(run_id.is_valid_int() and run_id.length() <= 19, "numeric run id"): quit(1); return
	path = "user://deck-rotation-" + run_id + ".json"
	var ok := true
	if not verify:
		ok = await rotate() and confirm_hand() and await change_after_deal() and await play()
		if is_instance_valid(game): await unmount()
		if ok: print("ROTATION RECHECK --verify-run=" + run_id)
	if ok:
		await mount()
		ok = library(1, REVISED, DECKS.find("bastion").cards) and reload_battle()
		await unmount()
	print("DECK ROTATION CHECKS: %d | PASS: %s" % [checks, ok])
	quit(0 if ok else 1)
