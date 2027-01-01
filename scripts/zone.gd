extends Node3D
## Something that stays on the ground and hurts monsters that touch it: a wall of fire, vines, burning oil, a storm.
## `points` are spots relative to the node. Each monster is hit once in every tick.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")

var stats := {}
var mine := true
var owner_hero: Node3D
var points: Array[Vector3] = [Vector3.ZERO]
var thick := 0.9            # how close to a point
var _left := 5.0
var _wait := 0.05
var _flames: Array[CPUParticles3D] = []
var _grown := 0.0
var _lit := false
var _cloud: Node3D
var stage := 1
var _age := 0.0
var _spinner: Node3D
var _quiet := 0.0           # pause after lava burst
var _entered := true        # Whirlwind Lance only bursts after the hero was in it


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	position.y = 0.0
	_left = stats.life
	add_to_group("zones")
	if stats.look == "flamewall":
		add_to_group("flame_walls")
		Sound.play("fire_cast")
	elif stats.look == "vines":
		Sound.play("slam")
	elif stats.look == "tornado":
		add_to_group("tornadoes")
		stage = 2
		_swirl()
		_swirl()
	elif stats.look == "volcano":
		add_to_group("volcanoes")
		var rock := Shapes.paint(Color(0.30, 0.20, 0.17))
		Shapes.part(self, "cone", Vector3(0, 0.55, 0), Vector3(1.35, 0.75, 1.35), rock)
		Shapes.part(self, "stone", Vector3(0.7, 0.2, 0.4), Vector3(0.5, 0.4, 0.5), rock)
		Shapes.part(self, "stone", Vector3(-0.6, 0.2, -0.6), Vector3(0.55, 0.45, 0.5), rock)
		Shapes.part(self, "ball", Vector3(0, 1.2, 0), Vector3(0.3, 0.16, 0.3), Shapes.paint(Color(2.6, 0.9, 0.2), true))
		for i in 4:
			Shapes.part(self, "ball", Vector3.FORWARD.rotated(Vector3.UP, i * 1.6) * 0.62 + Vector3.UP * 0.72, Vector3(0.07, 0.34, 0.07), Shapes.paint(Color(2.4, 0.7, 0.15), true), Vector3(0, 0, 0))
		var smoke := Effects.trail(self, Color(1.0, 0.6, 0.2, 0.9), Color(0.25, 0.1, 0.08, 0.0), 22, 0.34, 0.9, 5.0)
		smoke.position.y = 1.3
		smoke.emission_sphere_radius = 0.2
		_flames.append(smoke)
		Effects.scorch.call_deferred(get_parent(), position, thick * 1.5)
	elif stats.look in ["ice", "holy"]:
		var tone := Color(0.60, 0.88, 1.0) if stats.look == "ice" else Color(1.0, 0.90, 0.50)
		Effects.mark.call_deferred(get_parent(), position, thick, Color(tone, 0.5), stats.life)
		var glitter := Effects.trail(self, Color(tone * 1.3, 0.9), Color(tone, 0.0), int(7 * thick), 0.1, 1.1, 1.6)
		glitter.emission_sphere_radius = thick * 0.85
		glitter.scale.y = 0.25
		_flames.append(glitter)
	elif stats.look == "blades":
		add_to_group("orbits")
		_spinner = Node3D.new()
		_spinner.position.y = 1.0
		add_child(_spinner)
		_add_blade()
	elif stats.look == "sand":
		for i in 3:
			var sand := Effects.trail(self, Color(0.95, 0.82, 0.55, 0.75), Color(0.75, 0.6, 0.35, 0.0), 26, 0.17, 0.6, 0.6)
			sand.emission_sphere_radius = thick * 0.9
			sand.scale.y = 0.25
			sand.tangential_accel_min = 18.0
			sand.tangential_accel_max = 26.0
			sand.position.y = 0.35 + 0.5 * i
			_flames.append(sand)
	elif stats.look == "hammer":
		add_to_group("hammers")
		_build_hammer()
	elif stats.look == "frostbomb":
		_build_bomb()
	elif stats.look == "tempest":
		add_to_group("tempests")
		_swirl()
	elif stats.look == "stormlance":
		_build_lance()
	elif stats.look == "whirl":
		stage = stats.stage
		_entered = not stats.enter
		add_to_group("whirls")
		_swirl()
	elif stats.look == "storm":
		_build_cloud()
	elif stats.look == "oil":
		add_to_group("gas")     # fire sets it off
	if stats.bang > 0.0:
		add_to_group("cracks")
	for i in points.size():
		_show_point(i)


