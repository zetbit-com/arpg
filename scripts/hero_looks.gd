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
	var arm: Node3D
	match hero_class:
		"duelist": arm = _duelist(body, cloth, walk)
		"sorceress": arm = _sorceress(body, cloth, walk)
		"warrior": arm = _warrior(body, cloth, walk)
		_: arm = _light(body, cloth, walk, hero_class)
	root.set_meta("hand_arm", arm)
	root.set_meta("walk", walk)
	return root


static func _face(body: Node3D) -> void:
	Shapes.part(body, "ball", Vector3(0, 1.38, 0), Vector3(0.27, 0.28, 0.27), Shapes.paint(SKIN))
	Shapes.part(body, "ball", Vector3(0, 1.36, -0.28), Vector3.ONE * 0.055, Shapes.paint(SKIN.darkened(0.12)))
	for side: float in [-1.0, 1.0]:
		Shapes.part(body, "ball", Vector3(0.1 * side, 1.42, -0.25), Vector3(0.04, 0.055, 0.03), Shapes.paint(DARK, true))


## The Sorceress: a robe, long hair and a pointed hat with a bent tip.
static func _sorceress(body: Node3D, cloth: Material, walk: Node) -> Node3D:
	var gold := Shapes.paint(GOLD)
	Shapes.part(body, "cone", Vector3(0, 0.82, 0), Vector3(0.44, 0.62, 0.38), cloth)
	Shapes.part(body, "ball", Vector3(0, 1.02, 0), Vector3(0.33, 0.28, 0.27), cloth)
	Shapes.part(body, "stick", Vector3(0, 0.80, 0), Vector3(0.27, 0.045, 0.24), gold)
	_face(body)
	var hair := Shapes.paint(Color(0.86, 0.80, 0.62))
	Shapes.part(body, "ball", Vector3(0, 1.42, 0.08), Vector3(0.3, 0.3, 0.28), hair)
	Shapes.part(body, "ball", Vector3(0, 1.12, 0.22), Vector3(0.25, 0.4, 0.13), hair, Vector3(-8, 0, 0))
	for side: float in [-1.0, 1.0]:
		Shapes.part(body, "ball", Vector3(0.24 * side, 1.2, -0.04), Vector3(0.08, 0.3, 0.1), hair, Vector3(0, 0, -6.0 * side))
	Shapes.part(body, "stick", Vector3(0, 1.57, 0.02), Vector3(0.44, 0.025, 0.42), cloth, Vector3(-8, 0, 0))
	Shapes.part(body, "stick", Vector3(0, 1.63, 0.03), Vector3(0.275, 0.045, 0.27), gold, Vector3(-8, 0, 0))
	Shapes.part(body, "cone", Vector3(0, 1.87, 0.06), Vector3(0.265, 0.28, 0.26), cloth, Vector3(8, 0, 0))
	Shapes.part(body, "cone", Vector3(0.06, 2.1, 0.17), Vector3(0.11, 0.17, 0.11), cloth, Vector3(48, 0, -18))
	return MonsterLooks._limb(body, walk, Vector3(-0.32, 1.12, 0), 0.46, 0.11, cloth, 0.0, Shapes.paint(SKIN), 1.05)


