extends CharacterBody3D
## Waits until the hero comes close, then chases, warns by glowing orange, then strikes. Can be killed.

const DamageNumber := preload("res://scripts/damage_number.gd")
const DangerCircle := preload("res://scripts/danger_circle.gd")
const Orb := preload("res://scripts/enemy_orb.gd")
const Loot := preload("res://scripts/loot.gd")
const BAR_WIDTH := 1.1

var hero: Node3D
var map: Node3D
var pack: Array[Node3D] = []       # the group it stands with, they wake up together
const ABILITIES := ["Swift", "Sturdy", "Savage", "Volatile", "Splitting", "Regenerating"]

var rank := "normal"               # normal, magic or rare, see monster_ranks in tuning.gd
var abilities: Array = []
var kind := "brute"                # see monster_kinds in tuning.gd
var windup_time: float = Tuning.monster_windup
var rest_time: float = Tuning.monster_rest
var size := 1.0                    # 2 = twice as big
var body_color := Color(0.75, 0.25, 0.22)
var speed: float = Tuning.monster_speed
var attack_range: float = Tuning.monster_attack_range
var attack_reach: float = Tuning.monster_attack_reach
var _level := 1                    # set when it wakes up: always the level of the hero
var _max_health := 1.0
var _health := 1.0
var _push := Vector3.ZERO          # leftover knockback
var _windup_left := -1.0           # time until the strike lands, -1 = none
var _rest_left := 0.0              # pause after a strike
var _lunge_left := 0.0
var _facing := Vector3.BACK
var _side := 1.0                   # which way it prefers to walk around walls
var _dead := false
var _awake := false
var _goal := Vector3.ZERO          # where it walks to, the hero or a point on the path
var _goal_left := 0.0
var _sees_hero := true
var _look_left := randf() * 0.2    # time until it looks for the hero again
var _frozen_left := 0.0
var _slow_left := 0.0
var _windup_tween: Tween
var _charging := false
var _circle: Node3D                # the danger circle of a bomber

var _model: Node3D
var _material: StandardMaterial3D
var _bar: Node3D
var _bar_fill: MeshInstance3D
var _flash_tween: Tween


## Call this before adding it to the map.
func set_kind(new_kind: String) -> void:
	kind = new_kind
	var data: Dictionary = Tuning.monster_kinds[kind]
	size = data.size
	body_color = data.color
	speed = data.speed
	attack_range = data.range
	windup_time = data.windup
	rest_time = data.rest


## Call this after set_kind. Magic monsters of a group share their ability.
func set_rank(new_rank: String, new_abilities: Array) -> void:
	rank = new_rank
	abilities = new_abilities
	size *= Tuning.monster_ranks[rank].size
	if abilities.has("Swift"):
		speed *= Tuning.swift_speed
		windup_time /= 1.15
		rest_time /= Tuning.swift_speed


func body_radius() -> float:
	return 0.45 * size


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	_side = 1.0 if randf() < 0.5 else -1.0
	_build_body()
	_add_rank_look()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	if not _awake:
		_look_for_hero(delta)
		return
	_push = _push.move_toward(Vector3.ZERO, Tuning.knockback_slowdown * delta)
	_update_color()
	if _frozen_left > 0.0:
		_frozen_left -= delta
		velocity = _push
		move_and_slide()
		global_position.y = 0.0
		return
	if abilities.has("Regenerating") and _health < _max_health:
		_health = minf(_health + _max_health * Tuning.regenerating * delta, _max_health)
		_show_health()
	_slow_left -= delta
	var pace: float = Tuning.frost_slow if _slow_left > 0.0 else 1.0
	delta *= pace
	_rest_left -= delta
	_lunge_left -= delta

	var walk := Vector3.ZERO
	var to_hero := hero.global_position - global_position
	to_hero.y = 0.0

	if _windup_left >= 0.0:
		_windup_left -= delta
		if _windup_left < 0.0:
			_strike()
	elif _lunge_left > 0.0:
		walk = _facing * (Tuning.charge_speed if _charging else Tuning.monster_lunge_speed)
		if _charging and to_hero.length() < body_radius() + 0.9:
			_charging = false
			hero.take_hit(_strike_damage())
	elif not hero.is_dead() and _rest_left <= 0.0:
		_facing = to_hero.normalized()
		if to_hero.length() < attack_range and _path_clear(to_hero):
			_start_windup()
		else:
			_goal_left -= delta
			if _goal_left <= 0.0:
				_goal_left = 0.2
				_sees_hero = _path_clear(to_hero)
				if not _sees_hero:
					_goal = map.next_step(global_position, hero.global_position)
			var to_goal := to_hero
			if not _sees_hero:
				to_goal = _goal - global_position
				to_goal.y = 0.0
				if to_goal.length() < 0.5:
					to_goal = to_hero
			var way := _find_way(to_goal)
			_facing = way
			walk = way * speed

	_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-_facing.x, -_facing.z), 0.25)
	velocity = walk * pace + _push
	move_and_slide()
	global_position.y = 0.0


