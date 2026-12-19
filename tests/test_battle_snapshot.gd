extends SceneTree

const Snapshot = preload("res://scripts/battle_snapshot.gd")
const Model = preload("res://scripts/battle.gd")
const Fixture = preload("res://tests/fixtures/saved_battle.gd")
var checks: int = 0
var failures: int = 0

func _initialize() -> void: call_deferred("run")
func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition: failures += 1; push_error(label)

func roundtrip(battle: RefCounted) -> Dictionary:
	return Snapshot.restore(JSON.parse_string(JSON.stringify(Snapshot.capture(battle), "", true, true)))

func invalid(data: Dictionary, label: String) -> void:
	var result: Dictionary = Snapshot.restore(data)
	check(not result.ok and result.has("message"), label)

func test_roundtrip() -> bool:
	var original: RefCounted = Fixture.rich()
	var data: Dictionary = Snapshot.capture(original)
	check(data.rng_seed is String and data.rng_state is String, "RNG uses exact decimal strings")
	var result: Dictionary = roundtrip(original)
	check(result.ok, "rich snapshot validates after JSON conversion")
	if not result.ok: push_error(result.message); return false
	var restored: RefCounted = result.battle
	check(Snapshot.capture(restored) == data, "all authoritative fields survive JSON roundtrip")
	check(restored.units != [] and restored.units[0].pos is Vector2i and restored.units[0].id is int, "engine coordinates and IDs reconstructed")
	check(restored.hero(1).name == "军道扣车队长" and Model.HEROES.find("pyromancer").name != restored.hero(1).name, "NPC identity restored without resource mutation")
	var target: Dictionary = restored.unit_at(Vector2i(5, 3))
	check(restored.attack_defender(restored.unit_at(Vector2i(5, 5)), target).id == restored.unit_at(Vector2i(4, 3)).id, "earlier guard still selected when two guards can intercept")
	for index: int in range(12): check(original.rng.randi() == restored.rng.randi(), "next RNG sample matches " + str(index))
	data.players[0].hand.clear(); data.units[0].hp = 1; data.terrain[0] = "water"
	check(not original.players[0].hand.is_empty() and original.units[0].hp != 1 and original.ground(Vector2i.ZERO) != "water", "capture does not alias model")
	var same: Dictionary = Snapshot.capture(original)
	for step: int in range(12):
		var actions: Array = original.get_legal_actions(original.active_side)
		check(actions == restored.get_legal_actions(restored.active_side), "legal actions match after restore")
		var action: Dictionary = {"type": "end_turn"} if step % 3 == 0 else actions[0]
		check(original.apply_action(action).ok and restored.apply_action(action).ok, "same continued action succeeds")
		check(Snapshot.capture(original) == Snapshot.capture(restored), "continued state stays identical")
		if original.winner != -1: break
	check(original.advance_clock(0.375) == restored.advance_clock(0.375) and Snapshot.capture(original) == Snapshot.capture(restored), "fractional clock continues identically")
	check(original.advance_clock(100) == restored.advance_clock(100) and Snapshot.capture(original) == Snapshot.capture(restored), "timeout hands over identically")
	check(not same.is_empty(), "baseline captured")
	return true

