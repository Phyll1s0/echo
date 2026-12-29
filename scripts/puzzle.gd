extends RefCounted
## Deterministic, turn-based rules. A route contains the starting cell at t = 0.
## Gates use occupancy before a move; route exhaustion removes an echo on the
## next beat. Adding newer actors never invalidates an older recording.

const DIRECTIONS := {"U": Vector2i.UP, "D": Vector2i.DOWN, "L": Vector2i.LEFT, "R": Vector2i.RIGHT}
const LENS := "@"
var level: Dictionary
var floor_cells: Array[Vector2i] = []
var plates: Dictionary = {}
var gates: Array = []
var turnstiles: Array = []
var direction_switches: Dictionary = {}
var controlled_turnstiles: Array[int] = []
var switches: Array[Vector2i] = []
var bridges: Dictionary = {}
var projections: Dictionary = {}
var lava: Dictionary = {}
var lava_groups := 0
var portals: Dictionary = {}
var portal_labels: Dictionary = {}
var currents: Dictionary = {}
# Bit 0 selects the bridge bank. The remaining bits reverse individual arrows.
# Keep one state per beat so undo is exact even after every echo has faded.
var mechanism_history: Array[int] = [0]
var start := Vector2i.ZERO
var goal := Vector2i.ZERO
var columns := 0
var rows := 0
var echoes: Array = []
var draft: Array[Vector2i] = []
# One entry per beat, including the original input and every tile traversed.
# Echoes replay these paths, even if devices have since changed.
var draft_steps: Array = []
var echo_steps: Array = []
var edit_origin: Dictionary = {}

func _init(data: Dictionary = {}) -> void:
	if not data.is_empty():
		configure(data)

func configure(data: Dictionary) -> void:
	level = data.duplicate(true)
	floor_cells.clear()
	plates.clear()
	gates.clear()
	turnstiles.clear()
	direction_switches.clear()
	controlled_turnstiles.clear()
	for index in level.get("controlled_turnstiles", []): controlled_turnstiles.append(int(index))
	switches.clear()
	bridges.clear()
	projections.clear()
	lava.clear()
	portals.clear()
	portal_labels.clear()
	currents.clear()
	lava_groups = int(level.get("lava_groups", 0))
	rows = level.rows.size()
	columns = 0
	for y in rows:
		var line: String = level.rows[y]
		columns = maxi(columns, line.length())
		for x in line.length():
			var mark := line.substr(x, 1)
			if mark == "#":
				continue
			var cell := Vector2i(x, y)
			floor_cells.append(cell)
			if mark == "S":
				start = cell
			elif mark == "X":
				goal = cell
			elif mark == "*":
				switches.append(cell)
			elif mark == "!":
				pass # Direction switches are linked explicitly below.
			elif mark in ["^", "v", "<", ">"]:
				currents[cell] = {"^": Vector2i.UP, "v": Vector2i.DOWN, "<": Vector2i.LEFT, ">": Vector2i.RIGHT}[mark]
			elif mark in ["1", "2", "3", "4"]:
				lava[cell] = mark.to_int() - 1
			elif mark == "a" or mark == "b":
				bridges[cell] = 0 if mark == "a" else 1
			elif mark != ".":
				plates[mark] = cell
	for projection in level.get("projections", []):
		for point in projection.cells:
			projections[Vector2i(int(point[0]), int(point[1]))] = projection.requires.duplicate()
	for item in level.gates:
		gates.append({"a": Vector2i(int(item.a[0]), int(item.a[1])), "b": Vector2i(int(item.b[0]), int(item.b[1])), "requires": item.requires.duplicate(), "vacant": item.get("vacant", []).duplicate()})
	for edge in level.get("turnstiles", []):
		turnstiles.append([Vector2i(int(edge[0][0]), int(edge[0][1])), Vector2i(int(edge[1][0]), int(edge[1][1]))])
	for control in level.get("direction_switches", []):
		var mask := 0
		for index in control.turnstiles: mask |= 2 << int(index)
		direction_switches[Vector2i(int(control.at[0]), int(control.at[1]))] = mask
	for pair in level.get("portals", []):
		var a := Vector2i(int(pair.a[0]), int(pair.a[1]))
		var b := Vector2i(int(pair.b[0]), int(pair.b[1]))
		portals[a] = b
		portals[b] = a
		portal_labels[a] = str(pair.id)
		portal_labels[b] = str(pair.id)
	reset_all()