func _show_point(i: int) -> void:
	var world := get_parent()
	match stats.look:
		"flamewall", "fire", "lava":
			var flame := Effects.trail(self, Color(1.0, 0.8, 0.3, 0.9), Color(0.95, 0.15, 0.02, 0.0), 12, 0.36, 0.55, 5.0)
			flame.position = points[i] + Vector3.UP * 0.35
			flame.emission_sphere_radius = thick * 0.75
			_flames.append(flame)
			Effects.scorch.call_deferred(world, position + points[i], thick)
		"vines":
			Effects.spikes.call_deferred(world, position + points[i], thick * 0.6, 3, 0.7, Color(0.28, 0.52, 0.20))
			Effects.mark.call_deferred(world, position + points[i], thick, Color(0.16, 0.34, 0.10, 0.6), stats.life)
		"ritual":
			Sound.play("spirit")
			Effects.mark.call_deferred(world, position + points[i], thick, Color(0.35, 0.10, 0.50, 0.75), stats.life)
			var smoke := Effects.trail(self, Color(0.75, 0.4, 1.0, 0.8), Color(0.25, 0.05, 0.4, 0.0), int(12 * thick), 0.22, 0.9, 2.5)
			smoke.position.y = 0.2
			smoke.emission_sphere_radius = thick * 0.85
			_flames.append(smoke)
		"jagged":
			Effects.spikes.call_deferred(world, position + points[i], thick * 0.7, 3, 0.5, Color(0.50, 0.43, 0.36))
		"tempest":
			Effects.mark.call_deferred(world, position, thick, Color(0.20, 0.25, 0.75, 0.45), stats.life)
			var rain := Effects.trail(self, Color(0.75, 0.8, 1.0, 0.9), Color(0.3, 0.35, 1.0, 0.0), 26, 0.13, 0.9, 3.0)
			rain.emission_sphere_radius = thick * 0.9
			rain.scale.y = 0.3
			_flames.append(rain)
		"bloom":
			Effects.mark.call_deferred(world, position, thick, Color(0.28, 0.50, 0.10, 0.5), stats.life)
			for k in 14:
				var spot := Vector3.FORWARD.rotated(Vector3.UP, k * 2.4) * thick * sqrt((k + 0.5) / 14.0)
				Shapes.part(self, "stick", spot + Vector3(0, 0.16, 0), Vector3(0.03, 0.17, 0.03), Shapes.paint(Color(0.25, 0.45, 0.15)))
				for side in 4:
					Shapes.part(self, "ball", spot + Vector3(0, 0.34, 0) + Vector3.FORWARD.rotated(Vector3.UP, side * PI / 2.0) * 0.1, Vector3(0.08, 0.04, 0.08), Shapes.paint(Color(0.78, 0.35, 0.85)))
				Shapes.part(self, "ball", spot + Vector3(0, 0.37, 0), Vector3.ONE * 0.06, Shapes.paint(Color(1.2, 1.8, 0.4), true))
			var haze := Effects.trail(self, Color(0.65, 0.95, 0.3, 0.35), Color(0.3, 0.55, 0.1, 0.0), int(6 * thick), 0.35, 1.3, 0.8)
			haze.emission_sphere_radius = thick * 0.85
			haze.scale.y = 0.2
			_flames.append(haze)
		"oil":
			Effects.mark.call_deferred(world, position + points[i], thick, Color(0.07, 0.05, 0.09, 0.85), stats.life)


