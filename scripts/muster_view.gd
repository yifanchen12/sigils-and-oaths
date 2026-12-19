extends Control
## The store settles a packet before this screen shows a single card.
signal closed
signal build_requested(owned: Dictionary)
signal cue_requested(cue: String)

const Art = preload("res://scripts/art_library.gd")
const Cards = preload("res://data/cards.tres")
const Search = preload("res://scripts/card_search.gd")
const Muster = preload("res://scripts/muster_store.gd")
const Lobby = preload("res://scripts/home_lobby.gd")
const Display = preload("res://assets/fonts/SourceHanSerifCN-SemiBold.otf")
const PAPER := Color("fff2db")
const GOLD := Color("f6d294")
const MIST := Color("cfdeea")
const SEA := Color("0b2037")
var store: RefCounted
var reduced_motion := false
var page := ""
var revision := -1
var selected_id := ""
var revealed := 0
var rows: Dictionary = {}
var reveal_cards: Array[Button] = []
var open_button: Button
var collection_button: Button
var skip_button: Button
var next_button: Button
var finish_button: Button
var exchange_button: Button
var back_button: Button
var build_button: Button
var craft_button: Button
var confirm_button: Button
var all_button: Button
var owned_button: Button
var missing_button: Button
var search_input: LineEdit
var status_label: Label
var _cancel: Button
var _heading: Label
var _wallet: Label
var _panes: Dictionary = {}
var _tally: Label
var _reveal_text: RichTextLabel
var _ribbons: Array[Label] = []
var _collection_text: RichTextLabel
var _selected_name: Label
var _portrait: TextureRect
var _filter := "all"
var _results: Label
var _grid: GridContainer
var _scroll: ScrollContainer
var _background: Texture2D
var _officer: Texture2D
var _pool_size := 0
var _desk_progress: ProgressBar
var _reveal_title: Label
var _seals: SealTrack
var _seal_hint: Label
var _reward: Label
var _collection_hint: Label

# Three wax impressions show progress towards the next selectable card.
class SealTrack extends Control:
	var count := 0

	func _ready() -> void:
		custom_minimum_size = Vector2(124,40)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i: int in range(3):
			var c := Vector2(19 + i*43, size.y*.5)
			var filled := i < count
			var ink := Color("ffda94") if filled else Color("758a9c")
			draw_circle(c,17,Color("702633" if filled else "071929"))
			draw_circle(c,14,Color("b84136" if filled else "16334b"))
			draw_arc(c,16,0,TAU,40,ink,1.4,true)
			draw_arc(c,12,0,TAU,36,Color(ink,.55),1,true)
			if filled:
				for j: int in range(4):
					var tip := Vector2.UP.rotated(j*PI*.5)
					var flank := tip.orthogonal()*3
					draw_colored_polygon(PackedVector2Array([c+flank,c+tip*10,c-flank]),ink)
			else:
				draw_circle(c,2,ink)

class Plate extends CardView:
	var quiet := false
	var sealed := false
	var compass: Control
	var flip: Tween

	func _ready() -> void:
		super._ready()
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for state: String in ["normal","hover","pressed","focus","disabled"]:
			add_theme_stylebox_override(state,StyleBoxEmpty.new())

	func _animate_hover() -> void:
		if quiet:
			if hover_tween != null: hover_tween.kill()
			_set_hover_blend(1.0 if hovered or has_focus() else 0.0)
		else:
			super._animate_hover()

	func _draw() -> void:
		if not sealed:
			super._draw()
			return
		var rim := Rect2(Vector2(1,3),size - Vector2(2,6))
		var gold := Color("ffe4a5") if has_focus() or is_hovered() else Color("c2995f")
		draw_rect(rim, Color("091828"))
		draw_rect(rim, gold, false, 2)
		draw_rect(rim.grow(-6), Color("143657"))
		draw_rect(rim.grow(-8), Color(gold,.65), false, 1)
		var c := size*.5
		var r := minf(size.x,size.y)*.35
		for sign_y: int in [-1,1]:
			var p := c+Vector2(0,sign_y*(c.y-15))
			draw_line(c,p,Color(gold,.62),1)
			for sign_x: int in [-1,1]:
				var edge := c+Vector2(sign_x*(c.x-13),sign_y*(c.y-15))
				draw_line(edge, c+Vector2(sign_x*r*.55,sign_y*r*.55),Color(gold,.34),1,true)
				draw_line(edge,edge-Vector2(0,sign_y*28),gold,2)
				draw_line(edge,edge-Vector2(sign_x*28,0),gold,2)
		draw_circle(c,r,Color("0a2037"))
		draw_arc(c,r,0,TAU,100,gold,1.4,true)
		draw_circle(c,r*.42,Color("993e39"))
		draw_arc(c,r*.42,0,TAU,56,gold,1.2,true)

	func reset_face() -> void:
		if flip != null: flip.kill()
		scale = Vector2.ONE
		card = {}
		tooltip_text = ""
		sealed = true
		compass.show()
		queue_redraw()

	func turn(definition: Dictionary, index: int, animate: bool) -> void:
		configure(definition,index,99,false,false)
		if animate:
			pivot_offset = size*.5
			flip = create_tween().set_trans(Tween.TRANS_QUAD)
			flip.tween_property(self,"scale:x",.03,.105).set_ease(Tween.EASE_IN)
			flip.tween_callback(show_face)
			flip.tween_property(self,"scale:x",1.0,.19).set_ease(Tween.EASE_OUT)
		else:
			show_face()

	func show_face() -> void:
		sealed = false
		compass.hide()
		queue_redraw()

