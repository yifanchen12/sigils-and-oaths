extends SceneTree
## Check the real briefing and armory controls with authored mission data.
const Campaign = preload("res://scripts/campaign.gd")
const StoryView = preload("res://scripts/story_view.gd")
const ArmoryView = preload("res://scripts/campaign_armory_view.gd")
const Armory = preload("res://scripts/campaign_armory.gd")
var story: Control
var view: Control
var checks := 0
var failures := 0
var catalog := Campaign.new()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func show_mission(id: String, supply: String, mode: String, last := "defeat", aid := "", slots := 3) -> void:
	var setup: Dictionary = catalog.index.scenarios[id].duplicate(true)
	setup.merge({"variant_id": id, "selected_requisition": supply, "armory_slots": slots, "difficulty": mode})
	if aid == "kiln": setup["commander_shield"] = 3
	if aid == "school": setup["bonus_card"] = "lantern_stretcher"
	var page := {"type":"battle", "scenario":id, "last_outcome":last, "attempts":int(last != "")}
	var backlog: Array[Dictionary] = []
	story.open(page, {"revision":1}, setup, backlog, "", false)

func verify_loadout(id: String, supply: String, mode: String, aid: String, label: String) -> void:
	for last: String in ["", "draw"]:
		show_mission(id, supply, mode, last, aid)
		check(story.retry_advice.is_empty() and not story.armory_button.text.contains("建议"), "no prompt on first entry or draw")
	show_mission(id, supply, mode, "defeat", aid, 2)
	check(story.retry_advice.is_empty(), "no suggestion before the reserve unlocks")
	show_mission(id, supply, mode, "defeat", aid)
	var advice: Dictionary = story.retry_advice
	check(advice.get("label") == label and story.armory_button.text.contains("军备建议"), "offer " + label)
	if not advice.has("picks"): return
	check(story.text_body.text.contains(advice.brief) and not advice.tip.is_empty(), "briefing explains the tactic")
	var before := {"vanguard":"quiet_net"}
	view.open(story.setup, supply, before, 8, story.view_token, 130, advice)
	check(view.draft == before and view.suggest_button.text == "预览" + label, "opening doesn't equip advice")
	view.suggest_button.pressed.emit()
	check(view.draft == advice.picks and view.selected_requisition == supply and not view.save_button.disabled, "preview keeps supply")
	check(view.status.text.contains(advice.tip) and view.suggest_button.text == "撤销预览", "preview is explained and undoable")
	for slot: String in advice.picks:
		var pick: String = advice.picks[slot]
		var picture: Control = view.slots[slot].picture
		var card: Dictionary = Armory.Model.CATALOG.find(pick)
		check(picture.texture != null and picture.focus == CardView.art_focus(card), "preview uses card framing: " + pick)
		if pick == "silver_bulwark":
			check(is_equal_approx(picture.focus.y, 0.14), "keep Sevi's face in the wide preview")
	var result: Dictionary = Armory.prepare(story.setup, supply, view.draft, true)
	check(result.ok and result.swaps.size() == 3, "all three cards can really be equipped")
	if result.ok:
		var reserved: Array = result.battle.opening.reserved_draws[0]
		check(reserved.size() == 3 and [reserved[0].draw, reserved[1].draw, reserved[2].draw] == [2, 5, 8], "draw reservations")
	view.suggest_button.pressed.emit()
	check(view.draft == before and before.size() == 1 and view.save_button.disabled, "undo restores original without mutations")
	check(view.slots.reserve.picture.focus == Vector2(0.5, 0.38), "undo also resets framing")
	view.open(story.setup, supply, advice.picks, 8, story.view_token, 100, advice)
	check(view.suggest_button.disabled and view.save_button.disabled and view.suggest_button.text == "已装备" + label, "already equipped")
	story.setup["equipped"] = advice.picks.duplicate()
	story._render_page()
	check(story.text_body.text.contains("已装备" + label) and story.text_body.text.contains(advice.tip), "briefing acknowledges saved gear")
	view.open(story.setup, supply, before, 8, story.view_token, 100)
	check(not view.suggest_button.visible and not view.status.text.contains(advice.tip), "new briefing clears advice")

func verify_field_options() -> void:
	show_mission("c12_joint_depot", "", "standard")
	var north: Dictionary = story.retry_advice
	check(north.picks == Armory.ARCHERS and north.brief.contains("只在压阵位装「八响破阵弦」"), "single card alternative keeps the full preview intact")
	check(north.tip.contains("F9、K9") and north.tip.contains("两次"), "north bank names both posts and checks")
	var light := Armory.prepare(story.setup, "", {"reserve":"copper_boltline"}, true)
	check(light.ok and light.swaps.size() == 1 and light.battle.opening.reserved_draws[0][0].draw == 8, "one reserve replacement is playable")
	show_mission("c12_joint_depot", "ferry_pikeman", "standard")
	check(story.retry_advice.is_empty(), "different north bank supply leaves the briefing alone")
	show_mission("c14_tower_channel", "", "standard")
	check(not story.retry_advice.has("picks") and story.text_body.text.contains("暗中有人接应"), "tower loadout awaits matching requisition")
	show_mission("c14_tower_channel", "reed_toll", "standard")
	var tower: Dictionary = story.retry_advice
	check(tower.picks == {"vanguard":"rook_pickets", "company":"breakline_sappers", "reserve":"silver_bulwark"}, "tower preview retains both guards")
	for line: String in [tower.brief, tower.tip]:
		check(line.contains("F6") and line.contains("K9") and line.contains("换防"), "tower rotation remains visible after equipping")
	for supply: String in ["", "reed_watch"]:
		show_mission("c14_upstream_channel", supply, "standard")
		var text: String = story.retry_advice.brief
		check(text.contains("蓝铎") and text.contains("沐绮") and not story.retry_advice.has("picks"), "optional pairing, no loadout change")
		check(text.contains("已随队") == (supply == "reed_watch"), "requisition status agrees with selection")
	var paired := Armory.prepare(story.setup, "reed_watch", {"vanguard":"reedglass_bow"}, true)
	check(paired.ok and paired.swaps.size() == 1 and paired.battle.opening.reserved_draws[0][0].draw == 2, "archers can be combined")
	show_mission("c14_upstream_channel", "mud_sluice", "standard")
	check(story.retry_advice.is_empty(), "other upstream requisition has no archer recommendation")

func run() -> void:
	story = StoryView.new()
	root.add_child(story)
	view = ArmoryView.new()
	root.add_child(view)
	await process_frame
	verify_loadout("c08_isolate", "", "story", "school", "外台军备")
	verify_loadout("c08_buffer", "severed_pullcord", "standard", "kiln", "破阵军备")
	verify_loadout("c08_buffer", "first_wake", "standard", "kiln", "双弓军备")
	verify_loadout("c12_joint_depot", "", "standard", "", "北岸军备")
	verify_loadout("c14_tower_channel", "reed_toll", "standard", "", "护印军备")
	for variant: String in ["c12_split_depot", "c12_hold_depot", "c08_isolate", "c08_buffer"]:
		show_mission(variant, "", "standard")
		check(story.retry_advice.is_empty(), "wrong route or aid is excluded")
	verify_field_options()
	show_mission("c14_upstream_channel", "reed_watch", "story")
	check(story.retry_advice.is_empty(), "standard tips disappear on difficulty change")
	view.queue_free()
	story.queue_free()
	await process_frame
	print("RETRY ADVICE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
