extends RefCounted
## The model of each kind of monster, made of simple shapes. They are about 1.7 high and look towards -Z.
## skin: the material that changes color when the monster is hit or frozen.

const Shapes := preload("res://scripts/shapes.gd")
const Walk := preload("res://scripts/walk.gd")

const WHITE := Color(0.95, 0.93, 0.85)
const DARK := Color(0.16, 0.12, 0.16)


static func build(kind: String, skin: StandardMaterial3D, size: float) -> Node3D:
	var root := Node3D.new()
	root.scale = Vector3.ONE * size
	var body := Node3D.new()
	root.add_child(body)
	var walk := Walk.new()
	walk.body = body
	root.add_child(walk)
	match kind:
		"spitter": _toad(body, skin, walk)
		"charger": _boar(body, skin, walk)
		"bomber": _bomb(body, skin, walk)
		"caster": _wizard(body, skin, walk)
		"boss": _boss(body, skin, walk)
		"dummy": _dummy(body, skin)
		_: _brute(body, skin, walk)
	return root


## A leg or arm that swings around its upper end.
static func _limb(body: Node3D, walk: Node, spot: Vector3, long: float, thick: float, paint: Material, phase: float,
		end_paint: Material = null, end_size := 1.4, swing := 1.0) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = spot
	body.add_child(pivot)
	Shapes.part(pivot, "ball", Vector3(0, -long * 0.5, 0), Vector3(thick, long * 0.62, thick), paint)
	Shapes.part(pivot, "ball", Vector3(0, -long, -thick * 0.35), Vector3(thick * end_size, thick * end_size * 0.85, thick * end_size * 1.2),
			end_paint if end_paint else paint)
	walk.limbs.append([pivot, phase, swing])
	return pivot


static func _eyes(body: Node3D, spot: Vector3, big: float, color := Color(1.0, 0.9, 0.3), angry := true) -> void:
	for side: float in [-1.0, 1.0]:
		Shapes.part(body, "ball", Vector3(spot.x * side, spot.y, spot.z), Vector3(big, big * (0.7 if angry else 1.0), big * 0.6),
				Shapes.paint(color, true), Vector3(0, 0, -18.0 * side if angry else 0.0))
		Shapes.part(body, "ball", Vector3(spot.x * side * 0.9, spot.y, spot.z - big * 0.5), Vector3.ONE * big * 0.35, Shapes.paint(DARK, true))


static func _horns(body: Node3D, spot: Vector3, long: float, thick: float, lean: float) -> void:
	for side: float in [-1.0, 1.0]:
		Shapes.part(body, "cone", Vector3(spot.x * side, spot.y, spot.z), Vector3(thick, long, thick), Shapes.paint(WHITE), Vector3(0, 0, -lean * side))


## A straw doll on a pole with a target on its belly.
static func _dummy(body: Node3D, straw: Material) -> void:
	var wood := Shapes.paint(Color(0.45, 0.30, 0.19))
	Shapes.part(body, "stick", Vector3(0, 0.45, 0), Vector3(0.07, 0.5, 0.07), wood)
	Shapes.part(body, "stick", Vector3(0, 0.05, 0), Vector3(0.45, 0.05, 0.45), wood)
	Shapes.part(body, "stick", Vector3(0, 1.25, 0), Vector3(0.06, 0.75, 0.06), wood, Vector3(0, 0, 90))
	Shapes.part(body, "ball", Vector3(0, 1.05, 0), Vector3(0.40, 0.45, 0.34), straw)
	Shapes.part(body, "ball", Vector3(0, 1.72, 0), Vector3(0.27, 0.28, 0.27), straw)
	for side: float in [-1.0, 1.0]:
		Shapes.part(body, "ball", Vector3(0.72 * side, 1.25, 0), Vector3(0.14, 0.12, 0.12), straw)
		Shapes.part(body, "ball", Vector3(0.1 * side, 1.76, -0.24), Vector3(0.045, 0.045, 0.03), Shapes.paint(Color(0.12, 0.1, 0.1), true))
	for ring: Array in [[0.26, Color(0.92, 0.9, 0.85)], [0.18, Color(0.82, 0.2, 0.18)], [0.09, Color(0.95, 0.9, 0.85)]]:
		Shapes.part(body, "ball", Vector3(0, 1.05, -0.33 - (0.26 - ring[0]) * 0.25), Vector3(ring[0], ring[0], 0.05), Shapes.paint(ring[1], true))


