extends SceneTree

const Puzzle = preload("res://scripts/puzzle.gd")
const Preview = preload("res://scripts/timeline_preview.gd")
var checks := 0
var failures := 0

func verify(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)

func walk(puzzle: Puzzle, letters: String) -> void:
	for letter in letters:
		verify(puzzle.move(Puzzle.DIRECTIONS[letter]), "Valid route input in " + puzzle.level.id)

func _initialize() -> void:
	var levels: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json"))
	levels.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://data/extra.json")))
	for level in levels:
		check_room(level)
	check_future()
	check_invalid_edits()
	print("ECHO timeline rules: %d checks; %d failures." % [checks, failures])
	quit(1 if failures else 0)

func check_room(level: Dictionary) -> void:
	var live := Puzzle.new(level)
	var prefix := [live.snapshot()]
	for route in level.recordings:
		walk(live, route)
		verify(live.seal(), "Seal reference tape in " + level.id)
		prefix.append(live.snapshot())

	var frames := []
	# Check scrubbing against actual history, including offsets through portals.
	for letter in level.final:
		frames.append([live.actors(), live.occupied(), live.mechanism_state(), live.lava_phase()])
		if frames.size() < level.final.length():
			walk(live, letter)
	var original := live.snapshot()
	var preview := Preview.new(live)
	verify(preview.tick() == live.tick() and preview.last_beat >= live.tick(), "A preview opens at the current beat")
	for beat in range(live.tick(), -1, -1):
		preview.seek(beat)
		var frame := [preview.actors(), preview.occupied(), preview.mechanism_state(), preview.lava_phase()]
		verify(frame == frames[beat], "%s reproduces frame %d" % [level.id, beat])
	verify(live.snapshot() == original, "Scrubbing left the original session intact")

	# Cut every tape in isolation. The resulting world must match a real replay
	# with just the older recordings, even when a later actor switched a device.
	for actor in range(1, live.echoes.size() + 1):
		var route: String = level.recordings[actor - 1]
		var beat := route.length() / 2
		var expected := Puzzle.new(level)
		verify(expected.restore(prefix[actor - 1]), "Restore the older recordings")
		walk(expected, route.left(beat))
		verify(live.edit_from(actor, beat), "Open a recorded prefix in " + level.id)
		verify(live.echoes == expected.echoes and live.draft_steps == expected.draft_steps and live.mechanism_history == expected.mechanism_history, "Editing discards only the dependent suffix")
		var loaded := Puzzle.new(level)
		verify(loaded.restore(JSON.parse_string(JSON.stringify(live.snapshot()))), "Reload a suspended edit")
		verify(loaded.cancel_edit() and loaded.snapshot() == original, "Reloaded cancellation restores all actors")
		verify(live.cancel_edit() and live.snapshot() == original, "Cancel restores the live plan")

func check_future() -> void:
	var live := Puzzle.new({
		"id": "future", "max_echoes": 2, "gates": [], "lava_groups": 4,
		"rows": ["S>>.##*bX", "A...#####"],
		"portals": [{"id": "I", "a": [3, 0], "b": [6, 0]}],
		"turnstiles": [[[1, 0], [2, 0]]],
		"projections": [{"cells": [[2, 1]], "requires": ["A"]}]
	})
	walk(live, "DRUR")
	verify(live.seal(), "Record a route across a switch")
	walk(live, "D")
	var view := Preview.new(live)
	verify(view.last_beat == 5 and view.projection_active(Vector2i(2, 1)), "Show the final echo's first absent beat")
	view.seek(2)
	verify(view.actors()[0] == null and view.occupied() == [Vector2i(1, 1)] and not view.projection_active(Vector2i(2, 1)), "The player disappears and cannot keep a projector on")
	view.seek(3)
	verify(view.mechanism_state() == 3 and view.echo_position(0) == Vector2i(6, 0), "Current, reversing edge and portal landing trigger together")
	verify(view.actor_step(1).jumps == [4] and view.lava_phase() == 3, "A transported beat keeps its full path and phase")
	view.seek(100)
	verify(view.tick() == 5 and view.occupied().is_empty() and view.mechanism_state() == 3, "Fading preserves the switched bank")
	view.seek(-1)
	verify(view.tick() == 0 and view.actors() == [live.start, live.start] and view.mechanism_state() == 0, "Seek back to the first frame")
	verify(not view.move(Vector2i.DOWN) and not view.undo() and not view.seal() and not view.edit_from(1, 0), "Preview controls cannot edit a route")
	verify(live.edit_from(1, 3) and live.draft_steps.back().jumps == [4], "An echo cut retains intermediate jumps")
	verify(live.edit_from(0, 1) and live.cancel_edit() and live.echoes.size() == 1 and live.tick() == 1, "A second cut retains the initial cancel point")
	live.reset_all()
	view.seek(4)
	verify(view.echo_position(0) == Vector2i(7, 0), "The preview owns a detached timeline")

	var joint := Puzzle.new({
		"id": "joint", "rows": ["S*@.X"], "max_echoes": 2,
		"gates": [{"a": [3, 0], "b": [4, 0], "requires": ["@"]}]
	})
	for route in ["RR", "RRR"]:
		walk(joint, route)
		verify(joint.seal(), "Record a lens meeting")
	view = Preview.new(joint)
	view.seek(2)
	verify(view.gate_open(view.gates[0]) and view.mechanism_state() == 1, "Two future echoes power the lens and share one switch pulse")
	view.seek(3)
	verify(not view.gate_open(view.gates[0]) and view.actors() == [null, null, Vector2i(3, 0)], "The shorter tape disappears independently")

func check_invalid_edits() -> void:
	var live := Puzzle.new({"id": "edit", "rows": ["S...X"], "gates": [], "max_echoes": 1})
	walk(live, "RR")
	verify(live.seal(), "Save a two-beat tape")
	walk(live, "RRR")
	var before := live.snapshot()
	for pair in [[-1, 0], [2, 0], [0, -1], [1, -1], [1, 3], [0, 3], [0, 4]]:
		verify(not live.edit_from(pair[0], pair[1]) and live.snapshot() == before, "An invalid cut is atomic")
	verify(live.edit_from(0, 0) and live.tick() == 0 and live.echoes.size() == 1, "Rewind only the current actor")
	verify(live.cancel_edit() and live.snapshot() == before, "Cancel a draft cut")
	verify(live.edit_from(1, 2) and live.echoes.is_empty() and live.tick() == 2, "Resume a tape at its final occupied beat")
	verify(live.seal() and not live.cancel_edit(), "Sealing commits an edit")
	verify(live.edit_from(1, 0) and live.tick() == 0 and live.echoes.is_empty(), "Re-record a tape from the start")
