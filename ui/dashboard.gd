extends Control
## Audience dashboard and show runner (SuspiciousChestStudios).
## Plays story.json beat by beat, full-screen (flat style) or on the wall screen of the 3D room.
##
## Operator keys:  Space / Right = next screen   ·   Left = back (see _back)   ·   P = pause clock
##                 F = jump the clock to the next timed beat   ·   D = autoplay on/off
##                 C = operator console window (opens by itself when there is a second screen)
## During a vote:  type each option's vote count from Slido, separated by spaces, then Enter.
##                 Backspace corrects. On a tie, a number key chooses which tied option carries.
##
## Percentages on screen always come from typed counts. The only generated numbers are in
## autoplay and the highlight reel, where there is no audience; those are marked SAMPLE DATA.
## ponytail: jump/undo and autosave are not built; the console (ui/console.gd) is read-only.
## ponytail: an inject fires on the clock only once the current decision has reached its
## impact screen; if a panel overruns, it fires on the operator's next press instead.
## ponytail: UI is built in code; move to scenes if a designer needs to edit it.

signal cue(cue_name: String)  # screens_on, alert, close, wide
signal status_changed(status_name: String, color: Color)

const Vignette := preload("res://fx/vignette.gd")
const Console := preload("res://ui/console.gd")
# IBM Plex (SIL Open Font License, see fonts/OFL.txt): condensed sans for forms and
# figures, serif for the wording a lawyer would read closely.
const SANS := preload("res://fonts/IBMPlexSansCondensed-Medium.ttf")
const BOLD := preload("res://fonts/IBMPlexSansCondensed-SemiBold.ttf")
const SERIF := preload("res://fonts/IBMPlexSerif-Medium.ttf")

const BG := Color("080c14")
const PANEL := Color("0f1726")
const LINE := Color("2c3b55")
const TEXT := Color("e8e4d8")
const DIM := Color("8793a8")
const ACCENT := Color("7ea6e0")
const RED := Color("ff3b4e")
const AMBER := Color("ffb020")
const GREEN := Color("2fd67b")

const STATUS := [
	"Victim protection", "Evidence integrity", "Investigative progress", "Legal compliance",
	"International cooperation", "Asset recovery", "Attribution",
]
const LEVEL := {"green": GREEN, "amber": AMBER, "red": RED}
## Line styles for story.json ("style|text"): [size, colour, font].
const STYLE := {
	"body": [34, TEXT, SERIF], "tag": [28, ACCENT, BOLD], "alert": [28, RED, BOLD],
	"huge": [84, RED, BOLD], "title": [64, TEXT, BOLD], "head": [44, TEXT, BOLD],
	"warn": [34, AMBER, SERIF], "good": [34, GREEN, SERIF], "bad": [34, RED, SERIF],
	"dim": [28, DIM, SANS],
}
## Autoplay: seconds each kind of screen is held.
const HOLD := {
	"title": 5.0, "card": 5.0, "clip": 6.0, "vote": 5.0, "reveal": 4.0, "consequence": 14.0,
	"impact": 5.0, "inject": 7.0, "trial": 9.0, "ending": 12.0,
}

var story := {}
var beats := []
var i := -1  # current beat
var screen := ""  # on screen now: call, title, card, clip, vote, reveal, consequence, impact, inject, trial, final
var auto := false
var show_length := 45 * 60.0  # set from "minutes" in story.json
var remaining := show_length
var running := false
var paused := false
var state := {}  # status name -> "green" / "amber" / "red"
var at_risk := 0  # options the room chose that are open to challenge ("risk" in story.json)
var days := 0  # days lost to slow choices ("days" in story.json)
var flags := {}  # set by the options the room chose ("flag"); later screens add lines for them ("when")
var entry := ""  # vote counts as the operator types them, e.g. "34 22 28 16"
var entry_note := ""  # what is wrong with the entry, shown on the console
var demo := false  # true in the highlight reel: typed counts there are sample data
var trial_lines := []  # callbacks collected from the options the room chose
var path := {}  # beat index -> option the room chose there; drawn as a tree on the final screen
## Every text size in this file is multiplied by this, so the back of the room can read it.
var type_scale := 1.5
var shots_dir := ""

var clock: Label
var caption: Label
var blackout: ColorRect
var stage: VBoxContainer
var _bars: Array[ProgressBar] = []
var _pcts: Array[Label] = []
var _win := 0
var _hold := 0.0
var _busy := false  # the clock is fast-forwarding or a screenshot is being saved
var _call_tween: Tween
var _min_fps := 9999.0
var _console: Window
var _tied: Array[int] = []  # options tied for first place, waiting for the operator to choose
var _counts: Array[int] = []
var _sound := AudioStreamPlayer.new()
var _queue: Array = []  # audio files still to play after the current one
var _part_head: Label
var _join: Label  # Slido details under the opening holding title ("join": true)
var _qr: TextureRect  # a beat's "qr" picture from the media folder (the Slido code on the holding title)
var _qr_box: PanelContainer  # the code with its "Join the Slido Here:" heading, framed, at the right
const QR_GAP := 60  # with the code up, the title centres in the space left of the card, this far from it
var _calls: Control  # the four 911 callers, shown over black during the opening
var _call_boxes: Array[PanelContainer] = []
var _waves: Array[Wave] = []
var _frame: VBoxContainer  # header + stage; taller than the screen means the text overflows
var zoom := 0.0  # metres toward (+) or away from (-) the wall screen; the console slider sets it
var _fade: Tween  # the stage's fade-in once a screen is laid out
var _windowed := Rect2i(0, 0, 1600, 900)  # the show window before F11, to restore it
var fit_steps := 0 # how many 6% shrink steps the last screen needed (the fit check reports it)
var _shown := 0  # counts screens, so a fit pass stops when the screen changes


