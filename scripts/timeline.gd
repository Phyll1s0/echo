extends Control
## One column per input. The board and tracks read from a private replay.
signal close_requested
signal edit_requested(actor: int, beat: int)

const Board = preload("res://scripts/board.gd")
const Preview = preload("res://scripts/timeline_preview.gd")
const Atmosphere = preload("res://scripts/atmosphere.gd")

var preview: Preview
var actor := 0
var board := Board.new()
var tracks := Control.new()
var back: Button
var prev: Button
var next: Button
var edit: Button
var confirm: Button
var cancel: Button
var title: Label
var room: Label
var beat: Label
var caption: Label
var _confirming := false
var _pointer := -1
var _now := 0
var _first := 0
var _span := 0
var _left := 0.0
var _dx := 1.0
var _dy := 1.0
var _scale := 1.0
var _ink: Color
var _muted: Color
var _paper: Color
var _accent: Color
var _marks: Array[Dictionary] = []
var _trips: Array = []
var _open_beats: Array[int] = []

func configure(ui, selected: int, at: int) -> void:
	preview = Preview.new(ui.session)
	_now = preview.tick()
	_trips = [preview.draft] + preview.echoes
	for tape in [preview.draft_steps] + preview.echo_steps:
		_marks.append(_events(tape))
	var colors: Dictionary = Atmosphere.room_palette(preview.level)
	_ink = ui.ink
	_muted = ui.muted
	_paper = colors.sky
	_accent = colors.light
	get_parent().color = _paper
	board.puzzle = preview
	board.font = ui.regular
	board.set_colors(colors)
	board.motion = false
	add_child(board)
	board.inspect_only = true
	board.selection = ui.board.selection
	board.inspection_changed.connect(func(_message): _refresh())
	board.custom_minimum_size = Vector2.ZERO
	board.draw.connect(_mark_actor)
	title = ui.text_label("Timeline", 22)
	room = ui.text_label(preview.level.title, 16, _muted, HORIZONTAL_ALIGNMENT_RIGHT)
	room.clip_text = true
	beat = ui.text_label("", 18, _ink, HORIZONTAL_ALIGNMENT_CENTER)
	caption = ui.text_label("", 14, _muted, HORIZONTAL_ALIGNMENT_CENTER)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for label in [title, room, beat, caption]:
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(label)
	back = ui.action("←", _close)
	back.accessibility_name = tr("Back")
	prev = ui.action("←", step.bind(-1))
	next = ui.action("→", step.bind(1))
	prev.accessibility_name = tr("Previous Beat")
	next.accessibility_name = tr("Next Beat")
	edit = ui.action("", _request_edit)
	confirm = ui.action("Confirm", _commit)
	cancel = ui.action("Cancel", _refresh)
	for button in [back, prev, next, edit, confirm, cancel]:
		button.custom_minimum_size = Vector2.ZERO
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_child(button)
	add_child(tracks)
	tracks.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	tracks.draw.connect(_draw_tracks)
	tracks.gui_input.connect(_scrub)
	resized.connect(_layout)
	actor = clampi(selected, 0, _trips.size() - 1)
	if at >= 0: preview.seek(at)
	_layout()
	_refresh()

## Restore a preview selection after a layout change without touching the live board.
func pin(target: Dictionary) -> void:
	board.selection = target
	_refresh()

func _events(steps: Array) -> Dictionary:
	var marks := {}
	for index in steps.size():
		var step_: Dictionary = steps[index]
		var cell: Vector2i = step_.path.back()
		var plate = preview.plates.find_key(cell)
		if plate != null:
			marks[index + 1] = "L" if plate == preview.LENS else plate
		elif not step_.jumps.is_empty():
			marks[index + 1] = "portal"
		else:
			for j in range(1, step_.path.size()):
				var a: Vector2i = step_.path[j - 1]
				var b: Vector2i = step_.path[j]
				if b in preview.switches or b in preview.direction_switches:
					marks[index + 1] = "switch"
					break
				for gate in preview.gates:
					if (a == gate.a and b == gate.b) or (a == gate.b and b == gate.a):
						marks[index + 1] = "gate"
	return marks

