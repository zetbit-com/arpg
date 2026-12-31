extends Node3D
## Trees, bushes, stones, flowers and so on. Only to look at: the map itself blocks the way.
## All pieces of the same shape are drawn together, so many of them cost little.

const Torch := preload("res://scripts/torch.gd")
const Shapes := preload("res://scripts/shapes.gd")

var theme := ""
var stone := Color.GRAY
var floor_cells := {}
var rocks := {}
var edge := {}          # wall cells that touch the floor
var outside := {}       # all wall cells
var top := 1.3          # height of the walls
var _big := {}
var _small := {}
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	_dice.seed = hash(Net.map_seed)
	for cell: Vector2i in rocks:
		_boulder(_spot(cell), _dice.randf_range(0.9, 1.5))
	for cell: Vector2i in outside:
		_grow_outside(cell, _spot(cell))
	for cell: Vector2i in floor_cells:
		if not rocks.has(cell) and _dice.randf() < 0.3:
			_decorate(_spot(cell) + _off(0.9))
	if theme == "cave":
		_hang_torches()
	_draw_all(_big, true)
	_draw_all(_small, false)


## On walls that face the camera, not too close to each other.
func _hang_torches() -> void:
	var spots: Array[Vector3] = []
	for cell: Vector2i in edge:
		if not floor_cells.has(cell + Vector2i(0, 1)) or spots.size() >= 22:
			continue
		var spot := _spot(cell) + Vector3(0, 0.95, 1.0)
		if spots.any(func(other: Vector3) -> bool: return other.distance_to(spot) < 11.0):
			continue
		spots.append(spot)
		var torch := Torch.new()
		torch.position = spot
		add_child(torch)


func _spot(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * 2.0, 0, cell.y * 2.0)


func _off(far: float) -> Vector3:
	return Vector3(_dice.randf_range(-far, far), 0, _dice.randf_range(-far, far))


## The camera looks from the south, so tall things must not stand just south of the path.
func _hides_path(cell: Vector2i) -> bool:
	for x in range(-1, 2):
		for y in range(1, 4):
			if floor_cells.has(cell + Vector2i(x, -y)):
				return true
	return false


func _grow_outside(cell: Vector2i, spot: Vector3) -> void:
	var roll := _dice.randf()
	var on_edge := edge.has(cell)
	var tall := not _hides_path(cell)
	match theme:
		"meadow":
			spot += Vector3.UP * top + _off(0.4)
			if tall and roll < (0.1 if on_edge else 0.2):
				_tree(spot)
			elif roll < (0.55 if on_edge else 0.3):
				_bush(spot)
		"beach":
			if on_edge:
				_boulder(spot + _off(0.2), _dice.randf_range(0.6, 1.0))
				if tall and roll < 0.16:
					_palm(spot + Vector3.UP * 0.4)
			elif roll < 0.02:
				_put(_big, "ball", spot + Vector3(0, -0.4, 0), Vector3(0.9, 0.6, 0.8), stone.darkened(0.15))
		"snow":
			spot += Vector3.UP * top + _off(0.4)
			if tall and roll < (0.12 if on_edge else 0.22):
				_pine(spot)
			elif roll < (0.5 if on_edge else 0.3):
				_put(_big, "ball", spot, Vector3(_dice.randf_range(0.7, 1.2), 0.4, _dice.randf_range(0.7, 1.0)), Color(0.90, 0.95, 1.0))
		"cave":
			if roll < (0.3 if on_edge else 0.12):
				var high := _dice.randf_range(0.4, 1.3 if tall else 0.6)
				var color := stone.darkened(0.3)
				if _dice.randf() < 0.18:
					color = [Color(0.35, 0.85, 0.9), Color(0.7, 0.4, 0.95)][_dice.randi() % 2]
				spot += Vector3.UP * top + _off(0.4)
				_put(_big, "cone", spot + Vector3.UP * high * 0.9, Vector3(high * 0.4, high, high * 0.4), color)
				_put(_big, "cone", spot + Vector3(0.5, high * 0.45, 0.2), Vector3(high * 0.25, high * 0.5, high * 0.25), color)