func _ready() -> void:
	story = JSON.parse_string(FileAccess.get_file_as_string("res://story.json"))
	beats = story.beats
	show_length = story.get("minutes", 45) * 60.0
	remaining = show_length
	auto = story.get("autoplay", false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):  # screenshot mode: autoplay fast, save a PNG per screen, quit
			shots_dir = a.trim_prefix("--shots=")
			auto = true
			seed(1)
			Engine.time_scale = 3.0
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_validate()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Theme.new()
	theme.default_font = SANS
	_build()
	if AudioServer.get_bus_index("Voice") == -1:  # a bus with a spectrum analyzer feeds the callers' voice graphs
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Voice")
		AudioServer.add_bus_effect(AudioServer.bus_count - 1, AudioEffectSpectrumAnalyzer.new())
	var voice := AudioServer.get_bus_index("Voice")
	Wave.spectrum = AudioServer.get_bus_effect_instance(voice, 0)
	_sound.bus = "Voice"
	_sound.finished.connect(_play_next)  # connected first, so the next file is already playing when others hear "finished"
	add_child(_sound)
	next()
	if DisplayServer.get_screen_count() > 1 and shots_dir == "":
		toggle_console.call_deferred()


func _process(delta: float) -> void:
	if running and not paused and not _busy:
		remaining = maxf(0.0, remaining - delta)
		var upcoming := _peek()
		if remaining <= 0.0 and screen != "final":  # 00:00 ends the session, whatever is on screen
			i = beats.size() - 1
			_enter(beats[i])
		elif upcoming.get("type") == "inject" and _elapsed() >= upcoming.at and screen in ["impact", "inject"]:
			next()
	clock.text = "%02d:%02d" % [floori(remaining / 60.0), int(remaining) % 60]
	clock.add_theme_color_override("font_color", RED if remaining < 60.0 else TEXT)
	if auto and not _busy and screen not in ["call", "final", ""]:
		_hold -= delta
		if _hold <= 0.0:
			_auto_next()


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if screen == "vote" and _type_counts(k.keycode):
		auto = false  # the operator has taken over
	else:
		act(KEYS.get(k.keycode, ""))


const KEYS := {KEY_SPACE: "next", KEY_RIGHT: "next", KEY_LEFT: "back", KEY_P: "pause",
	KEY_D: "auto", KEY_C: "console", KEY_F: "jump", KEY_R: "sound", KEY_T: "talk", KEY_F11: "fullscreen"}


## One operator action, from a key or a console button.
func act(action: String) -> void:
	match action:
		"next":
			auto = false
			next()
		"back":
			auto = false
			_back()
		"pause":
			paused = not paused
		"auto":
			auto = not auto
		"console":
			toggle_console()
		"fullscreen":  # the audience window only. Borderless and screen-sized, not MODE_FULLSCREEN: on Windows that took the mouse
			var w := get_window()
			if w.borderless:
				w.size = _windowed.size  # shrink first, then put the border back
				w.position = _windowed.position
				w.borderless = false
			else:
				_windowed = Rect2i(w.position, w.size)
				w.mode = Window.MODE_WINDOWED
				w.borderless = true
				var r := Rect2i(DisplayServer.screen_get_position(w.current_screen), DisplayServer.screen_get_size(w.current_screen))
				w.position = r.position
				w.size = r.size + Vector2i(0, 1)  # 1 px taller than the screen, or the driver takes it to exclusive fullscreen and leaves a ghost of it on exit
		"talk":  # the room has read the options: pull back and start the table-talk timer
			if screen == "vote":
				cue.emit("talk")
		"sound":
			if i >= 0:
				_play(beats[i])
		"jump":
			if _busy:
				return
			for b: Dictionary in beats.slice(i + 1):
				if b.get("at", 0.0) > _elapsed():
					_fast_forward(b.at)
					break


## Advance one screen. A decision runs vote, reveal, consequence, impact before the next beat.
func next() -> void:
	if _busy:
		return
	if i >= 0 and beats[i].type == "poll":
		if screen == "vote":
			return  # waiting for the operator to pick the winner
		if screen == "reveal" and _option().has("happened"):
			_consequence()
			return
		if screen == "consequence":
			_impact()
			return
	if i + 1 < beats.size():
		i += 1
		_enter(beats[i])


## Recover from a wrong key press. After a vote has closed, reopens that vote; otherwise
## replays the beat before. Never goes back past the first briefing.
## ponytail: the clock and status changes do not rewind; add a state snapshot per beat if they must.
func _back() -> void:
	if _busy or i < 0:
		return
	if beats[i].type == "poll" and screen != "vote":
		_enter(beats[i])
	elif i > 0 and beats[i - 1].type not in ["call", "title"]:
		i -= 1
		_enter(beats[i])


## One key of the operator's vote-count entry. Returns true if the key was used.
func _type_counts(key: int) -> bool:
	var digit := key - KEY_0 if key >= KEY_0 and key <= KEY_9 else key - KEY_KP_0 if key >= KEY_KP_0 and key <= KEY_KP_9 else -1
	if not _tied.is_empty():  # a tie: the operator chooses which tied option carries
		if digit - 1 in _tied:
			close_vote(_counts, digit - 1)
		elif key == KEY_BACKSPACE:
			_tied.clear()
			entry_note = ""
		return digit >= 0 or key == KEY_BACKSPACE
	if digit >= 0:
		entry += str(digit)
	elif key == KEY_SPACE or key == KEY_COMMA:
		if entry != "" and not entry.ends_with(" "):
			entry += " "
	elif key == KEY_BACKSPACE:
		entry = entry.left(-1)
	elif key == KEY_ENTER or key == KEY_KP_ENTER:
		submit_counts()
	else:
		return false
	return true


