extends Control
## The settings tool: all numbers of config/game.cfg, with what they mean. Changes are saved at once into config/changes.cfg.
## Opened with settings.bat (its own window, a running game takes the changes at once) or with F2 in the game.
## Only for the owner: it is not in a release.

const GOLD := Color(1.0, 0.82, 0.40)
const GREY := Color(0.62, 0.62, 0.68)
const LEVELS := ["level 1", "10", "20", "30", "40", "50", "60"]
const MOST := 120      # rows shown at once when searching

var close := Callable()       # empty in its own window
var _section := ""
var _search := ""
var _only_changed := false
var _open_parts := {}         # paths that are unfolded
var _sections_list: VBoxContainer
var _rows: VBoxContainer
var _title: Label
var _count: Label
var _scroll: ScrollContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not close.is_valid():
		get_window().title = "Settings of the game"
		get_window().mode = Window.MODE_MAXIMIZED
	var back := ColorRect.new()
	back.color = Color(0.075, 0.08, 0.10, 1.0 if not close.is_valid() else 0.97)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	margin.add_child(page)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	page.add_child(top)
	_text(top, "Settings of the game", 28, GOLD)
	var search := LineEdit.new()
	search.placeholder_text = "Search, for example: loot, boss health, fireball"
	search.custom_minimum_size = Vector2(430, 40)
	search.add_theme_font_size_override("font_size", 18)
	search.clear_button_enabled = true
	search.text_changed.connect(func(text: String) -> void:
		_search = text.strip_edges().to_lower()
		_fill())
	top.add_child(search)
	_button(top, "Only changed", func() -> void:
		_only_changed = not _only_changed
		_fill_sections()
		_fill()).toggle_mode = true
	_count = _text(top, "", 17, GREY)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(top, "Reset everything", _ask_reset)
	if close.is_valid():
		_button(top, "Close  (F2)", func() -> void: close.call())

	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 18)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(halves)
	var left := ScrollContainer.new()
	left.custom_minimum_size.x = 300
	left.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	halves.add_child(left)
	_sections_list = VBoxContainer.new()
	_sections_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sections_list.add_theme_constant_override("separation", 3)
	left.add_child(_sections_list)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(right)
	_title = _text(right, "", 23, Color.WHITE)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 5)
	_scroll.add_child(_rows)
	_text(page, "Saved at once, and a running game takes it. What is made with a map (monsters, size, chests) changes in the next map.   Gold = changed by you.   0.25 = 25%", 15, GREY)
	_section = "Loot: how much drops"
	_fill_sections()
	_fill()


func _ask_reset() -> void:
	var ask := ConfirmationDialog.new()
	ask.title = "Reset everything"
	ask.dialog_text = "Take back all %d changes?" % Tuning.changes.size()
	ask.ok_button_text = "Yes, reset"
	ask.confirmed.connect(func() -> void:
		Tuning.reset_all()
		_fill_sections()
		_fill())
	add_child(ask)
	ask.popup_centered()


func _changes_in(path: String) -> int:
	return Tuning.changes.keys().filter(func(one: String) -> bool: return one == path or one.begins_with(path + "/")).size()


func _fill_sections() -> void:
	for old in _sections_list.get_children():
		old.queue_free()
	for section: String in Tuning.sections:
		var changed := 0
		for key: String in Tuning.sections[section]:
			changed += _changes_in(key)
		if _only_changed and changed == 0:
			continue
		var button := _button(_sections_list, section + ("   (%d)" % changed if changed > 0 else ""), func() -> void:
			_section = section
			_search = ""
			_scroll.scroll_vertical = 0
			_fill_sections()
			_fill(), section == _section)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if changed > 0:
			button.add_theme_color_override("font_color", GOLD)
	_count.text = "%d changed" % Tuning.changes.size()


# --- The rows ---

