extends Control
## The screen of the skill tree (P). Drag to look around, mouse wheel to zoom.
## Left click takes a node, and the way to it. Right click gives it back. Both are free.

const GREY := Color(0.62, 0.62, 0.67)
const GOLD := Color(1.0, 0.80, 0.36)
const SIZES := {"small": 17.0, "big": 29.0, "key": 38.0, "start": 44.0}
const FOUND := Color(1.0, 0.35, 0.9)   # no other color of the tree is pink
const PANEL := 330.0          # width of the list on the left

var tooltip: Control
var close: Callable
static var _look := Vector2.INF    # the place in the middle of the screen, remembered while the game runs
static var _zoom := 0.8
static var _search := ""

var _hovered := ""
var _found := {}                   # nodes that fit the search
var _found_text: Label
var _box: LineEdit
var _way: Array[String] = []       # what a click would take
var _falls: Array[String] = []     # what a right click would give back
var _dragging := false
var _moved := 0.0
var _time := 0.0
var _points: Label
var _list: VBoxContainer
var _stars: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	if _look == Vector2.INF:
		_look = Passives.nodes[Passives.my_start()].at * 1.55
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i in 260:
		_stars.append([Vector2(dice.randf_range(-1900, 1900), dice.randf_range(-1900, 1900)), dice.randf_range(0.8, 2.4), dice.randf()])
	_build_panel()
	Passives.changed.connect(_refresh)
	_refresh()


func _build_panel() -> void:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.06, 0.06, 0.09, 0.93)
	box.border_color = Color(0.35, 0.32, 0.25)
	box.border_width_right = 2
	box.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", box)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	panel.custom_minimum_size.x = PANEL
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	column.add_child(_text("Skill tree", 30, Color.WHITE))
	_points = _text("", 22, GOLD)
	column.add_child(_points)
	_box = LineEdit.new()
	_box.placeholder_text = "Search:  fire, minion, chain ..."
	_box.text = _search
	_box.clear_button_enabled = true
	_box.custom_minimum_size.y = 40
	_box.add_theme_font_size_override("font_size", 18)
	_box.text_changed.connect(_look_for)
	_box.text_submitted.connect(func(_text: String) -> void: _box.release_focus())
	column.add_child(_box)
	_found_text = _text("", 16, FOUND)
	column.add_child(_found_text)
	_look_for(_search)
	column.add_child(HSeparator.new())
	column.add_child(_text("Your tree gives", 17, GREY))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	column.add_child(_text("Left click: take\nRight click: give back (free)\nDrag: move      Wheel: zoom", 15, GREY))
	column.add_child(_button("Give back everything", Color(0.35, 0.16, 0.12), func() -> void:
		Passives.start_over()
		Sound.play("cut")))
	column.add_child(_button("Close  (P)", Color(0.13, 0.25, 0.42), func() -> void: close.call()))


