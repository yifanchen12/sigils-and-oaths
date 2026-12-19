class_name ArtLibrary
extends RefCounted
## Texture cache and native atlas/crop presentation; generated source files stay intact.

static var textures: Dictionary = {}
const Rivals = preload("res://scripts/rival_portraits.gd")
const Redrawn = preload("res://scripts/character_art.gd")
const UNIT_ORDER: Array[String] = ["sword", "spear", "cavalry", "archer", "mage", "healer"]
const HERO_ORDER: Array[String] = ["warden", "pyromancer", "grove"]
const NARRATIVE_SCENES: Dictionary = {
	"scene_personal_lorn_shed": "personal-lorn-shed-v070",
	"scene_harbor_locked": "harbor-locked-v1", "scene_harbor_open": "harbor-open-v1",
	"scene_clinic_day": "clinic-day-v1", "scene_clinic_night": "clinic-night-v1",
	"scene_foundry": "foundry-night-v1", "scene_pump_closed": "pump-closed-v1", "scene_pump_open": "pump-open-v1",
	"scene_eaststreet": "eaststreet-day-v1", "scene_sunspire_camp": "school-night-v1",
	"scene_school_day": "school-day-v1", "scene_school_ward": "school-ward-night-v1",
	"scene_saltlane_yard": "saltlane-yard-v1",
	"requisition_desk": "quartermaster-desk-v1",
	"campaign_armory": "campaign-armory-v1",
	"chapter_replay_archive": "chapter-replay-archive-v1",
	"scene_waterpass": "waterpass-day-v1", "scene_oldfurnace": "oldfurnace-day-v1",
	"scene_council_terrace": "council-terrace-day-v1",
	"scene_redroof": "redroof-day-v1", "scene_northbank_memorial": "northbank-memorial-v1",
	"scene_northbank_mill": "northbank-mill-v1",
	"scene_northbank_mill_morning": "northbank-mill-morning-v1",
	"scene_tower_valve": "tower-valve-v1",
	"scene_return_morning": "return-morning-v1"
}
const ACTION_SHEETS: Dictionary = {
	"ferry_pikeman": {"path": "res://assets/art/pieces/ferry-pikeman-actions.png", "scale": 0.97,
		"regions": [Rect2(0, 0, 448, 256), Rect2(448, 0, 448, 256), Rect2(896, 0, 448, 256)],
		"feet": [Vector2(224, 246), Vector2(224, 246), Vector2(224, 246)]},
	"sword": {"path": "res://assets/art/actions/sword-v2.png", "scale": 1.50,
		"regions": [Rect2(0, 0, 724, 724), Rect2(724, 0, 836, 724), Rect2(1560, 0, 612, 724)],
		"feet": [Vector2(324, 615), Vector2(352, 616), Vector2(334, 616)]},
	"spear": {"path": "res://assets/art/actions/spear-v2.png", "scale": 1.25,
		"regions": [Rect2(0, 0, 724, 724), Rect2(724, 0, 836, 724), Rect2(1560, 0, 612, 724)],
		"feet": [Vector2(403, 677), Vector2(358, 683), Vector2(385, 684)]},
	"cavalry": {"path": "res://assets/art/actions/cavalry-v2.png", "scale": 1.45,
		"regions": [Rect2(0, 0, 724, 724), Rect2(724, 0, 836, 724), Rect2(1560, 0, 612, 724)],
		"feet": [Vector2(470, 640), Vector2(472, 641), Vector2(388, 645)]},
	"archer": {"path": "res://assets/art/actions/archer-v2.png", "scale": 1.25,
		"regions": [Rect2(0, 0, 724, 724), Rect2(724, 0, 836, 724), Rect2(1560, 0, 612, 724)],
		"feet": [Vector2(402, 670), Vector2(398, 669), Vector2(296, 674)]},
	"mage": {"path": "res://assets/art/actions/mage-v2.png", "scale": 1.20,
		"regions": [Rect2(0, 0, 724, 724), Rect2(724, 0, 836, 724), Rect2(1560, 0, 612, 724)],
		"feet": [Vector2(366, 677), Vector2(326, 672), Vector2(284, 676)]},
	"healer": {"path": "res://assets/art/actions/healer-v2.png", "scale": 1.15,
		"regions": [Rect2(0, 0, 724, 724), Rect2(724, 0, 836, 724), Rect2(1560, 0, 612, 724)],
		"feet": [Vector2(370, 675), Vector2(375, 672), Vector2(296, 670)]},
	"warden": {"path": "res://assets/art/actions/warden-v2.png", "scale": 1.35,
		"regions": [Rect2(0, 0, 724, 724), Rect2(724, 0, 836, 724), Rect2(1560, 0, 612, 724)],
		"feet": [Vector2(427, 632), Vector2(337, 626), Vector2(288, 635)]},
	"pyromancer": {"path": "res://assets/art/actions/pyromancer-v2.png", "scale": 1.35,
		"regions": [Rect2(0, 0, 724, 724), Rect2(724, 0, 836, 724), Rect2(1560, 0, 612, 724)],
		"feet": [Vector2(443, 662), Vector2(449, 662), Vector2(270, 663)]},
	"grove": {"path": "res://assets/art/actions/grove-v2.png", "scale": 1.20,
		"regions": [Rect2(0, 0, 724, 724), Rect2(724, 0, 836, 724), Rect2(1560, 0, 612, 724)],
		"feet": [Vector2(380, 653), Vector2(404, 653), Vector2(273, 652)]}
}
const TERRAIN_ORDER: Array[String] = ["plain", "forest", "mountain", "road", "water", "bridge", "hill", "ruins", "fort"]
const MAP_PROPS: Array[String] = ["map_forest", "map_mountain", "map_fort"]
const MAP_PROPS_EXTRA: Array[String] = ["map_hill", "map_ruins", "map_harbor_fort"]
const MAP_BIOME_PROPS: Array[String] = ["map_pines", "map_acacia", "map_gate"]
const MAP_LANDFORMS: Array[String] = ["map_rock_mountain", "map_sand_mountain", "map_plateau"]
const SPELL_ATLASES: Dictionary = {
	"spells_1": ["bolt", "nova", "heal"], "spells_2": ["ward", "march", "insight"],
	"weather_1": ["rain", "fog", "sun"], "weather_2": ["snow", "clear_skies", "initiative"],
	"tactics_1": ["repulse", "frostbind", "dispel"], "tactics_2": ["exchange", "onslaught", "rampart"]
}
const EXPANSION_ATLASES: Dictionary = {
	"spells-v1": ["shatter_bolt", "rally_heal", "cleanse_root", "reveal_traps"],
	"traps-forest-v1": ["anchor_snare", "ember_mine", "oath_ward", "seedwood"]
}
const CHANNEL_CARD_ART: Dictionary = {
	"span_kit": "span-kit-v1", "countercurrent_ward": "countercurrent-ward-v1"
}
const CARD_ATLASES: Dictionary = {
	"reference-characters-v1": {"columns": 2, "rows": 1, "ids": ["shore_medic", "ash_notary"]},
	"warfront-units-v1": {"columns": 4, "rows": 2, "ids": ["reed_scout", "gate_veteran", "ridge_courier", "ridge_archer",
		"shore_medic", "scribe_warden", "breakwater_guard", "bronze_watch"]},
	"warfront-effects-v1": {"columns": 4, "rows": 4, "ids": ["field_signals", "detach_line", "dispatch_bundle", "mist_spike",
		"kiln_lance", "warder_hymn", "hammer_sweep", "second_watch", "signal_torrent", "last_hearth", "silt_snare",
		"fallback_horn", "tidal_oath", "open_wind", "night_muster", "reed_roads"]},
	"afterglow-units-v1": {"columns": 4, "rows": 3, "ids": ["quay_lantern", "lantern_bearer", "mink_watcher", "ferry_pikeman",
		"willow_outlook", "quartermaster", "moth_cavalry", "ash_notary",
		"kiln_wardens", "carriage_cloak", "last_bridge_clinic", "copper_gate_requiem"]},
	"afterglow-spells-v1": {"columns": 5, "rows": 2, "ids": ["recall_writ", "triage_writ", "split_sentence", "ford_lock", "return_manifest",
		"dew_wall", "valley_reckoner", "terrace_relay", "oath_deliberation", "last_bell"]},
	"afterglow-traps-weather-v1": {"columns": 3, "rows": 2, "ids": ["drawwire", "quiet_veil", "salt_marker",
		"mirror_anchor", "coast_drizzle", "lamplight_shift"]},
	"tidegate-units-v1": {"columns": 4, "rows": 3, "ids": ["cinder_runner", "ridge_pioneer", "quay_salver", "reed_harrier",
		"byway_guard", "kiln_outrider", "sandbar_physician", "night_surveyor",
		"levee_marshal", "storm_saddle", "indigo_gate_mage", "sunbreak_column"]},
	"tidegate-spells-v1": {"columns": 4, "rows": 3, "ids": ["first_wake", "sealed_roll", "two_shore_claim", "stragglers_writ",
		"lantern_stretcher", "field_muster", "split_the_pier", "remember_the_company",
		"slate_grid", "open_the_ranks", "last_rollcall", "tidewall_verdict"]},
	"tidegate-traps-weather-v1": {"columns": 4, "rows": 3, "ids": ["chalk_spike", "copper_buckle", "mud_sluice", "rain_cloak",
		"seagate_sting", "iron_undertow", "watchtower_cage", "turning_bastion",
		"camp_screen", "rain_break", "winter_watch", "wind_banner"]},
	"levee-watch-v1": {"columns": 3, "rows": 3, "ids": ["lamp_patrol", "reed_watch", "slate_quartermaster",
		"bell_winch", "rain_saddle", "levee_brothers", "rising_oath_watch", "lantern_surgeon", "chalk_route"]},
	"levee-orders-v1": {"columns": 3, "rows": 3, "ids": ["severed_pullcord", "troop_receipt", "dike_flagstones",
		"stretcher_signal", "floodline_warning", "reed_toll", "recommission_crew", "dike_lights", "dawn_weir"]},
	"moorings-scouts-v1": {"columns": 3, "rows": 2, "ids": ["saltfield_runner", "bank_pikeman", "bastion_driller", "shrike_saddler", "sill_physician", "shoal_arbalest"]},
	"moorings-veterans-v1": {"columns": 3, "rows": 2, "ids": ["oathroad_mender", "undertow_knight", "claywatch_sage", "crownless_vanguard", "wayfinder_writ", "seam_shot"]},
	"moorings-works-v1": {"columns": 3, "rows": 2, "ids": ["ledger_patch", "scour_the_rakes", "sluice_flags", "cress_ribbon", "levee_echo", "ridge_marking"]},
	"moorings-tides-v1": {"columns": 3, "rows": 2, "ids": ["narrow_ford_calendar", "copper_boltline", "driftglass_standing", "sunken_weir_breach", "unbroken_ember_line", "quiet_net"]},
	"pilgrim-marches-v1": {"columns": 3, "rows": 3, "ids": ["chalk_courier", "ridge_listener", "linen_lantern", "coalroad_broker", "shale_lancer", "bracken_hussar", "cairn_colossus", "bellfoundry_oracle", "whitecord_marshal"]},
	"pilgrim-watch-v1": {"columns": 3, "rows": 3, "ids": ["kiln_sparks", "marl_shield", "river_wasp", "granary_warden", "page_of_ash", "whetstone_order", "petal_signal", "quarry_tithe", "wicker_ceasefire"]},
	"pilgrim-wards-v1": {"columns": 3, "rows": 3, "ids": ["twine_knot", "cedar_keel", "tin_ward", "cairn_curtain", "undertread_receipt", "sleet_drums", "cracked_threshold", "bellglass_cover", "dusk_serein"]},
	"pilgrim-salvos-v1": {"columns": 3, "rows": 3, "ids": ["parcel_seal", "waggon_cut", "lampwave", "bridle_break", "granite_dispatch", "crucible_levy", "citadel_forging", "thousand_steps", "night_convoy_order"]},
	"glassroad-company-v1": {"columns": 4, "rows": 3, "ids": ["glassroad_runner", "rook_pickets", "reedglass_bow", "saltband_surgeon", "hinge_lancer", "cinder_coxswain", "quarry_bugler", "copper_cistern", "breakline_sappers", "skylens_sentinel", "bellroad_captain", "silver_bulwark"]},
	"glassroad-edicts-v1": {"columns": 4, "rows": 3, "ids": ["crossroads_whistle", "hinge_order", "rain_notch", "quay_signal", "highroad_edict", "twin_standard", "ebb_and_surge", "glass_treaty", "oath_of_breakers", "scour_fulcrum", "saltgate_covenant", "winter_march"]},
	"glassroad-reserves-v1": {"columns": 4, "rows": 3, "ids": ["blueprint_slip", "lamp_ledger", "chain_landing", "roadside_muster", "towpath_convoy", "quay_requisition", "third_column", "twin_rearguard", "all_banner_call", "mercy_manifest", "brass_works", "inkglass_archive"]},
	"glassroad-ambush-v1": {"columns": 4, "rows": 3, "ids": ["sill_chalk", "counterseal", "iron_sluice", "tollglass", "false_beacon", "miller_alarm", "lowglass_fog", "blackridge_net", "anchored_rain", "hollow_hammer", "storm_of_seals", "drowned_clapper"]}
}