## Check the typed counts and close the vote with them.
func submit_counts() -> void:
	var options: int = beats[i].options.size()
	_counts.clear()
	for part in entry.split(" ", false):
		_counts.append(int(part))
	var top: int = _counts.max() if not _counts.is_empty() else 0
	if _counts.size() != options:
		entry_note = "Enter %d counts, one per option. %d entered." % [options, _counts.size()]
	elif top == 0:
		entry_note = "All counts are zero."
	else:
		for n in options:
			if _counts[n] == top:
				_tied.append(n)
		if _tied.size() == 1:
			close_vote(_counts, _tied[0], demo)
		else:
			var names := _tied.map(func(n: int) -> String: return "%d (%s)" % [n + 1, "ABCDE"[n]])
			entry_note = "TIE. Press %s to choose the option that carries." % " or ".join(names)


## Autoplay only: there is no audience, so the result is sample data and is marked as such.
func sample_vote(option: int) -> void:
	var votes: Array[int] = []
	for _n in beats[i].options.size():
		votes.append(randi_range(8, 30))
	votes[option] = votes.max() + randi_range(3, 12)
	close_vote(votes, option, true)


## Close the vote: percentages are computed from `counts`; `winner` is the option that carries.
func close_vote(counts: Array[int], winner: int, sample := false) -> void:
	if screen != "vote":
		return
	_win = winner
	var total := 0
	for v in counts:
		total += v
	var pcts: Array[int] = []
	var tw := create_tween().set_parallel()
	for n in counts.size():
		pcts.append(roundi(100.0 * counts[n] / total))
		_pcts[n].text = "%d%%" % pcts[n]
		if n == _win:  # marked, not coloured: the result is never shown as right or wrong
			_bars[n].add_theme_stylebox_override("fill", _flat(TEXT))
			_pcts[n].add_theme_color_override("font_color", TEXT)
		tw.tween_property(_bars[n], "value", float(pcts[n]), 1.2)
	stage.add_child(_label("SAMPLE DATA  ·  NO AUDIENCE VOTES RECORDED" if sample else "%d VOTES RECORDED" % total, 22, AMBER if sample else DIM))
	entry = ""
	entry_note = ""
	_tied.clear()
	screen = "reveal"
	_hold = HOLD.reveal
	cue.emit("close")  # table talk is over: push back in for the result


## Open or close the operator console in its own window, on the screen the show is not on.
func toggle_console() -> void:
	if _console:
		_console.queue_free()
		_console = null
		return
	get_tree().root.gui_embed_subwindows = false  # a real window, not a panel inside the show
	_console = Window.new()
	_console.title = "Operator console  ·  " + story.name
	_console.size = Vector2i(1280, 720)
	_console.content_scale_size = Vector2i(1920, 1080)
	_console.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	_console.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if DisplayServer.get_screen_count() > 1:
		_console.current_screen = (get_window().current_screen + 1) % DisplayServer.get_screen_count()
		_console.mode = Window.MODE_MAXIMIZED
	_console.close_requested.connect(toggle_console)
	var console := Console.new()
	console.dash = self
	_console.add_child(console)
	get_tree().root.add_child(_console)


## One line naming a beat, for the operator console.
func describe(b: Dictionary) -> String:
	match b.get("type", ""):
		"call": return "OPENING CALLS  ·  four callers over black"
		"title": return "TITLE SCREEN  ·  " + (b.text as String).replace("\n", " ")
		"card": return (b.lines[0] as String).get_slice("|", 1)
		"clip": return "CLIP %d  ·  %s" % [b.n, b.title]
		"poll": return "DECISION %s  ·  %s" % [b.id, b.question]
		"inject": return "SITUATION UPDATE  ·  " + b.title
		"trial": return "PRE-TRIAL REVIEW  ·  defence challenges"
		"ending": return "ENDING  ·  full or partial, from the room's choices"
		"final": return "DEBRIEF CARD  ·  the clock stops"
	return ""


## What the operator's next key press will do, for the operator console.
func hint() -> String:
	match screen:
		"call": return "SPACE   skip to the next call"
		"vote": return "T starts table talk (camera pulls back, timer runs). TYPE %d vote counts from Slido, then ENTER" % beats[i].options.size()
		"ending": return "SPACE   go to the debrief card (stops the clock)"
		"consequence": return "SPACE   apply the result and pull the camera back"
		"final": return "End of the show."
	if screen == "reveal" and _option().has("happened"):
		return "SPACE   show the result of the decision"
	return "SPACE   go to the next screen"


func set_status(status_name: String, level: String) -> void:
	state[status_name] = level
	status_changed.emit(status_name, LEVEL[level])


