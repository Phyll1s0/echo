extends Control

# Quiet landscapes on paper, an ink-black chapter, and a coral-pink fairground.
const SIGNALS := {"A": Color("ffd38d"), "B": Color("9ce8ef"), "C": Color("d4baff"), "@": Color("d9c6ff")}
const DAY_SIGNALS := {"A": Color("935a14"), "B": Color("125b76"), "C": Color("68479a"), "@": Color("654586")}
const WORLDS := {
	"Orbit": {"dark": true, "signals": SIGNALS, "sky": Color("170f25"), "far": Color("2a1c3e"), "near": Color("3d2c55"), "ink": Color("b6a1cf"), "tile": Color("332847"), "grid": Color("a094b9"), "light": Color("e6d6ff"), "piece": Color("fff5dc")},
	"Nexus": {"signals": DAY_SIGNALS, "sky": Color("eaf3f1"), "far": Color("dceae7"), "near": Color("c9deda"), "ink": Color("537a77"), "tile": Color("f8fbfa"), "grid": Color("627e7b"), "light": Color("245e5b"), "piece": Color("10272c")},
	"Afterimage": {"sky": Color("f2f6ef"), "far": Color("dce7d8"), "near": Color("c9dac6"), "ink": Color("617f63"), "tile": Color("e0eadb"), "grid": Color("6f866f"), "light": Color("335f40")},
	"Resonance": {"sky": Color("f0f5f8"), "far": Color("d8e6ee"), "near": Color("c1d7e3"), "ink": Color("567d92"), "tile": Color("deebf2"), "grid": Color("6b8697"), "light": Color("2d607a")},
	"Flux": {"sky": Color("faf5eb"), "far": Color("ecdfc5"), "near": Color("dfccaa"), "ink": Color("92764b"), "tile": Color("efe2c9"), "grid": Color("96805b"), "light": Color("7d572e")},
	"Penumbra": {"sky": Color("f5f2f9"), "far": Color("e4ddef"), "near": Color("d5c9e2"), "ink": Color("806c9d"), "tile": Color("e8dff1"), "grid": Color("877599"), "light": Color("63477d")},
	"Extra": {"sky": Color("f1f0ec"), "far": Color("dfded7"), "near": Color("d4d2c9"), "ink": Color("646864"), "tile": Color("e4e3da"), "grid": Color("7e8176"), "light": Color("595940")},
	"Wonderland": {"sky": Color("fff4f3"), "far": Color("f5dce0"), "near": Color("ecc3cd"), "ink": Color("b66b80"), "tile": Color("f2d5dc"), "grid": Color("a5687b"), "light": Color("923c56")},
	"Inferno": {"dark": true, "sky": Color("180d12"), "far": Color("2b141b"), "near": Color("402020"), "ink": Color("ca725c"), "tile": Color("321e24"), "grid": Color("ac796d"), "light": Color("ffb07b")},
	"Slipstream": {"sky": Color("eff6f4"), "far": Color("d6e6e2"), "near": Color("bdd7d1"), "ink": Color("527d78"), "tile": Color("dce9e5"), "grid": Color("69847e"), "light": Color("28635e")},
	"Prism": {"sky": Color("f5f3fa"), "far": Color("e1e1f2"), "near": Color("d5d6ec"), "ink": Color("78719e"), "tile": Color("dfdef0"), "grid": Color("827b9e"), "light": Color("57497f")},
	"Nocturne": {"dark": true, "sky": Color("08090a"), "far": Color("111315"), "near": Color("171a1c"), "ink": Color("899295"), "tile": Color("171a1c"), "grid": Color("748083"), "light": Color("e3e8e8")}
}