func _button(text: String, color: Color, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 42
	button.add_theme_font_size_override("font_size", 18)
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color if state == "normal" else color.lightened(0.15)
		box.border_color = color.lightened(0.4)
		box.set_border_width_all(1)
		box.set_corner_radius_all(5)
		button.add_theme_stylebox_override(state, box)
	button.pressed.connect(action)
	return button


func _text(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = PANEL - 50
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _refresh() -> void:
	var left := Passives.points_left()
	_points.text = "%d point%s left   (%d used)" % [left, "" if left == 1 else "s", Passives.taken.size()]
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	for stat: String in Passives.Texts.TEXT:
		if Passives.sums().get(stat, 0.0) != 0.0:
			_list.add_child(_text(Passives.stat_text(stat, Passives.sums()[stat]), 16, Color(0.80, 0.86, 1.0)))
	for id: String in Passives.taken:
		if Passives.nodes[id].rule != "":
			_list.add_child(_text("%s: %s" % [Passives.nodes[id].name, Passives.nodes[id].rule.replace("\n", " ")], 15, GOLD))
	if Passives.taken.is_empty():
		_list.add_child(_text("Nothing yet. Start at the glowing nodes next to your class.", 16, GREY))
	_point_at(_hovered)


# --- Search ---

## Every word must be somewhere in the name, the numbers or the rule of a node.
func _look_for(text: String) -> void:
	_search = text
	_found = {}
	var words := text.strip_edges().to_lower().split(" ", false)
	_found_text.visible = not words.is_empty()
	if words.is_empty():
		return
	for id: String in Passives.nodes:
		var node: Dictionary = Passives.nodes[id]
		var all: String = node.name + " " + node.rule
		for stat: String in node.stats:
			all += " " + Passives.stat_text(stat, node.stats[stat])
		all = all.to_lower()
		var fits := true
		for word in words:
			fits = fits and word in all
		if fits:
			_found[id] = true
	_found_text.text = "%d found" % _found.size() if not _found.is_empty() else "Nothing found"


## Also easy to see when the whole tree is on the screen.
func _draw_found() -> void:
	for id: String in _found:
		var spot := _on_screen(Passives.nodes[id].at)
		var r := maxf(SIZES[Passives.nodes[id].kind] * _zoom * 1.55, 13.0) + 2.0 * sin(_time * 4.0)
		draw_circle(spot, r, Color(FOUND, 0.16), true, -1.0, true)
		draw_arc(spot, r, 0, TAU, 40, Color(0.05, 0.0, 0.05, 0.8), 7.0, true)
		draw_arc(spot, r, 0, TAU, 40, FOUND, 3.5, true)


# --- Mouse ---

func _middle() -> Vector2:
	return Vector2(PANEL + (size.x - PANEL) / 2.0, size.y / 2.0)


func _on_screen(at: Vector2) -> Vector2:
	return (at - _look) * _zoom + _middle()


func _node_at(spot: Vector2) -> String:
	var place := (spot - _middle()) / _zoom + _look
	for id: String in Passives.nodes:
		if Passives.nodes[id].at.distance_to(place) < SIZES[Passives.nodes[id].kind] + 5.0:
			return id
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _dragging:
			_moved += event.relative.length()
			if _moved > 6.0:
				_look -= event.relative / _zoom
				_look = _look.clampf(-1450.0 - Passives.OUT, 1450.0 + Passives.OUT)
		else:
			_point_at(_node_at(event.position))
	elif event is InputEventMouseButton:
		_box.release_focus()   # keys work for the game again
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_dragging = true
				_moved = 0.0
			else:
				_dragging = false
				if _moved <= 6.0:
					_click(_node_at(event.position))
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			var id := _node_at(event.position)
			if id != "" and Passives.give_back(id):
				Sound.play("cut")
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			# The place under the mouse stays under the mouse.
			var before: Vector2 = (event.position - _middle()) / _zoom + _look
			_zoom = clampf(_zoom * (1.13 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.13), 0.16, 1.7)
			_look = before - (event.position - _middle()) / _zoom


func _click(id: String) -> void:
	if id == "" or Passives.owns(id):
		return
	Sound.play("socket" if Passives.take(id) else "no_mana")


func _point_at(id: String) -> void:
	_hovered = id
	_way = []
	_falls = []
	if id == "":
		tooltip.hide_for()
		return
	var node: Dictionary = Passives.nodes[id]
	_way = Passives.way_to(id)
	_falls = Passives.falls_with(id)
	var lines: Array = []
	if not Passives.can_walk(id):
		var owner_class: Dictionary = {}
		for one: Dictionary in Passives.CLASSES:
			if one.id == node.zone:
				owner_class = one
		lines.append([owner_class.name, owner_class.color])
		lines.append(["Uses a %s.  " % owner_class.weapon + "This part of the tree comes later.", GREY])
	else:
		lines.append([node.name if node.name != "" else "Small node", GOLD if node.kind == "key" else Color(0.92, 0.88, 0.78)])
		for stat: String in node.stats:
			lines.append([Passives.stat_text(stat, node.stats[stat]), Color(0.72, 0.82, 1.0)])
		if node.rule != "":
			lines.append([node.rule, Color(1.0, 0.86, 0.55)])
		if node.does.has("skill"):
			var skill: String = Skills.NAMES[node.does.skill]
			if Gems.socketed_skill(node.does.skill).is_empty():
				lines.append(["Put a %s gem in a slot, and its level and supports count here too." % skill, GREY])
			else:
				lines.append(["Uses your %s gem with all its supports." % skill, Color(0.5, 0.95, 0.55)])
		if node.kind == "start":
			lines.append(["You start here." if id == Passives.my_start() else "The way into the zone of this class.", GREY])
		if id == Passives.my_start():
			pass
		elif _falls.size() > 0:
			lines.append(["Right click: give back%s" % (" with %d nodes behind it" % (_falls.size() - 1) if _falls.size() > 1 else ""), GREY])
		elif _way.is_empty():
			lines.append(["Cannot be reached.", GREY])
		else:
			var enough := _way.size() <= Passives.points_left()
			lines.append(["Costs %d point%s%s" % [_way.size(), "" if _way.size() == 1 else "s", "" if enough else ", you have %d" % Passives.points_left()],
					Color(0.5, 0.95, 0.55) if enough else Color(1.0, 0.5, 0.42)])
	var here := Control.new()   # the tooltip needs something to stand next to
	add_child(here)
	var half: float = SIZES[node.kind] * _zoom
	here.position = _on_screen(node.at) - Vector2.ONE * half
	here.size = Vector2.ONE * half * 2.0
	tooltip.show_for(here, lines)
	here.queue_free()


func _exit_tree() -> void:
	if is_instance_valid(tooltip):
		tooltip.hide_for()


# --- Drawing ---

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.035, 0.065))
	for star: Array in _stars:
		draw_circle(_on_screen(star[0]), star[1] * maxf(_zoom, 0.5), Color(0.75, 0.8, 1.0, 0.18 + 0.16 * sin(_time * 0.8 + star[2] * 30.0)))
	# A soft light in the color of each class.
	for i in Passives.CLASSES.size():
		var one: Dictionary = Passives.CLASSES[i]
		var middle := _on_screen(Vector2(0, -880 - Passives.OUT).rotated(TAU * i / Passives.CLASSES.size()))
		for ring in 6:
			draw_circle(middle, (560.0 - ring * 85.0) * _zoom, Color(one.color, 0.020 if Passives.ZONES.has(one.id) else 0.009))
	for ring in 5:
		draw_circle(_on_screen(Vector2.ZERO), (380.0 - ring * 70.0) * _zoom, Color(1.0, 0.9, 0.7, 0.014))
	for id: String in Passives.nodes:
		for other: String in Passives.nodes[id].links:
			if id < other:
				_draw_link(id, other)
	for id: String in Passives.nodes:
		_draw_node(id)
	_draw_found()