func reset_all() -> void:
	echoes.clear()
	echo_steps.clear()
	edit_origin.clear()
	restart_round()

func restart_round() -> void:
	draft.assign([start])
	draft_steps.clear()
	mechanism_history.assign([0])

func tick() -> int:
	return draft.size() - 1

func player() -> Vector2i:
	return draft.back()

func cleared() -> bool:
	return player() == goal

# Use the last edge actually crossed, including the last segment of a ride.
func entrance_side() -> String:
	if not cleared() or draft_steps.is_empty(): return ""
	var path: Array = draft_steps.back().path
	var sides := {Vector2i.LEFT: "left", Vector2i.RIGHT: "right", Vector2i.UP: "above", Vector2i.DOWN: "below"}
	return sides.get(path[-2] - goal, "")

func echo_position(index: int, at_tick: int = -1) -> Variant:
	var at := tick() if at_tick < 0 else at_tick
	if index < 0 or index >= echoes.size() or at >= echoes[index].size():
		return null
	return echoes[index][at]

func occupied() -> Array[Vector2i]:
	var result: Array[Vector2i] = [player()]
	for i in echoes.size():
		var position = echo_position(i)
		if position != null:
			result.append(position)
	return result

func plate_on(id: String) -> bool:
	if id == LENS:
		return plates.has(id) and occupied().count(plates[id]) >= 2
	return plates.has(id) and plates[id] in occupied()

func gate_open(gate: Dictionary) -> bool:
	for id in gate.requires:
		if not plate_on(id):
			return false
	for id in gate.vacant:
		if plates[id] in occupied():
			return false
	return true

func mechanism_state() -> int:
	return mechanism_history.back()

func bridge_active(cell: Vector2i, state: int) -> bool:
	return not bridges.has(cell) or bridges[cell] == (state & 1)

func projection_active(cell: Vector2i) -> bool:
	for id in projections.get(cell, []):
		if not plate_on(id):
			return false
	return true

func lava_phase(at_tick: int = -1) -> int:
	return posmod(tick() if at_tick < 0 else at_tick, lava_groups) if lava_groups > 0 else -1

func lava_safe(cell: Vector2i, at_tick: int) -> bool:
	return not lava.has(cell) or int(lava[cell]) != lava_phase(at_tick)

func turn_direction(index: int, state: int) -> Vector2i:
	var edge: Array = turnstiles[index]
	var direction: Vector2i = edge[1] - edge[0]
	return -direction if (state & (2 << index)) != 0 else direction

## A pressure gate and a turnstile may share the same edge.
func turn_index(origin: Vector2i, target: Vector2i) -> int:
	for i in turnstiles.size():
		var edge: Array = turnstiles[i]
		if (origin == edge[0] and target == edge[1]) or (origin == edge[1] and target == edge[0]):
			return i
	return -1

func _triggers(origin: Vector2i, target: Vector2i) -> int:
	var mask := 1 if target in switches else 0
	mask |= int(direction_switches.get(target, 0))
	var index := turn_index(origin, target)
	if index >= 0 and index not in controlled_turnstiles:
		mask |= 2 << index
	return mask

func _path_triggers(step: Dictionary) -> int:
	var triggered := 0
	for i in range(1, step.path.size()):
		var target: Vector2i = step.path[i]
		if i in step.jumps:
			triggered |= (1 if target in switches else 0) | int(direction_switches.get(target, 0))
		else:
			triggered |= _triggers(step.path[i-1], target)
	return triggered

func _state_after(at: int, step: Dictionary = {}) -> int:
	var triggered := 0 if step.is_empty() else _path_triggers(step)
	for steps in echo_steps:
		if at < steps.size(): triggered |= _path_triggers(steps[at])
	return mechanism_state() ^ triggered

