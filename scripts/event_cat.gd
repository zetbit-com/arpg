extends "res://scripts/map_event.gd"
## A big ghost cat strolls towards the boss, with a wide circle of light around her. She only walks while a hero is in it.
## Every monster that her light touches gets a level more until it dies: stronger, but with more experience and better loot.
## After 30 seconds she curls up, disappears and leaves a chest.

const Walk := preload("res://scripts/walk.gd")
const MonsterLooks := preload("res://scripts/monster_looks.gd")
const LIGHT := """
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform float strong = 0.4;
void fragment() {
	float far = length(UV * 2.0 - 1.0);
	float line = smoothstep(0.93, 0.965, far) * (1.0 - smoothstep(0.985, 1.0, far));
	ALBEDO = mix(vec3(0.45, 1.0, 0.82), vec3(0.6, 1.7, 1.35), line);
	ALPHA = (1.0 - smoothstep(0.985, 1.0, far)) * (0.07 + 0.07 * far + line * 0.7) * strong;
}
"""

var time_left: float = Tuning.cat_time
var _walked := 0.0          # metres since the start
var _shown := 0.0           # the same, but smooth for the eyes
var _walking := false
var _wave_left := 1.2
var _news_left := 0.0
var _batch := 2.0
var _rest := 0.0
var _cat := Node3D.new()
var _light := ShaderMaterial.new()
var _tail: Array[Node3D] = []
var _touch_left := 0.0


func _init() -> void:
	title = "Spectral Cat"
	color = Color(0.42, 1.0, 0.80)
	hint = "Pet the cat"


func _build() -> void:
	add_child(_cat)
	_label.reparent(_cat, false)
	var body := Node3D.new()
	_cat.add_child(body)
	var walk := Walk.new()
	walk.body = body
	_cat.add_child(walk)
	var fur := Shapes.paint(Color(0.50, 0.90, 0.80))
	var dark := Shapes.paint(Color(0.27, 0.62, 0.60))
	var pale := Shapes.paint(Color(0.82, 1.0, 0.95))
	# Four legs, the crossed pairs swing together.
	for side: float in [-1.0, 1.0]:
		for front: float in [-1.0, 1.0]:
			MonsterLooks._limb(body, walk, Vector3(0.24 * side, 0.72, 0.52 * front), 0.58, 0.12, fur, 0.0 if side * front > 0.0 else PI, pale, 1.25, 0.8)
	Shapes.part(body, "ball", Vector3(0, 0.95, 0.05), Vector3(0.38, 0.37, 0.85), fur)
	Shapes.part(body, "ball", Vector3(0, 0.84, -0.35), Vector3(0.27, 0.27, 0.42), pale)
	for i in 3:   # stripes
		Shapes.part(body, "ball", Vector3(0, 1.10, -0.15 + i * 0.32), Vector3(0.31, 0.23, 0.07), dark)
	# Her head.
	var head := Node3D.new()
	head.position = Vector3(0, 1.38, -0.85)
	body.add_child(head)
	Shapes.part(head, "ball", Vector3.ZERO, Vector3(0.40, 0.35, 0.34), fur)
	Shapes.part(head, "ball", Vector3(0, -0.11, -0.25), Vector3(0.19, 0.13, 0.13), pale)
	Shapes.part(head, "ball", Vector3(0, -0.05, -0.37), Vector3(0.055, 0.04, 0.04), Shapes.paint(Color(1.0, 0.55, 0.65)))
	for side: float in [-1.0, 1.0]:
		Shapes.part(head, "cone", Vector3(0.23 * side, 0.36, 0.02), Vector3(0.15, 0.20, 0.09), fur, Vector3(0, 0, -14.0 * side))
		Shapes.part(head, "cone", Vector3(0.23 * side, 0.34, -0.05), Vector3(0.08, 0.13, 0.05), Shapes.paint(Color(1.0, 0.70, 0.78)), Vector3(0, 0, -14.0 * side))
		Shapes.part(head, "ball", Vector3(0.16 * side, 0.06, -0.29), Vector3(0.085, 0.10, 0.05), Shapes.paint(Color(1.5, 1.9, 0.6), true))
		Shapes.part(head, "ball", Vector3(0.16 * side, 0.06, -0.335), Vector3(0.025, 0.08, 0.02), Shapes.paint(Color(0.04, 0.07, 0.08)))
	# Her tail, a row of joints that sways.
	var last: Node3D = body
	for i in 7:
		var joint := Node3D.new()
		joint.position = Vector3(0, 1.08, 0.85) if i == 0 else Vector3(0, 0.17, 0.07)
		last.add_child(joint)
		Shapes.part(joint, "ball", Vector3(0, 0.08, 0.02), Vector3(0.10, 0.14, 0.10), pale if i == 6 else (dark if i % 2 == 1 else fur))
		_tail.append(joint)
		last = joint
	body.scale = Vector3.ONE * Tuning.cat_size
	_label.position.y = 2.1 * Tuning.cat_size
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = 2.6
	lamp.omni_range = 10.0
	lamp.position = Vector3(0, 3.0, 0)
	_cat.add_child(lamp)
	var shader := Shader.new()
	shader.code = LIGHT
	_light.shader = shader
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * Tuning.cat_area * 2.0
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.material_override = _light
	ground.position.y = 0.05
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.name = "Ground"
	ground.visible = false
	_cat.add_child(ground)
	var souls := Effects.trail(_cat, Color(0.75, 1.0, 0.92, 0.8), Color(0.3, 0.9, 0.75, 0.0), 10, 0.09, 1.5, 0.8)
	souls.position.y = 1.2
	souls.emission_sphere_radius = 1.2
	_place()


