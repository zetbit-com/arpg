extends TextureRect
## The picture behind the start screen: a character at a camp fire at night, with a walled city behind him.
## It has its own small 3D world, the map behind it is not drawn meanwhile.

const Shapes := preload("res://scripts/shapes.gd")
const Effects := preload("res://scripts/effects.gd")
const HeroLooks := preload("res://scripts/hero_looks.gd")

var _view := SubViewport.new()
var _world := Node3D.new()
var _stand := Node3D.new()
var _fire := OmniLight3D.new()
var _time := 0.0
var _shown := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_view)
	texture = _view.get_texture()
	_fit()
	get_window().size_changed.connect(_fit)
	_view.add_child(_world)
	_build()


func _fit() -> void:
	_view.size = Vector2i(maxi(get_window().size.x, 64), maxi(get_window().size.y, 64))


func _process(delta: float) -> void:
	_time += delta
	_fire.light_energy = 4.6 + sin(_time * 9.0) * 0.6 + sin(_time * 15.7) * 0.5 + sin(_time * 3.1) * 0.3
	_stand.scale.y = 1.0 + 0.008 * sin(_time * 1.9)    # he breathes


## Another character steps to the fire.
func show_hero(hero_class: String, weapon: String) -> void:
	if _shown == hero_class + weapon:
		return
	_shown = hero_class + weapon
	for old in _stand.get_children():
		_stand.remove_child(old)
		old.queue_free()
	if hero_class == "":
		return
	_stand.add_child(build_hero(hero_class, weapon))


static func build_hero(hero_class: String, weapon: String) -> Node3D:
	var all := Node3D.new()
	var cloth := Shapes.new_paint(Tuning.classes[hero_class].color)
	all.add_child(HeroLooks.build(hero_class, cloth))
	var arm := Node3D.new()
	all.add_child(arm)
	var look := Node3D.new()
	if weapon == "staff":
		look.position = Vector3(0.52, 0.02, -0.32)
		look.rotation = Vector3(PI / 2.0 - 0.05, 0, -0.05)
		HeroLooks.staff(look)
		arm.add_child(look)
		HeroLooks.staff_arm(arm, hero_class, cloth)
	else:
		arm.position = Vector3(0.0, 0.95, 0.0)
		arm.rotation = Vector3(0.85 if weapon in ["mace", "sword", "sceptre", "dagger"] else 0.12, -0.12 if weapon in ["bow", "crossbow"] else (-0.95 if weapon in ["mace", "sword", "sceptre", "dagger"] else -0.3), 0)
		HeroLooks.new().call(weapon, look)
		arm.add_child(look)
		HeroLooks.weapon_arm(arm, hero_class, cloth)
	return all


func _build() -> void:
	var camera := Camera3D.new()
	camera.fov = 34.0
	camera.position = Vector3(0.75, 1.5, 6.3)
	camera.rotation_degrees = Vector3(-4.0, 0, 0)
	_world.add_child(camera)
	var air := Environment.new()
	air.background_mode = Environment.BG_SKY
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.05, 0.08, 0.11)
	sky.sky_curve = 0.22
	sky.sky_horizon_color = Color(0.34, 0.40, 0.41)
	sky.ground_horizon_color = Color(0.10, 0.12, 0.13)
	sky.ground_bottom_color = Color(0.02, 0.02, 0.03)
	sky.sun_angle_max = 0.0
	air.sky = Sky.new()
	air.sky.sky_material = sky
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.35, 0.45, 0.62)
	air.ambient_light_energy = 0.22
	air.fog_enabled = true
	air.fog_light_color = Color(0.13, 0.17, 0.19)
	air.fog_density = 0.006
	air.fog_sky_affect = 0.25
	air.glow_enabled = true
	air.glow_intensity = 0.55
	air.glow_bloom = 0.05
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var place := WorldEnvironment.new()
	place.environment = air
	_world.add_child(place)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-32, 150, 0)    # from behind, so the edges shine
	moon.light_color = Color(0.62, 0.75, 1.0)
	moon.light_energy = 0.55
	moon.shadow_enabled = true
	_world.add_child(moon)
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	_build_ground(dice)
	_build_fire(Vector3(0.55, 0, 0.7), dice)
	_build_ruin(dice)
	_build_city(dice)
	_stand.position = Vector3(-0.95, 0.02, 0.9)
	_stand.rotation_degrees.y = 180.0 + 48.0
	_world.add_child(_stand)


