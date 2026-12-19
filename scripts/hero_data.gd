class_name HeroData
extends Resource

@export var heroes: Array[Dictionary] = []
var _legacy: Array[Dictionary] = []

## Rebuild the shared 0.75 roster once, without changing the current resource.
## Both the historical rules hash and in-progress matches use this same table.
func legacy_heroes() -> Array[Dictionary]:
	if _legacy.is_empty():
		_legacy = heroes.duplicate(true)
		for hero: Dictionary in _legacy:
			match hero.id:
				"warden":
					hero.cost = 2
					hero.amount = 3
					hero.skill_text = "为指挥官 3 格内一名友军恢复 2 生命，并获得 3 护盾（护盾上限 5）。"
				"grove":
					hero.erase("max_cost")
					hero.skill_text = "为指挥官 4 格内友军恢复 2 生命，并抽 1 张牌。"
	return _legacy

func find(hero_id: String, legacy: bool = false) -> Dictionary:
	var roster := legacy_heroes() if legacy else heroes
	for hero: Dictionary in roster:
		if hero.id == hero_id: return hero
	return roster[0]
