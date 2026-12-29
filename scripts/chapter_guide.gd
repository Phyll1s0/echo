extends VBoxContainer
## Small, isolated puzzles replayed by the same rules and renderer as the game.
signal playback_changed

const Puzzle = preload("res://scripts/puzzle.gd")
const Board = preload("res://scripts/board.gd")
const PAGES := {
	"Orbit": [{
		"title": "Orbital Rendezvous",
		"body": "Your first echo visits A twice. The first visit helps you record a route to B.\nOn the last trip, you’ll need both plates lit together.",
		"rows": ["A.S..", "##.#.", "##.#B", "##X##"],
		"gates": [{"a": [4, 0], "b": [4, 1], "requires": ["A"]},
			{"a": [2, 2], "b": [2, 3], "requires": ["A", "B"]}],
		"recordings": ["LLRL"],
		"steps": [
			["", "One route saved. Can you reach B without help?"],
			["R", "The gate ahead needs A. Your echo is one step away."],
			["R", "A is lit. Cross now to record the route to B."],
			["D", "You’re through. Your echo has stepped off A."],
			["D", "You’re on B as your echo returns to A. Save this route."],
			["seal", "Both echoes start over. Head for the lower gate."],
			["D", "The first echo heads left. The second heads right."],
			["U", "A opens the way for the second echo again."],
			["D", "A goes dark. Will your first echo return?"],
			["D", "A and B are both lit. Cross on your next move."],
			["D", "That second visit to A got you through."]]
	}],
	"Nexus": [{
		"title": "Holographic Bridges",
		"body": "A projector must be lit before you step onto its bridge. If the light goes out under you, you can still step off. Echoes always follow their recorded routes.",
		"rows": ["#A####", "#.####", "#S...X"],
		"gates": [],
		"projections": [{"cells": [[4, 2]], "requires": ["A"]}],
		"recordings": ["UU"],
		"steps": [
			["", "The broken corners are a bridge waiting for light."],
			["R", "Your echo approaches the projector."],
			["R", "Your echo lit A. The bridge is solid now."],
			["R", "The light went out under you. You can still step off."],
			["R", "You’re back on solid ground."]]
	}],
	"Afterimage": [{
		"title": "Leave an Echo",
		"body": "Each move takes one beat. Leave an Echo saves your route and sends you back to the start.\nThe hollow ring retraces your steps and fades one beat after its last move.",
		"rows": ["A####", ".####", "S...X"],
		"gates": [{"a": [2, 2], "b": [3, 2], "requires": ["A"]}],
		"steps": [
			["", "Move with the arrow keys or WASD. There is no time limit."],
			["U", "One more step to reach plate A."], ["U", "You’re on A. Choose Leave an Echo."],
			["seal", "Back at the start. The ring will follow your old route."],
			["R", "Your move also advances the echo one step."],
			["R", "Your echo is on A. Cross on your next move."],
			["R", "You’re through. Your echo has faded."],
			["R", "You’re in the outlined square. Room cleared."]]
	}],
	"Resonance": [{
		"title": "Move Together",
		"body": "Record one route at a time. Each recording starts the clock over. All echoes move together.\nA + B opens if both plates are lit before you move.",
		"rows": ["A...B", "##.##", "##S..", "####X"],
		"gates": [{"a": [4, 2], "b": [4, 3], "requires": ["A", "B"]}],
		"recordings": ["UULL", "UURR"],
		"steps": [["", "Two routes recorded. Both begin at the same starting tile."],
			["R", "Both echoes advance with you."], ["L", "Backtracking takes a beat, too."],
			["R", "One echo turns left. The other turns right."],
			["R", "Both plates are lit. Cross on your next move."],
			["D", "You’re through. Both echoes have faded."]]
	}],
	"Flux": [{
		"title": "Arrow Gates",
		"body": "Cross an arrow gate in its marked direction. It reverses after the crossing.\nEchoes follow their recorded routes and can reverse arrows, too.",
		"rows": ["S..X"], "gates": [], "turnstiles": [[[1, 0], [2, 0]]],
		"steps": [["", "The arrow points to the right."], ["R", "Approach from the tail of the arrow."],
			["R", "Crossing turns the arrow to the left."], ["L", "You crossed back to the left. The arrow points right again."],
			["R", "Back on the right, with the arrow facing left."], ["R", "Three crossings. The arrow now points left."]]
	}, {
		"title": "Bridges",
		"body": "Step onto a diamond to swap the raised and folded bridges.\nEchoes trigger diamonds, too. Their recorded routes still cross bridges that have folded.",
		"rows": ["S*b.X", "##a##"], "gates": [],
		"steps": [["", "The bridge ahead is folded."], ["R", "The diamond raises one bank and folds the other."],
			["R", "You’re on the bridge that just rose."], ["R", "Another visit to a diamond would swap the banks again."],
			["R", "Watch both bridge banks when planning a route."]]
	}],
	"Penumbra": [{
		"title": "Meet on the Lens",
		"body": "L is a lens, marked by two overlapping circles. Two selves must share its tile to open an L gate.\nYou and an echo count, or two echoes while you move elsewhere.",
		"rows": ["##@.X", "##S##"],
		"gates": [{"a": [2, 0], "b": [3, 0], "requires": ["@"]}],
		"steps": [["", "Look for the overlapping circles."], ["U", "You’re alone on L. The gate stays shut."],
			["seal", "Route saved. Return to L with your echo."], ["U", "You’re both on L. Cross on your next move."],
			["R", "You made it through as L went dark."], ["R", "One beat together was enough."]]
	}],
	"Wonderland": [{
		"title": "Direction Switches",
		"body": "A round arrow switch flips its linked one-way doors. Crossing a door does not turn it.\nSend an echo to the switch while you take another branch.",
		"rows": ["!####", "S...X"], "gates": [],
		"turnstiles": [[[2, 1], [1, 1]]], "controlled_turnstiles": [0],
		"direction_switches": [{"at": [0, 0], "turnstiles": [0]}], "recordings": ["U"],
		"steps": [["", "The door faces left. An echo will visit the switch."],
			["R", "The echo steps on the switch. The door turns right."],
			["R", "Crossing leaves the arrow pointing right."],
			["R", "Only another switch visit can reverse it."],
			["R", "Plan when your echo should change the doors."]]
	}],
	"Inferno": [{
		"title": "Lava Cycle",
		"body": "Four groups take turns sinking. Count the dots to find each tile’s group.\nThe triangle marks the next group to sink. A tile can rise just as you land.",
		"rows": ["S2.X", "1.34"], "gates": [], "lava_groups": 4,
		"steps": [["", "Group 2 sinks next. Take the lower route."],
			["D", "Group 1 rises as group 2 sinks."],
			["R", "A detour advances the cycle, too."],
			["U", "Group 2 was back up when you landed."],
			["R", "The cycle repeats every four beats."],
			["R", "Take your time. Only your moves change the lava."]]
	}],
	"Slipstream": [{
		"title": "Portals",
		"body": "Step into a broken ring to jump to its match in one beat.\nYou stay there until your next move. Echoes jump, too.",
		"rows": ["S.##.X"], "gates": [],
		"portals": [{"id": "I", "a": [1, 0], "b": [4, 0]}],
		"steps": [["", "The matching I rings connect these two islands."],
			["R", "You arrived on the far island in one beat."],
			["R", "You stepped off the ring and reached the exit."]]
	}, {
		"title": "Currents",
		"body": "Follow the arrows to the next plain tile. You can’t turn or stop.\nThe trip takes one beat. A closed gate or a hazard cancels it.",
		"rows": ["S.>>>.X"], "gates": [],
		"steps": [["", "Approach the arrows."], ["R", "This ordinary step takes one beat."],
			["R", "The whole current takes one beat, too."],
			["R", "Your echoes advance once during a ride."]]
	}, {
		"title": "Chains",
		"body": "Portals and currents can form a chain. The whole trip takes one beat.\nEach gate checks the board before you move.",
		"rows": ["S.####", "####>.", "###X.."], "gates": [],
		"portals": [{"id": "I", "a": [1, 0], "b": [4, 1]}, {"id": "II", "a": [5, 1], "b": [4, 2]}],
		"steps": [["", "One move can link two portal pairs."],
			["R", "Both jumps and the current cost one beat."],
			["L", "One step off the ring takes you to the exit."]]
	}],
	"Prism": [{
		"title": "Mirror Routes",
		"body": "An echo holds one wing while you climb the other. Look for the plate that opens the door across the mirror.",
		"rows": ["##X", "A#.", ".#.", ".S."],
		"gates": [{"a": [2, 1], "b": [2, 0], "requires": ["A"]}],
		"recordings": ["LUU"],
		"steps": [["", "An echo will climb the left wing. Take the right."],
			["R", "Each of you takes a different wing."],
			["U", "Climb in step with your reflection."],
			["U", "The echo reaches A. Your door opens."],
			["U", "Your echo faded as you crossed the gate."]]
	}],
	"Nocturne": [{
		"title": "Leave a Space",
		"body": "To cross −A, leave A empty before you move. An echo can step off or fade away.\nFor −L, the lens must be empty. Even one echo keeps the gate shut.",
		"rows": ["#A###", "#S..X"],
		"gates": [{"a": [2, 1], "b": [3, 1], "requires": ["A"]}, {"a": [3, 1], "b": [4, 1], "requires": [], "vacant": ["A"]}],
		"recordings": ["U"],
		"steps": [["", "This echo has a one-step route to A."], ["R", "Your echo is on A. The first gate opens. The second stays shut."],
			["R", "You crossed the first gate. Your echo faded, opening −A."], ["R", "You crossed the second gate because A was empty."]]
	}]
}