func _boulder(spot: Vector3, high: float) -> void:
	var color := stone.lightened(_dice.randf_range(0.0, 0.12))
	_put(_big, "stone", spot + Vector3.UP * high * 0.35, Vector3(1.25, high * 0.85, 1.2), color, Basis(Vector3.UP, _dice.randf() * TAU))
	var side := _off(0.6)
	_put(_big, "stone", spot + side + Vector3.UP * 0.2, Vector3(0.8, high * 0.5, 0.8), color.darkened(0.12), Basis(Vector3.UP, _dice.randf() * TAU))
	if theme == "snow":
		_put(_big, "ball", spot + Vector3.UP * high * 0.75, Vector3(0.95, high * 0.45, 0.9), Color(0.93, 0.97, 1.0))


func _tree(spot: Vector3) -> void:
	var high := _dice.randf_range(0.9, 1.3)
	var green: Color = [Color(0.25, 0.55, 0.22), Color(0.33, 0.62, 0.24), Color(0.20, 0.48, 0.26)][_dice.randi() % 3]
	_put(_big, "stick", spot + Vector3.UP * high * 0.7, Vector3(0.18, high * 0.8, 0.18), Color(0.42, 0.28, 0.17))
	_put(_big, "ball", spot + Vector3(0, high * 2.0, 0), Vector3(1.2, 1.0, 1.15) * high, green)
	_put(_big, "ball", spot + Vector3(0.55, high * 1.65, 0.3), Vector3(0.75, 0.62, 0.7) * high, green.darkened(0.1))
	_put(_big, "ball", spot + Vector3(-0.35, high * 2.6, -0.05), Vector3(0.7, 0.55, 0.65) * high, green.lightened(0.12))


func _bush(spot: Vector3) -> void:
	var wide := _dice.randf_range(0.6, 1.05)
	var green := Color(0.26, 0.52, 0.22).lerp(Color(0.40, 0.65, 0.25), _dice.randf())
	_put(_big, "ball", spot, Vector3(wide, wide * 0.7, wide), green)
	_put(_big, "ball", spot + Vector3(wide * 0.6, 0, 0.2), Vector3.ONE * wide * 0.6, green.lightened(0.08))


func _pine(spot: Vector3) -> void:
	var high := _dice.randf_range(0.8, 1.2)
	var green := Color(0.18, 0.42, 0.36).lightened(_dice.randf() * 0.1)
	_put(_big, "stick", spot + Vector3.UP * 0.3, Vector3(0.16, 0.5, 0.16), Color(0.36, 0.25, 0.18))
	for i in 3:
		var wide := (1.1 - i * 0.27) * high
		_put(_big, "cone", spot + Vector3.UP * (1.1 + i * 0.75) * high, Vector3(wide, 0.7 * high, wide), green)
		_put(_small, "cone", spot + Vector3.UP * (1.42 + i * 0.75) * high, Vector3(wide * 0.62, 0.42 * high, wide * 0.62), Color(0.93, 0.97, 1.0))


func _palm(spot: Vector3) -> void:
	var lean := Vector3(_dice.randf_range(-0.35, 0.35), 1.0, _dice.randf_range(-0.2, 0.2)).normalized()
	var turn := Basis(Quaternion(Vector3.UP, lean))
	for i in 4:
		_put(_big, "stick", spot + lean * (0.4 + i * 0.75), Vector3(0.19 - i * 0.02, 0.4, 0.19 - i * 0.02),
				Color(0.55, 0.38, 0.22) if i % 2 == 0 else Color(0.62, 0.44, 0.26), turn)
	var crown := spot + lean * 3.1
	for i in 7:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 7.0 + 0.3)
		var leaf := Basis(Vector3.UP, TAU * i / 7.0 + 0.3) * Basis(Vector3.RIGHT, -0.35)
		_put(_big, "ball", crown + way * 0.85 + Vector3.DOWN * 0.22, Vector3(0.26, 0.07, 1.0), Color(0.24, 0.58, 0.27).lightened(0.12 * (i % 2)), leaf)
	for i in 2:
		_put(_big, "ball", crown + Vector3(i * 0.3 - 0.15, -0.2, 0.15), Vector3.ONE * 0.16, Color(0.4, 0.25, 0.15))


