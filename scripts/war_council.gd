class_name WarCouncil
extends Control

signal start_requested(map_id: String, hero_id: String, deck_id: String, opponent_id: String)
signal resume_requested
signal exit_requested
signal muster_requested
signal library_requested
signal deck_editor_requested
signal deck_slot_requested(index: int)
signal lore_requested
signal character_stories_requested
signal new_campaign_requested
signal continue_campaign_requested
signal chapter_replay_requested
signal training_requested
signal settings_requested

const BattleModel = preload("res://scripts/battle.gd")
const Art = preload("res://scripts/art_library.gd")
const Lobby = preload("res://scripts/home_lobby.gd")
const CardArt = preload("res://scripts/card_view.gd")
const GOLD := Color("d0b579")
const INK := Color("e6e8dd")
const MUTED := Color("a5b8af")
var selected_map: String = "greenwood"
var selected_hero: String = "warden"
var selected_deck: String = "balanced"
var selected_opponent: String = ""
var map_buttons: Array[Button] = []
var hero_buttons: Array[Button] = []
var start_button: Button
var resume_button: Button
var library_button: Button
var editor_button: Button
var lore_button: Button
var campaign_notice: Label
var replay_button: Button
var training_button: Button
var settings_button: Button
var deck_choice: OptionButton
var opponent_choice: OptionButton
var background: Texture2D
var map_options: Array[Dictionary] = []
var custom_definition: Dictionary = {}
var hero_showcase: Control
var hero_name: Label
var hero_title: Label
var hero_lore: Label
var shown_hero: String = ""
var hero_fade: Tween
var page_id := "home"
var home_page: Control
var skirmish_shell: Control
var home_showcase: Control
var home_hero_name: Label
var home_hero_title: Label
var home_hero_buttons: Array[Button] = []
var home_background: Texture2D
var reduced_motion := false
var skirmish_page: VBoxContainer
var home_tab: Button
var exit_button: Button
var skirmish_tab: Button
var campaign_button: Button
var new_campaign_button: Button
var campaign_heading: Label
var campaign_phase: Label
var campaign_detail: Label
var campaign_progress: ProgressBar
var campaign_art: TextureRect
var campaign_frame: PanelContainer
var campaign_scroll: ScrollContainer
var muster_button: Button
var drift: Control
var home_library_button: Button
var home_editor_button: Button
var character_stories_button: Button
var branch_notice: Label
var campaign_summary: Dictionary = {}

class HeroPortrait extends Control:
	var texture: Texture2D
	var face := Vector2.ZERO
	func _draw() -> void:
		if texture == null: return
		if face == Vector2.ZERO:
			Art.draw_cover(self, texture, Rect2(Vector2.ZERO, size), Vector2(0.5, 0.24))
			return
		var region := Vector2(texture.get_width()*.36,texture.get_width()*.36*size.y/maxf(size.x,1))
		var origin := face*texture.get_size()-region*.5
		origin.y=maxf(0,origin.y)
		draw_texture_rect_region(texture,Rect2(Vector2.ZERO,size),Rect2(origin,region))

class HeroShowcase extends Control:
	var texture: Texture2D
	func _draw() -> void:
		var center := Vector2(size.x * 0.5, size.y * 0.57)
		var radius: float = minf(size.x * 0.43, size.y * 0.39)
		for ring: float in ([] if has_meta("lobby") else [1.0, 0.91, 0.7]):
			draw_arc(center, radius * ring, 0, TAU, 96, Color(0.84, 0.76, 0.54, 0.35), 1, true)
		for ray: int in range(0 if has_meta("lobby") else 12):
			var direction := Vector2.from_angle(ray * TAU / 12)
			draw_line(center + direction * radius * 0.94, center + direction * radius * 1.05, Color("bdac7a"), 2)
		if texture != null:
			var target := Rect2(Vector2(0, 5), size - Vector2(0, 10))
			if has_meta("lobby"):
				# Anchor the face to the top of a portrait stage. The cape can continue below the viewport.
				var height := minf(size.y * 1.46, size.x * texture.get_height() / texture.get_width())
				var width := height * texture.get_width() / texture.get_height()
				draw_texture_rect(texture,Rect2((size.x-width)/2,0,width,height),false)
				return
			var ratio: float = minf(target.size.x / texture.get_width(), target.size.y / texture.get_height())
			var extent: Vector2 = texture.get_size() * ratio
			draw_texture_rect(texture, Rect2(target.position + (target.size - extent) / 2, extent), false)


