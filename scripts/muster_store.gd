extends RefCounted
## The receipt and its five rewards are one transaction. Revealing cards never grants them.

const CATALOG = preload("res://data/cards.tres")
const DECKS = preload("res://data/decks.tres")
const VERSION := 2
const PACK_SIZE := 5
const PACK_SEALS := 1
const CRAFT_COST := 3
const CHAPTER_REWARD := 3
const MAX_CHAPTERS := 18
const INITIAL_TICKETS := 3
const MAX_BYTES := 4194304

var path: String
var state: Dictionary = {}
var _pool: Array[String] = []
var _rng := RandomNumberGenerator.new()

func _init(save_path: String = "user://muster.json") -> void:
	path = save_path
	_rng.randomize()
	for card: Dictionary in CATALOG.cards:
		if not card.get("generated_only", false): _pool.append(card.id)

static func _initial() -> Dictionary:
	var pending: Array[Dictionary] = []
	return {"revision": 0, "owned": DECKS.find("balanced").cards.duplicate(true),
		"tickets": INITIAL_TICKETS, "seals": 0, "chapters": 0, "pending": pending,
		"wins": {}, "crafted": 0}

static func _fail(notice: String) -> Dictionary:
	return {"ok": false, "notice": notice}

static func _success(notice: String = "", awarded: int = 0) -> Dictionary:
	return {"ok": true, "notice": notice, "awarded": awarded}

func load_state() -> Dictionary:
	var result := _read_slot()
	state = result.get("state", {})
	result.erase("state")
	return result

func sync_chapters(completed_count: int) -> Dictionary:
	if state.is_empty(): return _fail("请先读取收藏。")
	if completed_count < 0 or completed_count > MAX_CHAPTERS: return _fail("主线章数无效。")
	if completed_count <= state.chapters: return _success()
	var next := state.duplicate(true)
	var reward: int = (completed_count - state.chapters) * CHAPTER_REWARD
	next.chapters = completed_count
	next.tickets += reward
	return _commit(next, reward)

func award_win(match_id: String) -> Dictionary:
	if state.is_empty(): return _fail("请先读取收藏。")
	if not _valid_match(match_id): return _fail("对局记录无效。")
	if state.wins.has(match_id): return _success()
	var next := state.duplicate(true)
	next.wins[match_id] = true
	next.tickets += 1
	return _commit(next, 1)

func _current(expected_revision: int) -> bool:
	return not state.is_empty() and state.revision == expected_revision

func open_pack(expected_revision: int) -> Dictionary:
	if not _current(expected_revision): return _fail("收藏已变动，请重新查看。")
	if not state.pending.is_empty(): return _fail("请先查看上一批招募结果。")
	if state.tickets < 1: return _fail("招募令不足。")
	var next := state.duplicate(true)
	next.tickets -= 1
	next.seals += PACK_SEALS
	var available: Array[String] = []
	for id: String in _pool:
		if next.owned.get(id, 0) < DECKS.COPY_LIMIT: available.append(id)
	for index: int in range(PACK_SIZE):
		var pool := available if index == 0 and not available.is_empty() else _pool
		var id: String = pool[_rng.randi_range(0, pool.size() - 1)]
		var count: int = next.owned.get(id, 0)
		var status := "转印"
		if count == DECKS.COPY_LIMIT:
			next.seals += 1
		else:
			status = "首获" if count == 0 else "增补"
			count += 1
			next.owned[id] = count
		next.pending.append({"id": id, "status": status, "amount": count})
	return _commit(next)

func finish_pack(expected_revision: int) -> Dictionary:
	if not _current(expected_revision): return _fail("收藏已变动，请重新查看。")
	if state.pending.is_empty(): return _fail("没有待揭晓的招募结果。")
	var next := state.duplicate(true)
	next.pending.clear()
	return _commit(next)

func craft(card_id: String, expected_revision: int) -> Dictionary:
	if not _current(expected_revision): return _fail("收藏已变动，请重新查看。")
	if not state.pending.is_empty(): return _fail("请先查看上一批招募结果。")
	if card_id not in _pool: return _fail("这张牌无法兑换。")
	var count: int = state.owned.get(card_id, 0)
	if count >= DECKS.COPY_LIMIT: return _fail("这张牌已集齐。")
	if state.seals < CRAFT_COST: return _fail("需要 3 枚印记。")
	var next := state.duplicate(true)
	next.seals -= CRAFT_COST
	next.crafted += 1
	next.owned[card_id] = count + 1
	return _commit(next)

