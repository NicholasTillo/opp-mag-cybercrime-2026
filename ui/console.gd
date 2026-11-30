extends Control
## Operator console (SuspiciousChestStudios): the operator's private view of the show.
## Everything can be done with the mouse: a button for each action and a box for each
## vote count. The keys still work and do the same thing (dashboard.gd act()).
## The console only reads the show and calls the dashboard; the dashboard runs the show.
## Opens in its own window on a second screen; key C opens or closes it by hand.

var dash  # the ui/dashboard.gd instance running the show

var _mode: Label
var _clock: Label
var _now: Label
var _hint: Label
var _next: Label
var _state: Label
var _lights := {}
var _vote_panel: Control
var _rows: VBoxContainer
var _boxes: Array[LineEdit] = []
var _carry: Array[Button] = []
var _note: Label
var _vote_for := -1  # the beat the count boxes were built for
var _pause: Button
var _auto: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = dash.theme
	var audience_scale: float = dash.type_scale  # the console keeps its own, smaller type
	dash.type_scale = 1.0
	var bg := ColorRect.new()
	bg.color = dash.BG
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			get_viewport().gui_release_focus())  # clicking away hands the keys back to the show
	add_child(bg)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 20)
	add_child(dash._margin(col, 32))

	var top := HBoxContainer.new()
	col.add_child(top)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = SIZE_EXPAND_FILL
	titles.add_child(dash._label("OPERATOR CONSOLE", 40, dash.TEXT, false, dash.BOLD))
	_mode = dash._label("", 24, dash.AMBER)
	titles.add_child(_mode)
	top.add_child(titles)
	_clock = dash._label("30:00", 84, dash.TEXT, false, dash.BOLD)
	top.add_child(_clock)

	var mid := HBoxContainer.new()
	mid.size_flags_vertical = SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 20)
	col.add_child(mid)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 20)
	mid.add_child(left)
	_now = _section(left, "ON SCREEN NOW", 26, dash.TEXT)

	var vote := VBoxContainer.new()
	vote.add_theme_constant_override("separation", 10)
	vote.add_child(dash._label("VOTE COUNTS  ·  type each option's count, then close the vote", 22, dash.DIM))
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 8)
	vote.add_child(_rows)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 16)
	_note = dash._label("", 22, dash.AMBER, true, dash.SANS)
	_note.size_flags_horizontal = SIZE_EXPAND_FILL
	foot.add_child(_note)
	foot.add_child(_button("CLOSE VOTE  [ENTER]", dash.submit_counts, dash.GREEN))
	vote.add_child(foot)
	_vote_panel = dash._panel(vote)
	left.add_child(_vote_panel)
	_next = _section(left, "COMING NEXT", 24, dash.TEXT)

	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 640
	right.add_theme_constant_override("separation", 14)
	mid.add_child(right)
	right.add_child(dash._label("AUDIENCE SCREEN", 22, dash.DIM))
	var preview := TextureRect.new()
	preview.texture = dash.get_viewport().get_texture()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.custom_minimum_size = Vector2(640, 360)
	right.add_child(preview)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 8)
	for s: String in dash.STATUS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(20, 20)
		dot.size_flags_vertical = SIZE_SHRINK_CENTER
		_lights[s] = dot
		row.add_child(dot)
		row.add_child(dash._label(s, 22, dash.TEXT, false, dash.SANS))
		grid.add_child(row)
	right.add_child(grid)
	_state = dash._label("", 22, dash.AMBER, true)
	right.add_child(_state)

	# the action bar: what the next press does, then one button per action
	var bar := VBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	var does := HBoxContainer.new()
	does.add_child(dash._label("NEXT DOES   ", 24, dash.DIM))
	_hint = dash._label("", 26, dash.GREEN, true, dash.SANS)
	_hint.size_flags_horizontal = SIZE_EXPAND_FILL
	does.add_child(_hint)
	bar.add_child(does)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	buttons.add_child(_button("◀  BACK  [←]", dash.act.bind("back")))
	var go := _button("NEXT  ▶   [SPACE]", dash.act.bind("next"), dash.GREEN)
	go.size_flags_horizontal = SIZE_EXPAND_FILL
	buttons.add_child(go)
	_pause = _button("", dash.act.bind("pause"))
	buttons.add_child(_pause)
	buttons.add_child(_button("JUMP CLOCK  [F]", dash.act.bind("jump")))
	buttons.add_child(_button("START TABLE TALK  [T]", dash.act.bind("talk"), dash.AMBER))
	buttons.add_child(_button("REPLAY SOUND  [R]", dash.act.bind("sound")))
	buttons.add_child(_button("FULLSCREEN  [F11]", dash.act.bind("fullscreen")))
	_auto = _button("", dash.act.bind("auto"))
	buttons.add_child(_auto)
	bar.add_child(buttons)
	var zoom_row := HBoxContainer.new()  # camera distance, live: left pulls back, right pushes in
	zoom_row.add_theme_constant_override("separation", 16)
	zoom_row.add_child(dash._label("CAMERA   FARTHER", 22, dash.DIM))
	var zoom := HSlider.new()
	zoom.min_value = -2.0
	zoom.max_value = 2.0
	zoom.step = 0.05
	zoom.value = dash.zoom
	zoom.focus_mode = FOCUS_NONE  # arrow keys stay with the show
	zoom.size_flags_horizontal = SIZE_EXPAND_FILL
	zoom.size_flags_vertical = SIZE_SHRINK_CENTER
	zoom.custom_minimum_size.y = 40
	zoom.value_changed.connect(func(v: float) -> void: dash.zoom = v)
	zoom_row.add_child(zoom)
	zoom_row.add_child(dash._label("CLOSER", 22, dash.DIM))
	zoom_row.add_child(_button("RESET", func() -> void: zoom.value = 0.0))
	bar.add_child(zoom_row)
	var bar_panel: Control = dash._panel(bar)
	col.add_child(bar_panel)
	col.move_child(bar_panel, 1)  # under the header, so it is always on screen
	dash.type_scale = audience_scale


