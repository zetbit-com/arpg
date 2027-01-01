extends Control
## The boss at the top of the screen: what helps him above his health bar, what hurts him below it, each with a tooltip (the owner asked for this).
## Only what is really true right now. An entry is [picture, title, text, seconds left (-1 = not known or always), number ("" = none), color].

const Icons := preload("res://scripts/icons.gd")
const Occult := preload("res://scripts/occult.gd")
const SIZE := 38.0
const GOOD := Color(1.0, 0.80, 0.40)
const BAD := Color(0.62, 0.85, 1.0)
const MARK_SKILLS := {"sniper": "snipermark", "voltaic": "voltmark", "freezing": "freezingmark", "bloodhound": "bloodmark"}
const MAGIC := {"fire": ["Fire", "st_burn"], "cold": ["Cold", "st_cold"], "shock": ["Lightning", "st_shock"], "chaos": ["Chaos", "st_wither"]}

var boss: Node3D
var tooltip: Control
var bar: Control
var has_bad := false
var _boxes := {}         # id -> Control
var _states := {}        # id -> entry
var _hovered := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var good := {}
	var bad := {}
	if is_instance_valid(boss) and bar.visible:
		good = _good()
		bad = _bad()
	has_bad = not bad.is_empty()
	_states = good.merged(bad)
	for id: String in _boxes.keys():
		if not _states.has(id):
			if _hovered == id:
				_leave()
			_boxes[id].queue_free()
			_boxes.erase(id)
	for group: Array in [[good, -SIZE - 8.0], [bad, bar.size.y + 8.0]]:
		var x := 0.0
		for id: String in group[0]:
			if not _boxes.has(id):
				_boxes[id] = _make(id, group[0] == good)
			_boxes[id].position = bar.position + Vector2(x, group[1])
			_boxes[id].queue_redraw()
			x += SIZE + 7.0
	if _states.has(_hovered):
		var state: Array = _states[_hovered]
		var lines := [[state[1], state[5].lightened(0.25)], [state[2], Color(0.92, 0.92, 0.92)]]
		if state[3] > 0.0:
			lines.append(["%d seconds left" % ceili(state[3]), Color(0.62, 0.62, 0.67)])
		tooltip.show_for(_boxes[_hovered], lines)


func _make(id: String, good: bool) -> Control:
	var box := Control.new()
	box.size = Vector2(SIZE, SIZE)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.draw.connect(_draw_box.bind(box, id, good))
	box.mouse_entered.connect(func() -> void: _hovered = id)
	box.mouse_exited.connect(func() -> void:
		if _hovered == id:
			_leave())
	add_child(box)
	return box


func _leave() -> void:
	_hovered = ""
	tooltip.hide_for()


func _draw_box(box: Control, id: String, good: bool) -> void:
	if not _states.has(id):
		return
	var state: Array = _states[id]
	var middle := Vector2.ONE * SIZE / 2.0
	if Gems.SKILLS.has(state[0]):
		Icons.draw_skill(box, state[0], middle, SIZE / 2.0 - 1.0)
	else:
		box.draw_rect(Rect2(0, 0, SIZE, SIZE), Color(0.05, 0.04, 0.07))
		box.draw_rect(Rect2(2, 2, SIZE - 4, SIZE - 4), Color(state[5]).darkened(0.78))
		Icons._picture(box, state[0], middle, SIZE / 2.0 - 5.0)
	box.draw_rect(Rect2(1, 1, SIZE - 2, SIZE - 2), (GOOD if good else BAD).darkened(0.15), false, 2.0)
	if state[4] != "":
		var font := ThemeDB.fallback_font
		box.draw_string_outline(font, Vector2(0, SIZE - 3), state[4], HORIZONTAL_ALIGNMENT_RIGHT, SIZE - 3, 16, 7, Color(0.03, 0.03, 0.05))
		box.draw_string(font, Vector2(0, SIZE - 3), state[4], HORIZONTAL_ALIGNMENT_RIGHT, SIZE - 3, 16)


