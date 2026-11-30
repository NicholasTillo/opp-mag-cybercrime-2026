extends Node3D
## Result vignette (SuspiciousChestStudios): a small looping 3D pictogram of what
## the room chose to prioritise, built from boxes, capsules and spheres.
## To add one: write a func named _<id>() that builds its props and queues its
## moves with the helpers at the bottom, then name the id in story.json.
## Lighting is one fixed sun plus flat ambient. Nothing else.
##
## Colour code: BLUE = Canadian police, GREY = other agencies and partners,
## AMBER = the contractor or something flagged, DARK = unknown people,
## RED = the attackers or something compromised, GREEN = secured or authorized.

const SPEED := 0.6  # pace of every vignette: lower is slower
const BG := Color("0f1726")
const GROUND := Color("111b2e")
const GRID := Color("22324f")
const FLOOR := Color("1b2a44")
const STEEL := Color("46597a")
const PAPER := Color("e8e4d8")
const GREY := Color("9aa7bd")
const DARK := Color("3a4a6b")
const BLUE := Color("4c7fd0")
const SERGE := Color("b3262e")
const RED := Color("ff3b4e")
const AMBER := Color("ffb020")
const GREEN := Color("2fd67b")

var id := ""
var stage: Node3D
var tw: Tween


## A square view of one vignette, ready to drop into any Control layout.
static func view(vignette_id: String, px := 420) -> SubViewportContainer:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.custom_minimum_size = Vector2(px, px)
	var vp := SubViewport.new()
	vp.own_world_3d = true  # keeps the vignette out of the conference room's world
	vp.msaa_3d = Viewport.MSAA_2X
	box.add_child(vp)
	var v := new()
	v.id = vignette_id
	vp.add_child(v)
	return box


func _ready() -> void:
	assert(has_method("_" + id), "No vignette named '%s'" % id)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BG
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.55
	var cam := Camera3D.new()
	cam.environment = env
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 7.0
	add_child(cam)
	cam.look_at_from_position(Vector3(8, 7, 8), Vector3(0, 0.7, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -20, 0)
	add_child(sun)
	_backdrop()
	_play()


## A drafting-table backdrop, built once: a ruled grid, a lit round stage with a
## bright rim, and one slow pulse ring spreading out from under the action.
func _backdrop() -> void:
	stage = self  # the prop helpers add to `stage`; the backdrop outlives each loop
	_box(Vector3(40, 0.1, 40), Vector3(0, -0.06, 0), GROUND, false)
	for n in range(-14, 15):
		_box(Vector3(0.03, 0.01, 40), Vector3(n, 0, 0), GRID, false)
		_box(Vector3(40, 0.01, 0.03), Vector3(0, 0, n), GRID, false)
	var disc := CylinderMesh.new()
	disc.top_radius = 3.3
	disc.bottom_radius = 3.3
	disc.height = 0.02
	_mesh(disc, Vector3(0, 0, 0), FLOOR)
	var rim := TorusMesh.new()
	rim.inner_radius = 3.26
	rim.outer_radius = 3.34
	_mesh(rim, Vector3(0, 0.012, 0), BLUE, false).scale.y = 0.05
	var ring := _mesh(rim, Vector3(0, 0.014, 0), BLUE, false)
	ring.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var pulse := create_tween().set_loops()
	pulse.tween_property(ring, "scale", Vector3(1.9, 0.05, 1.9), 4.0).from(Vector3(1.0, 0.05, 1.0))
	pulse.parallel().tween_property(ring.material_override, "albedo_color:a", 0.0, 4.0).from(0.9)
	stage = null


func _play() -> void:  # build, animate, hold, then rebuild from scratch: a clean loop
	if stage:
		stage.free()
	stage = Node3D.new()
	add_child(stage)
	tw = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_speed_scale(SPEED)
	tw.tween_interval(0.6)
	call("_" + id)
	tw.tween_interval(2.4)  # hold on the result before the loop restarts
	tw.finished.connect(_play)


# --- Poll 1: immediate priority ---------------------------------------------

func _patients() -> void:  # staff reach the bedside and the monitor comes back
	_box(Vector3(2.4, 0.5, 1.2), Vector3(0.3, 0.45, -0.5), PAPER)  # bed
	_box(Vector3(0.15, 1.1, 1.2), Vector3(1.55, 0.75, -0.5), STEEL)  # headboard
	var patient := CapsuleMesh.new()
	patient.radius = 0.24
	patient.height = 1.4
	_mesh(patient, Vector3(0.4, 0.92, -0.5), BLUE).rotation_degrees.z = 90
	var screen := _monitor(Vector3(2.4, 0, 0.9), RED)
	var nurse := _person(Vector3(-2.6, 0, 1.8))
	_go(nurse, Vector3(0.1, 0, 0.8), 1.8)
	_wait(0.3)
	_tint(screen, GREEN)


func _evidence() -> void:  # a drive leaves the server, is boxed, sealed and tagged
	_rack(Vector3(-1.8, 0, -0.6))
	_box(Vector3(1.2, 0.7, 1.2), Vector3(1.6, 0.35, 0.8), PAPER)  # evidence box
	var drive := _box(Vector3(0.6, 0.14, 0.5), Vector3(-1.8, 1.35, -0.35), BLUE)
	var lid := _box(Vector3(1.3, 0.12, 1.3), Vector3(1.6, 2.2, 0.8), PAPER)
	lid.visible = false
	var tag := _small(_box(Vector3(0.6, 0.04, 0.4), Vector3(1.6, 0.84, 0.8), AMBER, false))
	var officer := _person(Vector3(-0.8, 0, 1.2), BLUE)
	_go(drive, Vector3(-1.8, 1.35, 1.0), 0.6)
	_go(drive, Vector3(1.6, 1.5, 0.8), 1.4)
	_go(officer, Vector3(0.5, 0, 1.2), 1.4, true)
	_go(drive, Vector3(1.6, 0.4, 0.8), 0.4)
	tw.tween_callback(lid.show)
	_go(lid, Vector3(1.6, 0.76, 0.8), 0.4)
	_pop(tag)


func _contain() -> void:  # two machines are infected; barriers cut them off from the core
	_box(Vector3(1.0, 1.4, 1.0), Vector3(0, 0.7, 0), STEEL)  # core server
	_box(Vector3(0.7, 0.05, 0.7), Vector3(0, 1.43, 0), BLUE, false)
	var tops: Array[MeshInstance3D] = []
	var links: Array[MeshInstance3D] = []
	for dir: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]:
		_box(Vector3(0.8, 0.6, 0.8), dir * 2.5 + Vector3(0, 0.3, 0), STEEL)  # workstation
		tops.append(_box(Vector3(0.6, 0.05, 0.6), dir * 2.5 + Vector3(0, 0.63, 0), BLUE, false))
		links.append(_link(dir * 0.5, dir * 2.1))
	var walls: Array[MeshInstance3D] = [
		_box(Vector3(0.16, 1.0, 1.1), Vector3(1.0, 0.5, 0), AMBER),
		_box(Vector3(1.1, 1.0, 0.16), Vector3(0, 0.5, 1.0), AMBER),
	]
	for w in walls:
		w.scale.y = 0.01
	for i in 2:  # the infection reaches a machine, then starts down its link to the core
		_tint(tops[i], RED)
		_tint(links[i], RED)
	_wait(0.2)
	_pop(walls[0])
	_pop(walls[1], true)


