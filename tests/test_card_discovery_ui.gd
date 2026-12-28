extends SceneTree
## Uses the real library, real window input and authored battle objectives.

const MainScene = preload("res://scenes/main.tscn")
const Search = preload("res://scripts/card_search.gd")
const Catalog = preload("res://data/cards.tres")
const Store = preload("res://scripts/deck_store.gd")
const Settings = preload("res://scripts/settings_store.gd")
const Session = preload("res://scripts/campaign_session.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
var game: Control
var checks := 0
var failures := 0
var proof_dir := "user://card-discovery-proof"

func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--proof-dir="): proof_dir = argument.trim_prefix("--proof-dir=")
	call_deferred("run")
	create_timer(90).timeout.connect(func() -> void: push_error("Card discovery timed out"); quit(2))

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("CARD DISCOVERY: " + label)

func settle() -> void:
	for frame: int in range(5): await process_frame

func node(node_name: String) -> Node:
	return game.get_node("%" + node_name)

func ids() -> Array:
	return node("CardGrid").get_children().map(func(view: Control) -> String: return view.card.id)

func query(value: String) -> void:
	node("LibrarySearch").text = value
	node("LibrarySearch").text_changed.emit(value)
	await settle()

func option(node_name: String, index: int) -> void:
	node(node_name).select(index)
	node(node_name).item_selected.emit(index)
	await settle()

func key(code: Key, unicode_value: int = 0, ctrl: bool = false) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.unicode = unicode_value
		event.ctrl_pressed = ctrl
		event.pressed = pressed
		root.push_input(event, true)
	await settle()

func photograph(filename: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(proof_dir))
	check(root.get_texture().get_image().save_png(proof_dir.path_join(filename)) == OK, "capture " + filename)

func run() -> void:
	check(Search.matches(Catalog.find("ash_notary"), "花烬绯璃"), "name lookup tolerates the ornamental middle dot")
	check(Search.matches(Catalog.find("ferry_pikeman"), "枪兵　铁壁 援护"), "expanded troop inherits its readable class skill and all query words")
	check(not Search.matches(Catalog.find("ferry_pikeman"), "枪兵 治疗"), "multiple words require all conditions")
	check(Search.matches(Catalog.find("bolt"), "无视 防御"), "rules split across words are searchable")
	check(Search.matches(Catalog.find("bolt"), "\t　 "), "blank query keeps cards")
	game = MainScene.instantiate()
	game.deck_store = Store.new("user://discovery-deck.json")
	game.settings_store = Settings.new("user://discovery-settings.cfg")
	game.campaign_session = Session.new("user://discovery-campaign.json")
	root.add_child(game)
	current_scene = game
	await settle()
	game.set_process(false)
	game._new_match(65)
	var before := Snapshot.capture(game.battle)
	var deck_before: Dictionary = game._deck_definition("balanced").duplicate(true)
	game._open_library()
	await settle()
	check(ids().size() == 249, "opening library includes every collectible and generated card")
	check(node("LibrarySearch").has_focus(), "library opens with a focused search field")
	for id: String in ["ridge_courier", "shale_lancer", "ash_notary", "heal"]:
		var definition: Dictionary = Catalog.find(id)
		game._library_details(definition, 0)
		var portrait = node("LibraryPortrait")
		check(portrait.visible and portrait.texture != null and portrait.focus == CardView.art_focus(definition), "details match card framing for " + id)
	check(CardView.art_focus(Catalog.find("ridge_courier")).y < 0.2, "the mounted courier's face stays at the top of the detail crop")
	# Dispatch real Unicode key input through the embedded window.
	await key(KEY_NONE, "绯".unicode_at(0))
	await key(KEY_NONE, "璃".unicode_at(0))
	check(node("LibrarySearch").text == "绯璃" and ids() == ["ash_notary"], "typed name reaches the real LineEdit and filters the catalogue")
	check(not node("LibraryArtButton").disabled, "found troop retains full-art inspection")
	await photograph("35-library-search.png")
	node("LibraryReset").grab_focus()
	await key(KEY_F, 0, true)
	check(node("LibrarySearch").has_focus() and node("LibrarySearch").get_selected_text() == "绯璃", "Ctrl+F focuses and selects the current search")
	await query("枪兵 铁壁")
	check(ids().size() > 1 and ids().all(func(id: String) -> bool: return Catalog.find(id).kind == "spear"), "skill search finds original and expansion spearmen")
	await option("LibraryKind", 2)
	check(ids().is_empty() and node("LibraryEmpty").visible and node("LibraryArtButton").disabled, "combined impossible filter shows an explicit empty state")
	check(not node("LibraryPortrait").visible and not node("Scroll").visible, "empty results cannot retain a stale portrait or card grid")
	await query("无视 防御")
	check(ids().has("bolt") and ids().all(func(id: String) -> bool: return Catalog.find(id).type == "spell"), "effect search combines with spell type")
	await option("LibraryCost", 3)
	check(ids().has("bolt") and ids().all(func(id: String) -> bool: return Catalog.find(id).cost == 2), "cost combines with text and type")
	await option("LibrarySet", 1)
	check(ids().all(func(id: String) -> bool: return Catalog.find(id).get("set_id", "") == "warfront"), "set filter remains an intersection")
	node("LibraryReset").pressed.emit()
	await settle()
	check(ids().size() == 249 and node("LibrarySearch").text.is_empty() and node("LibraryKind").selected == 0 and node("LibrarySet").selected == 0 and node("LibraryCost").selected == 0, "one reset clears every filter")
	await option("LibraryCost", 1)
	check(ids().size() == 1 and Catalog.find(ids()[0]).get("generated_only", false), "zero-cost generated card remains discoverable")
	await query("不存在的卡片zz")
	check(ids().is_empty() and node("LibraryDetails").text.contains("清除筛选"), "failed query explains recovery")
	check(Snapshot.capture(game.battle) == before and game._deck_definition("balanced") == deck_before, "search never consumes cards, RNG, battle time or changes a deck")
	node("CardsDialog").hide()
	game._open_library()
	await settle()
	check(ids().size() == 249, "reopening starts from all cards")
	if DisplayServer.get_name() != "headless":
		for size: Vector2i in [Vector2i(1920,1080), Vector2i(1008,700), Vector2i(1440,1000)]:
			DisplayServer.window_set_size(size)
			await settle()
			await settle()
			var dialog: Window = node("CardsDialog")
			for control_name: String in ["LibrarySearch", "LibraryKind", "LibraryReset", "LibrarySet", "LibraryCost"]:
				var control: Control = node(control_name)
				check(Rect2(Vector2.ZERO, Vector2(dialog.size)).encloses(control.get_global_rect()), "search control fits resized library: " + control_name)
			check(root.get_visible_rect().encloses(Rect2(Vector2(dialog.position), Vector2(dialog.size))), "library fits physical resized window")
			if size.x == 1008:
				await query("不存在的卡片zz")
				await photograph("library-empty-small.png")
				game._reset_library_filters()
				await settle()
	node("CardsDialog").hide()
	game.council.hide()
	game.has_started = true
	if game.expanded_battlefield: game._toggle_battlefield()
	var campaign = Session.Campaign.new()
	for scenario_id: String in ["c02_relief_bridge", "c07_saltlane_school", "c17_runner"]:
		var prepared: Dictionary = Session.create_encounter(campaign.index.scenarios[scenario_id])
		check(prepared.ok, "authored objective scenario opens: " + scenario_id)
		game._new_match(65, prepared.battle)
		game._refresh()
		await settle()
		var objective_text: String = node("Objective").text
		check(not objective_text.contains("赤曜") and objective_text == game.battle.objective_status(), "detail panel shows the actual authored mission: " + scenario_id)
		if scenario_id == "c02_relief_bridge":
			check(objective_text.contains("D5") and objective_text.contains("I5") and objective_text.contains("12"), "hold mission shows both locations and deadline")
			check(game.battle.apply_action({"type":"end_turn"}).ok and game.battle.apply_action({"type":"end_turn"}).ok, "real round advances the objective clock")
			check(node("Objective").text == game.battle.objective_status() and node("Objective").text != objective_text, "detail objective refreshes after a real round")
		if scenario_id == "c07_saltlane_school":
			check(objective_text.contains("担架队") and objective_text.contains("须存活"), "escort loss condition is visible")
		if scenario_id == "c17_runner": check(objective_text.contains("下一站") and objective_text.contains("接应"), "relay progress and next station are visible")
		await photograph("objective-" + scenario_id + ".png")
	game._new_match(65)
	check(node("Objective").text.contains(game.battle.hero(1).name) and not node("Objective").text.contains("担架队"), "skirmish restores current commander goal without stale campaign text")
	game.audio.stop_playback()
	game.queue_free()
	await process_frame
	print("CARD DISCOVERY UI: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
