extends ColorRect
## The game menu: shown at the start, and with Escape. The game is paused meanwhile.

var windows: Control
var _list: VBoxContainer
var _title: Label
var _at_start := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.02, 0.02, 0.04, 0.8)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 40)
	center.add_child(column)
	_title = Label.new()
	_title.text = "INFINITE PATH\nof the Diabolic Exile"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 58)
	_title.add_theme_color_override("font_color", Color(0.95, 0.8, 0.5))
	_title.add_theme_color_override("font_outline_color", Color(0.12, 0.02, 0.02))
	_title.add_theme_constant_override("outline_size", 14)
	column.add_child(_title)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_list.custom_minimum_size.x = 420
	_list.add_theme_constant_override("separation", 12)
	column.add_child(_list)
	visible = false
	if not Gems.title_shown:
		Gems.title_shown = true
		_at_start = true
		_open()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or event.physical_keycode == KEY_F11:
		return
	if visible:
		get_viewport().set_input_as_handled()   # no other keys work behind the menu
		if event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE and not _at_start:
			_close()
	elif event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE and not windows.is_open():
		get_viewport().set_input_as_handled()
		_open()


func _open() -> void:
	visible = true
	get_tree().paused = true
	_show_main()


func _close() -> void:
	_at_start = false
	visible = false
	get_tree().paused = false


func _clear() -> void:
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()


func _show_main() -> void:
	_clear()
	_button("Play" if _at_start else "Continue", _close)
	if not _at_start:
		_button("New map", func() -> void:
			_close()
			get_tree().reload_current_scene())
	_button("Options", _show_options)
	_button("Exit game", func() -> void: get_tree().quit())


func _show_options() -> void:
	_clear()
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 22)
	label.text = "Sound volume: %d%%" % roundi(Settings.volume * 100)
	_list.add_child(label)
	var slider := HSlider.new()
	slider.max_value = 100
	slider.step = 5
	slider.value = Settings.volume * 100
	slider.custom_minimum_size.y = 32
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(value: float) -> void:
		Settings.volume = value / 100.0
		label.text = "Sound volume: %d%%" % roundi(value)
		Settings.save()
		Sound.play("pickup"))
	_list.add_child(slider)
	_switch("Full screen", Settings.full_screen, Settings.set_full_screen)
	_switch("Screen shake", Settings.shake, func(on: bool) -> void:
		Settings.shake = on
		Settings.save())
	_switch("Damage numbers", Settings.damage_numbers, func(on: bool) -> void:
		Settings.damage_numbers = on
		Settings.save())
	_switch("Health bar above the character", Settings.health_above, func(on: bool) -> void:
		Settings.health_above = on
		Settings.save())
	_switch("Mana bar above the character", Settings.mana_above, func(on: bool) -> void:
		Settings.mana_above = on
		Settings.save())
	_button("Start fresh from level 1", _ask_start_over)
	_button("Back", _show_main)


func _ask_start_over() -> void:
	_clear()
	var label := Label.new()
	label.text = "This deletes your level, gear, skills, gems and shards."
	label.add_theme_font_size_override("font_size", 22)
	_list.add_child(label)
	_button("Yes, delete everything", func() -> void:
		Gear.start_over()
		Progress.start_over()
		Gems.start_over()
		Skills.start_over()
		_close()
		get_tree().reload_current_scene())
	_button("No, go back", _show_options)


func _button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 58
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(func() -> void:
		Sound.play("socket")
		action.call_deferred())
	_list.add_child(button)


func _switch(text: String, on: bool, action: Callable) -> void:
	var switch := CheckButton.new()
	switch.text = text
	switch.button_pressed = on
	switch.focus_mode = Control.FOCUS_NONE
	switch.add_theme_font_size_override("font_size", 22)
	switch.toggled.connect(action)
	_list.add_child(switch)
