extends Label
## Long campaign summaries must not resize the battlefield or the tooltip window.

func _make_custom_tooltip(for_text: String) -> Object:
	var body := Label.new()
	var font := get_theme_font("font")
	body.add_theme_font_override("font", font)
	body.add_theme_font_size_override("font_size", 17)
	body.add_theme_constant_override("line_spacing", 3)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = minf(560, get_viewport_rect().size.x * 0.65)
	body.text = for_text
	# Let the popup choose its position with the wrapped height already known.
	var wrapped := font.get_multiline_string_size(for_text, HORIZONTAL_ALIGNMENT_LEFT, body.custom_minimum_size.x, 17)
	var lines := ceili(wrapped.y / font.get_height(17))
	body.custom_minimum_size.y = wrapped.y + 3 * lines + 6
	body.reset_size()
	return body