static func _valid_match(id: String) -> bool:
	return not id.strip_edges().is_empty() and id.length() <= 128

static func _whole(value: Variant, minimum: int = 0, maximum: int = 2147483647) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)) \
		and value >= minimum and value <= maximum and float(value) == floorf(float(value))

func _decode(raw: Variant, version: int) -> Dictionary:
	if not raw is Dictionary or not raw.get("owned") is Dictionary or not raw.get("wins") is Dictionary or not raw.get("pending") is Array: return {}
	var restored := _initial()
	for key: String in ["revision", "tickets", "seals", "chapters", "crafted"]:
		if not _whole(raw.get(key)): return {}
		restored[key] = int(raw[key])
	if restored.chapters > MAX_CHAPTERS: return {}
	for id: String in raw.wins:
		if not _valid_match(id) or not raw.wins[id] is bool or not raw.wins[id]: return {}
		restored.wins[id] = true
	for id: String in restored.owned:
		if not raw.owned.has(id): return {}
	var acquired := 0
	for id: String in raw.owned:
		var baseline: int = restored.owned.get(id, 0)
		if id not in _pool or not _whole(raw.owned[id], maxi(baseline, 1), DECKS.COPY_LIMIT): return {}
		restored.owned[id] = int(raw.owned[id])
		acquired += restored.owned[id] - baseline
	# Validate the original balance before granting any missing per-pack seals.
	var spent: int = INITIAL_TICKETS + restored.chapters * CHAPTER_REWARD + restored.wins.size() - restored.tickets
	var bonus: int = PACK_SEALS if version >= 2 else 0
	var drawn: int = acquired - restored.crafted
	var surplus: int = restored.seals + CRAFT_COST * restored.crafted - spent * bonus
	if drawn < 0 or surplus < 0 or drawn + surplus != spent * PACK_SIZE: return {}
	# Each pack increments the revision twice unless it is still open. One chapter
	# sync can credit several old chapters at once, but never more than once per chapter.
	var events: int = restored.wins.size() + spent * 2 + restored.crafted - int(not raw.pending.is_empty())
	var syncs: int = restored.revision - events
	if syncs < mini(1, restored.chapters) or syncs > restored.chapters: return {}
	if not raw.pending.is_empty():
		if spent < 1 or not _restore_receipt(restored, raw.pending, bonus, drawn, surplus): return {}
	# Receipts are granted when opened, including one awaiting reveal. The first
	# subsequent transaction persists the migrated balance and v2 atomically.
	if version == 1: restored.seals += spent * PACK_SEALS
	return restored

func _restore_receipt(restored: Dictionary, receipt: Array, bonus: int, drawn: int, surplus: int) -> bool:
	if receipt.size() != PACK_SIZE: return false
	# Undo in reverse so repeats within the same pack must have the right running count.
	var before: Dictionary = restored.owned.duplicate()
	var seals: int = restored.seals - bonus
	if seals < 0: return false
	for index: int in range(PACK_SIZE - 1, -1, -1):
		var entry: Variant = receipt[index]
		if not entry is Dictionary or not entry.get("id") is String or not entry.get("status") is String: return false
		if not _whole(entry.get("amount"), 1, DECKS.COPY_LIMIT): return false
		var id: String = entry.id
		var count := int(entry.amount)
		if before.get(id, 0) != count: return false
		if entry.get("status") == "转印":
			if count != DECKS.COPY_LIMIT or seals < 1 or surplus < 1: return false
			surplus -= 1
			seals -= 1
		else:
			drawn -= 1
			if drawn < 0: return false
			if entry.get("status") != ("首获" if count == 1 else "增补"): return false
			if count <= DECKS.find("balanced").cards.get(id, 0): return false
			before[id] = count - 1
		restored.pending.push_front({"id": id, "status": entry.status, "amount": count})
	if receipt[0].status == "转印":
		for id: String in _pool:
			if before.get(id, 0) < DECKS.COPY_LIMIT: return false
	return true

