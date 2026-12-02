extends Control
## Own-hand presentation only. Receives sanitized cards, never a battle or RNG.
signal confirm_requested(uids: Array)
signal back_requested

const Art = preload("res://scripts/art_library.gd")
const Card = preload("res://scripts/card_view.gd")
const GOLD := Color("dec18a")
const PAPER := Color("f4ead4")
var card_buttons: Array[Button] = []
var selected_uids: Array[int] = []
var submitted := false
var interaction_enabled := true
var reduced_motion := false
var reading_size := 100
var cards: Array[Dictionary] = []
var confirm_button: Button
var back_button: Button
var clear_button: Button
var selection_label: Label
var status_label: Label
var title_label: Label
var context_label: Label
var timer_label: Label
var rule_label: Label
var detail_title: Label
var detail_body: RichTextLabel
var card_grid: GridContainer
var cards_area: Control
var card_scroll: ScrollContainer
var status_ribbons: Array[Label] = []
var confirmed := false
var notice := ""
var hovered_uid := -1
var entrance: Tween

class OpeningCard extends CardView:
	var reduced := false
	func _animate_hover() -> void:
		if not reduced:
			super._animate_hover()
			return
		if hover_tween != null: hover_tween.kill()
		_set_hover_blend(1.0 if hovered or has_focus() else 0.0)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	resized.connect(_resize_cards)
	resized.connect(queue_redraw)
	hide()

func _draw() -> void:
	var texture: Texture2D = Art.get_texture("campaign_armory")
	if texture != null: Art.draw_cover(self, texture, Rect2(Vector2.ZERO,size),Vector2(.5,.38))
	draw_rect(Rect2(Vector2.ZERO,size),Color("091a2bdc"))
	var w := size.x
	var h := size.y
	draw_polygon(PackedVector2Array([Vector2(0,h*.55),Vector2(w,h*.55),Vector2(w,h),Vector2(0,h)]),PackedColorArray([Color("091a2b00"),Color("091a2b00"),Color("091a2bff"),Color("091a2bff")]))
	draw_line(Vector2(32,24),Vector2(w-32,24),Color("c3aa7755"),1)
	draw_line(Vector2(32,h-24),Vector2(w-32,h-24),Color("c3aa7755"),1)

func _label(value: String, points: int, color: Color = PAPER) -> Label:
	var item := Label.new()
	item.text = value
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_font_size_override("font_size",points)
	item.add_theme_color_override("font_color",color)
	return item

func _style(fill: Color, border: Color, padding: int = 12) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color=fill; box.border_color=border
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.content_margin_left=padding; box.content_margin_right=padding
	box.content_margin_top=padding; box.content_margin_bottom=padding
	return box

func _build() -> void:
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left","right"]: margin.add_theme_constant_override("margin_"+side,40)
	for side: String in ["top","bottom"]: margin.add_theme_constant_override("margin_"+side,36)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation",14)
	margin.add_child(layout)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",20)
	layout.add_child(header)
	var heading := VBoxContainer.new()
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	heading.add_child(_label("出 征 准 备   /   OPENING HAND",12,GOLD))
	title_label=_label("起手筹划",34)
	heading.add_child(title_label)
	context_label=_label("",15,Color("c2d0d7"))
	context_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	heading.add_child(context_label)
	var right := VBoxContainer.new()
	right.alignment=BoxContainer.ALIGNMENT_CENTER
	header.add_child(right)
	back_button=Button.new()
	back_button.text="返回营地  Esc"
	back_button.custom_minimum_size=Vector2(170,44)
	back_button.pressed.connect(_back)
	right.add_child(back_button)
	timer_label=_label("开战后开始计时 · 90秒",13,GOLD)
	timer_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(timer_label)
	rule_label=_label("点选要换掉的牌，再确认开战。双方各有一次免费换牌机会。",18)
	rule_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(rule_label)
	var rule_detail := _label("先从牌堆补牌，再将换出的牌洗回；可能抽到同名牌。固定牌不可更换。",14,Color("aabfc9"))
	rule_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(rule_detail)
	cards_area=Control.new()
	cards_area.custom_minimum_size.y=210
	cards_area.size_flags_vertical=Control.SIZE_EXPAND_FILL
	cards_area.resized.connect(_resize_cards)
	layout.add_child(cards_area)
	card_scroll=ScrollContainer.new()
	card_scroll.follow_focus=true
	card_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	card_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	cards_area.add_child(card_scroll)
	card_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card_grid=GridContainer.new()
	card_grid.columns=5
	card_grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	card_grid.size_flags_vertical=Control.SIZE_EXPAND_FILL
	card_grid.add_theme_constant_override("h_separation",14)
	card_grid.add_theme_constant_override("v_separation",12)
	card_scroll.add_child(card_grid)
	var inspection := PanelContainer.new()
	inspection.add_theme_stylebox_override("panel",_style(Color("112c3bd9"),Color("a58f5d55"),14))
	layout.add_child(inspection)
	var inspection_box := VBoxContainer.new()
	inspection_box.add_theme_constant_override("separation",5)
	inspection.add_child(inspection_box)
	detail_title=_label("查看卡牌，决定你的第一道军令",18,GOLD)
	inspection_box.add_child(detail_title)
	detail_body=RichTextLabel.new()
	detail_body.bbcode_enabled=false
	detail_body.selection_enabled=true
	detail_body.custom_minimum_size.y=76
	detail_body.add_theme_color_override("default_color",PAPER)
	detail_body.add_theme_font_size_override("normal_font_size",16)
	inspection_box.add_child(detail_body)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",16)
	layout.add_child(actions)
	var count_box := VBoxContainer.new()
	count_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	actions.add_child(count_box)
	selection_label=_label("全部保留",23,GOLD)
	count_box.add_child(selection_label)
	status_label=_label("准备期间不消耗行动时间。",14,Color("afc3cd"))
	status_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	count_box.add_child(status_label)
	clear_button=Button.new()
	clear_button.text="撤销选择"
	clear_button.custom_minimum_size=Vector2(120,54)
	clear_button.pressed.connect(_clear)
	actions.add_child(clear_button)
	confirm_button=Button.new()
	confirm_button.custom_minimum_size=Vector2(255,60)
	confirm_button.add_theme_font_size_override("font_size",21)
	for state: String in ["normal","hover","pressed"]:
		confirm_button.add_theme_stylebox_override(state,_style(Color("d8bc83") if state=="normal" else Color("ecd3a3"),Color("f5deb0"),16))
	for state: String in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		confirm_button.add_theme_color_override(state,Color("142d40"))
	confirm_button.pressed.connect(_confirm)
	actions.add_child(confirm_button)
	layout.add_child(_label("Tab 切换焦点 · Enter / 空格选择 · 1–8 标记手牌 · F10 设置",13,Color("99aeba")))

