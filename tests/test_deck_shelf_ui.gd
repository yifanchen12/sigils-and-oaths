extends "res://tests/test_home_lobby.gd"
## Four named fixtures are written through the production store. All later edits,
## choices, confirmations and deletes travel through the running editor.
const Decks = preload("res://data/decks.tres")
const NAMES := ["霜港夜巡","铜门绝唱","余烬来信","渡口伏兵"]
const PRESETS := ["balanced","assault","bastion","ambush"]
var editor: Window
var shelf: Control
var save_path := ""

func mount() -> void:
	game = MainScene.instantiate()
	game.deck_store = Store.new(save_path)
	game.settings_store = Settings.new(slot + ".settings")
	game.campaign_session = Session.new(slot)
	root.add_child(game)
	current_scene = game
	await settle()
	game.audio.stop_playback()
	editor = game.deck_editor
	shelf = editor.shelf

func unmount() -> void:
	game.queue_free()
	await settle()

func resize_window(value: Vector2i) -> void:
	if DisplayServer.get_name() == "headless": root.size = value
	else: DisplayServer.window_set_size(value)
	await settle()

func library() -> Dictionary:
	return Store.new(save_path).load_library()

func check_layout(context: String) -> void:
	var available := Rect2(Vector2.ZERO,Vector2(editor.size))
	var actions: Array = Array(shelf.buttons) + [shelf.edit_button,shelf.equip_button,
			shelf.copy_button,shelf.delete_button,shelf.back_button]
	var outside: Array[String] = []
	var overlap: Array[String] = []
	for i: int in range(actions.size()):
		var button: Button = actions[i]
		var area := button.get_global_rect()
		if not button.is_visible_in_tree() or not available.grow(1).encloses(area) or area.size.y<32:
			outside.append(str(button.name))
		for j: int in range(i):
			if area.grow(-1).intersects(actions[j].get_global_rect()): overlap.append(str(button.name))
	var labels: Array[String] = []
	label_problems(shelf,available,labels)
	check(root.get_visible_rect().grow(1).encloses(Rect2(Vector2(editor.position),Vector2(editor.size))), context+" window fits root")
	check(outside.is_empty(),context+" all six covers and five actions fit",outside)
	check(overlap.is_empty(),context+" clickable targets do not overlap",overlap)
	check(labels.is_empty(),context+" labels remain on screen",labels)

func enter_name(value: String) -> void:
	await click(editor.slot_name)
	editor.slot_name.select_all()
	editor.push_text_input(value)
	await settle()
	check(editor.slot_name.text==value,"editor accepts Chinese deck name",editor.slot_name.text)