func _place(control: Control, x: float, y: float, w: float, h: float, px: float = 0) -> void:
	if px > 0: control.add_theme_font_size_override("font_size", roundi(px * _scale))
	control.position = Vector2(x, y).round()
	control.size = Vector2(w, h).round()

func _layout() -> void:
	var wide := size.x >= 500 and size.x > size.y * 1.07
	var short := size.y < 390
	_scale = clampf(minf(size.x / 1060, size.y / 720), 1.0, 2.0)
	var width := minf(size.x, 1180 * _scale)
	var left := (size.x - width) * 0.5 + clampf(width * 0.042, 14, 54 * _scale)
	var usable := size.x - left * 2
	var top := 1.0 if short else clampf(size.y * 0.032, 8, 42 * _scale)
	var row := (38 if short else 46) * _scale
	_place(back, left - 8, top, row, row, 24)
	_place(title, left + row, top, 102 * _scale, row, 18 if short else 21)
	_place(room, left + row + 112 * _scale, top, usable - row - 112 * _scale, row, 14 if size.x < 450 else 17)
	var y := top + row
	var available := size.y - y - top
	var w := minf(usable * (0.51 if short else 0.45), 526 * _scale) if wide else minf(usable, 540 * _scale)
	var x := size.x - left - w if wide else (size.x - w) * 0.5
	var caption_h := (33 if short else 46) * _scale
	_dy = clampf((available - row * 2 - caption_h - 20 * _scale) / _trips.size(), 26 * _scale, (35 if short else 51) * _scale)
	if not wide:
		_dy = minf(_dy, clampf((available - 165 - row * 2 - caption_h - 20) / _trips.size(), 30, 46))
	var height := _dy * _trips.size() + 20 * _scale
	var panel_h := row * 2 + caption_h + height
	if wide:
		_place(board, left, y, usable - w - 34 * _scale, available)
		y += (available - panel_h) * 0.5
	else:
		_place(board, left, y, usable, available - panel_h)
		y += available - panel_h
	_place(prev, x, y, 48 * _scale, row, 21)
	_place(next, x + w - 48 * _scale, y, 48 * _scale, row, 21)
	_place(beat, x + 48 * _scale, y, w - 96 * _scale, row, 17 if short else 20)
	y += row
	_place(tracks, x, y, w, height)
	_left = 70 * _scale
	var track_width := w - _left - 12 * _scale
	_span = mini(preview.last_beat, maxi(1, floori(track_width / (9.0 * _scale))))
	_dx = track_width / maxi(1, _span)
	_follow_cursor()
	_update_open_beats()
	y += height
	_place(caption, x, y, w, caption_h, 13 if short else 14)
	y += caption_h
	_place(edit, x, y, w, row, 17)
	_place(cancel, x, y, w * 0.5, row, 16)
	_place(confirm, x + w * 0.5, y, w * 0.5, row, 16)
	tracks.queue_redraw()

func _follow_cursor() -> void:
	_first = clampi(_first, maxi(0, preview.tick() - _span), mini(preview.tick(), preview.last_beat - _span))

# Only sample the visible range of the detached replay. Occupancy at beat t
# powers a gate for the move leaving that beat. No future player steps are assumed.
func _update_open_beats() -> void:
	_open_beats.clear()
	if board.inspection.active(preview, board.selection) == null: return
	var cursor := preview.tick()
	for t in range(_first, _first + _span + 1):
		preview.seek(t)
		if board.inspection.active(preview, board.selection):
			_open_beats.append(t)
	preview.seek(cursor)

func _draw_open_beats() -> void:
	if _open_beats.is_empty(): return
	var label := tr("Opens")
	if board.selection.has("turn"): label = tr("Lit")
	if board.selection.has("lava"): label = tr("Safe")
	if board.selection.has("plate"): label = tr("On")
	_text(label, Vector2(27, 9) * _scale, 12, _accent)
	var radius := minf(2.8 * _scale, _dx * 0.29)
	var last := -2
	for t in _open_beats:
		var dot := Vector2(point_for(0, t).x, 20 * _scale)
		if last == t - 1:
			tracks.draw_line(dot - Vector2(_dx, 0), dot, _accent, 2 * _scale, true)
		tracks.draw_circle(dot, radius, _accent, true, -1, true)
		last = t

