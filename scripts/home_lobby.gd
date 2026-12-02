extends RefCounted
## Presentation-only lobby pieces. No campaign state, RNG or rewards live here.
const GOLD := Color("ddc28c")

class CampaignScroll extends ScrollContainer:
	func _gui_input(event: InputEvent) -> void:
		# Native wheel/drag behavior remains intact; these keys make the clipped
		# objective and notices reachable without moving focus off the lobby.
		if not has_focus() or not event is InputEventKey or not event.pressed: return
		var bar := get_v_scroll_bar()
		match event.keycode:
			KEY_HOME: scroll_vertical=0
			KEY_END: scroll_vertical=int(bar.max_value)
			KEY_PAGEUP: scroll_vertical-=maxi(1,int(bar.page*.9))
			KEY_PAGEDOWN: scroll_vertical+=maxi(1,int(bar.page*.9))
			KEY_UP: scroll_vertical-=32
			KEY_DOWN: scroll_vertical+=32
			_: return
		accept_event()

class Veil extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw() -> void:
		var w := size.x
		var h := size.y
		# Gradients preserve the scenery in the middle, with readable edge furniture.
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w,0), Vector2(w,h*.25), Vector2(0,h*.25)]), PackedColorArray([Color("081521dd"),Color("081521c0"),Color("08152100"),Color("08152100")]))
		draw_polygon(PackedVector2Array([Vector2(0,h*.53), Vector2(w,h*.53), Vector2(w,h), Vector2(0,h)]), PackedColorArray([Color("08152100"),Color("08152100"),Color("081521fa"),Color("081521fa")]))
		draw_line(Vector2(36, h-31), Vector2(w-36,h-31), Color("bca77760"), 1)

class Crest extends Control:
	var kind := "banner"
	var color := GOLD
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw() -> void:
		var extent: float = minf(size.x, size.y)
		draw_set_transform((size-Vector2.ONE*extent)/2,0,Vector2.ONE*extent/64.0)
		match kind:
			"cards":
				for x: float in [13,21,29]:
					draw_rect(Rect2(x, 10 + (x-13)*.4, 26, 36), Color(color,.12))
					draw_rect(Rect2(x, 10 + (x-13)*.4, 26, 36), color,false,1.7)
				draw_colored_polygon(PackedVector2Array([Vector2(42,24),Vector2(49,34),Vector2(42,44),Vector2(35,34)]),color)
			"memory":
				draw_polyline(PackedVector2Array([Vector2(9,15),Vector2(26,17),Vector2(32,21),Vector2(38,17),Vector2(55,15),Vector2(55,47),Vector2(37,49),Vector2(32,53),Vector2(27,49),Vector2(9,47),Vector2(9,15)]),color,2,true)
				draw_line(Vector2(32,21),Vector2(32,51),color,1.4)
				for y: float in [26,33,40]:
					draw_line(Vector2(15,y),Vector2(26,y+2),Color(color,.7),1.2)
					draw_line(Vector2(38,y+2),Vector2(49,y),Color(color,.7),1.2)
			"swords":
				for flip: float in [1,-1]:
					draw_set_transform(Vector2(32,32),flip*.72,Vector2.ONE*extent/64.0)
					draw_colored_polygon(PackedVector2Array([Vector2(-3,-19),Vector2(0,-28),Vector2(3,-19),Vector2(3,8),Vector2(-3,8)]),color)
					draw_line(Vector2(-10,9),Vector2(10,9),color,3)
					draw_line(Vector2(0,9),Vector2(0,22),color,3)
			_:
				draw_polyline(PackedVector2Array([Vector2(32,5),Vector2(53,13),Vector2(49,39),Vector2(32,58),Vector2(15,39),Vector2(11,13),Vector2(32,5)]),color,2,true)
				draw_line(Vector2(32,17),Vector2(32,45),color,2)
				draw_line(Vector2(22,29),Vector2(42,29),color,2)
				draw_circle(Vector2(32,29),5,color)

class Destination extends Button:
	var ornament := "banner"
	var subtitle := ""
	var caption := ""
	func _ready() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		custom_minimum_size = Vector2(0,108)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for state: String in ["normal","hover","pressed","focus"]:
			add_theme_stylebox_override(state,StyleBoxEmpty.new())
		var row := HBoxContainer.new()
		add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left=20; row.offset_right=-16
		row.add_theme_constant_override("separation",14)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := Crest.new()
		icon.kind=ornament
		icon.custom_minimum_size = Vector2(52,52)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		var copy := VBoxContainer.new()
		copy.alignment=BoxContainer.ALIGNMENT_CENTER
		copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		copy.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.add_child(copy)
		for spec: Array in [[caption,21,Color("fff2d7")],[subtitle,12,Color("bac8c8")]]:
			var label := Label.new()
			label.text=spec[0]
			label.add_theme_font_size_override("font_size",spec[1])
			label.add_theme_color_override("font_color",spec[2])
			label.mouse_filter=Control.MOUSE_FILTER_IGNORE
			copy.add_child(label)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		resized.connect(queue_redraw)
	func _draw() -> void:
		var active := is_hovered() or has_focus()
		var p := PackedVector2Array([Vector2(0,8),Vector2(size.x-16,8),Vector2(size.x,24),Vector2(size.x,size.y-8),Vector2(16,size.y-8),Vector2(0,size.y-24),Vector2(0,8)])
		draw_colored_polygon(p,Color("243e4eea") if active else Color("102735df"))
		draw_polyline(p,Color("f3dcaa") if active else Color("aa95658c"),2 if active else 1,true)
		draw_line(Vector2(20,11),Vector2(74,11),Color("e7c88f"),3,true)
		draw_line(Vector2(size.x-35,size.y-20),Vector2(size.x-20,size.y-20),Color("cfb47c"),1.4)
		draw_line(Vector2(size.x-25,size.y-25),Vector2(size.x-20,size.y-20),Color("cfb47c"),1.4)
		draw_line(Vector2(size.x-25,size.y-15),Vector2(size.x-20,size.y-20),Color("cfb47c"),1.4)

class ChapterFrame extends PanelContainer:
	func _draw() -> void:
		var c := Color("e0c792")
		for point: Vector2 in [Vector2(0,0),Vector2(size.x,0),Vector2(0,size.y),size]:
			var dx := 1 if point.x == 0 else -1
			var dy := 1 if point.y == 0 else -1
			draw_line(point,point+Vector2(28*dx,0),c,2,true)
			draw_line(point,point+Vector2(0,28*dy),c,2,true)