func run() -> void:
	root.gui_embed_subwindows=true
	var directory := "user://deck-shelf-ui-%s-%s" % [OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	if not proof_dir.is_empty(): DirAccess.make_dir_recursive_absolute(proof_dir)
	slot = directory.path_join("main.json")
	save_path = slot+".deck"
	var writer := Store.new(save_path)
	var saved := writer.load_library()
	for i: int in range(4):
		saved = writer.save_slot(i,NAMES[i],Decks.find(PRESETS[i]).cards,saved.revision)
		check(saved.ok,"create named fixture %d" % i)
	saved = writer.select_slot(0,saved.revision)
	check(saved.ok,"select an initial deck")
	await mount()
	var store_capture := OS.get_cmdline_user_args().has("--store-captures")
	await resize_window(Vector2i(1920,1080) if store_capture else Vector2i(1440,1000))
	var initial := FileAccess.get_sha256(save_path)
	await click(game.council.home_editor_button)
	check(editor.visible and editor.slot_name.text==NAMES[0] and not shelf.visible,"home opens the selected deck")
	if not editor.visible: quit(1); return
	await screenshot("deck-editor")
	var original: Dictionary = editor.draft.duplicate()
	await click(editor.rows.sword.entry)
	check(editor._total()==29 and editor.draft.sword==original.sword-1 and editor.get_ok_button().disabled,"remove one copy from the mana-sorted list")
	await click(editor.rows.sword.view)
	check(editor.draft==original and not editor._dirty(),"add it back without a false discard prompt")
	await click(editor.shelf_button)
	check(shelf.is_visible_in_tree() and shelf.buttons.size()==6,"open all six covers")
	if not shelf.is_visible_in_tree(): quit(1); return
	check_layout("large")
	await screenshot("deck-shelf")
	await resize_window(Vector2i(1008,672))
	check_layout("minimum")
	await screenshot("deck-small")
	for i: int in range(6):
		await click(shelf.buttons[i])
		check(shelf.selected_index==i and shelf.buttons[i].has_focus(),"select cover %d by pointer" % i)
		check(shelf.delete_button.disabled==(i>=4) and shelf.equip_button.disabled==(i>=4),"only occupied volumes can be deployed or deleted")
	await click(shelf.buttons[0])
	await click(shelf.copy_button)
	check(not shelf.visible and editor.slot_index==4 and editor.draft==saved.slots[0].cards,"copy uses first empty slot")
	check(FileAccess.get_sha256(save_path)==initial,"copy is a draft, no disk change")
	await enter_name("未寄出的信")
	await click(editor.shelf_button)
	await click(shelf.buttons[1])
	await click(shelf.edit_button)
	check(editor.guard.visible and editor.guard.get_cancel_button().has_focus(),"switching away from draft asks and defaults to cancel")
	if not editor.guard.visible: quit(1); return
	await click(editor.guard.get_cancel_button())
	check(not editor.guard.visible and shelf.visible and editor.slot_index==4,"cancel preserves the original draft")
	await click(shelf.back_button)
	check(editor.slot_name.text=="未寄出的信" and not shelf.visible,"return to the exact unsaved name")
	await click(editor.shelf_button)
	await click(shelf.buttons[1])
	await click(shelf.edit_button)
	await click(editor.guard.get_ok_button())
	check(not editor.guard.visible and not shelf.visible and editor.slot_index==1 and editor.slot_name.text==NAMES[1],"confirm discards only the draft")
	check(FileAccess.get_sha256(save_path)==initial,"discard did not overwrite any saved deck")
	await click(editor._save_as)
	check(editor.slot_index==4 and editor.draft==saved.slots[1].cards and library().slots[4].is_empty(),"save as prepares a new volume without writing")
	await enter_name("春潮骑队")
	await click(editor.get_ok_button())
	var updated := library()
	check(not editor.visible and updated.active==4 and updated.slots[4].name=="春潮骑队","save as selects the newly named deck")
	check(updated.slots[1]==saved.slots[1] and updated.slots[4].cards==saved.slots[1].cards,"save as preserves its source and cards")
	await click(game.council.home_editor_button)
	await enter_name("北桥骑队")
	await click(editor.get_ok_button())
	check(library().slots[4].name=="北桥骑队" and game.custom_deck.name=="北桥骑队","rename persists in place and refreshes the lobby")
	await unmount()
	await mount()
	check(game.custom_deck.name=="北桥骑队" and game.custom_deck.slot==4,"active name and index survive relaunch")
	var before_collection := FileAccess.get_sha256(save_path)
	await click(game.council.muster_button)
	await click(game.muster_view.collection_button)
	await click(game.muster_view.build_button)
	check(editor.visible and editor.collection_mode and editor.draft==Decks.find("balanced").cards,"collection starts from legal fallback")
	await click(editor.shelf_button)
	await click(shelf.buttons[4])
	check(shelf.edit_button.disabled and shelf.copy_button.disabled and shelf.equip_button.disabled and shelf._info.text.contains("缺"),"unowned copies explain why the deck cannot be edited, copied or used")
	await click(shelf.edit_button)
	await click(shelf.equip_button)
	check(shelf.visible and FileAccess.get_sha256(save_path)==before_collection,"blocked controls cannot mutate saved decks")
	await click(shelf.buttons[0])
	check(not shelf.edit_button.disabled and not shelf.equip_button.disabled,"owned deck remains usable")
	await click(shelf.equip_button)
	check(not editor.visible and library().active==0 and game.custom_deck.name==NAMES[0],"equip an owned deck through collection")
	await click(game.council.home_editor_button)
	await click(editor.shelf_button)
	await click(shelf.buttons[0])
	var before_delete := FileAccess.get_sha256(save_path)
	await click(shelf.delete_button)
	check(editor.guard.visible and editor.guard.dialog_text.contains(NAMES[0]),"deletion asks about the selected deck")
	await click(editor.guard.get_cancel_button())
	check(not editor.guard.visible and FileAccess.get_sha256(save_path)==before_delete,"cancel deletion preserves exact save bytes")
	for i: int in range(5):
		await click(shelf.buttons[i])
		await click(shelf.delete_button)
		check(editor.guard.visible,"confirm deletion %d" % i)
		await click(editor.guard.get_ok_button())
		var current := library()
		check(current.slots[i].is_empty() and current.active==(i+1 if i<4 else -1),"delete selects next saved deck or none")
	check(game.custom_deck.is_empty() and game.council.selected_deck=="balanced","last deletion restores balanced preset")
	check(game.council.deck_choice.item_count==Decks.decks.size() and game.council.deck_choice.get_selected_metadata()=="balanced","last deletion removes custom choices")
	await click(shelf.back_button)
	await click(editor.get_cancel_button())
	check(not editor.visible and game.council.home_editor_button.has_focus(),"return home after clearing the shelf")
	await unmount()
	await mount()
	check(game.custom_deck.is_empty() and game.council.selected_deck=="balanced" and library().active==-1,"no deleted deck returns from backup")
	await unmount()
	print("DECK SHELF UI: %d CHECKS | %d FAILURES | DISPLAY: %s" % [checks,failures,DisplayServer.get_name()])
	quit(1 if failures else 0)
