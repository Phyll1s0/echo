extends "res://tests/test_ui.gd"

var original: Dictionary
var save_text: String

func _run() -> void:
	root.min_size = Vector2i.ONE
	ui = preload("res://scenes/main.tscn").instantiate()
	ui.store = Store.new(path)
	ui.store.data.sound = false
	ui.store.data.motion = false
	ui.store.data.room_titles = 0
	root.add_child(ui)
	for dimensions in [Vector2i(390,664), Vector2i(1280,820)]:
		root.size = dimensions
		ui.touch_controls = dimensions.x < 600
		ui.show_home()
		await settle()
		await test_lens()
		await test_vacant_lens()
		await test_shared_edge()
		ui.show_rooms("Extra")
		await test_projection()
		await test_switch()
	DirAccess.remove_absolute(path)
	print("ECHO inspection: %d checks; %d failures." % [checks, failures])
	quit(1 if failures else 0)

func _gate_midpoint(board, index: int) -> Vector2:
	var gate: Dictionary = board.puzzle.gates[index]
	return board.global_position + (board.center_of(gate.a) + board.center_of(gate.b)) * 0.5

func _begin_preview() -> void:
	original = ui.session.snapshot()
	save_text = FileAccess.get_file_as_string(path)
	ui.show_timeline(0, 0)
	await settle()

func _end_preview() -> void:
	await key(KEY_ESCAPE)
	verify(ui.modal == null and ui.session.snapshot() == original, "Inspection preserves the live route")
	verify(FileAccess.get_file_as_string(path) == save_text, "Inspection preserves the saved game")

func test_lens() -> void:
	ui.open_level(ui.room_index("11"), false, false)
	await settle()
	# The echo reaches L at 4, leaves, then meets the player there at 6.
	await walk("LUURLR")
	await key(KEY_ENTER)
	await walk("RLRUUL")
	await click(_gate_midpoint(ui.board, 0))
	verify(ui.board.selected_gate == 0 and ui.session.tick() == 6, "Inspect the live gate without crossing")
	await _begin_preview()
	var tl = ui.timeline
	verify(tl.board.selected_gate == 0 and tl.caption.text.contains("L 0/2"), "A pinned gate follows into the timeline")
	verify(tl._open_beats == [6] and tl.preview.tick() == 0, "Opening markers use pre-move occupancy without moving the cursor")
	await click(_gate_midpoint(tl.board, 0))
	verify(tl.board.selected_gate == -1 and not tl.caption.text.contains("L 0/2"), "Tap the pinned gate to release it")
	verify(tl._open_beats.is_empty(), "Releasing the gate clears its markers")
	await click(_gate_midpoint(tl.board, 0))
	verify(tl.board.selected_gate == 0 and tl.caption.text.contains("L 0/2"), "Select a gate on the preview board")
	tl.step(4)
	verify(tl.caption.text.contains("L 1/2") and tl.caption.text.contains(tr("Closed")), "A single echo cannot power L")
	tl.step(2)
	verify(tl.board.selected_gate == 0 and tl.caption.text.contains("L 2/2") and tl.caption.text.contains(tr("Open")), "Two actors open the pinned gate")
	tl.step(-2)
	verify(tl.caption.text.contains("L 1/2"), "Rewinding recomputes lens occupancy")
	await _end_preview()

func test_vacant_lens() -> void:
	ui.open_level(ui.room_index("17"), false, false)
	await settle()
	# The first echo revisits L on beat 8 after the second has faded.
	await walk("LLUURRLR")
	await key(KEY_ENTER)
	await walk("RRUULL")
	await key(KEY_ENTER)
	await walk("DDRRRDDD")
	await _begin_preview()
	var tl = ui.timeline
	await click(_gate_midpoint(tl.board, -1))
	tl.step(8)
	verify(not tl.preview.plate_on("@") and tl.preview.occupied().count(tl.preview.plates["@"]) == 1, "An unlit lens can still have an occupant")
	verify(tl.caption.text.contains("L") and tl.caption.text.contains(tr("Closed")), "One occupant blocks a gate requiring L empty")
	verify(8 not in tl._open_beats and 9 in tl._open_beats, "The opening marker waits for the last lens occupant to leave")
	tl.step(1)
	verify(tl.caption.text.contains(tr("Open")), "The last occupant fades and the empty-lens gate opens")
	await _end_preview()

func test_shared_edge() -> void:
	ui.open_level(ui.room_index("21"), false, false)
	await settle()
	for i in 2:
		await walk("URR")
		await key(KEY_ENTER)
	await walk("RRR")
	await key(KEY_RIGHT)
	verify(ui.session.tick() == 3 and ui.message_label.text.contains("←") and ui.message_label.text.contains("L 2/2"), "A powered lens cannot override the direction")
	await _begin_preview()
	var tl = ui.timeline
	tl.step(3)
	verify(tl.caption.text.contains("←") and not tl.caption.text.contains(tr("Open")), "A one-way gate reports its allowed direction")
	await click(_gate_midpoint(tl.board, 0))
	await click(_gate_midpoint(tl.board, 0))
	verify(tl.board.selection.has("turn") and tl.board.selected_gate == 0, "Touch selects both devices on the same edge")
	await _end_preview()

func test_projection() -> void:
	ui.open_level(ui.room_index("X07"), false, false)
	await settle()
	for tape in ["LLLULUUU", "RRRURUUU"]:
		await walk(tape)
		await key(KEY_ENTER)
	await _begin_preview()
	var tl = ui.timeline
	var span := Vector2i(5, 7)
	await click(tl.board.global_position + tl.board.center_of(span))
	verify(tl.board.selected_projection == span and tl.caption.text.contains("A + B + C"), "An adjacent projection can be inspected without moving")
	tl.step(8)
	verify(tl.caption.text.contains("C") and not tl.caption.text.contains("A +") and not tl.caption.text.contains("B +"), "Only C is missing when both echoes arrive")
	tl.step(-8)
	verify(tl.caption.text.contains("A + B + C"), "Rewinding restores all three missing signals")
	await _end_preview()

func test_switch() -> void:
	ui.open_level(ui.room_index("X07"), false, false)
	await settle()
	await walk("LLLULULU")
	await _begin_preview()
	var tl = ui.timeline
	var lever := Vector2i(0, 5)
	await click(tl.board.global_position + tl.board.center_of(lever))
	verify(tl.board.selected_switch == lever and tl.caption.text.contains("↑ ↓ ↓"), "Switch lists all linked arrows in order")
	tl.step(8)
	verify(tl.caption.text.contains("↓ ↑ ↑"), "All three linked arrows reverse together")
	tl.step(-1)
	verify(tl.caption.text.contains("↑ ↓ ↓"), "Rewinding undoes the switch in the preview")
	await key(KEY_I)
	verify(tl.preview.tick() == 7 and tl.board.selected_switch == tl.board.VOID_CELL, "Cycle the inspection without scrubbing")
	await _end_preview()