func _landing_reason(destination: Vector2i) -> String:
	if destination not in floor_cells:
		return "No tile there."
	# The whole board changes on arrival. Never accept a move that leaves the
	# live player on the group sinking this beat. Rejected input costs no beat.
	if not lava_safe(destination, tick() + 1):
		return "That group sinks on the next beat."
	if not projection_active(destination):
		var missing: Array = projections[destination].filter(func(id): return not plate_on(id))
		return "Projection requires " + " + ".join(PackedStringArray(missing)).replace(LENS, "L")
	if not bridge_active(destination, mechanism_state()):
		return "This bridge is folded."
	return ""

func _edge_reason(origin: Vector2i, destination: Vector2i) -> String:
	var reason := _landing_reason(destination)
	if not reason.is_empty(): return reason
	var turn := turn_index(origin, destination)
	var delta := destination - origin
	if turn >= 0 and delta != turn_direction(turn, mechanism_state()):
		return "Follow the arrow."
	for gate in gates:
		if (origin == gate.a and destination == gate.b) or (origin == gate.b and destination == gate.a):
			if not gate_open(gate):
				if LENS in gate.requires and not plate_on(LENS):
					return "Two selves must meet on L."
				for id in gate.vacant:
					if plates[id] in occupied():
						return "Gate needs empty " + id.replace(LENS, "L")
				return "Gate requires " + " + ".join(PackedStringArray(gate.requires)).replace(LENS, "L")
	return ""

func resolve_move(delta: Vector2i) -> Dictionary:
	var step := {"input": delta, "path": [player()], "jumps": [], "reason": ""}
	if cleared() or absi(delta.x) + absi(delta.y) != 1:
		step.reason = "No move available."
		return step
	var origin := player()
	var direction := delta
	var visited: Dictionary = {}
	while true:
		var target := origin + direction
		step.reason = _edge_reason(origin, target)
		if not step.reason.is_empty():
			step.blocked_cell = target
			return step
		step.path.append(target)
		if portals.has(target):
			target = portals[target]
			step.reason = _landing_reason(target)
			if not step.reason.is_empty():
				step.blocked_cell = target
				return step
			step.jumps.append(step.path.size())
			step.path.append(target)
		# A portal's exit never immediately teleports back. An arrow there can
		# carry the actor onward into another portal, all within this one beat.
		if not currents.has(target): break
		if visited.has(target):
			step.reason = "This current loops back on itself."
			return step
		visited[target] = true
		direction = currents[target]
		origin = target
	if step.path.back() == player(): step.reason = "The route returns to its starting tile."
	return step

func blocked_reason(delta: Vector2i) -> String:
	return resolve_move(delta).reason

func can_move(delta: Vector2i) -> bool:
	return blocked_reason(delta).is_empty()

func move(delta: Vector2i) -> bool:
	var step := resolve_move(delta)
	if not step.reason.is_empty():
		return false
	mechanism_history.append(_state_after(tick(), step))
	draft.append(step.path.back())
	draft_steps.append(step)
	return true

func can_seal() -> bool:
	return draft.size() > 1 and echoes.size() < int(level.max_echoes) and not cleared()

func seal() -> bool:
	if not can_seal():
		return false
	echoes.append(draft.duplicate())
	echo_steps.append(draft_steps.duplicate(true))
	edit_origin.clear()
	restart_round()
	return true

func can_undo() -> bool:
	return draft.size() > 1 or not echoes.is_empty()

func undo() -> bool:
	if draft.size() > 1:
		draft.pop_back()
		draft_steps.pop_back()
		mechanism_history.pop_back()
		return true
	return _unseal_last()

func rerecord_last() -> bool:
	if echoes.is_empty():
		return false
	return edit_from(echoes.size(), echoes.back().size() - 1)

# Actor zero is the current draft. Tapes are numbered in recording order.
# A later tape may depend on every earlier one, so remove the entire suffix.
func edit_from(actor_index: int, beat: int) -> bool:
	if actor_index < 0 or actor_index > echoes.size() or beat < 0:
		return false
	if actor_index == 0:
		if beat >= tick():
			return false
	elif beat >= echoes[actor_index - 1].size():
		return false

	# A second cut during the same edit must still cancel to the original plan.
	if edit_origin.is_empty():
		edit_origin = snapshot()
	if actor_index > 0:
		echoes.resize(actor_index)
		echo_steps.resize(actor_index)
		_unseal_last()
	draft.resize(beat + 1)
	draft_steps.resize(beat)
	mechanism_history.resize(beat + 1)
	return true

