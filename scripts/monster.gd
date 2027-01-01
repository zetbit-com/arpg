extends CharacterBody3D
## Waits until the hero comes close, then chases, warns by glowing orange, then strikes. Can be killed.

const DamageNumber := preload("res://scripts/damage_number.gd")
const Loot := preload("res://scripts/loot.gd")
const Shapes := preload("res://scripts/shapes.gd")
const MonsterLooks := preload("res://scripts/monster_looks.gd")
const Effects := preload("res://scripts/effects.gd")
const Ailments := preload("res://scripts/ailments.gd")
const BAR_WIDTH := 1.1

var net_id := -1                   # its number, the same for all players
var has_bar := true
var hero: Node3D                   # the hero it goes for
var map: Node3D
var pack: Array[Node3D] = []       # the group it stands with, they wake up together
const ABILITIES := ["Swift", "Sturdy", "Savage", "Volatile", "Splitting", "Regenerating"]

var event := -1                    # the number of the event it belongs to, -1 = none
var rank := "normal"               # normal, magic or rare, see monster_ranks in game.cfg
var abilities: Array = []
var kind := "brute"                # see monster_kinds in game.cfg
var look := "brute"                # which model, see monster_looks.gd
var windup_time: float = Tuning.monster_windup
var rest_time: float = Tuning.monster_rest
var size := 1.0                    # 2 = twice as big
var body_color := Color(0.75, 0.25, 0.22)
var speed: float = Tuning.monster_speed
var attack_range: float = Tuning.monster_attack_range
var attack_reach: float = Tuning.monster_attack_reach
var lifted := 0                    # levels from the Spectral Cat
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
var _stun_mark := false     # it is stunned, not frozen
var _weak_left := 0.0
var ailments := Ailments.new()   # burning, freezing and shock
var _windup_tween: Tween
var _charging := false
var _circle := 0                   # the number of the danger circle of a bomber
var _choose_left := 0.0            # time until it looks which hero is closest
var _net_spot := Vector3.ZERO      # for players who are not the host: where it is
var _net_turn := 0.0

var _model: Node3D
var _material: StandardMaterial3D
var _bar: Node3D
var _bar_fill: MeshInstance3D
var _flash_tween: Tween


## Call this before adding it to the map.
func set_kind(new_kind: String) -> void:
	kind = new_kind
	look = new_kind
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
	Net.register(self)
	_net_spot = position
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 8
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	_side = 1.0 if randf() < 0.5 else -1.0
	if event >= 0 and Net.events.has(event) and is_instance_valid(Net.events[event]):
		body_color = body_color.lerp(Net.events[event].color, 0.6)
	_build_body()
	if event >= 0:
		_climb_out()
	ailments.monster = self
	add_child(ailments)
	_add_rank_look()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	if Net.is_client():
		_follow_host(delta)
		return
	_choose_left -= delta
	if _choose_left <= 0.0 or not is_instance_valid(hero):
		_choose_left = 0.4
		hero = Net.nearest_target(global_position, not is_in_group("boss"))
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
	_weak_left -= delta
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
	for one in Net.heroes():
		var to_hero := one.global_position - global_position
		if to_hero.length() < Tuning.monster_wake_range and not one.is_dead() and _path_clear(to_hero):
			hero = one
			wake()
			return


func is_chasing() -> bool:
	return _awake and not _dead


func wake() -> void:
	if _awake:
		return
	_awake = true
	_level = Progress.level + Net.challenge
	_max_health = Tuning.monster_at_level(Tuning.monster_health, _level)
	_max_health *= Tuning.monster_kinds[kind].health * Tuning.monster_ranks[rank].health
	if abilities.has("Sturdy"):
		_max_health *= Tuning.sturdy_health
	if _level - Net.challenge < Tuning.max_level:
		_max_health *= Tuning.easy_health
	_max_health *= 1.0 + Tuning.health_per_extra_player * (Net.player_count() - 1)
	_max_health *= _health_factor() * Net.mod("health")
	speed *= Net.mod("speed")
	_health = _max_health
	Net.monster_event(self, "woke", net_news())
	for friend in pack:
		if is_instance_valid(friend):
			friend.wake()