# The Extra menu stays on neutral paper. Each late challenge has its own ink.
const EXTRA_PALETTES := {
	"pendulum": {"sky": Color("f6f2e9"), "tile": Color("ebe6d9"), "grid": Color("89816e"), "light": Color("805021"), "piece": Color("162f3c"), "signals": DAY_SIGNALS},
	"caldera": {"dark": true, "sky": Color("170f16"), "tile": Color("37242b"), "grid": Color("b9897a"), "light": Color("ffb68b"), "piece": Color("fff4de"), "signals": SIGNALS},
	"astrolabe": {"dark": true, "sky": Color("0d1928"), "tile": Color("20354a"), "grid": Color("89a7b7"), "light": Color("f3d5a1"), "piece": Color("fff4d9"), "signals": SIGNALS}
}

static func room_palette(level: Dictionary) -> Dictionary:
	return EXTRA_PALETTES.get(level.get("art", ""), WORLDS[level.chapter])

var animated := true:
	set(value):
		animated = value
		set_process(value or _phase < 1.0)
var clock := 0.0
var elapsed := 0.0
var chapter := ""
var _board
var _phase := 1.0
var _duration := 0.75
var _pulse := 0.0
var _signal_color: Color
var _orbit_lights: Array[Color] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func set_chapter(value: String) -> void:
	stop_feedback()
	if is_instance_valid(_board) and _board.item_rect_changed.is_connected(queue_redraw):
		_board.item_rect_changed.disconnect(queue_redraw)
	_board = null
	chapter = value
	queue_redraw()

func bind_board(board: Control) -> void:
	_board = board
	_board.item_rect_changed.connect(queue_redraw)
	queue_redraw()

func stop_feedback() -> void:
	if _phase >= 1.0: return
	_phase = 1.0
	_pulse = 0.0
	elapsed = 0.0
	set_process(animated)
	queue_redraw()

func _begin_feedback(seconds: float) -> void:
	# Short, bounded accents. Rapid inputs never accumulate emitters or tweens.
	_duration = seconds
	_phase = 0.0
	_pulse = 0.0
	elapsed = 0.0
	set_process(true)
	queue_redraw()

func on_seal() -> void:
	if is_instance_valid(_board) and _board.motion and chapter == "Afterimage":
		_begin_feedback(1.35)

func on_move(before: Array, mechanisms: int, gate_states: Array) -> void:
	if not is_instance_valid(_board) or not _board.motion: return
	var puzzle = _board.puzzle
	var changed: int = puzzle.mechanism_state() ^ mechanisms
	match chapter:
		"Resonance", "Prism":
			for id in puzzle.plates:
				var count := 2 if id == puzzle.LENS else 1
				if before.count(puzzle.plates[id]) < count and puzzle.plate_on(id):
					_begin_feedback(1.0)
					return
		"Flux":
			if changed & 1 or (puzzle.bridges.is_empty() and changed):
				_begin_feedback(0.95)
		"Penumbra":
			if puzzle.plate_on(puzzle.LENS) and before.count(puzzle.plates[puzzle.LENS]) < 2:
				_begin_feedback(1.05)
		"Nocturne":
			for i in puzzle.echoes.size():
				if before[i + 1] != null and puzzle.echo_position(i) == null:
					_begin_feedback(1.15)
					return
		"Orbit":
			var lights: Array[Color] = []
			var rising := false
			for id in ["A", "B"]:
				if puzzle.plate_on(id):
					lights.append(SIGNALS[id])
					if puzzle.plates[id] not in before: rising = true
			if rising:
				_orbit_lights = lights
				_begin_feedback(0.9)
		"Wonderland", "Extra":
			if chapter == "Wonderland" and changed:
				_begin_feedback(0.8)
				return
			for i in puzzle.gates.size():
				var gate: Dictionary = puzzle.gates[i]
				if not gate_states[i] and puzzle.gate_open(gate):
					_begin_feedback(0.9)
					return
		"Inferno", "Slipstream":
			for i in before.size():
				var step: Dictionary = puzzle.actor_step(i)
				if step.is_empty(): continue
				var lava_landing: bool = chapter == "Inferno" and step.path.back() in puzzle.lava
				var transport: bool = chapter == "Slipstream" and step.path.size() > 2
				if lava_landing or transport:
					_begin_feedback(0.7)
					return
		"Nexus":
			for cell in puzzle.projections:
				if not puzzle.projection_active(cell): continue
				for id in puzzle.projections[cell]:
					if before.count(puzzle.plates[id]) < (2 if id == puzzle.LENS else 1):
						_signal_color = DAY_SIGNALS[id]
						_begin_feedback(0.85)
						return