func test_skills_and_special_states() -> bool:
	for kind: String in ["sword", "spear", "cavalry", "archer", "mage", "healer"]:
		var game: RefCounted = Model.new(51)
		game.players[0].mana = 10; game.players[0].max_mana = 10
		var unit: Dictionary = Fixture.troop(game, kind, Vector2i(5, 5))
		Fixture.troop(game, "sword", Vector2i(5, 4), 1)
		unit.hp = 1
		if kind == "cavalry": unit.moved = true; unit.last_move_distance = 3
		var targets: Array = game.skill_targets(unit)
		check(not targets.is_empty(), "skill fixture has target " + kind)
		if targets.is_empty(): return false
		check(game.apply_action({"type": "unit_skill", "unit_id": unit.id, "target": targets[0]}).ok, "actual skill before save " + kind)
		var loaded: Dictionary = roundtrip(game)
		check(loaded.ok and Snapshot.capture(loaded.battle) == Snapshot.capture(game), "actual skill state survives " + kind)
		if not loaded.ok: push_error(loaded.message); return false
		game.end_turn(); loaded.battle.end_turn(); game.end_turn(); loaded.battle.end_turn()
		check(Snapshot.capture(game) == Snapshot.capture(loaded.battle), "next own turn resets skill/guard identically " + kind)
	for outcome: int in [0, 1, 2]:
		var game: RefCounted = Model.new(52)
		if outcome in [1, 2]: game.commander(0).hp = 0
		if outcome in [0, 2]: game.commander(1).hp = 0
		game._cleanup(); game._check_winner()
		var loaded: Dictionary = roundtrip(game)
		check(loaded.ok and loaded.battle.winner == outcome, "terminal state roundtrip " + str(outcome))
	var custom: RefCounted = Model.new(57, "rivergate", "grove", "warden", "custom", "bastion", 90, Model.DECKS.find("assault"))
	check(roundtrip(custom).ok and roundtrip(custom).battle.deck(0).cards == custom.deck(0).cards, "custom deck definition retained")
	var fatigue: RefCounted = Model.new(58)
	fatigue.players[0].discard.append_array(fatigue.players[0].deck)
	fatigue.players[0].deck.clear()
	fatigue.players[0].fatigue = 2
	var loaded: Dictionary = roundtrip(fatigue)
	check(loaded.ok, "empty deck and fatigue validate")
	fatigue.end_turn(); loaded.battle.end_turn(); fatigue.end_turn(); loaded.battle.end_turn()
	check(Snapshot.capture(fatigue) == Snapshot.capture(loaded.battle) and fatigue.players[0].fatigue == 3, "fatigue damage and draw order retained")
	return true

func test_invalid() -> bool:
	var base: Dictionary = Snapshot.capture(Fixture.rich())
	for key: String in ["version", "map_id", "rules", "rng_state", "rng_seed", "turn", "next_id", "players", "units", "terrain", "log", "time_remaining"]:
		var data: Dictionary = base.duplicate(true); data.erase(key); invalid(data, "missing " + key)
	for value: Variant in [-1, 1.2, "1", true, NAN, INF]:
		var data: Dictionary = base.duplicate(true); data.turn = value; invalid(data, "bad turn")
	for value: Variant in [1.0, "9223372036854775808", "-9223372036854775809", "1e2", "001", " 42", "-0"]:
		var data: Dictionary = base.duplicate(true); data.rng_state = value; invalid(data, "bad exact RNG state")
	for value: String in ["9223372036854775807", "-9223372036854775808", "0"]:
		var data: Dictionary = base.duplicate(true); data.rng_state = value
		var loaded: Dictionary = Snapshot.restore(data)
		check(loaded.ok and Snapshot.capture(loaded.battle).rng_state == value, "full signed 64-bit state roundtrips")
	var data: Dictionary = base.duplicate(true); data.version = 99
	check(Snapshot.restore(data).get("protected", false), "future snapshot version is protected")
	data = base.duplicate(true); data.rules = "f".repeat(64)
	check(Snapshot.restore(data).get("protected", false), "different rules cannot be silently reinterpreted")
	data = base.duplicate(true); data.active_side = 1; invalid(data, "turn parity")
	data = base.duplicate(true); data.winner = 0; invalid(data, "invented victory")
	data = base.duplicate(true); data.map_id = "absent"; invalid(data, "unknown map")
	data = base.duplicate(true); data.units[1].pos = data.units[0].pos; invalid(data, "overlapping units")
	data = base.duplicate(true); data.units[0].pos = [-1, 2]; invalid(data, "off-map position")
	data = base.duplicate(true); data.units[0].pos = [1.5, 2]; invalid(data, "fractional position")
	data = base.duplicate(true); data.units[0].hp = 0; invalid(data, "unresolved death")
	data = base.duplicate(true); data.units[0].hp = 999; invalid(data, "health above maximum")
	data = base.duplicate(true); data.units[0].attacked = 1; invalid(data, "numeric action flag")
	data = base.duplicate(true); data.units[2].card.unit_id = 1; invalid(data, "wrong deployed association")
	data = base.duplicate(true); data.units[2].erase("card"); invalid(data, "missing deployed card")
	data = base.duplicate(true); data.players[0].hand[0].uid = data.units[0].id; invalid(data, "card ID collides with unit")
	data = base.duplicate(true); data.players[0].hand.append(data.players[0].hand[0]); invalid(data, "duplicate card across zones")
	data = base.duplicate(true); data.players[0].card_total += 1; invalid(data, "lost card")
	data = base.duplicate(true); data.players[0].hand[0].card_id = "missing"; invalid(data, "unknown card")
	data = base.duplicate(true); data.players[0].hero_id = "missing"; invalid(data, "unknown hero")
	data = base.duplicate(true); data.players[0].deck_counts.sword = 100; invalid(data, "illegal original deck")
	data = base.duplicate(true); data.players[0].mana = 11; invalid(data, "excess mana")
	data = base.duplicate(true); data.time_remaining = 91; invalid(data, "timer overflow")
	data = base.duplicate(true); data.weather = "clear"; invalid(data, "inconsistent weather duration")
	data = base.duplicate(true); data.terrain[0] = "unknown"; invalid(data, "unknown terrain")
	data = base.duplicate(true); data.terrain.pop_back(); invalid(data, "missing map cell")
	check(Snapshot.restore(base).ok, "rejections do not mutate valid source snapshot")
	return true