func _look_for_hero(delta: float) -> void:
	_look_left -= delta
	if _look_left > 0.0:
		return
	_look_left = 0.2
	var to_hero := hero.global_position - global_position
	if to_hero.length() < Tuning.monster_wake_range and not hero.is_dead() and _path_clear(to_hero):
		wake()


func is_chasing() -> bool:
	return _awake and not _dead


func wake() -> void:
	if _awake:
		return
	_awake = true
	_level = Progress.level
	_max_health = Tuning.at_level(Tuning.monster_health, _level)
	_max_health *= Tuning.monster_kinds[kind].health * Tuning.monster_ranks[rank].health
	if abilities.has("Sturdy"):
		_max_health *= Tuning.sturdy_health
	if _level < Tuning.max_level:
		_max_health *= Tuning.easy_health
	_health = _max_health
	for friend in pack:
		if is_instance_valid(friend):
			friend.wake()


## Freezes at once, which also stops an attack, and slows afterwards.
func chill(freeze_time: float, slow_time: float) -> void:
	_frozen_left = maxf(_frozen_left, freeze_time)
	_slow_left = slow_time
	_windup_left = -1.0
	_lunge_left = 0.0
	_charging = false
	_remove_circle()
	if _windup_tween:
		_windup_tween.kill()
	_model.rotation.x = 0.0


func _update_color() -> void:
	if _frozen_left > 0.0:
		_material.albedo_color = Color(0.35, 0.7, 1.0)
	elif _slow_left > 0.0:
		_material.albedo_color = body_color.lerp(Color(0.35, 0.6, 1.0), 0.5)
	else:
		_material.albedo_color = body_color


func take_hit(damage: float, push: Vector3) -> void:
	if _dead:
		return
	wake()
	_health -= damage
	_push = push
	get_parent().add_child(DamageNumber.new().setup(damage, global_position + Vector3.UP * 2.0 * size))
	_bar.visible = true
	_show_health()
	_glow(Color.WHITE, 2.0, Tuning.hit_flash_time)
	Sound.play("kill" if _health <= 0.0 else "hit")
	if _health <= 0.0:
		_die(push)


func _show_health() -> void:
	var part := clampf(_health / _max_health, 0.001, 1.0)
	_bar_fill.scale.x = part
	_bar_fill.position.x = -BAR_WIDTH * (1.0 - part) / 2.0


func _start_windup() -> void:
	_windup_left = windup_time
	if kind == "bomber":
		_circle = _add_circle(global_position, Tuning.bomb_size, windup_time)
	elif kind == "caster":
		_add_circle(hero.global_position, Tuning.caster_circle_size, windup_time + 0.1)
	Sound.play("warning")
	_glow(Color(1.0, 0.45, 0.0), 1.6, windup_time)
	# Lean back, then snap forward: the warning to roll away.
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_windup_tween = tween
	if _slow_left > 0.0:
		tween.set_speed_scale(Tuning.frost_slow)
	tween.tween_property(_model, "rotation:x", 0.35, windup_time * 0.8)
	tween.tween_property(_model, "rotation:x", -0.5, 0.07).set_delay(windup_time * 0.2)
	tween.tween_property(_model, "rotation:x", 0.0, 0.2)


