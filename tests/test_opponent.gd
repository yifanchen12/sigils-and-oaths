extends SceneTree

const BattleModel = preload("res://scripts/battle.gd")
const EnemyAI = preload("res://scripts/opponent.gd")
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + message)

func fresh() -> Battle:
	var game: Battle = BattleModel.new(77, "greenwood", "grove", "warden")
	game.terrain.clear()
	game.players[0].hand.clear()
	game.players[0].mana = 0
	game.commander(0).pos = Vector2i(0, 9)
	game.commander(1).pos = Vector2i(11, 0)
	return game

func troop(game: Battle, kind: String, at: Vector2i, side: int) -> Dictionary:
	var unit: Dictionary = game.get_unit(game._spawn(game.definition(kind), at, side))
	unit.summoning = false
	unit.moved = false
	unit.attacked = false
	return unit

func run() -> void:
	test_ranged_position()
	test_safe_draw()
	test_healer_support()
	test_public_information()
	test_mage_armor_choice()
	test_commander_pressure()
	print("OPPONENT CHECKS: %d | FAILURES: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)

func test_commander_pressure() -> void:
	var game := fresh()
	var scout := troop(game, "sword", Vector2i(3, 5), 0)
	troop(game, "spear", Vector2i(2, 5), 1)
	game.turn = 18
	var early := EnemyAI._approach_field(game, scout)
	check(early[scout.pos] == 0, "before full mana the nearby defender anchors approach")
	game.turn = 19
	var late := EnemyAI._approach_field(game, scout)
	check(late[scout.pos] > 0 and late[scout.pos + Vector2i.RIGHT] < late[scout.pos], "late attack routes around a decoy toward the commander")
	check(late[game.commander(1).pos + Vector2i.DOWN] == 0, "a commander firing position ends the route")
	game.objective = {"required":2}
	check(EnemyAI._approach_field(game, scout) == early, "alternate victory conditions keep objective play")
	game.objective.clear()
	game.tactics_revision = 2
	check(EnemyAI._approach_field(game, scout) == early, "a resumed historical battle retains the original AI")

func test_ranged_position() -> void:
	var game: Battle = fresh()
	var archer: Dictionary = troop(game, "archer", Vector2i(4, 4), 0)
	var enemy: Dictionary = troop(game, "sword", Vector2i(4, 3), 1)
	var before: String = var_to_str([game.players, game.units, game.turn])
	var action: Dictionary = EnemyAI.choose(game)
	check(before == var_to_str([game.players, game.units, game.turn]), "choosing a position does not mutate battle")
	check(action.type == "move" and action.get("unit_id", -1) == archer.id, "adjacent archer repositions before attacking")
	if action.type == "move":
		check(game.apply_action(action).ok and game.distance(archer.pos, enemy.pos) > 1, "reposition legally leaves melee range")
		var follow: Dictionary = EnemyAI.choose(game)
		check(follow.type == "attack" and follow.get("unit_id", -1) == archer.id, "ranged reposition preserves same-turn attack")
		if follow.type == "attack":
			game.apply_action(follow)
			check(archer.hp == archer.max_hp and enemy.hp < enemy.max_hp, "ranged attack lands without avoidable melee retaliation")
	var victory: Battle = fresh()
	victory.commander(1).pos = Vector2i(4, 3)
	victory.commander(1).hp = 1
	troop(victory, "archer", Vector2i(4, 4), 0)
	var winning: Dictionary = EnemyAI.choose(victory)
	check(winning.type == "attack" and victory.apply_action(winning).ok and victory.winner == 0, "immediate commander kill takes priority over retreat")

func test_safe_draw() -> void:
	var game: Battle = fresh()
	game.players[0].deck.resize(1)
	game.players[0].fatigue = 3
	game.commander(0).hp = 2
	game.players[0].mana = 10
	game.add_generated_card(0, "insight")
	var draw: Dictionary = game.players[0].hand[0]
	check(EnemyAI.evaluate(game, {"type": "play", "card_uid": draw.uid, "target": Vector2i(-1, -1)}) < 0, "AI refuses draw-two with one card left and lethal fatigue")

func test_public_information() -> void:
	var game: Battle = fresh()
	troop(game, "sword", Vector2i(5, 6), 0)
	var first: Dictionary = EnemyAI.choose(game)
	for card: Dictionary in game.players[1].hand: card.card_id = "bolt"
	game.players[1].deck.reverse()
	check(first == EnemyAI.choose(game), "enemy hidden hand and deck order cannot influence decision")

func test_healer_support() -> void:
	var game: Battle = fresh()
	var healer: Dictionary = troop(game, "healer", Vector2i(3, 7), 0)
	var wounded: Dictionary = troop(game, "sword", Vector2i(6, 7), 0)
	wounded.hp = 1
	wounded.moved = true
	wounded.attacked = true
	var action: Dictionary = EnemyAI.choose(game)
	check(action.type == "move" and action.get("unit_id", -1) == healer.id, "healer seeks reachable support position")
	if action.type == "move":
		check(game.apply_action(action).ok and game.distance(healer.pos, wounded.pos) <= 1, "healer moves adjacent to wounded ally rather than rushing past")

func test_mage_armor_choice() -> void:
	for weather: String in ["clear", "rain", "sun"]:
		var game: Battle = fresh()
		game.players[0].mana = 1
		game.weather = weather
		game.weather_remaining = 2 if weather != "clear" else 0
		var mage: Dictionary = troop(game, "mage", Vector2i(4, 4), 0)
		mage.moved = true
		var defender: Dictionary = troop(game, "spear", Vector2i(4, 2), 1)
		game.terrain[defender.pos] = "fort"
		check(game.damage_preview(mage, defender) == 1 and game.fire_damage(3) > 1, "actual armor makes the spell more effective than the free shot")
		var action: Dictionary = EnemyAI.choose(game)
		check(action.type == "unit_skill" and action.get("unit_id", -1) == mage.id and action.target == defender.pos, "mage spends available mana to pierce armor: " + weather)
		if action.type == "unit_skill":
			check(game.apply_action(action).ok and defender.hp == defender.max_hp - game.fire_damage(3) and mage.hp == mage.max_hp and game.players[0].mana == 0, "chosen spell deals actual weather damage without retaliation and pays mana")
	var game: Battle = fresh()
	var mage: Dictionary = troop(game, "mage", Vector2i(4, 4), 0)
	mage.moved = true
	var defender: Dictionary = troop(game, "spear", Vector2i(4, 2), 1)
	game.terrain[defender.pos] = "fort"
	var action: Dictionary = EnemyAI.choose(game)
	check(action.type == "attack" and game.apply_action(action).ok, "mage without mana retains its legal normal attack")
	game = fresh(); game.players[0].mana = 1
	mage = troop(game, "mage", Vector2i(4, 4), 0); mage.moved = true
	defender = troop(game, "archer", Vector2i(4, 2), 1)
	defender.hp = 2; defender.shield = 1
	var guard: Dictionary = troop(game, "spear", Vector2i(5, 2), 1); guard.guarding = true
	check(game.attack_defender(mage, defender).id == guard.id, "ordinary shot would be intercepted by the neighboring spear")
	action = EnemyAI.choose(game)
	check(action.type == "unit_skill" and action.get("unit_id", -1) == mage.id and action.target == defender.pos, "mage selects a shield-aware lethal spell that bypasses guard")
	if action.type == "unit_skill":
		check(game.apply_action(action).ok and game.get_unit(defender.id).is_empty() and guard.hp == guard.max_hp, "actual spell removes the shielded target and leaves the guard unharmed")
