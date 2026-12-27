extends "res://scripts/puzzle.gd"
## A detached timeline for Board. Scrubbing changes only the frame index.
## After the last player input, only recorded paths can affect the board.

const Puzzle = preload("res://scripts/puzzle.gd")
const OFF_BOARD := Vector2i(-1, -1)

var last_beat := 0
var _frame := 0

func _init(live: Puzzle) -> void:
	super(live.level)
	draft.assign(live.draft)
	draft_steps = live.draft_steps.duplicate(true)
	echoes = live.echoes.duplicate(true)
	echo_steps = live.echo_steps.duplicate(true)
	mechanism_history.assign(live.mechanism_history)
	last_beat = live.tick()
	for route in echoes:
		# Each route contains its start. Its size is the first absent beat.
		last_beat = maxi(last_beat, route.size())
	_frame = live.tick()
	while _frame < last_beat:
		mechanism_history.append(_state_after(_frame))
		_frame += 1
	seek(live.tick())

func seek(beat: int) -> void:
	_frame = clampi(beat, 0, last_beat)

func tick() -> int:
	return _frame

func mechanism_state() -> int:
	return mechanism_history[_frame]

func player() -> Vector2i:
	return draft[_frame] if _frame < draft.size() else OFF_BOARD

func actors() -> Array:
	var positions := super.actors()
	if _frame >= draft.size():
		positions[0] = null
	return positions

func occupied() -> Array[Vector2i]:
	var positions := super.occupied()
	if _frame >= draft.size():
		positions.remove_at(0)
	return positions

# Board can inspect this view, but no input may extend or rewrite it.
func resolve_move(delta: Vector2i) -> Dictionary:
	return {"input": delta, "path": [], "jumps": [], "reason": "No move available."}

func can_seal() -> bool:
	return false

func can_undo() -> bool:
	return false

func undo() -> bool:
	return false

func edit_from(_actor_index: int, _beat: int) -> bool:
	return false

func restore(_data: Dictionary) -> bool:
	return false
