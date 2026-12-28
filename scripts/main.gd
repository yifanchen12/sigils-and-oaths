extends Control

const BattleModel = preload("res://scripts/battle.gd")
const EnemyAI = preload("res://scripts/opponent.gd")
const CardControl = preload("res://scripts/card_view.gd")
const CardSearch = preload("res://scripts/card_search.gd")
const DrawPresentation = preload("res://scripts/card_draw_presentation.gd")
const FatigueWarning = preload("res://scripts/fatigue_warning.gd")
const OpeningHandView = preload("res://scripts/opening_hand_view.gd")
const GameTheme = preload("res://scripts/game_theme.gd")
const Art = preload("res://scripts/art_library.gd")
const PeekControl = preload("res://scripts/battle_peek.gd")
const Store = preload("res://scripts/deck_store.gd")
const MusterStore = preload("res://scripts/muster_store.gd")
const MusterView = preload("res://scripts/muster_view.gd")
const DeckEditorControl = preload("res://scripts/deck_editor.gd")
const Effects = preload("res://scripts/effect_forecast.gd")
const Fall = preload("res://scripts/fall_preview.gd")
const LoreBook = preload("res://scripts/lore_book.gd")
const CharacterArchiveView = preload("res://scripts/character_archive_view.gd")
const CampaignSession = preload("res://scripts/campaign_session.gd")
const ChapterReplay = preload("res://scripts/chapter_replay_view.gd")
const FirstMarch = preload("res://scripts/first_march.gd")
const ArmoryView = preload("res://scripts/campaign_armory_view.gd")
const StoryView = preload("res://scripts/story_view.gd")
const SettingsStore = preload("res://scripts/settings_store.gd")
const SettingsDialog = preload("res://scripts/settings_dialog.gd")
const AudioDirector = preload("res://scripts/game_audio.gd")
const Training = preload("res://scripts/training.gd")
const TrainingPanel = preload("res://scripts/training_panel.gd")
const Orders = preload("res://scripts/field_orders.gd")
const Guide = preload("res://scripts/field_guide.gd")
const TEAL := Color("70d3ba")
const GOLD := Color("d0b579")
const RED := Color("f08b76")

@onready var board: BoardView = %Board
@onready var hand: HBoxContainer = %Hand
@onready var end_button: Button = %EndTurn
@onready var info_title: Label = %InfoTitle
@onready var info_body: RichTextLabel = %InfoBody
@onready var hint: Label = %Hint
@onready var council: WarCouncil = %WarCouncil
@onready var map_legend: Label = $Margin/Layout/BattleArea/Center/Legend
@onready var default_legend: String = map_legend.text

var battle: Battle
var selected_card: int = -1
var selected_unit: int = -1
var inspected_card: int = -1
var library_character_id: String = ""
var hovered_cell := Vector2i(-1, -1)
var fall_preview: Dictionary = {}
var ai_running: bool = false
var generation: int = 0
var using_hero: bool = false
var current_map: String = "greenwood"
var current_hero: String = "warden"
var current_deck: String = "balanced"
var current_opponent: String = ""
var has_started: bool = false
var expanded_battlefield: bool = false
var message: String = "选择部队牌，再点击己方部队身旁的青色格部署。"
var error_message: bool = false
var session_rng := RandomNumberGenerator.new()
var battle_peek: BattlePeek
var battle_brief: BattlePeek
var deck_store: DeckStore = Store.new()
var deck_editor: DeckEditor
var muster_store: RefCounted
var muster_view: Control
var muster_error: AcceptDialog
var muster_match: Battle
var muster_match_id := ""
var muster_reward := ""
var unpaid_wins: Array[String] = []
var application_focused := true
var custom_deck: Dictionary = {}
var custom_load_notice: String = ""
var deck_revision := 0
var grid_button: Button
var reach_button: Button
var unit_skill_button: Button
var unit_action_label: Label
var order_strip := preload("res://scripts/order_strip.gd").new()
var field_guide := Guide.new()
var guide_cell := Vector2i(-1, -1)
var using_unit_skill: bool = false
var lore_book: Control
var character_archive: Control
var home_campaign: RefCounted
var campaign_session: RefCounted = CampaignSession.new()
var parked_main_campaign: RefCounted
var campaign_mode := "main"
var personal_session: RefCounted
var personal_confirmation: ConfirmationDialog
var personal_origin := "lore"
var personal_character_id := ""
var campaign_active: bool = false
var story_view: Control
var replay_view: Control
var armory_view: Control
var replay_confirmation: ConfirmationDialog
var pending_replay_chapter: String = ""
var pending_replay_covenant := false
var campaign_confirmation: ConfirmationDialog
var exit_prompt: ConfirmationDialog
var quit_confirmation: ConfirmationDialog
var fatigue_warning: FatigueWarning
var pending_draw: Dictionary = {}
var exiting: bool = false
var settings_store: RefCounted = SettingsStore.new()
var settings: Dictionary
var options: ConfirmationDialog
var settings_focus: Control
var audio: Node
var training: RefCounted
var training_panel: PanelContainer
var training_return: Dictionary = {}
var draw_presentation: Control
var opening_view: Control
var opening_view_battle: Battle
var opening_save_blocked_for: Battle
var opening_reveal_active := false
var skip_deal_button: Button
var fitting_card_windows: bool = false

func _process(delta: float) -> void:
	if battle == null: return
	_position_battle_peek()
	if _draw_presentation_blocked() and draw_presentation.is_presenting(): draw_presentation.reset()
	if opening_reveal_active and not draw_presentation.is_presenting(): _finish_opening_reveal()
	_sync_draw_anchors()
	var paused: bool = not has_started or _modal_open() or _opening_blocks_play()
	if paused or battle.winner != -1 or training != null:
		if paused and board.is_presenting(): board.reset_effects()
		if training == null and battle.winner != -1 and not paused and not board.is_presenting() and not %ResultOverlay.visible: _refresh()
		_update_clock_ui(paused)
		return
	var before: Array = []
	var cards_before: Array[Dictionary] = []
	var old_side: int = battle.active_side
	if battle.time_remaining <= delta:
		before = battle.units.duplicate(true)
		cards_before = DrawPresentation.capture(battle.players)
		generation += 1
		ai_running = false
		selected_card = -1
		selected_unit = -1
		using_hero = false
		using_unit_skill = false
	if battle.advance_clock(delta):
		_present_draws(cards_before)
		board.present_action(before, {"type": "end_turn"}, [])
		audio.feedback({"type": "end_turn"}, battle, old_side)
		ai_running = battle.active_side == 1 and battle.winner == -1
		message = "你的回合时间已用尽，%s开始行动。" % battle.side_name(1) if old_side == 0 else "敌方回合超时，轮到你行动。"
		if battle.winner != -1: message = battle.log_lines.back()
		error_message = false
		_refresh()
		if ai_running: _run_ai(generation)
	if campaign_active and campaign_session.encounter == battle:
		var autosaved: Dictionary = campaign_session.autosave_tick(delta)
		if not autosaved.ok: _show_hint(campaign_session.notice, true)
	_update_clock_ui(false)

func _update_clock_ui(paused: bool = false) -> void:
	if _opening_blocks_play():
		%TurnClock.text = "发牌中 · 计时暂停" if opening_reveal_active else "准备起手 · 计时暂停"
		%TurnClock.add_theme_color_override("font_color", TEAL)
		return
	if training != null:
		%TurnClock.text = "练习不限时"
		%TurnClock.add_theme_color_override("font_color", TEAL)
		return
	var seconds: int = maxi(0, ceili(battle.time_remaining))
	%TurnClock.text = ("暂停 " if paused else "回合 ") + "%02d:%02d" % [seconds / 60, seconds % 60]
	%TurnClock.add_theme_color_override("font_color", RED if seconds <= 15 else (GOLD if seconds <= 30 else TEAL))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("101d30"))
	for strip: int in range(20):
		var alpha: float = 0.025 * (1.0 - float(strip) / 20.0)
		draw_rect(Rect2(Vector2(0, strip * size.y / 20), Vector2(size.x, size.y / 20 + 1)), Color(0.4, 0.65, 0.85, alpha))
	for x: float in [12.0, size.x - 12.0]:
		draw_line(Vector2(x, 14), Vector2(x, size.y - 14), Color(0.72, 0.62, 0.4, 0.35), 1)
	draw_line(Vector2(18, 12), Vector2(size.x - 18, 12), Color("a88f60"), 1)

func _ready() -> void:
	resized.connect(queue_redraw)
	resized.connect(_queue_fit_card_windows)
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(_request_exit)
	DisplayServer.window_set_title("纹章与誓约 · v%s" % ProjectSettings.get_setting("application/config/version", "dev"))
	_make_theme()
	# Reuse the canonical controls so shortcuts, focus and pointer routes agree.
	%Restart.reparent(%ViewEnd.get_parent())
	%ViewEnd.get_parent().move_child(%Restart, 0)
	%Restart.tooltip_text = "选择地图、指挥官与军势；菜单中暂停计时。"
	%Help.reparent(%ViewEnd.get_parent())
	%ViewEnd.get_parent().move_child(%Help, 1)
	grid_button = Button.new()
	grid_button.text = "地形网格 G"
	grid_button.toggle_mode = true
	grid_button.tooltip_text = "查看精确地格与地形标识；不改变移动或施法范围。"
	grid_button.toggled.connect(func(value: bool) -> void: board.grid_visible = value; board.queue_redraw())
	%ViewEnd.get_parent().add_child(grid_button)
	%ViewEnd.get_parent().move_child(grid_button, 7)
	var settings_button := Button.new()
	settings_button.text = "设置"
	settings_button.tooltip_text = "显示、阅读、战斗动效和音量 · F10"
	settings_button.pressed.connect(_open_settings)
	%ViewEnd.get_parent().add_child(settings_button)
	%ViewEnd.get_parent().move_child(settings_button, 2)
	var unit_actions := HBoxContainer.new()
	unit_actions.add_theme_constant_override("separation", 12)
	board.get_parent().add_child(unit_actions)
	board.get_parent().move_child(unit_actions, board.get_index())
	reach_button = Button.new()
	reach_button.text = BoardView.EnemyReach.CAPTION
	reach_button.tooltip_text = BoardView.EnemyReach.HELP
	reach_button.toggle_mode = true
	reach_button.toggled.connect(_set_enemy_reach)
	unit_actions.add_child(reach_button)
	unit_actions.add_child(order_strip)
	order_strip.requested.connect(_open_guide)
	order_strip.located.connect(_locate_pin)
	unit_action_label = Label.new()
	unit_action_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unit_action_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	unit_action_label.add_theme_font_size_override("font_size", 13)
	unit_action_label.add_theme_color_override("font_color", GOLD)
	unit_actions.add_child(unit_action_label)
	unit_skill_button = Button.new()
	unit_skill_button.add_theme_font_size_override("font_size", 14)
	unit_skill_button.custom_minimum_size = Vector2(178, 34)
	unit_skill_button.pressed.connect(_select_unit_skill)
	unit_actions.add_child(unit_skill_button)
	training_panel = TrainingPanel.new()
	training_panel.add_theme_stylebox_override("panel", _box(Color("203749"), GOLD, 5, 8))
	board.get_parent().add_child(training_panel)
	board.get_parent().move_child(training_panel, unit_actions.get_index())
	training_panel.lesson_requested.connect(_load_training_lesson)
	training_panel.reset_requested.connect(func() -> void: _load_training_lesson(training.lesson))
	training_panel.next_requested.connect(_next_training_lesson)
	training_panel.exit_requested.connect(_leave_training)
	%CompactHandPanel.add_theme_stylebox_override("panel", _box(Color("182a40"), Color("a28a5a"), 3, 8))
	%Header.hide()
	%Status.hide()
	%MapName.get_parent().hud_visible = true
	%MapName.get_parent().custom_minimum_size.y = 72
	%MapName.hide()
	%MapType.hide()
	%BattleSummary.hide()
	if muster_store == null:
		muster_store = MusterStore.new(campaign_session.store.path.get_basename()+"_muster.json")
	muster_view = MusterView.new()
	add_child(muster_view)
	muster_view.closed.connect(_close_muster)
	muster_view.build_requested.connect(_build_from_collection)
	muster_error = AcceptDialog.new()
	muster_error.title = "军令招募"
	add_child(muster_error)
	muster_error.visibility_changed.connect(func() -> void:
		if not muster_error.visible and council.visible: council.muster_button.grab_focus())
	var deck_shade := ColorRect.new()
	deck_shade.color = Color("020916be")
	deck_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deck_shade.z_index = 200
	deck_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	deck_shade.hide()
	add_child(deck_shade)
	deck_editor = DeckEditorControl.new()
	deck_editor.theme = theme
	deck_editor.store = deck_store
	add_child(deck_editor)
	deck_editor.deck_saved.connect(_on_deck_saved)
	deck_editor.visibility_changed.connect(_refresh)
	deck_editor.visibility_changed.connect(func() -> void:
		deck_shade.visible = deck_editor.visible
		if not deck_editor.visible and council.visible:
			(council.home_editor_button if council.page_id == "home" else council.editor_button).grab_focus())
	lore_book = LoreBook.new()
	lore_book.theme = theme
	add_child(lore_book)
	lore_book.closed.connect(func() -> void:
		council.set_process_unhandled_key_input(true)
		council.lore_button.grab_focus())
	lore_book.personal_requested.connect(_request_personal_chapter.bind("lore"))
	lore_book.personal_restart_requested.connect(_request_personal_restart.bind("lore"))
	character_archive = CharacterArchiveView.new()
	character_archive.theme = theme
	add_child(character_archive)
	character_archive.personal_requested.connect(_request_personal_chapter.bind("archive"))
	character_archive.personal_restart_requested.connect(_request_personal_restart.bind("archive"))
	character_archive.closed.connect(func() -> void:
		council.set_process_unhandled_key_input(true)
		council.character_stories_button.grab_focus()
		_refresh())
	story_view = StoryView.new()
	story_view.theme = theme
	add_child(story_view)
	story_view.field_view.reach_button.toggled.connect(_set_enemy_reach)
	story_view.advance_requested.connect(_advance_story)
	story_view.choice_requested.connect(_choose_story)
	story_view.battle_requested.connect(_begin_campaign_battle)
	story_view.requisition_requested.connect(_choose_requisition)
	story_view.difficulty_requested.connect(_choose_difficulty)
	story_view.armory_requested.connect(_open_armory)
	story_view.field_requested.connect(_inspect_campaign_field)
	story_view.retreat_requested.connect(_retreat_from_campaign_battle)
	story_view.next_chapter_requested.connect(_next_story_chapter)
	story_view.replay_requested.connect(_replay_from_ending)
	story_view.menu_requested.connect(_open_council)
	story_view.save_requested.connect(_save_campaign)
	story_view.settings_requested.connect(_open_settings)
	replay_view = ChapterReplay.new()
	replay_view.theme = theme
	add_child(replay_view)
	replay_view.start_requested.connect(_request_replay_branch)
	replay_view.covenant_requested.connect(_request_replay_branch.bind("chapter_18",true))
	replay_view.continue_requested.connect(_continue_replay_branch)
	replay_view.close_requested.connect(_close_chapter_replay)
	armory_view = ArmoryView.new()
	armory_view.theme = theme
	add_child(armory_view)
	armory_view.submitted.connect(_save_armory)
	armory_view.cancelled.connect(_close_armory)
	audio = AudioDirector.new()
	muster_view.cue_requested.connect(audio.play_muster)
	add_child(audio)
	draw_presentation = DrawPresentation.new()
	draw_presentation.name = "CardDrawPresentation"
	add_child(draw_presentation)
	opening_view = OpeningHandView.new()
	opening_view.theme = theme
	opening_view.name = "OpeningHand"
	opening_view.z_index = 90
	add_child(opening_view)
	opening_view.confirm_requested.connect(_confirm_opening_hand)
	opening_view.back_requested.connect(_open_council)
	skip_deal_button = Button.new()
	skip_deal_button.text = "跳过发牌 · Space"
	skip_deal_button.z_index = 90
	skip_deal_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	skip_deal_button.offset_left = -110
	skip_deal_button.offset_right = 110
	skip_deal_button.offset_top = -210
	skip_deal_button.offset_bottom = -168
	add_child(skip_deal_button)
	skip_deal_button.hide()
	skip_deal_button.pressed.connect(_finish_opening_reveal)
	options = SettingsDialog.new()
	options.theme = theme
	add_child(options)
	options.save_requested.connect(_save_settings)
	options.visibility_changed.connect(_settings_visibility_changed)
	settings = settings_store.load_preferences()
	_apply_settings()
	campaign_confirmation = ConfirmationDialog.new()
	campaign_confirmation.title = "重新开始战役"
	campaign_confirmation.dialog_text = "将从第一章开头重新开始，并替换主线战役进度。"
	campaign_confirmation.ok_button_text = "重新开始"
	campaign_confirmation.cancel_button_text = "保留进度"
	campaign_confirmation.confirmed.connect(_new_campaign)
	add_child(campaign_confirmation)
	replay_confirmation = ConfirmationDialog.new()
	replay_confirmation.title = "更换分支进度"
	replay_confirmation.ok_button_text = "开始新分支"
	replay_confirmation.cancel_button_text = "保留当前分支"
	replay_confirmation.confirmed.connect(_confirm_replay_branch)
	replay_confirmation.canceled.connect(func() -> void:
		pending_replay_chapter = ""
		pending_replay_covenant = false
		replay_view.start_button.grab_focus())
	add_child(replay_confirmation)
	personal_confirmation=ConfirmationDialog.new()
	personal_confirmation.ok_button_text="重新读这一篇"
	personal_confirmation.cancel_button_text="保留当前人物篇"
	personal_confirmation.confirmed.connect(_confirm_personal_restart)
	personal_confirmation.visibility_changed.connect(func() -> void:
		lore_book.set_process_input(not personal_confirmation.visible)
		character_archive.set_process_input(not personal_confirmation.visible)
		if not personal_confirmation.visible:
			var origin: Control = lore_book if personal_origin == "lore" else character_archive
			if origin.visible: origin.personal_button.grab_focus.call_deferred())
	add_child(personal_confirmation)
	exit_prompt = ConfirmationDialog.new()
	exit_prompt.title = "离开营地"
	exit_prompt.ok_button_text = "退出游戏"
	exit_prompt.cancel_button_text = "留下"
	exit_prompt.confirmed.connect(_request_exit)
	exit_prompt.canceled.connect(func() -> void: council.exit_button.grab_focus.call_deferred())
	add_child(exit_prompt)
	council.exit_requested.connect(func() -> void:
		exit_prompt.dialog_text = "确定退出游戏？"
		if has_started and not campaign_active and battle.winner == -1:
			exit_prompt.dialog_text += "\n进行中的自由对战不会保留。"
		elif campaign_session.campaign.story != null:
			exit_prompt.dialog_text += "\n退出前将保存当前战役。"
		exit_prompt.popup_centered()
		exit_prompt.get_cancel_button().grab_focus())
	quit_confirmation = ConfirmationDialog.new()
	quit_confirmation.title = "战役进度尚未保存"
	quit_confirmation.ok_button_text = "仍然退出"
	quit_confirmation.cancel_button_text = "返回游戏"
	quit_confirmation.confirmed.connect(_quit_game)
	add_child(quit_confirmation)
	fatigue_warning = FatigueWarning.new()
	fatigue_warning.theme = theme
	fatigue_warning.custom_action.connect(_resolve_draw_warning)
	fatigue_warning.confirmed.connect(_resolve_draw_warning)
	fatigue_warning.canceled.connect(_resolve_draw_warning)
	add_child(fatigue_warning)
	var loaded: Dictionary = deck_store.load_library()
	if loaded.ok and loaded.active >= 0: current_deck = "custom"
	battle_peek = PeekControl.new()
	board.add_child(battle_peek)
	battle_brief = PeekControl.new()
	board.add_child(battle_brief)
	session_rng.randomize()
	board.cell_clicked.connect(_on_cell_clicked)
	board.cell_hovered.connect(_on_cell_hovered)
	board.trap_contact.connect(audio.play_trap_contact)
	board.view_changed.connect(func(value: float) -> void: %ZoomValue.text = "%d%%" % roundi(value * 100))
	%ZoomOut.pressed.connect(func() -> void: board.zoom_at(board.size / 2, 1.0 / 1.18))
	%ZoomIn.pressed.connect(func() -> void: board.zoom_at(board.size / 2, 1.18))
	%FitMap.pressed.connect(board.fit_map)
	%ExpandBoard.pressed.connect(_toggle_battlefield)
	%ViewSkill.pressed.connect(_select_hero_skill)
	%ViewEnd.pressed.connect(_end_turn)
	end_button.pressed.connect(_end_turn)
	%Restart.text = "战前菜单"
	%Restart.pressed.connect(_open_council)
	%PlayAgain.pressed.connect(_restart)
	%Cancel.pressed.connect(_cancel)
	%Help.pressed.connect(func() -> void: %RulesDialog.popup_centered())
	%RulesText.text = preload("res://scripts/rules_text.gd").content()
	%HeroSkill.pressed.connect(_select_hero_skill)
	for map: Dictionary in BattleModel.MAPS.available():
		%MapChoice.add_item(map.name)
		%MapChoice.set_item_metadata(%MapChoice.item_count - 1, map.id)
	for hero_data: Dictionary in BattleModel.HEROES.heroes:
		%HeroChoice.add_item(hero_data.name)
		%HeroChoice.set_item_metadata(%HeroChoice.item_count - 1, hero_data.id)
	%MapChoice.item_selected.connect(func(index: int) -> void:
		current_map = %MapChoice.get_item_metadata(index)
		_restart())
	%HeroChoice.item_selected.connect(func(index: int) -> void:
		current_hero = %HeroChoice.get_item_metadata(index)
		_restart())
	for deck_data: Dictionary in BattleModel.DECKS.decks:
		%DeckChoice.add_item(deck_data.name)
		%DeckChoice.set_item_metadata(%DeckChoice.item_count - 1, deck_data.id)
	%DeckChoice.item_selected.connect(func(index: int) -> void:
		current_deck = %DeckChoice.get_item_metadata(index)
		_restart())
	council.deck_slot_requested.connect(_choose_slot)
	_sync_custom_options(loaded)
	%CardLibrary.pressed.connect(_open_library)
	%LibraryArtButton.pressed.connect(_open_character_art)
	%LibrarySet.add_item("全部来源")
	for set_id: String in BattleModel.CATALOG.SET_NAMES:
		%LibrarySet.add_item(BattleModel.CATALOG.SET_NAMES[set_id])
		%LibrarySet.set_item_metadata(%LibrarySet.item_count - 1, set_id)
	%LibraryCost.add_item("全部费用", 0)
	for cost: int in range(11): %LibraryCost.add_item("%d 费" % cost, cost + 1)
	%LibrarySet.item_selected.connect(_show_library_cards.unbind(1))
	%LibraryCost.item_selected.connect(_show_library_cards.unbind(1))
	for kind: String in ["all", "unit", "spell", "environment", "trap"]:
		%LibraryKind.add_item({"all": "全部类型", "unit": "部队", "spell": "法术", "environment": "环境", "trap": "陷阱"}[kind])
		%LibraryKind.set_item_metadata(%LibraryKind.item_count - 1, kind)
	%LibraryKind.item_selected.connect(_show_library_cards.unbind(1))
	%LibrarySearch.text_changed.connect(_show_library_cards.unbind(1))
	%LibraryReset.pressed.connect(_reset_library_filters)
	%CardsDialog.window_input.connect(_library_input)
	%CardsDialog.visibility_changed.connect(_refresh)
	%CardsDialog.visibility_changed.connect(func() -> void:
		if not %CardsDialog.visible and council.visible:
			(council.home_library_button if council.page_id == "home" else council.library_button).grab_focus())
	%CardsDialog.size_changed.connect(_size_library_grid)
	%RulesDialog.visibility_changed.connect(_refresh)
	council.start_requested.connect(_start_from_council)
	council.resume_requested.connect(_resume_battle)
	council.library_requested.connect(_open_library)
	council.deck_editor_requested.connect(_open_deck_editor)
	council.muster_requested.connect(_open_muster)
	council.visibility_changed.connect(func() -> void:
		if council.visible: _muster_summary())
	council.lore_requested.connect(_open_lore_book)
	council.character_stories_requested.connect(_open_character_archive)
	council.new_campaign_requested.connect(_request_new_campaign)
	council.continue_campaign_requested.connect(_continue_campaign)
	council.chapter_replay_requested.connect(_open_chapter_replay)
	council.training_requested.connect(_start_training)
	council.settings_requested.connect(_open_settings)
	add_child(field_guide)
	field_guide.closed.connect(_close_guide)
	field_guide.located.connect(_locate_pin)
	field_guide.picked.connect(_accept_guide)
	_new_match(1)
	_refresh_home_campaign()
	council.open(current_map, current_hero, false, current_deck, current_opponent)
	_muster_summary()

