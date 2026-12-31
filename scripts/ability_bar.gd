extends Control
## Five slots at the bottom right. Click a slot to choose its skill.

const SLOT_SIZE := 64.0
const GAP := 10.0

var hero: Node3D
var tooltip: Control
var _slots: Array[Button] = []
var _menu: PanelContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in Skills.slots.size():
		var slot := Button.new()
		slot.focus_mode = Control.FOCUS_NONE
		slot.position = Vector2(-400 + i * (SLOT_SIZE + GAP), -170)
		slot.size = Vector2(SLOT_SIZE, SLOT_SIZE)
		slot.pressed.connect(_open_menu.bind(i))
		slot.draw.connect(_draw_slot.bind(slot, i))
		slot.mouse_entered.connect(_show_tooltip.bind(slot, i))
		slot.mouse_exited.connect(tooltip.hide_for)
		add_child(slot)
		_slots.append(slot)
	Skills.changed.connect(_redraw)


func _process(_delta: float) -> void:
	for i in _slots.size():
		var skill: String = Skills.slots[i]
		var ready: bool = skill == "" or (hero.mana >= Skills.mana_cost(skill) and Skills.fits_weapon(skill))
		_slots[i].self_modulate = Color.WHITE if ready else Color(0.45, 0.45, 0.6)


## A click anywhere else closes the menu.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_close_menu()


func _show_tooltip(slot: Button, index: int) -> void:
	if Skills.slots[index] != "" and _menu == null:
		tooltip.show_for(slot, Skills.describe(Skills.slots[index]))


func _open_menu(slot: int) -> void:
	tooltip.hide_for()
	_close_menu()
	_menu = PanelContainer.new()
	var list := VBoxContainer.new()
	_menu.add_child(list)
	for skill: String in Skills.NAMES:
		if not Skills.is_known(skill):
			continue
		var cost := Skills.mana_cost(skill)
		var text: String = Skills.NAMES[skill]
		if cost > 0.0:
			text += "  (%d mana)" % ceili(cost)
		if not Skills.fits_weapon(skill):
			text += "  needs a " + Skills.WEAPONS[skill]
		_add_choice(list, text, slot, skill)
	_add_choice(list, "Empty", slot, "")
	add_child(_menu)
	_menu.reset_size()
	_menu.position = _slots[slot].position - Vector2(0, _menu.size.y + 8)
	_menu.position.x = minf(_menu.position.x, -_menu.size.x - 20)


func _add_choice(list: VBoxContainer, text: String, slot: int, skill: String) -> void:
	var choice := Button.new()
	choice.text = text
	choice.focus_mode = Control.FOCUS_NONE
	choice.alignment = HORIZONTAL_ALIGNMENT_LEFT
	choice.custom_minimum_size = Vector2(200, 42)
	choice.add_theme_font_size_override("font_size", 20)
	choice.pressed.connect(_choose.bind(slot, skill))
	list.add_child(choice)


func _choose(slot: int, skill: String) -> void:
	Skills.assign(slot, skill)
	_close_menu()


func _redraw() -> void:
	for button in _slots:
		button.queue_redraw()


func _close_menu() -> void:
	if _menu:
		_menu.queue_free()
		_menu = null


func _draw_slot(slot: Button, index: int) -> void:
	var middle := Vector2(SLOT_SIZE, SLOT_SIZE) / 2.0
	match Skills.slots[index]:
		"sword":
			slot.draw_line(middle + Vector2(-14, 14), middle + Vector2(18, -18), Color(0.85, 0.92, 1.0), 6.0, true)
			slot.draw_line(middle + Vector2(-16, 2), middle + Vector2(-2, 16), Color(0.8, 0.6, 0.25), 5.0, true)
		"bolt":
			slot.draw_circle(middle, 13.0, Color(0.6, 0.35, 0.95, 0.5))
			slot.draw_circle(middle, 8.0, Color(0.85, 0.65, 1.0))
		"fireball":
			slot.draw_circle(middle, 19.0, Color(1.0, 0.3, 0.05, 0.5))
			slot.draw_circle(middle, 13.0, Color(1.0, 0.6, 0.15))
		"frost":
			slot.draw_arc(middle, 18.0, 0.0, TAU, 32, Color(0.45, 0.8, 1.0), 4.0, true)
			for i in 3:
				var arm := Vector2.from_angle(PI / 2.0 + i * PI / 3.0) * 11.0
				slot.draw_line(middle - arm, middle + arm, Color(0.85, 0.95, 1.0), 2.5, true)
		"lightning":
			slot.draw_polyline(PackedVector2Array([middle + Vector2(8, -21), middle + Vector2(-8, 1),
					middle + Vector2(6, -1), middle + Vector2(-7, 21)]), Color(0.75, 0.75, 1.0), 5.0, true)
		"comet":
			slot.draw_line(middle + Vector2(18, -20), middle + Vector2(-2, 4), Color(0.45, 0.7, 1.0, 0.6), 9.0, true)
			slot.draw_circle(middle + Vector2(-5, 7), 12.0, Color(0.7, 0.9, 1.0))
	slot.draw_string_outline(ThemeDB.fallback_font, Vector2(0, SLOT_SIZE + 17), Skills.SLOT_NAMES[index],
			HORIZONTAL_ALIGNMENT_CENTER, SLOT_SIZE, 15, 6, Color(0.05, 0.04, 0.07, 0.9))
	slot.draw_string(ThemeDB.fallback_font, Vector2(0, SLOT_SIZE + 17), Skills.SLOT_NAMES[index],
			HORIZONTAL_ALIGNMENT_CENTER, SLOT_SIZE, 15, Color(0.85, 0.85, 0.85))
