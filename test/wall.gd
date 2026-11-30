extends Control
## Set dressing for the command centre's side screens (SuspiciousChestStudios).
## Shapes only, no readable text: a network map, a scrolling feed, activity bars
## and two clocks. Drawn a few times a second by test/room.gd.

const BG := Color("070b13")
const LINE := Color("2c3b55")
const BLUE := Color("4c7fd0")
const PAPER := Color("e8e4d8")
const AMBER := Color("ffb020")

var mode := "map"  # map, feed, bars, clocks
var t := 0.0


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	draw_rect(Rect2(0, 0, size.x, 26), LINE)  # title bar
	call("_" + mode)


func _map() -> void:  # a dot grid with a few live nodes and links between them
	for x in 24:
		for y in 12:
			draw_circle(Vector2(30 + x * 25, 60 + y * 24), 2, LINE)
	var nodes: Array[Vector2] = [Vector2(155, 180), Vector2(380, 132), Vector2(430, 204), Vector2(530, 156), Vector2(255, 276)]
	for n in nodes.size():
		draw_line(nodes[0], nodes[n], BLUE if n != 1 else AMBER, 2)
		draw_circle(nodes[n], 6 + 3 * sin(t * 2 + n), AMBER if n < 2 else PAPER)


func _feed() -> void:  # lines of "text" scrolling upward
	var rng := RandomNumberGenerator.new()
	var first := int(t * 1.5)
	for row in 13:
		rng.seed = first + row
		var y := 44 + row * 24
		draw_rect(Rect2(20, y, 60, 10), LINE)
		draw_rect(Rect2(95, y, rng.randi_range(120, 500), 10), AMBER if rng.randf() < 0.12 else BLUE)


func _bars() -> void:  # activity over time
	for n in 28:
		var h := 40 + 220 * absf(sin(n * 0.7 + t * 0.4) * cos(n * 0.23))
		draw_rect(Rect2(24 + n * 21, size.y - 20 - h, 14, h), BLUE if n % 9 else PAPER)


func _clocks() -> void:  # two time zones: here and our partners'
	for n in 2:
		var c := Vector2(170 + n * 300, 195)
		draw_arc(c, 105, 0, TAU, 48, LINE, 4)
		var minutes := t / 60.0 + 40 + n * 360  # the second clock runs six hours ahead
		draw_line(c, c + Vector2.from_angle(minutes / 60.0 * TAU - PI / 2) * 90, PAPER, 4)
		draw_line(c, c + Vector2.from_angle(minutes / 720.0 * TAU - PI / 2) * 55, BLUE if n == 0 else AMBER, 6)
