extends "res://tests/test_ui.gd"

# Replay a plan through the normal controller, including the save on every move.
func finish(plan: Dictionary) -> void:
	for route in plan.recordings:
		for letter in route:
			ui.try_move(ui.Puzzle.DIRECTIONS[letter])
		ui.seal_route()
	for letter in plan.final:
		ui.try_move(ui.Puzzle.DIRECTIONS[letter])
	await settle()
	verify(ui.session.cleared() and ui.modal_kind == "complete", "Either approach clears the room")
	verify(ui.session.entrance_side() == plan.entrance, "Count the final edge actually crossed")

func point(control: Control) -> Dictionary:
	var p := control.get_global_rect().get_center()
	return {"x": p.x, "y": p.y}

func test_drafts() -> void:
	ui.open_level(ui.room_index("02"), false, false)
	await walk("U")
	var campaign: Dictionary = ui.session.snapshot()
	ui.show_rooms("Extra")
	var index: int = ui.room_index("X06")
	ui.open_level(index, false, false)
	ui.show_rooms("Extra")
	await settle()
	verify(not has_label(room_card(index), "○"), "Just looking at an Extra does not mark it in progress")
	ui.open_level(index, true, false)
	await walk("L")
	ui.show_rooms("Extra")
	await settle()
	verify(has_label(room_card(index), "○"), "A single move is a draft")
	ui.open_level(index, true, false)
	ui.seal_route()
	verify(Store.new(path).has_extra_draft("X06"), "A sealed route counts at beat zero")
	ui.show_timeline(1, 0)
	ui._edit_timeline(1, 0)
	verify(ui.session.tick() == 0 and ui.session.echoes.is_empty() and not ui.session.edit_origin.is_empty(), "Cut back to the beginning")
	ui.store = Store.new(path)
	ui.show_rooms("Extra")
	await settle()
	var card := room_card(index)
	verify(has_label(card, "○") and card.accessibility_description == tr("In progress") and card.tooltip_text == tr("In progress"), "Suspended edit remains visible and labelled")
	await capture("extra-drafts")
	ui.open_level(index, true, false)
	ui.edit_last()
	verify(ui.session.echoes.size() == 1, "Restored edit can be cancelled")
	ui.restart_room()
	verify(not ui.store.has_extra_draft("X06"), "Restart removes the dot")
	ui.show_home()
	await settle()
	await click_named("Continue")
	verify(ui.session.snapshot() == campaign, "Continue restores the same campaign move after playing Extra")