class MapSwatch extends Control:
	const Field = preload("res://scripts/battlefield_art.gd")
	const Painted = preload("res://scripts/map_artwork.gd")
	var data: Dictionary
	var preview_battle: Battle
	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		preview_battle = BattleModel.new(1, str(data.id))
	func _draw() -> void:
		if data.is_empty() or preview_battle == null: return
		var extent: float = minf(size.x / preview_battle.width, size.y / preview_battle.height)
		var origin: Vector2 = (size - Vector2(preview_battle.width, preview_battle.height) * extent) / 2
		if not Painted.draw_map(self, preview_battle, Rect2(origin, Vector2(preview_battle.width, preview_battle.height) * extent)):
			for y: int in range(preview_battle.height):
				for x: int in range(preview_battle.width):
					var cell := Vector2i(x, y)
					var rect := Rect2(origin + Vector2(cell) * extent, Vector2.ONE * extent)
					Field.draw_ground(self, preview_battle, cell, rect, 0)
			for y: int in range(preview_battle.height):
				for x: int in range(preview_battle.width):
					var cell := Vector2i(x, y)
					var rect := Rect2(origin + Vector2(cell) * extent, Vector2.ONE * extent)
					Field.draw_prop(self, preview_battle.ground(cell), rect, str(data.theme), str(data.id))
		draw_rect(Rect2(origin, Vector2(preview_battle.width, preview_battle.height) * extent), Color("b5a174"), false, 1)
		for index: int in range(2):
			var cell: Vector2i = data.spawns[index]
			draw_circle(origin + (Vector2(cell) + Vector2.ONE * 0.5) * extent, extent * 0.23, Color("b9f2ef") if index == 0 else Color("ffb19c"))

func _ready() -> void:
	map_options = BattleModel.MAPS.available()
	background = Art.get_texture("menu")
	if ResourceLoader.exists("res://assets/art/home-harbor-v071.png"):
		home_background = load("res://assets/art/home-harbor-v071.png")
	elif ResourceLoader.exists("res://assets/art/home-camp-v067.png"):
		home_background = load("res://assets/art/home-camp-v067.png")
	else: home_background = background
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)
	visibility_changed.connect(_finish_portrait_transition)
	_build()
	_refresh_selection()

func _draw() -> void:
	if page_id == "home":
		if home_background != null: Art.draw_cover(self, home_background, Rect2(Vector2.ZERO, size), Vector2(.45,.5))
		return
	if background != null: Art.draw_cover(self, background, Rect2(Vector2.ZERO, size), Vector2(0.5, 0.5))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.09, 0.15, 0.28))
	# The left stage is reserved for the selected character; the right is an in-world briefing sheet.
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * 0.37, size.y)), Color(0.035, 0.10, 0.17, 0.81))
	draw_line(Vector2(size.x * 0.37, 0), Vector2(size.x * 0.37, size.y), Color("bca777"), 2)
	draw_line(Vector2(30, 24), Vector2(size.x - 30, 24), Color(GOLD, 0.6), 1)
	draw_line(Vector2(30, size.y - 24), Vector2(size.x - 30, size.y - 24), Color(GOLD, 0.6), 1)