func _coordinate() -> void:  # three services (OPP, RCMP, MAG) come to one table, one file
	_table()
	var file := _small(_doc(Vector3(0, 0.91, 0)))
	var seats := [Vector3(-1.9, 0, 0), Vector3(0.95, 0, 1.65), Vector3(0.95, 0, -1.65)]
	var coats := [BLUE, SERGE, PAPER]
	for i in 3:
		_go(_person(seats[i] * 1.65, coats[i]), seats[i], 1.7, i > 0)
	_pop(file)


# --- Poll 2: where to concentrate -------------------------------------------

func _entry() -> void:  # the intrusion is replayed through the gap in the wall; the gate is logged
	_box(Vector3(0.2, 1.2, 2.5), Vector3(0, 0.6, -1.85), STEEL)
	_box(Vector3(0.2, 1.2, 2.5), Vector3(0, 0.6, 1.85), STEEL)
	_rack(Vector3(-2.0, 0, 0))
	var gate := _plate(Vector3(0, 0, 0), Vector2(0.7, 1.2), DARK)
	var trail := _box(Vector3(0.3, 0.3, 0.3), Vector3(3.2, 0.2, 0), RED, false)
	var officer := _person(Vector3(2.4, 0, 2.6), BLUE)
	var record := _small(_doc(Vector3(1.6, 0.05, 0.9)))
	_go(trail, Vector3(-1.3, 0.2, 0), 1.4)
	_tint(gate, AMBER)
	_go(officer, Vector3(1.0, 0, 1.6), 1.0)
	_pop(record)


func _records() -> void:  # file by file, the stolen records are counted; the number keeps growing
	var files: Array[MeshInstance3D] = []
	for i in 9:
		files.append(_box(Vector3(0.9, 0.12, 1.1), Vector3((i % 3 - 1) * 1.5, 0.06, (floori(i / 3.0) - 1) * 1.6), PAPER))
	for i: int in [4, 1, 5, 7, 0, 8]:
		_tint(files[i], RED, 0.3)


func _servers() -> void:  # one server leads to the next; two sit across the border
	_border()
	var racks := [_rack(Vector3(-1.9, 0, 0.6)), _rack(Vector3(1.6, 0, -1.6)), _rack(Vector3(2.2, 0, 1.6))]
	var links := [_link(Vector3(-1.3, 0, 0.4), Vector3(1.0, 0, -1.4)), _link(Vector3(1.7, 0, -1.0), Vector3(2.2, 0, 1.0))]
	_tint(racks[0], RED)
	for i in 2:
		_tint(links[i], RED)
		_tint(racks[i + 1], RED)


func _account() -> void:  # staff accounts are checked one by one; one belongs to someone who has left
	var staff: Array[Node3D] = []
	for i in 4:
		staff.append(_person(Vector3(-2.1 + i * 1.4, 0, 0)))
	var scan := _plate(Vector3(-2.1, 0, 0), Vector2(1.0, 1.0), BLUE)
	for i in 3:
		_go(scan, Vector3(-2.1 + i * 1.4, 0.03, 0), 0.5)
	_tint(scan, AMBER, 0.2)
	_tint(staff[2], AMBER, 0.3, true)
	_go(staff[2], Vector3(0.7, 0, -3.4), 1.4)


# --- Poll 3: obtaining digital evidence -------------------------------------

func _warrant() -> void:  # the officer goes to the judge; the authorization is sealed
	_box(Vector3(2.4, 1.1, 0.8), Vector3(0, 0.55, -1.4), STEEL)  # bench
	_person(Vector3(0, 0.6, -2.2))  # judge
	var officer := _person(Vector3(0.6, 0, 2.8), BLUE)
	var order := _small(_doc(Vector3(0, 1.13, -1.4)))
	var seal := _small(_box(Vector3(0.25, 0.06, 0.25), Vector3(0.1, 1.19, -1.3), GREEN, false))
	_go(officer, Vector3(0, 0, -0.3), 1.6)
	_pop(order)
	_wait(0.3)
	_pop(seal)