func test_second_side(id: String, reverse: bool, controls: Dictionary) -> void:
	ui.store.data.extra_completed.erase(id)
	ui.store.data.entrances.erase(id)
	ui.show_rooms("Extra")
	var index: int = ui.room_index(id)
	ui.open_level(index, false, false)
	await settle()
	var room: Dictionary = ui.session.level
	var first: Dictionary = room.alternate if reverse else room
	var second: Dictionary = room if reverse else room.alternate
	verify(ui.replay_prompt.is_empty() and ui.hint_plan == room, "Unsolved Extra has the original goal")
	var available: int = ui._chapter_progress("Extra").y
	await finish(first)
	var seen: int = ui._chapter_progress("Extra").x
	var invitation := button_named(ui.RETRY_SIDE[second.entrance])
	verify(available == 5 and seen >= 1, "No new rooms or unlock requirements")
	verify(invitation != null and ui.store.entrances(room) == [first.entrance], "First win offers the other approach")
	await key(KEY_BACKSPACE)
	verify(not ui.session.cleared() and ui.hint_plan == second and ui.replay_prompt == ui.SIDE_GOAL[second.entrance], "Undoing the first win offers the same remaining goal as reloading")
	await key(KEYS[first.final.right(1)])
	invitation = button_named(ui.RETRY_SIDE[second.entrance])
	var primary := button_named("Next Room" if id == "X06" else "Extra")
	verify(primary != null and primary.has_focus(), "The new challenge is never the default action")
	var window := Rect2(Vector2.ZERO, Vector2(root.size))
	verify(window.encloses(ui.modal_panel.get_global_rect()), "Completion dialog fits")
	verify(ui.modal_scroll.get_global_rect().encloses(invitation.get_global_rect()), "The challenge is visible without scrolling")
	await capture("choice-%s-%d-%s" % [id, root.size.x, TranslationServer.get_locale()])
	controls[id] = point(invitation)
	await click(invitation.get_global_rect().get_center())
	verify(ui.modal == null and ui.session.tick() == 0 and ui.session.echoes.is_empty(), "Optional retry starts a fresh plan")
	verify(ui.message_label.text == tr(ui.SIDE_GOAL[second.entrance]), "Show the remaining side without a new HUD row")
	await capture("goal-%s-%d-%s" % [id, root.size.x, TranslationServer.get_locale()])
	ui.show_pause()
	verify(has_label(ui.modal, ui.message_label.text), "Pause keeps the optional goal available")
	ui._resume_game()
	for text in [second.intro] + second.hints:
		if TranslationServer.get_locale() == "zh_CN": verify(tr(text) != text, "Localised challenge clues")
	for i in ui.hint_pages.size() + 1: ui.next_hint()
	await settle()
	verify(ui.route_hint._routes == second.recordings + [second.final], "The hint shows a route through the requested entrance")
	await key(KEY_ESCAPE)
	# Revisiting the first entrance is still a valid solve, but cannot award both.
	await finish(first)
	verify(ui.store.entrances(room) == [first.entrance], "A repeat win cannot count twice")
	await key(KEY_Z)
	verify(not ui.session.cleared() and ui.store.has_extra_draft(id), "Undo the win to edit the actual route")
	ui.store = Store.new(path)
	ui.show_rooms("Extra")
	await settle()
	verify(has_label(room_card(index), "✓") and not has_label(room_card(index), "○"), "Completed status takes precedence over a draft")
	ui.open_level(index, true, false)
	verify(ui.session.tick() == first.final.length() - 1 and ui.hint_plan == second, "Both the retry and the remaining side survive reload")
	ui.restart_room()
	await finish(second)
	verify(Store.new(path).entrances(room).size() == 2, "Both approaches persist across restarts")
	verify(ui._chapter_progress("Extra").x == seen, "One room still gives one completion")
	verify(button_named(ui.RETRY_SIDE[first.entrance]) == null and button_named(ui.RETRY_SIDE[second.entrance]) == null, "Retire the prompt after both wins")
	verify(ui.modal.find_children("*", "Label", true, false).any(func(label): return label.text.contains(tr("Both entrances found"))), "Both approaches acknowledged")
	await capture("both-%s-%d-%s" % [id, root.size.x, TranslationServer.get_locale()])
	await key(KEY_Z)
	verify(ui.replay_prompt.is_empty() and not ui.session.cleared(), "Undo after both entrances never asks for a solved goal")
	await key(KEYS[second.final.right(1)])
	await key(KEY_ESCAPE)
	verify(room_card(index).accessibility_description.contains(tr("Both entrances found")), "The Extra list remembers both sides")

func _run() -> void:
	root.min_size = Vector2i.ONE
	root.size = Vector2i(390,664)
	ui = preload("res://scenes/main.tscn").instantiate()
	ui.store = Store.new(path)
	ui.store.data.sound = false
	ui.store.data.motion = false
	ui.store.data.room_titles = 0
	root.add_child(ui)
	ui.touch_controls = true
	await settle()
	await test_drafts()
	ui.store.data.extra_completed.X06 = {"echoes": 2, "beats": 18}
	ui.show_rooms("Extra")
	ui.open_level(ui.room_index("X06"), true, false)
	verify(ui.store.entrances(ui.session.level).is_empty() and ui.message_label.text == tr("Two entrances. Can you find both?"), "An older win gets no invented side")
	var geometry := {}
	for dims in [Vector2i(1280,820), Vector2i(390,664), Vector2i(320,568), Vector2i(750,279)]:
		root.size = dims
		ui.touch_controls = dims.x < 1280
		await settle()
		for locale in ["en", "zh_CN"]:
			TranslationServer.set_locale(locale)
			ui.store.data.language = locale
			var controls := {}
			for id in ["X06", "X08"]:
				await test_second_side(id, locale == "zh_CN", controls)
			geometry["%s-%d" % [locale, dims.x]] = controls
	var file := FileAccess.open("res://builds/entrance-controls.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(geometry, "\t"))
	file.close()
	DirAccess.remove_absolute(path)
	print("ECHO entrances: %d checks; %d failures." % [checks, failures])
	quit(1 if failures else 0)
