extends CanvasLayer
## Health, mana, potions and the "you died" screen.

const HudBar := preload("res://scripts/hud_bar.gd")
const Tooltip := preload("res://scripts/tooltip.gd")
const MapTitle := preload("res://scripts/map_title.gd")
const Themes := preload("res://scripts/themes.gd")
const Minimap := preload("res://scripts/minimap.gd")
const Menu := preload("res://scripts/menu.gd")
const Windows := preload("res://scripts/windows.gd")
const AbilityBar := preload("res://scripts/ability_bar.gd")

var hero: Node3D
var map: Node3D
var _health_bar: ProgressBar
var _mana_bar: ProgressBar
var _xp_bar: ProgressBar
var _points: Label
var _hint: Label
var _event_text: Label     # what a running event asks for
var _hero_health: ProgressBar   # the small bars above the hero
var _hero_mana: ProgressBar
var _boss_bar: ProgressBar
var _health_potion: ProgressBar
var _mana_potion: ProgressBar
var _death_screen: ColorRect
var _message: Label
var _windows: Control
var _streak: Label           # kills in a row
var _gifts: Label            # what shrines and legendary items give right now
var _danger: ColorRect       # red edges when the health is low
var _danger_paint := ShaderMaterial.new()
var _message_tween: Tween


const DANGER := """
shader_type canvas_item;
uniform float strong = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = smoothstep(0.55, 1.35, length(p * vec2(0.92, 1.0)));
	COLOR = vec4(0.75, 0.02, 0.03, edge * strong);
}
"""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # the menus work while the game is paused
	var red := Color(0.75, 0.12, 0.14)
	var blue := Color(0.16, 0.34, 0.85)
	_danger = ColorRect.new()
	_danger.set_anchors_preset(Control.PRESET_FULL_RECT)
	_danger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = DANGER
	_danger_paint.shader = shader
	_danger.material = _danger_paint
	_danger.visible = false
	add_child(_danger)
	_health_bar = _bar(red, Control.PRESET_BOTTOM_LEFT, Rect2(40, -76, 360, 36))
	_mana_bar = _bar(blue, Control.PRESET_BOTTOM_RIGHT, Rect2(-400, -76, 360, 36))
	_xp_bar = _bar(Color(0.85, 0.65, 0.2), Control.PRESET_CENTER_BOTTOM, Rect2(-230, -24, 460, 12))
	_xp_bar.thin = true
	var level: Label = _xp_bar.get_child(0)   # to the left of the bar, on it nobody could read it
	level.add_theme_font_size_override("font_size", 18)
	level.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	level.offset_left = -112
	level.offset_right = -12
	level.offset_top = -14
	level.offset_bottom = 14
	_hero_health = _small_bar(red)
	_hero_mana = _small_bar(blue)
	_boss_bar = _bar(Color(0.55, 0.12, 0.45), Control.PRESET_CENTER_TOP, Rect2(-350, 92, 700, 34))
	_boss_bar.visible = false
	_health_potion = _potion(red, "1", -74)
	_mana_potion = _potion(blue, "2", 10)

	var minimap := Minimap.new()
	minimap.hero = hero
	minimap.map = map
	add_child(minimap)

	var title := MapTitle.new()
	title.map_name = Themes.ALL[map.theme].name if not Net.at_home() else "Your Hideout"
	add_child(title)

	var ability_bar := AbilityBar.new()
	ability_bar.hero = hero
	var tooltip := Tooltip.new()
	ability_bar.tooltip = tooltip
	add_child(ability_bar)

	var windows := Windows.new()
	windows.hero = hero
	windows.tooltip = tooltip
	add_child(windows)
	_windows = windows
	add_child(tooltip)

	_hint = _label("F  pick up, open, travel      G  gems      C  equipment      P  skill tree      L  legends" + ("      T  hideout" if Progress.level >= Tuning.max_level else "") + "      Esc  menu", 17)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hint.offset_top = 14
	_hint.offset_bottom = 40
	_hint.modulate.a = 0.6
	add_child(_hint)
	# Reminds of points that are not used yet.
	_points = _label("", 19)
	_points.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_points.offset_left = -230
	_points.offset_right = 230
	_points.offset_top = -178
	_points.offset_bottom = -152
	_points.add_theme_color_override("font_color", Color(0.65, 1.0, 0.65))
	add_child(_points)
	_event_text = _label("", 26)
	_event_text.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_event_text.offset_top = 134
	_event_text.offset_bottom = 170
	add_child(_event_text)
	_streak = _label("", 30)
	_streak.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_streak.offset_left = -330
	_streak.offset_right = -30
	_streak.offset_top = -60
	_streak.offset_bottom = 30
	_streak.add_theme_color_override("font_color", Color(1.0, 0.72, 0.35))
	add_child(_streak)
	_gifts = _label("", 18)
	_gifts.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_gifts.offset_left = 44
	_gifts.offset_right = 400
	_gifts.offset_top = -260
	_gifts.offset_bottom = -90
	_gifts.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_gifts.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_gifts.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	add_child(_gifts)
	_message = _label("", 24)
	_message.z_index = 1
	_message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message.offset_top = 46
	_message.offset_bottom = 82
	add_child(_message)
	Gems.message.connect(_show_message)

	_death_screen = ColorRect.new()
	_death_screen.color = Color(0.08, 0.0, 0.0, 0.65)
	_death_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_screen.visible = false
	add_child(_death_screen)
	_death_screen.add_child(_label("You died\nPress R to come back", 52))

	var menu := Menu.new()
	menu.windows = windows
	add_child(menu)