func _enter(b: Dictionary) -> void:
	if _call_tween:
		_call_tween.kill()
	caption.text = ""
	_play(b)
	_calls.visible = b.type == "call"
	_join.visible = b.get("join", false) and not b.has("qr")  # with a QR card, the code is under the QR instead
	_qr_box.visible = b.has("qr") and FileAccess.file_exists(_media_dir().path_join(b.qr))
	var m: MarginContainer = caption.get_parent()
	m.add_theme_constant_override("margin_left", 100 if _qr_box.visible else 260)
	m.add_theme_constant_override("margin_right", int(_qr_box.get_combined_minimum_size().x - _qr_box.offset_right) + QR_GAP if _qr_box.visible else 260)
	if _qr_box.visible:
		_qr.texture = ImageTexture.create_from_image(Image.load_from_file(_media_dir().path_join(b.qr)))
	for n in range(i, -1, -1):  # the latest "part" at or before this beat, so going back still reads right
		if beats[n].has("part"):
			_part_head.text = beats[n].part[0]
			break
	if b.type not in ["call", "title"] and not running and remaining > 0.0:  # the countdown begins after the title screen
		running = true
		create_tween().tween_property(blackout, "modulate:a", 0.0, 1.5)
	match b.type:
		"call":
			screen = "call"
			_call_tween = create_tween()
			var k := beats.slice(0, i).filter(func(x: Dictionary) -> bool: return x.type == "call").size()
			for n in _call_boxes.size():  # light the caller who is speaking, dim the rest
				var on := n == k
				_call_boxes[n].modulate.a = 1.0 if on else 0.35
				(_call_boxes[n].get_theme_stylebox("panel") as StyleBoxFlat).border_color = ACCENT if on else LINE
				_waves[n].live = on
				_waves[n].fake = on and not _sound.playing
			for line: String in b.lines:  # the script, not shown; "seconds|text" times the call when there is no file
				_call_tween.tween_interval(float(line.get_slice("|", 0)) if line.get_slice("|", 0).is_valid_float() else 3.0)
			_call_tween.tween_callback(_call_done.bind(i))
			if shots_dir != "":  # one screenshot per caller, once the box is lit and the graph is moving
				get_tree().create_timer(1.5).timeout.connect(_shot)
		"title":  # on the black screen, between the 911 call and the scenario
			screen = "title"
			_hold = HOLD.title
			caption.add_theme_font_override("font", BOLD)
			caption.add_theme_font_size_override("font_size", 170)
			caption.text = b.text
			if not b.get("join", false):  # the holding slide before the calls keeps the room on the wide shot
				cue.emit("close")
		"card":
			_show("card", b.lines + _when(b), _media(b))
			cue.emit("close")
		"clip":
			_show("clip", ["tag|CLIP %d  ·  %s" % [b.n, b.title]] + b.lines, _media(b))
			cue.emit("close")
		"poll":
			_vote(b)
		"inject":
			var version: Dictionary = b
			if b.has("alt") and state.get(b.alt.var, "") == b.alt.is:
				version = b.alt  # the same event reads differently after an earlier choice
			_show("inject", ["alert|SITUATION UPDATE  ·  " + b.title] + version.lines + _when(b), _media(b))
			_apply(version)
			cue.emit("close")
			cue.emit("alert")
		"trial":  # the room's own choices come back first, then the standing challenges
			var lines := trial_lines.slice(0, 5)
			for line: String in b.lines:
				if lines.size() < 5 and line not in lines:
					lines.append(line)
			_show("trial", ["tag|PRE-TRIAL REVIEW"] + lines, _media(b))
			cue.emit("close")
		"ending":
			_ending(b)
		"final":
			_final(b)
	if b.type in ["card", "clip"]:
		_apply(b)
	if b.has("cue"):
		cue.emit(b.cue)


func _vote(b: Dictionary) -> void:
	_show("vote", ["tag|DECISION %s  ·  VOTING OPEN" % b.id, "head|" + b.question])
	for n in b.options.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 22)
		# Letter and percentage columns have fixed widths, so the option text never re-wraps
		# when the results fill in and the columns line up from row to row.
		var letter := _label("ABCDE"[n], 40, ACCENT, false, BOLD)
		letter.custom_minimum_size.x = 40 * type_scale
		row.add_child(letter)
		var text := _label(b.options[n].text, 30, TEXT, true)
		text.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(text)
		var pct := _label("", 38, DIM, false, BOLD)
		pct.custom_minimum_size.x = BOLD.get_string_size("100%", 0, -1, roundi(38 * type_scale)).x
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(pct)
		_pcts.append(pct)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size.y = 10
		bar.add_theme_stylebox_override("background", _flat(LINE))
		bar.add_theme_stylebox_override("fill", _flat(ACCENT))
		_bars.append(bar)
		stage.add_child(row)
		stage.add_child(bar)
	cue.emit("close")
	cue.emit("wait")  # the room reads the options, then the camera pulls back for table talk


## Consequence screen: what was chosen, what happened, what new problem appeared,
## beside a looping 3D vignette of the winning priority. Held in close-up.
func _consequence() -> void:
	var o := _option()
	_play(o)
	var exhibit: VBoxContainer = null
	if o.has("vignette"):
		var frame := PanelContainer.new()
		var sb := _flat(LINE)
		sb.set_content_margin_all(2)
		frame.add_theme_stylebox_override("panel", sb)
		frame.add_child(Vignette.view(o.vignette, 460))
		exhibit = VBoxContainer.new()
		exhibit.size_flags_vertical = SIZE_SHRINK_BEGIN
		exhibit.add_child(frame)
		exhibit.add_child(_label("EXHIBIT %s-%s  ·  RECONSTRUCTION" % [beats[i].id, "ABCDE"[_win]], 22, DIM))
	_show("consequence", [
		"tag|DECISION RECORDED", "%s  ·  %s" % ["ABCDE"[_win], o.text],
		"tag|RESULT", "good|" + o.happened,
		"tag|OUTSTANDING ISSUE", "warn|" + " ".join([o.problem] + _when(o)),
	], exhibit)


