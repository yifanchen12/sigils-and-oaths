extends HBoxContainer
## A visible physical draw/discard area around the canonical card container.
## Children are not game state; main retains ownership of cards and all input.

const ThemeStyle = preload("res://scripts/game_theme.gd")
const Display = preload("res://assets/fonts/SourceHanSerifCN-SemiBold.otf")
var preview_cost := -1
var preview_name := ""
var preview_caption := ""
@export var compact: bool = false
var hand: HBoxContainer
var pending_layout: bool = false
var bound_battle: Battle

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand = get_node("CompactHand" if compact else "Hand") as HBoxContainer
	hand.child_entered_tree.connect(_children_changed)
	hand.child_exiting_tree.connect(_children_changed)
	hand.resized.connect(_schedule_layout)
	hand.sort_children.connect(queue_redraw)
	resized.connect(_schedule_layout)
	get_viewport().size_changed.connect(_schedule_layout)
	visibility_changed.connect(_schedule_layout)
	sort_children.connect(_schedule_layout)
	_schedule_layout()

func _children_changed(_child: Node) -> void:
	_schedule_layout()

func _schedule_layout() -> void:
	if pending_layout: return
	pending_layout = true
	call_deferred("_sync_layout")

func _sync_layout() -> void:
	pending_layout = false
	if not is_inside_tree(): return
	var battle: Battle = owner.get("battle") as Battle
	if bound_battle != battle:
		if bound_battle != null and bound_battle.changed.is_connected(_schedule_layout): bound_battle.changed.disconnect(_schedule_layout)
		bound_battle = battle
		if bound_battle != null: bound_battle.changed.connect(_schedule_layout)
	var count: int = hand.get_child_count()
	var gap: float = hand.get_theme_constant("separation")
	# The centred margin can overflow on both sides after a window shrink.
	# Read its theme padding, not the old position or a stale container width.
	var viewport_width: float = get_viewport_rect().size.x
	var frame: Control = owner.get_node("Margin")
	var padding := frame.get_theme_constant("margin_left") + frame.get_theme_constant("margin_right")
	var panel: PanelContainer = get_parent() if compact else get_parent().get_parent()
	var row_width: float = minf(size.x, viewport_width - padding - panel.get_theme_stylebox("panel").get_minimum_size().x)
	var available: float = row_width - $DiscardPile.size.x - $DeckPile.size.x - get_theme_constant("separation") * 2
	var width: float = clampf(floorf((available - maxf(0, count - 1) * gap) / maxi(1, count)), 92, 178 if compact else 196)
	for child: Control in hand.get_children():
		if not child is CardView: continue
		if not is_equal_approx(child.custom_minimum_size.x, width): child.custom_minimum_size.x = width
		child.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if is_visible_in_tree():
		_update_anchor("PlayerDiscardAnchor", _pile_rect($DiscardPile))
		_update_anchor("PlayerDeckAnchor", _pile_rect($DeckPile))
	$DiscardPile.tooltip_text = "弃牌堆 · %d 张\n已使用、被弃置或溢出的卡牌。" % battle.players[0].discard.size() if battle != null else "弃牌堆"
	$DeckPile.tooltip_text = "牌库"
	if battle != null:
		var risk := EffectForecast.fatigue(battle, 0)
		$DeckPile.tooltip_text = "牌库 · %d 张\n回合开始时抽一张。牌库用完后，每次空抽的疲劳伤害增加 1 点。" % battle.players[0].deck.size()
		if not risk.is_empty(): $DeckPile.tooltip_text += "\n按当前状态再抽一张牌\n" + EffectForecast.fatigue_text(risk)
	queue_redraw()

func _update_anchor(node_name: String, local_rect: Rect2) -> void:
	var anchor: Control = owner.get_node_or_null("%" + node_name) as Control
	if anchor == null: return
	anchor.global_position = global_position + local_rect.position
	anchor.size = local_rect.size

func _pile_rect(pile: Control) -> Rect2:
	var height: float = 64 if compact else 96
	var width: float = 44 if compact else 60
	return Rect2(pile.position + Vector2((pile.size.x - width) / 2, maxf(4, (pile.size.y - height - 30) / 2)), Vector2(width, height))

func show_payment(cost: int, subject: String, caption: String) -> void:
	if preview_cost == cost and preview_name == subject and preview_caption == caption: return
	preview_cost = cost
	preview_name = subject
	preview_caption = caption
	queue_redraw()