## The four with leather and cloth: each has his own head and back.
static func _light(body: Node3D, cloth: StandardMaterial3D, walk: Node, hero_class: String) -> Node3D:
	var leather := Shapes.paint(LEATHER)
	var dark := Shapes.paint(DARK.lightened(0.08))
	var gold := Shapes.paint(GOLD)
	Shapes.part(body, "ball", Vector3(0, 0.98, 0), Vector3(0.33, 0.34, 0.26), leather if hero_class in ["ranger", "mercenary"] else cloth)
	Shapes.part(body, "cone", Vector3(0, 0.7, 0), Vector3(0.36, 0.34, 0.31), cloth)
	Shapes.part(body, "stick", Vector3(0, 0.78, 0), Vector3(0.28, 0.045, 0.24), leather if hero_class != "ranger" else dark)
	_face(body)
	match hero_class:
		"ranger":   # a green hood with a feather, and a quiver
			Shapes.part(body, "ball", Vector3(0, 1.47, 0.07), Vector3(0.33, 0.32, 0.32), cloth)
			Shapes.part(body, "cone", Vector3(0, 1.62, 0.33), Vector3(0.18, 0.26, 0.18), cloth, Vector3(62, 0, 0))
			Shapes.part(body, "ball", Vector3(0.25, 1.68, 0.12), Vector3(0.03, 0.2, 0.06), Shapes.paint(Color(0.95, 0.85, 0.35)), Vector3(35, 0, -20))
			Shapes.part(body, "stick", Vector3(0.1, 1.12, 0.32), Vector3(0.11, 0.3, 0.11), leather, Vector3(-15, 0, 22))
			for i in 3:
				Shapes.part(body, "ball", Vector3(-0.06 + i * 0.07, 1.48, 0.38), Vector3(0.035, 0.09, 0.035), Shapes.paint(WHITE))
		"mercenary":   # a wide hat, a scarf and grenades at the belt
			Shapes.part(body, "stick", Vector3(0, 1.57, 0.0), Vector3(0.52, 0.03, 0.5), leather, Vector3(-6, 0, 0))
			Shapes.part(body, "stick", Vector3(0, 1.70, 0.02), Vector3(0.27, 0.14, 0.27), leather, Vector3(-6, 0, 0))
			Shapes.part(body, "stick", Vector3(0, 1.62, 0.01), Vector3(0.285, 0.04, 0.285), cloth, Vector3(-6, 0, 0))
			Shapes.part(body, "ball", Vector3(0, 1.18, -0.02), Vector3(0.3, 0.11, 0.28), cloth)
			for side: float in [-1.0, 1.0]:
				Shapes.part(body, "ball", Vector3(0.27 * side, 0.72, -0.17), Vector3.ONE * 0.09, Shapes.paint(Color(0.3, 0.3, 0.34)))
		"shadow":   # a dark hood, a mask and a long scarf
			Shapes.part(body, "ball", Vector3(0, 1.46, 0.06), Vector3(0.33, 0.33, 0.33), cloth)
			Shapes.part(body, "ball", Vector3(0, 1.29, -0.1), Vector3(0.24, 0.14, 0.22), dark)
			Shapes.part(body, "ball", Vector3(0, 1.17, 0.02), Vector3(0.27, 0.09, 0.25), Shapes.paint(Color(0.75, 0.16, 0.2)))
			Shapes.part(body, "ball", Vector3(0.12, 1.02, 0.36), Vector3(0.08, 0.05, 0.3), Shapes.paint(Color(0.75, 0.16, 0.2)), Vector3(-28, 14, 0))
			Shapes.part(body, "box", Vector3(0, 0.98, -0.24), Vector3(0.035, 0.26, 0.02), dark, Vector3(0, 0, 38))
			Shapes.part(body, "ball", Vector3(0, 0.8, -0.24), Vector3.ONE * 0.05, gold)
		"huntress":   # braids, a band with a feather, a fur collar
			var braids := Shapes.paint(Color(0.55, 0.26, 0.12))
			Shapes.part(body, "ball", Vector3(0, 1.47, 0.06), Vector3(0.31, 0.29, 0.31), braids)
			for side: float in [-1.0, 1.0]:
				for i in 3:
					Shapes.part(body, "ball", Vector3(0.27 * side, 1.26 - i * 0.15, 0.04), Vector3(0.075, 0.1, 0.075), braids)
			Shapes.part(body, "stick", Vector3(0, 1.5, -0.01), Vector3(0.315, 0.035, 0.315), gold)
			Shapes.part(body, "ball", Vector3(-0.22, 1.74, 0.1), Vector3(0.03, 0.2, 0.07), Shapes.paint(Color(0.35, 0.75, 0.8)), Vector3(25, 0, 18))
			Shapes.part(body, "ball", Vector3(0, 1.15, 0.03), Vector3(0.36, 0.12, 0.3), Shapes.paint(Color(0.82, 0.74, 0.60)))
		"monk":   # a shaved head, a red mark, prayer beads and a wide sash
			Shapes.part(body, "ball", Vector3(0, 1.66, -0.1), Vector3(0.05, 0.03, 0.05), Shapes.paint(Color(0.85, 0.2, 0.15)))
			for i in 9:
				var at := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 9.0)
				Shapes.part(body, "ball", Vector3(at.x * 0.27, 1.13 + at.z * 0.08, at.z * 0.24), Vector3.ONE * 0.065, Shapes.paint(Color(0.50, 0.28, 0.14)))
			Shapes.part(body, "stick", Vector3(0, 0.78, 0), Vector3(0.3, 0.09, 0.26), Shapes.paint(Color(0.85, 0.35, 0.12)))
			Shapes.part(body, "box", Vector3(0.14, 0.55, -0.27), Vector3(0.07, 0.24, 0.02), Shapes.paint(Color(0.85, 0.35, 0.12)))
			Shapes.part(body, "ball", Vector3(0.16, 1.1, 0), Vector3(0.24, 0.2, 0.25), cloth)
		"druid":   # antlers, a beard of moss and a cloak of leaves
			var moss := Shapes.paint(Color(0.45, 0.58, 0.28))
			var horn := Shapes.paint(Color(0.80, 0.68, 0.48))
			Shapes.part(body, "ball", Vector3(0, 1.48, 0.08), Vector3(0.33, 0.31, 0.31), cloth)
			Shapes.part(body, "ball", Vector3(0, 1.19, -0.2), Vector3(0.18, 0.2, 0.12), moss)
			for side: float in [-1.0, 1.0]:
				Shapes.part(body, "stick", Vector3(0.22 * side, 1.85, 0.05), Vector3(0.035, 0.22, 0.035), horn, Vector3(0, 0, -28.0 * side))
				Shapes.part(body, "stick", Vector3(0.38 * side, 2.02, 0.05), Vector3(0.028, 0.14, 0.028), horn, Vector3(0, 0, -62.0 * side))
				Shapes.part(body, "stick", Vector3(0.30 * side, 2.08, -0.02), Vector3(0.028, 0.13, 0.028), horn, Vector3(-20, 0, 5.0 * side))
				Shapes.part(body, "ball", Vector3(0.36 * side, 1.14, 0), Vector3(0.17, 0.1, 0.18), moss)
			for i in 4:
				Shapes.part(body, "ball", Vector3(-0.21 + i * 0.14, 0.8 - (i % 2) * 0.1, 0.3), Vector3(0.11, 0.24, 0.04), moss)
		_:   # the Witch: a skull mask with horns under a hood
			Shapes.part(body, "cone", Vector3(0, 0.6, 0), Vector3(0.43, 0.5, 0.38), cloth)
			Shapes.part(body, "ball", Vector3(0, 1.47, 0.09), Vector3(0.34, 0.33, 0.32), cloth)
			var bone := Shapes.paint(Color(0.94, 0.92, 0.84))
			Shapes.part(body, "ball", Vector3(0, 1.41, -0.14), Vector3(0.24, 0.23, 0.17), bone)
			Shapes.part(body, "box", Vector3(0, 1.24, -0.2), Vector3(0.11, 0.06, 0.07), bone)
			for side: float in [-1.0, 1.0]:
				Shapes.part(body, "ball", Vector3(0.095 * side, 1.43, -0.29), Vector3(0.06, 0.065, 0.04), Shapes.paint(Color(0.9, 0.35, 1.8), true))
				Shapes.part(body, "cone", Vector3(0.3 * side, 1.72, 0.0), Vector3(0.06, 0.2, 0.06), bone, Vector3(0, 0, -28.0 * side))
				Shapes.part(body, "ball", Vector3(0.36 * side, 1.16, 0), Vector3(0.15, 0.1, 0.16), bone)
	return MonsterLooks._limb(body, walk, Vector3(-0.32, 1.12, 0), 0.46, 0.1, cloth, 0.0, Shapes.paint(SKIN) if hero_class != "shadow" else dark, 1.1)


