extends RefCounted
## Search only readable card information, including a troop's inherited skill.

const CATALOG = preload("res://data/cards.tres")
const TYPE_NAMES := {"unit": "部队", "spell": "法术", "environment": "环境", "trap": "陷阱"}

static func compact(value: String) -> String:
	var result := value.to_lower()
	for separator: String in [" ", "\t", "\n", "\r", "　", "·", "・"]:
		result = result.replace(separator, "")
	return result

static func matches(card: Dictionary, query: String) -> bool:
	var words := query.replace("　", " ").replace("\t", " ").replace("\n", " ").replace("\r", " ").split(" ", false)
	if words.is_empty(): return true
	var readable := "%s %s %s %s %s" % [card.get("name", ""), card.get("tag", ""), card.get("text", ""), TYPE_NAMES.get(card.get("type", ""), ""), CATALOG.SET_NAMES.get(card.get("set_id", ""), "基础卡牌")]
	if card.get("type") == "unit":
		var skill: Dictionary = CATALOG.find(str(card.get("kind", ""))).get("skill", {})
		readable += " %s %s" % [skill.get("name", ""), skill.get("text", "")]
	if card.get("generated_only", false): readable += " 后手专属 对局生成"
	var haystack := compact(readable)
	for word: String in words:
		if not haystack.contains(compact(word)): return false
	return true