func _preserve() -> void:  # the provider's records are frozen where they are, and tagged
	_rack(Vector3(0, 0, 0))
	_person(Vector3(-1.9, 0, 1.7), BLUE)
	var hold := _glass(Vector3(1.6, 2.8, 1.6), Vector3(0, 5.2, 0), AMBER)
	var tag := _small(_box(Vector3(0.7, 0.04, 0.45), Vector3(0.9, 0.04, 1.5), AMBER, false))
	_go(hold, Vector3(0, 1.4, 0), 1.0)
	_pop(tag)


func _domestic() -> void:  # the Canadian side is worked through; across the border stays dark
	_border()
	_box(Vector3(1.4, 1.2, 1.4), Vector3(-2.0, 0.6, -1.0), PAPER)  # hospital
	var provider := _rack(Vector3(-1.7, 0, 1.6))
	var link := _link(Vector3(-2.0, 0, -0.2), Vector3(-1.8, 0, 1.0))
	_box(Vector3(1.0, 2.4, 1.0), Vector3(1.9, 1.2, -1.2), DARK)
	_box(Vector3(1.0, 2.4, 1.0), Vector3(2.3, 1.2, 1.4), DARK)
	var officer := _person(Vector3(-0.9, 0, -1.0), BLUE)
	_go(officer, Vector3(-0.7, 0, 1.6), 1.4)
	_tint(link, GREEN)
	_tint(provider, GREEN)


func _partners() -> void:  # two services meet at the border; the request crosses slowly
	_border(0.0)
	var ours := _person(Vector3(-2.7, 0, 0.6), BLUE)
	var theirs := _person(Vector3(2.7, 0, -0.6), GREY)
	var request := _doc(Vector3(-2.2, 0.05, 1.3))
	_go(ours, Vector3(-0.8, 0, 0.6), 1.2)
	_go(request, Vector3(-0.5, 0.05, 1.3), 1.2, true)
	_go(theirs, Vector3(0.8, 0, -0.6), 2.2, true)
	_go(request, Vector3(1.4, 0.05, 0.4), 2.2)


# --- Poll 4: the cryptocurrency trail ---------------------------------------

func _trace() -> void:  # wallet by wallet, the trail is followed, including where it branches
	_person(Vector3(-2.6, 0, 2.6), BLUE)
	var spots := [Vector3(-2.4, 0, 0.9), Vector3(-1.2, 0, 0.2), Vector3(0, 0, 0.7), Vector3(1.2, 0, 0), Vector3(2.4, 0, 0.6)]
	var branch := [Vector3(0, 0, 0.7), Vector3(0.5, 0, -1.1), Vector3(1.6, 0, -1.9)]
	var wallets: Array[MeshInstance3D] = []
	for trail: Array in [spots, branch]:
		for i in trail.size():
			if i > 0:
				_link(trail[i - 1], trail[i], STEEL)
			if i > 0 or trail == spots:
				wallets.append(_box(Vector3(0.55, 0.55, 0.55), trail[i] + Vector3(0, 0.28, 0), STEEL))
	for w in wallets:
		_tint(w, AMBER, 0.25)


func _exchange() -> void:  # the trail ends at an exchange, which holds a record of the customer
	_box(Vector3(1.7, 1.8, 1.7), Vector3(1.7, 0.9, -0.7), PAPER)  # the exchange
	var roof := _box(Vector3(1.9, 0.12, 1.9), Vector3(1.7, 1.86, -0.7), STEEL)
	var wallets: Array[MeshInstance3D] = []
	for i in 3:
		wallets.append(_box(Vector3(0.55, 0.55, 0.55), Vector3(-2.6 + i * 1.2, 0.28, 1.4 - i * 0.6), STEEL))
	var record := _small(_doc(Vector3(1.9, 0.05, 1.0)))
	for w in wallets:
		_tint(w, AMBER, 0.3)
	_tint(roof, GREEN)
	_pop(record)


func _seize() -> void:  # the assets are put under restraint and locked
	for i in 3:
		var coins := CylinderMesh.new()
		coins.top_radius = 0.38
		coins.bottom_radius = 0.38
		coins.height = [0.5, 0.9, 0.3][i]
		_mesh(coins, Vector3([-0.5, 0.15, 0.6][i], coins.height / 2, [0.2, -0.4, 0.5][i]), AMBER)
	var officer := _person(Vector3(-2.8, 0, 2.2), BLUE)
	var restraint := _glass(Vector3(2.2, 1.4, 2.0), Vector3(0.1, 5.0, 0.1), BLUE)
	var lock := _small(_box(Vector3(0.35, 0.2, 0.35), Vector3(0.1, 1.5, 0.1), GREEN, false))
	_go(officer, Vector3(-1.7, 0, 1.3), 1.0)
	_go(restraint, Vector3(0.1, 0.7, 0.1), 0.9)
	_pop(lock)


func _who() -> void:  # one person at the keyboard turns out to be several
	_box(Vector3(1.4, 0.7, 0.8), Vector3(0, 0.35, 0.9), STEEL)  # desk
	_box(Vector3(0.6, 0.06, 0.45), Vector3(0, 0.73, 0.9), RED, false)  # laptop
	_person(Vector3(0, 0, 0), DARK)
	var others := [_small(_person(Vector3(-1.6, 0, -1.3), DARK)), _small(_person(Vector3(1.6, 0, -1.3), DARK))]
	var links := [_link(Vector3(-0.3, 0, -0.2), Vector3(-1.4, 0, -1.0), FLOOR), _link(Vector3(0.3, 0, -0.2), Vector3(1.4, 0, -1.0), FLOOR)]
	_wait(0.6)
	for i in 2:
		_tint(links[i], RED)
		_pop(others[i])


# --- Poll 5: approaching the insider ----------------------------------------