## Iron plates, a helmet with a plume and a round shield.
static func _duelist(body: Node3D, cloth: Material, walk: Node) -> Node3D:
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


## The Warrior: a bald giant with a beard, heavy shoulders and an apron of leather.
static func _warrior(body: Node3D, cloth: Material, walk: Node) -> Node3D:
	var iron := Shapes.paint(IRON.darkened(0.15))
	var skin := Shapes.paint(SKIN)
	var beard := Shapes.paint(Color(0.60, 0.26, 0.10))
	Shapes.part(body, "ball", Vector3(0, 1.0, 0), Vector3(0.45, 0.42, 0.34), skin)
	Shapes.part(body, "cone", Vector3(0, 0.66, 0), Vector3(0.42, 0.32, 0.36), cloth)
	Shapes.part(body, "box", Vector3(0, 0.84, -0.27), Vector3(0.24, 0.3, 0.05), Shapes.paint(LEATHER))
	Shapes.part(body, "stick", Vector3(0, 0.74, 0), Vector3(0.36, 0.06, 0.3), Shapes.paint(LEATHER))
	_face(body)
	Shapes.part(body, "ball", Vector3(0, 1.2, -0.18), Vector3(0.22, 0.22, 0.14), beard)
	Shapes.part(body, "ball", Vector3(0, 1.66, 0.08), Vector3(0.07, 0.1, 0.2), beard)
	for side: float in [-1.0, 1.0]:
		Shapes.part(body, "ball", Vector3(0.46 * side, 1.2, 0), Vector3(0.24, 0.19, 0.24), iron)
		Shapes.part(body, "cone", Vector3(0.5 * side, 1.44, 0), Vector3(0.07, 0.15, 0.07), iron, Vector3(0, 0, -18.0 * side))
	return MonsterLooks._limb(body, walk, Vector3(-0.45, 1.12, 0), 0.46, 0.14, skin, 0.0, skin, 1.15)


