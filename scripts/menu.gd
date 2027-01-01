extends ColorRect
## The game menu: shown at the start, and with Escape. The game is paused meanwhile.

const Updater := preload("res://scripts/updater.gd")

var windows: Control
var _list: VBoxContainer
var _title: Label
var _at_start := false
var _joining := false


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
	var version := Label.new()
	version.text = "Version " + str(ProjectSettings.get_setting("application/config/version", "dev"))
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	version.add_theme_color_override("font_color", Color(0.6, 0.6, 0.65))
	add_child(version)
	Net.status.connect(_on_status)
	visible = false
	if not Gems.title_shown:
		Gems.title_shown = true
		_at_start = true
		_open()
	var updater := Updater.new()
	updater.at_start = func() -> bool: return _at_start and visible
	add_child(updater)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or event.physical_keycode == KEY_F11:
		return
	if visible:
		get_viewport().set_input_as_handled()   # no other keys work behind the menu
		if event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE and not _at_start and Save.current != "":
			_close()
	elif event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE and not windows.is_open():
		get_viewport().set_input_as_handled()
		_open()


func _open() -> void:
	visible = true
	Net.menu_open = "start" if _at_start else "menu"
	get_tree().paused = not Net.online
	if Save.current == "":
		_show_create()
	else:
		_show_main()


func _close() -> void:
	_at_start = false
	visible = false
	Net.menu_open = ""
	get_tree().paused = false


func _clear() -> void:
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()


func _show_main() -> void:
	_clear()
	_line(Save.title_of(Save.current), 22)
	_button("Play" if _at_start else "Continue", _close)
	if not Net.online:
		_button("Characters", _show_characters)
	_button("Play together", _show_together)
	if not _at_start and not Net.is_client():
		if Progress.level < Tuning.max_level:
			_button("New map", func() -> void:
				_close()
				Net.next_map())
		if not Net.at_home():
			_button("Hideout", func() -> void:
				_close()
				Net.go_home())
	if not Net.is_client():
		_button("Difficulty:  " + Tuning.tiers[Progress.tier].name, _show_tiers)
	_button("Options", _show_options)
	_button("Check for updates", _show_update)
	_button("Exit game", func() -> void: get_tree().quit())


# --- Difficulty ---

func _show_tiers() -> void:
	_clear()
	_line("How hard do you want it?", 26)
	_line("From the next map on. You can change it at any time.", 18)
	for i: int in Tuning.tiers.size():
		var button := _make_button(Tuning.tiers[i].name, func() -> void:
			Progress.choose_tier(i)
			_show_tiers())
		if i == Progress.tier:
			button.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
		_list.add_child(button)
		_line(Tuning.tiers[i].about, 16)
	_button("Back", _show_main)


# --- Updates ---

func _show_update() -> void:
	_clear()
	_line("Your version: " + Updater.version(), 22)
	_line("Looking for updates ...", 26)
	var answer: Label = _list.get_child(1)
	_button("Back", _show_main)
	var updater := Updater.new()   # goes away together with this page
	updater.by_hand = true
	answer.add_child(updater)
	var found: Dictionary = await updater.ask()
	if not is_instance_valid(answer) or answer.is_queued_for_deletion():
		return   # went back meanwhile
	if found.has("error"):
		answer.text = found.error
	elif not Updater.can_update():
		answer.text = "The newest release is %s" % found.tag.trim_prefix("v")
		_line("This game was started from its source files.\nIt gets new things with git, not with this button.", 18)
		_list.move_child(_list.get_child(-1), 2)
	elif not found.has("asset"):
		answer.text = "You have the newest version"
	else:
		answer.text = "Version %s is out!" % found.tag.trim_prefix("v")
		answer.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
		updater.reparent(self)     # it covers the whole screen now
		var button := _make_button("Update and restart", func() -> void:
			if is_instance_valid(updater):
				updater.install(found.asset)
			else:
				_show_update())   # it was skipped after a failed download
		button.tree_exiting.connect(updater.queue_free)
		_list.add_child(button)
		_list.move_child(button, 2)


# --- Characters ---

func _show_characters() -> void:
	_clear()
	_line("Choose a character", 26)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 12)
	scroll.add_child(rows)
	for id: String in Save.characters:
		var row := HBoxContainer.new()
		rows.add_child(row)
		var pick := _make_button(Save.title_of(id), _play_as.bind(id))
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.add_theme_font_size_override("font_size", 22)
		if id == Save.current:
			pick.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
		row.add_child(pick)
		var bin := _make_button("Delete", _ask_delete.bind(id))
		bin.add_theme_font_size_override("font_size", 16)
		row.add_child(bin)
	scroll.custom_minimum_size.y = minf(rows.get_combined_minimum_size().y, 480.0)
	if Save.characters.size() < Save.MAX_CHARACTERS:
		_button("New character", _show_create)
	if Save.current != "":
		_button("Back", _show_main)


func _play_as(id: String) -> void:
	if id == Save.current:
		_close()
		return
	Save.choose(id)
	Net.next_map()


