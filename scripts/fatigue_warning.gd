extends AcceptDialog
## The default button and Escape both leave the pending order unspent.

const Art = preload("res://scripts/art_library.gd")
const Palette = preload("res://scripts/game_theme.gd")
var portrait: Texture2D
var badge: Control
var heading: Label
var detail: Label
var outcome: Label
var shade := ColorRect.new()

func _ready() -> void:
	title = "抽牌预警"
	ok_button_text = "返回战场"
	get_ok_button().theme_type_variation = &"PrimaryButton"
	get_ok_button().add_theme_color_override("font_focus_color", Color("17263a"))
	add_button("仍然使用", false, "proceed")
	shade.color = Color("081322a8")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.visible = false
	get_parent().add_child.call_deferred(shade)
	visibility_changed.connect(func() -> void: shade.visible = visible)
	var layout := VBoxContainer.new()
	layout.custom_minimum_size.x = 474
	layout.add_theme_constant_override("separation", 14)
	add_child(layout)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	layout.add_child(row)
	badge = Control.new()
	badge.custom_minimum_size = Vector2(80, 84)
	badge.draw.connect(_draw_badge)
	row.add_child(badge)
	var stats := VBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_theme_constant_override("separation", 7)
	row.add_child(stats)
	heading = _line(stats, 18, Palette.GOLD)
	outcome = _line(stats, 24, Color("ffa596"))
	layout.add_child(HSeparator.new())
	detail = _line(layout, 16, Palette.INK)
	detail.add_theme_constant_override("line_spacing", 6)
	_line(layout, 15, Palette.MUTED).text = "返回战场可保留手牌和法力，倒计时已暂停。"

func _line(parent: Control, points: int, ink: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", ink)
	parent.add_child(label)
	return label

func _draw_badge() -> void:
	var center := badge.size * 0.5
	Art.draw_round_portrait(badge, portrait, center, 36)
	badge.draw_arc(center, 38, 0, TAU, 64, Palette.GOLD, 2, true)

func present(battle: Battle, order_name: String, risk: Dictionary) -> void:
	title = "抽牌预警"
	portrait = Art.get_texture(battle.commander_art_id(0))
	badge.queue_redraw()
	heading.text = "%s  ·  「%s」" % [battle.hero(0).name, order_name]
	outcome.text = "生命 %d → %d     指挥官将倒下" % [risk.before, risk.after]
	detail.text = "本次抽 %d 张，牌库还剩 %d 张。继续使用将输掉本场战斗。\n%s" % [
		risk.draws, battle.players[0].deck.size(), EffectForecast.fatigue_text(risk, false)]
	popup_centered()
	get_ok_button().grab_focus()

func present_fall(battle: Battle, result: Dictionary) -> void:
	title = "阵亡效果预警"
	portrait = Art.get_texture(battle.commander_art_id(0))
	badge.queue_redraw()
	heading.text = "%s  ·  %s" % [battle.hero(0).name, result.sources[0]]
	outcome.text = "阵亡效果可能导致本战失利"
	if result.winner == 2: outcome.text = "预计双方同时阵亡，平局"
	elif result.commander_falls: outcome.text = "我方指挥官预计阵亡"
	var change: Dictionary = result.changes[0]
	if not result.commander_falls:
		for casualty: Dictionary in result.changes:
			if casualty.hp_after == 0 and battle.is_escort_unit(casualty.unit_id):
				change = casualty
				outcome.text = "护送目标预计阵亡，本战失利"
				break
	var target: String = "我方指挥官" if change.leader else change.name
	var source: String = result.sources[0] if result.sources.size() == 1 else "%d 名部队" % result.sources.size()
	detail.text = "%s倒下后，%s生命 %d → %d。" % [source, target, change.hp_before, change.hp_after]
	detail.text += "\n" + ("预估未计入敌方隐藏陷阱。" if result.uncertain else "选择「仍然使用」才会执行这次行动。")
	popup_centered()
	get_ok_button().grab_focus()
