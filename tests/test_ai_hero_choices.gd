extends SceneTree
const Model = preload("res://scripts/battle.gd")
const AI = preload("res://scripts/opponent.gd")
const Fixture = preload("res://tests/fixtures/saved_battle.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func fresh(coin: bool, hero := "pyromancer") -> Battle:
	var game := Model.new(4079, "greenwood", "warden", hero, "cairn_watch", "balanced")
	var red: Dictionary = game.players[1]
	red.max_mana = 1 if coin else 2
	check(game.apply_action({"type": "end_turn"}).ok, "start red turn")
	for card: Dictionary in red.hand.duplicate():
		if card.card_id == "initiative" and coin: continue
		red.hand.erase(card)
		red.discard.append(card)
	game.commander(1).attacked = true
	check(red.mana == (2 if coin else 3) and red.hand.size() == int(coin), "isolate hero actions")
	return game

func enemy(game: Battle, card: String, distance: int, hp: int) -> Vector2i:
	var cell: Vector2i = game.commander(1).pos + Vector2i.DOWN * distance
	Fixture.troop(game, card, cell, 0).hp = hp
	return cell

func expect(game: Battle, kind: String, label: String, target := Vector2i(-1, -1)) -> void:
	var action: Dictionary = AI.choose(game)
	check(action.type == kind and (kind != "hero" or action.target == target), label)
	check(game.apply_action(action).ok, label + ": legal action")

func test_initiative() -> void:
	var game := fresh(true)
	enemy(game, "archer", 5, 4)
	expect(game, "end_turn", "save initiative when out of range")
	game = fresh(true)
	var archer := enemy(game, "archer", 4, 4)
	expect(game, "play", "spend initiative at range four")
	expect(game, "hero", "use the extra mana", archer)
	check(game.unit_at(archer).is_empty() and game.players[1].mana == 0, "safe kill resolved")
	game = fresh(true)
	enemy(game, "archer", 4, 4)
	game.players[1].skill_cooldown = 1
	expect(game, "end_turn", "save initiative during cooldown")
	game = fresh(true, "warden")
	expect(game, "play", "enable self blessing")
	expect(game, "hero", "shield commander", game.commander(1).pos)
	game = fresh(true, "warden")
	game.commander(1).shield = 5
	expect(game, "end_turn", "save initiative when blessing has no recipient")

func test_initiative_fall() -> void:
	var game := fresh(true)
	game.commander(1).hp = 1
	enemy(game, "cairn_colossus", 2, 4)
	expect(game, "end_turn", "save initiative when the only skill target is fatal")
	check(game.players[1].hand.size() == 1, "keep initiative for a later turn")
	game = fresh(true)
	game.commander(1).hp = 1
	var stone := enemy(game, "cairn_colossus", 2, 4)
	var safe := enemy(game, "archer", 3, 1)
	expect(game, "play", "enable the safe alternative")
	expect(game, "hero", "ignore the fatal target after initiative", safe)
	check(game.winner == -1 and game.unit_at(safe).is_empty() and not game.unit_at(stone).is_empty(), "only the archer falls")
	game = fresh(true)
	game.commander(1).hp = 1
	game.commander(1).shield = 1
	stone = enemy(game, "cairn_colossus", 2, 4)
	expect(game, "play", "shield makes the follow-up safe")
	expect(game, "hero", "kill the colossus through initiative", stone)
	check(game.winner == -1 and game.unit_at(stone).is_empty() and game.commander(1).hp == 1
		and game.commander(1).shield == 0, "shield absorbs the lethal fall")

func test_firestrike() -> void:
	for alternative: bool in [false, true]:
		var game := fresh(false)
		game.commander(1).hp = 1
		enemy(game, "cairn_colossus", 2, 4)
		if alternative:
			var safe := enemy(game, "archer", 3, 1)
			expect(game, "hero", "avoid fatal fall and take safe kill", safe)
		else:
			expect(game, "end_turn", "decline the only fatal fall")
		check(game.winner == -1 and not game.commander(1).is_empty(), "avoid self defeat")
	var battle := fresh(false)
	battle.commander(1).hp = 1
	var stone := enemy(battle, "cairn_colossus", 3, 4)
	expect(battle, "hero", "fall outside the cross is safe", stone)
	check(battle.winner == -1 and battle.unit_at(stone).is_empty(), "safe fall resolved")
	battle = fresh(false)
	enemy(battle, "cairn_colossus", 3, 5)
	var bow := enemy(battle, "archer", 4, 1)
	expect(battle, "hero", "finish the archer instead of a nonlethal hit", bow)
	battle = fresh(false)
	enemy(battle, "archer", 3, 1)
	battle.commander(0).pos = battle.commander(1).pos + Vector2i.DOWN * 4
	battle.commander(0).hp = 4
	expect(battle, "hero", "commander lethal has priority", battle.commander(0).pos)
	check(battle.winner == 1, "red victory resolved")

func run() -> void:
	test_initiative()
	test_initiative_fall()
	test_firestrike()
	print("AI HERO CHOICES: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
