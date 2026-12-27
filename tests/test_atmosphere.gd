extends "res://tests/test_ui.gd"

func _run() -> void:
	ui = preload("res://scenes/main.tscn").instantiate()
	ui.store = Store.new(path)
	ui.store.data.sound = false
	ui.store.data.room_titles = 0
	ui.store.data.motion = true
	root.add_child(ui)
	await settle()
	test_seal_and_undo()
	for motion in [true, false]:
		ui.store.data.motion = motion
		ui.show_home()
		await test_rooms()
		ui.show_rooms("Extra")
		await test_rooms()
	ui.show_home()
	verify(ui.ambient.chapter.is_empty() and ui.ambient._board == null, "Home releases the previous board")
	DirAccess.remove_absolute(path)
	print("ECHO atmosphere: %d checks; %d failures." % [checks, failures])
	quit(1 if failures else 0)

func test_seal_and_undo() -> void:
	ui.open_level(ui.room_index("01"), false, false)
	ui.seal_route()
	verify(not ui.ambient.is_processing(), "An empty recording cannot start a forest animation")
	for letter in ui.session.level.recordings[0]:
		ui.try_move(ui.Puzzle.DIRECTIONS[letter])
	var draft: Dictionary = ui.session.snapshot()
	verify(not ui.ambient.is_processing(), "The forest waits until the route is sealed")
	ui.seal_route()
	verify(ui.session.echoes.size() == 1 and ui.ambient.is_processing(), "Sealing an echo starts the forest animation")
	ui.undo_move()
	verify(ui.session.snapshot() == draft and not ui.ambient.is_processing(), "Undo restores the draft and immediately stops the animation")

func test_rooms() -> void:
	for index in ui.levels.size():
		ui.open_level(index, false, false)
		await process_frame
		var level: Dictionary = ui.session.level
		verify(ui.ambient.chapter == level.chapter and ui.ambient._board == ui.board, "The landscape follows the board in " + level.id)
		var effects := 0
		for route in level.recordings:
			effects += play_route(route)
			ui.seal_route()
			effects += finish_effect()
		effects += play_route(level.final)
		verify(ui.session.cleared(), "The example route clears " + level.id)
		verify((effects > 0) == ui.store.data.motion, "Room feedback respects Motion in " + level.id)

func play_route(route: String) -> int:
	var effects := 0
	for letter in route:
		ui.try_move(ui.Puzzle.DIRECTIONS[letter])
		effects += finish_effect()
	return effects

func finish_effect() -> int:
	if not ui.ambient.is_processing():
		return 0
	var before: Dictionary = ui.session.snapshot()
	# Advance the landscape alone so the test is independent of the frame rate.
	ui.ambient._process(2.0)
	verify(not ui.ambient.is_processing(), "Feedback returns to idle in " + ui.session.level.id)
	verify(ui.session.snapshot() == before, "Landscape motion leaves the puzzle untouched")
	return 1