static func get_texture(asset_id: String) -> Texture2D:
	if textures.has(asset_id): return textures[asset_id]
	if asset_id.begins_with(Rivals.PREFIX):
		var face := Rivals.texture(asset_id)
		if face != null: textures[asset_id] = face
		return face
	var miniature: bool = asset_id.begins_with("sprite_")
	var redesigned: Texture2D = Redrawn.texture(asset_id.trim_prefix("sprite_") if miniature else asset_id, miniature)
	if redesigned != null:
		textures[asset_id] = redesigned
		return redesigned
	for sheet: String in CARD_ATLASES:
		var atlas: Dictionary = CARD_ATLASES[sheet]
		var index: int = atlas.ids.find(asset_id)
		if index >= 0:
			var tile: AtlasTexture = _atlas("res://assets/art/expansion/%s.png" % sheet, index, int(atlas.columns), int(atlas.rows)) as AtlasTexture
			if tile != null:
				tile.region = tile.region.grow(-2)
				textures[asset_id] = tile
			return tile
	for sheet: String in EXPANSION_ATLASES:
		var index: int = EXPANSION_ATLASES[sheet].find(asset_id)
		if index >= 0:
			var art: Texture2D = _atlas("res://assets/art/expansion/%s.png" % sheet, index, 2, 2)
			if art != null and sheet == "spells-v1":
				# The generated sheet's horizontal seam is y=599, not 627.
				# Runtime source regions preserve the original PNG bytes.
				var regions: Array[Rect2] = [Rect2(2, 2, 623, 595), Rect2(629, 2, 623, 595), Rect2(2, 601, 623, 651), Rect2(629, 601, 623, 651)]
				(art as AtlasTexture).region = regions[index]
			if art != null: textures[asset_id] = art
			return art
	var path: String = "res://assets/art/%s.png" % asset_id
	if asset_id == "scene_personal_miri_tide": return get_texture("home-harbor-v071")
	if CHANNEL_CARD_ART.has(asset_id): path = "res://assets/art/expansion/%s.png" % CHANNEL_CARD_ART[asset_id]
	if NARRATIVE_SCENES.has(asset_id): path = "res://assets/art/narrative/%s.png" % NARRATIVE_SCENES[asset_id]
	if asset_id == "menu" and ResourceLoader.exists("res://assets/art/menu_cel.png"): path = "res://assets/art/menu_cel.png"
	if asset_id == "trail" and ResourceLoader.exists("res://assets/art/trail_cel.png"): path = "res://assets/art/trail_cel.png"
	if asset_id.begins_with("battlefield_"):
		var map_id: String = asset_id.trim_prefix("battlefield_")
		path = "res://assets/art/battlefields/%s-v2.png" % map_id
		var relief_path := "res://assets/art/battlefields/%s-relief-v1.png" % map_id
		if ResourceLoader.exists(relief_path):
			path = relief_path
	var texture: Texture2D = null
	for atlas_id: String in SPELL_ATLASES:
		var index: int = SPELL_ATLASES[atlas_id].find(asset_id)
		if index >= 0:
			var spell_path: String = "res://assets/art/%s_cel.png" % atlas_id
			if not ResourceLoader.exists(spell_path): spell_path = "res://assets/art/%s.png" % atlas_id
			texture = _atlas(spell_path, index, 3, 1)
			if texture != null:
				textures[asset_id] = texture
				return texture
	if ResourceLoader.exists(path):
		texture = load(path)
	elif HERO_ORDER.has(asset_id) and ResourceLoader.exists("res://assets/art/heroes.png"):
		var hero_path: String = "res://assets/art/heroes_cel.png" if ResourceLoader.exists("res://assets/art/heroes_cel.png") else "res://assets/art/heroes_mature.png"
		texture = _atlas(hero_path if ResourceLoader.exists(hero_path) else "res://assets/art/heroes.png", HERO_ORDER.find(asset_id), 3, 1)
	elif UNIT_ORDER.has(asset_id) and ResourceLoader.exists("res://assets/art/units.png"):
		var index: int = UNIT_ORDER.find(asset_id)
		var mature_path: String = "res://assets/art/unit_portraits_%d.png" % (index / 3 + 1)
		var cel_path: String = "res://assets/art/unit_portraits_cel_%d.png" % (index / 3 + 1)
		if ResourceLoader.exists(cel_path): mature_path = cel_path
		texture = _atlas(mature_path, index % 3, 3, 1) if ResourceLoader.exists(mature_path) else _atlas("res://assets/art/units.png", index, 3, 2)
	elif MAP_PROPS.has(asset_id):
		texture = _atlas("res://assets/art/map_props.png", MAP_PROPS.find(asset_id), 3, 1)
	elif MAP_PROPS_EXTRA.has(asset_id):
		texture = _atlas("res://assets/art/map_props_extra.png", MAP_PROPS_EXTRA.find(asset_id), 3, 1)
	elif MAP_BIOME_PROPS.has(asset_id):
		texture = _atlas("res://assets/art/map_biome_props.png", MAP_BIOME_PROPS.find(asset_id), 3, 1)
	elif MAP_LANDFORMS.has(asset_id):
		texture = _atlas("res://assets/art/map_landforms.png", MAP_LANDFORMS.find(asset_id), 3, 1)
	elif asset_id.begins_with("ground_"):
		var index: int = ["grass", "sand", "water"].find(asset_id.trim_prefix("ground_"))
		if index >= 0: texture = _atlas("res://assets/art/map_ground.png", index, 3, 1)
	elif asset_id.begins_with("sprite_"):
		var kind: String = asset_id.trim_prefix("sprite_")
		if UNIT_ORDER.has(kind):
			var index: int = UNIT_ORDER.find(kind)
			var sprite_path: String = "res://assets/art/unit_sprites_cel_%d.png" % (index / 3 + 1)
			if not ResourceLoader.exists(sprite_path): sprite_path = "res://assets/art/unit_sprites_mature_%d.png" % (index / 3 + 1)
			texture = _atlas(sprite_path, index % 3, 3, 1)
		elif HERO_ORDER.has(kind):
			var sprite_path: String = "res://assets/art/hero_sprites_cel.png" if ResourceLoader.exists("res://assets/art/hero_sprites_cel.png") else "res://assets/art/hero_sprites_mature.png"
			texture = _atlas(sprite_path, HERO_ORDER.find(kind), 3, 1)
		else:
			for sheet: String in CARD_ATLASES:
				var layout: Dictionary = CARD_ATLASES[sheet]
				var slot: int = layout.ids.find(kind)
				if slot >= 0:
					texture = _atlas("res://assets/art/pieces/%s.png" % sheet, slot, layout.columns, layout.rows)
					break
	elif asset_id.begins_with("terrain_"):
		var index: int = TERRAIN_ORDER.find(asset_id.trim_prefix("terrain_"))
		if index >= 0: texture = _atlas("res://assets/art/terrain_%d.png" % (index / 3 + 1), index % 3, 3, 1)
	elif asset_id == "rampart": texture = get_texture("terrain_fort")
	elif asset_id == "trail": texture = get_texture("terrain_road")
	if texture != null: textures[asset_id] = texture
	return texture