func _muster_summary() -> void:
	var loaded: Dictionary = muster_store.load_state()
	if not loaded.ok:
		council.set_muster_summary("收藏暂不可读")
		return
	var saved: Dictionary = muster_store.state
	var due: int = maxi(0, int(council.campaign_summary.get("completed",0)) - int(saved.chapters)) * MusterStore.CHAPTER_REWARD
	if _main_campaign_session().unsaved: due=0
	var label := "继续揭晓" if not saved.pending.is_empty() else "招募令  ×  %d" % (saved.tickets+due)
	council.set_muster_summary(label)

func _sync_muster_progress(before_reset: bool = false) -> Dictionary:
	# Only a validated, durable main slot earns chapter rewards. No branch or in-memory preview.
	var saved: Dictionary = _main_campaign_session().store.load_progress()
	var completed := 0
	if saved.ok:
		var main := CampaignSession.Campaign.new()
		if main.restore(saved.progress).ok: completed = main.completed_chapter_count()
	if before_reset and completed == 0: return {"ok":true,"awarded":0}
	var loaded: Dictionary = muster_store.load_state()
	if not loaded.ok: return loaded
	for id: String in unpaid_wins.duplicate():
		var retry: Dictionary = muster_store.award_win(id)
		if not retry.ok: return retry
		unpaid_wins.erase(id)
	return muster_store.sync_chapters(completed)

func _open_muster() -> void:
	if not council.visible or council.page_id != "home" or muster_view.visible: return
	var result := _sync_muster_progress()
	if not result.ok:
		muster_error.dialog_text=result.notice
		muster_error.popup_centered()
		return
	council.hide()
	muster_view.open(muster_store, settings.values.reduce_motion)
	_refresh()

func _close_muster() -> void:
	council.show()
	council.muster_button.grab_focus()
	_refresh()

func _build_from_collection(owned: Dictionary) -> void:
	var starting: Dictionary = custom_deck if not custom_deck.is_empty() else _deck_definition(council.selected_deck)
	deck_editor.open_collection(starting, owned)
	_queue_fit_card_windows()
	_refresh()

func _award_skirmish() -> String:
	if campaign_active or training != null or battle.winner != 0 or not has_started: return ""
	if battle != muster_match: return ""
	if not muster_reward.is_empty(): return muster_reward
	var result: Dictionary = muster_store.load_state()
	if result.ok: result = muster_store.award_win(muster_match_id)
	if result.ok:
		unpaid_wins.erase(muster_match_id)
		muster_reward="自由对战胜利  ·  招募令 +1"
		return muster_reward
	if not unpaid_wins.has(muster_match_id): unpaid_wins.append(muster_match_id)
	return "招募令未保存，请在本次退出前打开军令招募重试。\n" + str(result.notice)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		application_focused = what == NOTIFICATION_APPLICATION_FOCUS_IN
		if is_node_ready(): _refresh_mute()

func _refresh_mute() -> void:
	AudioServer.set_bus_mute(0, not application_focused and settings.values.get("mute_unfocused",false))

func _refresh_home_campaign() -> void:
	# A read-only preview of the MAIN slot; never mount, advance or save it.
	var primary: RefCounted = _main_campaign_session()
	home_campaign = primary.campaign
	var encounter_present: bool = primary.encounter != null
	var saved_duel: bool = encounter_present and primary.encounter.objective.is_empty()
	var notice: String = primary.notice
	if home_campaign.story == null:
		var loaded: Dictionary = primary.store.load_progress()
		if not loaded.ok:
			var missing: bool = loaded.get("missing", false)
			var summary := {"blocked":not missing, "notice":"" if missing else loaded.message}
			if not missing:
				summary.merge({"chapter":"主线进度暂不可读", "phase":"无法载入进度", "detail":"现有存档保持原状。可查看下方原因，或使用其它入口。"})
			council.set_campaign_summary(summary)
			return
		var preview: RefCounted = CampaignSession.Campaign.new()
		var restored: Dictionary = preview.restore(loaded.progress)
		if not restored.ok:
			council.set_campaign_summary({"blocked": true, "notice": restored.message})
			return
		home_campaign = preview
		encounter_present = not loaded.encounter.is_empty()
		saved_duel = encounter_present and loaded.encounter.battle.objective.is_empty()
		notice = loaded.get("message", "主线进度已保存，可随时继续。")
	var page: Dictionary = home_campaign.story.current()
	var phase: String = {"dialogue":"剧情进行中", "choice":"等待你的抉择", "battle":"等待出征", "end":"本章已完成"}.get(page.type, "继续旅程")
	var detail := "继续已经保存的故事与选择。"
	var completed: int = home_campaign.completed_chapter_count()
	if page.type == "battle":
		var scenario: Dictionary = home_campaign.scenario()
		phase = "战斗进行中" if encounter_present else "等待出征"
		detail = scenario.get("title", "") + "\n" + CampaignSession.Difficulty.objective_for(scenario, home_campaign.difficulty, saved_duel)
	elif page.type == "end" and home_campaign.next_chapter().is_empty():
		phase = "已抵达结局"
		completed = 18
		detail = page.get("ending_title", "终章 · 已抵达故事结尾")
	council.set_campaign_summary({"available":true, "chapter":page.get("chapter", home_campaign.story.graph.title),
		"phase":"%s  ·  %s难度  ·  已完成 %d/18 章" % [phase, "剧情" if home_campaign.difficulty == "story" else "标准", completed],
		"detail":detail, "completed":completed, "background":page.get("background", "menu"),
		"at_ending":page.type == "end" and home_campaign.next_chapter().is_empty(),
		"notice":"有尚未保存的进度，请先处理保存提示。" if primary.unsaved else notice,
		"branch":"你正在独立分支中；选择「继续主线」返回主线。可在「章节重走」继续分支。" if campaign_mode == "replay" else ""})
	council.resume_button.text = "返回当前分支战斗" if campaign_active and campaign_mode == "replay" else "返回当前战斗"

func _open_lore_book(entry_id: String = "") -> void:
	_refresh_personal_entry()
	council.set_process_unhandled_key_input(false)
	lore_book.open(council.selected_hero if entry_id.is_empty() else entry_id)

func _refresh_personal_entry() -> void:
	var entries: Dictionary = CampaignSession.personal_entries(_main_campaign_session())
	lore_book.set_personal_entries(entries)
	character_archive.set_personal_entries(entries)

func _open_character_archive() -> void:
	_refresh_home_campaign()
	_refresh_personal_entry()
	council.set_process_unhandled_key_input(false)
	character_archive.open(home_campaign, council.selected_hero, "主线记忆")
	_refresh()

func _open_council(save_active: bool = true) -> void:
	if campaign_mode == "personal":
		_return_from_personal(false)
		return
	opening_view.hide()
	_finish_opening_reveal()
	if training != null:
		_leave_training()
		return
	if campaign_session.campaign.story != null:
		if save_active: campaign_session.save()
		council.campaign_notice.text = ("分支 · " if campaign_mode == "replay" else "") + campaign_session.notice
	story_view.hide()
	armory_view.hide()
	character_archive.hide()
	council.set_process_unhandled_key_input(true)
	_refresh_home_campaign()
	var next_deck := "custom" if council.selected_deck == "custom" else current_deck
	council.open(current_map, current_hero, has_started and battle.winner == -1, next_deck, current_opponent)
	_refresh()

func _resume_battle() -> void:
	character_archive.hide()
	council.set_process_unhandled_key_input(true)
	council.hide()
	_refresh()
	board.grab_focus()
	_show_opening_preparation.call_deferred(generation)

func _start_from_council(map_id: String, hero_id: String, deck_id: String, opponent_id: String = "") -> void:
	if deck_id == "custom" and (custom_deck.is_empty() or not BattleModel.DECKS.validate_counts(custom_deck.get("cards"), BattleModel.CATALOG.cards).is_empty()):
		_open_deck_editor()
		deck_editor.status.text = "请先保存30张合法的自定义套牌。"
		return
	var suspended: Dictionary = campaign_session.leave_battle()
	if not suspended.ok:
		council.campaign_notice.text = suspended.message
		return
	campaign_active = false
	story_view.hide()
	current_map = map_id
	current_hero = hero_id
	current_deck = deck_id
	current_opponent = opponent_id
	for index: int in range(%MapChoice.item_count):
		if %MapChoice.get_item_metadata(index) == map_id: %MapChoice.select(index)
	for index: int in range(%HeroChoice.item_count):
		if %HeroChoice.get_item_metadata(index) == hero_id: %HeroChoice.select(index)
	for index: int in range(%DeckChoice.item_count):
		if %DeckChoice.get_item_metadata(index) == deck_id: %DeckChoice.select(index)
	council.hide()
	_new_match(1 if not has_started else session_rng.randi_range(1, 999999), null, true)
	has_started = true
	if not expanded_battlefield: _toggle_battlefield()
	else: _refresh()
	board.grab_focus()

func _modal_open() -> bool:
	if field_guide.visible or (fatigue_warning != null and fatigue_warning.visible): return true
	return council.visible or (muster_view != null and muster_view.visible) or %CardsDialog.visible or %RulesDialog.visible or deck_editor.visible or lore_book.visible or character_archive.visible or story_view.visible or options.visible or replay_view.visible or armory_view.visible or (opening_view != null and opening_view.visible)

func _open_settings() -> void:
	if field_guide.visible or (fatigue_warning != null and fatigue_warning.visible): return
	if options == null or options.visible or %CardsDialog.visible or %RulesDialog.visible or deck_editor.visible or lore_book.visible or replay_view.visible or armory_view.visible or campaign_confirmation.visible or exit_prompt.visible or quit_confirmation.visible or (personal_confirmation != null and personal_confirmation.visible): return
	settings_focus = get_viewport().gui_get_focus_owner()
	options.open_preferences(settings.values, settings.notice, settings.writable)

func _save_settings(values: Dictionary) -> void:
	var result: Dictionary = settings_store.save_preferences(values)
	if not result.ok:
		options.set_status(result.message, true)
		return
	settings = {"values": result.values, "notice": "", "writable": true}
	options.hide()
	_apply_settings()

func _apply_settings() -> void:
	var values: Dictionary = settings.values
	Engine.max_fps = int(values.get("fps_limit",60))
	_refresh_mute()
	if DisplayServer.get_name() != "headless":
		if values.fullscreen: get_window().mode = Window.MODE_FULLSCREEN
		elif get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]: get_window().mode = Window.MODE_WINDOWED
	story_view.set_reading_size(values.reading_size)
	story_view.set_reduced_motion(values.reduce_motion)
	replay_view.set_reading_size(values.reading_size)
	character_archive.set_reading_size(values.reading_size)
	opening_view.set_reading_size(values.reading_size)
	opening_view.set_reduced_motion(values.reduce_motion)
	board.set_reduced_motion(values.reduce_motion)
	council.set_reduced_motion(values.reduce_motion)
	if draw_presentation != null: draw_presentation.set_reduced_motion(values.reduce_motion)
	audio.set_levels(values.music, values.effects)