## Small things on the path. The hero walks through them.
func _decorate(spot: Vector3) -> void:
	var roll := _dice.randf()
	match theme:
		"meadow":
			if roll < 0.7:
				for i in 3:
					var tilt := Basis(Vector3.BACK, (i - 1) * 0.4)
					_put(_small, "cone", spot + Vector3((i - 1) * 0.09, 0.14, 0), Vector3(0.05, 0.16, 0.05), Color(0.30, 0.52, 0.20), tilt)
			elif roll < 0.92:
				var color: Color = [Color(1.0, 0.95, 0.9), Color(1.0, 0.8, 0.25), Color(0.95, 0.5, 0.6), Color(0.6, 0.55, 0.95)][_dice.randi() % 4]
				for i in 3:
					var at := spot + _off(0.35)
					_put(_small, "stick", at + Vector3.UP * 0.1, Vector3(0.018, 0.1, 0.018), Color(0.25, 0.48, 0.18))
					_put(_small, "ball", at + Vector3.UP * 0.22, Vector3(0.09, 0.05, 0.09), color)
			else:
				_pebbles(spot)
		"beach":
			if roll < 0.4:
				_pebbles(spot)
			elif roll < 0.65:   # a starfish
				for i in 5:
					var leg := Basis(Vector3.UP, TAU * i / 5.0)
					_put(_small, "ball", spot + leg * Vector3(0, 0.03, -0.13), Vector3(0.06, 0.03, 0.15), Color(0.95, 0.45, 0.35), leg)
			elif roll < 0.85:   # a shell
				_put(_small, "ball", spot + Vector3.UP * 0.04, Vector3(0.13, 0.07, 0.1), Color(1.0, 0.85, 0.82))
			elif roll < 0.95:
				for i in 4:
					_put(_small, "cone", spot + Vector3((i - 1.5) * 0.08, 0.18, 0), Vector3(0.035, 0.22, 0.035), Color(0.62, 0.68, 0.32), Basis(Vector3.BACK, (1.5 - i) * 0.25))
		"snow":
			if roll < 0.6:
				_put(_small, "ball", spot, Vector3(_dice.randf_range(0.25, 0.6), 0.09, _dice.randf_range(0.2, 0.45)), Color(0.95, 0.98, 1.0))
			elif roll < 0.8:
				_pebbles(spot)
			else:
				for i in 3:
					_put(_small, "cone", spot + Vector3((i - 1) * 0.12, 0.12, 0), Vector3(0.05, 0.15 + 0.08 * (i % 2), 0.05), Color(0.6, 0.85, 1.0))
		"cave":
			if roll < 0.75:
				_pebbles(spot)
			elif roll < 0.87:   # an old bone
				var turn := Basis(Vector3.UP, _dice.randf() * TAU)
				_put(_small, "ball", spot + Vector3.UP * 0.04, Vector3(0.22, 0.03, 0.035), Color(0.8, 0.78, 0.68), turn)
				for side: float in [-0.2, 0.2]:
					_put(_small, "ball", spot + turn * Vector3(side, 0.04, 0), Vector3.ONE * 0.06, Color(0.8, 0.78, 0.68))


func _pebbles(spot: Vector3) -> void:
	for i in 3:
		var big := _dice.randf_range(0.06, 0.16)
		_put(_small, "stone", spot + _off(0.35) + Vector3.UP * big * 0.3, Vector3(big, big * 0.6, big), stone.darkened(_dice.randf() * 0.2))


func _put(group: Dictionary, shape: String, spot: Vector3, scale_by: Vector3, color: Color, turn := Basis()) -> void:
	if not group.has(shape):
		group[shape] = []
	group[shape].append([Transform3D(turn * Basis.from_scale(scale_by), spot), color])


func _draw_all(group: Dictionary, big: bool) -> void:
	var paint := Shapes.new_paint(Color.WHITE, big)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	for shape: String in group:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.mesh = Shapes.mesh(shape)
		many.instance_count = group[shape].size()
		for i in many.instance_count:
			many.set_instance_transform(i, group[shape][i][0])
			many.set_instance_color(i, group[shape][i][1])
		var visual := MultiMeshInstance3D.new()
		visual.multimesh = many
		visual.material_override = paint
		if not big:
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(visual)