func cancel_edit() -> bool:
	if edit_origin.is_empty():
		return false
	return restore(edit_origin.duplicate(true))

func _unseal_last() -> bool:
	if echoes.is_empty():
		return false
	draft.assign(echoes.pop_back())
	draft_steps = echo_steps.pop_back().duplicate(true)
	mechanism_history.assign([0])
	for t in range(draft.size()-1):
		mechanism_history.append(_state_after(t, draft_steps[t]))
	return true

func actors() -> Array:
	var result: Array = [player()]
	for i in echoes.size():
		result.append(echo_position(i))
	return result

func actor_step(index: int) -> Dictionary:
	var steps: Array = draft_steps if index == 0 else echo_steps[index-1]
	var at := tick() - 1
	return steps[at] if at >= 0 and at < steps.size() else {}

func snapshot() -> Dictionary:
	var recordings: Array = []
	for route in echoes:
		recordings.append(_encode(route))
	var inputs: Array = []
	for steps in echo_steps: inputs.append(_encode_inputs(steps))
	var result := {"version": 2, "level_id": level.id, "echoes": recordings, "draft": _encode(draft), "echo_inputs": inputs, "draft_inputs": _encode_inputs(draft_steps)}
	if not edit_origin.is_empty():
		result["edit_origin"] = edit_origin.duplicate(true)
	return result

func _encode_inputs(steps: Array) -> String:
	var result := ""
	for step in steps: result += DIRECTIONS.find_key(step.input)
	return result

func _encode(route: Array) -> Array:
	var result: Array = []
	for cell in route:
		result.append([cell.x, cell.y])
	return result

func _replay(encoded: Variant, inputs: Variant = null) -> bool:
	if not encoded is Array or encoded.is_empty():
		return false
	if not _valid_coordinate(encoded[0]) or Vector2i(int(encoded[0][0]), int(encoded[0][1])) != start:
		return false
	if inputs != null and (not inputs is String or inputs.length() != encoded.size()-1): return false
	for i in range(1, encoded.size()):
		if not _valid_coordinate(encoded[i]):
			return false
		var target := Vector2i(int(encoded[i][0]), int(encoded[i][1]))
		var delta := target - player()
		if inputs != null:
			if not DIRECTIONS.has(inputs[i-1]): return false
			delta = DIRECTIONS[inputs[i-1]]
		if not move(delta) or player() != target:
			return false
	return true

func _valid_coordinate(value: Variant) -> bool:
	return value is Array and value.size() == 2 and (value[0] is float or value[0] is int) and (value[1] is float or value[1] is int) and value[0] == int(value[0]) and value[1] == int(value[1])

func restore(data: Dictionary) -> bool:
	# Validate in a temporary puzzle, including each recording against its prefix.
	if (data.get("version") != 1 and data.get("version") != 2) or data.get("level_id") != level.id:
		return false
	var records = data.get("echoes")
	if not records is Array or records.size() > int(level.max_echoes):
		return false
	var candidate = get_script().new(level)
	var inputs = data.get("echo_inputs") if data.version == 2 else null
	if data.version == 2 and (not inputs is Array or inputs.size() != records.size() or not data.has("draft_inputs")): return false
	if data.version == 2:
		if not data.draft_inputs is String: return false
		for value in inputs:
			if not value is String: return false
	for i in records.size():
		if not candidate._replay(records[i], inputs[i] if inputs != null else null) or not candidate.seal():
			return false
	if not candidate._replay(data.get("draft"), data.get("draft_inputs") if data.version == 2 else null):
		return false
	var origin = data.get("edit_origin", {})
	if not origin is Dictionary or origin.has("edit_origin"):
		return false
	if not origin.is_empty():
		var original = get_script().new(level)
		if not original.restore(origin):
			return false
	echoes = candidate.echoes.duplicate(true)
	draft.assign(candidate.draft)
	echo_steps = candidate.echo_steps.duplicate(true)
	draft_steps = candidate.draft_steps.duplicate(true)
	mechanism_history.assign(candidate.mechanism_history)
	edit_origin = origin.duplicate(true)
	return true
