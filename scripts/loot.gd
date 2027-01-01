extends Node3D
## A gem or a piece of gear lying on the ground. F pulls it to the hero from a distance.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")

var row := 0            # how high its name stands
var item := {}
var shared_id := -1       # thrown away by a player: everybody sees it, the first one to take it gets it
var mine := false         # I threw it: F takes it back only from very close, so it is not picked up by accident
var _asked := false
var _ghost := false       # it flies to somebody else
var _hero: Node3D
var _speed := 6.0
var _age := 0.0
var _time := randf() * TAU
var _gem: MeshInstance3D


func _ready() -> void:
	if item.kind == "gear" and shared_id < 0 and item.rarity < Settings.loot_shown:
		queue_free()   # the player does not want to see it (options)
		return
	add_to_group("loot")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var color := Gems.item_color(item)
	if item.get("rarity", 0) == 3:
		color = Color(1.0, 0.24, 0.02)   # its light must not look like the yellow of rare items
	var mesh := SphereMesh.new()   # very few sides, so it looks like a cut gem
	mesh.radius = 0.24
	mesh.height = 0.62
	mesh.radial_segments = 6
	mesh.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.6
	material.next_pass = Shapes.outline()
	mesh.material = material
	_gem = MeshInstance3D.new()
	_gem.mesh = mesh
	if item.kind == "gear":
		var box := BoxMesh.new()
		box.size = Vector3(0.5, 0.28, 0.36)
		box.material = material
		_gem.mesh = box
	if item.kind == "orb":
		var orb := SphereMesh.new()
		orb.radius = 0.3
		orb.height = 0.6
		orb.material = material
		material.emission_energy_multiplier = 1.6
		_gem.mesh = orb
	var legendary: bool = item.kind == "orb" or item.get("rarity", 0) == 3
	if legendary:
		if item.kind == "gear" and shared_id < 0:
			Gems.message.emit("Legendary!   " + item.name)
		Effects.wave.call_deferred(get_parent(), position, 3.5, Color(Gems.LEGENDARY * 1.8, 0.95), 0.6)
		Sound.play("legendary")
		var light := OmniLight3D.new()
		light.light_color = color
		light.light_energy = 3.0
		light.omni_range = 6.0
		light.position.y = 1.2
		add_child(light)
	add_child(_gem)
	# The better it is, the higher its light: magic low, rare gear and gems high.
	var worth: float = 2.6
	if item.kind == "gear":
		worth = [0.0, 1.5, 4.2, 7.0][item.rarity]
	elif item.kind == "orb":
		worth = 7.0
	elif item.kind in ["tool", "jewel"]:
		worth = 5.0
	if worth > 0.0:
		Effects.pillar(self, Color(color, 0.75), worth, 0.16 if worth < 4.0 else (0.24 if worth < 6.0 else 0.5))
	if worth > 4.0:
		Effects.trail(self, Color(color.lightened(0.4), 0.9), Color(color, 0.0), 8, 0.09, 1.0, 1.4).emission_sphere_radius = 0.5

	var label := Label3D.new()
	label.text = Gems.stack_name(item)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 48
	label.outline_size = 14
	label.pixel_size = 0.007
	label.modulate = color.lightened(0.3)
	# Names next to each other would cover each other, so some stand higher.
	var taken := []
	for other: Node3D in get_tree().get_nodes_in_group("loot"):
		if other != self and absf(other.position.x - position.x) < 3.0 and absf(other.position.z - position.z) < 0.9:
			taken.append(other.row)
	while taken.has(row) and row < 4:
		row += 1
	label.position = Vector3(0, 1.25, 0) + row * Vector3(0, 0.34, -0.40)   # up on the screen
	add_child(label)
	if item.kind == "gear" and Gear.is_better(item):   # a green arrow above the name
		for one: Array in [[0.60, Color(0.02, 0.10, 0.03), 0.0], [0.38, Color(0.25, 1.0, 0.35), 0.06]]:   # dark edge, green inside
			var arrow := MeshInstance3D.new()
			var prism := PrismMesh.new()
			prism.size = Vector3(one[0], one[0] * 0.85, 0.02)
			prism.material = Shapes.paint(one[1], true)
			arrow.mesh = prism
			arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			arrow.rotation.x = -PI * 0.28    # towards the camera
			arrow.position = label.position + Vector3(0, 0.40 + one[2], -0.30 + one[2])
			add_child(arrow)


## How close a hero must be to take it.
func reach() -> float:
	return Tuning.drop_take_back if mine else Tuning.pickup_range


## Thrown from the hands of a hero.
func throw_from(spot: Vector3) -> void:
	var goal := position
	position = spot
	create_tween().tween_property(self, "position", goal, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## The host gave it to somebody.
func given_to(hero: Node3D, is_me: bool) -> void:
	remove_from_group("loot")
	_ghost = not is_me
	_speed = 6.0
	_hero = hero
	if not is_instance_valid(hero):
		queue_free()


func _process(delta: float) -> void:
	if _gem == null:
		return
	_time += delta
	_age += delta
	# Shards and orbs come by themselves, with Treasure Hunter all gems too. Not what somebody has thrown away.
	if _hero == null and _age > 0.6 and shared_id < 0 and is_instance_valid(Net.local_hero) and not Net.local_hero.is_dead() \
			and (item.kind in ["shards", "orb", "tool", "jewel"] or (item.kind != "gear" and Passives.has("luck"))) and Gems.has_room(item):
		fly_to(Net.local_hero)
	_gem.position.y = 0.55 + sin(_time * 3.0) * 0.08
	_gem.rotation.y = _time * 1.5
	if _hero == null:
		return
	if not is_instance_valid(_hero):
		queue_free()
		return
	_speed += 60.0 * delta
	var goal := _hero.get_global_transform_interpolated().origin
	global_position = global_position.move_toward(goal, _speed * delta)
	if global_position.distance_to(goal) < 0.4:
		if _ghost:
			queue_free()
		elif Gems.add_item(item, true):
			Gems.message.emit("Picked up: " + Gems.stack_name(item))
			Sound.play("pickup")
			queue_free()
		elif shared_id >= 0:   # the bag got full on the way: back to the ground
			Net.drop_item(item, global_position)
			queue_free()
		else:
			_hero = null


## Returns false when it stays on the ground because the bag is full.
func fly_to(hero: Node3D) -> bool:
	if _hero:
		return true
	if not Gems.has_room(item):
		Gems.message.emit("Your bag is full")
		return false
	if shared_id >= 0:
		if not _asked:
			_asked = true
			get_tree().create_timer(1.0).timeout.connect(func() -> void: _asked = false)
			Net.take_shared(shared_id)
		return true
	_speed = 6.0
	_hero = hero
	return true
