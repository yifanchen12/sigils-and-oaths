class_name DeckStore
extends RefCounted
## Named deck snapshots. Only successful mutations upgrade the old single deck.

const CATALOG = preload("res://data/cards.tres")
const DECKS = preload("res://data/decks.tres")
const VERSION := 2
const SLOT_COUNT := 6
const MAX_NAME := 12
const DEFAULT_NAME := "自定义军势"
const MAX_BYTES := 65536
const MAX_REVISION := 2147483647
enum Edit { SAVE, SELECT, DELETE }

var path: String
var _last_revision := -1

func _init(save_path: String = "user://custom_deck.json") -> void:
	path = save_path

func definition(counts: Dictionary) -> Dictionary:
	return {"id": "custom", "name": DEFAULT_NAME, "description": "己方使用本地套牌。可另选对手预组，默认对手使用均衡军势。", "cards": DECKS.canonical_counts(counts, CATALOG.cards)}

func _entry(index: int, label: String, counts: Dictionary) -> Dictionary:
	var deck := definition(counts)
	deck.name = label
	deck.slot = index
	return deck

static func _fail(message: String) -> Dictionary:
	return {"ok": false, "message": message}

static func _library(slots: Array[Dictionary], active: int, revision: int) -> Dictionary:
	return {"ok": true, "slots": slots, "active": active, "revision": revision,
		"definition": slots[active].duplicate(true) if active >= 0 else {}}

static func _blank_slots() -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	for index: int in range(SLOT_COUNT): slots.append({})
	return slots

static func _whole(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)) and float(value) == floorf(float(value))

static func _trim(label: String) -> String:
	return label.replace("　", " ").strip_edges()

static func _name_error(label: String, slots: Array[Dictionary], index: int) -> String:
	if label.is_empty(): return "请填写套牌名称。"
	if label.length() > MAX_NAME: return "套牌名称最多 %d 个字。" % MAX_NAME
	for pos: int in range(label.length()):
		var code := label.unicode_at(pos)
		if code < 32 or (code >= 127 and code <= 159) or code in [91, 93, 0xfeff] \
				or (code >= 0x200b and code <= 0x200f) or (code >= 0x2028 and code <= 0x202e) or (code >= 0x2066 and code <= 0x2069):
			return "套牌名称不能含有方括号、换行或控制字符。"
	for deck: Dictionary in slots:
		if not deck.is_empty() and deck.slot != index and label.nocasecmp_to(deck.name) == 0:
			return "已有同名套牌，请换一个名称。"
	return ""

