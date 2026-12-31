extends Control
## The gem menu (G) and the bag (C). The game is paused while they are open.

const CELL := 62.0

var hero: Node3D
var _skills_open := false
var _bag_open := false
var _cutting := -1            # bag slot of the raw gem being cut, -1 = none
var _left: PanelContainer
var _right: PanelContainer
var _info: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Gems.changed.connect(_refresh_later)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo) or hero.is_dead():
		return
	match event.physical_keycode:
		KEY_G:
			var open := not _skills_open
			_show(open, open)
		KEY_C: _show(_skills_open and not _bag_open, not _bag_open)
		KEY_ESCAPE: _show(false, false)


func _show(skills: bool, bag: bool) -> void:
	_skills_open = skills
	_bag_open = bag
	_cutting = -1
	get_tree().paused = skills or bag
	_rebuild()


func _refresh_later() -> void:
	if _skills_open or _bag_open:
		_rebuild.call_deferred()


func _rebuild() -> void:
	for panel: Control in [_left, _right]:
		if panel:
			panel.queue_free()
	_left = null
	_right = null
	if _cutting >= 0:
		_left = _panel(Vector2(60, 90), "What should this gem become?")
		_fill_cutting(_left.get_child(0))
	elif _skills_open:
		_left = _panel(Vector2(60, 90), "Skill gems")
		_fill_skills(_left.get_child(0))
	if _bag_open:
		_right = _panel(Vector2(size.x - 8 * (CELL + 6) - 90, 90), "Bag")
		_fill_bag(_right.get_child(0))


# --- Left side: socketed gems ---

