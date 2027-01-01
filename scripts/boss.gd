extends "res://scripts/monster.gd"
## The boss at the end of a map. Three attacks: a heavy strike when close, danger circles,
## and a fan of orbs. Each boss also has an attack of his own. It calls helpers twice. When it dies the portal opens.

signal defeated

## name -> [color, own attack]
const BOSSES := {
	"Morvath the Hollow": [Color(0.42, 0.20, 0.58), "spiral", "chaos"],      # orbs in all directions, turning
	"Ashmaw": [Color(0.80, 0.30, 0.10), "trail", "fire"],                   # circles run after you in a line
	"The Pale Warden": [Color(0.62, 0.74, 0.85), "cage", "cold"],           # a ring of circles around you, with one gap
	"Grulk Bonegrinder": [Color(0.62, 0.46, 0.28), "charge", ""],       # runs at you, three times
	"Sister Cinder": [Color(0.85, 0.20, 0.32), "meteors", "fire"],          # circles everywhere around her
	"Old Thornback": [Color(0.30, 0.55, 0.26), "thorns", "chaos"],           # rings of orbs, one after the other
}

var title: String = BOSSES.keys().pick_random()
var _own_left := 0            # steps of the own attack still to come
var _own_wait := 0.0
var _own_turn := 0.0
var _attack := "strike"
var _next_special := "circles"
var _special_left := 2.0
var _calls_done := 0


func _init() -> void:
	size = 2.0
	look = "boss"
	body_color = BOSSES[title][0]
	attack_range = Tuning.boss_strike_range
	attack_reach = Tuning.boss_strike_reach
	speed = Tuning.boss_speed
	has_bar = false   # it has the big bar at the top


func _ready() -> void:
	super()
	add_to_group("boss")


## For the Gauntlet, where each boss comes once. Before it is added to the map.
func become(who: String) -> void:
	title = who
	body_color = BOSSES[who][0]


func bar_color() -> Color:
	return Color.from_hsv(body_color.h, clampf(body_color.s, 0.35, 0.8), 0.62)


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
		_do_own(delta)
		if _special_left <= 0.0 and _windup_left < 0.0 and _rest_left <= 0.0 and _lunge_left <= 0.0:
			_start_special()
	super(delta)


func _start_special() -> void:
	_special_left = Tuning.boss_special_every
	_attack = _next_special
	_next_special = {"circles": "own", "own": "orbs", "orbs": "circles"}[_attack]
	var to_hero := hero.global_position - global_position
	to_hero.y = 0.0
	_facing = to_hero.normalized()
	_windup_left = Tuning.boss_special_windup
	_show_windup(_windup_left, false)
	Net.monster_event(self, "windup", [_windup_left, false])
	if _attack == "circles":
		_drop_circles()
	elif _attack == "own":
		_start_own()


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
		"circles", "own":
			_rest_left = 0.4


## One circle under the hero, more around him when the boss is hurt.
func _drop_circles() -> void:
	var count := 1 if health_part() > 0.66 else (3 if health_part() > 0.33 else 5)
	for i in count:
		var offset := Vector3.ZERO
		if i > 0:
			offset = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / (count - 1) + randf_range(-0.4, 0.4)) * randf_range(3.5, 6.0)
		Net.add_circle(hero.global_position + offset, Tuning.boss_circle_size,
				Tuning.boss_special_windup + 0.15 * i, _hit_damage() * Tuning.boss_circle_damage, BOSSES[title][2])


func _throw_orbs() -> void:
	var count := 5 if health_part() > 0.66 else (7 if health_part() > 0.33 else 9)
	for i in count:
		var way := _facing.rotated(Vector3.UP, deg_to_rad((i - (count - 1) / 2.0) * 16.0))
		Net.add_orb(global_position + Vector3.UP * 0.9 + way * 0.9, way,
				_hit_damage() * Tuning.boss_orb_damage, Color(1.0, 0.3, 0.45), BOSSES[title][2])


# --- The attack of his own ---

func _start_own() -> void:
	_own_turn = randf() * TAU
	_own_wait = Tuning.boss_special_windup
	var hurt := health_part() < 0.5   # more when he is hurt
	match BOSSES[title][1]:
		"spiral": _own_left = 26 if hurt else 18
		"thorns": _own_left = 4 if hurt else 3
		"charge":
			_own_left = 4 if hurt else 3
		"trail":
			_own_left = 9 if hurt else 6
			_own_wait = 0.1
		"meteors":
			_own_left = 14 if hurt else 9
			_own_wait = 0.1
		"cage":
			_own_wait = 99.0
			var gap := randi() % 9
			for i in 9:
				if i != gap:
					Net.add_circle(hero.global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 9.0) * 4.1, 1.75, 1.5, _hit_damage() * Tuning.boss_circle_damage * 0.8, BOSSES[title][2])
			Net.add_circle(hero.global_position, 2.3, 1.5, _hit_damage() * Tuning.boss_circle_damage * 0.8, BOSSES[title][2])


## One step after the other, while he does his normal things.
func _do_own(delta: float) -> void:
	if _own_left <= 0:
		return
	_own_wait -= delta
	if _own_wait > 0.0:
		return
	_own_left -= 1
	var orb := body_color.lightened(0.35)
	match BOSSES[title][1]:
		"spiral":
			_own_wait = 0.11
			_own_turn += 0.55
			for side in 2:
				_orb(_own_turn + PI * side, orb, 0.8)
		"thorns":
			_own_wait = 0.75
			_own_turn += 0.2
			for i in 12:
				_orb(_own_turn + TAU * i / 12.0, orb, 0.9)
		"trail":
			_own_wait = 0.24
			Net.add_circle(hero.global_position, 1.7, 0.75, _hit_damage() * Tuning.boss_circle_damage * 0.5, BOSSES[title][2])
		"meteors":
			_own_wait = 0.13
			var spot := hero.global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(0.0, 6.5)
			Net.add_circle(spot, 1.9, 1.05, _hit_damage() * Tuning.boss_circle_damage * 0.45, BOSSES[title][2])   # they overlap
		"charge":
			_own_wait = 1.25
			var way := hero.global_position - global_position
			way.y = 0.0
			_facing = way.normalized()
			_charging = true
			_lunge_left = minf(Tuning.boss_charge_time, (way.length() + 2.5) / Tuning.charge_speed)
			_rest_left = _lunge_left + 0.35
			Sound.play("roll")


func _orb(turn: float, color: Color, part: float) -> void:
	var way := Vector3.FORWARD.rotated(Vector3.UP, turn)
	Net.add_orb(global_position + Vector3.UP * 0.9 + way * 0.9, way, _hit_damage() * Tuning.boss_orb_damage * part, color, BOSSES[title][2])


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
	Sound.play("boss_down")
	Gems.message.emit("%s is defeated" % title)
	defeated.emit()