func open(payload: Dictionary, restored_selection: Array = []) -> void:
	if entrance != null: entrance.kill()
	modulate.a=1.0
	confirmed=bool(payload.get("confirmed",false))
	submitted=false
	interaction_enabled=true
	notice=str(payload.get("notice",""))
	title_label.text=str(payload.get("title","起手筹划"))
	context_label.text=str(payload.get("context","先手 · 选择你的起手军令"))
	timer_label.text="开战后开始计时 · %d秒" % int(payload.get("seconds",90))
	rule_label.text="起手已经确定；确认后进入战场。换牌不会再次执行。" if confirmed else "点选要换掉的牌，再确认开战。双方各有一次免费换牌机会。"
	selected_uids.clear()
	cards.clear()
	for child: Node in card_grid.get_children():
		card_grid.remove_child(child)
		child.queue_free()
	card_buttons.clear(); status_ribbons.clear()
	var seen := {}
	for raw: Variant in payload.get("cards",[]):
		if not raw is Dictionary or not raw.get("definition") is Dictionary: continue
		var uid := int(raw.get("uid",-1))
		if uid < 0 or seen.has(uid) or raw.definition.is_empty(): continue
		seen[uid]=true
		cards.append({"uid":uid,"definition":raw.definition.duplicate(true),"exchangeable":bool(raw.get("exchangeable",false)),"lock_reason":str(raw.get("lock_reason","固定牌"))})
	for entry: Dictionary in cards:
		if not confirmed and entry.exchangeable and restored_selection.has(entry.uid) and not selected_uids.has(entry.uid): selected_uids.append(entry.uid)
		var column := VBoxContainer.new()
		column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		column.size_flags_vertical=Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation",5)
		card_grid.add_child(column)
		var card := OpeningCard.new()
		card.reduced=reduced_motion
		card.size_flags_vertical=Control.SIZE_EXPAND_FILL
		column.add_child(card)
		card.custom_minimum_size=Vector2(100,155)
		card.configure(entry.definition,entry.uid,99,selected_uids.has(entry.uid),false)
		card.hotkey_number=card_buttons.size()+1
		card.pressed.connect(_toggle.bind(entry.uid))
		card.mouse_entered.connect(_inspect.bind(entry.uid))
		card.focus_entered.connect(_inspect.bind(entry.uid))
		card_buttons.append(card)
		var ribbon := _label("",14,GOLD)
		ribbon.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		ribbon.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		column.add_child(ribbon)
		status_ribbons.append(ribbon)
	card_grid.columns=maxi(1,cards.size() if cards.size()<=6 else 4)
	_refresh()
	show()
	_resize_cards.call_deferred()
	if not cards.is_empty():
		_inspect(cards[0].uid)
		card_buttons[0].grab_focus.call_deferred()
	else:
		detail_title.text="没有可确认的起手牌"
		detail_body.text="返回营地后重新进入战斗。"
		back_button.grab_focus.call_deferred()
	if not reduced_motion:
		modulate.a=.0
		entrance=create_tween()
		entrance.tween_property(self,"modulate:a",1.0,.18)

