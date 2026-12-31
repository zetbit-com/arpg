extends "res://scripts/monster.gd"
## The boss at the end of a map. Three attacks: a heavy strike when close, danger circles,
## and a fan of orbs. It calls helpers twice. When it dies the portal opens.

signal defeated

const Monster := preload("res://scripts/monster.gd")
const DangerCircle := preload("res://scripts/danger_circle.gd")
const Orb := preload("res://scripts/enemy_orb.gd")
const TITLES := ["Morvath the Hollow", "Ashmaw", "The Pale Warden", "Grulk Bonegrinder", "Sister Cinder", "Old Thornback"]

var title: String = TITLES.pick_random()
var _attack := "strike"
var _next_special := "circles"
var _special_left := 2.0
var _calls_done := 0


func _init() -> void:
	size = 2.0
	body_color = Color(0.45, 0.16, 0.42)
	attack_range = Tuning.boss_strike_range
	attack_reach = Tuning.boss_strike_reach
	speed = Tuning.boss_speed


func _ready() -> void:
	super()
	add_to_group("boss")


func is_awake() -> bool:
	return _awake and not _dead


func health_part() -> float:
	return _health / _max_health


func wake() -> void:
	if _awake:
		return
	super()
	_max_health *= Tuning.at_level(Tuning.boss_health, _level)
	_health = _max_health
	Sound.play("roar")


func _physics_process(delta: float) -> void:
	if _awake and not _dead and _frozen_left <= 0.0 and not hero.is_dead():
		_special_left -= delta
		if _special_left <= 0.0 and _windup_left < 0.0 and _rest_left <= 0.0 and _lunge_left <= 0.0:
			_start_special()
	super(delta)


func _start_special() -> void:
	_special_left = Tuning.boss_special_every
	_attack = _next_special
	_next_special = "orbs" if _attack == "circles" else "circles"
	var to_hero := hero.global_position - global_position
	to_hero.y = 0.0
	_facing = to_hero.normalized()
	_windup_left = Tuning.boss_special_windup
	Sound.play("warning")
	_glow(Color(1.0, 0.45, 0.0), 1.6, _windup_left)
	if _attack == "circles":
		_drop_circles()


func _start_windup() -> void:
	if _special_left <= 0.0:
		_start_special()
		return
	_attack = "strike"
	super()


func _strike() -> void:
	match _attack:
		"strike": super()
		"orbs":
			_rest_left = 0.5
			_throw_orbs()
		"circles":
			_rest_left = 0.4


## One circle under the hero, more around him when the boss is hurt.
func _drop_circles() -> void:
	var count := 1 if health_part() > 0.66 else (3 if health_part() > 0.33 else 5)
	for i in count:
		var circle := DangerCircle.new()
		circle.hero = hero
		circle.radius = Tuning.boss_circle_size
		circle.time = Tuning.boss_special_windup + 0.15 * i
		circle.damage = _hit_damage() * Tuning.boss_circle_damage
		var offset := Vector3.ZERO
		if i > 0:
			offset = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / (count - 1) + randf_range(-0.4, 0.4)) * randf_range(3.5, 6.0)
		circle.position = hero.global_position + offset
		get_parent().add_child(circle)


func _throw_orbs() -> void:
	Sound.play("bolt")
	var count := 5 if health_part() > 0.66 else (7 if health_part() > 0.33 else 9)
	for i in count:
		var orb := Orb.new()
		orb.hero = hero
		orb.way = _facing.rotated(Vector3.UP, deg_to_rad((i - (count - 1) / 2.0) * 16.0))
		orb.damage = _hit_damage() * Tuning.boss_orb_damage
		orb.position = global_position + Vector3.UP * 0.9 + orb.way * 0.9
		get_parent().add_child(orb)


func _strike_damage() -> float:
	return _hit_damage() * Tuning.boss_strike_damage


## Bosses are hard to freeze, and barely move when hit.
func chill(freeze_time: float, slow_time: float) -> void:
	if _windup_left >= 0.0:
		_slow_left = slow_time * 0.5
		return
	super(freeze_time * 0.3, slow_time * 0.5)


func take_hit(damage: float, push: Vector3) -> void:
	super(damage, push * 0.12)
	if _dead:
		return
	if (_calls_done == 0 and health_part() < 0.66) or (_calls_done == 1 and health_part() < 0.33):
		_calls_done += 1
		_call_helpers()


func _call_helpers() -> void:
	Sound.play("roar")
	var count := 2 + int(_level / 20.0)
	for i in count:
		var spot := global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / count) * 4.0
		if not map.is_free(spot):
			spot = map.end_point() + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		var helper := Monster.new()
		helper.hero = hero
		helper.map = map
		helper.position = spot
		get_parent().add_child(helper)
		helper.wake()


func _worth() -> float:
	return Tuning.boss_worth_kills


func _drops() -> Array:
	return Gems.boss_drops(_level)


func _die(push: Vector3) -> void:
	super(push)
	remove_from_group("boss")
	Sound.play("hero_death")
	Gems.message.emit("%s is defeated.   The portal is open" % title)
	defeated.emit()