func _search() -> void:  # officers go to the door; a device comes out, is boxed and tagged
	_box(Vector3(1.8, 1.3, 1.8), Vector3(0.2, 0.65, -1.3), PAPER)  # the premises
	var roof := PrismMesh.new()
	roof.size = Vector3(2.0, 0.8, 2.0)
	_mesh(roof, Vector3(0.2, 1.7, -1.3), STEEL)
	_box(Vector3(0.5, 0.9, 0.06), Vector3(0.2, 0.45, -0.38), DARK)  # door
	_box(Vector3(1.0, 0.6, 1.0), Vector3(2.2, 0.3, 1.2), PAPER)  # evidence box
	var device := _box(Vector3(0.6, 0.08, 0.45), Vector3(0.2, 0.4, -0.6), GREY)
	var tag := _small(_box(Vector3(0.5, 0.04, 0.3), Vector3(2.2, 0.72, 1.2), AMBER, false))
	var a := _person(Vector3(-2.8, 0, 2.4), BLUE)
	var b := _person(Vector3(-2.0, 0, 3.0), BLUE)
	_go(a, Vector3(-0.5, 0, 0.3), 1.4)
	_go(b, Vector3(0.9, 0, 0.5), 1.4, true)
	_go(device, Vector3(0.2, 0.9, 0.4), 0.6)
	_go(device, Vector3(2.2, 0.66, 1.2), 0.9)
	_pop(tag)


func _messages() -> void:  # the contractor's messages lead to a second person
	_person(Vector3(-2.5, 0, 2.5), BLUE)
	_person(Vector3(-1.7, 0, 0.5), AMBER)
	var other := _person(Vector3(1.9, 0, -1.1), DARK)
	var line := _link(Vector3(-1.3, 0, 0.35), Vector3(1.5, 0, -0.95), FLOOR)
	_wait(0.5)
	_tint(line, RED, 0.8)
	_tint(other, RED)


func _interview() -> void:  # he is asked directly; he denies it and points somewhere else
	_box(Vector3(1.6, 0.7, 0.9), Vector3(0, 0.35, 0), STEEL)  # table
	var officer := _person(Vector3(-3.0, 0, 1.6), BLUE)
	var contractor := _person(Vector3(1.3, 0, 0), AMBER)
	var other := _small(_person(Vector3(2.3, 0, -2.0), DARK))
	var line := _link(Vector3(1.5, 0, -0.3), Vector3(2.2, 0, -1.7), FLOOR)
	_go(officer, Vector3(-1.3, 0, 0), 1.4)
	_wait(0.3)
	for i in 4:  # shaking his head
		_go(contractor, Vector3(1.3, 0, 0.18 if i % 2 == 0 else -0.18), 0.18)
	_go(contractor, Vector3(1.3, 0, 0), 0.18)
	_tint(line, AMBER)
	_pop(other)


func _broker() -> void:  # from the contractor, through a go-between, to the group
	_person(Vector3(-2.4, 0, 1.2), AMBER)
	var broker := _person(Vector3(0, 0, 0.2), DARK)
	var group := [_person(Vector3(2.0, 0, -1.4), DARK), _person(Vector3(2.7, 0, -0.5), DARK), _person(Vector3(1.7, 0, -0.4), DARK)]
	var first := _link(Vector3(-2.0, 0, 1.0), Vector3(-0.4, 0, 0.3), FLOOR)
	var second := _link(Vector3(0.4, 0, 0), Vector3(1.6, 0, -0.6), FLOOR)
	_wait(0.4)
	_tint(first, RED)
	_tint(broker, AMBER)
	_tint(second, RED)
	for i in 3:
		_tint(group[i], RED, 0.35, i > 0)


# --- Poll 6: international investigation ------------------------------------

func _intel() -> void:  # three services share what they know; the group comes into view
	var places := [Vector3(0, 0, 1.9), Vector3(-2.1, 0, -1.1), Vector3(2.1, 0, -1.1)]
	for i in 3:
		_plate(places[i], Vector2(1.7, 1.7), STEEL)
		_person(places[i], BLUE if i == 0 else GREY)
	var links := [_link(places[0] * 0.6, places[1] * 0.7, FLOOR), _link(places[0] * 0.6, places[2] * 0.7, FLOOR), _link(places[1] * 0.6, places[2] * 0.6, FLOOR)]
	var group := _small(_person(Vector3(0, 0, -0.4), RED))
	for l: MeshInstance3D in links:
		_tint(l, BLUE)
	_pop(group)


func _mlat() -> void:  # the request goes through the central authority, is sealed, then crosses
	_plate(Vector3(-2.2, 0, 0.9), Vector2(1.8, 1.8), STEEL)
	_plate(Vector3(2.2, 0, -0.9), Vector2(1.8, 1.8), STEEL)
	_person(Vector3(-2.4, 0, 0.5), BLUE)
	_person(Vector3(2.4, 0, -1.2), GREY)
	_box(Vector3(1.0, 0.9, 1.0), Vector3(0, 0.45, 0), PAPER)  # central authority
	var request := _doc(Vector3(-1.9, 0.1, 1.3))
	var seal := _small(_box(Vector3(0.25, 0.06, 0.25), Vector3(0.1, 1.0, 0.1), GREEN, false))
	_go(request, Vector3(0, 0.94, 0), 1.5)
	_wait(0.7)
	_pop(seal)
	_wait(0.5)
	_go(request, Vector3(1.9, 0.1, -0.5), 1.5)
	_go(seal, Vector3(2.0, 0.16, -0.4), 1.5, true)


func _home() -> void:  # the Canadian suspect is reached; the ones abroad drift out of reach
	_border(0.8)
	_person(Vector3(-1.4, 0, -0.4), AMBER)
	var officer := _person(Vector3(-3.0, 0, 2.4), BLUE)
	var far := [_person(Vector3(2.0, 0, -1.4), DARK), _person(Vector3(2.2, 0, 1.2), DARK)]
	_go(officer, Vector3(-1.9, 0, 0.5), 1.4)
	_go(far[0], Vector3(3.6, 0, -3.0), 1.8)
	_go(far[1], Vector3(4.2, 0, 1.6), 1.8, true)