func _build() -> void:
	skirmish_shell = Control.new()
	add_child(skirmish_shell)
	skirmish_shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var left := VBoxContainer.new()
	skirmish_shell.add_child(left)
	left.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	left.anchor_right = 0.37
	left.offset_left = 40
	left.offset_right = -30
	left.offset_top = 110
	left.offset_bottom = -42
	left.add_theme_constant_override("separation", 8)
	left.add_child(_label("选择指挥官", 26, INK))
	left.add_child(_label("每位指挥官拥有独特的技能与战法。", 14, Color("c0d3db"),true))
	hero_showcase = HeroShowcase.new()
	hero_showcase.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero_showcase.custom_minimum_size.y = 170
	left.add_child(hero_showcase)
	hero_title = _label("", 14, GOLD)
	hero_name = _label("", 28, INK)
	hero_lore = _label("", 14, Color("c2d3d8"), true)
	left.add_child(hero_title)
	left.add_child(hero_name)
	left.add_child(hero_lore)
	var heroes_row := HBoxContainer.new()
	heroes_row.add_theme_constant_override("separation", 10)
	left.add_child(heroes_row)
	for hero: Dictionary in BattleModel.HEROES.heroes:
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 68)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(_choose_hero.bind(String(hero.id)))
		button.tooltip_text = "%s · %s\n%s\n%s" % [hero.name, hero.title, hero.passive_text, hero.skill_text]
		heroes_row.add_child(button)
		hero_buttons.append(button)
		var inset: MarginContainer = _inset(button, 3)
		var portrait := HeroPortrait.new()
		portrait.texture = Art.get_texture(hero.portrait)
		portrait.clip_contents = true
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inset.add_child(portrait)
	var sheet := PanelContainer.new()
	skirmish_shell.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.anchor_left = 0.40
	sheet.offset_left = 0
	sheet.offset_right = -40
	sheet.offset_top = 110
	sheet.offset_bottom = -60
	var paper: StyleBoxFlat = _style(Color(0.055, 0.11, 0.18, 0.94), Color("bca777"))
	paper.content_margin_left = 24
	paper.content_margin_right = 24
	paper.content_margin_top = 24
	paper.content_margin_bottom = 24
	sheet.add_theme_stylebox_override("panel", paper)
	var pages := VBoxContainer.new()
	pages.add_theme_constant_override("separation", 16)
	sheet.add_child(pages)
	skirmish_page = VBoxContainer.new()
	skirmish_page.add_theme_constant_override("separation", 12)
	skirmish_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pages.add_child(skirmish_page)
	var layout := skirmish_page
	layout.add_child(_label("作 战 准 备", 28, INK))
	layout.add_child(_label("WAR COUNCIL     /     自由对战", 12, GOLD))
	layout.add_child(HSeparator.new())
	layout.add_child(_label("01   战场 · 12 × 10", 17, GOLD))
	var maps_row := GridContainer.new()
	maps_row.columns = 2
	maps_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	maps_row.add_theme_constant_override("h_separation", 12)
	maps_row.add_theme_constant_override("v_separation", 10)
	layout.add_child(maps_row)
	for map: Dictionary in map_options:
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 91)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.tooltip_text = map.description
		button.pressed.connect(_choose_map.bind(String(map.id)))
		maps_row.add_child(button)
		map_buttons.append(button)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 10)
		_inset(button, 10).add_child(row)
		var preview := MapSwatch.new()
		preview.data = map
		preview.custom_minimum_size = Vector2(128, 106)
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(preview)
		var copy := VBoxContainer.new()
		copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		copy.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(copy)
		copy.add_child(_label(map.name, 18, INK))
		copy.add_child(_label(map.subtitle, 12, Color("b0c4cf"), true))
	layout.add_child(_label("02   军势 · 30张套牌", 17, GOLD))
	var deck_row := HBoxContainer.new()
	deck_row.add_theme_constant_override("separation", 10)
	layout.add_child(deck_row)
	deck_choice = OptionButton.new()
	deck_choice.fit_to_longest_item = false
	deck_choice.custom_minimum_size = Vector2(160, 42)
	deck_choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for deck: Dictionary in BattleModel.DECKS.decks:
		deck_choice.add_item(deck.name)
		deck_choice.set_item_metadata(deck_choice.item_count - 1, deck.id)
	deck_choice.item_selected.connect(func(index: int) -> void:
		var key: String = deck_choice.get_item_metadata(index)
		if key.begins_with("slot_"):
			deck_slot_requested.emit(key.trim_prefix("slot_").to_int())
			return
		selected_deck = key
		deck_choice.tooltip_text = _deck_description())
	deck_row.add_child(deck_choice)
	library_button = Button.new()
	library_button.text = "牌库图鉴"
	library_button.pressed.connect(func() -> void: library_requested.emit())
	deck_row.add_child(library_button)
	editor_button = Button.new()
	editor_button.text = "编辑军势"
	editor_button.pressed.connect(func() -> void: deck_editor_requested.emit())
	deck_row.add_child(editor_button)
	var opponent_row := HBoxContainer.new()
	opponent_row.add_theme_constant_override("separation", 10)
	layout.add_child(opponent_row)
	opponent_row.add_child(_label("对手预组", 15, GOLD))
	opponent_choice = OptionButton.new()
	opponent_choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opponent_choice.custom_minimum_size.y = 34
	opponent_choice.add_item("自动匹配")
	opponent_choice.set_item_metadata(0, "")
	for deck: Dictionary in BattleModel.DECKS.decks:
		opponent_choice.add_item(deck.name)
		opponent_choice.set_item_metadata(opponent_choice.item_count - 1, deck.id)
	opponent_choice.item_selected.connect(func(index: int) -> void:
		selected_opponent = opponent_choice.get_item_metadata(index)
		_update_opponent_description())
	opponent_row.add_child(opponent_choice)
	start_button = Button.new()
	start_button.custom_minimum_size = Vector2(0, 64)
	start_button.text = "自 由 对 战     →"
	start_button.add_theme_font_size_override("font_size", 24)
	start_button.add_theme_stylebox_override("normal", _style(Color("365a71"), GOLD))
	start_button.pressed.connect(func() -> void: start_requested.emit(selected_map, selected_hero, selected_deck, selected_opponent))
	layout.add_child(start_button)
	_build_home()
	_build_header()
	show_page("home", false)

