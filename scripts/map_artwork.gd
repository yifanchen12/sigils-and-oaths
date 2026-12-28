class_name MapArtwork
extends RefCounted
## Authored battlefield paintings. Rule data remains authoritative at every cell.

const Art = preload("res://scripts/art_library.gd")
const Landscape = preload("res://scripts/battlefield_art.gd")
const SYMBOLS: Dictionary = {".": "plain", "f": "forest", "m": "mountain", "r": "road", "w": "water", "b": "bridge", "h": "hill", "t": "fort"}
## The four moored boats each fit one tile. Their matching empty-water crops come
## from a second render of the same harbor with only the vessels and lines hidden.
const MOORINGS: Array[Vector2i] = [Vector2i(4, 1), Vector2i(7, 4), Vector2i(4, 6), Vector2i(7, 9)]
const EMPTY_MOORINGS: Texture2D = preload("res://assets/art/battlefields/harbor-empty-moorings-v1.png")

## Unobstructed samples from each original painting, indexed from the top left.
## Each set has plain ground, a road, and optionally a north-south dirt track.
const PATCHES := {
	"greenwood": [Vector2i(10, 1), Vector2i(4, 8), Vector2i(8, 3)],
	"rivergate": [Vector2i(1, 1), Vector2i(7, 1), Vector2i(8, 2)],
	"ridgepass": [Vector2i(1, 5), Vector2i(4, 8), Vector2i(1, 2)],
	"citadel": [Vector2i(10, 1), Vector2i(2, 1)],
	"harbor": [Vector2i(2, 6), Vector2i(2, 2)],
	"sunspire": [Vector2i(10, 2), Vector2i(4, 1)],
	"towergate": [Vector2i(5, 8), Vector2i(3, 8)],
	"eastbridge": [Vector2i(6, 7), Vector2i(4, 8)],
	"northbank": [Vector2i(3, 9), Vector2i(7, 7)],
	"spillway": [Vector2i(4, 10), Vector2i(7, 7)],
	"lamplanding": [Vector2i(2, 3), Vector2i(11, 6)],
	"saltlane": [Vector2i(7, 8), Vector2i(7, 9)],
}

static func texture(game: Battle) -> Texture2D:
	return Art.get_texture("battlefield_" + str(game.map_definition.id))

static func original_ground(game: Battle, cell: Vector2i) -> String:
	if game.map_definition.ruins.has(cell): return "ruins"
	return SYMBOLS[str(game.map_definition.rows[cell.y])[cell.x]]

static func changed_cells(game: Battle) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y: int in range(game.height):
		for x: int in range(game.width):
			var cell := Vector2i(x, y)
			if game.ground(cell) != original_ground(game, cell): result.append(cell)
	return result

static func floor_sample(game: Battle) -> Vector2i:
	return PATCHES[game.map_definition.id][0] if PATCHES.has(game.map_definition.id) else Vector2i.ZERO

static func road_sample(game: Battle, cell: Vector2i) -> Vector2:
	var options: Array = PATCHES[game.map_definition.id]
	var sample := Vector2(options[1])
	if options.size() == 3:
		var vertical := 0
		for d: Vector2i in game.DIRECTIONS:
			if game.ground(cell + d) in ["road", "bridge", "fort", "ruins"]:
				vertical += 1 if d.y else -1
		if vertical > 0: sample = Vector2(options[2])
	# Citadel has three pavers per tile and five staggered courses per row.
	if game.map_definition.id == "citadel" and cell.y % 2 == 0: sample.x += 1.0 / 6.0
	return sample

static func _patch(canvas: CanvasItem, painting: Texture2D, rect: Rect2, source: Rect2, inset: float) -> void:
	# Feather inward, keeping the source scale and all four neighboring cells intact.
	canvas.draw_texture_rect_region(painting, rect.grow(-rect.size.x * inset), source.grow(-source.size.x * inset))
	if inset == 0.0: return
	var clear := Color(1, 1, 1, 0)
	var colors := PackedColorArray([clear, clear, Color.WHITE, Color.WHITE])
	var corners := [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]
	for i in range(4):
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		for v: Vector2 in [a, b, b.lerp(Vector2(0.5, 0.5), inset * 2), a.lerp(Vector2(0.5, 0.5), inset * 2)]:
			points.append(rect.position + v * rect.size)
			uvs.append((source.position + v * source.size) / painting.get_size())
		canvas.draw_polygon(points, colors, uvs, painting)