func _fill() -> void:
	for old in _rows.get_children():
		old.queue_free()
	if _search != "":
		_title.text = "Found for \"%s\"" % _search
		var found: Array[String] = []
		for section: String in Tuning.sections:
			for key: String in Tuning.sections[section]:
				_find(key, section.to_lower(), found)
		for path in found.slice(0, MOST):
			_row(path, 0, true)
		if found.is_empty():
			_text(_rows, "Nothing found.", 18, GREY)
		elif found.size() > MOST:
			_text(_rows, "... and %d more. Search for something more exact." % (found.size() - MOST), 16, GREY)
		return
	_title.text = _section
	for key: String in Tuning.sections.get(_section, []):
		if not _only_changed or _changes_in(key) > 0:
			_row(key, 0)


## All words must be in the path, the explanation or the name of the section. Goes into lists with names, like skills.
func _find(path: String, around: String, found: Array[String]) -> void:
	var value: Variant = Tuning.now(path)
	var words: String = around + " " + _nice(path) + " " + Tuning.notes.get(path, "").to_lower()
	var all := Array(_search.split(" ", false)).all(func(word: String) -> bool: return word in words)
	if all and (not _only_changed or _changes_in(path) > 0):
		found.append(path)
		return
	if value is Dictionary:
		for key: Variant in value:
			_find(path + "/" + str(key), words, found)


func _nice(path: String) -> String:
	return path.replace("/", " > ").replace("_", " ").to_lower()


## whole: the whole path as the name, for search results.
func _row(path: String, deep: int, whole := false) -> void:
	var value: Variant = Tuning.now(path)
	var changed := _changes_in(path) > 0
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.17, 0.15, 0.10) if changed else Color(0.115, 0.12, 0.145)
	box.set_corner_radius_all(4)
	box.content_margin_left = 12 + deep * 26
	box.content_margin_right = 12
	box.content_margin_top = 5
	box.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", box)
	_rows.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	var title := (_nice(path) if whole else path.get_file().replace("_", " ")).capitalize() if not whole else _nice(path)
	if value is Dictionary and value.get("name", "") is String and value.get("name", "") != "" and not whole:
		title = value.name
	if path.get_slice("/", path.get_slice_count("/") - 2) in ["tier_from_level", "curses_from"]:
		title = ("Tier " if path.begins_with("tier") else "From depth ") + path.get_file()
	_text(words, title, 18, GOLD if changed else Color.WHITE)
	var note: String = Tuning.notes.get(path, "")
	if value is Dictionary and value.has("about") and path != "classes":
		note = str(value.about).replace("\n", " ")
	if note != "":
		var label := _text(words, note, 14, GREY)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_editor(row, path, value, deep)
	if changed:
		var old: Variant = Tuning.first(path)
		var button := _button(row, "Reset" if old is Array or old is Dictionary else "Back to %s" % _short(old), func() -> void:
			for one: String in Tuning.changes.keys():
				if one == path or one.begins_with(path + "/"):
					Tuning.reset(one)
			_fill_sections()
			_fill())
		button.add_theme_color_override("font_color", GOLD)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if value is Dictionary and _open_parts.has(path):
		for key: Variant in value:
			if not _only_changed or _changes_in(path + "/" + str(key)) > 0:
				_row(path + "/" + str(key), deep + 1)
	elif value is Array and _open_parts.has(path):
		for i: int in value.size():
			_row(path + "/" + str(i), deep + 1)


func _short(value: Variant) -> String:
	return String.num(value, 4).trim_suffix(".0") if value is float else str(value)