func _process(delta: float) -> void:
	if not animated and _phase >= 1.0: return
	elapsed += delta
	if elapsed < 1.0 / 24.0: return
	if animated: clock += elapsed
	if _phase < 1.0:
		if not is_instance_valid(_board) or not _board.motion or elapsed >= (1.0 - _phase) * _duration:
			stop_feedback()
			return
		_phase += elapsed / _duration
		_pulse = sin(_phase * PI)
	elapsed = 0.0
	queue_redraw()

func _tile_bounds() -> Rect2:
	var corner: Vector2 = _board.global_position - global_position
	var dims := Vector2(_board.puzzle.columns, _board.puzzle.rows)
	return Rect2(corner + _board.origin(), dims * _board.cell_size()).grow(5)

# Find room for a vignette outside the grid, between the HUD and the controls.
# Static ornaments and their motion share the same centre, even in landscape.
func _margin(anchor: Vector2, radius: float) -> Rect2:
	var preferred := size * anchor
	if not is_instance_valid(_board) or _board.size == Vector2.ZERO:
		return Rect2(preferred - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	var corner: Vector2 = _board.global_position - global_position
	var grid := _tile_bounds()
	var right: float = size.x if corner.x + _board.size.x > size.x * 0.85 else corner.x + _board.size.x
	var field := Rect2(0, corner.y, right, _board.size.y).grow(-3)
	if not field.has_area(): return Rect2()
	var strips: Array[Rect2] = [
		Rect2(field.position, Vector2(grid.position.x - field.position.x, field.size.y)),
		Rect2(Vector2(grid.end.x, field.position.y), Vector2(field.end.x - grid.end.x, field.size.y)),
		Rect2(field.position, Vector2(field.size.x, grid.position.y - field.position.y)),
		Rect2(Vector2(field.position.x, grid.end.y), Vector2(field.size.x, field.end.y - grid.end.y))
	]
	var best := Rect2()
	var cost := INF
	for strip in strips:
		if not strip.has_area(): continue
		strip = strip.intersection(field)
		var r := minf(radius, minf(strip.size.x, strip.size.y) * 0.5)
		if r < 4.0: continue
		var padding := Vector2.ONE * r
		var centre := preferred.clamp(strip.position + padding, strip.end - padding)
		var score := preferred.distance_to(centre) + 3.0 * (radius - r)
		if score < cost:
			best = Rect2(centre - padding, padding * 2.0)
			cost = score
	return best

func _draw() -> void:
	if WORLDS.has(chapter):
		var colors: Dictionary = WORLDS[chapter]
		if chapter == "Extra" and is_instance_valid(_board):
			colors = room_palette(_board.puzzle.level)
		draw_rect(Rect2(Vector2.ZERO, size), colors.sky)
		match chapter:
			"Afterimage": _forest(colors)
			"Resonance": _ocean(colors)
			"Flux": _desert(colors)
			"Penumbra": _eclipse(colors)
			"Prism": _glass(colors)
			"Nocturne": _nocturne(colors)
			"Wonderland": _wonderland(colors)
			"Inferno": _inferno(colors)
			"Slipstream": _slipstream(colors)
			"Orbit": _orbit(colors)
			"Nexus": _nexus(colors)
			"Extra": _extra(colors)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("fcfcfb"))
	# Sparse dots suggest the echo rings, leaving a clean centre for the title.
	var span := maxf(size.x, size.y)
	var spacing := maxf(18, span / 64)
	for row in range(ceili(size.y / spacing)):
		for col in range(ceili(size.x / spacing)):
			var point := Vector2((col + 0.5) * spacing, (row + 0.5) * spacing)
			var quiet := smoothstep(0.18, 0.48, point.distance_to(size * 0.5) / span)
			var wave := 0.5 + 0.5 * sin(point.distance_to(size * Vector2(0.16, 0.86)) * 0.023 - clock * 0.05)
			draw_circle(point, 0.8, Color(0.35, 0.42, 0.42, quiet * (0.025 + wave * 0.045)), true, -1, true)

