extends ColorRect
## The start screen with the characters, and the game menu with Escape. The game is paused meanwhile.
## At the start all pages sit in the frame on the right, with the character at the fire beside it (start_scene.gd).

const Updater := preload("res://scripts/updater.gd")
const StartScene := preload("res://scripts/start_scene.gd")
const BRONZE := Color(0.55, 0.43, 0.27)
const PALE := Color(0.90, 0.80, 0.60)

var windows: Control
var _list: VBoxContainer
var _title: Label
var _at_start := false
var _joining := false
var _center: CenterContainer
var _column: VBoxContainer
var _frame: Control          # the right side of the start screen
var _inside: MarginContainer
var _scene: TextureRect
var _play: Button
var _picked := ""            # the character that stands at the fire
var _world_of := ""          # the character this map was made for
var _serif := SystemFont.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.02, 0.02, 0.04, 0.8)
	_world_of = Save.current
	_serif.font_names = PackedStringArray(["Cinzel", "Trajan Pro", "Palatino Linotype", "Book Antiqua", "Georgia", "Times New Roman", "DejaVu Serif", "serif"])
	_center = CenterContainer.new()
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_center)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 40)
	_center.add_child(_column)
	_title = Label.new()
	_title.text = "INFINITE PATH\nof the Diabolic Exile"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_override("font", _serif)
	_title.add_theme_font_size_override("font_size", 58)
	_title.add_theme_color_override("font_color", Color(0.95, 0.8, 0.5))
	_title.add_theme_color_override("font_outline_color", Color(0.12, 0.02, 0.02))
	_title.add_theme_constant_override("outline_size", 14)
	_column.add_child(_title)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_list.custom_minimum_size.x = 420
	_list.add_theme_constant_override("separation", 12)
	_column.add_child(_list)
	var version := Label.new()
	version.text = "Version " + str(ProjectSettings.get_setting("application/config/version", "dev"))
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	version.add_theme_color_override("font_color", Color(0.6, 0.6, 0.65))
	version.z_index = 1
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


func _exit_tree() -> void:
	get_viewport().disable_3d = false


## Builds the start screen around the list, or takes it away again.
func _dress(start: bool) -> void:
	get_viewport().disable_3d = start
	if start == (_scene != null):
		return
	_list.get_parent().remove_child(_list)
	if not start:
		for one: Control in [_scene, _frame, _play]:
			one.queue_free()
		_scene = null
		_frame = null
		_column.add_child(_list)
		_list.custom_minimum_size.x = 420
		_list.add_theme_constant_override("separation", 12)
		_center.visible = true
		return
	_center.visible = false
	_scene = StartScene.new()
	add_child(_scene)
	move_child(_scene, 0)
	_frame = Control.new()
	_frame.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_frame.offset_left = -452
	_frame.draw.connect(_draw_frame)
	add_child(_frame)
	_inside = MarginContainer.new()
	_inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: Array in [["left", 30], ["right", 26], ["top", 132], ["bottom", 34]]:
		_inside.add_theme_constant_override("margin_" + side[0], side[1])
	_frame.add_child(_inside)
	_list.custom_minimum_size.x = 390
	_list.add_theme_constant_override("separation", 8)
	_inside.add_child(_list)
	_play = Button.new()
	_play.focus_mode = Control.FOCUS_NONE
	_play.flat = true
	_play.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_play.offset_left = 150
	_play.offset_right = 490
	_play.offset_top = -112
	_play.offset_bottom = -38
	for state: String in ["normal", "hover", "pressed"]:
		_play.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_play.draw.connect(_draw_play)
	_play.mouse_entered.connect(_play.queue_redraw)
	_play.mouse_exited.connect(_play.queue_redraw)
	_play.pressed.connect(func() -> void:
		Sound.play("socket")
		_play_as.call_deferred(_picked))
	add_child(_play)


# --- The look of the start screen ---

