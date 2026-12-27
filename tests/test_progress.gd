extends "res://tests/test_ui.gd"

func _run() -> void:
	ui = preload("res://scenes/main.tscn").instantiate()
	ui.store = Store.new(path)
	ui.store.data.sound = false
	ui.store.data.motion = false
	ui.store.data.room_titles = 0
	root.add_child(ui)
	await settle()

	ui.open_level(ui.room_index("01"), true)
	await walk("UU")
	await key(KEY_ENTER)
	await walk("RR")
	var first: Dictionary = ui.session.snapshot()
	ui.open_level(ui.room_index("11"), true)
	verify(not ui.store.has_campaign_draft("11"), "A room preview does not count as a route")
	await walk("LUUR")
	await key(KEY_ENTER)
	await walk("R")
	ui.edit_last()
	ui.undo_move()
	var editing: Dictionary = ui.session.snapshot()
	var reloaded = Store.new(path)
	verify(reloaded.data.session.level_id == "11", "Continue follows the most recently played room")
	verify(reloaded.has_campaign_draft("01") and reloaded.has_campaign_draft("11"), "Both rooms have saved routes")
	ui.store = reloaded
	ui.open_level(ui.room_index("01"), true)
	verify(ui.session.snapshot() == first and ui.session.gate_open(ui.session.gates[0]), "Changing rooms preserves plate occupancy and tapes")
	await walk("RR")
	verify(ui.session.cleared() and ui.store.data.completed.has("01"), "Finishing the first room persists completion")
	ui.store = Store.new(path)
	verify(ui.store.campaign_draft("01").is_empty() and ui.store.data.session.level_id == "11", "Completion removes only that room and resumes the prior draft")
	ui.open_level(ui.room_index("11"), true)
	verify(JSON.parse_string(JSON.stringify(ui.session.snapshot())) == JSON.parse_string(JSON.stringify(editing)), "A suspended edit survives a different room's completion")
	ui.edit_last()
	verify(ui.session.tick() == 1 and ui.session.echoes.size() == 1, "Cancelled edit restores the original lens route")
	ui.restart_room()
	verify(not Store.new(path).has_campaign_draft("11"), "Restart clears the active route")

	# Simulate a save from before the per-room archive existed.
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 1, "session": first}))
	file.close()
	ui.store = Store.new(path)
	ui.open_level(ui.room_index("11"), true)
	ui.store = Store.new(path)
	ui.open_level(ui.room_index("01"), true)
	verify(ui.session.snapshot() == first, "The old single draft survives opening another room first")
	DirAccess.remove_absolute(path)
	print("ECHO progress: %d checks; %d failures." % [checks, failures])
	quit(1 if failures else 0)