static func draw_map(canvas: CanvasItem, game: Battle, grid: Rect2) -> bool:
	var painting: Texture2D = texture(game)
	if painting == null: return false
	canvas.draw_texture_rect(painting, grid, false)
	var changes := changed_cells(game)
	if changes.is_empty(): return true
	var tile: float = grid.size.x / game.width
	var source_cell: Vector2 = painting.get_size() / Vector2(game.width, game.height)
	for cell: Vector2i in changes:
		var rect := Rect2(grid.position + Vector2(cell) * tile, Vector2.ONE * tile)
		var kind: String = game.ground(cell)
		var previous := original_ground(game, cell)
		if kind == "bridge" and previous == "water":
			if game.map_definition.id == "harbor" and painting.resource_path.ends_with("harbor-relief-v1.png"):
				var berth := MOORINGS.find(cell)
				if berth >= 0:
					var offset := Vector2(berth % 2, floori(berth / 2.0)) * source_cell
					canvas.draw_texture_rect_region(EMPTY_MOORINGS, rect, Rect2(offset, source_cell))
			Landscape._bridge(canvas, game, cell, rect)
			continue
		if kind == "road" or previous not in ["plain", "road"]:
			var origin := road_sample(game, cell) if kind == "road" else Vector2(floor_sample(game))
			var inset := 0.22 if previous == "plain" else 0.05
			if kind == "road" and previous != "plain" and PATCHES[game.map_definition.id].size() == 3:
				_patch(canvas, painting, rect, Rect2(Vector2(floor_sample(game)) * source_cell, source_cell), 0.05)
				inset = 0.28
			if game.map_definition.id in ["citadel", "harbor", "sunspire"]: inset = 0.0
			_patch(canvas, painting, rect, Rect2(origin * source_cell, source_cell), inset)
			if game.map_definition.id == "citadel" and cell.x in [5, 6] and cell.y in [3, 6]:
				_restore_inlay(canvas, painting, grid, cell, tile)
		if kind == "road": continue
		if kind == "bridge": Landscape._bridge(canvas, game, cell, rect)
		else: Landscape.draw_prop(canvas, kind, rect, game.map_definition.theme, game.map_definition.id)
	return true

# The four central forts cover the compass rim. Recover each missing arc by
# sampling the unoccupied side of the same roundel a quarter turn away.
static func _restore_inlay(canvas: CanvasItem, painting: Texture2D, grid: Rect2, cell: Vector2i, tile: float) -> void:
	var center := Vector2(6.0, 4.983)
	var delta := (4.0 if cell.y == 3 else 6.0) - center.y
	var extent := acos(absf(delta) / 1.196)
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in range(-1, 13):
		var p := Vector2(0, delta)
		if i >= 0:
			var angle := extent * i / 12.0
			p = Vector2(sin(angle) * (1 if cell.x == 6 else -1), cos(angle) * signf(delta)) * 1.196
		points.append(grid.position + (center + p) * tile)
		uvs.append((center + Vector2(p.y, -p.x)) / Vector2(12, 10))
	canvas.draw_colored_polygon(points, Color.WHITE, uvs, painting)

static func draw_water_motion(canvas: CanvasItem, game: Battle, grid: Rect2, time: float) -> void:
	var tile: float = grid.size.x / game.width
	for cell: Vector2i in game.terrain:
		if game.ground(cell) != "water": continue
		var origin: Vector2 = grid.position + Vector2(cell) * tile
		for ripple: int in range(2):
			var phase: float = time * 0.55 + cell.x * 0.7 + cell.y * 0.4 + ripple * 2.1
			var at: Vector2 = origin + Vector2(tile * (0.28 + 0.10 * sin(phase)), tile * (0.30 + ripple * 0.35))
			canvas.draw_line(at, at + Vector2(tile * 0.33, -tile * 0.02), Color(0.83, 0.97, 1.0, 0.10 + 0.05 * sin(phase)), 1.2, true)