func _extra(c: Dictionary) -> void:
	if _phase >= 1.0: return
	var space := _margin(Vector2(0.13, 0.26), minf(size.x, size.y) * 0.065)
	if not space.has_area(): return
	for i in 3:
		var angle := i * TAU / 3.0 + _phase
		draw_arc(space.get_center(), space.size.x * 0.46, angle, angle + PI * 0.5, 32, Color(c.light, 0.4 * _pulse), 1.2, true)

func _orbit(c: Dictionary) -> void:
	# Fixed stars at the margins leave the board's negative spaces unobstructed.
	for n in 46:
		var point := Vector2(fmod(0.031 + n * 0.38197, 1.0), fmod(0.12 + n * 0.73205, 1.0))
		if point.x > 0.22 and point.x < 0.78 and point.y < 0.86: continue
		var brightness := 0.27 + 0.13 * sin(clock * 0.16 + n)
		draw_circle(point * size, 0.9 if n % 7 else 1.6, Color(c.light,brightness), true, -1, true)
	var space := _margin(Vector2(0.87, 0.22), minf(size.x * 0.09, size.y * 0.11))
	if not space.has_area(): return
	var planet := space.get_center()
	var radius := space.size.x * 0.25
	draw_circle(planet, radius, c.far, true, -1, true)
	draw_arc(planet, radius, PI*1.04, TAU*0.94, 64, Color(c.light,0.48), 1.1, true)
	var orbit := PackedVector2Array()
	for i in 101:
		var t := TAU*i/100.0
		orbit.append(planet + Vector2(cos(t)*radius*1.8,sin(t)*radius*0.38).rotated(-0.3))
	draw_polyline(orbit,Color(c.ink,0.35),1.1,true)
	if _phase < 1.0:
		for i in _orbit_lights.size():
			var trail := PackedVector2Array()
			for j in 15:
				var a := PI * (i + _phase * 1.25 - 0.014 * (14 - j))
				trail.append(planet + Vector2(cos(a) * radius * 1.8, sin(a) * radius * 0.38).rotated(-0.3))
			var light := _orbit_lights[i]
			draw_polyline(trail, Color(light, 0.50 * _pulse), 1.2, true)
			draw_circle(trail[-1], clampf(radius * 0.13, 1.4, 3.2), Color(light, _pulse), true, -1, true)

func _nexus(c: Dictionary) -> void:
	for side in [0,1]:
		var space := _margin(Vector2(0.10 if side == 0 else 0.90, 0.22), minf(size.x * 0.045, size.y * 0.07))
		if not space.has_area(): continue
		var x := space.position.x if side == 0 else space.end.x
		var elbow := Vector2(x, space.position.y)
		var a := Vector2(x, space.end.y)
		var b := Vector2(space.end.x if side == 0 else space.position.x, elbow.y)
		draw_polyline(PackedVector2Array([a, elbow, b]), Color(c.light, 0.20), 1.2, true)
		if _phase < 1.0:
			var tip := a.lerp(elbow, _phase * 2.0) if _phase < 0.5 else elbow.lerp(b, _phase * 2.0 - 1.0)
			var energy := Color(_signal_color, _pulse * 0.65)
			draw_line(a, elbow if _phase >= 0.5 else tip, energy, 1.5, true)
			if _phase > 0.5: draw_line(elbow, tip, energy, 1.5, true)
			draw_circle(tip, 2.1, energy, true, -1, true)
	for n in 3:
		var y := size.y*(0.9 + n*0.035)
		var track := PackedVector2Array([Vector2(0,y),Vector2(size.x*0.23,y),Vector2(size.x*0.30,y+size.y*0.025),Vector2(size.x*0.70,y+size.y*0.025),Vector2(size.x*0.77,y),Vector2(size.x,y)])
		draw_polyline(track,Color(c.ink,0.12+n*0.05),1.1,true)

