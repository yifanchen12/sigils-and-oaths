extends SceneTree
## Isolated own-hand control: input, confirmation, settings, and viewport geometry.
const View = preload("res://scripts/opening_hand_view.gd")
const Catalog = preload("res://data/cards.tres")
const GameTheme = preload("res://scripts/game_theme.gd")
var checks := 0
var failures := 0
var confirmations: Array[Array] = []
var backs := 0
var proof_dir := ""
var captures: Array[Dictionary] = []

func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--proof-dir="): proof_dir = argument.trim_prefix("--proof-dir=")
	call_deferred("run")
	create_timer(90).timeout.connect(func() -> void: push_error("OPENING HAND VIEW timeout"); quit(2))

func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("OPENING HAND VIEW: " + label)

func settle() -> void:
	for frame: int in range(8): await process_frame

func click(control: Control) -> void:
	var point := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.pressed = down
		root.push_input(event, true)
	await settle()

func key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event, true)
	await settle()

func payload(count: int = 5) -> Dictionary:
	var own_cards: Array = []
	var ids := ["sword", "spear", "archer", "mage", "healer", "cavalry", "sword", "mage"]
	for index: int in range(count):
		own_cards.append({"uid":100 + index, "definition":Catalog.find(ids[index]).duplicate(true), "exchangeable":true})
	return {"cards":own_cards, "title":"起手筹划", "context":"溪谷演习 · 先手 · 选择第一道军令", "seconds":90}

func visible_text(node: Node) -> String:
	var value := ""
	if node is Label or node is RichTextLabel or node is Button: value += node.text
	for child: Node in node.get_children(): value += visible_text(child)
	return value

func photograph(label: String) -> void:
	if proof_dir.is_empty(): return
	await RenderingServer.frame_post_draw
	var picture: Image = root.get_texture().get_image()
	var path := proof_dir.path_join(label + ".png")
	check(picture.save_png(path) == OK, "capture " + label)
	captures.append({"file":label + ".png", "size":[picture.get_width(),picture.get_height()]})

func geometry(view: Control, label: String) -> void:
	var bounds := root.get_visible_rect().grow(1)
	for control: Control in [view.title_label, view.context_label, view.timer_label, view.detail_title,
		view.detail_body, view.selection_label, view.status_label, view.confirm_button, view.back_button, view.clear_button]:
		check(bounds.encloses(control.get_global_rect()), label + " keeps " + str(control.name) + " on canvas")
	for index: int in range(view.card_buttons.size()):
		var card: Control = view.card_buttons[index]
		if view.card_scroll.get_h_scroll_bar().visible:
			check(view.card_scroll.clip_contents and view.card_grid.get_global_rect().encloses(card.get_global_rect()), label + " keeps card %d in clipped horizontal strip" % index)
		else:
			check(bounds.encloses(card.get_global_rect()), label + " keeps card %d on canvas" % index)
		check(card.size.x >= 100 and card.size.y >= 150, label + " keeps card %d readable" % index)
		check(card.get_global_rect().end.y <= view.detail_title.global_position.y, label + " card does not cover inspection")
		check(view.status_ribbons[index].get_global_rect().end.y <= view.detail_title.global_position.y, label + " card status remains above inspection")
	check(view.detail_body.get_global_rect().end.y <= view.confirm_button.global_position.y, label + " inspection does not cover actions")