func _action(value: String, callback: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 44
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(callback)
	if primary: button.theme_type_variation = "PrimaryButton"
	return button

func _anchor(control: Control, parent: Control, rect: Rect2, margins: Vector4 = Vector4.ZERO) -> void:
	parent.add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.anchor_left=rect.position.x; control.anchor_top=rect.position.y
	control.anchor_right=rect.end.x; control.anchor_bottom=rect.end.y
	control.offset_left=margins.x; control.offset_top=margins.y
	control.offset_right=margins.z; control.offset_bottom=margins.w

func _display_font() -> Font:
	if ResourceLoader.exists("res://assets/fonts/SourceHanSerifCN-SemiBold.otf"):
		return load("res://assets/fonts/SourceHanSerifCN-SemiBold.otf")
	var font := SystemFont.new()
	font.font_names=PackedStringArray(["STZhongsong","华文中宋","SimSun","serif"])
	return font

func _quiet(button: Button) -> void:
	for state: String in ["normal","hover","pressed","focus","disabled"]:
		var fill := Color("0b213bd2") if state == "normal" else Color("235376e0")
		var border := Color("d9b98430") if state == "normal" else Color("e7c99c")
		if state == "disabled":
			fill=Color("30283299")
			border=Color("8b766855")
		var quiet_style := _style(fill,border)
		quiet_style.set_corner_radius_all(0)
		quiet_style.set_border_width_all(2 if state == "focus" else 1)
		quiet_style.content_margin_left=16; quiet_style.content_margin_right=16
		quiet_style.content_margin_top=8; quiet_style.content_margin_bottom=8
		button.add_theme_stylebox_override(state,quiet_style)
	button.add_theme_font_size_override("font_size",16)
	for state: String in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]: button.add_theme_color_override(state,Color("f6e6cc"))
	button.add_theme_color_override("font_disabled_color",Color("b9a99a"))

func _build_header() -> void:
	var header := HBoxContainer.new()
	_anchor(header,self,Rect2(0,0,1,0),Vector4(56,29,-56,118))
	header.add_theme_constant_override("separation",14)
	var mark := Lobby.Compass.new()
	mark.custom_minimum_size=Vector2(82,82)
	mark.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	mark.tint=Color("f6dda1")
	header.add_child(mark)
	var brand := VBoxContainer.new()
	brand.add_theme_constant_override("separation",0)
	brand.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(brand)
	var title := _label("纹章与誓约",51,Color("fff0d5"))
	title.add_theme_font_override("font",_display_font())
	title.add_theme_constant_override("outline_size",2)
	title.add_theme_color_override("font_outline_color",Color("372631"))
	brand.add_child(title)
	brand.add_child(_label("S I G I L S     &     O A T H S",14,Color("d5bd9f")))
	home_tab = _action("营地大厅",func() -> void: show_page("home"))
	training_button = _action("实战教程",training_requested.emit)
	settings_button = _action("设置 F10",settings_requested.emit)
	resume_button = _action("返回当前战斗",resume_requested.emit)
	exit_button = _action("退出游戏",exit_requested.emit)
	for button: Button in [home_tab,training_button,settings_button,resume_button,exit_button]:
		button.size_flags_horizontal=Control.SIZE_SHRINK_END
		button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		_quiet(button)
		header.add_child(button)
	resume_button.hide()