func _process(_delta: float) -> void:
	_mode.text = "NOT VISIBLE TO THE AUDIENCE   ·   %s%s" % [
		"AUTOPLAY" if dash.auto else "OPERATOR IN CONTROL", "   ·   CLOCK PAUSED" if dash.paused else ""]
	_clock.text = dash.clock.text
	_clock.add_theme_color_override("font_color", dash.AMBER if dash.paused else dash.TEXT)
	_pause.text = "RESUME CLOCK  [P]" if dash.paused else "PAUSE CLOCK  [P]"
	_auto.text = "AUTOPLAY ON  [D]" if dash.auto else "AUTOPLAY OFF  [D]"
	var b: Dictionary = dash.beats[dash.i]
	_now.text = "%d of %d   ·   %s\n%s" % [dash.i + 1, dash.beats.size(), dash.describe(b), dash.screen.to_upper()]
	_hint.text = dash.hint()
	_vote()
	var upcoming: Dictionary = dash._peek()
	_next.text = dash.describe(upcoming) if not upcoming.is_empty() else "Nothing: this is the last screen."
	if upcoming.has("at"):
		var wait: float = upcoming.at - dash._elapsed()
		_next.text += "\nDue at %s on the clock, %s" % [_mmss(dash.show_length - upcoming.at),
			"in " + _mmss(wait) if wait > 0.0 else "now"]
		if upcoming.type == "inject":
			_next.text += "   ·   displays automatically"
	for s: String in dash.STATUS:
		_lights[s].color = dash.LEVEL.get(dash.state.get(s, ""), dash.LINE)
	_state.text = "AT-RISK CHOICES  %d  (2 or more = partial ending)\nDAYS LOST  %d" % [dash.at_risk, dash.days]


