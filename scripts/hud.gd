extends CanvasLayer
## Health, mana, potions and the "you died" screen.

const Windows := preload("res://scripts/windows.gd")
const AbilityBar := preload("res://scripts/ability_bar.gd")

var hero: Node3D
var _health_bar: ProgressBar
var _mana_bar: ProgressBar
var _health_potion: ProgressBar
var _mana_potion: ProgressBar
var _death_screen: ColorRect
var _message: Label
var _message_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # the menus work while the game is paused
	var red := Color(0.75, 0.12, 0.14)
	var blue := Color(0.16, 0.34, 0.85)
	_health_bar = _bar(red, Control.PRESET_BOTTOM_LEFT, Rect2(40, -76, 360, 36))
	_mana_bar = _bar(blue, Control.PRESET_BOTTOM_RIGHT, Rect2(-400, -76, 360, 36))
	_health_potion = _potion(red, "1", -74)
	_mana_potion = _potion(blue, "2", 10)

	var ability_bar := AbilityBar.new()
	ability_bar.hero = hero
	add_child(ability_bar)

	var windows := Windows.new()
	windows.hero = hero
	add_child(windows)

	var hint := _label("F  pick up      G  gems      C  equipment", 17)
	hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hint.offset_top = 14
	hint.offset_bottom = 40
	hint.modulate.a = 0.6
	add_child(hint)
	_message = _label("", 24)
	_message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message.offset_top = 46
	_message.offset_bottom = 82
	add_child(_message)
	Gems.message.connect(_show_message)

	if not Gems.title_shown:
		Gems.title_shown = true
		_show_title()

	_death_screen = ColorRect.new()
	_death_screen.color = Color(0.08, 0.0, 0.0, 0.65)
	_death_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_screen.visible = false
	add_child(_death_screen)
	_death_screen.add_child(_label("You died\nPress R to try again", 52))


func _process(_delta: float) -> void:
	_fill(_health_bar, hero.health, hero.max_health())
	_fill(_mana_bar, hero.mana, hero.max_mana())
	_mana_bar.modulate = Color(2.2, 1.4, 1.4) if hero.no_mana_left > 0.0 else Color.WHITE
	_fill_potion(_health_potion, hero.health_potions)
	_fill_potion(_mana_potion, hero.mana_potions)
	_death_screen.visible = hero.is_dead()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
		var full := get_window().mode == Window.MODE_FULLSCREEN
		get_window().mode = Window.MODE_MAXIMIZED if full else Window.MODE_FULLSCREEN
	if hero.is_dead() and event is InputEventKey and event.pressed and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()


## The name of the game, only when it starts.
func _show_title() -> void:
	var title := _label("INFINITE PATH\nof the Diabolic Exile", 58)
	title.offset_bottom = -330
	title.add_theme_color_override("font_color", Color(0.95, 0.8, 0.5))
	title.add_theme_color_override("font_outline_color", Color(0.12, 0.02, 0.02))
	title.add_theme_constant_override("outline_size", 14)
	add_child(title)
	var tween := title.create_tween()
	tween.tween_property(title, "modulate:a", 0.0, 1.2).set_delay(2.5)
	tween.tween_callback(title.queue_free)


func _show_message(text: String) -> void:
	_message.text = text
	_message.modulate.a = 1.0
	if _message_tween:
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.5).set_delay(1.6)


func _fill(bar: ProgressBar, value: float, most: float) -> void:
	bar.max_value = most
	bar.value = value
	bar.get_child(0).text = "%d / %d" % [ceili(value), roundi(most)]


## Fills up like a flask. It looks faded when there is not enough for a drink.
func _fill_potion(bar: ProgressBar, uses: float) -> void:
	bar.max_value = Tuning.potion_uses
	bar.value = uses
	bar.modulate.a = 1.0 if uses >= 1.0 else 0.5


func _bar(color: Color, corner: Control.LayoutPreset, area: Rect2) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.step = 0.0
	bar.set_anchors_preset(corner)
	bar.offset_left = area.position.x
	bar.offset_top = area.position.y
	bar.offset_right = area.end.x
	bar.offset_bottom = area.end.y
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _box(Color(0.06, 0.05, 0.07, 0.85)))
	bar.add_theme_stylebox_override("fill", _box(color))
	bar.add_child(_label("", 20))
	add_child(bar)
	return bar


func _potion(color: Color, key: String, left: float) -> ProgressBar:
	var bar := _bar(color, Control.PRESET_CENTER_BOTTOM, Rect2(left, -110, 64, 70))
	bar.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
	var key_label := _label(key, 18)
	key_label.offset_top = 74
	key_label.offset_bottom = 28
	bar.add_child(key_label)
	return bar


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
