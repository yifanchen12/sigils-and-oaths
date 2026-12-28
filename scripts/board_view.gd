class_name BoardView
extends Control

signal cell_clicked(cell: Vector2i, button: int)
signal cell_hovered(cell: Vector2i)
signal view_changed(zoom: float)
signal trap_contact

const CardArt = preload("res://scripts/card_view.gd")
const Art = preload("res://scripts/art_library.gd")
const Landscape = preload("res://scripts/battlefield_art.gd")
const Painted = preload("res://scripts/map_artwork.gd")
const CastArt = preload("res://scripts/cast_art.gd")
const EnemyReach = preload("res://scripts/enemy_reach.gd")
const BLUE := Color("70d3ba")
const RED := Color("ef8c79")
const GOLD := Color("c6ab72")
const ORDER_INK := Color("122032")
const ORDER_GILT := Color("ffe094")
const ORDER_FOCUS_TIME := 1.55
const COUNCIL_VIEWS := {
	"greenwood": "home-camp-v067", "saltlane": "scene_saltlane_yard",
	"rivergate": "scene_waterpass", "ridgepass": "scene_oldfurnace",
	"citadel": "scene_council_terrace", "harbor": "scene_harbor_open",
	"sunspire": "scene_sunspire_camp", "towergate": "scene_tower_valve",
	"northbank": "scene_northbank_mill", "spillway": "scene_pump_open",
	"eastbridge": "scene_northbank_mill_morning", "lamplanding": "scene_harbor_locked"
}
var council_view: bool = false:
	set(value):
		if council_view == value: return
		council_view = value
		queue_redraw()

var battle: Battle:
	set(value):
		if battle != null and battle.changed.is_connected(_refresh_enemy_reach):
			battle.changed.disconnect(_refresh_enemy_reach)
		if battle != value: _clear_order_focus()
		battle = value
		if battle != null: battle.changed.connect(_refresh_enemy_reach)
		_refresh_enemy_reach()
var enemy_reach_visible := false:
	set(value):
		if enemy_reach_visible == value: return
		enemy_reach_visible = value
		_refresh_enemy_reach()
var enemy_reach: Dictionary = {}
var selected_unit: int = -1
var predicted_losses: Dictionary = {}
var fall_changes: Array = []
var fall_blast: Array[Vector2i] = []
var predicted_gains: Dictionary = {}
var healing_preview := false
var predicted_area: Array[Vector2i] = []
var predicted_area_color: Color = GOLD
var training_target := Vector2i(-1, -1)
var training_route: Array[Vector2i] = []
var reduced_motion: bool = false
var deploy: Array[Vector2i] = []
var moves: Array[Vector2i] = []
var attacks: Array[Vector2i] = []
var spell_targets: Array[Vector2i] = []
var cast_reach: Array[Vector2i] = []
var hover_cell := Vector2i(-1, -1)
var keyboard_cell := Vector2i(3, 5)
var keyboard_active: bool = false
var last_cell := Vector2i(-1, -1)
var flash_cell := Vector2i(-1, -1)
var flash_alpha: float = 0.0:
	set(value):
		flash_alpha = value
		queue_redraw()
