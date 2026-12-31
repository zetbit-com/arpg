extends Node3D
## Makes a random linear map: a path of one of several shapes, from the start to the boss.
## The map is a grid of cells. The path is carved out, and rock surrounds it.

const Legendaries := preload("res://scripts/legendaries.gd")
const CELL := 2.0
const SHAPES := ["winding", "s_curve", "zigzag", "circle", "spiral", "horseshoe", "rings"]
const ROCK_THICKNESS := 6      # cells of rock around the path
const WALL_HEIGHT := 1.3

const Themes := preload("res://scripts/themes.gd")
const Scenery := preload("res://scripts/scenery.gd")

const Grass := preload("res://scripts/grass.gd")
const Ambience := preload("res://scripts/ambience.gd")

const SHARED := """
uniform sampler2D guide : filter_linear, repeat_disable;   // red: walked trail, green: walls, blue: land
uniform vec4 guide_area;
varying vec3 world;
// Whole numbers only: with sin() some graphics cards round differently in every square, and the pattern breaks.
float dice(vec2 p) {
	uvec2 n = uvec2(ivec2(round(p))) * uvec2(1597334673u, 3812015801u);
	uint h = (n.x ^ n.y) * 1597334673u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h >> 8u) / 16777216.0;
}
float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y);
}
"""
## Flat patches of two colors, a walked trail, darker next to walls. The halls also have tiles.
const GROUND_SHADER := """
shader_type spatial;
""" + SHARED + """
uniform vec3 color_a : source_color;
uniform vec3 color_b : source_color;
uniform vec3 trail_color : source_color;
uniform vec3 side : source_color;
uniform float lines;
uniform float clouds;
uniform float is_floor;
uniform float top_height;
varying float up;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = NORMAL.y; }
void fragment() {
	vec2 p = world.xz;
	float patches = smoothstep(0.47, 0.53, soft(p * 0.35) * 0.65 + soft(p * 1.3) * 0.35);
	vec2 cell = p / 2.0;
	vec2 edge = abs(fract(cell - 0.5) - 0.5) / fwidth(cell);
	float line = (1.0 - clamp(min(edge.x, edge.y), 0.0, 1.0)) * lines;
	vec3 color = mix(color_a, color_b, mix(patches, dice(floor(cell + 0.5)), lines));
	vec3 marks = texture(guide, (p - guide_area.xy) / guide_area.zw).rgb;
	float walked = smoothstep(0.42, 0.56, marks.r + (soft(p * 1.6) - 0.5) * 0.55) * is_floor;
	color = mix(color, trail_color * (0.93 + 0.14 * soft(p * 3.0)), walked * mix(1.0, 0.55, lines));
	// Small spots, so big areas are not empty.
	float spot = step(0.975, dice(floor(p * 5.0))) * smoothstep(0.32, 0.22, length(fract(p * 5.0) - 0.5));
	color *= 1.0 - spot * 0.16;
	color = mix(color, color_a * 0.5, line * 0.7);
	color *= 1.0 - smoothstep(0.1, 0.75, marks.g) * 0.42 * is_floor;
	// The side of a wall: layers of earth, and the top hangs over a bit.
	float layer = soft(vec2((p.x + p.y) * 0.8, world.y * 5.0));
	vec3 wall = side * (0.72 + 0.4 * smoothstep(0.35, 0.65, layer)) * mix(0.6, 1.0, smoothstep(0.0, 0.7, world.y));
	float hang = top_height - 0.14 - soft(vec2((p.x + p.y) * 2.6, 0.0)) * 0.24;
	wall = mix(wall, color * 0.86, step(hang, world.y) * (1.0 - lines));
	color = mix(wall, color, step(0.5, up));
	color *= 1.0 - clouds * smoothstep(0.42, 0.68, soft(p * 0.07 + TIME * vec2(0.035, 0.018)));
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
"""
const WATER_SHADER := """
shader_type spatial;
""" + SHARED + """
uniform vec3 color_a : source_color;
uniform vec3 color_b : source_color;
uniform vec3 shallow : source_color;
uniform vec3 foam : source_color;
uniform float glow;    // lava shines
uniform float speed;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float now = TIME * speed;
	vec2 p = world.xz * 0.55;
	p += vec2(sin(p.y * 1.3 + now * 0.7), cos(p.x * 1.1 + now * 0.6)) * 0.6;
	float waves = sin(p.x * 1.7 + now * 0.5) * cos(p.y * 1.9 - now * 0.4);
	float rings = 1.0 - smoothstep(0.03, 0.06, abs(waves - 0.35));
	vec3 color = mix(color_a, color_b, smoothstep(-0.05, 0.05, waves));
	// Light and shallow at the shore, with foam that comes and goes.
	float shore = texture(guide, (world.xz - guide_area.xy) / guide_area.zw).b;
	color = mix(color, shallow, smoothstep(0.02, 0.7, shore) * 0.75);
	float edge = shore + (soft(world.xz * 1.4 + now * 0.25) - 0.5) * 0.3 + sin(now * 0.9) * 0.05;
	float surf = smoothstep(0.42, 0.47, edge) + (smoothstep(0.17, 0.2, edge) - smoothstep(0.23, 0.26, edge)) * 0.7;
	color = mix(color, foam, clamp(max(surf * 0.9, rings * 0.45), 0.0, 1.0));
	// Glints of the sun.
	vec2 g = world.xz * 2.2;
	float luck = dice(floor(g));
	float glint = step(0.96, luck) * smoothstep(0.2, 0.05, length(fract(g) - 0.5)) * max(sin(now * 2.0 + luck * 900.0), 0.0);
	ALBEDO = (color + glint * 1.2 * (1.0 - min(glow, 1.0))) * (1.0 - min(glow, 1.0));
	EMISSION = color * color * glow * 1.25;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
"""
const GUIDE_MARGIN := 24.0     # metres around the path

