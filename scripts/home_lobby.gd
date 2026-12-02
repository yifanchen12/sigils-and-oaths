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
		draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(w,0),Vector2(w,h*.22),Vector2(0,h*.22)]),PackedColorArray([Color("241d2bb8"),Color("241d2bd9"),Color("241d2b00"),Color("241d2b00")]))
		draw_polygon(PackedVector2Array([Vector2(0,h*.64),Vector2(w,h*.64),Vector2(w,h),Vector2(0,h)]),PackedColorArray([Color("231d2800"),Color("231d2800"),Color("231d28f5"),Color("231d28df")]))
		draw_line(Vector2(40,h-100),Vector2(w-40,h-100),Color("c5a57455"),1)
		for x: float in [42,w-42]:
			draw_colored_polygon(PackedVector2Array([Vector2(x,h-104),Vector2(x+4,h-100),Vector2(x,h-96),Vector2(x-4,h-100)]),Color("d3b381"))

class BannerShade extends Control:
	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw() -> void:
		draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)]),PackedColorArray([Color("29242b20"),Color("29242b20"),Color("29242bf0"),Color("29242bf0")]))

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
					draw_set_transform(size*.5,flip*.72,Vector2.ONE*extent/64.0)
					draw_colored_polygon(PackedVector2Array([Vector2(-3,-19),Vector2(0,-28),Vector2(3,-19),Vector2(3,8),Vector2(-3,8)]),color)
					draw_line(Vector2(-10,9),Vector2(10,9),color,3)
					draw_line(Vector2(0,9),Vector2(0,22),color,3)
			_:
				draw_polyline(PackedVector2Array([Vector2(32,5),Vector2(53,13),Vector2(49,39),Vector2(32,58),Vector2(15,39),Vector2(11,13),Vector2(32,5)]),color,2,true)
				draw_line(Vector2(32,17),Vector2(32,45),color,2)
				draw_line(Vector2(22,29),Vector2(42,29),color,2)
				draw_circle(Vector2(32,29),5,color)

class Destination extends Button:
	const Art = preload("res://scripts/art_library.gd")
	var ornament := "banner"
	var subtitle := ""
	var caption := ""
	var artwork: Texture2D
	var focus_point := Vector2(.5,.5)
	var display_font: Font
	var emphasized := false
	func _ready() -> void:
		mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		custom_minimum_size=Vector2(0,140)
		size_flags_horizontal=Control.SIZE_EXPAND_FILL
		size_flags_vertical=Control.SIZE_EXPAND_FILL
		clip_contents=true
		for state: String in ["normal","hover","pressed","focus","disabled"]:
			add_theme_stylebox_override(state,StyleBoxEmpty.new())
		var icon := Crest.new()
		icon.kind=ornament
		icon.color=Color("ebd8ac")
		add_child(icon)
		icon.position=Vector2(13,12)
		icon.size=Vector2(34,34)
		var copy := VBoxContainer.new()
		add_child(copy)
		copy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		copy.offset_left=18; copy.offset_right=-32
		copy.offset_top=54; copy.offset_bottom=-13
		copy.alignment=BoxContainer.ALIGNMENT_END
		copy.add_theme_constant_override("separation",4)
		copy.mouse_filter=Control.MOUSE_FILTER_IGNORE
		for spec: Array in [[caption,24,Color("fff2dc")],[subtitle,13,Color("d7cec7")]]:
			var label := Label.new()
			label.text=spec[0]
			label.add_theme_font_size_override("font_size",spec[1])
			label.add_theme_color_override("font_color",spec[2])
			if spec[1] == 24 and display_font != null: label.add_theme_font_override("font",display_font)
			label.mouse_filter=Control.MOUSE_FILTER_IGNORE
			copy.add_child(label)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		resized.connect(queue_redraw)
	func _draw() -> void:
		var active := is_hovered() or has_focus()
		if artwork != null: Art.draw_cover(self,artwork,Rect2(Vector2.ZERO,size),focus_point)
		draw_rect(Rect2(Vector2.ZERO,size),Color("34253620") if active else (Color("34253635") if emphasized else Color("34253679")))
		draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)]),PackedColorArray([Color("211c2830"),Color("211c2810"),Color("211c28ef"),Color("211c28f8")]))
		draw_rect(Rect2(Vector2(1,1),size-Vector2(2,2)),Color("f2d3a1") if active else (Color("d3b186c0") if emphasized else Color("a68b6990")),false,2 if active else 1)
		draw_rect(Rect2(8,8,44,44),Color("251e2bda"))
		draw_rect(Rect2(8,8,44,44),Color("b58a63b0"),false,1)
		draw_line(Vector2(18,size.y-7),Vector2(62,size.y-7),Color("dcc395"),2)
		var arrow := Vector2(size.x-19,size.y-29)
		draw_line(arrow-Vector2(10,0),arrow+Vector2(2,0),Color("f4dcaf"),1.4)
		draw_line(arrow-Vector2(4,5),arrow+Vector2(2,0),Color("f4dcaf"),1.4)
		draw_line(arrow-Vector2(4,-5),arrow+Vector2(2,0),Color("f4dcaf"),1.4)

class ChapterFrame extends PanelContainer:
	func _draw() -> void:
		var border := Color("8d69475c")
		draw_rect(Rect2(Vector2(5,5),size-Vector2(10,10)),border,false,1)
		for x: float in [0,size.x]:
			var direction := 1 if x == 0 else -1
			draw_line(Vector2(x,20),Vector2(x+direction*18,2),Color("d6b586"),2,true)
			draw_line(Vector2(x,size.y-20),Vector2(x+direction*18,size.y-2),Color("d6b586"),2,true)