func _glass(c: Dictionary) -> void:
	# Faint mirrored panes at the edges keep the centre of the paper clear.
	for side in [0, 1]:
		var space := _margin(Vector2(0.07 if side == 0 else 0.93, 0.26), minf(size.x, size.y) * 0.055)
		if not space.has_area(): continue
		var centre := space.get_center()
		var r := space.size.x * 0.5
		for k in 2:
			var points := PackedVector2Array()
			for i in 9:
				var theta := i * TAU / 8 + _pulse * (1 if side == 0 else -1) * (k + 1) * PI / 12.0
				points.append(centre + Vector2.from_angle(theta) * r * (1.0 - k * 0.30))
			draw_polyline(points, Color(c.ink, 0.17 - k * 0.06 + _pulse * 0.26), 1.0, true)
	for i in 2:
		var y := size.y * (0.89 + i * 0.04)
		var pane := PackedVector2Array([Vector2(0,y), Vector2(size.x*0.22,y), Vector2(size.x*0.30,y+size.y*0.04), Vector2(size.x*0.70,y+size.y*0.04), Vector2(size.x*0.78,y), Vector2(size.x,y)])
		draw_polyline(pane, Color(c.ink, 0.18), 1.0, true)

func _slipstream(c: Dictionary) -> void:
	# Broken orbits and low flowing lines keep the playing area empty.
	for i in 2:
		var space := _margin(Vector2(0.12 if i == 0 else 0.88, 0.24), minf(size.x * 0.06, size.y * 0.07))
		if not space.has_area(): continue
		var centre := space.get_center()
		var r := space.size.x * 0.5
		if _phase < 1.0:
			var a := PI * (i + _phase * 1.6)
			draw_arc(centre, r, a - 0.85, a, 24, Color(c.light, 0.45 * _pulse), 2.0, true)
			draw_circle(centre + Vector2.from_angle(a) * r, 2.2, Color(c.light, _pulse), true, -1, true)
		for side in 2:
			draw_arc(centre, r, side * PI + 0.25, side * PI + 2.4, 48, Color(c.ink, 0.27), 1.2, true)
	for layer in 3:
		var line := PackedVector2Array()
		for n in 100:
			var x := n / 99.0
			line.append(Vector2(x * size.x, (0.89 + layer * 0.045 + sin(x * TAU * 1.3 + layer * 0.6) * 0.018) * size.y))
		draw_polyline(line, Color(c.ink, 0.16 + layer * 0.035), 1.4, true)

func _inferno(c: Dictionary) -> void:
	var space := _margin(Vector2(0.88, 0.23), minf(size.x * 0.08, size.y * 0.07))
	if space.has_area():
		var sun := space.get_center()
		var r := space.size.x * 0.38
		draw_arc(sun, r, 0.2, TAU - 0.4, 64, Color(c.light, 0.42 + 0.35 * _pulse), 1.4, true)
		draw_line(sun + Vector2(-r * 0.18, -r), sun + Vector2(r * 0.13, r), Color(c.ink, 0.36), 1.2, true)
		if _phase < 1.0:
			for i in 4:
				var ember := sun + Vector2((i - 1.5) * 0.23 + sin(_phase * PI + i) * 0.13, 0.82 - _phase * (1.6 + 0.15 * i)) * r
				draw_line(ember, ember + Vector2(1, r * 0.2), Color(c.light, _pulse * 0.72), 1.5, true)
	for layer in 2:
		var ridge := PackedVector2Array()
		for n in 31:
			var x := n / 30.0
			var y := 0.91 + layer * 0.085 - 0.045 * absf(sin(n * 2.3 + layer))
			ridge.append(Vector2(x, y) * size)
		_bank(ridge, c.far if layer == 0 else c.near, Color(c.ink, 0.30))
	for n in 9:
		var point := Vector2(fmod(0.08 + n * 0.371, 1.0), 0.72 + fmod(n * 0.071, 0.22)) * size
		draw_line(point, point + Vector2(2, -5), Color(c.light, 0.32), 1.2, true)

