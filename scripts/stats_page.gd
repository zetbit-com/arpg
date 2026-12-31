extends HBoxContainer
## All numbers of the hero in small boxes: attack, minions, damage types, the rest and defence. Lines with "extra" show only when there is something.

const SIDES := {
	"Attack": Color(1.0, 0.55, 0.42), "Defence": Color(0.52, 0.78, 1.0), "Everything else": Color(0.62, 0.92, 0.60),
	"Damage types": Color(1.0, 0.80, 0.42), "Minions": Color(0.80, 0.60, 1.0),
}
const WIDE := 264.0

var hero: Node3D


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	for column: Array in [["Attack", _attack(), "Minions", _minions()], ["Damage types", _types(), "Everything else", _rest()], ["Defence", _defence()]]:
		var place := VBoxContainer.new()
		place.add_theme_constant_override("separation", 10)
		add_child(place)
		for i in range(0, column.size(), 2):
			if not column[i + 1].is_empty():
				_box(place, column[i], column[i + 1])


func _attack() -> Array:
	var basic: Dictionary = Gems.basic_stats(hero.basic_damage(), hero.basic_time())
	var full: float = hero.basic_damage()
	for element: String in basic.extra:
		full += hero.basic_damage() * basic.extra[element][0]
	var crit := minf(Gear.total("crit"), 100.0)
	var lines := [
		["Weapon damage", Tuning.short(Gear.weapon_damage())],
		["Basic attack", Tuning.short(full)],
		["Attacks per second", "%.1f" % (1.0 / hero.basic_time())],
		["Skill damage", _percent(Gear.total("spell"))],
		["Skill speed", _percent(Gear.total("cast_speed"))],
		["Critical chance", "%d%%" % roundi(crit)],
		["Critical hits deal", _percent(Tuning.crit_damage * 100.0 + Gear.total("crit_damage"))],
	]
	_extra(lines, "More projectiles", "+%d" % int(Gear.total("shots")), Gear.total("shots"))
	_extra(lines, "Skill levels", "+%d" % int(Gear.total("gem_level")), Gear.total("gem_level"))
	for one: Array in [["Size of blasts", "area"], ["Elites and bosses", "elite"]]:
		_extra(lines, one[0], _percent(Gear.total(one[1])), Gear.total(one[1]))
	return lines


func _types() -> Array:
	var lines := []
	for one: Array in [["All kinds", "all_damage"], ["Physical", "phys"], ["Fire", "fire"], ["Cold", "cold"], ["Lightning", "shock"]]:
		_extra(lines, one[0], _percent(Gear.total(one[1])), Gear.total(one[1]))
	for one: Array in [["Added fire", "add_fire"], ["Added cold", "add_cold"], ["Added lightning", "add_shock"]]:
		_extra(lines, one[0], "+%d" % roundi(Gear.total(one[1])), Gear.total(one[1]))
	for one: Array in [["Poison on every hit", "poison_hit"], ["Poison damage", "poison"]]:
		_extra(lines, one[0], _percent(Gear.total(one[1])), Gear.total(one[1]))
	return lines


func _minions() -> Array:
	var lines := []
	for one: Array in [["Damage", "minion_damage"], ["Speed", "minion_speed"], ["Stay longer", "minion_life"]]:
		_extra(lines, one[0], _percent(Gear.total(one[1])), Gear.total(one[1]))
	_extra(lines, "Damage taken", _percent(-Gear.total("minion_guard")), Gear.total("minion_guard"))
	_extra(lines, "More of them", "+%d" % int(Gear.total("minions")), Gear.total("minions"))
	return lines


func _defence() -> Array:
	var dodge := clampf(Gear.total("dodge"), 0.0, 65.0)
	var guard := minf(Gear.total("guard"), 60.0)
	var through: float = (1.0 - hero.blocked()) * (1.0 - guard / 100.0) * (1.0 - dodge / 100.0)
	var lines := [
		["Health", "%d" % hero.max_health()],
		["Armour", "%d" % roundi(Gear.total("armour"))],
		["   stops", "%d%% of damage" % roundi(hero.blocked() * 100)],
		["Hits that miss you", "%d%%" % roundi(dodge)],
		["Damage taken", _percent(-guard) if guard != 0.0 else "normal"],
		["You can take", Tuning.short(hero.max_health() / through) + " damage"],
		["Health per second", "+%d" % roundi(Gear.total("health_regen"))],
	]
	_extra(lines, "Health for each hit", "+%d" % roundi(Gear.total("leech")), Gear.total("leech"))
	_extra(lines, "Health for each kill", "+%d" % roundi(Gear.total("health_kill")), Gear.total("health_kill"))
	_extra(lines, "Potions give", _percent(Gear.total("potion")), Gear.total("potion"))
	return lines


func _rest() -> Array:
	var lines := [
		["Mana", "%d" % hero.max_mana()],
		["Mana per second", "+%d" % roundi(Tuning.mana_regen + Gear.total("mana_regen"))],
		["Walking speed", _percent(Gear.total("move_speed"))],
	]
	_extra(lines, "Mana for each kill", "+%d" % roundi(Gear.total("mana_kill")), Gear.total("mana_kill"))
	_extra(lines, "Skills cost", _percent(-Gear.total("mana_cheap")), Gear.total("mana_cheap"))
	_extra(lines, "Rolls go farther", _percent(Gear.total("roll")), Gear.total("roll"))
	_extra(lines, "Movement skills ready", "%d%% sooner" % roundi(Gear.total("ready")), Gear.total("ready"))
	_extra(lines, "Buffs last", "%d%% longer" % roundi(Gear.total("buff_time")), Gear.total("buff_time"))
	_extra(lines, "More loot", _percent(Gear.total("luck")), Gear.total("luck"))
	return lines


func _extra(lines: Array, title: String, text: String, value: float) -> void:
	if absf(value) >= 0.5:
		lines.append([title, text])


func _percent(value: float) -> String:
	return "%+d%%" % roundi(value)


func _box(place: Control, title: String, lines: Array) -> void:
	var color: Color = SIDES[title]
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(color.darkened(0.86), 0.9)
	box.border_color = color.darkened(0.45)
	box.set_border_width_all(1)
	box.border_width_top = 3
	box.set_corner_radius_all(5)
	box.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", box)
	panel.custom_minimum_size.x = WIDE
	place.add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", -2)
	panel.add_child(list)
	_text(list, title, 18, color.lightened(0.25))
	for line: Array in lines:
		var row := HBoxContainer.new()
		list.add_child(row)
		_text(row, line[0], 15, Color(0.72, 0.72, 0.78)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_text(row, line[1], 15, Color.WHITE)


func _text(list: Control, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	list.add_child(label)
	return label