func _physics_process(delta: float) -> void:
	_left -= delta
	_wait -= delta
	_age += delta
	_quiet -= delta
	if stats.follows and is_instance_valid(owner_hero):
		global_position = Vector3(owner_hero.global_position.x, 0, owner_hero.global_position.z)
	if stats.hunts > 0.0:    # a tornado runs after monsters
		var goal: Node3D = null
		var far := 12.0
		for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
			if enemy.global_position.distance_to(global_position) < far:
				far = enemy.global_position.distance_to(global_position)
				goal = enemy
		if goal and far > 0.4:
			var way := goal.global_position - global_position
			way.y = 0.0
			global_position += way.normalized() * stats.hunts * delta
		if mine and not stats.extra.has("fire"):
			for other: Node3D in get_tree().get_nodes_in_group("zones"):
				if other.stats.look in ["flamewall", "fire", "lava", "volcano"] and other.touches(global_position, thick * 0.5):
					stats = stats.duplicate()
					stats.extra = stats.extra.duplicate()
					stats.extra["fire"] = [0.8, 1.0, 1.0]
					var flame := Effects.trail(self, Color(1.0, 0.7, 0.25, 0.9), Color(0.95, 0.15, 0.02, 0.0), 26, 0.34, 0.7, 5.0)
					flame.emission_sphere_radius = thick * 0.5
					_flames.append(flame)
					break
	if _spinner:
		_spinner.rotation.y += delta * 9.0
	if _left <= 0.0:
		if stats.bang > 0.0 and stats.look == "jagged" and is_in_group("cracks"):
			erupt(global_position)
		for flame in _flames:
			Effects.let_go(flame, get_parent())
		queue_free()
		return
	if _cloud:
		_cloud.rotation.y += delta * 0.4
	if not _entered and is_instance_valid(owner_hero) and touches(owner_hero.global_position):
		_entered = true
	if stats.look == "whirl" and _entered and is_instance_valid(owner_hero) and owner_hero.global_position.distance_to(global_position) > thick + 0.5:
		_collapse()
		return
	if _wait > 0.0:
		return
	_wait = stats.every
	if stats.look == "vines":
		for i in points.size():
			if randf() < 0.3:
				Effects.spikes(get_parent(), global_position + points[i], thick * 0.6, 2, 0.8, Color(0.35, 0.60, 0.24))
	if stats.look == "storm":
		_storm()
		return
	if stats.look == "tempest" and randf() < 0.5:
		var side := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * thick * randf_range(0.5, 1.0)
		Effects.spark(get_parent(), global_position + side + Vector3.UP * 3.0, global_position + side)
	if stats.look == "frostbomb":
		Effects.wave(get_parent(), global_position, thick, Color(0.7, 1.2, 1.8, 0.8), 0.4)
	if stats.look == "stormlance":
		var near := _inside()
		if near.is_empty():
			return
		Sound.play("lightning")
		for enemy: Node3D in near.slice(0, 8):
			Effects.spark(get_parent(), global_position + Vector3.UP * 1.9, enemy.global_position + Vector3.UP * 0.9)
	if stats.look == "jagged":
		for point in points:
			if randf() < 0.5:
				Effects.spikes(get_parent(), global_position + point, thick * 0.7, 2, 0.55, Color(0.50, 0.43, 0.36))
	if stats.look == "oil" and mine and not _lit:
		for enemy in _inside():
			if enemy.ailments.is_burning():
				light_up.call_deferred()
	if mine and stats.damage > 0.0 and stats.look != "oil":
		for enemy in _inside():
			var pull := Vector3.ZERO
			if stats.pulls > 0.0:
				pull = (global_position - enemy.global_position).limit_length(1.0) * stats.pulls
				pull.y = 0.0
			Triggers.strike(enemy, stats, pull)