func point_for(index: int, time: int) -> Vector2:
	return Vector2(_left + (time - _first) * _dx, 20 * _scale + (index + 0.5) * _dy)

func _text(value: String, center: Vector2, px: int, color: Color) -> void:
	var font: Font = board.font
	var h := roundi(_scale * px)
	var shift := Vector2(-font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, h).x / 2, (font.get_ascent(h) - font.get_descent(h)) / 2)
	tracks.draw_string(font, (center + shift).round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, h, color)

func _draw_tracks() -> void:
	var t := preview.tick()
	var stride := maxi(1, ceili(34 * _scale / _dx))
	var cursor := point_for(0, t).x
	tracks.draw_line(Vector2(cursor, 19 * _scale), Vector2(cursor, tracks.size.y - 3), Color(_accent, 0.50), 1.4, true)
	_draw_open_beats()
	for i in range(_first, _first + _span + 1):
		if i == t or (i % stride == 0 and absi(i - t) >= stride):
			_text(str(i), Vector2(point_for(0, i).x, 9 * _scale), 12, _accent if i == t else _muted)
	for index in _trips.size():
		var color := _accent if actor == index else _muted
		var start := point_for(index, _first)
		var end := point_for(index, _first + _span)
		_text(tr("You") if index == 0 else tr("Echo %d") % index, Vector2(27 * _scale, start.y), 14, color)
		if index == actor:
			tracks.draw_line(Vector2(13 * _scale, start.y + 12 * _scale), Vector2(41 * _scale, start.y + 12 * _scale), color, 1.5, true)
		tracks.draw_line(start, end, Color(color, 0.19), 1.0, true)
		var limit := mini(_trips[index].size() - 1, _first + _span)
		if limit < _first: continue
		tracks.draw_line(start, point_for(index, limit), Color(color, 0.65), 1.5, true)
		for i in range(_first, limit + 1):
			var p := point_for(index, i)
			var mark: String = _marks[index].get(i, "")
			var tight := _dx < 16 * _scale
			if mark.is_empty():
				var major: bool = i == t or i == _trips[index].size() - 1
				if major or not tight or i % 2 == 0:
					var radius := (3.4 if tight else 4.2) if major else 1.4
					tracks.draw_circle(p, radius * _scale, color, true, -1, true)
			else:
				_draw_event(p, mark, color)
			if i == t and index == actor:
				if tight:
					for side in [-1, 1]:
						var y: float = p.y + side * 9 * _scale
						tracks.draw_line(Vector2(p.x - 4, y), Vector2(p.x + 4, y), color, 2.0, true)
				else:
					tracks.draw_arc(p, 9.5 * _scale, 0, TAU, 30, color, 1.5, true)
	if preview.last_beat > 0:
		var now_x := point_for(0, _now).x
		if _now >= _first and _now <= _first + _span:
			var v := Vector2(now_x, point_for(0, _now).y + 8 * _scale)
			tracks.draw_colored_polygon(PackedVector2Array([v, v + Vector2(-4, 5) * _scale, v + Vector2(4, 5) * _scale]), _accent)

func _draw_event(p: Vector2, mark: String, color: Color) -> void:
	var u := _scale
	tracks.draw_circle(p, minf(7 * u, _dx * 0.48), _paper, true, -1, true)
	match mark:
		"switch":
			for i in 4:
				tracks.draw_line(p + Vector2.from_angle(i * PI / 2) * 4 * u, p + Vector2.from_angle((i+1) * PI / 2) * 4 * u, color, 1.6, true)
		"gate":
			for side in [-1, 1]:
				tracks.draw_line(p + Vector2(side * 2, -5) * u, p + Vector2(side * 2, 5) * u, color, 1.5, true)
		"portal":
			for i in 2:
				tracks.draw_arc(p, 4 * u, PI * i + 0.35, PI * (i + 1) - 0.35, 14, color, 1.5, true)
			tracks.draw_circle(p, u, color, true, -1, true)
		_: _text(mark, p, 12, color)

func _mark_actor() -> void:
	var cell = preview.actors()[actor]
	if cell == null: return
	var radius := maxf(6.0, board.cell_size() * 0.39)
	for i in 4:
		board.draw_arc(board.center_of(cell), radius, PI * 0.5 * i + 0.50, PI * 0.5 * i + 1.07, 8, _accent, 1.6, true)

