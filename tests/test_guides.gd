extends "res://tests/test_ui.gd"

func click_named(value: String) -> void:
	var button := button_named(value)
	if button != null and ui.modal_scroll != null:
		ui.modal_scroll.ensure_control_visible(button)
		await settle()
	await super.click_named(value)

# Captions describe the frame after the input. Check the beats where advice
# about the next move would be wrong one frame earlier or later.
func check_frame(demo) -> void:
	var puzzle = demo.puzzle
	var frame := "%s/%d" % [demo.info.title, demo.step_index]
	verify(demo.caption.text == tr(demo.info.steps[demo.step_index][1]), "Caption follows input " + frame)
	verify(puzzle.cleared() == (demo.step_index == demo.info.steps.size() - 1), "Exit is the last frame " + frame)
	match frame:
		"Leave an Echo/5":
			verify(puzzle.tick() == 2 and puzzle.plate_on("A") and puzzle.can_move(Vector2i.RIGHT), "First Trace opens before move three")
		"Leave an Echo/6":
			verify(puzzle.echo_position(0) == null and puzzle.player().x == 3, "The echo fades one move before the exit")
		"Leave an Echo/7":
			var first: Dictionary = ui.campaign_levels[0]
			verify(puzzle.level.rows == first.rows and puzzle.snapshot().draft_inputs == first.final and puzzle.snapshot().echo_inputs == first.recordings, "First demo matches the playable route")
		"Move Together/4":
			verify(puzzle.plate_on("A") and puzzle.plate_on("B") and puzzle.can_move(Vector2i.DOWN), "Both plates light before crossing")
		"Move Together/5":
			verify(puzzle.echo_position(0) == null and puzzle.echo_position(1) == null, "Both echoes fade on crossing")
		"Arrow Gates/3":
			verify(puzzle.player().x == 1 and puzzle.turn_direction(0, puzzle.mechanism_state()) == Vector2i.RIGHT, "Crossing back turns the arrow right")
		"Meet on the Lens/3":
			verify(puzzle.plate_on("@") and puzzle.can_move(Vector2i.RIGHT), "Player and echo meet before crossing")
		"Meet on the Lens/4":
			verify(not puzzle.plate_on("@") and puzzle.player().x == 3, "Lens is dark after crossing")
		"Leave a Space/2":
			verify(not puzzle.plate_on("A") and puzzle.gate_open(puzzle.gates[1]), "Minus A is ready before the final step")
		"Lava Cycle/3":
			verify(puzzle.lava[puzzle.player()] == 1 and puzzle.lava_safe(puzzle.player(), puzzle.tick()), "Group two is safe at landing")
		"Portals/1", "Chains/1":
			verify(puzzle.player() in puzzle.portals and puzzle.tick() == 1, "Still at the far ring after one move")
		"Mirror Routes/4":
			verify(puzzle.echo_position(0) == null, "Reflection fades on arrival")
		"Orbital Rendezvous/2":
			verify(puzzle.echo_position(0) == puzzle.plates.A and puzzle.can_move(Vector2i.DOWN), "First A lets the player record B")
			var alone = ui.Puzzle.new(demo.info.merged({"max_echoes": 2}))
			verify(alone.move(Vector2i.RIGHT) and alone.move(Vector2i.RIGHT) and not alone.can_move(Vector2i.DOWN), "Without the earlier recording the B trip is blocked")
		"Orbital Rendezvous/5":
			verify(puzzle.tick() == 0 and puzzle.echoes.size() == 2, "The second route is now recorded")
		"Orbital Rendezvous/8":
			verify(not puzzle.plate_on("A"), "Echo one leaves A in between")
		"Orbital Rendezvous/9":
			verify(puzzle.echo_position(0) == puzzle.plates.A and puzzle.echo_position(1) == puzzle.plates.B and puzzle.can_move(Vector2i.DOWN), "The return to A and arrival on B open the exit")
		"Holographic Bridges/3":
			verify(puzzle.player() in puzzle.projections and not puzzle.projection_active(puzzle.player()) and puzzle.can_move(Vector2i.RIGHT), "Player can leave the dark span")
		"Holographic Bridges/4":
			verify(puzzle.player() not in puzzle.projections, "Back on solid ground")

