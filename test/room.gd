extends Node3D
## 3D operational command centre (SuspiciousChestStudios).
## Close-up: the wall screen fills the frame for decisions.
## Wide: a short pull-back, so the screen stays readable from the back of a hall while the
## room shows the impact of each choice (status light bars).
## Simple shapes only. Lighting is one fixed ceiling light plus flat ambient: no
## shadows, glow, fog or colour changes. Status is carried by the light bars. The
## four side screens are set dressing (test/wall.gd), redrawn four times a second.

const Dashboard := preload("res://ui/dashboard.gd")
const Wall := preload("res://test/wall.gd")
const SCREEN := Vector3(0, 3.1, -7)
const WIDE := Vector3(0, 3.4, 0.6)  # Nov 20: pulled in a metre so the wall stays readable
const WIDE_LOOK := Vector3(0, 2.5, -7)
const CLOSE := Vector3(0, 3.1, -2.3)
const CALM := Color("3a8cff")
const WALL := Color("0d1320")
const DARK := Color("05070c")

var cam: Camera3D
var light: OmniLight3D
var dash_viewport: SubViewport
var dash: Control  # the show runner on the wall screen
var strip_mat: StandardMaterial3D
var laptop_mat: StandardMaterial3D
var screens_mat: Array[StandardMaterial3D] = []
var walls: Array[Control] = []
var _tick := 0.0
var colors := {}  # status name -> Color
var target := WIDE
var look := WIDE_LOOK
var t := 0.0
const READ := 8.0  # autoplay only: seconds in close-up before table talk; the operator presses T instead
const TALK := 90.0  # table-talk timer once the camera pulls back
var _read := 0.0
var _wait := -1.0  # seconds of table talk left; below 0 when no vote is open
var ring := Ring.new()