func _build_home() -> void:
	home_page=Control.new()
	_anchor(home_page,self,Rect2(0,0,1,1))
	home_page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var veil := Lobby.Veil.new()
	_anchor(veil,home_page,Rect2(0,0,1,1))
	home_showcase=HeroShowcase.new()
	home_showcase.set_meta("lobby",true)
	home_showcase.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_anchor(home_showcase,home_page,Rect2(.404,.126,.58,.874))
	drift=Lobby.Drift.new()
	_anchor(drift,home_page,Rect2(0,0,1,1))
	var shade_hero := Lobby.MantleShade.new()
	_anchor(shade_hero,home_page,Rect2(0,.715,1,.285))
	var signature := VBoxContainer.new()
	signature.add_theme_constant_override("separation",5)
	_anchor(signature,home_page,Rect2(.78,.779,.21,.19))
	home_hero_title=_label("",18,Color("ecd2a7"))
	home_hero_name=_label("",38,Color("fff1db"))
	home_hero_name.add_theme_font_override("font",_display_font())
	for label: Label in [home_hero_title,home_hero_name]:
		label.add_theme_constant_override("outline_size",3)
		label.add_theme_color_override("font_outline_color",Color("302331"))
		signature.add_child(label)
	var selectors := HBoxContainer.new()
	selectors.add_theme_constant_override("separation",10)
	signature.add_child(selectors)
	for hero: Dictionary in BattleModel.HEROES.heroes:
		var button := Button.new()
		button.custom_minimum_size=Vector2(65,58)
		button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		button.pressed.connect(_choose_hero.bind(String(hero.id)))
		button.tooltip_text="展示指挥官 · "+str(hero.name)+"\n自由对战将使用此指挥官；主线人物由剧情决定。"
		selectors.add_child(button)
		home_hero_buttons.append(button)
		var portrait := HeroPortrait.new()
		portrait.texture=Art.get_narrative_portrait(hero.id)
		portrait.face={"warden":Vector2(.43,.105),"pyromancer":Vector2(.57,.09),"grove":Vector2(.50,.141)}[hero.id]
		portrait.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		portrait.clip_contents=true
		portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_inset(button,3).add_child(portrait)
	var sheet := Lobby.ChapterFrame.new()
	campaign_frame=sheet
	_anchor(sheet,home_page,Rect2(.043,.16,.35,.312))
	var paper := _style(Color("0a2036d4"),Color.TRANSPARENT)
	paper.set_corner_radius_all(1)
	paper.set_border_width_all(0)
	paper.content_margin_left=14; paper.content_margin_right=14
	paper.content_margin_top=13; paper.content_margin_bottom=13
	sheet.add_theme_stylebox_override("panel",paper)
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation",9)
	sheet.add_child(card)
	var banner := Control.new()
	banner.custom_minimum_size.y=87
	banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.add_child(banner)
	campaign_art=TextureRect.new()
	campaign_art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	campaign_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	campaign_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	campaign_art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_anchor(campaign_art,banner,Rect2(0,0,1,1))
	var shade := Lobby.BannerShade.new()
	_anchor(shade,banner,Rect2(0,0,1,1))
	var banner_copy := VBoxContainer.new()
	banner_copy.add_theme_constant_override("separation",2)
	banner_copy.alignment=BoxContainer.ALIGNMENT_END
	banner_copy.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_anchor(banner_copy,banner,Rect2(0,0,1,1),Vector4(16,6,-16,-6))
	banner_copy.add_child(_label("主 线 战 役",15,Color("f3d6ab")))
	campaign_heading=_label("河门来信",29,Color("fff3df"),true)
	campaign_heading.add_theme_font_override("font",_display_font())
	banner_copy.add_child(campaign_heading)
	# The action row remains anchored while objectives and notices scroll.
	campaign_scroll=Lobby.CampaignScroll.new()
	campaign_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	campaign_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	campaign_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	campaign_scroll.focus_mode=Control.FOCUS_ALL
	campaign_scroll.follow_focus=true
	card.add_child(campaign_scroll)
	var reading := VBoxContainer.new()
	reading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	reading.size_flags_vertical=Control.SIZE_EXPAND_FILL
	reading.add_theme_constant_override("separation",7)
	campaign_scroll.add_child(reading)
	campaign_phase=_label("尚未开始 · 从第一章出发",18,Color("efce8f"),true)
	reading.add_child(campaign_phase)
	campaign_progress=ProgressBar.new()
	campaign_progress.show_percentage=false
	campaign_progress.max_value=18
	campaign_progress.custom_minimum_size.y=3
	campaign_progress.mouse_filter=Control.MOUSE_FILTER_IGNORE
	campaign_progress.add_theme_stylebox_override("background",_style(Color("3d5466"),Color.TRANSPARENT))
	campaign_progress.add_theme_stylebox_override("fill",_style(Color("f7cf8b"),Color.TRANSPARENT))
	reading.add_child(campaign_progress)
	campaign_detail=_label("",18,Color("eff5f5"),true)
	campaign_detail.custom_minimum_size.y=25
	reading.add_child(campaign_detail)
	campaign_notice=_label("",16,Color("b7cde0"),true)
	reading.add_child(campaign_notice)
	branch_notice=_label("",16,Color("ffd499"),true)
	reading.add_child(branch_notice)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",10)
	card.add_child(actions)
	campaign_button=_action("开始战役  →",_activate_campaign,true)
	campaign_button.custom_minimum_size.y=55
	campaign_button.add_theme_font_size_override("font_size",25)
	campaign_button.add_theme_font_override("font",_display_font())
	for state: String in ["normal","hover","pressed","focus","disabled"]:
		var fill := Color("963f35") if state in ["normal","focus"] else Color("bb5840")
		if state == "disabled": fill=Color("a49892")
		var box := _style(fill,Color("deb578") if state != "focus" else Color("fff1cc"))
		box.set_corner_radius_all(1)
		box.content_margin_left=20; box.content_margin_right=20
		box.content_margin_top=6; box.content_margin_bottom=6
		box.set_border_width_all(2 if state == "focus" else 1)
		campaign_button.add_theme_stylebox_override(state,box)
	for state: String in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]: campaign_button.add_theme_color_override(state,Color("fff1d8"))
	actions.add_child(campaign_button)
	new_campaign_button=_action("另开新战役",new_campaign_requested.emit)
	new_campaign_button.size_flags_horizontal=Control.SIZE_SHRINK_END
	new_campaign_button.custom_minimum_size.y=44
	new_campaign_button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	new_campaign_button.add_theme_font_size_override("font_size",16)
	for state: String in ["normal","hover","pressed","focus"]:
		var box := _style(Color("153349") if state == "normal" else Color("25496a"),Color("b69a79"))
		box.content_margin_left=12; box.content_margin_right=12
		box.content_margin_top=8; box.content_margin_bottom=8
		new_campaign_button.add_theme_stylebox_override(state,box)
	for state: String in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]: new_campaign_button.add_theme_color_override(state,Color("f4daba"))
	actions.add_child(new_campaign_button)
	var destinations := VBoxContainer.new()
	destinations.add_theme_constant_override("separation",0)
	_anchor(destinations,home_page,Rect2(.043,.487,.35,.367))
	skirmish_tab=_destination("swords","自由对战","自选战场与对手",func() -> void: show_page("skirmish"))
	muster_button=_destination("muster","军令招募","招募与收藏",muster_requested.emit)
	home_editor_button=_destination("banner","军势整备","自由组牌",deck_editor_requested.emit)
	home_library_button=_destination("cards","军团牌库","战术图鉴",library_requested.emit)
	character_stories_button=_destination("memory","人物记忆","同伴与往事",character_stories_requested.emit)
	for button: Button in [skirmish_tab,muster_button,home_editor_button,home_library_button,character_stories_button]:
		destinations.add_child(button)
	var secondary := HBoxContainer.new()
	secondary.add_theme_constant_override("separation",15)
	_anchor(secondary,home_page,Rect2(.043,.893,.35,0),Vector4(0,0,0,53))
	lore_button=_action("人物档案",lore_requested.emit)
	replay_button=_action("章节重走",chapter_replay_requested.emit)
	for button: Button in [lore_button,replay_button]:
		_quiet(button)
		button.custom_minimum_size.y=40
		secondary.add_child(button)
	set_campaign_summary({})