func _parallel() -> void:  # two teams advance side by side, passing information across
	var lanes := [-1.2, 1.2]
	for i in 2:
		_plate(Vector3(lanes[i], 0, 0), Vector2(1.3, 5.6), STEEL)
		for j in 2:
			_go(_person(Vector3(lanes[i], 0, 2.4 - j * 0.9), BLUE if i == 0 else GREY), Vector3(lanes[i], 0, -1.0 - j * 0.9), 2.0 + i * 0.8, i + j > 0)
	var cross := _link(Vector3(-0.6, 0.03, 0.4), Vector3(0.6, 0.03, 0.4), FLOOR)
	_tint(cross, GREEN, 0.3)
	_tint(cross, FLOOR, 0.3)
	_tint(cross, GREEN, 0.3)


# --- Poll 7: the confession video -------------------------------------------

func _forensic() -> void:  # the video is scanned frame by frame; anomalies are marked
	_box(Vector3(2.6, 0.7, 1.0), Vector3(0, 0.35, 0), STEEL)  # bench
	_video(Vector3(0, 0.7, 0))
	_person(Vector3(-2.2, 0, 1.2), BLUE)
	var scan := _box(Vector3(0.06, 1.1, 0.1), Vector3(-0.8, 1.45, 0.14), BLUE, false)
	var marks := [_small(_box(Vector3(0.2, 0.2, 0.06), Vector3(-0.3, 1.7, 0.2), AMBER, false)), _small(_box(Vector3(0.2, 0.2, 0.06), Vector3(0.35, 1.2, 0.2), AMBER, false))]
	_go(scan, Vector3(0.8, 1.45, 0.14), 1.6)
	_pop(marks[0])
	_pop(marks[1])


func _shelve() -> void:  # the video is set aside under cover; the team carries on elsewhere
	_video(Vector3(-1.8, 0, -0.8))
	_rack(Vector3(2.2, 0, -1.2))
	var cover := _glass(Vector3(2.1, 2.3, 0.9), Vector3(-1.8, 5.0, -0.8), GREY)
	var a := _person(Vector3(-2.2, 0, 1.4), BLUE)
	var b := _person(Vector3(-1.3, 0, 1.9), BLUE)
	_go(cover, Vector3(-1.8, 1.15, -0.8), 0.9)
	_go(a, Vector3(1.4, 0, 0.3), 1.8)
	_go(b, Vector3(2.4, 0, 0.6), 1.8, true)


func _source() -> void:  # the video is traced back through an account to whoever posted it
	_video(Vector3(-2.2, 0, 0.9))
	var account := _box(Vector3(0.7, 0.4, 0.7), Vector3(0.1, 0.2, 0), STEEL)
	var poster := _person(Vector3(2.3, 0, -1.0), DARK)
	var first := _link(Vector3(-1.3, 0, 0.6), Vector3(-0.4, 0, 0.2), FLOOR)
	var second := _link(Vector3(0.6, 0, -0.2), Vector3(1.9, 0, -0.8), FLOOR)
	_wait(0.4)
	_tint(first, RED)
	_tint(account, RED)
	_tint(second, RED)
	_tint(poster, RED)


func _verify() -> void:  # each claim in the video is checked against the timeline; two do not hold
	_video(Vector3(-2.3, 0, -1.6))
	var claims: Array[MeshInstance3D] = []
	for i in 4:
		claims.append(_plate(Vector3(-1.8 + i * 1.2, 0, 0.4), Vector2(0.9, 0.9), STEEL))
	var checker := _person(Vector3(-2.9, 0, 1.6), BLUE)
	for i in 4:
		_go(checker, Vector3(-1.8 + i * 1.2, 0, 1.6), 0.6)
		_tint(claims[i], GREEN if i < 2 else RED, 0.25)


# --- Poll 8: arrest and asset recovery --------------------------------------

func _widen() -> void:  # the wider group comes into view while the first suspect slips away
	var contractor := _person(Vector3(-1.9, 0, 1.5), AMBER)
	_person(Vector3(-2.7, 0, 0.2), BLUE)
	var spots := [Vector3(0.4, 0, -0.4), Vector3(1.8, 0, -1.4), Vector3(2.3, 0, 0.3), Vector3(0.9, 0, 1.2)]
	var group: Array[Node3D] = []
	for i in 4:
		group.append(_person(spots[i], DARK))
		_link(spots[i] * 0.85, spots[(i + 1) % 4] * 0.85, STEEL)
	for g in group:
		_tint(g, RED, 0.4)
	_go(contractor, Vector3(-2.6, 0, 4.2), 1.6, true)


func _arrest() -> void:  # two teams, two countries, one moment
	_border(0.4)
	_person(Vector3(-1.4, 0, 0.3), AMBER)
	_person(Vector3(2.1, 0, -0.8), RED)
	var marks := [_plate(Vector3(-1.4, 0, 0.3), Vector2(1.1, 1.1), STEEL), _plate(Vector3(2.1, 0, -0.8), Vector2(1.1, 1.1), STEEL)]
	var starts := [Vector3(-3.2, 0, 2.6), Vector3(-3.0, 0, -1.6), Vector3(3.6, 0, 1.2), Vector3(3.4, 0, -2.8)]
	var ends := [Vector3(-2.0, 0, 1.1), Vector3(-2.0, 0, -0.5), Vector3(2.7, 0, 0), Vector3(2.7, 0, -1.6)]
	for i in 4:
		_go(_person(starts[i], BLUE if i < 2 else GREY), ends[i], 1.6, i > 0)
	_tint(marks[0], GREEN)
	_tint(marks[1], GREEN, 0.35, true)


# --- Operation Skeleton Key ---------------------------------------------------

