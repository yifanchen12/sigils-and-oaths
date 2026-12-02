extends RefCounted
## Read-only character memories derived exclusively from saved, already-read lines.
const CODEX := "res://data/narrative/codex.json"
const CardNames = preload("res://scripts/card_names.gd")

static func build(campaign: RefCounted) -> Dictionary:
	var result := {"profiles": [], "scenes": {}, "unlocked_count": 0, "read_lines": 0}
	var codex: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CODEX))
	var people: Dictionary = {}
	for entry: Dictionary in codex.entries:
		if entry.category == "人物": people[entry.id] = entry
	var history: Array = campaign.backlog() if campaign != null else []
	var sources: Dictionary = {}
	var line_nodes: Dictionary = {}
	for line: Dictionary in history:
		var chapter_id: String = str(line.get("chapter_id", ""))
		if not sources.has(chapter_id):
			var loaded: Dictionary = campaign._source(chapter_id)
			if not loaded.ok: continue
			sources[chapter_id] = loaded.source
			var lookup: Dictionary = {}
			for node_id: String in loaded.source.nodes:
				var node: Dictionary = loaded.source.nodes[node_id]
				if node.type != "dialogue": continue
				for authored: Dictionary in node.lines: lookup[authored.id] = node_id
			line_nodes[chapter_id] = lookup
		# A choice or ending is not an authored character utterance. Do not infer
		# speakers or relationships from prose, names in text, flags or portraits.
		if not line_nodes[chapter_id].has(line.id): continue
		var scene_id: String = chapter_id + ":" + str(line_nodes[chapter_id][line.id])
		if not result.scenes.has(scene_id):
			result.scenes[scene_id] = {"id": scene_id, "chapter_id": chapter_id,
				"chapter": str(line.chapter), "lines": [], "participants": []}
		var scene: Dictionary = result.scenes[scene_id]
		var row := {"id": str(line.id), "speaker_id": str(line.speaker_id),
			"speaker": str(line.speaker), "text": CardNames.display_text(str(line.text))}
		scene.lines.append(row)
		result.read_lines += 1
		if row.speaker_id != "narrator" and not row.speaker_id.is_empty():
			if not scene.participants.any(func(person: Dictionary) -> bool: return person.id == row.speaker_id):
				scene.participants.append({"id": row.speaker_id, "name": row.speaker})
	for id: String in people:
		var entry: Dictionary = people[id]
		var appearances: Array = []
		var chapters: Array[String] = []
		var last_line: Dictionary = {}
		var companions: Dictionary = {}
		for scene: Dictionary in result.scenes.values():
			if not scene.participants.any(func(person: Dictionary) -> bool: return person.id == id): continue
			appearances.append(scene.id)
			if not chapters.has(scene.chapter_id): chapters.append(scene.chapter_id)
			for line: Dictionary in scene.lines:
				if line.speaker_id == id: last_line = line.duplicate(true)
			for person: Dictionary in scene.participants:
				if person.id != id: companions[person.id] = person.name
		var unlocked: bool = not appearances.is_empty()
		if unlocked: result.unlocked_count += 1
		result.profiles.append({"id": id, "unlocked": unlocked,
			"title": str(entry.title) if unlocked else "尚未结识的同伴",
			"subtitle": str(entry.subtitle) if unlocked else "在旅途中读到人物发言后，留下记忆。",
			"portrait": str(entry.portrait) if unlocked else "",
			"scenes": appearances, "chapters": chapters,
			"last_line": last_line, "companions": companions})
	return result

static func profile(data: Dictionary, id: String) -> Dictionary:
	for row: Dictionary in data.get("profiles", []):
		if row.id == id: return row
	return {}
