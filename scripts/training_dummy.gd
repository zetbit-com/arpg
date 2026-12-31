extends "res://scripts/monster.gd"
## A straw doll in the hideout that never dies. It shows the damage per second of the last 5 seconds and of the whole
## fight, the biggest hit and all damage. A new fight begins when nobody has hit it for a while.

var _hits: Array = []        # [time, damage] of the last seconds
var _text := Label3D.new()
var _since := 0.0
var _recent := 0.0
var _last := -100.0
var _clock := 0.0
var _all := 0.0              # damage of the whole fight
var _biggest := 0.0

const PAUSE := 4.0


func _ready() -> void:
	set_kind("brute")
	look = "dummy"
	body_color = Color(0.86, 0.70, 0.38)
	has_bar = false
	super()
	_awake = true
	_level = Tuning.max_level
	_max_health = Tuning.monster_at_level(Tuning.monster_health, Tuning.max_level) * 10.0
	_health = _max_health
	_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_text.no_depth_test = true
	_text.font_size = 42
	_text.outline_size = 14
	_text.pixel_size = 0.007
	_text.modulate = Color(1.0, 0.92, 0.65)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_text.position.y = 2.6
	_text.text = "Training Dummy"
	add_child(_text)


func _physics_process(delta: float) -> void:
	_clock += delta
	_update_color()
	_frozen_left -= delta
	_slow_left -= delta
	_health = _max_health
	if _clock - _last > PAUSE:
		return   # the last fight stays readable
	var time := maxf(_last - _since, 1.0)
	while not _hits.is_empty() and _hits[0][0] < _clock - 5.0:
		_hits.pop_front()
	var sum := 0.0
	for hit: Array in _hits:
		sum += hit[1]
	if _clock - _last < 1.0:   # when you stop, the numbers stop too
		_recent = sum / clampf(_clock - _since, 1.0, 5.0)
	_text.text = "Damage per second\nlast 5 seconds:  %s\noverall:  %s\n\nbiggest hit:  %s\ntotal:  %s  in %d s" % [
			Tuning.short(_recent), Tuning.short(_all / time), Tuning.short(_biggest), Tuning.short(_all), roundi(time)]


## Only while somebody hits it, so the camera and the minions leave it alone otherwise.
func is_chasing() -> bool:
	return _clock - _last < 2.5


func take_hit(damage: float, _push_way: Vector3, from_other := false, element := "", power := 1.0, boost := 1.0, extra := {}) -> void:
	if _clock - _last > PAUSE:
		_hits.clear()
		_all = 0.0
		_biggest = 0.0
		_since = _clock
	_last = _clock
	var full: float = _sum(damage, extra) * ailments.damage_factor()
	_hits.append([_clock, full])
	_all += full
	_biggest = maxf(_biggest, full)
	_health = 1e12
	super(damage, Vector3.ZERO, from_other, element, power, boost, extra)
	_health = _max_health
