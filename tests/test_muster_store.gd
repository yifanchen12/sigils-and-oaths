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

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--write-fixture" in args:
		cleanup(CROSS_PATH)
		var store := Store.new(CROSS_PATH)
		check(store.load_state().ok and store.award_win("cross-match").awarded == 1, "writer records win")
		check(store.open_pack(store.state.revision).ok and store.state.pending.size() == 5, "writer exits with pending receipt")
		write(CROSS_PATH + ".expected", JSON.stringify(store.state))
	elif "--read-fixture" in args:
		var store := Store.new(CROSS_PATH)
		check(store.load_state().ok and JSON.stringify(store.state) == FileAccess.get_file_as_string(CROSS_PATH + ".expected"), "fresh process preserves all five cards and balances")
		check(store.award_win("cross-match").awarded == 0 and store.state.tickets == 3, "fresh process cannot claim win twice")
		check(store.finish_pack(store.state.revision).ok, "fresh process closes receipt")
		cleanup(CROSS_PATH)
	else:
		test_start_and_receipt()
		test_bonuses()
		test_last_copy_and_seals()
		test_storage()
		test_validation()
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
	for index: int in range(3):
		var before: Dictionary = store.state.duplicate(true)
		if not check(store.open_pack(before.revision).ok, "open free pack %d" % index): return
		check(store.state.tickets == 2 - index and store.state.pending.size() == 5, "one ticket buys five cards")
		check(store.state.pending[0].status != "转印", "first position grants a playable copy")
		var expected: Dictionary = before.owned.duplicate()
		var seals: int = before.seals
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
		store = reopened
	check(not store.open_pack(store.state.revision).ok, "empty balance blocks pack four")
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
	result.seals = spent * 5 - acquired
	for index: int in range(spent): result.wins[str(index)] = true
	result.revision = spent * 3
	return result

func test_last_copy_and_seals() -> void:
	cleanup(path)
	var fixture := nearly_complete()
	write(path, JSON.stringify({"version": 1, "state": fixture}))
	var store := Store.new(path)
	if not check(store.load_state().ok and store.state.owned.size() == 248, "valid near-complete fixture includes the whole buildable pool"): return
	check(not store.craft("mage", store.state.revision).ok and not store.craft("initiative", store.state.revision).ok and not store.craft("missing", store.state.revision).ok, "full, generated, and unknown cards cannot be redeemed")
	check(store.open_pack(store.state.revision).ok and store.state.pending[0] == {"id": "sword", "amount": 4, "status": "增补"}, "last missing copy guaranteed first")
	check(store.state.seals == fixture.seals + 4, "all remaining draws become seals")
	check(store.finish_pack(store.state.revision).ok and store.open_pack(store.state.revision).ok and store.state.seals == fixture.seals + 9, "complete collection converts all five draws")
	var reopened := Store.new(path)
	check(reopened.load_state().ok and reopened.state == store.state, "complete collection receipt remains valid")
	cleanup(path)
	write(path, JSON.stringify({"version": 1, "state": fixture}))
	store.load_state()
	check(not store.craft("sword", fixture.revision - 1).ok, "expired craft callback rejected")
	check(store.craft("sword", fixture.revision).ok and store.state.seals == fixture.seals - 3 and store.state.owned.sword == 4, "exchange exactly three seals for one card")
	check(not store.craft("sword", fixture.revision).ok and reopened.load_state().ok and reopened.state == store.state, "craft only persisted once")
	cleanup(path)
	fixture.owned.erase("onslaught")
	fixture.seals += 4
	write(path, JSON.stringify({"version": 1, "state": fixture}))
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
	var future := JSON.stringify({"version": 2})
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
		write(path, JSON.stringify({"version": 1, "state": bad}))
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
		write(path, JSON.stringify({"version": 1, "state": bad}))
		check(not Store.new(path).load_state().ok, "malformed data rejected: " + defect)
