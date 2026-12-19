extends VBoxContainer
## Six visual bookmarks. The editor owns draft changes, confirmation and persistence.
signal requested(action: String, index: int)

const Art = preload("res://scripts/art_library.gd")
const Card = preload("res://scripts/card_view.gd")
const Catalog = preload("res://data/cards.tres")
const Display = preload("res://assets/fonts/SourceHanSerifCN-SemiBold.otf")
const Compass = preload("res://scripts/home_lobby.gd").Compass
const GOLD := Color("f4cf89")
const PAPER := Color("fff2d8")
const MIST := Color("c7d8e4")
const DAWN := Color("ffb29e")

var buttons: Array[Button] = []
var edit_button: Button
var equip_button: Button
var copy_button: Button
var delete_button: Button
var back_button: Button
var selected_index := 0
var _first_empty := -1
var _info: Label
var _summary: Label

class Cover extends Button:
	const SCENES := {
		"sword":"scene_harbor_open", "spear":"scene_council_terrace",
		"cavalry":"scene_waterpass", "archer":"scene_northbank_mill_morning",
		"mage":"scene_foundry", "healer":"scene_redroof",
	}
	const ARCHIVES := ["chapter_replay_archive","scene_harbor_locked","scene_tower_valve",
		"scene_oldfurnace","campaign_armory","requisition_desk"]
	var index := 0
	var caption := ""
	var active := false
	var selected := false
	var shortfall := 0
	var explanation := ""
	var missing_sample := ""
	var stats := ""
	var composition := ""
	var scene: Texture2D
	var portrait: Texture2D
	var focus := Vector2.ZERO

	func _ready() -> void:
		custom_minimum_size = Vector2(180,112)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		clip_contents = true
		for state: String in ["normal","hover","pressed","disabled","focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for event: Signal in [mouse_entered,mouse_exited,focus_entered,focus_exited,resized]:
			event.connect(queue_redraw)

	func configure(deck: Dictionary, deployed: bool, restricted: bool, ownership: Dictionary) -> void:
		active = deployed
		shortfall = 0
		caption = str(deck.get("name",""))
		portrait = null
		scene = null
		explanation = ""
		if deck.is_empty():
			active = false
			scene = Art.get_texture(ARCHIVES[index])
			tooltip_text = "第 %d 册 · 空位。选中后点「新建」编写套牌。" % (index+1)
			accessibility_name = tooltip_text
			queue_redraw()
			return
		var kinds := {"unit":0,"spell":0,"trap":0,"environment":0}
		var total := 0
		var cost := 0
		var missing := PackedStringArray()
		var candidates: Array[Dictionary] = []
		var best := 0
		for id: String in deck.cards:
			var card: Dictionary = Catalog.find(id)
			var count := int(deck.cards[id])
			if count <= 0 or card.is_empty(): continue
			total += count
			cost += int(card.cost)*count
			kinds[card.type] = int(kinds.get(card.type,0)) + count
			# Prefer a recurring specialist over the same base troop across themed lists.
			var score := count + (2 if card.has("set_id") and count>=2 else 0)
			if card.type=="unit" and score >= best:
				if score > best: candidates.clear()
				candidates.append(card)
				best = score
			if restricted and count > int(ownership.get(id,0)):
				var need := count-int(ownership.get(id,0))
				shortfall += need
				missing.append("%s ×%d" % [card.name,need])
		if not candidates.is_empty():
			# Ties rotate across slots, so related lists keep distinct covers.
			var featured: Dictionary = candidates[index%candidates.size()]
			scene = Art.get_texture(SCENES.get(featured.kind,"scene_harbor_open"))
			portrait = Art.get_texture(featured.id)
			focus = Card.art_focus(featured)
		var tactic := "法术 %d" % kinds.spell
		if kinds.trap >= 4 and kinds.trap >= kinds.environment: tactic = "陷阱 %d" % kinds.trap
		elif kinds.environment >= 4: tactic = "环境 %d" % kinds.environment
		stats = "均费 %.1f    部队 %d    %s" % [float(cost)/maxi(1,total),kinds.unit,tactic]
		composition = "部队 %d    法术 %d    陷阱 %d    环境 %d" % [kinds.unit,kinds.spell,kinds.trap,kinds.environment]
		missing_sample = "、".join(missing.slice(0,2))
		if missing.size()>2: missing_sample += " 等 %d 种" % missing.size()
		explanation = ""
		for i: int in range(missing.size()):
			if i>0: explanation += "\n" if i%3==0 else "、"
			explanation += missing[i]
		tooltip_text = "%02d  %s%s\n%s" % [index+1,caption," · 已出战" if active else "",composition]
		if shortfall > 0: tooltip_text += "\n收藏还缺 %d 张\n%s" % [shortfall,explanation]
		accessibility_name = tooltip_text
		queue_redraw()

	func _title(value: String, at: Vector2, points: int, width: float, color: Color) -> void:
		while points > 15 and Display.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x > width:
			points -= 1
		draw_string(Display,at,value,HORIZONTAL_ALIGNMENT_LEFT,width,points,color)

	func _draw() -> void:
		if size.x < 100 or size.y < 90: return
		var hot := has_focus() or is_hovered()
		var ink := Color("0b1d31")
		var rim := GOLD if active or selected else (Color("bcdcec") if hot else Color("688398"))
		var rect := Rect2(Vector2.ONE*3,size-Vector2.ONE*6)
		var border := Color("ffd98e") if selected else Color("9fdcef")
		draw_rect(rect,ink)
		if scene != null: Art.draw_cover(self,scene,rect,Vector2(.43,.48))
		if caption.is_empty():
			draw_rect(rect,Color(ink,.72 if hot or selected else .86))
			_draw_blank(rect,rim)
		else:
			draw_rect(rect,Color(ink,.26))
			var band := clampf(size.y*.32,57,76)
			var cover := Rect2(rect.position,Vector2(rect.size.x,rect.size.y-band+10))
			if portrait != null:
				var picture := cover
				picture.position.x += cover.size.x*.20
				picture.size.x *= .80
				Art.draw_cover(self,portrait,picture,focus)
			# Darken only the binding and caption, leaving the portrait unobscured.
			var left := Color(ink,.82)
			var clear := Color(ink,0)
			var end := Vector2(rect.size.x*.53,rect.end.y)
			draw_polygon(PackedVector2Array([rect.position,Vector2(end.x,3),end,Vector2(3,end.y)]),PackedColorArray([left,clear,clear,left]))
			var cut := rect.end.y-band
			draw_polygon(PackedVector2Array([Vector2(3,cut-24),Vector2(rect.end.x,cut-24),Vector2(rect.end.x,cut+10),Vector2(3,cut+10)]),PackedColorArray([clear,clear,ink,ink]))
			draw_rect(Rect2(3,cut+10,rect.size.x,band-10),ink)
			if shortfall>0:
				draw_rect(cover,Color("11192652"))
				_tag("缺 %d 张" % shortfall, 48,Color("873835"),PAPER)
			_title(caption,Vector2(20,cut+band*.44),clampi(roundi(size.x*.077),19,27),size.x-34,PAPER)
			draw_string(get_theme_default_font(),Vector2(20,rect.end.y-10),stats,HORIZONTAL_ALIGNMENT_LEFT,size.x-32,clampi(roundi(size.x*.05),14,17),MIST)
		_tag("%02d%s" % [index+1,"  已出战" if active else ""],13,GOLD if active else Color("102841f5"),ink if active else PAPER)
		draw_rect(rect,rim,false,1.5)
		if selected or hot:
			draw_rect(rect.grow(2),border,false,2)
			for p: Vector2 in [rect.position,Vector2(rect.end.x,3),Vector2(3,rect.end.y),rect.end]:
				var direction := (rect.get_center()-p).sign()
				draw_line(p,p+Vector2(direction.x*22,0),border,3)
				draw_line(p,p+Vector2(0,direction.y*22),border,3)

	func _draw_blank(rect: Rect2, rim: Color) -> void:
		var center := rect.get_center() - Vector2(0,13)
		var radius := clampf(rect.size.y*.15,17,30)
		var line := Color(rim,.54)
		draw_rect(rect.grow(-7),Color(rim,.35),false,1)
		draw_arc(center,radius,0,TAU,48,line,1.2,true)
		for i: int in range(4):
			var d := Vector2.RIGHT.rotated(i*PI*.5)
			draw_line(center,center+d*radius*.54,rim,2,true)
			draw_line(center+d*(radius+2),center+d*(radius+7),line,1.5,true)
		var points := 17 if size.y < 185 else 20
		draw_string(Display,Vector2(0,center.y+radius+29),"新建套牌",HORIZONTAL_ALIGNMENT_CENTER,size.x,points,MIST if not selected else PAPER)

	func _tag(value: String, y: float, fill: Color, ink: Color) -> void:
		var font := get_theme_default_font()
		var right := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x + 24
		draw_colored_polygon(PackedVector2Array([Vector2(3,y),Vector2(right+8,y),Vector2(right,y+14),Vector2(right+8,y+28),Vector2(3,y+28)]),fill)
		draw_string(font,Vector2(13,y+20),value,HORIZONTAL_ALIGNMENT_LEFT,-1,15,ink)

func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",10)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",12)
	add_child(header)
	var crest := Compass.new()
	crest.custom_minimum_size = Vector2(39,39)
	header.add_child(crest)
	var title := Label.new()
	title.text = "我的套牌"
	title.add_theme_font_override("font",Display)
	title.add_theme_font_size_override("font_size",25)
	title.add_theme_color_override("font_color",PAPER)
	header.add_child(title)
	_summary = Label.new()
	_summary.add_theme_font_size_override("font_size",16)
	_summary.add_theme_color_override("font_color",GOLD)
	_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(_summary)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",14)
	grid.add_theme_constant_override("v_separation",12)
	add_child(grid)
	for i: int in range(6):
		var button := Cover.new()
		button.index = i
		button.name = "Deck%d" % (i+1)
		button.pressed.connect(_select.bind(i))
		button.focus_entered.connect(_select.bind(i))
		grid.add_child(button)
		buttons.append(button)
	_info = Label.new()
	_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_info.add_theme_font_size_override("font_size",16)
	_info.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	add_child(row)
	edit_button = _action(row,"编辑","edit",Color("923931"))
	equip_button = _action(row,"设为出战","equip")
	copy_button = _action(row,"复制到空位","copy")
	delete_button = _action(row,"删除","delete",Color("4f2b33"))
	back_button = _action(row,"返回编辑器","back")

