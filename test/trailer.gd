extends Node
## Highlight reel, 60 seconds (SuspiciousChestStudios). It drives the real show runner
## through every kind of screen, a full vote, every animation, both endings and the console.
## Beat numbers in _run() are positions in story.json; update them if beats are added.
## Record it with Godot's Movie Maker (no screen capture needed):
##   Godot_v4.7.2-stable_win64_console.exe --path <project> res://test/trailer.tscn
##       --write-movie <file>.avi --fixed-fps 30 --resolution 1920x1080

const Room := preload("res://test/room.tscn")
const Console := preload("res://ui/console.gd")
const Vignette := preload("res://fx/vignette.gd")

var dash: Control
var layer: CanvasLayer
var caption: Label


func _ready() -> void:
	seed(7)
	var room := Room.instantiate()
	add_child(room)
	dash = room.dash
	dash.auto = false
	dash.demo = true
	layer = CanvasLayer.new()
	add_child(layer)
	caption = dash._label("", 22, dash.AMBER, false, dash.BOLD)
	var pill: PanelContainer = dash._panel(caption)
	pill.get_theme_stylebox("panel").set_content_margin_all(14)
	pill.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pill.offset_top -= 24
	pill.offset_bottom -= 24
	layer.add_child(pill)
	_run()


func _run() -> void:
	await _hold("HOLDING SLIDE  -  SLIDO DETAILS", 3.0)
	dash.next()
	await _hold("FOUR 911 CALLS", 4.0)
	_goto(5)
	await _hold("BRIEFING  -  30:00 COUNTDOWN STARTS", 3.0)
	_goto(9)
	await _hold("BACKGROUND SCREEN WITH ITS SET PIECE", 3.0)
	dash.next()
	await _hold("AUDIO CLIPS  -  REAL VOICE OR DEEPFAKE?", 3.0)
	_goto(17)
	await _hold("DECISION  -  THE ROOM VOTES", 3.0)
	dash.entry = "22 41 19 18"  # the operator's typed counts; sample data here, and marked so
	dash.submit_counts()
	await _hold("OPERATOR TYPES THE COUNTS", 2.5)
	dash.next()
	await _hold("RESULT  -  WHAT THE CHOICE COST", 3.0)
	dash.next()
	await _hold("COMMAND CENTRE PULLS BACK", 3.5)
	_goto(20)
	await _hold("UPDATES CHANGE WITH EARLIER CHOICES", 3.0)
	await _wall(VIGNETTES.slice(0, 25), "EVERY ANIMATION  (1 OF 2)")
	await _wall(VIGNETTES.slice(25), "EVERY ANIMATION  (2 OF 2)")
	dash.at_risk = 0  # the reel skips decisions, so each ending is set by hand
	_goto(30)
	await _hold("ENDING 1  -  SIX ARRESTED, SIX CHARGED", 5.0)
	dash.at_risk = 2
	for b: Dictionary in dash.beats:  # the at-risk choices a partial room would have made
		for o: Dictionary in b.get("options", []):
			if o.get("risk", false) and o.has("trial") and dash.trial_lines.size() < 2:
				dash.trial_lines.append(o.trial)
	_goto(30)
	await _hold("ENDING 2  -  SIX ARRESTED, TWO CHARGED", 5.0)
	dash.next()
	await _hold("DEBRIEF  -  OVER TO THE PANEL", 2.0)

	var console := Console.new()
	console.dash = dash
	layer.add_child(console)
	layer.move_child(console, 0)  # under the caption
	await _hold("OPERATOR CONSOLE  -  PRIVATE SCREEN", 3.0)
	await _hold("SuspiciousChestStudios", 2.0)
	get_tree().quit()


const VIGNETTES := ["patients", "evidence", "contain", "coordinate", "entry", "records", "servers",
	"account", "warrant", "preserve", "domestic", "partners", "trace", "exchange", "seize", "who",
	"search", "messages", "interview", "broker", "intel", "mlat", "home", "parallel", "forensic",
	"shelve", "source", "verify", "widen", "arrest", "copy", "advisory", "customers", "buy", "sweep",
	"knock", "notice", "dm", "portal", "reset", "notify", "voice", "store", "breadcrumb", "race",
	"lock", "wallet", "drain"]


## A full-screen grid of animations over the room, for the reel only.
func _wall(ids: Array, text: String) -> void:
	var bg := ColorRect.new()
	bg.color = Color("0b1220")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for id: String in ids:
		grid.add_child(Vignette.view(id, 210))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom = -60  # room for the caption
	center.add_child(grid)
	bg.add_child(center)
	layer.add_child(bg)
	layer.move_child(bg, 0)  # under the caption
	await _hold(text, 5.0)
	bg.queue_free()


func _goto(beat: int) -> void:
	dash.i = beat
	dash._enter(dash.beats[beat])


func _hold(text: String, seconds: float) -> void:
	caption.text = text
	await get_tree().create_timer(seconds).timeout
