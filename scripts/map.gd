extends Node3D
## Makes a random linear map: a winding path from the start to a portal.
## The map is a grid of cells. The path is carved out, and rock surrounds it.

const CELL := 2.0
const ROCK_THICKNESS := 6      # cells of rock around the path
const WALL_HEIGHT := 1.3

const FLOOR_SHADER := """
shader_type spatial;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float dice(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55); }
void fragment() {
	vec2 cell = world.xz / 2.0;
	vec2 edge = abs(fract(cell - 0.5) - 0.5) / fwidth(cell);
	float line = 1.0 - clamp(min(edge.x, edge.y), 0.0, 1.0);
	vec3 stone = mix(vec3(0.15, 0.15, 0.165), vec3(0.215, 0.205, 0.20), dice(floor(cell)));
	ALBEDO = mix(stone, vec3(0.09, 0.09, 0.10), line * 0.7);
	ROUGHNESS = 0.95;
}
"""

var path := PackedVector3Array()      # middle of the path, one point every 2 metres
var packs: Array[PackedVector3Array] = []   # where each group of monsters stands
var _floor := {}
var _rocks := {}


func _ready() -> void:
	_plan_path()
	_carve()
	_place_rocks()
	_place_packs()
	_build_floor()
	_build_walls()


func end_point() -> Vector3:
	return path[path.size() - 1]


## The number of the path point closest to a spot.
func nearest(spot: Vector3) -> int:
	var best := 0
	var best_distance := INF
	for i in path.size():
		var distance := path[i].distance_squared_to(spot)
		if distance < best_distance:
			best_distance = distance
			best = i
	return best


## Where to walk to follow the path towards a goal that is out of sight.
func next_step(from: Vector3, goal: Vector3) -> Vector3:
	var here := nearest(from)
	var there := nearest(goal)
	return path[here + clampi(there - here, -2, 2)]


# --- Planning ---

func _plan_path() -> void:
	var spot := Vector3.ZERO
	var way := Vector3.FORWARD     # up on the screen
	path.append(spot)
	for step in int(Tuning.map_steps):
		var length := randf_range(24.0, 32.0)
		for i in int(length / CELL):
			spot += way * CELL
			path.append(spot)
		# After going sideways always go up, so the path never crosses itself.
		if way != Vector3.FORWARD or randf() < 0.25:
			way = Vector3.FORWARD
		else:
			way = Vector3.LEFT if randf() < 0.5 else Vector3.RIGHT


func _carve() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = randi()
	noise.frequency = 0.045
	for i in path.size():
		var width: float = Tuning.map_width / 2.0 * (1.0 + noise.get_noise_1d(i * 5.0) * 0.7)
		if i == 0 or i == path.size() - 1:
			width = 9.0 if i == 0 else 13.0   # room for the boss
		_carve_circle(path[i], width)


func _carve_circle(center: Vector3, radius: float) -> void:
	var reach := int(radius / CELL) + 1
	var middle := _cell_of(center)
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			if Vector2(x, y).length() * CELL <= radius:
				_floor[middle + Vector2i(x, y)] = true


## A few big stones to fight around. The middle of the path stays free.
func _place_rocks() -> void:
	for i in range(8, path.size() - 9):
		if randf() > Tuning.map_rocks:
			continue
		var side := Vector3.RIGHT if absf(path[i].x - path[i - 1].x) < 0.1 else Vector3.BACK
		var cell := _cell_of(path[i] + side * randf_range(4.0, 6.0) * (1.0 if randf() < 0.5 else -1.0))
		if _floor.has(cell) and path[nearest(_spot_of(cell))].distance_to(_spot_of(cell)) > 3.0:
			_rocks[cell] = true


func _place_packs() -> void:
	var i := int(Tuning.first_pack_distance / CELL)
	var smallest := roundi(Tuning.at_level(Tuning.pack_smallest, Progress.level))
	var biggest := roundi(Tuning.at_level(Tuning.pack_biggest, Progress.level))
	while i < path.size() - 11:   # the last part belongs to the boss
		_add_pack(i, randi_range(smallest, biggest))
		i += int(Tuning.at_level(Tuning.pack_spacing, Progress.level) * randf_range(0.75, 1.25) / CELL)