func _wheel(c: Dictionary) -> void:
	var space := _margin(Vector2(0.88, 0.23), minf(size.x * 0.09, size.y * 0.11))
	if not space.has_area(): return
	var centre := space.get_center() - Vector2(0, space.size.y * 0.10)
	var radius := space.size.x * 0.36
	var rotation := smoothstep(0.0, 1.0, _phase) * TAU / 8.0
	draw_arc(centre, radius, 0, TAU, 72, Color(c.ink, 0.30), 1.2, true)
	for i in 8:
		var tip := centre + Vector2.from_angle(i * TAU / 8 + rotation) * radius
		draw_line(centre, tip, Color(c.ink, 0.20), 1, true)
		draw_circle(tip, radius * 0.085, c.far.lerp(c.ink, _pulse * 0.65), true, -1, true)
		draw_arc(tip, radius * 0.085, 0, TAU, 20, Color(c.ink, 0.38), 1, true)
	for side in [-1, 1]:
		draw_line(centre, centre + Vector2(side * radius * 0.55, radius * 1.6), Color(c.ink, 0.25), 1.2, true)

func _wonderland(c: Dictionary) -> void:
	_wheel(c)
	for layer in 2:
		var ridge := PackedVector2Array()
		for n in 121:
			var x := n / 120.0
			var y := 0.91 + layer * 0.065 - 0.026 * cos(x * TAU * 3 + layer)
			ridge.append(Vector2(x, y) * size)
		_bank(ridge, c.far if layer == 0 else c.near, Color(c.ink, 0.24))

func _nocturne(c: Dictionary) -> void:
	var space := _margin(Vector2(0.13, 0.25), minf(size.y * 0.075, size.x * 0.09))
	if space.has_area():
		var centre := space.get_center()
		var radius := space.size.x * 0.42
		draw_arc(centre, radius, 0, TAU, 80, Color(c.ink, 0.20), 1, true)
		draw_circle(centre + Vector2(radius, 0), 2.0, Color(c.light, 0.68), true, -1, true)
		if _phase < 1.0:
			for i in 6:
				var star := centre + Vector2.from_angle(i * 2.4) * radius * (0.1 + _phase * (0.55 + (i % 3) * 0.21))
				var glow := Color(c.light, _pulse * (0.65 + 0.2 * sin(i)))
				var ray := Vector2(0, maxf(1.3, radius * 0.11) * _pulse)
				draw_line(star - ray, star + ray, glow, 1.2, true)
				ray = ray.orthogonal() * 0.72
				draw_line(star - ray, star + ray, glow, 1.2, true)
	for layer in 5:
		var line := PackedVector2Array()
		for n in 101:
			var x := n / 100.0
			var y := 0.87 + layer * 0.029 + 0.012 * sin(x * 9.0 + layer * 0.22)
			line.append(Vector2(x, y) * size)
		draw_polyline(line, Color(c.ink, 0.10 + layer * 0.018), 1, true)

# Fill the landscape down to the bottom edge, preserving the upper contour.
func _bank(line: PackedVector2Array, fill: Color, edge: Color) -> void:
	var polygon := line.duplicate()
	polygon.append(Vector2(size.x, size.y * 1.2))
	polygon.append(Vector2(0, size.y * 1.2))
	draw_colored_polygon(polygon, fill)
	draw_polyline(line, edge, 1.2, true)