func _resize_cards() -> void:
	if card_grid == null: return
	# A short unscaled canvas keeps full-height portraits in a focus-following strip.
	# Normal canvases retain the large five-card row or the campaign's two rows.
	var strip := cards.size()>5 and size.y<850
	if detail_body != null: detail_body.custom_minimum_size.y=56 if size.y<850 else roundi(76*reading_size/100.0)
	card_grid.columns=maxi(1,cards.size() if cards.size()<=6 or strip else 4)
	var rows := maxi(1,ceili(float(cards.size())/card_grid.columns))
	var scrollbar := 18.0 if strip else 0.0
	var height := maxf(155,(cards_area.size.y-scrollbar-12*(rows-1))/rows-28)
	for card: Button in card_buttons: card.custom_minimum_size=Vector2(180 if strip else 100,height)

func _toggle(uid: int) -> void:
	if submitted or confirmed or not interaction_enabled: return
	for entry: Dictionary in cards:
		if entry.uid != uid: continue
		if not entry.exchangeable:
			status_label.text=entry.lock_reason+"，将保留在起手中。"
			_inspect(uid)
			return
		if selected_uids.has(uid): selected_uids.erase(uid)
		else: selected_uids.append(uid)
		_refresh()
		return

func _clear() -> void:
	if submitted or confirmed or not interaction_enabled: return
	selected_uids.clear()
	_refresh()

func _inspect(uid: int) -> void:
	for entry: Dictionary in cards:
		if entry.uid != uid: continue
		hovered_uid=uid
		var definition: Dictionary=entry.definition
		detail_title.text="%s  ·  %d费  ·  %s" % [definition.name,definition.cost,"可更换" if entry.exchangeable else entry.lock_reason]
		detail_body.text=str(definition.get("text",""))
		if definition.get("type","")=="unit":
			var skill: Dictionary=Card.Catalog.find(str(definition.get("kind",""))).get("skill",{})
			if not skill.is_empty(): detail_body.text+="\n主动 · %s：%s" % [skill.name,skill.text]
		detail_body.scroll_to_line(0)
		return

func _refresh() -> void:
	var locked := submitted or not interaction_enabled
	for index: int in range(cards.size()):
		var entry: Dictionary=cards[index]
		var selected := selected_uids.has(entry.uid)
		card_buttons[index].chosen=selected
		card_buttons[index].disabled=locked
		card_buttons[index].queue_redraw()
		status_ribbons[index].text="更换此牌" if selected else ("保留" if entry.exchangeable else entry.lock_reason+" · 固定")
		status_ribbons[index].add_theme_color_override("font_color",Color("ffbb8b") if selected else Color("b4cbbf"))
	selection_label.text="全部保留" if selected_uids.is_empty() else "更换 %d 张 · 保留 %d 张" % [selected_uids.size(),cards.size()-selected_uids.size()]
	if confirmed: selection_label.text="起手已确定 · %d 张待出征" % cards.size()
	confirm_button.text="保留全部并开战" if selected_uids.is_empty() else "更换 %d 张并开战" % selected_uids.size()
	if confirmed: confirm_button.text="继续开战" if notice.is_empty() else "重试保存并开战"
	if submitted: confirm_button.text="正在确认…"
	confirm_button.disabled=locked or cards.is_empty()
	clear_button.disabled=locked or confirmed or selected_uids.is_empty()
	back_button.disabled=submitted or not interaction_enabled
	status_label.text=notice if not notice.is_empty() else "准备期间不消耗行动时间。"

func _confirm() -> void:
	if submitted or not interaction_enabled or cards.is_empty(): return
	submitted=true
	_refresh()
	# Signal order follows the original hand, independent of click order.
	var ordered: Array=[]
	for entry: Dictionary in cards:
		if selected_uids.has(entry.uid): ordered.append(entry.uid)
	confirm_requested.emit(ordered)

func _back() -> void:
	if not submitted and interaction_enabled: back_requested.emit()

func set_error(message: String) -> void:
	submitted=false
	notice=message
	_refresh()
	if visible and interaction_enabled: confirm_button.grab_focus()

func set_interaction_enabled(value: bool) -> void:
	interaction_enabled=value
	_refresh()

func set_reduced_motion(value: bool) -> void:
	reduced_motion=value
	if value and entrance != null: entrance.kill()
	if value: modulate.a=1.0
	for card: OpeningCard in card_buttons:
		card.reduced=value
		if value: card._animate_hover()

func set_reading_size(value: int) -> void:
	reading_size=clampi(value,80,150)
	if detail_body != null: detail_body.add_theme_font_size_override("normal_font_size",roundi(16*reading_size/100.0))
	_resize_cards()

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not interaction_enabled or submitted or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode==KEY_ESCAPE:
		_back()
		get_viewport().set_input_as_handled()
	elif event.keycode>=KEY_1 and event.keycode<=KEY_8:
		var index: int=event.keycode-KEY_1
		if index<cards.size():
			_toggle(cards[index].uid)
			card_buttons[index].grab_focus()
			get_viewport().set_input_as_handled()
