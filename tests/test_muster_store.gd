extends SceneTree

const Store = preload("res://scripts/muster_store.gd")
const CATALOG = preload("res://data/cards.tres")
const DECKS = preload("res://data/decks.tres")
const CROSS_PATH := "user://__test_muster_cross_process.json"
var path := "user://__test_muster_%d.json" % OS.get_process_id()
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + label)
	return condition

func cleanup(target: String) -> void:
	for suffix: String in ["", ".tmp", ".bak", ".expected"]:
		if FileAccess.file_exists(target + suffix): DirAccess.remove_absolute(target + suffix)

func write(target: String, content: String) -> void:
	var file := FileAccess.open(target, FileAccess.WRITE)
	file.store_string(content)
	file.close()

func snapshot(data: Dictionary, version: int = 2) -> String:
	return JSON.stringify({"version": version, "state": data})

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--write-fixture" in args:
		cleanup(CROSS_PATH)
		var store := Store.new(CROSS_PATH)
		check(store.load_state().ok and store.award_win("cross-match").awarded == 1, "writer records win")
		check(store.open_pack(store.state.revision).ok and store.state.pending.size() == 5, "writer exits with pending receipt")
		write(CROSS_PATH + ".expected", JSON.stringify(store.state))
		for stage: int in range(3):
			upgrade_legacy(CROSS_PATH + str(stage), stage)
	elif "--read-fixture" in args:
		var store := Store.new(CROSS_PATH)
		check(store.load_state().ok and JSON.stringify(store.state) == FileAccess.get_file_as_string(CROSS_PATH + ".expected"), "fresh process preserves all five cards and balances")
		check(store.award_win("cross-match").awarded == 0 and store.state.tickets == 3, "fresh process cannot claim win twice")
		check(store.finish_pack(store.state.revision).ok, "fresh process closes receipt")
		cleanup(CROSS_PATH)
		for stage: int in range(3):
			verify_upgrade(CROSS_PATH + str(stage), stage)
	else:
		test_start_and_receipt()
		test_bonuses()
		test_last_copy_and_seals()
		test_storage()
		test_validation()
		for stage: int in range(3):
			upgrade_legacy(path, stage)
			verify_upgrade(path, stage)
		test_mixed_versions()
		test_invalid_balances()
		cleanup(path)
	print("MUSTER STORE CHECKS: %d | FAILURES: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)

func test_start_and_receipt() -> void:
	cleanup(path)
	seed(57681)
	var reference := randi()
	seed(57681)
	var store := Store.new(path)
	check(not store.open_pack(0).ok and not store.award_win("a").ok, "unread store cannot silently create a profile")
	check(store.load_state().ok and store.state.tickets == 3 and store.state.seals == 0, "free opening balance")
	check(store.state.owned == DECKS.find("balanced").cards and DECKS.validate_counts(store.state.owned, CATALOG.cards).is_empty(), "starter collection makes a legal deck")
	check(not store.craft("sword", 0).ok, "no free crafting without seals")
	var other := Store.new(path)
	other.load_state()
	store._rng.seed = 710042
	for index: int in range(3):
		var before: Dictionary = store.state.duplicate(true)
		if not check(store.open_pack(before.revision).ok, "open free pack %d" % index): return
		check(store.state.tickets == 2 - index and store.state.pending.size() == 5, "one ticket buys five cards")
		check(store.state.pending[0].status != "转印", "first position grants a playable copy")
		var expected: Dictionary = before.owned.duplicate()
		var seals: int = before.seals + 1
		for entry: Dictionary in store.state.pending:
			var card: Dictionary = CATALOG.find(entry.id)
			var count: int = expected.get(entry.id, 0)
			var status := "转印" if count == 4 else ("首获" if count == 0 else "增补")
			if count == 4: seals += 1
			else: expected[entry.id] = count + 1
			check(not card.is_empty() and not card.get("generated_only", false) and entry.status == status and entry.amount == expected[entry.id], "receipt gives the running count for a real card")
		check(store.state.owned == expected and store.state.seals == seals, "each reward accounted for exactly once")
		check(not store.finish_pack(before.revision).ok and not store.open_pack(store.state.revision).ok, "stale finish and double-click cannot skip a pending pack")
		check(not store.craft("sword", store.state.revision).ok, "cannot change receipt ownership while revealing")
		var reopened := Store.new(path)
		if not check(reopened.load_state().ok and reopened.state == store.state, "all five cards and ticket debit survive restart"): return
		check(reopened.finish_pack(store.state.revision).ok and reopened.state.pending.is_empty(), "acknowledgement closes the receipt")
		check(not reopened.finish_pack(reopened.state.revision).ok and reopened.state.owned == expected and reopened.state.seals == seals, "closing twice does not grant rewards")
		# A real restart randomizes future packs. Keep this fixture's seeded sequence across the three reads.
		reopened._rng.state = store._rng.state
		store = reopened
	check(not store.open_pack(store.state.revision).ok, "empty balance blocks pack four")
	check(store.state.seals == 3 and not store.state.owned.has("onslaught"), "three packs with no overflow still fund a first copy")
	check(store.craft("onslaught", store.state.revision).ok and store.state.seals == 0 and store.state.owned.onslaught == 1, "starter seals redeem a chosen card")
	check(store.load_state().ok and store.state.seals == 0 and store.state.crafted == 1, "spent starter seals stay spent on reload")
	check(not other.open_pack(0).ok and other.state.tickets == 3, "a stale instance cannot overwrite a newer receipt")
	check(randi() == reference, "recruitment does not advance global random stream")
	check(DECKS.find("balanced").cards.sword == 3 and DECKS.find("balanced").cards.size() == 18, "shared preset untouched")

func test_bonuses() -> void:
	cleanup(path)
	var store := Store.new(path)
	store.load_state()
	check(not store.sync_chapters(-1).ok and not store.sync_chapters(19).ok, "only authored chapter counts accepted")
	check(store.sync_chapters(7).awarded == 21 and store.state.tickets == 24, "existing main save catches up")
	check(store.sync_chapters(7).awarded == 0 and store.sync_chapters(2).awarded == 0 and store.state.chapters == 7, "reloading or restarting campaign never reissues")
	check(store.sync_chapters(18).awarded == 33 and store.state.tickets == 57, "only new chapters rewarded")
	check(not store.award_win("  ").ok and not store.award_win("a".repeat(129)).ok, "invalid win IDs rejected")
	check(store.award_win("match-one").awarded == 1 and store.award_win("match-two").awarded == 1, "two wins grant two tickets")
	check(store.open_pack(store.state.revision).ok, "can spend a ticket")
	var receipt: Array = store.state.pending.duplicate(true)
	check(store.award_win("match-three").awarded == 1 and store.state.pending == receipt, "grant during pending reveal preserves receipt")
	var reopened := Store.new(path)
	check(reopened.load_state().ok and reopened.award_win("match-one").awarded == 0 and reopened.state.tickets == 59, "prior wins deduplicated across reload and intervening rewards")
	check(reopened.sync_chapters(18).awarded == 0 and reopened.state == store.state, "chapter and win no-ops leave revisions stable")

func nearly_complete() -> Dictionary:
	var store := Store.new(path)
	store.load_state()
	var result: Dictionary = store.state.duplicate(true)
	for card: Dictionary in CATALOG.cards:
		if not card.get("generated_only", false): result.owned[card.id] = 4
	result.owned.sword = 3
	var acquired: int = result.owned.size() * 4 - 1 - DECKS.DECK_SIZE
	var spent := ceili(float(acquired) / 5)
	result.seals = spent * 6 - acquired
	for index: int in range(spent): result.wins[str(index)] = true
	result.revision = spent * 3
	return result

func test_last_copy_and_seals() -> void:
	cleanup(path)
	var fixture := nearly_complete()
	write(path, snapshot(fixture))
	var store := Store.new(path)
	if not check(store.load_state().ok and store.state.owned.size() == 248, "valid near-complete fixture includes the whole buildable pool"): return
	check(not store.craft("mage", store.state.revision).ok and not store.craft("initiative", store.state.revision).ok and not store.craft("missing", store.state.revision).ok, "full, generated, and unknown cards cannot be redeemed")
	check(store.open_pack(store.state.revision).ok and store.state.pending[0] == {"id": "sword", "amount": 4, "status": "增补"}, "last missing copy guaranteed first")
	check(store.state.seals == fixture.seals + 5, "fixed seal plus four surplus copies")
	check(store.finish_pack(store.state.revision).ok and store.open_pack(store.state.revision).ok and store.state.seals == fixture.seals + 11, "complete collection earns one fixed seal plus five surplus copies")
	var reopened := Store.new(path)
	check(reopened.load_state().ok and reopened.state == store.state, "complete collection receipt remains valid")
	cleanup(path)
	write(path, snapshot(fixture))
	store.load_state()
	check(not store.craft("sword", fixture.revision - 1).ok, "expired craft callback rejected")
	check(store.craft("sword", fixture.revision).ok and store.state.seals == fixture.seals - 3 and store.state.owned.sword == 4, "exchange exactly three seals for one card")
	check(not store.craft("sword", fixture.revision).ok and reopened.load_state().ok and reopened.state == store.state, "craft only persisted once")
	cleanup(path)
	fixture.owned.erase("onslaught")
	fixture.seals += 4
	write(path, snapshot(fixture))
	check(store.load_state().ok and store.craft("onslaught", fixture.revision).ok and store.state.owned.onslaught == 1, "can choose an undiscovered card for crafting")
	check(reopened.load_state().ok and reopened.state == store.state, "first-copy redemption persists")

func test_storage() -> void:
	cleanup(path)
	var store := Store.new(path)
	store.load_state()
	var before: Dictionary = store.state.duplicate(true)
	var blocked := path + ".tmp"
	if not check(DirAccess.make_dir_absolute(blocked) == OK, "temporary target blocked by test directory"): return
	check(not store.open_pack(0).ok and not store.sync_chapters(1).ok and not store.award_win("retry").ok and store.state == before, "failed writes do not debit or award")
	DirAccess.remove_absolute(blocked)
	check(store.award_win("retry").awarded == 1 and store.open_pack(store.state.revision).ok, "failed operations can retry")
	var pending: Dictionary = store.state.duplicate(true)
	write(path, "{broken")
	var reopened := Store.new(path)
	check(reopened.load_state().get("recovered", false) and reopened.state == pending, "backup includes latest pack and debit")
	check(reopened.finish_pack(reopened.state.revision).ok, "recovery repairs primary")
	var future := JSON.stringify({"version": 3})
	for suffix: String in ["", ".bak"]:
		var original := FileAccess.get_file_as_string(path + suffix)
		write(path + suffix, future)
		check(not reopened.award_win("blocked").ok and FileAccess.get_file_as_string(path + suffix) == future, "future save protected on write")
		check(Store.new(path).load_state().get("future", false), "future save protected on load")
		write(path + suffix, original)
	write(path, "bad")
	write(path + ".bak", "bad-bak")
	check(not reopened.sync_chapters(2).ok and not reopened.load_state().ok and reopened.state.is_empty(), "damaged slot cannot be reset by granting rewards")
	check(FileAccess.get_file_as_string(path) == "bad" and FileAccess.get_file_as_string(path + ".bak") == "bad-bak", "damaged files preserved")

func test_validation() -> void:
	cleanup(path)
	var store := Store.new(path)
	store.load_state()
	store.open_pack(0)
	var good: Dictionary = store.state.duplicate(true)
	cleanup(path)
	for field: String in ["tickets", "wins", "revision", "owned", "seals", "chapters", "pending", "crafted"]:
		var bad := good.duplicate(true)
		bad.erase(field)
		write(path, snapshot(bad))
		check(not Store.new(path).load_state().ok, "missing field rejected: " + field)
	for defect: String in ["generated", "overflow", "fraction", "forged", "wrong-count", "wrong-status", "malformed-status", "incomplete", "invalid-win", "negative", "stale", "lost-starter"]:
		var bad := good.duplicate(true)
		match defect:
			"generated": bad.owned.initiative = 1
			"overflow": bad.owned.spear = 5
			"fraction": bad.tickets = 2.75
			"forged": bad.seals += 1
			"wrong-count": bad.pending[0].amount = 0
			"wrong-status": bad.pending[0].status = "转印"
			"malformed-status": bad.pending[0].status = 0
			"incomplete": bad.pending.pop_back()
			"invalid-win": bad.wins[""] = true
			"negative": bad.revision = -1
			"stale": bad.revision = 0
			"lost-starter": bad.owned.erase("mage")
		write(path, snapshot(bad))
		check(not Store.new(path).load_state().ok, "malformed data rejected: " + defect)

# Three points in one v1 history. Two chapters and a win issued ten tickets
# including the starter grant. Pack one gave a sword, three surplus swords and a mage.
func legacy_state(stage: int) -> Dictionary:
	var owned: Dictionary = DECKS.find("balanced").cards.duplicate()
	owned.sword = 4
	owned.mage = 4
	var pending: Array[Dictionary] = []
	var data := {"revision": 4, "tickets": 9, "seals": 3, "owned": owned, "wins": {"legacy-win": true},
		"chapters": 2, "crafted": 0, "pending": pending}
	if stage >= 1:
		data.revision = 5
		data.seals = 0
		data.crafted = 1
		owned.onslaught = 1
	if stage == 2:
		data.revision = 6
		data.tickets = 8
		data.seals = 3
		owned.repulse = 1
		owned.archer = 4
		pending.append({"id": "repulse", "status": "首获", "amount": 1})
		for index: int in range(3):
			pending.append({"id": "sword", "status": "转印", "amount": 4})
		pending.append({"id": "archer", "status": "增补", "amount": 4})
	return data

func upgraded_state(stage: int) -> Dictionary:
	var expected := legacy_state(stage)
	expected.seals = [4, 1, 5][stage]
	return expected

func upgrade_legacy(target: String, stage: int) -> void:
	cleanup(target)
	var raw := snapshot(legacy_state(stage), 1)
	write(target, raw)
	write(target + ".bak", raw)
	var store := Store.new(target)
	var expected := upgraded_state(stage)
	if not check(store.load_state().ok and store.state == expected, "v1 stage %d credits opened packs only" % stage): return
	check(store.award_win("legacy-win").awarded == 0 and store.sync_chapters(2).awarded == 0, "old earnings cannot be claimed twice")
	check(store.load_state().ok and store.state == expected, "rereading v1 cannot stack the grant")
	var blocked := target + ".tmp"
	if not check(DirAccess.make_dir_absolute(blocked) == OK, "simulate interrupted first v2 write"): return
	check(not store.award_win("first-v2").ok and store.state == expected, "failed migration transaction leaves the in-memory balance intact")
	DirAccess.remove_absolute(blocked)
	check(FileAccess.get_file_as_string(target) == raw and FileAccess.get_file_as_string(target + ".bak") == raw, "load, no-op and failed write preserve both v1 files")
	check(store.award_win("first-v2").awarded == 1, "first successful transaction upgrades v1")

func verify_upgrade(target: String, stage: int) -> void:
	var expected := upgraded_state(stage)
	expected.revision += 1
	expected.tickets += 1
	expected.wins["first-v2"] = true
	var raw := snapshot(expected)
	check(FileAccess.get_file_as_string(target) == raw and FileAccess.get_file_as_string(target + ".bak") == raw, "first transaction persisted v2 and mirrored the exact balance")
	var store := Store.new(target)
	if not check(store.load_state().ok and store.state == expected, "stage %d reloads with no repeat grant" % stage): return
	check(store.award_win("first-v2").awarded == 0 and store.state == expected, "migration transaction itself cannot be claimed again")
	if stage == 2:
		check(not store.craft("onslaught", expected.revision).ok, "cannot spend catch-up seals during reveal")
		check(store.finish_pack(expected.revision).ok and store.load_state().ok and store.state.pending.is_empty() and store.state.seals == 5, "closing a v1 receipt grants nothing further")
	cleanup(target)

func test_mixed_versions() -> void:
	cleanup(path)
	for latest_v1: bool in [false, true]:
		var latest := snapshot(legacy_state(1), 1) if latest_v1 else snapshot(upgraded_state(1))
		var stale := snapshot(upgraded_state(0)) if latest_v1 else snapshot(legacy_state(0), 1)
		for latest_backup: bool in [false, true]:
			write(path, stale if latest_backup else latest)
			write(path + ".bak", latest if latest_backup else stale)
			var store := Store.new(path)
			var result := store.load_state()
			check(result.ok and result.get("recovered", false) == latest_backup and store.state == upgraded_state(1), "revision outranks format and slot when preserving a craft")
			check(store.award_win("other").awarded == 1 and store.state.seals == 1, "mixed slots credit only once")
			write(path, "bad")
			check(store.load_state().get("recovered", false) and store.state.seals == 1 and store.state.revision == 6 and store.state.owned.onslaught == 1, "recovery preserves the migrated balance and redemption")

func reject_balance(data: Dictionary, version: int, label: String) -> void:
	var raw := snapshot(data, version)
	write(path, raw)
	var store := Store.new(path)
	check(not store.load_state().ok and store.state.is_empty() and FileAccess.get_file_as_string(path) == raw, label)

func test_invalid_balances() -> void:
	cleanup(path)
	reject_balance(upgraded_state(0), 1, "v1 cannot count a pack bonus before migration")
	var bad := legacy_state(2)
	bad.seals = 2
	bad.owned.onslaught = 2
	reject_balance(bad, 1, "v1 catch-up cannot conceal a missing conversion from the receipt")
	bad.seals = 3
	bad.owned.onslaught = 3
	reject_balance(bad, 2, "v2 must retain the fixed seal in addition to all three conversions")
	bad = upgraded_state(2)
	bad.seals = 0
	bad.owned.onslaught = 4
	bad.owned.exchange = 2
	for index: int in range(1, 4):
		bad.pending[index] = {"id": "onslaught", "status": "增补", "amount": index + 1}
	reject_balance(bad, 2, "v2 cannot spend the pending pack bonus even without surplus copies")
	bad = upgraded_state(0)
	bad.seals = 0
	bad.owned.onslaught = 4
	reject_balance(bad, 2, "balanced total cannot disguise six draws from one pack")
	bad = upgraded_state(2)
	bad.tickets = 6
	bad.revision = 9
	bad.crafted = 0
	bad.seals = 4
	for id: String in ["onslaught", "frostbind", "exchange", "dispel"]:
		bad.owned[id] = 4
	reject_balance(bad, 2, "four fixed seals cannot stand in for pending surplus copies")
	# Removing all five pending cards must still leave the earlier crafted copy.
	bad = legacy_state(2)
	bad.owned = DECKS.find("balanced").cards.duplicate()
	bad.pending.clear()
	for id: String in ["onslaught", "repulse", "frostbind", "exchange", "dispel"]:
		bad.owned[id] = 1
		bad.pending.append({"id": id, "status": "首获", "amount": 1})
	reject_balance(bad, 1, "v1 receipt cannot consume a crafted card as a draw")
	bad.seals = 5
	reject_balance(bad, 2, "v2 receipt cannot consume a crafted card as a draw")