## The state change that follows a decision. The camera stays in close-up (Nov 22:
## pull back only for table talk and the final screen).
func _impact() -> void:
	var o := _option()
	_apply(o)
	path[i] = _win  # keyed by beat, so a re-run vote replaces its first result
	if o.has("trial") and o.trial not in trial_lines:  # the guard also stops a re-run vote counting twice
		trial_lines.append(o.trial)
		at_risk += int(o.get("risk", false))
	days += int(o.get("days", 0))
	if o.has("flag"):
		flags[o.flag] = true
	screen = "impact"
	_hold = HOLD.impact
	cue.emit("close")  # updates the room's light strip without pulling back


## The ending the room earned: "full" unless two or more of its choices are open to
## challenge, then "partial", with those choices listed. Slow choices only add to the days
## count, which only the console shows.
## ponytail: going back and re-running a vote does not undo the first result's tallies.
func _ending(b: Dictionary) -> void:
	var partial := at_risk >= 2
	var e: Dictionary = b.endings["partial" if partial else "full"]
	var lines: Array = ["tag|" + e.tag, "head|" + e.head] + e.lines
	if partial:
		lines += trial_lines.slice(0, 3)
	# Days lost (b.base + days, worded by b.tally) are still counted and shown on the console, but no
	# longer on screen (Nov 20: it invited arguments); kept for later use.
	_show("ending", lines, _media(e))
	_play(e)
	cue.emit("close")
	set_status("Legal compliance", "amber" if partial else "green")


## Debrief card: the clock stops and the panel takes over. Under the title, the room's path
## through the decisions draws itself as a tree, with the status colours from the console
## below it; then the camera pulls back.
func _final(b: Dictionary) -> void:
	_show("final", b.lines, _media(b))
	running = false
	var review := VBoxContainer.new()
	review.add_theme_constant_override("separation", 10)
	var tree := PathTree.new()
	tree.font = BOLD
	tree.custom_minimum_size.y = 330
	for n in beats.size():
		var d: Dictionary = beats[n]
		if d.type == "poll" and d.options.any(func(o: Dictionary) -> bool: return o.has("happened")):
			var w: int = path.get(n, -1)
			tree.cols.append({"n": d.options.size(), "win": w, "risk": w >= 0 and d.options[w].get("risk", false)})
	review.add_child(tree)
	var letters := tree.cols.map(func(c: Dictionary) -> String: return "ABCDE"[c.win] if c.win >= 0 else "–")
	review.add_child(_label("YOUR PATH   " + "  ·  ".join(letters), 30, TEXT, false, BOLD))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 30)
	for level in ["green", "amber", "red"]:  # what held up first, then what is open to question
		for s: String in STATUS:
			if state.get(s, "") == level:
				var chip := HBoxContainer.new()
				chip.add_theme_constant_override("separation", 10)
				var dot := ColorRect.new()
				dot.color = LEVEL[level]
				dot.custom_minimum_size = Vector2(22, 22)
				dot.size_flags_vertical = SIZE_SHRINK_CENTER
				chip.add_child(dot)
				chip.add_child(_label(s, 26, TEXT, false, SANS))
				chips.add_child(chip)
	review.add_child(chips)
	stage.add_child(review)
	for c in stage.get_children():  # after the title's rule (the old screen's nodes are still queued for deletion)
		if c is ColorRect and not c.is_queued_for_deletion():
			stage.move_child(review, c.get_index() + 1)
			break
	cue.emit("close")
	var draw := create_tween()
	draw.tween_interval(0.8)
	draw.tween_property(tree, "shown", float(tree.cols.size()), 0.9 * tree.cols.size())
	draw.tween_interval(1.5)
	draw.tween_callback(cue.emit.bind("wide"))
	if shots_dir != "":
		await get_tree().create_timer(3.0).timeout
		await _shot()
		print("%s min fps=%d" % [_style(), _min_fps])
		get_tree().quit()


func _auto_next() -> void:
	_busy = true
	await _shot()
	_busy = false
	if screen == "vote":
		sample_vote(randi() % beats[i].options.size())
		return
	var leaving: bool = beats[i].type != "poll" or screen == "impact" or not _option().has("happened")
	var upcoming := _peek()
	if leaving and upcoming.get("at", 0.0) > _elapsed():
		await _fast_forward(upcoming.at)
	next()


func _fast_forward(to_elapsed: float) -> void:
	_busy = true
	var tw := create_tween()
	tw.tween_property(self, "remaining", show_length - to_elapsed, 1.5)
	await tw.finished
	_busy = false


func _apply(d: Dictionary) -> void:
	for status_name: String in d.get("set", {}):
		set_status(status_name, d.set[status_name])


## Extra lines a beat or option carries for choices the room made earlier:
## "when": {"flag": ["line", ...]}. This is how one part narrows or widens the next.
func _when(d: Dictionary) -> Array:
	var lines := []
	for flag: String in d.get("when", {}):
		if flags.has(flag):
			lines += d.when[flag]
	return lines


func _option() -> Dictionary:
	return beats[i].options[_win]


func _peek() -> Dictionary:
	return beats[i + 1] if i + 1 < beats.size() else {}


func _elapsed() -> float:
	return show_length - remaining


## Fails loudly (debug builds) on a beat type, status, level or vignette that does not exist.
func _validate() -> void:
	var v := Vignette.new()
	for b: Dictionary in beats:
		assert(b.type in ["call", "title", "card", "clip", "poll", "inject", "trial", "ending", "final"], "Unknown beat type: %s" % b.type)
		var parts: Array = [b] + b.get("options", [])
		if b.has("alt"):
			parts.append(b.alt)
		for d: Dictionary in parts:
			for status_name: String in d.get("set", {}):
				assert(status_name in STATUS, "Unknown status: %s" % status_name)
				assert(d.set[status_name] in LEVEL, "Unknown level: %s" % d.set[status_name])
			assert(not d.has("vignette") or v.has_method("_" + d.vignette), "Unknown vignette: %s" % d.get("vignette"))
	v.free()


