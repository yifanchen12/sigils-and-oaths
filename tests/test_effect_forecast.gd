extends SceneTree

const Model = preload("res://scripts/battle.gd")
const Forecast = preload("res://scripts/effect_forecast.gd")
var checks: int = 0
var failures: int = 0

func _initialize() -> void: call_deferred("run")
func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition: failures += 1; push_error(label)

func fresh(hero: String = "warden") -> Battle:
	var game: Battle = Model.new(77, "greenwood", hero)
	game.players[0].mana = 10; game.players[0].max_mana = 10
	return game

func troop(game: Battle, kind: String, cell: Vector2i, side: int = 0) -> Dictionary:
	var unit: Dictionary = game.get_unit(game._spawn(game.definition(kind), cell, side))
	unit.summoning = false; unit.moved = false; unit.attacked = false
	return unit

func give(game: Battle, id: String) -> Dictionary:
	for zone: String in ["hand", "deck"]:
		for card: Dictionary in game.players[0][zone]:
			if card.card_id != id: continue
			if zone != "hand": game.players[0][zone].erase(card); game.players[0].hand.append(card)
			return card
	game.add_generated_card(0, id)
	return game.players[0].hand.back()

func state(game: Battle) -> String:
	return var_to_str([game.units, game.players, game.terrain, game.rng.state, game.log_lines, game.next_id])

func verify(game: Battle, action: Dictionary, label: String) -> Dictionary:
	var before: String = state(game)
	var preview: Dictionary = Forecast.predict(game, action)
	check(not preview.is_empty(), label + " has preview")
	if preview.is_empty(): return preview
	check(not Forecast.describe(preview, game).is_empty() and not Forecast.hint(preview).is_empty(), label + " has readable text")
	check(before == state(game), label + " preview and formatting do not mutate rules or RNG")
	check(game.apply_action(action).ok, label + " actual action succeeds")
	for change: Dictionary in preview.changes:
		var unit: Dictionary = game.get_unit(change.unit_id)
		check(int(unit.get("hp", 0)) == int(change.hp_after), label + " predicted health matches real result")
		check(int(unit.get("shield", 0)) == int(change.shield_after), label + " predicted shield matches real result")
		if change.has("position_after") and not unit.is_empty(): check(unit.pos == change.position_after, label + " predicted displacement matches actual")
	return preview

func test_renewal() -> void:
	const Saved = preload("res://tests/fixtures/saved_battle.gd")
	const Snapshot = preload("res://scripts/battle_snapshot.gd")
	const AI = preload("res://scripts/opponent.gd")
	const action := {"type":"hero", "target":Vector2i(-1, -1)}
	var game := fresh("grove")
	var player: Dictionary = game.players[0]
	var leader := game.commander(0)
	var origin: Vector2i = leader.pos
	var before := state(game)
	check(game.hero_targets(0).is_empty() and Forecast.predict(game, action).is_empty(), "nothing to heal or recover")
	check(not game.apply_action(action).ok and before == state(game), "an empty renewal cannot spend mana or cooldown")
	var eligible: Dictionary
	for kind: String in ["sword", "spear", "cavalry"]:
		var fallen := Saved.troop(game, kind, origin + Vector2i.UP)
		if kind == "spear": eligible = fallen.card
		fallen.hp = 0
		game._cleanup()
	# Discarding an undeployed troop is not a battlefield death.
	var burnt := Saved.give(game, "archer")
	player.hand.erase(burnt)
	player.discard.append(burnt)
	check(game.renewal_return(0) == eligible and AI.evaluate(game, action) > 0, "latest eligible casualty skips expensive and never deployed cards")
	var wounded := Saved.troop(game, "sword", origin + Vector2i.RIGHT * 4)
	var outside := Saved.troop(game, "archer", origin + Vector2i.RIGHT * 5)
	var enemy := Saved.troop(game, "sword", origin + Vector2i.UP, 1)
	wounded.hp = 1
	outside.hp = 1
	enemy.hp = 1
	leader.hp = leader.max_hp - 1
	player.discard.append_array(player.deck)
	player.deck.clear()
	player.fatigue = 5
	var size_before: int = player.hand.size()
	var preview := verify(game, action, "new renewal")
	check(preview.amount == 3 and preview.changes.size() == 2 and preview.return_id == eligible.card_id, "preview totals include capped recovery and exact returning card")
	check(leader.hp == leader.max_hp and wounded.hp == 3 and outside.hp == 1 and enemy.hp == 1, "heals friends within four, including the commander")
	check(player.fatigue == 5 and player.hand.size() == size_before + 1 and player.hand.back() == eligible and not eligible.has("unit_id") and not player.discard.has(eligible), "move one physical card without draw or duplication")
	check(Snapshot.restore(Snapshot.capture(game)).ok, "after recall the card zones and all unit identities remain saveable")
	game = fresh("grove")
	player = game.players[0]
	var lost := Saved.troop(game, "sword", game.commander(0).pos + Vector2i.UP)
	lost.hp = 0
	game._cleanup()
	while player.hand.size() < game.HAND_LIMIT: player.hand.append(player.deck.pop_back())
	check(game.hero_targets(0).is_empty() and AI.evaluate(game, action) == 0, "a full hand blocks recall without wasting the skill")
	game.commander(0).hp -= 2
	var hand: Array = player.hand.duplicate(true)
	var deck: Array = player.deck.duplicate(true)
	preview = verify(game, action, "full hand healing")
	check(preview.note.contains("手牌已满") and player.hand == hand and player.deck == deck and player.discard.has(lost.card), "full hand preserves the casualty and the draw pile")
	for revision: int in [2, 3]:
		game = fresh("warden")
		game.tactics_revision = revision
		game.commander(0).hp -= 3
		var ward := verify(game, {"type":"hero", "target":game.commander(0).pos}, "ward %d" % revision)
		check(ward.changes[0].shield_delta == (3 if revision == 2 else 2) and game.players[0].mana == (8 if revision == 2 else 7), "ward uses the actual match revision")