func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_background = Art.get_texture("home-harbor-v071")
	if _background == null: _background = Art.get_texture("home-sanctuary-v069")
	_officer = Art.Redrawn.full_body("quartermaster")
	for card: Dictionary in Cards.cards:
		if not card.get("generated_only",false): _pool_size += 1
	var frame := VBoxContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 48
	frame.offset_right = -48
	frame.offset_top = 28
	frame.offset_bottom = -22
	frame.add_theme_constant_override("separation",16)
	var header := _row(frame)
	var crest := Lobby.Compass.new()
	crest.custom_minimum_size = Vector2(60,60)
	header.add_child(crest)
	_heading = _label(header,"军令招募",34,PAPER,true)
	_expand(_heading)
	_wallet = _label(header,"",22,GOLD)
	_wallet.add_theme_constant_override("outline_size",4)
	_wallet.add_theme_color_override("font_outline_color",Color("091a2ba8"))
	back_button = _button(header,"返回营地",close)
	for key: String in ["muster","reveal","collection"]:
		var pane := VBoxContainer.new()
		pane.add_theme_constant_override("separation",14)
		pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
		frame.add_child(pane)
		_panes[key] = pane
	_build_desk(_panes.muster)
	_build_receipt(_panes.reveal)
	_build_collection(_panes.collection)
	status_label = _label(frame,"",19,PAPER)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size.y = 25
	resized.connect(queue_redraw)

func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO,size)
	if _background: Art.draw_cover(self,_background,bounds)
	draw_rect(bounds,Color(SEA,.20 if page=="muster" else .84))
	if page=="muster":
		var w := clampf(size.x*.38,480,640)
		draw_rect(Rect2(0,0,w,size.y),Color(SEA,.90))
		draw_polygon(PackedVector2Array([Vector2(w,0),Vector2(w+size.x*.21,0),Vector2(w+size.x*.21,size.y),Vector2(w,size.y)]),PackedColorArray([Color(SEA,.9),Color(SEA,0),Color(SEA,0),Color(SEA,.9)]))
		if _officer != null:
			var dimensions := _officer.get_size()
			dimensions *= minf(size.y*.88/dimensions.y,size.x*.53/dimensions.x)
			var origin := Vector2(size.x*.733-dimensions.x*.5,size.y*.982-dimensions.y)
			draw_texture_rect(_officer,Rect2(origin+Vector2(9,8),dimensions),false,Color(SEA,.5))
			draw_texture_rect(_officer,Rect2(origin,dimensions),false)
	for strip: Array in [[0.,150.,.95,0.],[size.y-100,size.y,0.,.96]]:
		var a := Color(SEA,strip[2])
		var b := Color(SEA,strip[3])
		draw_polygon(PackedVector2Array([Vector2(0,strip[0]),Vector2(size.x,strip[0]),Vector2(size.x,strip[1]),Vector2(0,strip[1])]),PackedColorArray([a,a,b,b]))
	draw_line(Vector2(48,95),Vector2(size.x-48,95),Color(GOLD,.6),1)

func _expand(control: Control) -> void:
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _row(parent: Control) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation",14)
	parent.add_child(box)
	return box