var theme := Themes.current()
var path := PackedVector3Array()      # middle of the path, one point every 2 metres
var packs: Array[PackedVector3Array] = []   # where each group of monsters stands
var branches: Array = []              # other ways that leave the path and join it again
var chests: Array[Vector3] = []
var shrines: Array = []               # [place, which gift]
var events: Array = []                # [kind, place on the path]
var _event_kinds: Array[String] = []
var _grown := 1.0                     # a map with many events is bigger
var shape := ""
static var forced_shape := ""         # only for testing
var _ways := AStarGrid2D.new()
var _floor := {}
var _guide: Image
var _guide_area := Rect2()
var _guide_texture: ImageTexture
var _rocks := {}


func _ready() -> void:
	if Net.at_home():
		_plan_home()
		_prepare_ways()
		_draw_guide()
		_build_floor()
		_build_walls()
		return
	_pick_events()
	_plan_path()
	_plan_events()
	_carve()
	_place_rocks()
	_place_packs()
	_place_chests()
	_place_shrines()
	_prepare_ways()
	_draw_guide()
	_build_floor()
	_build_walls()


## A free place on the path, a bit back from a spot and not next to monsters.
func respawn_point(died_at: Vector3) -> Vector3:
	var line := path
	var nearest := 0
	var best := INF
	for way: PackedVector3Array in [path] + branches:
		for i in way.size():
			var distance := way[i].distance_to(died_at)
			if distance < best:
				best = distance
				line = way
				nearest = i
	for i in range(nearest, -1, -1):
		var spot := line[i]
		if spot.distance_to(died_at) < Tuning.respawn_back or not is_free(spot):
			continue
		if get_tree().get_nodes_in_group("enemies").all(func(enemy: Node3D) -> bool: return enemy.global_position.distance_to(spot) > 7.0):
			return spot
	return path[0]   # monsters everywhere: the start of the map


func end_point() -> Vector3:
	return path[path.size() - 1]


## Lets monsters find their way around corners on any map shape.
func _prepare_ways() -> void:
	var area := Rect2i(_cell_of(path[0]), Vector2i.ONE)
	for cell: Vector2i in _floor:
		area = area.expand(cell)
	area.size += Vector2i.ONE
	_ways.region = area
	_ways.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_ways.update()
	_ways.fill_solid_region(area, true)
	for cell: Vector2i in _floor:
		if not _rocks.has(cell):
			_ways.set_point_solid(cell, false)


