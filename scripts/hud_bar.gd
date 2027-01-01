extends ProgressBar
## A bar or a potion flask for the screen, painted by hand. A bright part shows what was just lost.

const INK := Color(0.05, 0.04, 0.07)
const RIM := Color(0.62, 0.50, 0.30)

var color := Color.RED
var flask := false
var shield := 0.0             # the part of the energy shield that is left
var thin := false            # the experience bar
var _ghost := 0.0            # follows the value slowly
var _hold := 0.0
var _time := randf() * 10.0


func _init() -> void:
	show_percentage = false
	step = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("background", StyleBoxEmpty.new())
	add_theme_stylebox_override("fill", StyleBoxEmpty.new())


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	if value >= _ghost:
		_ghost = value
		_hold = 0.35
	else:
		_hold -= delta
		if _hold <= 0.0:
			_ghost = maxf(move_toward(_ghost, value, max_value * delta * 0.7), value)
	queue_redraw()


func _draw() -> void:
	if flask:
		_draw_flask()
	else:
		_draw_bar()


func _draw_bar() -> void:
	var edge := 2.0 if thin else 3.0
	var cut := 4.0 if thin else 9.0
	_plate(Rect2(Vector2.ZERO, size).grow(edge), cut + edge * 0.6, INK)
	_plate(Rect2(Vector2.ZERO, size).grow(edge - 1.2), cut + 1.0, RIM)
	_plate(Rect2(Vector2.ZERO, size), cut, INK)
	_plate(Rect2(Vector2.ZERO, size).grow(-1.0), cut - 1.0, color.darkened(0.78))
	var part := clampf(value / maxf(max_value, 0.01), 0.0, 1.0)
	var lost := clampf(_ghost / maxf(max_value, 0.01), 0.0, 1.0)
	if lost > part + 0.001:
		_fill(part, lost, Color(1.0, 0.92, 0.75, 0.85), cut)
	if part > 0.0:
		_fill(0.0, part, color, cut)
		# Light from above, dark below, and a bright end.
		var wide := (size.x - 4.0) * part
		draw_rect(Rect2(4, 3, maxf(wide - 6.0, 0.0), size.y * 0.30), Color(1, 1, 1, 0.17))
		draw_rect(Rect2(4, size.y * 0.72, maxf(wide - 6.0, 0.0), size.y * 0.22), Color(0, 0, 0, 0.18))
		if part < 0.995 and not thin:
			draw_rect(Rect2(2 + wide - 3.0, 3, 3, size.y - 6), Color(1, 1, 1, 0.45))
	if shield > 0.0:    # energy shield
		draw_rect(Rect2(3, 2, (size.x - 6.0) * shield, size.y * 0.34), Color(0.45, 0.85, 1.0, 0.85))
		draw_rect(Rect2(3, 2, (size.x - 6.0) * shield, size.y * 0.12), Color(0.85, 1.0, 1.0, 0.8))


## A bar with cut corners.
func _plate(area: Rect2, cut: float, paint: Color) -> void:
	var a := area.position
	var b := area.end
	draw_colored_polygon(PackedVector2Array([a + Vector2(cut, 0), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut),
			b - Vector2(cut, 0), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), a + Vector2(0, cut)]), paint)


func _fill(from: float, to: float, paint: Color, cut: float) -> void:
	var x0 := 2.0 + (size.x - 4.0) * from
	var x1 := 2.0 + (size.x - 4.0) * to
	var left := maxf(cut - x0, 0.0)
	var right := maxf(cut - (size.x - x1), 0.0)
	if x1 - x0 < left + right + 0.5:
		draw_rect(Rect2(x0, cut, maxf(x1 - x0, 1.0), size.y - cut * 2.0), paint)
		return
	draw_colored_polygon(PackedVector2Array([Vector2(x0 + left, 2), Vector2(x1 - right, 2), Vector2(x1, 2 + right), Vector2(x1, size.y - 2 - right),
			Vector2(x1 - right, size.y - 2), Vector2(x0 + left, size.y - 2), Vector2(x0, size.y - 2 - left), Vector2(x0, 2 + left)]), paint)


## A round bottle. The liquid moves a little, small marks show how much one drink takes.
func _draw_flask() -> void:
	var r := size.x * 0.46
	var c := Vector2(size.x / 2.0, size.y - r - 2.0)
	var neck := r * 0.36
	var top := 4.0
	draw_circle(c, r + 3.5, INK, true, -1.0, true)
	draw_rect(Rect2(c.x - neck - 3.5, top - 2, neck * 2 + 7, c.y - top), INK)
	draw_circle(c, r + 1.0, Color(0.62, 0.70, 0.78, 0.55), true, -1.0, true)
	draw_rect(Rect2(c.x - neck, top, neck * 2, c.y - top), Color(0.62, 0.70, 0.78, 0.55))
	draw_circle(c, r - 1.0, color.darkened(0.82), true, -1.0, true)
	draw_rect(Rect2(c.x - neck + 2, top + 2, neck * 2 - 4, c.y - top - 4), color.darkened(0.82))
	var full := clampf(value / maxf(max_value, 0.01), 0.0, 1.0)
	var bottom := c.y + r - 2.0
	var high := bottom - (r * 2.0 - 4.0) * full
	if full > 0.01:   # thin columns, each from the bottom of the bottle to the moving surface
		var inner := r - 2.0
		var x := -inner
		while x < inner:
			var side := sqrt(maxf(inner * inner - (x + 1.0) * (x + 1.0), 0.0))
			var from := maxf(high + sin(_time * 3.0 + x * 0.16) * 1.6, c.y - side)
			if c.y + side > from:
				draw_rect(Rect2(c.x + x, from, 2.0, c.y + side - from), color)
				if from > c.y - side + 0.5:
					draw_rect(Rect2(c.x + x, from, 2.0, minf(2.5, c.y + side - from)), color.lightened(0.45))
			x += 2.0
	for i in range(1, int(max_value)):
		var y := bottom - (r * 2.0 - 4.0) * i / max_value
		var side := sqrt(maxf(r * r - (y - c.y) * (y - c.y), 0.0))
		draw_line(Vector2(c.x + side - 11, y), Vector2(c.x + side - 3, y), Color(1, 1, 1, 0.55), 2.0, true)
	draw_arc(c, r * 0.72, PI * 1.05, PI * 1.45, 12, Color(1, 1, 1, 0.55), 3.5, true)
	# The cork.
	draw_rect(Rect2(c.x - neck - 1, -5, neck * 2 + 2, 11), INK)
	draw_rect(Rect2(c.x - neck + 1, -3, neck * 2 - 2, 7), Color(0.72, 0.52, 0.32))