func _copy() -> void:  # a copy of the server is lifted out; the original keeps running and infecting
	_rack(Vector3(-1.6, 0, -0.4))
	var homes := [_plate(Vector3(-0.9, 0, 1.8), Vector2(0.8, 0.8), STEEL), _plate(Vector3(0.4, 0, 2.4), Vector2(0.8, 0.8), STEEL)]
	_person(Vector3(1.9, 0, 1.3), BLUE)
	var twin := _glass(Vector3(1.0, 2.4, 1.0), Vector3(-1.6, 1.2, -0.4), BLUE)
	_go(twin, Vector3(1.7, 1.2, -0.4), 1.8)
	_tint(homes[0], RED, 0.4)
	_tint(homes[1], RED, 0.4)


func _advisory() -> void:  # the warning goes out; the public acts on it, and so do the operators
	var screen := _monitor(Vector3(0, 0, -1.6), STEEL)
	var people: Array[Node3D] = []
	for i in 4:
		people.append(_person(Vector3(-2.1 + i * 1.4, 0, 0.9)))
	var operator := _person(Vector3(2.6, 0, -2.2), RED)
	_tint(screen, AMBER)
	for p in people:
		_tint(p, GREEN, 0.3)
	_go(operator, Vector3(4.6, 0, -3.8), 1.4)


func _customers() -> void:  # every customer checks in with the licence server; the list names them one by one
	_rack(Vector3(0, 0, 0))
	for spot: Vector3 in [Vector3(-2.4, 0, 1.2), Vector3(-1.2, 0, 2.3), Vector3(1.0, 0, 2.4), Vector3(2.4, 0, 1.0), Vector3(2.3, 0, -1.4), Vector3(-2.3, 0, -1.3)]:
		var customer := _person(spot, DARK)
		var line := _link(spot * 0.3, spot * 0.85, FLOOR)
		_tint(line, BLUE, 0.25)
		_tint(customer, AMBER, 0.25)


func _buy() -> void:  # an officer buys from the market under cover; what comes back is tagged as an exhibit
	_box(Vector3(1.8, 1.0, 1.0), Vector3(1.6, 0.5, -0.6), STEEL)  # the stall
	_person(Vector3(1.6, 0, -1.7), DARK)
	var buyer := _person(Vector3(-2.6, 0, 1.4), GREY)
	var coin := _small(_box(Vector3(0.3, 0.3, 0.3), Vector3(0.2, 0.5, 0.4), AMBER, false))
	var goods := _small(_doc(Vector3(1.6, 1.05, -0.6)))
	var tag := _small(_box(Vector3(0.5, 0.04, 0.3), Vector3(-0.3, 0.12, 1.4), GREEN, false))
	_go(buyer, Vector3(0.2, 0, 1.0), 1.4)
	_pop(coin)
	_go(coin, Vector3(1.9, 1.2, -0.9), 0.7)
	_pop(goods)
	_go(goods, Vector3(-0.3, 0.05, 1.4), 0.9)
	_pop(tag)


func _sweep() -> void:  # too many doors, too few officers
	var targets: Array[Node3D] = []
	for i in 9:
		targets.append(_person(Vector3((i % 3 - 1) * 1.6 + 0.6, 0, (floori(i / 3.0) - 1) * 1.5), DARK))
	for i in 3:
		_go(_person(Vector3(-3.2, 0, -1.5 + i * 1.5), BLUE), Vector3(-1.8, 0, -1.5 + i * 1.5), 1.2, i > 0)
	for i in 3:
		_tint(targets[i * 3], AMBER, 0.4, i > 0)
	_wait(0.6)
	for i: int in [1, 2, 4, 5, 7, 8]:
		_tint(targets[i], RED, 0.2)


func _knock() -> void:  # an officer at the door with a warning, not a warrant
	_box(Vector3(1.8, 1.3, 1.8), Vector3(0.8, 0.65, -1.3), PAPER)
	var roof := PrismMesh.new()
	roof.size = Vector3(2.0, 0.8, 2.0)
	_mesh(roof, Vector3(0.8, 1.7, -1.3), STEEL)
	_box(Vector3(0.5, 0.9, 0.06), Vector3(0.8, 0.45, -0.38), DARK)
	var resident := _person(Vector3(0.8, 0, 0.3), DARK)
	var officer := _person(Vector3(-2.8, 0, 2.4), BLUE)
	var letter := _small(_doc(Vector3(0.1, 0.05, 1.0)))
	_go(officer, Vector3(-0.4, 0, 0.9), 1.6)
	_pop(letter)
	_tint(resident, AMBER, 0.5)


func _notice() -> void:  # the seizure notice goes up where every customer will see it; they scatter
	var screen := _monitor(Vector3(0, 0, -1.2), RED)
	var crowd: Array[Node3D] = []
	for i in 5:
		crowd.append(_person(Vector3(-2.4 + i * 1.2, 0, 1.2 + (i % 2) * 0.6), DARK))
	_wait(0.4)
	_tint(screen, BLUE, 0.5)
	for i in 5:
		_go(crowd[i], Vector3((-2.4 + i * 1.2) * 2.0, 0, 3.8), 1.4, i > 0)


func _dm() -> void:  # one message to each customer, on their own channel
	_person(Vector3(0, 0, 0), BLUE)
	for spot: Vector3 in [Vector3(-2.3, 0, 1.3), Vector3(0, 0, 2.5), Vector3(2.3, 0, 1.3), Vector3(2.0, 0, -1.6), Vector3(-2.0, 0, -1.6)]:
		var customer := _person(spot, DARK)
		var note := _small(_box(Vector3(0.35, 0.25, 0.06), spot * 0.2 + Vector3(0, 1.1, 0), PAPER, false))
		_pop(note)
		_go(note, spot * 0.8 + Vector3(0, 1.1, 0), 0.5)
		_tint(customer, AMBER, 0.2)