func test_spells_and_heroes() -> bool:
	for card_id: String in ["rampart", "trail", "rain", "fog", "sun", "snow", "clear_skies", "frostbind", "exchange", "onslaught", "march", "ward", "insight"]:
		var game: RefCounted = Model.new(63)
		game.players[0].mana = 10; game.players[0].max_mana = 10
		var ally: Dictionary = Fixture.troop(game, "sword", Vector2i(5, 5))
		var enemy: Dictionary = Fixture.troop(game, "spear", Vector2i(5, 4), 1)
		var target: Vector2i = ally.pos
		match card_id:
			"rain", "fog", "sun", "snow", "insight": target = Vector2i(-1, -1)
			"clear_skies": game.weather = "rain"; game.weather_remaining = 3; target = Vector2i(-1, -1)
			"frostbind": target = enemy.pos
			"exchange": game.commander(0).pos = Vector2i(3, 5); game.terrain[Vector2i(3, 5)] = "plain"
			"onslaught": ally.moved = true; ally.attacked = true
			"march": ally.moved = true
		var card: Dictionary = Fixture.give(game, card_id)
		if card_id == "insight":
			while game.players[0].hand.size() < Model.HAND_LIMIT: game.add_generated_card(0, "bolt")
		check(game.apply_action({"type": "play", "card_uid": card.uid, "target": target}).ok, "real spell before save " + card_id)
		var loaded: Dictionary = roundtrip(game)
		check(loaded.ok and Snapshot.capture(loaded.battle) == Snapshot.capture(game), "spell result preserved " + card_id)
		if not loaded.ok: return false
		game.end_turn(); loaded.battle.end_turn()
		check(Snapshot.capture(game) == Snapshot.capture(loaded.battle), "spell state survives next turn " + card_id)
	for hero: String in ["warden", "pyromancer", "grove"]:
		var game: RefCounted = Model.new(64, "greenwood", hero)
		game.players[0].mana = 10; game.players[0].max_mana = 10
		game.commander(0).hp = 12
		var cell: Vector2i = game.commander(0).pos + Vector2i.RIGHT
		Fixture.troop(game, "sword", cell, 1)
		var target: Vector2i = cell if hero == "pyromancer" else (Vector2i(-1, -1) if hero == "grove" else game.commander(0).pos)
		check(game.apply_action({"type": "hero", "target": target}).ok, "real hero skill before save " + hero)
		var loaded: Dictionary = roundtrip(game)
		check(loaded.ok and Snapshot.capture(loaded.battle) == Snapshot.capture(game), "hero cooldown, heal and draw preserved " + hero)
	return true