func _add_pack(at: int, count: int) -> void:
	var free: Array[Vector2i] = []
	var middle := _cell_of(path[at])
	for x in range(-3, 4):
		for y in range(-3, 4):
			var cell := middle + Vector2i(x, y)
			if _is_open(cell):
				free.append(cell)
	free.shuffle()
	var pack := PackedVector3Array()
	for cell in free.slice(0, count):
		pack.append(_spot_of(cell) + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)))
	packs.append(pack)


## Free floor with no wall or stone touching it.
func _is_open(cell: Vector2i) -> bool:
	for x in range(-1, 2):
		for y in range(-1, 2):
			var near := cell + Vector2i(x, y)
			if not _floor.has(near) or _rocks.has(near):
				return false
	return true


func is_free(spot: Vector3) -> bool:
	return _is_open(_cell_of(spot))


func _cell_of(spot: Vector3) -> Vector2i:
	return Vector2i(roundi(spot.x / CELL), roundi(spot.z / CELL))


func _spot_of(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * CELL, 0, cell.y * CELL)


# --- Building ---

func _build_floor() -> void:
	var shader := Shader.new()
	shader.code = FLOOR_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	var boxes: Array[Transform3D] = []
	for area in _merge(_floor):
		boxes.append(_box_transform(area, 0.2, -0.1))
	_add_boxes(boxes, material)


func _build_walls() -> void:
	var wall := {}
	for cell: Vector2i in _floor:
		for x in range(-1, 2):
			for y in range(-1, 2):
				if not _floor.has(cell + Vector2i(x, y)):
					wall[cell + Vector2i(x, y)] = true
	# Only the inner edge blocks. The rock behind it is just to look at.
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	for blocker: Dictionary in [wall, _rocks]:
		for area in _merge(blocker):
			var box := BoxShape3D.new()
			box.size = Vector3(area.size.x * CELL, 4.0, area.size.y * CELL)
			var shape := CollisionShape3D.new()
			shape.shape = box
			shape.position = _box_transform(area, 4.0, 2.0).origin
			body.add_child(shape)

	var rock := wall.duplicate()
	var edge := wall.keys()
	for layer in ROCK_THICKNESS:
		var next: Array = []
		for cell: Vector2i in edge:
			for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var near := cell + side
				if not rock.has(near) and not _floor.has(near):
					rock[near] = true
					next.append(near)
		edge = next
	var rock_boxes: Array[Transform3D] = []
	for area in _merge(rock):
		rock_boxes.append(_box_transform(area, WALL_HEIGHT, WALL_HEIGHT / 2.0))
	_add_boxes(rock_boxes, _plain(Color(0.23, 0.21, 0.25)))

	var stone_boxes: Array[Transform3D] = []
	for cell: Vector2i in _rocks:
		var height := randf_range(1.0, 1.7)
		stone_boxes.append(_box_transform(Rect2i(cell, Vector2i.ONE), height, height / 2.0))
	_add_boxes(stone_boxes, _plain(Color(0.38, 0.35, 0.37)))


## Joins cells into as few rectangles as possible, so the map stays fast.
func _merge(cells: Dictionary) -> Array[Rect2i]:
	var left := cells.duplicate()
	var order := cells.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var areas: Array[Rect2i] = []
	for cell: Vector2i in order:
		if not left.has(cell):
			continue
		var wide := 1
		while left.has(cell + Vector2i(wide, 0)):
			wide += 1
		var tall := 1
		while _row_full(left, cell + Vector2i(0, tall), wide):
			tall += 1
		for x in wide:
			for y in tall:
				left.erase(cell + Vector2i(x, y))
		areas.append(Rect2i(cell, Vector2i(wide, tall)))
	return areas


func _row_full(cells: Dictionary, start: Vector2i, wide: int) -> bool:
	for x in wide:
		if not cells.has(start + Vector2i(x, 0)):
			return false
	return true


func _box_transform(area: Rect2i, height: float, middle_height: float) -> Transform3D:
	var middle := (Vector2(area.position) + Vector2(area.size - Vector2i.ONE) / 2.0) * CELL
	return Transform3D(Basis.from_scale(Vector3(area.size.x * CELL, height, area.size.y * CELL)),
			Vector3(middle.x, middle_height, middle.y))


func _add_boxes(boxes: Array[Transform3D], material: Material) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = BoxMesh.new()
	many.instance_count = boxes.size()
	for i in boxes.size():
		many.set_instance_transform(i, boxes[i])
	var visual := MultiMeshInstance3D.new()
	visual.multimesh = many
	visual.material_override = material
	add_child(visual)


func _plain(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	return material