func _settings_visibility_changed() -> void:
	story_view.set_process_unhandled_key_input(not options.visible)
	character_archive.set_process_input(not options.visible)
	opening_view.set_interaction_enabled(not options.visible)
	_refresh()
	if not options.visible and is_instance_valid(settings_focus) and settings_focus.is_visible_in_tree():
		settings_focus.grab_focus.call_deferred()
	if not options.visible and not opening_view.visible and battle != null and (battle.opening_pending() or battle == opening_save_blocked_for):
		_show_opening_preparation.call_deferred(generation)

func _start_training() -> void:
	character_archive.hide()
	council.set_process_unhandled_key_input(true)
	if training != null: return
	training_return = {"battle": battle, "started": has_started, "campaign": campaign_active,
		"expanded": expanded_battlefield, "zoom":board.zoom, "pan":board.pan, "enemy_reach": board.enemy_reach_visible}
	campaign_active = false
	has_started = true
	training = Training.new()
	council.hide()
	_load_training_lesson(0)

func _load_training_lesson(index: int) -> void:
	if training == null: return
	var prepared: Battle = training.prepare(index)
	_new_match(prepared.match_seed, prepared)
	if not expanded_battlefield: _toggle_battlefield()
	if Training.LESSONS[training.lesson].get("rider_route",false):
		board.zoom_at(board.cell_center(Training.ORDER_CENTER),1.75)
		board.reveal_cell(Training.ORDER_CENTER)
	var bridge_watch: bool = Training.LESSONS[training.lesson].get("archer_watch", false)
	_set_enemy_reach(bridge_watch or training_return.enemy_reach)
	if bridge_watch:
		board.zoom_at(board.cell_center(Training.BRIDGE_GUARD), 1.6)
		board.reveal_cell(Training.BRIDGE_GUARD)
	_update_clock_ui()
	board.grab_focus()

func _next_training_lesson() -> void:
	if training == null or not training.complete(): return
	if training.lesson + 1 < Training.LESSONS.size(): _load_training_lesson(training.lesson + 1)
	else: _leave_training()

func _leave_training() -> void:
	if training == null: return
	var previous: Dictionary = training_return
	training_return = {}
	training = null
	has_started = previous.started
	campaign_active = previous.campaign
	var restored: Battle = previous.battle
	council.open(current_map, current_hero, has_started and restored.winner == -1, current_deck, current_opponent)
	_new_match(restored.match_seed, restored)
	_set_enemy_reach(previous.enemy_reach)
	if expanded_battlefield != previous.expanded: _toggle_battlefield()
	board.zoom_at(board.size/2,previous.zoom)
	board.pan_by(previous.pan-board.pan)
	if has_started and battle.winner == -1 and battle.active_side == 1:
		ai_running = true
		_run_ai(generation)

func _finish_training_step(action: Dictionary) -> void:
	if action.type == "end_turn":
		var bridge_watch: bool = Training.LESSONS[training.lesson].get("archer_watch", false)
		training.resolving = bridge_watch or Training.LESSONS[training.lesson].get("relief", false) or not battle.Orders.for_side(battle, 0).is_empty()
		var response: Dictionary = training.enemy_response(battle)
		if not response.is_empty():
			var result: Dictionary = _apply_with_feedback(response)
			if not result.ok:
				training.resolving = false
				message = "练习局面已失效，请选择「重练本节」。"
				error_message = true
				return
		if training.resolving:
			var token := generation
			if not await _wait_training_presentation(token): return
			if bridge_watch:
				var shot: Dictionary = _apply_with_feedback(training.bridge_shot(battle))
				if not shot.ok:
					training.resolving = false
					_show_hint(shot.message, true)
					return
				training.bridge_target = battle.get_unit(battle.last_combat.defender_id).name
				if not await _wait_training_presentation(token): return
			_apply_with_feedback({"type": "end_turn"})
			_refresh()
			if not await _wait_training_presentation(token): return
			training.resolving = false
			message = battle.log_lines.back()
			training.step_index += 1
			_refresh()
			return
		battle.end_turn()
	training.step_index += 1

func _wait_training_presentation(token: int) -> bool:
	while token == generation and not exiting and (board.is_presenting() or _modal_open()):
		await get_tree().process_frame
	return token == generation and not exiting

func _request_new_campaign() -> void:
	character_archive.hide()
	council.set_process_unhandled_key_input(true)
	var primary: RefCounted = _main_campaign_session()
	if primary.campaign.story != null or _has_campaign_file(primary.store.path):
		campaign_confirmation.popup_centered()
	else: _new_campaign()

func _new_campaign() -> void:
	character_archive.hide()
	council.set_process_unhandled_key_input(true)
	if parked_main_campaign != null and not _flush_campaign_for_switch(): return
	var primary: RefCounted = _main_campaign_session()
	if _has_campaign_file(primary.store.path):
		var grant := _sync_muster_progress(true)
		if not grant.ok:
			muster_error.dialog_text="尚未保存旧战役的招募奖励，已为你保留原进度。\n"+str(grant.notice)+" 修复后可再次选择另开新战役。"
			muster_error.popup_centered()
			return
	var result: Dictionary = primary.new_campaign()
	if not result.ok:
		council.campaign_notice.text = result.message
		return
	_activate_main_campaign(primary)
	campaign_active = true
	_show_story()

func _continue_campaign() -> void:
	if parked_main_campaign != null:
		if not _flush_campaign_for_switch(): return
		var primary: RefCounted = parked_main_campaign
		if primary.campaign.story == null:
			var result: Dictionary = primary.load_campaign()
			if not result.ok:
				council.campaign_notice.text = result.message
				return
		_activate_main_campaign(primary)
	_open_active_campaign()

func _activate_main_campaign(primary: RefCounted) -> void:
	campaign_mode="main"
	if campaign_session != primary: campaign_session.epoch += 1
	campaign_session = primary
	parked_main_campaign = null

func _story_session() -> RefCounted:
	return personal_session if campaign_mode == "personal" else campaign_session

func _request_personal_chapter(origin: String) -> void:
	var view: Control = lore_book if origin == "lore" else character_archive
	if not view.visible or personal_confirmation.visible: return
	personal_origin = origin
	_start_personal_chapter(false)

func _request_personal_restart(origin: String) -> void:
	var view: Control = lore_book if origin == "lore" else character_archive
	if not view.visible or personal_confirmation.visible: return
	_refresh_personal_entry()
	var entry: Dictionary = view.personal_entry
	if not entry.get("completed", false) or not entry.unlocked or not entry.resumable: return
	personal_origin = origin
	personal_character_id = entry.character_id
	personal_confirmation.title = "重读%s人物篇" % view.heading.text.get_slice(" · ", 0)
	personal_confirmation.dialog_text = "从「%s」开头重读，将替换这一篇的进度和选择。其他人物篇、主线和章节重走进度保留。" % entry.title.trim_prefix("人物篇 · ")
	personal_confirmation.popup_centered()

func _confirm_personal_restart() -> void:
	var view: Control = lore_book if personal_origin == "lore" else character_archive
	if not view.visible or view.selected_id != personal_character_id: return
	_start_personal_chapter(true)

func _start_personal_chapter(restart: bool) -> void:
	var view: Control = lore_book if personal_origin == "lore" else character_archive
	_refresh_personal_entry()
	var entry: Dictionary = view.personal_entry
	if not entry.get("ok", false) or entry.character_id != view.selected_id: return
	if restart and (not entry.unlocked or not entry.completed or not entry.resumable): return
	if not restart and not entry.resumable and (not entry.unlocked or entry.exists): return
	if not _flush_campaign_for_switch():
		view.set_personal_status(campaign_session.notice)
		return
	var primary: RefCounted = _main_campaign_session()
	var candidate: RefCounted = CampaignSession.new(entry.path, entry.id)
	var result: Dictionary = candidate.start_from(primary) if restart or not entry.get("exists",false) else candidate.load_campaign()
	if not result.ok:
		view.set_personal_status(result.message)
		return
	_activate_main_campaign(primary)
	personal_character_id = entry.character_id
	personal_session=candidate
	campaign_mode="personal"
	campaign_active=false
	lore_book.hide()
	character_archive.hide()
	council.set_process_unhandled_key_input(true)
	_show_story()

func _return_from_personal(to_archive: bool) -> void:
	if campaign_mode != "personal": return
	var result: Dictionary = personal_session.save()
	if not result.ok:
		story_view.set_status(personal_session.notice,true)
		return
	personal_session.epoch+=1
	campaign_mode="main"
	campaign_active=false
	story_view.hide()
	_open_council(false)
	if to_archive:
		if personal_origin == "archive":
			_open_character_archive()
			character_archive.select_character(personal_character_id)
			character_archive.personal_button.grab_focus()
		else:
			_open_lore_book(personal_character_id)
			lore_book.personal_button.grab_focus()

func _main_campaign_session() -> RefCounted:
	return parked_main_campaign if parked_main_campaign != null else campaign_session

