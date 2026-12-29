extends "res://tests/test_ui.gd"

var geometry := {}

func point(control: Control) -> Dictionary:
	return xy(control.get_global_rect().get_center())

func xy(p: Vector2) -> Dictionary:
	return {"x": p.x, "y": p.y}

func _run() -> void:
	root.min_size = Vector2i.ONE
	ui = preload("res://scenes/main.tscn").instantiate()
	ui.store = Store.new(path)
	ui.store.data.sound = false
	ui.store.data.motion = false
	ui.store.data.room_titles = 0
	root.add_child(ui)
	for size_ in [Vector2i(390,664), Vector2i(1280,820)]:
		root.size = size_
		ui.touch_controls = size_.x < 600
		await settle()
		await test_edit(size_)
	var file := FileAccess.open("res://builds/timeline-controls.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(geometry, "\t"))
	file.close()
	await test_scrub()
	DirAccess.remove_absolute(path)
	print("ECHO timeline: %d checks; %d failures." % [checks,failures])
	quit(1 if failures else 0)

func test_edit(dimensions: Vector2i) -> void:
	ui.open_level(0, false, false)
	await settle()
	await click_named("Timeline")
	verify(ui.timeline.preview.last_beat == 0 and not ui.timeline.edit.visible, "Empty timeline has nothing to edit")
	await key(KEY_ESCAPE)
	await walk("UU")
	await key(KEY_ENTER)
	await walk("R")
	var original = ui.session.snapshot()
	var controls := {"open":point(ui.beat_label), "prompt":point(ui.message_label)}
	await click_named("Timeline")
	var tl = ui.timeline
	controls.next = point(tl.next)
	controls.prev = point(tl.prev)
	controls.close = point(tl.back)
	controls.echo1beat1 = xy(tl.tracks.global_position + tl.point_for(1, 1))
	verify(tl.preview.tick() == 1 and tl.preview.last_beat == 3, "Opening shows current beat and gives the echo a fade frame")
	await click_named("Next Beat")
	verify(tl.preview.tick() == 2 and tl.preview.actors()[0] == null and tl.preview.plate_on("A"), "Previewing shows only the recorded actors")
	await key(KEY_RIGHT)
	verify(not tl.preview.plate_on("A"), "A goes dark when the echo disappears")
	await key(KEY_R)
	await key(KEY_Z)
	await key(KEY_ESCAPE)
	verify(ui.session.snapshot() == original, "Time travel never writes a move or triggers gameplay shortcuts")
	await key(KEY_SPACE)
	tl = ui.timeline
	await click(tl.tracks.global_position + tl.point_for(1, 1))
	verify(tl.actor == 1 and tl.preview.tick() == 1, "Press the echo row to choose a beat")
	controls.edit = point(tl.edit)
	await click(tl.edit.get_global_rect().get_center())
	verify(tl.confirm.visible and ui.session.snapshot() == original, "Editing a previous route needs confirmation")
	await key(KEY_ESCAPE)
	verify(tl.edit.visible and ui.session.snapshot() == original, "Dismiss a cut without leaving the preview")
	await click(tl.edit.get_global_rect().get_center())
	controls.confirm = point(tl.confirm)
	await click_named("Confirm")
	verify(ui.modal == null and ui.session.echoes.is_empty() and ui.session.tick() == 1, "Editing starts exactly at the chosen input")
	ui.open_level(0, true, false)
	await settle()
	await key(KEY_ESCAPE)
	controls.cancel = point(button_named("Cancel Edit"))
	await click_named("Cancel Edit")
	verify(ui.session.snapshot() == original, "Cancel Edit restores all routes after reloading")
	await key(KEY_SPACE)
	await key(KEY_HOME)
	await click(ui.timeline.edit.get_global_rect().get_center())
	verify(ui.session.tick() == 0 and ui.session.echoes.size() == 1, "Rewind only the active trip")
	ui.edit_last()
	verify(ui.session.snapshot() == original, "A draft rewind can also be cancelled")
	geometry["%dx%d" % [dimensions.x, dimensions.y]] = controls

func test_scrub() -> void:
	ui.show_rooms("Extra")
	ui.open_level(1, false, false)
	for tape in ui.session.level.recordings:
		for letter in tape: ui.session.move(ui.Puzzle.DIRECTIONS[letter])
		ui.session.seal()
	for letter in ui.session.level.final.left(4): ui.session.move(ui.Puzzle.DIRECTIONS[letter])
	ui._refresh()
	var original = ui.session.snapshot()
	await key(KEY_SPACE)
	var tl = ui.timeline
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = tl.tracks.global_position + tl.point_for(1, 1)
	Input.parse_input_event(touch)
	var drag := InputEventScreenDrag.new()
	drag.position = tl.tracks.global_position + tl.point_for(2, 9)
	Input.parse_input_event(drag)
	var release := touch.duplicate()
	release.pressed = false
	release.position = drag.position
	Input.parse_input_event(release)
	await settle()
	verify(tl.preview.tick() == 9 and tl.actor == 1, "Dragging scrubs without changing the selected tape")
	for locale in ["en", "zh_CN"]:
		TranslationServer.set_locale(locale)
		for dim in [Vector2i(320,568),Vector2i(390,664),Vector2i(568,320),Vector2i(750,279),Vector2i(844,390),Vector2i(768,1024),Vector2i(1280,820)]:
			root.size = dim
			ui.touch_controls = dim.x < 1000
			await settle()
			tl = ui.timeline
			verify(tl.preview.tick() == 9 and tl.actor == 1, "Rotation preserves time and actor")
			var bounds := Rect2(Vector2.ZERO, Vector2(dim))
			for c in tl.get_children():
				if c.visible:
					verify(bounds.encloses(c.get_global_rect()), "Fits %s %s %s" % [dim, c.name, c.get_rect()])
			verify(tl.board.cell_size() >= 12 and not tl.board.get_rect().intersects(tl.tracks.get_rect()), "Preview board stays readable")
			if dim.x in [320,390,750,1280]: await capture("timeline-%s-%d" % [locale,dim.x])
	await key(KEY_ESCAPE)
	verify(ui.session.snapshot() == original, "Rotation and scrubbing are read-only")
	ui.show_home()
	root.size = Vector2i(320,568)
	ui.touch_controls = true
	ui.open_level(0, false, false)
	await settle()
	for i in 50:
		ui.session.move(Vector2i.UP)
		ui.session.move(Vector2i.DOWN)
	await key(KEY_SPACE)
	tl = ui.timeline
	for code in [KEY_HOME, KEY_END, KEY_LEFT]:
		await key(code)
		var p: Vector2 = tl.point_for(0, tl.preview.tick())
		verify(tl.tracks.get_rect().size.x > p.x and p.x >= 0, "A long draft follows the cursor")
	await key(KEY_ESCAPE)
