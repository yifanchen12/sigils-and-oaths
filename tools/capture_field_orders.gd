extends "res://tests/test_field_guide_ui.gd"
## Godot Movie Maker, 1920x1080 at 30 fps. Cuts between legal campaign checkpoints.
## Use an isolated profile. The external PCK harness redirects the test and fixture paths.

func run() -> void:
	if DisplayServer.get_name() == "headless" or not OS.has_feature("movie"):
		push_error("Use native Godot Movie Maker")
		quit(2)
		return
	root.gui_embed_subwindows = true
	root.size = Vector2i(1920, 1080)
	routes = JSON.parse_string(FileAccess.get_file_as_string(fixture_root.path_join("field-orders-routes.json")))
	slot = "user://field-orders-capture.json"
	game = MainScene.instantiate()
	game.deck_store = Store.new(slot + ".deck")
	game.settings_store = Settings.new(slot + ".settings")
	game.campaign_session = Session.new(slot)
	root.add_child(game)
	current_scene = game
	game.council.hide()
	game.has_started = true
	if not game.expanded_battlefield: game._toggle_battlefield()
	await take("c08_isolate", 52, false, 2.05)
	await take("c08_isolate", 18, true, 1.42)
	await take("c17_runner", 89, false, 2.12)
	await take("c17_runner", 93, true, 1.35)
	await take("c07_saltlane_school", 26, true, 1.56)
	check(game.battle.winner == 0, "escort victory")
	print("FIELD ORDERS MOVIE: %d CHECKS | %d FAILURES" % [checks, failures])
	quit(0 if failures == 0 else 1)

func frames(count: int) -> void:
	for i: int in count: await process_frame

func point_at(at: Vector2, confirm: bool) -> void:
	var pointer := InputEventMouseMotion.new()
	pointer.position = at
	pointer.global_position = at
	root.push_input(pointer, true)
	if not confirm: return
	for down: bool in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.position = at
		mouse.global_position = at
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = down
		mouse.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(mouse, true)

func take(scenario: String, count: int, show_guide: bool, zoom: float) -> void:
	var scene := replay(scenario, count)
	check(scene.ok, "legal replay")
	if not scene.ok: return
	var field: Battle = scene.battle
	var action: Dictionary = scene.next
	var guide: Control = game.field_guide
	var board: BoardView = game.board
	var target: Vector2i = action.target
	print("SHOT ", scenario, " ", count, " ", action.type, " ", field.cell_name(target), " frame ", Engine.get_process_frames())
	await mount(field)
	for frame: int in 18:
		var scale := lerpf(1.0, zoom, smoothstep(0.0, 17.0, float(frame)))
		board.zoom_at(board.cell_center(target), scale / board.zoom)
		await process_frame
	board.focus_order_cell(target)
	if show_guide:
		await frames(17)
		await key(KEY_T)
		for i: int in guide.report.points.size():
			if guide.report.points[i].cell == target and guide.selected.cell != target: await click(guide.point_buttons[i])
		var choices := Guide.choices(field, target)
		var index := -1
		for i: int in choices.size():
			if action.has("card_uid") and choices[i].get("uid") == action.card_uid: index = i
			if action.has("unit_id") and choices[i].get("unit") == action.unit_id: index = i
		check(index >= 0, "action offered")
		if index < 0: return
		var button: Button = guide.choices_box.get_child(index)
		button.grab_focus()
		await frames(8)
		point_at(guide.heading.get_global_rect().get_center(), false)
		await frames(66 if scenario == "c08_isolate" else 45)
		await key(KEY_ENTER)
		check(not guide.visible, "returned to battle")
	else:
		point_at(board.global_position + board.cell_center(field.get_unit(action.unit_id).pos), true)
		await frames(10)
	point_at(board.global_position + board.cell_center(target), false)
	await frames(32 if show_guide else 23)
	point_at(board.global_position + board.cell_center(target), true)
	await frames(5)
	check(not game.error_message, "board accepts choice", action.type)
	if action.type == "attack": check(not field.last_combat.is_empty(), "attack resolved")
	else: check(field.unit_at(target).get("side", -1) == 0, "target reached")
	await frames(82 if field.winner == 0 else 48)