## Dark iron with bronze lines, and an arch with a rose window on top.
func _draw_frame() -> void:
	var size_now := _frame.size
	var left := 12.0
	_frame.draw_rect(Rect2(left, 112, size_now.x - left, size_now.y - 112), Color(0.025, 0.022, 0.025, 0.93))
	var arch := PackedVector2Array([Vector2(left, 112)])
	for i in 25:
		var t := i / 24.0
		arch.append(Vector2(left + (size_now.x - left) * t, 112 - sin(t * PI) * 104.0))
	arch.append(Vector2(size_now.x, 112))
	_frame.draw_colored_polygon(arch, Color(0.035, 0.03, 0.032, 0.95))
	_frame.draw_polyline(arch, BRONZE.darkened(0.45), 7.0, true)
	_frame.draw_polyline(arch, BRONZE, 2.0, true)
	_frame.draw_line(Vector2(left, 112), Vector2(size_now.x, 112), BRONZE.darkened(0.2), 3.0)
	for x: float in [left, left + 7.0]:
		_frame.draw_line(Vector2(x, 90), Vector2(x, size_now.y), BRONZE.darkened(0.5 if x == left else 0.15), 5.0 if x == left else 1.5)
	for y: float in [112.0, size_now.y * 0.5, size_now.y - 16.0]:    # knobs on the edge
		var at := Vector2(left + 3, y)
		_frame.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -13), at + Vector2(9, 0), at + Vector2(0, 13), at + Vector2(-9, 0)]), BRONZE)
		_frame.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6), at + Vector2(4, 0), at + Vector2(0, 6), at + Vector2(-4, 0)]), Color(0.9, 0.5, 0.2))
	var middle := (left + size_now.x) / 2.0
	for side: float in [-1.0, 1.0]:    # tracery
		for k in 3:
			_frame.draw_arc(Vector2(middle + side * (96.0 + k * 34.0), 112), 34.0 - k * 6.0, PI, TAU, 20, BRONZE.darkened(0.35), 2.0, true)
	_frame.draw_string(_serif, Vector2(left, 72), "INFINITE PATH", HORIZONTAL_ALIGNMENT_CENTER, size_now.x - left, 30, Color(0.95, 0.80, 0.50))
	_frame.draw_string(_serif, Vector2(left, 98), "of the Diabolic Exile", HORIZONTAL_ALIGNMENT_CENTER, size_now.x - left, 19, Color(0.78, 0.60, 0.40))


## A long plate with points at both ends, and embers glowing in it.
func _draw_play() -> void:
	var s := _play.size
	var on := _play.is_hovered()
	var shape := func(grow: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-22 - grow, s.y / 2), Vector2(14, -grow), Vector2(s.x - 14, -grow), Vector2(s.x + 22 + grow, s.y / 2), Vector2(s.x - 14, s.y + grow), Vector2(14, s.y + grow)])
	_play.draw_colored_polygon(shape.call(6.0), Color(0.04, 0.03, 0.03))
	var low := Color(0.62, 0.22, 0.05) if on else Color(0.45, 0.15, 0.04)
	var high := Color(0.25, 0.09, 0.04) if on else Color(0.17, 0.07, 0.04)
	_play.draw_polygon(shape.call(0.0), PackedColorArray([high, high, high, high, low, low]))
	for i in 9:
		var x := s.x * (0.12 + 0.095 * i)
		_play.draw_line(Vector2(x, s.y - 6), Vector2(x + 14 * sin(i * 2.3), s.y - 14 - 9 * absf(sin(i * 1.7))), Color(1.0, 0.5, 0.15, 0.35), 2.0, true)
	var edge: PackedVector2Array = shape.call(3.0)
	edge.append(edge[0])
	_play.draw_polyline(edge, PALE if on else BRONZE.lightened(0.15), 2.5, true)
	for x: float in [s.x / 2.0]:
		for y: float in [-4.0, s.y + 4.0]:
			_play.draw_colored_polygon(PackedVector2Array([Vector2(x - 9, y), Vector2(x, y - 6), Vector2(x + 9, y), Vector2(x, y + 6)]), BRONZE.lightened(0.2))
	_play.draw_string(_serif, Vector2(0, s.y / 2 + 13), "PLAY", HORIZONTAL_ALIGNMENT_CENTER, s.x, 36, Color(1.0, 0.90, 0.68) if on else PALE)


