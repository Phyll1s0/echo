extends Control
## A view of the puzzle; animations never write to the rules.
signal move_requested(delta: Vector2i)
signal motion_finished
signal inspection_changed(message: String)

var ink := Color("f2f6f8")
var muted := Color("abb9c3")
var active := Color("c7e0ec")
var player_fill := Color("e5f0f7")
var floor_color := Color("161a1d")
var grid_color := Color("6a7780")
var piece_edge := Color.WHITE
var second_echo_edge := Color("d5efff")
var piece_shadow := Color("0c1115")
var signal_colors: Dictionary = {}
var dark_board := true
var piece_scale := 1.0
const SIGNAL_TEXT_SIZE := 27.0
const VOID_CELL := Vector2i(-999, -999)
var puzzle
var font: Font
var show_routes := false
var path_opacity := 0.5
var motion := true
var move_seconds := 0.13
var inspection := preload("res://scripts/inspection.gd").new()
var inspect_only := false
var selection: Dictionary = {}
var selected_plate: String:
	get: return selection.get("plate", "")
var selected_switch: Vector2i:
	get: return selection.get("switch", VOID_CELL)
var selected_portal: Vector2i:
	get: return selection.get("portal", VOID_CELL)
var selected_gate: int:
	get: return selection.get("gate", -1)
var selected_projection: Vector2i:
	get: return selection.get("projection", VOID_CELL)
var hover := VOID_CELL
var previous: Array = []
var previous_gates: Array = []
var previous_mechanisms := 0
var phase := 1.0

func set_colors(colors: Dictionary) -> void:
	floor_color = colors.tile
	grid_color = colors.grid
	active = colors.light
	var night: bool = colors.get("dark", false)
	dark_board = night
	signal_colors = colors.get("signals", {})
	piece_scale = 1.18 if not signal_colors.is_empty() else 1.0
	ink = Color("f2f4f3") if night else Color("242d30")
	muted = Color("abb9c3") if night else Color("66777c")
	player_fill = colors.get("piece", Color("e5f0f7") if night else Color("263135"))
	piece_edge = Color.WHITE if night else Color("17262a")
	second_echo_edge = Color("d5efff") if night else Color("53696f")
	piece_shadow = Color("0c1115") if night else Color("fffefa")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(0, 145)
	resized.connect(queue_redraw)
	mouse_exited.connect(func(): hover = VOID_CELL; queue_redraw())
	set_process(false)

func animate_from(actors: Array, gates: Array, mechanisms: int) -> void:
	previous = actors
	previous_gates = gates
	previous_mechanisms = mechanisms
	phase = 0.0 if motion else 1.0
	set_process(phase < 1.0)
	queue_redraw()

func cancel_animation() -> void:
	phase = 1.0
	previous.clear()
	previous_gates.clear()
	set_process(false)
	queue_redraw()

func _process(delta: float) -> void:
	var stretch := 1.0
	if not puzzle.draft_steps.is_empty():
		stretch = minf(2.5, 1.0 + (puzzle.draft_steps.back().path.size() - 2) * 0.3)
	phase = minf(1.0, phase + delta / (move_seconds * stretch))
	queue_redraw()
	if phase >= 1.0:
		set_process(false)
		motion_finished.emit()

func cell_size() -> float:
	if puzzle == null:
		return 1.0
	return maxf(1.0, minf(size.x / (puzzle.columns + 0.85), (size.y - _lava_header()) / (puzzle.rows + 0.8)))

func _lava_header() -> float:
	return minf(32.0, size.y * 0.16) if puzzle != null and puzzle.lava_groups > 0 else 0.0

func origin() -> Vector2:
	return (size - Vector2(0, _lava_header()) - Vector2(puzzle.columns, puzzle.rows) * cell_size()) * 0.5 + Vector2(0, _lava_header())

func center_of(cell: Vector2i) -> Vector2:
	return origin() + (Vector2(cell) + Vector2(0.5, 0.5)) * cell_size()

func cell_at(point: Vector2) -> Vector2i:
	var local := (point - origin()) / cell_size()
	return Vector2i(floori(local.x), floori(local.y))

## Clear pinned connections before moving or inspecting another tile.
func clear_inspection() -> void:
	selection = {}
	queue_redraw()

func _select(target: Dictionary) -> void:
	selection = {} if selection == target else target
	var message := ""
	if selected_gate >= 0:
		message = "Gate requires " + gate_condition(puzzle.gates[selected_gate])
	elif selected_projection != VOID_CELL:
		var required: Array = puzzle.projections[selected_projection]
		message = "Projection requires " + " + ".join(PackedStringArray(required)).replace("@", "L")
	inspection_changed.emit(message)
	queue_redraw()

func _gate_target(index: int) -> Dictionary:
	var gate: Dictionary = puzzle.gates[index]
	var turn: int = puzzle.turn_index(gate.a, gate.b)
	return {"gate":index, "turn":turn} if turn >= 0 else {"gate":index}

func _tile_target(cell: Vector2i) -> Dictionary:
	if cell in puzzle.projections: return {"projection":cell}
	if cell in puzzle.switches or cell in puzzle.direction_switches: return {"switch":cell}
	if cell in puzzle.lava: return {"lava":cell}
	if cell in puzzle.bridges: return {"bridge":cell}
	var target := {}
	if cell in puzzle.plates.values(): target.plate = puzzle.plates.find_key(cell)
	if cell in puzzle.portals: target.portal = cell
	return target

## Cycle in a fixed order so even a very small door can be selected without pointing.
func cycle_inspection() -> void:
	var targets: Array[Dictionary] = []
	for i in puzzle.gates.size(): targets.append(_gate_target(i))
	for i in puzzle.turnstiles.size():
		if not targets.any(func(target): return target.get("turn", -1) == i):
			targets.append({"turn":i})
	for cell in puzzle.floor_cells:
		var target := _tile_target(cell)
		if not target.is_empty(): targets.append(target)
	var index := targets.find(selection) + 1
	_select(targets[index] if index < targets.size() else {})

