extends SceneTree

const BattleModel = preload("res://scripts/battle.gd")
const Store = preload("res://scripts/deck_store.gd")
const EnemyAI = preload("res://scripts/opponent.gd")
const PATH: String = "user://__test_custom_deck.json"
const CROSS_PATH: String = "user://__test_cross_process_deck.json"
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + message)

func cleanup(path: String) -> void:
	for suffix: String in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(path + suffix)

func counts() -> Dictionary:
	return BattleModel.DECKS.find("balanced").cards.duplicate(true)

func custom_counts() -> Dictionary:
	var result: Dictionary = counts()
	result.sword -= 1
	result.mage += 1
	return result

func run() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	if arguments.has("--write-fixture"):
		cleanup(CROSS_PATH)
		var store := Store.new(CROSS_PATH)
		check(store.save_deck(custom_counts()).ok, "first process saves complete deck")
		check(store.save_slot(5, "渡口 Beta", counts(), 1).ok and store.select_slot(0, 2).ok, "first process reselects its original deck")
		var legacy_path := CROSS_PATH + ".v1"
		cleanup(legacy_path)
		write_raw(legacy_path, JSON.stringify({"version": 1, "cards": counts()}))
		check(Store.new(legacy_path).save_slot(3, "远征", custom_counts(), 0).ok, "first process adds a deck beside a v1 deck")
	elif arguments.has("--read-fixture"):
		var loaded: Dictionary = Store.new(CROSS_PATH).load_deck()
		check(loaded.ok and loaded.definition.cards == custom_counts(), "fresh process reads identical saved counts")
		check(loaded.active == 0 and loaded.revision == 3 and loaded.slots[5].name == "渡口 Beta" and loaded.slots[5].cards == counts(), "fresh process retains the inactive deck and selection")
		var legacy_path := CROSS_PATH + ".v1"
		var migrated := Store.new(legacy_path).load_library()
		check(migrated.ok and migrated.active == 3 and migrated.slots[0].cards == counts() and migrated.definition.cards == custom_counts(), "fresh process retains both decks after v1 upgrade")
		cleanup(legacy_path)
		var main = load("res://scenes/main.tscn").instantiate()
		main.deck_store = Store.new(CROSS_PATH)
		root.add_child(main)
		await process_frame
		check(main.custom_deck.cards == custom_counts(), "fresh app restores custom deck definition")
		var found: bool = false
		for index: int in range(main.council.deck_choice.item_count):
			if main.council.deck_choice.get_item_metadata(index) == "custom": found = true
		check(found, "fresh app exposes saved custom deck in war council")
		main.queue_free()
		await process_frame
		cleanup(CROSS_PATH)
	else:
		test_validation()
		test_storage()
		test_slots()
		test_boundaries()
		test_upgrade_and_recovery()
		test_conflicts()
		test_damaged_library()
		test_battle_snapshot()
		test_custom_matches()
	print("DECK STORE CHECKS: %d | FAILURES: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)

func valid(data: Variant) -> bool:
	return BattleModel.DECKS.validate_counts(data, BattleModel.CATALOG.cards).is_empty()

func test_validation() -> void:
	check(valid(counts()), "preset is legal custom starting point")
	for value: Variant in [null, [], "bad"]: check(not valid(value), "reject non-dictionary counts")
	for value: Variant in [-1, 5, 1.5, true, "3", NAN, INF]:
		var broken: Dictionary = counts()
		broken.sword = value
		check(not valid(broken), "reject invalid count " + str(value))
	var short_deck: Dictionary = counts()
	short_deck.sword -= 1
	check(not valid(short_deck), "29 cards cannot be saved")
	for card_id: String in ["initiative", "unknown"]:
		var illegal: Dictionary = counts()
		illegal[card_id] = 0
		check(not valid(illegal), "generated or unknown card rejected even with zero count")
	var spells: Dictionary = {}
	var remaining: int = 30
	for card: Dictionary in BattleModel.CATALOG.cards:
		if card.type == "unit" or card.get("generated_only", false): continue
		spells[card.id] = mini(4, remaining)
		remaining -= int(spells[card.id])
	check(not valid(spells), "all-spell deck cannot start")
	var numeric: Dictionary = counts()
	numeric.sword = 3.0
	check(valid(numeric), "JSON finite whole-number floats accepted")

func write_raw(path: String, content: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content)
	file.close()

func test_storage() -> void:
	cleanup(PATH)
	var store: DeckStore = Store.new(PATH)
	check(not store.load_deck().ok, "missing save is recoverable")
	check(store.save_deck(counts()).ok, "first valid save succeeds")
	check(Store.new(PATH).load_deck().definition.cards == counts(), "new store instance reads saved deck")
	var original: String = FileAccess.get_file_as_string(PATH)
	check(not store.save_deck({"sword": 1}).ok and FileAccess.get_file_as_string(PATH) == original, "invalid save cannot overwrite valid file")
	check(store.save_deck(custom_counts()).ok, "replacement save succeeds")
	check(FileAccess.file_exists(PATH + ".bak"), "replacement preserves last good save")
	write_raw(PATH, "{broken")
	var recovered: Dictionary = store.load_deck()
	check(recovered.ok and recovered.get("recovered", false) and recovered.definition.cards == counts(), "corrupt primary falls back to valid backup")
	check(store.save_deck(custom_counts()).ok, "saving after recovery repairs primary")
	check(Store.new(PATH + ".bak").load_deck().definition.cards == counts(), "corrupt primary never replaces valid backup")
	var future: String = JSON.stringify({"version": Store.VERSION + 1, "cards": counts()})
	write_raw(PATH, future)
	check(store.load_deck().get("future", false), "future schema is reported instead of silently loading old backup")
	check(not store.save_deck(counts()).ok and FileAccess.get_file_as_string(PATH) == future, "future schema cannot be overwritten")
	check(not Store.new("user://__deck_store_uncreated__/deck.json").save_deck(counts()).ok, "write error is returned to caller")
	cleanup(PATH)

func test_slots() -> void:
	cleanup(PATH)
	var store := Store.new(PATH)
	var library := store.load_library()
	check(library.ok and library.active == -1 and library.revision == 0 and library.definition.is_empty(), "an empty library has no active deck")
	check(library.slots.size() == 6 and library.slots.count({}) == 6 and not FileAccess.file_exists(PATH), "six blank slots require no file")
	var source := custom_counts()
	library = store.save_slot(5, "  冰原 Alpha  ", source, 0)
	source.mage = 0
	check(library.ok and library.active == 5 and library.revision == 1 and library.definition.name == "冰原 Alpha", "first save may target the last slot and trims its name")
	check(library.definition.slot == 5 and library.definition.id == "custom" and library.definition.cards == custom_counts(), "new deck is independent from the draft")
	library = store.save_slot(1, "复制", library.slots[5].cards, 1)
	check(library.active == 1 and library.slots[1].cards == library.slots[5].cards, "another slot may copy the first deck")
	library.definition.cards.sword = 0
	library.slots[1].cards.mage = 0
	check(library.slots[1].cards.sword == 2 and library.slots[5].cards.mage == 4 and store.load_deck().definition.cards == custom_counts(), "returned slots and active copy are independent")
	library = store.save_slot(1, "改编", counts(), 2)
	check(library.active == 1 and library.slots[5].cards == custom_counts() and library.definition.cards == counts(), "editing and renaming the copy leaves the source unchanged")
	library = store.select_slot(5, 3)
	check(library.revision == 4 and library.definition.cards == custom_counts() and store.load_deck().definition == library.definition, "selection persists for legacy readers")
	check(store.select_slot(5, 4).revision == 4, "selecting the current deck is a no-op")
	library = store.save_slot(3, "试阵", counts(), 4)
	check(library.active == 3 and library.revision == 5, "saving always activates that slot")
	library = store.delete_slot(3, 5)
	check(library.active == 1 and library.definition.name == "改编" and library.slots[3].is_empty(), "deleting active selects the first nonempty slot without shifting")
	library = store.delete_slot(5, 6)
	check(library.active == 1 and library.definition.slot == 1 and library.slots[5].is_empty(), "deleting an inactive slot preserves selection")
	library = store.delete_slot(1, 7)
	check(library.active == -1 and library.definition.is_empty() and library.slots.count({}) == 6, "deleting the final deck leaves a valid empty library")
	check(Store.new(PATH).load_library() == library and not store.load_deck().ok, "empty library revision survives restart without reviving the backup")
	check(store.save_slot(2, "补编", counts(), 8).revision == 9, "slots can be reused after deleting the last entry")
	cleanup(PATH)

func test_boundaries() -> void:
	cleanup(PATH)
	var store := Store.new(PATH)
	for index: int in [-1, 6]:
		check(not store.save_slot(index, "A", counts(), 0).ok and not store.select_slot(index, 0).ok and not store.delete_slot(index, 0).ok, "out-of-range slot rejected")
	check(not store.select_slot(0, 0).ok and not store.delete_slot(0, 0).ok, "empty slots cannot be selected or deleted")
	for label: String in ["", " 　 ", "字".repeat(13), "[b]甲[/b]", "中\n文", "a\tb", "A\u200bB", "a\u202eb"]:
		var result := store.save_slot(0, label, counts(), 0)
		check(not result.ok and not result.message.is_empty(), "invalid name rejected before persistence")
	check(not FileAccess.file_exists(PATH), "failed edits on blank library create no data")
	check(store.save_slot(0, "字".repeat(12), counts(), 0).ok, "12 Chinese characters allowed")
	for index: int in range(1, 6):
		check(store.save_slot(index, "Deck %d" % index, counts(), index).ok, "fill each slot")
	var raw := FileAccess.get_file_as_string(PATH)
	check(not store.save_slot(0, "  DECK 1  ", counts(), 6).ok and not store.save_slot(5, "字".repeat(12), counts(), 6).ok, "trimmed and case-insensitive duplicates rejected")
	check(not store.save_slot(1, "new", null, 6).ok and not store.save_slot(0, "new", {"mage": 1}, 6).ok, "invalid cards cannot replace a deck")
	check(FileAccess.get_file_as_string(PATH) == raw, "failed edits preserve all six decks byte for byte")
	var replaced := store.save_slot(1, "Deck 1", custom_counts(), 6)
	check(replaced.ok and replaced.active == 1 and replaced.slots[1].cards == custom_counts() and replaced.slots[5].cards == counts(), "same name valid when overwriting its own slot")
	check(store.save_deck(counts()).ok and store.load_library().slots[1].name == "Deck 1" and store.load_library().slots[0].name == "字".repeat(12), "legacy save only replaces active deck and keeps names")
	cleanup(PATH)

func test_upgrade_and_recovery() -> void:
	cleanup(PATH)
	var store := Store.new(PATH)
	var v1 := JSON.stringify({"version": 1, "cards": custom_counts()})
	write_raw(PATH, v1)
	var first := store.load_library()
	check(first.active == 0 and first.revision == 0 and first.slots[0].name == "自定义军势" and first.slots[0].cards == custom_counts() and first.slots.count({}) == 5, "v1 maps to slot zero without losing cards")
	check(store.load_deck().definition == first.definition and FileAccess.get_file_as_string(PATH) == v1 and not FileAccess.file_exists(PATH + ".bak"), "v1 read does not write")
	check(DirAccess.make_dir_absolute(PATH + ".tmp") == OK, "block v1 upgrade")
	check(not store.save_slot(4, "破阵", counts(), 0).ok and FileAccess.get_file_as_string(PATH) == v1 and not FileAccess.file_exists(PATH + ".bak"), "failed upgrade preserves original v1 file without a partial backup")
	DirAccess.remove_absolute(PATH + ".tmp")
	var migrated := store.save_slot(4, "破阵", counts(), 0)
	var v2 := FileAccess.get_file_as_string(PATH)
	check(migrated.active == 4 and migrated.revision == 1 and migrated.slots[0] == first.definition and JSON.parse_string(v2).version == 2, "first edit upgrades the library while keeping the old deck")
	check(FileAccess.get_file_as_string(PATH + ".bak") == v1 and Store.new(PATH).load_library() == migrated, "v2 primary wins over v1 backup")
	write_raw(PATH, v1)
	write_raw(PATH + ".bak", v2)
	var recovery := store.load_library()
	check(recovery.get("recovered", false) and recovery.slots == migrated.slots and recovery.active == 4, "higher revision backup outranks older primary")
	check(store.select_slot(0, 1).ok and FileAccess.get_file_as_string(PATH + ".bak") == v2, "repair never backs up a stale primary over newer data")
	var future := JSON.stringify({"version": Store.VERSION + 1})
	for suffix: String in ["", ".bak"]:
		var original := FileAccess.get_file_as_string(PATH + suffix)
		write_raw(PATH + suffix, future)
		check(store.load_library().get("future", false), "a future schema in either slot protects the library")
		check(not store.delete_slot(0, 2).ok and not store.select_slot(4, 2).ok and not store.save_slot(2, "新编", counts(), 2).ok and FileAccess.get_file_as_string(PATH + suffix) == future, "all edits blocked by future data")
		write_raw(PATH + suffix, original)
	write_raw(PATH, "{broken")
	write_raw(PATH + ".bak", v1)
	check(store.load_library().get("recovered", false) and store.save_slot(5, "恢复", counts(), 0).ok, "can upgrade directly from a valid v1 backup")
	check(FileAccess.get_file_as_string(PATH + ".bak") == v1 and store.load_library().slots[0].cards == custom_counts(), "v1 backup preserved during repair")
	cleanup(PATH)

func test_conflicts() -> void:
	cleanup(PATH)
	var first := Store.new(PATH)
	var stale := Store.new(PATH)
	var revision: int = stale.load_library().revision
	check(first.save_slot(1, "甲", counts(), revision).ok, "first writer creates a deck")
	var original := FileAccess.get_file_as_string(PATH)
	check(not stale.save_deck(custom_counts()).ok and not stale.save_slot(2, "乙", custom_counts(), revision).ok, "stale legacy and slot writes both fail")
	check(not stale.select_slot(1, revision).ok and not stale.delete_slot(1, revision).ok and FileAccess.get_file_as_string(PATH) == original, "stale selection and deletion cannot affect a later revision")
	var writer := first._claim_writer()
	check(writer != null and not stale.save_slot(2, "乙", custom_counts(), 1).ok, "a live writer excludes even a caller with the right revision")
	if writer != null: first._release_writer(writer)
	for suffix: String in [".tmp", ".bak.tmp"]:
		var obstacle := PATH + suffix
		check(DirAccess.make_dir_absolute(obstacle) == OK, "block one write destination")
		check(not first.delete_slot(1, 1).ok and FileAccess.get_file_as_string(PATH) == original, "failed write leaves previous deck and revision intact")
		DirAccess.remove_absolute(obstacle)
	check(stale.load_library().revision == 1 and stale.save_slot(2, "乙", custom_counts(), 1).revision == 2, "reread and retry after failure succeeds")
	check(not DirAccess.dir_exists_absolute(PATH + ".writer") and not FileAccess.file_exists(PATH + ".tmp"), "write lock and temporary file released")
	cleanup(PATH)

func test_damaged_library() -> void:
	cleanup(PATH)
	var store := Store.new(PATH)
	check(store.save_slot(1, "甲", counts(), 0).ok, "create valid library")
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	for defect: String in ["version", "revision", "negative", "short", "long", "slot", "inactive", "missing", "index", "name", "markup", "duplicate", "cards"]:
		var broken := good.duplicate(true)
		match defect:
			"version": broken.version = 1.5
			"revision": broken.revision = true
			"negative": broken.revision = -1
			"short": broken.slots.pop_back()
			"long": broken.slots.append({})
			"slot": broken.slots[0] = null
			"inactive": broken.active = -1
			"missing": broken.active = 2
			"index": broken.active = 6
			"name": broken.slots[1].name = " "
			"markup": broken.slots[1].name = "[b]甲[/b]"
			"duplicate": broken.slots[5] = broken.slots[1].duplicate(true)
			"cards": broken.slots[1].cards.sword = 8
		var raw := JSON.stringify(broken)
		write_raw(PATH, raw)
		check(not store.load_library().ok and not store.save_slot(3, "新建", counts(), 1).ok and FileAccess.get_file_as_string(PATH) == raw, "protect damaged library: " + defect)
	write_raw(PATH + ".bak", "broken")
	check(not store.load_deck().ok and not store.save_deck(counts()).ok and FileAccess.get_file_as_string(PATH + ".bak") == "broken", "two invalid files are not treated as a new library")
	cleanup(PATH)

func test_battle_snapshot() -> void:
	var saved: Dictionary = Store.new(PATH).definition(custom_counts())
	var game: Battle = BattleModel.new(81, "greenwood", "warden", "grove", "custom", "balanced", 90, saved)
	var own_cards: Array = game.players[0].hand + game.players[0].deck
	var mages: int = 0
	for card: Dictionary in own_cards:
		if card.card_id == "mage": mages += 1
	check(game.deck(0).id == "custom" and mages == 4 and own_cards.size() == 30, "custom counts build actual shuffled battle deck")
	check(game.deck(1).id == "balanced" and game.deck(1).cards.mage == 3, "opponent preset remains independent")
	saved.cards.mage = 0
	check(game.deck(0).cards.mage == 4, "battle owns snapshot independent of editor definition")
	check(BattleModel.DECKS.find("balanced").cards.mage == 3, "custom build never mutates shared presets")
	var invalid: Battle = BattleModel.new(82, "greenwood", "warden", "grove", "custom", "balanced", 90, {"cards": {"sword": 1}})
	check(invalid.deck(0).id == "balanced" and invalid.deck_size == 30, "invalid custom input cannot enter battle as invalid deck")

func test_custom_matches() -> void:
	var spell_heavy: Dictionary = {"sword": 1}
	var remaining: int = 29
	for card: Dictionary in BattleModel.CATALOG.cards:
		if card.type == "unit" or card.get("generated_only", false): continue
		spell_heavy[card.id] = mini(4, remaining)
		remaining -= int(spell_heavy[card.id])
	var decks: Array[Dictionary] = [custom_counts(), spell_heavy]
	for deck_counts: Dictionary in decks:
		var game: Battle = BattleModel.new(91, "harbor", "grove", "warden", "custom", "balanced", 90, Store.new(PATH).definition(deck_counts))
		var actions: int = 0
		var legal: bool = true
		while game.winner == -1 and actions < 1000:
			if not game.apply_action(EnemyAI.choose(game)).ok:
				legal = false
				break
			actions += 1
		check(legal and game.winner != -1, "custom deck including minimum-one-troop extreme completes legal AI match")
		for side: int in range(2):
			var cards: Array = game.players[side].hand + game.players[side].deck + game.players[side].discard
			for unit: Dictionary in game.units:
				if unit.side == side and unit.has("card"): cards.append(unit.card)
			for trap: Dictionary in game.traps:
				if trap.side == side: cards.append(trap.card)
			var uids: Dictionary = {}
			for card: Dictionary in cards: uids[card.uid] = true
			check(uids.size() == cards.size() and cards.size() == game.players[side].card_total, "custom match preserves unique cards across all zones")
