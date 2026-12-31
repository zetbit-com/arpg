extends Node3D
## Starts a map: light, the random map, the hero, camera, screen info, monsters and the portal.

const Map := preload("res://scripts/map.gd")
const Portal := preload("res://scripts/portal.gd")
const Hero := preload("res://scripts/hero.gd")
const Boss := preload("res://scripts/boss.gd")
const Monster := preload("res://scripts/monster.gd")
const Hud := preload("res://scripts/hud.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")

var _hero: Node3D
var _map: Node3D


func _ready() -> void:
	Gems.gem_dropped = false
	_build_light()
	_map = Map.new()
	add_child(_map)

	_hero = Hero.new()
	add_child(_hero)

	var camera := CameraRig.new()
	camera.hero = _hero
	add_child(camera)

	var hud := Hud.new()
	hud.hero = _hero
	add_child(hud)

	var boss := Boss.new()
	boss.hero = _hero
	boss.map = _map
	boss.position = _map.end_point()
	boss.defeated.connect(_open_portal)
	add_child(boss)

	for pack: PackedVector3Array in _map.packs:
		var friends: Array[Node3D] = []
		for spot in pack:
			var monster := Monster.new()
			monster.hero = _hero
			monster.map = _map
			monster.position = spot
			monster.pack = friends
			friends.append(monster)
			add_child(monster)


func _open_portal() -> void:
	var portal := Portal.new()
	portal.hero = _hero
	portal.position = _map.end_point()
	add_child(portal)


func _build_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50.0
	add_child(sun)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.04, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.8)
	env.ambient_light_energy = 0.6
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