## The other shapes of the Druid.
static func beast(kind: String) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var walk := Walk.new()
	walk.body = body
	root.add_child(walk)
	match kind:
		"bear":
			var fur := Shapes.paint(Color(0.42, 0.27, 0.16))
			var dark := Shapes.paint(Color(0.26, 0.16, 0.10))
			for side: float in [-1.0, 1.0]:
				MonsterLooks._limb(body, walk, Vector3(0.38 * side, 0.75, 0.55), 0.6, 0.2, fur, 0.0 if side > 0 else PI, dark, 1.3)
				MonsterLooks._limb(body, walk, Vector3(0.42 * side, 0.85, -0.5), 0.7, 0.22, fur, PI if side > 0 else 0.0, dark, 1.35)
				Shapes.part(body, "ball", Vector3(0.26 * side, 1.72, -0.85), Vector3(0.13, 0.13, 0.08), fur)
				Shapes.part(body, "ball", Vector3(0.14 * side, 1.5, -1.28), Vector3(0.05, 0.06, 0.04), Shapes.paint(Color(2.0, 1.2, 0.3), true))
			Shapes.part(body, "ball", Vector3(0, 1.05, 0.1), Vector3(0.66, 0.62, 0.95), fur)
			Shapes.part(body, "ball", Vector3(0, 1.3, -0.35), Vector3(0.6, 0.55, 0.5), fur)
			Shapes.part(body, "ball", Vector3(0, 1.42, -0.95), Vector3(0.38, 0.36, 0.38), fur)
			Shapes.part(body, "ball", Vector3(0, 1.3, -1.28), Vector3(0.19, 0.16, 0.2), Shapes.paint(Color(0.60, 0.44, 0.30)))
			Shapes.part(body, "ball", Vector3(0, 1.36, -1.46), Vector3(0.08, 0.06, 0.05), dark)
		"wyvern":
			var scale_paint := Shapes.paint(Color(0.30, 0.38, 0.42))
			var wing := Shapes.paint(Color(0.44, 0.30, 0.46))
			for side: float in [-1.0, 1.0]:
				MonsterLooks._limb(body, walk, Vector3(0.24 * side, 0.62, 0.1), 0.5, 0.13, scale_paint, 0.0 if side > 0 else PI, null, 1.4)
				Shapes.part(body, "ball", Vector3(0.75 * side, 1.35, 0.1), Vector3(0.62, 0.05, 0.42), wing, Vector3(0, 20.0 * side, 22.0 * side))
				Shapes.part(body, "stick", Vector3(0.68 * side, 1.38, -0.2), Vector3(0.04, 0.6, 0.04), scale_paint, Vector3(0, 0, -68.0 * side))
				Shapes.part(body, "cone", Vector3(0.12 * side, 1.95, -0.72), Vector3(0.05, 0.18, 0.05), Shapes.paint(Color(0.85, 0.80, 0.65)), Vector3(40, 0, 0))
				Shapes.part(body, "ball", Vector3(0.11 * side, 1.78, -0.98), Vector3(0.045, 0.05, 0.04), Shapes.paint(Color(0.9, 2.0, 0.5), true))
			Shapes.part(body, "ball", Vector3(0, 1.0, 0.1), Vector3(0.36, 0.38, 0.6), scale_paint)
			Shapes.part(body, "ball", Vector3(0, 1.4, -0.45), Vector3(0.2, 0.36, 0.22), scale_paint, Vector3(-28, 0, 0))
			Shapes.part(body, "ball", Vector3(0, 1.72, -0.85), Vector3(0.2, 0.17, 0.32), scale_paint)
			for i in 3:
				Shapes.part(body, "ball", Vector3(0, 0.9 - i * 0.12, 0.75 + i * 0.32), Vector3(0.17 - i * 0.04, 0.15 - i * 0.03, 0.26), scale_paint)
		_:   # a wolf that stands on two legs
			var coat := Shapes.paint(Color(0.62, 0.68, 0.80))
			var light := Shapes.paint(Color(0.86, 0.90, 0.97))
			for side: float in [-1.0, 1.0]:
				MonsterLooks._limb(body, walk, Vector3(0.18 * side, 0.6, 0.05), 0.5, 0.13, coat, 0.0 if side > 0 else PI, light, 1.25)
				MonsterLooks._limb(body, walk, Vector3(0.4 * side, 1.2, -0.05), 0.55, 0.12, coat, PI if side > 0 else 0.0, light, 1.3)
				Shapes.part(body, "cone", Vector3(0.15 * side, 1.93, -0.12), Vector3(0.09, 0.17, 0.06), coat, Vector3(-8, 0, -10.0 * side))
				Shapes.part(body, "ball", Vector3(0.1 * side, 1.64, -0.4), Vector3(0.045, 0.045, 0.04), Shapes.paint(Color(0.8, 1.5, 2.4), true))
			Shapes.part(body, "ball", Vector3(0, 1.08, 0), Vector3(0.38, 0.44, 0.32), coat)
			Shapes.part(body, "ball", Vector3(0, 1.1, -0.17), Vector3(0.24, 0.34, 0.18), light)
			Shapes.part(body, "ball", Vector3(0, 1.6, -0.14), Vector3(0.28, 0.26, 0.28), coat)
			Shapes.part(body, "ball", Vector3(0, 1.53, -0.46), Vector3(0.12, 0.1, 0.22), light)
			Shapes.part(body, "ball", Vector3(0, 1.57, -0.67), Vector3.ONE * 0.055, Shapes.paint(DARK))
			Shapes.part(body, "ball", Vector3(0, 0.8, 0.45), Vector3(0.12, 0.13, 0.36), light, Vector3(-25, 0, 0))
	return root


