extends Node3D
## The end of the map. Press F close to it to travel to a new map.
## While levelling there are two after the boss: the normal one, and the red one with numbers to click: stronger monsters, better rewards.
## In the endgame: home (T, and after the boss), and in the hideout the map that was opened, and the way back into a map that was left.
## With friends, everybody has to press F and stay close.

const Effects := preload("res://scripts/effects.gd")

var hero: Node3D
## kind -> [what a waiting hero has in wants_to_leave, color]
const KINDS := {"next": [1, Color(0.35, 0.9, 0.75)], "harder": [2, Color(1.0, 0.32, 0.16)], "home": [3, Color(0.35, 0.62, 1.0)],
		"map": [4, Color(0.72, 0.42, 1.0)], "back": [5, Color(0.45, 0.85, 0.45)]}
var kind := "next"
var challenge := false   # the red one
var color := Color(0.35, 0.9, 0.75)
var _numbers: Control
var _buttons: Array[Button] = []
var _time := 0.0
var _ring: MeshInstance3D
var _used := false
var _warned := false     # told that loot stays behind
var _label := Label3D.new()


func _ready() -> void:
	add_to_group("portal")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	challenge = kind == "harder"
	color = KINDS[kind][1]
	var mesh := TorusMesh.new()
	mesh.inner_radius = 1.05
	mesh.outer_radius = 1.35
	_ring = MeshInstance3D.new()
	_ring.mesh = mesh
	_ring.material_override = _glow(color, 1.0)
	_ring.position.y = 0.15
	add_child(_ring)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform vec3 deep;
