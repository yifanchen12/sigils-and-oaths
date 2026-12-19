extends SceneTree
## Campaign portraits are display-only. Saved opponents still carry the fort token.
const Model = preload("res://scripts/battle.gd")
const Art = preload("res://scripts/art_library.gd")
const Session = preload("res://scripts/campaign_session.gd")
const Snapshot = preload("res://scripts/battle_snapshot.gd")
const EASTBRIDGE_SAVE := "res://tests/fixtures/v040-compat-battle.json"

var checks := 0
var failures := 0
var by_name := {}
var by_image := {}

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func check_portrait(battle: Battle, rival: String) -> void:
	var key := battle.commander_art_id(1)
	check(battle.unit_art_id(battle.commander(1)) == key, "same commander on board and HUD: " + rival)
	check(not key.is_empty() and key != "terrain_fort" and not Art.HERO_ORDER.has(key), "dedicated art: " + rival)
	if by_name.has(rival):
		check(by_name[rival] == key, "same person across routes and classes: " + rival)
		return
	check(not by_name.values().has(key), "distinct portrait key: " + rival)
	by_name[rival] = key
	var portrait := Art.get_texture(key)
	check(portrait is ImageTexture and portrait.has_meta("rival_bust"), "standalone round portrait: " + rival)
	if not portrait is ImageTexture: return
	check(Art.get_texture(key) == portrait, "reuse extracted portrait: " + rival)
	check(Art.get_texture("sprite_" + key) == null, "never substitute a companion sprite: " + rival)
	for pose: int in range(3):
		check(Art.get_action_texture(key, pose) == null, "keep portrait in combat pose %d: %s" % [pose, rival])
	var image := portrait.get_image()
	check(image != null and image.get_used_rect().has_area(), "visible portrait pixels: " + rival)
	if image == null: return
	image.clear_mipmaps()
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(image.get_data())
	var digest := hash.finish().hex_encode()
	check(not by_image.has(digest), "distinct face pixels: " + rival)
	by_image[digest] = rival

func check_round_trip(battle: Battle, rival: String) -> void:
	var data := Snapshot.capture(battle)
	check(data.players[1].identity == {"name":rival, "portrait":"terrain_fort"}, "legacy save identity: " + rival)
	var restored := Snapshot.restore(JSON.parse_string(JSON.stringify(data)))
	check(restored.ok, "snapshot restores: " + rival)
	if not restored.ok: return
	var resumed: Battle = restored.battle
	check(resumed.hero(1).portrait == "terrain_fort" and resumed.commander_art_id(1) == by_name[rival]
		and resumed.unit_art_id(resumed.commander(1)) == by_name[rival], "resolve face again after load: " + rival)
	check(Snapshot.capture(resumed) == data, "display lookup leaves saved battle unchanged: " + rival)

func _initialize() -> void:
	var heroes := Model.HEROES.heroes.duplicate(true)
	var scenarios: Dictionary = Session.Campaign.new().index.scenarios
	for scenario: String in scenarios:
		var setup: Dictionary = scenarios[scenario]
		var prepared := Session.create_encounter(setup)
		check(prepared.ok, "start campaign encounter: " + scenario)
		if not prepared.ok: continue
		var battle: Battle = prepared.battle
		check(battle.hero(1).id == setup.enemy_class and battle.hero(1).name == setup.enemy_name
			and battle.hero(1).portrait == "terrain_fort", "keep original rules and identity: " + scenario)
		check(battle.commander_art_id(0) == battle.hero(0).portrait, "keep companion art: " + scenario)
		check_portrait(battle, setup.enemy_name)
		check_round_trip(battle, setup.enemy_name)
	check(by_name.size() == 17 and by_image.size() == 17, "17 distinct rivals across the campaign")

	var legacy := Snapshot.restore(JSON.parse_string(FileAccess.get_file_as_string(EASTBRIDGE_SAVE)))
	check(legacy.ok, "original 0.40 eastbridge save loads")
	if legacy.ok:
		check_portrait(legacy.battle, "护运队长白祁")
		check_round_trip(legacy.battle, "护运队长白祁")

	var other := Model.new()
	other.set_commander_identity(1, "无名城防官", "terrain_fort")
	check_portrait(other, "无名城防官")
	check_round_trip(other, "无名城防官")
	check(by_image.size() == 18, "fallback insignia differs from all 17 human portraits")
	other.set_commander_identity(1, "另一位旧档守将", "terrain_fort")
	check(other.commander_art_id(1) == by_name["无名城防官"], "unknown forts share the insignia")
	other.set_commander_identity(1, "护运队长白祁", "spear")
	check(other.commander_art_id(1) == "spear" and other.unit_art_id(other.commander(1)) == "spear", "explicit custom art overrides a known name")
	for hero: Dictionary in heroes:
		var mirror := Model.new(121, "greenwood", hero.id, hero.id)
		for side: int in range(2):
			check(mirror.commander_art_id(side) == hero.portrait and mirror.unit_art_id(mirror.commander(side)) == hero.portrait, "skirmish commander keeps original art: " + hero.id)
	check(Model.HEROES.heroes == heroes, "no shared hero resource changes")
	print("RIVAL PORTRAITS | %d scenarios | %d images | %d checks | %d failures" % [scenarios.size(), by_image.size(), checks, failures])
	quit(0 if failures == 0 else 1)