func _ask_delete(id: String) -> void:
	_clear()
	_line("Delete %s?" % Save.title_of(id), 24)
	_line("Everything this character has is lost.", 20)
	_button("Yes, delete", func() -> void:
		var was_playing := id == Save.current
		Save.delete(id)
		if Save.current == "":
			_at_start = true
			_show_create()
		elif was_playing:
			Gems.title_shown = false   # back to the start menu, with another character
			Net.next_map()
		else:
			_show_characters())
	_button("No, go back", _show_characters)


func _show_create() -> void:
	_clear()
	_line("New character", 26)
	var box := LineEdit.new()
	box.placeholder_text = "Name"
	box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.max_length = 16
	box.add_theme_font_size_override("font_size", 30)
	_list.add_child(box)
	box.grab_focus.call_deferred()
	var picked := ["mage"]   # a list, so the buttons below can change it
	var row := GridContainer.new()
	row.columns = 3
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	_list.add_child(row)
	var about := Label.new()
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about.custom_minimum_size = Vector2(420, 60)
	about.add_theme_font_size_override("font_size", 18)
	about.text = Tuning.classes["mage"].about
	var buttons := {}
	for id: String in Tuning.classes:
		var button := _make_button(Tuning.classes[id].name, func() -> void:
			picked[0] = id
			about.text = Tuning.classes[id].about
			for other: String in buttons:
				buttons[other].add_theme_color_override("font_color", Color(1.0, 0.85, 0.4) if other == id else Color(0.6, 0.6, 0.65)))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4) if id == "mage" else Color(0.6, 0.6, 0.65))
		buttons[id] = button
		row.add_child(button)
	_list.add_child(about)
	var start := func() -> void:
		var typed := box.text.strip_edges()
		if typed == "":
			about.text = "Type a name first"
			return
		Save.create(typed, picked[0])
		Net.next_map()
	box.text_submitted.connect(func(_text: String) -> void: start.call())
	_button("Create and play", start)
	if not Save.characters.is_empty():
		_button("Back", _show_characters)


func _show_options() -> void:
	_clear()
	_slider("Sound volume", Settings.volume, func(value: float) -> void:
		Settings.volume = value
		Settings.save()
		Sound.play("pickup"))
	_slider("Music volume", Settings.music, func(value: float) -> void:
		Settings.music = value
		Settings.save())
	_button("Gear on the ground:  " + ["everything", "blue and better", "only rare and better"][Settings.loot_shown], func() -> void:
		Settings.loot_shown = (Settings.loot_shown + 1) % 3
		Settings.save()
		_show_options())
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
	if not Net.online:
		_button("Start fresh from level 1", _ask_start_over)
	_button("Back", _show_main)


func _slider(text: String, value: float, changed: Callable) -> void:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 22)
	label.text = "%s: %d%%" % [text, roundi(value * 100)]
	_list.add_child(label)
	var slider := HSlider.new()
	slider.max_value = 100
	slider.step = 5
	slider.value = value * 100
	slider.custom_minimum_size.y = 32
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(now: float) -> void:
		label.text = "%s: %d%%" % [text, roundi(now)]
		changed.call(now / 100.0))
	_list.add_child(slider)


func _show_together() -> void:
	_clear()
	if Net.online:
		if Net.hosting:
			_line("Your code:", 22)
			_line(Net.code, 60)
			_line("Players: %d" % Net.player_count(), 22)
		else:
			_line("You are in the game of another player", 22)
		_button("Continue", _close)
		_button("Leave the game", Net.leave)
		return
	_button("Host", func() -> void:
		if Net.host():
			_at_start = false
			_show_together())
	_button("Join", _show_join)
	_line("For now this works on one PC and in your home network.", 18)
	_button("Back", _show_main)


func _show_join() -> void:
	_clear()
	_line("Type the code of the host:", 22)
	var box := LineEdit.new()
	box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.max_length = 15
	box.add_theme_font_size_override("font_size", 40)
	_list.add_child(box)
	box.grab_focus.call_deferred()
	var try := func() -> void:
		if not _joining:
			_joining = true
			await Net.join(box.text)
			_joining = false
	box.text_submitted.connect(func(_text: String) -> void: try.call())
	_button("Join", try)
	_line("", 20)
	_button("Back", _show_together)


func _on_status(text: String) -> void:
	var lines := _list.get_children().filter(func(child: Node) -> bool: return child is Label)
	if visible and not lines.is_empty():
		lines[-1].text = text


func _line(text: String, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	_list.add_child(label)


func _ask_start_over() -> void:
	_clear()
	var label := Label.new()
	label.text = "This deletes the level, skill tree, gear, skills, gems and shards of this character."
	label.add_theme_font_size_override("font_size", 22)
	_list.add_child(label)
	_button("Yes, delete everything", func() -> void:
		Gear.start_over()
		Progress.start_over()
		Gems.start_over()
		Skills.start_over()
		Passives.start_over()
		_close()
		Net.next_map())
	_button("No, go back", _show_options)


func _button(text: String, action: Callable) -> void:
	_list.add_child(_make_button(text, action))


func _make_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 58
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(func() -> void:
		Sound.play("socket")
		action.call_deferred())
	return button


func _switch(text: String, on: bool, action: Callable) -> void:
	var switch := CheckButton.new()
	switch.text = text
	switch.button_pressed = on
	switch.focus_mode = Control.FOCUS_NONE
	switch.add_theme_font_size_override("font_size", 22)
	switch.toggled.connect(action)
	_list.add_child(switch)