## Where to walk to reach a goal that is out of sight.
func next_step(from: Vector3, goal: Vector3) -> Vector3:
	var start := _cell_of(from)
	var end := _cell_of(goal)
	if not _ways.is_in_boundsv(start) or not _ways.is_in_boundsv(end):
		return goal
	var way := _ways.get_id_path(start, end, true)
	return _spot_of(way[mini(2, way.size() - 1)]) if way.size() > 1 else goal


# --- Planning ---

## The hideout: one round place.
func _plan_home() -> void:
	for i in 10:
		path.append(Vector3(0, 0, -i * CELL))
	_carve_circle(Vector3(0, 0, -6), 16.0)
	_carve_circle(Vector3(-7, 0, -8), 10.0)
	_carve_circle(Vector3(7, 0, -8), 10.0)


## Every shape leads from the start to the boss without dead ends.
func _plan_path() -> void:
	shape = forced_shape if forced_shape != "" else SHAPES.pick_random()
	var points := PackedVector3Array()
	var mirror := -1.0 if randf() < 0.5 else 1.0
	match shape:
		"winding":
			var spot := Vector3.ZERO
			var way := Vector3.FORWARD
			points.append(spot)
			for step in 9:
				spot += way * randf_range(22.0, 30.0)
				points.append(spot)
				if way != Vector3.FORWARD or randf() < 0.25:
					way = Vector3.FORWARD
				else:
					way = Vector3.LEFT if randf() < 0.5 else Vector3.RIGHT
		"s_curve":
			var wide := randf_range(20.0, 28.0)
			var bends := randf_range(1.0, 1.6)
			for i in 81:
				var t := i / 80.0
				points.append(Vector3(sin(t * TAU * bends) * wide * mirror, 0, -t * 150.0))
		"zigzag":
			for i in 7:
				points.append(Vector3((i % 2) * 30.0 * mirror, 0, -i * 27.0))
		"circle":
			# Almost a full round. The start and the boss are neighbours, with rock between them.
			var radius := randf_range(38.0, 43.0)
			for i in 81:
				points.append(Vector3.BACK.rotated(Vector3.UP, i / 80.0 * TAU * 0.82 * mirror) * radius)
		"spiral":
			for i in 121:
				var t := i / 120.0
				points.append(Vector3.BACK.rotated(Vector3.UP, t * TAU * 1.25 * mirror) * lerpf(56.0, 12.0, t))
		"horseshoe":
			points = PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0, -80), Vector3(12, 0, -98),
					Vector3(32, 0, -104), Vector3(52, 0, -98), Vector3(64, 0, -80), Vector3(64, 0, -6)])
			for i in points.size():
				points[i].x *= mirror
		"rings":
			# Two rounds on the way: go left or right, both sides meet again.
			points.append(Vector3.ZERO)
			for ring in 2:
				var middle := Vector3(0, 0, -44.0 - ring * 74.0)
				var side := 1.0 if randf() < 0.5 else -1.0
				var other := PackedVector3Array()
				for i in 25:
					var turn := Vector3.BACK.rotated(Vector3.UP, i / 24.0 * PI * side) * 24.0
					points.append(middle + turn)
					other.append(middle + Vector3(-turn.x, 0, turn.z))
				branches.append(other)
			points.append(Vector3(0, 0, -168))
	# Turn the whole shape, so the way does not always lead up.
	var turned := Basis(Vector3.UP, 0.0 if shape == "winding" else randi_range(0, 3) * PI / 2.0)
	var start := points[0]
	path = _even_steps(points, turned, start)
	_grown = clampf(_length_needed() / (path.size() * CELL), 1.0, 2.0)
	if _grown > 1.0:
		turned = turned.scaled(Vector3.ONE * _grown * 1.02)
		path = _even_steps(points, turned, start)
	for i in branches.size():
		branches[i] = _even_steps(branches[i], turned, start)


