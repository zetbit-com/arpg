extends "res://scripts/map_event.gd"
## A bearer carries a coffin towards the boss. He only walks while a hero stands in his light.
## After 30 seconds of walking he puts the coffin down, and it is full of treasure.

const Walk := preload("res://scripts/walk.gd")
const MonsterLooks := preload("res://scripts/monster_looks.gd")
const LIGHT := """
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform float strong = 0.4;
void fragment() {
	float far = length(UV * 2.0 - 1.0);
	float line = smoothstep(0.93, 0.965, far) * (1.0 - smoothstep(0.985, 1.0, far));
	ALBEDO = mix(vec3(0.55, 0.85, 1.0), vec3(0.8, 1.4, 1.7), line);
	ALPHA = (1.0 - smoothstep(0.985, 1.0, far)) * (0.07 + 0.07 * far + line * 0.7) * strong;
}
"""

var time_left: float = Tuning.journey_time
var _walked := 0.0          # metres since the start
var _shown := 0.0           # the same, but smooth for the eyes
var _walking := false
var _wave_left := 1.2
var _news_left := 0.0
var _batch := 2.0
var _rest := 0.0
var _bearer := Node3D.new()
var _light := ShaderMaterial.new()


func _init() -> void:
	title = "Last Journey"
	color = Color(0.50, 0.85, 1.0)
	hint = "Escort the bearer"


func _build() -> void:
	add_child(_bearer)
	_label.reparent(_bearer, false)
	var body := Node3D.new()
	_bearer.add_child(body)
	var walk := Walk.new()
	walk.body = body
	_bearer.add_child(walk)
	var robe := Shapes.paint(Color(0.24, 0.27, 0.36))
	var wood := Shapes.paint(Color(0.36, 0.23, 0.15))
	var gold := Shapes.paint(Color(0.90, 0.72, 0.32))
	for side: float in [-1.0, 1.0]:
		MonsterLooks._limb(body, walk, Vector3(0.17 * side, 0.5, 0), 0.4, 0.12, robe, 0.0 if side > 0 else PI, Shapes.paint(Color(0.2, 0.15, 0.13)))
		Shapes.part(body, "ball", Vector3(0.36 * side, 1.12, -0.08), Vector3(0.13, 0.28, 0.13), robe, Vector3(-150, 0, 18.0 * side))
	Shapes.part(body, "cone", Vector3(0, 0.85, 0), Vector3(0.46, 0.62, 0.42), robe)
	Shapes.part(body, "ball", Vector3(0, 1.36, -0.16), Vector3(0.28, 0.30, 0.28), robe)
	Shapes.part(body, "ball", Vector3(0, 1.33, -0.29), Vector3(0.19, 0.21, 0.17), Shapes.paint(Color(0.08, 0.08, 0.12)))
	for side: float in [-1.0, 1.0]:
		Shapes.part(body, "ball", Vector3(0.08 * side, 1.37, -0.44), Vector3(0.035, 0.035, 0.03), Shapes.paint(Color(0.9, 1.7, 2.0), true))
	# The coffin lies on his shoulders.
	var coffin := Node3D.new()
	coffin.position = Vector3(0, 1.62, 0.28)
	coffin.rotation_degrees.x = 9.0
	body.add_child(coffin)
	Shapes.part(coffin, "box", Vector3(0, 0.12, 0.1), Vector3(0.40, 0.20, 0.95), wood)
	Shapes.part(coffin, "box", Vector3(0, 0.36, 0.1), Vector3(0.30, 0.07, 0.85), Shapes.paint(Color(0.44, 0.29, 0.19)))
	Shapes.part(coffin, "box", Vector3(0, 0.45, -0.1), Vector3(0.05, 0.03, 0.42), gold)
	Shapes.part(coffin, "box", Vector3(0, 0.45, -0.25), Vector3(0.19, 0.03, 0.05), gold)
	# A lantern in front of him.
	Shapes.part(body, "stick", Vector3(0.45, 1.25, -0.45), Vector3(0.025, 0.42, 0.025), wood, Vector3(-50, 0, 0))
	Shapes.part(body, "ball", Vector3(0.45, 1.33, -0.85), Vector3(0.11, 0.14, 0.11), Shapes.paint(Color(1.1, 1.8, 2.1), true))
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = 2.2
	lamp.omni_range = 8.0
	lamp.position = Vector3(0.45, 1.6, -0.8)
	_bearer.add_child(lamp)
	var shader := Shader.new()
	shader.code = LIGHT
	_light.shader = shader
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * Tuning.journey_light * 2.0
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.material_override = _light
	ground.position.y = 0.05
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.name = "Ground"
	ground.visible = false
	_bearer.add_child(ground)
	var souls := Effects.trail(_bearer, Color(0.75, 0.95, 1.0, 0.8), Color(0.4, 0.7, 1.0, 0.0), 10, 0.09, 1.5, 0.8)
	souls.position.y = 1.8
	souls.emission_sphere_radius = 0.8
	_place()


func spot() -> Vector3:
	return _bearer.global_position


func _begin() -> void:
	_batch = _how_many() / (Tuning.journey_time / Tuning.journey_wave_time)


func _on_start() -> void:
	super()
	_bearer.get_node("Ground").visible = true


func _physics_process(delta: float) -> void:
	if state != "running":
		return
	if not Net.is_client():
		_walking = _alive_heroes().any(func(one: Node3D) -> bool: return one.global_position.distance_to(spot()) < Tuning.journey_light)
		if _walking:
			_walked += Tuning.journey_speed * delta
			time_left -= delta
			_wave_left -= delta
		if _wave_left <= 0.0 and time_left > 2.0:
			_wave_left = Tuning.journey_wave_time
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
		_walked += Tuning.journey_speed * delta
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
	_bearer.global_position = line[i].lerp(line[i + 1], clampf(at - i, 0.0, 1.0))
	var ahead := line[mini(i + 3, line.size() - 1)] - line[i]
	_bearer.rotation.y = lerp_angle(_bearer.rotation.y, atan2(-ahead.x, -ahead.z), 0.1 if _shown > 0.1 else 1.0)


func _on_done() -> void:
	Effects.burst(get_parent(), spot() + Vector3.UP, Color(0.85, 1.0, 1.0), Color(0.4, 0.7, 1.0, 0.0), 40, 5.0, 0.2, 1.3, -2.0)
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
	return "Last Journey      %d seconds" % ceili(time_left) if _walking else "Last Journey      Stay in the light of the bearer!"