func _style() -> String:
	return "flat" if get_viewport() == get_tree().root else "3d"


func _shot() -> void:
	if shots_dir == "":
		return
	await RenderingServer.frame_post_draw
	_min_fps = minf(_min_fps, Engine.get_frames_per_second())
	print("%s %02d %s fps=%d" % [_style(), i, screen, Engine.get_frames_per_second()])
	get_tree().root.get_texture().get_image().save_png("%s/%s_%02d_%s.png" % [shots_dir, _style(), i, screen])


## After a call's captions: wait for its recording to end, then a short pause, then the next call.
func _call_done(beat: int) -> void:
	while _sound.playing:  # the whole list: ring, then recording
		await _sound.finished
	if beat != i:
		return
	for w in _waves:
		w.live = false
	await get_tree().create_timer(0.3).timeout  # beat of silence after the hang-up, before the next ring
	if beat == i and screen == "call":  # the operator may already have skipped ahead
		next()


## Play a beat's or option's "audio" (.ogg, .wav or .mp3 in the media folder), replacing
## whatever was playing. A list plays back to back (a call: the ring, then the recording).
## Silence if none is named. A missing file is only a warning, and is skipped.
func _play(d: Dictionary) -> void:
	_sound.stop()
	_queue = (d.audio if d.audio is Array else [d.audio]) if d.has("audio") else []
	_play_next()


func _play_next() -> void:
	while not _queue.is_empty():
		var path := _media_dir().path_join(_queue.pop_front())
		if not FileAccess.file_exists(path):
			push_warning("Audio file missing: " + path)
			continue
		match path.get_extension():
			"ogg": _sound.stream = AudioStreamOggVorbis.load_from_file(path)
			"wav": _sound.stream = AudioStreamWAV.load_from_file(path)
			"mp3": _sound.stream = AudioStreamMP3.load_from_file(path)
		_sound.play()
		return


func _media_dir() -> String:
	return ProjectSettings.globalize_path("res://media") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("media")


## Pictures or a video for a beat; failing those, the beat's "vignette" animation. "media" names one file or a list of files in the
## media folder (beside the executable; res://media when run from the editor).
## Pictures are pinned up like notes on a board: loosely placed, slightly turned, free
## to overlap. Null when nothing is named or found, so the screen falls back to its text.
func _media(b: Dictionary) -> Control:
	var fallback: Control = Vignette.view(b.vignette, 460) if b.has("vignette") else null
	if not b.has("media"):
		return fallback
	var dir := _media_dir()
	var notes: Array[Control] = []
	for file: String in (b.media if b.media is Array else [b.media]):
		var path := dir.path_join(file)
		if not FileAccess.file_exists(path):
			push_warning("Media file missing: " + path)
		elif path.get_extension() == "ogv":
			var stream := VideoStreamTheora.new()
			stream.file = path
			var video := VideoStreamPlayer.new()
			video.stream = stream
			video.expand = true
			video.autoplay = true
			var box := AspectRatioContainer.new()
			box.ratio = 16.0 / 9.0
			box.size_flags_vertical = SIZE_EXPAND_FILL
			box.add_child(video)
			return box
		else:
			var image := Image.load_from_file(path)
			if image == null:
				push_warning("Media file unreadable: " + path)
				continue
			var picture := TextureRect.new()
			picture.texture = ImageTexture.create_from_image(image)
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			picture.custom_minimum_size = Vector2(300, 225)
			var note := PanelContainer.new()  # paper-white border, like a print
			var sb := _flat(TEXT)
			sb.set_content_margin_all(8)
			note.add_theme_stylebox_override("panel", sb)
			note.add_child(picture)
			notes.append(note)
	if notes.is_empty():
		return fallback
	# Deliberately hand-placed, not a container: four loose positions, shuffled and jittered.
	var pinboard := Control.new()
	pinboard.custom_minimum_size = Vector2(640, 520)
	pinboard.size_flags_vertical = SIZE_SHRINK_BEGIN
	var spots := [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]
	spots.shuffle()
	var lean := [1, -1, 1, -1]  # mixed directions, so they never all tilt the same way
	lean.shuffle()
	for n in mini(notes.size(), 4):
		notes[n].position = spots[n] * Vector2(280, 240) + Vector2(randf_range(0, 40), randf_range(0, 40))
		notes[n].pivot_offset = Vector2(158, 120)
		notes[n].rotation_degrees = lean[n] * randf_range(4, 11)
		pinboard.add_child(notes[n])
	return pinboard