## The count boxes: built when a vote opens, kept in step with keys typed on the show.
func _vote() -> void:
	_vote_panel.visible = dash.screen == "vote"
	_now.get_parent().get_parent().visible = not _vote_panel.visible  # the vote panel already shows the question
	if not _vote_panel.visible:
		return
	var b: Dictionary = dash.beats[dash.i]
	if _vote_for != dash.i:
		_vote_for = dash.i
		for c in _rows.get_children():
			c.queue_free()
		_boxes.clear()
		_carry.clear()
		var audience_scale: float = dash.type_scale  # built at console size, like _ready()
		dash.type_scale = 1.0
		for n in b.options.size():
			_rows.add_child(_option_row(n, b.options[n].text))
		dash.type_scale = audience_scale
	var typing := _boxes.any(func(e: LineEdit) -> bool: return e.has_focus())
	if not typing:  # counts typed with the keyboard on the show screen fill the boxes
		var parts: PackedStringArray = dash.entry.split(" ", false)
		for n in _boxes.size():
			_boxes[n].text = parts[n] if n < parts.size() else ""
	for n in _carry.size():
		_carry[n].visible = n in dash._tied
	_note.text = dash.entry_note + ("  Or click CARRIES." if not dash._tied.is_empty() else "")


func _option_row(n: int, text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(dash._label("ABCDE"[n], 30, dash.ACCENT, false, dash.BOLD))
	var words: Label = dash._label(text, 22, dash.TEXT, true, dash.SANS)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(words)
	var box := LineEdit.new()
	box.custom_minimum_size = Vector2(130, 0)
	box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.placeholder_text = "0"
	box.max_length = 5
	box.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	box.add_theme_font_size_override("font_size", 30)
	box.add_theme_color_override("font_color", dash.TEXT)
	box.add_theme_stylebox_override("normal", _style(dash.BG, dash.LINE))
	box.add_theme_stylebox_override("focus", _style(dash.BG, dash.ACCENT))
	box.text_changed.connect(func(_t: String) -> void: _boxes_to_entry())
	box.text_submitted.connect(func(_t: String) -> void:
		if n + 1 < _boxes.size():
			_boxes[n + 1].grab_focus()  # ENTER moves down the list; on the last box it closes the vote
		else:
			get_viewport().gui_release_focus()
			dash.submit_counts())
	_boxes.append(box)
	row.add_child(box)
	var carry := _button("CARRIES", func() -> void: dash.close_vote(dash._counts, n), dash.AMBER)
	carry.visible = false  # shown only on a tie, on the tied options
	_carry.append(carry)
	row.add_child(carry)
	return row


## ponytail: an empty box in the middle closes up the counts; the dashboard then reports
## the wrong number of counts, so nothing is lost, but the operator has to fill the gap.
func _boxes_to_entry() -> void:
	var counts := []
	for e in _boxes:
		if e.text.strip_edges() != "":
			counts.append(str(e.text.to_int()))
	dash.entry = " ".join(counts)
	dash.entry_note = ""
	dash._tied.clear()


func _button(text: String, on_press: Callable, color: Color = Color()) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = FOCUS_NONE  # SPACE must always mean "next", never "press the last button clicked"
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_font_override("font", dash.BOLD)
	var edge: Color = dash.LINE if color == Color() else color
	b.add_theme_color_override("font_color", dash.TEXT if color == Color() else color)
	b.add_theme_color_override("font_hover_color", dash.TEXT)
	b.add_theme_stylebox_override("normal", _style(dash.PANEL, edge))
	b.add_theme_stylebox_override("hover", _style(dash.LINE, edge))
	b.add_theme_stylebox_override("pressed", _style(dash.BG, dash.TEXT))
	b.pressed.connect(on_press)
	return b


func _style(fill: Color, edge: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = dash._flat(fill)
	sb.border_color = edge
	sb.set_border_width_all(2)
	sb.set_content_margin_all(14)
	return sb


func _unhandled_key_input(event: InputEvent) -> void:
	dash._unhandled_key_input(event)  # the console window has focus on a second screen


func _section(parent: Control, title: String, size: int, color: Color) -> Label:
	var box := VBoxContainer.new()
	box.add_child(dash._label(title, 22, dash.DIM))
	var body: Label = dash._label("", size, color, true, dash.SANS)
	box.add_child(body)
	parent.add_child(dash._panel(box))
	return body


func _mmss(seconds: float) -> String:
	return "%02d:%02d" % [floori(seconds / 60.0), int(seconds) % 60]
