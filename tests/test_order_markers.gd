extends SceneTree
## Exercise the real board without touching a campaign profile or advancing the battle via the HUD.
const Board = preload("res://scripts/board_view.gd")
const Model = preload("res://scripts/battle.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const Fixture = preload("res://tests/fixtures/saved_battle.gd")
const HOLD := {"cells": [[5, 3], [10, 3]], "required": 2, "round_limit": 20}
const RELAY := {"mode": "relay", "cells": [[4, 8], [8, 6], [11, 4]], "required": 3, "round_limit": 16}
const ESCORT := {"mode": "escort", "cells": [[2, 9]], "required": 1, "round_limit": 8, "escort_start": [7, 3], "sentry_start": [8, 4]}

var board := Board.new()
var proof_dir := ""
var checks := 0
var failures := 0
var clicks := 0

func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--proof-dir="): proof_dir = arg.trim_prefix("--proof-dir=")
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func capture(label: String) -> void:
	if proof_dir.is_empty() or DisplayServer.get_name() == "headless": return
	board.queue_redraw()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image = image.get_region(Rect2i(Vector2i.ZERO, image.get_size().min(Vector2i(board.size))))
	check(image.save_png(proof_dir.path_join(label + ".png")) == OK, "native capture " + label)

func start(map: String, goal: Dictionary) -> Battle:
	var battle := Model.new(17031, map)
	check(battle.configure_objective(goal).ok, map + " objective")
	board.battle = battle
	board.fit_map()
	check(board.order_focus_left == 0.0, "no marker survives a map change")
	return battle

func verify_focus(cell: Vector2i) -> void:
	var battle := board.battle
	var before := Snapshot.capture(battle)
	var cursor := [board.selected_unit, board.hover_cell, board.keyboard_cell, board.keyboard_active, board.zoom]
	board.focus_order_cell(cell)
	var tile := board.grid_rect().size.x / battle.width
	var position := board.cell_center(cell)
	check(Rect2(Vector2.ZERO, board.size).encloses(Rect2(position - Vector2.ONE * tile * 0.5, Vector2.ONE * tile)), "whole target inside viewport " + str(cell))
	check(board.order_focus_cell == cell and board.order_focus_left > 0.0, "transient marker on " + str(cell))
	check(cursor == [board.selected_unit, board.hover_cell, board.keyboard_cell, board.keyboard_active, board.zoom], "selection, hover, keyboard and zoom preserved")
	check(clicks == 0 and not board.is_presenting() and before == Snapshot.capture(battle), "no click, action lock, mana or state change")

func run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	board.size = Vector2(984, 660)
	root.add_child(board)
	board.cell_clicked.connect(func(_cell: Vector2i, _button: int) -> void: clicks += 1)
	board.focus_order_cell(Vector2i.ZERO)
	check(board.order_focus_left == 0, "safe without a map")
	var hold := start("northbank", HOLD)
	board.keyboard_active = true
	board.selected_unit = hold.commander(0).id
	board.hover_cell = hold.commander(0).pos
	verify_focus(Vector2i(5, 3))
	check(board.pan.is_zero_approx(), "fit view remains stable")
	await capture("hold")
	board.hover_cell = Vector2i(-1, -1)
	board.selected_unit = -1
	board._process(Board.ORDER_FOCUS_TIME)
	check(board.order_focus_left == 0.0, "normal focus expires")
	Fixture.troop(hold, "spear", Vector2i(5, 3))
	Fixture.troop(hold, "sword", Vector2i(10, 3))
	Fixture.troop(hold, "archer", Vector2i(10, 2))
	hold.end_turn()
	hold.end_turn()
	check(hold.objective.streak == 1 and hold.winner == -1, "one round is still pending")
	await capture("guarded")
	hold.end_turn()
	hold.end_turn()
	check(hold.objective.streak == 2 and hold.winner == 0, "both garrisons completed")
	await capture("secured")
	verify_focus(Vector2i(10, 3))

	var relay := start("lamplanding", RELAY)
	var first := Fixture.troop(relay, "spear", Vector2i(4, 8))
	relay.end_turn()
	relay.end_turn()
	first.pos = Vector2i(4, 9)
	check(relay.objective.streak == 1, "cleared station remains complete")
	await capture("relay")
	board.moves = [Vector2i(8, 6)]
	board.deploy = [Vector2i(4, 8)]
	board.spell_targets = [Vector2i(11, 4)]
	board.grid_visible = true
	await capture("overlay")
	board.grid_visible = false
	board.moves.clear()
	board.deploy.clear()
	board.spell_targets.clear()
	board.zoom_at(Vector2.ZERO, 2.8)
	check(not Rect2(Vector2.ZERO, board.size).has_point(board.cell_center(Vector2i(8, 6))), "next station initially offscreen")
	verify_focus(Vector2i(8, 6))
	await capture("relay-focus")
	verify_focus(Vector2i.ZERO)
	verify_focus(Vector2i(relay.width - 1, relay.height - 1))
	var pan := board.pan
	board.focus_order_cell(Vector2i(relay.width, relay.height))
	check(board.pan == pan and board.order_focus_cell == Vector2i(relay.width-1, relay.height-1), "outside focus ignored")
	board.set_reduced_motion(true)
	check(board.order_focus_left == 0.0, "reset effects clears focus")
	board.size = Vector2(640, 380)
	board.fit_map()
	verify_focus(Vector2i(8, 6))
	await capture("compact")
	var clock := board.visual_time
	board._process(Board.ORDER_FOCUS_TIME)
	check(board.order_focus_left == 0.0 and board.visual_time == clock, "still marker expires without animation")
	board.zoom_at(Vector2.ZERO, 2.8)
	verify_focus(Vector2i(11, 4))

	board.size = Vector2(984, 660)
	var escort := start("saltlane", ESCORT)
	var patient := escort.escort_unit()
	verify_focus(patient.pos)
	await capture("escort")
	var exit_cell := Vector2i(2, 9)
	patient.pos = exit_cell + Vector2i.UP
	verify_focus(exit_cell)
	check(escort.apply_action({"type":"move", "unit_id":patient.id, "target":exit_cell}).ok and escort.objective.streak == 1 and escort.winner == 0, "only delivery completes the exit")
	board.reset_effects()
	await capture("arrived")
	board.queue_free()
	await process_frame
	print("ORDER MARKERS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
