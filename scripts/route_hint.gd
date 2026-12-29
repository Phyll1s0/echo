extends VBoxContainer
## The example is read-only. Compare inputs, not distances traversed by portals or currents.

const Puzzle = preload("res://scripts/puzzle.gd")
const GROUP_SIZE := 4
const ARROWS := {"U": "↑", "D": "↓", "L": "←", "R": "→"}

var selected_round := 0
var next_step := -1
var tabs := HBoxContainer.new()
var moves := HFlowContainer.new()
var caption := Label.new()
var _routes: Array[String] = []
var _recorded: Array[String] = []
var _draft := ""
var _ink: Color
var _muted: Color
var _accent: Color

func configure(session: Puzzle, example: Dictionary, ink: Color, muted: Color, accent: Color) -> void:
	_ink = ink
	_muted = muted
	_accent = accent
	_routes.assign(example.recordings)
	_routes.append(example.final)
	var plan := session.snapshot()
	_recorded.assign(plan.echo_inputs)
	_draft = plan.draft_inputs

	add_child(tabs)
	tabs.add_theme_constant_override("separation", 0)
	var group := ButtonGroup.new()
	for index in _routes.size():
		var tab := Button.new()
		tab.text = tr("Exit") if index == _routes.size() - 1 else tr("Echo %d") % (index + 1)
		tab.custom_minimum_size = Vector2(44, 44)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tab.toggle_mode = true
		tab.button_group = group
		tab.add_theme_color_override("font_color", muted)
		tab.add_theme_color_override("font_pressed_color", ink)
		# A full four-tab row must fit in the narrowest portrait dialog.
		var bare := StyleBoxEmpty.new()
		for state in ["normal", "pressed", "hover", "hover_pressed", "focus"]:
			tab.add_theme_stylebox_override(state, bare)
		tab.draw.connect(_draw_tab.bind(tab))
		tab.pressed.connect(select_round.bind(index))
		tabs.add_child(tab)

	moves.alignment = FlowContainer.ALIGNMENT_CENTER
	moves.add_theme_constant_override("h_separation", 9)
	moves.add_theme_constant_override("v_separation", 5)
	add_child(moves)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_color_override("font_color", muted)
	add_child(caption)
	select_round(_recorded.size())

func _draw_tab(tab: Button) -> void:
	if not (tab.button_pressed or tab.has_focus() or tab.is_hovered()):
		return
	var center := Vector2(tab.size.x * 0.5, tab.size.y - 4)
	var half := Vector2(minf(22, tab.size.x * 0.35), 0)
	tab.draw_line(center - half, center + half, _accent, 2.0 if tab.button_pressed else 1.0, true)

func select_round(index: int) -> void:
	selected_round = clampi(index, 0, _routes.size() - 1)
	for tab in tabs.get_children():
		tab.set_pressed_no_signal(tab.get_index() == selected_round)
	var route := _routes[selected_round]
	next_step = -1
	caption.text = _progress_text(route)
	for child in moves.get_children():
		moves.remove_child(child)
		child.queue_free()
	var spacing := maxf(28, get_theme_default_font_size() * 1.8)
	for start in range(0, route.length(), GROUP_SIZE):
		var part := route.substr(start, GROUP_SIZE)
		var group := Control.new()
		group.custom_minimum_size = Vector2(part.length() * spacing, spacing * 1.15)
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var symbols := PackedStringArray()
		for letter in part:
			symbols.append(ARROWS[letter])
		group.accessibility_name = " ".join(symbols)
		group.draw.connect(_draw_group.bind(group, part, start))
		moves.add_child(group)

func _progress_text(route: String) -> String:
	# Different solutions can be valid. Only suggest a next move for an exact prefix.
	for index in mini(_recorded.size(), selected_round + 1):
		if _recorded[index] != _routes[index]:
			return tr("Echo %d differs from this example.") % (index + 1)
	if selected_round < _recorded.size():
		return tr("Recorded")
	if selected_round > _recorded.size():
		return tr("%d moves") % route.length()
	for step in _draft.length():
		if step >= route.length() or route[step] != _draft[step]:
			return tr("Your route differs from the example at step %d.") % (step + 1)
	if _draft == route:
		return tr("Leave an echo now.") if selected_round < _routes.size() - 1 else tr("Complete")
	next_step = _draft.length()
	return tr("Next move   %d / %d") % [next_step + 1, route.length()]

func _draw_group(group: Control, part: String, start: int) -> void:
	var spacing := group.size.x / part.length()
	for i in part.length():
		var center := Vector2(spacing * (i + 0.5), group.size.y * 0.5)
		var direction := Vector2(Puzzle.DIRECTIONS[part[i]])
		var tip := center + direction * spacing * 0.25
		var side := direction.orthogonal() * spacing * 0.17
		var base := tip - direction * spacing * 0.18
		var color := _muted if start + i < next_step else _ink
		if start + i == next_step:
			group.draw_circle(center, spacing * 0.47, _accent, true, -1, true)
			color = Color.BLACK if _accent.get_luminance() > 0.45 else Color.WHITE
		var weight := spacing * 0.065
		group.draw_line(center - direction * spacing * 0.25, tip, color, weight, true)
		group.draw_polyline(PackedVector2Array([base - side, tip, base + side]), color, weight, true)