## Whirling Slash again inside its own whirlwind.
func grow() -> void:
	stage = mini(stage + 1, 3)
	_left = stats.life
	thick = stats.blast * (1.0 + 0.1 * (stage - 1))
	_swirl()


func _swirl() -> void:
	for i in 2:
		var wind := Effects.trail(self, Color(0.8, 1.0, 0.92, 0.6), Color(0.5, 0.8, 0.75, 0.0), 10 + stage * 5, 0.2, 0.6, 1.5)
		wind.emission_sphere_radius = thick * 0.8
		wind.tangential_accel_min = 14.0
		wind.tangential_accel_max = 20.0
		wind.position.y = 0.3 + i * 0.7
		_flames.append(wind)


## The hero walked out: the whirlwind bursts.
func _collapse() -> void:
	remove_from_group("whirls")
	_left = 0.0
	if mine:
		Triggers._later(stats, "wave", "", stats.damage / stats.base * (0.8 + 0.9 * (stage - 1)), thick * 1.1, global_position)


## Blade Vortex: one more blade, and all of them stay longer.
func more_blades(fresh: Dictionary) -> void:
	_left = fresh.life
	stage += 1
	if stage > 10:
		stage = 10
		return
	stats = stats.duplicate()
	stats.damage += fresh.damage * 0.6
	_add_blade()


func _add_blade() -> void:
	var hold := Node3D.new()
	hold.rotation.y = stage * 2.4
	_spinner.add_child(hold)
	Shapes.part(hold, "cone", Vector3(0, 0.12 * (stage % 3), -thick * 0.75), Vector3(0.1, 0.5, 0.035), Shapes.paint(Color(0.85, 0.88, 0.97)), Vector3(0, 0, 90))


## Cracked ground breaks open and is gone. Lava bursts where it is closest to the slam, and stays.
func erupt(spot: Vector3) -> void:
	if not mine or _quiet > 0.0:
		return
	if stats.look == "jagged":
		remove_from_group("cracks")
		_left = 0.02
		Triggers._later(stats, "quake", stats.element, stats.bang, thick * 1.45, global_position)
		return
	_quiet = 0.45
	var near := points.duplicate()
	near.sort_custom(func(a: Vector3, b: Vector3) -> bool: return (global_position + a).distance_to(spot) < (global_position + b).distance_to(spot))
	for i in mini(near.size(), 3):
		Triggers._later(stats, "quake", "fire", stats.bang, 2.1, global_position + near[mini(i * 2, near.size() - 1)])


func _build_hammer() -> void:
	var tool := Node3D.new()
	add_child(tool)
	Shapes.part(tool, "stick", Vector3(0, 1.0, 0), Vector3(0.06, 0.75, 0.06), Shapes.paint(Color(0.45, 0.30, 0.20)))
	Shapes.part(tool, "box", Vector3(0, 0.3, 0), Vector3(0.42, 0.3, 0.3), Shapes.paint(Color(0.40, 0.38, 0.42)))
	Shapes.part(tool, "box", Vector3(0, 0.3, 0), Vector3(0.44, 0.1, 0.32), Shapes.paint(Color(2.2, 0.8, 0.2), true))
	tool.rotation = Vector3(0.2, 0.4, -0.35)
	var heat := Effects.trail(self, Color(1.0, 0.75, 0.3, 0.8), Color(1.0, 0.25, 0.05, 0.0), 9, 0.16, 0.6, 2.0)
	heat.position.y = 0.5
	_flames.append(heat)


