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
		var night := Color("071931")
		var edge := minf(w * .41, 720)
		# Ink washes stop short of the harbour vista, even on ultrawide displays.
		for band: Array in [[0.,edge*.8,.94,.85],[edge*.8,edge,.85,.65],[edge,edge*1.48,.65,0.]]:
			var a := Color(night,band[2])
			var b := Color(night,band[3])
			draw_polygon(PackedVector2Array([Vector2(band[0],0),Vector2(band[1],0),Vector2(band[1],h),Vector2(band[0],h)]),PackedColorArray([a,b,b,a]))
		for band: Array in [[0.,h*.16,.64,0.],[h*.75,h,0.,.82]]:
			var a := Color(night,band[2])
			var b := Color(night,band[3])
			draw_polygon(PackedVector2Array([Vector2(0,band[0]),Vector2(w,band[0]),Vector2(w,band[1]),Vector2(0,band[1])]),PackedColorArray([a,a,b,b]))

class Compass extends Control:
	var tint := Color("f9dda0")
	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var s := minf(size.x,size.y)/100.
		draw_set_transform(size*.5,0,Vector2.ONE*s)
		for r: float in [32,36,41]:
			draw_arc(Vector2.ZERO,r,0,TAU,96,Color(tint,.75 if r!=36 else .35),1.2,true)
		for i: int in range(32):
			var v := Vector2.UP.rotated(TAU*i/32.)
			draw_line(v*36,v*40,tint,1,true)
		for i: int in range(8):
			var tip := Vector2.UP.rotated(i*TAU/8.)
			var p := tip.orthogonal()*6
			var end := tip*(50 if i%2==0 else 30)
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO,p+tip*7,end]),tint)
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO,-p+tip*7,end]),Color("ae8551"))
		draw_circle(Vector2.ZERO,8,tint)
		draw_circle(Vector2.ZERO,5,Color("163555"))

class Drift extends Control:
	var elapsed := 0.
	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		visibility_changed.connect(func() -> void: set_process(is_visible_in_tree()))
	func _process(delta: float) -> void:
		elapsed += delta
		queue_redraw()
	func _draw() -> void:
		for i: int in range(26):
			var u := fposmod(i*.618034+elapsed*(.012+i%5*.002),1.)
			var v := .1+fposmod(i*.327+.05*sin(elapsed*.5+i),.82)
			var pos := Vector2(size.x*(.3+u*.7),v*size.y)
			var luminosity := pow(maxf(0,sin(elapsed*1.5+i)),3)*sin(u*PI)
			var d := Vector2(2.6,1.1).rotated(i+elapsed)
			draw_line(pos-d,pos+d,Color(1,.93,.68,luminosity*.8),1.7,true)

class MantleShade extends Control:
	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw() -> void:
		var clear := Color("09182c00")
		var ink := Color("09182ce6")
		draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)]),PackedColorArray([clear,clear,ink,ink]))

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
	var ornament := "banner"
	var caption := ""
	var subtitle := ""
	var display_font: Font
	var sigil: Control
	func _ready() -> void:
		mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		custom_minimum_size=Vector2(0,54)
		size_flags_vertical=Control.SIZE_EXPAND_FILL
		for state: String in ["normal","hover","pressed","focus","disabled"]:
			add_theme_stylebox_override(state,StyleBoxEmpty.new())
		sigil=Compass.new() if ornament == "muster" else Crest.new()
		if sigil is Crest: sigil.kind=ornament
		add_child(sigil)
		sigil.size=Vector2(42,42)
		for changed: Signal in [mouse_entered,mouse_exited,focus_entered,focus_exited,resized]:
			changed.connect(queue_redraw)
	func _draw() -> void:
		var active := is_hovered() or has_focus()
		var w := size.x
		var mid := size.y*.5
		var gold := Color("f7d899")
		var tint := Color("fbdfaa") if active else Color("fff6e2")
		var offset := 8 if active else 0
		sigil.position=Vector2(5+offset,mid-21)
		var wash := Color("d59e4d61") if active else Color("0a203618")
		if is_pressed(): wash=Color("d59e4d95")
		draw_polygon(PackedVector2Array([Vector2(0,2),Vector2(w,2),Vector2(w,size.y-2),Vector2(0,size.y-2)]),PackedColorArray([wash,Color(wash,0),Color(wash,0),wash]))
		draw_line(Vector2(4,size.y),Vector2(w-6,size.y),Color(gold,.29),1)
		if active:
			draw_line(Vector2(-4,5),Vector2(-4,size.y-5),gold,2)
			draw_colored_polygon(PackedVector2Array([Vector2(-11,mid),Vector2(-4,mid-8),Vector2(3,mid),Vector2(-4,mid+8)]),gold)
		draw_string(display_font,Vector2(66+offset,mid+10),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,27,tint)
		draw_string(get_theme_default_font(),Vector2(200,mid+6),subtitle,HORIZONTAL_ALIGNMENT_RIGHT,w-241,16,Color("ffe0a5") if ornament=="muster" else Color("ceddea"))
		draw_polyline(PackedVector2Array([Vector2(w-21,mid-6),Vector2(w-15,mid),Vector2(w-21,mid+6)]),gold,1.6,true)

class ChapterFrame extends PanelContainer:
	func _draw() -> void:
		var gold := Color("eed095")
		for y: float in [1,size.y-1]:
			draw_line(Vector2(0,y),Vector2(size.x,y),Color(gold,.7),1.2)
			for x: float in [1,size.x-1]:
				draw_colored_polygon(PackedVector2Array([Vector2(x-5,y),Vector2(x,y-5),Vector2(x+5,y),Vector2(x,y+5)]),gold)