## The table-talk timer: a large ring filling the bottom-right corner of the wide shot.
## Everything is drawn relative to its width, so the offsets in _ready() set its size.
class Ring extends Control:
	var left := TALK

	func _draw() -> void:
		var k := size.x / 160.0  # drawn at 160 px wide originally; scaled up from that
		var c := Vector2(size.x / 2.0, 70.0 * k)
		var col: Color = Dashboard.RED if left <= 0.0 else Dashboard.AMBER if left < 30.0 else Dashboard.ACCENT
		draw_circle(c, 66.0 * k, Color(Dashboard.BG, 0.85))
		draw_arc(c, 58.0 * k, 0.0, TAU, 96, Dashboard.LINE, 8.0 * k, true)
		if left > 0.0:  # counts down anticlockwise from twelve o'clock
			draw_arc(c, 58.0 * k, -PI / 2.0, -PI / 2.0 + TAU * left / TALK, 96, col, 8.0 * k, true)
		_text("%d:%02d" % [floori(ceilf(left) / 60.0), int(ceilf(left)) % 60], c.y + 12.0 * k, roundi(34 * k), Dashboard.TEXT if left > 0.0 else col)
		_text("TABLE TALK", 160.0 * k, roundi(18 * k), Dashboard.DIM)

	func _text(s: String, y: float, px: int, col: Color) -> void:
		var w := Dashboard.BOLD.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(Dashboard.BOLD, Vector2((size.x - w) / 2.0, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _ready() -> void:
	var overlay := CanvasLayer.new()
	add_child(overlay)
	ring.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ring.offset_left = -420  # Nov 20: was 160 px wide; now fills the bottom-right corner
	ring.offset_top = -470
	ring.offset_right = -30
	ring.offset_bottom = -20
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.hide()
	overlay.add_child(ring)

	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	dash = Dashboard.new()
	dash.cue.connect(_on_cue)
	dash.status_changed.connect(_on_status)
	vp.add_child(dash)
	dash_viewport = vp

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7f95c8")
	env.ambient_light_energy = 0.45
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Room shell
	_box(self, Vector3(21, 0.2, 18), Vector3(0, -0.1, 1), Color("0b0f18"))
	_box(self, Vector3(21, 0.2, 18), Vector3(0, 6.1, 1), WALL)
	_box(self, Vector3(21, 6.4, 0.3), Vector3(0, 3, -7.4), WALL)
	_box(self, Vector3(0.3, 6.4, 18), Vector3(-10.4, 3, 1), WALL)
	_box(self, Vector3(0.3, 6.4, 18), Vector3(10.4, 3, 1), WALL)

	# Main wall screen: the live dashboard
	_box(self, Vector3(8.3, 4.8, 0.2), SCREEN + Vector3(0, 0, -0.15), DARK)
	var screen_mat := StandardMaterial3D.new()
	screen_mat.albedo_color = Color.BLACK
	screen_mat.emission_enabled = true
	screen_mat.emission_texture = vp.get_texture()
	screen_mat.emission_energy_multiplier = 1.0
	_quad(self, Vector2(8.0, 4.5), SCREEN, Vector3.ZERO, screen_mat)

	# Side screens: two each side of the main screen, turned in toward the floor
	screens_mat = []
	var modes := ["map", "feed", "bars", "clocks"]
	for n in 4:
		var side := -1.0 if n < 2 else 1.0
		var svp := SubViewport.new()
		svp.size = Vector2i(640, 360)
		svp.render_target_update_mode = SubViewport.UPDATE_DISABLED  # redrawn on a timer in _process
		add_child(svp)
		var w := Wall.new()
		w.mode = modes[n]
		w.size = svp.size
		svp.add_child(w)
		walls.append(w)
		var m := _glow_mat(Color.BLACK, 0.0)  # black: the texture is added to the emission colour
		m.emission_texture = svp.get_texture()
		screens_mat.append(m)
		var pos := Vector3(side * 6.15, 4.25 if n % 2 == 0 else 2.0, -6.75)
		_box(self, Vector3(3.6, 2.1, 0.15), pos + Vector3(0, 0, -0.12), DARK, Vector3(0, -side * 14, 0))
		_quad(self, Vector2(3.4, 1.9), pos, Vector3(0, -side * 14, 0), m)

	# Status light bars above and below the main screen (worst status colour)
	strip_mat = _glow_mat(CALM, 0.0)
	_quad(self, Vector2(8.0, 0.08), SCREEN + Vector3(0, 2.42, 0.02), Vector3.ZERO, strip_mat)
	_quad(self, Vector2(8.0, 0.08), SCREEN + Vector3(0, -2.42, 0.02), Vector3.ZERO, strip_mat)

	# Two rows of operator desks facing the wall, the back row on a riser
	laptop_mat = _glow_mat(Color("6fb8ff"), 0.0)
	var person_mat := _mat(Color("2a3448"))
	for row in 2:
		var z := -4.3 + row * 2.3
		var y := row * 0.3
		if row == 1:
			_box(self, Vector3(21, 0.3, 4), Vector3(0, 0.15, z + 1.1), Color("0d121c"))
		for seat in 5:
			var x := (seat - 2) * 2.5
			_box(self, Vector3(2.2, 0.08, 0.9), Vector3(x, y + 0.75, z), Color("141c2c"))
			_box(self, Vector3(2.2, 0.75, 0.06), Vector3(x, y + 0.37, z - 0.42), Color("0a0e17"))
			_quad(self, Vector2(2.2, 0.04), Vector3(x, y + 0.7, z + 0.46), Vector3.ZERO, strip_mat)
			for mon in [-0.5, 0.5]:  # two monitors per desk, screens toward the operator
				_box(self, Vector3(0.9, 0.55, 0.05), Vector3(x + mon, y + 1.12, z - 0.2), DARK)
				_quad(self, Vector2(0.84, 0.49), Vector3(x + mon, y + 1.12, z - 0.17), Vector3.ZERO, laptop_mat)
			_person(Vector3(x, y, z + 0.75), 1.1, person_mat)
	# Two supervisors standing by the side screens
	_person(Vector3(-7.6, 0, -4.6), 1.7, person_mat)
	_person(Vector3(7.9, 0, -5.0), 1.7, person_mat)

	light = OmniLight3D.new()
	light.position = Vector3(0, 4.2, 0.5)
	light.light_color = Color("cfdcf2")
	light.light_energy = 0.0  # the room starts dark for the opening call
	light.omni_range = 18.0
	add_child(light)

	cam = Camera3D.new()
	cam.fov = 55
	cam.position = WIDE
	add_child(cam)


func _process(delta: float) -> void:
	t += delta
	if _wait >= 0.0 and not dash.paused:  # a vote is open
		if _read > 0.0:
			_read -= delta
			if _read <= 0.0:
				target = WIDE
				ring.show()
		else:
			_wait = maxf(0.0, _wait - delta)  # stops at 0:00 and turns red; the operator closes the vote
			ring.left = _wait
			ring.queue_redraw()
	_tick -= delta
	if _tick <= 0.0:  # side screens: four redraws a second is plenty for set dressing
		_tick = 0.25
		for w in walls:
			w.t = t
			w.queue_redraw()
			(w.get_parent() as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	# Ease toward the current shot; the wide shot drifts slowly side to side.
	var goal := target
	if target == WIDE:
		goal.x = sin(t * 0.25) * 0.4
	var aim := SCREEN if target == CLOSE else WIDE_LOOK
	goal += (aim - goal).normalized() * dash.zoom  # the operator's on-the-fly zoom (console slider)
	var k := 1.0 - exp(-delta * (0.7 if target == WIDE else 1.6))  # the pull-back is slower than the push-in
	cam.position = cam.position.lerp(goal, k)
	look = look.lerp(aim, k)
	cam.look_at(look)


func _unhandled_input(event: InputEvent) -> void:
	dash_viewport.push_input(event)  # operator keys reach the dashboard on the wall screen


func _on_cue(cue_name: String) -> void:
	match cue_name:
		"screens_on":
			var tw := create_tween().set_parallel()
			tw.tween_property(light, "light_energy", 1.0, 1.5)
			tw.tween_property(strip_mat, "emission_energy_multiplier", 1.2, 1.5)
			tw.tween_property(laptop_mat, "emission_energy_multiplier", 0.3, 1.5)
			for m in screens_mat:
				tw.tween_property(m, "emission_energy_multiplier", 0.9, 1.5)
			target = CLOSE
		"alert":
			_set_strip(Dashboard.RED)
		"close":  # push in: the screen fills the frame so the room can read it
			target = CLOSE
			_set_strip(_worst())
			_wait = -1.0
			ring.hide()
		"wait":  # a vote opened: read time in close-up, then pull back with the table-talk timer
			_read = READ if dash.auto else INF  # held close until the operator presses T
			_wait = TALK
		"talk":
			if _wait >= 0.0 and _read > 0.0:
				_read = 0.001
		"wide":  # pull back: the room shows what the choice did
			target = WIDE
			_set_strip(_worst())
			_wait = -1.0
			ring.hide()


func _on_status(status_name: String, color: Color) -> void:
	colors[status_name] = color  # shown only as the light bars (worst status)


func _worst() -> Color:
	for c in [Dashboard.RED, Dashboard.AMBER, Dashboard.GREEN]:
		if c in colors.values():
			return c
	return CALM


func _set_strip(color: Color) -> void:
	create_tween().tween_property(strip_mat, "emission", color, 1.0)


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0  # matte: no highlights to manage
	return m


func _glow_mat(color: Color, energy: float) -> StandardMaterial3D:
	var m := _mat(Color.BLACK)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _mesh(parent: Node, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _person(pos: Vector3, height: float, mat: Material) -> void:  # seated (1.1) or standing (1.7)
	var body := CapsuleMesh.new()
	body.radius = 0.22
	body.height = height
	_mesh(self, body, pos + Vector3(0, height / 2 + 0.3, 0), mat)
	var head := SphereMesh.new()
	head.radius = 0.17
	head.height = 0.34
	_mesh(self, head, pos + Vector3(0, height + 0.48, 0), mat)


func _box(parent: Node, size: Vector3, pos: Vector3, color: Color, rot_degrees := Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh(parent, mesh, pos, _mat(color)).rotation_degrees = rot_degrees


func _quad(parent: Node, size: Vector2, pos: Vector3, rot_degrees: Vector3, mat: Material) -> void:
	var mesh := QuadMesh.new()
	mesh.size = size
	_mesh(parent, mesh, pos, mat).rotation_degrees = rot_degrees
