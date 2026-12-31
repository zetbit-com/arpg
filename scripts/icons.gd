extends RefCounted
## Painted icons of the skills, for the gems, the G window and the ability bar.

const INK := Color(0.06, 0.05, 0.09)


## A cut skill gem: a colored tile with cut corners and a picture. half: half of its side.
static func draw_skill(on: CanvasItem, id: String, c: Vector2, half: float) -> void:
	var tint: Color = {"fireball": Color(0.62, 0.16, 0.05), "lightning": Color(0.24, 0.18, 0.62), "comet": Color(0.08, 0.30, 0.58),
			"frost": Color(0.05, 0.42, 0.56), "bolt": Color(0.34, 0.14, 0.52), "sword": Color(0.34, 0.33, 0.40)}.get(id, Color(0.3, 0.3, 0.35))
	_tile(on, c, half, INK)
	_tile(on, c, half * 0.93, tint.lightened(0.45))
	_tile(on, c, half * 0.84, tint.darkened(0.45))
	# Lighter towards the middle, so the picture seems to shine.
	for i in 5:
		on.draw_circle(c, half * (0.8 - i * 0.13), Color(tint.lightened(0.1 * i), 0.35), true, -1.0, true)
	var r := half * 0.78
	match id:
		"fireball": _fireball(on, c, r)
		"lightning": _lightning(on, c, r)
		"comet": _comet(on, c, r)
		"frost": _frost(on, c, r)
		"bolt": _bolt(on, c, r)
		"sword": _sword(on, c, r)
	# A soft shine on the upper edge, like polished stone.
	var k := half * 0.84
	on.draw_colored_polygon(PackedVector2Array([c + Vector2(-k * 0.72, -k), c + Vector2(k * 0.72, -k), c + Vector2(k, -k * 0.72),
			c + Vector2(k * 0.25, -k * 0.5), c + Vector2(-k, -k * 0.2), c + Vector2(-k, -k * 0.72)]), Color(1, 1, 1, 0.10))


static func _tile(on: CanvasItem, c: Vector2, k: float, color: Color) -> void:
	var cut := k * 0.72
	on.draw_colored_polygon(PackedVector2Array([c + Vector2(-cut, -k), c + Vector2(cut, -k), c + Vector2(k, -cut), c + Vector2(k, cut),
			c + Vector2(cut, k), c + Vector2(-cut, k), c + Vector2(-k, cut), c + Vector2(-k, -cut)]), color)


static func _shape(on: CanvasItem, c: Vector2, r: float, points: Array, color: Color, outline := true) -> void:
	var shape := PackedVector2Array()
	for point: Array in points:
		shape.append(c + Vector2(point[0], point[1]) * r)
	if outline:
		var closed := shape.duplicate()
		closed.append(shape[0])
		on.draw_polyline(closed, INK, maxf(r * 0.16, 2.0), true)
	on.draw_colored_polygon(shape, color)


## A burning ball flying down to the left, with a long flame.
static func _fireball(on: CanvasItem, c: Vector2, r: float) -> void:
	_shape(on, c, r, [[-0.72, 0.05], [-0.35, -0.35], [0.0, -0.45], [0.35, -0.95], [0.35, -0.6], [0.92, -0.92], [0.62, -0.35], [0.95, -0.35],
			[0.45, 0.0], [0.35, 0.4], [-0.05, 0.72]], Color(0.95, 0.27, 0.06))
	_shape(on, c, r, [[-0.55, 0.05], [-0.2, -0.28], [0.12, -0.3], [0.52, -0.62], [0.38, -0.2], [0.6, -0.15], [0.25, 0.12], [0.1, 0.5]], Color(1.0, 0.6, 0.12), false)
	on.draw_circle(c + Vector2(-0.24, 0.24) * r, r * 0.52, INK, true, -1.0, true)
	on.draw_circle(c + Vector2(-0.24, 0.24) * r, r * 0.45, Color(1.0, 0.55, 0.1), true, -1.0, true)
	on.draw_circle(c + Vector2(-0.29, 0.29) * r, r * 0.33, Color(1.0, 0.82, 0.3), true, -1.0, true)
	on.draw_circle(c + Vector2(-0.34, 0.34) * r, r * 0.17, Color(1.0, 0.98, 0.8), true, -1.0, true)
	for spark: Vector2 in [Vector2(0.72, 0.2), Vector2(0.5, 0.62), Vector2(-0.55, -0.62)]:
		on.draw_circle(c + spark * r, r * 0.07, Color(1.0, 0.7, 0.25), true, -1.0, true)