static func get_narrative_portrait(kind: String) -> Texture2D:
	if not HERO_ORDER.has(kind) and not UNIT_ORDER.has(kind): return null
	var redesigned: Texture2D = Redrawn.full_body(kind)
	if redesigned != null: return redesigned
	if kind == "warden":
		return load("res://assets/art/narrative/warden-dialogue-v1.png")
	if kind not in ["spear", "pyromancer"]: return get_texture("sprite_" + kind)
	var key: String = "narrative_" + kind
	if not textures.has(key):
		# Neighbouring banners/cloaks cross the nominal middle cells in these
		# sheets. Dialogue crops exclude them; lower cloak edges stay behind
		# the reading panel. The battle atlas and source PNG remain unchanged.
		var portrait := AtlasTexture.new()
		portrait.atlas = load("res://assets/art/unit_sprites_cel_1.png" if kind == "spear" else "res://assets/art/hero_sprites_cel.png")
		portrait.region = Rect2(760, 0, 640 if kind == "spear" else 660, 724)
		portrait.filter_clip = true
		textures[key] = portrait
	return textures[key]

static func get_action_texture(kind: String, frame: int) -> Texture2D:
	# Miniatures use the board's anticipation/contact/recovery transforms.
	# A former full-height action sheet must never replace the new identity.
	if Redrawn.available(kind): return null
	if frame < 0 or frame > 2 or not ACTION_SHEETS.has(kind): return null
	var key: String = "action_%s_%d" % [kind, frame]
	if textures.has(key): return textures[key]
	var sheet: Dictionary = ACTION_SHEETS[kind]
	if not ResourceLoader.exists(sheet.path): return null
	var texture := AtlasTexture.new()
	texture.atlas = load(sheet.path)
	texture.region = sheet.regions[frame]
	texture.filter_clip = true
	textures[key] = texture
	return texture