func _build_ground(dice: RandomNumberGenerator) -> void:
	Shapes.part(_world, "box", Vector3(0, -0.5, -4.0), Vector3(14, 0.5, 11), Shapes.paint(Color(0.13, 0.12, 0.12)))
	for i in 90:    # flat stones
		var spot := Vector3(dice.randf_range(-4.5, 5.0), -0.02, dice.randf_range(-3.5, 3.6))
		var wide := dice.randf_range(0.16, 0.42)
		Shapes.part(_world, "stone", spot, Vector3(wide, dice.randf_range(0.04, 0.09), wide * 0.8), Shapes.paint(Color(0.24, 0.22, 0.21).lightened(dice.randi_range(0, 2) * 0.05)), Vector3(0, dice.randf() * 360.0, 0))
	for i in 46:    # a broken wall at the edge
		var x := -5.5 + i * 0.27
		var spot := Vector3(x, dice.randf_range(0.0, 0.25), -2.6 - 0.25 * absf(sin(i * 1.3)))
		Shapes.part(_world, "stone", spot, Vector3(dice.randf_range(0.2, 0.36), dice.randf_range(0.16, 0.34), 0.28), Shapes.paint(Color(0.30, 0.27, 0.25).darkened(dice.randi_range(0, 3) * 0.08)), Vector3(dice.randf_range(-9, 9), dice.randf() * 360.0, dice.randf_range(-9, 9)))
	for spot: Vector3 in [Vector3(2.0, 0.25, -0.6), Vector3(2.55, 0.2, -0.2), Vector3(2.2, 0.62, -0.7), Vector3(1.7, 0.16, -0.9)]:
		Shapes.part(_world, "box", spot, Vector3(0.3, 0.2, 0.24), Shapes.paint(Color(0.36, 0.31, 0.28)), Vector3(dice.randf_range(-6, 6), dice.randf_range(-30, 30), dice.randf_range(-5, 5)))


func _build_fire(spot: Vector3, dice: RandomNumberGenerator) -> void:
	var place := Node3D.new()
	place.position = spot
	_world.add_child(place)
	for i in 11:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 11.0)
		Shapes.part(place, "stone", way * 0.5 + Vector3.UP * 0.05, Vector3.ONE * dice.randf_range(0.09, 0.15), Shapes.paint(Color(0.30, 0.27, 0.26)), Vector3(0, i * 40, 0))
	for i in 9:
		Shapes.part(place, "stick", Vector3(0, 0.12, 0), Vector3(0.025, 0.34, 0.025), Shapes.paint(Color(0.24, 0.15, 0.10)), Vector3(62, i * 41.0, 0))
	Shapes.part(place, "ball", Vector3(0, 0.05, 0), Vector3(0.28, 0.06, 0.28), Shapes.paint(Color(2.2, 0.55, 0.1), true))
	var flames := Effects.trail(place, Color(1.5, 1.0, 0.35), Color(1.0, 0.22, 0.03, 0.0), 52, 0.125, 0.8, 2.3)
	flames.position.y = 0.18
	flames.emission_sphere_radius = 0.15
	var sparks := Effects.trail(place, Color(1.8, 1.0, 0.4), Color(1.0, 0.3, 0.1, 0.0), 9, 0.022, 2.2, 1.3)
	sparks.position.y = 0.5
	sparks.emission_sphere_radius = 0.2
	var smoke := Effects.trail(place, Color(0.35, 0.36, 0.38, 0.05), Color(0.3, 0.32, 0.35, 0.0), 26, 0.22, 3.2, 0.5)
	smoke.position.y = 0.9
	_fire.light_color = Color(1.0, 0.50, 0.18)
	_fire.omni_range = 7.5
	_fire.omni_attenuation = 1.3
	_fire.shadow_enabled = true
	_fire.position = Vector3(0, 0.65, 0.35)
	place.add_child(_fire)