func _add_circle(spot: Vector3, radius: float, time: float) -> Node3D:
	var circle := DangerCircle.new()
	circle.hero = hero
	circle.radius = radius
	circle.time = time
	circle.damage = _strike_damage()
	circle.position = spot
	get_parent().add_child(circle)
	return circle


## A bomber that dies or freezes in time does not explode.
func _remove_circle() -> void:
	if is_instance_valid(_circle):
		_circle.queue_free()
	_circle = null


func _strike() -> void:
	_rest_left = rest_time
	match kind:
		"spitter":
			Sound.play("bolt")
			var orb := Orb.new()
			orb.hero = hero
			orb.way = _facing
			orb.damage = _strike_damage()
			orb.color = Color(0.5, 1.0, 0.3)
			orb.position = global_position + Vector3.UP * 0.9 + _facing * 0.6
			get_parent().add_child(orb)
			return
		"charger":
			_charging = true
			_lunge_left = Tuning.charge_time
			Sound.play("roll")
			return
		"bomber":
			_circle = null   # it explodes now by itself
			_die(Vector3.ZERO)
			return
		"caster":
			return
	_lunge_left = 0.1
	var to_hero := hero.global_position - global_position
	to_hero.y = 0.0
	if to_hero.length() > attack_reach or _facing.angle_to(to_hero) > 1.1:
		return
	if _path_clear(to_hero):
		hero.take_hit(_strike_damage())


## What one hit of a monster of this level does.
func _hit_damage() -> float:
	var damage := Tuning.at_level(Tuning.monster_damage, _level)
	return damage * Tuning.easy_damage if _level < Tuning.max_level else damage


func _strike_damage() -> float:
	var damage: float = _hit_damage() * Tuning.monster_kinds[kind].damage * Tuning.monster_ranks[rank].damage
	return damage * Tuning.savage_damage if abilities.has("Savage") else damage


## How many kills it counts for.
func _worth() -> float:
	return Tuning.monster_ranks[rank].worth


func _drops() -> Array:
	var luck: float = Tuning.monster_ranks[rank].luck
	return [Gems.roll_drop(_level, luck), Gear.roll_drop(_level, luck), Gems.roll_shards(luck)].filter(
			func(drop: Dictionary) -> bool: return not drop.is_empty())


## Two small brutes jump out. They are worth nothing extra special.
func _split(spot: Vector3) -> void:
	for side: float in [-0.7, 0.7]:
		var small: Node3D = load("res://scripts/monster.gd").new()
		small.set_kind("brute")
		small.size = 0.7
		small.hero = hero
		small.map = map
		small.position = spot + Vector3(side, 0, 0)
		hero.get_parent().add_child(small)
		small.wake()


func _die(push: Vector3) -> void:
	_dead = true
	_remove_circle()
	remove_from_group("enemies")
	collision_layer = 0
	_bar.visible = false
	hero.on_kill(_worth())
	if abilities.has("Volatile"):
		_add_circle(global_position, Tuning.volatile_size, 0.9)
	if abilities.has("Splitting"):
		_split.call_deferred(global_position)
	var drops := _drops()
	for i in drops.size():
		var loot := Loot.new()
		loot.item = drops[i]
		loot.position = global_position
		if drops.size() > 1:
			loot.position += Vector3.FORWARD.rotated(Vector3.UP, TAU * i / drops.size()) * (0.4 + 0.35 * drops.size())
		get_parent().add_child(loot)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
	tween.tween_property(self, "position", position + push * 0.12, 0.25) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_model, "scale", Vector3(1.5, 0.05, 1.5), 0.25) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)