func _run() -> void:
	root.min_size = Vector2i(1, 1)
	ui = preload("res://scenes/main.tscn").instantiate()
	ui.store = Store.new(path)
	ui.store.data.sound = false
	ui.store.data.motion = false
	ui.store.data.room_titles = 0
	root.add_child(ui)
	await settle()
	var entry_rooms: Array[int] = []
	for id in ["01","30","05","07","08","11","15","32","21","22","26","27","29","31","37","41"]:
		entry_rooms.append(ui.room_index(id))
	for i in ui.levels.size():
		ui.open_level(i, false, false)
		await settle()
		verify((button_named("Chapter Guide") != null) == (i in entry_rooms), "Only chapter openings have a guide: " + str(i))
	for locale in ["en", "zh_CN"]:
		TranslationServer.set_locale(locale)
		ui.store.data.language = locale
		for dimensions in [Vector2i(1280,820), Vector2i(390,664), Vector2i(320,568), Vector2i(750,279)]:
			root.size = dimensions
			ui.touch_controls = dimensions.x != 1280
			await settle()
			for i in entry_rooms:
				ui.open_level(i, false, false)
				await settle()
				var snapshot: Dictionary = ui.session.snapshot()
				var saved: Dictionary = ui.store.data.duplicate(true)
				await click_named("Chapter Guide")
				verify(ui.modal_kind == "guide", "Question mark opens chapter guide")
				if ui.session.level.id == "08":
					verify(ui.guide_demo.info.title == "Bridges", "The first bridge opens its own demonstration")
				var count: int = ui.ChapterGuide.PAGES[ui.session.level.chapter].size()
				for tab in count:
					if tab != ui.guide_page:
						await click_named(ui.ChapterGuide.PAGES[ui.session.level.chapter][tab].title)
					await settle()
					var demo = ui.guide_demo
					verify(not demo.playing, "Motion off starts a manual demo")
					if locale == "zh_CN":
						verify(tr(demo.info.title) != demo.info.title and tr(demo.info.body) != demo.info.body, "Guide heading and rules are translated")
						verify(demo.caption.text != demo.info.steps[0][1] and not demo.caption.text.begins_with("Tap "), "Opening caption is translated")
					var bounds := Rect2(Vector2.ZERO, Vector2(dimensions))
					verify(bounds.encloses(ui.modal_panel.get_global_rect()), "Guide fits viewport " + str(dimensions))
					verify(bounds.encloses(button_named("Close Guide").get_global_rect()), "Close remains reachable")
					var view: Rect2 = ui.modal_scroll.get_global_rect()
					var prompt := "%s %s %s" % [locale, dimensions, demo.info.title]
					verify(view.encloses(demo.board.get_global_rect()) and view.encloses(demo.caption.get_global_rect()), "Board and caption fit together " + prompt)
					for button in ui.modal.find_children("*", "Button", true, false):
						verify(view.encloses(button.get_global_rect()), "Controls fit without scrolling " + prompt + " " + button.text)
					verify(demo.board.cell_size() >= 30, "Demo tiles stay readable")
					for node in ui.modal.find_children("*", "Label", true, false):
						verify(node.get_global_rect().end.x <= dimensions.x, "Guide text wraps horizontally")
					for cycle in 2:
						for step in range(1, demo.info.steps.size()):
							demo.advance()
							if cycle == 0 and dimensions.x == 1280: check_frame(demo)
							if locale == "zh_CN": verify(demo.caption.text != demo.info.steps[step][1], "Demo captions are translated")
						verify(demo.puzzle.cleared(), "Every demo reaches its illustrated goal")
						demo.advance()
						verify(demo.step_index == 0 and demo.puzzle.tick() == 0, "Loop restores demo start")
					verify(ui.session.snapshot() == snapshot and ui.store.data == saved, "Demo does not alter the room or progress")
					await key(KEY_R)
					await key(KEY_UP)
					await key(KEY_Z)
					verify(ui.modal_kind == "guide" and ui.session.snapshot() == snapshot, "Guide blocks gameplay keyboard input")
					if dimensions.y >= 568:
						await click_named("Next Step")
						verify(demo.step_index == 1 and not demo.playing, "Next Step advances once and pauses")
						await click_named("Play Demo")
						verify(demo.playing, "Playback can be started manually")
						demo._process(2.1)
						verify(demo.step_index == 2, "Playback advances its isolated puzzle")
						demo.playing = false
					if dimensions == Vector2i(390,664) or dimensions == Vector2i(1280,820):
						await capture("guide-%s-%s-%d-%d" % [locale, str(dimensions.x), i, tab])
				await key(KEY_ESCAPE)
				verify(ui.modal == null and ui.session.snapshot() == snapshot, "Esc closes guide without altering the round")
				verify(get_root().gui_get_focus_owner().accessibility_name == tr("Chapter Guide"), "Focus returns to question mark")
	# Reflow a live demo while the real room has an echo and an undo history.
	TranslationServer.set_locale("en")
	ui.store.data.language = "en"
	ui.store.data.motion = true
	root.size = Vector2i(390,664)
	ui.open_level(0, false, false)
	await settle()
	await walk("UU")
	ui.seal_route()
	ui.try_move(Vector2i.RIGHT)
	var live = ui.session
	var snapshot: Dictionary = live.snapshot()
	await click_named("Chapter Guide")
	verify(ui.guide_demo.playing, "Motion on loops automatically")
	ui.guide_demo.next_step()
	ui.guide_demo.next_step()
	root.size = Vector2i(844,390)
	await settle()
	verify(ui.modal_kind == "guide" and ui.guide_demo.step_index == 2 and not ui.guide_demo.playing, "Rotation preserves demo step and playback state")
	await click_named("Close Guide")
	verify(ui.session == live and ui.session.snapshot() == snapshot, "Closing after rotation preserves the live room")
	ui.undo_move()
	verify(ui.session.tick() == 0 and ui.session.echoes.size() == 1, "Undo still works after guide")
	var old_room: Dictionary = ui.campaign_levels[ui.room_index("18")].duplicate(true)
	old_room.id = "X01"
	old_room.chapter = "Extra"
	var old_puzzle = ui.Puzzle.new(old_room)
	old_puzzle.move(Vector2i.UP)
	old_puzzle.move(Vector2i.UP)
	old_puzzle.seal()
	old_puzzle.move(Vector2i.UP)
	old_puzzle.rerecord_last()
	ui.store.data.extra_sessions.X01 = old_puzzle.snapshot()
	ui.store.data.extra_completed.X02 = {"echoes": 2, "beats": 9}
	var campaign: Dictionary = ui.store.data.session.duplicate(true)
	ui.store.flush()
	ui.store = Store.new(path)
	verify(ui.store.data.completed.has("19") and not ui.store.data.extra_completed.has("X02"), "Old Extra completion migrates to Wonderland")
	verify(ui.store.data.session == JSON.parse_string(JSON.stringify(campaign)) and ui.store.data.extra_sessions.has("X01"), "Migration preserves the current campaign and unopened draft")
	ui.show_rooms("Wonderland")
	ui.open_level(ui.room_index("18"), true, false)
	verify(ui.session.level.id == "18" and ui.session.tick() == 2 and ui.session.player() == old_puzzle.player(), "Wonderland resumes the old Extra draft")
	verify(not ui.store.data.extra_sessions.has("X01") and ui.store.data.session.level_id == "18", "Opening the migrated room stores its new identity")
	verify(ui.session.cancel_edit() and ui.session.echoes.size() == 1 and ui.session.tick() == 1, "A migrated edit can still restore the previous plan")
	DirAccess.remove_absolute(path)
	print("ECHO guides: %d checks; %d failures." % [checks, failures])
	quit(1 if failures else 0)