func _portal() -> void:  # those who come to check find out; the rest never hear of it
	var screen := _monitor(Vector3(0, 0, -1.4), BLUE)
	for i in 3:
		_person(Vector3(-2.6 + i * 0.9, 0, -2.6), GREY)  # never hear about it
	for i in 3:
		var visitor := _person(Vector3(-3.0 - i * 0.8, 0, 1.8))
		_go(visitor, Vector3(0, 0, 0.3), 0.9)
		_tint(screen, GREEN if i == 1 else RED, 0.2)
		_go(visitor, Vector3(3.4 + i * 0.8, 0, 1.8), 0.9)
		_tint(screen, BLUE, 0.2, true)


func _reset() -> void:  # the list goes to the providers; they lock the accounts
	_person(Vector3(-2.6, 0, 1.6), BLUE)
	var sheet := _doc(Vector3(-2.0, 0.05, 1.0))
	var locks: Array[Node3D] = []
	for spot: Vector3 in [Vector3(1.6, 0, -1.8), Vector3(2.2, 0, 0.3), Vector3(0.4, 0, 1.9)]:
		_box(Vector3(1.1, 1.4, 1.1), spot + Vector3(0, 0.7, 0), PAPER)
		locks.append(_small(_box(Vector3(0.4, 0.25, 0.4), spot + Vector3(0, 1.55, 0), GREEN, false)))
	_go(sheet, Vector3(0.7, 0.05, 0), 1.2)
	for l in locks:
		_pop(l)


func _notify() -> void:  # one victim at a time; the line is long
	var line: Array[Node3D] = []
	for i in 8:
		line.append(_person(Vector3(-2.8 + i * 0.8, 0, -0.6), RED))
	var officer := _person(Vector3(-3.4, 0, 1.2), BLUE)
	for i in 3:
		_go(officer, Vector3(-2.8 + i * 0.8, 0, 0.5), 0.7)
		_tint(line[i], GREEN, 0.4)


# --- Toronto version: one set piece per decision ---------------------------------

func _voice() -> void:  # her voice, and beside it a copy that is built up bar by bar until it matches
	_person(Vector3(-2.3, 0, -1.2))
	_person(Vector3(-2.3, 0, 1.4), RED)
	for i in 7:
		var h := 0.4 + 1.1 * absf(sin(i * 1.3))
		_box(Vector3(0.3, h, 0.3), Vector3(-1.1 + i * 0.5, h / 2, -1.2), PAPER, false)
		_pop(_small(_box(Vector3(0.3, h, 0.3), Vector3(-1.1 + i * 0.5, h / 2, 1.4), RED, false)))


func _store() -> void:  # a shop like any other: a counter, a price list, customers leaving with the product
	_box(Vector3(2.4, 1.0, 0.9), Vector3(0, 0.5, -1.6), STEEL)
	_person(Vector3(0, 0, -2.6), RED)
	for i in 3:
		_box(Vector3(0.6, 0.35, 0.06), Vector3(-0.8 + i * 0.8, 1.9, -2.2), AMBER, false)  # the price list
	for i in 3:
		var customer := _person(Vector3(-2.4 + i * 2.4, 0, 2.6), DARK)
		var product := _small(_box(Vector3(0.35, 0.35, 0.35), Vector3(-0.8 + i * 0.8, 1.2, -1.6), RED, false))
		_go(customer, Vector3(-0.8 + i * 0.8, 0, -0.5), 0.9)
		_pop(product)
		_go(product, Vector3(-2.6 + i * 2.6, 0.9, 2.4), 0.8)
		_go(customer, Vector3(-2.6 + i * 2.6, 0, 2.9), 0.8, true)


func _breadcrumb() -> void:  # the victim's logs, line by line; one address lights up and leads to a house
	_rack(Vector3(-2.1, 0, -1.2))
	var lines: Array[MeshInstance3D] = []
	for i in 5:
		lines.append(_small(_plate(Vector3(-0.4, 0, -2.0 + i * 0.5), Vector2(1.6, 0.3), STEEL)))
		_pop(lines[i])
	_tint(lines[3], RED)
	var trail := _small(_link(Vector3(0.5, 0, -0.5), Vector3(2.0, 0, 1.6), RED))
	_pop(trail)
	var house := _box(Vector3(1.1, 0.9, 1.1), Vector3(2.2, 0.45, 1.9), DARK)
	_tint(house, AMBER)


func _race() -> void:  # two requests leave for the border: the fast one is turned back, the slow one gets through
	_border()
	_person(Vector3(-2.4, 0, -1.2), BLUE)
	_person(Vector3(-2.4, 0, 1.2), BLUE)
	_rack(Vector3(2.4, 0, 0))
	var order := _doc(Vector3(-1.7, 0.05, -1.2))
	var treaty := _doc(Vector3(-1.7, 0.05, 1.2))
	_go(order, Vector3(0.1, 0.05, -1.2), 0.7)
	_go(treaty, Vector3(-1.0, 0.05, 1.2), 0.7, true)
	_tint(order, RED)
	_go(order, Vector3(-1.2, 0.05, -1.2), 0.6)
	_go(treaty, Vector3(1.6, 0.05, 0.7), 2.6)
	_tint(treaty, GREEN)


func _lock() -> void:  # a locked phone; each wrong try uses up one of the attempts left
	_box(Vector3(1.3, 2.3, 0.2), Vector3(0, 1.25, -0.6), DARK)
	_box(Vector3(1.1, 1.9, 0.05), Vector3(0, 1.3, -0.48), STEEL, false)
	var officer := _person(Vector3(-2.3, 0, 1.2), BLUE)
	var tries: Array[MeshInstance3D] = []
	for i in 5:
		tries.append(_box(Vector3(0.35, 0.35, 0.35), Vector3(-1.0 + i * 0.5, 0.2, 1.4), GREEN, false))
	_go(officer, Vector3(-1.1, 0, 0.5), 0.9)
	for i in 4:
		_tint(tries[i], RED, 0.3)
		_wait(0.25)