## The same line with one point every 2 metres, starting at the hero.
func _even_steps(points: PackedVector3Array, turned: Basis, start: Vector3) -> PackedVector3Array:
	var even := PackedVector3Array()
	var left := 0.0
	for i in points.size() - 1:
		var from := turned * (points[i] - start)
		var step := turned * (points[i + 1] - start) - from
		while left < step.length():
			even.append(from + step.normalized() * left)
			left += CELL
		left -= step.length()
	return even


## How many metres of the path an event needs.
func _event_length(kind: String) -> float:
	return {"rift": Tuning.rift_length, "circle": Tuning.circle_radius * 2.0, "journey": Tuning.journey_time * Tuning.journey_speed}[kind]


## A random number of events. The same kind can come again, but not twice in a row, and only one Last Journey.
func _pick_events() -> void:
	var count := randi_range(Tuning.events[0], Tuning.events[1])
	for i in maxi(count, int(Net.more("events"))):
		var kinds := ["rift", "circle", "journey"].filter(func(kind: String) -> bool:
			return _event_kinds.is_empty() or (_event_kinds.back() != kind and not (kind == "journey" and _event_kinds.has(kind))))
		_event_kinds.append(kinds.pick_random())


## The path must be this long, so that all events have their place.
func _length_needed() -> float:
	var sum: float = Tuning.event_first + Tuning.event_last
	for kind: String in _event_kinds:
		sum += _event_length(kind) + Tuning.event_gap
	return sum


## Puts the events on the path. The room that is left is shared between them by chance.
func _plan_events() -> void:
	var left := maxf(path.size() * CELL - _length_needed(), 0.0)
	var at: float = Tuning.event_first
	for i in _event_kinds.size():
		var kind := _event_kinds[i]
		var extra := left * randf() / (_event_kinds.size() - i) * 1.4
		extra = minf(extra, left)
		left -= extra
		at += extra
		events.append([kind, int((at + (Tuning.circle_radius if kind == "circle" else 0.0)) / CELL)])
		at += _event_length(kind) + Tuning.event_gap


## Is this place needed by an event?
func _in_event(spot: Vector3) -> bool:
	return events.any(func(event: Array) -> bool:
		return event[0] == "circle" and path[event[1]].distance_to(spot) < Tuning.circle_radius + 1.0)


func _carve() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = randi()
	noise.frequency = 0.045
	for line: PackedVector3Array in [path] + branches:
		for i in line.size():
			var width: float = Tuning.map_width / 2.0 * (1.0 + noise.get_noise_1d(i * 5.0) * 0.7)
			_carve_circle(line[i], maxf(width, 4.5))
	_carve_circle(path[0], 9.0)
	for event: Array in events:
		if event[0] == "circle":   # room for the whole ring
			_carve_circle(path[event[1]], Tuning.circle_radius + 1.5)
	_carve_circle(end_point(), 13.0)   # room for the boss


func _carve_circle(center: Vector3, radius: float) -> void:
	var reach := int(radius / CELL) + 1
	var middle := _cell_of(center)
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			if Vector2(x, y).length() * CELL <= radius:
				_floor[middle + Vector2i(x, y)] = true


func _side_of(line: PackedVector3Array, i: int) -> Vector3:
	return (line[i + 1] - line[i - 1]).normalized().cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)


func _distance_to_path(spot: Vector3) -> float:
	var best := INF
	for line: PackedVector3Array in [path] + branches:
		for point in line:
			best = minf(best, point.distance_to(spot))
	return best


## A few big stones to fight around. The middle of the path stays free.
func _place_rocks() -> void:
	for line: PackedVector3Array in [path] + branches:
		for i in range(8, line.size() - 9):
			if randf() > Tuning.map_rocks:
				continue
			var cell := _cell_of(line[i] + _side_of(line, i) * randf_range(4.0, 6.0))
			var spot := _spot_of(cell)
			if _floor.has(cell) and _distance_to_path(spot) > 3.0 and spot.distance_to(end_point()) > 14.0 and not _in_event(spot):
				_rocks[cell] = true