## The light of the Spectral Cat: some levels more until it dies. It keeps the same part of its health.
func lift(levels: int) -> void:
	if _dead or not _awake:
		return
	var before := Tuning.monster_at_level(Tuning.monster_health, _level)
	lifted += levels
	_level += levels
	var more := Tuning.monster_at_level(Tuning.monster_health, _level) / before
	_max_health *= more
	_health *= more
	Net.monster_event(self, "lifted", net_news())
	_show_lift()


## An arrow above its head, as long as it lives.
func _show_lift() -> void:
	Effects.burst(get_parent(), global_position + Vector3.UP * size, Color(0.75, 1.0, 0.9), Color(0.3, 1.0, 0.75, 0.0), 10, 3.5, 0.13, 0.6, -2.0)
	if has_node("Lifted"):
		return
	var arrow := Node3D.new()
	arrow.name = "Lifted"
	arrow.position.y = 2.25 * size + 0.35
	add_child(arrow)
	var glow := Shapes.paint(Color(0.55, 1.6, 1.25), true)
	Shapes.part(arrow, "cone", Vector3(0, 0.16, 0), Vector3(0.20, 0.17, 0.20), glow)
	Shapes.part(arrow, "stick", Vector3(0, -0.10, 0), Vector3(0.075, 0.12, 0.075), glow)


## Bosses have more.
func _health_factor() -> float:
	return 1.0


# --- For players who are not the host ---

## Everything about its state: [awake, level, most health, health].
func net_news() -> Array:
	return [_awake, _level, _max_health, _health, lifted]


func apply_news(spot: Vector3, news: Array) -> void:
	_net_spot = spot
	global_position = spot
	reset_physics_interpolation()
	if news[0]:
		_wake_as_copy(news)


func _wake_as_copy(news: Array) -> void:
	_awake = true
	_level = news[1]
	_max_health = news[2]
	_health = news[3]
	lifted = news[4]
	if lifted > 0:
		_show_lift()


## Where it is and how it feels, sent about 20 times a second.
func net_numbers() -> PackedFloat32Array:
	var mood: int = ailments.flags(is_frozen(), _slow_left > 0.0)
	return PackedFloat32Array([global_position.x, global_position.z, _model.rotation.y, _health, mood, ailments.top()])


func apply_numbers(numbers: PackedFloat32Array) -> void:
	if _dead:
		return
	_net_spot = Vector3(numbers[0], 0, numbers[1])
	_net_turn = numbers[2]
	_health = numbers[3]
	var mood := int(numbers[4])
	_stun_mark = mood & Ailments.STUNNED != 0
	_frozen_left = 1.0 if mood & (Ailments.FROZEN | Ailments.STUNNED) else 0.0
	_slow_left = 1.0 if mood & Ailments.SLOWED else 0.0
	ailments.show_flags(mood, numbers[5])
	if has_bar and _health < _max_health:
		_bar.visible = true
		_show_health()


func _follow_host(delta: float) -> void:
	if not _awake:
		return
	_update_color()
	global_position = global_position.lerp(_net_spot, 1.0 - exp(-15.0 * delta))
	_model.rotation.y = lerp_angle(_model.rotation.y, _net_turn, 1.0 - exp(-15.0 * delta))


func on_event(event: String, details: Array) -> void:
	match event:
		"woke", "lifted": _wake_as_copy(details)
		"windup": _show_windup(details[0], details[1])
		"died": _die_here(details[0])


func slow(time: float) -> void:
	_slow_left = maxf(_slow_left, time)


## Stands still and drops its attack. Returns false when it cannot be frozen now.
func freeze(time: float) -> bool:
	_stun_mark = false
	_frozen_left = maxf(_frozen_left, time)
	_slow_left = maxf(_slow_left, time + Tuning.chill_time)
	_windup_left = -1.0
	_lunge_left = 0.0
	_charging = false
	_remove_circle()
	if _windup_tween:
		_windup_tween.kill()
	_model.rotation.x = 0.0
	return true


## A skill breaks the ice.
func thaw() -> void:
	Net.effect(self, "thaw")
	_frozen_left = 0.0


func is_frozen() -> bool:
	return _frozen_left > 0.0 and not _stun_mark


## Stands still like frozen, but without ice.
func stun(time: float) -> bool:
	var cold := _slow_left
	if not freeze(time):
		return false
	_slow_left = cold
	_stun_mark = true
	return true