func run() -> void:
	test_renewal()
	for weather: String in ["clear", "rain", "sun"]:
		var game: Battle = fresh("pyromancer")
		game.weather = weather
		var caster: Dictionary = troop(game, "mage", Vector2i(4, 5))
		var victim: Dictionary = troop(game, "spear", Vector2i(4, 3), 1); victim.shield = 1
		game.terrain[victim.pos] = "fort"
		var preview: Dictionary = verify(game, {"type": "unit_skill", "unit_id": caster.id, "target": victim.pos}, "mage skill " + weather)
		check(preview.amount == game.fire_damage(3) and not game.players[0].spell_boost_used, "mage skill does not consume or apply commander card passive")
	for used: bool in [false, true]:
		for weather: String in ["clear", "rain", "sun"]:
			var game: Battle = fresh("pyromancer")
			game.weather = weather; game.players[0].spell_boost_used = used
			troop(game, "sword", Vector2i(4, 5))
			var victim: Dictionary = troop(game, "spear", Vector2i(4, 3), 1); victim.shield = 2
			var card: Dictionary = give(game, "bolt")
			var expected: int = game.spell_damage(game.definition("bolt"), 0)
			var preview: Dictionary = verify(game, {"type": "play", "card_uid": card.uid, "target": victim.pos}, "fire card " + weather + str(used))
			check(preview.amount == expected, "spell passive and weather use authoritative amount")
	var game: Battle = fresh()
	var caster: Dictionary = troop(game, "healer", Vector2i(4, 5)); caster.hp = 4
	verify(game, {"type": "unit_skill", "unit_id": caster.id, "target": caster.pos}, "healer caps self heal")
	game = fresh(); caster = troop(game, "sword", Vector2i(4, 5))
	var ally: Dictionary = troop(game, "sword", Vector2i(4, 3)); ally.hp = 1
	var card: Dictionary = give(game, "heal")
	verify(game, {"type": "play", "card_uid": card.uid, "target": ally.pos}, "healing card cap")
	game = fresh(); caster = troop(game, "sword", Vector2i(4, 5)); caster.shield = 1
	verify(game, {"type": "unit_skill", "unit_id": caster.id, "target": caster.pos}, "infantry self ward")
	game = fresh(); ally = troop(game, "sword", Vector2i(5, 8)); ally.shield = 1
	card = give(game, "ward")
	verify(game, {"type": "play", "card_uid": card.uid, "target": ally.pos}, "ward replaces rather than stacks")
	game = fresh(); ally = troop(game, "sword", Vector2i(5, 8)); ally.hp = 4; ally.shield = 4
	verify(game, {"type": "hero", "target": ally.pos}, "hero simultaneous capped heal and shield")
	game = fresh("pyromancer"); game.weather = "sun"
	var victim: Dictionary = troop(game, "spear", Vector2i(5, 6), 1); victim.shield = 1
	verify(game, {"type": "hero", "target": victim.pos}, "hero fire uses weather without card passive")
	game = fresh(); caster = troop(game, "sword", Vector2i(4, 6))
	var center := Vector2i(4, 4)
	for cell: Vector2i in [center, center + Vector2i.LEFT, center + Vector2i.RIGHT, center + Vector2i.DOWN]: troop(game, "archer", cell, 1)
	ally = troop(game, "sword", center + Vector2i.UP)
	var outside: Dictionary = troop(game, "sword", center + Vector2i.RIGHT * 2, 1)
	card = give(game, "nova")
	var preview: Dictionary = verify(game, {"type": "play", "card_uid": card.uid, "target": center}, "area fire")
	check(preview.changes.size() == 4 and ally.hp == ally.max_hp and outside.hp == outside.max_hp, "area forecast excludes allies and targets outside cross")
	for blocked: bool in [false, true]:
		game = fresh(); caster = troop(game, "sword", Vector2i(4, 6))
		victim = troop(game, "spear", Vector2i(4, 4), 1)
		if blocked: game.terrain[game.repulse_destination(victim, 0)] = "mountain"
		card = give(game, "repulse")
		verify(game, {"type": "play", "card_uid": card.uid, "target": victim.pos}, "repulse blocked=" + str(blocked))
	game = fresh(); caster = troop(game, "sword", Vector2i(4, 6)); victim = troop(game, "spear", Vector2i(4, 4), 1); victim.shield = 5
	card = give(game, "dispel")
	verify(game, {"type": "play", "card_uid": card.uid, "target": victim.pos}, "dispel only removes shield")
	game = fresh(); caster = troop(game, "mage", Vector2i(4, 6)); victim = troop(game, "sword", Vector2i(4, 3), 1)
	var before: String = state(game)
	check(Forecast.predict(game, {"type": "unit_skill", "unit_id": caster.id, "target": victim.pos}).is_empty(), "unit skill preview rejects range three")
	game.players[0].mana = 0; before = state(game)
	check(Forecast.predict(game, {"type": "unit_skill", "unit_id": caster.id, "target": Vector2i(4, 5)}).is_empty() and state(game) == before, "unaffordable or empty target produces no preview or mutation")
	print("EFFECT FORECAST CHECKS: %d | FAILURES: %d" % [checks, failures])
	quit(0 if failures == 0 else 1)