## The dark house on the left, with a roof that fell in.
func _build_ruin(dice: RandomNumberGenerator) -> void:
	var wood := Shapes.paint(Color(0.17, 0.12, 0.10))
	var stone := Shapes.paint(Color(0.17, 0.16, 0.18))
	Shapes.part(_world, "box", Vector3(-4.3, 1.5, -1.0), Vector3(0.9, 1.9, 1.6), stone, Vector3(0, 12, 0))
	Shapes.part(_world, "box", Vector3(-3.35, 1.0, -0.4), Vector3(0.09, 1.25, 0.12), wood, Vector3(0, 0, -7))
	Shapes.part(_world, "box", Vector3(-2.6, 0.75, -1.1), Vector3(0.14, 0.95, 0.05), wood, Vector3(4, 15, 9))
	for i in 7:
		Shapes.part(_world, "box", Vector3(-3.4 + i * 0.14, 2.75 - i * 0.09, -0.9 + 0.35 * sin(i * 2.0)), Vector3(0.75, 0.05, 0.1), wood, Vector3(dice.randf_range(-8, 8), dice.randf_range(-12, 12), -24 + dice.randf_range(-6, 6)))
	for i in 16:
		Shapes.part(_world, "box", Vector3(-3.9 + (i % 4) * 0.34, 2.9 - (i % 4) * 0.15 + (i / 4) * 0.02, -1.3 + (i / 4) * 0.36), Vector3(0.16, 0.035, 0.15), Shapes.paint(Color(0.34, 0.19, 0.14)), Vector3(0, dice.randf_range(-8, 8), -24))


## Roofs, a great wall, and behind it domes and towers with lights.
func _build_city(dice: RandomNumberGenerator) -> void:
	for i in 42:
		var z := -7.0 - dice.randf() * 17.0
		var spot := Vector3(dice.randf_range(-11.0, 14.0), -2.0 - dice.randf() * 0.7 + (-z) * 0.075, z)
		var wide := dice.randf_range(0.8, 1.7)
		var house := Node3D.new()
		house.position = spot
		house.rotation_degrees.y = dice.randf_range(-25, 25)
		_world.add_child(house)
		Shapes.part(house, "box", Vector3.ZERO, Vector3(wide, 1.3, wide * 0.8), Shapes.paint(Color(0.13, 0.13, 0.15)))
		for side: float in [-1.0, 1.0]:
			Shapes.part(house, "box", Vector3(0, 1.55, 0.42 * wide * side), Vector3(wide * 1.08, 0.05, wide * 0.55), Shapes.paint(Color(0.25, 0.18, 0.16).darkened(dice.randi_range(0, 2) * 0.12)), Vector3(32.0 * side, 0, 0))
		if dice.randf() < 0.35:
			Shapes.part(house, "box", Vector3(dice.randf_range(-0.4, 0.4), 0.7, wide * 0.81), Vector3(0.07, 0.11, 0.02), Shapes.paint(Color(1.7, 0.85, 0.3), true))
	var wall := Shapes.paint(Color(0.075, 0.09, 0.105), true)
	Shapes.part(_world, "box", Vector3(0, 1.2, -32), Vector3(34, 4.6, 1.0), wall)
	for i in 13:
		Shapes.part(_world, "box", Vector3(-24 + i * 4.0, 1.9, -31), Vector3(0.55, 4.8, 0.9), wall)
		Shapes.part(_world, "box", Vector3(-24 + i * 4.0, 6.8, -31), Vector3(0.8, 0.25, 1.1), wall)
	for tower: Array in [[-9.0, 1.5, 4.5], [-5.5, 1.0, 5.6], [-1.5, 2.6, 7.5], [3.5, 1.4, 6.2], [6.8, 1.1, 5.0], [9.5, 1.8, 6.0], [12.5, 0.9, 5.2], [-12.5, 1.1, 5.4], [1.3, 0.6, 9.0]]:
		var x: float = tower[0]
		var wide: float = tower[1]
		var high: float = tower[2]
		var stone := Shapes.paint(Color(0.14, 0.165, 0.18), true)
		Shapes.part(_world, "stick", Vector3(x, high / 2.0 + 2.2, -40), Vector3(wide, high / 2.0 + 0.5, wide), stone)
		Shapes.part(_world, "ball", Vector3(x, high + 2.7, -40), Vector3(wide * 1.05, wide * 0.95, wide * 1.05), stone)
		Shapes.part(_world, "cone", Vector3(x, high + 2.7 + wide * 1.2, -40), Vector3(wide * 0.12, wide * 0.5, wide * 0.12), stone)
		for k in int(wide * 5.0):
			Shapes.part(_world, "box", Vector3(x + dice.randf_range(-0.75, 0.75) * wide, dice.randf_range(6.8, high + 2.4), -40 + wide + 0.05), Vector3(0.07, 0.14, 0.03), Shapes.paint(Color(1.9, 0.9, 0.3), true))
