extends "res://tests/test_home_lobby.gd"
## Exercise the real navigation, store, reveal, deck editor and payout wiring.
## Only the final commander removal is staged, to isolate result settlement from combat balance.
func mount() -> void:
	game = MainScene.instantiate()
	game.deck_store = Store.new(slot + ".deck")
	game.settings_store = Settings.new(slot + ".settings")
	game.campaign_session = Session.new(slot)
	root.add_child(game)
	current_scene = game
	await settle()
	game.audio.stop_playback()

func unmount() -> void:
	game.queue_free()
	await settle()

func resize_window(value: Vector2i) -> void:
	if DisplayServer.get_name() == "headless": root.size = value
	else: DisplayServer.window_set_size(value)
	await settle()

func run() -> void:
	root.gui_embed_subwindows = true
	var directory := "user://muster-ui-%s-%s" % [OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(directory)
	if not proof_dir.is_empty(): DirAccess.make_dir_recursive_absolute(proof_dir)
	slot = directory.path_join("main.json")
	await mount()
	await resize_window(Vector2i(1920,1080))
	var base := stable_state()
	check(not FileAccess.file_exists(game.muster_store.path) and game.muster_store.state.tickets == 3, "new collection is read-only until play")
	await screenshot("morning")
	await click(game.council.exit_button)
	check(game.exit_prompt.visible and game.exit_prompt.get_cancel_button().has_focus(),"exit asks first and defaults to cancel")
	await click(game.exit_prompt.get_cancel_button())
	check(not game.exiting and not game.exit_prompt.visible and game.council.exit_button.has_focus(),"cancelling keeps play active and restores focus")
	await click(game.council.muster_button)
	var view: Control = game.muster_view
	check(view.visible and not game.council.visible and view.page == "muster","enter muster with pointer")
	if not view.visible: quit(1); return
	await screenshot("muster")
	game.muster_store._rng.seed = 710042
	await click(view.open_button)
	check(view.page == "reveal" and game.muster_store.state.tickets == 2, "one order spent before revealing")
	var receipt: Array = game.muster_store.state.pending.duplicate(true)
	check(receipt.size() == 5,"exactly five results stored")
	await click(view.next_button)
	check(view.revealed > 0 and view.revealed < 5,"reveal just one result")
	await key(KEY_ESCAPE)
	check(not view.visible and game.council.muster_button.has_focus(),"back leaves pending results and restores focus")
	check(game.council.muster_button.subtitle.contains("继续"),"lobby indicates pending reveal")
	check(stable_state() == base,"opening does not change ongoing game, campaign, deck, settings or battle RNG")
	await unmount()
	await mount()
	await activate(game.council.muster_button,true)
	view = game.muster_view
	check(view.page == "reveal" and game.muster_store.state.pending == receipt, "relaunch restores the same receipt")
	await click(view.skip_button)
	await settle()
	check(view.revealed == 5 and view.finish_button.is_visible_in_tree(), "skip shows full pack")
	await screenshot("reveal")
	await resize_window(Vector2i(1008,672))
	for card: Button in view.reveal_cards:
		check(root.get_visible_rect().grow(1).encloses(card.get_global_rect()),"all result cards fit at minimum window")
	await screenshot("reveal-small")
	await click(view.finish_button)
	check(game.muster_store.state.pending.is_empty() and game.muster_store.state.tickets == 2,"finish only acknowledges receipt")
	await click(view.collection_button)
	check(view.page == "collection","collection reachable")
	await click(view.missing_button)
	check(not view.selected_id.is_empty() and not game.muster_store.state.owned.has(view.selected_id),"missing filter selects an unowned card")
	await click(view.owned_button)
	check(game.muster_store.state.owned.has(view.selected_id) and view.rows.size()==248,"owned filter uses only legal card pool")
	view.search_input.text="夜航师格伦"
	view.search_input.text_changed.emit(view.search_input.text)
	check(view.selected_id=="night_surveyor","search finds a recruited unit by display name")
	view.search_input.clear()
	view.search_input.text_changed.emit("")
	await screenshot("collection-small")
	await resize_window(Vector2i(1440,1000))
	await screenshot("collection")
	await click(view.build_button)
	var editor: Window = game.deck_editor
	check(editor.visible and editor.collection_mode and not view.visible, "collection opens limited editor")
	var incoming := ""
	for row: Dictionary in receipt:
		if row.status == "首获":
			incoming = row.id
			break
	check(not incoming.is_empty(),"fixed pack includes a new order")
	if not incoming.is_empty():
		var old_id: String = editor.draft.keys()[0]
		editor._change(old_id,-1)
		editor._change(incoming,1)
		check(editor.draft.get(incoming,0) == 1, "new card can replace a starter")
		await click(editor.get_ok_button())
		check(not editor.visible and game.custom_deck.cards.get(incoming,0)==1 and game.council.selected_deck=="custom","save legal collection deck and select it")
	await click(game.council.home_editor_button)
	check(editor.visible and not editor.collection_mode,"free mode remains independent")
	await click(editor.get_cancel_button())
	check(not editor.visible and game.council.home_editor_button.has_focus(),"close free editor and restore lobby focus")
	await click(game.council.skirmish_tab)
	check(game.council.page_id=="skirmish" and game.council.start_button.is_visible_in_tree(),"skirmish page ready")
	await click(game.council.start_button)
	check(game.has_started and game.current_deck=="custom" and game.muster_match==game.battle,"new collection deck starts real skirmish")
	check(game.battle.deck(0).cards.get(incoming,0)==1, "recruited card reaches the battle deck")
	var match_key: String = game.muster_match_id
	game.battle.confirm_opening(0,[])
	game.battle.confirm_opening(1,[])
	game.opening_view.hide()
	game.battle.units.erase(game.battle.commander(1))
	game.battle._check_winner()
	for i: int in range(3): game._refresh()
	check(game.muster_store.state.tickets==3 and game.muster_store.state.wins.has(match_key),"one win pays once across repeated result rendering")
	await unmount()
	check(DirAccess.copy_absolute(fixture_root.path_join("v048-completed-main.json"),slot)==OK,"completed main fixture installed")
	var digest := FileAccess.get_sha256(slot)
	await mount()
	var blocker: String = game.muster_store.path + ".tmp"
	check(DirAccess.make_dir_absolute(blocker)==OK,"simulate chapter-reward write failure")
	await click(game.council.new_campaign_button)
	await click(game.campaign_confirmation.get_ok_button())
	check(game.muster_error.visible and FileAccess.get_sha256(slot)==digest and not game.story_view.visible,"failed chapter payout preserves previous completed main")
	await click(game.muster_error.get_ok_button())
	check(DirAccess.remove_absolute(blocker)==OK,"restore writable profile")
	await click(game.council.muster_button)
	check(game.muster_store.state.tickets == 57 and game.muster_store.state.chapters == 18,"existing main gets all 18 chapter grants plus win")
	await key(KEY_ESCAPE)
	await click(game.council.muster_button)
	check(game.muster_store.state.tickets == 57 and FileAccess.get_sha256(slot) == digest,"repeat entry preserves rewards and main bytes")
	# Spend earned orders through the production store until a real exchange is affordable.
	var store: RefCounted = game.muster_store
	store._rng.seed=710043
	while store.state.tickets > 0 and store.state.seals < 3:
		if not store.open_pack(store.state.revision).ok or not store.finish_pack(store.state.revision).ok: break
	check(store.state.seals >= 3,"earned packs produce exchangeable duplicates")
	await click(game.muster_view.collection_button)
	await click(game.muster_view.missing_button)
	var chosen: String = game.muster_view.selected_id
	var initial_seals: int = store.state.seals
	await click(game.muster_view.craft_button)
	await key(KEY_ESCAPE)
	check(not game.muster_view.confirm_button.is_visible_in_tree() and store.state.seals==initial_seals,"cancel exchange without charge")
	await click(game.muster_view.craft_button)
	await click(game.muster_view.confirm_button)
	check(store.state.seals==initial_seals-3 and store.state.owned.get(chosen)==1 and not game.muster_view.rows[chosen].visible,"exchange one missing card and update list")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await key(KEY_F10)
	var options: Window = game.options
	check(options.visible,"settings opened")
	options.fps_limit.select(0)
	options.mute_unfocused.button_pressed = true
	await screenshot("settings")
	await click(options.get_ok_button())
	check(Engine.max_fps==30 and game.settings.values.mute_unfocused,"frame cap and focus setting applied")
	game.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(AudioServer.is_bus_mute(0),"focus loss mutes master")
	game.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(not AudioServer.is_bus_mute(0),"focus return restores audio")
	await unmount()
	await mount()
	check(Engine.max_fps==30 and game.settings.values.mute_unfocused,"settings survive reloading")
	game.settings.values.reduce_motion=true
	await click(game.council.muster_button)
	await click(game.muster_view.open_button)
	await settle()
	check(game.muster_store.state.pending.size()==5,"reduced motion still grants five cards")
	await unmount()
	print("MUSTER UI: %d CHECKS | %d FAILURES | DISPLAY: %s" % [checks,failures,DisplayServer.get_name()])
	quit(1 if failures else 0)
