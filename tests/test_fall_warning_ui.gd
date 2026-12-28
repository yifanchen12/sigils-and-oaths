extends SceneTree
## Run the ward lesson board outside the tutorial. An informed player can still take the risk.
const MainScene = preload("res://scenes/main.tscn")
const Course = preload("res://scripts/training.gd")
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

func state() -> String:
	var b: Battle = game.battle
	return var_to_str([b.winner, b.turn, b.time_remaining, b.rng.state, b.players, b.units, b.traps, b.log_lines])

func stage() -> void:
	var b: Battle = Course.new().prepare(7)
	b.time_remaining = 2.0
	game._new_match(b.match_seed, b)
	await settle()
	check(game.training == null and game._player_can_act(), "ordinary timed battle")

func fire() -> void:
	game._select_hero_skill()
	game._on_cell_clicked(Course.CAIRN_POST, MOUSE_BUTTON_LEFT)
	await settle()

func run() -> void:
	root.size = Vector2i(1008, 672)
	game = MainScene.instantiate()
	root.add_child(game)
	current_scene = game
	game.audio.set_levels(0, 0)
	game.set_process(false)
	game.council.hide()
	game.has_started = true
	await stage()
	var dialog: AcceptDialog = game.fatigue_warning
	var before := state()
	game._select_hero_skill()
	game._on_cell_hovered(Course.CAIRN_POST)
	check(game.fall_preview.get("commander_falls", false) and game.board.fall_changes.size() == 1, "board shows the endangered commander")
	check(game.board.fall_blast.size() == 9 and game.board.fall_blast.has(Course.EMBER_POST) and not game.board.fall_blast.has(Course.CAIRN_POST + Vector2i.ONE), "cross reaches two tiles but skips diagonals")
	check(game.info_body.text.contains("生命 1 → 0") and game.hint.text.contains("失利"), "inspection and footer name the danger")
	game._on_cell_hovered(Vector2i(-1, -1))
	check(game.fall_preview.is_empty() and game.board.fall_changes.is_empty() and game.board.fall_blast.is_empty() and state() == before, "leaving a target clears the projection at no cost")
	game._on_cell_clicked(Course.CAIRN_POST, MOUSE_BUTTON_LEFT)
	await settle()
	check(dialog.visible and dialog.title == "阵亡效果预警" and dialog.get_ok_button().has_focus(), "direct clicks default to safety")
	check(game.fatigue_warning.detail.text.contains("生命 1 → 0") and dialog.size.x <= root.size.x, "warning fits minimum window")
	game._process(3.0)
	game._end_turn()
	check(not game._player_can_act() and before == state(), "dialog blocks orders and the 2-second clock")
	dialog.get_ok_button().pressed.emit()
	await settle()
	check(not dialog.visible and game.pending_draw.is_empty() and not game.using_hero and state() == before, "return costs no mana, time or skill")
	await fire()
	check(dialog.visible, "ordered again")
	await stage()
	before = state()
	dialog.custom_action.emit(&"proceed")
	check(not dialog.visible and game.pending_draw.is_empty() and before == state(), "old confirmation cannot act in a new match")
	await fire()
	dialog.custom_action.emit(&"proceed")
	await settle()
	check(game.battle.winner == 1 and game.battle.players[0].mana == 1 and game.battle.commander(0).is_empty(), "risk is allowed and charged once")
	before = state()
	dialog.custom_action.emit(&"proceed")
	check(before == state(), "duplicate event ignored")
	await stage()
	game._select_card(game.battle.players[0].hand[0].uid)
	game._on_cell_clicked(Course.EMBER_POST, MOUSE_BUTTON_LEFT)
	game._select_hero_skill()
	game._on_cell_hovered(Course.CAIRN_POST)
	check(game.info_body.text.contains("护盾 3 → 2") and not game.hint.text.contains("失利"), "shielded projection replaces the danger")
	game._on_cell_clicked(Course.CAIRN_POST, MOUSE_BUTTON_LEFT)
	await settle()
	var leader: Dictionary = game.battle.commander(0)
	check(not dialog.visible and game.pending_draw.is_empty() and game.battle.players[0].mana == 0, "safe cast executes immediately")
	check(leader.hp == 1 and leader.shield == 2 and game.battle.unit_at(Course.CAIRN_POST).is_empty(), "actual result agrees with shield forecast")
	check(game.fall_preview.is_empty() and game.board.fall_changes.is_empty() and game.board.fall_blast.is_empty(), "no stale forecast after resolution")
	game.audio.stop_playback()
	game.queue_free()
	await process_frame
	print("FALL WARNING UI: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
