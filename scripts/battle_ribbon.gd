extends HBoxContainer
## Public battle state, rendered as a game HUD rather than a text report.

const Art = preload("res://scripts/art_library.gd")
const Display = preload("res://assets/fonts/SourceHanSerifCN-SemiBold.otf")
var preview_cost := -1:
	set(value):
		if preview_cost != value:
			preview_cost = value
			queue_redraw()
var battle: Battle
var hud_visible: bool = false
var replay_active: bool = false
var story_difficulty: bool = false
var last_second: int = -1

func _ready() -> void:
	custom_minimum_size.y = 72
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _process(_delta: float) -> void:
	if battle == null or not hud_visible: return
	var second: int = ceili(battle.time_remaining)
	if second != last_second:
		last_second = second
		queue_redraw()

func subtitle_text() -> String:
	if battle == null: return ""
	var value: String = "%s  /  %s" % [battle.map_definition.name, battle.WEATHER[battle.weather].name]
	if story_difficulty: value = "剧情 · " + value
	if replay_active: value = "分支 · " + value
	var goal: Dictionary = battle.objective
	if goal.is_empty(): return value
	var completed_rounds: int = (battle.turn - 1) / 2
	if battle.ControlObjective.is_escort(goal):
		var exit_cell: Vector2i = battle.ControlObjective.position(goal.cells[0])
		return "%s  ·  护送至 %s  ·  余 %d 轮" % [value, battle.cell_name(exit_cell), maxi(0, int(goal.round_limit) - completed_rounds)]
	if battle.ControlObjective.is_relay(goal):
		value += "  ·  接应 %d/%d" % [goal.streak, goal.required]
		if goal.streak < goal.required:
			var next: Array = goal.cells[int(goal.streak)]
			value += "  ·  下一站 " + battle.cell_name(Vector2i(int(next[0]), int(next[1])))
		value += "  ·  余 %d 轮" % maxi(0, int(goal.round_limit) - completed_rounds)
	else:
		value += "  ·  驻守 %d/%d  ·  %s" % [goal.streak, goal.required, battle.ControlObjective.elapsed_text(goal, battle.turn)]
	return value