static func action_feet(kind: String, frame: int) -> Vector2:
	return ACTION_SHEETS[kind].feet[frame]

static func action_scale(kind: String) -> float:
	return ACTION_SHEETS[kind].scale

static func _atlas(path: String, index: int, columns: int, rows: int) -> Texture2D:
	if not ResourceLoader.exists(path): return null
	var source: Texture2D = load(path)
	var cell_size: Vector2 = source.get_size() / Vector2(columns, rows)
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.filter_clip = true
	atlas.region = Rect2(Vector2(index % columns, index / columns) * cell_size, cell_size)
	if path.ends_with("unit_sprites_cel_2.png"): atlas.region = atlas.region.grow(-3)
	return atlas

static func draw_cover(canvas: CanvasItem, texture: Texture2D, rect: Rect2, focus: Vector2 = Vector2(0.5, 0.37)) -> void:
	var source_size: Vector2 = texture.get_size()
	var crop: Vector2 = source_size
	var ratio: float = rect.size.x / rect.size.y
	if ratio > source_size.x / source_size.y: crop.y = source_size.x / ratio
	else: crop.x = source_size.y * ratio
	var start: Vector2 = (source_size * focus - crop / 2).clamp(Vector2.ZERO, source_size - crop)
	canvas.draw_texture_rect_region(texture, rect, Rect2(start, crop))

static func card_focus(card: Dictionary) -> Vector2:
	if card.type == "unit": return Vector2(0.5, 0.37)
	var effect_heights: Dictionary = {"trail": 0.64, "bolt": 0.45, "heal": 0.68, "march": 0.34, "insight": 0.58, "frostbind": 0.70, "onslaught": 0.40, "rampart": 0.60, "clear_skies": 0.60}
	return Vector2(0.5, float(effect_heights.get(card.id, 0.5)))

static func draw_round_portrait(canvas: CanvasItem, texture: Texture2D, center: Vector2, radius: float, tint: Color = Color.WHITE) -> void:
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var bust := texture != null and texture.has_meta("rival_bust")
	var pivot := Vector2(0.5, 0.48) if bust else Vector2(0.5, 0.36)
	for step: int in range(40):
		var direction: Vector2 = Vector2.from_angle(step * TAU / 40)
		points.append(center + direction * radius)
		uv.append(pivot + direction * (0.46 if bust else 0.34))
	canvas.draw_polygon(points, PackedColorArray([tint]), uv, texture)