func _process(_delta: float) -> void:
	_fill(_health_bar, hero.health, hero.max_health())
	_fill(_mana_bar, hero.mana, hero.max_mana())
	var part: float = hero.health / hero.max_health()
	_danger.visible = part < Tuning.danger_health and not hero.is_dead()
	if _danger.visible:
		var worse: float = 1.0 - part / Tuning.danger_health
		_danger_paint.set_shader_parameter("strong", (0.35 + 0.55 * worse) * (0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.007)))
	# With a window open messages go below it, so they do not stand on its title.
	var low := Net.menu_open == "window"
	_message.visible = Net.menu_open != "menu"
	_message.anchor_top = 1.0 if low else 0.0
	_message.anchor_bottom = _message.anchor_top
	_message.offset_top = (-38.0 if _windows.is_big() else -240.0) if low else 46.0
	_message.offset_bottom = _message.offset_top + 36.0
	_xp_bar.max_value = Progress.needed()
	_xp_bar.value = Progress.xp
	_xp_bar.color = Color(0.85, 0.65, 0.2) if Progress.level < Tuning.max_level else Color(0.45, 0.62, 1.0)
	_xp_bar.get_child(0).text = "Level %d" % Progress.level if Progress.level < Tuning.max_level else "Star level %d" % Progress.stars
	_streak.visible = hero.streak >= 5 and Net.menu_open == ""
	_streak.text = "%d\nkills" % hero.streak
	_streak.modulate.a = clampf(hero.streak_left / Tuning.streak_time * 1.5, 0.25, 1.0)
	_streak.scale = Vector2.ONE
	_gifts.visible = Net.menu_open == ""
	_gifts.text = ""
	for buff: Dictionary in Skills.buffs.values():
		if buff.get("title", "") != "":
			_gifts.text += "%s   %d s\n" % [buff.title, ceili(buff.left)]
	_mana_bar.modulate = Color(2.2, 1.4, 1.4) if hero.no_mana_left > 0.0 else Color.WHITE
	_fill_potion(_health_potion, hero.health_potions)
	_fill_potion(_mana_potion, hero.mana_potions)
	_death_screen.visible = hero.is_dead()
	_hint.visible = Net.menu_open == ""
	_event_text.visible = false
	_event_text.text = ""
	for event: Node3D in get_tree().get_nodes_in_group("events"):
		if event.state == "running" and Net.menu_open == "":
			_event_text.visible = true
			_event_text.text += event.status() + "\n"   # two can run at the same time
			_event_text.add_theme_color_override("font_color", event.color.lightened(0.62))
	var left := Passives.points_left()
	_points.visible = left > 0 and Net.menu_open == ""
	_points.text = "%d skill point%s   [P]" % [left, "" if left == 1 else "s"]
	if left <= 0 and Progress.level >= Tuning.max_level and Progress.stars_left() > 0:
		_points.visible = Net.menu_open == ""
		_points.text = "%d star point%s   [K]" % [Progress.stars_left(), "" if Progress.stars_left() == 1 else "s"]
	_place_small_bars()
	var awake := get_tree().get_nodes_in_group("boss").filter(func(one: Node3D) -> bool: return one.is_awake())
	awake.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(hero.global_position) < b.global_position.distance_squared_to(hero.global_position))
	var boss: Node3D = null if awake.is_empty() else awake[0]
	_boss_bar.visible = boss != null
	if _boss_bar.visible:
		_boss_bar.max_value = 1.0
		_boss_bar.value = boss.health_part()
		_boss_bar.get_child(0).text = boss.title
		_boss_bar.color = boss.bar_color()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
		Settings.set_full_screen(not Settings.full_screen)
	if hero.is_dead() and event is InputEventKey and event.pressed and event.physical_keycode == KEY_R:
		hero.revive()