## The arm that holds the weapon. It turns together with the weapon.
static func weapon_arm(pivot: Node3D, hero_class: String, cloth: Material) -> Node3D:
	var arm := Node3D.new()
	pivot.add_child(arm)
	var duelist := hero_class == "duelist"
	Shapes.part(arm, "ball", Vector3(0.1, 0.05, -0.32), Vector3(0.11, 0.11, 0.27), Shapes.paint(IRON) if duelist else (Shapes.paint(SKIN) if hero_class == "warrior" else cloth))
	Shapes.part(arm, "ball", Vector3(0, 0, -0.56), Vector3.ONE * 0.115, Shapes.paint(IRON.darkened(0.2)) if duelist else Shapes.paint(SKIN))
	return arm


## The arm that holds the staff upright next to the body.
static func staff_arm(rig: Node3D, hero_class: String, cloth: Material) -> Node3D:
	var arm := Node3D.new()
	rig.add_child(arm)
	var duelist := hero_class == "duelist"
	var sleeve := Shapes.part(arm, "ball", Vector3(0.41, 1.05, -0.14), Vector3(0.11, 0.11, 0.24), Shapes.paint(IRON) if duelist else (Shapes.paint(SKIN) if hero_class == "warrior" else cloth))
	sleeve.rotation = Vector3(-0.35, -0.55, 0)
	Shapes.part(arm, "ball", Vector3(0.52, 0.97, -0.32), Vector3(0.12, 0.13, 0.12), Shapes.paint(IRON.darkened(0.2)) if duelist else Shapes.paint(SKIN))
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


