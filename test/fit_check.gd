extends Node
## Fit check: renders every screen of story.json (each option's result, each "when" variant,
## the longest partial ending) and prints any whose content is taller or wider than 1920x1080.
## Run: Godot_v4.7.2-stable_win64_console.exe --path . res://test/fit_check.tscn

const Dashboard := preload("res://ui/dashboard.gd")
var d: Control
var bad := 0
var shrunk := 0


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	AudioServer.set_bus_mute(0, true)  # it flips through every screen; its cues stack into a squeal
	d = Dashboard.new()
	add_child(d)
	await _frames()
	var trials: Array = []
	for b: Dictionary in d.beats:
		for o: Dictionary in b.get("options", []):
			if o.has("trial"):
				trials.append(o.trial)
	trials.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	for n in d.beats.size():
		var b: Dictionary = d.beats[n]
		d.i = n
		if b.type in ["call", "title"]:
			continue
		if b.type == "poll":
			d._vote(b)
			await _check("%d vote" % n)
			for w in b.options.size():
				if not b.options[w].has("happened"):
					continue
				d._win = w
				d._consequence()
				await _check("%d option %s" % [n, "ABCDE"[w]])
			continue
		if b.type == "ending":
			d.at_risk = 2
			d.trial_lines = trials.slice(0, 3)
		var variants: Array = [{}]
		for f: String in b.get("when", {}):
			variants.append({f: true, "soured": f != "soured" and b.when.has("soured")})
		for v: Dictionary in variants:
			d.flags = v
			d._enter(b)
			await _check("%d %s %s" % [n, b.type, v.keys()])
	print("FIT CHECK: %d screen(s) overflow, %d shrunk to fit" % [bad, shrunk])
	get_tree().quit(1 if bad else 0)


func _check(what: String) -> void:
	await _frames()
	var col: Control = d.stage.get_parent().get_parent()  # header + stage panel
	var need := col.get_combined_minimum_size()
	var room := Vector2(1920, 1080) - Vector2(96, 96)
	if d.fit_steps > 0:
		shrunk += 1
		print("SHRUNK %s: %d step(s), %d%% of full size" % [what, d.fit_steps, roundi(100 * pow(0.94, d.fit_steps))])
	if need.y > room.y or need.x > room.x:
		bad += 1
		print("OVERFLOW %s: needs %dx%d, has %dx%d" % [what, need.x, need.y, room.x, room.y])


func _frames() -> void:
	for k in 15:  # long enough for the dashboard's own fit pass to settle
		await get_tree().process_frame
