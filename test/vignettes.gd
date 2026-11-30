extends ColorRect
## Check (SuspiciousChestStudios): every result vignette named in story.json, in
## show order and looping. Run this scene after adding or changing one; an id
## with no matching function fails the assert in fx/vignette.gd.

const Dashboard := preload("res://ui/dashboard.gd")
const Vignette := preload("res://fx/vignette.gd")


func _ready() -> void:
	color = Dashboard.BG
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.set_anchors_and_offsets_preset(PRESET_CENTER)
	grid.grow_horizontal = GROW_DIRECTION_BOTH
	grid.grow_vertical = GROW_DIRECTION_BOTH
	add_child(grid)
	var seen := []
	for beat: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://story.json")).beats:
		for option: Dictionary in beat.get("options", []):
			if option.has("vignette") and option.vignette not in seen:
				seen.append(option.vignette)
				var cell := VBoxContainer.new()
				cell.add_child(Vignette.view(option.vignette, 228))
				var label := Label.new()
				label.text = "%s  ·  %s" % [beat.id, option.vignette]
				label.add_theme_font_override("font", Dashboard.BOLD)
				label.add_theme_color_override("font_color", Dashboard.DIM)
				cell.add_child(label)
				grid.add_child(cell)