var font: Font
var grid_visible: bool = false
var zoom: float = 1.0
var pan: Vector2 = Vector2.ZERO
var order_focus_cell := Vector2i(-1, -1)
var order_focus_left := 0.0
var dragging: bool = false
var visual_time: float = 0.0
var redraw_clock: float = 0.0
var effects: Array[Dictionary] = []
var motion_unit: int = -1
var motion_path: Array[Vector2i] = []
var motion_ghost: Dictionary = {}
var motion_tween: Tween
var flash_tween: Tween
var combat: Dictionary = {}
var casting_pose: Dictionary = {}
var action_duration: float = 0.0
var presentation_remaining: float = 0.0
var motion_progress: float = 1.0:
	set(value):
		motion_progress = value
		queue_redraw()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	font = get_theme_default_font()
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	resized.connect(func() -> void: _clamp_pan(); queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_exited.connect(func() -> void:
		hover_cell = Vector2i(-1, -1)
		cell_hovered.emit(hover_cell)
		queue_redraw())

func _process(delta: float) -> void:
	if not reduced_motion: visual_time += delta
	if order_focus_left > 0:
		order_focus_left -= delta
		if order_focus_left <= 0: _clear_order_focus()
		if not reduced_motion or order_focus_left == 0: queue_redraw()
	redraw_clock += delta
	presentation_remaining = maxf(0, presentation_remaining - delta)
	if not combat.is_empty():
		combat.age += delta
		if combat.age >= combat.duration: combat.clear()
		queue_redraw()
	if not casting_pose.is_empty():
		casting_pose.age += delta
		if casting_pose.age >= casting_pose.duration: casting_pose.clear()
		queue_redraw()
	if not effects.is_empty():
		for index: int in range(effects.size() - 1, -1, -1):
			var waiting: bool = effects[index].age < 0 and effects[index].get("sprung",false)
			effects[index].age += delta
			if waiting and effects[index].age >= 0: trap_contact.emit()
			if effects[index].age >= effects[index].duration: effects.remove_at(index)
		queue_redraw()
	if not reduced_motion and battle != null and (battle.weather != "clear" or battle.map_definition.theme in ["river", "harbor"]) and redraw_clock > 0.05:
		redraw_clock = 0.0
		queue_redraw()

func _refresh_enemy_reach() -> void:
	enemy_reach = EnemyReach.project(battle, 1) if enemy_reach_visible else {}
	queue_redraw()

func enemy_reach_text(cell: Vector2i) -> String:
	if not enemy_reach_visible or battle == null or battle.winner != -1: return ""
	return EnemyReach.describe(battle, enemy_reach, cell)

func grid_rect() -> Rect2:
	if battle == null: return Rect2()
	var cell_size: float = floorf(minf((size.x - 60.0) / battle.width, (size.y - 38.0) / battle.height)) * zoom
	if cell_size <= 0: return Rect2()
	var extent := Vector2(cell_size * battle.width, cell_size * battle.height)
	return Rect2((size - extent) / 2 + Vector2(8, 7) + pan, extent)

func fit_map() -> void:
	zoom = 1.0
	pan = Vector2.ZERO
	dragging = false
	view_changed.emit(zoom)
	queue_redraw()

func zoom_at(point: Vector2, factor: float) -> void:
	if battle == null: return
	var before: Rect2 = grid_rect()
	var coordinate: Vector2 = (point - before.position) / (before.size.x / battle.width)
	zoom = clampf(zoom * factor, 1.0, 2.8)
	var after: Rect2 = grid_rect()
	pan += point - after.position - coordinate * (after.size.x / battle.width)
	_clamp_pan()
	view_changed.emit(zoom)
	queue_redraw()

func pan_by(offset: Vector2) -> void:
	pan += offset
	_clamp_pan()
	queue_redraw()

func _clamp_pan() -> void:
	if battle == null: return
	var limit: Vector2 = ((grid_rect().size - size + Vector2(60, 44)) / 2).max(Vector2.ZERO)
	pan = pan.clamp(-limit, limit)

func reveal_cell(cell: Vector2i) -> void:
	var at: Vector2 = cell_center(cell)
	var inset := Vector2(35, 35)
	var destination: Vector2 = at.clamp(inset, size - inset)
	pan_by(destination - at)

func focus_order_cell(cell: Vector2i) -> void:
	if battle == null or not battle.inside(cell) or not grid_rect().has_area(): return
	# A camera hint only. Do not move the player's keyboard cursor or start an action.
	if zoom > 1.0: pan_by(size * 0.5 - cell_center(cell))
	order_focus_cell = cell
	order_focus_left = ORDER_FOCUS_TIME
	queue_redraw()

func _clear_order_focus() -> void:
	order_focus_cell = Vector2i(-1, -1)
	order_focus_left = 0.0

func cell_center(cell: Vector2i) -> Vector2:
	var grid: Rect2 = grid_rect()
	return grid.position + (Vector2(cell) + Vector2(0.5, 0.5)) * (grid.size.x / battle.width)

func cell_from_point(point: Vector2) -> Vector2i:
	var grid: Rect2 = grid_rect()
	if not grid.has_point(point): return Vector2i(-1, -1)
	return Vector2i((point - grid.position) / (grid.size.x / battle.width))

func flash(cell: Vector2i) -> void:
	if flash_tween != null and flash_tween.is_valid(): flash_tween.kill()
	flash_cell = cell
	flash_alpha = 0.18 if reduced_motion else 0.7
	flash_tween = create_tween()
	flash_tween.tween_property(self, "flash_alpha", 0.0, 0.4)

func set_reduced_motion(value: bool) -> void:
	if reduced_motion == value: return
	reduced_motion = value
	reset_effects()
	queue_redraw()

func reset_effects() -> void:
	_clear_order_focus()
	if motion_tween != null and motion_tween.is_valid(): motion_tween.kill()
	if flash_tween != null and flash_tween.is_valid(): flash_tween.kill()
	effects.clear()
	combat.clear()
	casting_pose.clear()
	action_duration = 0.0
	presentation_remaining = 0.0
	predicted_losses.clear()
	fall_changes = []
	fall_blast.clear()
	predicted_gains.clear()
	predicted_area.clear()
	motion_unit = -1
	motion_ghost.clear()
	motion_progress = 1.0
	flash_alpha = 0.0
	last_cell = Vector2i(-1, -1)

func is_presenting() -> bool:
	return presentation_remaining > 0

func present_action(before: Array, action: Dictionary, path: Array[Vector2i]) -> void:
	combat.clear()
	casting_pose.clear()
	motion_ghost.clear()
	action_duration = 0.0
	var effect_kind: String = action.get("effect_kind", "")
	var style := CastArt.style_for(action)
	var casts := not style.is_empty()
	var travel_time := minf(0.42, 0.14 + path.size()*0.04) if path.size() >= 2 else 0.0
	var step_trap := battle.last_trap_events.any(func(event: Dictionary) -> bool: return event.triggered and event.trigger == "step")
	var forecast: Dictionary = action.get("combat", {})
	if not forecast.is_empty():
		var actors: Dictionary = {}
		for old: Dictionary in before: actors[old.id] = old
		if actors.has(action.unit_id) and actors.has(forecast.defender_id):
			var reply: bool = forecast.counter_damage > 0 or forecast.get("retort_damage", 0) > 0
			action_duration = 0.40 if reduced_motion else (1.0 if reply else 0.66)
			combat = {"attacker": actors[action.unit_id], "defender": actors[forecast.defender_id],
				"protected": actors[forecast.protected_id], "forecast": forecast, "precision": style == "shot_cast", "age": 0.0, "duration": action_duration}
	var pose_action: bool = action.type == "hero" or (action.type == "unit_skill" and action.get("unit_kind", "") != "cavalry") or (action.type == "play" and action.get("card_type", "") in ["spell", "environment"])
	if not reduced_motion and pose_action and combat.is_empty() and action.has("visual_caster_id"):
		var caster: Dictionary = battle.get_unit(int(action.visual_caster_id))
		if not caster.is_empty():
			var kind: String = battle.hero(caster.side).portrait if caster.kind == "commander" else str(caster.kind)
			var target: Vector2i = action.get("target", caster.pos)
			casting_pose = {"unit_id": caster.id, "age": 0.0, "duration": 0.72, "brace": kind in ["sword", "spear", "warden"], "facing": float(target.x - caster.pos.x) if battle.inside(target) else 1.0}
			action_duration = maxf(action_duration, 0.72)
	var previous_ids: Dictionary = {}
	var recipients: Array[Vector2i] = []
	var struck: Array[Vector2i] = []
	var hammer_due: bool = battle.last_order_event.get("card_id", "") == "hollow_hammer"
	for old: Dictionary in before:
		var delay: float = 0.32 if casts and not reduced_motion else 0.0
		if not reduced_motion and style == "fire_area":
			delay = 0.82*CastArt.volley_contact(old.pos,action.target)
		var order_hit: bool = not battle.last_order_event.is_empty() and not battle.last_order_event.support and battle.last_order_event.impacts.has(old.pos)
		if order_hit and not reduced_motion:
			delay = CastArt.hammer_contact(old.pos,battle.last_order_event.pos) if hammer_due else 0.80*CastArt.volley_contact(old.pos,battle.last_order_event.pos)-0.31
		if not combat.is_empty(): delay = 0.72 if old.id == combat.attacker.id else (0.35 if old.id == combat.defender.id else 0.0)
		if not reduced_motion and step_trap and old.id == int(action.get("unit_id",-1)): delay = travel_time
		previous_ids[old.id] = true
		var current: Dictionary = battle.get_unit(old.id)
		if current.is_empty():
			struck.append(old.pos)
			var death_cell: Vector2i = old.pos
			if (casts or order_hit) and not reduced_motion and combat.is_empty() and not (old.id == int(action.get("unit_id",-1)) and path.size() >= 2):
				effects.append({"kind":"departing", "actor":old, "cell":old.pos, "age":0.0, "duration":delay})
			if old.id == int(action.get("unit_id", -1)) and path.size() >= 2:
				death_cell = path.back()
				delay = travel_time
				motion_ghost = old.duplicate(true)
			if action.get("spell_effect", "") == "recall" and action.target == old.pos:
				_effect("spawn", old.pos, "返回手牌", BLUE, 0.8, delay)
			else: _effect("burst", death_cell, "击破", RED, 0.8, delay)
			continue
		var hp_delta: int = int(current.hp) - int(old.hp)
		var shield_delta: int = int(current.shield) - int(old.shield)
		if hp_delta < 0 or shield_delta < 0: struck.append(current.pos)
		if int(current.get("rooted_turns", 0)) > int(old.get("rooted_turns", 0)):
			_effect("spawn", current.pos, "定身", Color("a5cfed"), 0.9, delay)
		if hp_delta > 0 or shield_delta > 0 or current.rooted_turns > old.rooted_turns: recipients.append(current.pos)
		if action.get("spell_effect", "") in ["onslaught", "formation"] and old.attacked and not current.attacked:
			_effect("spawn", current.pos, "追击", GOLD, 0.8)
		if old.moved and not current.moved and (action.get("spell_effect", "") == "formation" or action.get("card_type", "") == "unit"):
			_effect("spawn", current.pos, "恢复移动", BLUE, 0.8)
		if current.rooted_turns == 0 and old.rooted_turns > 0 and (action.get("spell_effect", "") in ["formation", "pullback"] or action.get("card_type", "") == "unit"):
			_effect("spawn", current.pos, "解除定身", BLUE, 0.8)
		if current.pos != old.pos and action.type != "move" and not (action.type == "unit_skill" and action.get("unit_kind") == "cavalry"):
			var transition: String = {"exchange": "换位", "pullback": "牵回"}.get(action.get("spell_effect", ""), "击退")
			_effect("spawn", current.pos, transition, BLUE, 0.7)
		if hp_delta < 0: _effect("hit", current.pos, str(hp_delta), RED, 0.75, delay)
		elif hp_delta > 0: _effect("heal", current.pos, "+%d" % hp_delta, BLUE, 0.8, delay)
		if shield_delta != 0:
			_effect("shield", current.pos, ("+%d盾" if shield_delta > 0 else "%d盾") % shield_delta, GOLD, 0.9, delay)
	for current: Dictionary in battle.units:
		if not previous_ids.has(current.id):
			var arrival: String = "返场" if action.get("spell_effect", "") == "redeploy" else ("先遣" if battle.can_vanguard_move(current) else "增援")
			_effect("spawn", current.pos, arrival, BLUE if current.side == 0 else RED, 0.7)
	if not reduced_motion and (action.type == "move" or action.get("unit_kind", "") == "cavalry") and path.size() >= 2:
		if motion_tween != null and motion_tween.is_valid(): motion_tween.kill()
		motion_unit = int(action.unit_id)
		motion_path = path
		motion_progress = 0.0
		motion_tween = create_tween()
		motion_tween.tween_property(self, "motion_progress", 1.0, travel_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		action_duration = travel_time
	if not combat.is_empty():
		var attacker: Dictionary = combat.attacker
		var defender: Dictionary = combat.defender
		if battle.ADVANTAGE.get(attacker.kind, "") == defender.kind: _effect("hit", defender.pos, "克制 +2", GOLD, 0.7, 0.40)
		if forecast.intercepted: _effect("shield", defender.pos, "援护", BLUE, 0.7, 0.12)
		if forecast.counter_damage > 0:
			_effect("shield", defender.pos, "反击", GOLD, 0.6, 0.55)
			if battle.ADVANTAGE.get(defender.kind, "") == attacker.kind: _effect("hit", attacker.pos, "反击克制 +2", RED, 0.65, 0.76)
		if forecast.get("retort_damage", 0) > 0: _effect("hit", attacker.pos, "反刺", Color("c6a6ff"), 0.72, 0.76)
	if casts:
		var origin: Vector2i = action.visual_origin
		var landing: Vector2i = action.get("target", origin)
		if not battle.inside(landing): landing = origin
		if not combat.is_empty(): landing = combat.defender.pos
		if action.get("unit_kind", "") == "cavalry" and not path.is_empty(): landing = path.back()
		var cells: Array[Vector2i] = []
		cells.assign(action.get("affected_cells", [landing]))
		if effect_kind == "area" and not action.has("affected_cells"):
			for direction: Vector2i in battle.DIRECTIONS:
				if battle.inside(landing + direction): cells.append(landing + direction)
		var guard: bool = action.type == "unit_skill" and action.get("unit_kind", "") == "spear"
		var signature: int = CastArt.COMMANDER_SIGNATURES.get(effect_kind, -1) if action.type == "hero" else -1
		if action.get("card_type") == "unit":
			var arrival: Dictionary = battle.unit_at(landing)
			guard = arrival.get("guarding", false) and not previous_ids.has(arrival.get("id", -1))
		if guard:
			signature = CastArt.Signature.GUARD
			style = "ward_cast"
		if action.has("trap_trigger"):
			signature = CastArt.Signature.MOORING if action.trap_trigger == "step" else CastArt.Signature.COUNTER
		if guard or effect_kind == "renewal":
			var actor: Dictionary = battle.unit_at(landing) if guard else battle.get_unit(int(action.visual_caster_id))
			var reach: int = 1 if guard else battle.hero_cast_range(actor.side)
			for ally: Dictionary in battle.units:
				if ally.side == actor.side and ally.pos != landing and battle.distance(landing,ally.pos) <= reach: cells.append(ally.pos)
		var color: Color = action.get("cast_color", CastArt.STYLES[style][1])
		var caption := ""
		match style:
			"weather_cast":
				color = CastArt.WEATHER.get(battle.weather, color)
				if battle.weather == "clear":
					var previous: String = action.get("previous_weather", "clear")
					caption = "晴朗" if previous == "clear" else "%s散去 · 恢复晴朗" % battle.WEATHER[previous].name
				else:
					caption = "%s · 全场 %d 个行动回合" % [battle.WEATHER[battle.weather].name, battle.weather_remaining]
			"signal_cast": caption = "标记 %d 格 · 下次己方回合生效" % cells.size()
			"works_cast": caption = "改建 %d 格" % cells.size()
		var duration: float = 0.46 if reduced_motion else 0.82
		effects.append({"kind": style, "cell": landing, "from": origin, "cells": cells, "text": "", "color": color,
			"title":action.get("cast_title",""), "caption":caption, "portrait":action.get("cast_art",""), "cost":action.get("cast_cost",-1),
			"stroke":CastArt.field_stroke(action, style), "recipients":recipients, "route":path, "rider":action.get("unit_id",-1),
			"guard":guard, "signature":signature, "martial":action.has("cast_color"), "struck":struck,
			"weather":battle.weather, "previous_weather":action.get("previous_weather","clear"), "age":0.0, "duration":duration})
		action_duration = maxf(action_duration, duration)
	if action.type == "unit_skill" and action.get("unit_kind", "") == "spear": _effect("shield", action.target, "援护展开", BLUE, 0.85)
	if action.get("card_type", "") == "trap" and battle.inside(action.target): _effect("shield", action.target, "伏设", Color("b5a0ed"), 0.8)
	if action.get("spell_effect", "") == "reveal_traps": _effect("shield", action.target, "寻痕", Color("b5a0ed"), 0.8)
	if action.get("spell_effect", "") == "scheduled": _effect("shield", action.target, "军令已标记", GOLD, 0.85)
	if not battle.last_order_event.is_empty():
		var order: Dictionary = battle.last_order_event
		var order_color: Color = BLUE if order.support else Color("f9b36a")
		if not hammer_due: _effect("burst", order.pos, str(order.name), order_color, 1.15)
		var card: Dictionary = battle.definition(order.card_id)
		effects.append({"kind": "heal_cast" if order.support else "fire_area", "cell": order.pos,
			"from":order.pos, "cells":order.cells, "struck":order.impacts, "recipients":order.impacts,
			"stroke":CastArt.Stroke.LEAVES if order.support else -1, "martial":not card.get("fire",false),
			"title":order.name+" · 生效", "caption":order.result, "portrait":order.card_id, "text":"", "color":order_color,
			"hammer":hammer_due, "age":0.0 if reduced_motion or hammer_due else 0.31,
			"duration":0.46 if reduced_motion else (CastArt.HAMMER_DURATION if hammer_due else 0.80)})
	for event: Dictionary in battle.last_trap_events:
		if battle.inside(event.cell):
			var reveal_delay := 0.0
			if event.triggered and not reduced_motion:
				if event.trigger == "step" and path.size() >= 2:
					var step := path.find(event.cell)
					# Invert the movement tween so intermediate traps snap as the rider crosses them.
					var fraction := clampf(float(step)/(path.size()-1),0,1)
					reveal_delay = travel_time*acos(1.0-2.0*fraction)/PI
				else: reveal_delay = 0.35 if not combat.is_empty() else 0.32
			_effect("burst", event.cell, event.name + " · " + event.reason, Color("c6a6ff"), 1.05, reveal_delay)
			if event.triggered:
				if reveal_delay == 0.0: trap_contact.emit()
				var signature: int = CastArt.Signature.MOORING if event.trigger == "step" else CastArt.Signature.COUNTER
				effects.append({"kind":"snare_cast", "cell":event.cell, "from":event.cell, "cells":[event.cell], "text":"",
					"signature":signature, "sprung":true, "color":Color("c6a6ff"), "age":-reveal_delay, "duration":0.46 if reduced_motion else 0.55})
	presentation_remaining = action_duration
	for effect: Dictionary in effects: presentation_remaining = maxf(presentation_remaining, float(effect.duration) - float(effect.age))
	queue_redraw()

func _effect(kind: String, cell: Vector2i, value: String, color: Color, duration: float, delay: float = 0.0) -> void:
	if reduced_motion:
		delay = 0.0
		duration = minf(duration, 0.52)
	effects.append({"kind": kind, "cell": cell, "text": value, "color": color, "age": -delay, "duration": duration})

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if dragging:
			pan_by(event.relative)
			accept_event()
			return
		keyboard_active = false
		var cell: Vector2i = cell_from_point(event.position)
		if cell != hover_cell:
			hover_cell = cell
			cell_hovered.emit(cell)
			queue_redraw()
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE or (event.button_index == MOUSE_BUTTON_LEFT and (event.alt_pressed or dragging)):
			dragging = event.pressed
			mouse_default_cursor_shape = Control.CURSOR_DRAG if dragging else Control.CURSOR_POINTING_HAND
			accept_event()
			return
		if not event.pressed: return
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom_at(event.position, 1.18 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18)
			accept_event()
			return
		var cell: Vector2i = cell_from_point(event.position)
		if cell.x >= 0:
			grab_focus()
			keyboard_cell = cell
			cell_clicked.emit(cell, event.button_index)
			accept_event()
	if event is InputEventKey and event.pressed and not event.echo:
		var direction := Vector2i.ZERO
		match event.keycode:
			KEY_LEFT: direction = Vector2i.LEFT
			KEY_RIGHT: direction = Vector2i.RIGHT
			KEY_UP: direction = Vector2i.UP
			KEY_DOWN: direction = Vector2i.DOWN
			KEY_ENTER, KEY_KP_ENTER:
				cell_clicked.emit(keyboard_cell, MOUSE_BUTTON_LEFT)
				accept_event()
		if direction != Vector2i.ZERO:
			keyboard_active = true
			keyboard_cell = (keyboard_cell + direction).clamp(Vector2i.ZERO, Vector2i(battle.width - 1, battle.height - 1))
			reveal_cell(keyboard_cell)
			hover_cell = keyboard_cell
			cell_hovered.emit(hover_cell)
			queue_redraw()
			accept_event()

func _draw_council(grid: Rect2) -> void:
	var id: String = str(battle.map_definition.id).trim_prefix("classic_")
	var scene := Art.get_texture(COUNCIL_VIEWS.get(id, "home-camp-v067"))
	if scene == null: return
	var bounds := Rect2(Vector2.ZERO, size)
	Art.draw_cover(self, scene, bounds, Vector2(0.5, 0.42))
	draw_rect(bounds, Color("08182b99"))
	# Darken the coordinate gutters independently of the map's current pan.
	draw_rect(grid.grow_individual(39, 29, 15, 16), Color("081725d9"))

func _draw() -> void:
	if battle == null or font == null: return
	var grid: Rect2 = grid_rect()
	if not grid.has_area(): return
	if council_view: _draw_council(grid)
	var tile: float = grid.size.x / battle.width
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("101e23")
	frame.border_color = Color("ae9769") if council_view else Color("465553")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(10)
	frame.shadow_color = Color(0, 0, 0, 0.3)
	frame.shadow_size = 12
	frame.draw(get_canvas_item(), grid.grow(10))
	for x: int in range(battle.width):
		_text(String.chr(65 + x), Vector2(grid.position.x + tile * (x + 0.5), grid.position.y - 17), 12, Color("cfbf9b"))
	for y: int in range(battle.height):
		_text(str(battle.height - y), Vector2(grid.position.x - 25, grid.position.y + tile * (y + 0.5) + 5), 12, Color("cfbf9b"))
	var painted: bool = Painted.draw_map(self, battle, grid)
	if not painted:
		for y: int in range(battle.height):
			for x: int in range(battle.width):
				var ground_cell := Vector2i(x, y)
				var ground_rect := Rect2(grid.position + Vector2(x, y) * tile, Vector2.ONE * tile)
				Landscape.draw_ground(self, battle, ground_cell, ground_rect, visual_time)
	else:
		Painted.draw_water_motion(self, battle, grid, visual_time)
	var focus_id := -1
	if enemy_reach_visible:
		var hovered := battle.unit_at(hover_cell)
		if not hovered.is_empty() and hovered.side == 1: focus_id = hovered.id
	for y: int in range(battle.height):
		for x: int in range(battle.width):
			var cell := Vector2i(x, y)
			var rect := Rect2(grid.position + Vector2(x, y) * tile, Vector2.ONE * tile)
			_draw_terrain(cell, rect, painted)
			if enemy_reach.has(cell): _draw_enemy_reach(cell, rect, focus_id)
			if cast_reach.has(cell):
				draw_rect(rect.grow(-1), Color("7adfc337") if healing_preview else Color(0.34, 0.61, 0.90, 0.12))
				if healing_preview:
					for direction: Vector2i in battle.DIRECTIONS:
						if cast_reach.has(cell + direction): continue
						var edge := rect.get_center() + Vector2(direction) * tile * 0.48
						var half := Vector2(direction).orthogonal() * tile * 0.44
						draw_line(edge - half, edge + half, Color("174339"), 4.0)
						draw_line(edge - half, edge + half, Color("a6f6d9"), 1.8)
			if deploy.has(cell):
				draw_rect(rect.grow(-3), Color(BLUE, 0.24))
				draw_rect(rect.grow(-4), Color(BLUE, 0.95), false, 2)
				var center: Vector2 = rect.get_center()
				draw_line(center - Vector2(6, 0), center + Vector2(6, 0), BLUE, 1.6)
				draw_line(center - Vector2(0, 6), center + Vector2(0, 6), BLUE, 1.6)
			if moves.has(cell):
				draw_rect(rect.grow(-3), Color("#283f5888"))
				draw_circle(rect.get_center(), 4, Color("81b6db"))
			var spell_center: bool = spell_targets.has(cell)
			if attacks.has(cell) or (spell_center and predicted_area.is_empty()):
				var rim := GOLD if healing_preview else RED
				draw_rect(rect.grow(-3), Color(rim, 0.14))
				draw_rect(rect.grow(-4), rim, false, 1.6)
			elif spell_center and cell != hover_cell and not predicted_area.has(cell):
				draw_circle(rect.get_center(), tile * 0.055, Color("d2e6e0"))
			if predicted_area.has(cell):
				draw_rect(rect.grow(-5), Color(predicted_area_color, 0.19))
				draw_rect(rect.grow(-7), Color(predicted_area_color, 0.88), false, 2.2)
			if spell_center and cell == hover_cell and not predicted_area.is_empty():
				draw_rect(rect.grow(-2), GOLD, false, 2.0)
			if cell == training_target:
				draw_rect(rect.grow(-2), Color("181d24"), false, 5)
				draw_rect(rect.grow(-2), Color("ffdf86"), false, 3)
			if cell == last_cell:
				draw_line(rect.position + Vector2(6, tile - 5), rect.position + Vector2(tile - 6, tile - 5), Color(GOLD, 0.65), 2)
			if cell == flash_cell and flash_alpha > 0:
				draw_rect(rect.grow(-2), Color(GOLD, flash_alpha))
	# One enclosing rim separates the blast from the spell's target squares.
	for cell: Vector2i in fall_blast:
		var center := cell_center(cell)
		var half := tile * 0.5
		draw_rect(Rect2(center - Vector2.ONE * half, Vector2.ONE * tile), Color("de503034"))
		for direction: Vector2i in battle.DIRECTIONS:
			if fall_blast.has(cell + direction): continue
			var edge := center + Vector2(direction) * half
			var offset := Vector2(direction).orthogonal() * half
			draw_line(edge - offset, edge + offset, Color("501e21cc"), 4)
			draw_line(edge - offset, edge + offset, Color("ffab81"), 2)
	for order: Dictionary in battle.pending_orders:
		var order_color: Color = BLUE if order.side == 0 else RED
		for covered: Vector2i in battle.Orders.footprint(battle, order):
			var area := Rect2(grid.position + Vector2(covered) * tile, Vector2.ONE * tile)
			draw_rect(area.grow(-4.0 - float(order.side) * 3.0), Color(order_color, 0.14))
			draw_rect(area.grow(-5.0 - float(order.side) * 3.0), Color(order_color, 0.88), false, 2.0)
	# Paint orders above terrain overlays but below traps, troops and their health bars.
	if not battle.objective.is_empty():
		for index: int in range(battle.objective.cells.size()):
			var cell := battle.ControlObjective.position(battle.objective.cells[index])
			_draw_objective_cell(Rect2(grid.position + Vector2(cell) * tile, Vector2.ONE * tile), cell, index)
	if order_focus_left > 0:
		_draw_order_focus(Rect2(grid.position + Vector2(order_focus_cell) * tile, Vector2.ONE * tile))
	if training_route.size() > 1:
		for index: int in range(1, training_route.size()):
			var start: Vector2 = cell_center(training_route[index - 1])
			var end: Vector2 = cell_center(training_route[index])
			var direction := (end - start).normalized()
			var point := start.lerp(end, 0.63)
			var wing := direction.orthogonal() * tile * 0.09
			draw_dashed_line(start, end, Color("f7c29d"), 2.0, tile * 0.13, true)
			draw_colored_polygon(PackedVector2Array([point + direction * tile * 0.12, point + wing, point - wing]), Color("fff0c2"))
	if selected_unit != -1 and moves.has(hover_cell):
		var selected: Dictionary = battle.get_unit(selected_unit)
		if not selected.is_empty():
			var path: Array[Vector2i] = battle.movement_path(selected, hover_cell)
			var points := PackedVector2Array()
			for step: Vector2i in path: points.append(cell_center(step))
			if points.size() >= 2: draw_polyline(points, Color("abcce5"), 2.5, true)
	for trap: Dictionary in battle.visible_traps(0):
		var at: Vector2 = cell_center(trap.pos) + Vector2(tile * 0.29, -tile * 0.30)
		draw_circle(at, 10, Color("29203f"))
		draw_arc(at, 10, 0, TAU, 24, Color("c6a6ff"), 1.5, true)
		_text("伏", at + Vector2(0, 4), 12, Color("d8c6ff"))
	for effect: Dictionary in effects:
		if effect.kind == "departing":
			_draw_unit(effect.actor, cell_center(effect.cell), tile)
	for unit: Dictionary in battle.units:
		if not reduced_motion and not combat.is_empty() and unit.id in [combat.attacker.id, combat.defender.id]: continue
		var at: Vector2 = cell_center(unit.pos)
		if unit.id == motion_unit and motion_progress < 1.0 and motion_path.size() > 1:
			var progress: float = motion_progress * (motion_path.size() - 1)
			var segment: int = mini(motion_path.size() - 2, int(progress))
			at = cell_center(motion_path[segment]).lerp(cell_center(motion_path[segment + 1]), progress - segment)
		_draw_unit(unit, at, tile, 1.0, cast_pose(unit.id), float(casting_pose.get("facing", 1.0)))
	for order: Dictionary in battle.pending_orders:
		var order_color: Color = BLUE if order.side == 0 else RED
		var badge: Vector2 = cell_center(order.pos) + Vector2(tile * (-0.29 if order.side == 0 else 0.29), tile * 0.29)
		draw_circle(badge, 10, Color("182128"))
		draw_arc(badge, 10, 0, TAU, 24, order_color, 1.8, true)
		var support: bool = battle.definition(order.card.card_id).target_side == "ally"
		_text("援" if support else "击", badge + Vector2(0, 4), 12, order_color)
	if not motion_ghost.is_empty() and motion_progress < 1.0 and motion_path.size() > 1:
		var progress: float = motion_progress * (motion_path.size() - 1)
		var segment: int = mini(motion_path.size() - 2, int(progress))
		var at: Vector2 = cell_center(motion_path[segment]).lerp(cell_center(motion_path[segment + 1]), progress - segment)
		_draw_unit(motion_ghost, at, tile)
	if not reduced_motion and not combat.is_empty(): _draw_combat(tile)
	_draw_guard_links()
	if not reduced_motion: _draw_weather(grid)
	_draw_effects(tile)
	for delta: Dictionary in fall_changes:
		var danger: bool = delta.hp_after == 0
		var ink := Color("ff8777") if danger or delta.net_loss > 0 else Color("8eddd8")
		var point := cell_center(delta.position)
		draw_rect(Rect2(point - Vector2.ONE * tile * 0.5, Vector2.ONE * tile).grow(-2), ink, false, 2.4)
		if danger:
			var badge := point + Vector2(tile * 0.29, -tile * 0.29)
			draw_circle(badge, 10, Color("751f23"))
			draw_arc(badge, 10, 0, TAU, 24, ink, 1.6, true)
			_text("危", badge + Vector2(0, 4), 12, Color.WHITE)
	if healing_preview:
		for unit: Dictionary in battle.units:
			var amount: int = predicted_gains.get(unit.id, {}).get("heal", 0)
			if amount <= 0: continue
			var spot := cell_center(unit.pos) + Vector2(tile * 0.25, -tile * 0.31)
			var radius := clampf(tile * 0.18, 9, 14)
			draw_circle(spot, radius, Color("102e30"))
			draw_arc(spot, radius, 0, TAU, 24, Color("a6f6d9"), 1.6, true)
			_text("+%d" % amount, spot + Vector2(0, 4), clampi(int(radius * 1.16), 11, 15), Color("b5ffdc"))
	if battle.inside(hover_cell):
		var rect := Rect2(grid.position + Vector2(hover_cell) * tile, Vector2.ONE * tile)
		draw_rect(rect.grow(-2), Color("e4dfc8"), false, 2)
	if keyboard_active and has_focus():
		var rect := Rect2(grid.position + Vector2(keyboard_cell) * tile, Vector2.ONE * tile)
		draw_rect(rect.grow(-6), GOLD, false, 2)

func _draw_enemy_reach(cell: Vector2i, rect: Rect2, focus_id: int) -> void:
	var level := EnemyReach.level(enemy_reach, cell, focus_id)
	if level == 0: return
	var direct := level == 2
	var ink := Color("ff978e") if direct else Color("ffc784")
	var shadow := Color("44262a")
	var tile := rect.size.x
	draw_rect(rect, Color("99384e40") if direct else Color("c77b4621"))
	var corners := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	var normals: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for index: int in range(4):
		if EnemyReach.level(enemy_reach, cell + normals[index], focus_id) >= level: continue
		var a := corners[index]
		var b := corners[(index + 1) % 4]
		draw_line(a, b, shadow, 3.6, true)
		if direct: draw_line(a, b, ink, 2.3, true)
		else: draw_dashed_line(a, b, ink, 1.8, maxf(3.0, tile * 0.13), true)
	var tip := rect.position + rect.size * Vector2(0.12, 0.22)
	for tooth: int in range(level):
		var start := tip + Vector2(tile * 0.11 * tooth, 0)
		var mark := PackedVector2Array([start, start + Vector2(tile * 0.055, -tile * 0.085), start + Vector2(tile * 0.11, 0)])
		draw_polyline(mark, shadow, 3.8, true)
		draw_polyline(mark, ink, 1.8, true)

func _draw_objective_cell(rect: Rect2, cell: Vector2i, index: int) -> void:
	var goal := battle.objective
	var relay := battle.ControlObjective.is_relay(goal)
	var escort := battle.ControlObjective.is_escort(goal)
	var done: bool = goal.streak >= goal.required or (relay and index < goal.streak)
	var later: bool = relay and index > goal.streak
	var label: String = "守"
	if relay: label = str(index + 1)
	elif escort: label = "撤"
	elif battle.map_definition.id == "northbank": label = "量" if cell.x == 5 else "装"
	elif battle.map_definition.id == "spillway": label = "量" if cell.x == 5 else "闸"
	var accent := ORDER_GILT
	var silk := Color("80363a")
	if done or escort:
		accent = Color("96f4d5")
		silk = Color("135051")
	elif later:
		accent = Color("d3e1ed")
		silk = Color("354564")
	var tile := rect.size.x
	var frame := rect.grow(-2.0)
	var target := moves.has(cell) or deploy.has(cell) or spell_targets.has(cell) or attacks.has(cell)
	draw_rect(frame, Color(accent, 0.08 if later or done else 0.18))
	if later:
		draw_rect(frame, Color(ORDER_INK, 0.78), false, 3.0)
		var corners := [frame.position, Vector2(frame.end.x, frame.position.y), frame.end, Vector2(frame.position.x, frame.end.y)]
		for i: int in range(4):
			draw_dashed_line(corners[i], corners[(i + 1) % 4], accent, 1.5, maxf(4, tile * 0.12))
	else:
		draw_rect(frame, ORDER_INK, false, 4)
		draw_rect(frame, accent, false, 2)
		if not done and not target: draw_rect(frame.grow(-3), Color(accent, 0.75), false, 1)
	var raise_pin := target or not battle.unit_at(cell).is_empty()
	var radius := clampf(tile * 0.25, 10, 18)
	if later or done or raise_pin: radius *= 0.86
	var pin := Vector2(rect.get_center().x, rect.position.y + radius * 0.88)
	if raise_pin:
		# Clear the piece, move dot or deployment cross. Use the right seam in a packed formation.
		if rect.position.y > 2.0 * radius and battle.unit_at(cell + Vector2i.UP).is_empty():
			pin.y = rect.position.y - radius * 0.8
		else:
			pin.x = rect.end.x - radius * 0.16
	_draw_order_pennant(pin.round(), radius, label, accent, silk, done)

func _draw_order_pennant(at: Vector2, r: float, label: String, rim: Color, silk: Color, done: bool) -> void:
	var crest := PackedVector2Array()
	for point: Vector2 in [Vector2(-1, -0.88), Vector2(1, -0.88), Vector2(0.87, 0.59), Vector2(0, 1.14), Vector2(-0.87, 0.59), Vector2(-1, -0.88)]:
		crest.append(at + point * r)
	draw_colored_polygon(crest, silk)
	draw_polyline(crest, ORDER_INK, 4.5, true)
	draw_polyline(crest, rim, 1.6, true)
	for side: int in [-1, 1]:
		var tip := at + Vector2(r * side * 1.08, -r * 0.88)
		draw_circle(tip, 2.5, ORDER_INK)
		draw_circle(tip, 1.6, rim)
	if done:
		var tick := PackedVector2Array([at + Vector2(-0.53, -0.05) * r, at + Vector2(-0.13, 0.36) * r, at + Vector2(0.55, -0.43) * r])
		draw_polyline(tick, Color("eaffeb"), maxf(2.5, r * 0.22), true)
	else:
		var text_size := roundi(r * (1.15 if label.length() > 1 else 1.36))
		_text(label, at + Vector2(0, roundf(text_size * 0.32)), text_size, Color("fff5db"))

func _draw_order_focus(rect: Rect2) -> void:
	var age := ORDER_FOCUS_TIME - order_focus_left
	var settle := 0.0 if reduced_motion else 1.0 - smoothstep(0.0, 0.3, age)
	var opacity := 1.0 if reduced_motion else smoothstep(0, 0.32, order_focus_left)
	var inset := rect.size.x * 0.5 + 4.0 + settle * minf(rect.size.x * 0.24, 14.0)
	var arm := clampf(rect.size.x * 0.28, 10.0, 25.0)
	for sign_xy: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var at := rect.get_center() + sign_xy * inset
		var x := Vector2(-sign_xy.x, 0)
		var y := Vector2(0, -sign_xy.y)
		var bracket := PackedVector2Array([at + x * arm, at + x * 4, at + y * 4, at + y * arm])
		draw_polyline(bracket, Color(ORDER_INK, opacity), 7.0, true)
		draw_polyline(bracket, Color(ORDER_GILT, opacity), 3.5, true)
		draw_polyline(bracket, Color(Color.WHITE, opacity), 1.4, true)

func _draw_terrain(cell: Vector2i, rect: Rect2, painted: bool = false) -> void:
	var ground_type: String = battle.ground(cell)
	if not painted: Landscape.draw_prop(self, ground_type, rect, battle.map_definition.theme, battle.map_definition.id)
	if grid_visible or not painted:
		draw_rect(rect, Color(0.08, 0.17, 0.17, 0.19 if grid_visible else 0.08), false, 1)
	var markers: Dictionary = {"forest": "森", "hill": "丘", "road": "路", "bridge": "桥", "mountain": "山", "ruins": "+", "fort": "堡"}
	if markers.has(ground_type) and (grid_visible or cell == hover_cell or (not painted and ground_type in ["hill", "ruins", "fort"])):
		var badge: Vector2 = rect.position + Vector2(10, 10)
		draw_circle(badge, 8, Color(0.06, 0.15, 0.17, 0.8))
		_text(markers[ground_type], badge + Vector2(0, 4), 11, Color("eee6bc"))

func _draw_weather(grid: Rect2) -> void:
	match battle.weather:
		"rain":
			for drop: int in range(48):
				var x: float = fposmod(drop * 73.7 - visual_time * 28, grid.size.x)
				var y: float = fposmod(drop * 47.1 + visual_time * 185, grid.size.y)
				var start: Vector2 = grid.position + Vector2(x, y)
				draw_line(start, start + Vector2(-4, 12), Color(0.6, 0.8, 0.92, 0.28), 1, true)
		"snow":
			for flake: int in range(42):
				var x: float = fposmod(flake * 91.7 + sin(visual_time + flake) * 10, grid.size.x)
				var y: float = fposmod(flake * 57.9 + visual_time * 22, grid.size.y)
				draw_circle(grid.position + Vector2(x, y), 1 + flake % 2, Color(0.86, 0.94, 0.98, 0.62))
		"fog":
			for band: int in range(6):
				var y: float = grid.position.y + grid.size.y * (band + 0.5) / 6
				draw_rect(Rect2(Vector2(grid.position.x, y), Vector2(grid.size.x, 19)), Color(0.73, 0.82, 0.80, 0.055 + sin(visual_time * 0.4 + band) * 0.012))
		"sun":
			for ray: int in range(4):
				var start: Vector2 = grid.position + Vector2(grid.size.x * (0.45 + ray * 0.13), 0)
				draw_colored_polygon(PackedVector2Array([start, start + Vector2(20, 0), start + Vector2(-120, grid.size.y), start + Vector2(-155, grid.size.y)]), Color(1, 0.83, 0.45, 0.035))
		"tailwind":
			for streak: int in range(16):
				var x: float = fposmod(streak * 71.0 + visual_time * 128, maxf(1, grid.size.x - 38))
				var y: float = grid.size.y * (streak + 0.5) / 16
				var start: Vector2 = grid.position + Vector2(x, y)
				draw_line(start, start + Vector2(30, -5), Color(0.66, 0.94, 0.89, 0.22), 1.4, true)
		"lanterns":
			draw_rect(grid, Color(0.06, 0.10, 0.21, 0.14))
			for lamp: int in range(15):
				var local := Vector2(fposmod(lamp * 101.5, grid.size.x), fposmod(lamp * 69.8 - visual_time * 6.0, grid.size.y))
				draw_circle(grid.position + local, 2.2, Color(1.0, 0.75, 0.36, 0.34 + sin(visual_time + lamp) * 0.13))

func _draw_effects(tile: float) -> void:
	var title_effect: Dictionary = {}
	for effect: Dictionary in effects:
		if effect.age >= 0 and CastArt.STYLES.has(effect.kind):
			CastArt.draw_cast(self,effect,tile)
			if not str(effect.get("title","")).is_empty(): title_effect = effect
	if not title_effect.is_empty(): CastArt.draw_title(self,title_effect)
	for effect: Dictionary in effects:
		if effect.age < 0 or effect.kind == "departing" or CastArt.STYLES.has(effect.kind): continue
		var progress: float = float(effect.age) / float(effect.duration)
		var at: Vector2 = cell_center(effect.cell)
		var color: Color = effect.color
		color.a = 1.0 - progress
		if effect.kind in ["trace", "cast"]:
			var start: Vector2 = cell_center(effect.from)
			_draw_projectile(start, at, progress, "mage", color, tile)
			continue
		if not reduced_motion and effect.kind in ["hit", "burst", "spawn", "heal"]:
			draw_arc(at, tile * (0.14 + progress * 0.37), 0, TAU, 32, Color(color, color.a * 0.7), 2, true)
			for spark: int in range(6):
				var direction: Vector2 = Vector2.from_angle(spark * TAU / 6 + 0.4)
				var point: Vector2 = at + direction * tile * progress * 0.55
				draw_circle(point, 1.3 + (1 - progress), Color(color, color.a * 0.8))
		var offset: float = 12.0 if effect.kind == "shield" else 0.0
		var text_at: Vector2 = at - Vector2(0, 23 + offset + (0 if reduced_motion else progress * 32))
		_text(str(effect.text), text_at + Vector2(1, 1), 17, Color(0.01, 0.03, 0.04, color.a))
		_text(str(effect.text), text_at, 17, color)

func _draw_guard_links() -> void:
	for guard: Dictionary in battle.units:
		if not guard.get("guarding", false) or int(guard.get("rooted_turns", 0)) > 0: continue
		for ally: Dictionary in battle.units:
			if ally.id == guard.id or ally.side != guard.side or battle.distance(guard.pos, ally.pos) != 1: continue
			if selected_unit not in [guard.id, ally.id] and hover_cell not in [guard.pos, ally.pos]: continue
			draw_dashed_line(cell_center(guard.pos), cell_center(ally.pos), Color(BLUE if guard.side == 0 else RED, 0.65), 2.0, 5.0, true)

func _draw_combat(tile: float) -> void:
	var time: float = combat.age
	var attacker: Dictionary = combat.attacker
	var defender: Dictionary = combat.defender
	var a: Vector2 = cell_center(attacker.pos)
	var d: Vector2 = cell_center(defender.pos)
	var guard_offset: Vector2 = Vector2.ZERO
	if combat.forecast.intercepted:
		var arrive: float = clampf(time / 0.15, 0, 1)
		var return_home: float = clampf((time - 0.76) / 0.20, 0, 1)
		guard_offset = (cell_center(combat.protected.pos) - d) * 0.55 * arrive * (1 - return_home)
	var direction: Vector2 = (d + guard_offset - a).normalized()
	var melee: bool = attacker.kind in ["sword", "spear", "cavalry", "commander"] and battle.distance(attacker.pos, defender.pos) <= 2
	var lunge: float = sin(PI * clampf((time - 0.05) / 0.42, 0, 1)) * tile * 0.34 if melee else 0.0
	var return_lunge: float = sin(PI * clampf((time - 0.52) / 0.35, 0, 1)) * tile * 0.28 if combat.forecast.counter_damage > 0 else 0.0
	var shake: float = sin(time * 95.0) * tile * 0.035 * clampf(1 - (time - 0.35) / 0.22, 0, 1) if time >= 0.35 else 0.0
	var defender_at: Vector2 = d + guard_offset - direction * return_lunge + Vector2(shake, 0)
	_draw_combat_actor(attacker, a + direction * lunge, tile, 0.72, direction.x)
	_draw_combat_actor(defender, defender_at, tile, 0.35, -direction.x)
	if time >= 0.12 and time <= 0.35:
		var progress: float = (time - 0.12) / 0.23
		if combat.precision:
			var arrow := a.lerp(defender_at, progress) + Vector2.UP * sin(PI * progress) * tile * 0.14
			CastArt.oriented_stroke(self, CastArt.Stroke.ARROW, arrow, direction, Vector2.ONE*tile*1.32, minf(progress*6.0,1.0))
		elif melee: _draw_slash(defender_at, direction, progress, GOLD, tile)
		else: _draw_projectile(a, defender_at, progress, attacker.kind, GOLD if attacker.kind == "archer" else Color("c6a5ff"), tile)
	if time >= 0.35 and time <= 0.48:
		var progress: float = (time - 0.35) / 0.13
		draw_circle(defender_at, tile * (0.12 + progress * 0.30), Color(1, 0.94, 0.72, 0.42 * (1 - progress)))
		if combat.forecast.intercepted:
			_draw_guard_shield(defender_at - direction * tile * 0.25, tile * 0.25, Color(BLUE, 1 - progress * 0.5))
	if combat.forecast.counter_damage > 0 and time >= 0.55 and time <= 0.72:
		var progress: float = (time - 0.55) / 0.17
		if defender.kind in ["archer", "mage", "healer"]: _draw_projectile(defender_at, a, progress, defender.kind, RED, tile)
		else: _draw_slash(a, -direction, progress, RED, tile)

func combat_pose(unit_id: int) -> int:
	if combat.is_empty(): return -1
	var time: float = combat.age
	if unit_id == combat.attacker.id: return _strike_pose(time, 0.0, 0.12, 0.35, 0.49)
	if unit_id != combat.defender.id: return -1
	if combat.forecast.counter_damage > 0 and time >= 0.50: return _strike_pose(time, 0.50, 0.55, 0.72, 0.90)
	if combat.forecast.intercepted and time < 0.50: return 0
	return -1

func cast_pose(unit_id: int) -> int:
	if casting_pose.is_empty() or unit_id != casting_pose.unit_id: return -1
	if casting_pose.age < 0.0 or casting_pose.age >= casting_pose.duration: return -1
	if casting_pose.brace: return 0 if casting_pose.age < 0.45 else 2
	return _strike_pose(casting_pose.age, 0.0, 0.14, 0.45, casting_pose.duration)

func _strike_pose(time: float, start: float, strike: float, recover: float, finish: float) -> int:
	if time < start or time >= finish: return -1
	if time < strike: return 0
	return 1 if time < recover else 2

func _draw_combat_actor(old: Dictionary, at: Vector2, tile: float, impact: float, facing: float) -> void:
	var current: Dictionary = battle.get_unit(old.id)
	var visible_unit: Dictionary = old if combat.age < impact else current
	var alpha: float = 1.0
	if visible_unit.is_empty():
		visible_unit = old.duplicate()
		visible_unit.hp = 0
		alpha = clampf(1 - (float(combat.age) - impact) / 0.24, 0, 1)
	if alpha > 0: _draw_unit(visible_unit, at, tile, alpha, combat_pose(old.id), facing)

func _draw_slash(at: Vector2, direction: Vector2, progress: float, color: Color, tile: float) -> void:
	var angle: float = direction.angle() + PI
	var radius: float = tile * (0.24 + progress * 0.18)
	var fade: Color = Color(color, sin(PI * progress))
	draw_arc(at, radius, angle - 1.25 + progress * 0.4, angle + 0.5 + progress * 0.4, 18, fade, 4.5, true)
	draw_arc(at, radius * 0.8, angle - 1.1 + progress * 0.4, angle + 0.3 + progress * 0.4, 16, Color(1, 0.98, 0.86, fade.a), 2.0, true)

func _draw_projectile(start: Vector2, end: Vector2, progress: float, kind: String, color: Color, tile: float) -> void:
	var direction: Vector2 = (end - start).normalized()
	var at: Vector2 = start.lerp(end, progress) - Vector2(0, sin(PI * progress) * tile * 0.14)
	var tail: Vector2 = at - direction * tile * 0.28
	draw_line(tail, at, Color(color, 0.45), 5, true)
	if kind == "archer":
		draw_line(tail, at, Color("f3ead0"), 2.0, true)
		var normal: Vector2 = direction.orthogonal() * tile * 0.07
		draw_colored_polygon(PackedVector2Array([at + direction * tile * 0.09, at - direction * tile * 0.06 + normal, at - direction * tile * 0.06 - normal]), Color("fff0c7"))
	else:
		draw_circle(at, tile * 0.12, Color(color, 0.24))
		draw_circle(at, tile * 0.065, color)
		draw_circle(at, tile * 0.029, Color("fff7da"))
		for spark: int in range(3):
			var point: Vector2 = at - direction * (spark + 1) * tile * 0.1 + Vector2(0, sin(progress * 15 + spark) * tile * 0.04)
			draw_circle(point, tile * 0.018, Color(color, 0.6 - spark * 0.15))

func _draw_guard_shield(at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array([at + Vector2(-radius, -radius), at + Vector2(radius, -radius), at + Vector2(radius * 0.8, radius * 0.3), at + Vector2(0, radius), at + Vector2(-radius * 0.8, radius * 0.3), at + Vector2(-radius, -radius)])
	draw_colored_polygon(points, Color(color, color.a * 0.25))
	draw_polyline(points, color, 2.0, true)
	draw_line(at - Vector2(0, radius * 0.55), at + Vector2(0, radius * 0.45), color, 2.0, true)

func _draw_unit(unit: Dictionary, at: Vector2, tile: float, opacity: float = 1.0, pose: int = -1, facing: float = 1.0) -> void:
	var color: Color = BLUE if unit.side == 0 else RED
	var radius: float = minf(tile * 0.31, 25)
	var exhausted: bool = unit.summoning or (unit.attacked and unit.side == battle.active_side)
	var selected: bool = unit.id == selected_unit
	var center: Vector2 = at - Vector2(0, 3)
	var marker := Rect2(at - Vector2(tile * 0.41, tile * 0.40), Vector2(tile * 0.82, tile * 0.78))
	draw_rect(marker, Color(color, 0.09))
	if battle.is_escort_unit(unit.id):
		draw_rect(marker.grow(2), Color("16283b"), false, 4)
		draw_rect(marker.grow(2), GOLD, false, 2)
	for side: int in [-1, 1]:
		var corner: Vector2 = at + Vector2(side * tile * 0.39, tile * 0.36)
		draw_line(corner, corner + Vector2(-side * 9, 0), color, 2, true)
		draw_line(corner, corner - Vector2(0, 8), color, 2, true)
	var sprite_id: String = battle.unit_art_id(unit)
	var direction: float = -1.0 if unit.side == 1 else 1.0
	if pose >= 0 and absf(facing) > 0.05: direction = signf(facing)
	if pose < 0 and sprite_id == "ferry_pikeman" and unit.get("guarding", false): pose = 0
	var sprite: Texture2D = Art.get_texture("sprite_" + sprite_id)
	var action_sprite: Texture2D = Art.get_action_texture(sprite_id, pose)
	if action_sprite != null: sprite = action_sprite
	if sprite != null:
		var height_offset := Vector2(0, -tile * 0.1) if battle.ground(unit.pos) == "hill" else Vector2.ZERO
		var feet: Vector2 = at + height_offset + Vector2(0, tile * 0.24)
		draw_set_transform(feet, 0, Vector2(1, 0.4))
		draw_circle(Vector2(0, 3), tile * 0.31, Color(0.02, 0.06, 0.06, 0.3))
		draw_circle(Vector2.ZERO, tile * 0.29, Color(color, 0.55 if not selected else 0.85))
		draw_arc(Vector2.ZERO, tile * 0.3, 0, TAU, 32, GOLD if unit.kind == "commander" else color, 2.3 if selected else 1.4, true)
		draw_set_transform(Vector2.ZERO)
		var extent: Vector2 = Vector2.ONE * tile * 0.97
		var origin: Vector2 = -Vector2(extent.x / 2, extent.y * 0.60)
		var anchor := at + height_offset
		var angle := 0.0
		var mirror := 1.0
		if action_sprite != null:
			# Measured source regions preserve long weapons; a shared scale and foot pivots avoid stretching or sliding.
			var pixels_to_world: float = tile * Art.action_scale(sprite_id) / sprite.get_height()
			extent = sprite.get_size() * pixels_to_world
			# Match the standing artwork's existing foot baseline, avoiding a jump at pose transitions.
			origin = Vector2(0, tile * 0.37) - Art.action_feet(sprite_id, pose) * pixels_to_world
			mirror = direction
		elif Art.Redrawn.available(sprite_id) or (sprite_id not in Art.UNIT_ORDER and sprite_id not in Art.HERO_ORDER):
			# The illustrated piece keeps its costume through anticipation, contact and recovery.
			# All card-specific standing cels share the same ankle pivot in a 256 px square.
			anchor.y += tile * 0.37
			origin = -Vector2(128, 246) * extent.y / 256.0
			if pose < 0 and unit.id == motion_unit and motion_progress < 1.0 and motion_path.size() >= 2:
				var travel: float = motion_progress * (motion_path.size() - 1)
				var step: int = mini(int(travel), motion_path.size() - 2)
				var stride: Vector2i = motion_path[step + 1] - motion_path[step]
				if stride.x != 0: direction = signf(stride.x)
				anchor.y -= tile * 0.035 * absf(sin(travel * TAU))
			mirror = direction
			if pose >= 0:
				angle = [-0.11, 0.19, 0.045][pose] * direction
		draw_set_transform(anchor, angle, Vector2(mirror, 1))
		draw_texture_rect(sprite, Rect2(origin, extent), false, Color(0.72, 0.76, 0.78, opacity) if exhausted and action_sprite == null else Color(1, 1, 1, opacity))
		draw_set_transform(Vector2.ZERO)
		draw_circle(center + Vector2(-radius + 2, -radius + 2), 7.5, Color("0b1720"))
		_text(str(unit.short), center + Vector2(-radius + 2, -radius + 6), 10, GOLD)
	else:
		draw_circle(center + Vector2(0, 4), radius + 3, Color(0, 0, 0, 0.35))
		if selected: draw_circle(center, radius + 7, Color(color, 0.16))
		draw_circle(center, radius + 2, Color("0b1c25"))
		draw_circle(center, radius - 1, Color("173b40") if unit.side == 0 else Color("482b2c"))
		draw_arc(center, radius + 1, 0, TAU, 48, GOLD if unit.kind == "commander" else Color(color, 0.9), 2.3 if selected else 1.4, true)
		var portrait: Texture2D = Art.get_texture(sprite_id)
		if portrait != null:
			Art.draw_round_portrait(self, portrait, center, radius - 2, Color(0.66, 0.69, 0.7, 1) if exhausted else Color.WHITE)
			draw_circle(center + Vector2(-radius + 2, -radius + 2), 7.5, Color("0b1720"))
			_text(str(unit.short), center + Vector2(-radius + 2, -radius + 6), 10, GOLD)
		else:
			CardArt.draw_symbol(self, unit.kind, center, radius * 0.65, Color(color, 0.55) if exhausted else color)
	if unit.shield > 0:
		draw_arc(center, radius + 4, PI * 1.08, PI * 1.92, 24, GOLD, 2.3, true)
		_text(str(unit.shield), center + Vector2(0, -radius - 5), 11, GOLD)
	if int(unit.get("rooted_turns", 0)) > 0:
		draw_circle(center - Vector2(0, radius), 8, Color("173140"))
		_text("锁", center - Vector2(0, radius - 4), 10, Color("b7d8ee"))
	if unit.get("guarding", false):
		var badge_at: Vector2 = at + Vector2(tile * 0.34, -tile * 0.28)
		_draw_guard_shield(badge_at, 8.5, BLUE if unit.side == 0 else RED)
		_text("援", badge_at + Vector2(0, 3), 9, Color("eefbf7"))
	var bar_width: float = tile * 0.67
	var bar := Rect2(at + Vector2(-bar_width / 2, tile * 0.31), Vector2(bar_width, 4))
	draw_rect(bar, Color("0b1720"))
	draw_rect(Rect2(bar.position, Vector2(bar_width * clampf(float(unit.hp) / float(unit.max_hp), 0, 1), 4)), color)
	var loss: int = int(predicted_losses.get(unit.id, 0))
	if loss > 0:
		var after: float = maxf(0, float(unit.hp - loss) / unit.max_hp)
		var width: float = bar_width * mini(loss, int(unit.hp)) / unit.max_hp
		draw_rect(Rect2(bar.position + Vector2(bar_width * after, 0), Vector2(width, 4)), Color("ffe0a0"))
	var gain: Dictionary = predicted_gains.get(unit.id, {})
	if not gain.is_empty():
		var healing: int = int(gain.get("heal", 0))
		if healing > 0:
			var start: float = float(unit.hp) / unit.max_hp
			var extent: float = bar_width * mini(healing, int(unit.max_hp) - int(unit.hp)) / unit.max_hp
			draw_rect(Rect2(bar.position + Vector2(bar_width * start, 0), Vector2(extent, 4)), Color("a1f2c8"))
		var shield_delta: int = int(gain.get("shield", 0))
		if shield_delta != 0: _text(("+%d盾" if shield_delta > 0 else "%d盾") % shield_delta, center - Vector2(0, radius + 18), 11, BLUE if shield_delta > 0 else RED)
	draw_circle(center + Vector2(-radius + 1, radius - 3), 7.5, Color("0b1720"))
	draw_circle(center + Vector2(radius - 1, radius - 3), 7.5, Color("0b1720"))
	_text(str(unit.atk), center + Vector2(-radius + 1, radius + 1), 12, Color("ebd5a6"))
	_text(str(unit.hp), center + Vector2(radius - 1, radius + 1), 12, Color("f2eee2"))
	if unit.summoning:
		_text("Z", center + Vector2(radius + 3, -radius + 7), 12, Color("97a9a9"))
	elif unit.side == battle.active_side and not unit.attacked:
		draw_circle(center + Vector2(radius + 1, -radius + 4), 3.5, color)

func _text(value: String, at: Vector2, font_size: int, color: Color) -> void:
	var width: float = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at - Vector2(width / 2, 0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
