extends Node3D
## Grass that moves in the wind, bends under heroes and lies flat in danger circles.
## Fire burns it black, ice covers it with frost for a while. It only looks nice, it hurts nobody.

const Effects := preload("res://scripts/effects.gd")
const CHUNK := 10          # cells in one drawn piece, so grass outside the screen costs nothing
const MOST_FIRES := 7
const SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float grass_clock;
uniform vec4 walkers[4];
uniform vec4 circles[8];
uniform float wind = 1.0;
varying vec3 tint;
varying float high;
varying float heat;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	high = UV.y;
	tint = COLOR.rgb;
	float burnt = INSTANCE_CUSTOM.x > 0.0 ? grass_clock - INSTANCE_CUSTOM.x : -1.0;
	float frost = INSTANCE_CUSTOM.y > 0.0 ? grass_clock - INSTANCE_CUSTOM.y : -1.0;
	float tall = 1.0;
	heat = 0.0;
	if (burnt > 0.0) {
		tall = mix(1.0, 0.3, smoothstep(0.3, 1.8, burnt));
		heat = smoothstep(0.0, 0.25, burnt) * (1.0 - smoothstep(1.0, 2.4, burnt));
		tint = mix(tint, vec3(0.045, 0.035, 0.03), smoothstep(0.1, 1.2, burnt));
	}
	float icy = frost > 0.0 ? smoothstep(0.0, 0.15, frost) * (1.0 - smoothstep(4.0, 6.5, frost)) : 0.0;
	tint = mix(tint, vec3(0.62, 0.85, 0.96), icy * 0.85);
	vec2 push = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		vec2 gap = root.xz - walkers[i].xz;
		float near = walkers[i].w * (1.0 - smoothstep(0.2, 1.1, length(gap)));
		push += normalize(gap + vec2(0.001)) * near * 0.35;
		tall *= 1.0 - near * 0.45;
	}
	for (int i = 0; i < 8; i++) {
		if (circles[i].w > 0.0) {
			tall *= mix(0.12, 1.0, smoothstep(circles[i].w, circles[i].w + 0.4, distance(root.xz, circles[i].xz)));
		}
	}
	float gust = sin(root.x * 0.35 + root.z * 0.22 + TIME * 1.6) * 0.5 + sin(root.x * 1.1 - root.z * 0.8 + TIME * 3.1) * 0.25;
	vec3 spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	spot.y = root.y + (spot.y - root.y) * tall;
	spot.xz += (vec2(0.11, 0.05) * gust * wind * (1.0 - icy) * tall + push) * high * high;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(spot, 1.0)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0));
}
void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = tint * mix(0.7, 1.3, high);
	EMISSION = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), high) * heat * 2.2;
	ROUGHNESS = 1.0;
}
"""

## how many tufts in a cell, how high, colors. patches: only where the noise is higher than this.
const KINDS := {
	"meadow": {"count": 26, "high": 0.38, "patches": 0.24, "colors": [Color(0.38, 0.62, 0.22), Color(0.55, 0.76, 0.28)]},
	"beach": {"count": 13, "high": 0.55, "patches": 0.70, "colors": [Color(0.55, 0.60, 0.28), Color(0.72, 0.70, 0.36)]},
	"autumn": {"count": 20, "high": 0.36, "patches": 0.34, "colors": [Color(0.72, 0.52, 0.18), Color(0.86, 0.68, 0.28)]},
	"desert": {"count": 6, "high": 0.42, "patches": 0.74, "colors": [Color(0.66, 0.56, 0.28), Color(0.78, 0.66, 0.36)]},
	"swamp": {"count": 18, "high": 0.52, "patches": 0.46, "colors": [Color(0.24, 0.40, 0.18), Color(0.38, 0.54, 0.24)]},
	"snow": {"count": 9, "high": 0.32, "patches": 0.68, "colors": [Color(0.52, 0.66, 0.66), Color(0.70, 0.80, 0.84)]},
}

var theme := ""
var floor_cells := {}
var rocks := {}
var edge := {}
var top := 1.3
var trail_at: Callable        # how much of the walked trail is at a spot, 0 to 1
var _clock := 1.0
var _paint: ShaderMaterial
var _cells := {}              # cell -> list of [multimesh, number, spot]
var _burnt := {}
var _fires := 0
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("grass")
	if KINDS.has(theme):
		_plant(KINDS[theme])


func _plant(kind: Dictionary) -> void:
	_dice.seed = hash(Net.map_seed) + 7
	var noise := FastNoiseLite.new()
	noise.seed = _dice.randi()
	noise.frequency = 0.075
	var chunks := {}
	for cell: Vector2i in floor_cells:
		if rocks.has(cell):
			continue
		for i: int in kind.count:
			var spot := Vector3(cell.x * 2.0 + _dice.randf_range(-1, 1), 0, cell.y * 2.0 + _dice.randf_range(-1, 1))
			var thick := noise.get_noise_2d(spot.x, spot.z) * 0.9 + 0.5
			if thick < kind.patches or _dice.randf() < trail_at.call(spot) * 1.3:
				continue
			_add(chunks, cell, spot, kind.high * lerpf(0.7, 1.2, clampf(thick, 0.0, 1.0)), kind.colors)
	if theme in ["meadow", "autumn"]:   # hanging over the edge of the walls
		for cell: Vector2i in edge:
			for i in 9:
				var spot := Vector3(cell.x * 2.0 + _dice.randf_range(-1, 1), top, cell.y * 2.0 + _dice.randf_range(-1, 1))
				_add(chunks, cell, spot, kind.high * 0.9, [kind.colors[0].darkened(0.25), kind.colors[1].darkened(0.2)])
	var shader := Shader.new()
	shader.code = SHADER
	_paint = ShaderMaterial.new()
	_paint.shader = shader
	var tuft := _tuft()
	for list: Array in chunks.values():
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.use_custom_data = true
		many.mesh = tuft
		many.instance_count = list.size()
		for i in list.size():
			many.set_instance_transform(i, list[i][1])
			many.set_instance_color(i, list[i][2].srgb_to_linear())
			many.set_instance_custom_data(i, Color(0, 0, 0, 0))
			var cell: Vector2i = list[i][0]
			if not _cells.has(cell):
				_cells[cell] = []
			_cells[cell].append([many, i, list[i][1].origin])
		var visual := MultiMeshInstance3D.new()
		visual.multimesh = many
		visual.material_override = _paint
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.extra_cull_margin = 1.0
		add_child(visual)


func _add(chunks: Dictionary, cell: Vector2i, spot: Vector3, high: float, colors: Array) -> void:
	var chunk := Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))
	if not chunks.has(chunk):
		chunks[chunk] = []
	var tall := high * _dice.randf_range(0.75, 1.25)
	var turn := Basis(Vector3.UP, _dice.randf() * TAU) * Basis.from_scale(Vector3(_dice.randf_range(0.8, 1.2), tall, _dice.randf_range(0.8, 1.2)))
	chunks[chunk].append([cell, Transform3D(turn, spot), colors[0].lerp(colors[1], _dice.randf())])


## Five thin blades that lean to all sides. One unit high.
func _tuft() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 5.0 + 0.5 * (i % 2))
		var side := way.cross(Vector3.UP) * 0.042
		var foot := way * 0.05
		var middle := way * (0.09 + 0.02 * i) + Vector3.UP * 0.55
		var tip := way * (0.19 + 0.03 * (i % 3)) + Vector3.UP * (0.82 + 0.09 * (i % 3))
		for corner: Array in [[foot - side, 0.0], [foot + side, 0.0], [middle + side * 0.75, 0.55], [foot - side, 0.0],
				[middle + side * 0.75, 0.55], [middle - side * 0.75, 0.55], [middle - side * 0.75, 0.55], [middle + side * 0.75, 0.55], [tip, 1.0]]:
			tool.set_uv(Vector2(0.5, corner[1]))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corner[0])
	return tool.commit()


func _process(delta: float) -> void:
	_clock += delta
	if _paint == null:
		return
	_paint.set_shader_parameter("grass_clock", _clock)
	var walkers := PackedVector4Array()
	for one in Net.heroes().slice(0, 4):
		var spot: Vector3 = one.get_global_transform_interpolated().origin
		walkers.append(Vector4(spot.x, 0, spot.z, 1.0))
	walkers.resize(4)
	_paint.set_shader_parameter("walkers", walkers)
	var circles := PackedVector4Array()
	for circle: Node3D in get_tree().get_nodes_in_group("circles").slice(0, 8):
		circles.append(Vector4(circle.global_position.x, 0, circle.global_position.z, circle.radius))
	circles.resize(8)
	_paint.set_shader_parameter("circles", circles)


## The tufts close to a spot.
func _near(spot: Vector3, radius: float) -> Array:
	var found := []
	var reach := int(radius / 2.0) + 1
	var middle := Vector2i(roundi(spot.x / 2.0), roundi(spot.z / 2.0))
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			for tuft: Array in _cells.get(middle + Vector2i(x, y), []):
				var gap := Vector2(tuft[2].x - spot.x, tuft[2].z - spot.z).length()
				if gap < radius * randf_range(0.8, 1.05) and tuft[2].y < 0.5:
					found.append([tuft, gap])
	return found


## Sets the grass on fire. The fire runs outwards and sometimes creeps on a bit.
func burn(spot: Vector3, radius: float, spreads := 2) -> void:
	var count := 0
	for found: Array in _near(spot, radius):
		var tuft: Array = found[0]
		var key := [tuft[0], tuft[1]]
		if _burnt.has(key):
			continue
		_burnt[key] = true
		count += 1
		tuft[0].set_instance_custom_data(tuft[1], Color(_clock + found[1] * 0.2 + randf() * 0.25, 0, 0, 0))
	if count < 5 or _fires >= MOST_FIRES:
		return
	_fires += 1
	var world := get_parent()
	Effects.ground_fire(world, spot, radius, 2.0)
	Effects.mark(world, spot, radius * 1.05, Color(0.06, 0.045, 0.03, 0.62), 25.0)
	get_tree().create_timer(1.1, false).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		_fires -= 1
		if spreads > 0:
			for i in 2:
				if randf() < 0.6:
					var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
					burn(spot + way * radius * 0.95, radius * 0.6, spreads - 1))


## Black and short at once, without a fire.
func wither(spot: Vector3, radius: float) -> void:
	for found: Array in _near(spot, radius):
		var tuft: Array = found[0]
		var key := [tuft[0], tuft[1]]
		if not _burnt.has(key):
			_burnt[key] = true
			tuft[0].set_instance_custom_data(tuft[1], Color(maxf(_clock - 2.0 + randf(), 0.01), 0, 0, 0))


## Covers the grass with frost for some seconds.
func freeze(spot: Vector3, radius: float) -> void:
	for found: Array in _near(spot, radius):
		var tuft: Array = found[0]
		if not _burnt.has([tuft[0], tuft[1]]):
			tuft[0].set_instance_custom_data(tuft[1], Color(0, _clock + found[1] * 0.04, 0, 0))
