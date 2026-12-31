extends RefCounted
## Simple shapes and flat cartoon colors with a dark outline, shared by monsters and scenery.

static var _meshes := {}
static var _paints := {}
static var _outline: StandardMaterial3D


## ball, stone, cone (point up), stick and box. All fit in a box from -1 to 1, so scale them.
static func mesh(id: String) -> Mesh:
	if _meshes.has(id):
		return _meshes[id]
	if id == "stone":
		_meshes[id] = _stone()
		return _meshes[id]
	var made: PrimitiveMesh
	match id:
		"ball":
			made = SphereMesh.new()
			made.radius = 1.0
			made.height = 2.0
			made.radial_segments = 18
			made.rings = 9
		"cone", "stick":
			made = CylinderMesh.new()
			made.top_radius = 0.0 if id == "cone" else 1.0
			made.bottom_radius = 1.0
			made.height = 2.0
			made.radial_segments = 16
			made.rings = 1
		_:
			made = BoxMesh.new()
			made.size = Vector3.ONE * 2.0
	_meshes[id] = made
	return made


## A ball with a few flat sides and a bit crooked.
static func _stone() -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 7
	ball.rings = 3
	var arrays := ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)   # flat sides
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		var point := points[i]
		var odd := sin(roundf(point.x * 20.0) * 12.9 + roundf(point.y * 20.0) * 7.3 + roundf(point.z * 20.0) * 4.1)
		tool.add_vertex(point * (1.0 + odd * 0.13))
	tool.generate_normals()
	return tool.commit()


static func outline() -> StandardMaterial3D:
	if _outline == null:
		_outline = StandardMaterial3D.new()
		_outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_outline.albedo_color = Color(0.07, 0.05, 0.08)
		_outline.cull_mode = BaseMaterial3D.CULL_FRONT
		_outline.grow = true
		_outline.grow_amount = 0.07
	return _outline


static func new_paint(color: Color, outlined := true) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 1.0
	paint.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	paint.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if outlined:
		paint.next_pass = outline()
	return paint


## The same color is shared by everything that uses it. bright: glows, no shadow and no outline.
static func paint(color: Color, bright := false) -> StandardMaterial3D:
	var key := [color, bright]
	if not _paints.has(key):
		_paints[key] = new_paint(color, not bright)
		if bright:
			_paints[key].shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _paints[key]


static func part(parent: Node3D, id: String, spot: Vector3, scale: Vector3, material: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh(id)
	made.material_override = material
	made.position = spot
	made.scale = scale
	made.rotation_degrees = turn
	parent.add_child(made)
	return made
