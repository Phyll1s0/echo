extends "res://tests/test_ui.gd"

func _run() -> void:
	root.min_size = Vector2i.ONE
	root.size = Vector2i(320,568)
	ui = preload("res://scenes/main.tscn").instantiate()
	ui.store = Store.new(path)
	ui.store.data.motion = false
	ui.store.data.sound = false
	root.add_child(ui)
	ui.touch_controls = true
	ui.open_level(0, false, false)
	await settle()
	await key(KEY_H)
	verify(ui.modal_kind == "hint" and has_label(ui.modal, "Walk to A and tap Leave an Echo. Then take the path to the exit."), "Touch players receive the button name")
	await key(KEY_ESCAPE)
	await walk("UU")
	await key(KEY_ENTER)
	await walk("R")
	var saved = ui.session.snapshot()
	for modifier in ["ctrl_pressed", "meta_pressed", "alt_pressed"]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_R
		event.pressed = true
		event.set(modifier, true)
		ui._input(event)
		verify(ui.session.snapshot() == saved, "Modified shortcuts must not restart a room")
	root.size = Vector2i(750,279)
	ui.open_level(ui.room_index("35"), false, false)
	await settle()
	var star = ui.session.level
	await walk(star.recordings[0])
	await key(KEY_ENTER)
	await walk(star.final.left(-2))
	verify(ui.capacity_label.text.contains("→ A") and ui.capacity_label.text.contains("← B"), "Between two star gates both directions must be readable")
	await key(KEY_LEFT)
	verify(ui.capacity_label.text.contains("← −A") and ui.capacity_label.text.contains("→ B"), "The last star gate needs A empty")
	root.size = Vector2i(320,568)
	ui.show_rooms("Extra")
	for locale in ["en", "zh_CN"]:
		TranslationServer.set_locale(locale)
		ui.open_level(1, false, false)
		await settle()
		var before = ui.session.snapshot()
		for step in ui.session.level.hints.size() + 1:
			await key(KEY_H)
		verify(ui.route_hint.selected_round == 0 and ui.route_hint.next_step == 0, "Example starts on the recording being made")
		await click_named("Exit")
		verify(ui.route_hint.selected_round == 3, "All three echo tabs and the final trip fit")
		root.size = Vector2i(750,279)
		await settle()
		verify(ui.route_hint.selected_round == 3, "Rotation keeps the selected trip")
		await capture("hint-landscape-"+locale)
		await key(KEY_ESCAPE)
		verify(ui.session.snapshot() == before, "Looking at a solution does not play it")
		await walk(ui.session.level.recordings[0].left(1))
		root.size = Vector2i(320,568)
		await settle()
		await key(KEY_H)
		verify(ui.route_hint.next_step == 1, "Reopen on the next arrow after moving")
		await capture("hint-portrait-"+locale)
		await key(KEY_ESCAPE)
	DirAccess.remove_absolute(path)
	print("ECHO hints: %d checks; %d failures." % [checks, failures])
	quit(1 if failures else 0)
