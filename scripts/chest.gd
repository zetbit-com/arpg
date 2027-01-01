extends Node3D
## A chest at the side of the path. F opens it when the hero is close. Then it disappears.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")
const Loot := preload("res://scripts/loot.gd")

var hero: Node3D
var golden := false
var event_name := ""      # the reward of an event has one more shard
var _lid: MeshInstance3D
var _opened := false
var number := -1          # its place in the map, so it stays open when the group comes back into the map


func _ready() -> void:
	add_to_group("chests")
	var wood := Color(0.45, 0.28, 0.14)
	var metal := Color(1.0, 0.8, 0.3) if golden else Color(0.6, 0.6, 0.65)
	_box(Vector3(1.3, 0.6, 0.85), Vector3(0, 0.3, 0), wood)
	_box(Vector3(1.36, 0.12, 0.91), Vector3(0, 0.5, 0), metal)
	_lid = _box(Vector3(1.34, 0.3, 0.9), Vector3(0, 0.75, 0), wood.lightened(0.12))
	_box(Vector3(0.22, 0.28, 0.1), Vector3(0, 0.6, 0.45), metal)
	if golden:
		Effects.trail(self, Color(1.0, 0.9, 0.5), Color(1.0, 0.7, 0.2, 0.0), 10, 0.08, 1.2, 1.2).emission_sphere_radius = 0.9
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.4)
	light.light_energy = 2.5 if golden else 1.2
	light.omni_range = 5.0
	light.position.y = 1.4
	add_child(light)
	var label := Label3D.new()
	label.text = "[F]  Golden Chest" if golden else "[F]  Chest"
	if event_name != "":
		label.text = "[F]  Chest of the " + event_name.trim_prefix("The ")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 48
	label.outline_size = 14
	label.pixel_size = 0.007
	label.modulate = metal.lightened(0.3)
	label.position.y = 1.7
	label.name = "Label"
	add_child(label)


func open() -> void:
	if _opened:
		return
	_opened = true
	if number >= 0:
		Net.opened_chests[number] = true
	remove_from_group("chests")
	$Label.visible = false
	Sound.play("chest")
	Effects.burst(get_parent(), global_position + Vector3.UP * 0.9, Color(1.0, 0.92, 0.5), Color(1.0, 0.7, 0.2, 0.0), 26, 6.0, 0.13, 0.8)
	Effects.flash(get_parent(), global_position + Vector3.UP, Color(1.0, 0.8, 0.4), 6.0, 5.0)
	var tween := create_tween().set_parallel()
	tween.tween_property(_lid, "rotation:x", -1.3, 0.25)
	tween.tween_property(_lid, "position", Vector3(0, 0.95, -0.5), 0.25)
	tween.chain().tween_interval(0.5)
	tween.chain().tween_property(self, "scale", Vector3.ONE * 0.01, 0.25) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
	var drops := Gems.chest_drops(Progress.level + Net.challenge, golden)
	if event_name != "":
		drops.append_array(Gems.Relics.of_event(event_name, Progress.level + Net.challenge))
		for i in Net.more("event_items"):
			drops.append(Gear.make(Gear.SLOTS.pick_random(), 2, Progress.level + Net.challenge))
		drops.append({"kind": "shards", "id": "", "level": 1, "count": 1})
	for i in drops.size():
		var loot := Loot.new()
		loot.item = drops[i]
		var side := Vector3.BACK.rotated(Vector3.UP, (i - (drops.size() - 1) / 2.0) * 0.9)
		loot.position = global_position + side * 1.5
		get_parent().add_child(loot)


func _box(size: Vector3, spot: Vector3, color: Color) -> MeshInstance3D:
	var part := Shapes.part(self, "box", spot, size / 2.0, Shapes.paint(color))
	return part
