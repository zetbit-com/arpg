extends Control
## The window of the map device: choose a depth, then one of three maps. Each has curses with a reward.
## While levelling there are no depths (_depth 0), but monsters can be some levels above the hero (_extra).

const Themes := preload("res://scripts/themes.gd")
const GOLD := Color(1.0, 0.80, 0.36)
const GREY := Color(0.65, 0.64, 0.70)

var close: Callable
static var _depth := 0
static var _extra := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _levelling():
		_depth = 0
	elif _depth <= 0 or _depth > Progress.depth:
		_depth = Progress.depth
	_build()


func _levelling() -> bool:
	return Progress.level < Tuning.max_level


func _build() -> void:
	for old in get_children():
		remove_child(old)
		old.queue_free()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := _panel(Color(0.08, 0.07, 0.12, 0.97), Color(0.52, 0.40, 0.80), 26)
	center.add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 16)
	panel.add_child(list)
	list.add_child(_text("The Infinite Path", 34, Color(0.90, 0.82, 1.0), true))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	list.add_child(row)
	for step: int in [-1] if _levelling() else [-10, -1]:
		row.add_child(_step_button(step))
	var middle := VBoxContainer.new()
	middle.custom_minimum_size.x = 330
	row.add_child(middle)
	if _levelling():
		middle.add_child(_text("Level %d" % (Progress.level + _extra), 40, GOLD, true))
		middle.add_child(_text("Monsters like you" if _extra == 0 else "+%d levels:   +%d%% experience, better loot" % [_extra, roundi(_extra * Tuning.challenge_xp * 100.0)], 17, GREY, true))
	else:
		middle.add_child(_text("Depth %d" % _depth, 40, GOLD, true))
		middle.add_child(_text("Monster level %d      your deepest: %d" % [Tuning.max_level + _depth, Progress.depth], 17, GREY, true))
	for step: int in [1] if _levelling() else [1, 10]:
		row.add_child(_step_button(step))
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 18)
	list.add_child(cards)
	for i in 3:
		cards.add_child(_card(Net.offer(_depth, i)))
	var special := _button("The Gauntlet:   all six bosses, one after the other. Each one drops its loot.", Color(0.50, 0.14, 0.16), 19)
	special.pressed.connect(func() -> void:
		Net.open_map(_depth, {"seed": Net.offer(_depth, 0).seed + 77, "mods": ["gauntlet"]}, _extra)
		close.call())
	list.add_child(special)
	var hard := _button("Difficulty:   %s     (click to change)" % Tuning.tiers[Progress.tier].name, Color(0.20, 0.20, 0.26), 17)
	hard.custom_minimum_size.y = 38
	hard.tooltip_text = Tuning.tiers[Progress.tier].about
	hard.pressed.connect(func() -> void:
		Progress.choose_tier((Progress.tier + 1) % Tuning.tiers.size())
		_build.call_deferred())
	list.add_child(hard)
	list.add_child(_text("Press T in a map to come home. You can go back into it until you open another one.\nFrom level %d on there are endless maps here, deeper and deeper." % Tuning.max_level if _levelling() else "Defeat the boss of your deepest map to open the next depth. Deeper maps have better loot.\nPress T in a map to come home. You can go back into it until you open another one.", 16, GREY, true))
	var button := _button("Close", Color(0.13, 0.25, 0.42), 20)
	button.pressed.connect(func() -> void: close.call())
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size.x = 200
	list.add_child(button)


func _step_button(step: int) -> Button:
	var button := _button("%+d" % step, Color(0.22, 0.17, 0.34), 22)
	button.custom_minimum_size = Vector2(64, 58)
	button.disabled = (step < 0 and _depth <= 1) or (step > 0 and _depth >= Progress.depth)
	if _levelling():
		button.disabled = _extra + step < 0 or _extra + step > Tuning.challenge_most
	button.pressed.connect(func() -> void:
		Sound.play("socket")
		if _levelling():
			_extra = clampi(_extra + step, 0, Tuning.challenge_most)
		else:
			_depth = clampi(_depth + step, 1, Progress.depth)
		_build.call_deferred())
	return button


func _card(offer: Dictionary) -> Control:
	var look: Dictionary = Themes.ALL[Themes.of_seed(offer.seed)]
	var tint: Color = look.ground[1]
	var card := _panel(tint.darkened(0.72), tint.lightened(0.15), 18)
	card.custom_minimum_size = Vector2(330, 360)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	card.add_child(list)
	var picture := Control.new()
	picture.custom_minimum_size = Vector2(290, 74)
	picture.draw.connect(_draw_land.bind(picture, look))
	list.add_child(picture)
	list.add_child(_text(look.name, 23, Color(1.0, 0.93, 0.78), true))
	if offer.mods.is_empty():
		list.add_child(_text("A quiet map without a curse.", 17, GREY))
	for id: String in offer.mods:
		var curse: Dictionary = Tuning.map_curses[id]
		list.add_child(_text(curse.bad, 17, Color(1.0, 0.52, 0.42)))
		list.add_child(_text(curse.good, 17, Color(0.58, 0.95, 0.60)))
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_child(space)
	var button := _button("Open this map", Color(0.36, 0.22, 0.60), 21)
	button.pressed.connect(func() -> void:
		Net.open_map(_depth, offer, _extra)
		close.call())
	list.add_child(button)
	return card


## Hills in the colors of the map.
func _draw_land(on: Control, look: Dictionary) -> void:
	var size_now := on.size
	on.draw_rect(Rect2(Vector2.ZERO, size_now), look.sky.lightened(0.25))
	on.draw_circle(Vector2(size_now.x * 0.8, 22), 12.0, look.sun, true, -1.0, true)
	for layer: Array in [[0.45, look.wall_top[1], 0.021, 14.0], [0.62, look.wall_top[0], 0.034, 9.0], [0.78, look.ground[1], 0.015, 6.0]]:
		var hill := PackedVector2Array([Vector2(0, size_now.y)])
		for i in 30:
			var x := size_now.x * i / 29.0
			hill.append(Vector2(x, size_now.y * layer[0] + sin(x * layer[2] + layer[3]) * layer[3]))
		hill.append(size_now)
		on.draw_colored_polygon(hill, layer[1])


func _panel(color: Color, edge: Color, margin: int) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(9)
	box.set_content_margin_all(margin)
	panel.add_theme_stylebox_override("panel", box)
	return panel


func _button(text: String, color: Color, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 46
	button.add_theme_font_size_override("font_size", font_size)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color.lightened(0.15) if state == "hover" else (color.darkened(0.5) if state == "disabled" else color)
		box.border_color = color.lightened(0.35 if state != "disabled" else 0.0)
		box.set_border_width_all(1)
		box.set_corner_radius_all(6)
		button.add_theme_stylebox_override(state, box)
	return button


func _text(text: String, font_size: int, color: Color, centered := false) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label
