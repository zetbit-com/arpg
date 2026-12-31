extends Node3D
## The chest in the hideout. F opens the stash, see stash.gd.

const Shapes := preload("res://scripts/shapes.gd")


func _ready() -> void:
	add_to_group("devices")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var wood := Shapes.paint(Color(0.30, 0.20, 0.42))
	var gold := Shapes.paint(Color(0.96, 0.76, 0.32))
	Shapes.part(self, "box", Vector3(0, 0.42, 0), Vector3(0.95, 0.42, 0.6), wood)
	Shapes.part(self, "box", Vector3(0, 0.98, 0), Vector3(0.98, 0.16, 0.63), Shapes.paint(Color(0.38, 0.26, 0.52)))
	Shapes.part(self, "box", Vector3(0, 0.80, 0), Vector3(1.0, 0.05, 0.65), gold)
	for side: float in [-0.7, 0.7]:
		Shapes.part(self, "box", Vector3(side, 0.58, 0), Vector3(0.07, 0.58, 0.65), gold)
	Shapes.part(self, "box", Vector3(0, 0.72, 0.64), Vector3(0.15, 0.19, 0.05), gold)
	var label := Label3D.new()
	label.text = "Stash\n[F]  Open"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 48
	label.outline_size = 14
	label.pixel_size = 0.007
	label.modulate = Color(1.0, 0.88, 0.6)
	label.position.y = 2.2
	add_child(label)


func use() -> bool:
	Gems.open_window.emit("stash")
	return true