func is_stunned() -> bool:
	return _frozen_left > 0.0 and _stun_mark


## Blinded: hits less hard for a while.
func weaken(time: float) -> void:
	_weak_left = maxf(_weak_left, time)


func is_cold() -> bool:
	return is_frozen() or _slow_left > 0.0


func full_health() -> float:
	return _max_health


func health_part() -> float:
	return _health / _max_health


## How much harder it is to ignite, freeze or shock it.
func _toughness() -> float:
	return Tuning.monster_ranks[rank].get("tough", 1.0)


func _update_color() -> void:
	if not Net.is_client():
		ailments.show_flags(ailments.flags(is_frozen(), _slow_left > 0.0), ailments.top())
	if is_stunned():
		_material.albedo_color = body_color.lerp(Color(1.0, 0.85, 0.4), 0.35)
	elif _frozen_left > 0.0:
		_material.albedo_color = Color(0.35, 0.7, 1.0)
	elif _slow_left > 0.0:
		_material.albedo_color = body_color.lerp(Color(0.35, 0.6, 1.0), 0.5)
	else:
		_material.albedo_color = body_color


## extra: added damage, element -> [damage, power, boost].
## element: "fire", "cold", "shock" or "" for none. power: how well it builds up the ailment.
func take_hit(damage: float, push: Vector3, from_other := false, element := "", power := 1.0, boost := 1.0, extra := {}) -> void:
	if _dead:
		return
	if not from_other:
		if rank == "rare" or is_in_group("boss"):
			var bonus: float = 1.0 + Gear.total("elite") / 100.0
			damage *= bonus
			for other: String in extra:
				extra[other][0] *= bonus
		_spark(_sum(damage, extra), element if element != "" or extra.is_empty() else extra.keys()[0])
	var real: float = _sum(damage, extra) * ailments.damage_factor()
	if not from_other and real >= 0.5:    # no "0"
		get_parent().add_child(DamageNumber.new().setup(real, global_position + Vector3.UP * 2.0 * size, Triggers.number_color))
		Sound.play("hit")
	_glow(Color.WHITE, 2.0, Tuning.hit_flash_time)
	if Net.is_client():
		Net.send_hit(self, damage, push, element, power, boost, extra)
		return
	wake()
	_health -= real
	if push != Vector3.ZERO:
		_push = push
	_bar.visible = has_bar
	_show_health()
	if _health <= 0.0:
		_die(push)
	else:
		if element == "" and power > 1.01:   # physical hits with weight build up a stun
			var never_full := power > 90.0    # Brink
			ailments.add("stun", damage if not never_full else minf(damage, maxf(0.96 - ailments.filled.stun, 0.0) * _max_health * Tuning.ailment_threshold.stun * _toughness() / (power - 101.0 + 0.001)),
					_max_health, _toughness(), power - (101.0 if never_full else 1.0), 1.0)
		elif element in Ailments.ELEMENTS:
			ailments.add(element, damage, _max_health, _toughness(), power, boost)
		for other: String in extra:
			if other in Ailments.ELEMENTS:
				ailments.add(other, extra[other][0], _max_health, _toughness(), extra[other][1], extra[other][2])


## The hit with the added damage of the elements.
func _sum(damage: float, extra: Dictionary) -> float:
	for other: String in extra:
		damage += extra[other][0]
	return damage


static var _sparking := false   # a spark does not make more sparks


## Living Storm: hitting a shocked monster sends a spark to another one.
func _spark(damage: float, element: String) -> void:
	if _sparking or element == "" or not Passives.has("sorceress_living") or not ailments.is_shocked():
		return
	var best: Node3D = null
	var best_gap: float = Tuning.tree_spark_range
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap := enemy.global_position.distance_to(global_position)
		if enemy != self and gap < best_gap and _path_clear(enemy.global_position - global_position):
			best_gap = gap
			best = enemy
	if best == null:
		return
	Effects.spark(get_parent(), global_position + Vector3.UP * 0.9, best.global_position + Vector3.UP * 0.9)
	_sparking = true
	best.take_hit(damage * Tuning.tree_spark_damage, Vector3.ZERO, false, "shock", 0.5)
	_sparking = false