func _read_path(source: String) -> Dictionary:
	if not FileAccess.file_exists(source): return {"ok": false, "missing": true}
	var file := FileAccess.open(source, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES: return _fail("无法读取套牌文件。")
	var parser := JSON.new()
	var error := parser.parse(file.get_as_text())
	file.close()
	if error != OK or not parser.data is Dictionary: return _fail("套牌文件格式损坏。")
	var data: Dictionary = parser.data
	var version: Variant = data.get("version")
	if not _whole(version) or version < 1: return _fail("套牌版本无效。")
	if version > VERSION: return {"ok": false, "future": true, "message": "套牌来自较新版本，当前版本不会覆盖它。"}
	var slots := _blank_slots()
	if version == 1:
		var message := DECKS.validate_counts(data.get("cards"), CATALOG.cards)
		if not message.is_empty(): return _fail(message)
		slots[0] = _entry(0, DEFAULT_NAME, data.cards)
		return _library(slots, 0, 0)
	if not _whole(data.get("revision")) or data.revision < 1 or data.revision > MAX_REVISION:
		return _fail("套牌存档修订号无效。")
	if not data.get("slots") is Array or data.slots.size() != SLOT_COUNT:
		return _fail("套牌栏位数量无效。")
	if not _whole(data.get("active")) or data.active < -1 or data.active >= SLOT_COUNT:
		return _fail("套牌选用记录无效。")
	var active := int(data.active)
	var populated := false
	for index: int in range(SLOT_COUNT):
		var item: Variant = data.slots[index]
		if not item is Dictionary: return _fail("套牌栏位格式无效。")
		if item.is_empty(): continue
		if not item.get("name") is String or item.name != _trim(item.name): return _fail("套牌名称格式无效。")
		var message := _name_error(item.name, slots, index)
		if not message.is_empty(): return _fail(message)
		message = DECKS.validate_counts(item.get("cards"), CATALOG.cards)
		if not message.is_empty(): return _fail(message)
		slots[index] = _entry(index, item.name, item.cards)
		populated = true
	if (active < 0 and populated) or (active >= 0 and slots[active].is_empty()):
		return _fail("选用的套牌不存在。")
	return _library(slots, active, int(data.revision))

func _read_library() -> Dictionary:
	var primary := _read_path(path)
	var backup := _read_path(path + ".bak")
	if primary.get("future", false): return primary
	if backup.get("future", false): return backup
	if primary.ok and (not backup.ok or primary.revision >= backup.revision): return primary
	if backup.ok:
		backup.recovered = true
		backup.message = "已从上次有效备份恢复套牌。"
		return backup
	if primary.get("missing", false) and backup.get("missing", false):
		return _library(_blank_slots(), -1, 0)
	return backup if primary.get("missing", false) else primary

func load_library() -> Dictionary:
	var library := _read_library()
	if library.ok: _last_revision = library.revision
	return library

func load_deck() -> Dictionary:
	var library := load_library()
	if library.ok and library.active == -1: return _fail("尚未保存自定义套牌。")
	return library

func save_deck(counts: Variant) -> Dictionary:
	# Legacy callers overwrite only their active slot, retaining its name.
	var library := _read_library()
	if not library.ok: return library
	var revision: int = library.revision if _last_revision < 0 else _last_revision
	return save_slot(maxi(library.active, 0), library.definition.get("name", DEFAULT_NAME), counts, revision)

func save_slot(index: int, label: String, counts: Variant, expected_revision: int) -> Dictionary:
	var message := DECKS.validate_counts(counts, CATALOG.cards)
	if not message.is_empty(): return _fail(message)
	return _edit(Edit.SAVE, index, expected_revision, _entry(index, _trim(label), counts))

func select_slot(index: int, expected_revision: int) -> Dictionary:
	return _edit(Edit.SELECT, index, expected_revision)

func delete_slot(index: int, expected_revision: int) -> Dictionary:
	return _edit(Edit.DELETE, index, expected_revision)

func _edit(action: Edit, index: int, expected_revision: int, deck: Dictionary = {}) -> Dictionary:
	if index < 0 or index >= SLOT_COUNT: return _fail("套牌栏位无效。")
	var writer := _claim_writer()
	if writer == null: return _fail("暂时无法写入套牌，请关闭其他游戏实例后重试。")
	var result := _edit_locked(action, index, expected_revision, deck)
	_release_writer(writer)
	if result.ok: _last_revision = result.revision
	return result

func _edit_locked(action: Edit, index: int, expected_revision: int, deck: Dictionary) -> Dictionary:
	var current := _read_library()
	if not current.ok: return current
	if current.revision != expected_revision: return _fail("套牌已变动，请重新读取后再操作。")
	var slots: Array[Dictionary] = current.slots
	var active: int = current.active
	if action != Edit.SAVE and slots[index].is_empty(): return _fail("这个栏位还没有套牌。")
	match action:
		Edit.SAVE:
			var message := _name_error(deck.name, slots, index)
			if not message.is_empty(): return _fail(message)
			slots[index] = deck
			active = index
		Edit.SELECT:
			if active == index: return current
			active = index
		Edit.DELETE:
			slots[index] = {}
			if active == index:
				active = slots.find_custom(func(item: Dictionary) -> bool: return not item.is_empty())
	if current.revision >= MAX_REVISION: return _fail("套牌存档已达到修订上限。")
	var next := _library(slots, active, current.revision + 1)
	return _persist(next, not current.get("recovered", false))

func _persist(library: Dictionary, backup_primary: bool) -> Dictionary:
	var records: Array[Dictionary] = []
	for deck: Dictionary in library.slots:
		records.append({} if deck.is_empty() else {"name": deck.name, "cards": deck.cards})
	var data := JSON.stringify({"version": VERSION, "revision": library.revision, "active": library.active, "slots": records})
	if data.to_utf8_buffer().size() > MAX_BYTES: return _fail("套牌存档过大，已保留原文件。")
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null: return _fail("保存失败，无法写入本地套牌文件。")
	var stored := file.store_string(data)
	file.flush()
	var error := file.get_error()
	file.close()
	if not stored or error != OK:
		DirAccess.remove_absolute(temp)
		return _fail("写入未完成，原套牌已保留。")
	# Keep the last valid library, never a damaged or stale primary.
	if backup_primary and FileAccess.file_exists(path):
		var backup := path + ".bak"
		var staged := backup + ".tmp"
		if DirAccess.dir_exists_absolute(staged) or DirAccess.copy_absolute(path, staged) != OK or DirAccess.rename_absolute(staged, backup) != OK:
			DirAccess.remove_absolute(temp)
			if FileAccess.file_exists(staged): DirAccess.remove_absolute(staged)
			return _fail("无法保留上次套牌，未覆盖原文件。")
	if DirAccess.rename_absolute(temp, path) != OK:
		DirAccess.remove_absolute(temp)
		return _fail("无法替换套牌文件，已保留上次存档。")
	return library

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
