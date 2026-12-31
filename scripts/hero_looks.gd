extends RefCounted
## The model of each class, made of simple shapes like the monsters. It looks towards -Z.
## cloth: the material that shows the color of the player and turns red when he is hurt.

const Shapes := preload("res://scripts/shapes.gd")
const MonsterLooks := preload("res://scripts/monster_looks.gd")
const Walk := preload("res://scripts/walk.gd")

const SKIN := Color(0.93, 0.70, 0.54)
const LEATHER := Color(0.40, 0.26, 0.17)
const IRON := Color(0.62, 0.65, 0.72)
const GOLD := Color(0.95, 0.74, 0.28)
const WHITE := Color(0.93, 0.92, 0.88)
const DARK := Color(0.14, 0.11, 0.15)


## The free hand, the one that casts, is saved in "hand_arm", and the walker in "walk".
static func build(hero_class: String, cloth: StandardMaterial3D) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var walk := Walk.new()
	walk.body = body
	root.add_child(walk)
	var boots := Shapes.paint(LEATHER)
	for side: float in [-1.0, 1.0]:
		MonsterLooks._limb(body, walk, Vector3(0.16 * side, 0.5, 0), 0.4, 0.11, cloth, 0.0 if side > 0 else PI, boots, 1.3)
	var arm := _warrior(body, cloth, walk) if hero_class == "warrior" else _mage(body, cloth, walk)
	root.set_meta("hand_arm", arm)
	root.set_meta("walk", walk)
	return root


static func _face(body: Node3D) -> void:
	Shapes.part(body, "ball", Vector3(0, 1.38, 0), Vector3(0.27, 0.28, 0.27), Shapes.paint(SKIN))
	Shapes.part(body, "ball", Vector3(0, 1.36, -0.28), Vector3.ONE * 0.055, Shapes.paint(SKIN.darkened(0.12)))
	for side: float in [-1.0, 1.0]:
		Shapes.part(body, "ball", Vector3(0.1 * side, 1.42, -0.25), Vector3(0.04, 0.055, 0.03), Shapes.paint(DARK, true))


## A robe, a white beard and a pointed hat with a bent tip.
static func _mage(body: Node3D, cloth: Material, walk: Node) -> Node3D:
	var gold := Shapes.paint(GOLD)
	Shapes.part(body, "cone", Vector3(0, 0.82, 0), Vector3(0.44, 0.62, 0.38), cloth)
	Shapes.part(body, "ball", Vector3(0, 1.02, 0), Vector3(0.33, 0.28, 0.27), cloth)
	Shapes.part(body, "stick", Vector3(0, 0.80, 0), Vector3(0.27, 0.045, 0.24), gold)
	_face(body)
	var beard := Shapes.paint(WHITE)
	Shapes.part(body, "ball", Vector3(0, 1.2, -0.2), Vector3(0.2, 0.2, 0.12), beard)
	Shapes.part(body, "cone", Vector3(0, 0.98, -0.24), Vector3(0.13, 0.17, 0.08), beard, Vector3(180, 0, 0))
	Shapes.part(body, "stick", Vector3(0, 1.57, 0.02), Vector3(0.44, 0.025, 0.42), cloth, Vector3(-8, 0, 0))
	Shapes.part(body, "stick", Vector3(0, 1.63, 0.03), Vector3(0.275, 0.045, 0.27), gold, Vector3(-8, 0, 0))
	Shapes.part(body, "cone", Vector3(0, 1.87, 0.06), Vector3(0.265, 0.28, 0.26), cloth, Vector3(8, 0, 0))
	Shapes.part(body, "cone", Vector3(0.06, 2.1, 0.17), Vector3(0.11, 0.17, 0.11), cloth, Vector3(48, 0, -18))
	return MonsterLooks._limb(body, walk, Vector3(-0.32, 1.12, 0), 0.46, 0.11, cloth, 0.0, Shapes.paint(SKIN), 1.05)