func test_preset_revision() -> bool:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/v043-pretuning-battle.json"))
	check(raw.version == 5 and raw.rules == Snapshot.v043_rules_signature(), "real 0.43 version and exact original signature")
	var migrated: Dictionary = Snapshot.restore(raw)
	check(migrated.ok, "mid-battle 0.43 Frost versus Lantern restores")
	if not migrated.ok: return false
	var battle: Battle = migrated.battle
	var updated: Dictionary = Snapshot.capture(battle)
	var normalized: Dictionary = JSON.parse_string(JSON.stringify(updated))
	raw.rules = normalized.rules
	raw.version = normalized.version
	check(normalized.pending_orders.is_empty(), "no pending order is introduced in a real old battle")
	raw["pending_orders"] = []
	check(battle.opening.is_empty(), "legacy migration never grants opening preparation")
	raw["opening"] = {}
	check(raw == legacy_display(normalized), "legacy migration copies all gameplay state while refreshing card names")
	check(battle.deck(0).cards.sword == 3 and battle.deck(1).cards.shore_medic == 3, "old public preset compositions survive migration")
	var new_battle := Model.new(43161, "rivergate", "warden", "warden", "frost_engine", "lantern_convoy")
	check(new_battle.deck(0).cards.sword == 1 and new_battle.deck(1).cards.shore_medic == 2, "new battles use revised presets")
	var again: Dictionary = Snapshot.restore(normalized)
	check(again.ok and Snapshot.capture(again.battle) == updated, "resaving a migrated old battle keeps its exact card zones and counts")
	var changed: Dictionary = updated.duplicate(true)
	changed.players[0].deck_counts.sword -= 1
	changed.players[0].deck_counts.cavalry += 1
	check(Model.DECKS.validate_counts(changed.players[0].deck_counts, Model.CATALOG.cards).is_empty(), "mismatched fixture deck is otherwise a legal 30-card deck")
	invalid(changed, "neither released preset revision is allowed to drift")
	return true

func test_edict_revision() -> bool:
	var proof: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/v055-active-edict.json"))
	var raw: Dictionary = proof.snapshot
	check(raw.version == 12 and raw.rules == Snapshot.v055_rules_signature() and raw.rules != Snapshot.rules_signature(), "actual 0.55 build signature")
	var restored := Snapshot.restore(raw)
	check(restored.ok, "continued the archived Harbor mirror match")
	if not restored.ok: return false
	var battle: Battle = restored.battle
	for side: int in [0, 1]:
		check(battle.deck(side).cards == Snapshot.EDICT_V055.cards and battle.deck(side).description == Snapshot.EDICT_V055.description,
			"each old stock deck retains its own cards and description")
	var spoiled: Dictionary = raw.duplicate(true)
	spoiled.rules = Snapshot.rules_signature()
	invalid(spoiled, "old header cannot use the new rules signature")
	spoiled = raw.duplicate(true)
	spoiled.players[1].deck_counts = Model.DECKS.find("glassroad_edict").cards
	invalid(spoiled, "a current recipe cannot be substituted in an old match")
	spoiled = Snapshot.capture(battle)
	spoiled.players[0].deck_counts.bolt = 1
	spoiled.players[0].deck_counts.frostbind = 1
	invalid(spoiled, "hybrid recipe cannot masquerade as a released preset")
	return check_archived_decisions(battle, proof)

func test_frost_revision() -> bool:
	var proof: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/v056-active-frost.json"))
	var raw: Dictionary = proof.snapshot
	check(raw.version == 13 and raw.rules == Snapshot.v056_rules_signature() and raw.rules != Snapshot.rules_signature(), "actual 0.56 release signature")
	var restored := Snapshot.restore(raw)
	check(restored.ok, "continued the previous release's Rivergate match")
	if not restored.ok: return false
	var battle: Battle = restored.battle
	check(battle.tactics_revision == 1 and battle.deck(0).cards == Snapshot.FROST_V056.cards and battle.deck(0).description == Snapshot.FROST_V056.description,
		"the old in-progress match retains its policy, published list and description")
	var spoiled: Dictionary = raw.duplicate(true)
	spoiled.players[0].deck_counts = Model.DECKS.find("frost_engine").cards
	invalid(spoiled, "the new roster cannot be inserted into a 0.56 battle")
	spoiled = raw.duplicate(true)
	spoiled.tactics_revision = Model.CURRENT_TACTICS
	invalid(spoiled, "a pre-0.57 header cannot opt into a newer policy")
	var fresh := Model.new(56037, "rivergate", "warden", "warden", "frost_engine", "glassroad_edict")
	check(fresh.deck(0).cards.gate_veteran == 1 and fresh.deck(0).cards.breakwater_guard == 1, "a fresh Frost game uses both line holders")
	var resume := roundtrip(fresh)
	check(resume.ok and resume.battle.tactics_revision == Model.CURRENT_TACTICS, "the current policy survives a new save and reload")
	spoiled = Snapshot.capture(fresh)
	spoiled.tactics_revision = 100
	invalid(spoiled, "an unknown tactics revision is protected")
	return check_archived_decisions(battle, proof)