# --- What helps him ---

func _good() -> Dictionary:
	var all := {}
	var element: String = boss.BOSSES[boss.title][2]
	if MAGIC.has(element):
		all["magic"] = [MAGIC[element][1], "Master of " + MAGIC[element][0], "His circles and orbs deal %s damage. Your %s resistance helps." % [MAGIC[element][0].to_lower(), MAGIC[element][0].to_lower()], -1.0, "", GOOD]
	all["tough"] = ["st_tough", "Boss", "Hard to ignite, freeze, shock and stun. A freeze or a stun is over much sooner, and nothing stops him while he prepares an attack.", -1.0, "", GOOD]
	if boss.health_part() <= 0.66:
		var worst: bool = boss.health_part() <= 0.33
		all["angry"] = ["st_angry", "Furious" if worst else "Angry", "He makes %s circles at once instead of 1, and throws %s orbs instead of 5." % (["5", "9"] if worst else ["3", "7"]), -1.0, "2" if worst else "1", Color(1.0, 0.45, 0.35)]
	if boss.ailments._freezes > 0:
		all["iced"] = ["st_iced", "Used to the Cold", "Each freeze makes the next one 50% harder.", -1.0, str(boss.ailments._freezes), GOOD]
	if boss.ailments._stuns > 0:
		all["steady"] = ["st_steady", "Steady", "Each stun makes the next one 30% harder.", -1.0, str(boss.ailments._stuns), GOOD]
	if boss.lifted > 0:
		all["lifted"] = ["st_lifted", "Spectral Cat", "%d levels higher: more life and damage, but better loot." % boss.lifted, -1.0, str(boss.lifted), GOOD]
	return all


# --- What hurts him ---

func _left(until: int) -> float:
	return (until - Time.get_ticks_msec()) / 1000.0


