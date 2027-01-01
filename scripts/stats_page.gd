extends HBoxContainer
## All numbers of the hero in small boxes: attributes, attack, kinds of damage, minions, defence and the rest. Lines with "extra" show only when there is something.

const SIDES := {
	"Attack": Color(1.0, 0.55, 0.42), "Defence": Color(0.52, 0.78, 1.0), "Everything else": Color(0.62, 0.92, 0.60),
	"Attributes": Color(0.90, 0.90, 0.95), "Increased damage": Color(1.0, 0.80, 0.42), "Minions": Color(0.80, 0.60, 1.0),
}
const WIDE := 264.0

var hero: Node3D


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	var columns: Array = []
	for i in 3:
		columns.append(VBoxContainer.new())
		columns[i].add_theme_constant_override("separation", 10)
		add_child(columns[i])
	# Each box goes where there is most room, so the page never gets too long.
	var long := [0, 0, 0]
	for box: Array in [["Attributes", _attributes()], ["Increased damage", _types()], ["Defence", _defence()], ["Attack", _attack()], ["Everything else", _rest()], ["Minions", _minions()]]:
		if box[1].is_empty():
			continue
		var at: int = long.find(long.min())
		long[at] += box[1].size() + 3
		_box(columns[at], box[0], box[1])


func _attributes() -> Array:
	return Gear.ATTRIBUTES.map(func(one: String) -> Array: return [one.capitalize(), "%d" % roundi(Gear.total(one))])


func _attack() -> Array:
	var basic: Dictionary = Gems.basic_stats(hero.basic_damage(), hero.basic_time())
	var full: float = hero.basic_damage()
	for element: String in basic.extra:
		full += hero.basic_damage() * basic.extra[element][0]
	var lines := [
		["Weapon damage", Tuning.short(Gear.weapon_damage())],
		["Basic attack", Tuning.short(full)],
		["Attacks per second", "%.1f" % (1.0 / hero.basic_time())],
		["Critical hit chance", "%.1f%%" % minf(Gear.crit_chance(), 100.0)],
		["Critical damage bonus", _percent(Tuning.crit_damage * 100.0 + Gear.total("crit_damage"))],
		["Accuracy", "%d" % roundi(Gear.total("accuracy") + Gear.total("dexterity") * Tuning.dexterity_accuracy)],
	]
	_percents(lines, [["Attack speed", "attack_speed"], ["Cast speed", "cast_speed"], ["Area of effect", "area"], ["Rare monsters and bosses", "elite"], ["Chance of more projectiles", "shot_chance"], ["Stun buildup", "build_stun"]])
	_extra(lines, "More projectiles", "+%d" % int(Gear.total("shots")), Gear.total("shots"))
	for one: Array in [["All skills", "gem_level"], ["Spells", "level_spell"], ["Fire spells", "level_fire"], ["Cold spells", "level_cold"], ["Lightning spells", "level_shock"], ["Chaos spells", "level_chaos"],
			["Physical spells", "level_phys"], ["Melee skills", "level_melee"], ["Projectile skills", "level_projectile"], ["Minion skills", "level_minion"]]:
		_extra(lines, "Level of " + one[0].to_lower(), "+%d" % int(Gear.total(one[1])), Gear.total(one[1]))
	return lines


func _types() -> Array:
	var lines := []
	_percents(lines, [["All damage (more)", "all_damage"], ["Attack", "attack"], ["Spell", "spell"], ["Physical", "phys"], ["Fire", "fire"], ["Cold", "cold"], ["Lightning", "shock"], ["Chaos", "chaos"],
			["Elemental", "elemental"], ["Elemental with attacks", "elem_attack"], ["Damage over time", "dot"], ["Damaging ailments", "ailments"], ["Poison", "poison"], ["Poison on every hit", "poison_hit"]])
	for one: Array in [["Added fire", "add_fire"], ["Added cold", "add_cold"], ["Added lightning", "add_shock"], ["Thorns", "thorns"]]:
		_extra(lines, one[0], "+%d" % roundi(Gear.total(one[1])), Gear.total(one[1]))
	_percents(lines, [["Extra as fire", "gain_fire"], ["Extra as cold", "gain_cold"], ["Extra as lightning", "gain_shock"]])
	return lines


func _minions() -> Array:
	var lines := []
	_percents(lines, [["Damage", "minion_damage"], ["Life", "minion_health"], ["Speed", "minion_speed"], ["Duration", "minion_life"]])
	_extra(lines, "Damage taken", _percent(-Gear.total("minion_guard")), Gear.total("minion_guard"))
	_extra(lines, "More of them", "+%d" % int(Gear.total("minions")), Gear.total("minions"))
	return lines


func _defence() -> Array:
	var guard := minf(Gear.total("guard"), 60.0)
	var lines := [
		["Life", "%d" % hero.max_health()],
		["Energy shield", "%d" % hero.max_shield()],
		["Armour", "%d" % roundi(Gear.total("armour"))],
		["   stops", "%d%% of physical damage" % roundi(hero.blocked() * 100)],
		["Evasion", "%d" % roundi(Gear.total("evasion"))],
		["   chance to evade", "%d%%" % roundi(hero.evades())],
	]
	for one: Array in [["Fire", "fire"], ["Cold", "cold"], ["Lightning", "shock"], ["Chaos", "chaos"]]:
		lines.append([one[0] + " resistance", "%d%%" % roundi(Gear.resistance(one[1]))])
	_extra(lines, "Damage taken", _percent(-guard), guard)
	lines.append(["You can take", Tuning.short(Gear._toughness(hero)) + " damage"])
	return lines


func _rest() -> Array:
	var lines := [
		["Mana", "%d" % hero.max_mana()],
		["Mana per second", "+%.1f" % hero._mana_back()],
		["Life per second", "+%d" % roundi(Gear.total("health_regen"))],
		["Movement speed", _percent(Gear.total("move_speed"))],
	]
	for one: Array in [["Life per hit", "leech"], ["Life per kill", "health_kill"], ["Mana per kill", "mana_kill"]]:
		_extra(lines, one[0], "+%d" % roundi(Gear.total(one[1])), Gear.total(one[1]))
	_percents(lines, [["Leech as life", "leech_life"], ["Leech as mana", "leech_mana"], ["Recouped as life", "recoup_life"], ["Recouped as mana", "recoup_mana"], ["Energy shield recharge", "shield_rate"], ["Flask recovery", "potion"],
			["Flask charges", "potion_charges"], ["Roll distance", "roll"], ["Cooldown recovery", "ready"], ["Buff duration", "buff_time"], ["Rarity of items", "luck"]])
	_extra(lines, "Mana cost of skills", _percent(-Gear.total("mana_cheap")), Gear.total("mana_cheap"))
	return lines


func _percents(lines: Array, all: Array) -> void:
	for one: Array in all:
		_extra(lines, one[0], _percent(Gear.total(one[1])), Gear.total(one[1]))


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