func test_commander_revision() -> bool:
	# Captured with the published Windows 0.75 PCK (ec4185db5f350502), Godot 4.7.2.
	const OLD_RULES := "fc650cdd945d38824acbe42526ae83bb5201a3cde7918e29be9facf82aa4248a"
	var fresh := Model.new(76075, "greenwood", "warden", "grove")
	fresh.set_commander_identity(1, "渠首管事岑槐", "terrain_fort")
	fresh.players[0].mana = 2
	fresh.players[0].max_mana = 2
	fresh.players[1].max_mana = 2
	fresh.commander(0).hp = 17
	fresh.commander(1).hp = 14
	var current := Snapshot.capture(fresh)
	check(Snapshot.v075_rules_signature() == OLD_RULES and current.rules != OLD_RULES, "new and archived commander catalogs have distinct signatures")
	for revision: int in [1, 2, 3]:
		var mixed := current.duplicate(true)
		if revision == 1: mixed.erase("tactics_revision")
		else: mixed.tactics_revision = revision
		if revision == 3: mixed.rules = OLD_RULES
		check(Snapshot.restore(mixed).get("protected", false), "a mismatched AI and commander ruleset is protected: " + str(revision))
	var early := current.duplicate(true)
	early.version = 14
	early.erase("opening")
	check(Snapshot.restore(early).get("protected", false), "a v14 save cannot opt into the 0.76 rules")
	var old := current.duplicate(true)
	old.rules = OLD_RULES
	old.tactics_revision = 2
	var loaded := Snapshot.restore(old)
	check(loaded.ok, "0.75 v15 match restores")
	if not loaded.ok: return false
	var battle: Battle = loaded.battle
	check(JSON.stringify(Snapshot.capture(battle), "", true, true).sha256_text() == "866499b609973cfaf34579b0f7db3d8439ff4cad474416e2c985ac5403dff080", "archived board loads without migration drift")
	check(JSON.stringify([battle.hero(0), battle.hero(1)]).sha256_text() == "0236cdabf34fdbb9a35803749b6498a80a763a5d28f327c59dcf6396343161bf", "both player and named NPC keep their 0.75 skill metadata")
	check(battle.apply_action({"type": "hero", "target": battle.commander(0).pos}).ok and battle.commander(0).shield == 3, "old blessing still costs two and grants three shield")
	battle.end_turn()
	var hand_size: int = battle.players[1].hand.size()
	check(battle.apply_action({"type": "hero", "target": Vector2i(-1, -1)}).ok and battle.players[1].hand.size() == hand_size + 1, "old NPC renewal still draws")
	loaded = roundtrip(battle)
	if not loaded.ok: return false
	battle = loaded.battle
	check(JSON.stringify(Snapshot.capture(battle), "", true, true).sha256_text() == "cedc4339b3e036825ae96d0190d6af3cc8649ee37ef6e53f72541dced1d9177e", "old match resaves after both skills without changing any field")
	for step: int in range(22):
		check(battle.apply_action(preload("res://scripts/opponent.gd").choose(battle)).ok, "continued 0.75 move " + str(step))
	check(JSON.stringify(Snapshot.capture(battle), "", true, true).sha256_text() == "e42d0438b57eb00e4456302e84bfb86023793a4a77b090c73fdab7f6df759b45", "continued 0.75 AI reaches the same complete board, log and RNG")
	check(Snapshot.capture(fresh) == current, "legacy actions never change the new match")
	return true