## Replace the stage with `lines` ("style|text", see STYLE). `aside` sits to the right;
## a video takes the whole stage under the first line.
func _show(kind: String, lines: Array, aside: Control = null) -> void:
	screen = kind
	_hold = HOLD.get(kind, 5.0)
	if not lines.is_empty() and lines[0].begins_with("tag|"):
		lines = lines.slice(1)  # the label above each box is not shown (Nov 20); later "tag|" lines are section labels
	for c in stage.get_children():
		stage.remove_child(c)  # out of the layout now, so old and new text never share a frame
		c.queue_free()
	if _fade:
		_fade.kill()
	stage.modulate.a = 0.0  # hidden until _fit has settled the text size
	_bars.clear()
	_pcts.clear()
	var col := stage
	var video := aside is AspectRatioContainer
	if video:
		lines = lines.slice(0, 1)
	elif aside:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 32)
		row.size_flags_vertical = SIZE_EXPAND_FILL  # full height, so section gaps can stretch
		stage.add_child(row)
		col = VBoxContainer.new()
		col.add_theme_constant_override("separation", 14)
		col.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(col)
		row.add_child(aside)
	for line: String in lines:
		var parts := line.split("|", true, 1)
		var styled := parts.size() == 2 and STYLE.has(parts[0])
		var st: Array = STYLE[parts[0]] if styled else STYLE.body
		var l := _label(parts[1] if styled else line, st[0], st[1], true, st[2])
		if styled and parts[0] == "tag" and col.get_child_count() > 0:
			var gap := Control.new()  # sections share the spare height, so the last line sits on the bottom
			gap.custom_minimum_size.y = 24
			gap.size_flags_vertical = SIZE_EXPAND_FILL
			col.add_child(gap)
		col.add_child(l)
		if styled and parts[0] == "tag":  # section labels (RESULT, OUTSTANDING ISSUE) sit centred over their text
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		elif styled and parts[0] == "head":  # a short rule between the title and the text under it
			var rule := ColorRect.new()
			rule.color = ACCENT
			rule.custom_minimum_size = Vector2(120, 3)
			rule.size_flags_horizontal = SIZE_SHRINK_BEGIN
			col.add_child(rule)
	if video:
		stage.add_child(aside)
	_shown += 1
	fit_steps = 0
	_fit.call_deferred(_shown)  # deferred so rows added after _show (vote options) count too


## Shrink this screen's text, a step at a time, until it fits the frame. Long story.json
## lines never run off the bottom of the screen; most screens need no change.
func _fit(token: int) -> void:
	for step in 8:
		await get_tree().process_frame
		if token != _shown:
			return  # a newer screen owns the fade
		if _frame.get_combined_minimum_size().y <= size.y - 96:
			break
		fit_steps = step + 1
		for l: Label in stage.find_children("*", "Label", true, false):
			l.add_theme_font_size_override("font_size", roundi(l.get_theme_font_size("font_size") * 0.94))
	await get_tree().process_frame  # let the last shrink lay out before showing it
	if token == _shown:
		_fade = create_tween()
		_fade.tween_property(stage, "modulate:a", 1.0, 0.18)


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 20)
	add_child(_margin(col, 48))
	_frame = col

	# Header: file name left, clock centred (the side columns share the spare width equally).
	var top := HBoxContainer.new()
	col.add_child(top)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = SIZE_EXPAND_FILL
	titles.size_flags_vertical = SIZE_SHRINK_CENTER
	# Where the room is in the show ("part" in story.json), not the show's own name.
	_part_head = _label("", 30, TEXT, false, BOLD)
	titles.add_child(_part_head)
	top.add_child(titles)
	clock = _label("45:00", 100, TEXT, false, BOLD)
	clock.visible = false  # off the wall since Nov 20; still runs, and the console shows it
	top.add_child(clock)
	var join := _label("slido.com   " + story.slido, 30, DIM)
	join.size_flags_horizontal = SIZE_EXPAND_FILL
	join.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	join.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(join)

	stage = VBoxContainer.new()
	stage.add_theme_constant_override("separation", 24)
	var centre := _panel(stage)
	centre.size_flags_vertical = SIZE_EXPAND_FILL
	col.add_child(centre)

	blackout = ColorRect.new()
	blackout.color = Color.BLACK
	blackout.set_anchors_preset(PRESET_FULL_RECT)
	add_child(blackout)
	caption = _label("", 58, TEXT, true, SERIF)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_margin(caption, 260))
	_join = _label("slido.com   ·   " + story.slido, 44, ACCENT, false, BOLD)
	_join.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_join.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	_join.grow_horizontal = GROW_DIRECTION_BOTH
	_join.offset_top -= 260
	_join.offset_bottom -= 260
	_join.visible = false
	add_child(_join)
	_qr = TextureRect.new()
	_qr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_qr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_qr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # crisp modules
	_qr.custom_minimum_size = Vector2(560, 560)
	var qcol := VBoxContainer.new()
	qcol.add_theme_constant_override("separation", 22)
	var join_head := _label("Join the Slido Here:", 34, TEXT, false, BOLD)
	join_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qcol.add_child(join_head)
	var rule := ColorRect.new()  # a short accent line between the heading and the code
	rule.color = ACCENT
	rule.custom_minimum_size = Vector2(72, 3)
	rule.size_flags_horizontal = SIZE_SHRINK_CENTER
	qcol.add_child(rule)
	qcol.add_child(_qr)
	var code := _label("or go to slido.com and enter", 26, DIM)  # the event code under the QR, for anyone whose camera will not scan it
	code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qcol.add_child(code)
	var tag := _label(story.slido, 34, ACCENT, false, BOLD)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qcol.add_child(tag)
	var frame := StyleBoxFlat.new()  # black like the screen, so the code's quiet zone blends in; only the outline shows
	frame.bg_color = Color.BLACK
	frame.border_color = LINE
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(14)
	frame.set_content_margin_all(34)
	_qr_box = PanelContainer.new()
	_qr_box.add_theme_stylebox_override("panel", frame)
	_qr_box.add_child(qcol)
	_qr_box.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT)
	_qr_box.grow_horizontal = GROW_DIRECTION_BEGIN
	_qr_box.grow_vertical = GROW_DIRECTION_BOTH
	_qr_box.offset_left = -100; _qr_box.offset_right = -100
	_qr_box.visible = false
	add_child(_qr_box)
	_build_calls()


