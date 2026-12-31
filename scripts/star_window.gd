extends "res://scripts/map_window.gd"
## Star levels (K): after the highest level every new level gives a star point, without end.


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func _build() -> void:
	for old in get_children():
		remove_child(old)
		old.queue_free()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := _panel(Color(0.06, 0.07, 0.13, 0.98), Color(0.45, 0.58, 0.95), 26)
	center.add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 9)
	panel.add_child(list)
	list.add_child(_text("Star Level %d" % Progress.stars, 34, Color(0.80, 0.88, 1.0), true))
	var left := Progress.stars_left()
	list.add_child(_text("%d point%s left" % [left, "" if left == 1 else "s"], 21, Color(0.65, 1.0, 0.65) if left > 0 else GREY, true))
	list.add_child(_text("After level %d you go on collecting experience. Each star level gives one point, and there is no end." % Tuning.max_level, 16, GREY, true))
	for id: String in Tuning.stars:
		var star: Dictionary = Tuning.stars[id]
		var have: int = Progress.star_points.get(id, 0)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		list.add_child(row)
		var title := _text(star.name, 20, Color.WHITE)
		title.custom_minimum_size.x = 260
		row.add_child(title)
		var full: bool = star.has("most") and have >= star.most
		var gives := _text("+%s%s" % [String.num(have * star.gives.values()[0], 1).trim_suffix(".0"), star.unit] + ("  (all)" if full else ""), 20, GOLD if have > 0 else GREY)
		gives.custom_minimum_size.x = 170
		row.add_child(gives)
		for step: int in [1, 10]:
			var button := _button("+%d" % step, Color(0.20, 0.27, 0.50), 19)
			button.custom_minimum_size = Vector2(74, 42)
			button.disabled = left <= 0 or full
			button.pressed.connect(func() -> void:
				Progress.spend_stars(id, step)
				Sound.play("socket")
				_build.call_deferred())
			row.add_child(button)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	list.add_child(row)
	var back := _button("Take all points back (free)", Color(0.22, 0.18, 0.24), 18)
	back.custom_minimum_size.x = 270
	back.disabled = Progress.star_points.is_empty()
	back.pressed.connect(func() -> void:
		Progress.take_stars_back()
		_build.call_deferred())
	row.add_child(back)
	var button := _button("Close", Color(0.13, 0.25, 0.42), 20)
	button.custom_minimum_size.x = 180
	button.pressed.connect(func() -> void: close.call())
	row.add_child(button)