func _iron_box(on: bool, press := false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.22, 0.15, 0.08) if on else Color(0.09, 0.075, 0.06)
	if press:
		box.bg_color = Color(0.05, 0.04, 0.035)
	box.border_color = BRONZE.lightened(0.25) if on else BRONZE.darkened(0.25)
	box.set_border_width_all(2)
	box.set_corner_radius_all(3)
	box.shadow_color = Color(0, 0, 0, 0.5)
	box.shadow_size = 3
	return box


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
	_dress(_at_start)
	if not _at_start:
		_show_main()
	elif Save.characters.is_empty():
		_show_create()
	else:
		_show_characters()


func _close() -> void:
	_at_start = false
	_dress(false)
	visible = false
	Net.menu_open = ""
	get_tree().paused = false


func _clear() -> void:
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()


## The menu of Escape. At the start this is the list of characters.
func _show_main() -> void:
	if _at_start:
		_show_characters()
		return
	_clear()
	_line(Save.title_of(Save.current), 22)
	_button("Continue", _close)
	_button("Play together", _show_together)
	_button("Options", _show_options)
	_button("Check for updates", _show_update)
	_button("Exit to character selection", _exit_to_characters)
	_button("Exit game", func() -> void: get_tree().quit())


## The map stays as it is: the same character can go on where he was.
func _exit_to_characters() -> void:
	Progress.save_now()
	_at_start = true
	if Net.online:
		Gems.title_shown = false
		Net.leave()
		return
	_open()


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
	if not Save.characters.has(_picked):
		_picked = Save.current if Save.characters.has(Save.current) else Save.characters.keys()[0]
	_stand_at_fire(_picked)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_child(scroll)
	var cards := VBoxContainer.new()
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 7)
	scroll.add_child(cards)
	cards.add_child(Control.new())    # room for the line around the first one
	for id: String in Save.characters:
		cards.add_child(_card(id))
	var row := _pair()
	var fresh := _make_button("CREATE", _show_create)
	fresh.disabled = Save.characters.size() >= Save.MAX_CHARACTERS
	row.add_child(fresh)
	row.add_child(_make_button("DELETE", func() -> void: _ask_delete(_picked)))
	row = _pair()
	row.add_child(_make_button("OPTIONS", _show_options))
	row.add_child(_make_button("PLAY TOGETHER", _show_together))
	row = _pair()
	row.add_child(_make_button("UPDATES", _show_update))
	row.add_child(_make_button("EXIT GAME", func() -> void: get_tree().quit()))


## Two buttons side by side.
func _pair() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.child_entered_tree.connect(func(one: Node) -> void:
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		one.custom_minimum_size.y = 42
		one.add_theme_font_size_override("font_size", 18))
	_list.add_child(row)
	return row


func _stand_at_fire(id: String) -> void:
	if _scene and Save.characters.has(id):
		_scene.show_hero(Save.characters[id]["class"], Save.weapon_of(id))
	if _play:
		_play.visible = true


## A character in the list: name, face, level and class, what he carries, and where he is.
func _card(id: String) -> Button:
	var one: Dictionary = Save.characters[id]
	var on := id == _picked
	var card := Button.new()
	card.focus_mode = Control.FOCUS_NONE
	card.custom_minimum_size = Vector2(0, 106)
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.13, 0.095, 0.06) if on else (Color(0.085, 0.07, 0.055) if state == "hover" else Color(0.05, 0.045, 0.045))
		box.border_color = Color(0.85, 0.62, 0.32) if on else BRONZE.darkened(0.5)
		box.set_border_width_all(2 if on else 1)
		card.add_theme_stylebox_override(state, box)
	card.pressed.connect(func() -> void:
		if _picked != id:
			Sound.play("socket")
			_picked = id
			_show_characters.call_deferred())
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.double_click and event.button_index == MOUSE_BUTTON_LEFT:
			_play_as.call_deferred(id))
	var bright := 1.0 if on else 0.68
	var strip := ColorRect.new()
	strip.color = Color(0.30, 0.20, 0.10, 0.75) if on else Color(0.16, 0.12, 0.08, 0.6)
	strip.position = Vector2(3, 3)
	strip.size = Vector2(384, 30)
	card.add_child(strip)
	_write(card, one.name, Vector2(12, 2), 23, PALE * Color(bright, bright, bright), true)
	var face := _portrait(id)
	face.position = Vector2(8, 37)
	face.modulate = Color(bright, bright, bright)
	card.add_child(face)
	_write(card, "Level %d %s" % [one.level, Tuning.classes[one["class"]].name], Vector2(86, 36), 18, Color(0.90, 0.52, 0.24) * Color(bright, bright, bright), true)
	var news: Dictionary = Save.news_of(id)
	_write(card, Gear.WEAPON_NAMES.get(Save.weapon_of(id), "") + ("" if news.depth <= 0 else "      Deepest map: %d" % news.depth), Vector2(86, 58), 16, Color(0.66, 0.62, 0.55) * Color(bright, bright, bright))
	_write(card, "Difficulty: " + Tuning.tiers[clampi(news.tier, 0, Tuning.tiers.size() - 1)].name, Vector2(86, 79), 16, Color(0.66, 0.66, 0.68) * Color(bright, bright, bright))
	for child in card.get_children():
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


