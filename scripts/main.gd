extends Node3D
## Starts a map: light, the random map, the hero, camera, screen info, monsters and the portal.

const Themes := preload("res://scripts/themes.gd")
const Map := preload("res://scripts/map.gd")
const Chest := preload("res://scripts/chest.gd")
const Shrine := preload("res://scripts/shrine.gd")
const Portal := preload("res://scripts/portal.gd")
const Hero := preload("res://scripts/hero.gd")
const Boss := preload("res://scripts/boss.gd")
const Monster := preload("res://scripts/monster.gd")
const Hud := preload("res://scripts/hud.gd")
const Hideout := preload("res://scripts/hideout.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")

const EVENTS := {"rift": preload("res://scripts/event_rift.gd"), "circle": preload("res://scripts/event_circle.gd"),
		"cat": preload("res://scripts/event_cat.gd")}

var _hero: Node3D
var _map: Node3D


func _ready() -> void:
	Net.enter_world(self)
	Gems.gem_dropped = false
	_build_light()
	_map = Map.new()
	add_child(_map)

	_hero = Hero.new()
	if Net.trip.has("spot"):   # back in a map, where the group has left it
		_hero.position = Net.trip.spot
	add_child(_hero)

	var camera := CameraRig.new()
	camera.hero = _hero
	add_child(camera)

	var hud := Hud.new()
	hud.hero = _hero
	hud.map = _map
	add_child(hud)

	if Net.at_home():
		var home := Hideout.new()
		home.hero = _hero
		home.map = _map
		add_child(home)
		if not Net.left_map.is_empty():
			open_gate("back", Vector3(3.4, 0, -3.0))
		Net.finish_world(_hero)
		return

	for i in 1 + int(Net.more("bosses")):
		var boss := Boss.new()
		boss.hero = _hero
		boss.map = _map
		boss.position = _map.end_point() + Vector3(5.0 * i, 0, 0)
		boss.defeated.connect(_boss_down)
		add_child(boss)

	if Net.trip.mods.has("gauntlet"):   # five more bosses, spread over the whole path
		var last: Node3D = get_tree().get_first_node_in_group("boss")
		var names := Boss.BOSSES.keys().filter(func(who: String) -> bool: return who != last.title)
		names.shuffle()
		for i in names.size():
			var boss := Boss.new()
			boss.become(names[i])
			boss.hero = _hero
			boss.map = _map
			boss.position = _map.path[int(_map.path.size() * (0.17 + 0.14 * i))]
			boss.defeated.connect(_boss_down)
			add_child(boss)

	for spot: Vector3 in _map.chests:
		var chest := Chest.new()
		chest.hero = _hero
		chest.golden = randf() < Tuning.chest_golden_chance or Net.more("chests") > 0
		chest.number = _map.chests.find(spot)
		chest.position = spot
		add_child(chest)

	for i in _map.shrines.size():
		if not Net.opened_chests.has("shrine%d" % i):
			var shrine := Shrine.new()
			shrine.hero = _hero
			shrine.number = i
			shrine.gift = _map.shrines[i][1]
			shrine.position = _map.shrines[i][0]
			add_child(shrine)

	for i in _map.events.size():
		var event: Node3D = EVENTS[_map.events[i][0]].new()
		event.id = i
		event.map = _map
		event.index = _map.events[i][1]
		event.position = _map.path[event.index]
		add_child(event)

	# Some groups are magic, and some have a rare monster in them.
	var ranks: Array[String] = []
	for i in roundi(Tuning.at_level(Tuning.rare_monsters, Net.map_level)) + int(Net.more("elites")):
		ranks.append("rare")
	for i in roundi(Tuning.at_level(Tuning.magic_groups, Net.map_level)):
		ranks.append("magic")
	while ranks.size() < _map.packs.size():
		ranks.append("normal")
	ranks = ranks.slice(0, _map.packs.size())
	ranks.shuffle()
	for pack: PackedVector3Array in _map.packs:
		var rank: String = ranks.pop_back()
		var abilities: Array = Monster.ABILITIES.duplicate()
		abilities.shuffle()
		abilities = abilities.slice(0, Tuning.monster_ranks[rank].abilities)
		var friends: Array[Node3D] = []
		var special := _pick_kind()
		for spot in pack:
			var monster := Monster.new()
			# Every group is a mix of brutes and one other kind.
			monster.set_kind(special if randf() < 0.5 else "brute")
			if rank == "magic" or (rank == "rare" and friends.is_empty()):
				monster.set_rank(rank, abilities)
			monster.hero = _hero
			monster.map = _map
			monster.position = spot
			monster.pack = friends
			friends.append(monster)
			add_child(monster)
	Net.finish_world(_hero)


func _pick_kind() -> String:
	var kinds: Array = Tuning.monster_kinds.keys().filter(func(kind: String) -> bool:
		return Net.map_level >= Tuning.monster_kinds[kind].from_level)
	var sum := 0.0
	for kind: String in kinds:
		sum += Tuning.monster_kinds[kind].weight
	var roll := randf() * sum
	for kind: String in kinds:
		roll -= Tuning.monster_kinds[kind].weight
		if roll <= 0.0:
			return kind
	return "brute"


func get_map() -> Node3D:
	return _map


## With two bosses both must be dead.
func _boss_down() -> void:
	if not get_tree().get_nodes_in_group("boss").is_empty():
		return
	Gems.message.emit("The way is open")
	if Net.trip.depth > 0:
		Progress.finished_depth(Net.trip.depth)
	open_portal()


func open_portal() -> void:
	if Net.trip.depth > 0:
		open_gate("home", _map.end_point())
		return
	open_gate("next", _map.end_point() + Vector3.LEFT * Tuning.portal_side)
	open_gate("harder", _map.end_point() + Vector3.RIGHT * Tuning.portal_side)


## A portal of this kind, see KINDS in portal.gd. There is only one of each.
func open_gate(kind: String, spot: Vector3) -> void:
	for old: Node3D in get_tree().get_nodes_in_group("portal"):
		if old.kind == kind:
			old.remove_from_group("portal")
			old.queue_free()
	var portal := Portal.new()
	portal.hero = _hero
	portal.kind = kind
	portal.position = Vector3(spot.x, 0, spot.z)
	add_child(portal)


func _build_light() -> void:
	var look: Dictionary = Themes.ALL[Themes.current()]
	if Net.at_home():   # evening, so the fire and the map device shine
		look = look.duplicate()
		look.sun = Color(0.62, 0.66, 1.0)
		look.sun_power = 0.42
		look.shade = Color(0.50, 0.55, 0.95)
		look.shade_power = 0.42
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = look.sun
	sun.light_energy = look.sun_power
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50.0
	add_child(sun)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = look.sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = look.shade
	env.ambient_light_energy = look.shade_power
	# Only things brighter than white glow: fire, lightning, magic.
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