## The opening: one box per "call" beat in a centred 2x2 grid, each with a name, a role and a voice graph.
func _build_calls() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 40)
	for b: Dictionary in beats:
		if b.type != "call":
			continue
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 10)
		col.add_child(_label(b.caller[0], 40, TEXT, false, BOLD))
		col.add_child(_label(b.caller[1], 20, ACCENT))
		var w := Wave.new()
		w.color = ACCENT
		w.custom_minimum_size = Vector2(640, 170)
		col.add_child(w)
		var p := _panel(col)
		p.get_theme_stylebox("panel").set_content_margin_all(40)
		grid.add_child(p)
		_call_boxes.append(p)
		_waves.append(w)
	var head := _label("INCOMING  ·  911", 24, DIM)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 36)
	box.add_child(head)
	box.add_child(grid)
	_calls = CenterContainer.new()
	_calls.set_anchors_preset(PRESET_FULL_RECT)
	_calls.visible = false
	_calls.add_child(box)
	add_child(_calls)


## A caller's voice graph: mirrored bars, low frequencies in the middle, from the Voice bus analyzer.
## The room's route through the decisions: one column per decision, one node per option,
## and a line that draws itself from START through each chosen option. Chosen nodes are
## green, or amber when the choice is open to challenge. `shown` (0 to columns) animates it.
class PathTree extends Control:
	var cols: Array = []  # {"n": options, "win": chosen index or -1, "risk": bool}
	var font: Font
	var shown := 0.0:
		set(v):
			shown = v
			queue_redraw()

	func _draw() -> void:
		var r := minf(26.0, size.y / 14.0)
		var head := 40.0  # room for the DECISION labels
		var x0 := r + 4.0
		var step := (size.x - x0 - r - 4.0) / maxf(1.0, cols.size())
		var node := func(c: int, k: int) -> Vector2:
			var n: int = cols[c].n
			return Vector2(x0 + step * (c + 1), head + (size.y - head) * (k + 1) / (n + 1))
		var start := Vector2(x0, head + (size.y - head) / 2.0)
		draw_circle(start, r * 0.5, ACCENT)
		draw_string(font, start + Vector2(-r * 0.5, -r), "START", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, DIM)
		var at := start
		for c in cols.size():  # the path first, so the nodes sit on top of it
			var w: int = cols[c].win
			if w < 0:
				break
			var to: Vector2 = node.call(c, w)
			var f := clampf(shown - c, 0.0, 1.0)
			if f > 0.0:
				draw_line(at, at.lerp(to, f), AMBER if cols[c].risk else GREEN, 6.0, true)
			at = to
		for c in cols.size():
			var x: float = node.call(c, 0).x
			draw_string(font, Vector2(x - 60, 22), "DECISION %d" % (c + 1), HORIZONTAL_ALIGNMENT_CENTER, 120, 18, DIM)
			for k in cols[c].n:
				var p: Vector2 = node.call(c, k)
				var lit: bool = k == cols[c].win and shown >= c + 0.95
				var fill: Color = (AMBER if cols[c].risk else GREEN) if lit else PANEL
				draw_circle(p, r, fill)
				draw_arc(p, r, 0.0, TAU, 40, fill if lit else LINE, 3.0, true)
				draw_string(font, p + Vector2(-r, r * 0.38), "ABCDE"[k], HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r), BG if lit else DIM)


class Wave extends Control:
	const BARS := 56
	static var spectrum: AudioEffectSpectrumAnalyzerInstance
	var live := false  # this caller is speaking
	var fake := false  # no recording yet: draw a speech-like pattern so a dry run still shows who is talking
	var color := Color.WHITE
	var _h := PackedFloat32Array()

	func _ready() -> void:
		_h.resize(BARS)

	func _process(delta: float) -> void:
		var t := Time.get_ticks_msec() / 1000.0
		var syllable := sqrt(maxf(0.0, sin(t * 7.0) * sin(t * 2.3 + 1.0)))
		for n in BARS:
			var band := absf(n - (BARS - 1) / 2.0) / (BARS / 2.0)  # 0 in the middle, 1 at the edges
			var target := 0.0
			if live and fake:
				target = syllable * randf_range(0.4, 1.0) * (1.0 - band * 0.8)
			elif live and spectrum:
				var lo := 90.0 * pow(45.0, band)  # 90 Hz in the middle to about 4 kHz at the edges
				var db := linear_to_db(spectrum.get_magnitude_for_frequency_range(lo, lo * 1.15).length())
				target = clampf((db + 62.0) / 45.0, 0.0, 1.0)
			_h[n] = lerpf(_h[n], target, minf(1.0, delta * 18.0))
		queue_redraw()

	func _draw() -> void:
		var w := size.x / BARS
		for n in BARS:
			var h := maxf(3.0, _h[n] * size.y)
			draw_rect(Rect2(n * w + w * 0.2, (size.y - h) / 2.0, w * 0.6, h), color)


## Small labels (26 and under) are form headings and default to the bold sans.
func _label(text: String, size: int, color: Color, wrap := false, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	if font == null and size <= 26:
		font = BOLD
	if font:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", roundi(size * type_scale))
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _margin(child: Control, amount: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.set_anchors_preset(PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		m.add_theme_constant_override("margin_" + side, amount)
	m.add_child(child)
	return m


func _panel(child: Control) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _flat(PANEL)
	sb.border_color = LINE
	sb.set_border_width_all(2)
	sb.set_content_margin_all(32)
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(child)
	return p


func _flat(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(2)
	return sb