func _destination(icon: String, caption: String, subtitle: String, callback: Callable) -> Button:
	var button := Lobby.Destination.new()
	button.ornament=icon; button.caption=caption; button.subtitle=subtitle
	button.tooltip_text=caption+" · "+subtitle
	button.display_font=_display_font()
	button.pressed.connect(callback)
	return button

func set_muster_summary(value: String) -> void:
	muster_button.subtitle=value
	muster_button.tooltip_text="军令招募 · "+value
	muster_button.queue_redraw()

func _wire_home_focus() -> void:
	if home_tab == null or page_id != "home": return
	var candidates: Array = [campaign_button,new_campaign_button,skirmish_tab,muster_button,home_editor_button,home_library_button,character_stories_button]
	candidates.append_array(home_hero_buttons)
	candidates.append_array([lore_button,replay_button,home_tab,training_button,settings_button,resume_button,exit_button,campaign_scroll])
	var ordered: Array[Control] = []
	for control: Control in candidates:
		if not control.is_visible_in_tree(): continue
		if control is BaseButton and control.disabled: continue
		ordered.append(control)
	for index: int in range(ordered.size()):
		ordered[index].focus_next=ordered[index].get_path_to(ordered[(index+1)%ordered.size()])
		ordered[index].focus_previous=ordered[index].get_path_to(ordered[(index+ordered.size()-1)%ordered.size()])