func _bad() -> Dictionary:
	var all := {}
	var ill: Node3D = boss.ailments
	if boss.is_frozen():
		all["frozen"] = ["st_iced", "Frozen", "Stands still.", _known(boss._frozen_left), "", Color(0.6, 0.9, 1.0)]
	elif boss.is_stunned():
		all["stunned"] = ["st_stun", "Stunned", "Stands still.", _known(boss._frozen_left), "", Color(1.0, 0.85, 0.35)]
	elif ill.is_primed():
		all["primed"] = ["st_stun", "Almost Stunned", "The next hard hit stuns him. Ready for Boneshatter.", -1.0, "!", Color(1.0, 0.85, 0.35)]
	if boss._slow_left > 0.0 and not boss.is_frozen():
		all["slowed"] = ["st_cold", "Slowed", "Walks and attacks slower.", _known(boss._slow_left), "", Color(0.5, 0.75, 1.0)]
	if ill.is_burning():
		all["burning"] = ["st_burn", "Ignited", "Burns: loses life every half second.", _known(ill._burn_left), "", Color(1.0, 0.55, 0.2)]
	if ill.is_shocked():
		all["shocked"] = ["st_shock", "Shocked", "Takes %d%% more damage from everything." % roundi((ill.damage_factor() - 1.0) * 100), _known(ill.shock_left), "", Color(0.78, 0.72, 1.0)]
	_add_dots(all)
	if boss._weak_left > 0.0:
		all["weak"] = ["st_blind", "Blinded", "Deals %d%% less damage." % roundi(Tuning.blind_less * 100), boss._weak_left, "", Color(0.9, 0.9, 0.75)]
	var broken: Array = boss.get_meta("broken", [0.0, 0])
	if _left(broken[1]) > 0.0:
		var full: bool = broken[0] >= 1.0
		all["broken"] = ["st_armour", "Armour Broken" if full else "Armour Cracked", "Takes %d%% more physical damage." % roundi(Tuning.broken_more * 100) if full else "At 100% his armour is broken, and he takes more physical damage.",
				_left(broken[1]), "" if full else "%d%%" % int(broken[0] * 100), Color(0.8, 0.84, 0.95)]
	for mark: String in ["fire", "cold", "shock", "all"]:
		var exposed: Array = boss.get_meta("exposed_" + mark, [0.0, 0])
		if _left(exposed[1]) > 0.0:
			var word: String = {"fire": "fire", "cold": "cold", "shock": "lightning", "all": "fire, cold and lightning"}[mark]
			all["exposed_" + mark] = ["st_exposed", "Exposed", "Takes %d%% more %s damage from you." % [roundi(exposed[0] * 100), word], _left(exposed[1]), "", {"fire": Color(1.0, 0.5, 0.2), "cold": Color(0.5, 0.85, 1.0), "shock": Color(0.75, 0.68, 1.0), "all": Color(0.9, 0.7, 0.9)}[mark]]
	var eaten: Array = boss.get_meta("corroded", [0.0, 0])
	if _left(eaten[1]) > 0.0:
		all["corroded"] = ["st_armour", "Corroded", "Takes %d%% more physical and poison damage from you." % roundi(eaten[0] * 100), _left(eaten[1]), "", Color(0.8, 0.75, 0.3)]
	var withered: Array = boss.get_meta("withered", [0, 0])
	if _left(withered[1]) > 0.0:
		all["withered"] = ["st_wither", "Withered", "Takes %d%% more chaos damage." % roundi(withered[0] * Tuning.wither_more * 100), _left(withered[1]), str(withered[0]), Color(0.72, 0.45, 0.95)]
	var stuck: Array = boss.get_meta("impaled", [0.0, 0])
	if stuck[1] > 0:
		all["impaled"] = ["st_impale", "Impaled", "Your next hits deal %s more damage each." % Tuning.short(stuck[0]), -1.0, str(stuck[1]), Color(0.9, 0.5, 0.5)]
	var curses: Dictionary = boss.get_meta("curses", {})
	for kind: String in curses:
		if _left(curses[kind].until) > 0.0:
			all["curse_" + kind] = [kind, Gems.SKILLS[kind].name, Gems.SKILLS[kind].about, _left(curses[kind].until), "", Gems.SKILLS[kind].color]
	var mark: Dictionary = boss.get_meta("mark", {})
	if not mark.is_empty() and is_instance_valid(Net.local_hero) and not Net.local_hero.wild.marked(boss).is_empty():
		var skill: String = MARK_SKILLS[mark.kind]
		all["mark"] = [skill, Gems.SKILLS[skill].name, Gems.SKILLS[skill].about, mark.until - Time.get_ticks_msec() / 1000.0, "", Gems.SKILLS[skill].color]
	return all


## Other players only know that it is so, not for how long.
func _known(time: float) -> float:
	return time if not Net.is_client() else -1.0


func _add_dots(all: Dictionary) -> void:
	var found := {}
	for child: Node in boss.get_children():
		if child is Triggers.Burning:
			var old: Array = found.get(child.kind, [0, 0.0, 0.0])
			var left: float = (child._ticks - child._done) * child.EVERY
			found[child.kind] = [old[0] + 1, old[1] + child.damage / maxf(child.life, 0.5), maxf(old[2], left)]
	for kind: String in found:
		var info: Array = {"poison": ["st_poison", "Poisoned"], "bleed": ["st_blood", "Bleeding"], "drain": ["drain", "Essence Drain"], "contagion": ["contagion", "Contagion"], "fire": ["st_burn", "Burning"]}[kind]
		var more := " Twice as much while he moves." if kind == "bleed" else ""
		all["dot_" + kind] = [info[0], info[1], "Loses about %s life every second.%s" % [Tuning.short(found[kind][1]), more], found[kind][2], str(found[kind][0]) if found[kind][0] > 1 else "", Triggers.Burning.COLORS[kind]]