func _write(on: Control, text: String, spot: Vector2, font_size: int, paint: Color, serif := false) -> void:
	var label := Label.new()
	label.text = text
	label.position = spot
	label.size = Vector2(376 - spot.x, font_size + 8)
	label.clip_text = true
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", paint)
	if serif:
		label.add_theme_font_override("font", _serif)
	on.add_child(label)


## The face of a character, drawn once.
func _portrait(id: String) -> Control:
	var hero_class: String = Save.characters[id]["class"]
	var view := SubViewport.new()
	view.size = Vector2i(128, 124)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var camera := Camera3D.new()
	camera.fov = 30.0
	camera.position = Vector3(0, 1.5, 2.1)
	view.add_child(camera)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(Tuning.classes[hero_class].color).darkened(0.72)
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.75, 0.72, 0.8)
	air.environment.ambient_light_energy = 0.5
	view.add_child(air)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-30, 35, 0)
	light.light_color = Color(1.0, 0.85, 0.65)
	light.light_energy = 1.0
	view.add_child(light)
	var bust: Node3D = StartScene.build_hero(hero_class, Save.weapon_of(id))
	bust.rotation_degrees.y = 180.0 + 20.0
	view.add_child(bust)
	var picture := TextureRect.new()
	picture.texture = view.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = Vector2(66, 64)
	picture.add_child(view)
	picture.draw.connect(func() -> void: picture.draw_rect(Rect2(Vector2.ZERO, picture.size), BRONZE, false, 2.0))
	return picture


func _play_as(id: String) -> void:
	if not Save.characters.has(id):
		return
	if id == Save.current and id == _world_of:
		_close()
		return
	if id != Save.current:
		Save.choose(id)
	Net.play()


func _ask_delete(id: String) -> void:
	_clear()
	_line("Delete %s?" % Save.title_of(id), 22)
	_line("Everything this character has is lost.", 18)
	_button("Yes, delete", func() -> void:
		Save.delete(id)
		if id == _world_of:
			_world_of = ""
		_picked = ""
		if Save.characters.is_empty():
			_show_create()
		else:
			_show_characters())
	_button("No, go back", _show_characters)


func _show_create() -> void:
	_clear()
	if _play:
		_play.visible = false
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
	row.columns = 2
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	_list.add_child(row)
	var about := Label.new()
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about.custom_minimum_size = Vector2(380, 78)
	about.add_theme_font_size_override("font_size", 18)
	about.text = Tuning.classes["mage"].about
	if _scene:
		_scene.show_hero("mage", "staff")
	var buttons := {}
	for id: String in Tuning.classes:
		var button := _make_button(Tuning.classes[id].name, func() -> void:
			picked[0] = id
			about.text = Tuning.classes[id].about
			if _scene:
				_scene.show_hero(id, Tuning.classes[id].weapon)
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
	_switch("Life bar above the character", Settings.health_above, func(on: bool) -> void:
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
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = _list.custom_minimum_size.x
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
	button.custom_minimum_size.y = 46 if _at_start else 58
	button.add_theme_font_size_override("font_size", 21 if _at_start else 26)
	button.add_theme_font_override("font", _serif)
	button.add_theme_color_override("font_color", PALE)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, _iron_box(state == "hover", state in ["pressed", "disabled"]))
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