## Iron plates, a helmet with a plume and a round shield.
static func _warrior(body: Node3D, cloth: Material, walk: Node) -> Node3D:
	var iron := Shapes.paint(IRON)
	Shapes.part(body, "ball", Vector3(0, 0.98, 0), Vector3(0.39, 0.37, 0.3), iron)
	Shapes.part(body, "cone", Vector3(0, 0.66, 0), Vector3(0.38, 0.3, 0.32), cloth)
	Shapes.part(body, "stick", Vector3(0, 0.74, 0), Vector3(0.31, 0.05, 0.26), Shapes.paint(LEATHER))
	_face(body)
	Shapes.part(body, "ball", Vector3(0, 1.49, 0.03), Vector3(0.31, 0.27, 0.31), iron)
	Shapes.part(body, "box", Vector3(0, 1.36, -0.3), Vector3(0.035, 0.11, 0.03), iron)
	for i in 5:
		Shapes.part(body, "ball", Vector3(0, 1.8 - i * i * 0.022, -0.14 + i * 0.12), Vector3(0.055, 0.13, 0.1), cloth)
	for side: float in [-1.0, 1.0]:
		Shapes.part(body, "ball", Vector3(0.38 * side, 1.16, 0), Vector3(0.18, 0.15, 0.19), iron)
	Shapes.part(body, "ball", Vector3(0, 0.82, 0.28), Vector3(0.33, 0.45, 0.05), cloth, Vector3(-10, 0, 0))
	var arm := MonsterLooks._limb(body, walk, Vector3(-0.4, 1.12, 0), 0.44, 0.11, iron, 0.0, null, 1.1, 0.4)
	Shapes.part(arm, "stick", Vector3(-0.14, -0.38, -0.1), Vector3(0.33, 0.04, 0.33), cloth, Vector3(0, 0, 90))
	Shapes.part(arm, "ball", Vector3(-0.19, -0.38, -0.1), Vector3(0.07, 0.11, 0.11), Shapes.paint(GOLD))
	return arm


## The arm that holds the weapon. It turns together with the weapon.
static func weapon_arm(pivot: Node3D, hero_class: String, cloth: Material) -> Node3D:
	var arm := Node3D.new()
	pivot.add_child(arm)
	var warrior := hero_class == "warrior"
	Shapes.part(arm, "ball", Vector3(0.1, 0.05, -0.32), Vector3(0.11, 0.11, 0.27), Shapes.paint(IRON) if warrior else cloth)
	Shapes.part(arm, "ball", Vector3(0, 0, -0.56), Vector3.ONE * 0.115, Shapes.paint(IRON.darkened(0.2)) if warrior else Shapes.paint(SKIN))
	return arm


## The arm that holds the staff upright next to the body.
static func staff_arm(rig: Node3D, hero_class: String, cloth: Material) -> Node3D:
	var arm := Node3D.new()
	rig.add_child(arm)
	var warrior := hero_class == "warrior"
	var sleeve := Shapes.part(arm, "ball", Vector3(0.41, 1.05, -0.14), Vector3(0.11, 0.11, 0.24), Shapes.paint(IRON) if warrior else cloth)
	sleeve.rotation = Vector3(-0.35, -0.55, 0)
	Shapes.part(arm, "ball", Vector3(0.52, 0.97, -0.32), Vector3(0.12, 0.13, 0.12), Shapes.paint(IRON.darkened(0.2)) if warrior else Shapes.paint(SKIN))
	return arm


## Weapons lie along -Z, the hand holds them at 0.56.
static func sword(look: Node3D) -> void:
	Shapes.part(look, "stick", Vector3(0, 0, -0.55), Vector3(0.045, 0.17, 0.045), Shapes.paint(LEATHER), Vector3(90, 0, 0))
	Shapes.part(look, "ball", Vector3(0, 0, -0.36), Vector3.ONE * 0.07, Shapes.paint(GOLD))
	Shapes.part(look, "box", Vector3(0, 0, -0.73), Vector3(0.2, 0.045, 0.045), Shapes.paint(GOLD))
	var steel := Shapes.paint(Color(0.86, 0.9, 0.96))
	Shapes.part(look, "box", Vector3(0, 0, -1.28), Vector3(0.08, 0.025, 0.52), steel)
	Shapes.part(look, "cone", Vector3(0, 0, -1.93), Vector3(0.08, 0.14, 0.025), steel, Vector3(-90, 0, 0))


static func staff(look: Node3D) -> void:
	var wood := Shapes.paint(Color(0.45, 0.30, 0.19))
	Shapes.part(look, "stick", Vector3(0, 0, -0.9), Vector3(0.045, 0.85, 0.045), wood, Vector3(90, 0, 0))
	Shapes.part(look, "ball", Vector3(0, 0, -1.68), Vector3(0.08, 0.08, 0.1), Shapes.paint(GOLD))
	for side: float in [-1.0, 1.0]:
		Shapes.part(look, "cone", Vector3(0.15 * side, 0, -1.86), Vector3(0.04, 0.2, 0.04), wood, Vector3(-90, 12.0 * side, 0))
	Shapes.part(look, "ball", Vector3(0, 0, -1.93), Vector3.ONE * 0.13, Shapes.paint(Color(0.8, 0.55, 1.0), true))