## Point to the failing edge or landing, including a landing reached partway through a current.
func inspect_blocked(step: Dictionary) -> void:
	if not step.has("blocked_cell"): return
	var cell: Vector2i = step.blocked_cell
	var from_cell: Vector2i = step.path.back()
	if cell in puzzle.projections and not puzzle.projection_active(cell):
		selection = {"projection":cell}
	elif cell in puzzle.lava and not puzzle.lava_safe(cell, puzzle.tick() + 1):
		selection = {"lava":cell}
	elif cell in puzzle.bridges and not puzzle.bridge_active(cell, puzzle.mechanism_state()):
		selection = {"bridge":cell}
	else:
		for i in puzzle.gates.size():
			var gate: Dictionary = puzzle.gates[i]
			if (from_cell == gate.a and cell == gate.b) or (from_cell == gate.b and cell == gate.a):
				selection = _gate_target(i)
				return
		var turn: int = puzzle.turn_index(from_cell, cell)
		if turn >= 0: selection = {"turn":turn}

func _gui_input(event: InputEvent) -> void:
	if puzzle == null:
		return
	if event is InputEventMouseMotion:
		var cell := cell_at(event.position)
		if cell != hover:
			hover = cell
			queue_redraw()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var cell := cell_at(event.position)
		var delta: Vector2i = cell - puzzle.player()
		var gate_index := gate_at(event.position)
		var turn := _turn_at(event.position)
		if gate_index >= 0:
			_select(_gate_target(gate_index))
		elif turn >= 0:
			_select({"turn":turn})
		elif not inspect_only and absi(delta.x) + absi(delta.y) == 1 and cell in puzzle.floor_cells:
			move_requested.emit(delta)
		else:
			_select(_tile_target(cell))
		accept_event()

func _turn_at(point: Vector2) -> int:
	var unit := cell_size()
	for i in puzzle.turnstiles.size():
		var edge: Array = puzzle.turnstiles[i]
		var midpoint := (center_of(edge[0]) + center_of(edge[1])) * 0.5
		if point.distance_to(midpoint) < minf(unit * 0.34, maxf(6, unit * 0.20)): return i
	return -1

func gate_at(point: Vector2) -> int:
	if puzzle == null: return -1
	var unit := cell_size()
	for i in puzzle.gates.size():
		var gate: Dictionary = puzzle.gates[i]
		var a := center_of(gate.a)
		var b := center_of(gate.b)
		var middle := (a+b) * 0.5
		var half := (b-a).normalized().orthogonal() * unit * 0.38
		if point.distance_to(Geometry2D.get_closest_point_to_segment(point, middle-half, middle+half)) < maxf(5, unit * 0.10): return i
	return -1

func gate_condition(gate: Dictionary) -> String:
	var parts: Array[String] = []
	for id in gate.requires: parts.append(str(id).replace(puzzle.LENS, "L"))
	var result := " + ".join(parts)
	for id in gate.vacant: result += ("  " if not result.is_empty() else "") + "−" + str(id).replace(puzzle.LENS, "L")
	return result

func _highlight_cell(cell: Vector2i, unit: float, vacant: bool = false) -> void:
	var rect := Rect2(center_of(cell) - Vector2.ONE * unit * 0.44, Vector2.ONE * unit * 0.88)
	if vacant:
		# Broken corners and a minus keep an empty condition distinct in grayscale.
		for sign_ in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			var corner: Vector2 = rect.get_center() + sign_ * rect.size * 0.5
			var arm: Vector2 = sign_ * unit * 0.22
			draw_polyline(PackedVector2Array([corner - Vector2(arm.x,0), corner, corner - Vector2(0,arm.y)]), active, 1.8, true)
		var top := rect.get_center() - Vector2(0, unit * 0.41)
		var half := Vector2(unit * 0.13, 0)
		draw_line(top - half, top + half, active, 2, true)
		return
	draw_rect(rect, Color(active, 0.10))
	draw_rect(rect, active, false, maxf(1.6, unit * 0.025), true)

func _draw_tile_edges(cell: Vector2i, rect: Rect2, color: Color, unit: float) -> void:
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var neighbors := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for i in 4:
		var outside: bool = cell + neighbors[i] not in puzzle.floor_cells
		draw_line(corners[i], corners[(i+1)%4], Color(color, 0.90 if outside else 0.32), maxf(1.3, unit * 0.018) if outside else 0.8, true)

func _signal_color(id: String, lit: bool = true) -> Color:
	var color: Color = signal_colors.get(id, active)
	return color if lit else muted.lerp(color, 0.58)

func _projection_color(cell: Vector2i) -> Color:
	var result := Color(0,0,0,1)
	var sources: Array = puzzle.projections[cell]
	for id in sources:
		var color := _signal_color(id)
		result.r += color.r / sources.size()
		result.g += color.g / sources.size()
		result.b += color.b / sources.size()
	return result