## Wildfire and Shatter. Every player counts his own, for monsters that die close to him.
func _last_effects() -> void:
	if not is_instance_valid(Net.local_hero) or Net.local_hero.global_position.distance_to(global_position) > 18.0:
		return
	Triggers.died(self)
	var burst: bool = Passives.has("sorceress_shatter") and is_frozen()
	var fire: bool = Passives.has("sorceress_wildfire") and ailments.is_burning()
	if not burst and not fire:
		return
	var world := get_parent()
	var here := global_position
	if burst:
		Effects.spikes(world, here, Tuning.tree_shatter_range * 0.7, 9, 0.6)
		Effects.burst(world, here + Vector3.UP * 0.8, Color(0.85, 0.97, 1.0), Color(0.5, 0.8, 1.0, 0.3), 24, 9.0, 0.22, 0.6, 14.0, "cone")
		Effects.wave(world, here, Tuning.tree_shatter_range, Color(0.8, 1.2, 1.5, 0.95), 0.3)
		Sound.play("frost")
	if fire:
		Effects.wave(world, here, Tuning.tree_wildfire_range, Color(1.6, 0.8, 0.25, 0.95), 0.35)
		Effects.scorch(world, here, Tuning.tree_wildfire_range * 0.6)
	var full := _max_health * Tuning.tree_shatter_damage
	var his_seed := Net.map_seed
	# A moment later, so a chain of bursts can be seen.
	get_tree().create_timer(0.1, false).timeout.connect(func() -> void:
		if Net.map_seed != his_seed or Net.world == null or not Net.world.is_inside_tree():   # another map by now
			return
		for enemy: Node3D in Net.get_tree().get_nodes_in_group("enemies"):
			var gap := enemy.global_position.distance_to(here)
			if burst and gap < Tuning.tree_shatter_range + enemy.body_radius():
				enemy.take_hit(full, (enemy.global_position - here).normalized() * 4.0, false, "cold", 0.6, Passives.ailment_strength("cold"))
			if fire and gap < Tuning.tree_wildfire_range + enemy.body_radius() and enemy.is_in_group("enemies"):
				var hot: float = Gear.weapon_damage() * Tuning.tree_wildfire_damage * Gems.increases(Gems.own_tags(), "fire")
				enemy.take_hit(hot, Vector3.ZERO, false, "fire", 1000.0, Passives.ailment_strength("fire")))


func _show_health() -> void:
	var part := clampf(_health / _max_health, 0.001, 1.0)
	_bar_fill.scale.x = part
	_bar_fill.position.x = -BAR_WIDTH * (1.0 - part) / 2.0


func _start_windup() -> void:
	_windup_left = windup_time
	if kind == "bomber":
		_circle = Net.add_circle(global_position, Tuning.bomb_size, windup_time, _strike_damage(), _element())
	elif kind == "caster":
		Net.add_circle(hero.global_position, Tuning.caster_circle_size, windup_time + 0.1, _strike_damage(), _element())
	_show_windup(windup_time, true)
	Net.monster_event(self, "windup", [windup_time, true])


## The warning before an attack.
func _show_windup(time: float, lean: bool) -> void:
	Sound.play("warning")
	_glow(Color(1.0, 0.45, 0.0), 1.6, time)
	if not lean:
		return
	# Lean back, then snap forward: the warning to roll away.
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_windup_tween = tween
	if _slow_left > 0.0:
		tween.set_speed_scale(Tuning.frost_slow)
	tween.tween_property(_model, "rotation:x", 0.35, windup_time * 0.8)
	tween.tween_property(_model, "rotation:x", -0.5, 0.07).set_delay(windup_time * 0.2)
	tween.tween_property(_model, "rotation:x", 0.0, 0.2)


## A bomber that dies or freezes in time does not explode.
func _remove_circle() -> void:
	if _circle != 0:
		Net.remove_circle(_circle)
	_circle = 0


func _strike() -> void:
	_rest_left = rest_time
	match kind:
		"spitter":
			Net.add_orb(global_position + Vector3.UP * 0.9 + _facing * 0.6, _facing, _strike_damage(), Color(0.5, 1.0, 0.3), _element())
			return
		"charger":
			_charging = true
			_lunge_left = Tuning.charge_time
			Sound.play("roll")
			return
		"bomber":
			_circle = 0   # it explodes now by itself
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
	var damage := Tuning.monster_at_level(Tuning.monster_damage, _level) * Net.mod("damage")
	return damage * Tuning.easy_damage if _level - lifted - Net.challenge < Tuning.max_level else damage


