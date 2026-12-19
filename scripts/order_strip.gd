extends HBoxContainer
## A compact version of the objective remains available in the split inspector layout.
signal requested
signal located(cell: Vector2i)

const STATES := {"held": "友军", "empty": "空位", "enemy": "敌军", "done": "达成", "later": "后续"}
const INKS := {"held": "84e1ca", "empty": "f9dc9c", "enemy": "ff9a86", "done": "a1cfdf", "later": "bcc8d5"}
var guide := Button.new()
var pins: Array[Button] = []
var points: Array = []

func _ready() -> void:
	add_theme_constant_override("separation", 5)
	add_child(guide)
	guide.add_theme_color_override("font_color", Color("ffe1a4"))
	guide.pressed.connect(requested.emit)
	get_parent().resized.connect(_fit)

func display(report: Dictionary, enabled: bool) -> void:
	visible = not report.is_empty()
	points = report.get("points", [])
	if not visible: return
	guide.text = "战术指引  T"
	if report.get("last_chance", false): guide.text = "最后机会  T"
	if report.get("too_late", false): guide.text = "转攻敌将  T"
	guide.add_theme_color_override("font_color", Color("ff9a86") if report.urgent else Color("ffe1a4"))
	guide.tooltip_text = report.detail
	guide.disabled = not enabled
	while pins.size() < points.size():
		var pin := Button.new()
		var index := pins.size()
		pin.add_theme_font_size_override("font_size", 14)
		pin.pressed.connect(func() -> void:
			if index < points.size(): located.emit(points[index].cell))
		pins.append(pin)
		add_child(pin)
	for i: int in pins.size():
		pins[i].visible = i < points.size()
		if i >= points.size(): continue
		var point: Dictionary = points[i]
		pins[i].add_theme_color_override("font_color", Color(INKS[point.state]))
		pins[i].tooltip_text = "定位 %s · %s  %s" % [point.label, STATES[point.state], point.occupant]
		pins[i].disabled = not enabled
	_fit()

func _fit() -> void:
	for i: int in points.size():
		var point: Dictionary = points[i]
		pins[i].text = point.label if get_parent().size.x < 1080 else "%s  %s" % [point.label, STATES[point.state]]
