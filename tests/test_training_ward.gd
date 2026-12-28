extends SceneTree
## Lesson eight keeps the dangerous spell legal for inspection, then teaches its safe order.
const Course = preload("res://scripts/training.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("WARD: " + label)

func _initialize() -> void:
	var lesson := Course.new()
	var field: Battle = lesson.prepare(7)
	var spell := {"type": "hero", "target": Course.CAIRN_POST}
	check(lesson.lesson == 7 and Course.LESSONS[7].name == "最后一面盾", "directly selectable")
	check(field.hero(0).id == "pyromancer" and field.hero(0).effect == "firestrike", "player commands the pyromancer")
	check(field.cell_name(Course.EMBER_POST) == "F3" and field.cell_name(Course.CAIRN_POST) == "F5", "coordinates match the instructions")
	check(field.hero_targets(0) == [Course.CAIRN_POST] and not lesson.allows(field, spell), "can preview the only target before paying")
	check(field.apply_action(spell).ok and field.winner == 1 and field.commander(0).is_empty(), "without the guided guardrail, the real fall effect is lethal")

	field = lesson.prepare(7)
	var hero := field.commander(0)
	var foe := field.unit_at(Course.CAIRN_POST)
	var player: Dictionary = field.players[0]
	check(hero.pos == Course.EMBER_POST and hero.hp == 1 and hero.shield == 0, "reset restores the exposed commander")
	check(foe.card.card_id == "cairn_colossus" and foe.hp == 4 and foe.shield == 0, "wounded colossus can fall to one cast")
	check(player.hand.size() == 1 and player.hand[0].card_id == "ward" and player.mana == 4, "one shield and exactly enough mana")
	var shield := {"type": "play", "card_uid": player.hand[0].uid, "target": Course.EMBER_POST}
	check(not lesson.allows(field, {"type": "end_turn"}) and not lesson.allows(field, {"type": "play", "card_uid": shield.card_uid, "target": Course.CAIRN_POST}), "cannot skip the ward or shield the enemy")
	check(lesson.allows(field, shield) and field.apply_action(shield).ok, "pay for a ward on the commander")
	lesson.step_index += 1
	check(hero.hp == 1 and hero.shield == 3 and player.hand.is_empty() and player.mana == 3, "ward resolves and payment leaves one skill")
	check(not lesson.allows(field, shield) and not lesson.allows(field, {"type": "hero", "target": Course.EMBER_POST}), "only the marked enemy is approved")
	check(lesson.allows(field, spell) and field.apply_action(spell).ok, "pay for the marked firestrike")
	lesson.step_index += 1
	check(lesson.complete() and field.winner == -1 and field.unit_at(Course.CAIRN_POST).is_empty(), "lesson complete without a match reward")
	check(field.players[1].discard.has(foe.card) and hero.hp == 1 and hero.shield == 2, "the defeated unit reaches discard and consumes one shield")
	check(player.mana == 0 and player.skill_cooldown == field.hero(0).cooldown, "normal skill cost and cooldown")
	check(lesson.conclusion(field).contains("1 生命、2 护盾") and not lesson.allows(field, spell), "conclusion reflects the real survivor")
	field = lesson.prepare(7)
	check(not lesson.complete() and lesson.step_index == 0 and field.players[0].skill_cooldown == 0 and field.players[0].hand.size() == 1, "repeat restores the opening")
	check(lesson.prepare(0).hero(0).id == "warden", "changing lessons restores the usual commander")
	print("WARD TRAINING: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
