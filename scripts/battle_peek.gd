class_name BattlePeek
extends Control
## Read-only portraits in the two margins of the map. The board retains all input.

const Display = preload("res://assets/fonts/SourceHanSerifCN-SemiBold.otf")
const Ink := Color("101e30")
const Brass := Color("d7ba80")

class FocusedPortrait extends Control:
	const Art = preload("res://scripts/art_library.gd")
	var focus := Vector2(0.5, 0.24)
	var texture: Texture2D
	var accent: Color

	func _draw() -> void:
		if texture == null or size.y < 1: return
		var rect := Rect2(Vector2.ZERO, size)
		var center := size * Vector2(0.5, 0.63)
		var radius := minf(size.x * 0.43, size.y * 0.6)
		draw_circle(center, radius, Color(accent, 0.14))
		for r: float in [radius, radius - 6.0]:
			draw_arc(center, r, 0.0, TAU, 80, Color(Brass, 0.6), 1.0, true)
		Art.draw_cover(self, texture, rect, focus)
		var top := size.y - minf(size.y, 66)
		draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(size.x, top), size, Vector2(0, size.y)]),
			PackedColorArray([Color(Ink, 0), Color(Ink, 0), Ink, Ink]))

var portrait: FocusedPortrait
var heading: Label
var subtitle: Label
var details: Label
var accent := Brass
var stats: Array = []
var _last_space := Vector2.ZERO
var _dirty := true
var _fits := false
var _pad := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait = FocusedPortrait.new()
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.clip_contents = true
	add_child(portrait)
	heading = _label(Color("ffe7b7"))
	heading.add_theme_font_override("font", Display)
	subtitle = _label(Brass)
	details = _label(Color("e4e8eb"))
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

func _label(color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", 2)
	add_child(label)
	return label

func present(texture: Texture2D, title: String, tag: String, body: String, tone: Color,
		focus: Vector2 = Vector2(0.5, 0.24), metrics: Array = []) -> void:
	if portrait.texture == texture and portrait.focus == focus and accent == tone and stats == metrics \
			and heading.text == title and subtitle.text == tag and details.text == body: return
	_dirty = true
	portrait.texture = texture
	portrait.focus = focus
	portrait.accent = tone
	heading.text = title
	subtitle.text = tag
	subtitle.add_theme_color_override("font_color", tone.lightened(0.23))
	details.text = body
	accent = tone
	stats = metrics

func _measure(label: Label, width: float, font_size: int) -> float:
	label.add_theme_font_size_override("font_size", font_size)
	label.size.x = width
	label.size.y = label.get_minimum_size().y
	return label.size.y

func fit_space(space: Vector2) -> bool:
	if not _dirty and _last_space == space: return _fits
	_dirty = false
	_last_space = space
	_pad = clampf(floorf(space.x * 0.058), 12, 24)
	var inner := space.x - _pad * 2
	var band := 0.0 if stats.is_empty() else 58.0
	var text_height := 0.0
	var level := 16 if space.x >= 300 else 14
	while true:
		text_height = _measure(heading, inner, level + 7) + _measure(subtitle, inner, level - 1)
		text_height += _measure(details, inner, level) + band + 32.0 + _pad
		if text_height <= space.y - 108 or level <= 14: break
		level -= 1
	# Give rule text priority over the illustration, including a long damage forecast.
	_fits = text_height <= space.y
	if not _fits: return false
	var height := minf(space.y, text_height + space.x * 0.90)
	size = Vector2(space.x, height)
	var split := height - text_height
	portrait.visible = split >= 72 and portrait.texture != null
	portrait.position = Vector2(1, 1)
	portrait.size = Vector2(space.x - 2, split + 17.0)
	heading.position = Vector2(_pad, split + 4.0)
	subtitle.position = Vector2(_pad, heading.position.y + heading.size.y + 2)
	details.position = Vector2(_pad, height - details.size.y - _pad)
	portrait.queue_redraw()
	queue_redraw()
	return true

func _draw() -> void:
	if not _fits: return
	var rect := Rect2(Vector2.ZERO, size)
	var edge := heading.position.y
	draw_rect(rect, Color(Ink, 0.32))
	draw_rect(Rect2(0, edge - 2, size.x, size.y - edge + 2), Color(Ink, 0.96))
	draw_rect(rect, Color(Brass, 0.71), false, 1)
	for corner: Vector2 in [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]:
		var inward := (size * 0.5 - corner).sign()
		draw_line(corner, corner + Vector2(22 * inward.x, 0), Brass, 2)
		draw_line(corner, corner + Vector2(0, 22 * inward.y), Brass, 2)
	var rule := subtitle.position.y + subtitle.size.y + 11
	var center := Vector2(size.x * 0.5, rule)
	draw_line(Vector2(_pad, rule), center - Vector2(9, 0), Color(Brass, 0.48))
	draw_line(center + Vector2(9, 0), Vector2(size.x - _pad, rule), Color(Brass, 0.48))
	draw_colored_polygon(PackedVector2Array([center + Vector2(0, -4), center + Vector2(5, 0),
		center + Vector2(0, 4), center - Vector2(5, 0)]), accent)
	if stats.is_empty(): return
	var col := (size.x - 2 * _pad) / stats.size()
	for i: int in range(stats.size()):
		var start := Vector2(_pad + col * i, rule + 23)
		if i > 0: draw_line(start - Vector2(0, 9), start + Vector2(0, 22), Color(Brass, 0.3))
		draw_string(get_theme_default_font(), start, stats[i][0], HORIZONTAL_ALIGNMENT_CENTER, col, 13, Color("b8cbd6"))
		var value: String = str(stats[i][1])
		var fs := 19 if Display.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x < col else 14
		draw_string(Display, start + Vector2(0, 24), value, HORIZONTAL_ALIGNMENT_CENTER, col, fs, accent.lightened(0.27))
	draw_line(Vector2(_pad, rule + 57), Vector2(size.x - _pad, rule + 57), Color(Brass, 0.3))