func _read_file(source: String) -> Dictionary:
	if not FileAccess.file_exists(source): return {"ok": false, "missing": true}
	var file := FileAccess.open(source, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES: return _fail("无法读取收藏存档。")
	var parser := JSON.new()
	var error := parser.parse(file.get_as_text())
	file.close()
	if error != OK or not parser.data is Dictionary or not _whole(parser.data.get("version"), 1): return _fail("收藏存档格式损坏。")
	if parser.data.version > VERSION:
		return {"ok": false, "future": true, "notice": "收藏存档来自较新版本，已保留原文件。"}
	var decoded := _decode(parser.data.get("state"), int(parser.data.version))
	if decoded.is_empty(): return _fail("收藏存档内容无效。")
	return {"ok": true, "notice": "", "state": decoded}

func _read_slot() -> Dictionary:
	var main := _read_file(path)
	var backup := _read_file(path + ".bak")
	if main.get("future", false): return main
	if backup.get("future", false): return backup
	if main.ok and (not backup.ok or main.state.revision >= backup.state.revision): return main
	if backup.ok:
		backup.recovered = true
		backup.notice = "已从备份恢复收藏。"
		return backup
	if main.get("missing", false) and backup.get("missing", false):
		return {"ok": true, "notice": "", "state": _initial()}
	return _fail("收藏存档损坏且没有有效备份，已保留原文件。")

# Godot permits two Windows writers to open the same file. Claim a directory
# instead. Windows denies deletion of an open marker, even by another instance,
# but releases the handle automatically if its owner crashes.
func _claim_writer() -> FileAccess:
	var folder := path + ".writer"
	if DirAccess.make_dir_absolute(folder) != OK:
		var previous := DirAccess.open(folder)
		if previous == null: return null
		if OS.has_feature("windows"):
			for marker in previous.get_files():
				if marker.length() == 32 and marker.is_valid_hex_number(false):
					DirAccess.remove_absolute(folder.path_join(marker))
		if DirAccess.remove_absolute(folder) != OK or DirAccess.make_dir_absolute(folder) != OK:
			return null
	var name := Crypto.new().generate_random_bytes(16).hex_encode()
	var writer := FileAccess.open(folder.path_join(name), FileAccess.WRITE)
	if writer == null:
		DirAccess.remove_absolute(folder)
		return null
	# A competing process could have reclaimed an empty directory between
	# creation and open. Only a sole marker may enter the critical section.
	if DirAccess.get_files_at(folder) != PackedStringArray([name]):
		_release_writer(writer)
		return null
	return writer

func _release_writer(writer: FileAccess) -> void:
	var marker := writer.get_path()
	writer.close()
	DirAccess.remove_absolute(marker)
	DirAccess.remove_absolute(marker.get_base_dir())

func _commit(next: Dictionary, awarded: int = 0) -> Dictionary:
	var writer := _claim_writer()
	if writer == null: return _fail("暂时无法写入收藏，请关闭其他游戏实例后重试。")
	var result := _commit_locked(next, awarded)
	_release_writer(writer)
	return result

func _commit_locked(next: Dictionary, awarded: int) -> Dictionary:
	var current := _read_slot()
	if not current.ok: return current
	if current.state != state: return _fail("收藏已变动，请重新读取。")
	next.revision += 1
	var data := JSON.stringify({"version": VERSION, "state": next})
	if data.to_utf8_buffer().size() > MAX_BYTES: return _fail("收藏存档过大，已保留原文件。")
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null: return _fail("无法写入收藏，未结算本次操作。")
	var stored := file.store_string(data)
	file.flush()
	var error := file.get_error()
	file.close()
	if not stored or error != OK or DirAccess.rename_absolute(temp, path) != OK:
		return _fail("收藏保存失败，未结算本次操作。")
	state = next
	# Mirror the committed receipt, not the balance before opening the pack.
	if DirAccess.copy_absolute(path, temp) != OK or DirAccess.rename_absolute(temp, path + ".bak") != OK:
		return _success("收藏已保存，但无法更新备份。", awarded)
	return _success("", awarded)