func check_archived_decisions(battle: Battle, proof: Dictionary) -> bool:
	var ai = preload("res://scripts/opponent.gd")
	for i: int in range(proof.next_actions.size()):
		var action: Dictionary = ai.choose(battle)
		var encoded := action.duplicate(true)
		if encoded.get("target") is Vector2i: encoded.target = [encoded.target.x, encoded.target.y]
		check(JSON.parse_string(JSON.stringify(encoded)) == proof.next_actions[i], "same next decision as the packaged " + str(proof.release) + " game, step " + str(i))
		check(battle.apply_action(action).ok, "recorded action still resolves")
		if i == 5:
			var resumed := roundtrip(battle)
			check(resumed.ok and Snapshot.capture(battle) == Snapshot.capture(resumed.battle), "upgraded in-progress game can be saved and reopened")
			if not resumed.ok: return false
			battle = resumed.battle
	var after: Dictionary = JSON.parse_string(JSON.stringify(legacy_display(Snapshot.capture(battle)), "", true, true))
	after.erase("version")
	after.erase("rules")
	check(battle.opening.is_empty(), "archived release continues without opening preparation")
	after.erase("opening")
	check(JSON.stringify(after, "", true, true).sha256_text() == proof.after_sha256, "continued state including RNG and every card matches " + str(proof.release))
	return true

func legacy_display(data: Dictionary) -> Dictionary:
	# Archived release hashes include old display names in units and combat logs.
	# Translate only those strings; IDs, RNG, stats and every action stay in the hash.
	var text: String = JSON.stringify(data)
	for card: Dictionary in Model.CATALOG.cards:
		var previous: String = preload("res://scripts/card_names.gd").PREVIOUS.get(card.id, card.name)
		text = text.replace(card.name, previous)
	return JSON.parse_string(text)

func test_cosmetic_names() -> bool:
	var names = preload("res://scripts/card_names.gd")
	for card: Dictionary in Model.CATALOG.cards:
		if card.type != "unit": continue
		var battle := Model.new(63063)
		var actor := Fixture.troop(battle, card.id, Vector2i(5, 5))
		actor.name = names.PREVIOUS[card.id]
		var restored := roundtrip(battle)
		check(restored.ok, "previous card label can be restored: " + card.id)
		if not restored.ok: return false
		check(restored.battle.get_unit(actor.id).name == card.name, "old unit label updates to the current card name")
		actor.name = "剧情专名·" + card.id
		restored = roundtrip(battle)
		check(restored.ok and restored.battle.get_unit(actor.id).name == actor.name, "custom story identities are preserved")
	var changed: Array[Dictionary] = Model.CATALOG.cards.duplicate(true)
	changed[0].cost += 1
	check(Snapshot._relay_signature(changed, Model.DECKS.decks, Model.MAPS.maps, Snapshot.CURRENT_RULES) != Snapshot.rules_signature(), "cosmetic compatibility cannot hide a changed gameplay cost")
	var seen: Dictionary = {}
	for card: Dictionary in Model.CATALOG.cards:
		check(card.name != names.PREVIOUS.get(card.id, card.name) and not seen.has(card.name), "each card has a distinct new display name")
		seen[card.name] = true
	for deck: Dictionary in Model.DECKS.decks:
		var before: String = deck.description
		var rendered: String = names.display_text(before)
		for card: Dictionary in Model.CATALOG.cards:
			if before.contains(names.PREVIOUS[card.id]):
				check(rendered.contains(card.name) and not rendered.contains(names.PREVIOUS[card.id]), "preset advice names the card that is actually in the library")
		check(deck.description == before, "display conversion preserves saved preset metadata")
	for lesson: Dictionary in preload("res://scripts/training.gd").LESSONS:
		for step: Dictionary in lesson.steps:
			if step.has("card"):
				check(step.text.contains(Model.CATALOG.find(step.card).name), "training instructions identify the renamed hand card")
	return true

func run() -> void:
	for method: String in ["test_roundtrip", "test_skills_and_special_states", "test_invalid", "test_spells_and_heroes", "test_preset_revision", "test_edict_revision", "test_frost_revision", "test_commander_revision", "test_cosmetic_names"]:
		check(call(method) == true, method + " completed without runtime interruption")
	print("BATTLE SNAPSHOT CHECKS: %d | FAILURES: %d | DISPLAY: %s" % [checks, failures, DisplayServer.get_name()])
	quit(0 if failures == 0 else 1)