func _forest(c: Dictionary) -> void:
	for layer in 2:
		var ridge := PackedVector2Array()
		for n in 65:
			var x := n / 64.0
			var y := 0.84 + layer * 0.105 - 0.045 * cos(x * TAU + layer)
			ridge.append(Vector2(x, y) * size)
		var fill: Color = c.far if layer == 0 else c.near
		_bank(ridge, fill, Color(c.ink, 0.20))
		for n in 27:
			var x := fmod(n * 0.0731 + layer * 0.027, 1.0)
			if x > 0.26 and x < 0.77: continue
			var y := 0.84 + layer * 0.105 - 0.045 * cos(x * TAU + layer)
			var h := size.y * (0.048 + 0.075 * absf(sin(n * 2.3 + layer)))
			var base := Vector2(x, y) * size
			var pine := PackedVector2Array()
			for pt in [Vector2(0,-1), Vector2(0.14,-0.54), Vector2(0.08,-0.59), Vector2(0.21,-0.25), Vector2(0.12,-0.32), Vector2(0.26,0.02), Vector2(-0.26,0.02), Vector2(-0.12,-0.32), Vector2(-0.21,-0.25), Vector2(-0.08,-0.59), Vector2(-0.14,-0.54)]:
				pine.append(base + pt * h)
			draw_colored_polygon(pine, fill)
			draw_line(base - Vector2(0,h), base + Vector2(-0.14,-0.54)*h, Color(c.ink, 0.23), 1, true)

	if _phase < 1.0:
		var space := _margin(Vector2(0.13, 0.61), minf(size.x * 0.09, size.y * 0.10))
		if not space.has_area(): return
		for i in 3:
			var t := clampf((_phase - 0.10 * i) / 0.80, 0.0, 1.0)
			var sway := sin(t * TAU + i * 2.2)
			var pos := space.get_center() + Vector2((i - 1) * 0.22 + sway * 0.14, t * 0.76 - 0.38) * space.size
			var length := clampf(space.size.x * 0.13, 3.0, 10.0)
			var axis := Vector2.from_angle(sway * 0.8 + 0.6) * length
			var side := axis.orthogonal() * 0.45
			var leaf := PackedVector2Array([pos - axis, pos - axis * 0.35 - side,
				pos + axis * 0.35 - side * 0.8, pos + axis, pos + axis * 0.35 + side,
				pos - axis * 0.35 + side * 0.8])
			var opacity := maxf(0.0, sin(PI * t))
			draw_colored_polygon(leaf, Color(c.light, 0.64 * opacity))
			draw_line(pos - axis, pos + axis, Color(c.sky, 0.7 * opacity), 0.9, true)

func _ocean(c: Dictionary) -> void:
	var space := _margin(Vector2(0.13, 0.29), minf(size.x * 0.11, size.y * 0.09))
	if space.has_area():
		var moon := space.get_center() - Vector2(0, space.size.y * 0.16)
		var r := space.size.x * 0.20
		draw_circle(moon, r, c.far, true, -1, true)
		draw_arc(moon, r, PI * 0.98, PI * 1.93, 48, Color(c.ink, 0.55), 1.4, true)
		if _phase < 1.0:
			for i in 3:
				var t := clampf((_phase - 0.13 * i) / 0.74, 0.0, 1.0)
				if t <= 0.0 or t >= 1.0: continue
				var ripple := PackedVector2Array()
				for j in 49:
					var offset := Vector2.from_angle(j * TAU / 48.0) * Vector2(1.0, 0.22)
					ripple.append(moon + Vector2(0, r * 1.65) + offset * r * (0.2 + 2.2 * t))
				draw_polyline(ripple, Color(c.light, 0.5 * sin(PI * t)), 1.3, true)
	for layer in 4:
		var crest := PackedVector2Array()
		for n in 121:
			var x := n / 120.0
			var y := 0.77 + layer * 0.057 + 0.033 * sin(x * 8.0 + layer * 0.84) + 0.009 * sin(x * 18.0 + layer)
			crest.append(Vector2(x, y) * size)
		_bank(crest, c.far.lerp(c.near, layer / 3.0), Color(c.ink, 0.32))
		for n in range(6 + layer * 3, 110, 29):
			draw_line(crest[n] + Vector2(0,5), crest[n+4] + Vector2(0,5), Color(c.ink, 0.32), 1, true)