func spot() -> Vector3:
	return _cat.global_position


func _begin() -> void:
	_batch = _how_many() / (Tuning.cat_time / Tuning.cat_wave_time)


func _on_start() -> void:
	super()
	_cat.get_node("Ground").visible = true


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.002
	for i in _tail.size():
		_tail[i].rotation = Vector3(0.10 if i < 4 else -0.22, 0.0, sin(now - i * 0.55) * 0.16)


## Each monster only once. Bosses too, but they are not woken up.
func _touch_monsters() -> void:
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if enemy.lifted > 0 or enemy.global_position.distance_to(spot()) > Tuning.cat_area:
			continue
		if not enemy.is_chasing():
			if enemy.is_in_group("boss"):
				continue
			enemy.wake()
		enemy.lift(Tuning.cat_levels)


func _physics_process(delta: float) -> void:
	if state != "running":
		return
	if not Net.is_client():
		_touch_left -= delta
		if _touch_left <= 0.0:
			_touch_left = 0.2
			_touch_monsters()
		_walking = _alive_heroes().any(func(one: Node3D) -> bool: return one.global_position.distance_to(spot()) < Tuning.cat_area)
		if _walking:
			_walked += Tuning.cat_speed * delta
			time_left -= delta
			_wave_left -= delta
		if _wave_left <= 0.0 and time_left > 2.0:
			_wave_left = Tuning.cat_wave_time
			_rest += _batch
			var side := _free_place(spot(), 9.0, 12.5)
			while _rest >= 1.0:
				_rest -= 1.0
				var near := _free_place(side, 0.5, 2.5)
				var elite := time_left < 9.0 and Net.map_level >= Tuning.event_elite_level and not _elite_sent
				_elite_sent = _elite_sent or elite
				_spawn(near, "rare" if elite else ("magic" if randf() < 0.12 else "normal"))
		_news_left -= delta
		if _news_left <= 0.0:
			_news_left = 0.25
			Net.event_news(self)
		if time_left <= 0.0:
			finish()
			return
	elif _walking:   # between the news of the host
		_walked += Tuning.cat_speed * delta
		time_left = maxf(time_left - delta, 0.0)
	_shown = lerpf(_shown, _walked, 1.0 - exp(-10.0 * delta))
	_place()
	_light.set_shader_parameter("strong", 1.0 if _walking else 0.45 + 0.35 * sin(Time.get_ticks_msec() * 0.008))


var _elite_sent := false


## On the path, looking ahead.
func _place() -> void:
	var line: PackedVector3Array = map.path
	var at := index + _shown / 2.0
	var i := clampi(int(at), 0, line.size() - 2)
	_cat.global_position = line[i].lerp(line[i + 1], clampf(at - i, 0.0, 1.0))
	var ahead := line[mini(i + 3, line.size() - 1)] - line[i]
	_cat.rotation.y = lerp_angle(_cat.rotation.y, atan2(-ahead.x, -ahead.z), 0.1 if _shown > 0.1 else 1.0)


func _on_done() -> void:
	Effects.burst(get_parent(), spot() + Vector3.UP, Color(0.85, 1.0, 0.95), Color(0.3, 0.9, 0.75, 0.0), 40, 5.0, 0.2, 1.3, -2.0)
	queue_free()


func _chest_spot() -> Vector3:
	return spot()


func _more_news() -> Array:
	return [_walked, time_left, _walking]


func _read_more(more: Array) -> void:
	_walked = more[0]
	time_left = more[1]
	_walking = more[2]


func status() -> String:
	return "Spectral Cat      %d seconds" % ceili(time_left) if _walking else "Spectral Cat      Stay in her light, or she sits down!"