## A stocky imp with horns and big fists.
static func _brute(body: Node3D, skin: Material, walk: Node) -> void:
	var cloth := Shapes.paint(Color(0.36, 0.23, 0.15))
	for side: float in [-1.0, 1.0]:
		_limb(body, walk, Vector3(0.2 * side, 0.5, 0), 0.4, 0.13, skin, 0.0 if side > 0 else PI, cloth)
		_limb(body, walk, Vector3(0.47 * side, 1.08, 0), 0.52, 0.12, skin, PI if side > 0 else 0.0, null, 1.7)
	Shapes.part(body, "ball", Vector3(0, 0.82, 0), Vector3(0.45, 0.45, 0.36), skin)
	Shapes.part(body, "ball", Vector3(0, 0.55, 0), Vector3(0.40, 0.18, 0.34), cloth)
	Shapes.part(body, "ball", Vector3(0, 1.38, -0.1), Vector3(0.32, 0.29, 0.29), skin)
	_horns(body, Vector3(0.27, 1.68, -0.08), 0.2, 0.09, 28.0)
	_eyes(body, Vector3(0.13, 1.43, -0.37), 0.085)
	for side: float in [-1.0, 1.0]:
		Shapes.part(body, "cone", Vector3(0.1 * side, 1.27, -0.36), Vector3(0.035, 0.07, 0.035), Shapes.paint(WHITE, true))


## A fat toad with eyes on top.
static func _toad(body: Node3D, skin: Material, walk: Node) -> void:
	for side: float in [-1.0, 1.0]:
		_limb(body, walk, Vector3(0.42 * side, 0.36, 0.22), 0.26, 0.17, skin, 0.0 if side > 0 else PI)
		_limb(body, walk, Vector3(0.36 * side, 0.36, -0.28), 0.26, 0.11, skin, PI if side > 0 else 0.0)
		Shapes.part(body, "ball", Vector3(0.24 * side, 1.12, -0.18), Vector3.ONE * 0.19, skin)
	Shapes.part(body, "ball", Vector3(0, 0.65, 0), Vector3(0.55, 0.48, 0.55), skin)
	Shapes.part(body, "ball", Vector3(0, 0.52, -0.14), Vector3(0.45, 0.36, 0.45), Shapes.paint(Color(0.85, 0.88, 0.55)))
	Shapes.part(body, "ball", Vector3(0, 0.78, -0.45), Vector3(0.32, 0.07, 0.13), Shapes.paint(Color(0.35, 0.08, 0.12), true))
	_eyes(body, Vector3(0.24, 1.16, -0.33), 0.11, Color(1.0, 0.95, 0.5), false)
	for wart: Vector3 in [Vector3(0.25, 1.0, 0.2), Vector3(-0.2, 1.05, 0.25), Vector3(0.0, 0.95, 0.42)]:
		Shapes.part(body, "ball", wart, Vector3.ONE * 0.08, Shapes.paint(Color(0.75, 0.9, 0.3)))


## A boar on four legs with tusks.
static func _boar(body: Node3D, skin: Material, walk: Node) -> void:
	var mane := Shapes.paint(Color(0.32, 0.17, 0.10))
	for side: float in [-1.0, 1.0]:
		_limb(body, walk, Vector3(0.24 * side, 0.45, -0.3), 0.36, 0.1, skin, 0.0 if side > 0 else PI, mane, 1.2)
		_limb(body, walk, Vector3(0.24 * side, 0.45, 0.38), 0.36, 0.1, skin, PI if side > 0 else 0.0, mane, 1.2)
		Shapes.part(body, "cone", Vector3(0.2 * side, 0.72, -0.92), Vector3(0.06, 0.18, 0.06), Shapes.paint(WHITE), Vector3(-25, 0, -22.0 * side))
		Shapes.part(body, "cone", Vector3(0.22 * side, 1.18, -0.42), Vector3(0.09, 0.14, 0.05), skin, Vector3(0, 0, -25.0 * side))
	Shapes.part(body, "ball", Vector3(0, 0.75, 0.1), Vector3(0.42, 0.42, 0.62), skin)
	Shapes.part(body, "ball", Vector3(0, 0.82, -0.52), Vector3(0.32, 0.32, 0.34), skin)
	Shapes.part(body, "ball", Vector3(0, 0.7, -0.84), Vector3(0.17, 0.14, 0.14), Shapes.paint(Color(0.85, 0.5, 0.45)))
	for i in 5:
		Shapes.part(body, "cone", Vector3(0, 1.16 - i * i * 0.012, -0.35 + i * 0.22), Vector3(0.07, 0.17, 0.12), mane, Vector3(25, 0, 0))
	_eyes(body, Vector3(0.16, 0.98, -0.77), 0.07, Color(1.0, 0.35, 0.2))