static func dagger(look: Node3D) -> void:
	Shapes.part(look, "stick", Vector3(0, 0, -0.56), Vector3(0.045, 0.13, 0.045), Shapes.paint(DARK.lightened(0.15)), Vector3(90, 0, 0))
	Shapes.part(look, "box", Vector3(0, 0, -0.7), Vector3(0.13, 0.04, 0.035), Shapes.paint(GOLD))
	var steel := Shapes.paint(Color(0.74, 0.92, 0.78))
	Shapes.part(look, "box", Vector3(0, 0, -0.93), Vector3(0.065, 0.02, 0.22), steel)
	Shapes.part(look, "cone", Vector3(0, 0, -1.26), Vector3(0.065, 0.13, 0.02), steel, Vector3(-90, 0, 0))


## Held a bit tilted, so it can be seen from above.
static func bow(look: Node3D) -> void:
	var rig := Node3D.new()
	rig.position.z = -0.56
	rig.rotation.z = 0.75
	look.add_child(rig)
	var wood := Shapes.paint(Color(0.52, 0.33, 0.18))
	Shapes.part(rig, "stick", Vector3.ZERO, Vector3(0.05, 0.16, 0.05), Shapes.paint(LEATHER))
	for side: float in [-1.0, 1.0]:
		Shapes.part(rig, "stick", Vector3(0, 0.36 * side, 0.05), Vector3(0.04, 0.26, 0.04), wood, Vector3(14.0 * side, 0, 0))
		Shapes.part(rig, "stick", Vector3(0, 0.74 * side, 0.21), Vector3(0.032, 0.2, 0.032), wood, Vector3(36.0 * side, 0, 0))
		Shapes.part(rig, "stick", Vector3(0, 0.44 * side, 0.32), Vector3(0.008, 0.45, 0.008), Shapes.paint(WHITE, true))
		Shapes.part(rig, "ball", Vector3(0, 0.9 * side, 0.32), Vector3.ONE * 0.045, Shapes.paint(GOLD))


static func crossbow(look: Node3D) -> void:
	var wood := Shapes.paint(Color(0.48, 0.30, 0.18))
	Shapes.part(look, "box", Vector3(0, 0.02, -0.72), Vector3(0.06, 0.06, 0.42), wood)
	Shapes.part(look, "box", Vector3(0, -0.05, -0.4), Vector3(0.05, 0.1, 0.1), wood)
	for side: float in [-1.0, 1.0]:
		Shapes.part(look, "stick", Vector3(0.24 * side, 0.05, -1.03), Vector3(0.04, 0.26, 0.04), Shapes.paint(IRON), Vector3(0, 24.0 * side, 90))
		Shapes.part(look, "stick", Vector3(0.22 * side, 0.06, -0.85), Vector3(0.008, 0.25, 0.008), Shapes.paint(WHITE, true), Vector3(0, -22.0 * side, 90))
	Shapes.part(look, "stick", Vector3(0, 0.1, -0.95), Vector3(0.025, 0.25, 0.025), Shapes.paint(Color(0.9, 0.85, 0.7)), Vector3(90, 0, 0))
	Shapes.part(look, "cone", Vector3(0, 0.1, -1.26), Vector3(0.06, 0.08, 0.06), Shapes.paint(IRON), Vector3(-90, 0, 0))