func _finish_portrait_transition() -> void:
	if hero_fade != null: hero_fade.kill()
	if hero_showcase != null: hero_showcase.modulate.a=1.0
	if home_showcase != null: home_showcase.modulate.a=1.0

func set_reduced_motion(value: bool) -> void:
	reduced_motion=value
	if drift != null: drift.visible=not value
	if value and hero_fade != null:
		hero_fade.kill()
		hero_showcase.modulate.a=1.0
		if home_showcase != null: home_showcase.modulate.a=1.0

func _activate_campaign() -> void:
	if campaign_summary.get("available", false): continue_campaign_requested.emit()
	else: new_campaign_requested.emit()

func set_campaign_summary(summary: Dictionary) -> void:
	campaign_summary = summary.duplicate(true)
	if campaign_scroll != null: campaign_scroll.scroll_vertical=0
	if campaign_heading == null: return
	var available: bool = summary.get("available", false)
	var blocked: bool = summary.get("blocked", false)
	campaign_heading.text = summary.get("chapter", "河门来信")
	campaign_phase.text = summary.get("phase", "尚未开始 · 从第一章出发")
	campaign_detail.text = summary.get("detail", "用卡牌集结军势，在战场上决定同伴与两岸的命运。")
	campaign_progress.value = summary.get("completed", 0)
	campaign_art.texture = Art.get_texture(str(summary.get("background", "menu")))
	if campaign_art.texture == null: campaign_art.texture = Art.get_texture("menu")
	campaign_button.text = "回看结局  →" if available and summary.get("at_ending", false) else ("继续主线  →" if available else "开始战役  →")
	campaign_button.disabled = blocked
	new_campaign_button.visible = available or blocked
	campaign_notice.text = summary.get("notice", "")
	branch_notice.text = summary.get("branch", "")
	branch_notice.visible = not branch_notice.text.is_empty()
	replay_button.disabled = not available or int(summary.get("completed", 0)) == 0
	call_deferred("_wire_home_focus")

func show_page(value: String, focus: bool = true) -> void:
	_finish_portrait_transition()
	page_id = "skirmish" if value == "skirmish" else "home"
	home_page.visible = page_id == "home"
	home_tab.visible = page_id != "home"
	exit_button.visible = page_id == "home"
	skirmish_page.visible = page_id == "skirmish"
	skirmish_shell.visible = page_id == "skirmish"
	queue_redraw()
	var tab_style := _style(Color("0b213bd2"),Color("b99874"))
	tab_style.content_margin_left=16; tab_style.content_margin_right=16
	tab_style.content_margin_top=8; tab_style.content_margin_bottom=8
	home_tab.add_theme_stylebox_override("normal",tab_style)
	call_deferred("_wire_home_focus")
	if focus:
		if page_id == "skirmish": start_button.grab_focus()
		elif campaign_button.disabled: new_campaign_button.grab_focus()
		else: campaign_button.grab_focus()

func open(map_id: String, hero_id: String, can_resume: bool, deck_id: String = "balanced", opponent_id: String = "") -> void:
	selected_map = map_id
	selected_hero = hero_id
	selected_deck = "balanced" if deck_id == "custom" and custom_definition.is_empty() else deck_id
	for index: int in range(deck_choice.item_count):
		if deck_choice.get_item_metadata(index) == selected_deck: deck_choice.select(index)
	selected_opponent = opponent_id
	for index: int in range(opponent_choice.item_count):
		if opponent_choice.get_item_metadata(index) == opponent_id: opponent_choice.select(index)
	_update_opponent_description()
	deck_choice.tooltip_text = _deck_description()
	resume_button.visible = can_resume
	_refresh_selection()
	show()
	show_page(page_id)

func _deck_description() -> String:
	var description: String = custom_definition.description if selected_deck == "custom" and not custom_definition.is_empty() else BattleModel.DECKS.find(selected_deck).description
	return preload("res://scripts/card_names.gd").display_text(description)

func _update_opponent_description() -> void:
	opponent_choice.tooltip_text = "使用与玩家相同的预组。玩家使用自定义军势时，对手使用均衡军势。" if selected_opponent.is_empty() else preload("res://scripts/card_names.gd").display_text(BattleModel.DECKS.find(selected_opponent).description)