func _draw_link(a: String, b: String) -> void:
	var from := _on_screen(Passives.nodes[a].at)
	var to := _on_screen(Passives.nodes[b].at)
	var in_way := (_way.has(a) or Passives.owns(a)) and (_way.has(b) or Passives.owns(b)) and (_way.has(a) or _way.has(b))
	if Passives.owns(a) and Passives.owns(b):
		var falling := _falls.size() > 0 and (_falls.has(a) or _falls.has(b))
		var color := Color(1.0, 0.45, 0.35) if falling else GOLD
		draw_line(from, to, Color(color, 0.25), 11.0 * _zoom, true)
		draw_line(from, to, color, 4.0 * _zoom, true)
	elif in_way:
		draw_line(from, to, Color(0.55, 0.95, 0.6, 0.9), 4.0 * _zoom, true)
	else:
		var locked: bool = Passives.nodes[a].locked or Passives.nodes[b].locked
		draw_line(from, to, Color(0.20, 0.20, 0.26) if locked else Color(0.36, 0.36, 0.46), 3.0 * _zoom, true)


func _draw_node(id: String) -> void:
	var node: Dictionary = Passives.nodes[id]
	var spot := _on_screen(node.at)
	var r: float = SIZES[node.kind] * _zoom
	if not Rect2(-Vector2.ONE * r * 2, size + Vector2.ONE * r * 4).has_point(spot):
		return
	var mine := Passives.owns(id)
	var tint := _tint(node)
	var ready_now: bool = not mine and Passives.points_left() > 0 and Passives.can_walk(id) \
			and node.links.any(func(other: String) -> bool: return Passives.owns(other))
	if node.kind == "start":
		var alive: bool = mine or Passives.ZONES.has(node.zone)
		draw_circle(spot, r, Color(0.08, 0.08, 0.12), true, -1.0, true)
		draw_circle(spot, r * 0.86, Color(tint, 0.9 if mine else (0.4 if alive else 0.16)), true, -1.0, true)
		draw_arc(spot, r, 0, TAU, 48, GOLD if mine else Color(tint, 0.6 if alive else 0.3), (5.0 if mine else 3.0) * _zoom, true)
		_draw_icon(node.icon, spot, r * 0.55, Color(1, 1, 1, 1.0 if mine else 0.45))
		var font_size := int(24 * maxf(_zoom, 0.55))
		var wide := 260.0
		# The name stands on the inner side, away from the nodes.
		var under := spot + Vector2(-wide / 2.0, r + font_size * 1.1)
		draw_string_outline(ThemeDB.fallback_font, under, node.name, HORIZONTAL_ALIGNMENT_CENTER, wide, font_size, 8, Color(0.03, 0.03, 0.06))
		draw_string(ThemeDB.fallback_font, under, node.name, HORIZONTAL_ALIGNMENT_CENTER, wide, font_size, Color(tint.lightened(0.4), 1.0 if alive else 0.55))
		return
	var fade := 1.0
	if node.locked:
		fade = 0.25
	elif not mine:
		fade = 0.62
	if ready_now:
		draw_circle(spot, r * (1.35 + 0.12 * sin(_time * 3.5)), Color(0.6, 0.95, 0.65, 0.16), true, -1.0, true)
	if mine:
		draw_circle(spot, r * 1.4, Color(GOLD, 0.13), true, -1.0, true)
	var frame := GOLD if mine else (Color(0.55, 0.9, 0.6) if ready_now else Color(0.42, 0.42, 0.52, fade))
	if _way.has(id):
		frame = Color(0.55, 0.95, 0.6)
	elif _falls.has(id):
		frame = Color(1.0, 0.45, 0.35)
	if node.kind == "key":
		_shape(spot, r * 1.08, 8, frame)
		_shape(spot, r * 0.94, 8, Color(0.05, 0.05, 0.09))
		_shape(spot, r * 0.86, 8, tint.darkened(0.35 if mine else 0.72))
	elif node.kind == "big":
		_shape(spot, r * 1.12, 4, frame)
		draw_circle(spot, r, frame, true, -1.0, true)
		draw_circle(spot, r * 0.88, tint.darkened(0.35 if mine else 0.72), true, -1.0, true)
	else:
		draw_circle(spot, r, frame, true, -1.0, true)
		draw_circle(spot, r * 0.83, tint.darkened(0.35 if mine else 0.72), true, -1.0, true)
	_draw_icon(node.icon, spot, r * 0.56, Color(tint.lightened(0.7), 1.0 if mine else fade))
	if node.kind != "small" and _zoom > 0.62 and not node.locked:
		var font_size := int(15 * _zoom + 3)
		var under := spot + Vector2(-110, r * 1.2 + font_size)
		draw_string_outline(ThemeDB.fallback_font, under, node.name, HORIZONTAL_ALIGNMENT_CENTER, 220, font_size, 6, Color(0.03, 0.03, 0.06))
		draw_string(ThemeDB.fallback_font, under, node.name, HORIZONTAL_ALIGNMENT_CENTER, 220, font_size, GOLD if mine else Color(0.80, 0.78, 0.72))