func _editor(row: HBoxContainer, path: String, value: Variant, deep: int) -> void:
	match typeof(value):
		TYPE_INT, TYPE_FLOAT: _number(row, path, value, 130)
		TYPE_BOOL:
			var box := CheckBox.new()
			box.button_pressed = value
			box.toggled.connect(func(on: bool) -> void: _give(path, on))
			row.add_child(box)
		TYPE_STRING:
			var line := LineEdit.new()
			line.text = value.replace("\n", "\\n")
			line.custom_minimum_size = Vector2(300 if value.length() < 30 else 560, 34)
			line.add_theme_font_size_override("font_size", 16)
			var done := func() -> void:
				if line.text.replace("\\n", "\n") != Tuning.now(path):
					_give(path, line.text.replace("\\n", "\n"))
			line.text_submitted.connect(func(_text_now: String) -> void: done.call())
			line.focus_exited.connect(done)
			row.add_child(line)
		TYPE_COLOR:
			var pick := ColorPickerButton.new()
			pick.color = value
			pick.custom_minimum_size = Vector2(90, 32)
			pick.popup_closed.connect(func() -> void:
				if pick.color != Tuning.now(path):
					_give(path, pick.color))
			row.add_child(pick)
		TYPE_ARRAY:
			if value.size() <= 7 and value.all(func(one: Variant) -> bool: return one is float or one is int):
				var per_level: bool = value.size() == 7 and not path.ends_with("values")
				for i: int in value.size():
					var place := VBoxContainer.new()
					place.add_theme_constant_override("separation", 0)
					row.add_child(place)
					if per_level or path.ends_with("values"):
						_text(place, LEVELS[i] if per_level else "T%d" % (7 - i), 12, GREY)
					_number(place, path + "/" + str(i), value[i], 84)
			else:
				_fold(row, path, "%d entries" % value.size())
		TYPE_DICTIONARY:
			_fold(row, path, "%d entries" % value.size())


func _fold(row: HBoxContainer, path: String, text: String) -> void:
	var open := _open_parts.has(path)
	var button := _button(row, ("Hide" if open else "Show  ") + ("" if open else text), func() -> void:
		if open:
			_open_parts.erase(path)
		else:
			_open_parts[path] = true
		_fill())
	button.custom_minimum_size.x = 150
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _number(row: Control, path: String, value: Variant, wide: float) -> void:
	var spin := SpinBox.new()
	spin.allow_greater = true
	spin.allow_lesser = true
	spin.max_value = 1000000
	spin.min_value = -1000000
	spin.step = 1.0 if value is int else 0.0001
	spin.custom_arrow_step = 1.0 if value is int else _arrow_step(absf(Tuning.first(path)))
	spin.value = value
	spin.custom_minimum_size = Vector2(wide, 34)
	spin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	spin.select_all_on_focus = true
	spin.get_line_edit().add_theme_font_size_override("font_size", 17)
	if Tuning.changes.has(path):
		spin.get_line_edit().add_theme_color_override("font_color", GOLD)
	spin.value_changed.connect(func(now: float) -> void: _give(path, now))
	row.add_child(spin)


## The little arrows change a number by about a twentieth.
func _arrow_step(value: float) -> float:
	if value <= 0.0:
		return 0.05
	return maxf(pow(10.0, floorf(log(value) / log(10.0)) - 1.0) * 0.5, 0.0005)


func _give(path: String, value: Variant) -> void:
	Tuning.change(path, value)
	_fill_sections()
	_later()


var _waiting := false

## The rows are drawn again when the mouse button is up, or holding an arrow would stop after one step.
func _later() -> void:
	if _waiting:
		return
	_waiting = true
	while Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		await get_tree().process_frame
	await get_tree().create_timer(0.1).timeout
	_waiting = false
	var at := _scroll.scroll_vertical
	_fill()
	await get_tree().process_frame
	_scroll.scroll_vertical = at


# --- Parts ---

func _text(place: Control, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	place.add_child(label)
	return label


func _button(place: Control, text: String, action: Callable, lit := false) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 34
	button.add_theme_font_size_override("font_size", 16)
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		var color := Color(0.30, 0.25, 0.13) if lit or state == "pressed" else Color(0.16, 0.17, 0.21)
		box.bg_color = color.lightened(0.10) if state == "hover" else color
		box.set_corner_radius_all(4)
		box.content_margin_left = 12
		box.content_margin_right = 12
		button.add_theme_stylebox_override(state, box)
	button.pressed.connect(action)
	place.add_child(button)
	return button