uniform vec3 bright;
uniform vec3 middle;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	float turn = atan(p.y, p.x) + 5.0 * (1.0 - far) - TIME * 1.8;
	float arms = smoothstep(0.1, 0.8, sin(turn * 3.0) * 0.5 + 0.5);
	vec3 color = mix(deep, bright, arms * (0.4 + far * 0.6));
	color = mix(middle, color, smoothstep(0.0, 0.28, far));
	ALBEDO = color;
	ALPHA = 1.0 - smoothstep(0.93, 1.0, far);
}
"""
	var paint := ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter("deep", Vector3(0.30, 0.03, 0.04) if challenge else _vector(color.darkened(0.7)))
	paint.set_shader_parameter("bright", Vector3(1.5, 0.38, 0.12) if challenge else _vector(color * 1.35))
	paint.set_shader_parameter("middle", Vector3(2.0, 1.5, 0.9) if challenge else Vector3(1.6, 1.9, 1.7))
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.5
	var swirl := MeshInstance3D.new()
	swirl.mesh = plane
	swirl.material_override = paint
	swirl.position.y = 0.12
	swirl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(swirl)
	Effects.pillar(self, Color(color, 0.7), 4.5, 1.15)
	var rising := Effects.trail(self, color.lightened(0.55), Color(color, 0.0), 22, 0.1, 1.6, 1.6)
	rising.emission_sphere_radius = 1.1
	Effects.wave(get_parent(), global_position, 4.0, Color(color * 1.7, 0.9), 0.6)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 3.0
	light.omni_range = 9.0
	light.position.y = 1.5
	add_child(light)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 48
	_label.outline_size = 14
	_label.pixel_size = 0.007
	_label.position.y = 2.3
	add_child(_label)
	if challenge:
		_build_numbers()


func _process(delta: float) -> void:
	_time += delta
	_ring.scale = Vector3.ONE * (1.0 + sin(_time * 3.0) * 0.06)
	if _used:
		return
	var all := Net.heroes()
	var mine := Net.local_hero
	if not is_instance_valid(mine) or all.is_empty():
		return
	var close := _is_close(mine)
	if not close:
		_warned = false
		if mine.wants_to_leave == _number():
			mine.wants_to_leave = 0   # walking away cancels it
	var ready_heroes := all.filter(func(one: Node3D) -> bool: return one.wants_to_leave == _number() and _is_close(one)).size()
	_label.modulate = Color(color.lightened(0.6), 1.0 if close else 0.55)
	var goal := _goal()
	if challenge:
		goal = "Harder zone  +%d" % Net.next_challenge
		_show_numbers(ready_heroes > 0)
	if mine.wants_to_leave == _number() and all.size() > 1:
		_label.text = "%s\nWaiting for the others  %d/%d\n[F]  Cancel" % [goal, ready_heroes, all.size()]
	elif ready_heroes > 0:
		_label.text = "[F]  %s\n%d/%d ready" % [goal, ready_heroes, all.size()]
	else:
		_label.text = "[F]  " + goal
	if ready_heroes < all.size() or Net.is_client():
		return
	_used = true
	Sound.play("cut")
	if kind in ["next", "harder"]:
		Gems.message.emit("A new map")
	match kind:
		"next": Net.next_map()
		"harder": Net.next_map(Net.next_challenge)
		"home": Net.go_home()
		"map": Net.enter_opened()
		"back": Net.enter_left()


func _is_close(one: Node3D) -> bool:
	return one.global_position.distance_to(global_position) < Tuning.portal_range and not one.is_dead()


## The own hero pressed F. loot_left: something is still lying here because the bag is full.
func use(loot_left: bool) -> void:
	var mine := Net.local_hero
	if _used or not _is_close(mine):
		return
	if loot_left and not _warned and mine.wants_to_leave != _number():
		_warned = true
		Gems.message.emit("Your bag is full. Press F again to leave the loot behind")
		return
	mine.wants_to_leave = 0 if mine.wants_to_leave == _number() else _number()
	Sound.play("socket")


## What a hero who waits here has in wants_to_leave.
func _number() -> int:
	return KINDS[kind][0]


func _goal() -> String:
	match kind:
		"home": return "Hideout"
		"map": return "Depth %d" % Net.opened.get("depth", 1) if Net.opened.get("depth", 0) > 0 else "The new map"
		"back": return "Back to depth %d" % Net.left_map.get("depth", 1) if Net.left_map.get("depth", 0) > 0 else "Back to the map"
	return "Hideout" if Progress.level >= Tuning.max_level and not Net.is_client() else "Next zone"


func _vector(from: Color) -> Vector3:
	return Vector3(from.r, from.g, from.b)


## Five buttons above the red portal, and what the chosen one does.
func _build_numbers() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0   # below the windows
	add_child(layer)
	_numbers = VBoxContainer.new()
	_numbers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_numbers.add_theme_constant_override("separation", 6)
	layer.add_child(_numbers)
	var about := Label.new()
	about.name = "About"
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about.add_theme_font_size_override("font_size", 18)
	about.add_theme_color_override("font_color", Color(1.0, 0.85, 0.7))
	about.add_theme_color_override("font_outline_color", Color.BLACK)
	about.add_theme_constant_override("outline_size", 7)
	_numbers.add_child(about)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 7)
	_numbers.add_child(row)
	for i in range(1, Tuning.challenge_most + 1):
		var button := Button.new()
		button.text = str(i)
		button.focus_mode = Control.FOCUS_NONE   # Space is for rolling
		button.custom_minimum_size = Vector2(50, 50)
		button.add_theme_font_size_override("font_size", 26)
		button.pressed.connect(func() -> void:
			Sound.play("socket")
			Net.choose_challenge(i))
		row.add_child(button)
		_buttons.append(button)
	_numbers.visible = false


func _show_numbers(locked: bool) -> void:
	var camera := get_viewport().get_camera_3d()
	_numbers.visible = Net.menu_open == "" and Net.local_hero.global_position.distance_to(global_position) < 14.0
	if not _numbers.visible:
		return
	_numbers.get_node("About").text = "Monsters +%d levels      Experience +%d%%\nLoot +%d levels" % [
			Net.next_challenge, roundi(Net.next_challenge * Tuning.challenge_xp * 100.0), Net.next_challenge]
	_numbers.reset_size()
	_numbers.position = camera.unproject_position(global_position + Vector3.UP * 3.3) - Vector2(_numbers.size.x / 2.0, _numbers.size.y)
	for i in _buttons.size():
		var chosen := i + 1 == Net.next_challenge
		_buttons[i].disabled = locked
		if _buttons[i].get_meta("chosen", -1) == int(chosen):
			continue
		_buttons[i].set_meta("chosen", int(chosen))
		for look: String in ["normal", "hover", "pressed", "disabled"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(0.72, 0.20, 0.08) if chosen else (Color(0.34, 0.12, 0.09) if look == "hover" else Color(0.14, 0.07, 0.08, 0.92))
			box.border_color = Color(1.0, 0.8, 0.4) if chosen else Color(0.65, 0.28, 0.18)
			box.set_border_width_all(3 if chosen else 2)
			box.set_corner_radius_all(25)
			_buttons[i].add_theme_stylebox_override(look, box)


func _glow(color: Color, alpha: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color, alpha)
	return material