func _action(row: HBoxContainer, caption: String, key: String, fill := Color("1b3c55")) -> Button:
	var button := Button.new()
	button.text = caption
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_override("font",Display)
	button.add_theme_font_size_override("font_size",17)
	for style: String in ["normal","hover","pressed","disabled","focus"]:
		var box := StyleBoxFlat.new()
		box.draw_center = style != "focus"
		box.bg_color = fill.lightened(.14) if style in ["hover","pressed"] else fill
		if style=="disabled": box.bg_color = Color("13263a")
		box.border_color = GOLD if style in ["hover","pressed","focus"] else Color("607785")
		box.set_border_width_all(2 if style=="focus" else 1)
		box.content_margin_top = 8
		box.content_margin_bottom = 8
		box.content_margin_left = 10
		box.content_margin_right = 10
		button.add_theme_stylebox_override(style,box)
		button.add_theme_color_override("font_color" if style=="normal" else "font_"+style+"_color",Color("8b9fb0") if style=="disabled" else PAPER)
	button.pressed.connect(func() -> void:
		if not button.disabled and is_visible_in_tree(): requested.emit(key,selected_index))
	row.add_child(button)
	return button

func present(library: Dictionary, index: int, restricted: bool, ownership: Dictionary) -> void:
	_first_empty = -1
	var used := 0
	for i: int in range(buttons.size()):
		var deck: Dictionary = library.slots[i]
		var cover: Cover = buttons[i]
		cover.configure(deck,i==library.active,restricted,ownership)
		if not deck.is_empty(): used += 1
		elif _first_empty < 0: _first_empty = i
	_summary.text = "%s       ◆       已保存  %d / 6" % ["收藏组牌" if restricted else "自由组牌", used]
	_select(clampi(index,0,buttons.size()-1))
	show()
	if is_visible_in_tree(): buttons[selected_index].grab_focus()

func _select(index: int) -> void:
	selected_index = index
	for i: int in range(buttons.size()):
		var tile: Cover = buttons[i]
		tile.selected = i==index
		tile.queue_redraw()
	var cover: Cover = buttons[index]
	var empty := cover.caption.is_empty()
	var blocked := cover.shortfall>0
	edit_button.text = "新建" if empty else "编辑"
	edit_button.disabled = blocked
	equip_button.text = "选用" if cover.active else "设为出战"
	equip_button.disabled = empty or blocked
	copy_button.disabled = empty or blocked or _first_empty<0
	delete_button.disabled = empty
	copy_button.tooltip_text = "已无空位" if _first_empty<0 else "复制到第 %d 册，保存后才会写入。" % (_first_empty+1)
	_info.add_theme_color_override("font_color",DAWN if blocked else MIST)
	if blocked:
		_info.text = "收藏还缺 %d 张，暂不能编辑或出战。%s" % [cover.shortfall,cover.missing_sample]
	elif empty:
		_info.text = "第 %d 册为空。选择「新建」开始组牌，保存后才会写入。" % (index+1)
	else:
		_info.text = "「%s」    %s" % [cover.caption,cover.composition]
	_info.tooltip_text = cover.tooltip_text if blocked else _info.text
