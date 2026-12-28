extends SceneTree
## Losing a carrier matters even when the commander's shield absorbs the entire hit.
const MainScene = preload("res://scenes/main.tscn")
const Session = preload("res://scripts/campaign_session.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const STONE := Vector2i(7, 9)

var game: Control
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func settle() -> void:
	for frame: int in 5: await process_frame

func exercise(trap: String) -> Array:
	var setup: Dictionary = Session.Campaign.new().index.scenarios.c07_saltlane_school
	var battle: Battle = Session.create_encounter(setup).battle
	var escort := battle.escort_unit()
	var leader := battle.commander(0)
	check(escort.pos == Vector2i(7, 3) and battle.unit_at(STONE).is_empty(), "chapter seven escort starts at H9")
	# Stage the casualty, then resolve every card from hand through the normal rules.
	escort.pos = STONE + Vector2i.LEFT
	var stone := battle._place_objective_unit("cairn_colossus", STONE, 1)
	stone.hp = 4
	check(battle.end_turn().ok, "red turn")
	if not trap.is_empty():
		for card: Dictionary in battle.players[1].hand:
			if card.card_id == "initiative":
				check(battle.apply_action({"type": "play", "card_uid": card.uid, "target": Vector2i(-1, -1)}).ok, "red spends initiative")
				break
		var target: Vector2i = STONE if trap == "countercurrent_ward" else battle.commander(1).pos
		battle.add_generated_card(1, trap)
		var ward: Dictionary = battle.players[1].hand.back()
		check(ward.card_id == trap and battle.apply_action({"type": "play", "card_uid": ward.uid, "target": target}).ok, "enemy sets a real hand trap")
	check(battle.end_turn().ok, "blue turn")
	escort.hp = 3
	leader.hp = 1
	leader.shield = 1
	battle.add_generated_card(0, "bolt")
	var spell: Dictionary = battle.players[0].hand.back()
	check(spell.card_id == "bolt" and battle.card_targets(spell.uid, 0).has(STONE), "hand spell targets the colossus")
	game._new_match(battle.match_seed, battle)
	await settle()
	var before := Snapshot.capture(battle)
	var prompt: AcceptDialog = game.fatigue_warning
	game._select_card(spell.uid)
	game._on_cell_hovered(STONE)
	check(game.fall_preview.get("winner") == 1 and not game.fall_preview.get("commander_falls", true), "escort defeat despite surviving commander")
	check(game.board.predicted_losses.get(escort.id) == 3 and game.board.predicted_gains.get(leader.id, {}).get("shield") == -1, "bars distinguish shield damage and escort death")
	check(game.hint.text.contains("失利") and game.hint.get_theme_color("font_color") == game.RED, "escort defeat gets danger styling")
	check(game.info_body.text.contains("担架队") and game.info_body.text.contains("生命 3 → 0"), "inspection identifies the casualty")
	var shown := [game.hint.text, game.info_body.text, game.fall_preview.duplicate(true)]
	game._on_cell_clicked(STONE, MOUSE_BUTTON_LEFT)
	await settle()
	check(prompt.visible and prompt.get_ok_button().has_focus(), "return is the default")
	check(prompt.detail.text.contains("担架队") and prompt.detail.text.contains("3 → 0") and not prompt.detail.text.contains("1 → 1"), "warning names the fallen carrier, not an unharmed leader")
	check(prompt.detail.text.contains("隐藏陷阱") == (not trap.is_empty()), "uncertainty tracks visible trap count")
	shown.append_array([prompt.heading.text, prompt.outcome.text, prompt.detail.text])
	check(not str(shown).contains("逆咒成潮") and not str(shown).contains("雨衣藏咒"), "no private trap identities")
	game._process(3.0)
	prompt.get_ok_button().pressed.emit()
	await settle()
	check(before == Snapshot.capture(battle) and game.pending_draw.is_empty() and not prompt.visible, "cancel leaves cards, clock, traps and mana intact")
	check(game.fall_preview.is_empty() and game.board.fall_changes.is_empty(), "cancel clears casualty markers")
	game._select_card(spell.uid)
	game._on_cell_clicked(STONE, MOUSE_BUTTON_LEFT)
	await settle()
	check(prompt.visible and before == Snapshot.capture(battle), "repeat action still awaits confirmation")
	prompt.custom_action.emit(&"proceed")
	await settle()
	check(battle.players[0].mana == before.players[0].mana - battle.definition("bolt").cost and battle.hand_card(0, spell.uid).is_empty(), "confirmation spends one spell")
	if trap == "countercurrent_ward":
		check(battle.winner == -1 and stone.hp == 3 and battle.traps.is_empty(), "actual ward saves the colossus")
		check(leader.shield == 1 and battle.escort_unit().hp == 3, "no fall damage after intervention")
	else:
		check(battle.winner == 1 and battle.escort_unit().is_empty() and battle.get_unit(stone.id).is_empty(), "actual escort casualty ends battle")
		check(battle.commander(0).hp == 1 and leader.shield == 0, "commander survives but loses shield")
	return shown

func run() -> void:
	create_timer(60).timeout.connect(func(): push_error("escort warning timeout"); quit(2))
	game = MainScene.instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.audio.set_levels(0, 0)
	game.has_started = true
	game.council.hide()
	await settle()
	await exercise("")
	var ward := await exercise("countercurrent_ward")
	var elsewhere := await exercise("quiet_veil")
	check(ward == elsewhere, "opposite hidden outcomes have identical public forecasts and dialogs")
	game.audio.stop_playback()
	game.queue_free()
	await process_frame
	print("ESCORT WARNING UI: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