func _place_packs() -> void:
	var smallest := roundi(Tuning.at_level(Tuning.pack_smallest, Net.map_level))
	var biggest := roundi(Tuning.at_level(Tuning.pack_biggest, Net.map_level))
	# A longer map has about the same number of groups: the events bring their own monsters.
	var spacing: float = Tuning.at_level(Tuning.pack_spacing, Net.map_level) * _grown / Net.mod("packs")
	for line: PackedVector3Array in [path] + branches:
		var i := int(Tuning.first_pack_distance / CELL) if line == path else 6
		while i < line.size() - 4:
			if line[i].distance_to(end_point()) > 22.0 and not _in_event(line[i]):   # the last part belongs to the boss
				_add_pack(line[i], randi_range(smallest, biggest))
			i += int(spacing * randf_range(0.75, 1.25) / CELL)


func _place_chests() -> void:
	var count := randi_range(Tuning.chests[0], Tuning.chests[1]) + int(Net.more("chests"))
	for try in 200:
		if chests.size() >= count:
			return
		var line: PackedVector3Array = ([path] + branches).pick_random()
		var i := randi_range(10, line.size() - 6)
		var spot := _spot_of(_cell_of(line[i] + _side_of(line, i) * randf_range(3.0, 6.0)))
		if not is_free(spot) or spot.distance_to(end_point()) < 16.0 or spot.length() < 20.0 or _in_event(spot):
			continue
		if chests.any(func(other: Vector3) -> bool: return other.distance_to(spot) < 25.0):
			continue
		chests.append(spot)


func _place_shrines() -> void:
	var count := randi_range(Tuning.shrines[0], Tuning.shrines[1])
	for try in 200:
		if shrines.size() >= count:
			return
		var line: PackedVector3Array = ([path] + branches).pick_random()
		var i := randi_range(10, line.size() - 6)
		var spot := _spot_of(_cell_of(line[i] + _side_of(line, i) * randf_range(2.0, 4.5)))
		if not is_free(spot) or spot.distance_to(end_point()) < 16.0 or spot.length() < 14.0 or _in_event(spot):
			continue
		if shrines.any(func(other: Array) -> bool: return other[0].distance_to(spot) < 35.0) or chests.any(func(other: Vector3) -> bool: return other.distance_to(spot) < 5.0):
			continue
		shrines.append([spot, randi() % Legendaries.GIFTS.size()])


func _add_pack(at: Vector3, count: int) -> void:
	var free: Array[Vector2i] = []
	var middle := _cell_of(at)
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


## For the minimap.
func area() -> Rect2i:
	return _ways.region


func cell_of(spot: Vector3) -> Vector2i:
	return _cell_of(spot)


func is_floor(cell: Vector2i) -> bool:
	return _floor.has(cell) and not _rocks.has(cell)


func is_free(spot: Vector3) -> bool:
	return _is_open(_cell_of(spot))


func _cell_of(spot: Vector3) -> Vector2i:
	return Vector2i(roundi(spot.x / CELL), roundi(spot.z / CELL))


func _spot_of(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * CELL, 0, cell.y * CELL)


# --- Building ---

## A small picture of the map for the shaders: one pixel for each metre.
func _draw_guide() -> void:
	var cells := _ways.region
	_guide_area = Rect2(Vector2(cells.position) * CELL - Vector2.ONE * GUIDE_MARGIN, Vector2(cells.size) * CELL + Vector2.ONE * GUIDE_MARGIN * 2.0)
	var wide := int(_guide_area.size.x)
	var tall := int(_guide_area.size.y)
	_guide = Image.create(wide, tall, false, Image.FORMAT_RGBA8)
	_guide.fill(Color(0, 1, 0))
	var land := _floor.duplicate()
	land.merge(_edge_cells())
	for cell: Vector2i in land:
		var corner := Vector2(cell) * CELL - Vector2.ONE - _guide_area.position
		var open := _floor.has(cell) and not _rocks.has(cell)
		_guide.fill_rect(Rect2i(int(corner.x), int(corner.y), 2, 2), Color(0, 0.0 if open else 1.0, 1))
	# Blur it a bit.
	_guide.resize(wide / 2, tall / 2, Image.INTERPOLATE_BILINEAR)
	_guide.resize(wide, tall, Image.INTERPOLATE_CUBIC)
	for line: PackedVector3Array in [path] + branches:
		for i in line.size():
			# The trail winds a little.
			var way: Vector3 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().cross(Vector3.UP)
			_stamp_trail(line[i] + way * sin(i * 0.33) * 1.1)
	_guide_texture = ImageTexture.create_from_image(_guide)