static func sceptre(look: Node3D) -> void:
	Shapes.part(look, "stick", Vector3(0, 0, -0.8), Vector3(0.04, 0.42, 0.04), Shapes.paint(Color(0.32, 0.24, 0.36)), Vector3(90, 0, 0))
	Shapes.part(look, "ball", Vector3(0, 0, -1.2), Vector3(0.09, 0.09, 0.06), Shapes.paint(GOLD))
	var bone := Shapes.paint(Color(0.94, 0.92, 0.84))
	Shapes.part(look, "ball", Vector3(0, 0.02, -1.4), Vector3(0.16, 0.15, 0.17), bone)
	Shapes.part(look, "box", Vector3(0, -0.1, -1.46), Vector3(0.08, 0.05, 0.08), bone)
	for side: float in [-1.0, 1.0]:
		Shapes.part(look, "ball", Vector3(0.07 * side, 0.09, -1.5), Vector3(0.045, 0.04, 0.045), Shapes.paint(Color(0.9, 0.35, 1.8), true))


static func mace(look: Node3D) -> void:
	Shapes.part(look, "stick", Vector3(0, 0, -0.85), Vector3(0.05, 0.5, 0.05), Shapes.paint(Color(0.42, 0.28, 0.18)), Vector3(90, 0, 0))
	var iron := Shapes.paint(IRON.darkened(0.1))
	Shapes.part(look, "box", Vector3(0, 0, -1.45), Vector3(0.3, 0.19, 0.19), iron)
	for side: float in [-1.0, 1.0]:
		Shapes.part(look, "box", Vector3(0.3 * side, 0, -1.45), Vector3(0.05, 0.23, 0.23), Shapes.paint(GOLD.darkened(0.15)))
	Shapes.part(look, "cone", Vector3(0, 0, -1.74), Vector3(0.09, 0.14, 0.09), iron, Vector3(-90, 0, 0))


static func spear(look: Node3D) -> void:
	Shapes.part(look, "stick", Vector3(0, 0, -0.85), Vector3(0.04, 1.1, 0.04), Shapes.paint(Color(0.50, 0.34, 0.20)), Vector3(90, 0, 0))
	Shapes.part(look, "cone", Vector3(0, 0, -2.15), Vector3(0.12, 0.32, 0.04), Shapes.paint(Color(0.84, 0.90, 0.94)), Vector3(-90, 0, 0))
	Shapes.part(look, "ball", Vector3(0, 0, -1.84), Vector3(0.09, 0.09, 0.07), Shapes.paint(Color(0.25, 0.62, 0.65)))
	for side: float in [-1.0, 1.0]:
		Shapes.part(look, "ball", Vector3(0.07 * side, -0.03, -1.68), Vector3(0.03, 0.03, 0.16), Shapes.paint(Color(0.85, 0.3, 0.2)), Vector3(0, 18.0 * side, 0))


static func quarterstaff(look: Node3D) -> void:
	Shapes.part(look, "stick", Vector3(0, 0, -0.62), Vector3(0.05, 1.15, 0.05), Shapes.paint(Color(0.56, 0.36, 0.20)), Vector3(90, 0, 0))
	for z: float in [0.45, -1.7]:
		Shapes.part(look, "stick", Vector3(0, 0, z), Vector3(0.075, 0.14, 0.075), Shapes.paint(GOLD), Vector3(90, 0, 0))
	Shapes.part(look, "stick", Vector3(0, 0, -0.56), Vector3(0.06, 0.2, 0.06), Shapes.paint(Color(0.80, 0.30, 0.12)), Vector3(90, 0, 0))


static func talisman(look: Node3D) -> void:
	Shapes.part(look, "stick", Vector3(0, 0, -0.72), Vector3(0.035, 0.3, 0.035), Shapes.paint(Color(0.40, 0.28, 0.16)), Vector3(90, 0, 0))
	var torus := TorusMesh.new()
	torus.inner_radius = 0.15
	torus.outer_radius = 0.22
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = Shapes.paint(Color(0.82, 0.72, 0.52))
	ring.position = Vector3(0, 0, -1.2)
	look.add_child(ring)
	Shapes.part(look, "ball", Vector3(0, 0, -1.2), Vector3.ONE * 0.1, Shapes.paint(Color(0.6, 1.9, 0.6), true))
	for side: float in [-1.0, 1.0]:
		Shapes.part(look, "ball", Vector3(0.14 * side, 0, -1.02), Vector3(0.05, 0.02, 0.12), Shapes.paint(Color(0.45, 0.65, 0.30)), Vector3(0, 30.0 * side, 0))