func _wallet() -> void:  # the money sits in the device on the table; someone else holds a second key
	_table()
	var device := _box(Vector3(0.9, 0.15, 0.4), Vector3(0, 0.95, 0), PAPER)
	for i in 4:
		_pop(_small(_box(Vector3(0.3, 0.3, 0.3), Vector3(-0.6 + i * 0.4, 1.3 + (i % 2) * 0.35, 0), AMBER, false)))
	_person(Vector3(-2.2, 0, 1.6), BLUE)
	var other := _person(Vector3(2.6, 0, -2.4), DARK)
	_tint(device, AMBER)
	_tint(other, RED, 0.8)


func _drain() -> void:  # the device is bagged as an exhibit; the money leaves anyway
	_table()
	_box(Vector3(0.9, 0.15, 0.4), Vector3(0, 0.95, 0), PAPER)
	var coins: Array[MeshInstance3D] = []
	for i in 4:
		coins.append(_box(Vector3(0.3, 0.3, 0.3), Vector3(-0.6 + i * 0.4, 1.5, 0), AMBER, false))
	_person(Vector3(-2.2, 0, 1.6), BLUE)
	_person(Vector3(2.6, 0, -2.4), RED)
	_pop(_small(_glass(Vector3(1.5, 0.8, 1.0), Vector3(0, 1.25, 0), GREEN)))
	for c in coins:
		_go(c, Vector3(2.6, 1.6, -2.4), 0.5)
		_tint(c, RED, 0.2, true)


# --- Props ------------------------------------------------------------------

func _person(pos: Vector3, color := PAPER) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	stage.add_child(p)
	var body := CapsuleMesh.new()
	body.radius = 0.24
	body.height = 1.0
	var mat := _mesh(body, Vector3(0, 0.5, 0), color, true, p).material_override
	var head := SphereMesh.new()
	head.radius = 0.2
	head.height = 0.4
	_mesh(head, Vector3(0, 1.22, 0), color, true, p).material_override = mat
	p.set_meta("mat", mat)
	return p


func _rack(pos: Vector3) -> MeshInstance3D:  # a server; tint the returned body
	for i in 4:
		_box(Vector3(0.8, 0.08, 0.05), pos + Vector3(0, 0.5 + i * 0.5, 0.52), BLUE, false)
	return _box(Vector3(1.0, 2.4, 1.0), pos + Vector3(0, 1.2, 0), STEEL)


func _monitor(pos: Vector3, color: Color) -> MeshInstance3D:  # a screen on a stand, facing the camera
	_box(Vector3(0.12, 1.5, 0.12), pos + Vector3(0, 0.75, 0), STEEL)
	return _box(Vector3(1.0, 0.7, 0.12), pos + Vector3(0, 1.75, 0), color, false)


func _video(pos: Vector3) -> void:  # the confession video: a face on a screen
	_box(Vector3(1.9, 1.3, 0.1), pos + Vector3(0, 0.85, 0), DARK, false)
	var face := SphereMesh.new()
	face.radius = 0.3
	face.height = 0.6
	_mesh(face, pos + Vector3(0, 1.0, 0.1), AMBER)
	_box(Vector3(0.8, 0.3, 0.12), pos + Vector3(0, 0.4, 0.06), AMBER)


func _table() -> void:
	var top := CylinderMesh.new()
	top.top_radius = 1.2
	top.bottom_radius = 1.2
	top.height = 0.15
	_mesh(top, Vector3(0, 0.8, 0), STEEL)
	_box(Vector3(0.3, 0.75, 0.3), Vector3(0, 0.375, 0), STEEL)


func _doc(pos: Vector3) -> MeshInstance3D:
	return _box(Vector3(0.7, 0.06, 0.95), pos, PAPER)


func _plate(pos: Vector3, size: Vector2, color: Color) -> MeshInstance3D:  # a marked patch of floor
	return _box(Vector3(size.x, 0.04, size.y), pos + Vector3(0, 0.02, 0), color, false)


func _border(x := 0.5) -> void:  # a national border, running front to back
	_box(Vector3(0.08, 0.04, 30), Vector3(x, 0.02, 0), AMBER, false)


func _link(a: Vector3, b: Vector3, color := BLUE) -> MeshInstance3D:  # a line on the floor from a to b
	var line := _box(Vector3(0.12, 0.05, a.distance_to(b)), (a + b) / 2 + Vector3(0, 0.04, 0), color, false)
	line.rotation.y = atan2(b.x - a.x, b.z - a.z)
	return line


func _glass(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:  # a see-through cover
	var g := _box(size, pos, Color(color, 0.35), false)
	g.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return g


func _box(size: Vector3, pos: Vector3, color: Color, lit := true) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(mesh, pos, color, lit)


func _mesh(mesh: Mesh, pos: Vector3, color: Color, lit := true, parent: Node = stage) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	if not lit:  # indicator lights, tags and floor markings: flat colour, same in any lighting
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


# --- Moves: each adds one step to the loop; par = at the same time as the step before ---

func _go(n: Node3D, to: Vector3, t := 1.2, par := false) -> void:
	(tw.parallel() if par else tw).tween_property(n, "position", to, t)


func _tint(n: Node3D, color: Color, t := 0.35, par := false) -> void:
	var mat: Material = n.get_meta("mat") if n.has_meta("mat") else (n as MeshInstance3D).material_override
	(tw.parallel() if par else tw).tween_property(mat, "albedo_color", color, t)


func _small(n: Node3D) -> Node3D:  # start hidden; _pop() brings it in
	n.scale = Vector3.ONE * 0.01
	return n


func _pop(n: Node3D, par := false) -> void:
	(tw.parallel() if par else tw).tween_property(n, "scale", Vector3.ONE, 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _wait(t: float) -> void:
	tw.tween_interval(t)