func set_custom_decks(definition: Dictionary, slots: Array) -> void:
	custom_definition = definition.duplicate(true)
	var preset_count: int = BattleModel.DECKS.decks.size()
	while deck_choice.item_count > preset_count:
		deck_choice.remove_item(deck_choice.item_count - 1)
	selected_deck = "custom" if not definition.is_empty() else "balanced"
	for deck: Dictionary in slots:
		if deck.is_empty(): continue
		var index := deck_choice.item_count
		deck_choice.add_item("%02d  ·  %s" % [deck.slot + 1, deck.name])
		deck_choice.set_item_metadata(index, "custom" if definition.slot == deck.slot else "slot_%d" % deck.slot)
	for index: int in range(deck_choice.item_count):
		if deck_choice.get_item_metadata(index) == selected_deck: deck_choice.select(index)
	deck_choice.tooltip_text = _deck_description()

func _choose_map(map_id: String) -> void:
	selected_map = map_id
	_refresh_selection()

func _choose_hero(hero_id: String) -> void:
	selected_hero = hero_id
	_refresh_selection()

func _refresh_selection() -> void:
	if hero_showcase != null:
		for hero: Dictionary in BattleModel.HEROES.heroes:
			if hero.id != selected_hero: continue
			if is_visible_in_tree() and not reduced_motion and not shown_hero.is_empty() and shown_hero != selected_hero:
				if hero_fade != null: hero_fade.kill()
				hero_showcase.modulate.a = 0.0
				home_showcase.modulate.a = 0.0
				hero_fade = create_tween().set_parallel(true)
				hero_fade.tween_property(hero_showcase, "modulate:a", 1.0, 0.18)
				hero_fade.tween_property(home_showcase, "modulate:a", 1.0, 0.18)
			shown_hero = selected_hero
			hero_showcase.texture = Art.get_narrative_portrait(str(hero.id))
			hero_showcase.queue_redraw()
			home_showcase.texture=hero_showcase.texture
			home_showcase.queue_redraw()
			home_hero_name.text=hero.name
			home_hero_title.text=hero.title
			hero_name.text = hero.name
			hero_title.text = hero.title + "  /  COMMANDER"
			hero_lore.text = "%s · %d法力\n%s" % [hero.skill, hero.cost, hero.passive_text]
	for index: int in range(map_buttons.size()):
		var selected: bool = map_options[index].id == selected_map
		map_buttons[index].add_theme_stylebox_override("normal", _style(Color("263e39") if selected else Color("13242d"), GOLD if selected else Color("425454")))
	for index: int in range(home_hero_buttons.size()):
		var selected: bool = BattleModel.HEROES.heroes[index].id == selected_hero
		home_hero_buttons[index].add_theme_stylebox_override("normal",_style(Color("a85a33") if selected else Color("132c44"),Color("efd3a6") if selected else Color("a38266")))
	for index: int in range(hero_buttons.size()):
		var selected: bool = BattleModel.HEROES.heroes[index].id == selected_hero
		hero_buttons[index].add_theme_stylebox_override("normal", _style(Color("263e39") if selected else Color("13242d"), GOLD if selected else Color("425454")))

func _label(value: String, font_size: int, color: Color, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap: label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _inset(parent: Control, padding: int) -> MarginContainer:
	var margin := MarginContainer.new()
	parent.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + side, padding)
	return margin

func _style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	return style

func _map_summary(map_id: String) -> String:
	match map_id:
		"greenwood": return "林地掩护，侧翼军道，争夺高地射界。"
		"rivergate": return "双桥控制河谷，桥头就是前线部署支点。"
		"ridgepass": return "山带分割阵线，封锁隘口或从侧翼增援。"
		"citadel": return "工事保护推进，开阔侧翼适合骑兵突击。"
		"harbor": return "港区运河分隔两岸，横桥与近岸堡垒相互掩护。"
		_: return "军道穿过遗迹，在废墟高台争夺主动。"

func _emblem_texture(color: Color) -> Texture2D:
	var image := Image.create(96, 140, false, Image.FORMAT_RGBA8)
	image.fill(Color("142a30"))
	for y: int in range(20, 120):
		for x: int in range(15, 81):
			var dx: float = (x - 48) / 33.0
			var dy: float = (y - 70) / 50.0
			if dx * dx + dy * dy < 1: image.set_pixel(x, y, Color(color, 0.22))
	return ImageTexture.create_from_image(image)

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if page_id == "skirmish": show_page("home")
		elif resume_button.visible: resume_requested.emit()
		else: return
		get_viewport().set_input_as_handled()