func _scrub(event: InputEvent) -> void:
	var id := -2
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		id = event.index
	elif event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT: return
	elif not event is InputEventMouseMotion:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		if not event.pressed:
			if id == _pointer: _pointer = -1
			return
		if _pointer != -1: return
		_pointer = id
		if event.position.y > 23 * _scale:
			actor = clampi(floori((event.position.y - 20 * _scale) / _dy), 0, _trips.size() - 1)
	if _pointer != id: return
	if event.position.x >= _left - 10 * _scale:
		preview.seek(_first + roundi((event.position.x - _left) / _dx))
	elif event is InputEventMouseMotion or event is InputEventScreenDrag:
		preview.seek(_first - 1)
	else:
		preview.seek(mini(preview.tick(), _trips[actor].size() - 1))
	_refresh()
	accept_event()

func step(delta: int) -> void:
	preview.seek(preview.tick() + delta)
	_refresh()

func handle_key(code: Key) -> bool:
	match code:
		KEY_ESCAPE, KEY_SPACE:
			if _confirming: _refresh()
			else: _close()
		KEY_LEFT, KEY_RIGHT: step(1 if code == KEY_RIGHT else -1)
		KEY_UP, KEY_DOWN:
			actor = posmod(actor + (1 if code == KEY_DOWN else -1), _trips.size())
			_refresh()
		KEY_HOME: step(-preview.last_beat)
		KEY_END: step(preview.last_beat)
		KEY_I:
			if not _confirming: board.cycle_inspection()
		KEY_ENTER, KEY_KP_ENTER:
			var focus := get_viewport().gui_get_focus_owner()
			if focus != null and focus is Button: return false
			if _confirming: _commit()
			else: _request_edit()
		_: return false
	return true

func _close() -> void:
	close_requested.emit()

func _request_edit() -> void:
	if not edit.visible: return
	if actor == 0:
		edit_requested.emit(actor, preview.tick())
		return
	_confirming = true
	board.mouse_filter = MOUSE_FILTER_IGNORE
	edit.hide()
	confirm.show()
	cancel.show()
	caption.text = tr("Editing Echo %d removes later routes.") % actor
	cancel.grab_focus()

func _commit() -> void:
	if _confirming: edit_requested.emit(actor, preview.tick())

func _refresh() -> void:
	_confirming = false
	board.mouse_filter = MOUSE_FILTER_STOP
	confirm.hide()
	cancel.hide()
	_follow_cursor()
	_update_open_beats()
	var t := preview.tick()
	prev.disabled = t == 0
	next.disabled = t == preview.last_beat
	beat.text = (tr("Beat %02d") % t) + "  /  %02d" % preview.last_beat
	edit.visible = (t < _now if actor == 0 else t < _trips[actor].size())
	edit.text = (tr("Rewind to %02d") % t) if actor == 0 else (tr("Edit Echo %d from %02d") % [actor, t])
	var detail := ""
	match _marks[actor].get(t, ""):
		"portal": detail = tr("Portal")
		"gate": detail = tr("Gate crossed")
		"switch": detail = tr("Switch")
		"L": detail = tr("Lens")
		"": pass
		_: detail = tr("Plate %s") % _marks[actor][t]
	if actor > 0 and t >= _trips[actor].size():
		detail = tr("Echo %d has faded.") % actor
	var inspecting := not board.selection.is_empty()
	room.text = tr("Echoes only") if inspecting and t > _now else tr(preview.level.title)
	if inspecting:
		caption.text = board.inspection.describe(preview, board.selection)
	elif t > _now:
		caption.text = tr("Echoes only") + ("   ·   " + detail if detail else "")
	elif preview.last_beat == 0:
		caption.text = tr("Take a step to begin your timeline.")
	elif detail:
		caption.text = detail
	elif not preview.gates.is_empty() or not preview.projections.is_empty():
		caption.text = tr("Tap a gate or bridge to track it.")
	else:
		caption.text = tr("Drag a route to preview a beat.")
	tracks.accessibility_name = (tr("You") if actor == 0 else tr("Echo %d") % actor) + "   " + beat.text
	board.queue_redraw()
	tracks.queue_redraw()