func _has_campaign_file(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")

func _flush_campaign_for_switch() -> bool:
	# Entering the council already saves and pauses the active campaign.
	if not campaign_session.unsaved: return true
	if campaign_session.save().ok: return true
	council.campaign_notice.text = campaign_session.notice
	if replay_view.visible: replay_view.set_status(campaign_session.notice, true)
	return false

func _replay_from_ending() -> void:
	if campaign_mode == "personal":
		_return_from_personal(true)
		return
	if not _flush_campaign_for_switch():
		story_view.set_status(campaign_session.notice, true)
		return
	_open_council(false)
	_open_chapter_replay()

func _open_chapter_replay() -> void:
	var primary: RefCounted = _main_campaign_session()
	var saved: Dictionary = primary.store.load_progress()
	var archive: RefCounted = CampaignSession.Campaign.new()
	var source_notice: String = ""
	if saved.ok:
		var result: Dictionary = archive.restore(saved.progress)
		if not result.ok: source_notice = result.message
		elif saved.get("recovered", false): source_notice = saved.message
	elif not saved.get("missing", false): source_notice = saved.message
	var entries: Array[Dictionary] = archive.replay_chapters()
	var path: String = CampaignSession.replay_path(primary.store.path)
	var branch: Dictionary = CampaignSession.Store.new(path).load_progress()
	var branch_label: String = "分支存档 · 尚未建立"
	if branch.ok:
		for entry: Dictionary in entries:
			if entry.id != branch.progress.chapter_id: continue
			branch_label = "分支存档 · " + entry.title
			if not branch.encounter.is_empty(): branch_label += " · 战斗中"
			break
	elif not branch.get("missing", false): branch_label = "分支存档 · " + str(branch.message)
	replay_view.open(entries, branch_label, branch.ok, source_notice)
	_refresh()

func _close_chapter_replay() -> void:
	replay_view.hide()
	council.replay_button.grab_focus()
	_refresh()

func _request_replay_branch(chapter_id: String, at_covenant: bool = false) -> void:
	if not replay_view.visible or chapter_id != replay_view.selected_chapter(): return
	if at_covenant and not replay_view.covenant_button.is_visible_in_tree(): return
	var path: String = CampaignSession.replay_path(_main_campaign_session().store.path)
	if _has_campaign_file(path):
		pending_replay_chapter = chapter_id
		pending_replay_covenant = at_covenant
		var origin: String = "终章的誓约抉择" if at_covenant else "「%s」开头" % replay_view.selected_title.text
		replay_confirmation.dialog_text = "将从%s另开分支，并替换当前的分支进度。" % origin
		replay_confirmation.popup_centered()
	else: _start_replay_branch(chapter_id,at_covenant)

func _confirm_replay_branch() -> void:
	var chapter_id: String = pending_replay_chapter
	var at_covenant := pending_replay_covenant
	pending_replay_chapter = ""
	pending_replay_covenant = false
	if replay_view.visible and not chapter_id.is_empty(): _start_replay_branch(chapter_id,at_covenant)

func _start_replay_branch(chapter_id: String, at_covenant: bool = false) -> void:
	if not _flush_campaign_for_switch(): return
	var primary: RefCounted = _main_campaign_session()
	var branch := CampaignSession.new(CampaignSession.replay_path(primary.store.path))
	var result: Dictionary = branch.start_replay_from(primary, chapter_id,at_covenant)
	if not result.ok:
		replay_view.set_status(result.message, true)
		return
	_activate_replay_branch(primary, branch)

func _continue_replay_branch() -> void:
	if not _flush_campaign_for_switch(): return
	if campaign_mode == "replay" and parked_main_campaign != null:
		replay_view.hide()
		_open_active_campaign()
		return
	var primary: RefCounted = campaign_session
	var branch := CampaignSession.new(CampaignSession.replay_path(primary.store.path))
	var result: Dictionary = branch.load_campaign()
	if not result.ok:
		replay_view.set_status(result.message, true)
		return
	_activate_replay_branch(primary, branch)

func _activate_replay_branch(primary: RefCounted, branch: RefCounted) -> void:
	campaign_mode="replay"
	campaign_session.epoch += 1
	parked_main_campaign = primary
	campaign_session = branch
	replay_view.hide()
	_open_active_campaign()

func _open_active_campaign() -> void:
	if campaign_active and has_started and campaign_session.encounter == battle and battle.winner == -1:
		_resume_battle()
		return
	if campaign_session.campaign.story == null:
		var result: Dictionary = campaign_session.load_campaign()
		if not result.ok:
			council.campaign_notice.text = result.message
			return
	campaign_active = true
	if campaign_session.encounter != null: _mount_campaign_encounter(campaign_session.resume_encounter())
	else: _show_story()

func _show_story(focus_requisition: bool = false) -> void:
	opening_view.hide()
	_finish_opening_reveal()
	generation += 1
	ai_running = false
	has_started = false
	board.reset_effects()
	draw_presentation.reset()
	%ResultOverlay.hide()
	council.hide()
	var shown_session: RefCounted = _story_session()
	var setup: Dictionary = {} if campaign_mode == "personal" else campaign_session.campaign.scenario()
	if not setup.is_empty():
		setup["selected_requisition"] = campaign_session.campaign.requisition
		setup["difficulty"] = campaign_session.campaign.difficulty
		setup["armory_slots"] = CampaignSession.Campaign.Armory.unlocked_count(campaign_session.campaign.completed.size())
		setup["armory_equipped"] = campaign_session.campaign.armory.size()
		setup["equipped"] = campaign_session.campaign.armory.duplicate()
		if not campaign_session.last_attempt.is_empty():
			var replay: Dictionary = campaign_session.inspect_field(campaign_session.token(), true)
			if replay.ok: setup["last_summary"] = _review(replay.battle)
	var page: Dictionary = shown_session.current()
	if campaign_mode == "replay": page["chapter"] = "分支 · " + str(page.get("chapter", "战役"))
	if campaign_mode == "personal":
		page["context_kind"] = "personal"
		page["personal_name"] = shown_session.campaign.story.graph.speakers[personal_character_id]
	var story_notice: String = shown_session.notice
	if campaign_mode == "main" and page.type == "end" and not shown_session.unsaved:
		var grant := _sync_muster_progress()
		if grant.ok and grant.get("awarded",0) > 0: story_notice += "   招募令 +%d" % grant.awarded
		if not grant.ok: story_notice += "   招募令待补领，请在营地重试。"
	story_view.open(page, shown_session.token(), setup, shown_session.backlog(), story_notice, shown_session.unsaved)
	if focus_requisition and story_view.requisition_panel.visible: story_view.requisition_choice.grab_focus()
	_refresh()

func _inspect_campaign_field(previous: bool, expected: Dictionary) -> void:
	if not story_view.visible or story_view.showing_history: return
	var result: Dictionary = campaign_session.inspect_field(expected, previous)
	if result.ok: story_view.show_field(result.battle, result.difficulty, previous)
	else: story_view.set_status(result.message, true)

func _open_armory(expected: Dictionary) -> void:
	if not story_view.armory_button.is_visible_in_tree() or expected != campaign_session.token(): return
	var campaign: RefCounted = campaign_session.campaign
	story_view.hide()
	armory_view.open(campaign.scenario(), campaign.requisition, campaign.armory, campaign.completed.size(), expected, settings.values.reading_size, story_view.retry_advice)
	_refresh()

func _save_armory(picks: Dictionary, expected: Dictionary) -> void:
	if not armory_view.visible: return
	var result: Dictionary = campaign_session.configure_armory(picks, expected)
	if result.ok: _close_armory()
	else: armory_view.set_status(result.message, true)

func _close_armory() -> void:
	armory_view.hide()
	_show_story()
	if story_view.armory_button.visible: story_view.armory_button.grab_focus()

func _choose_requisition(card_id: String, expected: Dictionary) -> void:
	var result: Dictionary = campaign_session.choose_requisition(card_id, expected)
	if result.ok: _show_story(true)
	else:
		story_view.render_requisition()
		story_view.set_status(result.message, true)

func _choose_difficulty(mode: String, expected: Dictionary) -> void:
	var result: Dictionary = campaign_session.choose_difficulty(mode, expected)
	if result.ok:
		_show_story()
		story_view.difficulty_choice.grab_focus()
	else:
		story_view.render_difficulty()
		story_view.set_status(result.message, true)

func _next_story_chapter(expected: Dictionary) -> void:
	var result: Dictionary = campaign_session.next_chapter(expected)
	if result.ok: _show_story()
	else: story_view.set_status(result.message, true)

func _advance_story(expected: Dictionary) -> void:
	var result: Dictionary = _story_session().advance(expected)
	if result.ok: _show_story()
	else: story_view.set_status(result.message, true)

func _choose_story(option_id: String, expected: Dictionary) -> void:
	var result: Dictionary = _story_session().choose(option_id, expected)
	if result.ok: _show_story()
	else: story_view.set_status(result.message, true)

func _retreat_from_campaign_battle(expected: Dictionary) -> void:
	var result: Dictionary = campaign_session.retreat(expected)
	if result.ok: _show_story()
	else: story_view.set_status(result.message, true)

func _save_campaign() -> void:
	var active: RefCounted = _story_session()
	active.save()
	story_view.set_status(active.notice,active.unsaved)

func _request_exit() -> void:
	if exiting: return
	if campaign_mode == "personal":
		var saved_personal: Dictionary = personal_session.save()
		if saved_personal.ok:
			_quit_game()
		else:
			story_view.set_status(personal_session.notice,true)
			quit_confirmation.dialog_text=personal_session.notice+"\n人物篇尚未保存。可返回游戏重试，或放弃未保存的进度退出。"
			quit_confirmation.popup_centered()
		return
	if campaign_session.campaign.story == null:
		_quit_game()
		return
	var saved: Dictionary = campaign_session.save()
	if saved.ok:
		_quit_game()
		return
	_open_council()
	if not campaign_session.unsaved:
		_quit_game()
		return
	quit_confirmation.dialog_text = campaign_session.notice + "\n本次退出已取消。返回游戏可重试；仍然退出可能丢失未保存的进度。"
	quit_confirmation.popup_centered()

func _quit_game() -> void:
	if exiting: return
	exiting = true
	draw_presentation.reset()
	generation += 1
	set_process(false)
	audio.stop_playback()
	# The audio server releases stopped playback after a short mixer fade.
	await get_tree().create_timer(0.12, true, false, true).timeout
	get_tree().quit()

func _begin_campaign_battle(expected: Dictionary) -> void:
	var result: Dictionary = campaign_session.begin_battle(expected)
	if not result.ok:
		story_view.set_status(result.message, true)
		return
	_mount_campaign_encounter(result, true)

func _mount_campaign_encounter(result: Dictionary, opening_deal: bool = false) -> void:
	current_map = result.scenario.map
	current_hero = result.scenario.hero
	current_deck = result.scenario.deck
	story_view.hide()
	council.hide()
	has_started = true
	_new_match(int(result.scenario.seed), result.battle, opening_deal)
	message = result.scenario.title + " · " + CampaignSession.Difficulty.objective_for(result.scenario, campaign_session.campaign.difficulty, battle.objective.is_empty())
	var equipped_count: int = campaign_session.campaign.armory.size()
	if equipped_count > 0: message = "携带军备 %d 张 · %s" % [equipped_count, message]
	if not campaign_session.campaign.requisition.is_empty():
		message = "战前军需 · 「%s」随军出征。 %s" % [battle.definition(campaign_session.campaign.requisition).name, message]
	if not expanded_battlefield: _toggle_battlefield()
	_refresh()
	board.grab_focus()
	if battle.active_side == 1 and battle.winner == -1:
		ai_running = true
		_refresh()
		_run_ai(generation)

func _open_library() -> void:
	_reset_library_filters()
	var available: Vector2 = get_viewport_rect().size - Vector2(40, 40)
	%CardsDialog.popup_centered(Vector2i(minf(1100, available.x), minf(820, available.y)))
	_size_library_grid()
	_queue_fit_card_windows()
	%LibrarySearch.grab_focus()

func _reset_library_filters() -> void:
	%LibrarySet.select(0)
	%LibraryCost.select(0)
	%LibraryKind.select(0)
	%LibrarySearch.text = ""
	_show_library_cards()

func _library_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F and event.ctrl_pressed:
		%LibrarySearch.grab_focus()
		%LibrarySearch.select_all()
		%CardsDialog.set_input_as_handled()

func _size_library_grid() -> void:
	# 158 px cards, a 10 px gap and space for the vertical scrollbar.
	var available_width: float = minf(%CardsDialog.size.x, get_viewport_rect().size.x - 40)
	%CardGrid.columns = clampi(int((available_width - 46) / 168.0), 1, 6)

func _queue_fit_card_windows() -> void:
	if fitting_card_windows: return
	fitting_card_windows = true
	_fit_card_windows.call_deferred()

func _fit_card_windows() -> void:
	# Grid minima and wrapped labels need a layout pass before a Window may shrink.
	# Assign size/position directly so an open child's focus is never stolen by popup().
	for pass_index: int in range(2):
		var available := Vector2i(get_viewport_rect().size) - Vector2i(40, 80)
		var requested := Vector2i(mini(1100, available.x), mini(820, available.y))
		if %CardsDialog.visible:
			%CardGrid.columns = clampi(int((requested.x - 46) / 168.0), 1, 6)
		if deck_editor != null and deck_editor.visible: deck_editor.grid.columns = 4 if requested.x >= 1060 else 3
		await get_tree().process_frame
		if exiting: break
		for dialog: Window in [%CardsDialog, %CharacterArtDialog, deck_editor]:
			if dialog == null or not dialog.visible: continue
			var target: Vector2i = requested
			if dialog == %CharacterArtDialog: target = Vector2i(mini(760, available.x - 32), mini(900, available.y))
			dialog.size = target
			dialog.position = Vector2i((get_viewport_rect().size - Vector2(dialog.size)) * 0.5)
	fitting_card_windows = false

func _show_library_cards() -> void:
	var deck_id: String = council.selected_deck if council.visible else current_deck
	var selected: Dictionary = _deck_definition(deck_id) if council.visible else battle.deck(0)
	var set_id: String = "" if %LibrarySet.selected == 0 else str(%LibrarySet.get_selected_metadata())
	var cost: int = %LibraryCost.get_selected_id() - 1
	var kind: String = str(%LibraryKind.get_selected_metadata())
	var query: String = %LibrarySearch.text
	for child: Node in %CardGrid.get_children():
		%CardGrid.remove_child(child)
		child.queue_free()
	var collectible_count: int = 0
	var first: Dictionary = {}
	for card: Dictionary in BattleModel.CATALOG.cards:
		if not card.get("generated_only", false): collectible_count += 1
		if not set_id.is_empty() and card.get("set_id", "") != set_id: continue
		if cost >= 0 and card.cost != cost: continue
		if kind != "all" and card.type != kind: continue
		if not CardSearch.matches(card, query): continue
		if first.is_empty(): first = card
		var copies: int = int(selected.cards.get(card.id, 0))
		var view: CardView = CardControl.new()
		view.configure(card, -1, 10, false, false)
		view.deck_copies = copies
		view.tooltip_text += "\n%s" % ("后手专属，不占套牌位置。" if card.get("generated_only", false) else "当前套牌中有 %d 张。" % copies)
		view.pressed.connect(_library_details.bind(card, copies))
		view.mouse_entered.connect(_library_details.bind(card, copies))
		%CardGrid.add_child(view)
	var scope: String = "%d 种可组牌 · %d 种对局生成牌" % [collectible_count, BattleModel.CATALOG.cards.size() - collectible_count]
	if cost >= 0 or not set_id.is_empty() or kind != "all" or not query.strip_edges().is_empty():
		var group: String = str(BattleModel.CATALOG.SET_NAMES.get(set_id, "全部来源"))
		scope = "找到 %d 张 · %s" % [%CardGrid.get_child_count(), group]
	%LibraryIntro.text = "%s  /  %s · %d 张  /  牌角为套牌内张数" % [scope, selected.name, BattleModel.DECKS.DECK_SIZE]
	%LibraryEmpty.visible = first.is_empty()
	%Scroll.visible = not first.is_empty()
	%Scroll.set_deferred("scroll_vertical", 0)
	if not first.is_empty(): _library_details(first, int(selected.cards.get(first.id, 0)))
	else:
		%LibraryPortrait.hide()
		%LibraryArtButton.disabled = true
		library_character_id = ""
		%LibraryDetails.text = "没有符合全部条件的卡牌。可清空搜索词，或点击「清除筛选」。"

func _deck_definition(deck_id: String) -> Dictionary:
	return custom_deck if deck_id == "custom" and not custom_deck.is_empty() else BattleModel.DECKS.find(deck_id)

func _open_deck_editor() -> void:
	var starting: Dictionary = custom_deck if not custom_deck.is_empty() else _deck_definition(council.selected_deck)
	deck_editor.open_deck(starting, custom_load_notice)
	_queue_fit_card_windows()
	_refresh()

func _sync_custom_options(library: Dictionary) -> void:
	custom_load_notice = library.get("message", "")
	custom_deck = library.definition.duplicate(true) if library.ok else {}
	deck_revision = library.get("revision", 0)
	for index: int in range(%DeckChoice.item_count - 1, -1, -1):
		if %DeckChoice.get_item_metadata(index) == "custom": %DeckChoice.remove_item(index)
	if not custom_deck.is_empty():
		%DeckChoice.add_item(custom_deck.name)
		%DeckChoice.set_item_metadata(%DeckChoice.item_count - 1, "custom")
		%DeckChoice.select(%DeckChoice.item_count - 1)
	else:
		%DeckChoice.select(0)
		if current_deck == "custom": current_deck = "balanced"
	council.set_custom_decks(custom_deck, library.get("slots", []))

func _choose_slot(index: int) -> void:
	var result := deck_store.select_slot(index, deck_revision)
	if result.ok:
		_sync_custom_options(result)
	else:
		_sync_custom_options(deck_store.load_library())
		_open_deck_editor()
		deck_editor._error(result.message)

func _on_deck_saved(_definition: Dictionary) -> void:
	_sync_custom_options(deck_store.load_library())

func _library_details(card: Dictionary, copies: int) -> void:
	library_character_id = str(card.id) if card.type == "unit" else ""
	%LibraryArtButton.disabled = library_character_id.is_empty()
	%LibraryPortrait.texture = Art.get_texture(str(card.id))
	%LibraryPortrait.visible = %LibraryPortrait.texture != null
	%LibraryDetails.text = "[font_size=21][color=#d0b579]%s[/color][/font_size]  ·  %d 费  ·  %s  ·  当前 %d 张\n%s" % [card.name, card.cost, card.tag, copies, card.text]
	if card.has("combo"): %LibraryDetails.text += "\n本回合先从手牌用出另一张牌，即可触发连携。"
	if card.has("escalation"): %LibraryDetails.text += "\n强化读取法力上限，当前剩余法力只用于支付费用。"
	if card.type == "unit":
		%LibraryDetails.text += "\n攻击 %d / 生命 %d / 防御 %d / 移动 %d / 射程 %d" % [card.atk, card.hp, card.defense, card.move, card.range]
		var skill: Dictionary = battle.definition(card.kind).get("skill", {})
		if not skill.is_empty(): %LibraryDetails.text += "\n主动 · %s（1费，每回合一次）：%s" % [skill.name, skill.text]
	elif card.get("effect", "") == "redeploy":
		%LibraryDetails.text += "\n返场位置遵循邻接部署与6支普通部队上限。"
	elif card.get("effect", "") == "muster":
		%LibraryDetails.text += "\n先落在选定空格，其余部队落在相邻空格。全军最多6支普通部队。指向落点可查看名单。"
	elif not Battle.is_global_card(card):
		%LibraryDetails.text += "\n施法范围：友军3格、法师4格。"
		if card.effect == "exchange": %LibraryDetails.text += "换位目标另须在指挥官3格内。"
	if card.type == "trap": %LibraryDetails.text += "\n伏设上限2张；从手牌支付费用后等待触发。部署、击退与换位不触发地格陷阱。"

func _open_character_art() -> void:
	if library_character_id.is_empty(): return
	var artwork: Texture2D = Art.Redrawn.full_body(library_character_id)
	if artwork == null: return
	%CharacterArt.texture = artwork
	%CharacterArtTitle.text = BattleModel.CATALOG.find(library_character_id).name
	var available := get_viewport_rect().size - Vector2(72, 72)
	%CharacterArtDialog.popup_centered(Vector2i(minf(760, available.x), minf(900, available.y)))
	_queue_fit_card_windows()

func _make_theme() -> void:
	var ui_theme := Theme.new()
	var ui_font := SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "sans-serif"])
	ui_theme.default_font = ui_font
	ui_theme.default_font_size = 16
	ui_theme.set_color("font_color", "Label", Color("d9e1d9"))
	ui_theme.set_color("default_color", "RichTextLabel", Color("bdcbc4"))
	ui_theme.set_constant("line_separation", "RichTextLabel", 6)
	ui_theme.set_stylebox("panel", "PanelContainer", _box(Color("182a40"), Color("7d775e"), 3, 16))
	ui_theme.set_stylebox("panel", "AcceptDialog", _box(Color("17283d"), Color("b7a174"), 4, 16))
	ui_theme.set_constant("buttons_min_width", "AcceptDialog", 100)
	ui_theme.set_constant("buttons_min_height", "AcceptDialog", 42)
	ui_theme.set_stylebox("normal", "Button", _box(Color("243d55"), Color("788c98"), 3, 12))
	ui_theme.set_stylebox("hover", "Button", _box(Color("3a5870"), GOLD, 3, 12))
	ui_theme.set_stylebox("pressed", "Button", _box(Color("466879"), GOLD, 3, 12))
	ui_theme.set_stylebox("disabled", "Button", _box(Color("13212a"), Color("263b40"), 6, 12))
	var focus_box: StyleBoxFlat = _box(Color(0, 0, 0, 0), GOLD, 6, 0)
	focus_box.set_border_width_all(2)
	ui_theme.set_stylebox("focus", "Button", focus_box)
	ui_theme.set_color("font_color", "Button", Color("e2e8da"))
	ui_theme.set_color("font_disabled_color", "Button", Color("647b7b"))
	ui_theme.set_stylebox("panel", "TooltipPanel", _box(Color("142832"), GOLD, 6, 14))
	ui_theme.set_color("font_color", "TooltipLabel", Color("e6e8dd"))
	ui_theme.set_font_size("font_size", "TooltipLabel", 16)
	GameTheme.apply(ui_theme)
	theme = ui_theme
	%CardsDialog.theme = ui_theme
	%RulesDialog.theme = ui_theme

