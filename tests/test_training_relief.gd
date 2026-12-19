extends SceneTree
## The lesson wins by passing the same two objective checks as chapter 2.
const Course = preload("res://scripts/training.gd")
const Campaign = preload("res://scripts/campaign.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("RELIEF: " + label)

func _initialize() -> void:
	var lesson := Course.new()
	var board: Battle = lesson.prepare(6)
	var setting: Dictionary = Campaign.new().index.scenarios.c02_relief_bridge
	check(board.map_definition.id == setting.map and board.hero(0).id == setting.hero, "bridge and commander match")
	check(board.objective.required == setting.control.required and board.objective.round_limit == setting.control.round_limit, "chapter limits")
	check(board.turn == 9 and board.objective.last_check == 9 and board.objective.streak == 1 and board.winner == -1, "one successful check")
	check(board.cell_name(Course.EAST_POST) == "I5" and board.cell_name(Course.FALLBACK) == "I4", "player coordinates")
	var rider := board.unit_at(Course.EAST_POST)
	var west := board.unit_at(Course.WEST_POST)
	var fallback := {"type": "move", "unit_id": rider.id, "target": Course.FALLBACK}
	var medic := {"type": "play", "card_uid": board.players[0].hand[0].uid, "target": Course.EAST_POST}
	var pass_turn := {"type": "end_turn"}
	check(rider.hp == 1 and west.kind == "spear" and board.players[0].hand.size() == 1, "starting formation")
	check(not lesson.allows(board, pass_turn) and not lesson.allows(board, medic), "no premature skip")
	check(lesson.allows(board, fallback) and board.apply_action(fallback).ok, "retreat")
	lesson.step_index += 1
	check(board.unit_at(Course.EAST_POST).is_empty() and board.objective.streak == 1, "vacancy between checks")
	check(not lesson.allows(board, pass_turn), "vacancy must be filled")
	check(lesson.allows(board, medic) and board.apply_action(medic).ok, "deploy next to the rider")
	lesson.step_index += 1
	var replacement := board.unit_at(Course.EAST_POST)
	check(replacement.kind == "healer" and replacement.summoning and board.objective.streak == 1, "no immediate point")
	check(lesson.allows(board, pass_turn) and board.apply_action(pass_turn).ok, "end player's turn")
	var response := lesson.enemy_response(board)
	check(board.apply_action(response).ok and replacement.hp > 0 and replacement.hp < replacement.max_hp, "survive a real hit")
	check(board.winner == -1 and board.turn == 10 and board.objective.streak == 1, "no point in enemy turn")
	check(board.apply_action(pass_turn).ok, "next check")
	lesson.step_index += 1
	check(board.winner == 0 and board.turn == 11 and board.objective.streak == 2 and lesson.complete(), "win by holding both posts")
	check(board.unit_at(Course.WEST_POST).id == west.id and board.unit_at(Course.FALLBACK).id == rider.id, "no casualties")
	# Independently show why leaving the eastern bridge empty fails.
	board = lesson.prepare(6)
	check(not lesson.complete() and board.objective.streak == 1, "rehearse from checkpoint")
	fallback.unit_id = board.unit_at(Course.EAST_POST).id
	check(board.apply_action(fallback).ok and board.apply_action(pass_turn).ok and board.apply_action(pass_turn).ok, "miss one check")
	check(board.winner == -1 and board.objective.streak == 0, "an unfilled post breaks the streak")
	board = lesson.prepare(6)
	check(board.apply_action(pass_turn).ok and board.apply_action(lesson.enemy_response(board)).ok, "test standing still")
	check(board.unit_at(Course.EAST_POST).is_empty(), "one health is insufficient")
	check(lesson.prepare(0).objective.is_empty(), "switching lessons clears the checkpoint")
	print("RELIEF TRAINING: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