## A thick bolt that jumps on to two more points.
static func _lightning(on: CanvasItem, c: Vector2, r: float) -> void:
	for side: Array in [[[0.1, 0.05], [0.5, -0.1], [0.55, 0.25], [0.88, 0.1]], [[-0.1, -0.1], [-0.42, 0.12], [-0.55, -0.2], [-0.85, 0.05]]]:
		var line := PackedVector2Array()
		for point: Array in side:
			line.append(c + Vector2(point[0], point[1]) * r)
		on.draw_polyline(line, Color(0.5, 0.55, 1.0), r * 0.13, true)
		on.draw_polyline(line, Color(0.92, 0.94, 1.0), r * 0.05, true)
		on.draw_circle(line[3], r * 0.13, Color(0.75, 0.8, 1.0), true, -1.0, true)
	_shape(on, c, r, [[0.3, -0.98], [-0.5, 0.12], [-0.08, 0.12], [-0.32, 0.98], [0.52, -0.2], [0.08, -0.2]], Color(0.66, 0.70, 1.0))
	_shape(on, c, r, [[0.2, -0.78], [-0.3, 0.02], [0.05, 0.02], [-0.16, 0.6], [0.32, -0.1], [-0.02, -0.1]], Color(0.97, 0.97, 1.0), false)


## A crooked block of ice falling from the sky.
static func _comet(on: CanvasItem, c: Vector2, r: float) -> void:
	_shape(on, c, r, [[-0.6, 0.0], [0.72, -0.98], [0.5, -0.55], [0.98, -0.72], [0.62, -0.2], [0.9, -0.25], [0.1, 0.62]], Color(0.25, 0.55, 0.95), false)
	_shape(on, c, r, [[-0.35, 0.05], [0.6, -0.75], [0.4, -0.35], [0.7, -0.42], [0.05, 0.4]], Color(0.65, 0.88, 1.0), false)
	_shape(on, c, r, [[-0.75, 0.28], [-0.5, -0.15], [-0.05, -0.2], [0.24, 0.12], [0.18, 0.55], [-0.2, 0.82], [-0.62, 0.7]], Color(0.70, 0.90, 1.0))
	_shape(on, c, r, [[-0.5, -0.15], [-0.05, -0.2], [-0.2, 0.2], [-0.52, 0.22]], Color(0.95, 0.99, 1.0), false)
	_shape(on, c, r, [[-0.2, 0.2], [0.24, 0.12], [0.18, 0.55], [-0.2, 0.82]], Color(0.42, 0.68, 0.92), false)


## A snowflake in a ring of ice spikes.
static func _frost(on: CanvasItem, c: Vector2, r: float) -> void:
	for i in 12:
		var way := Vector2.UP.rotated(TAU * i / 12.0)
		var side := way.orthogonal() * 0.13
		var tall := 1.0 if i % 2 == 0 else 0.85
		on.draw_colored_polygon(PackedVector2Array([c + (way * 0.62 + side) * r, c + way * tall * r, c + (way * 0.62 - side) * r]), Color(0.55, 0.88, 1.0))
	on.draw_arc(c, r * 0.64, 0.0, TAU, 40, Color(0.80, 0.96, 1.0), r * 0.09, true)
	for i in 6:
		var way := Vector2.UP.rotated(TAU * i / 6.0)
		on.draw_line(c, c + way * r * 0.5, Color(0.97, 1.0, 1.0), r * 0.09, true)
		for turn: float in [-0.8, 0.8]:
			on.draw_line(c + way * r * 0.28, c + (way * 0.28 + way.rotated(turn) * 0.17) * r, Color(0.97, 1.0, 1.0), r * 0.07, true)


static func _bolt(on: CanvasItem, c: Vector2, r: float) -> void:
	_shape(on, c, r, [[-0.45, 0.0], [0.85, -0.85], [0.0, 0.45]], Color(0.55, 0.28, 0.9), false)
	on.draw_circle(c + Vector2(-0.2, 0.2) * r, r * 0.46, INK, true, -1.0, true)
	on.draw_circle(c + Vector2(-0.2, 0.2) * r, r * 0.39, Color(0.72, 0.45, 1.0), true, -1.0, true)
	on.draw_circle(c + Vector2(-0.26, 0.26) * r, r * 0.2, Color(0.97, 0.9, 1.0), true, -1.0, true)


static func _sword(on: CanvasItem, c: Vector2, r: float) -> void:
	on.draw_arc(c + Vector2(-0.2, 0.2) * r, r * 0.95, -PI * 0.55, PI * 0.05, 24, Color(0.9, 0.95, 1.0, 0.45), r * 0.2, true)
	_shape(on, c, r, [[-0.42, 0.22], [0.62, -0.88], [0.9, -0.9], [0.88, -0.62], [-0.22, 0.42]], Color(0.86, 0.91, 0.98))
	_shape(on, c, r, [[-0.62, 0.12], [-0.48, -0.02], [0.02, 0.48], [-0.12, 0.62]], Color(0.95, 0.74, 0.28))
	_shape(on, c, r, [[-0.5, 0.35], [-0.35, 0.5], [-0.72, 0.88], [-0.88, 0.72]], Color(0.45, 0.29, 0.18))