func _shape(spot: Vector2, r: float, corners: int, color: Color) -> void:
	var points := PackedVector2Array()
	for i in corners:
		points.append(spot + Vector2.UP.rotated(TAU * (i + (0.5 if corners == 8 else 0.0)) / corners) * r)
	draw_colored_polygon(points, color)


func _tint(node: Dictionary) -> Color:
	if node.kind == "start" or node.locked:
		for one: Dictionary in Passives.CLASSES:
			if one.id == node.zone:
				return one.color
	return {"flame": Color(1.0, 0.45, 0.15), "flake": Color(0.42, 0.80, 1.0), "bolt": Color(0.66, 0.60, 1.0), "star": Color(0.80, 0.50, 1.0),
			"drop": Color(0.30, 0.52, 1.0), "heart": Color(0.95, 0.32, 0.36), "clock": Color(0.45, 0.85, 0.85), "ring": Color(0.95, 0.75, 0.35),
			"boot": Color(0.50, 0.85, 0.50), "flask": Color(0.90, 0.45, 0.65), "coin": Color(1.0, 0.80, 0.30), "skull": Color(0.85, 0.80, 0.72),
			"roll": Color(0.55, 0.75, 0.95), "burst": Color(1.0, 0.62, 0.30), "link": Color(0.80, 0.88, 0.45), "shield": Color(0.70, 0.76, 0.88),
			"fang": Color(0.55, 0.92, 0.40), "sword": Color(0.92, 0.50, 0.42), "bow": Color(0.75, 0.88, 0.42), "crossbow": Color(0.95, 0.68, 0.36),
			"dagger": Color(0.50, 0.85, 0.62), "mace": Color(0.95, 0.66, 0.42), "spear": Color(0.42, 0.88, 0.80), "quarterstaff": Color(1.0, 0.84, 0.42), "talisman": Color(0.62, 0.88, 0.42), "paw": Color(0.85, 0.66, 0.45)}.get(node.icon, Color.GRAY)


