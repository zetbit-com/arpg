extends PanelContainer
## A small box with text next to what the mouse points at. Lines are [text, color].

var _list: VBoxContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.05, 0.08, 0.97)
	box.border_color = Color(0.6, 0.5, 0.3)
	box.set_border_width_all(1)
	box.set_corner_radius_all(5)
	box.set_content_margin_all(14)
	add_theme_stylebox_override("panel", box)
	_list = VBoxContainer.new()
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override("separation", 3)
	add_child(_list)
	visible = false


## Shows the lines above the given button, below it when there is no room,
## or beside a window.
func show_for(button: Control, lines: Array, beside: Control = null) -> void:
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	for i in lines.size():
		var label := Label.new()
		label.text = lines[i][0]
		label.add_theme_font_size_override("font_size", 21 if i == 0 else 16)
		label.add_theme_color_override("font_color", lines[i][1])
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 360
		_list.add_child(label)
	visible = true
	reset_size()
	var spot := button.global_position
	var screen := get_viewport_rect().size
	if beside:
		# Next to a whole window, so it does not cover what is in it.
		position.x = beside.global_position.x + beside.size.x + 8
		position.y = clampf(spot.y, 10, screen.y - size.y - 10)
		return
	position.x = clampf(spot.x, 10, screen.x - size.x - 10)
	position.y = spot.y - size.y - 10
	if position.y < 10:
		position.y = minf(spot.y + button.size.y + 10, screen.y - size.y - 10)


func hide_for(_button: Control = null) -> void:
	visible = false
