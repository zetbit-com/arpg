extends CanvasLayer
## Health bar and the "you died" screen.

var hero: Node3D
var _health_bar: ProgressBar
var _health_text: Label
var _death_screen: ColorRect


func _ready() -> void:
	_health_bar = ProgressBar.new()
	_health_bar.show_percentage = false
	_health_bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_health_bar.offset_left = 40
	_health_bar.offset_right = 400
	_health_bar.offset_top = -76
	_health_bar.offset_bottom = -40
	_health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health_bar.add_theme_stylebox_override("background", _box(Color(0.06, 0.05, 0.07, 0.85)))
	_health_bar.add_theme_stylebox_override("fill", _box(Color(0.75, 0.12, 0.14)))
	add_child(_health_bar)

	_health_text = _label("", 20)
	_health_bar.add_child(_health_text)

	_death_screen = ColorRect.new()
	_death_screen.color = Color(0.08, 0.0, 0.0, 0.65)
	_death_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_screen.visible = false
	add_child(_death_screen)
	_death_screen.add_child(_label("You died\nPress R to try again", 52))


func _process(_delta: float) -> void:
	_health_bar.max_value = Tuning.hero_health
	_health_bar.value = hero.health
	_health_text.text = "%d / %d" % [ceili(hero.health), roundi(Tuning.hero_health)]
	_death_screen.visible = hero.is_dead()


func _unhandled_input(event: InputEvent) -> void:
	if hero.is_dead() and event is InputEventKey and event.pressed and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _box(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(6)
	return box
