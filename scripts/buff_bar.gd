extends Control
## Good things above the health bar, bad things below it, each with a tooltip (the owner asked for this).
## Good: buffs of skills, rage, charges, gifts of shrines, the skill tree. Bad: the curses of an endgame map.

const Icons := preload("res://scripts/icons.gd")
const BAD := Color(1.0, 0.45, 0.40)
const SIZE := 42.0
const SMALL := 30.0

var tooltip: Control
var _shown := {}        # id -> Control
var _hovered := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var ids := Skills.buffs.keys()
	if not Net.at_home():
		for curse: String in Net.trip.mods:
			ids.append("curse:" + curse)
	for id: String in _shown.keys():
		if not ids.has(id):
			if _hovered == id:
				_leave()
			_shown[id].queue_free()
			_shown.erase(id)
	var good := 0
	var bad := 0
	for id: String in ids:
		if not _shown.has(id):
			_shown[id] = _make(id)
		var box: Control = _shown[id]
		if id.begins_with("curse:"):
			box.position = Vector2(42 + bad * (SMALL + 6), -36)
			bad += 1
		else:
			box.position = Vector2(42 + good * (SIZE + 8), -138)
			good += 1
			box.queue_redraw()
	if _hovered != "":    # the seconds count down
		tooltip.show_for(_shown[_hovered], _lines(_hovered))


func _make(id: String) -> Control:
	var box := Control.new()
	var bad := id.begins_with("curse:")
	box.size = Vector2.ONE * SMALL if bad else Vector2(SIZE, SIZE + 12)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.draw.connect(_draw_curse.bind(box, id.trim_prefix("curse:")) if bad else _draw_buff.bind(box, id))
	box.mouse_entered.connect(func() -> void: _hovered = id)
	box.mouse_exited.connect(func() -> void:
		if _hovered == id:
			_leave())
	add_child(box)
	return box


func _leave() -> void:
	_hovered = ""
	tooltip.hide_for()


func _draw_buff(box: Control, id: String) -> void:
	if not Skills.buffs.has(id):
		return
	var buff: Dictionary = Skills.buffs[id]
	var middle := Vector2.ONE * SIZE / 2.0
	if Gems.SKILLS.has(id):
		Icons.draw_skill(box, id, middle, SIZE / 2.0 - 1.0)
	else:
		var color := Color(1.0, 0.8, 0.36)
		if id == "rage":
			color = Color(1.0, 0.35, 0.25)
		elif id == "heat":
			color = Color(1.0, 0.55, 0.20)
		elif id.begins_with("inf_"):
			color = Net.local_hero.magic.COLORS[id.trim_prefix("inf_")] if is_instance_valid(Net.local_hero) else color
		elif id == "charges":
			color = Color(0.45, 0.75, 1.0)
		box.draw_circle(middle, 18.0, Color(0.10, 0.09, 0.14), true, -1.0, true)
		box.draw_arc(middle, 18.0, 0, TAU, 28, color, 2.5, true)
		if not buff.has("count"):
			var star := PackedVector2Array()
			for i in 8:
				star.append(middle + Vector2.UP.rotated(TAU * i / 8.0) * (12.0 if i % 2 == 0 else 4.5))
			box.draw_colored_polygon(star, color.lightened(0.25))
	if buff.has("count"):
		_number(box, str(buff.count))
	box.draw_rect(Rect2(1, SIZE + 4, SIZE - 2, 5), Color(0.05, 0.05, 0.08))
	box.draw_rect(Rect2(1, SIZE + 4, (SIZE - 2) * clampf(buff.left / buff.life, 0.0, 1.0), 5), Color(0.95, 0.8, 0.4))


func _number(box: Control, text: String) -> void:
	var font := ThemeDB.fallback_font
	box.draw_string_outline(font, Vector2(0, SIZE / 2.0 + 8), text, HORIZONTAL_ALIGNMENT_CENTER, SIZE, 22, 8, Color(0.03, 0.03, 0.05))
	box.draw_string(font, Vector2(0, SIZE / 2.0 + 8), text, HORIZONTAL_ALIGNMENT_CENTER, SIZE, 22)


## A red tile with a skull.
func _draw_curse(box: Control, _id: String) -> void:
	box.draw_rect(Rect2(Vector2.ZERO, box.size), Color(0.20, 0.05, 0.06))
	box.draw_rect(Rect2(Vector2.ONE, box.size - Vector2.ONE * 2.0), BAD.darkened(0.25), false, 2.0)
	var c := box.size / 2.0
	box.draw_circle(c + Vector2(0, -2), 8.0, Color(1.0, 0.82, 0.78), true, -1.0, true)
	box.draw_rect(Rect2(c + Vector2(-4.5, 4), Vector2(9, 5)), Color(1.0, 0.82, 0.78))
	for x: float in [-3.3, 3.3]:
		box.draw_circle(c + Vector2(x, -1.5), 2.3, Color(0.20, 0.05, 0.06), true, -1.0, true)


func _lines(id: String) -> Array:
	var white := Color(0.92, 0.92, 0.92)
	if id.begins_with("curse:"):
		var curse: Dictionary = Tuning.map_curses[id.trim_prefix("curse:")]
		return [[curse.name, BAD.lightened(0.2)], ["Curse of this map", Color(0.62, 0.62, 0.67)], [curse.bad, BAD], [curse.good, Color(0.55, 0.95, 0.55)]]
	var buff: Dictionary = Skills.buffs.get(id, {})
	if buff.is_empty():
		return [["", white]]
	var title: String = buff.get("title", "")
	var about := ""
	if Gems.SKILLS.has(id):
		title = Gems.SKILLS[id].name
		about = Gems.SKILLS[id].about
	elif id.begins_with("tree_") and Passives.nodes.has(id.trim_prefix("tree_")):
		title = Passives.nodes[id.trim_prefix("tree_")].name
		about = Passives.nodes[id.trim_prefix("tree_")].rule
	elif id == "streak":
		title = "Kill Streak"
		about = "Kill on, and it does not end."
	elif id == "rage":
		title = "Rage  %d / %d" % [buff.count, int(Tuning.rage_most)]
		about = "From hits of some skills and supports. Gone when you get no new rage for %d seconds." % roundi(Tuning.rage_time)
	elif id == "heat":
		title = "Heat  %d / %d" % [buff.count, Tuning.heat_most]
		about = "From Rapid Shot. Grenades and Incendiary Shot use it up and burn harder."
	elif id.begins_with("inf_"):
		title = "%s  %d / %d" % [buff.title, buff.count, Tuning.infusion_most]
		about = "The next spell that can use it gets much stronger. Look for \"Infusion\" in the text of your spells."
	elif id == "charges":
		title = "Charges  %d / %d" % [buff.count, Tuning.charge_most]
		about = "You get one for every %d kills and for each elite. Some skills use them all and get stronger." % Tuning.charge_kills
	var lines := [[title if title != "" else "Bonus", Color(1.0, 0.86, 0.5)]]
	if about != "":
		lines.append([about, white])
	for stat: String in buff.gives:
		if Passives.Texts.TEXT.has(stat) and not is_zero_approx(buff.gives[stat]):
			lines.append([Passives.stat_text(stat, buff.gives[stat]), Color(0.75, 0.9, 1.0)])
	lines.append(["%d seconds left" % ceili(buff.left), Color(0.62, 0.62, 0.67)])
	return lines