func _draw() -> void:
	if battle == null or not hud_visible: return
	var font: Font = get_theme_default_font()
	var width: float = minf(340, size.x * 0.30)
	var narrow: bool = size.x < 900
	for side: int in range(2):
		var origin := Vector2(0 if side == 0 else size.x - width, 0)
		var accent := Color("82c7d5") if side == 0 else Color("df9d94")
		var commander: Dictionary = battle.commander(side)
		var player: Dictionary = battle.players[side]
		var hp: int = int(commander.get("hp", 0))
		var maximum := maxi(1, int(commander.get("max_hp", battle.hero(side).hp)))
		var shield := int(commander.get("shield", 0))
		var tint := Color(accent, 0.15)
		var clear := Color(accent, 0)
		draw_polygon(PackedVector2Array([origin, origin + Vector2(width, 0), origin + Vector2(width, 70), origin + Vector2(0, 70)]),
			PackedColorArray([tint, clear, clear, tint]) if side == 0 else PackedColorArray([clear, tint, tint, clear]))
		var portrait_radius: float = 22 if narrow else 26
		var center: Vector2 = origin + Vector2(portrait_radius + 3, 32)
		draw_circle(center, portrait_radius + 3, Color("0c1a2b"))
		Art.draw_round_portrait(self, Art.get_texture(battle.commander_art_id(side)), center, portrait_radius)
		draw_arc(center, portrait_radius + 2, 0, TAU, 48, Color("c5ad77"), 1.5, true)
		var start_x: float = portrait_radius * 2 + 15
		var reserve: float = 67 if side == 1 else 0
		var text_width: float = maxf(42, width - start_x - reserve - 6)
		draw_string(font, origin + Vector2(start_x, 20), _fit_text(battle.hero(side).name, text_width, 14 if narrow else 17), HORIZONTAL_ALIGNMENT_LEFT, text_width, 14 if narrow else 17, Color("f1e7cc"))
		var bar := Rect2(origin + Vector2(start_x, 30), Vector2(text_width, 7))
		draw_rect(bar, Color("081524"))
		var scale_x := bar.size.x / maximum
		draw_rect(Rect2(bar.position, Vector2(scale_x * clampi(hp, 0, maximum), bar.size.y)), accent)
		var risk := EffectForecast.fatigue(battle, side)
		if not risk.is_empty() and risk.after < hp:
			draw_rect(Rect2(bar.position + Vector2(scale_x * risk.after, 0), Vector2(scale_x * (hp - risk.after), bar.size.y)), Color("ffba63"))
		for step: int in range(5, maximum, 5):
			var tick := bar.position + Vector2(scale_x * step, 0)
			draw_line(tick, tick + Vector2(0, bar.size.y), Color("32495c"), 1)
		draw_rect(bar, Color("596779"), false, 1)
		var resources := "%d/%d  ·  %d/%d费" % [hp, maximum, player.mana, player.max_mana]
		if shield > 0 and text_width >= 156: resources += "  ·  盾 %d" % shield
		if side == 0 and preview_cost >= 0 and text_width >= 215:
			var delta: int = player.mana - preview_cost
			var hint := "支付后 %d" % delta if delta >= 0 else "还差 %d" % -delta
			draw_string(font, origin + Vector2(start_x, 55), hint, HORIZONTAL_ALIGNMENT_RIGHT, text_width, 13, Color("ffda8d") if delta >= 0 else Color("ff9a91"))
		draw_string(font, origin + Vector2(start_x, 55), resources, HORIZONTAL_ALIGNMENT_LEFT, maxf(text_width, 97), 11 if narrow else 13, Color("c5d5e4"))
		if not narrow and side == 0:
			for index: int in range(10):
				var gem: Vector2 = origin + Vector2(start_x + 4 + index * 15, 64)
				var color := Color("80c9e6") if index < player.mana else (Color("4e6579") if index < player.max_mana else Color("23344a"))
				if preview_cost > 0 and index < player.mana and index >= player.mana - preview_cost:
					color = Color("ffda8d") if player.mana >= preview_cost else Color("ff9a91")
				draw_colored_polygon(PackedVector2Array([gem + Vector2(0, -4), gem + Vector2(5, 0), gem + Vector2(0, 4), gem + Vector2(-5, 0)]), color)
		if side == 1:
			var hand_rect := Rect2(origin + Vector2(width - 63, 8), Vector2(24, 34))
			var deck_rect := Rect2(origin + Vector2(width - 28, 8), Vector2(24, 34))
			_draw_small_stack(hand_rect, "手%d" % player.hand.size(), Color("bfae8d"))
			if risk.is_empty():
				_draw_small_stack(deck_rect, "库%d" % player.deck.size(), Color("a8b9cc"))
			else:
				_draw_small_stack(deck_rect, "疲劳%d" % risk.damage, Color("ff8c85") if risk.lethal else Color("e2ab69"), true)
			_position_draw_anchor("EnemyHandAnchor", hand_rect)
			_position_draw_anchor("EnemyDeckAnchor", deck_rect)
	var center_x: float = size.x / 2
	var center_width: float = maxf(1.0, size.x - 2.0 * width - 20.0)
	var turn_text: String = "%s  ·  第 %02d 轮" % ["我方行动" if battle.active_side == 0 else "敌方行动", ceili(float(battle.turn) / 2)]
	var turn_color := Color("ffdf9e") if battle.active_side == 0 else Color("f9aca1")
	if center_width >= 260:
		for direction: int in [-1, 1]:
			var tip := Vector2(center_x + direction * 105, 17)
			draw_line(tip, tip + Vector2(direction * minf(76, center_width * 0.5 - 108), 0), Color(turn_color, 0.5))
			draw_colored_polygon(PackedVector2Array([tip + Vector2(0,-4), tip + Vector2(6,0), tip + Vector2(0,4), tip + Vector2(-6,0)]), turn_color)
	draw_string(Display, Vector2(center_x - center_width / 2, 24), turn_text, HORIZONTAL_ALIGNMENT_CENTER, center_width, 15 if narrow else 19, turn_color)
	var subtitle: String = subtitle_text()
	tooltip_text = subtitle
	draw_string(font, Vector2(center_x - center_width / 2, 48), _fit_text(subtitle, center_width, 12 if narrow else 13), HORIZONTAL_ALIGNMENT_CENTER, center_width, 12 if narrow else 13, Color("b0c1d0"))
	var clock_width: float = minf(210, center_width - 8)
	var clock := Rect2(Vector2(center_x - clock_width / 2, 61), Vector2(clock_width, 3))
	draw_rect(clock, Color("314359"))
	var remaining: float = clampf(battle.time_remaining / battle.turn_time_limit, 0, 1)
	draw_rect(Rect2(clock.position, Vector2(clock_width * remaining, 3)), Color("ef998c") if battle.time_remaining <= 15 else Color("c3ac76"))
	draw_line(Vector2(0, 71), Vector2(size.x, 71), Color("4c5360"), 1)

func _fit_text(value: String, available: float, font_size: int) -> String:
	var font: Font = get_theme_default_font()
	if font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= available: return value
	while value.length() > 1 and font.get_string_size(value + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > available:
		value = value.left(value.length() - 1)
	return value + "…"

func _draw_small_stack(rect: Rect2, caption: String, accent: Color, exhausted: bool = false) -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("21344d")
	panel.border_color = accent
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(2)
	panel.draw(get_canvas_item(), Rect2(rect.position + Vector2(2, -2), rect.size))
	panel.draw(get_canvas_item(), rect)
	var c := rect.get_center()
	draw_polyline(PackedVector2Array([c + Vector2(0, -8), c + Vector2(6, 0), c + Vector2(0, 8), c + Vector2(-6, 0), c + Vector2(0, -8)]), accent, 1, true)
	if exhausted: draw_string(get_theme_default_font(), Vector2(rect.position.x, c.y + 5), "!", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 13, accent)
	draw_string(get_theme_default_font(), Vector2(rect.position.x - 6, 59), caption, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x + 12, 11, accent if exhausted else Color("c6d0dc"))

func _position_draw_anchor(node_name: String, rect: Rect2) -> void:
	var anchor: Control = owner.get_node_or_null("%" + node_name) as Control
	if anchor == null: return
	anchor.global_position = global_position + rect.position
	anchor.size = rect.size