## A living bomb with a burning fuse.
static func _bomb(body: Node3D, skin: Material, walk: Node) -> void:
	var dark := Shapes.paint(DARK)
	for side: float in [-1.0, 1.0]:
		_limb(body, walk, Vector3(0.2 * side, 0.36, 0), 0.26, 0.09, dark, 0.0 if side > 0 else PI, null, 1.6)
	Shapes.part(body, "ball", Vector3(0, 0.88, 0), Vector3.ONE * 0.56, skin)
	Shapes.part(body, "ball", Vector3(0, 0.88, 0), Vector3(0.58, 0.1, 0.58), dark)
	Shapes.part(body, "stick", Vector3(0, 1.45, 0), Vector3(0.17, 0.08, 0.17), dark)
	Shapes.part(body, "stick", Vector3(0.05, 1.63, 0), Vector3(0.035, 0.14, 0.035), Shapes.paint(WHITE), Vector3(0, 0, -20))
	Shapes.part(body, "ball", Vector3(0.1, 1.8, 0), Vector3.ONE * 0.1, Shapes.paint(Color(1.0, 0.5, 0.1), true))
	_eyes(body, Vector3(0.2, 1.1, -0.5), 0.12, Color(1.0, 1.0, 0.95))


## A floating robe with a dark face and a staff.
static func _wizard(body: Node3D, skin: Material, walk: Node) -> void:
	walk.floats = true
	Shapes.part(body, "cone", Vector3(0, 0.8, 0), Vector3(0.5, 0.68, 0.45), skin)
	Shapes.part(body, "ball", Vector3(0, 1.4, 0), Vector3(0.33, 0.35, 0.33), skin)
	Shapes.part(body, "cone", Vector3(0, 1.78, 0.1), Vector3(0.2, 0.26, 0.2), skin, Vector3(25, 0, 0))
	Shapes.part(body, "ball", Vector3(0, 1.38, -0.14), Vector3(0.24, 0.25, 0.22), Shapes.paint(DARK))
	_eyes(body, Vector3(0.1, 1.42, -0.34), 0.06, Color(0.5, 1.0, 0.95))
	for side: float in [-1.0, 1.0]:
		Shapes.part(body, "ball", Vector3(0.4 * side, 1.0, -0.15), Vector3(0.13, 0.26, 0.13), skin, Vector3(30, 0, 30.0 * side))
	Shapes.part(body, "stick", Vector3(0.52, 0.95, -0.3), Vector3(0.04, 0.75, 0.04), Shapes.paint(Color(0.42, 0.28, 0.18)))
	Shapes.part(body, "ball", Vector3(0.52, 1.78, -0.3), Vector3.ONE * 0.14, Shapes.paint(Color(0.85, 0.5, 1.0), true))


## A horned giant with a crown of spikes, shoulder plates and a cape.
static func _boss(body: Node3D, skin: Material, walk: Node) -> void:
	var iron := Shapes.paint(Color(0.34, 0.34, 0.42))
	var red := Shapes.paint(Color(0.62, 0.12, 0.15))
	for side: float in [-1.0, 1.0]:
		_limb(body, walk, Vector3(0.2 * side, 0.52, 0), 0.42, 0.14, skin, 0.0 if side > 0 else PI, iron, 1.4, 0.8)
		_limb(body, walk, Vector3(0.5 * side, 1.14, 0), 0.6, 0.12, skin, PI if side > 0 else 0.0, iron, 1.8, 0.8)
		Shapes.part(body, "ball", Vector3(0.47 * side, 1.2, 0), Vector3(0.22, 0.17, 0.22), iron)
		Shapes.part(body, "cone", Vector3(0.55 * side, 1.4, 0), Vector3(0.07, 0.15, 0.07), Shapes.paint(WHITE), Vector3(0, 0, -25.0 * side))
	Shapes.part(body, "ball", Vector3(0, 0.88, 0), Vector3(0.46, 0.48, 0.36), skin)
	Shapes.part(body, "ball", Vector3(0, 0.58, 0), Vector3(0.42, 0.16, 0.36), iron)
	Shapes.part(body, "ball", Vector3(0, 0.75, 0.3), Vector3(0.42, 0.62, 0.07), red, Vector3(-12, 0, 0))
	Shapes.part(body, "ball", Vector3(0, 1.45, -0.12), Vector3(0.27, 0.27, 0.26), skin)
	_horns(body, Vector3(0.36, 1.68, -0.1), 0.28, 0.09, 42.0)
	for i in 3:
		Shapes.part(body, "cone", Vector3((i - 1) * 0.12, 1.76, -0.12), Vector3(0.05, 0.13, 0.05), Shapes.paint(Color(1.0, 0.75, 0.25)))
	_eyes(body, Vector3(0.11, 1.49, -0.36), 0.075, Color(1.0, 0.35, 0.2))
	Shapes.part(body, "box", Vector3(0, 1.31, -0.35), Vector3(0.12, 0.025, 0.03), Shapes.paint(WHITE, true))