func _draw_plate(id: String, unit: float) -> void:
	var cell: Vector2i = puzzle.plates[id]
	var center := center_of(cell)
	var enabled: bool = puzzle.plate_on(id)
	var color: Color = active if enabled else muted
	if not signal_colors.is_empty(): color = _signal_color(id, enabled)
	var glow := _signal_color(id)
	if id == puzzle.LENS:
		draw_circle(center, unit * 0.25, Color(glow, (0.18 if not signal_colors.is_empty() else 0.12) if enabled else 0.025), true, -1, true)
		for side in [-1,1]:
			draw_arc(center + Vector2(side * unit * 0.075, 0), unit * 0.17, 0, TAU, 40, color, maxf(1.6, unit * 0.023), true)
		return
	var r := unit * 0.25
	draw_circle(center, r, Color(glow, (0.22 if not signal_colors.is_empty() else 0.16) if enabled else 0.025), true, -1, true)
	draw_arc(center, r, 0, TAU, 48, color, maxf(1.5, unit * 0.022), true)
	var px := maxi(11, roundi(unit * 0.24))
	var width := font.get_string_size(id, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var base := center + Vector2(-width * 0.5, px * 0.35)
	if cell in puzzle.occupied():
		px = maxi(10, roundi(unit * 0.18))
		base = center + Vector2(-unit * 0.39, -unit * 0.29)
	draw_string(font, base, id, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color if not signal_colors.is_empty() else (active if enabled else ink))

func condition_layout(gate: Dictionary) -> Array:
	var cell: Vector2i = gate.b if gate.a == puzzle.goal else gate.a
	if gate.b != puzzle.goal and cell in puzzle.plates.values(): cell = gate.b
	var unit := cell_size()
	var center := center_of(cell) + Vector2(0, -unit * 0.31)
	var exit_gates: Array = puzzle.gates.filter(func(g): return g.a == puzzle.goal or g.b == puzzle.goal)
	if exit_gates.size() > 1 and gate in exit_gates and exit_gates.all(func(g): return g.requires == gate.requires and g.vacant == gate.vacant):
		# Equal entrances share a single condition, centred above the exit.
		if gate != exit_gates[0]: return []
		center = center_of(puzzle.goal) + Vector2(0, -unit * 0.65)
	var radius := unit * 0.10 if unit < SIGNAL_TEXT_SIZE else clampf(unit * 0.12, 4.4, 10)
	var gap := maxf(1.5, unit * 0.045)
	var result: Array = []
	var span := 0.0
	for vacant in [false, true]:
		for id in gate.vacant if vacant else gate.requires:
			var minus := unit * 0.12 if vacant else 0.0
			result.append({"id": str(id), "vacant": vacant, "center": Vector2(span + minus + radius, 0), "radius": radius, "minus": minus})
			span += radius * 2 + minus + gap
	span -= gap
	for item in result: item.center += center - Vector2(span * 0.5, 0)
	return result

func _draw_gate_conditions(gate: Dictionary, unit: float, highlighted: bool) -> void:
	for item in condition_layout(gate):
		var center: Vector2 = item.center
		var r: float = item.radius
		var met: bool = not puzzle.plate_on(item.id) if item.vacant else puzzle.plate_on(item.id)
		if item.vacant: met = puzzle.plates[item.id] not in puzzle.occupied()
		var color: Color = active if met or highlighted else muted
		if not signal_colors.is_empty(): color = _signal_color(item.id, met or highlighted)
		if unit < SIGNAL_TEXT_SIZE:
			draw_circle(center, maxf(1.1, r * 0.70), color, not item.vacant, 1.0 if item.vacant else -1.0, true)
			continue
		draw_circle(center, r + 1, floor_color, true, -1, true)
		if item.id == puzzle.LENS:
			for side in [-1, 1]: draw_arc(center + Vector2(side * r * 0.30, 0), r * 0.62, 0, TAU, 24, color, 1.0, true)
		else:
			var px := maxi(11, roundi(unit * 0.18))
			var width := font.get_string_size(item.id, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			draw_string(font, center + Vector2(-width * 0.5, px * 0.34), item.id, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
		if item.vacant:
			draw_line(center - Vector2(r + item.minus, 0), center - Vector2(r + 1, 0), color, 1.4, true)

# Printed scenery sits behind every tile; it never covers a door or marks a move.
func _draw_projection(cell: Vector2i, rect: Rect2, unit: float) -> void:
	var enabled: bool = puzzle.projection_active(cell)
	var light := _projection_color(cell)
	var strength := 1.0 if enabled else 0.0
	if phase < 1.0:
		var was_enabled := true
		for id in puzzle.projections[cell]:
			var count := previous.count(puzzle.plates[id])
			if count < (2 if id == puzzle.LENS else 1): was_enabled = false
		strength = lerpf(1.0 if was_enabled else 0.0, strength, smoothstep(0.0, 1.0, phase))
	if strength > 0.0:
		draw_rect(rect, Color(floor_color.lerp(light, 0.30), strength))
		draw_rect(rect, Color(light, strength * 0.85), false, 1.4, true)
		for n in [-1,0,1]:
			var y: float = rect.get_center().y + n * unit * 0.16
			draw_line(Vector2(rect.position.x+unit*0.12,y),Vector2(rect.end.x-unit*0.12,y),Color(light,strength * 0.35),1.0,true)
	if strength < 1.0:
		var corners := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
		var sources: Array = puzzle.projections[cell]
		for i in corners.size():
			var corner: Vector2 = corners[i]
			var tip: Vector2 = rect.get_center() + corner * rect.size * 0.5
			var tint := Color(_signal_color(sources[i % sources.size()]), 0.93)
			draw_line(tip,tip-Vector2(corner.x*unit*0.19,0),tint,1.4,true)
			draw_line(tip,tip-Vector2(0,corner.y*unit*0.19),tint,1.4,true)
	var left := cell.x
	var right := cell.x
	while puzzle.projections.get(Vector2i(left-1,cell.y),[]) == puzzle.projections[cell]: left -= 1
	while puzzle.projections.get(Vector2i(right+1,cell.y),[]) == puzzle.projections[cell]: right += 1
	if cell.x != floori((left+right)/2.0): return
	var label := "".join(PackedStringArray(puzzle.projections[cell])).replace("@","L")
	if unit < SIGNAL_TEXT_SIZE:
		for i in label.length():
			var dot := rect.get_center() + Vector2((i-(label.length()-1)*0.5)*4.0,-unit*0.22)
			draw_circle(dot, 1.2, light if enabled else Color(light,0.96), true, -1, true)
		return
	var px := maxi(10,roundi(unit*0.17))
	var width := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var point := rect.get_center()+Vector2(-width*0.5,px*0.34)
	if enabled or cell in puzzle.occupied(): point = rect.position+Vector2(unit*0.08,px)
	draw_string(font,point,label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,light if enabled else Color(light,0.96))

func _draw_ellipse(centre: Vector2, radii: Vector2, color: Color, angle: float = 0.0) -> void:
	var points := PackedVector2Array()
	for i in 101:
		var theta := TAU * i / 100.0
		points.append(centre + (Vector2(cos(theta),sin(theta))*radii).rotated(angle))
	draw_polyline(points,color,1.2,true)

func _draw_room_print(unit: float) -> void:
	var centre := center_of(Vector2i(puzzle.columns >> 1, puzzle.rows >> 1))
	var line := Color(active, 0.27)
	match puzzle.level.get("art", ""):
		"pendulum":
			var pivot := center_of(Vector2i(5, 4))
			draw_arc(pivot, 4.13 * unit, PI * 0.90, TAU * 1.05, 96, line, 1.3, true)
			for i in range(-5, 6):
				var ray := Vector2.UP.rotated(i * PI / 10.0)
				draw_line(pivot + ray * 3.73 * unit, pivot + ray * 4.08 * unit, line, 1.5, true)
			for side in [-1, 1]:
				var bob := pivot + Vector2(side * 2, 5) * unit
				draw_line(pivot, bob, line, 1.4, true)
				draw_arc(bob, 1.35 * unit, 0, TAU, 64, line, 1.2, true)
			draw_arc(pivot, 5.5 * unit, 0.78, PI - 0.78, 80, line, 1.1, true)
		"caldera":
			for n in 3:
				var contour := PackedVector2Array()
				for i in 129:
					var theta := i * TAU / 128.0
					var radius := 1.56 + n * 1.35 + 0.18 * sin(theta * 5 + n) + 0.08 * cos(theta * 9)
					contour.append(centre + Vector2.from_angle(theta) * Vector2(1.20, 0.93) * radius * unit)
				draw_polyline(contour, Color(active, 0.24 - n * 0.045), 1.2, true)
		"astrolabe":
			for radius in [3.34, 5.65, 6.18]:
				draw_arc(centre, unit * radius, 0, TAU, 128, Color(active, 0.21), 1.1, true)
			for side in [-1, 1]:
				_draw_ellipse(centre, Vector2(5.65, 2.35) * unit, Color(active, 0.14), PI * 0.21 * side)
			for i in 60:
				var ray := Vector2.from_angle(i * TAU / 60)
				var inner := 5.72 if i % 5 == 0 else 6.0
				draw_line(centre + ray * inner * unit, centre + ray * 6.18 * unit, line, 1.1, true)
		"tidal_braid":
			for x in [2,8]:
				_draw_ellipse(center_of(Vector2i(x,4)),Vector2(2.1,2.1)*unit,Color(active,0.17))
		"sandglass":
			var waist := center_of(Vector2i(3,3))
			for side in [-1,1]:
				var outline := PackedVector2Array([waist+Vector2(side*3.3,-3.3)*unit,waist+Vector2(side*0.6,0)*unit,waist+Vector2(side*3.3,4.3)*unit])
				draw_polyline(outline,Color(active,0.20),1.2,true)
		"lantern":
			_draw_ellipse(center_of(Vector2i(4,6)),Vector2(3.4,3.3)*unit,Color(active,0.19))
			draw_arc(center_of(Vector2i(4,1)),unit*0.7,PI,TAU,40,Color(active,0.18),1.2,true)
		"night_moth":
			for side in [-1,1]:
				_draw_ellipse(center_of(Vector2i(4+side*3,3)),Vector2(1.5,2.3)*unit,Color(active,0.17),side*0.2)
				_draw_ellipse(center_of(Vector2i(4+side*2,7)),Vector2(1.2,1.4)*unit,Color(active,0.13),-side*0.3)
		"refrain_leaves":
			for x in [2,6]:
				var leaf := center_of(Vector2i(x,2))
				_draw_ellipse(leaf, Vector2(2.1,1.7)*unit, Color(active,0.16))
		"relay_bloom":
			for point in [Vector2i(0,2),Vector2i(4,1),Vector2i(8,2)]:
				draw_arc(center_of(point),unit*1.15,PI*0.85,PI*2.15,64,Color(active,0.16),1.1,true)
		"twin_waves":
			for x in [1,7]:
				_draw_ellipse(center_of(Vector2i(x,3)),Vector2(1.35,2.2)*unit,Color(active,0.16))
		"eclipse_ring":
			_draw_ellipse(center_of(Vector2i(4,4)),Vector2(3.3,3.5)*unit,Color(active,0.18))
			draw_arc(center_of(Vector2i(4,3)),unit*1.35,PI*1.08,PI*1.92,48,Color(active,0.24),1.2,true)
		"satellite":
			var hub := center_of(Vector2i(5,3))
			draw_line(hub+Vector2(0,-unit*2.6),hub+Vector2(0,unit*2.5),Color(active,0.25),unit*0.34,true)
			for x in [1,9]:
				var panel := Rect2(center_of(Vector2i(x,3))-Vector2(unit*1.42,unit*2.42),Vector2(unit*2.84,unit*4.84))
				draw_rect(panel,Color(active,0.16),false,1.2,true)
		"crescent":
			var moon := center_of(Vector2i(3,4))
			draw_arc(moon,unit*3.9,PI*0.4,PI*1.6,96,Color(active,0.26),1.2,true)
			draw_arc(moon+Vector2(unit*3.4,0),unit*3.9,PI*0.61,PI*1.39,96,Color(active,0.18),1.2,true)
		"binary":
			for x in [2,8]:
				var sun := center_of(Vector2i(x,3))
				var color := Color("e9c58b") if x == 2 else Color("9fd6ff")
				draw_circle(sun,unit*0.52,Color(color,0.10),true,-1,true)
				draw_arc(sun,unit*0.52,0,TAU,64,Color(color,0.6),1.3,true)
				_draw_ellipse(sun,Vector2(2.1,2.1)*unit,Color(color,0.20))
		"periapsis":
			_draw_ellipse(centre,Vector2(4.8,2.2)*unit,Color(active,0.24))
			_draw_ellipse(centre,Vector2(2.0,4.0)*unit,Color(active,0.20))
		"aperture":
			var core := center_of(Vector2i(4,4))
			for n in 4:
				var blade := PackedVector2Array()
				for p in [Vector2(1,0.7),Vector2(1.8,2.1),Vector2(3.6,2.1)]:
					blade.append(core+p.rotated(n*PI/2)*unit)
				draw_polyline(blade,Color(active,0.16),1.4,true)
			draw_arc(core,unit*1.45,0,TAU,80,Color(active,0.14),1.3,true)
		"hologram":
			var left := center_of(Vector2i(1,4))
			var right := center_of(Vector2i(5,4))
			for side in [left,right]:
				draw_line(side-Vector2(0,unit*3.3),side+Vector2(0,unit*3.7),Color(active,0.15),unit*0.22,true)
		"reactor":
			for radius in [1.5,3.5]:
				draw_arc(centre,unit*radius,0,TAU,96,Color(active,0.14),1.3,true)
		"warp":
			for x in [1,7]:
				for y in [1,7]:
					var dock := center_of(Vector2i(x,y))
					draw_arc(dock,unit*1.73,0,TAU,72,Color(active,0.18),1.3,true)
		"sugar_spiral":
			var candy := center_of(Vector2i(4, 3))
			var ribbon := PackedVector2Array()
			for i in 121:
				var t := i / 120.0
				var angle := 1.5 + t * TAU * 1.55
				ribbon.append(candy + Vector2.from_angle(angle) * lerpf(0.24, 4.0, t) * unit)
			draw_polyline(ribbon, Color(active, 0.17), maxf(2.2, unit * 0.11), true)
			draw_arc(candy, 3.92 * unit, 0.14, TAU - 0.12, 120, line, 1.4, true)
		"afterglow":
			var outline := PackedVector2Array()
			for n in 8:
				var radius := (5.28 if n % 2 == 0 else 2.25) * unit
				outline.append(centre + Vector2.from_angle(n * TAU / 8 - PI/2) * radius)
			outline.append(outline[0])
			draw_polyline(outline, Color(active, 0.34), maxf(1.2, unit * 0.027), true)
		"cloudbreak":
			for cell in [Vector2i(2,2),Vector2i(4,1),Vector2i(6,2),Vector2i(10,3)]:
				var crest := center_of(cell)
				draw_arc(crest, unit * 1.15, PI * 1.04, TAU * 0.98, 40, Color(active,0.22), maxf(1.1, unit*0.03), true)
		"ferris_wheel":
			var radius := unit * 3.88
			for side in [-1,1]:
				var foot := centre + Vector2(side * 2.35, 4.45) * unit
				draw_line(centre, foot, Color(active, 0.38), maxf(1.4, unit * 0.045), true)
				draw_line(foot - Vector2(unit*0.32,0), foot + Vector2(unit*0.32,0), line, 2, true)
			draw_arc(centre, radius, 0, TAU, 128, line, maxf(1.3, unit * 0.036), true)
			draw_arc(centre, radius - unit * 0.18, 0, TAU, 128, Color(active, 0.14), 1, true)
			for n in 8:
				var tip := centre + Vector2.from_angle(n * TAU / 8) * radius
				draw_line(centre, tip, Color(active, 0.17), maxf(1, unit*0.024), true)
				var cabin := Rect2(tip + Vector2(-0.21,0.18)*unit, Vector2(0.42,0.26)*unit)
				draw_line(tip, tip + Vector2.DOWN * unit * 0.18, line, 1, true)
				draw_rect(cabin, floor_color)
				draw_rect(cabin, line, false, 1.2, true)
		"rose_window":
			for n in 4:
				var dir := Vector2.from_angle(n * TAU / 4)
				var normal := dir.orthogonal()
				var pane := PackedVector2Array()
				for j in 64:
					var theta := TAU*j/64.0
					var axial := (1.0 - cos(theta))*0.5
					var width := sin(theta) * (0.62 + axial * 0.55)
					pane.append(centre + (dir * (0.75 + axial * 4.25) + normal * width) * unit)
				draw_colored_polygon(pane, Color(Color("9e82bb") if n%2 == 0 else Color("72aaaa"), 0.22))
				pane.append(pane[0])
				draw_polyline(pane, Color(active,0.30), 1.2, true)

func _draw() -> void:
	if puzzle == null or font == null:
		return
	var unit := cell_size()
	var gap := clampf(unit * 0.045, 2.0, 5.5)
	var player: Vector2i = puzzle.player()
	var state: int = puzzle.mechanism_state()
	var inspected := selected_plate
	var inspected_projection: Vector2i = hover if selection.is_empty() and hover in puzzle.projections else selected_projection
	if selection.is_empty() and hover in puzzle.plates.values(): inspected = puzzle.plates.find_key(hover)
	var linked_switch: Vector2i = hover if selection.is_empty() and (hover in puzzle.switches or hover in puzzle.direction_switches) else selected_switch
	var inspected_portal: Vector2i = hover if selection.is_empty() and hover in puzzle.portals else selected_portal
	var inspected_gate := gate_at(get_local_mouse_position()) if selection.is_empty() and hover != VOID_CELL else -1
	if inspected_gate < 0: inspected_gate = selected_gate
	if puzzle.level.has("art"): _draw_room_print(unit)
	if puzzle.lava_groups > 0: _draw_lava_cycle()
	for cell in puzzle.floor_cells:
		var rect := Rect2(center_of(cell) - Vector2.ONE * (unit - gap) * 0.5, Vector2.ONE * (unit - gap))
		if cell in puzzle.projections:
			_draw_projection(cell, rect, unit)
			if cell == selected_projection or inspected in puzzle.projections[cell]: _highlight_cell(cell, unit)
			continue
		if puzzle.lava.has(cell):
			_draw_lava(cell, rect)
			if selection.has("lava") and puzzle.lava[cell] == puzzle.lava[selection.lava]:
				_highlight_cell(cell, unit)
			continue
		if puzzle.bridges.has(cell):
			_draw_bridge(cell, rect, state)
			if selection.get("bridge", VOID_CELL) == cell: _highlight_cell(cell, unit)
			continue
		var fill := floor_color
		match puzzle.level.get("art", ""):
			"satellite":
				if cell.x < 4 or cell.x > 6:
					fill = Color("3c2b53") if cell.x < 4 else Color("303757")
					if (cell.x+cell.y)%2 == 0: fill = fill.lightened(0.025)
			"binary":
				fill = floor_color.lerp(Color("ba945d") if cell.x < 5 else Color("72b1df"),0.08)
			"sugar_spiral":
				if cell.y >= 8 or posmod(cell.x - cell.y, 5) <= 1:
					fill = floor_color.lerp(Color("fff8ed"), 0.70)
			"cloudbreak":
				fill = floor_color.lerp(Color.WHITE, 0.28 if cell.y < 4 else 0.12)
			"afterglow":
				var glow: float = 0.18 if puzzle.plate_on("A") else 0.045
				fill = floor_color.lerp(Color("f6dcb5"), glow)
		var edge := grid_color
		if cell == hover and puzzle.can_move(cell - player):
			fill = floor_color.lerp(active, 0.14)
			edge = muted
		draw_rect(rect, fill)
		_draw_tile_edges(cell, rect, edge, unit)
	for cell in puzzle.portals:
		_draw_portal(cell, unit)
	for cell in puzzle.currents:
		_draw_current(center_of(cell), Vector2(puzzle.currents[cell]), unit)
	if inspected_portal in puzzle.portals:
		_highlight_cell(inspected_portal, unit)
		_highlight_cell(puzzle.portals[inspected_portal], unit)
	if hover != VOID_CELL:
		var preview: Dictionary = puzzle.resolve_move(hover - player)
		if preview.reason.is_empty() and preview.path.size() > 2:
			_draw_transit(preview, Color(active, 0.55))
			var landing := center_of(preview.path.back())
			draw_rect(Rect2(landing - Vector2.ONE * unit * 0.43, Vector2.ONE * unit * 0.86), active, false, 2, true)
	if linked_switch in puzzle.switches:
		for cell in puzzle.bridges: _highlight_cell(cell, unit)
	elif linked_switch in puzzle.direction_switches:
		for i in puzzle.turnstiles.size():
			if int(puzzle.direction_switches[linked_switch]) & (2 << i):
				var midpoint := (center_of(puzzle.turnstiles[i][0]) + center_of(puzzle.turnstiles[i][1])) * 0.5
				draw_circle(midpoint, unit * 0.19, Color(active, 0.16), true, -1, true)
	for cell in puzzle.switches:
		_draw_switch(center_of(cell), unit, state)
	for cell in puzzle.direction_switches:
		_draw_direction_switch(center_of(cell), unit)
		if selection.has("turn") and int(puzzle.direction_switches[cell]) & (2 << selection.turn):
			_highlight_cell(cell, unit)
	if linked_switch != VOID_CELL: _highlight_cell(linked_switch, unit)
	for id in puzzle.plates:
		var cell: Vector2i = puzzle.plates[id]
		_draw_plate(id, unit)
		if id == inspected or id in puzzle.projections.get(inspected_projection, []): _highlight_cell(cell, unit)
		if inspected_gate >= 0 and (id in puzzle.gates[inspected_gate].requires or id in puzzle.gates[inspected_gate].vacant):
			_highlight_cell(cell, unit, id in puzzle.gates[inspected_gate].vacant)
	var exit_center := center_of(puzzle.goal)
	var exit_rect := Rect2(exit_center - Vector2.ONE * unit * 0.205, Vector2.ONE * unit * 0.41)
	draw_rect(exit_rect, ink, false, maxf(1.3, unit * 0.019), true)
	var start_center := center_of(puzzle.start)
	draw_circle(start_center, unit * 0.065, Color(muted, 0.55), false, 1, true)
	for i in puzzle.gates.size():
		var gate: Dictionary = puzzle.gates[i]
		var a := center_of(gate.a)
		var b := center_of(gate.b)
		var middle := (a + b) * 0.5
		var normal := (b - a).normalized().orthogonal()
		var end := normal * unit * 0.45
		var open: bool = previous_gates[i] if phase < 1.0 and i < previous_gates.size() else puzzle.gate_open(gate)
		var width := maxf(2.2, unit * 0.04)
		if open:
			draw_line(middle - end, middle - end * 0.72, active, width, true)
			draw_line(middle + end, middle + end * 0.72, active, width, true)
		else:
			var closed_ink := muted.lightened(0.10) if not signal_colors.is_empty() else ink
			draw_line(middle - end, middle + end, closed_ink, width, true)
		var highlighted: bool = i == inspected_gate or inspected in gate.requires or inspected in gate.vacant
		if highlighted and open:
			for side in [-1, 1]:
				draw_circle(middle + end * side * 0.84, width * 1.2, active, true, -1, true)
		elif highlighted:
			draw_line(middle - end, middle + end, Color(active, 0.35), width + 5, true)
		_draw_gate_conditions(gate, unit, highlighted)

	# Keep the direction readable when an edge also has a pressure condition.
	for i in puzzle.turnstiles.size():
		_draw_turnstile(i, unit, state)
		if selection.get("turn", -1) == i or int(puzzle.direction_switches.get(linked_switch, 0)) & (2 << i):
			var turn_center := (center_of(puzzle.turnstiles[i][0]) + center_of(puzzle.turnstiles[i][1])) * 0.5
			draw_arc(turn_center, unit * 0.28, 0, TAU, 32, active, 1.6, true)
	if show_routes:
		for i in puzzle.echoes.size():
			for step in puzzle.echo_steps[i]:
				_draw_transit(step, Color(muted, path_opacity))
	var now: Array = puzzle.actors()
	var eased := smoothstep(0.0, 1.0, phase)
	# Draw older actors first, then the solid player on top of overlapping rings.
	for n in range(now.size() - 1, -1, -1):
		var target = now[n]
		var old = previous[n] if n < previous.size() and phase < 1.0 else target
		if target == null and (old == null or phase >= 1.0):
			continue
		var center := center_of(old if target == null else target)
		var scale_ := 1.0
		var visibility := 1.0
		if old != null and target != null:
			var pose := _actor_pose(n, old, target)
			center = pose.center
			scale_ = pose.scale
			visibility = pose.alpha
		if n == 0:
			var radius := unit * 0.125 * scale_ * piece_scale
			# Keep the live piece visible when a projection fades beneath it.
			var over_dark_projection: bool = dark_board and target in puzzle.projections and not puzzle.projection_active(target)
			var live_fill := Color("d6f8ff") if over_dark_projection else player_fill
			var live_edge := Color.WHITE if over_dark_projection else piece_edge
			draw_circle(center, radius, Color(live_fill, visibility), true, -1, true)
			draw_arc(center, radius, 0, TAU, 64, Color(live_edge, visibility), maxf(1.6, unit * 0.024), true)
		else:
			var alpha := (1.0 - eased if target == null else 1.0) * visibility
			var radius := unit * (0.18 + (n - 1) * 0.065) * scale_
			var width := maxf(2.0, unit * 0.036)
			# Separate the echo ring from a plate or bridge underneath it.
			draw_arc(center, radius, 0, TAU, 64, Color(piece_shadow, alpha), width + 2.0, true)
			draw_arc(center, radius, 0, TAU, 64, Color(piece_edge if n == 1 else second_echo_edge, alpha), width, true)

func _actor_pose(index: int, old: Vector2i, target: Vector2i) -> Dictionary:
	var result := {"center": center_of(target), "scale": 1.0, "alpha": 1.0}
	if phase >= 1.0: return result
	var step: Dictionary = puzzle.actor_step(index)
	if step.is_empty() or step.path.front() != old or step.path.back() != target:
		result.center = center_of(old).lerp(center_of(target), smoothstep(0, 1, phase))
		return result
	var progress: float = phase * (step.path.size() - 1)
	var segment := mini(floori(progress), step.path.size() - 2)
	var fraction := smoothstep(0, 1, progress - segment)
	if segment + 1 in step.jumps:
		result.center = center_of(step.path[segment] if fraction < 0.5 else step.path[segment+1])
		result.alpha = absf(fraction * 2 - 1)
		result.scale = lerpf(0.2, 1.0, result.alpha)
	else:
		result.center = center_of(step.path[segment]).lerp(center_of(step.path[segment+1]), fraction)
	return result

func _draw_transit(step: Dictionary, color: Color) -> void:
	for j in range(1, step.path.size()):
		if j not in step.jumps:
			draw_dashed_line(center_of(step.path[j-1]), center_of(step.path[j]), color, 1.3, 5.0, true, true)

func _draw_portal(cell: Vector2i, unit: float) -> void:
	var center := center_of(cell)
	var overlay: bool = cell in puzzle.plates.values() or cell in puzzle.currents
	var r := unit * (0.38 if overlay else 0.31)
	var color := active if puzzle.portal_labels[cell] == "I" else muted
	if not overlay: draw_circle(center, r, Color(color, 0.035), true, -1, true)
	for side in 2:
		var begin := side * PI + 0.28
		var span := PI * (0.42 if overlay else 0.70)
		draw_arc(center, r, begin, begin + span, 40, color, maxf(1.6, unit * 0.025), true)
		var tip := center + Vector2.from_angle(begin + span) * r
		draw_circle(tip, maxf(1.7, unit * 0.025), color, true, -1, true)
	var px := maxi(11, roundi(unit * (0.16 if overlay else 0.23)))
	var width := font.get_string_size(puzzle.portal_labels[cell], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var base := center + Vector2(unit * 0.39 - width, unit * 0.37) if overlay or cell in puzzle.occupied() else center + Vector2(-width * 0.5, px * 0.35)
	draw_string(font, base, puzzle.portal_labels[cell], HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _draw_current(center: Vector2, direction: Vector2, unit: float) -> void:
	var normal := direction.orthogonal()
	draw_line(center - direction * unit * 0.40, center + direction * unit * 0.40, Color(active, 0.12), unit * 0.16, true)
	var tip := center + direction * unit * 0.12
	draw_polyline(PackedVector2Array([tip - direction * unit * 0.17 + normal * unit * 0.14, tip, tip - direction * unit * 0.17 - normal * unit * 0.14]), active, maxf(1.7, unit * 0.025), true)

func _draw_lava_cycle() -> void:
	var count: int = puzzle.lava_groups
	var y := _lava_header() * 0.5
	var radius := minf(10.0, y * 0.65)
	for group in count:
		var centre := Vector2(size.x * 0.5 + (group - (count - 1) * 0.5) * 34, y)
		var current: bool = group == puzzle.lava_phase()
		var next: bool = group == puzzle.lava_phase(puzzle.tick() + 1)
		if current: draw_circle(centre, radius, Color("ff8155"), true, -1, true)
		else: draw_arc(centre, radius, 0, TAU, 40, Color("ffc18a") if next else grid_color, 1.3, true)
		draw_string(font, centre + Vector2(-3.5, 4), str(group + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("251216") if current else ink)
		if next:
			var tip := centre + Vector2(0, radius + 2)
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-3, 4), tip + Vector2(3, 4)]), Color("ffc18a"))

func _draw_lava(cell: Vector2i, rect: Rect2) -> void:
	var unit := cell_size()
	var group: int = puzzle.lava[cell]
	var hot: bool = group == puzzle.lava_phase()
	var warning: bool = group == puzzle.lava_phase(puzzle.tick() + 1)
	var heat := 1.0 if hot else 0.0
	if phase < 1.0:
		var old_hot: bool = group == puzzle.lava_phase(puzzle.tick() - 1)
		heat = lerpf(1.0 if old_hot else 0.0, heat, smoothstep(0.0, 1.0, phase))
	draw_rect(rect, floor_color.lerp(Color("79291f"), heat))
	draw_rect(rect, Color("ffc18a") if warning else grid_color.lerp(Color("ff8155"), heat), false, maxf(1.3, unit * (0.035 if warning else 0.018)), true)
	if heat > 0:
		draw_line(rect.get_center() + Vector2(-0.20,0.05) * unit, rect.get_center() + Vector2(0.20,0.05) * unit, Color(Color("ff9b64"), heat * 0.7), maxf(1.3, unit * 0.025), true)
	if warning:
		var corner := rect.position + Vector2(rect.size.x - unit * 0.09, unit * 0.09)
		draw_colored_polygon(PackedVector2Array([corner, corner + Vector2(-0.14, 0) * unit, corner + Vector2(0, 0.14) * unit]), Color("ffc18a"))
	for n in group + 1:
		var point := rect.position + Vector2(unit * (0.12 + n * 0.12), rect.size.y - unit * 0.12)
		draw_circle(point, maxf(1.0, unit * 0.022), Color("ffc18a") if warning else ink, true, -1, true)

func _draw_direction_switch(center: Vector2, unit: float) -> void:
	var r := unit * 0.25
	draw_arc(center, r, 0, TAU, 64, active, maxf(1.5, unit * 0.025), true)
	for side in [-1, 1]:
		var a := center + Vector2(-0.17 * side, -0.09 * side) * unit
		var b := center + Vector2(0.17 * side, -0.09 * side) * unit
		draw_line(a, b, active, 1.6, true)
		draw_polyline(PackedVector2Array([b + Vector2(-0.07 * side, -0.06) * unit, b, b + Vector2(-0.07 * side, 0.06) * unit]), active, 1.6, true)

func _draw_switch(center: Vector2, unit: float, state: int) -> void:
	var r := unit * 0.24
	var diamond := PackedVector2Array([center + Vector2.UP*r, center + Vector2.RIGHT*r, center + Vector2.DOWN*r, center + Vector2.LEFT*r, center + Vector2.UP*r])
	draw_polyline(diamond, active, maxf(1.4, unit*0.025), true)
	var side := Vector2.LEFT if (state & 1) == 0 else Vector2.RIGHT
	draw_colored_polygon(PackedVector2Array([center + Vector2.UP*r*0.82, center + side*r*0.82, center + Vector2.DOWN*r*0.82]), Color(active, 0.4))

func _draw_bridge(cell: Vector2i, rect: Rect2, state: int) -> void:
	var raised: bool = puzzle.bridge_active(cell, state)
	var strength := 1.0 if raised else 0.0
	if phase < 1.0 and puzzle.bridge_active(cell, previous_mechanisms) != raised:
		strength = lerpf(1.0-strength, strength, smoothstep(0.0, 1.0, phase))
	var unit := cell_size()
	var center := rect.get_center()
	var horizontal: bool = cell + Vector2i.LEFT in puzzle.floor_cells or cell + Vector2i.RIGHT in puzzle.floor_cells
	var deck := rect.grow(-unit * 0.04)
	if horizontal: deck.size.y *= 0.20 + 0.80 * strength
	else: deck.size.x *= 0.20 + 0.80 * strength
	deck.position = center - deck.size * 0.5
	draw_rect(deck, floor_color.lerp(active, 0.04 + 0.10 * strength))
	draw_rect(deck, Color(grid_color, 0.65 + 0.35 * strength), false, maxf(1.2, unit * 0.018), true)
	for n in [-1, 1]:
		var offset := Vector2(n * unit * 0.16, 0) if horizontal else Vector2(0, n * unit * 0.16)
		var half := Vector2(0, deck.size.y * 0.34) if horizontal else Vector2(deck.size.x * 0.34, 0)
		draw_line(center + offset - half, center + offset + half, Color(active, 0.38 + 0.30 * strength), maxf(1.0, unit * 0.018), true)

func _draw_turnstile(index: int, unit: float, state: int) -> void:
	var edge: Array = puzzle.turnstiles[index]
	var middle := (center_of(edge[0]) + center_of(edge[1])) * 0.5
	var dir := Vector2(puzzle.turn_direction(index, state))
	var normal := dir.orthogonal()
	var half := unit*0.36
	draw_line(middle-normal*half, middle+normal*half, muted, maxf(1.3,unit*0.025), true)
	if phase < 1.0 and puzzle.turn_direction(index, previous_mechanisms) != puzzle.turn_direction(index, state):
		dir = Vector2(puzzle.turn_direction(index, previous_mechanisms)).rotated(PI*smoothstep(0.0, 1.0, phase))
	normal = dir.orthogonal()
	draw_circle(middle, unit*0.21, floor_color, true, -1, true)
	# One rim denotes a self-reversing door. Controlled doors use a quiet dot.
	if index not in puzzle.controlled_turnstiles:
		draw_arc(middle, unit * 0.19, 0.35, TAU - 0.35, 40, Color(muted, 0.65), maxf(1, unit * 0.014), true)
	else:
		draw_circle(middle - dir * unit * 0.16, maxf(1.3, unit * 0.025), active, true, -1, true)
	var tip := middle + dir*unit*0.135
	draw_line(middle-dir*unit*0.13, tip, active, maxf(1.5,unit*0.032), true)
	draw_polyline(PackedVector2Array([tip-dir*unit*0.09+normal*unit*0.085, tip, tip-dir*unit*0.09-normal*unit*0.085]), active, maxf(1.5,unit*0.032), true)