## What kind of damage it deals from afar. Casters are of fire, cold or lightning. "" = physical.
func _element() -> String:
	var own: String = Tuning.monster_kinds.get(kind, {}).get("element", "")
	return ["fire", "cold", "shock"][net_id % 3] if own == "any" else own


func _strike_damage() -> float:
	var damage: float = _hit_damage() * Tuning.monster_kinds[kind].damage * Tuning.monster_ranks[rank].damage
	damage *= 1.0 - (Tuning.blind_less if _weak_left > 0.0 else 0.0)
	return damage * Tuning.savage_damage if abilities.has("Savage") else damage


## How many kills it counts for.
func _worth() -> float:
	return Tuning.monster_ranks[rank].worth * (Tuning.event_worth if event >= 0 else 1.0)


## A player never gets items above his own level from the monsters of a stronger friend.
func _drop_level() -> int:
	return mini(_level - lifted, Progress.level + Net.challenge) + lifted


func _drops() -> Array:
	var luck: float = Tuning.monster_ranks[rank].luck * (1.0 + Gear.total("luck") / 100.0) * (Tuning.event_luck if event >= 0 else 1.0) \
			* (1.0 + Tuning.depth_luck * Net.trip.depth)
	return [Gems.roll_drop(_drop_level(), luck * Net.mod("gems")), Gear.roll_drop(_drop_level(), luck * Net.mod("gear")), Gems.roll_shards(_drop_level(), luck * Net.mod("shards"))].filter(
			func(drop: Dictionary) -> bool: return not drop.is_empty())


## Only the host decides that a monster dies.
func _die(push: Vector3) -> void:
	_remove_circle()
	if abilities.has("Volatile"):
		Net.add_circle(global_position, Tuning.volatile_size, 0.9, _strike_damage())
	elif Net.more("volatile") > 0:
		Net.add_circle(global_position, Tuning.volatile_size * 0.75, 0.9, _strike_damage() * 0.6)
	if abilities.has("Splitting"):
		for side: float in [-0.7, 0.7]:
			Net.spawn_monster.call_deferred("brute", global_position + Vector3(side, 0, 0), 0.7)
	Net.monster_event(self, "died", [push])
	_die_here(push)


## What every player sees and gets: experience and his own loot.
func _die_here(push: Vector3) -> void:
	_dead = true
	remove_from_group("enemies")
	collision_layer = 0
	_bar.visible = false
	if has_node("Lifted"):
		$Lifted.queue_free()
	_last_effects()
	ailments.show_flags(0, 0.0)
	Sound.play("kill")
	Effects.burst(get_parent(), global_position + Vector3.UP * 0.7 * size, body_color.lightened(0.25), body_color.darkened(0.4), 14, 6.0 * sqrt(size), 0.2 * size, 0.5)
	Net.local_hero.on_kill(_worth() * Net.mod("xp") * (1.0 + Tuning.challenge_xp * (Net.challenge + lifted)))
	var drops := _drops()
	var orb := Gems.roll_orb(_drop_level(), _worth())
	if not orb.is_empty():
		drops.append(orb)
		Gems.message.emit("Legendary!   " + Gems.item_name(orb))
	var legendary := Gear.roll_legendary(_drop_level(), _worth())
	if not legendary.is_empty():
		drops.append(legendary)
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


## Monsters of an event come out of the ground.
func _climb_out() -> void:
	_rest_left = 0.7
	_model.position.y = -1.9 * size
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(_model, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Effects.burst.call_deferred(get_parent(), position + Vector3.UP * 0.2, body_color.lightened(0.35), Color(body_color, 0.0), 12, 5.0, 0.2, 0.55)
	Effects.dust.call_deferred(get_parent(), position, 5, 2.4)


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
	_material = Shapes.new_paint(body_color)
	_material.emission_enabled = true
	_material.emission_energy_multiplier = 0.0
	_model.add_child(MonsterLooks.build(look, _material, size))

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
