extends SceneTree
## Run with a graphics driver for the original-vs-road pixel checks.
const Model = preload("res://scripts/battle.gd")
const Artwork = preload("res://scripts/map_artwork.gd")
const TILE := 60
const TARGETS := {
	"greenwood": Vector2i(5, 6), "rivergate": Vector2i(5, 6), "ridgepass": Vector2i(5, 7),
	"citadel": Vector2i(6, 3), "harbor": Vector2i(3, 6), "sunspire": Vector2i(6, 7),
	"towergate": Vector2i(5, 10), "eastbridge": Vector2i(7, 8), "northbank": Vector2i(6, 9),
	"spillway": Vector2i(3, 8), "lamplanding": Vector2i(2, 8), "saltlane": Vector2i(7, 8),
}
var checks := 0
var failures := 0
var graphical := DisplayServer.get_name() != "headless"

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func render(game: Battle) -> Image:
	var state := var_to_str([game.terrain, game.players, game.units, game.rng.state])
	var viewport := SubViewport.new()
	viewport.size = Vector2i(game.width, game.height) * TILE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var layer := Node2D.new()
	viewport.add_child(layer)
	layer.draw.connect(func(): Artwork.draw_map(layer, game, Rect2(Vector2.ZERO, Vector2(viewport.size))))
	await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	check(state == var_to_str([game.terrain, game.players, game.units, game.rng.state]), "drawing preserves battle state")
	return image

func check_pixels(game: Battle, original: Image) -> void:
	var current := await render(game)
	var id: String = game.map_definition.id
	for cell: Vector2i in Artwork.changed_cells(game):
		var dest := cell * TILE
		var src := Vector2i((Artwork.road_sample(game, cell) * TILE).round())
		var error := 0.0
		for y in range(20, 41, 4):
			for x in range(20, 41, 4):
				var offset := Vector2i(x, y)
				var delta := current.get_pixelv(dest + offset) - original.get_pixelv(src + offset)
				error += absf(delta.r) + absf(delta.g) + absf(delta.b)
		check(error < 1.0, "%s %s center matches original paving" % [id, game.cell_name(cell)])
		# Restore only the changed square in this comparison buffer.
		current.blit_rect(original, Rect2i(dest, Vector2i.ONE * TILE), dest)
	check(current.get_data() == original.get_data(), id + " untouched neighbor pixels")

func check_map(id: String) -> void:
	var game: Battle = Model.new(4721, id, "pyromancer", "warden")
	var target: Vector2i = TARGETS[id]
	check(Artwork.texture(game) != null and Artwork.changed_cells(game).is_empty(), id + " initial painting")
	check(Artwork.original_ground(game, Artwork.floor_sample(game)) == "plain", id + " clean base")
	for sample: Vector2i in Artwork.PATCHES[id].slice(1):
		check(Artwork.original_ground(game, sample) == "road", id + " authored track")
	# Isolate a legal spell at the G7 fort and the spillway grove.
	if id == "citadel": game.commander(0).pos = Vector2i(6, 4)
	if id == "spillway": game.commander(0).pos = Vector2i(4, 7)
	var original: Image
	if graphical: original = await render(game)
	game.add_generated_card(0, "trail")
	var action := {"type": "play", "card_uid": game.players[0].hand.back().uid, "target": target}
	check(game.apply_action(action).ok and game.ground(target) == "road", id + " legal trail")
	check(Artwork.changed_cells(game) == [target], id + " exactly one change")
	if graphical: await check_pixels(game, original)
	if id == "citadel":
		check(game.cell_name(target) == "G7" and game.ground(Vector2i(5, 3)) == "fort", "keep the adjacent F7 fort")
		# Exercise both brick offsets, the four arcs of the inlay and two corners.
		for cell in [Vector2i.ZERO, Vector2i(11, 9), Vector2i(5, 3), Vector2i(5, 6), Vector2i(6, 6)]:
			game.terrain[cell] = "road"
		check(Artwork.changed_cells(game).size() == 6, "multiple road repairs")
		if graphical: await check_pixels(game, original)
	if Artwork.PATCHES[id].size() == 3:
		for axis in [Vector2i.RIGHT, Vector2i.DOWN]:
			for d: Vector2i in game.DIRECTIONS:
				game.terrain[target + d] = "road" if d.abs() == axis else "plain"
			var sample: Vector2i = Artwork.PATCHES[id][1 + axis.y]
			check(Artwork.road_sample(game, target) == Vector2(sample), id + " track follows neighbors")

func run() -> void:
	for map: Dictionary in Model.MAPS.maps:
		if not map.id.begins_with("classic_"):
			check(TARGETS.has(map.id) and Artwork.PATCHES.has(map.id), "coverage for " + map.id)
	for id: String in TARGETS:
		await check_map(id)
	print("TERRAIN REPAIR: %d checks, %d failures, pixels=%s" % [checks, failures, graphical])
	quit(1 if failures else 0)