func _stamp_trail(spot: Vector3) -> void:
	var middle := Vector2(spot.x, spot.z) - _guide_area.position
	for x in range(int(middle.x) - 3, int(middle.x) + 5):
		for y in range(int(middle.y) - 3, int(middle.y) + 5):
			var far := Vector2(x + 0.5, y + 0.5).distance_to(middle)
			var old := _guide.get_pixel(x, y)
			old.r = maxf(old.r, clampf(1.0 - far / 3.4, 0.0, 1.0))
			_guide.set_pixel(x, y, old)


func trail_at(spot: Vector3) -> float:
	return _guide.get_pixel(int(spot.x - _guide_area.position.x), int(spot.z - _guide_area.position.y)).r



func _build_floor() -> void:
	var look: Dictionary = Themes.ALL[theme]
	var ground := _floor.duplicate()
	if look.has("sea"):   # ground below the stones at the shore too
		ground.merge(_edge_cells())
	var boxes: Array[Transform3D] = []
	for area in _merge(ground):
		boxes.append(_box_transform(area, 1.0, -0.5))
	_add_boxes(boxes, _ground(look.ground, look.ground[0].darkened(0.2), look.lines, 1.0))


## The wall cells that touch the floor.
func _edge_cells() -> Dictionary:
	var wall := {}
	for cell: Vector2i in _floor:
		for x in range(-1, 2):
			for y in range(-1, 2):
				if not _floor.has(cell + Vector2i(x, y)):
					wall[cell + Vector2i(x, y)] = true
	return wall


func _build_walls() -> void:
	var look: Dictionary = Themes.ALL[theme]
	var wall := _edge_cells()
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
	if look.has("sea"):
		_build_sea(look)
	else:
		var rock_boxes: Array[Transform3D] = []
		for area in _merge(rock):
			rock_boxes.append(_box_transform(area, WALL_HEIGHT, WALL_HEIGHT / 2.0))
		_add_boxes(rock_boxes, _ground(look.wall_top, look.wall_side, 0.0, 0.0))

	var scenery := Scenery.new()
	scenery.theme = theme
	scenery.stone = look.stone
	scenery.floor_cells = _floor
	scenery.rocks = _rocks
	scenery.edge = wall
	scenery.outside = rock
	scenery.top = WALL_HEIGHT
	add_child(scenery)

	var grass := Grass.new()
	grass.theme = theme
	grass.floor_cells = _floor
	grass.rocks = _rocks
	grass.edge = wall
	grass.top = WALL_HEIGHT
	grass.trail_at = trail_at
	add_child(grass)
	var ambience := Ambience.new()
	ambience.theme = theme
	add_child(ambience)


func _build_sea(look: Dictionary) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(700, 700)
	var sea := MeshInstance3D.new()
	sea.mesh = plane
	var water := _shader(WATER_SHADER, look.wall_top)
	for id: String in look.sea:
		water.set_shader_parameter(id, look.sea[id])
	sea.material_override = water
	sea.position.y = -0.4
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)


func _ground(colors: Array, side: Color, lines: float, is_floor: float) -> ShaderMaterial:
	var material := _shader(GROUND_SHADER, colors)
	var look: Dictionary = Themes.ALL[theme]
	material.set_shader_parameter("side", side)
	material.set_shader_parameter("lines", lines)
	material.set_shader_parameter("is_floor", is_floor)
	material.set_shader_parameter("trail_color", look.trail)
	material.set_shader_parameter("clouds", look.clouds)
	material.set_shader_parameter("top_height", WALL_HEIGHT)
	return material


func _shader(code: String, colors: Array) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("color_a", colors[0])
	material.set_shader_parameter("color_b", colors[1])
	material.set_shader_parameter("guide", _guide_texture)
	material.set_shader_parameter("guide_area", Vector4(_guide_area.position.x, _guide_area.position.y, _guide_area.size.x, _guide_area.size.y))
	return material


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