## Simple white pictures. Points are given in a square from -1 to 1.
func _draw_icon(icon: String, c: Vector2, r: float, ink: Color) -> void:
	var wide := maxf(r * 0.2, 1.2)
	var fill := func(points: Array) -> void:
		var shape := PackedVector2Array()
		for point: Array in points:
			shape.append(c + Vector2(point[0], point[1]) * r)
		draw_colored_polygon(shape, ink)
	var line := func(points: Array) -> void:
		var path := PackedVector2Array()
		for point: Array in points:
			path.append(c + Vector2(point[0], point[1]) * r)
		draw_polyline(path, ink, wide, true)
	match icon:
		"flame": fill.call([[0.1, -1.0], [0.55, -0.15], [0.62, 0.45], [0.25, 0.9], [-0.25, 0.9], [-0.62, 0.45], [-0.55, -0.05], [-0.2, -0.3]])
		"flake":
			for i in 3:
				var way := Vector2.UP.rotated(PI * i / 3.0) * r
				draw_line(c - way, c + way, ink, wide, true)
			draw_arc(c, r * 0.5, 0, TAU, 6, ink, wide * 0.7, true)
		"bolt": fill.call([[0.35, -1.0], [-0.55, 0.12], [-0.05, 0.12], [-0.35, 1.0], [0.55, -0.2], [0.05, -0.2]])
		"star": fill.call([[0, -1], [0.24, -0.24], [1, 0], [0.24, 0.24], [0, 1], [-0.24, 0.24], [-1, 0], [-0.24, -0.24]])
		"drop":
			draw_circle(c + Vector2(0, 0.3) * r, r * 0.6, ink, true, -1.0, true)
			fill.call([[0, -1], [0.54, 0.05], [-0.54, 0.05]])
		"heart":
			for x: float in [-0.42, 0.42]:
				draw_circle(c + Vector2(x, -0.28) * r, r * 0.5, ink, true, -1.0, true)
			fill.call([[-0.86, -0.02], [0.86, -0.02], [0, 0.95]])
		"clock":
			draw_arc(c, r * 0.88, 0, TAU, 28, ink, wide, true)
			line.call([[0, -0.55], [0, 0], [0.42, 0.25]])
		"ring":
			draw_arc(c, r * 0.92, 0, TAU, 28, ink, wide * 0.8, true)
			draw_circle(c, r * 0.38, ink, true, -1.0, true)
		"boot": fill.call([[-0.5, -0.9], [0.15, -0.9], [0.2, 0.2], [0.9, 0.45], [0.9, 0.85], [-0.5, 0.85]])
		"flask":
			draw_circle(c + Vector2(0, 0.32) * r, r * 0.6, ink, true, -1.0, true)
			fill.call([[-0.22, -0.9], [0.22, -0.9], [0.22, 0], [-0.22, 0]])
		"coin":
			draw_circle(c, r * 0.85, ink, true, -1.0, true)
			draw_arc(c, r * 0.55, 0, TAU, 20, Color(0, 0, 0, 0.45 * ink.a), wide * 0.7, true)
		"skull":
			draw_circle(c + Vector2(0, -0.18) * r, r * 0.74, ink, true, -1.0, true)
			fill.call([[-0.4, 0.3], [0.4, 0.3], [0.34, 0.9], [-0.34, 0.9]])
			for x: float in [-0.28, 0.28]:
				draw_circle(c + Vector2(x, -0.12) * r, r * 0.2, Color(0, 0, 0, 0.75 * ink.a), true, -1.0, true)
		"roll":
			draw_arc(c, r * 0.75, -PI * 0.4, PI * 1.25, 24, ink, wide, true)
			fill.call([[0.0, -1.1], [0.75, -0.72], [0.05, -0.3]])
		"burst":
			var star := []
			for i in 16:
				var at := Vector2.UP.rotated(TAU * i / 16.0) * (1.0 if i % 2 == 0 else 0.5)
				star.append([at.x, at.y])
			fill.call(star)
		"link":
			line.call([[-0.85, 0.6], [-0.15, -0.55], [0.2, 0.45], [0.85, -0.6]])
			for at: Vector2 in [Vector2(-0.85, 0.6), Vector2(-0.15, -0.55), Vector2(0.2, 0.45), Vector2(0.85, -0.6)]:
				draw_circle(c + at * r, r * 0.2, ink, true, -1.0, true)
		"shield": fill.call([[-0.75, -0.75], [0, -0.95], [0.75, -0.75], [0.7, 0.15], [0.35, 0.7], [0, 0.98], [-0.35, 0.7], [-0.7, 0.15]])
		"fang":
			fill.call([[-0.8, -0.8], [-0.2, -0.8], [-0.42, 0.45]])
			fill.call([[0.2, -0.8], [0.8, -0.8], [0.42, 0.45]])
			draw_circle(c + Vector2(0.42, 0.8) * r, r * 0.16, ink, true, -1.0, true)
		# The weapons of the classes:
		"staff":
			line.call([[-0.7, 0.9], [0.4, -0.45]])
			draw_circle(c + Vector2(0.58, -0.66) * r, r * 0.34, ink, true, -1.0, true)
		"sword":
			line.call([[-0.8, 0.8], [0.8, -0.85]])
			line.call([[-0.75, 0.1], [-0.1, 0.75]])
		"dagger":
			fill.call([[0.75, -0.9], [0.2, 0.15], [-0.15, -0.2]])
			line.call([[-0.4, -0.3], [0.3, 0.4]])
			line.call([[0, 0.05], [-0.65, 0.75]])
		"bow":
			draw_arc(c + Vector2(-0.35, 0) * r, r * 0.95, -PI * 0.42, PI * 0.42, 20, ink, wide, true)
			line.call([[-0.1, -0.92], [-0.1, 0.92]])
			line.call([[-0.7, 0], [0.95, 0]])
		"crossbow":
			line.call([[0, 0.95], [0, -0.6]])
			draw_arc(c + Vector2(0, 0.45) * r, r * 1.05, -PI * 0.85, -PI * 0.15, 20, ink, wide, true)
			line.call([[-0.9, -0.05], [0, 0.35], [0.9, -0.05]])
		"mace":
			line.call([[-0.7, 0.8], [0.25, -0.15]])
			fill.call([[-0.1, -0.55], [0.55, -0.95], [0.95, -0.3], [0.3, 0.1]])
		"spear":
			line.call([[-0.85, 0.9], [0.5, -0.5]])
			fill.call([[0.95, -0.95], [0.72, -0.3], [0.32, -0.7]])
		"quarterstaff":
			line.call([[-0.85, 0.85], [0.85, -0.85]])
			draw_circle(c + Vector2(-0.8, 0.8) * r, r * 0.17, ink, true, -1.0, true)
			draw_circle(c + Vector2(0.8, -0.8) * r, r * 0.17, ink, true, -1.0, true)
		"talisman", "paw":
			draw_circle(c + Vector2(0, 0.35) * r, r * 0.42, ink, true, -1.0, true)
			for at: Vector2 in [Vector2(-0.6, -0.15), Vector2(-0.22, -0.6), Vector2(0.22, -0.6), Vector2(0.6, -0.15)]:
				draw_circle(c + at * r, r * 0.2, ink, true, -1.0, true)
		"sceptre":
			line.call([[0, 0.95], [0, -0.15]])
			draw_arc(c + Vector2(0, -0.5) * r, r * 0.42, 0, TAU, 20, ink, wide, true)
			draw_circle(c + Vector2(0, -0.5) * r, r * 0.17, ink, true, -1.0, true)
