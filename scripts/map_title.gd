extends Control
## The name of the map: big on the screen for a moment when you enter, and small above the minimap.
## Below the minimap: the time of day of this computer.

var map_name := ""
var _big: Control
var _small: Label
var _clock: Label
var _started := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mark := "   Depth %d" % Net.trip.depth if Net.trip.depth > 0 else ("   +%d" % Net.challenge if Net.challenge > 0 else "")
	if Net.trip.get("tier", 0) > 0 and not Net.at_home():
		mark += "   " + Tuning.tiers[Net.trip.tier].name
	_small = _text(map_name + mark, 18, Color(0.96, 0.88, 0.68))
	_small.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_small.offset_left = -480
	_small.offset_right = -24
	_small.offset_top = 12
	_small.offset_bottom = 40
	_small.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_small)
	_clock = _text("", 18, Color(0.88, 0.88, 0.93))
	_clock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_clock.offset_left = -254
	_clock.offset_right = -24
	_clock.offset_top = 278   # the minimap ends at 274
	_clock.offset_bottom = 304
	add_child(_clock)
	# The curses of an endgame map, below the clock.
	for i: int in Net.trip.mods.size():
		var curse := _text(Tuning.map_curses[Net.trip.mods[i]].bad, 15, Color(1.0, 0.62, 0.50))
		curse.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		curse.offset_left = -360
		curse.offset_right = -24
		curse.offset_top = 306 + i * 21
		curse.offset_bottom = 328 + i * 21
		curse.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(curse)


## Waits until no menu is open, so it is not missed behind the start menu.
func _process(_delta: float) -> void:
	_small.visible = Net.menu_open == ""
	_clock.visible = _small.visible
	var now := Time.get_time_dict_from_system()
	_clock.text = "%02d:%02d" % [now.hour, now.minute]
	if _started or Net.menu_open != "":
		return
	_started = true
	_show_big()


func _show_big() -> void:
	_big = Control.new()
	_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_big.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_big.position.y = size.y * 0.24
	add_child(_big)
	var title := _text(map_name, 64, Color(1.0, 0.92, 0.72))
	title.position = Vector2(-600, -50)
	title.size = Vector2(1200, 90)
	title.pivot_offset = title.size / 2.0
	_big.add_child(title)
	var about := "Monster level %d" % Net.map_level + ("   (+%d)" % Net.challenge if Net.challenge > 0 else "")
	if Net.at_home():
		about = "The map device is waiting"
	elif Net.trip.depth > 0:
		about = "Depth %d      Monster level %d" % [Net.trip.depth, Net.map_level]
	var level := _text(about, 22,
			Color(1.0, 0.6, 0.4) if Net.challenge > 0 else Color(0.85, 0.85, 0.9))
	level.position = Vector2(-600, 62)
	level.size = Vector2(1200, 30)
	_big.add_child(level)
	# Two golden lines that grow out of the middle.
	var lines := Control.new()
	lines.position.y = 50
	lines.scale.x = 0.0
	lines.draw.connect(func() -> void:
		var gold := Color(0.95, 0.75, 0.35)
		for side: float in [-1.0, 1.0]:
			lines.draw_polygon(PackedVector2Array([Vector2(14 * side, -1.5), Vector2(330 * side, 0), Vector2(14 * side, 1.5)]),
					PackedColorArray([gold, Color(gold, 0.0), gold]))
		lines.draw_colored_polygon(PackedVector2Array([Vector2(0, -7), Vector2(7, 0), Vector2(0, 7), Vector2(-7, 0)]), gold))
	_big.add_child(lines)
	title.modulate.a = 0.0
	title.scale = Vector2.ONE * 1.12
	level.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_interval(0.3)
	tween.tween_property(title, "modulate:a", 1.0, 0.9)
	tween.parallel().tween_property(title, "scale", Vector2.ONE, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(lines, "scale:x", 1.0, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(level, "modulate:a", 1.0, 0.7).set_delay(0.5)
	tween.tween_interval(1.3)
	tween.tween_property(_big, "modulate:a", 0.0, 1.1)
	tween.tween_callback(_big.queue_free)


func _text(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.05, 0.9))
	label.add_theme_constant_override("outline_size", 6 if font_size < 40 else 16)
	return label