func run() -> void:
	if not proof_dir.is_empty():
		check(proof_dir.is_absolute_path() and DisplayServer.get_name() != "headless", "proof needs an absolute output folder and native rendering")
		if failures > 0: quit(1); return
		check(DirAccess.make_dir_recursive_absolute(proof_dir) == OK, "create proof directory")
	root.size = Vector2i(1440,1000)
	root.content_scale_size = Vector2i(1440,1000)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var host := Control.new()
	root.add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view = View.new()
	view.theme = Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","sans-serif"])
	view.theme.default_font = font
	GameTheme.apply(view.theme)
	host.add_child(view)
	view.confirm_requested.connect(func(uids: Array) -> void: confirmations.append(uids.duplicate()))
	view.back_requested.connect(func() -> void: backs += 1)
	await settle()
	view.set_reduced_motion(true)
	var own := payload()
	var before: Dictionary = own.duplicate(true)
	view.open(own)
	await settle()
	check(view.visible and view.card_buttons.size() == 5 and view.card_grid.columns == 5, "five own cards appear in a single large row")
	check(view.confirm_button.text == "保留全部并开战" and view.selected_uids.is_empty(), "all cards start kept")
	check(view.modulate.a == 1 and (view.entrance == null or not view.entrance.is_running()), "reduced motion does not fade the view")
	check(view.timer_label.text.contains("90秒") and view.status_label.text.contains("不消耗"), "timer begins only after opening confirmation")
	geometry(view, "1440x1000 five cards")
	await click(view.card_buttons[3])
	check(view.selected_uids == [103] and view.card_buttons[3].chosen, "pointer selection marks a card for replacement")
	check(view.status_ribbons[3].text == "更换此牌" and view.selection_label.text.contains("更换 1 张"), "selection receives textual and graphical feedback")
	check(view.detail_title.text.contains(Catalog.find("mage").name) and view.detail_body.text.contains("主动"), "focused card exposes its real rules and unit skill")
	view.card_buttons[0].grab_focus()
	await key(KEY_ENTER)
	check(view.selected_uids.has(100), "Enter toggles the focused card")
	await key(KEY_SPACE)
	check(not view.selected_uids.has(100), "Space toggles the focused card back")
	await key(KEY_1)
	check(view.selected_uids.has(100), "number shortcuts target own visible hand")
	check(own == before, "selection and details do not change source data")
	await photograph("opening-hand-five-selected")
	await click(view.confirm_button)
	check(confirmations.size() == 1 and confirmations[0] == [100,103], "confirm emits own selected UIDs in hand order")
	check(view.submitted and view.confirm_button.disabled and view.back_button.disabled, "confirmation becomes single-use immediately")
	view.confirm_button.pressed.emit()
	await key(KEY_2)
	await key(KEY_ESCAPE)
	check(confirmations.size() == 1 and backs == 0 and view.selected_uids == [103,100], "repeated confirm and pending keyboard input cannot resubmit or escape")
	view.set_error("保存失败，请重试；已保留换牌选择。")
	check(not view.submitted and not view.confirm_button.disabled and view.selected_uids == [103,100], "failed persistence unlocks without losing selection")
	check(view.status_label.text.contains("保存失败"), "save failure is visible")
	await click(view.confirm_button)
	check(confirmations.size() == 2 and confirmations[1] == [100,103], "retry submits the same selection once")
	view.open(own, [104,102,102,999])
	await settle()
	check(view.selected_uids == [102,104], "restored choice is deduplicated and bounded to own hand")
	await click(view.clear_button)
	check(view.selected_uids.is_empty() and view.clear_button.disabled, "clear restores all-kept state")
	await click(view.confirm_button)
	check(confirmations.size() == 3 and confirmations[2].is_empty(), "keep-all confirmation carries an empty replacement list")
	var campaign := payload(8)
	campaign.cards[6].exchangeable = false
	campaign.cards[6].lock_reason = "战役军需"
	campaign.cards[7].exchangeable = false
	campaign.cards[7].lock_reason = "后手优势牌"
	campaign.context = "远征军需 · 后手 · 两张固定补给"
	campaign.enemy_hand = ["DO_NOT_REVEAL_ENEMY_HAND"]
	campaign.deck_order = ["DO_NOT_REVEAL_DECK_ORDER"]
	var campaign_before: Dictionary = campaign.duplicate(true)
	view.open(campaign,[106,107,101])
	await settle()
	check(view.card_buttons.size() == 8 and view.card_grid.columns == 4, "campaign's eight cards use two rows")
	check(view.selected_uids == [101], "fixed cards are excluded from restored replacement choices")
	await key(KEY_7)
	check(view.selected_uids == [101] and view.status_label.text.contains("战役军需"), "campaign supply stays kept with its own reason")
	await click(view.card_buttons[7])
	check(view.selected_uids == [101] and view.detail_title.text.contains("后手优势牌"), "initiative card stays kept and can still be inspected")
	check(view.status_ribbons[6].text.contains("战役军需") and view.status_ribbons[7].text.contains("后手优势牌"), "different fixed-card sources remain distinguished")
	check(not visible_text(view).contains("DO_NOT_REVEAL") and not str(view.cards).contains("DO_NOT_REVEAL"), "view ignores opponent hand and deck-order fields")
	view.set_reading_size(150)
	check(view.detail_body.get_theme_font_size("normal_font_size") == 24, "150-percent reading size applies to card rule details")
	geometry(view, "1440x1000 eight cards")
	await photograph("opening-hand-eight-fixed")
	view.set_interaction_enabled(false)
	var saved_selection: Array = view.selected_uids.duplicate()
	await key(KEY_1)
	await key(KEY_ESCAPE)
	view.confirm_button.pressed.emit()
	view.back_button.pressed.emit()
	check(view.selected_uids == saved_selection and backs == 0 and confirmations.size() == 3, "settings lock blocks only this view's selection and actions")
	view.set_interaction_enabled(true)
	await key(KEY_ESCAPE)
	check(backs == 1, "Escape requests return when opening view is active")
	view.hide()
	await key(KEY_ESCAPE)
	check(backs == 1, "hidden view leaves Escape to other screens")
	view.show()
	check(campaign == campaign_before, "all own-hand actions leave the supplied payload untouched")
	for physical: Vector2i in [Vector2i(1008,700),Vector2i(1920,1080),Vector2i(1440,1000)]:
		root.size = physical
		if DisplayServer.get_name() != "headless": DisplayServer.window_set_size(physical)
		await settle()
		geometry(view, "%dx%d scaled eight cards" % [physical.x,physical.y])
		await photograph("opening-hand-%dx%d" % [physical.x,physical.y])
	# Also exercise a parent with no canvas scaling: geometry must not depend on project defaults.
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(1008,700)
	await settle()
	geometry(view, "1008x700 unscaled eight cards")
	check(view.card_scroll.get_h_scroll_bar().visible and view.card_grid.columns == 8, "short canvas uses a horizontal strip for legible campaign cards")
	await key(KEY_8)
	check(view.card_scroll.scroll_horizontal > 0 and view.card_scroll.get_global_rect().encloses(view.card_buttons[7].get_global_rect()), "keyboard focus scrolls the final fixed card into view")
	view.open({"cards":[]})
	await settle()
	check(view.card_buttons.is_empty() and view.confirm_button.disabled and not view.back_button.disabled, "empty payload offers recovery without confirming an empty hand")
	var done := payload()
	done.confirmed = true
	view.open(done,[101])
	await settle()
	await key(KEY_1)
	check(view.confirm_button.text == "继续开战" and not view.confirm_button.disabled and view.selected_uids.is_empty() and view.clear_button.disabled, "restored committed opening freezes choices but allows continuing")
	await click(view.confirm_button)
	check(confirmations.size() == 4 and confirmations[3].is_empty() and view.submitted, "committed hand continues once without new replacements")
	view.set_error("起手已确定，保存失败后可重试。")
	await key(KEY_2)
	check(view.confirmed and not view.submitted and view.selected_uids.is_empty() and view.confirm_button.text == "重试保存并开战", "committed save failure preserves immutable hand and enables retry")
	await click(view.confirm_button)
	check(confirmations.size() == 5 and confirmations[4].is_empty(), "committed save retry carries no additional replacement UIDs")
	if not proof_dir.is_empty():
		var output := FileAccess.open(proof_dir.path_join("opening-hand-verification.json"),FileAccess.WRITE)
		output.store_string(JSON.stringify({"checks":checks,"failures":failures,"captures":captures},"\t") + "\n")
	host.queue_free()
	await settle()
	print("OPENING HAND VIEW: %d CHECKS | %d FAILURES" % [checks,failures])
	quit(0 if failures == 0 else 1)