func _build_bomb() -> void:
	var ball := Node3D.new()
	ball.position.y = 1.0
	add_child(ball)
	Shapes.part(ball, "ball", Vector3.ZERO, Vector3.ONE * 0.34, Shapes.paint(Color(0.8, 1.4, 2.1), true))
	Shapes.part(ball, "ball", Vector3.ZERO, Vector3.ONE * 0.52, Effects._see_through(Color(0.5, 0.8, 1.0, 0.4)))
	var tween := ball.create_tween()
	tween.tween_property(ball, "scale", Vector3.ONE * 1.7, stats.life).from(Vector3.ONE * 0.6)
	Effects.mark.call_deferred(get_parent(), position, thick, Color(0.35, 0.65, 1.0, 0.3), stats.life)


func _build_lance() -> void:
	var pole := Node3D.new()
	add_child(pole)
	Shapes.part(pole, "stick", Vector3(0, 0.95, 0), Vector3(0.05, 0.95, 0.05), Shapes.paint(Color(0.52, 0.36, 0.22)))
	Shapes.part(pole, "cone", Vector3(0, 1.95, 0), Vector3(0.11, 0.26, 0.11), Shapes.paint(Color(1.3, 1.3, 2.4), true))
	pole.rotation = Vector3(0.16, 0, 0.1)
	pole.position.y = 7.0
	create_tween().tween_property(pole, "position:y", 0.0, 0.1)
	Effects.mark.call_deferred(get_parent(), position, thick, Color(0.35, 0.35, 0.75, 0.3), stats.life)


func _build_cloud() -> void:
	_cloud = Node3D.new()
	_cloud.position.y = 6.5
	add_child(_cloud)
	for i in 7:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 7.0) * thick * (0.55 if i > 0 else 0.0)
		var puff := Shapes.part(_cloud, "ball", way, Vector3(1.1, 0.42, 1.1) * thick * 0.4, Effects._see_through(Color(0.30, 0.32, 0.42, 0.45)))
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rain := Effects.trail(self, Color(0.6, 0.75, 1.0, 0.7), Color(0.5, 0.65, 1.0, 0.2), 26, 0.06, 0.45, -14.0)
	rain.position.y = 5.0
	rain.emission_sphere_radius = thick * 0.9
	_flames.append(rain)
	Effects.mark.call_deferred(get_parent(), position, thick, Color(0.15, 0.20, 0.38, 0.45), stats.life)


func _inside() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(enemy: Node3D) -> bool: return touches(enemy.global_position, enemy.body_radius()))


func touches(spot: Vector3, more := 0.0) -> bool:
	for point in points:
		var gap := global_position + point - spot
		gap.y = 0.0
		if gap.length() < thick + more:
			return true
	return false


## Thunderstorm: a bolt on a monster inside, or just somewhere.
func _storm() -> void:
	var inside := _inside()
	var spot := global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * thick
	if not inside.is_empty() and mine:
		var enemy: Node3D = inside.pick_random()
		spot = enemy.global_position
		for other in inside:
			other.slow(0.6)
			Net.effect(other, "slow", 0.6)
			if other.global_position.distance_to(spot) < 1.3 + other.body_radius():
				Triggers.strike(other, stats, Vector3.ZERO)
	Sound.play("lightning")
	Effects.spark(get_parent(), spot + Vector3(0.6, 7.0, -0.6), spot + Vector3.UP * 0.2)
	Effects.burst(get_parent(), spot + Vector3.UP * 0.2, Color(0.95, 0.95, 1.0), Color(0.5, 0.5, 1.0, 0.0), 7, 5.0, 0.12, 0.3)


## Fire touches the oil: it burns from now on.
func light_up() -> void:
	if _lit or stats.look != "oil":
		return
	_lit = true
	remove_from_group("gas")
	var burning := stats.duplicate()
	burning.merge({"form": "zone", "look": "fire", "element": "fire", "damage": stats.damage / stats.base * stats.boom, "every": 0.5, "depth": 1, "life": maxf(_left, 2.0), "power": 2.0}, true)
	Net.local_hero.spawn(burning, global_position, Vector3.FORWARD)
	_left = 0.05