func _draw_margin(left: float, right: float, title: String, value: String, ink: Color) -> void:
	var span := right - left - 28
	var font_size := 22
	while font_size > 16 and Display.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > span:
		font_size -= 1
	if span < 154 or Display.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > span: return
	var x := left + 14
	var y := floorf(size.y * 0.5)
	var mid := x + span * 0.5
	for direction: int in [-1, 1]:
		draw_line(Vector2(mid + direction * 56, y - 17), Vector2(mid + direction * minf(132, span / 2), y - 17), Color(ink, 0.4))
	draw_string(get_theme_default_font(), Vector2(x, y - 12), title, HORIZONTAL_ALIGNMENT_CENTER, span, 14, Color("c1d2dc"))
	draw_string(Display, Vector2(x, y + 21), value, HORIZONTAL_ALIGNMENT_CENTER, span, font_size, ink)

func _draw() -> void:
	if hand == null or not is_visible_in_tree(): return
	var battle: Battle = owner.get("battle") as Battle
	if battle == null: return
	var player: Dictionary = battle.players[0]
	_draw_pile(_pile_rect($DiscardPile), int(player.discard.size()), false)
	var risk := EffectForecast.fatigue(battle, 0)
	_draw_pile(_pile_rect($DeckPile), int(player.deck.size()), true, risk)
	if compact and hand.get_child_count() > 0:
		var first: Control = hand.get_child(0)
		var last: Control = hand.get_child(-1)
		var left := hand.position.x + first.position.x
		var right := hand.position.x + last.position.x + last.size.x
		var mana: int = player.mana
		var ink := Color("8fdcd9")
		var title := "当前法力"
		var line := "%d / %d" % [mana, player.max_mana]
		if preview_cost >= 0:
			title = "支付 %d 费" % preview_cost
			line = "%d  →  %d" % [mana, mana - preview_cost]
			if preview_cost > mana:
				ink = Color("ff9a91")
				line = "还差 %d 费" % (preview_cost - mana)
		_draw_margin($DiscardPile.position.x + $DiscardPile.size.x, left, title, line, ink)
		_draw_margin(right, $DeckPile.position.x, preview_caption if preview_cost >= 0 else "在场部队",
			preview_name if preview_cost >= 0 else "%d / %d" % [battle.army_count(0), Battle.UNIT_LIMIT], Color("f3d397"))
	if hand.get_child_count() == 0:
		var font: Font = get_theme_default_font()
		var line := "手牌已空  ·  等待下一次抽牌" if risk.is_empty() else "牌库已空  ·  " + EffectForecast.fatigue_text(risk)
		draw_string(font, hand.position + Vector2(0, hand.size.y / 2 + 5), line, HORIZONTAL_ALIGNMENT_CENTER, hand.size.x, 14, ThemeStyle.MUTED if risk.is_empty() else Color("ffb597"))

func _draw_pile(rect: Rect2, count: int, deck: bool, risk: Dictionary = {}) -> void:
	var gold := Color("bca16e")
	var font: Font = get_theme_default_font()
	var base := ThemeStyle.box(Color("192d46") if deck else Color("111e30"), gold if count > 0 else Color("435268"), Vector2.ZERO, 4)
	if not risk.is_empty():
		base.bg_color = Color("481e2b") if risk.lethal else Color("3b2d2b")
		base.border_color = Color("ff8c85") if risk.lethal else Color("e2ab69")
	for layer: int in range(2, -1, -1):
		base.draw(get_canvas_item(), Rect2(rect.position + Vector2(layer * 2, -layer * 2), rect.size))
	if not risk.is_empty():
		var ink: Color = base.border_color
		var mid := rect.get_center().y
		draw_string(font, Vector2(rect.position.x, mid - 5), "空抽", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 13, ink)
		draw_string(font, Vector2(rect.position.x, mid + 18), str(risk.damage), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 20, ThemeStyle.INK)
		draw_string(font, Vector2(rect.position.x - 8, rect.end.y + 20), "致命" if risk.lethal else "疲劳", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x + 16, 13, ink)
		return
	var inner: Rect2 = rect.grow(-6)
	draw_rect(inner, Color("52647a"), false, 1)
	var c := rect.get_center()
	var r: float = 13 if compact else 19
	var points := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.7, 0), c + Vector2(0, r), c + Vector2(-r * 0.7, 0), c + Vector2(0, -r)])
	draw_polyline(points, gold if deck else Color("65788e"), 1.3, true)
	if deck:
		draw_line(c - Vector2(0, r * 0.55), c + Vector2(0, r * 0.55), gold, 1)
	else:
		draw_line(c - Vector2(r * 0.45, 0), c + Vector2(r * 0.45, 0), Color("65788e"), 1)
	var label: String = ("牌库 " if deck else "弃牌 ") + str(count)
	var text_width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(font, Vector2(c.x - text_width / 2, rect.end.y + 20), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ThemeStyle.INK if deck else ThemeStyle.MUTED)