func _glow(color: Color, power: float, time: float) -> void:
	if _flash_tween:
		_flash_tween.kill()
	_material.emission = color
	_material.emission_energy_multiplier = power
	_flash_tween = create_tween()
	_flash_tween.tween_property(_material, "emission_energy_multiplier", 0.0, time)


## Straight at the hero if possible, otherwise around the wall in the way.
func _find_way(to_hero: Vector3) -> Vector3:
	var straight := to_hero.normalized()
	if _room_to_walk(to_hero.limit_length(2.0)):
		return straight
	# Keep going the same way round, so it does not turn back halfway.
	for side: float in [_side, -_side]:
		for angle: float in [35.0, 70.0, 90.0, 120.0, 150.0]:
			var way := straight.rotated(Vector3.UP, deg_to_rad(angle) * side)
			if _room_to_walk(way * 1.5):
				_side = side
				return way
	return straight


## Checks both shoulders, so the body does not catch on wall corners.
func _room_to_walk(step: Vector3) -> bool:
	var shoulder := step.normalized().cross(Vector3.UP) * (body_radius() - 0.02)
	return _path_clear(step, shoulder) and _path_clear(step, -shoulder)


func _path_clear(step: Vector3, offset := Vector3.ZERO) -> bool:
	var from := global_position + Vector3.UP * 0.9 + offset
	var query := PhysicsRayQueryParameters3D.create(from, from + step, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _build_body() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = body_radius()
	capsule.height = 1.7 * size
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = 0.85 * size
	add_child(shape)

	_model = Node3D.new()
	add_child(_model)
	_material = StandardMaterial3D.new()
	_material.albedo_color = body_color
	_material.emission_enabled = true
	_material.emission_energy_multiplier = 0.0
	var mesh := CapsuleMesh.new()
	mesh.radius = body_radius()
	mesh.height = 1.7 * size
	mesh.material = _material
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.position.y = 0.85 * size
	_model.add_child(body)
	for x: float in [-0.17, 0.17]:
		var eye := BoxMesh.new()
		eye.size = Vector3(0.13, 0.1, 0.12) * size
		eye.material = _flat_material(Color(1.0, 0.9, 0.3))
		var eye_node := MeshInstance3D.new()
		eye_node.mesh = eye
		eye_node.position = Vector3(x, 1.35, -0.4) * size
		_model.add_child(eye_node)

	# Health bar, tilted to face the fixed camera. Hidden until the first hit.
	_bar = Node3D.new()
	_bar.position.y = 2.1 * size
	_bar.rotation.x = -atan2(Tuning.camera_height, Tuning.camera_distance)
	_bar.visible = false
	add_child(_bar)
	_add_bar_piece(Color(0.05, 0.05, 0.05), Vector2(BAR_WIDTH + 0.08, 0.2), 0.0)
	_bar_fill = _add_bar_piece(Color(0.85, 0.15, 0.12), Vector2(BAR_WIDTH, 0.12), 0.02)


func _add_bar_piece(color: Color, size: Vector2, forward: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = _flat_material(color)
	var piece := MeshInstance3D.new()
	piece.mesh = quad
	piece.position.z = forward
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bar.add_child(piece)
	return piece


func _flat_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material


## A glowing ring at the feet of magic and rare monsters, and the abilities of a rare one as text.
func _add_rank_look() -> void:
	if rank == "normal":
		return
	var color: Color = Tuning.monster_ranks[rank].color
	var mesh := TorusMesh.new()
	mesh.inner_radius = body_radius() + 0.12
	mesh.outer_radius = body_radius() + 0.26
	mesh.material = _flat_material(color)
	var ring := MeshInstance3D.new()
	ring.mesh = mesh
	ring.position.y = 0.06
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	if rank != "rare":
		return
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.6
	light.omni_range = 4.0
	light.position.y = 1.0
	add_child(light)
	var label := Label3D.new()
	label.text = "%s %s" % [" ".join(abilities), kind.capitalize()]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 42
	label.outline_size = 14
	label.pixel_size = 0.007
	label.modulate = color.lightened(0.2)
	label.position.y = 2.1 * size + 0.45
	add_child(label)