func _box(fill: Color, border: Color, radius: int, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box

func _restart() -> void:
	if training != null:
		_load_training_lesson(training.lesson)
		return
	if campaign_active:
		if battle.winner != -1: _show_story()
		else: _open_council()
		return
	_new_match(session_rng.randi_range(1, 999999), null, true)
	board.grab_focus()

func _new_match(seed_value: int, prepared: Battle = null, opening_deal: bool = false) -> void:
	pending_draw = {}
	fatigue_warning.hide()
	field_guide.dismiss()
	guide_cell = Vector2i(-1, -1)
	opening_view.hide()
	_finish_opening_reveal()
	draw_presentation.reset()
	using_unit_skill = false
	generation += 1
	ai_running = false
	using_hero = false
	selected_card = -1
	selected_unit = -1
	inspected_card = -1
	hovered_cell = Vector2i(-1, -1)
	if battle != null and battle.changed.is_connected(_on_battle_changed): battle.changed.disconnect(_on_battle_changed)
	var hero_index: int = 0
	for index: int in range(BattleModel.HEROES.heroes.size()):
		if BattleModel.HEROES.heroes[index].id == current_hero: hero_index = index
	var enemy_id: String = BattleModel.HEROES.heroes[(hero_index + 1) % BattleModel.HEROES.heroes.size()].id
	var enemy_deck: String = "balanced" if current_deck == "custom" else current_deck
	if not current_opponent.is_empty(): enemy_deck = current_opponent
	battle = prepared if prepared != null else BattleModel.new(seed_value, current_map, current_hero, enemy_id, current_deck, enemy_deck, 90, custom_deck, opening_deal)
	%RulesText.text = preload("res://scripts/rules_text.gd").content(battle.tactics_revision < 3)
	if prepared == null and opening_deal and not campaign_active and training == null:
		muster_match = battle
		muster_match_id = Crypto.new().generate_random_bytes(16).hex_encode()
		muster_reward = ""
	board.battle = battle
	battle.changed.connect(_on_battle_changed)
	board.fit_map()
	board.reset_effects()
	board.last_cell = Vector2i(-1, -1)
	board.hover_cell = Vector2i(-1, -1)
	%ResultOverlay.hide()
	message = "选择部队牌，再点击己方部队身旁的青色格部署。"
	error_message = false
	_refresh()
	if battle.opening_pending() or battle == opening_save_blocked_for:
		_show_opening_preparation.call_deferred(generation)
	elif opening_deal: _present_opening_hand.call_deferred(generation)

func _opening_blocks_play() -> bool:
	return battle != null and (battle.opening_pending() or battle == opening_save_blocked_for or opening_reveal_active)

func _show_opening_preparation(token: int) -> void:
	if token != generation or battle == null or not has_started or exiting or training != null: return
	if not battle.opening_pending() and battle != opening_save_blocked_for: return
	if council.visible or muster_view.visible or story_view.visible or options.visible: return
	var selected: Array = opening_view.selected_uids.duplicate() if opening_view_battle == battle else []
	opening_view_battle = battle
	var eligible: Dictionary = {}
	for instance: Dictionary in battle.opening_eligible(0): eligible[int(instance.uid)] = true
	var cards: Array[Dictionary] = []
	for instance: Dictionary in battle.players[0].hand:
		var card: Dictionary = battle.definition(instance.card_id)
		cards.append({"uid": int(instance.uid), "definition": card, "exchangeable": eligible.has(int(instance.uid)),
			"lock_reason": "起手已确认" if battle.opening.confirmed[0] else ("后手优势" if card.id == "initiative" else "关卡增援")})
	var context: String = "%s · %s" % [battle.map_definition.name, battle.hero(0).name]
	if campaign_active and campaign_session.encounter == battle and not battle.opening.confirmed[0]:
		var scenario := str(campaign_session.current().get("scenario", ""))
		var tip := FirstMarch.opening_tip(battle, scenario, campaign_session.campaign.difficulty, cards)
		if not tip.is_empty(): context += " · " + tip
		elif scenario == "c01_bridge":
			var early := 0
			for entry: Dictionary in cards:
				if entry.definition.type == "unit" and entry.definition.cost <= 3: early += 1
			context += " · 桥头抢位　手中有 %d 张 3 费以内的部队牌。可留低费部队，沿友军身旁接力增援。" % early if early > 0 else " · 桥头抢位　手中没有 3 费以内的部队牌。可换走高费牌，争取尽早增援。"
		elif scenario == "c04_dock" and not battle.objective.is_empty():
			context += " · 南桥 G3、东岸 I3 同时留人。需要连续守住两次。" if battle.objective.required == 2 else " · 同时守住南桥 G3 和东岸 I3，确认一次即可。"
		elif scenario == "c04_pump" and cards.any(func(entry: Dictionary) -> bool: return not entry.exchangeable and entry.definition.id == "cinder_runner"):
			context += " · 朵蓝随队增援。让她先行，再从她身旁部署友军。"
		elif scenario == "c08_isolate":
			context += " · 两座外台要同时驻守。留几支能尽早出场的部队，分头占位。"
		elif scenario == "c17_runner":
			context += " · 留下能快速赶路的部队。每次只接应一站，完成后就能往前走。"
	if campaign_active and not battle.opening.reserved_draws[0].is_empty(): context += " 军备仍按原定抽牌次序到达。"
	opening_view.open({"cards": cards, "context": context, "seconds": battle.turn_time_limit,
		"confirmed": bool(battle.opening.confirmed[0]), "notice": campaign_session.notice if battle == opening_save_blocked_for else ""}, selected)
	_refresh()

func _confirm_opening_hand(uids: Array) -> void:
	if opening_view_battle != battle or not opening_view.visible or options.visible or exiting: return
	# Changed signals may save either side independently. Keep the gate closed
	# until the exact resolved hand and RNG have successfully reached disk.
	opening_save_blocked_for = battle
	if not battle.opening.confirmed[0]:
		var own_result: Dictionary = battle.confirm_opening(0, uids)
		if not own_result.ok:
			opening_save_blocked_for = null
			opening_view.set_error(own_result.message)
			return
	if campaign_active and campaign_session.encounter == battle:
		if not campaign_session.save().ok:
			_show_opening_preparation(generation)
			opening_view.set_error(campaign_session.notice + " 你的起手已锁定，重试不会再次更换你的手牌。")
			return
	if not battle.opening.confirmed[1]:
		var enemy_result: Dictionary = battle.confirm_opening(1, EnemyAI.choose_opening(battle))
		if not enemy_result.ok:
			_show_opening_preparation(generation)
			opening_view.set_error(enemy_result.message)
			return
	if campaign_active and campaign_session.encounter == battle:
		if not campaign_session.save().ok:
			_show_opening_preparation(generation)
			opening_view.set_error(campaign_session.notice + " 双方起手已锁定，重试只保存，不会再次换牌。")
			return
	opening_save_blocked_for = null
	opening_view.hide()
	message = "起手已确认。发牌结束后开始 %d 秒行动回合。" % battle.turn_time_limit
	error_message = false
	_refresh()
	_present_opening_hand(generation)
	board.grab_focus()

func _finish_opening_reveal() -> void:
	if not opening_reveal_active: return
	opening_reveal_active = false
	draw_presentation.reset()
	skip_deal_button.hide()
	_refresh()

func _present_opening_hand(token: int) -> void:
	if token != generation or _draw_presentation_blocked() or battle.opening_pending() or battle == opening_save_blocked_for: return
	opening_reveal_active = true
	draw_presentation.enqueue(DrawPresentation.opening_hand(battle.players))
	skip_deal_button.show()
	_sync_draw_anchors()

func _present_draws(before: Array[Dictionary]) -> void:
	if draw_presentation == null or _draw_presentation_blocked(): return
	draw_presentation.enqueue(DrawPresentation.transitions(before, battle.players))
	_sync_draw_anchors()

func _draw_presentation_blocked() -> bool:
	if exiting or battle == null or not has_started or battle.winner != -1 or _modal_open() or %ResultOverlay.visible: return true
	for dialog: Window in [campaign_confirmation, quit_confirmation, replay_confirmation, personal_confirmation]:
		if dialog != null and dialog.visible: return true
	return false

func _draw_anchor(node_name: String, fallback: Rect2) -> Rect2:
	var control: Control = get_node_or_null("%" + node_name) as Control
	return control.get_global_rect() if control != null and control.is_visible_in_tree() and control.size.x >= 8 and control.size.y >= 8 else fallback

func _sync_draw_anchors() -> void:
	if draw_presentation == null or battle == null: return
	var container: Control = %CompactHand if expanded_battlefield else hand
	var panel: Control = %CompactHandPanel if expanded_battlefield else %HandPanel
	var panel_rect: Rect2 = panel.get_global_rect()
	var ribbon: Rect2 = %MapName.get_parent().get_global_rect()
	var slots: Dictionary = {}
	for child: Control in container.get_children():
		if not child is CardView: continue
		slots[child.card_uid] = child.get_global_rect()
		child.self_modulate.a = 0.18 if draw_presentation.pending(child.card_uid) and not draw_presentation.reduced_motion else 1.0
	# Early play remains responsive and consumes only the pending visual.
	for event: Dictionary in draw_presentation.events.duplicate():
		if int(event.side) == 0 and not event.burned and battle.hand_card(0, int(event.uid)).is_empty(): draw_presentation.dismiss_uid(int(event.uid))
	var own_deck := Rect2(Vector2(panel_rect.end.x - 74, panel_rect.get_center().y - 38), Vector2(52, 76))
	var own_discard := Rect2(Vector2(panel_rect.position.x + 22, panel_rect.get_center().y - 38), Vector2(52, 76))
	var enemy_deck := Rect2(Vector2(ribbon.end.x - 72, ribbon.position.y + 10), Vector2(40, 56))
	var enemy_hand := Rect2(Vector2(ribbon.end.x - 182, ribbon.position.y + 10), Vector2(40, 56))
	var enemy_discard := Rect2(Vector2(ribbon.end.x - 126, ribbon.position.y + 10), Vector2(40, 56))
	draw_presentation.set_anchors({
		"own_deck": _draw_anchor("PlayerDeckAnchor", own_deck),
		"own_discard": _draw_anchor("PlayerDiscardAnchor", own_discard),
		"enemy_deck": _draw_anchor("EnemyDeckAnchor", enemy_deck),
		"enemy_hand": _draw_anchor("EnemyHandAnchor", enemy_hand),
		"enemy_discard": _draw_anchor("EnemyDiscardAnchor", enemy_discard),
		"own_hand": panel_rect,
	}, slots, get_global_rect())

func _on_battle_changed() -> void:
	guide_cell = Vector2i(-1, -1)
	_refresh()
	if campaign_active and campaign_session.encounter == battle:
		campaign_session.save()
		if campaign_session.unsaved: _show_hint(campaign_session.notice, true)

func _refresh() -> void:
	if battle == null: return
	if draw_presentation != null and _draw_presentation_blocked(): draw_presentation.reset()
	training_panel.update_step(training, battle)
	audio.set_battle_music(has_started and not council.visible and not muster_view.visible and not story_view.visible)
	if campaign_active and battle.winner != -1 and campaign_session.encounter == battle:
		var resolved: Dictionary = campaign_session.finish_battle(battle)
		if not resolved.ok: campaign_session.notice = resolved.message
	var player: Dictionary = battle.players[0]
	var enemy: Dictionary = battle.players[1]
	%MapName.get_parent().battle = battle
	%MapName.get_parent().replay_active = campaign_active and campaign_mode == "replay"
	var story_difficulty: bool = campaign_active and campaign_session.encounter == battle and campaign_session.campaign.difficulty == CampaignSession.Difficulty.STORY
	%MapName.get_parent().story_difficulty = story_difficulty
	%MapName.get_parent().queue_redraw()
	var blue: Dictionary = battle.commander(0)
	var red: Dictionary = battle.commander(1)
	var blue_hp: int = int(blue.get("hp", 0))
	var red_hp: int = int(red.get("hp", 0))
	%BlueStatus.text = "[color=#70d3ba]%s · 你[/color]   [b]%d[/b]/20\n[color=#d0b579]法力 %s[/color] %d/%d  部队 %d/6" % [battle.hero(0).name, blue_hp, _mana_dots(player), player.mana, player.max_mana, battle.army_count(0)]
	%RedStatus.text = "[color=#f08b76]%s · AI[/color]   [b]%d[/b]/20\n[color=#d0b579]法力 %s[/color] %d/%d  部队 %d/6" % [battle.hero(1).name, red_hp, _mana_dots(enemy), enemy.mana, enemy.max_mana, battle.army_count(1)]
	%TurnStatus.text = "第 %d 轮 · %s" % [ceili(float(battle.turn) / 2), "你的回合" if battle.active_side == 0 else "敌方回合"]
	%TurnStatus.add_theme_color_override("font_color", TEAL if battle.active_side == 0 else RED)
	%Seed.text = "v%s / %d" % [ProjectSettings.get_setting("application/config/version", "dev"), battle.match_seed]
	%MapName.text = battle.map_definition.name + " / " + battle.map_definition.subtitle
	%MapType.text = "%d × %d" % [battle.width, battle.height]
	%BattleSummary.text = "你 %d/20  ·  法力 %d/%d    |    敌 %d/20    |    第%d轮 · %s · %s" % [blue_hp, player.mana, player.max_mana, red_hp, ceili(float(battle.turn) / 2), "你的回合" if battle.active_side == 0 else "敌方行动", battle.WEATHER[battle.weather].name]
	%MapName.tooltip_text = battle.map_definition.description
	%Objective.text = battle.objective_status() if not battle.objective.is_empty() else "击败%s。\n保护我方指挥官%s。" % [battle.hero(1).name, battle.hero(0).name]
	if not battle.objective.is_empty():
		var objective_label: String = "接应" if battle.ControlObjective.is_relay(battle.objective) else "驻守"
		%MapName.text = "%s / %s %d/%d · %s" % [battle.map_definition.name, objective_label, battle.objective.streak, battle.objective.required, battle.ControlObjective.elapsed_text(battle.objective, battle.turn)]
		if battle.ControlObjective.is_escort(battle.objective):
			var exit_cell: Vector2i = battle.ControlObjective.position(battle.objective.cells[0])
			%MapName.text = "%s / 护送至 %s · %d/%d 轮" % [battle.map_definition.name, battle.cell_name(exit_cell), (battle.turn - 1) / 2, battle.objective.round_limit]
		%MapName.tooltip_text = battle.objective_status()
	if story_difficulty: %MapName.text = "剧情 · " + %MapName.text
	if campaign_active and campaign_mode == "replay": %MapName.text = "分支 · " + %MapName.text
	%WeatherStatus.text = battle.WEATHER[battle.weather].name + (" · 剩余 %d 行动回合" % battle.weather_remaining if battle.weather_remaining > 0 else " · 无环境修正")
	%WeatherStatus.tooltip_text = battle.WEATHER[battle.weather].description
	%WeatherStatus.text += " · 伏设 我%d / 敌%d" % [battle.Traps.count(battle, 0), battle.Traps.count(battle, 1)]
	%WeatherStatus.tooltip_text += "\n陷阱从手牌支付法力伏设，每方最多2张。只能看到己方位置；敌方触发或被探查时才公开。"
	var own_hero: Dictionary = battle.hero(0)
	%HeroSkill.text = "%s · %d费" % [own_hero.skill, own_hero.cost] if player.skill_cooldown == 0 else "%s · 冷却 %d" % [own_hero.skill, player.skill_cooldown]
	%HeroSkill.disabled = not _player_can_act() or player.skill_cooldown > 0 or player.mana < own_hero.cost
	%HeroSkill.tooltip_text = "%s\n%s\n\n被动「%s」：%s" % [own_hero.skill, own_hero.skill_text, own_hero.passive, own_hero.passive_text]
	if own_hero.effect == "renewal":
		if battle.tactics_revision < 3:
			var renewal := Effects.fatigue(battle, 0, {}, true)
			if not renewal.is_empty(): %HeroSkill.tooltip_text += "\n\n" + Effects.fatigue_text(renewal)
		elif battle.hero_targets(0).is_empty():
			%HeroSkill.disabled = true
			%HeroSkill.tooltip_text += "\n\n范围内无人受伤，" + ("手牌已满。" if player.hand.size() >= battle.HAND_LIMIT else "也没有可收回的部队。")
		elif using_hero:
			%HeroSkill.text = "确认施放 · %d费" % own_hero.cost
		else:
			%HeroSkill.tooltip_text += "\n\n点击预览治疗和回手结果。"
	%ViewSkill.text = %HeroSkill.text
	%ViewSkill.disabled = %HeroSkill.disabled
	%ViewSkill.tooltip_text = %HeroSkill.tooltip_text
	for side: int in range(2):
		var portrait: TextureRect = %BluePortrait if side == 0 else %RedPortrait
		portrait.texture = Art.get_texture(battle.commander_art_id(side))
		portrait.visible = portrait.texture != null
	%EnemyHand.text = "敌方手牌 %d 张    牌库 %d 张" % [enemy.hand.size(), enemy.deck.size()]
	%EnemyHand.tooltip_text = "对手预组 · " + str(battle.deck(1).name)
	%HandTitle.text = "你的手牌  %d/8     /     选择卡牌查看详情" % player.hand.size()
	%DeckInfo.text = "牌库 %d   ·   弃牌 %d   ·   疲劳 %d" % [player.deck.size(), player.discard.size(), player.fatigue]
	var own_risk := Effects.fatigue(battle, 0)
	var enemy_risk := Effects.fatigue(battle, 1)
	if not enemy_risk.is_empty():
		%EnemyHand.text = "敌手 %d 张  ·  库空  ·  疲劳 %d" % [enemy.hand.size(), enemy_risk.damage]
		%EnemyHand.tooltip_text += "\n按当前状态抽一张牌\n" + Effects.fatigue_text(enemy_risk)
	if not own_risk.is_empty():
		%DeckInfo.text = "牌库已空   ·   弃牌 %d   ·   下次疲劳 %d" % [player.discard.size(), own_risk.damage]
	%DeckInfo.add_theme_color_override("font_color", RED if not own_risk.is_empty() else Color(0.5, 0.61, 0.62))
	var log_text: String = ""
	var first: int = maxi(0, battle.log_lines.size() - 16)
	for index: int in range(first, battle.log_lines.size()):
		log_text += "[color=#d0b579]›[/color] " + battle.log_lines[index] + "\n\n"
	%BattleLog.text = log_text
	if selected_card != -1 and battle.hand_card(0, selected_card).is_empty(): selected_card = -1
	if selected_unit != -1 and battle.get_unit(selected_unit).is_empty():
		selected_unit = -1
		using_unit_skill = false
	_update_unit_skill_ui()
	for child: Node in hand.get_children():
		hand.remove_child(child)
		child.queue_free()
	for instance: Dictionary in player.hand:
		var view: CardView = CardControl.new()
		view.in_hand = true
		var card: Dictionary = battle.definition(instance.card_id)
		view.combo_lit = battle.combo_ready(card, 0)
		view.escalation_lit = battle.escalation_ready(card, 0)
		view.configure(card, instance.uid, player.mana, instance.uid == selected_card, not _player_can_act())
		view.pressed.connect(_select_card.bind(int(instance.uid)))
		view.mouse_entered.connect(_inspect_card.bind(int(instance.uid)))
		view.mouse_exited.connect(_inspect_card.bind(-1))
		hand.add_child(view)
	end_button.disabled = not _player_can_act()
	end_button.text = "结束回合  →" if battle.active_side == 0 else "敌方行动中…"
	end_button.tooltip_text = "" if own_risk.is_empty() else "按当前状态再抽一张牌\n" + Effects.fatigue_text(own_risk)
	%ViewEnd.disabled = end_button.disabled
	%ViewEnd.text = end_button.text
	%ViewEnd.tooltip_text = end_button.tooltip_text
	_refresh_compact_hand()
	_sync_draw_anchors()
	%Cancel.disabled = selected_card == -1 and selected_unit == -1 and not using_hero
	_update_board()
	_update_reach_legend()
	_update_info()
	if not _show_forecast_hint(): _show_hint(message, error_message)
	if training == null and battle.winner != -1 and not story_view.visible:
		if board.is_presenting():
			%ResultOverlay.hide()
			return
		var already_visible: bool = %ResultOverlay.visible
		%ResultOverlay.show()
		%ResultTitle.text = "苍蓝旗帜，仍在飘扬" if battle.winner == 0 else ("战场归于寂静" if battle.winner == 2 else "此役失利，再整旗鼓")
		var rounds := "第 %d 轮" % ceili(float(battle.turn) / 2)
		if not battle.objective.is_empty() and not blue.is_empty() and not red.is_empty():
			rounds = "经过 %d 个完整轮次" % ((battle.turn - 1) / 2)
		%ResultDetail.text = "%s\n%s · 种子 %d" % [_review(battle), rounds, battle.match_seed]
		%PlayAgain.text = ("继续剧情" if battle.winner == 0 else "返回战前 · 重新部署") if campaign_active else "再来一局"
		if campaign_active: %ResultDetail.text += "\n" + campaign_session.notice
		else:
			var reward := _award_skirmish()
			if not reward.is_empty(): %ResultDetail.text += "\n" + reward
		if not already_visible: %PlayAgain.grab_focus()

func _mana_dots(player: Dictionary) -> String:
	var extra: int = maxi(0, int(player.mana) - int(player.max_mana))
	return "◆".repeat(mini(int(player.mana), int(player.max_mana))) + "◇".repeat(maxi(0, int(player.max_mana) - int(player.mana))) + ("[color=#9bc6e7]+%d临时[/color]" % extra if extra > 0 else "")

func _set_enemy_reach(value: bool) -> void:
	reach_button.set_pressed_no_signal(value)
	board.enemy_reach_visible = value
	story_view.field_view.set_enemy_reach(value)
	_update_reach_legend()
	if battle != null: _update_battle_peek()

func _update_reach_legend() -> void:
	var showing := board.enemy_reach_visible and battle != null and battle.winner == -1
	map_legend.visible = showing or not expanded_battlefield
	var detail := board.enemy_reach_text(hovered_cell)
	board.tooltip_text = detail if showing else ""
	if map_legend.get_theme_font_size("font_size") != (15 if showing else 12):
		map_legend.add_theme_font_size_override("font_size", 15 if showing else 12)
		map_legend.add_theme_color_override("font_color", Color("f1cc9d") if showing else Color("8ca8a1"))
	if showing:
		map_legend.text = BoardView.EnemyReach.legend(battle) + "　｜　" + (detail if not detail.is_empty() else "指向敌军查看单队，指向地格查看攻击来源")
	else: map_legend.text = default_legend

func _toggle_battlefield() -> void:
	expanded_battlefield = not expanded_battlefield
	%MapName.get_parent().hud_visible = true
	%MapName.get_parent().custom_minimum_size.y = 72
	$Margin/Layout/Shortcuts.visible = not expanded_battlefield
	%Header.hide()
	%Status.hide()
	%BattleSummary.hide()
	%InfoPanel.visible = not expanded_battlefield
	%RightPanel.visible = not expanded_battlefield
	%HandPanel.visible = not expanded_battlefield
	%CompactHandPanel.visible = expanded_battlefield
	%ViewEnd.visible = expanded_battlefield
	%ViewSkill.visible = expanded_battlefield
	%ExpandBoard.text = "详细面板 Tab" if expanded_battlefield else "大地图 Tab"
	_refresh()

func _refresh_compact_hand() -> void:
	for child: Node in %CompactHand.get_children():
		%CompactHand.remove_child(child)
		child.queue_free()
	if not expanded_battlefield: return
	var index: int = 0
	for instance: Dictionary in battle.players[0].hand:
		index += 1
		var card: Dictionary = battle.definition(instance.card_id)
		var button: CardView = CardControl.new()
		button.in_hand = true
		button.compact = true
		button.hotkey_number = index
		button.combo_lit = battle.combo_ready(card, 0)
		button.escalation_lit = battle.escalation_ready(card, 0)
		button.configure(card, instance.uid, battle.players[0].mana, selected_card == instance.uid, not _player_can_act())
		button.pressed.connect(_select_card.bind(int(instance.uid)))
		button.mouse_entered.connect(_inspect_card.bind(int(instance.uid)))
		button.mouse_exited.connect(_inspect_card.bind(-1))
		%CompactHand.add_child(button)

func _player_can_act() -> bool:
	return not exiting and battle != null and battle.active_side == 0 and battle.winner == -1 and not ai_running and not _modal_open() and not _opening_blocks_play() and (training == null or (not training.resolving and not training.complete()))

func _update_board() -> void:
	var step: Dictionary = training.current() if training != null else {}
	board.training_target = step.get("target_hint", step.get("target", Vector2i(-1, -1)))
	board.training_route.clear()
	if training != null: board.training_route.append_array(training.announced_route(battle))
	board.predicted_losses.clear()
	board.selected_unit = selected_unit
	board.moves.clear()
	board.attacks.clear()
	board.deploy.clear()
	board.spell_targets.clear()
	board.cast_reach.clear()
	if _player_can_act():
		if using_hero:
			if _previewing_renewal(): board.spell_targets.append(battle.commander(0).pos)
			else: board.spell_targets = battle.hero_targets(0)
			board.cast_reach = battle.casting_cells(0, true)
		elif using_unit_skill:
			var caster: Dictionary = battle.get_unit(selected_unit)
			board.spell_targets = battle.skill_targets(caster)
			if not caster.is_empty() and caster.kind == "archer": board.attacks = board.spell_targets.duplicate()
		elif selected_card != -1:
			var instance: Dictionary = battle.hand_card(0, selected_card)
			if not instance.is_empty():
				var card: Dictionary = battle.definition(instance.card_id)
				if card.cost <= battle.players[0].mana:
					if card.type == "unit": board.deploy = battle.card_targets(selected_card, 0)
					else:
						board.spell_targets = battle.card_targets(selected_card, 0)
						if not Battle.is_global_card(card) and card.effect != "redeploy": board.cast_reach = battle.casting_cells(0)
		elif selected_unit != -1:
			var unit: Dictionary = battle.get_unit(selected_unit)
			if not unit.is_empty() and unit.side == 0:
				board.moves = battle.movement_cells(unit)
				board.attacks = battle.attack_targets(unit)
		if step.get("outside_blast", false):
			var safe := func(cell: Vector2i) -> bool: return training.outside_blast(battle, cell)
			board.moves = board.moves.filter(safe)
			board.deploy = board.deploy.filter(safe)
		if step.has("sites"):
			board.spell_targets = board.spell_targets.filter(func(cell: Vector2i) -> bool: return step.sites.has(cell))
			board.deploy = board.deploy.filter(func(cell: Vector2i) -> bool: return step.sites.has(cell))
		if training != null and Training.LESSONS[training.lesson].get("relief", false):
			# Only the highlighted changeover can advance this guided exercise.
			var moving_rider: bool = step.type == "move" and battle.get_unit(selected_unit).get("pos") == step.from
			if moving_rider: board.moves = board.moves.filter(func(cell: Vector2i) -> bool: return cell == step.target)
			else: board.moves.clear()
			if step.type == "play": board.deploy = board.deploy.filter(func(cell: Vector2i) -> bool: return cell == step.target)
			else: board.deploy.clear()
			board.attacks.clear()
	_update_attack_overlay()

func _select_card(uid: int) -> void:
	if not _player_can_act(): return
	draw_presentation.dismiss_uid(uid)
	using_unit_skill = false
	var instance: Dictionary = battle.hand_card(0, uid)
	if instance.is_empty(): return
	if selected_card == uid:
		_cancel()
		return
	selected_card = uid
	selected_unit = -1
	using_hero = false
	var card: Dictionary = battle.definition(instance.card_id)
	if card.cost > battle.players[0].mana:
		message = "「%s」需要 %d 点法力，当前只有 %d 点。" % [card.name, card.cost, battle.players[0].mana]
		error_message = true
	elif Battle.is_global_card(card):
		_commit({"type": "play", "card_uid": uid, "target": Vector2i(-1, -1)})
		return
	else:
		message = "选择青色空格部署「%s」；可紧邻任意己方部队。" % card.name if card.type == "unit" else "「%s」：选择赤色框内的合法目标。" % card.name
		if card.type == "trap": message = "从手牌伏设「%s」：选择%s。己方最多2张伏设，对手只知道数量；右键取消。" % [card.name, "范围内空格" if card.trigger == "step" else "受保护友军"]
		if card.get("effect", "") == "choice": message = "选择友军或敌军作为军令中心，指向目标可预览对应效果。"
		if card.get("effect", "") == "muster": message = "选择邻接己方部队的空格，指向落点可查看到场部队。"
		if card.id == "reveal_traps": message = "选择侦查中心：探查目标格及相邻四格；空查仍支付1法力并消耗卡牌。"
		if battle.card_targets(uid, 0).is_empty(): message = "「%s」当前没有合法目标。" % card.name
		if card.get("effect", "") == "redeploy":
			var fallen: Array[Dictionary] = battle.fallen_cards(card, 0)
			if fallen.is_empty(): message = "弃牌堆中没有符合条件的阵亡部队。"
			elif battle.deployment_cells(0).is_empty(): message = "需要一处邻接空地和空余部队位。"
			else: message = "选择高亮空格，让「%s」重新部署。" % battle.definition(fallen[0].card_id).name
		error_message = false
	_refresh()
	board.grab_focus()

func _previewing_renewal() -> bool:
	return using_hero and battle.tactics_revision >= 3 and battle.hero(0).effect == "renewal"

func _select_hero_skill() -> void:
	if not _player_can_act() or %HeroSkill.disabled: return
	using_unit_skill = false
	if _previewing_renewal():
		_commit({"type": "hero", "target": Vector2i(-1, -1)})
		return
	if using_hero:
		_cancel()
		return
	using_hero = true
	selected_card = -1
	inspected_card = -1
	selected_unit = -1
	if battle.hero(0).effect == "renewal" and not _previewing_renewal():
		_commit({"type": "hero", "target": Vector2i(-1, -1)})
		return
	message = "指挥官技能「%s」：请选择高亮目标。" % battle.hero(0).skill
	error_message = false
	_refresh()
	board.grab_focus()

func _update_unit_skill_ui() -> void:
	var unit: Dictionary = battle.get_unit(selected_unit)
	var skill: Dictionary = battle.unit_skill(unit)
	unit_skill_button.text = "部队技能 Q" if skill.is_empty() else "%s Q · 1费" % skill.name
	unit_skill_button.disabled = not _player_can_act() or battle.skill_targets(unit).is_empty()
	unit_skill_button.tooltip_text = "选择己方普通部队；新兵不能使用技能。" if skill.is_empty() else "%s\n%s\n1法力，每回合一次；新兵不能使用。" % [skill.name, skill.text]
	unit_action_label.text = "兵种克制：步兵 → 枪兵 → 骑兵 → 步兵 · 伤害 +2" if skill.is_empty() else "%s · %s%s" % [unit.name, "本回合技能已用 · " if unit.get("skill_used", false) else "", skill.text]
	unit_action_label.tooltip_text = unit_skill_button.tooltip_text
	var report := Orders.describe(battle)
	order_strip.display(report, training == null and _player_can_act())
	var deadline: bool = report.get("last_chance", false) or report.get("too_late", false)
	var show_orders := not report.is_empty() and (skill.is_empty() or deadline)
	unit_action_label.add_theme_font_size_override("font_size", 16 if deadline else 13)
	unit_action_label.add_theme_color_override("font_color", RED if report.get("urgent", false) and show_orders else GOLD)
	if show_orders:
		unit_action_label.text = report.advice
		unit_action_label.tooltip_text = report.detail if skill.is_empty() else report.detail + "\n" + unit_skill_button.tooltip_text

func _review(field: Battle) -> String:
	var reason := field.result_reason()
	if field.winner != 0 and not field.objective.is_empty():
		reason += "\n" + Orders.describe(field).advice
	return reason

func _open_guide() -> void:
	if not _player_can_act() or battle.objective.is_empty() or training != null: return
	field_guide.present(battle, settings.values.reading_size, guide_cell)

func _close_guide() -> void:
	field_guide.dismiss()
	board.grab_focus()

func _locate_pin(cell: Vector2i) -> void:
	if field_guide.visible: _close_guide()
	if not _player_can_act(): return
	guide_cell = cell
	board.focus_order_cell(cell)
	board.grab_focus()

func _accept_guide(cell: Vector2i, choice: Dictionary) -> void:
	if not field_guide.visible or field_guide.field != battle: return
	_close_guide()
	if not _player_can_act() or not Guide.choices(battle, cell).has(choice): return
	using_unit_skill = choice.kind == "support"
	using_hero = false
	inspected_card = -1
	selected_unit = choice.get("unit", -1)
	selected_card = choice.get("uid", -1)
	if selected_card != -1: draw_presentation.dismiss_uid(selected_card)
	var target := cell
	if using_unit_skill: target = choice.target
	if choice.kind == "approach": target = battle.get_unit(selected_unit).pos
	elif choice.kind == "reinforce": target = battle.commander(0).pos
	hovered_cell = target
	message = "已选中  %s    ·    点击高亮的合法目标确认，右键取消。" % choice.text
	error_message = false
	_refresh()
	_locate_pin(target)
	guide_cell = cell

func _select_unit_skill() -> void:
	if not _player_can_act() or unit_skill_button.disabled: return
	if using_unit_skill:
		using_unit_skill = false
		_refresh()
		return
	var unit: Dictionary = battle.get_unit(selected_unit)
	selected_card = -1
	inspected_card = -1
	using_hero = false
	using_unit_skill = true
	if unit.kind in ["sword", "spear"]:
		_commit({"type": "unit_skill", "unit_id": unit.id, "target": unit.pos})
		return
	message = "%s：选择高亮目标。%s" % [battle.unit_skill(unit).name, battle.unit_skill(unit).text]
	error_message = false
	_refresh()
	board.grab_focus()

func _on_cell_clicked(cell: Vector2i, button: int) -> void:
	if button == MOUSE_BUTTON_RIGHT:
		_cancel()
		return
	if button != MOUSE_BUTTON_LEFT or not _player_can_act(): return
	if using_unit_skill:
		_commit({"type": "unit_skill", "unit_id": selected_unit, "target": cell})
		return
	if using_hero:
		if _previewing_renewal():
			if cell == battle.commander(0).pos: _select_hero_skill()
			else: _show_hint("月华回响以指挥官为中心。点击指挥官或再按技能确认，右键取消。", false)
			return
		_commit({"type": "hero", "target": cell})
		return
	if selected_card != -1:
		_commit({"type": "play", "card_uid": selected_card, "target": cell})
		return
	var target: Dictionary = battle.unit_at(cell)
	if not target.is_empty() and target.side == 0:
		selected_unit = target.id
		message = "已选择「%s」。%s" % [target.name, _unit_status(target)]
		error_message = false
		_refresh()
		return
	if selected_unit != -1:
		_commit({"type": "move" if target.is_empty() else "attack", "unit_id": selected_unit, "target": cell})
	elif not target.is_empty():
		hovered_cell = cell
		_update_info()

func _warn_lethal_draw(action: Dictionary) -> bool:
	if battle.active_side != 0: return false
	var title: String
	var risk: Dictionary
	if action.type == "play":
		var instance := battle.hand_card(0, action.card_uid)
		if instance.is_empty(): return false
		var card := battle.definition(instance.card_id)
		risk = Effects.fatigue(battle, 0, card)
		if not risk.get("lethal", false) or card.cost > battle.players[0].mana: return false
		if not battle.card_targets(action.card_uid, 0).has(action.target): return false
		if card.type == "unit" and not battle.entry_active(card.entry, action.target): return false
		title = card.name
	elif action.type == "hero" and battle.hero(0).effect == "renewal" and not %HeroSkill.disabled:
		risk = Effects.fatigue(battle, 0, {}, true)
		if not risk.get("lethal", false): return false
		title = battle.hero(0).skill
	else:
		return false
	pending_draw = {"action": action.duplicate(), "turn": battle.turn, "generation": generation}
	fatigue_warning.present(battle, title, risk)
	return true

func _resolve_draw_warning(choice: StringName = &"") -> void:
	var pending := pending_draw
	pending_draw = {}
	fatigue_warning.hide()
	if pending.is_empty() or pending.generation != generation or pending.turn != battle.turn or not _player_can_act(): return
	if choice == &"proceed": _commit(pending.action, true)
	else: _cancel()

func _warn_lethal_fall(action: Dictionary) -> bool:
	# Keyboard input and clicks need not have hovered the intended target.
	if battle.active_side != 0 or action.type not in ["attack", "unit_skill", "hero", "play"]: return false
	var direct: Dictionary
	var actor := battle.get_unit(action.get("unit_id", -1))
	if action.type == "attack" or (action.type == "unit_skill" and actor.get("kind") == "archer"):
		var target := battle.unit_at(action.target)
		if target.is_empty() or actor.is_empty(): return false
		direct = battle.attack_forecast(actor, target, 1 if action.type == "unit_skill" else 0)
	else:
		direct = Effects.predict(battle, action)
	var result := Fall.predict(battle, action, direct)
	if result.is_empty() or (not result.commander_falls and result.winner != 1 - result.side): return false
	pending_draw = {"action": action.duplicate(), "turn": battle.turn, "generation": generation}
	fatigue_warning.present_fall(battle, result)
	return true

func _commit(action: Dictionary, accepted_risk: bool = false) -> void:
	if not pending_draw.is_empty(): return
	if training != null and not training.allows(battle, action):
		_show_hint("请先完成上方标出的练习步骤。", true)
		return
	if not accepted_risk and (_warn_lethal_draw(action) or _warn_lethal_fall(action)): return
	var result: Dictionary = _apply_with_feedback(action)
	error_message = not result.ok
	message = str(result.message)
	if result.ok:
		if action.type == "play": selected_card = -1
		if action.type == "hero": using_hero = false
		if action.type == "unit_skill": using_unit_skill = false
		if action.has("target") and battle.inside(action.target):
			board.last_cell = battle.last_movement_path.back() if not battle.last_movement_path.is_empty() else action.target
			board.flash(board.last_cell)
		if training != null: _finish_training_step(action)
	_refresh()

func _apply_with_feedback(action: Dictionary) -> Dictionary:
	var before: Array = battle.units.duplicate(true)
	var cards_before: Array[Dictionary] = DrawPresentation.capture(battle.players)
	var visual_action: Dictionary = action.duplicate()
	var side: int = battle.active_side
	if action.type == "hero":
		visual_action["effect_kind"] = battle.hero(side).effect
		visual_action["visual_origin"] = battle.commander(side).pos
		visual_action["visual_caster_id"] = battle.commander(side).id
		visual_action["cast_title"] = battle.hero(side).skill
		visual_action["cast_art"] = battle.commander_art_id(side)
	if action.type in ["attack", "unit_skill"]:
		var caster: Dictionary = battle.get_unit(int(action.get("unit_id", -1)))
		if not caster.is_empty():
			visual_action["unit_kind"] = caster.kind
			visual_action["visual_origin"] = caster.pos
			visual_action["visual_caster_id"] = caster.id
			if action.type == "unit_skill":
				visual_action["effect_kind"] = {"mage": "damage", "healer": "heal", "sword": "shield"}.get(caster.kind, "")
				visual_action["cast_title"] = battle.unit_skill(caster).name
				visual_action["cast_art"] = battle.unit_art_id(caster)
			if action.type == "attack" or caster.kind == "archer":
				var target: Dictionary = battle.unit_at(action.target)
				if not target.is_empty(): visual_action["combat"] = battle.attack_forecast(caster, target, 1 if action.type == "unit_skill" else 0)
	if action.type == "play":
		var instance: Dictionary = battle.hand_card(battle.active_side, int(action.get("card_uid", -1)))
		if not instance.is_empty():
			var definition: Dictionary = battle.card_for_play(battle.definition(instance.card_id), side)
			var entry: Dictionary = definition.get("entry", {})
			visual_action["card_type"] = definition.type
			if definition.type == "trap": visual_action["trap_trigger"] = definition.trigger
			visual_action["spell_effect"] = definition.get("effect", "")
			visual_action["effect_kind"] = visual_action.spell_effect
			visual_action["cast_title"] = definition.name
			visual_action["cast_art"] = definition.id
			visual_action["cast_cost"] = int(definition.cost)
			if visual_action.spell_effect in ["weather","clear_weather"]:
				visual_action["previous_weather"] = battle.weather
			if visual_action.spell_effect in ["formation", "choice"] and battle.inside(action.target):
				var area: Dictionary = battle.choice_mode(definition, action.target, side) if visual_action.spell_effect == "choice" else definition
				visual_action["affected_cells"] = battle.Formation.footprint(battle, action.target, int(area.get("radius", 0)), str(area.get("shape", "")))
				if int(area.get("damage", 0)) > 0:
					visual_action.effect_kind = "area"
					if not area.get("fire", false): visual_action["cast_color"] = Color("9ad6f5")
				elif area.get("root", false): visual_action.effect_kind = "root"
				else: visual_action.effect_kind = "rally_heal" if int(area.get("healing", 0)) > 0 else "shield"
			elif visual_action.spell_effect == "muster":
				var landings: Array[Vector2i] = []
				for landing: Dictionary in battle.muster_plan(definition, action.target, side): landings.append(landing.cell)
				visual_action["affected_cells"] = landings
			elif visual_action.spell_effect == "roadwork":
				visual_action["affected_cells"] = battle.roadwork_cells(action.target, definition)
				visual_action.effect_kind = "roadwork"
			elif visual_action.spell_effect == "scheduled":
				visual_action["affected_cells"] = battle.Formation.footprint(battle,action.target,int(definition.radius),str(definition.get("shape","")))
			elif visual_action.spell_effect in ["verdict", "commission", "recall"]:
				visual_action.effect_kind = "shield" if visual_action.spell_effect == "recall" else "damage"
			elif visual_action.spell_effect == "pullback":
				visual_action.effect_kind = "heal"
			elif visual_action.spell_effect == "redeploy":
				visual_action.effect_kind = "redeploy"
				visual_action["cast_color"] = Color("9ad6f5")
			elif (int(entry.get("damage", 0)) > 0 or entry.has("shape")) and battle.entry_active(entry, action.target):
				visual_action["affected_cells"] = battle.Formation.footprint(battle, action.target, int(entry.get("radius", 1)), str(entry.get("shape", "")))
				if int(entry.get("damage", 0)) > 0:
					visual_action.effect_kind = "area"
					visual_action["cast_color"] = Color("9ad6f5")
				else: visual_action.effect_kind = "rally_heal" if int(entry.get("healing", 0)) > 0 else "shield"
			var origin: Dictionary = {}
			if definition.get("effect", "") not in ["weather", "clear_weather"] and battle.inside(action.target):
				for caster: Dictionary in battle.units:
					if caster.side != side or battle.distance(caster.pos, action.target) > battle.unit_cast_range(caster): continue
					if origin.is_empty() or battle.distance(caster.pos, action.target) < battle.distance(origin.pos, action.target): origin = caster
			if origin.is_empty(): origin = battle.commander(side)
			visual_action["visual_origin"] = origin.pos
			visual_action["visual_caster_id"] = origin.id
	var path: Array[Vector2i] = []
	if action.type == "move" or (action.type == "unit_skill" and visual_action.get("unit_kind", "") == "cavalry"):
		var unit: Dictionary = battle.get_unit(int(action.get("unit_id", -1)))
		if not unit.is_empty(): path = battle.movement_path(unit, action.target)
	var result: Dictionary = battle.apply_action(action)
	if result.ok:
		_present_draws(cards_before)
		if not battle.last_combat.is_empty(): visual_action["combat"] = battle.last_combat.duplicate(true)
		if not battle.last_movement_path.is_empty(): path = battle.last_movement_path.duplicate()
		if visual_action.get("card_type", "") == "trap" and side == 1:
			visual_action["target"] = Vector2i(-1, -1)
			visual_action.erase("visual_caster_id"); visual_action.erase("visual_origin")
		board.present_action(before, visual_action, path)
		audio.feedback(visual_action, battle, side)
		if battle.winner != -1: _refresh()
	return result

func _cancel() -> void:
	using_unit_skill = false
	selected_card = -1
	selected_unit = -1
	inspected_card = -1
	using_hero = false
	message = "选择手牌部署或施法；选择己方部队移动、攻击。"
	error_message = false
	_refresh()
	board.grab_focus()

func _inspect_card(uid: int) -> void:
	inspected_card = uid
	_update_info()

func attack_prediction(attacker: Dictionary, target: Dictionary) -> Dictionary:
	return battle.attack_forecast(attacker, target, 1 if using_unit_skill and attacker.kind == "archer" else 0)

func _pointed_action() -> Dictionary:
	if not _player_can_act(): return {}
	if _previewing_renewal(): return {"type":"hero", "target":Vector2i(-1, -1)}
	if not battle.inside(hovered_cell): return {}
	var action: Dictionary = {"target": hovered_cell}
	if using_unit_skill:
		action.merge({"type": "unit_skill", "unit_id": selected_unit})
	elif using_hero: action["type"] = "hero"
	elif selected_card != -1: action.merge({"type": "play", "card_uid": selected_card})
	elif board.attacks.has(hovered_cell): action.merge({"type": "attack", "unit_id": selected_unit})
	else: return {}
	return action

func _effect_context() -> Dictionary:
	var action := _pointed_action()
	return {} if action.is_empty() or action.type == "attack" else Effects.predict(battle, action)

func _with_falls(text: String) -> String:
	if fall_preview.is_empty(): return text
	if training != null and using_hero and not training.allows(battle, _pointed_action()):
		text = text.trim_suffix("点击高亮目标确认。") + "按 Esc 取消，先为维洛加盾。"
	return Fall.describe(fall_preview) + "\n\n" + text

func _show_forecast_hint() -> bool:
	if not fall_preview.is_empty():
		_show_hint(Fall.hint(fall_preview), fall_preview.commander_falls or fall_preview.winner == 1 - fall_preview.side)
		return true
	var effect := _effect_context()
	if not effect.is_empty():
		_show_hint(Effects.hint(effect), false)
		return true
	var context := _attack_context()
	if context.is_empty(): return false
	_show_hint(_attack_hint(context), false)
	return true

func _attack_context() -> Dictionary:
	if selected_card != -1 or using_hero or not _player_can_act() or not board.attacks.has(hovered_cell): return {}
	var attacker: Dictionary = battle.get_unit(selected_unit)
	var target: Dictionary = battle.unit_at(hovered_cell)
	if attacker.is_empty() or target.is_empty(): return {}
	var prediction: Dictionary = attack_prediction(attacker, target)
	return {"attacker": attacker, "target": battle.get_unit(prediction.defender_id), "selected_target": target, "prediction": prediction}

func _update_attack_overlay() -> void:
	board.predicted_losses.clear()
	board.predicted_gains.clear()
	board.predicted_area.clear()
	if training != null:
		board.predicted_area.assign(training.warning_cells(battle))
		board.predicted_area_color = Color("ff9792")
	var effect: Dictionary = _effect_context()
	board.healing_preview = effect.get("effect", "") in ["renewal", "blessing", "heal", "rally_heal"]
	if not effect.is_empty():
		if effect.has("cells"):
			board.predicted_area.assign(effect.cells)
			board.predicted_area_color = Color("ffc39b") if effect.amount > 0 else Color("9ae1d4")
		for change: Dictionary in effect.changes:
			if change.hp_loss > 0: board.predicted_losses[change.unit_id] = change.hp_loss
			if change.healing > 0 or change.shield_delta != 0: board.predicted_gains[change.unit_id] = {"heal": change.healing, "shield": change.shield_delta}
	var context: Dictionary = _attack_context()
	if not context.is_empty():
		board.predicted_losses = {context.attacker.id: context.prediction.attacker_loss, context.target.id: context.prediction.target_loss}
	fall_preview = Fall.predict(battle, _pointed_action(), context.get("prediction", effect))
	board.fall_changes = fall_preview.get("changes", [])
	board.fall_blast.assign(fall_preview.get("blast", []))
	for delta: Dictionary in board.fall_changes:
		# Death effects can hit the original attacker again or restore damage.
		board.predicted_losses[delta.unit_id] = maxi(0, delta.net_loss)
		board.predicted_gains[delta.unit_id] = {"heal": maxi(0, -delta.net_loss), "shield": delta.net_shield}
	board.queue_redraw()

func _attack_forecast_text(context: Dictionary) -> String:
	var attacker: Dictionary = context.attacker
	var target: Dictionary = context.target
	var prediction: Dictionary = context.prediction
	var breakdown: Dictionary = battle.damage_breakdown(attacker, target)
	var modifiers: Array[String] = []
	for key: String in ["advantage", "elevation", "charge", "armor", "terrain", "aura", "stance", "pierce", "close_penalty"]:
		if int(breakdown[key]) == 0: continue
		var labels: Dictionary = {"advantage": "克制 +", "elevation": "高地 +", "charge": "冲锋 +", "armor": "基础防御 ", "terrain": "地形防御 ", "aura": "光环防御 ", "stance": "枪阵防御 ", "pierce": "穿透 +", "close_penalty": "近战惩罚 −"}
		modifiers.append(str(labels[key]) + str(breakdown[key]))
	var lines: String = ""
	for index: int in range(modifiers.size()):
		lines += modifiers[index] + (" · " if index % 2 == 0 and index < modifiers.size() - 1 else "\n")
	if lines.is_empty(): lines = "无额外克制或地形修正。\n"
	if using_unit_skill and attacker.kind == "archer": lines += "精准射击 +1\n"
	if prediction.counter_damage > 0 and battle.ADVANTAGE.get(target.kind, "") == attacker.kind: lines += "反击克制 +2\n"
	if prediction.intercepted: lines = "%s援护%s，原目标不受伤。\n\n" % [target.name, context.selected_target.name] + lines
	if battle.Traps.count(battle, 1) > 0: lines += "敌方存在伏设，预估未计入隐藏陷阱。\n"
	var outcome: String = "目标存活并反击。"
	if prediction.target_loss >= target.hp:
		var definition: Dictionary = battle.definition(target.get("card", {}).get("card_id", ""))
		outcome = "目标预计阵亡并结算阵亡效果。" if definition.has("fall") else "目标被击破，不会反击。"
	elif battle.is_escort_unit(target.id): outcome = "护送单位不会反击。"
	elif battle.distance(attacker.pos, target.pos) > battle.attack_range(target): outcome = "目标射程不足，不会反击。"
	elif prediction.attacker_loss == 0: outcome = "反击未造成生命损失。"
	return "生命损失 %d  /  反击 %d\n\n目标生命  %d → %d\n我方生命  %d → %d\n\n%s\n已计入护盾：我方%d / 敌方%d\n%s\n点击目标确认攻击。" % [prediction.target_loss, prediction.attacker_loss, target.hp, target.hp - prediction.target_loss, attacker.hp, attacker.hp - prediction.attacker_loss, lines, attacker.shield, target.shield, outcome]

func _attack_hint(context: Dictionary) -> String:
	return ("敌方有伏设，预估未含隐藏陷阱。" if battle.Traps.count(battle, 1) > 0 else "") + ("援护拦截 · %s承伤。" % context.target.name if context.prediction.intercepted else "") + "攻击预览：敌方生命 %d → %d  /  我方生命 %d → %d  ·  浅金段为预计损失，点击目标确认。" % [context.target.hp, context.target.hp - context.prediction.target_loss, context.attacker.hp, context.attacker.hp - context.prediction.attacker_loss]

func _on_cell_hovered(cell: Vector2i) -> void:
	if is_queued_for_deletion() or not is_inside_tree(): return
	hovered_cell = cell
	_update_reach_legend()
	_update_attack_overlay()
	_update_info()
	var unit: Dictionary = battle.get_unit(selected_unit)
	var target: Dictionary = battle.unit_at(cell)
	if _show_forecast_hint(): return
	var orders: String = _orders_at(cell)
	if not orders.is_empty():
		_show_hint(orders, false)
	elif battle.inside(cell) and target.is_empty():
		var terrain_name: String = battle.TERRAIN[battle.ground(cell)].name
		var terrain_text: String = battle.TERRAIN[battle.ground(cell)].description
		for trap: Dictionary in battle.visible_traps(0):
			if trap.pos == cell: terrain_text += " 己方伏设「%s」：%s" % [battle.definition(trap.card_id).name, battle.definition(trap.card_id).text.replace("\n", "")]
		if not unit.is_empty():
			terrain_text += " 当前部队进入费用 %s。" % (str(battle.movement_cost(unit, cell)) if battle.passable(cell) else "不可通行")
		_show_hint("%s · %s：%s" % [battle.cell_name(cell), terrain_name, terrain_text], false)
	else:
		_show_hint(message, error_message)

func _orders_at(cell: Vector2i) -> String:
	var labels := PackedStringArray()
	for order: Dictionary in battle.pending_orders:
		if not battle.Orders.footprint(battle, order).has(cell): continue
		var card: Dictionary = battle.definition(order.card.card_id)
		labels.append("%s · %s · 第%d回合结算" % ["己方" if order.side == 0 else "敌方", card.name, order.due_turn])
	return " / ".join(labels)

func _update_info() -> void:
	_update_battle_peek()
	var effect: Dictionary = _effect_context()
	if not effect.is_empty():
		info_title.text = "效果预估 · " + str(effect.title)
		info_body.text = _with_falls(Effects.describe(effect, battle))
		return
	if using_hero:
		var chosen: Dictionary = battle.hero(0)
		info_title.text = chosen.skill
		info_body.text = "[color=#d0b579]英雄主动 · %d 费 · 冷却 %d[/color]\n\n%s\n\n[color=#70d3ba]点击高亮目标施放，右键取消。[/color]" % [chosen.cost, chosen.cooldown, chosen.skill_text]
		return
	var context: Dictionary = _attack_context()
	if not context.is_empty():
		info_title.text = "攻击预估 · " + str(context.target.name)
		info_body.text = _with_falls(_attack_forecast_text(context))
		return
	var uid: int = selected_card if selected_card != -1 else inspected_card
	var instance: Dictionary = battle.hand_card(0, uid)
	if not instance.is_empty():
		var card: Dictionary = battle.definition(instance.card_id)
		info_title.text = card.name
		info_body.text = "[color=#d0b579]%s  /  %d 法力[/color]\n\n%s\n\n" % [card.tag, card.cost, card.text]
		var risk := Effects.fatigue(battle, 0, card)
		if not risk.is_empty(): info_body.text += "[color=#ffac93]%s[/color]\n\n" % Effects.fatigue_text(risk)
		if card.has("combo"):
			info_body.text += "[color=#70d3ba]%s[/color]\n\n" % _combo_status(card)
		if card.has("escalation"):
			info_body.text += "[color=#70d3ba]%s[/color]\n\n" % _escalation_status(card)
		if card.type == "unit":
			var ready_tip: String = "达成卡面条件，便可在部署当回合先遣移动一次。" if card.get("entry", {}).get("vanguard", false) else "部队下个己方回合可行动。"
			info_body.text += "攻击 [b]%d[/b]     生命 [b]%d[/b]\n防御 %d       移动 %d\n射程 %d\n\n[color=#70d3ba]部署在友军上下左右的空地。%s[/color]" % [card.atk, card.hp, card.defense, card.move, card.range, ready_tip]
			if card.has("skill"): info_body.text += "\n\n主动 · %s（1费）\n%s" % [card.skill.name, card.skill.text]
		else:
			var target_tip: String = "施法目标须在友军3格内，法师可延伸至4格。淡蓝为覆盖，赤框为合法目标。"
			if Battle.is_global_card(card): target_tip = "这张牌不需要选择棋盘目标。"
			elif card.effect == "redeploy": target_tip = "选择相邻空格重新部署。最多同时拥有6支普通部队。"
			elif card.effect == "choice": target_tip = "在施法范围内选友军或敌军，执行该方对应的效果。"
			elif card.effect == "muster": target_tip = "选择邻接友军的空格。指向格子可查看征召名单和落点。"
			info_body.text += "[color=#8eaaa4]%s\n右键或 Esc 可取消。[/color]" % target_tip
		return
	var unit: Dictionary = battle.get_unit(selected_unit)
	if unit.is_empty(): unit = battle.unit_at(hovered_cell)
	if not unit.is_empty():
		info_title.text = unit.name
		if battle.is_escort_unit(unit.id):
			info_body.text = _escort_profile(unit)
			return
		var faction: String = "#70d3ba" if unit.side == 0 else "#f08b76"
		info_body.text = "[color=%s]%s / %s[/color]\n\n生命 [b]%d / %d[/b]   护盾 %d\n攻击 %d   基础防御 %d\n移动 %d   最终射程 %d\n\n%s\n\n[color=#d0b579]%s：地形防御 +%d[/color]\n光环防御 +%d\n[color=#8eaaa4]%s[/color]" % [faction, battle.side_name(unit.side), battle.cell_name(unit.pos), unit.hp, unit.max_hp, unit.shield, unit.atk, unit.defense, battle.movement_allowance(unit), battle.attack_range(unit), _unit_status(unit), battle.TERRAIN[battle.ground(unit.pos)].name, battle.terrain_defense(unit), battle.aura_defense(unit), battle.TERRAIN[battle.ground(unit.pos)].description]
		if not battle.unit_skill(unit).is_empty(): info_body.text += "\n\n主动 · %s（1费）\n%s" % [battle.unit_skill(unit).name, battle.unit_skill(unit).text]
		return
	var own_hero: Dictionary = battle.hero(0)
	info_title.text = own_hero.name
	info_body.text = "[color=#70d3ba]%s[/color]\n\n[color=#d0b579]被动 · %s[/color]\n%s\n\n[color=#d0b579]主动 · %s[/color]\n%s\n\n[color=#8eaaa4]步兵 → 枪兵 → 骑兵 → 步兵\n相邻友军就是部署支点。[/color]" % [own_hero.title, own_hero.passive, own_hero.passive_text, own_hero.skill, own_hero.skill_text]

func _position_battle_peek() -> void:
	if battle_peek == null: return
	board.council_view = expanded_battlefield and has_started
	var grid: Rect2 = board.grid_rect()
	var allowed: bool = expanded_battlefield and has_started and battle.winner == -1 and not _modal_open() and board.size.y >= 460.0
	for panel: BattlePeek in [battle_peek, battle_brief]:
		var left: bool = panel == battle_peek
		var gutter := grid.position.x - 36.0 if left else board.size.x - grid.end.x - 20.0
		var width := floorf(minf(410, gutter - clampf(gutter * 0.13, 18, 84)))
		panel.visible = allowed and width >= 200 and panel.fit_space(Vector2(width, board.size.y - 36))
		if panel.visible:
			var margin := (gutter - panel.size.x) * 0.5
			var x := margin if left else board.size.x - panel.size.x - margin
			panel.position = Vector2(x, (board.size.y - panel.size.y) / 2).floor()

func _combo_status(card: Dictionary) -> String:
	return "连携已就绪。" if battle.combo_ready(card, 0) else "连携需先从手牌用出另一张牌。"

func _escalation_status(card: Dictionary) -> String:
	return "法力上限强化已就绪。" if battle.escalation_ready(card, 0) else "法力上限达到 %d 时强化。" % int(card.escalation.threshold)

func _preview_payment(instance: Dictionary) -> void:
	var cost := -1
	var caption := ""
	var subject := ""
	if _player_can_act():
		if using_hero:
			cost = battle.hero(0).cost
			subject = battle.hero(0).skill
		elif using_unit_skill:
			var caster: Dictionary = battle.get_unit(selected_unit)
			if not caster.is_empty():
				var skill := battle.unit_skill(caster)
				cost = skill.get("cost", -1)
				subject = skill.get("name", "")
		elif not instance.is_empty():
			var card := battle.definition(instance.card_id)
			cost = card.cost
			subject = card.name
			if selected_card == -1: caption = "手牌预览"
			elif card.type == "unit": caption = "可部署 %d 格" % board.deploy.size()
		if cost > battle.players[0].mana: caption = "法力不足"
		elif cost >= 0 and caption.is_empty(): caption = "目标 %d 格" % board.spell_targets.size()
	%MapName.get_parent().preview_cost = cost
	%CompactHand.get_parent().show_payment(cost, subject, caption)

func _update_battle_peek() -> void:
	if battle_peek == null: return
	var uid: int = selected_card if selected_card != -1 else inspected_card
	var instance: Dictionary = battle.hand_card(0, uid)
	_preview_payment(instance)
	if not instance.is_empty():
		var card: Dictionary = battle.definition(instance.card_id)
		var body: String = card.text
		var metrics: Array = []
		var risk := Effects.fatigue(battle, 0, card)
		if not risk.is_empty(): body = Effects.fatigue_text(risk) + "\n" + body
		if card.has("combo"): body += "\n" + _combo_status(card)
		if card.has("escalation"): body += "\n" + _escalation_status(card)
		if card.type == "unit":
			var skill: Dictionary = battle.definition(card.kind).get("skill", {})
			if not skill.is_empty(): body += "\n\n主动 · %s（1费）\n%s" % [skill.name, skill.text]
			metrics = [["攻击", card.atk], ["生命", card.hp], ["防御", card.defense], ["移动", card.move], ["射程", card.range]]
		battle_peek.present(Art.get_texture(str(card.id)), card.name, "%d 法力 · %s" % [card.cost, card.tag], body, TEAL if card.type == "unit" else GOLD, CardControl.art_focus(card), metrics)
	elif using_hero:
		var leader: Dictionary = battle.hero(0)
		battle_peek.present(Art.get_texture(leader.portrait), leader.skill, "%d 法力 · 冷却%d" % [leader.cost, leader.cooldown], leader.skill_text, GOLD)
	else:
		var unit: Dictionary = battle.unit_at(hovered_cell)
		if unit.is_empty(): unit = battle.get_unit(selected_unit)
		if unit.is_empty(): unit = battle.commander(0)
		if not unit.is_empty():
			var asset_id: String = _portrait_for(unit)
			var metrics := [["生命", "%d/%d" % [unit.hp, unit.max_hp]], ["护盾", unit.shield],
				["攻击", unit.atk], ["射程", battle.attack_range(unit)]]
			var body := "防御 %d  ·  地形 +%d  ·  光环 +%d\n移动 %d  ·  施法 %d\n%s" % [unit.defense, battle.terrain_defense(unit), battle.aura_defense(unit), battle.movement_allowance(unit), battle.unit_cast_range(unit), _unit_status(unit)]
			if battle.is_escort_unit(unit.id):
				metrics = []
				body = _escort_profile(unit)
			elif unit.kind == "commander":
				var hero: Dictionary = battle.hero(unit.side)
				body += "\n\n%s  ·  %d 费\n%s\n%s  ·  %s" % [hero.skill, hero.cost, hero.skill_text, hero.passive, hero.passive_text]
			elif not battle.unit_skill(unit).is_empty(): body += "\n\n主动 · %s（1费）\n%s" % [battle.unit_skill(unit).name, battle.unit_skill(unit).text]
			var focus := _portrait_focus(asset_id)
			battle_peek.present(Art.get_texture(asset_id), unit.name, "%s · %s" % [battle.side_name(unit.side), battle.cell_name(unit.pos)], body, TEAL if unit.side == 0 else RED, focus, metrics)
	var context: Dictionary = _attack_context()
	if not context.is_empty():
		var defender: Dictionary = context.target
		var prediction: Dictionary = context.prediction
		var asset: String = _portrait_for(defender)
		battle_peek.present(Art.get_texture(asset), defender.name, "攻击预估 · " + ("可击杀" if prediction.target_loss >= defender.hp else "目标将存活"), _with_falls(_attack_forecast_text(context)), RED, _portrait_focus(asset))
	var effect: Dictionary = _effect_context()
	if not effect.is_empty():
		var target: Dictionary = battle.get_unit(effect.target_id)
		if effect.effect == "renewal":
			var portrait: String = _portrait_for(target) if effect.return_id.is_empty() else effect.return_id
			battle_peek.present(Art.get_texture(portrait), effect.title, "效果预估 · %d 费" % battle.hero(0).cost, _with_falls(Effects.describe(effect, battle, true)), TEAL, _portrait_focus(portrait))
		elif effect.has("cells") or target.is_empty():
			battle_peek.present(Art.get_texture(str(effect.get("art", effect.effect))), effect.title, "范围预估 · " + battle.cell_name(hovered_cell), _with_falls(Effects.describe(effect, battle, true)), RED if effect.amount > 0 else TEAL)
		else:
			var asset: String = _portrait_for(target)
			battle_peek.present(Art.get_texture(asset), effect.title, "效果预估 · " + str(target.name), _with_falls(Effects.describe(effect, battle, true)), TEAL if target.side == 0 else RED, _portrait_focus(asset))
	elif uid == -1 and not using_hero and context.is_empty():
		for order: Dictionary in battle.pending_orders:
			if order.pos != hovered_cell: continue
			var card: Dictionary = battle.definition(order.card.card_id)
			battle_peek.present(Art.get_texture(card.id), card.name, _orders_at(hovered_cell), card.text, TEAL if order.side == 0 else RED)
			break
	var enemy: Dictionary = battle.commander(1)
	if board.enemy_reach_visible and battle.winner == -1 and battle.inside(hovered_cell):
		_show_reach_detail(hovered_cell)
	elif not enemy.is_empty():
		var enemy_hero: Dictionary = battle.hero(1)
		var enemy_player: Dictionary = battle.players[1]
		var weather_text: String = battle.WEATHER[battle.weather].name + (" · 剩余%d回合" % battle.weather_remaining if battle.weather_remaining > 0 else "")
		var metrics := [["生命", "%d/%d" % [enemy.hp, enemy.max_hp]], ["护盾", enemy.shield],
			["法力", "%d/%d" % [enemy_player.mana, enemy_player.max_mana]], ["部队", "%d/%d" % [battle.army_count(1), Battle.UNIT_LIMIT]]]
		var skill_status := "就绪"
		if enemy_player.skill_cooldown > 0: skill_status = "冷却%d" % enemy_player.skill_cooldown
		elif enemy_player.mana < enemy_hero.cost: skill_status = "还差%d费" % (enemy_hero.cost - enemy_player.mana)
		var body := "手牌%d张  ·  牌库%d张\n%s  ·  %s\n\n%s  ·  %d费  ·  %s\n%s\n%s  ·  %s" % [enemy_player.hand.size(), enemy_player.deck.size(), weather_text, battle.WEATHER[battle.weather].description, enemy_hero.skill, enemy_hero.cost, skill_status, enemy_hero.skill_text, enemy_hero.passive, enemy_hero.passive_text]
		var opponent_label: String = "对手预组 · " + str(battle.deck(1).name) if training == null else "守军指挥官 · " + battle.cell_name(enemy.pos)
		battle_brief.present(Art.get_texture(battle.commander_art_id(1)), enemy.name, opponent_label, body, RED, Vector2(0.5, 0.24), metrics)
	_position_battle_peek()

func _show_reach_detail(cell: Vector2i) -> void:
	var terrain_name: String = battle.TERRAIN[battle.ground(cell)].name
	var tag := battle.cell_name(cell) + " · " + terrain_name
	var occupant := battle.unit_at(cell)
	if not occupant.is_empty() and occupant.side == 1:
		battle_brief.present(Art.get_texture(_portrait_for(occupant)), occupant.name, tag + " · 单队射程",
			"双齿内可原地攻击。单齿内需要先移动。\n\n指向其他地格，可查看全军有哪些部队够得到那里。", RED, _portrait_focus(_portrait_for(occupant)))
		return
	var entry: Dictionary = board.enemy_reach.get(cell,{})
	if entry.is_empty():
		var body := "按当前阵形，现有敌军的普通攻击够不到这里。" if battle.passable(cell) else "部队无法在这里驻扎。"
		battle_brief.present(Art.get_texture("terrain_" + battle.ground(cell)), "地格侦察", tag, body, TEAL)
		return
	var rows := PackedStringArray()
	var portrait := ""
	for group: String in ["direct","advance"]:
		for id: int in entry[group]:
			var actor := battle.get_unit(id)
			if portrait.is_empty(): portrait = _portrait_for(actor)
			rows.append("%s\n%s" % [actor.name, battle.cell_name(actor.pos) + (" 原地可攻" if group == "direct" else " → " + battle.cell_name(entry[group][id]) + " 后可攻")])
	var spacing := "\n" if rows.size() >= 4 else "\n\n"
	battle_brief.present(Art.get_texture(portrait), "敌军射程", tag, spacing.join(rows), RED, _portrait_focus(portrait))

func _portrait_focus(asset_id: String) -> Vector2:
	return Vector2(0.5, float(CardControl.FACE_HEIGHTS.get(asset_id, 0.24)))

func _portrait_for(unit: Dictionary) -> String:
	return battle.unit_art_id(unit)

func _escort_profile(unit: Dictionary) -> String:
	var defense: int = int(unit.defense) + battle.terrain_defense(unit) + battle.aura_defense(unit)
	return "生命 %d/%d · 护盾 %d\n移动 %d · 防御 %d\n\n%s\n\n战地急救 · 1 法力\n为自身 2 格内一名友军恢复 3 生命，随后结束行动。" % [unit.hp, unit.max_hp, unit.shield, battle.movement_allowance(unit), defense, _unit_status(unit)]

func _unit_status(unit: Dictionary) -> String:
	if battle.is_escort_unit(unit.id):
		return "担架队只能移动和急救。抵达出口即胜，倒下则本战失败。"
	if unit.get("guarding", false): return "援护中：保护上下左右相邻友军的普通攻击；定身时无法接应。" if int(unit.get("rooted_turns", 0)) == 0 else "援护受阻：定身中，无法接应。"
	if battle.can_vanguard_move(unit): return "先遣：部署当回合可走一次，攻击和技能下个回合开放。"
	if unit.summoning: return "新兵待命：下个己方回合恢复行动。"
	if int(unit.get("rooted_turns", 0)) > 0: return "已被定身：无法主动移动，仍可攻击或被换位。"
	if unit.side != battle.active_side: return "等待所属阵营的回合。"
	if unit.attacked: return "本回合已攻击，行动结束。"
	if unit.moved: return "已移动，仍可攻击射程内目标。"
	if unit.kind == "commander": return "固守阵地：不能主动移动，可攻击射程内目标。"
	return "可移动一次，并攻击一次。"

func _show_hint(value: String, is_error: bool) -> void:
	var save_failed: bool = campaign_active and campaign_session.unsaved
	hint.text = "战役尚未保存 · " + campaign_session.notice + "（回战前页重试）" if save_failed else value
	hint.tooltip_text = hint.text
	hint.add_theme_color_override("font_color", RED if is_error or save_failed else Color("a1c4b6"))

func _end_turn() -> void:
	using_unit_skill = false
	if not _player_can_act(): return
	if training != null:
		_commit({"type": "end_turn"})
		return
	selected_card = -1
	selected_unit = -1
	inspected_card = -1
	ai_running = true
	using_hero = false
	_apply_with_feedback({"type": "end_turn"})
	ai_running = battle.winner == -1
	message = "%s正在行动…" % battle.side_name(1) if ai_running else battle.log_lines.back()
	error_message = false
	_refresh()
	if ai_running: _run_ai(generation)

func _run_ai(token: int) -> void:
	await get_tree().create_timer(0.35).timeout
	var actions: int = 0
	while token == generation and battle.winner == -1 and battle.active_side == 1 and actions < 64:
		if _modal_open() or _opening_blocks_play():
			await get_tree().create_timer(0.1).timeout
			continue
		var action: Dictionary = EnemyAI.choose(battle)
		var hidden_placement: bool = action.type == "play" and battle.definition(battle.hand_card(1, int(action.card_uid)).card_id).type == "trap"
		var result: Dictionary = _apply_with_feedback(action)
		if not result.ok:
			push_error("AI action rejected: " + str(result.message))
			_apply_with_feedback({"type": "end_turn"})
			break
		if not hidden_placement and action.has("target") and battle.inside(action.target):
			board.last_cell = battle.last_movement_path.back() if not battle.last_movement_path.is_empty() else action.target
			board.flash(board.last_cell)
		actions += 1
		if battle.winner != -1 or battle.active_side != 1: break
		await get_tree().create_timer(maxf(board.action_duration, 0.45 if action.type == "move" else 0.32)).timeout
	if token != generation: return
	if battle.winner == -1 and battle.active_side == 1: _apply_with_feedback({"type": "end_turn"})
	ai_running = false
	message = "你的回合：法力已恢复，选择卡牌或部队开始行动。" if battle.winner == -1 else battle.log_lines.back()
	_refresh()

func _input(event: InputEvent) -> void:
	if muster_view != null and muster_view.visible: return
	if not event is InputEventKey or not event.pressed or event.echo: return
	if field_guide.visible:
		if event.keycode in [KEY_T, KEY_ESCAPE]:
			_close_guide()
			get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_T and not _modal_open() and not battle.objective.is_empty():
		_open_guide()
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_F10:
		_open_settings()
		get_viewport().set_input_as_handled()
		return
	if opening_reveal_active and not _modal_open() and event.keycode in [KEY_SPACE, KEY_ESCAPE]:
		_finish_opening_reveal()
		get_viewport().set_input_as_handled()
		return
	if council == null or _modal_open(): return
	if event.keycode == KEY_TAB:
		_toggle_battlefield()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_G:
		grid_button.button_pressed = not grid_button.button_pressed
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_V:
		reach_button.button_pressed = not reach_button.button_pressed
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_Q:
		_select_unit_skill()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_HOME:
		board.fit_map()
		get_viewport().set_input_as_handled()
	elif event.keycode in [KEY_PLUS, KEY_EQUAL, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]:
		board.zoom_at(board.size / 2, 1.0 / 1.18 if event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT] else 1.18)
		get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if _modal_open(): return
	if event.keycode == KEY_ESCAPE:
		if battle.winner == -1: _cancel()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_SPACE:
		_end_turn()
		get_viewport().set_input_as_handled()
	elif event.keycode >= KEY_1 and event.keycode <= KEY_8 and _player_can_act():
		var index: int = event.keycode - KEY_1
		if index < battle.players[0].hand.size(): _select_card(battle.players[0].hand[index].uid)
		get_viewport().set_input_as_handled()