func _fill_skills(list: VBoxContainer) -> void:
	for i in Gems.skill_slots.size():
		var skill: Dictionary = Gems.skill_slots[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		list.add_child(row)
		if skill.is_empty():
			row.add_child(_gem_button(Color.TRANSPARENT, 72))
			row.add_child(_text("Empty skill slot", 18, Color(0.5, 0.5, 0.55)))
			continue
		var gem := _gem_button(Gems.SKILLS[skill.id].color, 72)
		gem.pressed.connect(Gems.unsocket_skill.bind(i))
		row.add_child(gem)
		var middle := VBoxContainer.new()
		middle.custom_minimum_size.x = 330
		row.add_child(middle)
		middle.add_child(_text("%s, level %d" % [Gems.SKILLS[skill.id].name, skill.level], 22))
		middle.add_child(_text(_stats_text(skill.id), 16, Color(0.75, 0.75, 0.8)))
		for socket in Gems.SUPPORT_SOCKETS:
			var id: String = skill.supports[socket]
			var color: Color = Gems.SUPPORTS[id].color if id != "" else Color.TRANSPARENT
			var button := _gem_button(color, 56)
			if id != "":
				button.pressed.connect(Gems.unsocket_support.bind(i, socket))
				button.mouse_entered.connect(_describe_support.bind(id))
			else:
				button.pressed.connect(Gems.choose.bind(i))
				if i == Gems.chosen:
					_gold_border(button)
			row.add_child(button)
	list.add_child(_text("Click a gem in the bag to socket it. Click a socketed gem to take it out.\nSupports go into the spell with the gold sockets. Click an empty socket to choose another spell.",
			16, Color(0.6, 0.6, 0.65)))


func _stats_text(id: String) -> String:
	var stats := Gems.spell_stats(id)
	var text := "%d damage" % roundi(stats.damage)
	if stats.projectiles > 1:
		text += " x %d" % stats.projectiles
	if stats.jumps > 0:
		text += ", hits up to %d" % (stats.jumps + 1)
	return text + ", %d mana, %.1f casts/s" % [ceili(stats.mana), 1.0 / stats.time]


# --- Left side: cutting a raw gem ---

func _fill_cutting(list: VBoxContainer) -> void:
	var raw: Dictionary = Gems.bag[_cutting]
	if raw.kind == "raw_skill":
		for id: String in Gems.SKILLS:
			var owned := Gems.socketed_skill(id)
			var text := "%s\nMake a new level %d gem" % [Gems.SKILLS[id].name, raw.level]
			var useless := false
			if not owned.is_empty():
				useless = owned.level >= raw.level
				text = "%s\n" % Gems.SKILLS[id].name + (
						"Yours is already level %d" % owned.level if useless
						else "Raise yours from level %d to %d" % [owned.level, raw.level])
			_add_choice(list, text, Gems.SKILLS[id].color, useless, Gems.cut_skill.bind(_cutting, id))
	else:
		for id: String in Gems.SUPPORTS:
			_add_choice(list, "%s   (for %s)\n%s" % [Gems.SUPPORTS[id].name, Gems.works_with(id), Gems.support_text(id)],
					Gems.SUPPORTS[id].color, false, Gems.cut_support.bind(_cutting, id))
	_add_choice(list, "Back", Color.WHITE, false, Callable())


func _add_choice(list: VBoxContainer, text: String, color: Color, off: bool, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.disabled = off
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.x = 560
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", color.lightened(0.35))
	button.pressed.connect(func() -> void:
		if action.is_valid():
			action.call()
		_cutting = -1
		_rebuild.call_deferred())
	list.add_child(button)


# --- Right side: the bag ---

func _fill_bag(list: VBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	list.add_child(grid)
	_info = _text("Point at a gem to see what it does.", 17, Color(0.8, 0.8, 0.85))
	_info.custom_minimum_size = Vector2(8 * (CELL + 6) - 6, 78)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(_info)
	for i in Gems.bag.size():
		var item: Dictionary = Gems.bag[i]
		if item.is_empty():
			grid.add_child(_gem_button(Color.TRANSPARENT, CELL))
			continue
		var raw: bool = item.kind.begins_with("raw")
		var button := _gem_button(Gems.item_color(item), CELL, raw)
		if item.count > 1:
			button.text = str(item.count)
		button.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
		button.mouse_entered.connect(_describe.bind(item, _info))
		button.pressed.connect(_use_item.bind(i))
		grid.add_child(button)


func _describe(item: Dictionary, info: Label) -> void:
	info.text = Gems.item_name(item) + "\n" + Gems.item_text(item)


func _describe_support(id: String) -> void:
	if _info:
		_info.text = Gems.SUPPORTS[id].name + "\n" + Gems.support_text(id) + " Click to take it out."


func _gold_border(button: Button) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		var box: StyleBoxFlat = button.get_theme_stylebox(state)
		box.border_color = Color(0.95, 0.78, 0.3)
		box.set_border_width_all(2)


func _use_item(slot: int) -> void:
	if Gems.bag[slot].kind.begins_with("raw"):
		_cutting = slot
	else:
		_cutting = -1
		_skills_open = true
		Gems.socket_from_bag(slot)
	_rebuild.call_deferred()


# --- Building blocks ---

func _panel(spot: Vector2, title: String) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.09, 0.12, 0.96)
	box.border_color = Color(0.35, 0.32, 0.25)
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", box)
	panel.position = spot
	add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	panel.add_child(list)
	list.add_child(_text(title, 28))
	return panel


func _text(text: String, font_size: int, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## A square socket. Raw gems are drawn rough, cut gems as a bright diamond.
func _gem_button(color: Color, side: float, raw := false) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(side, side)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.16, 0.16, 0.2) if state == "normal" else Color(0.26, 0.26, 0.32)
		box.border_color = Color(0.38, 0.36, 0.32)
		box.set_border_width_all(1)
		box.set_corner_radius_all(4)
		box.content_margin_right = 5
		button.add_theme_stylebox_override(state, box)
	button.add_theme_font_size_override("font_size", 18)
	if color.a > 0.0:
		button.draw.connect(func() -> void:
			var c := Vector2(side, side) / 2.0
			var r := side * 0.3
			var shape := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.8, 0), c + Vector2(0, r), c + Vector2(-r * 0.8, 0)])
			if raw:
				shape = PackedVector2Array([c + Vector2(-r * 0.5, -r * 0.8), c + Vector2(r * 0.6, -r * 0.6),
						c + Vector2(r * 0.8, r * 0.4), c + Vector2(0, r * 0.8), c + Vector2(-r * 0.8, r * 0.3)])
			button.draw_colored_polygon(shape, color.darkened(0.15))
			button.draw_line(shape[0], c, color.lightened(0.5), 2.0, true)
			button.draw_line(shape[1], c, color.lightened(0.3), 2.0, true)
			button.draw_line(shape[3], c, color.lightened(0.3), 2.0, true))
	return button
