extends RefCounted
## Read-only descriptions of the board at one beat. Never extend a route.

const ARROWS := {Vector2i.LEFT:"←", Vector2i.RIGHT:"→", Vector2i.UP:"↑", Vector2i.DOWN:"↓"}
const SEP := "  ·  "

func _names(ids: Array) -> String:
	return " + ".join(PackedStringArray(ids)).replace("@", "L")

func _lens(puzzle) -> String:
	var count: int = puzzle.occupied().count(puzzle.plates[puzzle.LENS])
	return "L %d/2" % mini(count, 2)

func _requirements(puzzle, required: Array, vacant: Array, turn: int = -1) -> String:
	var missing := required.filter(func(id): return not puzzle.plate_on(id))
	var busy := vacant.filter(func(id): return puzzle.plates[id] in puzzle.occupied())
	var parts: Array[String] = []
	var ready := missing.is_empty() and busy.is_empty()
	if turn >= 0:
		var arrow: String = ARROWS[puzzle.turn_direction(turn, puzzle.mechanism_state())]
		parts.append((tr("%s only") % arrow) if ready else tr("Closed") + " " + arrow)
	else:
		parts.append(tr("Open") if ready else tr("Closed"))
	if puzzle.LENS in required:
		parts.append(_lens(puzzle))
		missing.erase(puzzle.LENS)
	if not missing.is_empty():
		parts.append(tr("Light %s") % _names(missing))
	if not busy.is_empty():
		parts.append(tr("Clear %s") % _names(busy))
	if ready:
		var lit := required.duplicate()
		lit.erase(puzzle.LENS)
		if not lit.is_empty(): parts.append(_names(lit))
		if not vacant.is_empty(): parts.append(tr("%s empty") % _names(vacant))
	return SEP.join(parts)

## Signal state at this frame, before the next input. Null means no open/closed condition.
func active(puzzle, target: Dictionary) -> Variant:
	if target.has("gate"): return puzzle.gate_open(puzzle.gates[target.gate])
	if target.has("projection"): return puzzle.projection_active(target.projection)
	if target.has("plate"): return puzzle.plate_on(target.plate)
	if target.has("bridge"): return puzzle.bridge_active(target.bridge, puzzle.mechanism_state())
	if target.has("lava"): return puzzle.lava_safe(target.lava, puzzle.tick() + 1)
	return null

## Show the exact requirements still unmet, using the preview's occupants even after echoes fade.
func describe(puzzle, target: Dictionary) -> String:
	if target.has("gate"):
		var gate: Dictionary = puzzle.gates[target.gate]
		return _requirements(puzzle, gate.requires, gate.vacant, target.get("turn", -1))
	if target.has("projection"):
		return _requirements(puzzle, puzzle.projections[target.projection], [])
	if target.has("plate"):
		if target.plate == puzzle.LENS: return tr("Lens") + SEP + _lens(puzzle)
		return (tr("Plate %s") % target.plate) + SEP + (tr("On") if puzzle.plate_on(target.plate) else tr("Off"))
	if target.has("switch"):
		if target.switch in puzzle.direction_switches:
			var arrows: Array[String] = []
			for i in puzzle.turnstiles.size():
				if int(puzzle.direction_switches[target.switch]) & (2 << i):
					arrows.append(ARROWS[puzzle.turn_direction(i, puzzle.mechanism_state())])
			return tr("Linked arrows") + SEP + " ".join(arrows)
		return tr("Switches the two bridge sets")
	if target.has("turn"):
		var arrow: String = ARROWS[puzzle.turn_direction(target.turn, puzzle.mechanism_state())]
		return arrow + SEP + (tr("Switch controlled") if target.turn in puzzle.controlled_turnstiles else tr("Reverses after crossing"))
	if target.has("bridge"):
		return tr("Bridge raised") if active(puzzle, target) else tr("Bridge folded")
	if target.has("lava"):
		var group: int = puzzle.lava[target.lava]
		var timing := tr("Safe next beat") if active(puzzle, target) else tr("Sinks next beat")
		return (tr("Lava %d") % (group + 1)) + SEP + timing
	if target.has("portal"):
		return tr("Portal") + " " + str(puzzle.portal_labels[target.portal])
	return ""