func _small_bar(color: Color) -> ProgressBar:
	var bar := _bar(color, Control.PRESET_TOP_LEFT, Rect2(0, 0, 92, 10))
	bar.get_child(0).visible = false
	bar.visible = false
	bar.thin = true
	return bar


## The bars above the hero, switched on in the options.
func _place_small_bars() -> void:
	_hero_health.visible = Settings.health_above and not hero.is_dead()
	_hero_mana.visible = Settings.mana_above and not hero.is_dead()
	if not _hero_health.visible and not _hero_mana.visible:
		return
	var head: Vector3 = hero.get_global_transform_interpolated().origin + Vector3.UP * 2.6
	var spot := get_viewport().get_camera_3d().unproject_position(head) - Vector2(46, 10)
	if _hero_mana.visible:
		_hero_mana.position = spot
		_hero_mana.max_value = hero.max_mana()
		_hero_mana.value = hero.mana
		spot.y -= 13
	_hero_health.position = spot
	_hero_health.max_value = hero.max_health()
	_hero_health.value = hero.health


func _show_message(text: String) -> void:
	_message.text = text
	_message.modulate.a = 1.0
	if _message_tween:
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.5).set_delay(1.6)


func _fill(bar: ProgressBar, value: float, most: float) -> void:
	bar.max_value = most
	bar.value = value
	bar.get_child(0).text = "%d / %d" % [ceili(value), roundi(most)]


## Fills up like a flask. It looks faded when there is not enough for a drink.
func _fill_potion(bar: ProgressBar, uses: float) -> void:
	bar.max_value = Tuning.potion_uses
	bar.value = uses
	bar.modulate.a = 1.0 if uses >= 1.0 else 0.5


func _bar(color: Color, corner: Control.LayoutPreset, area: Rect2) -> ProgressBar:
	var bar := HudBar.new()
	bar.color = color
	bar.set_anchors_preset(corner)
	bar.offset_left = area.position.x
	bar.offset_top = area.position.y
	bar.offset_right = area.end.x
	bar.offset_bottom = area.end.y
	bar.add_child(_label("", 20))
	add_child(bar)
	return bar


func _potion(color: Color, key: String, left: float) -> ProgressBar:
	var bar := _bar(color, Control.PRESET_CENTER_BOTTOM, Rect2(left, -132, 62, 74))
	bar.flask = true
	var key_label := _label(key, 18)
	key_label.offset_top = 80
	key_label.offset_bottom = 24
	bar.add_child(key_label)
	return bar


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.07, 0.9))
	label.add_theme_constant_override("outline_size", 6)   # readable on bright maps
	label.text = text
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
