extends "res://scripts/monster.gd"
## The boss at the end of a map. Three attacks: a heavy strike when close, danger circles,
## and a fan of orbs. It calls helpers twice. When it dies the portal opens.

signal defeated

const TITLES := ["Morvath the Hollow", "Ashmaw", "The Pale Warden", "Grulk Bonegrinder", "Sister Cinder", "Old Thornback"]

var title: String = TITLES.pick_random()
var _attack := "strike"
var _next_special := "circles"
var _special_left := 2.0
var _calls_done := 0


func _init() -> void:
	size = 2.0
	look = "boss"
	body_color = Color(0.45, 0.16, 0.42)
	attack_range = Tuning.boss_strike_range
	attack_reach = Tuning.boss_strike_reach
	speed = Tuning.boss_speed
	has_bar = false   # it has the big bar at the top


func _ready() -> void:
	super()
	add_to_group("boss")


func is_awake() -> bool:
	return _awake and not _dead


func health_part() -> float:
	return _health / _max_health


func wake() -> void:
	if not _awake:
		super()
		Sound.play("roar")


func _wake_as_copy(news: Array) -> void:
	super(news)
	Sound.play("roar")


func _health_factor() -> float:
	return Tuning.at_level(Tuning.boss_health, _level)


func _physics_process(delta: float) -> void:
	if not Net.is_client() and is_instance_valid(hero) and _awake and not _dead and _frozen_left <= 0.0 and not hero.is_dead():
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
	_show_windup(_windup_left, false)
	Net.monster_event(self, "windup", [_windup_left, false])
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
		var offset := Vector3.ZERO
		if i > 0:
			offset = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / (count - 1) + randf_range(-0.4, 0.4)) * randf_range(3.5, 6.0)
		Net.add_circle(hero.global_position + offset, Tuning.boss_circle_size,
				Tuning.boss_special_windup + 0.15 * i, _hit_damage() * Tuning.boss_circle_damage)


func _throw_orbs() -> void:
	var count := 5 if health_part() > 0.66 else (7 if health_part() > 0.33 else 9)
	for i in count:
		var way := _facing.rotated(Vector3.UP, deg_to_rad((i - (count - 1) / 2.0) * 16.0))
		Net.add_orb(global_position + Vector3.UP * 0.9 + way * 0.9, way,
				_hit_damage() * Tuning.boss_orb_damage, Color(1.0, 0.3, 0.45))


func _strike_damage() -> float:
	return _hit_damage() * Tuning.boss_strike_damage


## A boss is frozen only for a moment, and never while it prepares an attack.
func freeze(time: float) -> bool:
	if _windup_left >= 0.0:
		return false
	return super(time * 0.35)


func _toughness() -> float:
	return Tuning.boss_tough


func take_hit(damage: float, push: Vector3, from_other := false, element := "", power := 1.0, boost := 1.0, extra := {}) -> void:
	super(damage, push if Net.is_client() else push * 0.12, from_other, element, power, boost, extra)
	if _dead or Net.is_client():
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
		Net.spawn_monster("brute", spot)


func _worth() -> float:
	return Tuning.boss_worth_kills


func _drops() -> Array:
	return Gems.boss_drops(_drop_level())


func _die_here(push: Vector3) -> void:
	super(push)
	remove_from_group("boss")
	Sound.play("hero_death")
	Gems.message.emit("%s is defeated.   Two portals are open" % title)
	defeated.emit()