func _label(parent: Control, value: String, points: int, tint: Color, serif := false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",tint)
	if serif: label.add_theme_font_override("font",Display)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _button(parent: Control, value: String, callback: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = value
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(callback)
	button.add_theme_font_size_override("font_size",21 if primary else 19)
	button.add_theme_font_override("font",Display)
	for state: String in ["normal","hover","pressed","disabled","focus"]:
		var style := StyleBoxFlat.new()
		var hot := state in ["hover","pressed"]
		style.bg_color = Color("b6493e" if hot else "933833") if primary else Color("265378" if hot else "102b45ed")
		if state == "disabled": style.bg_color = Color("223343")
		if state == "focus": style.draw_center = false
		style.border_color = Color("fff1b6") if state=="focus" else Color(GOLD,.98 if primary or hot else .5)
		style.set_border_width_all(2 if state=="focus" else 1)
		style.content_margin_left = 16
		style.content_margin_right = 16
		style.content_margin_top = 10
		style.content_margin_bottom = 10
		button.add_theme_stylebox_override(state,style)
		button.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",MIST if state=="disabled" else PAPER)
	parent.add_child(button)
	return button

func _body(parent: Control) -> RichTextLabel:
	var body := RichTextLabel.new()
	body.add_theme_color_override("default_color",MIST)
	body.add_theme_font_size_override("normal_font_size",19)
	body.add_theme_constant_override("line_separation",4)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.focus_mode = Control.FOCUS_ALL
	parent.add_child(body)
	return body

func _build_desk(pane: VBoxContainer) -> void:
	pane.alignment = BoxContainer.ALIGNMENT_CENTER
	var desk := VBoxContainer.new()
	desk.add_theme_constant_override("separation",12)
	desk.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	desk.custom_minimum_size.x = 464
	pane.add_child(desk)
	_label(desk,"旧  港   /   征  召  所          ◆          墨 筹 · 纳 维",17,GOLD)
	_label(desk,"远帆来信",52,PAPER,true)
	_tally = _label(desk,"",21,GOLD,true)
	_desk_progress = ProgressBar.new()
	_desk_progress.custom_minimum_size.y = 4
	_desk_progress.show_percentage = false
	_desk_progress.max_value = _pool_size
	for key: String in ["background","fill"]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = GOLD if key=="fill" else Color("496175")
		_desk_progress.add_theme_stylebox_override(key,bar)
	desk.add_child(_desk_progress)
	_label(desk,"每封含 5 张卡牌，另赠 1 枚印记",23,PAPER,true)
	var seals := _row(desk)
	_seals = SealTrack.new()
	seals.add_child(_seals)
	_seal_hint = _label(seals,"",20,GOLD,true)
	_label(desk,"集齐 3 枚印记，可在收藏里自选 1 张。\n同种卡从第 5 张起，每张再换 1 枚印记。",19,PAPER)
	_label(desk,"首张从未满四张的卡种中等概率抽取。\n其余四张从全部 %d 种中等概率独立抽取。\n若已全部集齐，五张均从全部卡种中抽取。" % _pool_size,18,MIST)
	_label(desk,"主线每章首通得 3 令  ·  自由对战每胜得 1 令",18,GOLD)
	open_button = _button(desk,"拆封",_open_pack,true)
	collection_button = _button(desk,"查看收藏    /    组牌",_show_collection)

func _build_receipt(pane: VBoxContainer) -> void:
	_reward = _label(pane,"",21,GOLD,true)
	_reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := _row(pane)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i: int in range(5):
		var col := VBoxContainer.new()
		_expand(col)
		row.add_child(col)
		var card := Plate.new()
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(card)
		card.custom_minimum_size = Vector2(112,170)
		card.compass = Lobby.Compass.new()
		card.add_child(card.compass)
		card.compass.set_anchors_preset(Control.PRESET_FULL_RECT)
		card.compass.anchor_left = .22
		card.compass.anchor_right = .78
		card.pressed.connect(_press_card.bind(i))
		card.focus_entered.connect(_inspect.bind(i))
		card.mouse_entered.connect(_inspect.bind(i))
		reveal_cards.append(card)
		var ribbon := _label(col,"",21,GOLD,true)
		ribbon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_ribbons.append(ribbon)
	var panel := _panel(pane)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = .32
	var reading := VBoxContainer.new()
	panel.add_child(reading)
	_reveal_title = _label(reading,"",21,GOLD,true)
	_reveal_text = _body(reading)
	_reveal_text.custom_minimum_size.y = 66
	var buttons := _row(pane)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	next_button = _button(buttons,"翻开下一张",_next,true)
	skip_button = _button(buttons,"全部翻开",_skip)
	finish_button = _button(buttons,"确认收下",_finish,true)
	exchange_button = _button(buttons,"收下并去自选",_finish.bind(true))
	for b: Button in [next_button,skip_button,finish_button,exchange_button]: b.custom_minimum_size.x = 210

func _panel(parent: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("081d32da")
	style.border_color = Color(GOLD,.53)
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	return panel

func _build_collection(pane: VBoxContainer) -> void:
	var top := _row(pane)
	_button(top,"返回招募",_desk)
	all_button = _button(top,"全部",_select_filter.bind("all"))
	owned_button = _button(top,"已获",_select_filter.bind("owned"))
	missing_button = _button(top,"未获",_select_filter.bind("missing"))
	for button: Button in [all_button,owned_button,missing_button]: button.toggle_mode = true
	search_input = LineEdit.new()
	search_input.add_theme_font_size_override("font_size",19)
	search_input.placeholder_text = "搜索卡名、效果或技能"
	search_input.clear_button_enabled = true
	search_input.text_changed.connect(_refresh_grid.unbind(1))
	_expand(search_input)
	top.add_child(search_input)
	_results = _label(top,"",19,GOLD)
	var split := _row(pane)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_expand(_scroll)
	split.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation",10)
	_grid.add_theme_constant_override("v_separation",10)
	_expand(_grid)
	_scroll.add_child(_grid)
	_scroll.resized.connect(_layout_grid)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 378
	side.add_theme_constant_override("separation",10)
	_panel(split).add_child(side)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_portrait.size_flags_stretch_ratio = 1.3
	side.add_child(_portrait)
	_selected_name = _label(side,"",24,GOLD,true)
	_selected_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_collection_text = _body(side)
	_collection_text.custom_minimum_size.y = 100
	_collection_hint = _label(side,"",20,GOLD,true)
	_collection_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	craft_button = _button(side,"兑换一张 · 3 枚印记",_ask)
	var confirmation := _row(side)
	confirm_button = _button(confirmation,"确认兑换",_craft,true)
	_cancel = _button(confirmation,"取消",_dismiss)
	for b: Button in [confirm_button,_cancel]: _expand(b)
	build_button = _button(side,"按收藏组牌",_build_deck,true)

func _layout_grid() -> void:
	_grid.columns = maxi(1,int((_scroll.size.x-12)/204.0))

func open(source: RefCounted, quiet: bool) -> void:
	store = source
	reduced_motion = quiet
	show()
	move_to_front()
	if store.state.pending.is_empty(): _desk()
	else: _receipt()

func close() -> void:
	if not visible: return
	hide()
	page = ""
	closed.emit()

func _switch(route: String) -> void:
	page = route
	revision = store.state.revision
	for key: String in _panes: _panes[key].visible = key == route
	_heading.text = {"muster":"军令招募","reveal":"军令揭晓","collection":"军令收藏"}[route]
	_wallet.text = "招募令  %d      印记  %d" % [store.state.tickets,store.state.seals]
	status_label.text = ""
	queue_redraw()

func _bound_focus(last: Control) -> void:
	# This view sits above the battle HUD. Tab must wrap inside it.
	back_button.focus_previous = back_button.get_path_to(last)
	last.focus_next = last.get_path_to(back_button)

func _capacity() -> int:
	var remaining := _pool_size * Muster.DECKS.COPY_LIMIT
	for amount: int in store.state.owned.values(): remaining -= amount
	return remaining

func _exchange_hint() -> String:
	var room := _capacity()
	if room == 0: return "所有卡牌均已集齐"
	var seals: int = store.state.seals
	if seals < Muster.CRAFT_COST: return "还差 %d 枚印记即可自选" % (Muster.CRAFT_COST-seals)
	return "可自选 %d 张" % mini(room,floori(float(seals)/Muster.CRAFT_COST))

func _desk() -> void:
	_switch("muster")
	_desk_progress.value = store.state.owned.size()
	_tally.text = "已收藏  %d  /  %d  种" % [store.state.owned.size(),_pool_size]
	open_button.disabled = store.state.tickets == 0
	_seals.count = mini(store.state.seals,Muster.CRAFT_COST)
	_seals.queue_redraw()
	_seal_hint.text = _exchange_hint()
	if store.state.seals == 0 and store.state.revision == 0:
		_seal_hint.text = "拆完首批三封，即可自选"
	open_button.text = "暂无招募令" if open_button.disabled else "拆开来信     ·     消耗 1 枚招募令"
	collection_button.text = "查看收藏    /    自选兑换" if store.state.seals >= Muster.CRAFT_COST and _capacity() > 0 else "查看收藏    /    组牌"
	status_label.text = "收藏组牌只用已获卡牌。自由组牌仍可使用全卡。"
	_bound_focus(collection_button)
	(collection_button if open_button.disabled else open_button).grab_focus()

func _open_pack() -> void:
	if page != "muster": return
	var result: Dictionary = store.open_pack(revision)
	if not result.ok:
		status_label.text = result.notice
		return
	cue_requested.emit("paperlights")
	_receipt()

func _receipt() -> void:
	_switch("reveal")
	revealed = 0
	for i: int in range(reveal_cards.size()):
		var button: Plate = reveal_cards[i]
		button.quiet = reduced_motion
		button.reset_face()
		_ribbons[i].add_theme_color_override("font_color",GOLD)
		_ribbons[i].text = "第 %d 张" % (i+1)
	_reveal_title.text = "五张卡牌已入藏"
	_reveal_text.text = "从左向右依次翻牌，或一次全部翻开。离开后可继续查看这一批。"
	_reveal_progress()
	next_button.grab_focus()

func _press_card(i: int) -> void:
	if i < revealed: _inspect(i)
	else: _next()

func _next() -> void:
	if page != "reveal" or revealed >= 5: return
	_flip(not reduced_motion)
	cue_requested.emit("draw")
	_reveal_progress()

func _skip() -> void:
	if page != "reveal" or revealed >= 5: return
	for i: int in range(revealed):
		var card: Plate = reveal_cards[i]
		if card.flip != null and card.flip.is_running(): card.flip.custom_step(1.0)
	while revealed < 5: _flip(false)
	cue_requested.emit("draw")
	_reveal_progress()

func _flip(animate: bool) -> void:
	var i := revealed
	var item: Dictionary = store.state.pending[i]
	var card: Plate = reveal_cards[i]
	card.turn(Cards.find(item.id),i,animate)
	_ribbons[i].text = "转印  +1 枚" if item.status == "转印" else "%s    %d / 4" % [item.status,item.amount]
	_ribbons[i].add_theme_color_override("font_color",Color("a6eacf") if item.status=="首获" else GOLD)
	revealed += 1
	_inspect(i)

func _inspect(i: int) -> void:
	if page != "reveal" or i >= revealed: return
	var card: Plate = reveal_cards[i]
	_reveal_title.text = "%s    ·    %d 费    /    %s" % [card.card.name,card.card.cost,card.card.tag]
	_reveal_text.text = card.tooltip_text.split("\n",true,2)[2]
	_reveal_text.scroll_to_line(0)

func _reveal_progress() -> void:
	var done := revealed == 5
	var overflow := 0
	for item: Dictionary in store.state.pending:
		if item.status == "转印": overflow += 1
	_reward.text = "拆封赠 1 枚印记"
	if done and overflow > 0: _reward.text += "    ＋    超额转印 %d 枚" % overflow
	_reward.text += "      ◆      " + _exchange_hint()
	finish_button.visible = done
	exchange_button.visible = done and store.state.seals >= Muster.CRAFT_COST and _capacity() > 0
	next_button.visible = not done
	skip_button.visible = not done
	finish_button.focus_next = NodePath()
	_bound_focus(exchange_button if exchange_button.visible else (finish_button if done else skip_button))
	if done: finish_button.grab_focus()
	status_label.text = "已翻开  %d / 5    ·    卡牌已入藏，离开后可继续查看。" % revealed

func _finish(exchange := false) -> void:
	if page != "reveal" or revealed != 5: return
	var result: Dictionary = store.finish_pack(revision)
	if not result.ok:
		status_label.text = result.notice
		return
	_desk()
	if exchange:
		_show_collection()
		if store.state.owned.size() < _pool_size:
			_select_filter("missing")
			missing_button.grab_focus()
		else:
			for id: String in rows:
				if int(store.state.owned.get(id,0)) < Muster.DECKS.COPY_LIMIT:
					_select(id)
					rows[id].grab_focus()
					break
	else:
		status_label.text = "五张卡牌已入藏。印记可在收藏中兑换指定卡牌。"

func _show_collection() -> void:
	if page != "muster": return
	_switch("collection")
	if rows.is_empty():
		for card: Dictionary in Cards.cards:
			if card.get("generated_only",false): continue
			var view := Plate.new()
			_grid.add_child(view)
			view.custom_minimum_size = Vector2(158,200)
			view.configure(card,-1,99,false,false)
			view.pressed.connect(_select.bind(card.id))
			rows[card.id] = view
	for card: Plate in rows.values(): card.quiet = reduced_motion
	search_input.clear()
	_select_filter("all")
	_layout_grid()
	_bound_focus(build_button)
	all_button.grab_focus()

func _select_filter(value: String) -> void:
	_filter = value
	all_button.set_pressed_no_signal(value=="all")
	missing_button.set_pressed_no_signal(value=="missing")
	owned_button.set_pressed_no_signal(value=="owned")
	_refresh_grid()

func _refresh_grid() -> void:
	var first := ""
	for id: String in rows:
		var card: Plate = rows[id]
		var count: int = store.state.owned.get(id,0)
		card.deck_copies = count
		card.visible = (_filter=="all" or (_filter=="owned" and count>0) or (_filter=="missing" and count==0)) and Search.matches(card.card,search_input.text)
		if card.visible and first.is_empty(): first = id
		card.self_modulate = Color.WHITE if count>0 else Color("bac4cf")
		card.queue_redraw()
	_results.text = "%d / %d 种" % [store.state.owned.size(),_pool_size]
	_scroll.scroll_vertical = 0
	_select(first)

func _select(id: String) -> void:
	if not selected_id.is_empty():
		rows[selected_id].chosen = false
		rows[selected_id].queue_redraw()
	selected_id = id
	_dismiss()
	if id.is_empty():
		_selected_name.text = "没有匹配的卡牌"
		_collection_text.text = "试试更短的关键词，或切换到全部。"
		_portrait.texture = null
		craft_button.disabled = true
		craft_button.text = "请先选择卡牌"
		return
	var view: Plate = rows[id]
	view.chosen = true
	view.queue_redraw()
	var owned: int = store.state.owned.get(id,0)
	_selected_name.text = "%s   %d / 4" % [view.card.name,owned]
	_collection_text.text = "%d 费   ·   %s" % [view.card.cost,view.tooltip_text.split("\n",true,1)[1]]
	_collection_text.scroll_to_line(0)
	_portrait.texture = Art.Redrawn.full_body(id) if view.card.type == "unit" else view.illustration
	if not _portrait.texture: _portrait.texture = view.illustration
	craft_button.disabled = owned>=Muster.DECKS.COPY_LIMIT or store.state.seals<Muster.CRAFT_COST
	craft_button.text = "已集齐四张" if owned>=Muster.DECKS.COPY_LIMIT else "兑换一张   ·   3 枚印记"

func _ask() -> void:
	if page!="collection" or selected_id.is_empty() or craft_button.disabled: return
	confirm_button.get_parent().show()
	craft_button.hide()
	_collection_hint.text = "消耗 3 枚印记    ·    余 %d 枚" % (store.state.seals-Muster.CRAFT_COST)
	status_label.text = "兑换一张「%s」？" % rows[selected_id].card.name
	confirm_button.grab_focus()

func _dismiss() -> void:
	confirm_button.get_parent().hide()
	craft_button.show()
	_collection_hint.text = "印记  %d   ·   %s" % [store.state.seals,_exchange_hint()]
	status_label.text = "每种最多收藏四张。自由组牌仍可使用全卡。"

func _craft() -> void:
	if page!="collection" or not confirm_button.is_visible_in_tree(): return
	var result: Dictionary = store.craft(selected_id,revision)
	if not result.ok:
		status_label.text = result.notice
		return
	var id := selected_id
	_switch("collection")
	_refresh_grid()
	if rows[id].visible:
		_select(id)
		rows[id].grab_focus()
	else:
		missing_button.grab_focus()
	status_label.text = "已兑换「%s」一张。" % rows[id].card.name
	cue_requested.emit("draw")

func _build_deck() -> void:
	if page != "collection": return
	var owned: Dictionary = store.state.owned.duplicate(true)
	close()
	build_requested.emit(owned)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if page=="collection" and confirm_button.is_visible_in_tree():
			_dismiss()
			craft_button.grab_focus()
		elif page=="collection": _desk()
		else: close()
	elif page=="collection" and event.keycode==KEY_F and event.ctrl_pressed:
		get_viewport().set_input_as_handled()
		search_input.grab_focus()
		search_input.select_all()