func _desert(c: Dictionary) -> void:
	var space := _margin(Vector2(0.86, 0.24), minf(size.y * 0.058, size.x * 0.09))
	if space.has_area():
		var sun := space.get_center()
		var r := space.size.x * 0.5
		draw_circle(sun, r, c.far, true, -1, true)
		draw_arc(sun, r, PI, TAU, 64, Color(c.ink, 0.62), 1.4, true)
	var grid := _tile_bounds().grow(size.y * 0.045) if is_instance_valid(_board) else Rect2()
	for layer in 3:
		var ridge := PackedVector2Array()
		for n in 101:
			var x := n / 100.0
			# Leave the centre still. A low gust rolls over the two dune edges.
			var y := 0.78 + layer * 0.083 + 0.072 * sin(4.7*x - 1.08*layer) + 0.025 * sin(9.4*x - 2.16*layer)
			if _phase < 1.0 and not grid.has_point(Vector2(x, y) * size):
				var lift := _pulse * (1.0 - smoothstep(0.04, 0.27, minf(x, 1.0 - x)))
				y += 0.03 * lift * sin(17.0 * x - TAU * _phase + layer)
			ridge.append(Vector2(x, y) * size)
		_bank(ridge, c.far.lerp(c.near, layer / 2.0), Color(c.ink, 0.39))
	# Short wind grooves follow the slip face of the nearest dune.
	for n in 8:
		var p := Vector2(0.07+n*0.017, 0.91+n*0.005) * size
		draw_line(p, p + Vector2(size.x*0.021, -size.y*0.018), Color(c.ink, 0.20), 1, true)

func _eclipse(c: Dictionary) -> void:
	var space := _margin(Vector2(0.85, 0.24), minf(size.x * 0.10, size.y * 0.072))
	if space.has_area():
		var sun := space.get_center()
		var r := space.size.x * 0.36
		var shade := sun + Vector2(r * 0.24, -r * 0.08) * (1.0 - smoothstep(0.0, 0.88, _pulse))
		draw_arc(sun, r * 1.35, 0, TAU, 72, Color(c.ink, 0.12 + 0.38 * _pulse), 1, true)
		draw_circle(sun, r, Color(c.ink, 0.56), true, -1, true)
		draw_circle(shade, r * 0.98, c.sky.lerp(c.near, 0.40 * _pulse), true, -1, true)
		draw_arc(shade, r * 0.98, 0, TAU, 72, Color(c.ink, 0.22 + 0.27 * _pulse), 1, true)
	var stars := PackedVector2Array()
	for pos in [Vector2(0.035,0.62), Vector2(0.08,0.76), Vector2(0.16,0.71), Vector2(0.21,0.82), Vector2(0.27,0.78)]:
		stars.append(pos*size)
	draw_polyline(stars, Color(c.ink, 0.20), 1, true)
	for p in stars:
		draw_circle(p, 2.1, Color(c.ink, 0.67), true, -1, true)
	for n in 26:
		var p := Vector2(fmod(0.13+n*0.38197,1.0), fmod(0.08+n*0.2731,1.0))
		if p.x < 0.25 or p.x > 0.78:
			draw_circle(p * size, 1 + n % 2, Color(c.ink, 0.26), true, -1, true)