var puzzle
var board
var caption: Label
var info: Dictionary
var step_index := 0
var playing := true
var elapsed := 0.0
var duration := 2.0
var touch := false

func configure(data: Dictionary, font: Font, colors: Dictionary, animated: bool, on_touch: bool) -> void:
	info = data
	playing = animated
	touch = on_touch
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 12)
	board = Board.new()
	board.font = font
	board.set_colors(colors)
	board.motion = animated
	board.move_seconds = 0.3
	board.custom_minimum_size.y = 180
	add_child(board)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption = Label.new()
	caption.set_meta("base_px", 15)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.custom_minimum_size.y = 56
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	reset_demo()

func reset_demo() -> void:
	var data := info.duplicate(true)
	data.id = "guide"
	data.max_echoes = 2
	puzzle = Puzzle.new(data)
	for route in info.get("recordings", []):
		for letter in route:
			var moved: bool = puzzle.move(Puzzle.DIRECTIONS[letter])
			assert(moved, "Invalid guide recording")
		var sealed: bool = puzzle.seal()
		assert(sealed, "Invalid guide recording")
	board.puzzle = puzzle
	board.cancel_animation()
	step_index = 0
	elapsed = 0
	_update_caption()

func _update_caption() -> void:
	var source: String = info.steps[step_index][1]
	if touch and source == "Move with the arrow keys or WASD. There is no time limit.":
		source = "Tap a direction on the pad. There is no time limit."
	caption.text = tr(source)
	duration = 3.0 if step_index == info.steps.size() - 1 else 2.0

func advance() -> void:
	elapsed = 0
	if step_index == info.steps.size() - 1:
		reset_demo()
		return
	step_index += 1
	var command: String = info.steps[step_index][0]
	var actors: Array = puzzle.actors()
	var gates: Array = puzzle.gates.map(func(gate): return puzzle.gate_open(gate))
	var state: int = puzzle.mechanism_state()
	# Evaluate outside assert so release exports execute the demonstrations, too.
	var accepted: bool = puzzle.seal() if command == "seal" else puzzle.move(Puzzle.DIRECTIONS[command])
	assert(accepted, "Invalid guide step")
	if command == "seal": board.cancel_animation()
	else: board.animate_from(actors, gates, state)
	_update_caption()

func toggle_playback() -> void:
	playing = not playing
	elapsed = 0
	playback_changed.emit()

func next_step() -> void:
	playing = false
	advance()
	playback_changed.emit()

func _process(delta: float) -> void:
	if not playing: return
	elapsed += delta
	if elapsed >= duration: advance()
