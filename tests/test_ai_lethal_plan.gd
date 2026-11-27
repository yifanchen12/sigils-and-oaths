extends SceneTree
const Model = preload("res://scripts/battle.gd")
const AI = preload("res://scripts/opponent.gd")
const Plan = preload("res://scripts/ai_lethal_plan.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const Fixture = preload("res://tests/fixtures/saved_battle.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)

func fresh(hero: String = "warden") -> RefCounted:
	var game := Model.new(65010, "greenwood", hero, "warden", "assault", "assault")
	for cell: Vector2i in game.terrain: game.terrain[cell] = "plain"
	for side: int in [0, 1]:
		game.players[side].deck.append_array(game.players[side].hand)
		game.players[side].hand.clear()
		game.players[side].skill_cooldown = 2
	game.commander(0).pos = Vector2i(1, 1)
	game.commander(1).pos = Vector2i(7, 5)
	game.players[0].mana = 10
	game.players[0].max_mana = 10
	return game

func give(game: RefCounted, id: String) -> Dictionary:
	for item: Dictionary in game.players[0].deck:
		if item.card_id != id: continue
		game.players[0].deck.erase(item)
		game.players[0].hand.append(item)
		return item
	game.add_generated_card(0, id)
	return game.players[0].hand.back()

func beacon(game: RefCounted) -> Dictionary:
	var unit: Dictionary = Fixture.troop(game, "healer", Vector2i(4, 5))
	unit.moved = true
	unit.attacked = true
	return unit

func apply_plan(game: RefCounted, expected_size: int, label: String) -> void:
	var before: Dictionary = Snapshot.capture(game)
	var result: Dictionary = Plan.find_plan(game)
	check(Snapshot.capture(game) == before, label + ": planner preserves complete state and RNG")
	check(result.actions.size() == expected_size, label + ": expected bounded sequence size")
	for action: Dictionary in result.actions:
		check(game.apply_action(action).ok, label + ": real action legal")
	check(game.winner == 0, label + ": real rules end in victory")

func test_original_failure() -> void:
	var game := fresh()
	var medic := beacon(game)
	medic.attacked = false; medic.hp = 3
	game.commander(1).hp = 8
	game.players[0].mana = 4
	give(game, "bolt"); give(game, "bolt")
	check(Snapshot.validate(Snapshot.capture(game)).ok, "original fixture is a valid complete battle")
	var action: Dictionary = AI.choose(game)
	check(action.type == "play" and game.hand_card(0, action.card_uid).card_id == "bolt", "do not spend lethal mana healing two nonessential HP")
	check(game.apply_action(action).ok, "first chosen bolt is legal")
	action = AI.choose(game)
	check(action.type == "play" and game.apply_action(action).ok and game.winner == 0, "replanning chooses second bolt and wins now")

func test_spell_families() -> void:
	var game := fresh(); beacon(game)
	game.commander(1).hp = 6; game.commander(1).shield = 5
	game.players[0].mana = 5
	give(game, "bolt"); give(game, "shatter_bolt")
	var plan: Dictionary = Plan.find_plan(game)
	check(not plan.actions.is_empty() and game.hand_card(0, plan.actions[0].card_uid).card_id == "shatter_bolt", "shield removal must precede ordinary spell damage")
	apply_plan(game, 2, "shatter plus bolt")
	game = fresh(); beacon(game); game.commander(1).hp = 11; game.players[0].mana = 7
	give(game, "kiln_lance"); give(game, "bolt")
	apply_plan(game, 2, "different single-target damage cards")
	game = fresh(); beacon(game); game.commander(1).hp = 12; game.players[0].mana = 6
	give(game, "bolt"); give(game, "bolt"); give(game, "bolt")
	apply_plan(game, 3, "three-action bound")
	game = fresh(); beacon(game); game.commander(1).hp = 16
	for i: int in range(4): give(game, "bolt")
	check(Plan.find_plan(game).actions.is_empty(), "four-step finish is deliberately beyond the bounded planner")

func test_weather_boost_and_limits() -> void:
	var game := fresh("pyromancer"); beacon(game); game.commander(1).hp = 9; game.players[0].mana = 4
	give(game, "bolt"); give(game, "bolt")
	apply_plan(game, 2, "first spell boost occurs once")
	game = fresh("pyromancer"); beacon(game); game.commander(1).hp = 10; game.players[0].mana = 4
	give(game, "bolt"); give(game, "bolt")
	check(Plan.find_plan(game).actions.is_empty(), "two spells cannot both claim the first-spell boost")
	game.commander(1).hp = 9; game.players[0].spell_boost_used = true
	check(Plan.find_plan(game).actions.is_empty(), "already used first-spell boost stays used")
	game = fresh(); beacon(game); game.commander(1).hp = 8; game.players[0].mana = 4
	give(game, "bolt"); give(game, "bolt")
	game.weather = "rain"; game.weather_remaining = 2
	check(Plan.find_plan(game).actions.is_empty(), "rain removes enough damage to prevent the finish")
	game.weather = "clear"; game.commander(1).shield = 1
	check(Plan.find_plan(game).actions.is_empty(), "remaining shield prevents a false lethal")
	game.commander(1).shield = 0; game.players[0].mana = 3
	check(Plan.find_plan(game).actions.is_empty(), "shared mana cannot pay for both spells")
	game.players[0].mana = 4; game.commander(1).pos = Vector2i(8, 5)
	check(Plan.find_plan(game).actions.is_empty(), "spell cannot reach outside friendly three-tile casting")
	game = fresh(); beacon(game); game.commander(1).hp = 10; game.players[0].mana = 4
	give(game, "bolt"); give(game, "bolt"); game.weather = "sun"; game.weather_remaining = 2
	apply_plan(game, 2, "sun increases both spells through actual fire rules")

func test_skills_and_attacks() -> void:
	var game := fresh(); game.commander(1).hp = 7; game.players[0].mana = 3
	var mage: Dictionary = Fixture.troop(game, "mage", Vector2i(5, 5))
	mage.moved = true
	# A spear absorbs the stronger ordinary attack but cannot intercept spells.
	var guard: Dictionary = Fixture.troop(game, "spear", Vector2i(7, 6), 1); guard.guarding = true
	give(game, "bolt")
	apply_plan(game, 2, "mage active plus spell bypasses guard")
	game = fresh("pyromancer"); game.commander(0).pos = Vector2i(4, 5); game.commander(1).hp = 9
	game.players[0].mana = 5; game.players[0].skill_cooldown = 0
	give(game, "bolt")
	apply_plan(game, 2, "hero fire plus first boosted spell")
	game = fresh(); game.commander(1).hp = 4; game.players[0].mana = 0
	var archer1: Dictionary = Fixture.troop(game, "archer", Vector2i(5, 5))
	var archer2: Dictionary = Fixture.troop(game, "archer", Vector2i(7, 3))
	archer1.moved = true; archer2.moved = true
	apply_plan(game, 2, "two safe ranged ordinary attacks")
	game = fresh(); game.commander(1).hp = 4; game.players[0].mana = 1
	var archer: Dictionary = Fixture.troop(game, "archer", Vector2i(5, 5)); archer.moved = true
	check(Plan.find_plan(game).actions.is_empty(), "ordinary attack and active share one unit action")
	guard = Fixture.troop(game, "spear", Vector2i(7, 6), 1); guard.guarding = true
	game.commander(1).hp = 1
	check(Plan.find_plan(game).actions.is_empty(), "guard invalidates apparent ordinary-attack commander lethal")
	game = fresh(); game.commander(1).hp = 3; game.players[0].mana = 1
	mage = Fixture.troop(game, "mage", Vector2i(5, 5)); mage.summoning = true
	check(Plan.find_plan(game).actions.is_empty(), "new troops cannot cast or attack")
	mage.summoning = false; mage.attacked = true
	check(Plan.find_plan(game).actions.is_empty(), "spent unit cannot act again")
	mage.attacked = false; mage.skill_used = true
	guard = Fixture.troop(game, "spear", Vector2i(7, 6), 1); guard.guarding = true
	check(Plan.find_plan(game).actions.is_empty(), "used skill cannot bypass the remaining guard")

func test_privacy_and_unknown_effects() -> void:
	var game := fresh(); beacon(game); game.commander(1).hp = 8; game.players[0].mana = 4
	give(game, "bolt"); give(game, "bolt")
	var known: Dictionary = Plan.find_plan(game)
	game.players[1].deck.reverse()
	for i: int in range(4): game.players[1].hand.append(game.players[1].deck.pop_back())
	game.rng.randi()
	check(Plan.find_plan(game).actions == known.actions, "enemy private draw order and hand do not affect a public finish")
	var trap: Dictionary = Fixture.give(game, "countercurrent_ward", 1)
	game.players[1].hand.erase(trap)
	game.traps.append({"side":1, "card":trap, "unit_id":game.commander(1).id, "pos":Vector2i(-1, -1)})
	check(Plan.find_plan(game).actions.is_empty(), "public hidden-trap count cancels certainty")
	game.traps[0].unit_id = -1; game.traps[0].pos = Vector2i(0, 0); game.traps[0].card.card_id = "anchor_snare"
	check(Plan.find_plan(game).actions.is_empty(), "hidden trap identity and location do not change fallback")
	game = fresh(); beacon(game); game.commander(1).hp = 3
	give(game, "nova")
	check(Plan.find_plan(game).actions.is_empty(), "collateral area/fall chains are left to existing policy")
	game = fresh(); game.commander(1).hp = 20
	var sword: Dictionary = Fixture.troop(game, "sword", Vector2i(6, 5)); sword.hp = 1
	check(Plan.find_plan(game).candidates == 0, "a fatal retaliation is excluded from certain multi-action plans")

func test_resource_domains() -> void:
	var game := fresh(); game.commander(1).hp = 6; game.players[0].mana = 2
	var archer: Dictionary = Fixture.troop(game, "archer", Vector2i(5, 5)); archer.moved = true
	var card := give(game, "bolt")
	# Artificial resource-domain collision, not a persisted game fixture. The
	# current allocator is global, but planning must not conflate the two APIs.
	card.uid = archer.id
	apply_plan(game, 2, "same numeric card UID and unit ID remain separate resources")

func test_bound_and_cost() -> void:
	var game := fresh(); game.commander(1).hp = 9; game.commander(1).shield = 5
	for i: int in range(8): give(game, "shatter_bolt")
	for cell: Vector2i in [Vector2i(5, 5), Vector2i(7, 3), Vector2i(9, 5), Vector2i(7, 7), Vector2i(6, 4), Vector2i(8, 6)]:
		var unit: Dictionary = Fixture.troop(game, "archer", cell); unit.moved = true
	var before: Dictionary = Snapshot.capture(game)
	var peak_usec := 0
	var nodes := 0
	for i: int in range(40):
		var start := Time.get_ticks_usec()
		var plan: Dictionary = Plan.find_plan(game)
		peak_usec = maxi(peak_usec, Time.get_ticks_usec() - start)
		nodes = maxi(nodes, int(plan.nodes))
		check(plan.nodes <= Plan.MAX_NODES and plan.candidates <= Plan.MAX_CANDIDATES, "bounded stress iteration %d" % i)
	check(Snapshot.capture(game) == before, "stress search leaves every field and RNG unchanged")
	print("LETHAL PLAN STRESS | 40 searches | peak_us ", peak_usec, " | peak_nodes ", nodes)

func run() -> void:
	test_original_failure()
	test_spell_families()
	test_weather_boost_and_limits()
	test_skills_and_attacks()
	test_privacy_and_unknown_effects()
	test_resource_domains()
	test_bound_and_cost()
	print("AI LETHAL PLAN CHECKS: %d | FAILURES: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
